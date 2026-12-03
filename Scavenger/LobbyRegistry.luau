-- The GDD/DRI coverage matrix maps these player-facing routes to their dependencies.
local Registry = {}
Registry.Availability = {
	Planned = "Requires implementation",
	Partial = "In development",
	Deferred = "Deferred",
	Unverified = "Requires verification",
}
Registry.Groups = {
	{"Dashboard", "Overview"},
	{"Deployment", "Deployment", "Review the map and round rules before joining the deployment queue."},
	{"Inventory", "Inventory", "Review carried supplies, secured salvage, and your equipment."},
	{"Commerce", "Trade", "Visit the NPC traders and find player commerce features."},
	{"Progression", "Progression", "Review tutorial milestones and available mission rewards."},
	{"Missions", "Missions", "Review field objectives and one-time missions."},
	{"Workshop", "Workshop", "Equipment enhancement and materials."},
	{"Social", "Social", "Squad and community features."},
	{"Support", "Help & settings", "Tutorials, controls, customization and support."},
}

-- Optional destinations can be hidden by the Scavenger folder's LobbyShowDeferred attribute.
-- Routes and descriptions are ready for later backends without changing the controller.
local features = {
	{"Difficulty", "Deployment", "Difficulty", "Partial", "Beginner and standard rules would show what can be lost before deployment. The current round uses one ruleset."},
	{"MapsModes", "Deployment", "More maps & modes", "Deferred", "Additional maps, including possible suburbs and railway areas, plus co-op PvE, peaceful exploration and special round events are expansion candidates."},
	{"Loadouts", "Inventory", "Equipment & presets", "Deferred", "Save loadout presets, manage equipment slots, and compare gear side by side."},
	{"AdvancedInventory", "Inventory", "Advanced inventory", "Deferred", "Plan future backpack upgrades, weight, stacking, protected slots, collectibles, materials, and manual stash management."},
	{"PlayerMarket", "Commerce", "Player marketplace", "Deferred", "Browse and list items from other players when the player marketplace is available."},
	{"DirectTrading", "Commerce", "Player trading", "Deferred", "Review and confirm item exchanges directly with another player."},
	{"DynamicPrices", "Commerce", "Variable NPC prices", "Deferred", "Review changing NPC supply prices if the economy expands beyond its fixed catalog."},
	{"AccountXP", "Progression", "Account level & XP", "Planned", "See account experience, level thresholds, and the rewards tied to them."},
	{"Milestones", "Progression", "Skills, achievements & regions", "Deferred", "Track skill trees, achievements, seasonal progression, and unlockable regions."},
	{"Activities", "Missions", "Daily & weekly activities", "Deferred", "Review rotating activities and their reward windows."},
	{"CommunityEvents", "Missions", "Events & community objectives", "Deferred", "Find special events, shared goals, cooperative missions, and dynamic loot events."},
	{"Crafting", "Workshop", "Crafting & salvaging", "Deferred", "Use materials in recipes and break down eligible gear into crafting resources."},
	{"Modifiers", "Workshop", "Rarity & modifiers", "Planned", "Inspect the attributes and rarity of earned equipment once randomized equipment rolls are supported."},
	{"Upgrades", "Workshop", "Upgrades & repair", "Deferred", "Review upgrade costs, equipment requirements, durability and repair."},
	{"Sockets", "Workshop", "Sockets, sets & rerolls", "Deferred", "Inspect gem sockets, set bonuses and modifier reroll options."},
	{"Party", "Social", "Party & squad matchmaking", "Planned", "Invite friends, manage a party and queue together at a selected difficulty."},
	{"Community", "Social", "Clans & player profiles", "Deferred", "Find clans and view player profiles if these community features are selected."},
	{"Leaderboards", "Social", "Leaderboards", "Unverified", "Independent Scavenger rankings need verification. The current round scoreboard is available during play."},
	{"TeamGuidance", "Social", "Squad guidance", "Deferred", "Coordinate with pings and shared objectives when squad guidance is available."},
	{"Cosmetics", "Support", "Cosmetic customization", "Deferred", "Customize your appearance with eligible cosmetics when customization is available."},
	{"CosmeticOffers", "Support", "Cosmetic offers", "Planned", "Cosmetic offers and supporter entitlements require an approved catalog."},
	{"Guides", "Support", "Item encyclopedia", "Deferred", "Look up item uses, recommended gear, tooltips and beginner map guidance."},
	{"Feedback", "Support", "Feedback & bug reports", "Planned", "The closed-alpha feedback workflow requires an approved reporting channel."},
}

Registry.Routes = {}
Registry.Children = {}
for _, group in ipairs(Registry.Groups) do
	Registry.Routes[group[1]] = {Id = group[1], Name = group[2], Description = group[3]}
	Registry.Children[group[1]] = {}
end
for _, feature in ipairs(features) do
	local page = {Id = feature[1], Parent = feature[2], Name = feature[3], Status = feature[4], Description = feature[5]}
	Registry.Routes[page.Id] = page
	table.insert(Registry.Children[page.Parent], page)
end

function Registry.Visible(id, showDeferred)
	local route = Registry.Routes[id]
	return route ~= nil and (route.Status ~= "Deferred" or showDeferred == true)
end

return Registry
