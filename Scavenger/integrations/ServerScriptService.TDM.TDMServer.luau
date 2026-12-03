if game:GetService("ReplicatedStorage"):GetAttribute("GameMode")=="Scavenger" then return end
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local SSS=game:GetService("ServerScriptService")
local SpectatorBody=require(SSS.Scavenger.SpectatorBody)
local TeleportService=game:GetService("TeleportService")
local Teams=game:GetService("Teams")
local remotes=RS.TDM
local roundPhase=SSS.Shop.RoundPhase
local firstPerson=RS:WaitForChild("FirstPersonEvent")
local MAIN_GAME_PLACE_ID=131140113742026
local ROUND_TIME=600;local INTERMISSION_TIME=5;local RESULTS_TIME=10;local RESPAWN_DELAY=5
local WAITING_POSITION=Vector3.new(-0.842,125,84.499)
local blueScore=0;local redScore=0;local timeRemaining=ROUND_TIME
local roundActive=false;local roundId=0;local deployed=false
-- Classic's existing manager owns participation; no second round loop is added.
local states={};local finishIfEmpty
local function alive(player)
 local ch=player.Character;local h=ch and ch:FindFirstChildOfClass("Humanoid");local root=ch and ch:FindFirstChild("HumanoidRootPart")
 return h and h.Health>0 and root,h
end
local function audience(player)
 local s=states[player]
 player:SetAttribute("SOOSpectating",not not (roundActive and s and s.Status=="Eliminated"))
 player:SetAttribute("SOOSpectateEligible",not not (roundActive and s and s.Status=="Active" and alive(player)))
 SpectatorBody.Set(player,player:GetAttribute("SOOSpectating"))
 player:SetAttribute("ClassicStatus",s and s.Status or "Waiting")
 if s then
  local target=s.SpectateTarget;local other=target and states[target]
  if not player:GetAttribute("SOOSpectating") or not other or not target.Parent or other.Status~="Active" or not alive(target) then
   s.SpectateTarget=nil;player.ReplicationFocus=nil
  else player.ReplicationFocus=alive(target) end
 end
end
firstPerson.OnServerEvent:Connect(function(p,userId)
 local s=states[p];if not s or not roundActive or s.Status~="Eliminated" then return end
 if userId==nil then s.SpectateTarget=nil;p.ReplicationFocus=nil;return end
 if type(userId)~="number" or userId~=userId or userId%1~=0 or math.abs(userId)>9007199254740991 then return end
 local target=Players:GetPlayerByUserId(userId);local other=target and states[target]
 if not target or target==p or not other or other.Status~="Active" or not alive(target) then return end
 s.SpectateTarget=target;p.ReplicationFocus=alive(target)
end)
local function broadcastScores() remotes.UpdateScores:FireAllClients(blueScore,redScore,timeRemaining) end
local function waiting(player)
 local root,h=alive(player);if not root then return end
 root.Anchored=player:GetAttribute("SOOSpectating")==true
 root.AssemblyLinearVelocity=Vector3.zero
 player.Character:PivotTo(CFrame.new(WAITING_POSITION))
 h:UnequipTools()
 if not player.Character:FindFirstChild("SOOSafe") then
  local ff=Instance.new("ForceField");ff.Name="SOOSafe";ff.Visible=false;ff.Parent=player.Character
 end
end
local function deploy(player)
 local s=states[player];local root=alive(player)
 if not roundActive or not s or s.Status=="Eliminated" or not root or not player.Team or player.Neutral then return end
 local spawn=workspace:FindFirstChild(player.Team.Name.."Spawn");if not spawn then return end
 s.Status="Active";s.Round=roundId;deployed=true;audience(player)
 root.Anchored=false
 local ff=player.Character:FindFirstChild("SOOSafe");if ff then ff:Destroy() end
 player.Character:PivotTo(spawn.CFrame+Vector3.new(0,3,0))
 firstPerson:FireClient(player)
end
local function eliminate(player)
 local s=states[player];if not s or s.Status=="Eliminated" or not roundActive then return end
 s.Status="Eliminated";audience(player)
 player:SetAttribute("Deaths",(player:GetAttribute("Deaths") or 0)+1)
 waiting(player)
 -- Let the existing Blaster kill/Coins callbacks finish before ending the round.
 task.defer(finishIfEmpty)
end
local function onCharacter(player,ch)
 local h=ch:WaitForChild("Humanoid",10);local root=ch:WaitForChild("HumanoidRootPart",10)
 if not h or not root or not states[player] or player.Character~=ch then return end
 local function died()
  if player.Character~=ch then return end
  eliminate(player);audience(player)
  task.delay(RESPAWN_DELAY,function()
   if player.Parent and states[player] and player.Character==ch and not player:GetAttribute("SOOSpectating") then player:LoadCharacter() end
  end)
 end
 h.Died:Connect(died)
 if h.Health<=0 then died();return end
 ch.ChildAdded:Connect(function(tool)
  if tool:IsA("Tool") and player:GetAttribute("SOOSpectating") then h:UnequipTools() end
 end)
 waiting(player);deploy(player);audience(player)
end
local function onPlayerAdded(player)
 if states[player] then return end
 states[player]={Status="Waiting",Round=-1}
 player.Neutral=true;player.Team=nil
 player:SetAttribute("Kills",0);player:SetAttribute("Deaths",0);audience(player)
 local initialCharacter=player.Character
 player.CharacterAdded:Connect(function(ch)onCharacter(player,ch)end)
 player.CharacterRemoving:Connect(function(ch)
  -- Replacing a pre-manager character is initialization, not a round reset.
  if ch==initialCharacter then initialCharacter=nil
  elseif player.Character==ch then eliminate(player) end
  SpectatorBody.Clear(player)
 end)
 player:LoadCharacter()
end
remotes.SelectTeam.OnServerEvent:Connect(function(player,teamName)
 if typeof(teamName)~="string" or (teamName~="Blue" and teamName~="Red") then return end
 local s=states[player];if not s or (roundActive and s.Status=="Eliminated") then return end
 local team=Teams:FindFirstChild(teamName);if not team then return end
 local switching=player.Team~=nil and not player.Neutral
 player.Team=team;player.Neutral=false
 remotes.TeamJoinFeed:FireAllClients(player.Name,team.Name,team.TeamColor.Color)
 if switching then
  player:SetAttribute("Kills",0);player:SetAttribute("Deaths",0)
  local _,h=alive(player);if h then h.Health=0 end
 else deploy(player) end
end)
SSS.Blaster.Events.Eliminated.Event:Connect(function(killer,hum)
 if hum:GetAttribute("SOOSchoolBot") or (hum.Parent and hum.Parent:GetAttribute("SOOSchoolBot")) then return end
 if not roundActive or not killer or not killer.Parent or not states[killer] or states[killer].Status~="Active" then return end
 if hum:GetAttribute("SOOClassicCounted") then return end;hum:SetAttribute("SOOClassicCounted",true)
 local victim=Players:GetPlayerFromCharacter(hum.Parent)
 killer:SetAttribute("Kills",(killer:GetAttribute("Kills") or 0)+1)
 if killer.Team then
  if killer.Team.Name=="Blue" then blueScore+=1 elseif killer.Team.Name=="Red" then redScore+=1 end
  remotes.KillFeed:FireAllClients(killer.Name,victim and victim.Name or "???",killer.Team.TeamColor.Color)
  broadcastScores()
 end
end)
local function endRound()
 if not roundActive then return end
 roundActive=false;timeRemaining=0;remotes:SetAttribute("Phase","Results");remotes:SetAttribute("Deadline",0)
 for player,s in pairs(states) do
  s.Status="Waiting";audience(player);waiting(player)
  if player.Parent and not alive(player) then
   task.defer(function()if states[player]==s and player.Parent and not roundActive and not alive(player) then player:LoadCharacter() end end)
  end
 end
 broadcastScores()
end
finishIfEmpty=function()
 if not roundActive or not deployed then return end
 for p,s in pairs(states) do if p.Parent and s.Status=="Active" and alive(p) then return end end
 endRound()
end
local function runIntermission()
 remotes:SetAttribute("Phase","Intermission");remotes:SetAttribute("Deadline",workspace:GetServerTimeNow()+INTERMISSION_TIME)
 for i=INTERMISSION_TIME,1,-1 do timeRemaining=-i;broadcastScores();task.wait(1) end
end
local function runRound()
 blueScore=0;redScore=0;roundActive=true;roundId+=1;deployed=false;timeRemaining=ROUND_TIME
 remotes:SetAttribute("Phase","Active");remotes:SetAttribute("Deadline",workspace:GetServerTimeNow()+ROUND_TIME)
 roundPhase:Fire("start")
 for player,s in pairs(states) do
  s.Status="Waiting";audience(player);player:SetAttribute("Kills",0);player:SetAttribute("Deaths",0);deploy(player)
 end
 remotes.RoundStart:FireAllClients();broadcastScores()
 for i=ROUND_TIME,1,-1 do
  if not roundActive then break end
  timeRemaining=i;broadcastScores();finishIfEmpty();task.wait(1)
 end
 endRound()
end
local function runResults()
 local winner=blueScore>redScore and "Blue" or (redScore>blueScore and "Red" or "Tie")
 remotes.RoundEnd:FireAllClients(winner,blueScore,redScore);roundPhase:Fire("end")
 task.wait(RESULTS_TIME)
 for _,player in ipairs(Players:GetPlayers()) do if player.Team and not player.Neutral and player.Parent then player:LoadCharacter() end end
end
remotes.LeaveRoom.OnServerEvent:Connect(function(player)TeleportService:Teleport(MAIN_GAME_PLACE_ID,player)end)
Players.CharacterAutoLoads=false
Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(function(player)
 player.ReplicationFocus=nil
 SpectatorBody.Clear(player)
 states[player]=nil;player:SetAttribute("SOOSpectating",false);player:SetAttribute("SOOSpectateEligible",false)
 player:SetAttribute("Kills",nil);player:SetAttribute("Deaths",nil);finishIfEmpty()
end)
for _,player in ipairs(Players:GetPlayers()) do onPlayerAdded(player) end
-- Recontain a reset/respawned spectator and refresh stale target eligibility.
task.spawn(function()
 while true do
  for p,s in pairs(states) do
   audience(p)
   if s.Status~="Active" then waiting(p) end
  end
  task.wait(0.5)
 end
end)
task.spawn(function()while true do runIntermission();runRound();runResults() end end)
