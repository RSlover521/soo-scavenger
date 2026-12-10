local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local scavenger = ReplicatedStorage:WaitForChild("Scavenger")
require(scavenger:WaitForChild("Audio")).Start(Players.LocalPlayer)
