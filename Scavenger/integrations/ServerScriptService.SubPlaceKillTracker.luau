-- Local playtests must not access the live shared kill leaderboard.
if game:GetService("RunService"):IsStudio() then return end
-- SubPlaceKillTracker (Script)
-- ============================================================
-- PASTE THIS SCRIPT INTO ServerScriptService IN ANY SUB-PLACE
-- It tracks kills and syncs points to the shared OrderedDataStore
-- that the lobby's leaderboard reads from.
-- Fully self-contained — no other modules required.
-- ============================================================

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ServerScriptService = game:GetService("ServerScriptService")

local PointsStore = DataStoreService:GetOrderedDataStore("PlayerPoints")

-- In-memory cache: { [userId] = points }
local cache = {}
local awardedHumanoids = setmetatable({}, { __mode = "k" }) -- [humanoid] = true

-- Retry helper
local function retry(fn, maxAttempts)
	maxAttempts = maxAttempts or 3
	for attempt = 1, maxAttempts do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		if attempt < maxAttempts then
			task.wait(attempt)
		end
		if attempt == maxAttempts then
			return false, result
		end
	end
	return false, "Unknown error"
end

-- Load a player's points from DataStore
local function loadPlayer(player)
	local userId = player.UserId
	local success, result = retry(function()
		return PointsStore:GetAsync(tostring(userId))
	end)
	if success then
		cache[userId] = result or 0
	else
		warn("[SubPlaceKillTracker] Failed to load points for " .. player.Name .. ": " .. tostring(result))
		cache[userId] = 0
	end
end

-- Save a player's points to DataStore
local function savePlayer(player)
	local userId = player.UserId
	local points = cache[userId]
	if points == nil then return end

	local success, err = retry(function()
		PointsStore:SetAsync(tostring(userId), points)
	end)
	if not success then
		warn("[SubPlaceKillTracker] Failed to save points for " .. player.Name .. ": " .. tostring(err))
	end
end

-- Award a kill point to the killer. The optional humanoid prevents double awards
-- when both the Blaster event and a legacy creator tag report the same death.
local function awardKill(killerPlayer, humanoid)
	if humanoid and (humanoid:GetAttribute("SOOSchoolBot") or (humanoid.Parent and humanoid.Parent:GetAttribute("SOOSchoolBot"))) then return end
	if not killerPlayer or not killerPlayer:IsA("Player") then
		return
	end

	if humanoid then
		if awardedHumanoids[humanoid] then
			return
		end
		awardedHumanoids[humanoid] = true
	end

	local userId = killerPlayer.UserId
	if cache[userId] == nil then
		cache[userId] = 0
	end
	cache[userId] = cache[userId] + 1

	-- Save immediately
	local success, err = retry(function()
		PointsStore:SetAsync(tostring(userId), cache[userId])
	end)
	if not success then
		warn("[SubPlaceKillTracker] Failed to save kill point for " .. killerPlayer.Name .. ": " .. tostring(err))
	end
end

-- Set up kill tracking for a character
local function setupCharacter(character)
	local humanoid = character:WaitForChild("Humanoid", 5)
	if not humanoid then return end

	humanoid.Died:Connect(function()
		-- Fallback for systems that use the standard Roblox "creator" kill-credit tag.
		local creator = humanoid:FindFirstChild("creator")
		if creator and creator:IsA("ObjectValue") and creator.Value then
			awardKill(creator.Value, humanoid)
		end
	end)
end

-- This place's Blaster system reports confirmed weapon kills with a BindableEvent
-- instead of writing creator tags, so use the same signal as the TDM scorer.
local blasterFolder = ServerScriptService:FindFirstChild("Blaster")
local blasterEvents = blasterFolder and blasterFolder:FindFirstChild("Events")
local eliminatedEvent = blasterEvents and blasterEvents:FindFirstChild("Eliminated")

if eliminatedEvent and eliminatedEvent:IsA("BindableEvent") then
	eliminatedEvent.Event:Connect(function(killerPlayer, taggedHumanoid)
		if taggedHumanoid and taggedHumanoid:IsA("Humanoid") then
			awardKill(killerPlayer, taggedHumanoid)
		end
	end)
else
	warn("[SubPlaceKillTracker] Blaster Eliminated event not found; falling back to creator tags only.")
end

-- Handle player joining
local function onPlayerAdded(player)
	loadPlayer(player)

	player.CharacterAdded:Connect(function(character)
		setupCharacter(character)
	end)

	-- If character already exists
	if player.Character then
		setupCharacter(player.Character)
	end
end

-- Handle player leaving
local function onPlayerRemoving(player)
	savePlayer(player)
	cache[player.UserId] = nil
end

-- Connect events
Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

-- Handle players already in game
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

-- Auto-save loop every 60 seconds
task.spawn(function()
	while true do
		task.wait(60)
		for userId, points in pairs(cache) do
			local success, err = retry(function()
				PointsStore:SetAsync(tostring(userId), points)
			end)
			if not success then
				warn("[SubPlaceKillTracker] Auto-save failed for userId " .. userId .. ": " .. tostring(err))
			end
		end
	end
end)

print("[SubPlaceKillTracker] Loaded. Kill tracking active.")
