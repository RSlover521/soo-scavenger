local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Constants = require(ReplicatedStorage.Blaster.Constants)

local TIMESTAMP_BUFFER_CONSTANT = 1
local POSITION_BUFFER_CONSTANT = 5
local POSITION_BUFFER_FACTOR = 0.4

local function validateShot(player: Player, timestamp: number, blaster: Tool, origin: CFrame): boolean
	if ReplicatedStorage:GetAttribute("GameMode") == "Scavenger" then
		local round=ReplicatedStorage:FindFirstChild("Scavenger")
		if player:GetAttribute("ScavengerStatus")~="Active" or not round or round:GetAttribute("Phase")~="Active" or Workspace:GetServerTimeNow()>=(round:GetAttribute("Deadline") or 0) then return false end
	end
	if player:GetAttribute("SOOSpectating") then return false end
	if ReplicatedStorage:GetAttribute("GameMode") ~= "Scavenger" and player:GetAttribute("ClassicStatus") ~= nil then
		if player:GetAttribute("ClassicStatus") ~= "Active" or ReplicatedStorage.TDM:GetAttribute("Phase") ~= "Active" then return false end
	end
	-- Validate timestamp
	local now = Workspace:GetServerTimeNow()
	if timestamp > now then
		return false
	end
	if timestamp < now - TIMESTAMP_BUFFER_CONSTANT then
		return false
	end

	-- Make sure the character exists, is alive, and has a PrimaryPart
	local character = player.Character
	if not character then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return false
	end
	if humanoid.Health <= 0 then
		return false
	end
	local primaryPart = character.PrimaryPart
	if not primaryPart then
		return false
	end

	-- Make sure the blaster is equipped
	if blaster.Parent ~= character then
		return false
	end

	-- Make sure the blaster is not being reloaded
	local isReloading = blaster:GetAttribute(Constants.RELOADING_ATTRIBUTE)
	if isReloading then
		return false
	end

	-- Make sure the blaster has enough ammo
	local ammo = blaster:GetAttribute(Constants.AMMO_ATTRIBUTE)
	if type(ammo) ~= "number" or ammo <= 0 then
		return false
	end

	-- Make sure the origin position is within a reasonable distance from the character
	local distance = (primaryPart.Position - origin.Position).Magnitude
	local maxDistance = POSITION_BUFFER_CONSTANT + primaryPart.AssemblyLinearVelocity.Magnitude * POSITION_BUFFER_FACTOR
	if distance > maxDistance then
		return false
	end

	return true
end

return validateShot
