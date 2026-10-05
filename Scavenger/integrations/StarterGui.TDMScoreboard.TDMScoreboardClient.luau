if game:GetService("ReplicatedStorage"):GetAttribute("GameMode") == "Scavenger" then
 local gui=script.Parent:WaitForChild("TDMScoreboardGui");gui.Enabled=false;return
end
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local tdmRemotes = ReplicatedStorage.TDM
local updateScoresRemote = tdmRemotes.UpdateScores
local roundEndRemote = tdmRemotes.RoundEnd
local roundStartRemote = tdmRemotes.RoundStart
local killFeedRemote = tdmRemotes.KillFeed
local teamJoinFeedRemote = tdmRemotes.TeamJoinFeed
local selectTeamRemote = tdmRemotes.SelectTeam

-- Wait for the GUI to be replicated to the player
-- The TDMScoreboardGui is inside a TDMScoreboard folder in StarterGui,
-- so it replicates to PlayerGui.TDMScoreboard.TDMScoreboardGui
local tdmFolder = playerGui:WaitForChild("TDMScoreboard", 10)
if not tdmFolder then return end
local screenGui = tdmFolder:WaitForChild("TDMScoreboardGui", 10)
if not screenGui then return end

local teamPicker = screenGui.TeamPicker
local scoreboard = screenGui.Scoreboard
local killFeed = screenGui.KillFeed
local roundEndOverlay = screenGui.RoundEndOverlay
local intermissionPanel = screenGui.IntermissionPanel

local blueButton = teamPicker.ButtonContainer.BlueButton
local redButton = teamPicker.ButtonContainer.RedButton
local blueScoreLabel = scoreboard.BlueSection.Score
local redScoreLabel = scoreboard.RedSection.Score
local timerLabel = scoreboard.TimerSection.Time
local winnerLabel = roundEndOverlay.ResultPanel.WinnerLabel
local finalBlueScore = roundEndOverlay.ResultPanel.ScoresContainer.FinalBlueScore
local finalRedScore = roundEndOverlay.ResultPanel.ScoresContainer.FinalRedScore
local intermissionCountdown = intermissionPanel.Countdown

-----------------------------------------
-- TEAM SELECTION
-----------------------------------------
local teamPicked = false

local function updateTeamPickerVisibility()
	-- Only show the team picker when the player has no team yet
	-- Players who already have a team can switch via the StatBoard (Tab key)
	if player.Team and not player.Neutral then
		teamPicker.Visible = false
	else
		teamPicker.Visible = true
	end
end

blueButton.MouseButton1Click:Connect(function()
	if teamPicked then return end
	teamPicked = true
	teamPicker.Visible = false
	selectTeamRemote:FireServer("Blue")
end)

redButton.MouseButton1Click:Connect(function()
	if teamPicked then return end
	teamPicked = true
	teamPicker.Visible = false
	selectTeamRemote:FireServer("Red")
end)

player:GetPropertyChangedSignal("Team"):Connect(updateTeamPickerVisibility)
updateTeamPickerVisibility()

-----------------------------------------
-- SCOREBOARD UPDATES
-----------------------------------------
local function formatTime(seconds: number): string
	if seconds < 0 then
		-- Intermission countdown
		local absSeconds = math.abs(seconds)
		return tostring(absSeconds)
	end
	local mins = math.floor(seconds / 60)
	local secs = seconds % 60
	return string.format("%d:%02d", mins, secs)
end

updateScoresRemote.OnClientEvent:Connect(function(blue: number, red: number, timeLeft: number)
	blueScoreLabel.Text = tostring(blue)
	redScoreLabel.Text = tostring(red)
	timerLabel.Text = formatTime(timeLeft)

	-- Show scoreboard during round or intermission
	if timeLeft > 0 then
		scoreboard.Visible = true
		intermissionPanel.Visible = false
	elseif timeLeft < 0 then
		scoreboard.Visible = true
		intermissionPanel.Visible = true
		intermissionCountdown.Text = tostring(math.abs(timeLeft))
	end
end)

-----------------------------------------
-- ROUND START
-----------------------------------------
roundStartRemote.OnClientEvent:Connect(function()
	scoreboard.Visible = true
	intermissionPanel.Visible = false
	roundEndOverlay.Visible = false
end)

-----------------------------------------
-- ROUND END
-----------------------------------------
roundEndRemote.OnClientEvent:Connect(function(winner: string, blue: number, red: number)
	roundEndOverlay.Visible = true
	scoreboard.Visible = false
	intermissionPanel.Visible = false

	if winner == "Blue" then
		winnerLabel.Text = "BLUE TEAM WINS"
		winnerLabel.TextColor3 = Color3.fromRGB(80, 160, 255)
	elseif winner == "Red" then
		winnerLabel.Text = "RED TEAM WINS"
		winnerLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
	else
		winnerLabel.Text = "DRAW"
		winnerLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
	end

	finalBlueScore.Text = "BLUE  " .. tostring(blue)
	finalRedScore.Text = "RED  " .. tostring(red)
end)

-----------------------------------------
-- FEED ENTRY HELPER
-----------------------------------------
local KILL_FEED_DISPLAY_TIME = 5
local TEAM_JOIN_FEED_DISPLAY_TIME = 5

local function createFeedEntry(entryFrame: Frame, displayTime: number)
	-- Auto-remove after display time
	task.delay(displayTime, function()
		if entryFrame.Parent then
			-- Fade out
			local stroke = entryFrame:FindFirstChildOfClass("UIStroke")
			for i = 1, 10 do
				entryFrame.BackgroundTransparency = 0.15 + (i / 10) * 0.85
				for _, child in entryFrame:GetChildren() do
					if child:IsA("TextLabel") then
						child.TextTransparency = i / 10
					end
				end
				if stroke then
					stroke.Transparency = i / 10
				end
				task.wait(0.05)
			end
			entryFrame.Parent = nil
		end
	end)
end

-----------------------------------------
-- KILL FEED
-----------------------------------------

killFeedRemote.OnClientEvent:Connect(function(killerName: string, victimName: string, killerColor: Color3)
	-- Create a kill feed entry
	local entry = Instance.new("Frame")
	entry.Name = "KillEntry"
	entry.Size = UDim2.new(0, 260, 0, 28)
	entry.BackgroundColor3 = Color3.fromRGB(18, 18, 25)
	entry.BackgroundTransparency = 1
	entry.BorderSizePixel = 0
	entry.Parent = killFeed

	local entryCorner = Instance.new("UICorner")
	entryCorner.CornerRadius = UDim.new(0, 0)
	entryCorner.Parent = entry

	local entryStroke = Instance.new("UIStroke")
	entryStroke.Color = Color3.fromRGB(45, 45, 65)
	entryStroke.Thickness = 0
	entryStroke.Parent = entry

	local entryLayout = Instance.new("UIListLayout")
	entryLayout.FillDirection = Enum.FillDirection.Horizontal
	entryLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	entryLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	entryLayout.Padding = UDim.new(0, 6)
	entryLayout.Parent = entry

	local entryPadding = Instance.new("UIPadding")
	entryPadding.PaddingLeft = UDim.new(0, 10)
	entryPadding.PaddingRight = UDim.new(0, 10)
	entryPadding.Parent = entry

	local killerLabel = Instance.new("TextLabel")
	killerLabel.Size = UDim2.new(0, 90, 0, 28)
	killerLabel.BackgroundTransparency = 1
	killerLabel.Text = killerName
	killerLabel.TextColor3 = killerColor
	killerLabel.TextXAlignment = Enum.TextXAlignment.Right
	killerLabel.Font = Enum.Font.Oswald
	killerLabel.TextSize = 13
	killerLabel.Parent = entry
	killerLabel.TextScaled=true
	killerLabel.TextStrokeTransparency=0.77
	killerLabel.TextStrokeColor3=Color3.fromRGB(255, 255, 255)

	local arrowLabel = Instance.new("TextLabel")
	arrowLabel.Size = UDim2.new(0, 48, 0, 28)
	arrowLabel.BackgroundTransparency = 1
	arrowLabel.Text = "Killed"
	arrowLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	arrowLabel.Font = Enum.Font.Oswald
	arrowLabel.TextSize = 13
	arrowLabel.Parent = entry
	arrowLabel.TextScaled=true
	arrowLabel.TextStrokeTransparency=0.77
	arrowLabel.TextStrokeColor3=Color3.fromRGB(0,0,0)

	local victimLabel = Instance.new("TextLabel")
	victimLabel.Size = UDim2.new(0, 90, 0, 28)
	victimLabel.BackgroundTransparency = 1
	victimLabel.Text = victimName
	victimLabel.TextColor3 = Color3.fromRGB(170, 0, 0)
	victimLabel.Font = Enum.Font.Oswald
	victimLabel.TextSize = 13
	victimLabel.Parent = entry
	victimLabel.TextScaled=true
	victimLabel.TextStrokeTransparency=0.77
	victimLabel.TextStrokeColor3=Color3.fromRGB(255, 255, 255)

	createFeedEntry(entry, KILL_FEED_DISPLAY_TIME)
end)

-----------------------------------------
-- TEAM JOIN FEED
-----------------------------------------

teamJoinFeedRemote.OnClientEvent:Connect(function(playerName: string, teamName: string, teamColor: Color3)
	-- Create a team join feed entry
	local entry = Instance.new("Frame")
	entry.Name = "TeamJoinEntry"
	entry.Size = UDim2.new(0, 260, 0, 28)
	entry.BackgroundColor3 = Color3.fromRGB(18, 18, 25)
	entry.BackgroundTransparency = 1
	entry.BorderSizePixel = 0
	entry.Parent = killFeed

	local entryCorner = Instance.new("UICorner")
	entryCorner.CornerRadius = UDim.new(0, 0)
	entryCorner.Parent = entry

	local entryStroke = Instance.new("UIStroke")
	entryStroke.Color = Color3.fromRGB(45, 45, 65)
	entryStroke.Thickness = 0
	entryStroke.Parent = entry

	local entryLayout = Instance.new("UIListLayout")
	entryLayout.FillDirection = Enum.FillDirection.Horizontal
	entryLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	entryLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	entryLayout.Padding = UDim.new(0, 6)
	entryLayout.Parent = entry

	local entryPadding = Instance.new("UIPadding")
	entryPadding.PaddingLeft = UDim.new(0, 10)
	entryPadding.PaddingRight = UDim.new(0, 10)
	entryPadding.Parent = entry

	local playerLabel = Instance.new("TextLabel")
	playerLabel.Size = UDim2.new(0, 90, 0, 28)
	playerLabel.BackgroundTransparency = 1
	playerLabel.Text = playerName
	playerLabel.TextColor3 = teamColor
	playerLabel.TextXAlignment = Enum.TextXAlignment.Right
	playerLabel.Font = Enum.Font.Oswald
	playerLabel.TextSize = 13
	playerLabel.Parent = entry
	playerLabel.TextScaled = true

	local joinedLabel = Instance.new("TextLabel")
	joinedLabel.Size = UDim2.new(0, 50, 0, 28)
	joinedLabel.BackgroundTransparency = 1
	joinedLabel.Text = "joined"
	joinedLabel.TextColor3 = Color3.fromRGB(0, 0, 0)
	joinedLabel.Font = Enum.Font.Oswald
	joinedLabel.TextSize = 13
	joinedLabel.Parent = entry
	joinedLabel.TextScaled = true
	joinedLabel.TextStrokeTransparency=0.77
	joinedLabel.TextStrokeColor3=Color3.fromRGB(255,255,255)
	
	local teamLabel = Instance.new("TextLabel")
	teamLabel.Size = UDim2.new(0, 90, 0, 28)
	teamLabel.BackgroundTransparency = 1
	teamLabel.Text = teamName .. " Team"
	teamLabel.TextColor3 = teamColor
	teamLabel.Font = Enum.Font.Oswald
	teamLabel.TextSize = 13
	teamLabel.Parent = entry
	teamLabel.TextScaled = true

	createFeedEntry(entry, TEAM_JOIN_FEED_DISPLAY_TIME)
end)

-----------------------------------------
-- INITIAL STATE
-----------------------------------------
scoreboard.Visible = false
roundEndOverlay.Visible = false
intermissionPanel.Visible = false