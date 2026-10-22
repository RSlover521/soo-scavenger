-- Actual free-flight module with isolated deterministic vector/input doubles.
-- Verifies movement math and callbacks; does not claim device/render testing.
do
	local V = {}
	local function vec(x, y, z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0}, V) end
	V.__index = function(v, key)
		if key == 'Magnitude' then return math.sqrt(v.X*v.X+v.Y*v.Y+v.Z*v.Z) end
		if key == 'Unit' then return v / v.Magnitude end
		return V[key]
	end
	V.__add = function(a,b) return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
	V.__sub = function(a,b) return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
	V.__mul = function(a,b) return vec(a.X*b,a.Y*b,a.Z*b) end
	V.__div = function(a,b) return vec(a.X/b,a.Y/b,a.Z/b) end
	function V:Lerp(other, amount) return self+(other-self)*amount end
	local Frame = {}
	Frame.__index = Frame
	local function frame(x,y,z,pitch,yaw)
		local position = type(x)=='table' and x or vec(x,y,z)
		pitch,yaw = pitch or 0,yaw or 0
		return setmetatable({Position=position,Pitch=pitch,Yaw=yaw,
			LookVector=vec(-math.sin(yaw)*math.cos(pitch),math.sin(pitch),-math.cos(yaw)*math.cos(pitch)),
			RightVector=vec(math.cos(yaw),0,-math.sin(yaw))},Frame)
	end
	Frame.__mul = function(a,b) return frame(a.Position+b.Position,nil,nil,a.Pitch+b.Pitch,a.Yaw+b.Yaw) end
	local enum = {KeyCode={},UserInputType={},MouseBehavior={Default='Default',LockCenter='LockCenter',LockCurrentPosition='LockCurrentPosition'},Font={GothamBold='GothamBold'},
		ContextActionPriority={High={Value=3000}},ContextActionResult={Pass='Pass',Sink='Sink'},UserInputState={Begin='Begin',Change='Change',End='End',Cancel='Cancel'}}
	for _,name in ipairs({'W','A','S','D','Space','LeftControl','RightControl','LeftShift','RightShift','ButtonA','ButtonB','ButtonL3','Equals','Minus','KeypadPlus','KeypadMinus','Thumbstick1','Thumbstick2','Unknown'}) do enum.KeyCode[name]=name end
	for _,name in ipairs({'Keyboard','Gamepad1','MouseMovement','MouseButton2','Touch'}) do enum.UserInputType[name]=name end
	local input = {MouseBehavior='LockCenter',MouseIconEnabled=false,TouchEnabled=false}
	local actions = {}
	local cas={}
	function cas:BindActionAtPriority(name,callback,touch,priority,...) actions[name]={Callback=callback,Priority=priority,Keys={...}} end
	function cas:UnbindAction(name) actions[name]=nil end
	local inputSignals = {'InputBegan','InputEnded','InputChanged','WindowFocusReleased','TextBoxFocused','GamepadDisconnected'}
	for _,name in ipairs(inputSignals) do input[name]=signal() end
	function input:GetFocusedTextBox() return self.Focused end
	local function make(class)
		local o=object(class)
		o.InputBegan=signal();o.InputEnded=signal();o.Activated=signal();o.AbsoluteSize={X=640,Y=480}
		function o:GetPropertyChangedSignal(name) self.signals[name]=self.signals[name] or signal();return self.signals[name] end
		return o
	end
	local gui=make('ScreenGui')
	local Flight=loadSource('SpectatorFlight.luau',{
		game={GetService=function(_,name)if name=='ContextActionService' then return cas end;assert(name=='UserInputService','flight requested unexpected service '..name);return input end},
		Enum=enum,Vector3={new=vec},Vector2={new=vec},CFrame={new=frame,fromOrientation=function(p,y)return frame(0,0,0,p,y)end},
		typeof=function(value)return getmetatable(value)==Frame and 'CFrame' or type(value)end,
		Instance={new=make},UDim2={new=function(xs,xo,ys,yo)return {X={Scale=xs,Offset=xo},Y={Scale=ys,Offset=yo}}end,fromScale=function(x,y)return {X={Scale=x,Offset=0},Y={Scale=y,Offset=0}}end,fromOffset=function(x,y)return {X={Scale=0,Offset=x},Y={Scale=0,Offset=y}}end},
		UDim={new=function(s,o)return {Scale=s,Offset=o}end},
		Color3={fromRGB=function(r,g,b)return {R=r,G=g,B=b}end},
	})
	local flight=Flight.new(gui)
	local function key(name,kind) return {KeyCode=name,UserInputType=kind or 'Keyboard'} end
	local function tick(n) local value;for _=1,n or 60 do value=flight:Step(1/60) end;return value end
	local function begin(name,processed)
		if name=='ButtonA' or name=='ButtonB' or name=='ButtonL3' then actions.SOOSpectatorFlight.Callback('SOOSpectatorFlight','Begin',key(name,'Gamepad1'))
		else input.InputBegan:Fire(key(name),processed or false) end
	end
	local function finish(name)
		if name=='ButtonA' or name=='ButtonB' or name=='ButtonL3' then actions.SOOSpectatorFlight.Callback('SOOSpectatorFlight','End',key(name,'Gamepad1'))
		else input.InputEnded:Fire(key(name)) end
	end
	local function stick(name,position)
		local event={KeyCode=name,UserInputType='Gamepad1',Position=position}
		actions.SOOSpectatorFlight.Callback('SOOSpectatorFlight','Change',event)
		input.InputChanged:Fire(event,true)
	end
	for _,case in ipairs({{'W','Z',-1},{'S','Z',1},{'A','X',-1},{'D','X',1},{'Space','Y',1},{'LeftControl','Y',-1}}) do
		flight:Start(frame());begin(case[1]);local value=tick()
		check('free flight moves '..case[1]..' on the expected detached world axis',value.Position[case[2]]*case[3]>30)
		flight:Stop()
	end
	flight:Start(frame());begin('W',true);tick()
	check('free flight ignores processed gameplay keys',flight.frame.Position.Magnitude==0)
	input.Focused=true;begin('W');tick();input.Focused=nil
	check('free flight does not move while chat is focused',flight.frame.Position.Magnitude==0)
	begin('W');tick();local moving=flight.velocity.Magnitude;finish('W');tick()
	check('free flight smooth velocity decays after key release',moving>39 and flight.velocity.Magnitude<0.001)
	flight:Stop();flight:Start(frame());begin('W');local normal=tick().Position.Magnitude
	flight:Stop();flight:Start(frame());begin('W');begin('LeftShift');local fast=tick().Position.Magnitude
	check('free flight Shift boosts bounded movement speed',fast>normal*2.9 and fast<normal*3.1)
	for _=1,100 do begin('Equals') end
	check('free flight increase speed stops at 160',flight:GetSpeed()==160)
	for _=1,100 do begin('Minus') end
	check('free flight decrease speed stops at eight',flight:GetSpeed()==8)
	flight:Stop();flight:Start(frame())
	local mouse={KeyCode='Unknown',UserInputType='MouseButton2'}
	input.InputBegan:Fire(mouse,false)
	check('free flight RMB captures cursor for look',input.MouseBehavior=='LockCurrentPosition' and not input.MouseIconEnabled)
	input.InputChanged:Fire({KeyCode='Unknown',UserInputType='MouseMovement',Delta=vec(120,-80)},false);tick()
	check('free flight mouse look changes yaw and pitch',flight.frame.LookVector.X>0.2 and flight.frame.LookVector.Y>0.1)
	input.InputEnded:Fire(mouse)
	check('free flight releases cursor so HUD buttons remain usable',input.MouseBehavior=='Default' and input.MouseIconEnabled)
	begin('W');tick();input.WindowFocusReleased:Fire();local stopped=flight.frame.Position;tick()
	check('free flight focus loss clears held movement and velocity',flight.frame.Position==stopped or (flight.frame.Position-stopped).Magnitude==0)
	stick('Thumbstick1',vec(0.05,0.05));tick()
	check('free flight gamepad deadzone prevents drift',(flight.frame.Position-stopped).Magnitude==0)
	stick('Thumbstick1',vec(1,0));tick()
	local gamepadMoved=(flight.frame.Position-stopped).Magnitude>4
	stick('Thumbstick2',vec(0.5,0.5));local beforePitch=flight.pitch;tick()
	check('free flight CAS gamepad movement and look survive processed UIS events',gamepadMoved and flight.pitch>beforePitch)
	input.GamepadDisconnected:Fire();flight:Stop();flight:Start(frame());begin('ButtonA');tick();finish('ButtonA')
	local up=flight.frame.Position.Y;begin('ButtonB');tick(120)
	check('free flight controller buttons ascend and descend',up>4 and flight.frame.Position.Y<0)
	flight:Stop();flight:Start(frame());local gamepadAction=actions.SOOSpectatorFlight
	local stick={KeyCode='Thumbstick1',UserInputType='Gamepad1',Position=vec(0,1)}
	local response=gamepadAction.Callback('SOOSpectatorFlight','Change',stick);input.InputChanged:Fire(stick,true);tick()
	check('free flight claims controller axes before default GUI navigation',gamepadAction.Priority==3000 and response=='Sink' and flight.frame.Position.Z < -4)
	gamepadAction.Callback('SOOSpectatorFlight','Cancel',stick);tick()
	check('free flight cancelled controller action stops held movement',flight.velocity.Magnitude<0.001)
	local before=flight.frame
	check('free flight rejects nonfinite and negative render deltas',flight:Step(0/0)==before and flight:Step(math.huge)==before and flight:Step(-1)==before)
	flight:Stop();flight:Start(frame());begin('W');flight:Step(1000)
	check('free flight clamps long render pauses to a safe step',flight.frame.Position.Magnitude<1)
	flight:Stop();input.TouchEnabled=true;flight:Start(frame());local pad=gui.FreeRoamTouchControls
	check('free flight creates explicit mobile movement speed and vertical controls',pad.Forward and pad.Backward and pad.Left and pad.Right and pad.Ascend and pad.Descend and pad.Boost and pad.SpeedUp and pad.SpeedDown)
	local touch={KeyCode='Unknown',UserInputType='Touch',Position=vec(80,80)}
	pad.Forward.InputBegan:Fire(touch);tick();local touchMoved=flight.frame.Position.Z<0;input.InputEnded:Fire(touch);tick()
	check('free flight mobile held button moves and global release clears it',touchMoved and flight.velocity.Magnitude<0.001)
	local oldSpeed=flight:GetSpeed();pad.SpeedUp.Activated:Fire();pad.SpeedDown.Activated:Fire()
	check('free flight mobile speed controls update the same bounded speed',flight:GetSpeed()==oldSpeed)
	input.InputBegan:Fire(touch,false);local oldYaw=flight.targetYaw;touch.Position=vec(130,80);input.InputChanged:Fire(touch,false)
	check('free flight world touch drag changes look',flight.targetYaw<oldYaw)
	pad.AbsoluteSize={X=568,Y=284};pad:GetPropertyChangedSignal('AbsoluteSize'):Fire()
	check('free flight mobile pads remain visible above compact landscape HUD',284+pad.Ascend.Position.Y.Offset>=0 and pad.SpeedDown.Position.Y.Offset+44<=-148)
	local oldPad=pad;flight:Stop()
	local clean=true;for _,name in ipairs(inputSignals) do clean=clean and input[name]:Count()==0 end
	check('free flight exit disconnects every input handler and destroys touch UI',clean and not actions.SOOSpectatorFlight and oldPad.Destroyed and not gui.FreeRoamTouchControls and input.MouseBehavior=='LockCenter' and not input.MouseIconEnabled)
	flight:Start(frame(10,20,30));check('free flight reentry seeds camera position without stale input',(tick().Position-vec(10,20,30)).Magnitude==0)
	flight:Destroy();check('free flight destroy is safe after repeated stop',not flight.active and not flight.gui)
end
