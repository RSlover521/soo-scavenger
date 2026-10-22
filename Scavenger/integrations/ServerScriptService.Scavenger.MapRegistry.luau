-- ServerScriptService.Scavenger.MapRegistry: a streaming-independent marker registry.
local RS=game:GetService("ReplicatedStorage")
if RS:GetAttribute("GameMode")~="Scavenger" then return end
local CS=game:GetService("CollectionService")
local package=RS:WaitForChild("Scavenger")
local C=require(package.MapConfig)
if not C.Enabled then return end
local map=workspace:WaitForChild("ScavengerMap")
local registry=Instance.new("Folder");registry.Name="MapMarkers";registry.Parent=package
local records={};local connections={};local serial=0;local running=true
local function attribute(proxy,key,value)
	if proxy:GetAttribute(key)~=value then proxy:SetAttribute(key,value) end
end
local function position(object)
	if object:IsA("BasePart") then return object.Position end
	if object:IsA("Attachment") then return object.WorldPosition end
	if object:IsA("Model") then
		local base=object:FindFirstChild("Base") or object:FindFirstChild("Beacon")
		return base and base:IsA("BasePart") and base.Position or object:GetPivot().Position
	end
end
local function remove(object)
	local record=records[object]
	if record then record.Proxy:Destroy();records[object]=nil end
end
local function add(object,kind,visibility,label,tagged)
	if not object:IsDescendantOf(workspace) then return end
	-- Private gameplay locations must never create replicated map proxies, even
	-- if an old map gives them a public tag or label override.
	local authored=object:GetAttribute("MapKind") or kind
	if kind=="Spawn" or kind=="Extraction" or authored=="Spawn" or authored=="Extraction" or object:IsDescendantOf(map.Spawns) or object:IsDescendantOf(map.Extractions) then return end
	if records[object] or not position(object) then return end
	serial+=1
	local proxy=Instance.new("Folder");proxy.Name="Marker"..serial
	-- Future discovery systems should author stable, unique MapId attributes.
	proxy:SetAttribute("Id",object:GetAttribute("MapId") or object:GetFullName())
	proxy.Parent=registry
	records[object]={Proxy=proxy,Kind=kind,Visibility=visibility,Label=label,Tagged=tagged}
end
local function taggedAdd(object) add(object,"Landmark","Hidden",object.Name,true) end
local function watchFolder(folder,kind,visibility,labelFn)
	for _,object in folder:GetChildren() do add(object,kind,visibility,labelFn(object),false) end
	table.insert(connections,folder.ChildAdded:Connect(function(object) add(object,kind,visibility,labelFn(object),false) end))
end
watchFolder(map:WaitForChild("Containers"),"Loot","Hidden",function(o)return o:GetAttribute("Area") or o.Name end)
for _,object in CS:GetTagged(C.MarkerTag) do taggedAdd(object) end
table.insert(connections,CS:GetInstanceAddedSignal(C.MarkerTag):Connect(taggedAdd))
table.insert(connections,CS:GetInstanceRemovedSignal(C.MarkerTag):Connect(function(object)
	if records[object] and records[object].Tagged then remove(object) end
end))
table.insert(connections,script.Destroying:Connect(function()
	running=false;for _,connection in connections do connection:Disconnect() end
	registry:Destroy()
end))
while running do
	for object,record in records do
		if not object:IsDescendantOf(workspace) then remove(object);continue end
		local p=position(object)
		local kind=object:GetAttribute("MapKind") or (object:GetAttribute("ContainerType")=="Medical" and "Medical") or record.Kind
		if kind=="Spawn" or kind=="Extraction" or object:IsDescendantOf(map.Spawns) or object:IsDescendantOf(map.Extractions) then remove(object);continue end
		local visibility=object:GetAttribute("MapVisibility") or record.Visibility
		local enabled=object:GetAttribute("MapEnabled")~=false and object:GetAttribute("Disabled")~=true
		if kind=="Extraction" then
			local beacon=object:FindFirstChild("Beacon");local prompt=beacon and beacon:FindFirstChild("Extract")
			if prompt and prompt:IsA("ProximityPrompt") then enabled=enabled and prompt.Enabled end
		end
		-- Search prompts are disabled between rounds.
		if kind=="Medical" or kind=="Loot" then
			local base=object:FindFirstChild("Base");local search=base and base:FindFirstChild("Search")
			if search and search:IsA("ProximityPrompt") then enabled=enabled and search.Enabled end
			enabled=enabled and object:GetAttribute("Looted")~=true
		end
		local proxy=record.Proxy
		-- Hidden locations do not publish coordinates to the map registry.
		attribute(proxy,"Position",visibility~="Hidden" and p or nil)
		attribute(proxy,"Kind",kind)
		attribute(proxy,"Visibility",visibility)
		attribute(proxy,"Enabled",enabled)
		attribute(proxy,"Label",object:GetAttribute("MapLabel") or record.Label)
	end
	task.wait(C.RegistryUpdateSeconds)
end
