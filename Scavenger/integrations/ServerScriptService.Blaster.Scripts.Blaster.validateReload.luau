local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Constants = require(ReplicatedStorage.Blaster.Constants)

local function validateReload(player: Player, blaster: Tool): boolean
	if player:GetAttribute("SOOSpectating") then return false end
	local character = player.Character
	if not character then
		return false
	end

	if blaster.Parent ~= character then
		return false
	end

	if blaster:GetAttribute(Constants.RELOADING_ATTRIBUTE) then
		return false
	end
	if ReplicatedStorage:GetAttribute("GameMode")=="Scavenger" then
		local service=require(game:GetService("ServerScriptService").Scavenger.Service)
		if player:GetAttribute("ScavengerStatus")~="Active" or service.ReserveAmmo(player,blaster.Name)<=0 then return false end
		local ammo=blaster:GetAttribute(Constants.AMMO_ATTRIBUTE)
		if type(ammo)~="number" or ammo>=blaster:GetAttribute(Constants.MAGAZINE_SIZE_ATTRIBUTE) then return false end
	end

	return true
end

return validateReload
