-- Local R6 placeholder. No catalog models, scripts, animation IDs or sound IDs.
local Rig={}
local olive=Color3.fromRGB(72,84,63)
local function part(model,name,size,color,cf,collide)
	local p=Instance.new("Part");p.Name=name;p.Size=size;p.Color=color;p.CFrame=cf
	p.CanCollide=collide or false;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
	p.Parent=model;return p
end
local function motor(parent,name,a,b,c0,c1)
	local m=Instance.new("Motor6D");m.Name=name;m.Part0=a;m.Part1=b;m.C0=c0;m.C1=c1;m.Parent=parent;return m
end
function Rig.Create(position,yaw,maximum)
	local m=Instance.new("Model");m.Name="WastelandCommander"
	local cf=CFrame.new(position+Vector3.new(0,3,0))*CFrame.Angles(0,math.rad(yaw),0)
	local root=part(m,"HumanoidRootPart",Vector3.new(2,2,1),olive,cf,false);root.Transparency=1;root.RootPriority=127
	local torso=part(m,"Torso",Vector3.new(2,2,1),olive,cf,true)
	local head=part(m,"Head",Vector3.new(2,1,1),Color3.fromRGB(173,144,111),cf*CFrame.new(0,1.5,0))
	local ra=part(m,"Right Arm",Vector3.new(1,2,1),olive,cf*CFrame.new(1.5,0,0))
	local la=part(m,"Left Arm",Vector3.new(1,2,1),olive,cf*CFrame.new(-1.5,0,0))
	local rl=part(m,"Right Leg",Vector3.new(1,2,1),Color3.fromRGB(43,51,44),cf*CFrame.new(0.5,-2,0))
	local ll=part(m,"Left Leg",Vector3.new(1,2,1),rl.Color,cf*CFrame.new(-0.5,-2,0))
	motor(root,"RootJoint",root,torso,CFrame.new(),CFrame.new())
	motor(torso,"Neck",torso,head,CFrame.new(0,1,0),CFrame.new(0,-0.5,0))
	local right=motor(torso,"Right Shoulder",torso,ra,CFrame.new(1,0.5,0),CFrame.new(-0.5,0.5,0))
	local left=motor(torso,"Left Shoulder",torso,la,CFrame.new(-1,0.5,0),CFrame.new(0.5,0.5,0))
	local hipR=motor(torso,"Right Hip",torso,rl,CFrame.new(0.5,-1,0),CFrame.new(0,1,0))
	local hipL=motor(torso,"Left Hip",torso,ll,CFrame.new(-0.5,-1,0),CFrame.new(0,1,0))
	local function accessory(name,size,color,offset,base)
		base=base or torso
		local p=part(m,name,size,color,base.CFrame*offset);p.Massless=true
		local w=Instance.new("WeldConstraint");w.Part0=base;w.Part1=p;w.Parent=p;return p
	end
	accessory("CommanderHelmet",Vector3.new(2.15,0.6,1.15),olive,CFrame.new(0,0.45,0),head)
	accessory("CommanderVest",Vector3.new(2.1,1.6,0.25),Color3.fromRGB(36,44,37),CFrame.new(0,0,-0.62))
	accessory("Rank",Vector3.new(0.7,0.18,0.1),Color3.fromRGB(255,196,94),CFrame.new(0,0.45,-0.8))
	local rifle=accessory("CommanderRifle",Vector3.new(0.4,0.55,3.3),Color3.fromRGB(39,43,42),CFrame.new(0,-0.9,0)*CFrame.Angles(-math.pi/2,0,0),ra)
	accessory("RifleMagazine",Vector3.new(0.45,0.9,0.7),Color3.fromRGB(58,63,57),CFrame.new(0,-0.6,0.3),rifle)
	accessory("RifleStock",Vector3.new(0.55,0.65,0.95),olive,CFrame.new(0,0,1.6),rifle)
	accessory("RifleBarrel",Vector3.new(0.22,0.22,1),Color3.fromRGB(27,31,30),CFrame.new(0,0,-1.9),rifle)
	accessory("RifleSight",Vector3.new(0.18,0.2,0.25),Color3.fromRGB(27,31,30),CFrame.new(0,0.37,-0.7),rifle)
	local muzzle=Instance.new("Attachment");muzzle.Name="Muzzle";muzzle.Position=Vector3.new(0,0,-2.45);muzzle.Parent=rifle
	local h=Instance.new("Humanoid");h.RigType=Enum.HumanoidRigType.R6;h.MaxHealth=maximum;h.Health=maximum
	h.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None;h.BreakJointsOnDeath=false;h.Parent=m
	m.PrimaryPart=root
	for _,p in ipairs(m:GetChildren()) do if p:IsA("BasePart") and p~=root then p.Massless=true end end
	return m,h,root,muzzle,{Right=right,Left=left,HipR=hipR,HipL=hipL}
end
function Rig.Pose(joints,time,moving,aiming,reloading)
	local stride=moving and math.sin(time*9)*0.48 or 0
	-- C0 replicates from the server, unlike Motor6D.Transform. Six updates/sec.
	joints.HipR.C0=CFrame.new(0.5,-1,0)*CFrame.Angles(stride,0,0)
	joints.HipL.C0=CFrame.new(-0.5,-1,0)*CFrame.Angles(-stride,0,0)
	joints.Right.C0=CFrame.new(1,0.5,0)*CFrame.Angles(aiming and math.pi/2 or reloading and 0.8 or -stride,0,0)
	joints.Left.C0=CFrame.new(-1,0.5,0)*CFrame.Angles(aiming and 1.2 or reloading and 1.6 or stride,0,0)
end
return Rig
