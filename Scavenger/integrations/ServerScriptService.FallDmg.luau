-- Script inside ServerScriptService
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Automatically create the RemoteEvent if it doesn't exist yet
local FallDamageEvent = ReplicatedStorage:FindFirstChild("FallDamageEvent")
if not FallDamageEvent then
	FallDamageEvent = Instance.new("RemoteEvent")
	FallDamageEvent.Name = "FallDamageEvent"
	FallDamageEvent.Parent = ReplicatedStorage
end

-- Server Configurations (Should match client)
local MIN_VELOCITY = 67
local MAX_VELOCITY = 150

FallDamageEvent.OnServerEvent:Connect(function(player, fallVelocity)
	if ReplicatedStorage:GetAttribute("GameMode")=="Scavenger" and player:GetAttribute("ScavengerStatus")~="Active" then return end
	if player:GetAttribute("SOOSpectating") then return end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")

	-- Safety checks to ensure player is alive and data is valid
	if not humanoid or humanoid.Health <= 0 then return end
	if type(fallVelocity) ~= "number" or fallVelocity~=fallVelocity or math.abs(fallVelocity)==math.huge or fallVelocity <= MIN_VELOCITY then return end

	-- Apply official server-authoritative damage
	if fallVelocity > MAX_VELOCITY then
		humanoid.Health = 0
	else
		humanoid.Health -= (fallVelocity / 4)
	end
end)
