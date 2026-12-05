-- Shared camera owner. Participation attributes are written only by the server.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local Prompts = game:GetService("ProximityPromptService")
local CAS = game:GetService("ContextActionService")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local cameraEvent = RS:WaitForChild("FirstPersonEvent")
local UI = RS:GetAttribute("GameMode") == "Scavenger" and require(RS:WaitForChild("Scavenger"):WaitForChild("UI"))
local Flight = require(RS:WaitForChild("Scavenger"):WaitForChild("SpectatorFlight"))

-- A local, noninteractive subject detaches the camera even between characters.
local lobbySubject = Instance.new("Part")
lobbySubject.Name = "SOOLobbyCameraSubject"
lobbySubject.Anchored = true
lobbySubject.CanCollide = false
lobbySubject.CanTouch = false
lobbySubject.CanQuery = false
lobbySubject.Transparency = 1
lobbySubject.CFrame = CFrame.new(-0.842, 125, 84.499)
lobbySubject.Parent = workspace
local lobbyView = CFrame.lookAt(Vector3.new(-0.842, 140, 104.499), lobbySubject.Position)

local gui = Instance.new("ScreenGui")
gui.Name = "SOOSpectatorHUD"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.Enabled = false
gui.Parent = playerGui
local panel = Instance.new("Frame")
panel.Name = "Overlay"
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.Position = UDim2.new(0.5, 0, 1, -12)
panel.Size = UDim2.new(1, -24, 0, 190)
panel.BackgroundColor3 = Color3.fromRGB(20, 29, 32)
panel.BackgroundTransparency = 0.08
panel.BorderSizePixel = 0
panel.Parent = gui
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(440, 190)
limit.Parent = panel
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = panel
local function label(labelName, y, height, value)
 local t = Instance.new("TextLabel")
 t.Name = labelName
 t.Position = UDim2.fromOffset(12, y)
 t.Size = UDim2.new(1, -24, 0, height)
 t.BackgroundTransparency = 1
 t.Font = Enum.Font.GothamMedium
 t.TextSize = 14
 t.TextColor3 = Color3.fromRGB(236, 240, 224)
 t.TextWrapped = true
 t.Text = value
 t.Parent = panel
 return t
end
local indicator = label("Indicator", 5, 22, "SPECTATOR MODE")
indicator.Font = Enum.Font.GothamBold
indicator.TextColor3 = Color3.fromRGB(124, 231, 175)
local targetLabel = label("Target", 27, 30, "Free-Roam")
targetLabel.TextScaled = true
local textLimit = Instance.new("UITextSizeConstraint")
textLimit.MinTextSize = 11
textLimit.MaxTextSize = 17
textLimit.Parent = targetLabel
local hint = label("Controls", 58, 32, "")
hint.TextSize = 11
local timer = label("Timer", 90, 18, "")
timer.TextSize = 12
local function button(buttonName, x, width, value)
 local b = Instance.new("TextButton")
 b.Name = buttonName
 b.Position = UDim2.new(x, x == 0 and 10 or 3, 1, -72)
 b.Size = UDim2.new(width, -13, 0, 30)
 b.Text = value
 b.Font = Enum.Font.GothamBold
 b.TextSize = 12
 b.TextColor3 = Color3.fromRGB(236, 240, 224)
 b.BackgroundColor3 = Color3.fromRGB(43, 64, 63)
 b.BorderSizePixel = 0
 b.Parent = panel
 local c = Instance.new("UICorner")
 c.CornerRadius = UDim.new(0, 6)
 c.Parent = b
 return b
end
local previous = button("Previous", 0, 0.5, "‹ Previous")
local nextButton = button("Next", 0.5, 0.5, "Next ›")
local modeButton = button("Mode", 0, 1, "Watch player [F]")
modeButton.Position = UDim2.new(0, 10, 1, -36)
modeButton.Size = UDim2.new(1, -20, 0, 30)
if UI then
 UI.authored(panel)
 UI.trim(panel)
 panel.BackgroundTransparency = UI.Alpha.Hud
 panel.Size=UDim2.new(1,-24,0,194)
 limit.MaxSize=Vector2.new(440,194)
 UI.type(indicator,"mono",12,UI.Color.Accent)
 UI.type(targetLabel,"heading",17,UI.Color.Text)
 UI.type(timer,"mono",12,UI.Color.Warning)
 for _,control in ipairs({previous,nextButton,modeButton}) do UI.focus(control) end
end
local flight = Flight.new(gui,UI)

local spectating = false
local mode = "Free"
local target
local targets = {}
local saved
local controls
local sessionConnections = {}
local watched = {}
local hidden = {}
local targetHidden = {}
local targetCharacter
local targetCharacterConnection
local departing = {}
local revision = 0
local focusedTarget
local streamInFlight = false
local lastStreamPosition
local lastStreamTime = 0
local refresh, enterFree, enterPerspective, selectTarget

local function firstPerson()
 player.CameraMode = Enum.CameraMode.LockFirstPerson
 player.CameraMinZoomDistance = 0.5
 player.CameraMaxZoomDistance = 0.5
end
local function playing()
 local status = RS:GetAttribute("GameMode") == "Scavenger" and player:GetAttribute("ScavengerStatus") or player:GetAttribute("ClassicStatus")
 return status == "Active"
end
local blockedGuis = {ScavengerMapHUD=true, ScavengerHUD=true, ScavengerMarketplace=true, WeaponShop=true, WeaponShopToggle=true, CustomMobileHotbar=true, BlasterGui=true, TouchGui=true}
local function hide(object)
 if object:IsA("ScreenGui") and blockedGuis[object.Name] then
  if hidden[object] == nil then hidden[object] = object.Enabled end
  object.Enabled = false
 elseif object.Name == "TeamPicker" and object:IsA("GuiObject") then
  if hidden[object] == nil then hidden[object] = object.Visible end
  object.Visible = false
 end
end
local function displayName(p)
 local value = p.DisplayName
 return type(value) == "string" and value ~= "" and value or p.Name
end
local function focus(p, force)
 if force or focusedTarget ~= p then
  focusedTarget = p
  -- The server validates target eligibility before changing replication focus.
  cameraEvent:FireServer(p and p.UserId or nil)
 end
end
local function restoreTarget()
 if targetCharacterConnection then targetCharacterConnection:Disconnect(); targetCharacterConnection = nil end
 for part, transparency in pairs(targetHidden) do
  if part.Parent then part.LocalTransparencyModifier = transparency end
 end
 table.clear(targetHidden)
 targetCharacter = nil
end
local function hideTargetPart(object)
 if object:IsA("BasePart") and (object.Name == "Head" or object:FindFirstAncestorOfClass("Accessory")) then
  if targetHidden[object] == nil then targetHidden[object] = object.LocalTransparencyModifier end
  object.LocalTransparencyModifier = 1
 end
end
local function concealTarget(character)
 if targetCharacter ~= character then
  restoreTarget()
  targetCharacter = character
  if character then
   for _, object in ipairs(character:GetDescendants()) do hideTargetPart(object) end
   targetCharacterConnection = character.DescendantAdded:Connect(hideTargetPart)
  end
 end
 -- Roblox's transparency controller can update this property between frames.
 for part in pairs(targetHidden) do if part.Parent then part.LocalTransparencyModifier = 1 end end
end
local function ownHumanoid()
 return player.Character and player.Character:FindFirstChildOfClass("Humanoid")
end
local function setButtonEnabled(b, enabled)
 b.Active = enabled
 b.Selectable = enabled
 b.AutoButtonColor = enabled
 b.TextTransparency = enabled and 0 or 0.5
end
local function updateLayout()
 local camera = workspace.CurrentCamera
 local compact = camera and camera.ViewportSize.Y < 430
 panel.Size = UDim2.new(1, -24, 0, compact and 132 or 190)
 indicator.Position = UDim2.fromOffset(12, compact and 1 or 5)
 indicator.Size = UDim2.new(1, -24, 0, compact and 18 or 22)
 targetLabel.Position = UDim2.fromOffset(12, compact and 20 or 27)
 targetLabel.Size = UDim2.new(1, -24, 0, compact and 23 or 30)
 timer.Position = UDim2.fromOffset(12, compact and 43 or 90)
 hint.Visible = not compact
end
local function updateHud()
 targetLabel.Text = mode == "Perspective" and target and ("Watching " .. displayName(target)) or "Free-Roam"
 local hasTargets = #targets > 0
 setButtonEnabled(previous, hasTargets)
 setButtonEnabled(nextButton, hasTargets)
 setButtonEnabled(modeButton, mode == "Perspective" or hasTargets)
 if mode == "Perspective" then
  modeButton.Text = "Return to Free-Roam  [F / D-pad ↑]"
  hint.Text = "← / → or D-pad: switch player • Character view approximation"
 else
  modeButton.Text = hasTargets and "Watch player  [F / D-pad ↑]" or "No living players to watch"
  if UIS.TouchEnabled and not UIS.KeyboardEnabled then
   hint.Text = "Fly with screen controls • Drag the world to look\nSpeed " .. flight:GetSpeed() .. " • + / − to adjust"
  elseif UIS.GamepadEnabled and not UIS.KeyboardEnabled then
   hint.Text = "Sticks: move / look • A / B: up / down • L3: faster"
  else
   hint.Text = "WASD: fly • Space / Ctrl: up / down • RMB: look\nShift: faster • + / −: speed (" .. flight:GetSpeed() .. ")"
  end
 end
end
enterFree = function()
 local camera = workspace.CurrentCamera
 local cframe = camera and camera.CFrame or lobbyView
 restoreTarget()
 mode = "Free"
 target = nil
 focus(nil, true)
 flight:Stop()
 flight:Start(cframe)
 updateHud()
end
selectTarget = function(p)
 if target ~= p then restoreTarget() end
 target = p
 focus(p)
 updateHud()
end
refresh = function()
 targets = {}
 for _, p in ipairs(Players:GetPlayers()) do
  local humanoid = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
  -- Include eligible players with streamed-out characters so server focus can
  -- load their parts without a selection deadlock.
  if p ~= player and p.Parent == Players and not departing[p] and p:GetAttribute("SOOSpectateEligible") == true and (not humanoid or humanoid.Health > 0) then
   table.insert(targets, p)
  end
 end
 table.sort(targets, function(a, b) return a.UserId < b.UserId end)
 if mode == "Perspective" and not table.find(targets, target) then
  if #targets > 0 then selectTarget(targets[1]) else enterFree() end
 end
 updateHud()
end
enterPerspective = function()
 refresh()
 if #targets == 0 then return end
 flight:Stop()
 mode = "Perspective"
 UIS.MouseBehavior = Enum.MouseBehavior.Default
 UIS.MouseIconEnabled = true
 selectTarget(targets[1])
end
local function cycle(direction)
 if not spectating then return end
 refresh()
 if #targets == 0 then return end
 if mode ~= "Perspective" then
  enterPerspective()
  if direction < 0 then selectTarget(targets[#targets]) end
  return
 end
 local index = table.find(targets, target) or 1
 selectTarget(targets[(index - 1 + direction) % #targets + 1])
end
local function toggleMode()
 if not spectating then return end
 if mode == "Perspective" then enterFree() else enterPerspective() end
end
previous.Activated:Connect(function() cycle(-1) end)
nextButton.Activated:Connect(function() cycle(1) end)
modeButton.Activated:Connect(toggleMode)
local function watch(p)
 if watched[p] then return end
 local connections = {}
 watched[p] = connections
 table.insert(connections, p:GetAttributeChangedSignal("SOOSpectateEligible"):Connect(refresh))
 table.insert(connections, p:GetPropertyChangedSignal("DisplayName"):Connect(updateHud))
 table.insert(connections, p.CharacterAdded:Connect(refresh))
 -- Render-time validation also catches Humanoid death and streamed part changes.
 table.insert(connections, p.CharacterRemoving:Connect(function()
  if target == p then restoreTarget() end
 end))
end
local function unwatch(p)
 for _, connection in ipairs(watched[p] or {}) do connection:Disconnect() end
 watched[p] = nil
end
local function restoreCamera()
 local camera = workspace.CurrentCamera
 if camera then
  camera.CameraType = Enum.CameraType.Custom
  local humanoid = ownHumanoid()
  if humanoid then camera.CameraSubject = humanoid
  else
   camera.CameraSubject = lobbySubject
   camera.CameraType = Enum.CameraType.Scriptable
   camera.CFrame = lobbyView
   camera.Focus = lobbySubject.CFrame
  end
 end
end
local function stop()
 if not spectating then return end
 spectating = false
 revision += 1
 Run:UnbindFromRenderStep("SOOSpectatorCamera")
 CAS:UnbindAction("SOOSpectatorModeControls")
 flight:Stop()
 restoreTarget()
 focus(nil, true)
 for _, connection in ipairs(sessionConnections) do connection:Disconnect() end
 table.clear(sessionConnections)
 for p in pairs(watched) do unwatch(p) end
 table.clear(departing)
 target = nil
 targets = {}
 mode = "Free"
 targetLabel.Text = "Free-Roam"
 gui.Enabled = false
 for object, value in pairs(hidden) do
  if object.Parent then
   if object:IsA("ScreenGui") then object.Enabled = value else object.Visible = value end
  end
 end
 table.clear(hidden)
 if controls then controls:Enable() end
 if saved then
  player.CameraMode = saved.Mode
  player.CameraMinZoomDistance = saved.Min
  player.CameraMaxZoomDistance = saved.Max
  UIS.MouseBehavior = saved.Mouse
  UIS.MouseIconEnabled = saved.Icon
  Prompts.Enabled = saved.Prompts
  local camera = workspace.CurrentCamera
  if camera then camera.FieldOfView = saved.Fov end
  pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, saved.Backpack) end)
 end
 restoreCamera()
 saved = nil
 if playing() then firstPerson() end
end
local function requestFreeStream(position)
 if not workspace.StreamingEnabled or streamInFlight or os.clock() - lastStreamTime < 2 then return end
 if lastStreamPosition and (lastStreamPosition - position).Magnitude < 64 then return end
 streamInFlight = true
 lastStreamPosition = position
 lastStreamTime = os.clock()
 local token = revision
 task.spawn(function()
  -- Bounded local streaming requests; no camera feed or private match metadata.
  pcall(function() player:RequestStreamAroundAsync(position, 2) end)
  if token == revision then streamInFlight = false end
 end)
end
local function start()
 if spectating then return end
 spectating = true
 revision += 1
 local backpack = false
 pcall(function() backpack = StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Backpack) end)
 local initialCamera = workspace.CurrentCamera
 saved = {Mode=player.CameraMode, Min=player.CameraMinZoomDistance, Max=player.CameraMaxZoomDistance, Mouse=UIS.MouseBehavior, Icon=UIS.MouseIconEnabled, Backpack=backpack, Prompts=Prompts.Enabled, Fov=initialCamera and initialCamera.FieldOfView or 70}
 if initialCamera then initialCamera.FieldOfView = 70 end
 player.CameraMode = Enum.CameraMode.Classic
 if controls then controls:Disable() end
 Prompts.Enabled = false
 pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)
 for _, object in ipairs(playerGui:GetDescendants()) do hide(object) end
 table.insert(sessionConnections, playerGui.DescendantAdded:Connect(hide))
 table.insert(sessionConnections, Players.PlayerAdded:Connect(function(p) watch(p); refresh() end))
 table.insert(sessionConnections, Players.PlayerRemoving:Connect(function(p)
  departing[p] = true
  unwatch(p)
  refresh()
 end))
 table.insert(sessionConnections, UIS.InputBegan:Connect(function(input, processed)
  if processed or UIS:GetFocusedTextBox() then return end
  if input.KeyCode == Enum.KeyCode.Left then cycle(-1)
  elseif input.KeyCode == Enum.KeyCode.Right then cycle(1)
  elseif input.KeyCode == Enum.KeyCode.F then toggleMode() end
 end))
 -- Reserve these spectator shortcuts before Roblox GUI navigation consumes the
 -- D-pad. Do not take keyboard/chat input or create another camera controller.
 CAS:BindActionAtPriority("SOOSpectatorModeControls", function(_, state, input)
  if not spectating or UIS:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
  if state == Enum.UserInputState.Begin then
   if input.KeyCode == Enum.KeyCode.DPadLeft then cycle(-1)
   elseif input.KeyCode == Enum.KeyCode.DPadRight then cycle(1)
   elseif input.KeyCode == Enum.KeyCode.DPadUp then toggleMode() end
  end
  return Enum.ContextActionResult.Sink
 end, false, Enum.ContextActionPriority.High.Value + 1, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight, Enum.KeyCode.DPadUp)
 for _, p in ipairs(Players:GetPlayers()) do watch(p) end
 mode = "Free"
 refresh()
 enterFree()
 streamInFlight = false
 lastStreamPosition = nil
 lastStreamTime = 0
 gui.Enabled = true
 Run:BindToRenderStep("SOOSpectatorCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
  if not spectating then return end
  refresh()
  updateLayout()
  Prompts.Enabled = false
  local humanoid = ownHumanoid()
  if humanoid then humanoid:UnequipTools() end
  for object in pairs(hidden) do if object.Parent then hide(object) end end
  local camera = workspace.CurrentCamera
  if camera then
   camera.CameraType = Enum.CameraType.Scriptable
   camera.CameraSubject = lobbySubject
   camera.FieldOfView = 70
   if mode == "Free" then
    camera.CFrame = flight:Step(dt)
    camera.Focus = camera.CFrame * CFrame.new(0, 0, -24)
    requestFreeStream(camera.CFrame.Position)
   elseif target then
    local character = target.Character
    local head = character and character:FindFirstChild("Head")
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local view
    -- This is replicated head orientation, not private camera pitch, FOV, or
    -- weapon presentation. No exact target camera feed is replicated.
    if head and head:IsA("BasePart") then view = head.CFrame * CFrame.new(0, 0.15, -0.15)
    elseif root and root:IsA("BasePart") then view = root.CFrame * CFrame.new(0, 1.5, -0.15) end
    concealTarget(character)
    if view then
     camera.CFrame = view
     camera.Focus = view * CFrame.new(0, 0, -24)
    else
     hint.Text = "Waiting for character to stream… • F / D-pad ↑: Free-Roam"
    end
   end
  end
  local round = RS:GetAttribute("GameMode") == "Scavenger" and RS:FindFirstChild("Scavenger") or RS:FindFirstChild("TDM")
  local remaining = math.max(0, math.ceil((round and round:GetAttribute("Deadline") or 0) - workspace:GetServerTimeNow()))
  timer.Text = string.format("Round remaining  %d:%02d", math.floor(remaining / 60), remaining % 60)
 end)
end
local function sync()
 if player:GetAttribute("SOOSpectating") == true then
  task.defer(function() if player:GetAttribute("SOOSpectating") == true then start() end end)
 else stop() end
end
player:GetAttributeChangedSignal("SOOSpectating"):Connect(sync)
-- Either participation or spectator attributes may arrive first on deployment.
for _, attribute in ipairs({"ScavengerStatus", "ClassicStatus"}) do
 player:GetAttributeChangedSignal(attribute):Connect(function()
  if not spectating and not player:GetAttribute("SOOSpectating") and playing() then firstPerson() end
 end)
end
-- Permanent hooks restore the subject when a round ends without a character.
-- Target, input, and render hooks exist only in the active spectator session.
player.CharacterAdded:Connect(function(character)
 local token = revision
 task.spawn(function()
  local humanoid = character:WaitForChild("Humanoid", 10)
  if humanoid and player.Character == character and token == revision and not spectating then restoreCamera() end
 end)
end)
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() if not spectating then restoreCamera() end end)
cameraEvent.OnClientEvent:Connect(function()
 if spectating or player:GetAttribute("SOOSpectating") then
  task.defer(function() if not spectating and not player:GetAttribute("SOOSpectating") and playing() then firstPerson() end end)
  return
 end
 firstPerson()
end)
task.spawn(function()
 local module = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 10)
 if module then
  local ok, result = pcall(function() return require(module):GetControls() end)
  if ok then controls = result; if spectating then controls:Disable() end end
 end
end)
sync()
