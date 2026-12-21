local config = require(script.Parent.RankConfig)
local rates = config.Rewards
local P = {}
local levels = {}
local threshold = 0
local ones = {"", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX"}
for index, tier in ipairs(config.Tiers) do
	for sub = 1, tier.Count do
		local numeral = string.rep("X", math.floor(sub / 10)) .. ones[sub % 10 + 1]
		table.insert(levels, {
			Tier=index, Name=tier.Name .. " " .. numeral, Rarity=tier.Rarity,
			Sublevel=sub, Level=#levels+1, Threshold=threshold, Required=tier.Cost,
		})
		threshold += tier.Cost
	end
end
assert(#levels == 100 and #config.Tiers == 8)

function P.Resolve(xp)
	local low, high = 1, #levels
	while low < high do
		local mid = math.ceil((low + high) / 2)
		if levels[mid].Threshold <= xp then low = mid else high = mid - 1 end
	end
	local rank = table.clone(levels[low])
	rank.LifetimeXP = xp
	rank.Current = math.min(rank.Required, xp - rank.Threshold)
	rank.Remaining = rank.Required - rank.Current
	rank.MaxLevel = low == #levels
	rank.Complete = rank.MaxLevel and rank.Remaining == 0
	return rank
end

function P.Begin(state, matchId)
	state.LifetimeXP = state.LifetimeXP or 0
	state.XPResult = nil
	state.MatchXP = {
		Id=matchId, Regular=0, Boss=0, Player=0, Seen={},
		Settled=state.LastXPMatch == matchId,
	}
end

-- One server humanoid per life. The caller validates the target and lethal hit.
function P.Defeat(state, humanoid, kind)
	local match = state.MatchXP
	if not match or match.Settled or not humanoid or humanoid.Health > 0
		or match.Seen[humanoid] or not rates[kind] or not match[kind] then return false end
	match.Seen[humanoid] = true
	match[kind] += 1
	return true
end

-- The only cash input is the finalized server extraction receipt. No yields
-- between consuming the match and updating the profile and client snapshot.
function P.Settle(state, round)
	local match = state.MatchXP
	if not match or match.Settled or state.LastXPMatch == match.Id or state.Participated ~= round then return false end
	local receipt = state.Results
	local extracted = state.Status == "Extracted" and receipt and receipt.Round == round and receipt.Reason == "extract"
	if not extracted then
		receipt = {Id=match.Id, Round=round, Reason="failed", CashEarned=0}
		state.XPResult = receipt
	end
	local xp = {
		Cash=math.floor(receipt.CashEarned / rates.CashPerXP),
		Regular=match.Regular * rates.Regular, Boss=match.Boss * rates.Boss, Player=match.Player * rates.Player,
	}
	xp.Total = xp.Cash + xp.Regular + xp.Boss + xp.Player
	local before = P.Resolve(state.LifetimeXP)
	local after = P.Resolve(state.LifetimeXP + xp.Total)
	if after.Tier > before.Tier then xp.Notification = "RANK PROMOTION"
	elseif after.Level > before.Level then xp.Notification = "LEVEL UP"
	elseif after.Complete and not before.Complete then xp.Notification = "MAX RANK COMPLETE" end
	match.Settled = true
	table.clear(match.Seen)
	state.LastXPMatch = match.Id
	state.LifetimeXP = after.LifetimeXP
	receipt.Experience = xp
	return true
end

return P
