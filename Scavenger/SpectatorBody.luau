-- Server-only presentation for the existing managers' SOOSpectating state.
-- The detached spectator camera never needs a physical ghost character.
local Body={}
local sessions={}

function Body.Clear(player)
	local session=sessions[player];if not session then return end
	sessions[player]=nil
	if session.Connection then session.Connection:Disconnect() end
	for instance,properties in pairs(session.Saved) do
		if instance.Parent then
			for property,value in pairs(properties) do instance[property]=value end
		end
	end
end

function Body.Set(player,enabled)
	local ch=player.Character;local previous=sessions[player]
	if previous and previous.Character~=ch then Body.Clear(player);previous=nil end
	if not enabled then Body.Clear(player);return end
	if not ch or previous then return end
	local session={Character=ch,Saved={}};sessions[player]=session
	local function change(instance,properties)
		local saved=session.Saved[instance]
		if not saved then saved={};session.Saved[instance]=saved end
		for property,value in pairs(properties) do
			if saved[property]==nil then saved[property]=instance[property] end
			instance[property]=value
		end
	end
	local function hide(instance)
		if instance:IsA("BasePart") then
			change(instance,{Transparency=1,CanCollide=false,CanTouch=false,CanQuery=false,CastShadow=false})
			if instance.Name=="HumanoidRootPart" then
				change(instance,{Anchored=true})
				instance.AssemblyLinearVelocity=Vector3.zero;instance.AssemblyAngularVelocity=Vector3.zero
			end
		elseif instance:IsA("Decal") or instance:IsA("Texture") then change(instance,{Transparency=1})
		elseif instance:IsA("ParticleEmitter") or instance:IsA("Trail") or instance:IsA("Beam") or instance:IsA("Light") or
			instance:IsA("BillboardGui") or instance:IsA("SurfaceGui") or instance:IsA("Highlight") or instance:IsA("ProximityPrompt") then
			change(instance,{Enabled=false})
		elseif instance:IsA("Sound") then change(instance,{Volume=0})
		elseif instance:IsA("Tool") then change(instance,{Enabled=false})
		elseif instance:IsA("Humanoid") then
			change(instance,{AutoRotate=false,WalkSpeed=0,JumpPower=0,JumpHeight=0,NameDisplayDistance=0,HealthDisplayDistance=0})
			instance:UnequipTools()
		end
	end
	for _,instance in ipairs(ch:GetDescendants()) do hide(instance) end
	-- Accessories and equipped tools can arrive after CharacterAdded.
	session.Connection=ch.DescendantAdded:Connect(hide)
end

return Body
