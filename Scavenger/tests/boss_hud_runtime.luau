do
	queue={}
	local me=player();Players.LocalPlayer=me;local pg=object('PlayerGui','PlayerGui',me)
	me:SetAttribute('ScavengerStatus','Active');me:SetAttribute('SOOSpectating',false);net:SetAttribute('Phase','Active')
	local remote=object('RemoteEvent','BossUpdate',net);remote.OnClientEvent=signal()
	local function dim(x,y,z,w) return {X={Scale=x,Offset=y},Y={Scale=z,Offset=w}} end
	local udim2={new=dim,fromOffset=function(x,y)return dim(0,x,0,y)end,fromScale=function(x,y)return dim(x,0,y,0)end}
	local function ui(class)
		local o=object(class);o.Destroying=signal();o.AbsoluteSize={X=1280,Y=662};return o
	end
	local destroy=methods.Destroy
	function methods:Destroy() if self.Destroying then self.Destroying:Fire() end;destroy(self) end
	services.GuiService.ReducedMotionEnabled=false
	local tweens=0;local canceled=0
	services.TweenService={Create=function(self,instance,info,props)
		tweens+=1
		return {Play=function()for k,v in pairs(props) do instance[k]=v end end,Cancel=function()canceled+=1 end}
	end}
	env.Enum.TextXAlignment.Right='Right';env.Enum.EasingStyle={Quad='Quad'};env.Enum.EasingDirection={Out='Out'}
	local hud=loadSource('BossHUD.luau',{Instance={new=ui},UDim2=udim2,UDim={new=function()return {}end},TweenInfo={new=function()return {}end}})
	local gui=hud.Start();local bar=gui.CommanderBar
	local function send(health,maximum,id,phase)
		remote.OnClientEvent:Fire({Id=id or 1,Name='WASTELAND COMMANDER',Health=health,MaxHealth=maximum or 2600,Phase=phase or 1,State='Attacking',Warning='RIFLE AIMING — TAKE COVER'})
	end
	check('boss UI starts hidden and subscribes exactly once',not bar.Visible and remote.OnClientEvent:Count()==1)
	send(1560)
	check('boss bar renders name numeric HP percentage and server warning',bar.Visible and bar.BossName.Text=='WASTELAND COMMANDER' and bar.NumericalHP.Text=='1,560 / 2,600 HP' and bar.Percentage.Text=='60%' and bar.Warning.Text=='RIFLE AIMING — TAKE COVER')
	check('boss health fill matches authoritative ratio',bar.HealthTrack.HealthFill.Size.X.Scale==0.6 and pg:GetAttribute('ScavengerBossVisible'))
	send(1300);check('same encounter health changes use a tween',tweens==1 and bar.HealthTrack.HealthFill.Size.X.Scale==0.5)
	send(1300);check('repeated encounter snapshot does not restart the health tween',tweens==1 and canceled==0)
	send(1500);check('healing cancels old tween and animates the new ratio',tweens==2 and canceled==1 and bar.NumericalHP.Text=='1,500 / 2,600 HP')
	send(9999);check('display clamps overheal to maximum',bar.Percentage.Text=='100%' and bar.NumericalHP.Text=='2,600 / 2,600 HP' and bar.HealthTrack.HealthFill.Size.X.Scale==1)
	send(1040,2600,1,2);check('phase two has distinct visual and text feedback',bar.Phase.Text=='PHASE 2' and bar.HealthTrack.HealthFill.BackgroundColor3==moduleValues.UI.Color.Error)
	for _,view in ipairs({{X=1280,Y=662},{X=800,Y=550},{X=320,Y=510},{X=568,Y=262}}) do
		gui.AbsoluteSize=view;gui:GetPropertyChangedSignal('AbsoluteSize'):Fire();advance(0.001)
		check('boss bar fits desktop mobile safe viewport '..view.X..'x'..view.Y,bar.Size.X.Offset<=view.X-24 and bar.Size.Y.Offset<view.Y and bar.Position.X.Offset+bar.Size.X.Offset<=view.X)
	end
	remote.OnClientEvent:Fire(false)
	check('server encounter end hides bar and releases mobile layout space',not bar.Visible and not pg:GetAttribute('ScavengerBossVisible'))
	send(2000);pg:SetAttribute('ScavengerInventoryOpen',true);send(1950)
	check('inventory modal retains readable header without boss overlay',not bar.Visible and not pg:GetAttribute('ScavengerBossVisible'))
	pg:SetAttribute('ScavengerInventoryOpen',false);send(1900)
	check('boss overlay returns from inventory on next authoritative update',bar.Visible and bar.NumericalHP.Text=='1,900 / 2,600 HP')
	pg:SetAttribute('ScavengerMissionsOpen',true);send(1850)
	check('mission modal hides boss overlay without covering mission controls',not bar.Visible and not pg:GetAttribute('ScavengerBossVisible'))
	pg:SetAttribute('ScavengerMissionsOpen',false);send(1800)
	check('boss overlay returns after missions close on authoritative update',bar.Visible and bar.NumericalHP.Text=='1,800 / 2,600 HP')
	send(2600,2600,2);check('respawn creates fresh encounter fill without old damage animation',bar.Visible and bar.Percentage.Text=='100%' and bar.HealthTrack.HealthFill.Size.X.Scale==1)
	me:SetAttribute('ScavengerStatus','Eliminated');check('player death immediately hides boss UI',not bar.Visible)
	me:SetAttribute('ScavengerStatus','Active');send(2500);me:SetAttribute('SOOSpectating',true)
	check('spectator entry immediately hides boss UI',not bar.Visible)
	me:SetAttribute('SOOSpectating',false);send(-50);check('negative zero and invalid HP never display an invalid bar',not bar.Visible)
	send(1,0);check('zero maximum health hides safely',not bar.Visible)
	send(1,0/0);check('nonfinite maximum health hides safely',not bar.Visible)
	send(2400);advance(3.6);check('stale network snapshots time out and release UI',not bar.Visible)
	send(2300);net:SetAttribute('Phase','Results');check('round end clears UI without waiting for next snapshot',not bar.Visible)
	net:SetAttribute('Phase','Active');send(2200)
	local replacement=hud.Start()
	check('reinitialization destroys previous overlay and disconnects old remote listener',gui.Destroyed and replacement~=gui and remote.OnClientEvent:Count()==1)
	replacement:Destroy()
	check('overlay destruction disconnects all owned listeners and clears reserved space',remote.OnClientEvent:Count()==0 and not pg:GetAttribute('ScavengerBossVisible'))
	methods.Destroy=destroy;queue={}
end
print('FINAL TOTAL: '..passed..' checks passed (deterministic APIs; engine playtests still required).')
