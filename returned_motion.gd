extends "res://returned_pale.gd"

# In-place motion. The eventual actor owns travel and decides whether contact hits.
signal contact(action:StringName)
signal finished(action:StringName)
const LENGTH := {&"Dormant":2.8,&"Idle":4.0,&"Alert":1.26,&"Walk":1.52,&"Pursuit":.84,&"Swipe":1.42,&"Lunge":1.67,&"Hit":.64,&"Stagger":1.48,&"Knockdown":1.17,&"Down":2.9,&"Get up":2.37,&"Death":1.79}
const LOOP := [&"Dormant",&"Idle",&"Walk",&"Pursuit",&"Down"]
const CONTACT := {&"Swipe":.54,&"Lunge":.57}
var action:=&"Idle"
var elapsed:=0.0
var hit_side:=1.0
var stopped:=false
var joints:Dictionary={}
var from_pose:Array[Quaternion]=[]
var from_root:=Vector3.ZERO
var blend_time:=.0
var root:=Vector3.ZERO

func _ready() -> void:
	super()
	for i in get_bone_count(): joints[String(get_bone_name(i))]=i
	_sample(0.0)

func play_motion(next:StringName,blend:=.14,side:=1.0) -> void:
	if not LENGTH.has(next): return
	from_pose.clear()
	for i in get_bone_count(): from_pose.append(get_bone_pose_rotation(i))
	from_root=get_bone_pose_position(0)
	blend_time=maxf(0,blend)
	hit_side=signf(side) if side!=0 else 1.0
	action=next
	elapsed=0.0
	stopped=false
	_sample(0.0)

func _process(delta:float) -> void:
	if stopped: return
	var length:float=LENGTH[action]
	var previous:=elapsed/length
	elapsed+=delta
	var progress:=elapsed/length
	var t:=fposmod(progress,1.0) if action in LOOP else minf(progress,1.0)
	_sample(t)
	if CONTACT.has(action) and previous<CONTACT[action] and progress>=CONTACT[action]:
		contact.emit(action)
	elif progress>=1.0 and action not in LOOP:
		stopped=true
		finished.emit(action)

func _rot(bone:String,x:float,y:=0.0,z:=0.0) -> void:
	set_bone_pose_rotation(joints[bone],Quaternion.from_euler(Vector3(x,y,z)))

func _sample(t:float) -> void:
	reset_bone_poses()
	root=base[0]
	var wave:=sin(t*TAU)
	var breath:=sin(t*TAU*2)
	_rot("Back",.055+.023*breath,.04*wave,.04)
	_rot("Head",.09-.047*breath,-.15+.12*wave,-.26)
	_rot("Shoulder_R",.065*wave,0,-.04)
	_rot("Shoulder_L",-.075-.034*wave,0,.035)
	match action:
		&"Dormant":
			_rot("Back",.26+.007*wave,-.06,.13)
			_rot("Head",.54,-.23,-.29)
			_rot("Shoulder_R",-.26)
			_rot("Shoulder_L",-.32)
		&"Idle":
			var tick:=pow(maxf(wave,0),28)*sin(t*TAU*17)
			_rot("Head",.09-.047*breath+.05*tick,-.15+.12*wave,-.26+.07*tick)
		&"Alert":
			var snap:=smoothstep(.13,.23,t)-.28*smoothstep(.24,.47,t)
			_rot("Head",.38-.7*snap,-.38+.67*snap,-.29+.27*snap)
			_rot("Back",.23-.18*smoothstep(.32,.77,t),.1*wave,.067)
			_rot("Shoulder_L",-.19-.17*snap,0,.1*snap)
		&"Walk",&"Pursuit": _gait(t,action==&"Pursuit")
		&"Swipe",&"Lunge": _attack(t,action==&"Lunge")
		&"Hit",&"Stagger":
			var hard:=action==&"Stagger"
			var shock:=smoothstep(0,.12,t)*(1-smoothstep(.15,.59,t))
			var slump:=smoothstep(.24,.51,t)*(1-smoothstep(.62,1,t))*(1.0 if hard else .29)
			_rot("Back",.06-.46*shock+.68*slump,.41*shock*hit_side,.28*hit_side*(shock-slump))
			_rot("Head",.13-.42*shock+.34*slump,-.54*hit_side*shock,-.24)
			_rot("Shoulder_R",.49*shock-.76*slump,0,-.49*shock)
			_rot("Shoulder_L",.42*shock-.97*slump,0,.38*shock)
			_leg_angles(-1,-.59*slump,.89*slump,0)
			_leg_angles(1,-.38*slump,.73*slump,0)
			_ground()
		&"Knockdown",&"Down",&"Get up",&"Death":
			var rise:=action==&"Get up"
			var fall:=1.0
			if rise: fall=1.0-smoothstep(.12,.98,t)
			elif action!=&"Down": fall=smoothstep(.04,.66,t)
			_fall(fall,t,rise)
	set_bone_pose_position(0,root)
	if elapsed<blend_time and not from_pose.is_empty():
		var amount:=smoothstep(0,blend_time,elapsed)
		set_bone_pose_position(0,from_root.lerp(root,amount))
		for i in get_bone_count(): set_bone_pose_rotation(i,from_pose[i].slerp(get_bone_pose_rotation(i),amount))

func _leg_angles(s:int,thigh:float,knee:float,toe:float) -> void:
	_rot("Thigh"+str(s),thigh)
	_rot("Shin"+str(s),knee)
	_rot("Foot"+str(s),toe-thigh-knee)

func _ground() -> void:
	var low:=INF
	for s in [-1,1]:
		var foot:=get_bone_global_pose(joints["Foot"+str(s)])
		for z in [-.052,.222]: low=minf(low,(foot*Vector3(0,-.07,z)).y)
	root.y+=.008-low

func _gait(t:float,fast:bool) -> void:
	# Linger over the left foot, then drag the right toes through late.
	var phase:=TAU*t-(.14 if fast else .31)*sin(TAU*t)
	var swing:=cos(phase)
	var sway:=sin(phase-.29)
	var amount:=.55 if fast else .315
	root.x+=sway*(.053 if fast else .037)
	var lean:=.39 if fast else .14
	_rot("Back",lean+.055*sin(2*phase),swing*.17,.057+.091*sway)
	_rot("Head",-.54*lean+.073*sin(phase*2-.6),-.1*swing,-.22-.09*sway)
	for s in [-1,1]:
		var p:=phase+(PI if s>0 else 0.0)
		var reach:=cos(p)*amount
		var lift:=pow(maxf(0,-sin(p)),1.6)
		var flex:float=lift*(1.07 if fast else (.19 if s<0 else .48))
		var offset:float=.215*s
		_leg_angles(s,-reach+offset-flex*.62-.091,.16+flex,.28*lift if fast else .08*lift)
		var suffix:="_R" if s<0 else "_L"
		_rot("Shoulder"+suffix,-lean+reach*.73-(.37 if fast and s==1 else 0.0),0,s*(.08+.08*lift))
		_rot("Elbow"+suffix,-.48-.25*lift if fast else -.09*lift)
		_rot("Hand"+suffix,.23*sin(p-.6))
	_ground()
	if fast: root.y=maxf(root.y,.925+.035*cos(2*phase))

func _attack(t:float,lunge:bool) -> void:
	var windup:=smoothstep(0,.31,t)*(1-smoothstep(.36,.55,t))
	var strike:=smoothstep(.34,.55,t)*(1-smoothstep(.62,.98,t))
	var pass_through:=smoothstep(.49,.69,t)*(1-smoothstep(.69,1,t))
	_rot("Back",.07+.29*windup+.52*strike,(-.62*windup+.6*strike) if not lunge else .05,.06-.14*strike)
	_rot("Head",.1+.23*windup-.38*strike,-.21*strike,-.23+.15*strike)
	_rot("Shoulder_R",.68*windup-2.06*strike+.54*pass_through,.43*strike,-1.16*windup-.24*strike)
	_rot("Shoulder_L",-.18-.98*windup+(.39 if not lunge else -1.91)*strike,0,.33*windup+.25*strike)
	_rot("Elbow_R",-.54*windup-.19*strike)
	_rot("Elbow_L",-.62*windup-.17*strike)
	_leg_angles(-1,-.51*windup+.38*strike,.86*windup+.18*strike,.34*strike)
	_leg_angles(1,-.37*windup-.84*strike,.78*windup+.69*strike,0)
	_ground()
	root.z+=.18*strike-.13*windup

func _fall(f:float,t:float,rise:bool) -> void:
	var bend:=sin(PI*f)
	var impact:=0.0
	if not rise and action!=&"Down": impact=.14*maxf(0,sin((t-.65)*TAU*3))*smoothstep(.65,.68,t)*(1-smoothstep(.7,.88,t))
	var dead:=action==&"Death"
	var breath:=.028*sin(TAU*t) if action==&"Down" else 0.0
	var tilt:=-1.614*f+impact
	_rot("Pelvis",tilt)
	_rot("Back",.06-.116*f+.37*bend+breath+(.42*bend if rise else 0.0),.15*bend,.11*f)
	_rot("Head",.11-.38*bend-.51*f,.94*f,-.23)
	for s in [-1,1]:
		var suffix:="_R" if s<0 else "_L"
		var spread:float=(.61 if s<0 else 1.22)*f+.42*bend
		_rot("Shoulder"+suffix,.14*f-.63*bend,0,s*spread)
		_rot("Elbow"+suffix,.26*f-(.94 if rise else .26)*bend)
		var knee:float=1.36*bend+(.06 if dead else (.51 if s==1 else .13))*f
		_leg_angles(s,-knee*.5+(.064+.097*s)*f,knee,.46*f)
	_ground()
	root.y=lerpf(root.y,.127,smoothstep(.82,1,f))
	root.z=-.18*bend
