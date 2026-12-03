-- Real MissionUI callbacks and sizes. Actual engine rendering is tested separately.
do
	local me=player();Players.LocalPlayer=me;local pg=object('PlayerGui','PlayerGui',me)
	local function dim(xs,xo,ys,yo)return {X={Scale=xs,Offset=xo},Y={Scale=ys,Offset=yo}}end
	local udim2={new=dim,fromOffset=function(x,y)return dim(0,x,0,y)end,fromScale=function(x,y)return dim(x,0,y,0)end}
	local function ui(class)local o=object(class);o.Activated=signal();o.Visible=true;o.Enabled=true;o.AbsoluteSize={X=1280,Y=662};return o end
	local input=object('UserInputService');input.InputBegan=signal();input.MouseBehavior='LockCenter';input.MouseIconEnabled=false
	services.UserInputService=input;Run.RenderStepped=signal();services.GuiService={};local fireBlocked=false
	services.ContextActionService={BindActionAtPriority=function()fireBlocked=true end,UnbindAction=function()fireBlocked=false end}
	env.Enum.KeyCode.L='L';env.Enum.KeyCode.ButtonB='ButtonB';env.Enum.UserInputType={MouseButton1='MouseButton1',MouseButton2='MouseButton2'};env.Enum.ContextActionResult={Sink='Sink'}
	local screen=ui('ScreenGui');screen.Name='ScavengerHUD';screen.Parent=pg;local nav=screen
	local module=loadSource('MissionUI.luau',{Instance={new=ui},UDim2=udim2,UDim={new=function(s,o)return {Scale=s,Offset=o}end},Vector2={new=function(x,y)return {X=x,Y=y}end}})
	local requests={};local controller=module.Start({Gui=screen,Nav=nav,Request=function(...)table.insert(requests,{...})end})
	local st={ScavengerCash=0};local M=moduleValues.Missions;M.Init(st,nil);M.Deploy(st,1)
	local function send(tutorial,result)
		controller.Apply({Status='Active',Phase='Active',Tutorial=tutorial or {Completed=true,Stage='Complete'},Missions=M.Snapshot(st),ActionResult=result})
	end
	send({Stage='Find'})
	check('mission tracker yields to active onboarding',not screen.MissionTracker.Visible and not pg:GetAttribute('ScavengerMissionTrackerVisible'))
	send();check('completed onboarding enables optional mission tracker',screen.MissionTracker.Visible and screen.MissionTracker:FindFirstChild('Name').Text=='First Discovery')
	check('tracker detail clears its minimize control',screen.MissionTracker.Progress.Position.Y.Offset>=screen.MissionTracker.Minimize.Position.Y.Offset+screen.MissionTracker.Minimize.Size.Y.Offset)
	send({Completed=true,Reviewing=true});check('tutorial replay takes priority over mission tracker',not screen.MissionTracker.Visible)
	send();nav.OpenMissions.Activated:Fire();Run.RenderStepped:Fire()
	local panel=screen.Missions;local first=panel.List.first_discovery
	check('mission navigation opens scrollable panel releases cursor and blocks firing',panel.Visible and pg:GetAttribute('ScavengerMissionsOpen') and input.MouseBehavior=='Default' and input.MouseIconEnabled and fireBlocked)
	check('mission UI includes authoritative rarity description reward and progress',first:FindFirstChild('Name').Text=='First Discovery' and first.Rarity.Text:find('$500',1,true) and first.Rarity.Text:find('COMMON',1,true) and first.Progress.Text:find('0 / 1',1,true) and not first.Claim.Active)
	M.Search(st,1,'C01','Chest');send()
	check('validated mission completion enables Claim Reward with notification',first.Claim.Active and first.Claim.Text=='Claim Reward' and panel.Feedback.Text:find('completed',1,true))
	first.Claim.Activated:Fire();first.Claim.Activated:Fire()
	check('client coalesces rapid claim clicks and submits only mode and mission ID',#requests==1 and requests[1][1]=='Claim' and requests[1][2]=='first_discovery' and requests[1][3]==nil and first.Claim.Text=='Saving…')
	M.Claim(st,'first_discovery');send(nil,{Mission={Ok=true,Mode='Claim',Id='first_discovery',Message='Reward claimed: $500 Cash.'}})
	check('confirmed claimed state disables duplicate button',not first.Claim.Active and first.Claim.Text=='Reward claimed' and first.Progress.Text:find('REWARD CLAIMED',1,true))
	panel.List.treasure_hunter.Track.Activated:Fire()
	check('track action submits stable mission preference',requests[#requests][1]=='Track' and requests[#requests][2]=='treasure_hunter' and requests[#requests][3]==false)
	M.Preference(st,'treasure_hunter',false);send();panel.TrackerPreference.Activated:Fire()
	check('tracker hide action submits explicit preference',requests[#requests][3]==true)
	M.Preference(st,'treasure_hunter',true);send();panel.Close.Activated:Fire();Run.RenderStepped:Fire()
	check('mission close restores cursor and hidden tracker preference',not panel.Visible and not screen.MissionTracker.Visible and input.MouseBehavior=='LockCenter' and not input.MouseIconEnabled and not fireBlocked)
	M.Preference(st,'treasure_hunter',false);send()
	for _,view in ipairs({{X=1280,Y=662},{X=800,Y=550},{X=320,Y=510},{X=750,Y=323},{X=568,Y=262},{X=480,Y=320}})do
		screen.AbsoluteSize=view;Run.RenderStepped:Fire();nav.OpenMissions.Activated:Fire();Run.RenderStepped:Fire()
		check('mission panel and scroll fit safe viewport '..view.X..'x'..view.Y,panel.Size.X.Offset<=view.X-12 and panel.Size.Y.Offset<=view.Y-12 and panel.Size.Y.Offset+panel.List.Size.Y.Offset>40)
		panel.Close.Activated:Fire();Run.RenderStepped:Fire()
		local t=screen.MissionTracker
		check('visible mission tracker fits viewport '..view.X..'x'..view.Y,not t.Visible or (t.Position.X.Offset+t.Size.X.Offset<=view.X and t.Position.Y.Offset-t.Size.Y.Offset>=0))
		check('mission tracker clears bottom navigation '..view.X..'x'..view.Y,not t.Visible or t.Position.Y.Offset<=view.Y-56)
	end
	screen.AbsoluteSize={X=750,Y=323};pg:SetAttribute('ScavengerBossVisible',true);Run.RenderStepped:Fire()
	check('short phone boss encounter takes priority over optional mission tracker',not screen.MissionTracker.Visible)
	pg:SetAttribute('ScavengerBossVisible',false);Run.RenderStepped:Fire()
	check('mission tracker resumes after short phone boss warning ends',screen.MissionTracker.Visible)
	screen.AbsoluteSize={X=1280,Y=662};pg:SetAttribute('ScavengerInventoryOpen',true);Run.RenderStepped:Fire()
	check('inventory hides mission tracker and prevents mission modal overlap',not screen.MissionTracker.Visible and not panel.Visible)
	pg:SetAttribute('ScavengerInventoryOpen',false);pg:SetAttribute('ScavengerHelpOpen',true);Run.RenderStepped:Fire()
	check('Help instructions hide mission tracker',not screen.MissionTracker.Visible)
	pg:SetAttribute('ScavengerHelpOpen',false);nav.OpenMissions.Activated:Fire();input.InputBegan:Fire({KeyCode='ButtonB'},true)
	check('gamepad back closes Missions and restores controls',not panel.Visible and not fireBlocked)
	controller.Destroy();check('mission UI cleanup disconnects frame and input listeners',Run.RenderStepped:Count()==0 and input.InputBegan:Count()==0 and not pg:GetAttribute('ScavengerMissionsOpen'))
end
