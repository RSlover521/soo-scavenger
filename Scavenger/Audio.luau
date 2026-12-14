local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Audio = {}

Audio.LobbyMusic = {
	SoundId = "rbxassetid://124860694279568", -- Late Summer
	Volume = 0.22,
}
Audio.EffectsVolume = 0.8

local clickId = "rbxassetid://124608769051177"
local tickId = "rbxasset://sounds/volume_slider.ogg"
local landId = "rbxasset://sounds/action_jump_land.mp3"
local cues = {
	Menu = {tickId, 0.30, 1.15, 0.12, 1},
	LootOpen = {landId, 0.36, 0.85, 0.35, 2},
	Pickup = {tickId, 0.4, 1.5, 0.22, 2},
	Equipment = {landId, 0.32, 1.3, 0.25, 2},
	Damage = {"rbxasset://sounds/ouch.ogg", 0.32, 1.05, 0.55, 3},
	ExtractionStart = {tickId, 0.5, 0.9, 0.55, 3},
	ExtractionComplete = {tickId, 0.52, 1.4, 0.7, 4},
	RoundStart = {tickId, 0.5, 1, 0.7, 4},
	RoundComplete = {tickId, 0.48, 0.65, 0.7, 4},
}

local function createSound(parent, name, id)
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = id
	sound.Parent = parent
	return sound
end

local function cueFromUpdate(before, after, lastOpened)
	local container = after.OpenLoot and after.Container
	local opened = after.Status == "Active" and container and container.Id ~= lastOpened
	if before and before.Round == after.Round and after.Status == "Extracted" and before.Status ~= "Extracted" then
		return "ExtractionComplete"
	end
	if before and before.Round == after.Round and before.Phase ~= "Results" and after.Phase == "Results"
		and (before.Status == "Active" or after.Status == "Extracted" or after.Status == "Eliminated") then
		return "RoundComplete"
	end
	if after.Status == "Active" then
		if not before or before.Status ~= "Active" or before.Round ~= after.Round then
			return "RoundStart"
		end
		if after.ExtractUntil and after.ExtractUntil ~= before.ExtractUntil then
			return "ExtractionStart"
		end
		local known = {}
		for _, item in before.Backpack or {} do
			known[item.InstanceId] = true
		end
		for _, item in after.Backpack or {} do
			if not item.Purchased and not known[item.InstanceId] then
				return "Pickup"
			end
		end
	end
	local oldGear = before and before.Equipment and before.Equipment.Equipped
	local newGear = after.Equipment and after.Equipment.Equipped
	if oldGear and newGear and (oldGear.Backpack ~= newGear.Backpack or oldGear.Gear ~= newGear.Gear) then
		return "Equipment"
	end
	if opened then
		return "LootOpen"
	end
end

function Audio.Start(player)
	if SoundService:FindFirstChild("ScavengerAudio") then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "ScavengerAudio"
	folder.Parent = SoundService

	local playerGui = player:WaitForChild("PlayerGui")
	local sounds = {}
	for name, cue in pairs(cues) do
		local id, volume, speed = table.unpack(cue)
		local sound = createSound(folder, name, id)
		sound.Volume = volume * math.clamp(Audio.EffectsVolume, 0, 1)
		sound.PlaybackSpeed = speed
		sounds[name] = sound
	end
	local legacyClick = createSound(folder, "ProjectMenuClick", clickId)
	legacyClick.Volume = sounds.Menu.Volume

	local current, currentPriority, lastStarted = nil, 0, -math.huge
	local lastPlayed = {}
	local function play(name)
		local _, _, _, cooldown, priority = table.unpack(cues[name])
		local now = os.clock()
		if now - (lastPlayed[name] or -math.huge) < cooldown then
			return
		end
		if current and current.Playing then
			if priority <= currentPriority then
				return
			end
			current:Stop()
		elseif priority <= currentPriority and now - lastStarted < 0.08 then
			return
		end

		current = if name == "Menu" and legacyClick.IsLoaded then legacyClick else sounds[name]
		currentPriority, lastStarted, lastPlayed[name] = priority, now, now
		current:Play()
	end

	local boundButtons = setmetatable({}, {__mode = "k"})
	local function bindButton(button)
		if not button:IsA("GuiButton") or boundButtons[button] then
			return
		end
		boundButtons[button] = true
		button.Activated:Connect(function()
			local node = button
			while node and node ~= playerGui do
				if node:GetAttribute("NoClickSound") == true or (node:IsA("ScreenGui") and node.Name == "TouchGui") then
					return
				end
				node = node.Parent
			end
			if node == playerGui then
				play("Menu")
			end
		end)
	end
	playerGui.DescendantAdded:Connect(bindButton)
	for _, descendant in playerGui:GetDescendants() do
		bindButton(descendant)
	end

	if ReplicatedStorage:GetAttribute("GameMode") ~= "Scavenger" then
		return
	end

	local net = ReplicatedStorage:WaitForChild("Scavenger")
	local music = createSound(folder, "LobbyMusic", Audio.LobbyMusic.SoundId)
	local lobbyVolume = math.clamp(Audio.LobbyMusic.Volume, 0, 1)
	music.Looped = true
	music.Volume = lobbyVolume
	local fadeOut = TweenService:Create(music, TweenInfo.new(0.8, Enum.EasingStyle.Linear), {Volume = 0})
	local musicWanted = false
	fadeOut.Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed and not musicWanted then
			music:Stop()
		end
	end)
	local function updateMusic()
		local status = player:GetAttribute("ScavengerStatus")
		local inLobby = status == "Waiting" or status == "Extracted" or status == "Loading"
			or (status == "Eliminated" and net:GetAttribute("Phase") ~= "Active")
		local wanted = inLobby and not player:GetAttribute("SOOSpectating")
			and music.SoundId ~= "" and lobbyVolume > 0
		if wanted == musicWanted then
			return
		end
		musicWanted = wanted
		if wanted then
			fadeOut:Cancel()
			music:Stop()
			music.Volume = lobbyVolume
			music:Play()
		elseif status == "Active" then
			fadeOut:Play()
		else
			music:Stop()
		end
	end

	player:GetAttributeChangedSignal("ScavengerStatus"):Connect(updateMusic)
	player:GetAttributeChangedSignal("SOOSpectating"):Connect(updateMusic)
	net:GetAttributeChangedSignal("Phase"):Connect(updateMusic)
	updateMusic()

	playerGui:GetAttributeChangedSignal("ScavengerInventoryOpen"):Connect(function()
		if playerGui:GetAttribute("ScavengerInventoryOpen") then
			task.defer(play, "Menu")
		end
	end)

	local previous, lastOpened
	net:WaitForChild("Update").OnClientEvent:Connect(function(snapshot)
		local cue = cueFromUpdate(previous, snapshot, lastOpened)
		if not snapshot.Container then
			lastOpened = nil
		elseif snapshot.OpenLoot then
			lastOpened = snapshot.Container.Id
		end
		previous = snapshot
		if cue then
			play(cue)
		end
	end)

	local healthConnection
	local function watchHealth(character)
		if healthConnection then
			healthConnection:Disconnect()
			healthConnection = nil
		end
		local humanoid = character:WaitForChild("Humanoid", 5)
		if not humanoid or player.Character ~= character then
			return
		end
		local oldHealth = humanoid.Health
		healthConnection = humanoid.HealthChanged:Connect(function(health)
			if health > 0 and health < oldHealth and player.Character == character
				and player:GetAttribute("ScavengerStatus") == "Active" then
				play("Damage")
			end
			oldHealth = health
		end)
	end
	player.CharacterAdded:Connect(watchHealth)
	if player.Character then
		task.spawn(watchHealth, player.Character)
	end
end

return Audio
