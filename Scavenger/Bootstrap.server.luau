if game.ReplicatedStorage:GetAttribute("GameMode")~="Scavenger" then return end
require(script.Parent.Service).Init()
