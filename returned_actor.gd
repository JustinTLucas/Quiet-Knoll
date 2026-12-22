extends CharacterBody3D

const WALK:=.85
const CHASE:=2.8
const STOP_DISTANCE:=1.32
const SEARCH_TIME:=8.0
const MODEL=preload("res://returned.tscn")
var body:=MODEL.instantiate() as Skeleton3D
var routes:=preload("res://street_routes.gd").new()
var actor:CharacterBody3D
var kit:CanvasLayer
var state:=&"Dormant"
var last_known:=Vector3.ZERO
var destination:=Vector3.ZERO
var home:=Vector3.ZERO
var path:=PackedVector3Array()
var cursor:=0
var age:=0.0
var scan_in:=0.0
var plan_in:=0.0
var lost:=0.0
var stuck:=0.0
var noise:=Vector3.ZERO
var loudness:=0.0
var visible_now:=false
var search_step:=0
var investigate_until:=0.0
var patrol_index:=0
var patrol:Array[Vector3]=[]
var intent:=Vector3.ZERO
var sleeping:=false

const MAX_HP:=85
const SWIPE_DAMAGE:=15
const LUNGE_DAMAGE:=30
const DOWN_SECONDS:=3.6
const STAGGER_LIMIT:=37.0
const ATTACKS:=[&"Swipe",&"Lunge"]
const REACTIONS:=[&"Hit",&"Stagger",&"Knockdown",&"Down",&"Get up"]
var hp:=MAX_HP
var strain:=0.0
var cooldown:=0.0
var lunge_delay:=0.0
var attack_axis:=Vector3.ZERO
var recoil:=Vector3.ZERO
var voice:=AudioStreamPlayer3D.new()
var feet:=AudioStreamPlayer3D.new()
var breath_in:=2.0
var next_foot:=0.0
var audio:Node
var introduced:=false

func _ready() -> void:
	var town:=get_parent()
	actor=town.get_node("Player")
	kit=town.get_node("FieldKit")
	home=global_position
	patrol=[home+Vector3(2,0,-2),home+Vector3(4,0,4),home]
	collision_layer=2
	collision_mask=1
	floor_snap_length=.26
	var col:=CollisionShape3D.new()
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.285
	capsule.height=1.84
	col.position.y=.92
	col.shape=capsule
	add_child(col)
	add_child(body)
	# Sample the animated contact cue on the physics tick, not the render thread.
	body.set_process(false)
	body.contact.connect(_strike)
	body.rotation.y=PI
	audio=town.get_node("Soundscape")
	for channel in [voice,feet]:
		add_child(channel)
		channel.unit_size=3.5
		channel.max_distance=21
		channel.position.y=1.43 if channel==voice else .18
	actor.set_collision_mask_value(2,true)
	body.play_motion(&"Dormant",0.0)
	set_meta(&"aim_height",1.26)
	add_to_group(&"enemies")
	routes.scan(town)
	town.get_node("Soundscape").footfall.connect(hear)
	actor.melee.impact_noise.connect(hear)

func _cue(channel:AudioStreamPlayer3D,id:String,db:float,pitch:=1.0) -> void:
	if not audio.sounds.has(id) or kit.inside or kit.transitioning: return
	channel.stream=audio.sounds[id]
	channel.volume_db=db
	channel.pitch_scale=pitch*randf_range(.95,1.05)
	channel.play()

func is_dead() -> bool:
	return hp<=0

func _commit_attack(move:StringName) -> void:
	_enter(move)
	attack_axis=body.basis.z.normalized()
	body.play_motion(move,.11)
	_cue(voice,"gasp",-8,.74 if move==&"Lunge" else 1.08)
	if move==&"Lunge": lunge_delay=5.5

func _strike(move:StringName) -> void:
	if state!=move or is_dead() or sleeping or kit.dead or kit.inside or kit.transitioning: return
	var diff:=_flat(actor.global_position-global_position)
	var heavy:=move==&"Lunge"
	_cue(feet,"swish",-13,.72 if heavy else .92)
	if diff.length()>(1.48 if heavy else 1.55): return
	if attack_axis.dot(diff.normalized())<(.76 if heavy else .42): return
	if not _clear(actor.global_position+Vector3.UP*1.04): return
	var damage:int=actor.melee.guard_damage(LUNGE_DAMAGE if heavy else SWIPE_DAMAGE,global_position)
	if damage==0: return
	if actor.melee.state=="windup":
		actor.melee.cancel()
		actor.view.attack_id=-1
	actor.take_damage(damage,global_position)
	_cue(feet,"thud",-8,.78)

func receive_melee(damage:int,force:float,stomp:bool,source:Vector3) -> bool:
	if is_dead() or sleeping or damage<=0 or stomp!=bool(get_meta(&"down",false)): return false
	if state==&"Knockdown": return false
	last_known=source
	lost=0
	var away:=_flat(global_position-source).normalized()
	var side:=away.dot(body.basis.x)
	hp=0 if stomp else maxi(0,hp-damage)
	_cue(voice,"groan",-11,.69 if is_dead() else 1.0)
	if is_dead():
		_enter(&"Dead")
		set_meta(&"dead",true)
		remove_from_group(&"enemies")
		collision_layer=0
		velocity=Vector3.ZERO
		actor.view.release_invalid_target()
		body.play_motion(&"Death",.09)
		if stomp or get_meta(&"down",false):
			# A finishing stomp must not stand the body back up.
			body.blend_time=0.0
			body.elapsed=1.19
			body._process(0.0)
		return true
	strain+=force
	recoil=away*minf(2.0,force*.045)
	var reaction:=&"Hit"
	if strain>=STAGGER_LIMIT or (hp<=40 and force>=18):
		# A fresh opponent can be staggered, but only the heaviest strike floors it immediately.
		reaction=&"Knockdown" if force>=60 or hp<=40 else &"Stagger"
		strain=0
	elif state in ATTACKS and age>body.LENGTH[state]*.34:
		# A light hit hurts, but won't cancel a committed swing.
		return true
	_enter(reaction)
	age=0
	body.play_motion(reaction,.055,side)
	return true

func _combat(delta:float) -> void:
	if state in ATTACKS:
		if state==&"Lunge" and age>=.56 and age<.97:
			intent=attack_axis*4.6
		if body.stopped:
			cooldown=.68
			_enter(&"Investigate")
			scan_in=0
		return
	if state==&"Down":
		if age>=DOWN_SECONDS and not (actor.melee.stomp and actor.melee.state=="swing" and actor.melee.target==self):
			_enter(&"Get up")
			body.play_motion(state,.12)
		return
	if state==&"Get up" and age>=1.32:
		set_meta(&"down",false)
		set_meta(&"aim_height",1.26)
	intent=recoil
	recoil=recoil.move_toward(Vector3.ZERO,delta*9)
	if not body.stopped: return
	if state==&"Knockdown":
		_enter(&"Down")
		set_meta(&"down",true)
		set_meta(&"aim_height",.29)
		body.play_motion(state,.13)
	else:
		cooldown=.42 if state==&"Get up" else .15
		_enter(&"Investigate")
		scan_in=0

func _flat(v:Vector3) -> Vector3:
	return Vector3(v.x,0,v.z)

func _clear(point:Vector3) -> bool:
	var eye:=global_position+Vector3.UP*1.61+body.basis.z*.16
	var query:=PhysicsRayQueryParameters3D.create(eye,point,1,[get_rid(),actor.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _sees() -> bool:
	if kit.inside or kit.transitioning or kit.dead: return false
	var diff:=_flat(actor.global_position-global_position)
	var distance:=diff.length()
	if distance>16: return false
	var facing:=body.basis.z.dot(diff.normalized())
	var illuminated:=false
	if kit.light.is_visible_in_tree():
		var to_chest:Vector3=global_position+Vector3.UP*1.22-kit.light.global_position
		illuminated=-kit.light.global_basis.z.normalized().dot(to_chest.normalized())>cos(deg_to_rad(kit.light.spot_angle))
	if not illuminated:
		if distance>1.65 and facing<.47: return false
		var range_limit:=12.0 if kit.light.is_visible_in_tree() else 8.5
		if state==&"Dormant": range_limit=3.0
		if distance>range_limit: return false
	elif distance>6 and facing<-.45: return false
	# Require a clear line to the torso rather than seeing over a car roof.
	return _clear(actor.global_position+Vector3.UP*1.04)

func hear(point:Vector3,radius:float) -> void:
	if is_dead() or kit.inside or kit.transitioning or kit.dead: return
	var distance:=global_position.distance_to(point)
	if distance>radius: return
	if not _clear(point+Vector3.UP*.75): radius*=.46
	if radius-distance<=loudness: return
	noise=point
	loudness=radius-distance

func _enter(next:StringName) -> void:
	if state==next: return
	state=next
	age=0
	stuck=0
	plan_in=0
	path.clear()
	cursor=0
	match state:
		&"Alert": body.play_motion(&"Alert",.09)
		&"Investigate": investigate_until=12.0
		&"Search": search_step=0
		&"Patrol": patrol_index=(patrol_index+1)%patrol.size()

func _sense() -> void:
	visible_now=_sees()
	if visible_now:
		last_known=actor.global_position
		lost=0
		if state in [&"Dormant",&"Patrol",&"Rest"]: _enter(&"Alert")
		elif state!=&"Alert": _enter(&"Pursuit")
	elif loudness>0 and not kit.inside and not kit.transitioning:
		last_known=noise
		if state in [&"Dormant",&"Patrol",&"Rest"]: _enter(&"Alert")
		elif state!=&"Alert" and (state!=&"Pursuit" or lost>.55):
			_enter(&"Investigate")
			investigate_until=age+12.0
	loudness=0

func _face(v:Vector3,delta:float) -> void:
	if v.length_squared()>.0001:
		body.rotation.y=rotate_toward(body.rotation.y,atan2(v.x,v.z),delta*(5.8 if state==&"Pursuit" else 3.4))

func _travel(goal:Vector3,speed:float,delta:float) -> bool:
	var diff:=_flat(goal-global_position)
	if diff.length()<.42: return true
	if plan_in<=0 and (destination.distance_to(goal)>.32 or cursor>=path.size() or stuck>.5):
		destination=goal
		path=routes.path(global_position,goal)
		cursor=0
		plan_in=.31 if speed==CHASE else .74
	while cursor<path.size() and _flat(path[cursor]-global_position).length()<.125: cursor+=1
	if cursor>=path.size(): return true
	var heading:=_flat(path[cursor]-global_position).normalized()
	_face(heading,delta)
	intent=heading*speed*clampf(body.basis.z.dot(heading)+.32,.0,1.0)
	return stuck>1.25

func _physics_process(delta:float) -> void:
	var far:bool=not kit.inside and global_position.distance_squared_to(actor.global_position)>2500
	var inactive:bool=kit.inside or kit.transitioning or kit.dead or far
	if inactive!=sleeping:
		sleeping=inactive
		voice.stop()
		feet.stop()
		body.visible=not sleeping or kit.dead
		if sleeping:
			visible_now=false
			loudness=0
			velocity=Vector3.ZERO
			if state in ATTACKS or state in [&"Pursuit",&"Alert",&"Investigate"]:
				_enter(&"Search")
				cooldown=1.2
	if inactive: return
	if not introduced:
		introduced=true
		_cue(feet,"drag",-5,.76)
	body._process(delta)
	if is_dead(): return
	age+=delta
	cooldown=maxf(0,cooldown-delta)
	lunge_delay=maxf(0,lunge_delay-delta)
	strain=maxf(0,strain-delta*5)
	breath_in-=delta
	if breath_in<=0 and not voice.playing and state!=&"Dormant":
		_cue(voice,"rattle",-19,.81 if state==&"Down" else 1.0)
		breath_in=randf_range(2.8,4.7)
	lost+=delta
	plan_in-=delta
	scan_in-=delta
	if scan_in<=0 and state not in ATTACKS and state not in REACTIONS:
		_sense()
		scan_in=.11
	intent=Vector3.ZERO
	var toward:=_flat(last_known-global_position)
	if state in ATTACKS or state in REACTIONS: _combat(delta)
	match state:
		&"Dormant": pass
		&"Alert":
			_face(toward,delta)
			if age>.97: _enter(&"Pursuit" if visible_now else &"Investigate")
		&"Pursuit":
			var aligned:=body.basis.z.dot(toward.normalized())>.92
			if visible_now and toward.length()<STOP_DISTANCE:
				_face(toward,delta)
				if aligned and cooldown<=0: _commit_attack(&"Swipe")
			elif visible_now and age>.28 and aligned and cooldown<=0 and lunge_delay<=0 and toward.length()>2.25 and toward.length()<3.06:
				_commit_attack(&"Lunge")
			elif lost>1.15: _enter(&"Investigate")
			elif _travel(last_known,CHASE,delta) and not visible_now: _enter(&"Search")
		&"Investigate":
			if age>investigate_until or _travel(last_known,WALK,delta): _enter(&"Search")
		&"Search":
			if age>SEARCH_TIME: _enter(&"Rest")
			elif age<1.5: body.rotation.y+=delta*1.65
			else:
				var point:=last_known+Vector3(2.1,0,.5).rotated(Vector3.UP,search_step*2.4)
				if _travel(point,WALK,delta): search_step+=1
		&"Rest":
			if age>2.6: _enter(&"Patrol")
		&"Patrol":
			if _travel(patrol[patrol_index],WALK,delta): _enter(&"Rest")
	velocity.x=intent.x
	velocity.z=intent.z
	velocity.y=0.0 if is_on_floor() else velocity.y-18*delta
	move_and_slide()
	var moving:=_flat(get_position_delta()).length()>.08*delta
	stuck=stuck+delta if intent.length()>.3 and not moving else 0.0
	if state in ATTACKS or state in REACTIONS or state in [&"Alert",&"Dormant"]: return
	next_foot-=delta
	if moving and next_foot<=0 and is_on_floor():
		_cue(feet,"drag",-16,1.24 if state==&"Pursuit" else .88)
		next_foot=.42 if state==&"Pursuit" else .76
	var clip:=&"Idle"
	if moving: clip=&"Pursuit" if state==&"Pursuit" else &"Walk"
	if body.action!=clip: body.play_motion(clip,.18)
