-- Same local R6 construction/replicated C0 posing pattern as BossRig, without weapons.
local Rig={}
local shirts={Color3.fromRGB(104,130,145),Color3.fromRGB(150,131,102),Color3.fromRGB(110,135,116)}
local function part(model,name,size,color,cf,collide)
	local p=Instance.new("Part");p.Name=name;p.Size=size;p.Color=color;p.CFrame=cf
	p.CanCollide=collide==true;p.CanTouch=false;p.CanQuery=true
	p.CollisionGroup="SOOSchoolBots";p.Massless=name~="HumanoidRootPart"
	p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=model;return p
end
local function motor(parent,name,a,b,position,offset)
	local m=Instance.new("Motor6D");m.Name=name;m.Part0=a;m.Part1=b
	m.C0=CFrame.new(position);m.C1=CFrame.new(offset);m.Parent=parent;return m
end
function Rig.Create(position,index,maximum)
	local m=Instance.new("Model");m.Name="SchoolGuard"..index;m:SetAttribute("SOOSchoolBot",true)
	local cf=CFrame.new(position);local shirt=shirts[(index-1)%#shirts+1]
	local root=part(m,"HumanoidRootPart",Vector3.new(2,2,1),shirt,cf);root.Transparency=1;root.RootPriority=127
	local torso=part(m,"Torso",Vector3.new(2,2,1),shirt,cf,true)
	local skin=Color3.fromRGB(188,155,124);local pants=Color3.fromRGB(65,70,79)
	local head=part(m,"Head",Vector3.new(2,1,1),skin,cf*CFrame.new(0,1.5,0))
	local ra=part(m,"Right Arm",Vector3.new(1,2,1),shirt,cf*CFrame.new(1.5,0,0))
	local la=part(m,"Left Arm",Vector3.new(1,2,1),shirt,cf*CFrame.new(-1.5,0,0))
	local rl=part(m,"Right Leg",Vector3.new(1,2,1),pants,cf*CFrame.new(0.5,-2,0))
	local ll=part(m,"Left Leg",Vector3.new(1,2,1),pants,cf*CFrame.new(-0.5,-2,0))
	motor(root,"RootJoint",root,torso,Vector3.zero,Vector3.zero)
	local joints={Neck=motor(torso,"Neck",torso,head,Vector3.new(0,1,0),Vector3.new(0,-0.5,0))}
	joints.Right=motor(torso,"Right Shoulder",torso,ra,Vector3.new(1,0.5,0),Vector3.new(-0.5,0.5,0))
	joints.Left=motor(torso,"Left Shoulder",torso,la,Vector3.new(-1,0.5,0),Vector3.new(0.5,0.5,0))
	joints.HipR=motor(torso,"Right Hip",torso,rl,Vector3.new(0.5,-1,0),Vector3.new(0,1,0))
	joints.HipL=motor(torso,"Left Hip",torso,ll,Vector3.new(-0.5,-1,0),Vector3.new(0,1,0))
	local h=Instance.new("Humanoid");h.Name="Humanoid";h.RigType=Enum.HumanoidRigType.R6
	h.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None;h.BreakJointsOnDeath=false
	h.MaxHealth=maximum;h.Health=maximum;h.JumpPower=0;h.JumpHeight=0;h.Parent=m
	m.PrimaryPart=root;return m,h,root,torso,joints
end
function Rig.Pose(joints,time,moving,gesture)
	local stride=moving and math.sin(time*7)*0.35 or 0
	joints.HipR.C0=CFrame.new(0.5,-1,0)*CFrame.Angles(stride,0,0)
	joints.HipL.C0=CFrame.new(-0.5,-1,0)*CFrame.Angles(-stride,0,0)
	joints.Right.C0=CFrame.new(1,0.5,0)*CFrame.Angles(gesture and 1.1 or -stride,0,0)
	joints.Left.C0=CFrame.new(-1,0.5,0)*CFrame.Angles(stride,0,0)
	joints.Neck.C0=CFrame.new(0,1,0)*CFrame.Angles(0,gesture and math.sin(time*1.2)*0.25 or 0,0)
end
return Rig
