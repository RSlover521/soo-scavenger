-- NPC trader presentation. Eligibility and prices are projected from the server snapshot.
local Market = {}
local itemHeight = 172

function Market.ItemLayout(parent)
	local layout = Instance.new("UIGridLayout")
	layout.Name = "ItemLayout"
	layout.CellPadding = UDim2.fromOffset(8, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = parent
	return function(columns)
		layout.FillDirectionMaxCells = columns
		layout.CellSize = UDim2.new(1 / columns, -8, 0, itemHeight)
	end
end

function Market.Rows(entries, definitions, catalog, mode, category, query, sortMode)
	local rows = {}
	for _, entry in ipairs(entries) do
		local definition = definitions[entry.Id]
		if not definition or (category ~= "All" and category ~= entry.Category) then continue end
		local name = definition.Name
		if query ~= "" and not string.find(string.lower(name .. " " .. entry.Id .. " " .. entry.Category), query, 1, true) then continue end
		if mode == "Buy" then
			if entry.BuyPrice then table.insert(rows, {Key = entry.Id .. ":Backpack", Entry = entry, Source = "Backpack", Owned = entry.Owned, Name = name}) end
		else
			if entry.Owned > 0 and catalog[entry.Id] then table.insert(rows, {Key = entry.Id .. ":Backpack", Entry = entry, Source = "Backpack", Owned = entry.Owned, Name = name}) end
			if entry.Stash > 0 then table.insert(rows, {Key = entry.Id .. ":Stash", Entry = entry, Source = "Stash", Owned = entry.Stash, Name = name}) end
		end
	end
	table.sort(rows, function(a, b)
		if sortMode == "Price" then
			local p = Market.Total(a, mode, 1)
			local q = Market.Total(b, mode, 1)
			if p ~= q then return p < q end
		end
		if a.Name ~= b.Name then return a.Name < b.Name end
		return a.Key < b.Key
	end)
	return rows
end

function Market.Total(row, mode, quantity)
	if not row then return 0 end
	local entry = row.Entry
	if mode == "Buy" then return entry.BuyPrice * quantity end
	if row.Source == "Stash" then return entry.SellPrice * quantity end
	return entry.SaleTotals[quantity] or 0
end

function Market.Limit(row, mode, maxQuantity)
	if not row then return 0 end
	if mode == "Buy" then return row.Entry.BuyMax end
	return math.min(maxQuantity, row.Owned)
end

function Market.Quote(row, mode, quantity)
	if not row then return nil end
	return {
		Key = row.Key, Mode = mode, Quantity = quantity, Total = Market.Total(row, mode, quantity),
		Name = row.Name, Source = row.Source,
	}
end

function Market.SameQuote(a, b)
	return a and b and a.Key == b.Key and a.Mode == b.Mode and a.Quantity == b.Quantity and a.Total == b.Total
end

function Market.ItemCard(options)
	local row, def = options.Row, options.Definition
	local entry = row.Entry
	local card = options.Button(options.Parent, "Item_" .. entry.Id .. "_" .. row.Source, UDim2.new(), UDim2.new(1, -8, 0, itemHeight), "", options.Select)
	card.LayoutOrder = options.Order
	card.Active = not options.Pending
	card.Selectable = card.Active
	options.Rarity.Apply(card, def.Rarity, {Selected = options.Chosen, Disabled = options.Pending})

	local icon = Instance.new("ImageLabel")
	icon.Name = "Icon"
	icon.Position = UDim2.fromOffset(8, 8)
	icon.Size = UDim2.fromOffset(44, 44)
	icon.BackgroundTransparency = 1
	icon.ScaleType = Enum.ScaleType.Fit
	icon.Image = options.Placeholder
	icon.Parent = card
	if type(def.Image) == "string" and def.Image:match("^rbxassetid://[1-9]%d*$") then
		local art = Instance.new("ImageLabel")
		art.Name = "Artwork"
		art.Size = UDim2.fromScale(1, 1)
		art.BackgroundTransparency = 1
		art.ScaleType = Enum.ScaleType.Fit
		art.Image = def.Image
		art.Parent = icon
		icon.ImageTransparency = art.IsLoaded and 1 or 0
		options.AddIcon(icon, art)
	end
	local label = options.Label
	label(card, "Name", UDim2.fromOffset(60, 5), UDim2.new(1, -68, 0, 45), def.Name)
	local prices = options.Mode == "Buy" and "Buy " .. entry.BuyPrice or "Sell " .. Market.Total(row, options.Mode, 1)
	label(card, "Prices", UDim2.fromOffset(8, 50), UDim2.new(1, -16, 0, 26), prices .. " Cash", options.PriceColor)
	label(card, "Description", UDim2.fromOffset(8, 78), UDim2.new(1, -16, 0, 55), def.Description).TextSize = 12
	local stats = row.Source .. " · " .. row.Owned .. " owned"
	if def.Rarity then stats ..= " · " .. def.Rarity end
	if def.Rounds then stats ..= " · " .. (entry.Reserve or 0) .. " reserve / " .. (entry.Loaded or 0) .. " loaded" end
	label(card, "Owned", UDim2.fromOffset(8, 137), UDim2.new(1, -16, 0, 31), stats).TextSize = 12
	return card
end

return Market
