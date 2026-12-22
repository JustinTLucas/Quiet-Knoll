extends Node3D

signal impact_noise(point:Vector3,radius:float)

# Label, damage, reach to target centre, contact time, recovery, stagger, grip count, audio.
const DATA := {
	&"fists":["Fists",8,1.04,.15,.26,8,1,"thud"],
	&"plank":["Wooden plank",17,1.73,.29,.41,20,2,"wood"],
	&"pipe":["Steel pipe",24,1.64,.25,.39,26,2,"clang"],
	&"iron":["Tire iron",18,1.36,.19,.3,17,1,"clang"],
	&"axe":["Fire axe",40,1.81,.42,.59,45,2,"chop"]
}
const HOLD := .42
const Parts = preload("res://medicine.gd")
var actor:CharacterBody3D
var owned:Array[StringName]=[&"fists"]
var equipped:=&"fists"
var held:Node3D
var target:Node3D
var state:="ready"
var elapsed:=0.0
var contact:=0.0
var duration:=1.0
var heavy:=false
var stomp:=false
var landed:=false
var guard:=0.0
const PERFECT_WINDOW:=.20
const GUARD_DAMAGE:=.40
var block_id:=-1
var perfect_left:=0.0
var rearm:=0.0
var block_pose:=0.0
var block_flash:=0.0
var sound:=AudioStreamPlayer.new()
var pickups:Dictionary={}

static func model(id:StringName) -> Node3D:
	var root:=Node3D.new()
	var metal:="929389"
	var dark:="343537"
	var wood:="976642"
	match id:
		&"plank":
			# Narrow wrapped butt, with the full board starting above both hands.
			Parts.part(root,Vector3.UP*.435,Vector3(.106,.62,.052),wood)
			Parts.part(root,Vector3.UP*(-.03),Vector3(.041,.31,.035),wood)
			Parts.part(root,Vector3.UP*.123,Vector3(.079,.042,.05),wood)
			for i in 4: Parts.part(root,Vector3(-.032+i*.019,.36,.027),Vector3(.006,.53-i*.054,.003),"68432c")
			for h in [.58,.68]: Parts.part(root,Vector3(.018,h,0),Vector3(.02,.018,.063),dark)
		&"pipe":
			Parts.part(root,Vector3.UP*.25,Vector3(.052,.86,0),metal,true)
			for h in [-.165,.54,.65]: Parts.part(root,Vector3.UP*h,Vector3(.076,.061,0),"733e2a",true)
			Parts.part(root,Vector3.UP*.686,Vector3(.034,.008,0),dark,true)
		&"iron":
			Parts.part(root,Vector3.UP*.145,Vector3(.036,.56,0),metal,true)
			Parts.part(root,Vector3(.064,.41,0),Vector3(.169,.042,.042),metal)
			Parts.part(root,Vector3(.146,.41,0),Vector3(.071,.066,.066),dark)
		&"axe":
			Parts.part(root,Vector3.UP*.3,Vector3(.049,.99,.05),wood)
			Parts.part(root,Vector3(.031,.711,0),Vector3(.236,.119,.079),"992c1e")
			Parts.part(root,Vector3(.143,.711,0),Vector3(.078,.173,.058),"b73722")
			Parts.part(root,Vector3(.19,.711,0),Vector3(.037,.196,.029),metal)
	if id==&"plank":
		for i in 7: Parts.part(root,Vector3.UP*(-.146+i*.039),Vector3(.045,.034,.039),dark)
	elif id!=&"fists":
		for i in 3: Parts.part(root,Vector3.UP*(-.07+i*.048),Vector3(.061,.037,.061),dark)
	return root

func _ready() -> void:
	actor=get_parent()
	add_child(sound)
	sound.max_polyphony=3

func outdoor_pickups() -> void:
	place(get_parent().get_parent(),&"plank",Vector3(4.96,.98,-13.22))
	place(get_parent().get_parent(),&"iron",Vector3(-6.73,1.015,-1.39))

func place(parent:Node3D,id:StringName,p:Vector3) -> void:
	if id in owned: return
	var prop:=model(id)
	parent.add_child(prop)
	prop.position=p
	if id==&"iron": prop.rotation.z=-PI/2
	else: prop.rotation.x=-.12
	pickups[id]=prop

func nearest() -> StringName:
	for id in pickups:
		var prop:Node3D=pickups[id] if is_instance_valid(pickups[id]) else null
		if prop and prop.is_inside_tree() and prop.global_position.distance_to(actor.global_position+Vector3.UP)<1.63: return id
	return &""

func collect(id:StringName) -> void:
	if id==&"" or nearest()!=id: return
	owned.append(id)
	pickups[id].queue_free()
	pickups.erase(id)
	equip(id)

func equip(id:StringName) -> void:
	if id not in owned or state!="ready": return
	end_block()
	equipped=id
	if held: held.queue_free()
	held=null
	if id!=&"fists":
		held=model(id)
		actor.pose.rig.add_child(held)

func busy() -> bool:
	return state!="ready" or block_id!=-1

func can_finish() -> bool:
	return actor.view.locked() and actor.view.target.get_meta("down",false) and actor.global_position.distance_to(actor.view.target.global_position)<1.24

func press() -> void:
	if busy() or not actor.view.locked() or actor.vitals.hp==0: return
	if actor.view.target.get_meta("down",false) and not can_finish(): return
	target=actor.view.target
	state="windup"
	elapsed=0
	heavy=false
	stomp=can_finish()
	landed=false

func release() -> void:
	if state!="windup": return
	heavy=elapsed>=HOLD and not stomp
	var data:Array=DATA[equipped]
	contact=.36 if stomp else float(data[3])*(1.18 if heavy else 1.0)
	duration=contact+(.49 if stomp else float(data[4])*(1.55 if heavy else 1.0))
	elapsed=0
	state="swing"
	_play("swish",-19 if not heavy else -14)

func cancel() -> void:
	state="ready"
	elapsed=0
	end_block()
	target=null

func begin_block(id:int) -> void:
	if busy() or equipped==&"fists" or not actor.view.locked() or actor.vitals.hp<=0: return
	block_id=id
	perfect_left=PERFECT_WINDOW if rearm<=0 else 0.0
	rearm=.42

func end_block() -> void:
	block_id=-1
	perfect_left=0.0

func guard_damage(amount:int,source:Vector3) -> int:
	if block_id==-1 or equipped==&"fists" or not actor.view.locked(): return amount
	var diff:=source-actor.global_position
	diff.y=0
	if actor.model.global_basis.z.normalized().dot(diff.normalized())<.5: return amount
	var perfect:=perfect_left>0
	perfect_left=0
	block_flash=.25 if perfect else 0.0
	_play("wood" if equipped==&"plank" else "clang",-5 if perfect else -13)
	return 0 if perfect else maxi(1,roundi(amount*GUARD_DAMAGE))

func _play(id:String,level:float) -> void:
	var bank:Node=actor.get_parent().get_node("Soundscape")
	if not bank.sounds.has(id): return
	sound.stream=bank.sounds[id]
	sound.volume_db=level
	sound.pitch_scale=(.83 if heavy else 1.0)*randf_range(.94,1.06)
	sound.play()

func _contact() -> void:
	if not actor.view.targetable(target): return
	var data:Array=DATA[equipped]
	var diff:=target.global_position-actor.global_position
	if diff.length()>(1.24 if stomp else float(data[2])): return
	if actor.model.global_basis.z.normalized().dot(diff.normalized())<.61 or not actor.view._visible_enemy(target): return
	if bool(target.get_meta("down",false))!=stomp: return
	var damage:=roundi(float(data[1])*(1.85 if heavy else 1.0))
	var force:=float(data[5])*(1.9 if heavy else 1.0)
	if target.has_method("receive_melee") and target.receive_melee(damage,force,stomp,actor.global_position):
		landed=true
		impact_noise.emit(actor.global_position,18.0 if heavy else 13.0)
		actor.view.release_invalid_target()
		_play("thud" if stomp else data[7],-8 if heavy or stomp else -12)

func _physics_process(delta:float) -> void:
	if actor.vitals.hp==0:
		cancel()
		if held and held.visible: held.hide()
		return
	if block_id!=-1 and not actor.view.locked(): end_block()
	perfect_left=maxf(0,perfect_left-delta)
	rearm=maxf(0,rearm-delta)
	block_flash=maxf(0,block_flash-delta)
	block_pose=move_toward(block_pose,float(block_id!=-1),delta*10)
	guard=move_toward(guard,float(actor.view.locked() or busy()),delta*6.0)
	var before:=elapsed
	elapsed+=delta
	if state=="windup" and (not actor.view.locked() or actor.view.target!=target): cancel()
	if state=="windup" and stomp: release()
	if state=="swing":
		if before<contact and elapsed>=contact: _contact()
		if elapsed>=duration: cancel()

# Solve the elbow in model space, then rotate each joint from the current animated pose.
func _reach(pose:SkeletonModifier3D,suffix:String,goal:Vector3,weight:float) -> void:
	var rig:Skeleton3D=pose.rig
	var upper:int=pose.bones["UpperArm"+suffix]
	var lower:int=pose.bones["Forearm"+suffix]
	var hand:int=pose.bones["Hand"+suffix]
	var origin:=rig.get_bone_global_pose(upper).origin
	var axis:=(goal-origin).normalized()
	var a:=rig.get_bone_pose_position(lower).length()
	var b:=rig.get_bone_pose_position(hand).length()
	var d:=clampf(origin.distance_to(goal),.09,a+b-.002)
	var mid:=(a*a-b*b+d*d)/(2*d)
	var pole:=Vector3(-.68 if suffix=="_R" else .68,-1,-.38)
	var elbow:=origin+axis*mid+pole.slide(axis).normalized()*sqrt(maxf(0,a*a-mid*mid))
	for joint in [upper,lower]:
		var parent:=rig.get_bone_global_pose(rig.get_bone_parent(joint)).basis.orthonormalized()
		var local:=rig.get_bone_pose_position(lower if joint==upper else hand).normalized()
		var aim:=parent.inverse()*((elbow-origin) if joint==upper else (goal-elbow)).normalized()
		rig.set_bone_pose_rotation(joint,rig.get_bone_pose_rotation(joint).slerp(Quaternion(local,aim),weight))

# A hand joint is at the wrist. Seat the palm on the wood, keeping the thumb
# along the handle and the fingers in line with the approaching forearm.
const PALM := Vector3(0,-.093,.024)
const SOCKETS := {"_R":-.084,"_L":.039}

func _plank_grip(pose:SkeletonModifier3D,center:Vector3,shaft:Vector3) -> void:
	var rig:Skeleton3D=pose.rig
	var wrists:=[Vector3.ZERO,Vector3.ZERO]
	var frames:=[Basis.IDENTITY,Basis.IDENTITY]
	var shoulders:=[Vector3.ZERO,Vector3.ZERO]
	var sides:=SOCKETS.keys()
	for i in 2:
		var side:String=sides[i]
		var shoulder:=rig.get_bone_global_pose(pose.bones["UpperArm"+side]).origin
		shoulders[i]=shoulder
		var socket:Vector3=shaft*SOCKETS[side]
		var pole:=Vector3(-.16 if i==0 else .16,-.19,-.04)
		var inward:Vector3=(center+socket-shoulder-pole).slide(shaft)
		if inward.length_squared()<.0001: inward=Vector3.FORWARD.slide(shaft)
		var y:Vector3=-inward.normalized()
		frames[i]=Basis(y.cross(shaft).normalized(),y,shaft)
		wrists[i]=socket-frames[i]*PALM
	# Move the entire board back within reach rather than letting one hand slip.
	for pass_index in 3:
		for i in 2:
			var pivot:Vector3=shoulders[i]-wrists[i]
			center=pivot+(center-pivot).limit_length(.526)
	held.position=center
	held.basis=Basis(Quaternion(Vector3.UP,shaft))
	for i in 2:
		var side:String=sides[i]
		_reach(pose,side,center+wrists[i],1.0)
		var forearm:=rig.get_bone_global_pose(pose.bones["Forearm"+side]).basis.orthonormalized()
		rig.set_bone_pose_rotation(pose.bones["Hand"+side],(forearm.inverse()*frames[i]).get_rotation_quaternion())

func animate(pose:SkeletonModifier3D) -> bool:
	if actor.vitals.hp==0: return false
	var armed:=equipped!=&"fists"
	var weight:=1.0 if armed or state!="ready" else guard
	if weight<=0: return false
	var prep:=0.0
	var strike:=0.0
	var finish:=0.0
	if state=="windup": prep=smoothstep(0,HOLD,elapsed)
	if state=="swing":
		var t:=elapsed/contact
		var fade:=1.0-smoothstep(contact,duration,elapsed)
		prep=(1.0 if heavy else .53*smoothstep(0,.35,t))*(1-smoothstep(.38,.93,t))
		strike=smoothstep(.34,1.0,t)*fade
		finish=smoothstep(.88,1.34,t)*fade
	if equipped==&"fists": finish*=.34
	pose._add("Spine",Vector3(.12,-.1,0)*block_pose)
	if stomp and state!="ready":
		var lift:float=prep+.9*strike
		if state=="swing": lift=sin(PI*clampf(elapsed/contact,0,1))
		pose._arm("Thigh_R",Vector3(-1.44*lift-.39*strike,0,0),1.0)
		pose._arm("Shin_R",Vector3(.93*lift,0,0),1.0)
		pose._add("Chest",Vector3(.37*strike,0,0))
		strike=0
		prep=0
		finish=0
	var two:bool=DATA[equipped][6]==2
	var swing:=1.0 if heavy or equipped==&"axe" else .76
	pose._add("Chest",Vector3(.14*strike-.14*prep,(-.36*prep+.43*strike)*swing,0))
	var rest:=Vector3(-.15,1.065,.27) if two else Vector3(-.27,.98,.21)
	var grip:=rest.lerp(Vector3(-.14 if two else -.22,1.25, .34),guard)
	grip+=Vector3(-.12,.34,-.18)*prep+Vector3(.135,.04,.17)*strike+Vector3(.12,-.26,-.13)*finish
	var carry:=Vector3(.93,-.25,.31) if two else Vector3(.04,-.84,.53)
	var direction:=Vector3(.19 if two else -.13,.86,.48).lerp(carry,1-guard)
	direction+=Vector3(-.5,.04,-1.15)*prep*swing+Vector3(-.18,-.84,.64)*strike+Vector3(.62,-.68,0)*finish
	# Keep the plank on Evan's left during guard, clear of the target's face.
	if equipped==&"plank": direction.x+=.36*guard*(1.0-maxf(prep,strike))
	grip=grip.lerp(Vector3(-.26,1.39,.36),block_pose)
	direction=direction.normalized().lerp(Vector3(.94,.32,.09),block_pose).normalized()
	if equipped==&"plank":
		_plank_grip(pose,grip+Vector3(.075,.035,.042),direction)
		return true
	_reach(pose,"_R",grip,weight)
	var hand_pos:Vector3=pose.rig.get_bone_global_pose(pose.bones["Hand_R"]).origin
	if held:
		held.position=hand_pos
		held.basis=Basis(Quaternion(Vector3.UP,direction))
		if equipped==&"axe": held.basis=held.basis.rotated(direction,-PI*.5)
	if two: _reach(pose,"_L",hand_pos+direction*.155,weight)
	elif guard>.01: _reach(pose,"_L",Vector3(.16,1.34,.29),guard)
	return true
