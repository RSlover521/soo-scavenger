local SCAVENGER = game:GetService("ReplicatedStorage"):GetAttribute("GameMode") == "Scavenger"
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local scavengerService = SCAVENGER and require(ServerScriptService.Scavenger.Service)
local scavengerConfig = SCAVENGER and require(ReplicatedStorage.Scavenger.Config)
local balanceAttribute = SCAVENGER and "ScavengerCash" or "Coins"

-- Remotes and events
local shopRemotes = ReplicatedStorage.Shop
local buyWeaponRemote = shopRemotes.BuyWeapon
local updateShopRemote = shopRemotes.UpdateShop
local sendCatalogRemote = shopRemotes:FindFirstChild("SendCatalog")
local weaponTemplates = shopRemotes.Weapons

local roundPhaseEvent = ServerScriptService.Shop.RoundPhase
local eliminatedEvent = ServerScriptService.Blaster.Events.Eliminated

-- Configuration
local COINS_PER_KILL = 25
local STARTING_COINS = 0

-- Weapon catalog (single source of truth — edit descriptions, stats, icons here)
local WEAPON_CATALOG = {
	{ 
		name = "AK-47",  
		price = 75,  
		damage = 10,  
		fireRate = "6", 
		fireMode = "Auto", 
		magazine = 30, 
		icon = "rbxassetid://118325684723488", 
		description = "Classic Auto Rifle",  
		statsText = "DMG: 10 | Rate: 6 | Mag size: 30",
		mirrorImage = false -- 👈 Igen, ezt a képet tükrözze a hotbar
	},
	{ 
		name = "MP5",    
		price = 125, 
		damage = 3,   
		fireRate = "8", 
		fireMode = "Auto", 
		magazine = 30, 
		icon = "rbxassetid://116571402798957", 
		description = "Fast, Stable",       
		statsText = "DMG: 3 | Rate: 8 | Mag size: 30",
		mirrorImage = false -- 👈 Ezt NE tükrözze (normál állás)
	},
	{ 
		name = "Sniper", 
		price = 225, 
		damage = 100, 
		fireRate = "1", 
		fireMode = "Semi", 
		magazine = 1,  
		icon = "rbxassetid://86268568364298",  
		description = "Can scope, high damage",              
		statsText = "DMG: 100 | Rate: 1 | Mag size: 1",
		mirrorImage = true -- 👈 Ezt is tükrözze
	},
}


-- Track per-player state
local playerPurchases = {} -- [Player] = { [weaponName] = true }
local roundActive = false
local syncTimes = {}
local function purchasesFor(player)
	if SCAVENGER then
		local s=scavengerService.States[player]
		return s and s.OwnedWeapons
	end
	return playerPurchases[player]
end
local function statsFor(weapon,variant)
	if not SCAVENGER then return weapon.statsText end
	local source=if weapon.name=="Deagle" then game:GetService("StarterPack") else weaponTemplates
	local template=source:FindFirstChild(weapon.name)
	if not template then return weapon.statsText end
	local overrides=variant.Attributes
	local damage=overrides.damage or template:GetAttribute("damage")
	local rate=overrides.rateOfFire or template:GetAttribute("rateOfFire")
	local rays=overrides.raysPerShot or template:GetAttribute("raysPerShot")
	local magazine=overrides.magazineSize or template:GetAttribute("magazineSize")
	if not damage or not rate or not rays or not magazine then return weapon.statsText end
	return string.format("DMG: %g x %d | RPM: %g | Mag: %d",damage,rays,rate,magazine)
end

local function getWeaponDef(weaponName)
	for _, def in ipairs(WEAPON_CATALOG) do
		if def.name == weaponName then
			return def
		end
	end
	return nil
end

local function sendCatalog(player)
	if not sendCatalogRemote then return end
	local catalog = {}
	local function add(weapon,variant,price)
		table.insert(catalog, {
			name = variant and variant.Id or weapon.name,
			price = price,
			icon = weapon.icon,
			description = weapon.description,
			statsText = statsFor(weapon,variant),
			mirrorImage = weapon.mirrorImage -- Adds the flag to the shop data
		})
	end
	if SCAVENGER then
		local W=scavengerConfig.Weapons
		for id,v in pairs(W.Variants) do
			local price=W.Price(id)
			if price then
				-- StarterPack weapons have no Classic shop entry.
				local weapon=getWeaponDef(v.Base) or {
					name=v.Base, icon=v.Image, description=v.Description, statsText="", mirrorImage=false,
				}
				add(weapon,v,price)
			end
		end
		table.sort(catalog,function(a,b)
			local x,y=W.Variants[a.name],W.Variants[b.name]
			if x.Order==y.Order then return x.Base<y.Base end
			return x.Order<y.Order
		end)
	else
		for _,weapon in ipairs(WEAPON_CATALOG) do add(weapon,nil,weapon.price) end
	end
	sendCatalogRemote:FireClient(player, catalog)
end

local function sendShopUpdate(player,result)
	local s=SCAVENGER and scavengerService.States[player]
	local coins = SCAVENGER and (s and s.ScavengerCash or 0) or (player:GetAttribute("Coins") or 0)
	local owned = {}
	local purchases = purchasesFor(player)
	if purchases then
		for weaponName in pairs(purchases) do
			table.insert(owned, weaponName)
		end
	end
	updateShopRemote:FireClient(player, coins, owned, result)
end

local function resetPlayer(player)
	player:SetAttribute("Coins", STARTING_COINS)
	playerPurchases[player] = {}
	sendShopUpdate(player)
end

local function giveWeaponToPlayer(player, weaponName)
	local template = weaponTemplates:FindFirstChild(weaponName)
	if not template or not template:IsA("Tool") then return false end
	local backpack = player:FindFirstChild("Backpack")
	if not backpack then return false end

	local tool = template:Clone()

	-- Initialize weapon state attributes safely
	local magSize = tool:GetAttribute("magazineSize")
	if magSize then
		tool:SetAttribute("_ammo", magSize)
	end
	tool:SetAttribute("_reloading", false)

	tool.Parent = backpack
	return true
end

-- Award coins on kill
eliminatedEvent.Event:Connect(function(killerPlayer, taggedHumanoid, damage)
	if taggedHumanoid and (taggedHumanoid:GetAttribute("SOOSchoolBot") or (taggedHumanoid.Parent and taggedHumanoid.Parent:GetAttribute("SOOSchoolBot"))) then return end
	if SCAVENGER then return end -- Scavenging, not kills, funds this mode.
	if not roundActive then return end
	if not killerPlayer or not killerPlayer.Parent or killerPlayer:GetAttribute("SOOSpectating") then return end

	local coins = killerPlayer:GetAttribute("Coins") or 0
	killerPlayer:SetAttribute("Coins", coins + COINS_PER_KILL)
	sendShopUpdate(killerPlayer)
end)

-- Handle round phase changes
roundPhaseEvent.Event:Connect(function(phase)
	if phase == "start" then
		roundActive = true
		for _, player in ipairs(Players:GetPlayers()) do
			if SCAVENGER then sendShopUpdate(player) else resetPlayer(player) end
		end
	elseif phase == "end" then
		roundActive = false
		for _, player in ipairs(Players:GetPlayers()) do
			if not SCAVENGER then playerPurchases[player] = {} end
			sendShopUpdate(player)
		end
	end
end)

-- Handle purchase requests
buyWeaponRemote.OnServerEvent:Connect(function(player, weaponName, requestId)
	if SCAVENGER then
		local ok,message
		if typeof(weaponName)~="string" or not scavengerConfig.Weapons.Price(weaponName) then
			ok=false;message="That weapon is unavailable."
		else ok,message=scavengerService.TryPurchase(player,weaponName) end
		-- Always refresh ownership after commit, independently of attribute replication.
		sendShopUpdate(player,{Id=type(requestId)=="string" and #requestId<=64 and requestId or nil,Ok=ok==true,Message=message})
		return
	end
	if player:GetAttribute("SOOSpectating") then return end
	if typeof(weaponName) ~= "string" then return end
	if not roundActive and not SCAVENGER then return end

	local weaponDef = getWeaponDef(weaponName)
	if not weaponDef then return end

	local purchases = playerPurchases[player]
	if not purchases then return end
	if purchases[weaponName] then return end

	local coins = player:GetAttribute("Coins") or 0
	if coins < weaponDef.price then return end

	-- No yielding between delivery, ownership and debit. Missing templates/backpacks
	-- must not consume coins or mark an undelivered weapon as owned.
	if not giveWeaponToPlayer(player, weaponName) then return end
	purchases[weaponName] = true
	player:SetAttribute("Coins", coins - weaponDef.price)

	-- Update client
	sendShopUpdate(player)
end)

-- Re-give purchased weapons on respawn during active round
local function onCharacterAdded(player, character)
	if not roundActive and not SCAVENGER then return end
	if not SCAVENGER and (not player.Team or player.Neutral) then return end

	local purchases = purchasesFor(player)
	if not purchases then return end

	task.delay(0.5, function()
		if not player.Parent or player.Character~=character or not character.Parent then return end
		local backpack = player:FindFirstChild("Backpack")
		if not backpack then return end

		if SCAVENGER then scavengerService.RestoreWeapons(player);return end
		for weaponName in pairs(purchases) do
			-- Don't duplicate if already in backpack or hands
			if not backpack:FindFirstChild(weaponName) and not character:FindFirstChild(weaponName) then
				giveWeaponToPlayer(player, weaponName)
			end
		end
	end)
end

-- Player management
local function onPlayerAdded(player)
	if playerPurchases[player] then return end
	playerPurchases[player] = {}
	if not SCAVENGER then player:SetAttribute("Coins", STARTING_COINS) end
	player:GetAttributeChangedSignal(balanceAttribute):Connect(function() sendShopUpdate(player) end)

	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)

	if player.Character then
		onCharacterAdded(player, player.Character)
	end

	-- Send catalog and initial shop data after a brief delay
	task.delay(1, function()
		if player.Parent then
			sendCatalog(player)
			sendShopUpdate(player)
		end
	end)
end

-- Reuse the existing catalog remote for a rate-limited client readiness handshake.
-- The old one-shot delay could fire before the shop LocalScript was connected.
if sendCatalogRemote then
	sendCatalogRemote.OnServerEvent:Connect(function(player)
		if not playerPurchases[player] then return end
		local now=os.clock()
		if syncTimes[player] and now-syncTimes[player]<1 then return end
		syncTimes[player]=now;sendCatalog(player);sendShopUpdate(player)
	end)
end

-- Initialize existing and future players
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end
Players.PlayerAdded:Connect(onPlayerAdded)

Players.PlayerRemoving:Connect(function(player)
	playerPurchases[player] = nil
	syncTimes[player] = nil
	if not SCAVENGER then player:SetAttribute("Coins", nil) end
end)
