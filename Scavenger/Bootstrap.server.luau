if game.ReplicatedStorage:GetAttribute("GameMode")~="Scavenger" then return end
local service=require(script.Parent.Service)
service.Init()
require(script.Parent.BossService).Init(service)
