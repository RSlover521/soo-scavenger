--!nonstrict
-- Roblox character sound script (MODIFIED FOR DISCRETE FOOTSTEPS, PER-MATERIAL VOLUME, & ZERO-DELAY RANDOM DEATH SOUNDS)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local AtomicBinding = require(script:WaitForChild("AtomicBinding"))

type Playable = Sound | AudioPlayer

-- ================================================================= --
-- 🛠️ YOUR CUSTOM CONFIGURATION SECTION 🛠️

-- 1. Paste your sound IDs here, categorized by material with custom volumes:
local MATERIAL_FOOTSTEPS = {
	-- 🌿 Grass terrain/parts
	[Enum.Material.Grass] = {
		Volume = 0.25, -- 🔊 Custom volume for grass
		Sounds = {
			"rbxassetid://116698197445510",
			"rbxassetid://79434383593642",
			"rbxassetid://136540902333100",
		}
	},

	-- 🪵 Wood parts
	[Enum.Material.Wood] = {
		Volume = 0.5, -- 🔊 Custom volume for wood (maybe it needs to be slightly louder)
		Sounds = {
			"rbxassetid://113047333454991",
			"rbxassetid://85126119689435",
			"rbxassetid://102988886211824",
			"rbxassetid://94062495821515",
			"rbxassetid://128935866200567",
			"rbxassetid://108354168043410",
		}
	},

	-- 🧱 Fallback configuration for any other material (Concrete, Plastic, etc.)
	Default = {
		Volume = 0.13, -- 🔊 Fallback volume for unconfigured materials
		Sounds = {
			"rbxassetid://82281185594271",
			"rbxassetid://94065383189090",
			"rbxassetid://88116846528754",
			"rbxassetid://105256692786503",
			"rbxassetid://98005417195600",
			"rbxassetid://87438598354778",
		}
	}
}

-- 2. Paste your random death sounds here! (The script picks one randomly)
local DEATH_SOUNDS = {
	"rbxassetid://96820696587317", -- Your original death sound
	"rbxassetid://85608772153770",
	"rbxassetid://108288534317128",
	"rbxassetid://83907600492722",
	"rbxassetid://126847210091114",
	"rbxassetid://115568248532185",
	"rbxassetid://89932162343069",
	"rbxassetid://98087800686714",
	"rbxassetid://125672663635864",
	"rbxassetid://112433118298503",
	"rbxassetid://79068787270695",
}

-- 3. Customize how your footsteps sound and feel:
local MIN_STEP_INTERVAL = 0.32  -- ⏱️ Fastest time between steps (sprinting).
local MAX_STEP_INTERVAL = 0.65  -- ⏱️ Slowest time between steps (walking).
local STEP_SPEED_SCALE  = 5.6   -- 📐 Pacing scale (Lower = faster overall).
local SPEED_SENSITIVITY = 0.5  -- 🎵 How much velocity affects the pitch/speed.
-- ================================================================= --

local function loadFlag(flag: string)
	local success, result = pcall(function()
		return UserSettings():IsUserFeatureEnabled(flag)
	end)
	return success and result
end

local FFlagUserSoundsUseRelativeVelocity = loadFlag('UserSoundsUseRelativeVelocity2')
local FFlagUserNewCharacterSoundsApi = loadFlag('UserNewCharacterSoundsApi3')
local FFlagUserFixCharSoundsEmitters = loadFlag('UserFixCharSoundsEmitters')
local FFlagUserFixCharSoundsEmitterRootPart = loadFlag('UserFixCharSoundsEmitterRootPart')

local fallbackDeath = "rbxasset://sounds/ouch.ogg"

local SOUND_DATA : { [string]: {[string]: any}} = {
	Climbing = { SoundId = "rbxasset://sounds/action_footsteps_plastic.mp3", Looped = true, },
	Died = { SoundId = fallbackDeath, },
	FreeFalling = { SoundId = "rbxasset://sounds/action_falling.ogg", Looped = true, },
	GettingUp = { SoundId = "rbxasset://sounds/action_get_up.mp3", },
	Jumping = { SoundId = "", },
	Landing = { SoundId = "", },
	Splash = { SoundId = "rbxasset://sounds/impact_water.mp3", },
	Swimming = { SoundId = "rbxasset://sounds/action_swim.mp3", Looped = true, Pitch = 1.6, },
}

local AUDIOPLAYER_DATA : { [string]: {[string]: any}} = {
	Climbing = { AssetId = "rbxasset://sounds/action_footsteps_plastic.mp3", Looping = true, },
	Died = { Asset = fallbackDeath, },
	FreeFalling = { AssetId = "rbxasset://sounds/action_falling.ogg", Looping = true, },
	GettingUp = { AssetId = "rbxasset://sounds/action_get_up.mp3", },
	Jumping = { AssetId = "rbxasset://sounds/action_jump.mp3", },
	Landing = { AssetId = "", },
	Splash = { AssetId = "rbxasset://sounds/impact_water.mp3", },
	Swimming = { AssetId = "rbxasset://sounds/action_swim.mp3", Looping = true, PlaybackSpeed = 1.6, },
}

local function map(x: number, inMin: number, inMax: number, outMin: number, outMax: number): number
	return (x - inMin)*(outMax - outMin)/(inMax - inMin) + outMin
end

local function getRelativeVelocity(cm, velocity)
	if not cm then return velocity end
	local activeSensor = cm.ActiveController and
		((cm.ActiveController:IsA("GroundController") and cm.GroundSensor) or
			(cm.ActiveController:IsA("ClimbController") and cm.ClimbSensor))
	if activeSensor and activeSensor.SensedPart then
		local platformVelocity = activeSensor.SensedPart:GetVelocityAtPosition(cm.RootPart.Position)
		return velocity - platformVelocity
	end
	return velocity
end

local function playSound(sound: Playable, continue: boolean?)
	if not continue then
		(sound :: any).TimePosition = 0
	end
	if FFlagUserNewCharacterSoundsApi and sound:IsA("AudioPlayer") then
		sound:Play()
	else
		(sound :: Sound).Playing = true
	end
end

local function stopSound(sound: Playable)
	if FFlagUserNewCharacterSoundsApi and sound:IsA("AudioPlayer") then
		sound:Stop()
	else
		(sound :: Sound).Playing = false
	end
end

local function playSoundIf(sound: Playable, condition: boolean)
	if FFlagUserNewCharacterSoundsApi and sound:IsA("AudioPlayer") then
		if (sound.IsPlaying and not condition) then
			sound:Stop()
		elseif (not sound.IsPlaying and condition) then
			sound:Play()
		end
	else
		(sound :: Sound).Playing = condition
	end
end

local function setSoundLooped(sound: Playable, isLooped: boolean)
	if FFlagUserNewCharacterSoundsApi and sound:IsA("AudioPlayer") then
		sound.Looping = isLooped
	else
		(sound :: Sound).Looped = isLooped
	end
end

local function shallowCopy(t)
	local out = {}
	for k, v in pairs(t) do
		out[k] = v
	end
	return out
end

local function randomReadySound(pool: {Playable}): Playable?
	local count = #pool
	if count == 0 then return nil end
	local first = math.random(1, count)
	for offset = 0, count - 1 do
		local sound = pool[(first + offset - 1) % count + 1]
		if sound:IsA("Sound") and sound.IsLoaded then return sound end
		if sound:IsA("AudioPlayer") and sound.IsReady then return sound end
	end
	return nil
end

local function initializeSoundSystem(instances: { [string]: Instance })
	local humanoid = instances.humanoid
	local rootPart = instances.rootPart
	local audioEmitter = nil
	local cm = nil
	if FFlagUserSoundsUseRelativeVelocity then
		local character = humanoid.Parent
		cm = character:FindFirstChild('ControllerManager')
	end

	local sounds: {[string]: Playable} = {}
	local customStepSounds = {}
	local deathSoundPool = {}

	-- 1. Initialize Default Sounds
	if FFlagUserNewCharacterSoundsApi and SoundService.CharacterSoundsUseNewApi == Enum.RolloutState.Enabled then
		local humanoidRootPart = if FFlagUserFixCharSoundsEmitters then (humanoid.RootPart or humanoid.Parent) else humanoid.RootPart
		local curve = {}
		local i : number = 5
		local step : number = 1.25
		while i < 150 do
			curve[i] = 5 / i;
			i *= step;
		end
		curve[150] = 0
		audioEmitter = Instance.new("AudioEmitter", humanoidRootPart)
		audioEmitter.Name = "RbxCharacterSoundsEmitter"
		audioEmitter:SetDistanceAttenuation(curve)

		for name: string, props: {[string]: any} in pairs(AUDIOPLAYER_DATA) do
			local sound = Instance.new("AudioPlayer")
			local audioPlayerWire: Wire = Instance.new("Wire")
			sound.Name = name
			audioPlayerWire.Name = name .. "Wire"
			sound.Archivable = false
			sound.Volume = 0.65
			for propName, propValue: any in pairs(props) do
				(sound :: any)[propName] = propValue
			end
			sound.Parent = rootPart
			audioPlayerWire.Parent = sound
			audioPlayerWire.SourceInstance = sound
			audioPlayerWire.TargetInstance = audioEmitter
			sounds[name] = sound
		end

		-- Pre-load Custom Death Sounds (New API)
		for index, soundId in ipairs(DEATH_SOUNDS) do
			local dSound = Instance.new("AudioPlayer")
			local dWire = Instance.new("Wire")
			dSound.Name = "RandomDeath" .. index
			dWire.Name = dSound.Name .. "Wire"
			dSound.Asset = soundId
			dSound.Volume = 0.65
			dSound.Parent = rootPart
			dWire.Parent = dSound
			dWire.SourceInstance = dSound
			dWire.TargetInstance = audioEmitter
			table.insert(deathSoundPool, dSound)
		end
	else
		for name: string, props: {[string]: any} in pairs(SOUND_DATA) do
			local sound = Instance.new("Sound")
			sound.Name = name
			sound.Archivable = false
			sound.RollOffMinDistance = 5
			sound.RollOffMaxDistance = 150
			sound.Volume = 0.65
			for propName, propValue: any in pairs(props) do
				(sound :: any)[propName] = propValue
			end
			sound.Parent = rootPart
			sounds[name] = sound
		end

		-- Pre-load Custom Death Sounds (Old API)
		for index, soundId in ipairs(DEATH_SOUNDS) do
			local dSound = Instance.new("Sound")
			dSound.Name = "RandomDeath" .. index
			dSound.SoundId = soundId
			dSound.Volume = 0.65
			dSound.Parent = rootPart
			table.insert(deathSoundPool, dSound)
		end
	end

	-- 2. Initialize Custom Discrete Step Sounds (By Material with Per-Material Volume parsing)
	local fallbackStep = Instance.new("Sound")
	fallbackStep.Name = "FallbackFootstep"
	fallbackStep.SoundId = "rbxasset://sounds/action_footsteps_plastic.mp3"
	fallbackStep.PlaybackRegionsEnabled = true
	fallbackStep.PlaybackRegion = NumberRange.new(0, 0.24)
	fallbackStep.RollOffMinDistance = 5
	fallbackStep.RollOffMaxDistance = 100
	fallbackStep.Parent = rootPart
	local lastStep: Sound? = nil

	for materialKey, config in pairs(MATERIAL_FOOTSTEPS) do
		customStepSounds[materialKey] = {
			Volume = config.Volume or 0.25,
			Pool = {}
		}
		for index, soundId in ipairs(config.Sounds) do
			local stepSound = Instance.new("Sound")
			stepSound.Name = tostring(materialKey) .. "Step" .. index
			stepSound.SoundId = soundId
			stepSound.Volume = config.Volume or 0.25
			stepSound.RollOffMinDistance = 5
			stepSound.RollOffMaxDistance = 100
			stepSound.Parent = rootPart
			table.insert(customStepSounds[materialKey].Pool, stepSound)
		end
	end

	local playingLoopedSounds: {[Playable]: boolean?} = {}

	local function stopPlayingLoopedSounds(except: Playable?)
		except = except or nil
		for sound in pairs(shallowCopy(playingLoopedSounds)) do
			if sound ~= except then
				stopSound(sound)
				playingLoopedSounds[sound] = nil
			end
		end
	end

	local stateTransitions: {[Enum.HumanoidStateType]: () -> ()} = {
		[Enum.HumanoidStateType.FallingDown] = function() stopPlayingLoopedSounds() end,
		[Enum.HumanoidStateType.GettingUp] = function() stopPlayingLoopedSounds() playSound(sounds.GettingUp) end,
		[Enum.HumanoidStateType.Jumping] = function() stopPlayingLoopedSounds() playSound(sounds.Jumping) end,
		[Enum.HumanoidStateType.Swimming] = function()
			local verticalSpeed = math.abs(rootPart.AssemblyLinearVelocity.Y)
			if verticalSpeed > 0.1 then
				(sounds.Splash :: any).Volume = math.clamp(map(verticalSpeed, 100, 350, 0.28, 1), 0, 1)
				playSound(sounds.Splash)
			end
			stopPlayingLoopedSounds(sounds.Swimming)
			playSound(sounds.Swimming, true)
			playingLoopedSounds[sounds.Swimming] = true
		end,
		[Enum.HumanoidStateType.Freefall] = function()
			(sounds.FreeFalling :: any).Volume = 0
			stopPlayingLoopedSounds(sounds.FreeFalling)
			setSoundLooped(sounds.FreeFalling, true)
			if sounds.FreeFalling:IsA("Sound") then
				sounds.FreeFalling.PlaybackRegionsEnabled = true
			end
			(sounds.FreeFalling :: any).LoopRegion = NumberRange.new(2, 9)
			playSound(sounds.FreeFalling)
			playingLoopedSounds[sounds.FreeFalling] = true
		end,
		[Enum.HumanoidStateType.Landed] = function()
			stopPlayingLoopedSounds()
			local verticalSpeed = math.abs(rootPart.AssemblyLinearVelocity.Y)
			if verticalSpeed > 75 then
				(sounds.Landing :: any).Volume = math.clamp(map(verticalSpeed, 50, 100, 0, 1), 0, 1)
				playSound(sounds.Landing)
			end
		end,
		[Enum.HumanoidStateType.Running] = function() stopPlayingLoopedSounds() end,
		[Enum.HumanoidStateType.Climbing] = function()
			local sound = sounds.Climbing
			local partVelocity = rootPart.AssemblyLinearVelocity
			local velocity = if FFlagUserSoundsUseRelativeVelocity then getRelativeVelocity(cm, partVelocity) else partVelocity
			if math.abs(velocity.Y) > 0.1 then
				playSound(sound, true)
				stopPlayingLoopedSounds(sound)
			else
				stopPlayingLoopedSounds()
			end
			playingLoopedSounds[sound] = true
		end,
		[Enum.HumanoidStateType.Seated] = function() stopPlayingLoopedSounds() end,

		[Enum.HumanoidStateType.Dead] = function()
			stopPlayingLoopedSounds()
			if lastStep then lastStep:Stop() end
			playSound(randomReadySound(deathSoundPool) or sounds.Died)
		end,
	}

	local loopedSoundUpdaters: {[Playable]: (number, Playable, Vector3) -> ()} = {
		[sounds.Climbing] = function(dt: number, sound: Playable, vel: Vector3)
			local velocity = if FFlagUserSoundsUseRelativeVelocity then getRelativeVelocity(cm, vel) else vel
			playSoundIf(sound, velocity.Magnitude > 0.1)
		end,
		[sounds.FreeFalling] = function(dt: number, sound: Playable, vel: Vector3): ()
			if vel.Magnitude > 75 then
				(sound :: any).Volume = math.clamp((sound :: any).Volume + 0.9*dt, 0, 1)
			else
				(sound :: any).Volume = 0
			end
		end,
	}

	local stateRemap: {[Enum.HumanoidStateType]: Enum.HumanoidStateType} = {
		[Enum.HumanoidStateType.RunningNoPhysics] = Enum.HumanoidStateType.Running,
	}

	local activeState: Enum.HumanoidStateType = stateRemap[humanoid:GetState()] or humanoid:GetState()

	local function transitionTo(state)
		local transitionFunc: () -> () = stateTransitions[state]
		if transitionFunc then transitionFunc() end
		activeState = state
	end

	transitionTo(activeState)

	local stateChangedConn = humanoid.StateChanged:Connect(function(_, state)
		state = stateRemap[state] or state
		if state ~= activeState then
			transitionTo(state)
		end
	end)

	local timeSinceLastStep = 0

	local steppedConn = RunService.Stepped:Connect(function(_, worldDt: number)
		for sound in pairs(playingLoopedSounds) do
			local updater: (number, Playable, Vector3) -> () = loopedSoundUpdaters[sound]
			if updater then
				updater(worldDt, sound, rootPart.AssemblyLinearVelocity)
			end
		end

		if activeState == Enum.HumanoidStateType.Running then
			local vel = rootPart.AssemblyLinearVelocity
			if vel.Magnitude > 0.5 and humanoid.MoveDirection.Magnitude > 0.5 then
				local stepInterval = math.clamp(STEP_SPEED_SCALE / vel.Magnitude, MIN_STEP_INTERVAL, MAX_STEP_INTERVAL)
				timeSinceLastStep += worldDt

				if timeSinceLastStep >= stepInterval then
					timeSinceLastStep = 0

					local currentMaterial = humanoid.FloorMaterial

					-- Extract pool and matching volume dynamically
					local activeConfig = customStepSounds[currentMaterial] or customStepSounds.Default
					local stepSound = (randomReadySound(activeConfig.Pool) or fallbackStep) :: Sound
					if lastStep then lastStep:Stop() end
					stepSound.Volume = activeConfig.Volume
					local speedMult = 1 + (vel.Magnitude * SPEED_SENSITIVITY / 100)
					stepSound.PlaybackSpeed = (math.random(85, 115) / 100) * speedMult
					stepSound:Play()
					lastStep = stepSound
				end
			else
				timeSinceLastStep = 0
			end
		end
	end)

	local function terminate()
		fallbackStep:Destroy()
		stateChangedConn:Disconnect()
		steppedConn:Disconnect()
		if audioEmitter then audioEmitter:Destroy() end
		for _, sound in pairs(sounds) do sound:Destroy() end

		for _, configData in pairs(customStepSounds) do
			for _, stepSound in ipairs(configData.Pool) do
				stepSound:Destroy()
			end
		end

		for _, sound in ipairs(deathSoundPool) do sound:Destroy() end

		table.clear(sounds)
		table.clear(customStepSounds)
		table.clear(deathSoundPool)
	end

	return terminate
end

local binding = AtomicBinding.new({
	humanoid = "Humanoid",
	rootPart = "HumanoidRootPart",
}, initializeSoundSystem)

local playerConnections = {}

local function characterAdded(character) binding:bindRoot(character) end
local function characterRemoving(character) binding:unbindRoot(character) end

local function playerAdded(player: Player)
	local connections = {}
	playerConnections[player] = connections
	if player.Character then characterAdded(player.Character) end
	table.insert(connections, player.CharacterAdded:Connect(characterAdded))
	table.insert(connections, player.CharacterRemoving:Connect(characterRemoving))
end

local function playerRemoving(player: Player)
	local connections = playerConnections[player]
	if connections then
		for _, conn in ipairs(connections) do conn:Disconnect() end
		playerConnections[player] = nil
	end
	if player.Character then characterRemoving(player.Character) end
end

for _, player in ipairs(Players:GetPlayers()) do task.spawn(playerAdded, player) end
Players.PlayerAdded:Connect(playerAdded)
Players.PlayerRemoving:Connect(playerRemoving)
