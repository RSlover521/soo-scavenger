-- Local presentation only. The server validates the destination and channel.
local P={}
function P.Start()
	local RS=game:GetService("ReplicatedStorage")
	local player=game:GetService("Players").LocalPlayer
	local package=RS:WaitForChild("Scavenger")
	local snapshot;local markers={};local connections={};local controller={}
	local function remove(name)
		local marker=markers[name]
		if not marker then return end
		marker.Model:Destroy()
		if marker.Proxy then marker.Proxy:Destroy() end
		markers[name]=nil
	end
	local function clear()
		remove("PersonalExtraction")
		remove("GuaranteedExtraction")
	end
	local function render(name,exit,caption)
		if not exit or exit.Round~=snapshot.Round then remove(name);return end
		local registry=package:FindFirstChild("MapMarkers")
		local marker=markers[name]
		if marker and marker.Id==exit.Id and marker.Round==exit.Round and marker.Position==exit.Position
			and (not registry or (marker.Proxy and marker.Proxy.Parent==registry)) then return end
		remove(name)
		local proxy
		if registry then
			proxy=Instance.new("Folder");proxy.Name=name
			proxy:SetAttribute("Id",exit.Id);proxy:SetAttribute("Kind","Extraction");proxy:SetAttribute("Personal",true)
			proxy:SetAttribute("Position",exit.Position);proxy:SetAttribute("Label",exit.Name)
			proxy:SetAttribute("Visibility","Public");proxy:SetAttribute("Enabled",true);proxy.Parent=registry
		end
		local model=Instance.new("Model");model.Name=name -- Exists on this client only.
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
		text.Text=exit.Name.."\n"..caption;text.Parent=label
		local prompt=Instance.new("ProximityPrompt");prompt.Name="Extract";prompt.ActionText="Begin extraction";prompt.ObjectText=exit.Name
		prompt.HoldDuration=0.5;prompt.MaxActivationDistance=10;prompt.Parent=beacon
		prompt.Triggered:Connect(function()package.Action:FireServer("Extract",exit.Id)end)
		model.Parent=workspace
		markers[name]={Id=exit.Id,Round=exit.Round,Position=exit.Position,Model=model,Proxy=proxy}
	end
	local function refresh()
		local d=snapshot
		if not d or d.Phase~="Active" or d.Status~="Active" or player:GetAttribute("SOOSpectating") or player:GetAttribute("ScavengerStatus")~="Active" then clear();return end
		render("PersonalExtraction",d.Extraction,"YOUR EXTRACTION")
		render("GuaranteedExtraction",d.GuaranteedExtraction,"AVAILABLE TO ALL")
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
