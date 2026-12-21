if game.ReplicatedStorage:GetAttribute("GameMode")~="Scavenger" then return end
local service=require(script.Parent.Service)
local multiplayer=require(script.Parent.Matchmaking)
service.Init(multiplayer)
if not multiplayer.IsMatch then return end
require(script.Parent.BossService).Init(service)
require(script.Parent.SchoolBotService).Init(service)
