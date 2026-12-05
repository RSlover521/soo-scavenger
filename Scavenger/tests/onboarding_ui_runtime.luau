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
	env.Enum.KeyCode.F1='F1';env.Enum.KeyCode.DPadUp='DPadUp';env.Enum.KeyCode.ButtonB='ButtonB'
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
	check('onboarding welcomes a first deployed player with mission and first action',panel.Visible and panel.Heading.Text=='WELCOME TO SOO SCAVENGER' and panel.Primary.Text=='Find and search a loot chest.' and panel.Detail.Text:find('Search for valuable items, survive, and reach your extraction point to secure your loot.',1,true)~=nil)
	check('keyboard tutorial teaches the actual proximity prompt key',panel.Detail.Text:find('hold E',1,true)~=nil)
	input.Last='Gamepad1';Run.RenderStepped:Fire()
	check('gamepad tutorial describes controller prompt input',panel.Detail.Text:find('hold X',1,true)~=nil)
	input.Last='Touch';input.TouchEnabled=true;Run.RenderStepped:Fire()
	check('touch tutorial describes on-screen prompt input',panel.Detail.Text:find('on-screen search prompt',1,true)~=nil)
	input.Last='Keyboard';input.TouchEnabled=false
	send('Collect')
	check('chest open advances only to collect instructions',panel.Primary.Text=='Collect an item from a loot chest.' and panel.Detail.Text:find('Opening a chest alone does not collect loot.',1,true)~=nil)
	send('Extract',{Tutorial={Stage='Extract',Revision=3,LastItemValue=900}})
	check('collected server item value has visible completion feedback',panel.Heading.Text=='✓ COLLECTED · 900 CASH VALUE')
	check('extract stage explains risk actual payable value and school choice',panel.Primary.Text=='Reach your extraction point.' and panel.Detail.Text:find('unsecured loot',1,true)~=nil and panel.Optional.Text:find('900 Cash',1,true)~=nil and panel.Optional.Text:find('school',1,true)~=nil)
	send('Extract',{CarriedLootValue=0,UnsecuredValue=5000})
	check('lost or consumed loot gives actionable recovery and excludes bought supplies',panel.Primary.Text=='Collect loot, then reach extraction.' and panel.Optional.Text:find('0 Cash',1,true)~=nil)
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
	check('completed tutorial returns concise reminder and valid button text',panel.Primary.Text=='Scavenge, survive, and extract.' and review.Skip.Text=='Tutorial complete' and type(review.Skip.Text)=='string' and not review.Skip.Active)
	screen.ScavengerHelp.Activated:Fire();Run.RenderStepped:Fire();review.Replay.Activated:Fire()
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
	check('death feedback preserves tutorial and explains lost unsecured loot',panel.Detail.Text:find('unsecured loot was dropped',1,true)~=nil and panel.Detail.Text:find('resumes next round',1,true)~=nil)
	send('Extract',{Phase='Results',Status='Eliminated',Tutorial={Stage='Extract',Outcome='timeout'}})
	check('timeout feedback takes precedence over ordinary death without success receipt',panel.Detail.Text:find('Toxic gas',1,true)~=nil and panel.Detail.Text:find('Extraction failed',1,true)~=nil and not results.Visible)
	local receipt={Id='1:extract',Reason='extract',LootValue=1900,CashEarned=1900,LootCount=2,ItemsRetained=1,ObjectiveCash=0}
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
	send('Extract',{Status='Extracted',Results={Id='1:empty',Reason='extract',LootValue=0,CashEarned=0,LootCount=0,ItemsRetained=0}})
	check('empty extraction displays honest zero reward',results.CashEarned.Text=='0 CASH EARNED')
	send('Extract',{Status='Extracted',Results={Id='1:limit',Reason='extract',LootValue=900,CashEarned=0,LootCount=1,ItemsRetained=0,StashValue=900}})
	check('cash-limit receipt explains retained stash instead of invented earnings',results.CashEarned.Text=='0 CASH EARNED' and results.Receipt.Rewards.Text:find('In stash: 900',1,true)~=nil)
	send('Find',{Round=2});check('new active deployment clears previous results',panel.Visible and not results.Visible)
	for _,view in ipairs({{X=1280,Y=662},{X=800,Y=550},{X=320,Y=510},{X=568,Y=262},{X=480,Y=320}})do
		screen.AbsoluteSize=view;Run.RenderStepped:Fire()
		check('objective authored bounds fit safe viewport '..view.X..'x'..view.Y,panel.Position.X.Offset>=0 and panel.Position.X.Offset+panel.Size.X.Offset<=view.X and panel.Position.Y.Offset-panel.Size.Y.Offset>=0 and panel.Position.Y.Offset<=view.Y)
		check('objective clears summary and bottom action buttons at '..view.X..'x'..view.Y,
			(panel.Position.X.Offset>=304 or panel.Position.Y.Offset-panel.Size.Y.Offset>=236) and panel.Position.Y.Offset<=view.Y-56)
	end
	pg:SetAttribute('ScavengerMarketOpen',true);Run.RenderStepped:Fire()
	check('market hides onboarding and releases reserved map space',not panel.Visible and pg:GetAttribute('ScavengerObjectiveTop')==-1)
	controller.Destroy();check('onboarding destruction disconnects frame and input callbacks',Run.RenderStepped:Count()==0 and input.InputBegan:Count()==0)
end
