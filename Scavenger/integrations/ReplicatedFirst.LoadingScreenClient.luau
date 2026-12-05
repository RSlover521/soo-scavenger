--// LoadingScreenClient | ReplicatedFirst
--// Loading screen: waits until ALL assets (models, meshes,
--// textures and audio) finish loading before revealing the game.

local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ContentProvider = game:GetService("ContentProvider")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

-- Wait for the local player (ReplicatedFirst runs before everything else)
local player = Players.LocalPlayer
while not player do
	task.wait()
	player = Players.LocalPlayer
end
local playerGui = player:WaitForChild("PlayerGui")

local startedAt = os.clock()
local storage = game:GetService("ReplicatedStorage")
local package = storage:WaitForChild("Scavenger", 5)
local module = package and package:WaitForChild("UI", 2)
local UI = storage:GetAttribute("GameMode") == "Scavenger" and module and require(module)
local palette = UI and UI.Color

--==========================================================
-- UI
--==========================================================
local gui = Instance.new("ScreenGui")
gui.Name = "LoadingScreen"
gui.IgnoreGuiInset = true
-- Full-bleed backdrop with text centered away from device cutouts.
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ResetOnSpawn = false
gui.DisplayOrder = 1000
gui.Parent = playerGui

local bg = Instance.new("Frame")
bg.Name = "Background"
bg.Size = UDim2.fromScale(1, 1)
bg.BackgroundColor3 = palette and palette.Background or Color3.fromRGB(16, 21, 22)
bg.BorderSizePixel = 0
bg.Parent = gui

local title = Instance.new("TextLabel")
title.Name = "Title"
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Position = UDim2.fromScale(0.5, 0.36)
title.Size = UDim2.fromScale(0.8, 0.1)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBlack
title.Text = UI and "SCAVENGER" or "SHOOT OR OOF 2"
title.TextScaled = true
title.TextColor3 = palette and palette.Text or Color3.fromRGB(232, 237, 233)
title.Parent = bg

local status = Instance.new("TextLabel")
status.Name = "Status"
status.AnchorPoint = Vector2.new(0.5, 0.5)
status.Position = UDim2.fromScale(0.5, 0.55)
status.Size = UDim2.fromScale(0.7, 0.045)
status.BackgroundTransparency = 1
status.Font = Enum.Font.Gotham
status.Text = "Preparing..."
status.TextScaled = true
status.TextColor3 = palette and palette.Muted or Color3.fromRGB(164, 184, 183)
status.Parent = bg

local barBack = Instance.new("Frame")
barBack.Name = "BarBackground"
barBack.AnchorPoint = Vector2.new(0.5, 0.5)
barBack.Position = UDim2.fromScale(0.5, 0.64)
barBack.Size = UDim2.new(.56, 0, 0, 4)
barBack.BackgroundColor3 = palette and palette.Line or Color3.fromRGB(62, 80, 80)
barBack.BorderSizePixel = 0
barBack.Parent = bg

local cornerBack = Instance.new("UICorner")
cornerBack.CornerRadius = UDim.new(0, 0)
cornerBack.Parent = barBack

local barFill = Instance.new("Frame")
barFill.Name = "BarFill"
barFill.Size = UDim2.fromScale(0, 1)
barFill.BackgroundColor3 = palette and palette.Accent or Color3.fromRGB(140, 203, 176)
barFill.BorderSizePixel = 0
barFill.Parent = barBack

local cornerFill = Instance.new("UICorner")
cornerFill.CornerRadius = UDim.new(0, 0)
cornerFill.Parent = barFill

local percent = Instance.new("TextLabel")
percent.Name = "Percent"
percent.AnchorPoint = Vector2.new(0.5, 0.5)
percent.Position = UDim2.fromScale(0.5, 0.7)
percent.Size = UDim2.fromScale(0.3, 0.04)
percent.BackgroundTransparency = 1
percent.Font = Enum.Font.GothamBold
percent.Text = "0%"
percent.TextScaled = true
percent.TextColor3 = palette and palette.Text or Color3.fromRGB(232, 237, 233)
percent.Parent = bg

if UI then
	UI.type(title,"display",42,palette.Text)
	UI.type(status,"mono",15,palette.Muted)
	UI.type(percent,"mono",14,palette.Accent)
	for _, item in ipairs({{title,56},{status,15},{percent,14}}) do
		UI.make("UITextSizeConstraint",item[1],"TypeLimit",{MinTextSize=11,MaxTextSize=item[2]})
	end
	UI.make("UIGradient",bg,"Atmosphere",{
		Color = ColorSequence.new(palette.Background,palette.AccentDim), Rotation = 32,
	})
	bg.BackgroundColor3 = Color3.new(1,1,1)
	UI.line(bg,"Rule",UDim2.fromScale(.22,.44),UDim2.new(.56,0,0,1),palette.AccentDim)
end

local complete = false
local function setProgress(frac, text)
	if complete then return end
	frac = math.clamp(frac, 0, 1)
	barFill.Size = UDim2.fromScale(frac, 1)
	percent.Text = math.floor(frac * 100 + 0.5) .. "%"
	if text then
		status.Text = text
	end
end
--==========================================================
-- PHASE 1: wait for the place to replicate (models / instances)
--==========================================================
ReplicatedFirst:RemoveDefaultLoadingScreen()
setProgress(0.05, "Loading world...")
if not game:IsLoaded() then
	game.Loaded:Wait()
end
setProgress(0.25, "World ready. Scanning assets...")

--==========================================================
-- PHASE 2: collect ALL assets in the game
--==========================================================
local assets = {}
local seen = {}

local function addAsset(id)
	if type(id) == "string" and id ~= "" and id:match("^rbx") and not seen[id] then
		seen[id] = true
		table.insert(assets, id)
	end
end

local function scan(obj)
	if obj:IsA("Decal") or obj:IsA("Texture") then
		addAsset(obj.Texture)
	elseif obj:IsA("ImageLabel") or obj:IsA("ImageButton") then
		addAsset(obj.Image)
	elseif obj:IsA("Sound") then
		addAsset(obj.SoundId)
	elseif obj:IsA("MeshPart") then
		addAsset(obj.MeshId)
		addAsset(obj.TextureID)
	elseif obj:IsA("SpecialMesh") then
		addAsset(obj.MeshId)
		addAsset(obj.TextureId)
	elseif obj:IsA("ParticleEmitter") or obj:IsA("Beam") or obj:IsA("Trail") then
		addAsset(obj.Texture)
	elseif obj:IsA("Shirt") then
		addAsset(obj.ShirtTemplate)
	elseif obj:IsA("Pants") then
		addAsset(obj.PantsTemplate)
	end
end

local roots = {
	workspace,
	game:GetService("ReplicatedStorage"),
	game:GetService("Lighting"),
	game:GetService("SoundService"),
	game:GetService("StarterGui"),
	game:GetService("StarterPack"),
	game:GetService("StarterPlayer"),
	playerGui,
}
for _, root in ipairs(roots) do
	pcall(scan, root)
	for _, desc in ipairs(root:GetDescendants()) do
		pcall(scan, desc)
	end
end

--==========================================================
-- PHASE 3: preload with REAL progress (PreloadAsync)
--==========================================================
setProgress(0.3, ("Loading %d assets..."):format(#assets))

local preloadFinished = false
task.spawn(function()
	if #assets > 0 then
		local done = 0
		pcall(function()
			ContentProvider:PreloadAsync(assets, function(_id, _state)
				done += 1
				setProgress(0.3 + 0.65 * (done / #assets), ("Loading assets... (%d/%d)"):format(done, #assets))
			end)
		end)
	end
	preloadFinished = true
end)

-- Safety timeout: if an asset never responds, continue anyway
while not preloadFinished and os.clock() - startedAt < 25 do
	task.wait(0.1)
end

--==========================================================
-- PHASE 4: 100%, minimum display time and fade out
--==========================================================
setProgress(1, "Entering the sector")
complete = true

local elapsed = os.clock() - startedAt
if elapsed < 1.2 then
	task.wait(1.2 - elapsed)
end

if UI and UI.reducedMotion() then gui:Destroy();return end
local duration = UI and UI.Motion.Exit or .6
local fade = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
TweenService:Create(bg, fade, {BackgroundTransparency = 1}):Play()
for _, obj in ipairs(bg:GetDescendants()) do
	if obj:IsA("TextLabel") then
		TweenService:Create(obj, fade, {TextTransparency = 1}):Play()
	elseif obj:IsA("Frame") then
		TweenService:Create(obj, fade, {BackgroundTransparency = 1}):Play()
	end
end
task.wait(duration)
gui:Destroy()
