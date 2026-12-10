do
	queue={}
	for _,old in ipairs(Players:GetPlayers()) do old.Parent=nil end
	Players.PlayerAdded=signal();Players.PlayerRemoving=signal()
	moduleValues.Profiles={
		Load=function() return {Secured={},ScavengerCash=0,OwnedWeapons={},WeaponAmmo={Deagle=0},SessionOnly=true} end,
		Save=function() return true end,
	}
	local intermission,results=C.IntermissionSeconds,C.ResultsSeconds
	C.IntermissionSeconds,C.ResultsSeconds=1,1
	S=loadSource('Service.luau',{script=modules.Service});moduleValues.Service=S;S.Init()
	local attacker,opponent=player(),player()
	joinQueue(attacker);joinQueue(opponent)
	local dagger,otherDagger=attacker.Backpack.Dagger,opponent.Backpack.Dagger
	check('new accounts receive distinct permanent Dagger tools with a held model',dagger and otherDagger and dagger~=otherDagger
		and dagger:IsA('Tool') and dagger.Handle and dagger.Blade and dagger:GetAttribute('SOODagger') and not dagger.CanBeDropped)
	check('starting dagger costs no cash, inventory slots, or ownership data',S.States[attacker].ScavengerCash==0
		and snapshot(attacker).Count==0 and next(S.States[attacker].OwnedWeapons)==nil and S.States[attacker].WeaponAmmo.Dagger==nil)
	local pistol=starterPack.Deagle:Clone();pistol.Parent=attacker.Backpack
	local raycast=workspace.Raycast
	local contact=vector(0,0,-3)
	local obstacle=object('Part','Cover',workspace)
	local blocked,coverAtStart=false,false
	local casts=0
	function workspace:Spherecast(origin,radius,direction,params)
		casts+=1
		local from=params.FilterDescendantsInstances[1]
		assert(origin==from.HumanoidRootPart.Position and radius>0 and direction.Magnitude+radius==5)
		local to=from==attacker.Character and opponent.Character or attacker.Character
		return {Instance=blocked and obstacle or to.HumanoidRootPart,Position=origin+contact}
	end
	function workspace:Raycast(origin,direction,params)
		if params and params.FilterDescendantsInstances and coverAtStart then return {Instance=obstacle} end
		return raycast(self,origin,direction,params)
	end
	local victim=opponent.Character.Humanoid
	local victimHealth=victim.Health
	dagger.Parent=attacker.Character;dagger.Activated:Fire()
	check('dagger cannot swing or damage a player in the lobby',casts==0 and victim.Health==victimHealth)
	dagger.Parent=attacker.Backpack;pistol.Parent=attacker.Character
	advance(1.1)
	assert(S.Phase=='Active' and S.RoundId==1)
	local character=attacker.Character
	local attackerHealth=character.Humanoid.Health
	victimHealth=victim.Health
	local root=character.HumanoidRootPart
	character.PrimaryPart=root;root.AssemblyLinearVelocity=vector()
	local validateShot=loadSource('integrations/ServerScriptService.Blaster.Scripts.Blaster.validateShot.luau')
	check('equipped Deagle with zero ammo still fails the original pistol validation',pistol:GetAttribute('_ammo')==0
		and not validateShot(attacker,now,pistol,root.CFrame))
	pistol:SetAttribute('_ammo',1)
	check('loaded equipped Deagle still passes pistol validation',validateShot(attacker,now,pistol,root.CFrame))
	pistol:SetAttribute('_ammo',0)
	dagger.Activated:Fire()
	check('dagger cannot attack while pistol is equipped',casts==0)
	pistol.Parent=attacker.Backpack;dagger.Parent=character
	check('dagger is rejected by the pistol fire endpoint',not validateShot(attacker,now,dagger,root.CFrame))
	local tagger,reportedDamage
	SSS.Blaster.Events.Tagged.Event:Connect(function(owner,_,damage) tagger,reportedDamage=owner,damage end)
	dagger.Activated:Fire(99999,character.Humanoid)
	local afterHit=victimHealth-10.5
	check('empty pistol does not prevent a server-selected dagger hit for 30 percent of Deagle damage',victim.Health==afterHit
		and tagger==attacker and reportedDamage==10.5 and pistol:GetAttribute('_ammo')==0 and character.Humanoid.Health==attackerHealth)
	check('dagger swing and confirmed hit produce visual feedback',dagger.toolanim.Value=='Slash' and opponent.Character.DaggerHit.Adornee==opponent.Character)
	dagger.Parent=attacker.Backpack;dagger.Parent=character;dagger.Activated:Fire()
	check('server cooldown survives immediate weapon switching',casts==1 and victim.Health==afterHit)
	otherDagger.Parent=opponent.Character;otherDagger.Activated:Fire()
	check('another player may swing immediately with an independent cooldown',casts==2 and character.Humanoid.Health==attackerHealth-10.5 and tagger==opponent)
	advance(0.66);blocked=true;dagger.Activated:Fire()
	check('cover stops the dagger and the visual hit feedback clears',victim.Health==afterHit and not opponent.Character.DaggerHit)
	blocked=false;coverAtStart=true;advance(0.66);dagger.Activated:Fire()
	check('line of sight rejects cover overlapping the start of the sweep',victim.Health==afterHit)
	coverAtStart=false;contact=vector(0,0,-6);advance(0.66);dagger.Activated:Fire()
	check('server rejects a contact outside dagger reach',victim.Health==afterHit)
	contact=vector(0,0,-3);advance(0.66)
	starterPack.Deagle:SetAttribute('damage',40);dagger.Activated:Fire()
	check('dagger damage follows edits to the Deagle template',victim.Health==afterHit-12 and reportedDamage==12)
	starterPack.Deagle:SetAttribute('damage',35)
	attacker.Character.Humanoid.Health=0
	check('death moves the equipped dagger into the protected loadout',dagger.Parent==S.States[attacker].Loadout)
	opponent.Character.Humanoid.Health=0
	advance(0.05)
	check('round completion respawns both players with their original daggers',S.Phase=='Results'
		and attacker.Backpack.Dagger==dagger and opponent.Backpack.Dagger==otherDagger)
	advance(2.5)
	check('the next scheduled round still provides a single dagger and depleted pistol',S.Phase=='Active' and S.RoundId==2
		and attacker.Backpack.Dagger==dagger
		and not attacker.Character.Dagger and attacker.Backpack.Deagle:GetAttribute('_ammo')==0)
	C.IntermissionSeconds,C.ResultsSeconds=intermission,results
	workspace.Raycast=raycast
	workspace.Spherecast=nil
end
