-- Presentation only: reads Config.Items[id].Rarity; never assigns item tiers.
local R={}
local palette={
	common=Color3.fromRGB(116,123,133),
	uncommon=Color3.fromRGB(67,182,107),
	rare=Color3.fromRGB(68,142,240),
	epic=Color3.fromRGB(166,106,241),
	mythic=Color3.fromRGB(243,155,63),
	fabled=Color3.fromRGB(243,210,108),
}
-- Item Mythic/Fabled predate the eight rank tiers. Keep item styling intact.
local rankPalette={
	Common=palette.common, Uncommon=palette.uncommon, Rare=palette.rare, Epic=palette.epic,
	Legendary=Color3.fromRGB(247,112,184), Mythic=Color3.fromRGB(247,82,87),
	Divine=palette.mythic, Eternal=palette.fabled,
}
palette.legendary=rankPalette.Legendary
local divineWeapon=Color3.fromRGB(3,232,252)
function R.WeaponColor(tier)
	if tier=="Divine" then return divineWeapon end
	return rankPalette[tier]
end
local function number(value)
	local grouped=tostring(value):reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
	return grouped
end
function R.Rank(rank)
	local title=rank.Name:upper().."  ·  LEVEL "..rank.Level..(rank.MaxLevel and " MAX" or "")
	local progress=number(rank.Current).." / "..number(rank.Required).." XP"
	if rank.Complete then progress="COMPLETE  ·  "..number(rank.LifetimeXP).." LIFETIME XP" end
	return title,progress,rankPalette[rank.Rarity],rank.Current/rank.Required
end
local base=Color3.fromRGB(16,20,26)
local selection=Color3.fromRGB(245,248,255)
R.MutedText=Color3.fromRGB(190,204,207)
function R.Normalize(rarity)
	if type(rarity)~="string" then return nil end
	local key=rarity:match("^%s*(.-)%s*$"):lower()
	return palette[key] and key or nil
end
function R.GetColor(rarity)
	return palette[R.Normalize(rarity) or "common"]
end
function R.GetStyle(rarity,options)
	options=options or {}
	local accent=options.Accent or R.GetColor(rarity)
	local amount=options.Pressed and 0.22 or (options.Hovered and 0.32 or (options.Selected and 0.30 or 0.28))
	if options.Disabled then amount=0.20 end
	return {Background=base:Lerp(accent,amount),
		Border=options.Selected and selection or accent,
		Thickness=options.Selected and 2 or 1,
		Transparency=options.Disabled and 0.55 or 0}
end
function R.Apply(container,rarity,options)
	-- Call only for occupied item containers, never empty slots or empty-state labels.
	options=table.clone(options or {})
	local border=container:FindFirstChild("RarityBorder")
	if not border then
		border=Instance.new("UIStroke");border.Name="RarityBorder"
		border.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;border.Parent=container
	end
	local function refresh()
		local style=R.GetStyle(rarity,options)
		container.BackgroundColor3=style.Background
		border.Color=style.Border;border.Thickness=style.Thickness;border.Transparency=style.Transparency
	end
	refresh()
	if container:IsA("GuiButton") then
		container.AutoButtonColor=false
		local function hover(on) options.Hovered=on;options.Pressed=false;refresh() end
		container.MouseEnter:Connect(function()hover(true)end)
		container.MouseLeave:Connect(function()hover(false)end)
		container.SelectionGained:Connect(function()hover(true)end)
		container.SelectionLost:Connect(function()hover(false)end)
		container.MouseButton1Down:Connect(function()options.Pressed=true;refresh()end)
		container.MouseButton1Up:Connect(function()options.Pressed=false;refresh()end)
	end
end
return R
