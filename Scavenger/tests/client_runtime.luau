-- Runs after runtime.luau in the same deterministic environment.
-- Exercises actual client callbacks and authored sizes; does not render Roblox UI.
do
	local guiClasses={Frame=true,TextLabel=true,TextButton=true,TextBox=true,ImageLabel=true,ScrollingFrame=true}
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
		local obj=object(class);obj.Activated=signal();obj.MouseButton1Click=signal();obj.Visible=true;obj.Enabled=true
		for _,event in ipairs({'MouseEnter','MouseLeave','MouseButton1Down','MouseButton1Up','SelectionGained','SelectionLost'}) do obj[event]=signal() end
		obj.AbsoluteSize={X=0,Y=0}
		if class=='ScreenGui' then obj.AbsoluteSize={X=1280,Y=662} end
		if class=='ScrollingFrame' then obj.CanvasPosition={X=0,Y=0} end
		if class=='TextBox' then obj.ReleaseFocus=function()end end
		if class=='ImageLabel' then obj.IsLoaded=false end
		if class=='ImageLabel' then obj.ImageTransparency=0 end
		return obj
	end
	local enums=env.Enum
	enums.ApplyStrokeMode={Border='Border'}
	enums.Font={GothamMedium='Medium',GothamBold='Bold'};enums.TextXAlignment={Left='Left',Center='Center'}
	enums.AutomaticSize={Y='Y'};enums.SortOrder={LayoutOrder='LayoutOrder'}
	enums.TextYAlignment={Top='Top'};enums.ScaleType={Fit='Fit'}
	enums.MouseBehavior={Default='Default',LockCenter='LockCenter'}
	enums.KeyCode={V='V',J='J',Y='Y',Escape='Escape',F2='F2',DPadLeft='DPadLeft',ButtonB='ButtonB'}
	local input=object('UserInputService');input.InputBegan=signal();input.MouseBehavior='LockCenter';input.MouseIconEnabled=false
	input.LastInputTypeChanged=signal()
	local inputType='MouseMovement'
	function input:GetLastInputType() return {Name=inputType} end
	services.UserInputService=input;Run.RenderStepped=signal()
	services.GuiService={ReducedMotionEnabled=true}
	services.TweenService={}
	services.TextService={GetTextSize=function(self,value,size,font,bounds)
		return {X=bounds.X,Y=size*math.ceil(#value*size*0.5/bounds.X)}
	end}
	workspace.CurrentCamera=object('Camera');workspace.CurrentCamera.ViewportSize={X=1280,Y=720}
	local uiPlayer=player();Players.LocalPlayer=uiPlayer;object('PlayerGui','PlayerGui',uiPlayer)
	net.Update.OnClientEvent=signal();net.Action.Requests={}
	-- Existing inventory tests isolate the separately exercised boss overlay.
	object('ModuleScript','BossHUD',net);moduleValues.BossHUD={Start=function() end}
	object('ModuleScript','MarketplaceUI',net);moduleValues.MarketplaceUI={Start=function() end}
	object('ModuleScript','OnboardingUI',net);moduleValues.OnboardingUI={Start=function()return {Apply=function()end,Destroy=function()end}end}
	object('ModuleScript','MissionUI',net);moduleValues.MissionUI={Start=function()return {Apply=function()end,Destroy=function()end}end}
	object('ModuleScript','MapConfig',net);moduleValues.MapConfig={Enabled=true}
	object('ModuleScript','LobbyController',net);moduleValues.LobbyController={Start=function()return {Apply=function()end,Destroy=function()end}end}
	object('ModuleScript','ExtractionPresentation',net);moduleValues.ExtractionPresentation={Start=function()return {Apply=function()end,Destroy=function()end}end}
	loadSource('Client.client.luau',{Instance={new=clientObject},UDim2=udim2,UDim={new=function(s,o)return {Scale=s,Offset=o}end},Vector2={new=function(x,y)return {X=x,Y=y}end}})
	local hud=uiPlayer.PlayerGui.ScavengerHUD;local bag=hud.Inventory;local scroll=bag.Items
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
	hud.Summary.OpenBag.Activated:Fire()
	check('inventory opens with a visible loading state before first snapshot',bag.Visible and bag.Capacity.Text=='Loading inventory…' and bag.Feedback.Text=='Loading inventory…')
	bag.Close.Activated:Fire()
	do
		show(uiData({Status='Waiting',Queued=false}));Run.RenderStepped:Fire()
		local join=hud.Summary.DeploymentQueue
		join.Activated:Fire()
		local command=net.Action.Requests[#net.Action.Requests]
		check('visible lobby button queues on touch or click',join.Visible and join.Text=='Join next round' and join.Size.Y.Offset>=44 and command[1]=='Queue' and command[2]==true)
		show(uiData({Status='Waiting',Queued=true}));Run.RenderStepped:Fire();join.Activated:Fire()
		check('queued lobby button can cancel before deployment',net.Action.Requests[#net.Action.Requests][2]==false)
		show(uiData());Run.RenderStepped:Fire()
		check('active players have no lobby queue toggle',not join.Visible)
	end
	show(uiData());hud.Summary.OpenBag.Activated:Fire();Run.RenderStepped:Fire()
	check('client active countdown runs while battlefield is occupied',hud.Summary.Timer.Text=='Round · 1:00')
	check('client warns of global gas as extraction deadline approaches',hud.Summary.Hint.Text=='TOXIC GAS · finish extraction before 00:00' and hasText('Finish extraction before 00:00 to earn '..C.Economy.CurrencyName..'. Toxic gas eliminates anyone left.'))
	show(uiData({Phase='Results',Deadline=0,Status='Eliminated',CanDrop=false}));Run.RenderStepped:Fire()
	check('client Results update clears previous battlefield countdown',hud.Summary.Timer.Text=='ROUND ENDED')
	show(uiData({Phase='Intermission',Deadline=now+15,Status='Waiting',CanDrop=false}));Run.RenderStepped:Fire()
	check('client next phase receives its own Intermission countdown',hud.Summary.Timer.Text=='Intermission · 0:15')
	show(uiData())
	check('client empty backpack opens with capacity and empty-state guidance',bag.Visible and bag.Capacity.Text=='0 / 2 slots' and hasText('Empty backpack — inspect a loot container.'))
	check('inventory releases first-person mouse while open',input.MouseBehavior=='Default' and input.MouseIconEnabled)
	check('inventory hides summary to avoid overlapping panels',not hud.Summary.Visible and uiPlayer.PlayerGui:GetAttribute('ScavengerInventoryOpen'))
	bag.Close.Activated:Fire()
	check('closing inventory restores prior mouse and icon state',not bag.Visible and input.MouseBehavior=='LockCenter' and not input.MouseIconEnabled)
	local carried={{InstanceId='one',Id='copper',Name='Copper Wire',Value=900},{InstanceId='two',Id='watch',Name='Pocket Watch',Value=1600}}
	local loot={Id='round:chest',Name='Test Chest',Items={{InstanceId='three',Id='gem',Name='Cut Sapphire',Value=24000}}}
	local full=uiData({Count=2,UnsecuredValue=2500,Backpack=carried,Container=loot,OpenLoot=true})
	show(full)
	check('chest snapshot opens manual loot interface with carried total',bag.Visible and bag.Title.Text=='LOOT / Test Chest' and bag.Total.Text=='Carried value: 2500 Scavenger Cash')
	check('chest shows revised cash sell value and HUD shows independent balance',scroll.Item.Content.Header.Details.Value.Text=='24000 Cash sell value' and hud.Summary.Secured.Text=='50000 Scavenger Cash' and hud.Summary.CarriedValue.Text=='Loot value: 2500 Cash')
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
	check('drop snapshot updates capacity and total while backpack stays open',bag.Visible and bag.Title.Text=='YOUR BACKPACK' and bag.Capacity.Text=='1 / 2 slots' and bag.Total.Text=='Carried value: 1600 Scavenger Cash')
	check('unrelated inventory snapshot cannot release pending request',not actions()[1].Active)
	show(uiData({Count=1,UnsecuredValue=1600,Backpack={carried[2]},Container=loot,ActionResult={Id=dropRequest[4],Ok=true,Message='Discarded Copper Wire.'}}))
	check('matching inventory acknowledgement releases controls and shows success',actions()[1].Active and bag.Feedback.Text=='Discarded Copper Wire.')
	bag.ChestTab.Activated:Fire();actions()[1].Activated:Fire()
	local takeRequest=net.Action.Requests[#net.Action.Requests]
	check('returning to chest sends Take after a slot is freed',takeRequest[1]=='Take' and takeRequest[2]==loot.Id and takeRequest[3]=='three' and type(takeRequest[4])=='string')
	show(uiData({Count=1,Backpack={carried[2]},Container={Id=loot.Id,Name=loot.Name,Items={}},ActionResult={Id=takeRequest[4],Ok=false,Message='That item has already been taken.'}}))
	check('client shared-container update removes taken rows and shows empty state',#actions()==0 and hasText('Empty container — all items have been taken.'))
	check('client rejected action shows readable failure without optimistic inventory mutation',bag.Feedback.Text=='That item has already been taken.' and bag.Capacity.Text=='1 / 2 slots')
	show(uiData({Status='Extracted',CanDrop=false}))
	check('invalidated container session closes chest interface',not bag.Visible)
	local playerLoot={Id='round:drop:1',Name="Fallen Player's Backpack",Items={
		{InstanceId='death:one',Id='bandage',Name='Field Bandage',Value=300},
		{InstanceId='death:two',Id='gem',Name='Cut Sapphire',Value=24000}}}
	show(uiData({Container=playerLoot,OpenLoot=true}))
	check('player loot opens the same inventory panel and item controls',hud.Inventory==bag and bag.Visible and bag.Title.Text=="LOOT / Fallen Player's Backpack" and bag.ChestTab.Text=='Shared loot' and #actions()==2 and actions()[1].Text=='Take')
	requests=#net.Action.Requests;actions()[1].Activated:Fire();local deathRequest=net.Action.Requests[#net.Action.Requests]
	check('player loot selection submits only selected server instance using chest Take remote',#net.Action.Requests==requests+1 and deathRequest[1]=='Take' and deathRequest[2]==playerLoot.Id and deathRequest[3]=='death:one')
	show(uiData({Count=1,Container={Id=playerLoot.Id,Name=playerLoot.Name,Items={playerLoot.Items[2]}},ActionResult={Id=deathRequest[4],Ok=true,Message='Taken Field Bandage.'}}))
	check('player loot partial snapshot retains unselected item and existing feedback',bag.Visible and #actions()==1 and bag.Feedback.Text=='Taken Field Bandage.' and bag.Capacity.Text=='1 / 2 slots')
	show(uiData({Count=1,Container=false}))
	check('empty or removed player container safely closes the shared loot interface',not bag.Visible and not uiPlayer.PlayerGui:GetAttribute('ScavengerInventoryOpen'))
	show(uiData({Container={Id='round:medical',Name='North First Aid',Items={playerLoot.Items[1]}},OpenLoot=true}))
	check('medical chest reuses the same inventory panel after player looting',hud.Inventory==bag and bag.Title.Text=='LOOT / North First Aid' and #actions()==1 and actions()[1].Text=='Take')
	bag.Close.Activated:Fire();local closeRequest=net.Action.Requests[#net.Action.Requests]
	check('shared container close behavior retains CloseLoot request and mouse restoration',closeRequest[1]=='CloseLoot' and not bag.Visible and input.MouseBehavior=='LockCenter')
	hud.Summary.OpenBag.Activated:Fire();show(uiData({Status='Extracted',CanDrop=false,Count=1,Backpack={carried[2]}}))
	requests=#net.Action.Requests;actions()[1].Activated:Fire()
	check('inactive client state disables drop requests',not actions()[1].Active and #net.Action.Requests==requests)
	workspace.CurrentCamera.ViewportSize={X=1148,Y=536};hud.AbsoluteSize={X=1148,Y=478};hud:GetPropertyChangedSignal('AbsoluteSize'):Fire()
	check('panel respects Roblox top-bar inset instead of overflowing the screen',bag.Size.Y.Offset==454 and bag.Size.Y.Offset<hud.AbsoluteSize.Y)
	workspace.CurrentCamera.ViewportSize={X=320,Y=568};hud.AbsoluteSize={X=320,Y=510};hud:GetPropertyChangedSignal('AbsoluteSize'):Fire()
	check('portrait phone panel fits safe viewport without shrinking item text',bag.Size.X.Offset==296 and bag.Size.Y.Offset==486 and scroll.Size.Y.Offset==-302 and bag.Close.Size.Y.Offset==44)
	workspace.CurrentCamera.ViewportSize={X=568,Y=320};hud.AbsoluteSize={X=568,Y=262};hud:GetPropertyChangedSignal('AbsoluteSize'):Fire()
	check('short landscape panel retains scrolling item area and full-size actions',bag.Size.Y.Offset==250 and scroll.Size.Y.Offset==-158 and bag.Size.Y.Offset+scroll.Size.Y.Offset>=92 and not bag.Total.Visible and not bag.Save.Visible and bag.Heal.Size.Y.Offset==44)
	check('short landscape notices sit beside the summary without overlap',hud.Notice.Position.X.Offset>=hud.Summary.Position.X.Offset+hud.Summary.Size.X.Offset and hud.Notice.Position.X.Offset+hud.Notice.Size.X.Offset<=hud.AbsoluteSize.X)
	show(uiData({Count=1,UnsecuredValue=1600,Backpack={carried[2]}}))
	check('compact layout still displays carried value and capacity',string.find(bag.Capacity.Text,'1 / 2 slots',1,true) and string.find(bag.Capacity.Text,'1600 Cash',1,true))
	show(uiData({Count=1,Backpack={carried[2]}}));actions()[1].Activated:Fire();requests=#net.Action.Requests
	local expiredId=net.Action.Requests[requests][4];now+=5.1;Run.RenderStepped:Fire()
	check('inventory timeout clears pending state and requests authoritative refresh',actions()[1].Active and net.Action.Requests[#net.Action.Requests][1]=='Sync' and string.find(bag.Feedback.Text,'response delayed',1,true))
	show(uiData({ActionResult={Id=expiredId,Ok=true,Message='Late success'}}))
	check('late acknowledgement cannot overwrite timeout feedback',string.find(bag.Feedback.Text,'response delayed',1,true))
	input.InputBegan:Fire({KeyCode='Escape'},false)
	check('Escape closes inventory',not bag.Visible)
	show(uiData({Count=1,Backpack={carried[2]}}));hud.Summary.OpenBag.Activated:Fire();actions()[1].Activated:Fire()
	show(uiData({Phase='Results',Status='Survived',CanDrop=false}));Run.RenderStepped:Fire()
	check('phase transition clears inventory pending feedback',bag.Feedback.Text~='Waiting for server…')
	hud.Enabled=false;hud:GetPropertyChangedSignal('Enabled'):Fire()
	check('opening another modal closes inventory and its chest session',not bag.Visible and net.Action.Requests[#net.Action.Requests][1]=='CloseLoot' and not uiPlayer.PlayerGui:GetAttribute('ScavengerInventoryOpen'))
	hud.Enabled=true
	show(uiData({ExtractUntil=now+C.ExtractSeconds}));Run.RenderStepped:Fire()
	check('extraction begins with visible empty progress bar',hud.Summary.ExtractionProgress.Visible and hud.Summary.ExtractionProgress.Fill.Size.X.Scale==0)
	now+=3;Run.RenderStepped:Fire()
	check('extraction progress uses server time and existing six-second duration',hud.Summary.ExtractionProgress.Fill.Size.X.Scale==0.5 and string.find(hud.Summary.Hint.Text,'3s',1,true))
	hud.Summary.OpenBag.Activated:Fire();Run.RenderStepped:Fire()
	check('open inventory retains visible extraction progress and carried value',bag.ExtractionProgress.Visible and bag.ExtractionProgress.Fill.Size.X.Scale==0.5 and string.find(bag.Feedback.Text,'EXTRACTING:',1,true))
	show(uiData({Deadline=now,ExtractUntil=now+3}));Run.RenderStepped:Fire()
	check('client hides extraction progress at zero while awaiting server decision',not hud.Summary.ExtractionProgress.Visible and not bag.ExtractionProgress.Visible and hud.Summary.Timer.Text=='Round · 0:00')
	bag.Close.Activated:Fire()
	for _,status in ipairs({'Active','Eliminated','Extracted','Survived'}) do
		local resetData=uiData({Status=status,Phase=status=='Survived' and 'Results' or 'Active'})
		if status~='Active' then resetData.ExtractUntil=now+3 end
		show(resetData);Run.RenderStepped:Fire()
		check('extraction progress resets on cancellation or '..status,not hud.Summary.ExtractionProgress.Visible and hud.Summary.ExtractionProgress.Fill.Size.X.Scale==0)
	end
	-- Presentation metadata must cover the existing catalog without changing remotes.
	local catalog={};local stash={}
	for id,def in pairs(C.Items) do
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
		local rarity=carriedRow.Content.Header.Details:FindFirstChild('Rarity')
		correct=correct and carriedRow.Content.Description.Text==def.Description and stashRow.Content.Description.Text==def.Description and
			carriedRow.Content.Header.Details:FindFirstChild('Name').Text==def.Name and stashRow.Content.Header.Details:FindFirstChild('Name').Text==def.Name..' ×2' and
			carriedRow.Content.Header.Details.Value.Text==def.Value..' Cash sell value' and stashRow.Content.Header.Details.Value.Text==(def.Value*2)..' Cash sell value' and
			carriedRow.Content.Header.Icon.Image==C.ItemPresentation.PlaceholderImage and (def.Image=='' and not art or art and art.Image==def.Image) and
			(def.Rarity==nil and not rarity or rarity and rarity.Text==def.Rarity)
	end
	check('all catalog items show shared metadata placeholder quantity and existing prices in carried and stash rows',#catalog==13 and correct)
	show(uiData({Count=0,Container={Id='art:chest',Name='Art chest',Items=catalog},OpenLoot=true}))
	rows={};for _,child in ipairs(scroll:GetChildren()) do if child.Name=='Item' then table.insert(rows,child) end end
	correct=#rows==#catalog
	for i,item in ipairs(catalog) do correct=correct and rows[i].Content.Description.Text==C.Items[item.Id].Description and rows[i].Action.Text=='Take' end
	check('all catalog chest rows use the same metadata and preserve Take controls',correct)
	bag.BackpackTab.Activated:Fire()
	local unknown={Id='unlisted',InstanceId='art:unknown',Name='Recovered Part',Value=77}
	show(uiData({Backpack={unknown},Secured={{Id='unlisted',Count=3}}}))
	rows={};for _,child in ipairs(scroll:GetChildren()) do if child.Name=='Item' then table.insert(rows,child) end end
	check('unknown metadata retains snapshot name price action and generic description',rows[1].Content.Header.Details:FindFirstChild('Name').Text=='Recovered Part' and rows[1].Content.Header.Details.Value.Text=='77 Cash sell value' and rows[1].Content.Description.Text=='Recovered salvage. Someone might find a use for it.' and rows[1].Action.Text=='Drop')
	check('unknown stash metadata keeps quantity and honest unavailable price without crashing',rows[2].Content.Header.Details:FindFirstChild('Name').Text=='unlisted ×3' and rows[2].Content.Header.Details.Value.Text=='Sell value unavailable')
	check('unknown item row uses neutral gray fallback',sameColor(rows[1].BackgroundColor3,rarity.GetStyle(nil).Background))
	do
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
	local savedName,savedDescription,savedImage,savedRarity=C.Items.copper.Name,C.Items.copper.Description,C.Items.copper.Image,C.Items.copper.Rarity
	C.Items.copper.Name=' ';C.Items.copper.Description=false;C.Items.copper.Image=42
	show(uiData({Backpack={carried[1]}}))
	check('partial or malformed presentation metadata uses snapshot name description and placeholder',scroll.Item.Content.Header.Details:FindFirstChild('Name').Text=='Copper Wire' and scroll.Item.Content.Description.Text=='Recovered salvage. Someone might find a use for it.' and not scroll.Item.Content.Header.Icon:FindFirstChild('Artwork'))
	C.Items.copper.Description=string.rep('Recovered components awaiting a better home. ',30)
	C.Items.copper.Name=string.rep('Long display name ',10)
	C.Items.copper.Rarity='Display-only tier'
	-- This is a real existing game coin asset, used only in the loader test double.
	C.Items.copper.Image='rbxassetid://82518679346688'
	show(uiData({Backpack={carried[1]}}))
	local itemRow=scroll.Item;local icon=itemRow.Content.Header.Icon;local art=icon.Artwork
	local longDescription=itemRow.Content.Description
	longDescription.AbsoluteSize={X=238,Y=166};Run.RenderStepped:Fire()
	check('long description requests measured full height beyond the original parent bounds',longDescription.Size.Y.Offset==math.ceil(services.TextService:GetTextSize(longDescription.Text,13,'Medium',{X=238,Y=1000000}).Y)+2 and longDescription.Size.Y.Offset>166)
	check('valid per-item image keeps placeholder while remaining drawable for loading',art.Image==C.Items.copper.Image and icon.ImageTransparency==0 and art.ImageTransparency==0 and art.ScaleType=='Fit')
	art.IsLoaded=true;Run.RenderStepped:Fire()
	check('loaded artwork replaces the placeholder without obscuring transparent art',icon.ImageTransparency==1 and art.ImageTransparency==0)
	art.IsLoaded=false;Run.RenderStepped:Fire()
	check('failed or unloaded artwork restores the consistent placeholder',icon.ImageTransparency==0 and art.ImageTransparency==0)
	check('optional rarity renders only from centralized metadata',itemRow.Content.Header.Details.Rarity.Text=='Display-only tier')
	for _,view in ipairs({{X=1280,Y=662},{X=320,Y=510},{X=568,Y=262}}) do
		hud.AbsoluteSize=view;hud:GetPropertyChangedSignal('AbsoluteSize'):Fire()
		local description=itemRow.Content.Description;local name=itemRow.Content.Header.Details:FindFirstChild('Name')
		check('long item text has growing wrapped rows with reachable controls at '..view.X..'x'..view.Y,
			itemRow.AutomaticSize=='Y' and itemRow.Content.AutomaticSize=='Y' and itemRow.Content.Header.AutomaticSize=='Y' and
			description.TextWrapped and description.TextSize==13 and description.Size.X.Scale==1 and description.Size.X.Offset==0 and description.Size.Y.Offset>166 and
			name.TextWrapped and itemRow.Action.Size.Y.Offset==44 and itemRow.Action.Position.Y.Offset==8 and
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
	local function uiEnvironment(module)
		return {script=module,Instance={new=clientObject},UDim2=udim2,UDim={new=function(s,o)return {Scale=s,Offset=o}end},Vector2={new=function(x,y)return {X=x,Y=y}end,zero={X=0,Y=0}},Color3={fromRGB=env.Color3.fromRGB,new=function()return {0,0,0}end}}
	end
	for _,name in ipairs({'LobbyUI','MarketPresentation'}) do
		local module=object('ModuleScript',name,net)
		moduleValues[name]=loadSource(name..'.luau',uiEnvironment(module))
	end
	local marketModule=loadSource('MarketplaceUI.luau',uiEnvironment())
	local marketController=marketModule.Start()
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
	requests=#net.Action.Requests;marketWindow.Transact.Activated:Fire()
	check('sale review names stash source and sends no transaction',#net.Action.Requests==requests and marketWindow.CancelQuote.Visible and marketWindow.Transact.Text=='Confirm 3\n2700 Cash' and string.find(marketWindow.Feedback.Text,'Stash',1,true))
	marketWindow.CancelQuote.Activated:Fire()
	check('canceling a quote preserves the selection and sends no transaction',#net.Action.Requests==requests and not marketWindow.CancelQuote.Visible and marketWindow.Transact.Text=='Sell 3\n2700 Cash')
	marketWindow.Transact.Activated:Fire();marketEntries[4].SellPrice=1000;marketShow()
	check('server snapshot invalidates a changed sale quote',not marketWindow.CancelQuote.Visible and marketWindow.Transact.Text=='Sell 3\n3000 Cash')
	marketWindow.Transact.Activated:Fire();marketWindow.Transact.Activated:Fire()
	local confirmed=net.Action.Requests[#net.Action.Requests][2]
	check('confirmed sale uses exactly one existing server request with source and quantity',#net.Action.Requests==requests+1 and confirmed.Mode=='Sell' and confirmed.Source=='Stash' and confirmed.Quantity==3 and confirmed.Price==nil)
	marketShow({ActionResult={Market={Sequence=confirmed.Sequence,Ok=true,Message='Sold 3.'}}})
	marketWindow.Category.Activated:Fire()
	check('category filtering removes other item categories',marketRows:FindFirstChild('Item_ammo_deagle_Backpack') and not marketRows:FindFirstChild('Item_copper_Stash'))
	for _,view in ipairs({{X=1280,Y=662},{X=320,Y=510},{X=568,Y=262}}) do
		marketGui.AbsoluteSize=view;marketGui:GetPropertyChangedSignal('AbsoluteSize'):Fire()
		check('market layout fits safe desktop/phone viewport '..view.X..'x'..view.Y,marketWindow.Size.X.Offset<=view.X-16 and marketWindow.Size.Y.Offset<=view.Y-12 and marketWindow.Size.Y.Offset+marketRows.Size.Y.Offset>=54 and marketWindow.Transact.Size.Y.Offset==44)
		check('market reflows item cards for '..view.X..'x'..view.Y,marketRows.ItemLayout.FillDirectionMaxCells==(view.X>=800 and 2 or 1))
	end
	check('short market offers a compact entry to search and sort',marketWindow.SearchTools.Visible and not marketWindow.Search.Visible)
	marketWindow.SearchTools.Activated:Fire()
	check('short market can show search and sort without consuming the item list',marketWindow.Search.Visible and marketWindow.Sort.Visible and not marketWindow.Summary.Visible and marketWindow.Size.Y.Offset+marketRows.Size.Y.Offset>=54)
	marketWindow.SearchTools.Activated:Fire()
	marketWindow.Close.Activated:Fire()
	check('closing marketplace restores HUD and modal state',not marketWindow.Visible and hud.Enabled and not uiPlayer.PlayerGui:GetAttribute('ScavengerMarketOpen'))
	marketGui.AbsoluteSize={X=1280,Y=662};marketGui:GetPropertyChangedSignal('AbsoluteSize'):Fire()
	check('lobby can open the NPC trader directly on its Sell tab',marketController.Open('Sell') and marketRows:FindFirstChild('Item_copper_Stash'))
	marketWindow.Search.Text='cop';marketWindow.Search:GetPropertyChangedSignal('Text'):Fire()
	check('trader search matches names and removes unrelated items',marketRows:FindFirstChild('Item_copper_Stash') and not marketRows:FindFirstChild('Item_bandage_Backpack'))
	marketWindow.Search.Text='no result';marketWindow.Search:GetPropertyChangedSignal('Text'):Fire()
	check('trader search explains an empty result',marketRows.Empty.Text=='No items match your search.')
	marketWindow.Close.Activated:Fire()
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
		shop.SendCatalog.OnClientEvent:Fire({{name='AK-47',price=mode=='Scavenger' and 50000 or 75,statsText='Test weapon'}})
		shop.UpdateShop.OnClientEvent:Fire(50000,{})
		local priceText
		for _,child in ipairs(screen.ShopFrame.WeaponList['AK-47']:GetChildren()) do
			if child.Text and string.find(child.Text,'Price:',1,true) then priceText=child.Text end
		end
		return screen,title,priceText
	end
	local cashUI,cashTitle,cashPrice=shopUI('Scavenger')
	check('Scavenger shop and persistent counter label correct currency',cashPrice=='Price: 50000 Scavenger Cash' and cashTitle.CoinsFrame.CoinsLabel.Text=='50000 Scavenger Cash' and cashUI.CoinsCounter.CoinsLabel.Text=='50000 Scavenger Cash')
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
	shop.UpdateShop.OnClientEvent:Fire(50000,{})
	check('unrelated cash updates do not release pending purchase',not buy.Active)
	shop.UpdateShop.OnClientEvent:Fire(50000,{}, {Id=purchase[2],Ok=false,Message='Insufficient Scavenger Cash.'})
	check('shop failure restores controls and reports server reason',buy.Active and cashUI.ShopFrame.Feedback.Text=='Insufficient Scavenger Cash.')
	shop.UpdateShop.OnClientEvent:Fire(49999,{})
	buy.Activated:Fire()
	check('unaffordable weapon says Need Cash and cannot request purchase',buy.Text=='Need Cash' and not buy.Active and #shop.BuyWeapon.Requests==1)
	shop.UpdateShop.OnClientEvent:Fire(50000,{});buy.Activated:Fire();purchase=shop.BuyWeapon.Requests[2]
	shop.UpdateShop.OnClientEvent:Fire(0,{'AK-47'},{Id=purchase[2],Ok=true,Message='Purchased AK-47.'})
	check('shop matching success displays permanent ownership and result',buy.Text=='Owned' and not buy.Active and cashUI.ShopFrame.Feedback.Text=='Purchased AK-47.')
	buy.Activated:Fire();check('already-owned weapon sends no duplicate purchase',#shop.BuyWeapon.Requests==2)
	shop.UpdateShop.OnClientEvent:Fire(50000,{});buy.Activated:Fire();now+=5.1;Run.RenderStepped:Fire()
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
	local sent=#shop.BuyWeapon.Requests;shopToggle.Activated:Fire();input.InputBegan:Fire({KeyCode='B'},false);buy.Activated:Fire();hud.Summary.OpenBag.Activated:Fire()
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
	check('portrait boss bar reserves space above existing summary and notice',hud.Summary.Position.Y.Offset==122 and hud.Notice.Position.Y.Offset==358)
	hud.AbsoluteSize={X=568,Y=262};hud:GetPropertyChangedSignal('AbsoluteSize'):Fire()
	check('short landscape keeps existing controls on screen beside boss bar',hud.Summary.Position.Y.Offset==12 and hud.Notice.Position.Y.Offset==122)
	uiPlayer.PlayerGui:SetAttribute('ScavengerBossVisible',false)
	check('boss UI exit restores existing landscape notice position',hud.Notice.Position.Y.Offset==12)
	do
		enums.ScreenInsets={CoreUISafeInsets='CoreUISafeInsets'}
		enums.FillDirection={Horizontal='Horizontal',Vertical='Vertical'}
		enums.ScrollingDirection={X='X',Y='Y'}
		for _,name in ipairs({'LobbyRegistry','LobbyPages'}) do
			moduleValues[name]=loadSource(name..'.luau',uiEnvironment(object('ModuleScript',name,net)))
		end
		local registry=moduleValues.LobbyRegistry
		local lobbyModule=loadSource('LobbyController.luau',uiEnvironment(net.LobbyController))
		local events,requestsSent={},{}
		uiPlayer.DisplayName='Test Scavenger'
		local lobby=lobbyModule.Start({
			Player=uiPlayer, Items=C.Items, ShowDeferred=true, HasMap=true,
			Open={Sell=function()uiPlayer.PlayerGui:SetAttribute('ScavengerMarketOpen',true);return true end},
			Request=function(...)table.insert(requestsSent,{...})end,
			Track=function(...)table.insert(events,{...})end,
		})
		local lobbyGui=uiPlayer.PlayerGui.ScavengerLobby
		local root=lobbyGui.Lobby;local shell=root.Shell;local page=shell.Page.Content
		check('lobby opens to Overview with loading state and unavailable Cash',root.Visible and page.PageHeader.Heading.Text=='Overview' and page.Connection and shell.Header.Cash.Text=='Cash loading')
		now+=9;Run.RenderStepped:Fire()
		check('lobby enables retry when the initial update is delayed',page.Connection.Heading.Text=='Connection delayed' and page.Connection.Refresh.Active)
		page.Connection.Refresh.Activated:Fire()
		check('lobby retry requests an authoritative snapshot',requestsSent[1][1]=='Sync')
		local snapshot=uiData({Status='Waiting',Queued=false,OwnedWeapons={'Deagle'},ScavengerCash=1234,Missions={Entries={{Completed=true,Claimed=false}}}})
		lobby.Apply(snapshot)
		check('dashboard shows actual snapshot Cash, equipment and reward count',shell.Header.Cash.Text=='1234 Cash' and page.OverviewColumns.EquipmentColumn.Loadout.Description.Text=='Deagle' and string.find(page.OverviewColumns.ActivityColumn.MissionSummary.Description.Text,'1 reward',1,true))
		local destinations=shell.Navigation.Destinations
		for _,group in ipairs(registry.Groups) do
			destinations[group[1]].Activated:Fire()
			check('lobby can navigate to '..group[2],page.PageHeader.Heading.Text==group[2])
		end
		destinations.Commerce.Activated:Fire()
		page.PlayerMarket.PlayerMarket.Activated:Fire()
		check('deferred player marketplace has an inert destination distinct from the NPC shop',page.Availability.Heading.Text=='Deferred' and not page.Availability.Unavailable.Active and #requestsSent==1)
		page.PageHeader.Back.Activated:Fire()
		page.SupplyTrader.Sell.Activated:Fire()
		check('lobby yields ownership to the existing NPC trader',not root.Visible and not uiPlayer.PlayerGui:GetAttribute('ScavengerLobbyOpen'))
		uiPlayer.PlayerGui:SetAttribute('ScavengerMarketOpen',false)
		now+=0.4;Run.RenderStepped:Fire()
		check('closing the NPC trader returns to the originating page',root.Visible and page.SupplyTrader)
		destinations.Deployment.Activated:Fire()
		page.School.Queue.Activated:Fire()
		check('deployment requires a confirmation and sends nothing on preview',root.DialogBackdrop.Visible and #requestsSent==1)
		root.DialogBackdrop.Dialog.Confirmation.Cancel.Activated:Fire()
		check('canceling deployment closes the dialog without sending',not root.DialogBackdrop.Visible and #requestsSent==1)
		page.School.Queue.Activated:Fire()
		root.DialogBackdrop.Dialog.Confirmation.Confirm.Activated:Fire()
		check('confirmed deployment sends existing boolean queue request',#requestsSent==2 and requestsSent[2][1]=='Queue' and requestsSent[2][2]==true and not page.School.Queue.Active)
		snapshot.Queued=true;lobby.Apply(snapshot)
		check('queued snapshot updates both lobby feedback and deployment control',page.School.Queue.Text=='Leave queue' and shell.Notification.Visible)
		local deployed=table.clone(snapshot);deployed.Status='Active';lobby.Apply(deployed)
		check('lobby releases screen and controls for an active round',not root.Visible and not lobbyGui.OpenLobby.Visible and not uiPlayer.PlayerGui:GetAttribute('ScavengerLobbyOpen'))
		snapshot.Status='Waiting';snapshot.Queued=false;lobby.Apply(snapshot)
		check('returning from a round resets to Overview',root.Visible and page.PageHeader.Heading.Text=='Overview')
		lobbyGui.AbsoluteSize={X=320,Y=510};lobbyGui:GetPropertyChangedSignal('AbsoluteSize'):Fire()
		check('portrait keeps a persistent Pages button and a scrollable page',shell.Header.Pages.Visible and shell.Page.Visible and not shell.Navigation.Visible)
		inputType='Gamepad1';input.LastInputTypeChanged:Fire()
		check('controller focuses the compact Pages button',services.GuiService.SelectedObject==shell.Header.Pages)
		shell.Header.Pages.Activated:Fire()
		check('compact navigation shows the active group while leaving full-height scrolling space',shell.Navigation.Visible and not shell.Page.Visible and services.GuiService.SelectedObject==destinations.Dashboard)
		destinations.Social.Activated:Fire()
		check('compact navigation selects Social and restores page focus',shell.Page.Visible and page.PageHeader.Heading.Text=='Social' and services.GuiService.SelectedObject==shell.Header.Pages)
		check('deferred flag only hides deferred routes',not registry.Visible('PlayerMarket',false) and registry.Visible('Party',false) and registry.Visible('Commerce',false))
		check('analytics seam receives allowlisted route context with no user identifiers',events[1][1]=='profile_snapshot_delayed' and events[1][2]=='Dashboard' and #events[1]==2)
		lobby.Destroy()
	end
	methods.IsA=originalIsA
end
