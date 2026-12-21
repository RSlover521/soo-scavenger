-- Real OnboardingUI module callbacks with deterministic UI APIs. No rendering claims.
do
	local me=player();Players.LocalPlayer=me;local pg=object('PlayerGui','PlayerGui',me)
	local function dim(xs,xo,ys,yo)return {X={Scale=xs,Offset=xo},Y={Scale=ys,Offset=yo}}end
	local udim2={new=dim,fromOffset=function(x,y)return dim(0,x,0,y)end,fromScale=function(x,y)return dim(x,0,y,0)end}
	local function ui(class)
		local o=object(class);o.Activated=signal();o.Visible=true;o.Enabled=true;o.AbsoluteSize={X=1280,Y=662};return o
	end
	local input=object('UserInputService');input.InputBegan=signal();input.MouseBehavior='LockCenter';input.MouseIconEnabled=false;input.Last='Keyboard';input.TouchEnabled=false
	function input:GetLastInputType()return self.Last end
	services.UserInputService=input;Run.RenderStepped=signal()
	services.GuiService={ReducedMotionEnabled=true}
	local fireBlocked=false
	services.ContextActionService={BindActionAtPriority=function()fireBlocked=true end,UnbindAction=function()fireBlocked=false end}
	env.Enum.UserInputType={MouseButton1='MouseButton1',MouseButton2='MouseButton2'};env.Enum.ContextActionResult={Sink='Sink'}
	services.TextService={GetTextSize=function(_,text,size,_,bounds)return {Y=math.ceil(#text*size*.5/bounds.X)*size}end}
	env.Enum.KeyCode.F1='F1';env.Enum.KeyCode.G='G';env.Enum.KeyCode.DPadUp='DPadUp';env.Enum.KeyCode.ButtonB='ButtonB'
	local screen=ui('ScreenGui');screen.Name='ScavengerHUD';screen.Parent=pg
	local tutorial=loadSource('OnboardingUI.luau',{Instance={new=ui},UDim2=udim2,UDim={new=function(s,o)return {Scale=s,Offset=o}end},Vector2={new=function(x,y)return {X=x,Y=y}end}})
	local requests={};local marketRequests=0
	local controller=tutorial.Start({Gui=screen,Request=function(mode)table.insert(requests,mode)end,OpenMarket=function()marketRequests+=1 end})
	local panel=screen.CurrentObjective;local review=screen.ScavengerBasics;local results=screen.ExtractionResults
	local function snapshot(stage,overrides)
		local d={Phase='Active',Status='Active',Round=1,UnsecuredValue=900,CarriedLootValue=900,Tutorial={Stage=stage,Revision=1},Objectives={{Id='three',Text='Collect three loot items',Progress=0,Target=3,Completed=false}}}
		for k,v in pairs(overrides or {})do d[k]=v end
		return d
	end
	local function send(stage,overrides)controller.Apply(snapshot(stage,overrides))end
	send('Find')
	check('first deployment shows a compact objective and optional progress',panel.Visible and panel.Heading.Text=='OBJECTIVE' and panel.Primary.Text=='Find and search a loot chest.' and panel.Optional.Text=='OPTIONAL  0/1' and not panel.Details.Visible)
	input.InputBegan:Fire({KeyCode='G'},false)
	check('objective keyboard shortcut expands contextual help and milestone details',panel.Details.Visible and panel.Details.Detail.Text:find('hold E',1,true) and panel.Details.Milestones.Text:find('0/3',1,true))
	input.Last='Gamepad1';Run.RenderStepped:Fire()
	check('gamepad tutorial describes controller prompt input',panel.Details.Detail.Text:find('hold X',1,true)~=nil)
	input.Last='Touch';input.TouchEnabled=true;Run.RenderStepped:Fire()
	check('touch tutorial describes on-screen prompt input',panel.Details.Detail.Text:find('on-screen search prompt',1,true)~=nil)
	panel.Expand.Activated:Fire()
	check('touch objective control collapses extra instructions',not panel.Details.Visible and panel.Primary.Visible)
	input.Last='Keyboard';input.TouchEnabled=false
	send('Collect')
	check('chest open advances to a short collect instruction',panel.Primary.Text=='Collect an item from the chest.' and panel.Details.Detail.Text:find('Select Take',1,true)~=nil)
	send('Extract',{Tutorial={Stage='Extract',Revision=3,LastItemValue=900}})
	check('collecting a server item briefly updates objective heading',panel.Heading.Text=='✓ ITEM COLLECTED')
	check('extract stage directs players to the existing private marker',panel.Primary.Text=='Reach your extraction point.' and panel.Details.Detail.Text:find('green marker',1,true)~=nil)
	send('Extract',{CarriedLootValue=0,UnsecuredValue=5000})
	check('lost or consumed loot gives actionable recovery and excludes bought supplies',panel.Primary.Text=='Collect loot, then reach extraction.')
	pg:SetAttribute('ScavengerInventoryOpen',true);Run.RenderStepped:Fire()
	check('inventory hides onboarding panel and help access',not panel.Visible and not screen.ScavengerHelp.Visible)
	pg:SetAttribute('ScavengerInventoryOpen',false);pg:SetAttribute('ScavengerMapOpen',true);Run.RenderStepped:Fire()
	check('world map hides objective instead of obstructing map',not panel.Visible)
	pg:SetAttribute('ScavengerMapOpen',false);Run.RenderStepped:Fire()
	input.InputBegan:Fire({KeyCode='F1'},false);Run.RenderStepped:Fire()
	check('help keyboard access releases first-person cursor and presents scrollable basics',review.Visible and input.MouseBehavior=='Default' and input.MouseIconEnabled and review.Instructions.CanvasSize.Y.Offset>0 and fireBlocked)
	check('help explains marketplace purpose and actual map binding',review.Instructions.Basics.Text:find('ammunition and medical supplies',1,true)~=nil and review.Instructions.Basics.Text:find('Press M',1,true)~=nil)
	check('help explains mandatory completed extraction and global timeout',review.Instructions.Basics.Text:find('Extraction is mandatory: you have 10 minutes',1,true)~=nil and review.Instructions.Basics.Text:find('countdown must finish before 00:00',1,true)~=nil and review.Instructions.Basics.Text:find('buildings, underground rooms and extraction points',1,true)~=nil)
	review.Skip.Activated:Fire()
	check('skip sends only preference control and restores cursor',requests[#requests]=='Skip' and not review.Visible and input.MouseBehavior=='LockCenter' and not input.MouseIconEnabled and not fireBlocked)
	send('Complete',{Tutorial={Stage='Complete',Revision=4,Completed=true}})
	check('completed tutorial returns concise reminder and valid button text',panel.Primary.Text=='Secure your loot at extraction.' and review.Skip.Text=='Tutorial complete' and type(review.Skip.Text)=='string' and not review.Skip.Active)
	controller.Open();Run.RenderStepped:Fire();review.Replay.Activated:Fire()
	check('experienced player can request server replay from help',requests[#requests]=='Replay' and not review.Visible)
	input.Last='Gamepad1';input.InputBegan:Fire({KeyCode='DPadUp'},false);Run.RenderStepped:Fire()
	check('gamepad help shortcut selects a usable modal control',review.Visible and services.GuiService.SelectedObject==review.Close and screen.ScavengerHelp.Text=='Help [↑]')
	input.InputBegan:Fire({KeyCode='ButtonB'},true);Run.RenderStepped:Fire()
	check('gamepad back closes help and restores shooting controls',not review.Visible and not fireBlocked)
	input.Last='Keyboard'
	send('Complete',{Objectives={{Id='three',Text='Collect three loot items',Progress=3,Target=3,Completed=true}}})
	check('zero Cash optional milestone has visible completion recognition',panel.Heading.Text=='✓ OPTIONAL OBJECTIVE COMPLETE')
	send('Find',{Tutorial={Stage='Find',Skipped=true}})
	check('skipped snapshot renders a string and disables duplicate skip',review.Skip.Text=='Tutorial skipped' and not review.Skip.Active)
	send('Extract',{Status='Eliminated'})
	check('field objectives hide after elimination',not panel.Visible)
	send('Extract',{Phase='Results',Status='Eliminated',Tutorial={Stage='Extract',Outcome='timeout'}})
	check('timeout hides field objectives without inventing an extraction receipt',not panel.Visible and not results.Visible)
	local receipt={Id='1:extract',Round=1,Reason='extract',LootValue=1900,CashEarned=1900,LootCount=2,ItemsRetained=1,ObjectiveCash=0}
	me:SetAttribute('SOOSpectating',true);send('Complete',{Status='Extracted',Results=receipt})
	check('extraction renders server receipt without invented bonus',results.Visible and results.Title.Text=='EXTRACTION SUCCESSFUL' and results.CashEarned.Text=='1900 CASH EARNED' and results.Receipt.Rewards.Text:find('Purchased items retained: 1',1,true)~=nil and results.Receipt.Rewards.Text:find('Objective reward',1,true)==nil)
	results.Market.Activated:Fire()
	check('results preserve spectator restriction and never force market access',not results.Market.Active and marketRequests==0 and results.MarketHint.Text:find('after spectating ends',1,true)~=nil)
	me:SetAttribute('SOOSpectating',false);Run.RenderStepped:Fire()
	check('safe results release locked first-person cursor for their actions',input.MouseBehavior=='Default' and input.MouseIconEnabled)
	results.Market.Activated:Fire()
	check('results market path uses existing callback once safe',marketRequests==1 and results.Market.Active)
	Run.RenderStepped:Fire();check('market transition dismisses already reviewed receipt',not results.Visible)
	check('dismissing results restores previous first-person cursor state',input.MouseBehavior=='LockCenter' and not input.MouseIconEnabled)
	send('Extract',{Status='Extracted',Results={Id='1:empty',Round=1,Reason='extract',LootValue=0,CashEarned=0,LootCount=0,ItemsRetained=0}})
	check('empty extraction displays honest zero reward',results.CashEarned.Text=='0 CASH EARNED')
	local limitReceipt={Id='1:limit',Round=1,Reason='extract',LootValue=900,CashEarned=0,LootCount=1,ItemsRetained=0,StashValue=900}
	send('Extract',{Status='Extracted',Results=limitReceipt})
	check('cash-limit receipt explains retained stash instead of invented earnings',results.CashEarned.Text=='0 CASH EARNED' and results.Receipt.Rewards.Text:find('In stash: 900',1,true)~=nil)
	local promoted=table.clone(limitReceipt)
	promoted.Id='promotion'
	promoted.Experience={Cash=50,Regular=25,Boss=20,Player=100,Total=195,Notification='RANK PROMOTION'}
	send('Complete',{Phase='Results',Status='Extracted',Results=promoted,Progression=moduleValues.Progression.Resolve(600)})
	check('promotion receipt shows breakdown and new rank once',results.Title.Text=='RANK PROMOTION' and results.CashEarned.Text=='SCOUT I  ·  LEVEL 6'
		and results.Receipt.Rewards.Text:find('TOTAL    +195 XP',1,true) and results.XPTrack.Fill.Size.X.Scale==0.2)
	send('Complete',{Phase='Results',Status='Extracted',Results=limitReceipt})
	check('extraction receipt stays visible during the round-end pause',results.Visible and pg:GetAttribute('ScavengerResultsOpen'))
	send('Complete',{Phase='Intermission',Status='Extracted',Results=limitReceipt})
	check('intermission clears the receipt and releases its cursor',not results.Visible and not pg:GetAttribute('ScavengerResultsOpen') and input.MouseBehavior=='LockCenter')
	send('Complete',{Round=2,Status='Waiting',Results=limitReceipt})
	check('a carried-over receipt cannot cover the lobby during another round',not results.Visible)
	send('Find',{Round=2});check('new active deployment clears previous results',panel.Visible and not results.Visible)
	for _,view in ipairs({{X=1280,Y=662},{X=800,Y=550},{X=320,Y=510},{X=568,Y=262},{X=480,Y=320}})do
		screen.AbsoluteSize=view;Run.RenderStepped:Fire()
		check('objective authored bounds fit safe viewport '..view.X..'x'..view.Y,panel.Position.X.Offset>=0 and panel.Position.X.Offset+panel.Size.X.Offset<=view.X and panel.Position.Y.Offset-panel.Size.Y.Offset>=0 and panel.Position.Y.Offset<=view.Y)
		check('collapsed objective uses only its compact 72px readout at '..view.X..'x'..view.Y,panel.Size.Y.Offset==72 and not panel.Details.Visible)
		if view.X<500 then
			check('narrow objective clears the field map and touch combat area',panel.Position.X.Offset+panel.Size.X.Offset<view.X-158 and panel.Position.Y.Offset<view.Y/2)
		end
	end
	screen.AbsoluteSize={X=568,Y=262};pg:SetAttribute('ScavengerBossVisible',true)
	send('Complete',{Tutorial={Stage='Complete',Completed=true}, Missions={Tracked='one', Entries={{Id='one',Name='First Discovery',Progress=1,Target=2}}}})
	pg:SetAttribute('ScavengerObjectivesRequested',1);Run.RenderStepped:Fire()
	check('the menu expands the same tracker and displays tracked mission progress',panel.Details.Visible and panel.Details.Milestones.Text:find('First Discovery  1/2',1,true) and panel.Position.Y.Offset<=262)
	send('Complete',{Tutorial={Stage='Complete',Completed=true}, Missions={Tracked='one',Hidden=true, Entries={{Id='one',Name='First Discovery',Progress=1,Target=2}}}})
	check('the saved mission tracker preference is respected in objective details',not panel.Details.Milestones.Text:find('First Discovery',1,true))
	pg:SetAttribute('ScavengerMarketOpen',true);Run.RenderStepped:Fire()
	check('market hides the field objective tracker',not panel.Visible)
	controller.Destroy();check('onboarding destruction disconnects frame and input callbacks',Run.RenderStepped:Count()==0 and input.InputBegan:Count()==0)
end
