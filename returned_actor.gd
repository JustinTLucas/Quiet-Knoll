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
	body.rotation.y=PI
	body.play_motion(&"Dormant",0.0)
	set_meta(&"aim_height",1.26)
	add_to_group(&"enemies")
	routes.scan(town)
	town.get_node("Soundscape").footfall.connect(hear)
	actor.melee.impact_noise.connect(hear)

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
	if kit.inside or kit.transitioning or kit.dead: return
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
		body.set_process(not sleeping)
		body.visible=not sleeping or kit.dead
		if sleeping:
			visible_now=false
			loudness=0
			velocity=Vector3.ZERO
			if state in [&"Pursuit",&"Alert",&"Investigate"]: _enter(&"Search")
	if inactive: return
	age+=delta
	lost+=delta
	plan_in-=delta
	scan_in-=delta
	if scan_in<=0:
		_sense()
		scan_in=.11
	intent=Vector3.ZERO
	var toward:=_flat(last_known-global_position)
	match state:
		&"Dormant": pass
		&"Alert":
			_face(toward,delta)
			if age>.97: _enter(&"Pursuit" if visible_now else &"Investigate")
		&"Pursuit":
			if visible_now and toward.length()<STOP_DISTANCE:
				_face(toward,delta)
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
	if state in [&"Alert",&"Dormant"]: return
	var clip:=&"Idle"
	if moving: clip=&"Pursuit" if state==&"Pursuit" else &"Walk"
	if body.action!=clip: body.play_motion(clip,.18)
