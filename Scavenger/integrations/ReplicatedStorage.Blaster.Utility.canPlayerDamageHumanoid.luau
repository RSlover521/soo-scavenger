local Players = game:GetService("Players")

local function canPlayerDamageHumanoid(player: Player, taggedHumanoid: Humanoid): boolean
	if game.ReplicatedStorage:GetAttribute("GameMode") == "Scavenger" then
		local round=game.ReplicatedStorage:FindFirstChild("Scavenger")
		if not round or round:GetAttribute("Phase")~="Active" or workspace:GetServerTimeNow()>=(round:GetAttribute("Deadline") or 0) then return false end
		local target=Players:GetPlayerFromCharacter(taggedHumanoid.Parent)
		if player:GetAttribute("ScavengerStatus")~="Active" or (target and target:GetAttribute("ScavengerStatus")~="Active") then return false end
	end
	-- If the humanoid is already dead, no need to apply more damage
	if taggedHumanoid.Health <= 0 then
		return false
	end

	local taggedCharacter = taggedHumanoid.Parent
	local taggedPlayer = Players:GetPlayerFromCharacter(taggedCharacter)
	-- If the player tagged a non-player humanoid then allow damage
	if not taggedPlayer then
		return true
	end

	if player.Neutral or taggedPlayer.Neutral then
		-- If either player is neutral (i.e. not on a team) then allow damage
		return true
	else
		-- Only allow damage if the players are not on the same team
		return player.Team ~= taggedPlayer.Team
	end
end

return canPlayerDamageHumanoid
