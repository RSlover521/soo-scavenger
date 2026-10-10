-- Run once in Edit mode after installing Config. Creates objects in the EXISTING map.
local C=require(game.ReplicatedStorage.Scavenger.Config)
assert(not workspace:FindFirstChild("ScavengerMap"),"ScavengerMap already exists; preserve manual placements.")
local map=Instance.new("Folder");map.Name="ScavengerMap";map.Parent=workspace
local function folder(name)local f=Instance.new("Folder");f.Name=name;f.Parent=map;return f end
local spawns=folder("Spawns");local boxes=folder("Containers");local exits=folder("Extractions");folder("Drops")
local function part(parent,name,size,cf,color,material)
	local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Anchored=true;p.Color=color;p.Material=material or Enum.Material.Metal;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=parent;return p
end
local function label(p,text,color,distance)
	local g=Instance.new("BillboardGui");g.Name="Label";g.Size=UDim2.fromOffset(230,48);g.StudsOffset=Vector3.new(0,4,0);g.MaxDistance=distance or 45;g.AlwaysOnTop=false;g.Parent=p
	local t=Instance.new("TextLabel");t.Size=UDim2.fromScale(1,1);t.BackgroundColor3=Color3.fromRGB(20,29,32);t.BackgroundTransparency=0.2;t.TextColor3=color;t.Font=Enum.Font.GothamBold;t.TextSize=14;t.TextWrapped=true;t.Text=text;t.Parent=g
end
for i,s in ipairs(C.Spawns) do
	local p=Instance.new("SpawnLocation");p.Name="Start"..i;p.Size=Vector3.new(9,0.25,9);p.CFrame=CFrame.new(s.Position+Vector3.new(0,0.125,0))*CFrame.Angles(0,math.rad(s.Yaw),0);p.Anchored=true;p.Neutral=true;p.Enabled=false;p.Duration=0;p.Color=Color3.fromRGB(87,118,128);p.Material=Enum.Material.Metal;p.Parent=spawns;p:SetAttribute("Area",s.Name)
	label(p,"START "..i.." / "..string.upper(s.Name),Color3.fromRGB(215,235,230),38)
end
for _,def in ipairs(C.Containers) do
	local model=Instance.new("Model");model.Name=def.Id;model:SetAttribute("Area",def.Area);model:SetAttribute("LootTable",def.Table);model:SetAttribute("ContainerType",def.Table=="Medical" and "Medical" or "Treasure");model:SetAttribute("Looted",false);model.Parent=boxes
	local cf=CFrame.new(def.Position+Vector3.new(0,1.25,0));local medical=def.Table=="Medical";local col=medical and Color3.fromRGB(196,207,194) or Color3.fromRGB(113,78,46)
	local base=part(model,"Base",Vector3.new(4.5,0.25,3),cf,Color3.fromRGB(38,41,38));base.Transparency=1;base.CanCollide=false;model.PrimaryPart=base
	part(model,"Bottom",Vector3.new(4.5,0.3,3),cf*CFrame.new(0,-1.1,0),col)
	part(model,"Front",Vector3.new(4.5,2,0.25),cf*CFrame.new(0,0,-1.4),col)
	part(model,"Back",Vector3.new(4.5,2,0.25),cf*CFrame.new(0,0,1.4),col)
	for _,x in ipairs({-2.15,2.15}) do part(model,"Side",Vector3.new(0.2,2,3),cf*CFrame.new(x,0,0),col) end
	part(model,"Lid",Vector3.new(4.7,0.35,3.2),cf*CFrame.new(0,1.25,0),col)
	part(model,"Latch",Vector3.new(0.5,0.7,0.15),cf*CFrame.new(0,0.5,-1.6),Color3.fromRGB(210,174,86))
	if medical then
		part(model,"CrossVertical",Vector3.new(0.3,1.2,0.1),cf*CFrame.new(0,0,-1.59),Color3.fromRGB(57,139,103))
		part(model,"CrossHorizontal",Vector3.new(1.2,0.3,0.1),cf*CFrame.new(0,0,-1.6),Color3.fromRGB(57,139,103))
	end
	label(base,medical and "MEDICAL SUPPLIES" or "SCAVENGED VALUABLES",medical and Color3.fromRGB(142,233,179) or Color3.fromRGB(255,208,128))
	local prompt=Instance.new("ProximityPrompt");prompt.Name="Search";prompt.ActionText="Search";prompt.ObjectText=def.Area;prompt.HoldDuration=C.SearchSeconds;prompt.MaxActivationDistance=C.InteractDistance;prompt.RequiresLineOfSight=false;prompt.Enabled=false;prompt.Parent=base
end
for i,def in ipairs(C.Extractions) do
	local m=Instance.new("Model");m.Name="Exit"..i;m.Parent=exits
	local pad=part(m,"Pad",Vector3.new(16,0.15,16),CFrame.new(def.Position+Vector3.new(0,0.09,0)),Color3.fromRGB(65,183,135),Enum.Material.Neon);pad.Transparency=0.65;pad.CanCollide=false
	local beacon=part(m,"Beacon",Vector3.new(1,6,1),CFrame.new(def.Position+Vector3.new(0,3,0)),Color3.fromRGB(124,255,176),Enum.Material.Neon);beacon.CanCollide=false
	local light=Instance.new("PointLight");light.Color=beacon.Color;light.Brightness=1;light.Range=18;light.Parent=beacon
	label(beacon,def.Name.."\nEXTRACT / STAY 6 SECONDS",Color3.fromRGB(124,255,176),220)
	beacon.Label.AlwaysOnTop=true
	local p=Instance.new("ProximityPrompt");p.Name="Extract";p.ActionText="Begin extraction";p.ObjectText=def.Name;p.HoldDuration=0.5;p.MaxActivationDistance=10;p.Parent=beacon
end
local trader=part(map,"Trader",Vector3.new(3,3,2),CFrame.new(C.WaitingPosition+Vector3.new(10,-1,0)),Color3.fromRGB(70,111,98))
label(trader,"SAFE AREA / SECURED STASH\nSELL FOR SCAVENGER CASH",Color3.fromRGB(124,255,176),45)
local trade=Instance.new("ProximityPrompt");trade.Name="Trade";trade.ActionText="Sell secured loot";trade.ObjectText="Scavenger trader";trade.HoldDuration=0.5;trade.MaxActivationDistance=10;trade.Parent=trader
-- Reuse the existing waiting platform; small rails stop idle players walking off.
local center=workspace.WaitingPlatform.Position
for _,x in ipairs({-15,15}) do part(map,"WaitingRail",Vector3.new(0.5,5,30),CFrame.new(center+Vector3.new(x,3,0)),Color3.fromRGB(50,69,65)).Transparency=0.4 end
for _,z in ipairs({-15,15}) do part(map,"WaitingRail",Vector3.new(30,5,0.5),CFrame.new(center+Vector3.new(0,3,z)),Color3.fromRGB(50,69,65)).Transparency=0.4 end
return "Installed 4 starts, 14 containers, 2 extractions, and safe-area trader."
