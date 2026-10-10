-- Runs after runtime.luau in the same deterministic environment.
-- Exercises actual client callbacks and authored sizes; does not render Roblox UI.
do
	local guiClasses={Frame=true,TextLabel=true,TextButton=true,ScrollingFrame=true}
	local originalIsA=methods.IsA
	function methods:IsA(class) return (class=='GuiObject' and guiClasses[self.ClassName]) or originalIsA(self,class) end
	function methods:GetPropertyChangedSignal(name) self.signals[name]=self.signals[name] or signal();return self.signals[name] end
	function methods:FireServer(...)
		self.Requests=self.Requests or {};table.insert(self.Requests,{...})
	end
	local function dimension(xScale,xOffset,yScale,yOffset)
		return {X={Scale=xScale,Offset=xOffset},Y={Scale=yScale,Offset=yOffset}}
	end
	local udim2={new=dimension,fromOffset=function(x,y)return dimension(0,x,0,y)end,fromScale=function(x,y)return dimension(x,0,y,0)end}
	local function clientObject(class)
		local obj=object(class);obj.Activated=signal();obj.MouseButton1Click=signal();obj.Visible=true;obj.Enabled=true
		if class=='ScreenGui' then obj.AbsoluteSize={X=1280,Y=662} end
		if class=='ScrollingFrame' then obj.CanvasPosition={X=0,Y=0} end
		return obj
	end
	local enums=env.Enum
	enums.Font={GothamMedium='Medium',GothamBold='Bold'};enums.TextXAlignment={Left='Left',Center='Center'}
	enums.AutomaticSize={Y='Y'};enums.SortOrder={LayoutOrder='LayoutOrder'}
	enums.MouseBehavior={Default='Default',LockCenter='LockCenter'}
	enums.KeyCode={V='V',J='J',Y='Y',Escape='Escape'}
	local input=object('UserInputService');input.InputBegan=signal();input.MouseBehavior='LockCenter';input.MouseIconEnabled=false
	services.UserInputService=input;Run.RenderStepped=signal()
	workspace.CurrentCamera=object('Camera');workspace.CurrentCamera.ViewportSize={X=1280,Y=720}
	local uiPlayer=player();Players.LocalPlayer=uiPlayer;object('PlayerGui','PlayerGui',uiPlayer)
	net.Update.OnClientEvent=signal();net.Action.Requests={}
	loadSource('Client.client.luau',{Instance={new=clientObject},UDim2=udim2,UDim={new=function(s,o)return {Scale=s,Offset=o}end},Vector2={new=function(x,y)return {X=x,Y=y}end}})
	local hud=uiPlayer.PlayerGui.ScavengerHUD;local bag=hud.Inventory;local scroll=bag.Items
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
	show(uiData());hud.Summary.OpenBag.Activated:Fire();Run.RenderStepped:Fire()
	check('client active countdown runs while battlefield is occupied',hud.Summary.Timer.Text=='Round · 1:00')
	show(uiData({Phase='Results',Deadline=0,Status='Eliminated',CanDrop=false}));Run.RenderStepped:Fire()
	check('client Results update clears previous battlefield countdown',hud.Summary.Timer.Text=='ROUND ENDED')
	show(uiData({Phase='Intermission',Deadline=now+15,Status='Waiting',CanDrop=false}));Run.RenderStepped:Fire()
	check('client next phase receives its own Intermission countdown',hud.Summary.Timer.Text=='Intermission · 0:15')
	show(uiData())
	check('client empty backpack opens with capacity and empty-state guidance',bag.Visible and bag.Capacity.Text=='0 / 2 slots' and hasText('Empty backpack — inspect a chest for loot.'))
	check('inventory releases first-person mouse while open',input.MouseBehavior=='Default' and input.MouseIconEnabled)
	check('inventory hides summary to avoid overlapping panels',not hud.Summary.Visible and uiPlayer.PlayerGui:GetAttribute('ScavengerInventoryOpen'))
	bag.Close.Activated:Fire()
	check('closing inventory restores prior mouse and icon state',not bag.Visible and input.MouseBehavior=='LockCenter' and not input.MouseIconEnabled)
	local carried={{InstanceId='one',Id='copper',Name='Copper Wire',Value=900},{InstanceId='two',Id='watch',Name='Pocket Watch',Value=1600}}
	local loot={Id='round:chest',Name='Test Chest',Items={{InstanceId='three',Id='gem',Name='Cut Sapphire',Value=24000}}}
	local full=uiData({Count=2,UnsecuredValue=2500,Backpack=carried,Container=loot,OpenLoot=true})
	show(full)
	check('chest snapshot opens manual loot interface with carried total',bag.Visible and bag.Title.Text=='LOOT / Test Chest' and bag.Total.Text=='Carried value: 2500 Scavenger Cash')
	check('chest shows revised cash sell value and HUD shows independent balance',scroll.Item.Value.Text=='24000 Cash sell value' and hud.Summary.Secured.Text=='50000 Scavenger Cash' and hud.Summary.CarriedValue.Text=='Loot value: 2500 Cash')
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
	hud.Summary.OpenBag.Activated:Fire();show(uiData({Status='Extracted',CanDrop=false,Count=1,Backpack={carried[2]}}))
	requests=#net.Action.Requests;actions()[1].Activated:Fire()
	check('inactive client state disables drop requests',not actions()[1].Active and #net.Action.Requests==requests)
	workspace.CurrentCamera.ViewportSize={X=1148,Y=536};hud.AbsoluteSize={X=1148,Y=478};hud:GetPropertyChangedSignal('AbsoluteSize'):Fire()
	check('panel respects Roblox top-bar inset instead of overflowing the screen',bag.Size.Y.Offset==454 and bag.Size.Y.Offset<hud.AbsoluteSize.Y)
	workspace.CurrentCamera.ViewportSize={X=320,Y=568};hud.AbsoluteSize={X=320,Y=510};hud:GetPropertyChangedSignal('AbsoluteSize'):Fire()
	check('portrait phone panel fits safe viewport without shrinking item text',bag.Size.X.Offset==296 and bag.Size.Y.Offset==486 and scroll.Size.Y.Offset==-302 and bag.Close.Size.Y.Offset==44)
	workspace.CurrentCamera.ViewportSize={X=568,Y=320};hud.AbsoluteSize={X=568,Y=262};hud:GetPropertyChangedSignal('AbsoluteSize'):Fire()
	check('short landscape panel retains a complete item row and full-size actions',bag.Size.Y.Offset==250 and scroll.Size.Y.Offset==-178 and bag.Size.Y.Offset+scroll.Size.Y.Offset>=72 and not bag.Total.Visible and not bag.Save.Visible and bag.Heal.Size.Y.Offset==44)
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
	bag.Close.Activated:Fire()
	for _,status in ipairs({'Active','Eliminated','Extracted','Survived'}) do
		local resetData=uiData({Status=status,Phase=status=='Survived' and 'Results' or 'Active'})
		if status~='Active' then resetData.ExtractUntil=now+3 end
		show(resetData);Run.RenderStepped:Fire()
		check('extraction progress resets on cancellation or '..status,not hud.Summary.ExtractionProgress.Visible and hud.Summary.ExtractionProgress.Fill.Size.X.Scale==0)
	end
	-- Execute the shared shop LocalScript in both modes, checking currency labels.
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
	uiPlayer.PlayerGui:SetAttribute('ScavengerInventoryOpen',true)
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
	cashUI:Destroy();uiPlayer.PlayerGui.WeaponShopToggle:Destroy()
	local classicUI,classicTitle,classicPrice=shopUI('Classic')
	check('Classic shop keeps original coin labels',classicPrice=='Price: 75 coins' and classicTitle.CoinsFrame.CoinsLabel.Text=='50000' and classicUI.CoinsCounter.CoinsLabel.Text=='50000 coins')
	check('Classic shop keeps original panel sizing and typography',classicUI.IgnoreGuiInset and classicUI.ShopFrame.Size.X.Scale==0.9 and classicUI.ShopFrame.Size.Y.Scale==0.8 and classicTitle.TextLabel.Font=='Oswald' and not classicUI.ShopFrame.Feedback.Visible)
	local classicBuy=classicUI.ShopFrame.WeaponList['AK-47'].BuyButton;shop.BuyWeapon.Requests={};classicBuy.MouseButton1Click:Fire()
	check('Classic purchase UI keeps original remote arguments and click behavior',#shop.BuyWeapon.Requests==1 and #shop.BuyWeapon.Requests[1]==1 and shop.BuyWeapon.Requests[1][1]=='AK-47')
	RS:SetAttribute('GameMode','Scavenger')
	methods.IsA=originalIsA
end
print('TOTAL: '..passed..' checks passed (mocked Roblox APIs; no Studio, physics, network, or live DataStore validation).')
