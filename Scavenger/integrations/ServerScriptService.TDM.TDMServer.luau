if game:GetService("ReplicatedStorage"):GetAttribute("GameMode") == "Scavenger" then return end
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local TeleportService = game:GetService("TeleportService")

local tdmRemotes = ReplicatedStorage.TDM
local updateScoresRemote = tdmRemotes.UpdateScores
local roundEndRemote = tdmRemotes.RoundEnd
local roundStartRemote = tdmRemotes.RoundStart
local killFeedRemote = tdmRemotes.KillFeed
local teamJoinFeedRemote = tdmRemotes.TeamJoinFeed
local selectTeamRemote = tdmRemotes.SelectTeam
local leaveRoomRemote = tdmRemotes.LeaveRoom
local firstPersonEvent = ReplicatedStorage:WaitForChild("FirstPersonEvent")

local blasterEvents = ServerScriptService.Blaster.Events
local eliminatedEvent = blasterEvents.Eliminated
local roundPhaseEvent = ServerScriptService.Shop.RoundPhase

-- Placeholder place ID for teleporting back to the main game
-- Replace this with your actual main game place ID
local MAIN_GAME_PLACE_ID = 131140113742026

local ROUND_TIME = 600 -- 10 minutes in seconds
local INTERMISSION_TIME = 5
local RESULTS_TIME = 10
local RESPAWN_DELAY = 5

local blueScore = 0
local redScore = 0
local timeRemaining = ROUND_TIME
local roundActive = false

local WAITING_POSITION = Vector3.new(-0.842, 125, 84.499) -- Above the floating platform

local function moveToWaitingArea(character)
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if hrp then
		hrp.CFrame = CFrame.new(WAITING_POSITION)
	end

	-- Make the character semi-transparent (ghost-like)
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			part.Transparency = 0.7
		elseif part:IsA("Decal") then
			part.Transparency = 0.7
		end
	end
end

local function broadcastScores()
	updateScoresRemote:FireAllClients(blueScore, redScore, timeRemaining)
end

local function assignTeam(player: Player, teamName: string, isSwitch: boolean)
	local team = game:GetService("Teams"):FindFirstChild(teamName)
	if not team then return end

	player.Team = team
	player.Neutral = false

	-- Notify all clients about the team join
	teamJoinFeedRemote:FireAllClients(player.Name, team.Name, team.TeamColor.Color)

	if isSwitch then
		-- Kill the current character so the player sees a death before respawning
		local character = player.Character
		if character then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.Health > 0 then
				humanoid.Health = 0
			end
		end
		-- The existing Died handler in CharacterAdded will respawn after RESPAWN_DELAY
	else
		-- First team pick: instant teleport to the team's spawn point
		local character = player.Character
		if character then
			local spawnName = teamName .. "Spawn"
			local spawnLocation = workspace:FindFirstChild(spawnName)
			local hrp = character:FindFirstChild("HumanoidRootPart")
			if spawnLocation and hrp then
				hrp.CFrame = spawnLocation.CFrame + Vector3.new(0, 3, 0)
			end
			-- Reset ghost transparency from waiting area
			for _, part in character:GetDescendants() do
				if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
					part.Transparency = 0
				elseif part:IsA("Decal") then
					part.Transparency = 0
				end
			end
			-- Connect Died handler so team switches can respawn this character
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.Died:Connect(function()
					task.wait(RESPAWN_DELAY)
					if player.Parent then
						player:LoadCharacter()
					end
				end)
			end
			-- Fire first person event to trigger weapon auto-equip
			task.delay(1, function()
				if player.Parent then
					firstPersonEvent:FireClient(player)
				end
			end)
		end
	end
end

local function onPlayerAdded(player: Player)
	-- Start neutral until they pick a team
	player.Neutral = true
	player.Team = nil

	-- Initialize kill/death attributes
	player:SetAttribute("Kills", 0)
	player:SetAttribute("Deaths", 0)

	-- When character loads, handle based on team status
	-- (Connect BEFORE LoadCharacter so the event isn't missed)
	player.CharacterAdded:Connect(function(character)
		if not player.Team or player.Neutral then
			-- No team yet — move to the floating waiting area
			task.defer(function()
				moveToWaitingArea(character)
			end)
		else
			-- Has a team — normal respawn with death handler
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.Died:Connect(function()
					task.wait(RESPAWN_DELAY)
					if player.Parent then
						player:LoadCharacter()
					end
				end)
			end
			-- Fire first person event to trigger weapon auto-equip on respawn
			task.delay(1, function()
				if player.Parent and character.Parent then
					firstPersonEvent:FireClient(player)
				end
			end)
		end
	end)

	-- Manually load character since CharacterAutoLoads is disabled
	-- (Must be after CharacterAdded connect so the event is caught)
	player:LoadCharacter()
end

-- Handle team selection from client
selectTeamRemote.OnServerEvent:Connect(function(player: Player, teamName: string)
	if typeof(teamName) ~= "string" then return end
	if teamName ~= "Blue" and teamName ~= "Red" then return end

	-- Determine if this is a team switch (player already on a team) or first pick
	local isSwitch = player.Team ~= nil and not player.Neutral

	-- Reset kills/deaths when switching teams (previous kills helped the wrong team)
	if isSwitch then
		player:SetAttribute("Kills", 0)
		player:SetAttribute("Deaths", 0)
	end

	assignTeam(player, teamName, isSwitch)
end)

-- Listen to the Blaster Eliminated event to track kills
eliminatedEvent.Event:Connect(function(killerPlayer: Player, taggedHumanoid: Humanoid, damage: number)
	if not roundActive then return end

	local victimCharacter = taggedHumanoid.Parent
	local victimPlayer = Players:GetPlayerFromCharacter(victimCharacter)

	-- Track per-player kills and deaths
	if killerPlayer and killerPlayer.Parent then
		killerPlayer:SetAttribute("Kills", (killerPlayer:GetAttribute("Kills") or 0) + 1)
	end
	if victimPlayer and victimPlayer.Parent then
		victimPlayer:SetAttribute("Deaths", (victimPlayer:GetAttribute("Deaths") or 0) + 1)
	end

	-- Award point to the killer's team
	if killerPlayer and killerPlayer.Team then
		local teamName = killerPlayer.Team.Name
		if teamName == "Blue" then
			blueScore += 1
		elseif teamName == "Red" then
			redScore += 1
		end

		-- Fire kill feed to all clients
		local killerColor = killerPlayer.Team.TeamColor.Color
		killFeedRemote:FireAllClients(killerPlayer.Name, if victimPlayer then victimPlayer.Name else "???", killerColor)

		broadcastScores()
	end
end)

-- Round flow
local function runIntermission()
	for i = INTERMISSION_TIME, 1, -1 do
		timeRemaining = -i -- Negative signals intermission
		broadcastScores()
		task.wait(1)
	end
end

local function runRound()
	blueScore = 0
	redScore = 0
	roundActive = true
	timeRemaining = ROUND_TIME
	roundPhaseEvent:Fire("start")

	-- Reset per-player kills and deaths for the new round
	for _, player in Players:GetPlayers() do
		player:SetAttribute("Kills", 0)
		player:SetAttribute("Deaths", 0)
	end

	-- Signal round start
	roundStartRemote:FireAllClients()
	broadcastScores()

	-- Countdown
	for i = ROUND_TIME, 1, -1 do
		timeRemaining = i
		broadcastScores()
		task.wait(1)
	end

	roundActive = false
end

local function runResults()
	local winner = "Tie"
	if blueScore > redScore then
		winner = "Blue"
	elseif redScore > blueScore then
		winner = "Red"
	end

	roundEndRemote:FireAllClients(winner, blueScore, redScore)
	roundPhaseEvent:Fire("end")

	task.wait(RESULTS_TIME)

	-- Respawn all players who are on a team (after they've seen the results)
	for _, player in Players:GetPlayers() do
		if player.Team and not player.Neutral and player.Parent then
			player:LoadCharacter()
		end
	end
end

local function gameLoop()
	while true do
		runIntermission()
		runRound()
		runResults()
	end
end

-- Handle Leave Room (teleport back to main game)
leaveRoomRemote.OnServerEvent:Connect(function(player: Player)
	if MAIN_GAME_PLACE_ID == 0 then
		warn("LeaveRoom: MAIN_GAME_PLACE_ID is not set. Replace the placeholder with your actual place ID.")
		return
	end
	TeleportService:Teleport(MAIN_GAME_PLACE_ID, player)
end)

-- Initialize
local function initialize()
	-- Disable auto character loading to prevent double-respawn bug
	Players.CharacterAutoLoads = false

	-- Handle existing players
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end

	-- Handle new players
	Players.PlayerAdded:Connect(onPlayerAdded)

	-- Clean up attributes when a player leaves
	Players.PlayerRemoving:Connect(function(player)
		player:SetAttribute("Kills", nil)
		player:SetAttribute("Deaths", nil)
	end)

	-- Start the game loop
	task.spawn(gameLoop)
end

initialize()
