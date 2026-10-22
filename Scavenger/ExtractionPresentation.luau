-- Local presentation only. The server validates the personal destination and channel.
local P={}
function P.Start()
	local RS=game:GetService("ReplicatedStorage")
	local player=game:GetService("Players").LocalPlayer
	local package=RS:WaitForChild("Scavenger")
	local model,proxy,current,currentPosition,snapshot;local connections={};local controller={}
	local function clear()
		if model then model:Destroy();model=nil end
		if proxy then proxy:Destroy();proxy=nil end
		current=nil;currentPosition=nil
	end
	local function refresh()
		local d=snapshot;local exit=d and d.Extraction
		if not d or d.Phase~="Active" or d.Status~="Active" or not exit or exit.Round~=d.Round or player:GetAttribute("SOOSpectating") or player:GetAttribute("ScavengerStatus")~="Active" then clear();return end
		local key=tostring(d.Round)..":"..exit.Id
		local registry=package:FindFirstChild("MapMarkers")
		if current==key and currentPosition==exit.Position and model and (not registry or (proxy and proxy.Parent==registry)) then return end
		clear();current=key;currentPosition=exit.Position
		if registry then
			proxy=Instance.new("Folder");proxy.Name="PersonalExtraction"
			proxy:SetAttribute("Id",exit.Id);proxy:SetAttribute("Kind","Extraction");proxy:SetAttribute("Personal",true)
			proxy:SetAttribute("Position",exit.Position);proxy:SetAttribute("Label",exit.Name)
			proxy:SetAttribute("Visibility","Public");proxy:SetAttribute("Enabled",true);proxy.Parent=registry
		end
		model=Instance.new("Model");model.Name="PersonalExtraction" -- Exists on this client only.
		local function part(name,size,offset,transparency)
			local p=Instance.new("Part");p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
			p.Size=size;p.CFrame=CFrame.new(exit.Position+offset);p.Color=Color3.fromRGB(124,255,176)
			p.Material=Enum.Material.Neon;p.Transparency=transparency;p.Parent=model;return p
		end
		part("Pad",Vector3.new(16,0.15,16),Vector3.new(0,0.1,0),0.65)
		local beacon=part("Beacon",Vector3.new(1,6,1),Vector3.new(0,3,0),0)
		local light=Instance.new("PointLight");light.Color=beacon.Color;light.Range=18;light.Brightness=1;light.Parent=beacon
		local label=Instance.new("BillboardGui");label.Name="Label";label.Size=UDim2.fromOffset(230,48)
		label.StudsOffset=Vector3.new(0,4,0);label.MaxDistance=220;label.AlwaysOnTop=true;label.Parent=beacon
		local text=Instance.new("TextLabel");text.Size=UDim2.fromScale(1,1);text.BackgroundTransparency=0.2;text.BackgroundColor3=Color3.fromRGB(20,29,32)
		text.TextColor3=beacon.Color;text.Font=Enum.Font.GothamBold;text.TextSize=14;text.TextWrapped=true
		text.Text=exit.Name.."\nYOUR EXTRACTION";text.Parent=label
		local prompt=Instance.new("ProximityPrompt");prompt.Name="Extract";prompt.ActionText="Begin extraction";prompt.ObjectText=exit.Name
		prompt.HoldDuration=0.5;prompt.MaxActivationDistance=10;prompt.Parent=beacon
		prompt.Triggered:Connect(function()package.Action:FireServer("Extract")end)
		model.Parent=workspace
	end
	function controller.Apply(d)
		if snapshot and d.Round<snapshot.Round then return end
		snapshot=d;refresh()
	end
	for _,attribute in ipairs({"SOOSpectating","ScavengerStatus"}) do
		table.insert(connections,player:GetAttributeChangedSignal(attribute):Connect(function()
			if player:GetAttribute("SOOSpectating") or player:GetAttribute("ScavengerStatus")~="Active" then snapshot=nil end
			refresh()
		end))
	end
	table.insert(connections,package:GetAttributeChangedSignal("Phase"):Connect(function()if package:GetAttribute("Phase")~="Active" then snapshot=nil;clear() end end))
	table.insert(connections,player.CharacterRemoving:Connect(function()snapshot=nil;clear()end))
	table.insert(connections,package.ChildAdded:Connect(function(child)if child.Name=="MapMarkers" then refresh() end end))
	function controller.Destroy()
		for _,connection in ipairs(connections) do connection:Disconnect() end
		snapshot=nil;clear()
	end
	return controller
end
return P
