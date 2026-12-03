local Players = game:GetService("Players")

local function canPlayerDamageHumanoid(player: Player, taggedHumanoid: Humanoid): boolean
	local schoolBot=taggedHumanoid:GetAttribute("SOOSchoolBot") or (taggedHumanoid.Parent and taggedHumanoid.Parent:GetAttribute("SOOSchoolBot"))
	if schoolBot and (game.ReplicatedStorage:GetAttribute("GameMode")~="Scavenger" or not taggedHumanoid.Parent or not taggedHumanoid.Parent:GetAttribute("SchoolBotDamageable")) then return false end
	if game.ReplicatedStorage:GetAttribute("GameMode") == "Scavenger" then
		local round=game.ReplicatedStorage:FindFirstChild("Scavenger")
		if not round or round:GetAttribute("Phase")~="Active" or workspace:GetServerTimeNow()>=(round:GetAttribute("Deadline") or 0) then return false end
		local target=Players:GetPlayerFromCharacter(taggedHumanoid.Parent)
		if player:GetAttribute("ScavengerStatus")~="Active" or (target and target:GetAttribute("ScavengerStatus")~="Active") then return false end
		local boss=taggedHumanoid.Parent
		if boss and boss:GetAttribute("SOOBoss") then
			local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local c=require(game.ReplicatedStorage.Scavenger.Config).Boss
			local marker=workspace.ScavengerMap:FindFirstChild("BossSpawn")
			local home=(marker and marker:IsA("BasePart") and marker.Position or c.SpawnPosition)+Vector3.new(0,3,0)
			if not boss:GetAttribute("BossDamageable") or not root or (root.Position-home).Magnitude>c.TerritoryRadius then return false end
		end
	end
	local target=Players:GetPlayerFromCharacter(taggedHumanoid.Parent)
	if player:GetAttribute("SOOSpectating") or (target and target:GetAttribute("SOOSpectating")) then return false end
	if game.ReplicatedStorage:GetAttribute("GameMode") ~= "Scavenger" and player:GetAttribute("ClassicStatus") ~= nil then
		if player:GetAttribute("ClassicStatus") ~= "Active" or game.ReplicatedStorage.TDM:GetAttribute("Phase") ~= "Active" or (target and target:GetAttribute("ClassicStatus") ~= "Active") then return false end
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
