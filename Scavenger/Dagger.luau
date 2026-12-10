local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPack = game:GetService("StarterPack")

local blaster = ReplicatedStorage.Blaster
local constants = require(blaster.Constants)
local canDamage = require(blaster.Utility.canPlayerDamageHumanoid)
local events = ServerScriptService.Blaster.Events
local pistol = StarterPack.Deagle

local DAMAGE_SCALE = 0.30
local COOLDOWN = 0.65
local REACH = 5
local SWEEP_RADIUS = 0.65

local Dagger = {}

local function part(class, name, size, color, material)
	local result = Instance.new(class)
	result.Name = name
	result.Size = size
	result.Color = color
	result.Material = material
	result.Massless = true
	result.CanCollide = false
	result.CanTouch = false
	result.CanQuery = false
	return result
end

local function mount(tool, handle, piece, offset)
	piece.CFrame = handle.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = piece
	weld.Parent = piece
	piece.Parent = tool
end

local function makeTool()
	local tool = Instance.new("Tool")
	tool.Name = "Dagger"
	tool.ToolTip = "Dagger · Melee"
	tool.CanBeDropped = false
	tool:SetAttribute("SOODagger", true)
	local handle = part("Part", "Handle", Vector3.new(0.25, 0.65, 0.27), Color3.fromRGB(39, 39, 45), Enum.Material.SmoothPlastic)
	handle.Parent = tool
	mount(tool, handle, part("Part", "Guard", Vector3.new(0.67, 0.12, 0.23), Color3.fromRGB(79, 85, 93), Enum.Material.Metal), CFrame.new(0, 0.38, 0))
	local steel = Color3.fromRGB(177, 203, 217)
	mount(tool, handle, part("Part", "Blade", Vector3.new(0.38, 0.94, 0.11), steel, Enum.Material.Metal), CFrame.new(0, 0.88, 0))
	mount(tool, handle, part("WedgePart", "Tip", Vector3.new(0.11, 0.42, 0.38), steel, Enum.Material.Metal), CFrame.new(0, 1.55, 0) * CFrame.Angles(0, math.pi / 2, 0))
	return tool
end

local function feedback(tool, target)
	local animation = Instance.new("StringValue")
	animation.Name = "toolanim"
	animation.Value = "Slash"
	animation.Parent = tool
	task.delay(0.25, function() animation:Destroy() end)
	if not target then return end

	local flash = Instance.new("Highlight")
	flash.Name = "DaggerHit"
	flash.Adornee = target
	flash.DepthMode = Enum.HighlightDepthMode.Occluded
	flash.FillColor = Color3.fromRGB(255, 208, 120)
	flash.FillTransparency = 0.45
	flash.OutlineTransparency = 1
	flash.Parent = target
	task.delay(0.15, function() flash:Destroy() end)
end

local function findTarget(character, root)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {character}
	params.IgnoreWater = true
	local origin = root.Position
	local forward = root.CFrame.LookVector
	local hit = workspace:Spherecast(origin, SWEEP_RADIUS, forward * (REACH - SWEEP_RADIUS), params)
	-- A centered ray can still reach an opponent already touching the sweep.
	if not hit then hit = workspace:Raycast(origin, forward * REACH, params) end
	if not hit then return nil end
	local target = hit.Instance:FindFirstAncestorOfClass("Model")
	local humanoid = target and target:FindFirstChildOfClass("Humanoid")
	if not humanoid or (hit.Position - origin).Magnitude > REACH then return nil end

	-- A shape cast ignores parts already overlapping its starting volume.
	local cover = workspace:Raycast(origin, hit.Position - origin, params)
	if cover and not cover.Instance:IsDescendantOf(target) then return nil end
	return humanoid
end

local function applyDamage(player, humanoid, damage)
	local target = humanoid.Parent
	if humanoid:GetAttribute("SOOSchoolBot") or target:GetAttribute("SOOSchoolBot") then
		return require(script.Parent.SchoolBotService).ApplyPlayerDamage(player, humanoid, damage)
	end
	if target:GetAttribute("SOOBoss") then
		if not require(script.Parent.BossService).ApplyPlayerDamage(player, humanoid, damage) then return false end
	else
		local before = humanoid.Health
		humanoid:TakeDamage(damage)
		if humanoid.Health >= before then return false end
	end

	events.Tagged:Fire(player, humanoid, damage)
	if humanoid.Health <= 0 then events.Eliminated:Fire(player, humanoid, damage) end
	return true
end

function Dagger.Give(player, backpack, active)
	local character = player.Character
	if backpack:FindFirstChild("Dagger") or (character and character:FindFirstChild("Dagger")) then return end

	local tool = makeTool()
	local nextSwing = 0
	tool.Activated:Connect(function()
		local wielder = player.Character
		if not wielder or tool.Parent ~= wielder or player:GetAttribute("SOOSpectating") then return end
		local root = active(player)
		if not root then return end
		local now = workspace:GetServerTimeNow()
		if now < nextSwing then return end
		nextSwing = now + COOLDOWN

		local humanoid = findTarget(wielder, root)
		local damage = pistol:GetAttribute(constants.DAMAGE_ATTRIBUTE)
		local target = humanoid and humanoid.Parent
		if target and canDamage(player, humanoid) and type(damage) == "number" and damage > 0 and damage < math.huge
			and applyDamage(player, humanoid, damage * DAMAGE_SCALE) then
			feedback(tool, target)
		else
			feedback(tool)
		end
	end)
	tool.Parent = backpack
end

return Dagger
