-- Runs after runtime.luau in the same deterministic environment.
-- Exercises actual client callbacks and authored sizes; does not render Roblox UI.
do
	local guiClasses={Frame=true,TextLabel=true,TextButton=true,ImageLabel=true,ScrollingFrame=true}
	local originalIsA=methods.IsA
	function methods:IsA(class) return (class=='GuiObject' and guiClasses[self.ClassName]) or (class=='GuiButton' and self.ClassName=='TextButton') or originalIsA(self,class) end
	function methods:GetPropertyChangedSignal(name) self.signals[name]=self.signals[name] or signal();return self.signals[name] end
	function methods:FireServer(...)
		self.Requests=self.Requests or {};table.insert(self.Requests,{...})
	end
	local dimensionMeta={}
	local function dimension(xScale,xOffset,yScale,yOffset)
		return setmetatable({X={Scale=xScale,Offset=xOffset},Y={Scale=yScale,Offset=yOffset}},dimensionMeta)
	end
	dimensionMeta.__add=function(a,b)return dimension(a.X.Scale+b.X.Scale,a.X.Offset+b.X.Offset,a.Y.Scale+b.Y.Scale,a.Y.Offset+b.Y.Offset) end
	local udim2={new=dimension,fromOffset=function(x,y)return dimension(0,x,0,y)end,fromScale=function(x,y)return dimension(x,0,y,0)end}
	local function clientObject(class)
		local obj=object(class);obj.Activated=signal();obj.MouseButton1Click=signal();obj.Active=true
		for _,name in ipairs({"MouseEnter","MouseLeave","SelectionGained","SelectionLost","InputBegan","MouseButton1Down","MouseButton1Up"}) do obj[name]=signal() end
		obj.Visible=true;obj.Enabled=true
		obj.AbsoluteSize={X=0,Y=0}
		if class=='ScreenGui' then obj.AbsoluteSize={X=1280,Y=662} end
		if class=='ScrollingFrame' then obj.CanvasPosition={X=0,Y=0} end
		if class=='ImageLabel' then obj.IsLoaded=false end
		if class=='ImageLabel' then obj.ImageTransparency=0 end
		return obj
	end
	local enums=env.Enum
	enums.ApplyStrokeMode={Border='Border'}
	enums.Font={GothamMedium='Medium',GothamBold='Bold'};enums.TextXAlignment={Left='Left',Center='Center'}
	enums.AutomaticSize={Y='Y',None='None'};enums.ApplyStrokeMode={Border='Border'};enums.TextTruncate={AtEnd='AtEnd'};enums.SortOrder={LayoutOrder='LayoutOrder'}
	enums.ScreenInsets={None='None'}
	enums.ZIndexBehavior={Global='Global',Sibling='Sibling'}
	enums.TextYAlignment={Top='Top'};enums.ScaleType={Fit='Fit'}
	enums.MouseBehavior={Default='Default',LockCenter='LockCenter'}
	enums.KeyCode={V='V',J='J',Y='Y',Escape='Escape',ButtonB='ButtonB',DPadLeft='DPadLeft'}
	local input=object('UserInputService');input.InputBegan=signal();input.MouseBehavior='LockCenter';input.MouseIconEnabled=false
	function input:GetLastInputType() return self.LastInput or "Keyboard" end
	services.UserInputService=input;Run.RenderStepped=signal()
	services.GuiService={ReducedMotionEnabled=true}
	env.UDim2=udim2
	env.UDim={new=function(s,o)return {Scale=s,Offset=o}end}
	env.TweenInfo={new=function()return {}end}
	env.Enum.EasingStyle={Quad="Quad"};env.Enum.EasingDirection={Out="Out"}
	local clientEnvironment={Instance={new=clientObject},UDim2=udim2,UDim=env.UDim,Vector2={new=function(x,y)return {X=x,Y=y}end}}
	object('ModuleScript','UI',net)
	moduleValues.UI=loadSource('UI.luau',clientEnvironment)
	object('ModuleScript','MapConfig',net);moduleValues.MapConfig={GeometryScale=.01}
	object('ModuleScript','StagingUI',net)
	moduleValues.StagingUI=loadSource('StagingUI.luau',{
		script={Parent=net}, Vector2=clientEnvironment.Vector2, NumberSequence={new=function(value)return value end},
		NumberSequenceKeypoint={new=function(...)return {...}end},CFrame={lookAt=function()return cf()end},
	})
	object('ModuleScript','WorldUI',net);moduleValues.WorldUI={start=function() end}
	services.TextService={GetTextSize=function(self,value,size,font,bounds)
		return {X=bounds.X,Y=size*math.ceil(#value*size*0.5/bounds.X)}
	end}
	workspace.CurrentCamera=object('Camera');workspace.CurrentCamera.ViewportSize={X=1280,Y=720}
	local uiPlayer=player();uiPlayer.DisplayName='Test operator';Players.LocalPlayer=uiPlayer;object('PlayerGui','PlayerGui',uiPlayer)
	net.Update.OnClientEvent=signal();net.Action.Requests={}
	-- Existing inventory tests isolate the separately exercised boss overlay.
	object('ModuleScript','BossHUD',net);moduleValues.BossHUD={Start=function() end}
	object('ModuleScript','MarketplaceUI',net);moduleValues.MarketplaceUI={Start=function() end}
	object('ModuleScript','MissionUI',net);moduleValues.MissionUI={Start=function()return {Apply=function()end,Destroy=function()end,Open=function()end}end}
	object('ModuleScript','OnboardingUI',net);moduleValues.OnboardingUI={Start=function()return {Apply=function()end,Destroy=function()end,Open=function()end}end}
	object('ModuleScript','ExtractionPresentation',net);moduleValues.ExtractionPresentation={Start=function()return {Apply=function()end,Destroy=function()end}end}
	loadSource('Client.client.luau',{Instance={new=clientObject},UDim2=udim2,UDim={new=function(s,o)return {Scale=s,Offset=o}end},Vector2={new=function(x,y)return {X=x,Y=y}end}})
	local hud=uiPlayer.PlayerGui.ScavengerHUD;local bag=hud.Inventory;local scroll=bag.Items
	local function openPack()
		local pg=uiPlayer.PlayerGui
		pg:SetAttribute('ScavengerBackpackRequested',(pg:GetAttribute('ScavengerBackpackRequested') or 0)+1)
	end
	local rarity=moduleValues.RarityPresentation
	local function sameColor(a,b)return a and b and math.abs(a.R-b.R)<1e-6 and math.abs(a.G-b.G)<1e-6 and math.abs(a.B-b.B)<1e-6 end
	local function uiData(overrides)
		local d={Phase='Active',Round=1,Deadline=now+60,Status='Active',Unsecured={},Secured={},Backpack={},
			UnsecuredValue=0,SecuredValue=0,ScavengerCash=50000,Count=0,Capacity=2,CanDrop=true,Container=false,SessionOnly=true}
		for key,value in pairs(overrides or {}) do d[key]=value end
		return d
	end
	local function show(d) net.Update.OnClientEvent:Fire(d) end
	local function actions()
		local buttons={};for _,child in ipairs(scroll:GetChildren()) do local action=child:FindFirstChild('Action');if action then table.insert(buttons,action) end end
		return buttons
	end
	local function hasText(text)
		for _,child in ipairs(scroll:GetChildren()) do if child.Text==text then return true end end;return false
	end
	input.InputBegan:Fire({KeyCode='V'},false)
	check('inventory opens with a visible loading state before first snapshot',bag.Visible and bag.Capacity.Text=='Loading inventory…' and bag.Feedback.Text=='Loading inventory…')
	bag.Close.Activated:Fire()
	do
		show(uiData({Status='Waiting',Queued=false}));Run.RenderStepped:Fire()
		local join=hud.Staging.Deployment.Queue
		join.Activated:Fire()
		local command=net.Action.Requests[#net.Action.Requests]
		check('visible lobby button queues on touch or click',join.Visible and join.Action.Text=='Join next round' and join.Size.Y.Offset>=44 and command[1]=='Queue' and command[2]==true)
		show(uiData({Status='Waiting',Queued=true}));Run.RenderStepped:Fire();join.Activated:Fire()
		check('queued lobby button can cancel before deployment',net.Action.Requests[#net.Action.Requests][2]==false)
		show(uiData());Run.RenderStepped:Fire()
		check('active players have no lobby queue toggle',not hud.Staging.Visible)
	end
	show(uiData());openPack();Run.RenderStepped:Fire()
	check('client active countdown runs while battlefield is occupied',hud.Summary.Readout.Timer.Text=='1:00')
	check('client warns of global gas as extraction deadline approaches',hud.Summary.Readout.Gas.Visible and hud.Summary.Readout.Gas.Text=='GAS AT 00:00' and hasText('Finish extraction before 00:00 to earn '..C.Economy.CurrencyName..'. Toxic gas eliminates anyone left.'))
	show(uiData({Phase='Results',Deadline=0,Status='Eliminated',CanDrop=false}));Run.RenderStepped:Fire()
	check('client Results update hides the field cluster',not hud.Summary.Visible)
	show(uiData({Phase='Intermission',Deadline=now+15,Status='Waiting',CanDrop=false}));Run.RenderStepped:Fire()
	check('intermission does not show the active field cluster',not hud.Summary.Visible)
	show(uiData())
	check('client empty backpack opens with capacity and empty-state guidance',bag.Visible and bag.Capacity.Text=='0 / 2 slots' and hasText('Empty backpack — inspect a loot container.'))
	check('inventory releases first-person mouse while open',input.MouseBehavior=='Default' and input.MouseIconEnabled)
	check('inventory hides summary to avoid overlapping panels',not hud.Summary.Visible and uiPlayer.PlayerGui:GetAttribute('ScavengerInventoryOpen'))
	bag.Close.Activated:Fire()
	check('closing inventory restores prior mouse and icon state',not bag.Visible and input.MouseBehavior=='LockCenter' and not input.MouseIconEnabled)
	local carried={{InstanceId='one',Id='copper',Name='Copper Wire',Value=900},{InstanceId='two',Id='watch',Name='Pocket Watch',Value=1600}}
	local loot={Id='round:chest',Name='Test Chest',Title='Loot Chest',Items={{InstanceId='three',Id='gem',Name='Cut Sapphire',Value=24000}}}
	local full=uiData({Count=2,UnsecuredValue=3300,CarriedLootValue=2500,Backpack=carried,Container=loot,OpenLoot=true})
	show(full)
	check('chest snapshot opens manual loot interface with a generic title and carried total',bag.Visible and bag.Title.Text=='Loot Chest' and bag.Total.Text=='Loot value 2500  ·  STASH Cash 50000')
	check('chest shows item sell value and field readout shows only carried value',scroll.Item.Content.Header.Details.Value.Text=='24000 Cash sell value' and hud.Summary.Readout.CarriedValue.Text=='2500' and not hud.Summary:FindFirstChild('Secured'))
	local take=actions()[1];local requests=#net.Action.Requests;take.Activated:Fire()
	check('full backpack disables client Take and sends no request',take.Text=='Full' and not take.Active and #net.Action.Requests==requests)
	bag.BackpackTab.Activated:Fire()
	check('player can switch from chest to backpack with individual drop buttons',bag.Title.Text=='YOUR BACKPACK' and #actions()==2 and actions()[1].Text=='Drop')
	actions()[1].Activated:Fire()
	local dropRequest=net.Action.Requests[#net.Action.Requests]
	check('client drop sends selected instance ID and correlation token',dropRequest[1]=='Drop' and dropRequest[2]=='one' and type(dropRequest[4])=='string')
	requests=#net.Action.Requests;actions()[2].Activated:Fire()
	check('pending inventory request blocks repeated and other item clicks',#net.Action.Requests==requests and not actions()[1].Active and actions()[1].Text=='Wait…')
	show(uiData({Count=1,UnsecuredValue=1600,Backpack={carried[2]},Container=loot}))
	check('drop snapshot updates capacity and total while backpack stays open',bag.Visible and bag.Title.Text=='YOUR BACKPACK' and bag.Capacity.Text=='1 / 2 slots' and bag.Total.Text=='Loot value 1600  ·  STASH Cash 50000')
	check('unrelated inventory snapshot cannot release pending request',not actions()[1].Active)
	show(uiData({Count=1,UnsecuredValue=1600,Backpack={carried[2]},Container=loot,ActionResult={Id=dropRequest[4],Ok=true,Message='Discarded Copper Wire.'}}))
	check('matching inventory acknowledgement releases controls and shows success',actions()[1].Active and bag.Feedback.Text=='Discarded Copper Wire.')
	bag.ChestTab.Activated:Fire();actions()[1].Activated:Fire()
	local takeRequest=net.Action.Requests[#net.Action.Requests]
	check('returning to chest sends Take after a slot is freed',takeRequest[1]=='Take' and takeRequest[2]==loot.Id and takeRequest[3]=='three' and type(takeRequest[4])=='string')
	show(uiData({Count=1,Backpack={carried[2]},Container={Id=loot.Id,Name=loot.Name,Title=loot.Title,Items={}},ActionResult={Id=takeRequest[4],Ok=false,Message='That item has already been taken.'}}))
	check('client shared-container update retains the category and shows empty state',bag.Title.Text==loot.Title and #actions()==0 and hasText('Empty container — all items have been taken.'))
	check('client rejected action shows readable failure without optimistic inventory mutation',bag.Feedback.Text=='That item has already been taken.' and bag.Capacity.Text=='1 / 2 slots')
	show(uiData({Status='Extracted',CanDrop=false}))
	check('invalidated container session closes chest interface',not bag.Visible)
	local playerLoot={Id='round:drop:1',Name="Fallen Player's Backpack",Items={
		{InstanceId='death:one',Id='bandage',Name='Field Bandage',Value=300},
		{InstanceId='death:two',Id='gem',Name='Cut Sapphire',Value=24000}}}
	do
		local function rewardPrompt(owner)
			local reward=object('Model','CommanderReward',map.Drops)
			reward:SetAttribute('BossRewardOwner',owner)
			local prompt=object('ProximityPrompt','Search')
			prompt.Enabled=true
			prompt.Parent=object('Part','Base',reward)
			return prompt
		end
		check('nearby foreign reward prompts cannot displace the owner prompt',not rewardPrompt(uiPlayer.UserId+1).Enabled and rewardPrompt(uiPlayer.UserId).Enabled)
		show(uiData({Container={Id='reward',Name='Commander Reward',Private=true,Items=playerLoot.Items},OpenLoot=true}))
		check('Commander cache opens personal loot controls',bag.Visible and bag.ChestTab.Text=='Personal loot' and #actions()==2)
	end
	show(uiData({Container=playerLoot,OpenLoot=true}))
	check('player loot opens the same inventory panel and item controls',hud.Inventory==bag and bag.Visible and bag.Title.Text=="LOOT / Fallen Player's Backpack" and bag.ChestTab.Text=='Shared loot' and #actions()==2 and actions()[1].Text=='Take')
	requests=#net.Action.Requests;actions()[1].Activated:Fire();local deathRequest=net.Action.Requests[#net.Action.Requests]
	check('player loot selection submits only selected server instance using chest Take remote',#net.Action.Requests==requests+1 and deathRequest[1]=='Take' and deathRequest[2]==playerLoot.Id and deathRequest[3]=='death:one')
	show(uiData({Count=1,Container={Id=playerLoot.Id,Name=playerLoot.Name,Items={playerLoot.Items[2]}},ActionResult={Id=deathRequest[4],Ok=true,Message='Taken Field Bandage.'}}))
	check('player loot partial snapshot retains unselected item and existing feedback',bag.Visible and #actions()==1 and bag.Feedback.Text=='Taken Field Bandage.' and bag.Capacity.Text=='1 / 2 slots')
	show(uiData({Count=1,Container=false}))
	check('empty or removed player container safely closes the shared loot interface',not bag.Visible and not uiPlayer.PlayerGui:GetAttribute('ScavengerInventoryOpen'))
	show(uiData({Container={Id='round:medical',Name='North First Aid',Title='Loot Chest',Items={playerLoot.Items[1]}},OpenLoot=true}))
	check('medical chest reuses the same inventory panel with the same generic title',hud.Inventory==bag and bag.Title.Text=='Loot Chest' and #actions()==1 and actions()[1].Text=='Take')
	workspace.CurrentCamera.ViewportSize={X=568,Y=320};hud.AbsoluteSize={X=568,Y=262};hud:GetPropertyChangedSignal('AbsoluteSize'):Fire()
	check('compact loot panel shows the generic title on the tab when the title is hidden',not bag.Title.Visible and bag.ChestTab.Text=='Loot Chest')
	workspace.CurrentCamera.ViewportSize={X=1280,Y=720};hud.AbsoluteSize={X=1280,Y=662};hud:GetPropertyChangedSignal('AbsoluteSize'):Fire()
	bag.Close.Activated:Fire();local closeRequest=net.Action.Requests[#net.Action.Requests]
	check('shared container close behavior retains CloseLoot request and mouse restoration',closeRequest[1]=='CloseLoot' and not bag.Visible and input.MouseBehavior=='LockCenter')
	openPack();show(uiData({Status='Extracted',CanDrop=false,Count=1,Backpack={carried[2]}}))
	requests=#net.Action.Requests;actions()[1].Activated:Fire()
	check('inactive client state disables drop requests',not actions()[1].Active and #net.Action.Requests==requests)
	workspace.CurrentCamera.ViewportSize={X=1148,Y=536};hud.AbsoluteSize={X=1148,Y=478};hud:GetPropertyChangedSignal('AbsoluteSize'):Fire()
	check('panel respects Roblox top-bar inset instead of overflowing the screen',bag.Size.Y.Offset==454 and bag.Size.Y.Offset<hud.AbsoluteSize.Y)
	workspace.CurrentCamera.ViewportSize={X=320,Y=568};hud.AbsoluteSize={X=320,Y=510};hud:GetPropertyChangedSignal('AbsoluteSize'):Fire()
	check('portrait phone panel fits safe viewport without shrinking item text',bag.Size.X.Offset==296 and bag.Size.Y.Offset==486 and scroll.Size.Y.Offset==-302 and bag.Close.Size.Y.Offset==44)
	workspace.CurrentCamera.ViewportSize={X=568,Y=320};hud.AbsoluteSize={X=568,Y=262};hud:GetPropertyChangedSignal('AbsoluteSize'):Fire()
	check('short landscape panel retains scrolling item area and full-size actions',bag.Size.Y.Offset==250 and scroll.Size.Y.Offset==-169 and bag.Size.Y.Offset+scroll.Size.Y.Offset>=80 and not bag.Total.Visible and not bag.Save.Visible and bag.Heal.Size.Y.Offset==44)
	check('short landscape notices sit beside the summary without overlap',hud.Notice.Position.X.Offset+hud.Notice.Size.X.Offset<=hud.AbsoluteSize.X+hud.Summary.Position.X.Offset-hud.Summary.Size.X.Offset)
	show(uiData({Count=1,UnsecuredValue=1600,Backpack={carried[2]}}))
	check('compact layout still displays carried value and capacity',string.find(bag.Capacity.Text,'1 / 2 slots',1,true) and string.find(bag.Capacity.Text,'Loot value 1600',1,true) and string.find(bag.Capacity.Text,'STASH Cash 50000',1,true))
	show(uiData({Count=1,Backpack={carried[2]}}));actions()[1].Activated:Fire();requests=#net.Action.Requests
	local expiredId=net.Action.Requests[requests][4];now+=5.1;Run.RenderStepped:Fire()
	check('inventory timeout clears pending state and requests authoritative refresh',actions()[1].Active and net.Action.Requests[#net.Action.Requests][1]=='Sync' and string.find(bag.Feedback.Text,'response delayed',1,true))
	show(uiData({ActionResult={Id=expiredId,Ok=true,Message='Late success'}}))
	check('late acknowledgement cannot overwrite timeout feedback',string.find(bag.Feedback.Text,'response delayed',1,true))
	input.InputBegan:Fire({KeyCode='Escape'},false)
	check('Escape closes inventory',not bag.Visible)
	show(uiData({Count=1,Backpack={carried[2]}}));openPack();actions()[1].Activated:Fire()
	show(uiData({Phase='Results',Status='Survived',CanDrop=false}));Run.RenderStepped:Fire()
	check('phase transition clears inventory pending feedback',bag.Feedback.Text~='Waiting for server…')
	hud.Enabled=false;hud:GetPropertyChangedSignal('Enabled'):Fire()
	check('opening another modal closes inventory and its chest session',not bag.Visible and net.Action.Requests[#net.Action.Requests][1]=='CloseLoot' and not uiPlayer.PlayerGui:GetAttribute('ScavengerInventoryOpen'))
	hud.Enabled=true
	show(uiData({Extraction={Id='east',Name='East Gate',Round=0}}));Run.RenderStepped:Fire()
	check('field cluster omits outdated exit assignments',not hud.Summary.Readout.Hint.Visible)
	show(uiData({Extraction={Id='east',Name='East Gate',Round=1}}));Run.RenderStepped:Fire()
	check('assigned exit appears above the map dock beside timer and loot value',hud.Summary.Readout.Hint.Visible and hud.Summary.Readout.Hint.Text=='EXIT  East Gate' and hud.Summary.MapDock.Position.Y.Offset>hud.Summary.Readout.Size.Y.Offset)
	show(uiData({ExtractUntil=now+C.ExtractSeconds}));Run.RenderStepped:Fire()
	check('extraction begins with visible empty progress bar',hud.Summary.Readout.ExtractionProgress.Visible and hud.Summary.Readout.ExtractionProgress.Fill.Size.X.Scale==0)
	now+=3;Run.RenderStepped:Fire()
	check('extraction progress uses server time and existing six-second duration',hud.Summary.Readout.ExtractionProgress.Fill.Size.X.Scale==0.5 and string.find(hud.Summary.Readout.Hint.Text,'3s',1,true))
	openPack();Run.RenderStepped:Fire()
	check('open inventory retains visible extraction progress and carried value',bag.ExtractionProgress.Visible and bag.ExtractionProgress.Fill.Size.X.Scale==0.5 and string.find(bag.Feedback.Text,'EXTRACTING',1,true))
	show(uiData({Deadline=now,ExtractUntil=now+3}));Run.RenderStepped:Fire()
	check('client hides extraction progress at zero while awaiting server decision',not hud.Summary.Readout.ExtractionProgress.Visible and not bag.ExtractionProgress.Visible and hud.Summary.Readout.Timer.Text=='0:00')
	bag.Close.Activated:Fire()
	for _,status in ipairs({'Active','Eliminated','Extracted','Survived'}) do
		local resetData=uiData({Status=status,Phase=status=='Survived' and 'Results' or 'Active'})
		if status~='Active' then resetData.ExtractUntil=now+3 end
		show(resetData);Run.RenderStepped:Fire()
		check('extraction progress resets on cancellation or '..status,not hud.Summary.Readout.ExtractionProgress.Visible and hud.Summary.Readout.ExtractionProgress.Fill.Size.X.Scale==0)
	end
	-- Presentation metadata must cover the existing catalog without changing remotes.
	openPack()
	object('ModuleScript','EquipmentAssets',net);moduleValues.EquipmentAssets={Icon=function()end}
	do
		local items={}
		for i=1,96 do items[i]={Id="copper",InstanceId="slot"..i,Name="Copper Wire",Value=900} end
		local equipment=moduleValues.Equipment.Clean({Owned={pack_eternal=true},Equipped={Backpack="pack_eternal"}})
		show(uiData({Count=96,Capacity=96,Backpack=items,Equipment=moduleValues.Equipment.Snapshot(equipment,false)}))
		check("96 carried rows fit the scroll canvas",#actions()==96 and scroll.CanvasSize.Y.Offset>=48*86 and bag.Capacity.Text:find("96 / 96"))
		scroll.InspectBackpack.Activated:Fire()
		check("equipped backpack inspection reports rarity, eligibility and storage",
			bag.Inspection.Details.Stats.Text:find("Eternal") and bag.Inspection.Details.Stats.Text:find("Unavailable")
			and bag.Inspection.Details.Description.Text:find("84 slots") and bag.Inspection.Details.Description.Text:find("96 items"))
		bag.Inspection.Back.Activated:Fire()
	end
	local catalog={};local stash={}
	for id,def in pairs(C.Items) do
		if def.Kind=='Weapon' then continue end
		table.insert(catalog,{Id=id,InstanceId='art:'..id,Name=def.Name,Value=def.Value})
		table.insert(stash,{Id=id,Count=2})
		check('item has centralized presentation fields: '..id,type(def.Description)=='string' and #def.Description>0 and type(def.Image)=='string' and (def.Image=='' or def.Image:match('^rbxassetid://[1-9]%d*$')))
	end
	show(uiData({Count=#catalog,Backpack=catalog,Secured=stash,SecuredValue=100,Status='Waiting',CanDrop=false}))
	local rows={};for _,child in ipairs(scroll:GetChildren()) do if child.Name=='Item' then table.insert(rows,child) end end
	local correct=#rows==#catalog*2
	for i,item in ipairs(catalog) do
		local carriedRow=rows[i];local stashRow=rows[i+#catalog];local def=C.Items[item.Id]
		local art=carriedRow.Content.Header.Icon:FindFirstChild('Artwork')
		carriedRow.Inspect.Activated:Fire()
		local carriedDescription=bag.Inspection.Details.Description.Text
		if def.Kind=="Ammo" then
			local tint=rarity.WeaponColor(def.Rarity)
			check("ammo inventory, stash and inspection "..item.Id,sameColor(carriedRow.RarityBorder.Color,tint)
				and sameColor(stashRow.RarityBorder.Color,tint) and sameColor(bag.Inspection.ItemName.TextColor3,tint)
				and string.find(bag.Inspection.Details.Stats.Text,def.Rarity,1,true))
		end
		bag.Inspection.Back.Activated:Fire()
		stashRow.Inspect.Activated:Fire()
		local stashDescription=bag.Inspection.Details.Description.Text
		bag.Inspection.Back.Activated:Fire()
		correct=correct and carriedDescription==def.Description and stashDescription==def.Description and
			carriedRow.Content.Header.Details:FindFirstChild('Name').Text==def.Name and stashRow.Content.Header.Details:FindFirstChild('Name').Text==def.Name..' ×2' and
			carriedRow.Content.Header.Details.Value.Text==(def.Market==false and def.Rarity or def.Value..' Cash sell value') and
			stashRow.Content.Header.Details.Value.Text==(def.Market==false and def.Rarity or (def.Value*2)..' Cash sell value') and
			carriedRow.Content.Header.Icon.Image==C.ItemPresentation.PlaceholderImage and (def.Image=='' and not art or art and art.Image==def.Image)
	end
	check('all catalog items show shared metadata placeholder quantity and existing prices in carried and stash rows',#catalog==29 and correct)
	show(uiData({Count=0,Container={Id='art:chest',Name='Art chest',Items=catalog},OpenLoot=true}))
	rows={};for _,child in ipairs(scroll:GetChildren()) do if child.Name=='Item' then table.insert(rows,child) end end
	correct=#rows==#catalog
	for i,item in ipairs(catalog) do
		rows[i].Inspect.Activated:Fire()
		correct=correct and bag.Inspection.Details.Description.Text==C.Items[item.Id].Description and rows[i].Action.Text=='Take'
		bag.Inspection.Back.Activated:Fire()
	end
	check('all catalog chest rows use the same metadata and preserve Take controls',correct)
	bag.BackpackTab.Activated:Fire()
	local unknown={Id='unlisted',InstanceId='art:unknown',Name='Recovered Part',Value=77}
	show(uiData({Backpack={unknown},Secured={{Id='unlisted',Count=3}}}))
	rows={};for _,child in ipairs(scroll:GetChildren()) do if child.Name=='Item' then table.insert(rows,child) end end
	rows[1].Inspect.Activated:Fire()
	check('unknown metadata retains snapshot name price action and generic description',rows[1].Content.Header.Details:FindFirstChild('Name').Text=='Recovered Part' and rows[1].Content.Header.Details.Value.Text=='77 Cash sell value' and bag.Inspection.Details.Description.Text=='Recovered salvage. Someone might find a use for it.' and rows[1].Action.Text=='Drop')
	check('unknown stash metadata keeps quantity and honest unavailable price without crashing',rows[2].Content.Header.Details:FindFirstChild('Name').Text=='unlisted ×3' and rows[2].Content.Header.Details.Value.Text=='Sell value unavailable')
	check('unknown item row uses neutral gray fallback',sameColor(rows[1].BackgroundColor3,rarity.GetStyle(nil).Background))
	do
		for id,v in pairs(C.Weapons.Variants) do
			local tint=rarity.WeaponColor(v.Rarity)
			show(uiData({OwnedWeapons={id},WeaponLoadout={[v.Base]=id}}))
			local row=scroll.Item
			row.Inspect.Activated:Fire()
			check("equipped stash and detail panel "..id,row.Action.Text=="Equipped" and not row.Action.Active
				and row.Content.Header.Details:FindFirstChild("Name").Text==v.Name
				and row.Content.Header.Details.Value.Text==v.Rarity and sameColor(row.RarityBorder.Color,tint)
				and sameColor(bag.Inspection.ItemName.TextColor3,tint)
				and string.find(bag.Inspection.Details.Stats.Text,v.Rarity,1,true))
			bag.Inspection.Back.Activated:Fire()
			for _,kind in ipairs({"Chest","Player Crate","Boss Crate"}) do
				show(uiData({Container={Id="test",Name=kind,Private=kind=="Boss Crate",
					Items={{Id=id,InstanceId="loot",Value=0}}},OpenLoot=true}))
				local loot=scroll.Item
				assert(loot.Action.Text=="Take" and loot.Content.Header.Details.Value.Text==v.Rarity
					and loot.Content.Header.Details:FindFirstChild("Name").Text==v.Name and sameColor(loot.RarityBorder.Color,tint))
				bag.BackpackTab.Activated:Fire()
			end
		end
		local original=C.Items.copper.Rarity
		for _,tier in ipairs({'Common','Uncommon','Rare','Epic','Mythic','FABLED'}) do
			C.Items.copper.Rarity=tier
			show(uiData({Backpack={carried[1]},Secured={{Id='copper',Count=1}}}))
			local decorated={};for _,child in ipairs(scroll:GetChildren()) do if child.Name=='Item' then table.insert(decorated,child) end end
			check(tier..' fixture colors backpack and secured inspection rows',#decorated==2 and sameColor(decorated[1].BackgroundColor3,rarity.GetStyle(tier).Background) and sameColor(decorated[2].BackgroundColor3,rarity.GetStyle(tier).Background) and sameColor(decorated[1].RarityBorder.Color,rarity.GetColor(tier)))
			for _,kind in ipairs({'Treasure Chest',"Fallen Player's Backpack"}) do
				show(uiData({Container={Id='rarity:fixture',Name=kind,Items={carried[1]}},OpenLoot=true}))
				check(tier..' fixture colors '..kind..' without changing artwork or Take',sameColor(scroll.Item.BackgroundColor3,rarity.GetStyle(tier).Background) and scroll.Item.Content.Header.Icon.Artwork.Image==C.Items.copper.Image and scroll.Item.Action.Text=='Take' and scroll.Item.Action.Active)
				bag.BackpackTab.Activated:Fire()
			end
		end
		show(uiData({Backpack={carried[1]},CanDrop=false}))
		check('disabled item row preserves readable artwork and visibly dims border',not scroll.Item.Action.Active and scroll.Item.RarityBorder.Transparency==0.55 and sameColor(scroll.Item.BackgroundColor3,rarity.GetStyle('Fabled',{Disabled=true}).Background) and scroll.Item.Content.Header.Icon.Artwork.Image==C.Items.copper.Image)
		C.Items.copper.Rarity=original
		show(uiData())
		local unchanged=true;for _,child in ipairs(scroll:GetChildren()) do if child:IsA('GuiObject') then unchanged=unchanged and child.BackgroundTransparency==1 and not child:FindFirstChild('RarityBorder') end end
		check('empty inventory keeps original transparent empty-state appearance',unchanged and not scroll:FindFirstChild('Item'))
	end
	bag.Inspection.Back.Activated:Fire()
	local savedName,savedDescription,savedImage,savedRarity=C.Items.copper.Name,C.Items.copper.Description,C.Items.copper.Image,C.Items.copper.Rarity
	C.Items.copper.Name=' ';C.Items.copper.Description=false;C.Items.copper.Image=42
	show(uiData({Backpack={carried[1]}}))
	scroll.Item.Inspect.Activated:Fire()
	check('partial or malformed presentation metadata uses snapshot name description and placeholder',scroll.Item.Content.Header.Details:FindFirstChild('Name').Text=='Copper Wire' and bag.Inspection.Details.Description.Text=='Recovered salvage. Someone might find a use for it.' and not scroll.Item.Content.Header.Icon:FindFirstChild('Artwork'))
	bag.Inspection.Back.Activated:Fire()
	C.Items.copper.Description=string.rep('Recovered components awaiting a better home. ',30)
	C.Items.copper.Name=string.rep('Long display name ',10)
	C.Items.copper.Rarity='Display-only tier'
	-- This is a real existing game coin asset, used only in the loader test double.
	C.Items.copper.Image='rbxassetid://82518679346688'
	show(uiData({Backpack={carried[1]}}))
	local itemRow=scroll.Item;local icon=itemRow.Content.Header.Icon;local art=icon.Artwork
	itemRow.Inspect.Activated:Fire()
	local longDescription=bag.Inspection.Details.Description
	check('inventory inspection exposes the full wrapped description in a scrolling region',bag.Inspection.Visible and longDescription.Text==C.Items.copper.Description and longDescription.AutomaticSize=='Y')
	bag.Inspection.Back.Activated:Fire()
	check('valid per-item image keeps placeholder while remaining drawable for loading',art.Image==C.Items.copper.Image and icon.ImageTransparency==0 and art.ImageTransparency==0 and art.ScaleType=='Fit')
	art.IsLoaded=true;now+=.21;Run.RenderStepped:Fire()
	check('loaded artwork replaces the placeholder without obscuring transparent art',icon.ImageTransparency==1 and art.ImageTransparency==0)
	art.IsLoaded=false;show(uiData({Backpack={carried[1]}}))
	itemRow=scroll.Item
	check('a fresh unloaded artwork instance uses the placeholder',itemRow.Content.Header.Icon.ImageTransparency==0)
	itemRow.Inspect.Activated:Fire()
	check('optional rarity renders only from centralized metadata',string.find(bag.Inspection.Details.Stats.Text,'Display-only tier',1,true))
	bag.Inspection.Back.Activated:Fire()
	local layoutViews={{X=1920,Y=1080},{X=1280,Y=662},{X=1024,Y=768},{X=768,Y=1024},
		{X=390,Y=780},{X=320,Y=510},{X=320,Y=440},{X=480,Y=275},{X=568,Y=262}}
	for _,view in ipairs(layoutViews) do
		hud.AbsoluteSize=view;hud:GetPropertyChangedSignal('AbsoluteSize'):Fire()
		local name=itemRow.Content.Header.Details:FindFirstChild('Name')
		check('inventory keeps slot actions reachable at '..view.X..'x'..view.Y,
			itemRow.Size.Y.Offset==80 and name.TextWrapped and itemRow.Action.Size.Y.Offset==44 and itemRow.Action.Position.Y.Offset==18 and
			bag.Size.X.Offset<=view.X-24 and bag.Size.Y.Offset<=view.Y-12 and bag.Size.Y.Offset+scroll.Size.Y.Offset>=72)
	end
	for _,badImage in ipairs({'rbxassetid://0','rbxassetid://ASSET_ID','https://example.invalid/icon.png',' '}) do
		C.Items.copper.Image=badImage;show(uiData({Backpack={carried[1]}}))
		check('invalid image reference falls back: '..badImage,not scroll.Item.Content.Header.Icon:FindFirstChild('Artwork'))
	end
	C.Items.copper.Name=savedName;C.Items.copper.Description=savedDescription;C.Items.copper.Image=savedImage;C.Items.copper.Rarity=savedRarity
	show(uiData({Status='Waiting',Secured={{Id='copper',Count=2}},SecuredValue=1800,CanDrop=false}))
	requests=#net.Action.Requests;bag.Sell.Activated:Fire();local sale=net.Action.Requests[#net.Action.Requests]
	check('decorated stash sends existing server-authoritative Sell with no item price or quantity',#net.Action.Requests==requests+1 and sale[1]=='Sell' and sale[2]==nil and sale[3]==nil and type(sale[4])=='string')
	show(uiData({Status='Waiting',CanDrop=false,ScavengerCash=1800,ActionResult={Id=sale[4],Ok=true,Message='Sold stash.'}}))
	check('sale acknowledgement still clears stash and disables empty selling',not bag.Sell.Active and bag.Feedback.Text=='Sold stash.' and not scroll:FindFirstChild('Item'))
	-- Execute the shared shop LocalScript in both modes, checking currency labels.
	-- Exercise the actual marketplace module, including request identity and totals.
	enums.KeyCode.N='N'
	local marketModule=loadSource('MarketplaceUI.luau',{Instance={new=clientObject},UDim2=udim2,UDim={new=function(s,o)return {Scale=s,Offset=o}end},Vector2={new=function(x,y)return {X=x,Y=y}end}})
	marketModule.Start()
	local marketGui=uiPlayer.PlayerGui.ScavengerMarketplace;local marketWindow=marketGui.Market
	local marketEntries={
		{Id='bandage',BuyPrice=750,SellPrice=300,Category='Medical',BuyMax=2,Owned=2,Stash=0,SaleTotals={300,600}},
		{Id='medkit',BuyPrice=4500,SellPrice=1800,Category='Medical',BuyMax=3,Owned=0,Stash=0,SaleTotals={}},
		{Id='ammo_deagle',BuyPrice=600,SellPrice=240,Category='Ammo',BuyMax=2,Owned=1,Stash=0,SaleTotals={120}},
		{Id='copper',SellPrice=900,Category='Salvage',BuyMax=0,Owned=0,Stash=3,SaleTotals={}},
	}
	local function marketShow(extra)
		local d=uiData({Status='Waiting',Marketplace={Token='market-session',Sequence=0,Entries=marketEntries,CanBuy=true,CanSell=true,Free=2}})
		for k,v in pairs(extra or {}) do d[k]=v end
		show(d)
	end
	marketShow();marketGui.MarketToggle.Activated:Fire()
	check('market touch cannot cover an open backpack',bag.Visible and not marketWindow.Visible)
	bag.Close.Activated:Fire()
	uiPlayer.PlayerGui:SetAttribute('ScavengerHelpOpen',true)
	input.InputBegan:Fire({KeyCode=enums.KeyCode.N},false)
	check('market shortcut respects the Help window',not marketWindow.Visible)
	uiPlayer.PlayerGui:SetAttribute('ScavengerHelpOpen',false)
	marketGui.MarketToggle.Activated:Fire()
	check('market opens from touch button and reserves modal state',marketWindow.Visible and uiPlayer.PlayerGui:GetAttribute('ScavengerMarketOpen') and not hud.Enabled)
	check('market shows actual balance and available backpack space',marketWindow.Summary.Text=='50000 Cash  ·  Backpack 0 / 2  ·  2 free')
	local marketRows=marketWindow.Items
	do
		local originalBandage,originalCopper=C.Items.bandage.Rarity,C.Items.copper.Rarity
		for _,tier in ipairs({'Common','Uncommon','Rare','Epic','Mythic','Fabled'}) do
			C.Items.bandage.Rarity=tier;C.Items.copper.Rarity=tier;marketShow()
			check(tier..' fixture colors marketplace purchase card',sameColor(marketRows.Item_bandage_Backpack.BackgroundColor3,rarity.GetStyle(tier).Background))
			marketRows.Item_bandage_Backpack.Activated:Fire()
			local card=marketRows.Item_bandage_Backpack;local selectedBackground=card.BackgroundColor3
			check(tier..' selection retains rarity tint with white outline',sameColor(selectedBackground,rarity.GetStyle(tier,{Selected=true}).Background) and card.RarityBorder.Thickness==2 and card.RarityBorder.Color.R>0.95 and not card.AutoButtonColor)
			card.MouseEnter:Fire();local hovered=card.BackgroundColor3;card.MouseButton1Down:Fire();local pressed=card.BackgroundColor3;card.MouseButton1Up:Fire()
			check(tier..' hover and pressed backgrounds stay distinct',not sameColor(hovered,selectedBackground) and not sameColor(pressed,hovered) and sameColor(card.BackgroundColor3,hovered))
			card.MouseLeave:Fire();check(tier..' pointer exit restores selected state',sameColor(card.BackgroundColor3,selectedBackground))
			card.SelectionGained:Fire();card.SelectionLost:Fire()
			check(tier..' gamepad focus restores selection without changing transactions',sameColor(card.BackgroundColor3,selectedBackground) and card.RarityBorder.Thickness==2)
			marketWindow.SellTab.Activated:Fire()
			check(tier..' fixture colors carried and stash selling cards',sameColor(marketRows.Item_bandage_Backpack.BackgroundColor3,rarity.GetStyle(tier).Background) and sameColor(marketRows.Item_copper_Stash.BackgroundColor3,rarity.GetStyle(tier).Background))
			marketWindow.BuyTab.Activated:Fire()
		end
		C.Items.bandage.Rarity=originalBandage;C.Items.copper.Rarity=originalCopper;marketShow()
	end
	check('Buy tab only lists supported purchasable supplies',marketRows:FindFirstChild('Item_bandage_Backpack') and marketRows:FindFirstChild('Item_ammo_deagle_Backpack') and not marketRows:FindFirstChild('Item_copper_Backpack'))
	local marketIcon=marketRows.Item_ammo_deagle_Backpack.Icon
	check('market preserves placeholder while existing item artwork is unavailable',marketIcon.Image==C.ItemPresentation.PlaceholderImage and marketIcon.ImageTransparency==0 and marketIcon.Artwork.Image==C.Items.ammo_deagle.Image)
	marketIcon.Artwork.IsLoaded=true;Run.RenderStepped:Fire()
	check('market displays loaded artwork with existing placeholder fallback',marketIcon.ImageTransparency==1)
	marketRows.Item_bandage_Backpack.Activated:Fire();marketWindow.Plus.Activated:Fire()
	check('quantity selection previews full server catalog total',marketWindow.Quantity.Text=='2' and marketWindow.Transact.Text=='Buy 2\n1500 Cash')
	marketWindow.Plus.Activated:Fire();requests=#net.Action.Requests
	marketWindow.Transact.Activated:Fire()
	check('over-capacity purchase is disabled and clearly explained',not marketWindow.Transact.Active and string.find(marketWindow.Feedback.Text,'exceeds',1,true) and #net.Action.Requests==requests)
	marketWindow.Max.Activated:Fire();marketWindow.Transact.Activated:Fire()
	local marketRequest=net.Action.Requests[#net.Action.Requests]
	check('Buy Max sends bounded quantity without client prices',marketRequest[1]=='Market' and marketRequest[2].Quantity==2 and marketRequest[2].Price==nil and marketRequest[2].Token=='market-session')
	requests=#net.Action.Requests;marketWindow.Transact.Activated:Fire()
	check('pending marketplace transaction cannot double-submit',#net.Action.Requests==requests and marketWindow.Transact.Text=='Waiting…')
	advance(6.1);Run.RenderStepped:Fire();marketWindow.Transact.Activated:Fire()
	check('delayed response retry reuses the same transaction identity',net.Action.Requests[#net.Action.Requests][2]==marketRequest[2])
	marketShow({ActionResult={Market={Sequence=marketRequest[2].Sequence,Ok=true,Message='Purchased 2 bandages.'}}})
	check('market shows correlated server feedback and releases pending request',marketWindow.Feedback.Text=='Purchased 2 bandages.' and marketWindow.Transact.Text=='Buy 2\n1500 Cash')
	marketRows.Item_medkit_Backpack.Activated:Fire();marketWindow.Max.Activated:Fire();requests=#net.Action.Requests;marketWindow.Transact.Activated:Fire()
	check('large purchase requires concrete total confirmation before sending',#net.Action.Requests==requests and marketWindow.Transact.Text=='Confirm 3\n13500 Cash')
	marketWindow.Transact.Activated:Fire();marketRequest=net.Action.Requests[#net.Action.Requests]
	check('confirmation sends exactly one selected large purchase',#net.Action.Requests==requests+1 and marketRequest[2].Id=='medkit' and marketRequest[2].Quantity==3)
	marketShow({ActionResult={Market={Sequence=marketRequest[2].Sequence,Ok=false,Message='Backpack full.'}}})
	check('server purchase rejection remains visible without pretending success',marketWindow.Feedback.Text=='Backpack full.')
	marketWindow.SellTab.Activated:Fire()
	check('Sell tab preserves stash selection and carried supply ownership',marketRows:FindFirstChild('Item_copper_Stash') and marketRows:FindFirstChild('Item_bandage_Backpack'))
	marketRows.Item_ammo_deagle_Backpack.Activated:Fire()
	check('partial ammo sale preview uses remaining-round payout',marketWindow.Transact.Text=='Sell 1\n120 Cash')
	marketRows.Item_copper_Stash.Activated:Fire();marketWindow.Max.Activated:Fire()
	check('Sell All selects owned quantity and preserves existing salvage price',marketWindow.Quantity.Text=='3' and marketWindow.Transact.Text=='Sell 3\n2700 Cash')
	marketWindow.Category.Activated:Fire()
	check('category filtering removes other item categories',marketRows:FindFirstChild('Item_ammo_deagle_Backpack') and not marketRows:FindFirstChild('Item_copper_Stash'))
	for _,view in ipairs({{X=1280,Y=662},{X=320,Y=510},{X=568,Y=262}}) do
		marketGui.AbsoluteSize=view;marketGui:GetPropertyChangedSignal('AbsoluteSize'):Fire()
		check('market layout fits safe desktop/phone viewport '..view.X..'x'..view.Y,marketWindow.Size.X.Offset<=view.X-16 and marketWindow.Size.Y.Offset<=view.Y-12 and marketWindow.Size.Y.Offset+marketRows.Size.Y.Offset>=54 and marketWindow.Transact.Size.Y.Offset==44)
	end
	local loadout={Owned={pack_starter=true,pack_advanced=true,gear_basic=true},
		Equipped={Backpack='pack_advanced',Gear='gear_basic'},CanManage=true,
		BackpackName='Advanced Backpack',GearName='Basic Gear'}
	marketShow({Equipment=loadout,Capacity=40,Count=27})
	marketWindow.EquipmentTab.Activated:Fire()
	local starter=marketRows.Equipment_pack_starter
	check('equipment tab displays names, tier, ownership, price and comparison',starter.Name=='Equipment_pack_starter'
		and starter.State.Text:find('Tier 1') and starter.State.Text:find('Owned') and starter.State.Text:find('5400 Cash')
		and starter.Stats.Text=='+12 slots · 24 total (-16)' and marketRows.Equipment_pack_advanced.State.Text:find('Equipped'))
	check('pack controls allow removal and restrict direct sales to Common through Mythic',
		marketRows.Equipment_pack_advanced.Unequip and marketRows.Equipment_pack_mythic.Buy
		and not marketRows.Equipment_pack_divine.Buy and not marketRows.Equipment_pack_eternal.Buy
		and marketRows.Equipment_pack_eternal.State.Text:find('Unavailable'))
	starter.Equip.Activated:Fire();local swap=net.Action.Requests[#net.Action.Requests][2]
	check('touch-sized equipment action sends only server-resolved identity and operation',
		starter.Equip.Size.Y.Offset==44 and swap.Id=='pack_starter' and swap.Mode=='Equip' and swap.Quantity==1 and swap.Capacity==nil)
	marketShow({Equipment=loadout,Capacity=40,Count=27,ActionResult={Market={Sequence=swap.Sequence,Ok=false,Message='Free 3 slots before switching.'}}})
	check('equipment screen shows correlated downgrade rejection',marketWindow.Feedback.Text=='Free 3 slots before switching.')
	for _,view in ipairs({{X=1280,Y=662},{X=320,Y=510},{X=568,Y=262}}) do
		marketGui.AbsoluteSize=view;marketGui:GetPropertyChangedSignal('AbsoluteSize'):Fire()
		check('equipment catalogue scroll and controls fit viewport '..view.X..'x'..view.Y,
			marketWindow.Size.X.Offset<=view.X-16 and marketWindow.Size.Y.Offset+marketRows.Size.Y.Offset>=54
			and marketRows.Equipment_pack_explorer.Buy.Size.Y.Offset==44 and not marketWindow.Plus.Visible)
	end
	marketWindow.Close.Activated:Fire()
	check('closing marketplace restores HUD and modal state',not marketWindow.Visible and hud.Enabled and not uiPlayer.PlayerGui:GetAttribute('ScavengerMarketOpen'))
	enums.Font.Oswald='Oswald';enums.Font.SourceSans='SourceSans'
	enums.TextXAlignment.Right='Right';enums.ZIndexBehavior={Sibling='Sibling'}
	enums.ScaleType={Fit='Fit'};enums.HorizontalAlignment={Center='Center'}
	local function shopUI(mode)
		RS:SetAttribute('GameMode',mode)
		uiPlayer:SetAttribute('ScavengerDataReady',true)
		shop.SendCatalog.OnClientEvent=signal();shop.UpdateShop.OnClientEvent=signal()
		loadSource('integrations/StarterPlayer.StarterPlayerScripts.ShopClient.luau',{Instance={new=clientObject},UDim2=udim2,UDim={new=function(s,o)return {Scale=s,Offset=o}end},Vector2={new=function(x,y)return {X=x,Y=y}end}})
		local screen=uiPlayer.PlayerGui.WeaponShop
		local title=screen.ShopFrame.TitleBar
		shop.SendCatalog.OnClientEvent:Fire({{name='AK-47',price=mode=='Scavenger' and C.Weapons.Price('AK-47') or 75,statsText='Test weapon'}})
		shop.UpdateShop.OnClientEvent:Fire(mode=='Scavenger' and 166667 or 50000,{})
		local priceText
		for _,child in ipairs(screen.ShopFrame.WeaponList['AK-47']:GetChildren()) do
			if child.Text and string.find(child.Text,'Price:',1,true) then priceText=child.Text end
		end
		return screen,title,priceText
	end
	local cashUI,cashTitle,cashPrice=shopUI('Scavenger')
	check('Scavenger shop and persistent counter label correct currency',cashPrice=='Price: 166667 STASH Cash' and cashTitle.CoinsFrame.CoinsLabel.Text=='166667 STASH Cash' and cashUI.CoinsCounter.CoinsLabel.Text=='166667 STASH Cash')
	do
		local weaponTitle=cashUI.ShopFrame.WeaponList["AK-47"].WeaponTitle
		check("weapon shop displays condition and Epic color",weaponTitle.Text=="Intact AK-47 · Epic"
			and sameColor(weaponTitle.TextColor3,rarity.WeaponColor("Epic")))
	end
	local buy=cashUI.ShopFrame.WeaponList['AK-47'].BuyButton;shop.BuyWeapon.Requests={}
	local shopToggle=uiPlayer.PlayerGui.WeaponShopToggle.ShopToggle
	uiPlayer.PlayerGui:SetAttribute('ScavengerMarketOpen',true);shopToggle.Activated:Fire()
	check('weapon shop cannot overlap marketplace modal',not cashUI.ShopFrame.Visible)
	uiPlayer.PlayerGui:SetAttribute('ScavengerMarketOpen',false)
	uiPlayer.PlayerGui:SetAttribute('ScavengerMapOpen',true);shopToggle.Activated:Fire()
	check('weapon shop preserves existing field map modal guard',not cashUI.ShopFrame.Visible)
	uiPlayer.PlayerGui:SetAttribute('ScavengerMapOpen',false)
	uiPlayer.PlayerGui:SetAttribute('ScavengerInventoryOpen',true)
	shopToggle.Activated:Fire()
	check('weapon shop rejects activation while backpack owns the screen',not cashUI.ShopFrame.Visible)
	check('shop toggle hides while inventory modal is open',not shopToggle.Visible)
	uiPlayer.PlayerGui:SetAttribute('ScavengerInventoryOpen',false)
	check('shop toggle returns above summary as a full-size touch control',shopToggle.Visible and shopToggle.Size.Y.Offset==44 and uiPlayer.PlayerGui.WeaponShopToggle.DisplayOrder>hud.DisplayOrder)
	check('Scavenger affordable weapon has a full-size enabled Buy button',buy.Text=='Buy' and buy.Active and buy.Size.Y.Offset==44)
	buy.Activated:Fire();buy.Activated:Fire();local purchase=shop.BuyWeapon.Requests[1]
	check('shop pending purchase blocks repeated clicks',#shop.BuyWeapon.Requests==1 and buy.Text=='Buying…' and not buy.Active)
	shop.UpdateShop.OnClientEvent:Fire(166667,{})
	check('unrelated cash updates do not release pending purchase',not buy.Active)
	shop.UpdateShop.OnClientEvent:Fire(166667,{}, {Id=purchase[2],Ok=false,Message='Insufficient STASH Cash.'})
	check('shop failure restores controls and reports server reason',buy.Active and cashUI.ShopFrame.Feedback.Text=='Insufficient STASH Cash.')
	shop.UpdateShop.OnClientEvent:Fire(166666,{})
	buy.Activated:Fire()
	check('unaffordable weapon says Need Cash and cannot request purchase',buy.Text=='Need Cash' and not buy.Active and #shop.BuyWeapon.Requests==1)
	shop.UpdateShop.OnClientEvent:Fire(166667,{});buy.Activated:Fire();purchase=shop.BuyWeapon.Requests[2]
	shop.UpdateShop.OnClientEvent:Fire(0,{'AK-47'},{Id=purchase[2],Ok=true,Message='Purchased AK-47.'})
	check('shop matching success displays permanent ownership and result',buy.Text=='Owned' and not buy.Active and cashUI.ShopFrame.Feedback.Text=='Purchased AK-47.')
	buy.Activated:Fire();check('already-owned weapon sends no duplicate purchase',#shop.BuyWeapon.Requests==2)
	shop.UpdateShop.OnClientEvent:Fire(166667,{});buy.Activated:Fire();now+=5.1;Run.RenderStepped:Fire()
	check('shop timeout releases controls and requests cash ownership refresh',buy.Active and string.find(cashUI.ShopFrame.Feedback.Text,'response delayed',1,true))
	uiPlayer:SetAttribute('ScavengerDataReady',false);buy.Activated:Fire()
	check('shop waits for authoritative profile readiness',buy.Text=='Loading…' and not buy.Active and #shop.BuyWeapon.Requests==3)
	uiPlayer:SetAttribute('ScavengerDataReady',true)
	for _,view in ipairs({{X=1280,Y=662},{X=320,Y=510},{X=568,Y=262}}) do
		cashUI.AbsoluteSize=view;cashUI:GetPropertyChangedSignal('AbsoluteSize'):Fire()
		check('shop fits safe viewport '..view.X..'x'..view.Y,cashUI.ShopFrame.Size.X.Offset<=view.X-24 and cashUI.ShopFrame.Size.Y.Offset<=view.Y-12 and cashUI.ShopFrame.Size.Y.Offset+cashUI.ShopFrame.WeaponList.Size.Y.Offset>=86)
	end
	shop.UpdateShop.OnClientEvent:Fire(0,{'AK-47'})
	check('Scavenger shop shows ownership after balance debit',cashUI.ShopFrame.WeaponList['AK-47'].BuyButton.Text=='Owned')
	shop.SendCatalog.OnClientEvent:Fire({});shop.UpdateShop.OnClientEvent:Fire(0,{})
	now+=8;shop.UpdateShop.OnClientEvent:Fire(0,{})
	check('empty shop catalog retains clear empty-state feedback',string.find(cashUI.ShopFrame.Feedback.Text,'No weapons available',1,true))
	shopToggle.Activated:Fire();uiPlayer:SetAttribute('SOOSpectating',true)
	check('spectator entry closes existing shop and inventory modal owners',not cashUI.ShopFrame.Visible and not bag.Visible)
	local sent=#shop.BuyWeapon.Requests;shopToggle.Activated:Fire();input.InputBegan:Fire({KeyCode='B'},false);buy.Activated:Fire();openPack()
	check('spectator cannot reopen shop backpack or send client purchases',not cashUI.ShopFrame.Visible and not bag.Visible and #shop.BuyWeapon.Requests==sent)
	uiPlayer:SetAttribute('SOOSpectating',false)
	cashUI:Destroy();uiPlayer.PlayerGui.WeaponShopToggle:Destroy()
	local classicUI,classicTitle,classicPrice=shopUI('Classic')
	check('Classic shop keeps original coin labels',classicPrice=='Price: 75 coins' and classicTitle.CoinsFrame.CoinsLabel.Text=='50000' and classicUI.CoinsCounter.CoinsLabel.Text=='50000 coins')
	check('Classic shop keeps original panel sizing and typography',classicUI.IgnoreGuiInset and classicUI.ShopFrame.Size.X.Scale==0.9 and classicUI.ShopFrame.Size.Y.Scale==0.8 and classicTitle.TextLabel.Font=='Oswald' and not classicUI.ShopFrame.Feedback.Visible)
	local classicBuy=classicUI.ShopFrame.WeaponList['AK-47'].BuyButton;shop.BuyWeapon.Requests={};classicBuy.MouseButton1Click:Fire()
	check('Classic purchase UI keeps original remote arguments and click behavior',#shop.BuyWeapon.Requests==1 and #shop.BuyWeapon.Requests[1]==1 and shop.BuyWeapon.Requests[1][1]=='AK-47')
	RS:SetAttribute('GameMode','Scavenger')
	hud.AbsoluteSize={X=320,Y=510};hud:GetPropertyChangedSignal('AbsoluteSize'):Fire()
	uiPlayer.PlayerGui:SetAttribute('ScavengerBossVisible',true)
	check('portrait boss bar reserves space above existing summary and notice',hud.Summary.Position.Y.Offset==12 and hud.Notice.Position.Y.Offset==126)
	hud.AbsoluteSize={X=568,Y=262};hud:GetPropertyChangedSignal('AbsoluteSize'):Fire()
	check('short landscape keeps existing controls on screen beside boss bar',hud.Summary.Position.Y.Offset==12 and hud.Notice.Position.Y.Offset==126)
	uiPlayer.PlayerGui:SetAttribute('ScavengerBossVisible',false)
	check('boss UI exit restores existing landscape notice position',hud.Notice.Position.Y.Offset==62)
	hud.Enabled=true;uiPlayer.PlayerGui:SetAttribute('ScavengerBossVisible',false)
	show(uiData({Phase='Intermission',Deadline=now+15,Status='Survived'}));Run.RenderStepped:Fire()
	check('intermission shows the real countdown and authoritative cash in staging',hud.Staging.Visible and hud.Staging.Deployment.Countdown.Text=='00:15' and string.find(hud.Staging.Deployment.Balance.Text,'50000',1,true))
	local rank=hud.Staging.Masthead.Rank
	show(uiData({Phase='Intermission',Status='Waiting',Progression=moduleValues.Progression.Resolve(6750)}));Run.RenderStepped:Fire()
	check('staging renders authoritative rank, XP and fraction',rank.Title.Text=='SPECIALIST III  ·  LEVEL 13'
		and rank.Experience.Text=='750 / 1,500 XP' and rank.Track.Fill.Size.X.Scale==0.5)
	show(uiData({Phase='Intermission',Status='Waiting',Progression=moduleValues.Progression.Resolve(3568000)}));Run.RenderStepped:Fire()
	check('level 100 shows final requirement',rank.Title.Text=='GODLY XX  ·  LEVEL 100 MAX' and rank.Experience.Text=='0 / 100,000 XP')
	show(uiData({Phase='Intermission',Status='Waiting',Progression=moduleValues.Progression.Resolve(4000000)}));Run.RenderStepped:Fire()
	check('completed rank shows lifetime XP without level 101',rank.Title.Text=='GODLY XX  ·  LEVEL 100 MAX'
		and rank.Experience.Text=='COMPLETE  ·  4,000,000 LIFETIME XP' and rank.Track.Fill.Size.X.Scale==1)
	check('staging covers device insets behind the safe-area controls',uiPlayer.PlayerGui.ScavengerStagingBackdrop.Enabled and uiPlayer.PlayerGui.ScavengerStagingBackdrop.ScreenInsets=='None')
	check('staging capacity uses the authoritative slot count and limit',hud.Staging.Deployment.Capacity.Text=='PACK  0 / 2')
	for _,view in ipairs(layoutViews) do
		hud.AbsoluteSize=view;hud:GetPropertyChangedSignal('AbsoluteSize'):Fire()
		local stage=hud.Staging;local settings=stage.Navigation.Settings
		local hero=stage.Deployment
		local details=stage.MapDetails
		check('lobby metrics clear objectives and queue at '..view.X..'x'..view.Y,
			hero.Objective.Position.Y.Offset+hero.Objective.Size.Y.Offset<=hero.Balance.Position.Y.Offset and
			hero.Balance.Position.Y.Offset+hero.Balance.Size.Y.Offset<=hero.Queue.Position.Y.Offset and
			hero.Balance.Position.X.Offset+hero.Balance.Size.X.Offset<hero.Capacity.Position.X.Offset)
		check('map card clears deployment at '..view.X..'x'..view.Y,
			not details.Visible or hero.Position.X.Offset+hero.Size.X.Offset<details.Position.X.Offset or
			hero.Position.Y.Offset+hero.Size.Y.Offset<details.Position.Y.Offset)
		check('staging controls fit the safe viewport at '..view.X..'x'..view.Y,
			settings.Position.X.Offset+settings.Size.X.Offset<=view.X and settings.Size.Y.Offset>=44 and
			stage.Deployment.Queue.Size.Y.Offset>=44 and
			stage.Deployment.Position.Y.Offset+stage.Deployment.Size.Y.Offset<=view.Y+stage.Navigation.Position.Y.Offset)
	end
	show(uiData({Phase='Intermission',Deadline=now+15,Status='Waiting',Queued=false}));Run.RenderStepped:Fire()
	check('unqueued staging displays preparation with the visible objective on short screens',hud.Staging.Deployment.Countdown.Text=='Prepare your loadout' and hud.Staging.Deployment.Objective.Visible)
	local calls=#net.Action.Requests
	hud.Staging.Navigation.Map.Activated:Fire()
	check('staging map navigation only requests the local map',uiPlayer.PlayerGui:GetAttribute('ScavengerMapRequested')==1 and #net.Action.Requests==calls)
	Run.RenderStepped:Fire()
	hud.Staging.Navigation.Pack.Activated:Fire()
	check('staging inventory entry opens the real backpack',bag.Visible and not hud.Staging.Visible)
	bag.Close.Activated:Fire()
	show(uiData());Run.RenderStepped:Fire()
	check('active snapshot releases staging and shows the live field HUD',not hud.Staging.Visible and hud.Summary.Visible and not uiPlayer.PlayerGui.ScavengerStagingBackdrop.Enabled)
	for round,status in ipairs({'Eliminated','Extracted'}) do
		show(uiData({Round=round}));openPack()
		show(uiData({Round=round,Phase='Results',Deadline=0,Status=status,Queued=true,CanDrop=false}))
		local intermission=uiData({Round=round,Phase='Intermission',Deadline=now+15,Status=status,Queued=true,CanDrop=false})
		show(intermission);Run.RenderStepped:Fire()
		check(status..' player returns to the lobby at intermission',not bag.Visible and hud.Staging.Visible and uiPlayer.PlayerGui:GetAttribute('ScavengerLobbyReturnRound')==round)
		openPack();show(intermission);Run.RenderStepped:Fire()
		check(status..' player can open lobby panels after the automatic return',bag.Visible and not hud.Staging.Visible)
		bag.Close.Activated:Fire()
	end
	-- Prompt presentation uses Roblox's hold methods and owns no gameplay requests.
	local promptService={PromptShown=signal(),PromptHidden=signal()}
	services.ProximityPromptService=promptService
	enums.ProximityPromptStyle={Custom='Custom',Default='Default'}
	enums.ProximityPromptInputType={Touch='Touch',Gamepad='Gamepad'}
	enums.UserInputType={Touch='Touch',MouseButton1='MouseButton1'}
	input.InputEnded=signal()
	workspace.DescendantRemoving=signal()
	local worldGui=clientObject('ScreenGui');worldGui.Parent=uiPlayer.PlayerGui
	local interaction=object('ProximityPrompt','UISpec',map.Trader)
	interaction.Style='Default';interaction.ActionText='Open marketplace';interaction.ObjectText='Supplies'
	interaction.MaxActivationDistance=10;interaction.HoldDuration=.5;interaction.PromptButtonHoldEnded=signal()
	for _, object in ipairs(map:GetDescendants()) do
		if object:IsA('GuiObject') and object.BackgroundTransparency==nil then object.BackgroundTransparency=1 end
	end
	function interaction:InputHoldBegin() self.Holding=true end
	function interaction:InputHoldEnd() self.Holding=false end
	loadSource('WorldUI.luau',{script={Parent=net},Vector3=env.Vector3,UDim2=udim2}).start(worldGui)
	promptService.PromptShown:Fire(interaction,'Touch')
	local promptGui=uiPlayer.PlayerGui.ScavengerInteraction
	local finger={UserInputType='Touch'}
	promptGui.Prompt.Input.InputBegan:Fire(finger)
	check('world prompt draws real action text and starts the native hold on touch',interaction.Style=='Custom' and promptGui.Prompt.Action.Text=='Open marketplace' and interaction.Holding)
	uiPlayer.PlayerGui:SetAttribute('ScavengerMapOpen',true)
	check('world prompt hides behind the map modal',not promptGui.Enabled)
	uiPlayer.PlayerGui:SetAttribute('ScavengerMapOpen',false)
	input.InputEnded:Fire(finger)
	check('ending touch releases the native prompt hold',not interaction.Holding)
	promptService.PromptHidden:Fire(interaction)
	interaction.HoldDuration=0
	promptService.PromptShown:Fire(interaction,'Touch')
	check('instant prompts tell touch players to tap',uiPlayer.PlayerGui.ScavengerInteraction.Prompt.Input.Text=='TAP')
	worldGui:Destroy()
	check('destroying the world presentation cleans prompt UI and restores the style',not uiPlayer.PlayerGui:FindFirstChild('ScavengerInteraction') and interaction.Style=='Default')
	interaction:Destroy()
	methods.IsA=originalIsA
end
