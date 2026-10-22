-- Actual server-only body adapter: reversible presentation, late descendants and cleanup.
do
	local body=loadSource('SpectatorBody.luau')
	local owner=object('Player','BodyFixture')
	local character=object('Model','SpectatorFixture',workspace);owner.Character=character
	character.DescendantAdded=signal()
	local root=object('Part','HumanoidRootPart',character)
	root.Transparency=0.4;root.CanCollide=true;root.CanTouch=true;root.CanQuery=true;root.CastShadow=true;root.Anchored=false
	local head=object('Part','Head',character)
	head.Transparency=0;head.CanCollide=false;head.CanTouch=true;head.CanQuery=true;head.CastShadow=true
	local hum=object('Humanoid','Humanoid',character)
	hum.AutoRotate=true;hum.WalkSpeed=16;hum.JumpPower=50;hum.JumpHeight=7.2;hum.NameDisplayDistance=100;hum.HealthDisplayDistance=50
	local decal=object('Decal','Face',head);decal.Transparency=0.2
	local effect=object('ParticleEmitter','Effect',head);effect.Enabled=true
	local sound=object('Sound','Breathing',head);sound.Volume=0.3
	local tool=object('Tool','SpectatorFixtureWeapon',character);tool.Enabled=true
	local stash=object('Folder','SpectatorFixtureLoadout',SS)
	body.Set(owner,true)
	check('spectator server hides every character part and disables collision touch and query',root.Transparency==1 and head.Transparency==1 and not root.CanCollide and not root.CanTouch and not root.CanQuery and not root.CastShadow and root.Anchored)
	check('spectator server suppresses physical movement nameplates tools audio and effects',hum.WalkSpeed==0 and hum.JumpPower==0 and hum.JumpHeight==0 and not hum.AutoRotate and hum.NameDisplayDistance==0 and hum.HealthDisplayDistance==0 and not tool.Enabled and not effect.Enabled and sound.Volume==0 and decal.Transparency==1)
	body.Set(owner,true)
	check('repeated authoritative spectator refresh does not duplicate body listeners',character.DescendantAdded:Count()==1)
	local accessory=object('Part','LateAccessory',character)
	accessory.Transparency=0.6;accessory.CanCollide=true;accessory.CanTouch=false;accessory.CanQuery=true;accessory.CastShadow=true
	character.DescendantAdded:Fire(accessory)
	check('late spectator accessories are invisible and noninteractive',accessory.Transparency==1 and not accessory.CanCollide and not accessory.CanTouch and not accessory.CanQuery)
	tool.Parent=stash -- Existing death/loadout protection moves tools out of the character.
	body.Set(owner,false)
	check('spectator exit restores original part visibility and individual collision settings',root.Transparency==0.4 and head.Transparency==0 and root.CanCollide and not head.CanCollide and root.CanTouch and root.CanQuery and root.CastShadow and not root.Anchored and accessory.Transparency==0.6 and accessory.CanCollide and not accessory.CanTouch)
	check('spectator exit restores movement nameplates tools effects and sound',hum.WalkSpeed==16 and hum.JumpPower==50 and hum.JumpHeight==7.2 and hum.AutoRotate and hum.NameDisplayDistance==100 and hum.HealthDisplayDistance==50 and tool.Enabled and effect.Enabled and sound.Volume==0.3 and decal.Transparency==0.2)
	check('spectator body exit disconnects descendant listener',character.DescendantAdded:Count()==0)
	body.Set(owner,true)
	local replacement=object('Model','ReplacementFixture',workspace);replacement.DescendantAdded=signal()
	owner.Character=replacement;body.Set(owner,true)
	check('character replacement restores and disconnects the previous spectator body',root.Transparency==0.4 and character.DescendantAdded:Count()==0 and replacement.DescendantAdded:Count()==1)
	body.Clear(owner);body.Clear(owner)
	check('spectator departure cleanup is idempotent and releases replacement listeners',replacement.DescendantAdded:Count()==0)
	character:Destroy();replacement:Destroy();stash:Destroy();owner:Destroy()
end
