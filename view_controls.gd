extends Node3D

var attack_id := -1

const MAX_RANGE := 16.0
const DRAG_THRESHOLD := 13.0
var camera := Camera3D.new()
var hud := Control.new()
var probe := SphereShape3D.new()
var actor: CharacterBody3D
var target: Node3D
var yaw := 0.0
var pitch := -0.14
var focus := 0.0
var manual_time := 0.0
var blocked_time := 0.0
var look_offset := Vector2.ZERO
var stick := Vector2.ZERO
var move_id := -1
var look_id := -1
var touches := {}
var ignore_mouse_until := 0
var last_tap := -1000
var last_point := Vector2.ZERO
var recenter := false
var desired_yaw := 0.0
var boom := 3.6
var cinematic := false
var interest := Vector3.INF
var lift := 0.0
var bias := Vector2.ZERO
var indoor_heading := 0.0
var indoor_axis := Vector2.ZERO

func reset_controls() -> void:
	attack_id=-1
	if actor and actor.melee.state=="windup": actor.melee.cancel()
	touches.clear()
	move_id = -1
	look_id = -1
	stick = Vector2.ZERO
	recenter = false
	last_tap = -1000
	if cinematic: _select(null)

func _ready() -> void:
	actor = get_parent() as CharacterBody3D
	add_child(camera)
	camera.near = 0.045
	camera.current = true
	probe.radius = 0.15
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_controls)
	camera.position = Vector3(0.25, 1.75, 3.6)
	camera.rotation.x = pitch

func targetable(enemy:Node3D) -> bool:
	if not is_instance_valid(enemy) or not enemy.is_inside_tree() or enemy.is_queued_for_deletion(): return false
	if not enemy.is_in_group(&"enemies") or not enemy.is_visible_in_tree(): return false
	return not enemy.get_meta(&"dead",false) and not (enemy.has_method(&"is_dead") and enemy.is_dead())

func locked() -> bool:
	return targetable(target)

func release_invalid_target() -> void:
	if target != null and not locked(): _select(null)

func _size_factor() -> float:
	var size := get_viewport().get_visible_rect().size
	return clampf(minf(size.x, size.y) / 580.0, 0.85, 1.65)

func _attack_center() -> Vector2:
	return get_viewport().get_visible_rect().size - Vector2(78, 112) * _size_factor()

func _aim(enemy: Node3D) -> Vector3:
	return enemy.global_position + Vector3.UP * float(enemy.get_meta("aim_height", 1.15))

func _visible_enemy(enemy: Node3D) -> bool:
	var origin := actor.global_position + Vector3.UP * 1.35
	var query := PhysicsRayQueryParameters3D.create(origin, _aim(enemy))
	query.exclude = [actor.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == enemy or enemy.is_ancestor_of(hit.collider)

func _select(enemy: Node3D) -> void:
	if actor.melee.state=="windup": actor.melee.cancel()
	attack_id=-1
	actor.melee.end_block()
	target = enemy if targetable(enemy) else null
	blocked_time = 0.0
	look_offset = Vector2.ZERO
	manual_time = 0.0
	recenter = false
	last_tap = -1000

func _tap(point: Vector2) -> void:
	if cinematic: return
	var best: Node3D
	var distance := INF
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Node3D
		if not targetable(enemy): continue
		var aim := _aim(enemy)
		if camera.is_position_behind(aim) or actor.global_position.distance_to(enemy.global_position) > MAX_RANGE: continue
		var center := camera.unproject_position(aim)
		var feet := camera.unproject_position(enemy.global_position)
		var height := center.distance_to(feet)
		var closest := Geometry2D.get_closest_point_to_segment(point, center.lerp(feet, -0.47), center.lerp(feet, 0.88))
		var d := point.distance_to(closest)
		if d < maxf(32.0 * _size_factor(), height * 0.32) and d < distance and _visible_enemy(enemy):
			best = enemy
			distance = d
	if best:
		_select(null if best == target else best)
	elif not locked() and point.x > get_viewport().get_visible_rect().size.x * 0.5:
		var now := Time.get_ticks_msec()
		if now - last_tap < 320 and point.distance_to(last_point) < 48.0 * _size_factor():
			desired_yaw = actor.get_node("Evan").rotation.y - PI
			recenter = true
			manual_time = 0.0
		last_tap = now
		last_point = point

func _block_center() -> Vector2:
	return _attack_center()-Vector2(0,102)*_size_factor()

func _begin_attack(id:int) -> void:
	if attack_id!=-1 or actor.melee.busy(): return
	actor.melee.press()
	if actor.melee.state=="windup": attack_id=id

func _pointer(id: int, point: Vector2, pressed: bool) -> void:
	if not pressed and id==actor.melee.block_id:
		actor.melee.end_block()
		return
	if not pressed and id==attack_id:
		attack_id=-1
		actor.melee.release()
		return
	if pressed:
		if locked() and actor.melee.equipped!=&"fists" and point.distance_to(_block_center()) < 41.0*_size_factor():
			actor.melee.begin_block(id)
			return
		if locked() and point.distance_to(_attack_center()) < 44.0 * _size_factor():
			_begin_attack(id)
			return
		touches[id] = {"origin":point, "last":point, "drag":false, "time":Time.get_ticks_msec()}
		if point.x < get_viewport().get_visible_rect().size.x * 0.5:
			if move_id == -1: move_id = id
		elif look_id == -1: look_id = id
	elif touches.has(id):
		var touch: Dictionary = touches[id]
		if not touch.drag and point.distance_to(touch.origin) < DRAG_THRESHOLD * _size_factor() and Time.get_ticks_msec() - touch.time < 400:
			_tap(point)
		touches.erase(id)
		if move_id == id:
			move_id = -1
			stick = Vector2.ZERO
		if look_id == id: look_id = -1

func _drag(id: int, point: Vector2) -> void:
	if not touches.has(id) or not point.is_finite(): return
	# Browser movement deltas can span different pointers. Never share a baseline.
	var motion:Vector2 = point - touches[id].last
	touches[id].last = point
	var offset: Vector2 = point - touches[id].origin
	if not touches[id].drag and offset.length() < DRAG_THRESHOLD * _size_factor(): return
	touches[id].drag = true
	if id == move_id:
		stick = (offset / 160.0).limit_length()
	elif id == look_id and not cinematic:
		last_tap = -1000
		var scale_factor := _size_factor()
		if motion.length() > 165.0 * scale_factor: return
		var shift := (-motion * 0.005 / scale_factor).limit_length(.22)
		manual_time = 1.45
		recenter = false
		if locked():
			look_offset = (look_offset + shift).clamp(Vector2(-0.26,-0.2), Vector2(0.26,0.2))
		else:
			yaw = wrapf(yaw + shift.x, -PI, PI)
			pitch = clampf(pitch + shift.y, -0.88, 0.48)

# Catch releases even if a thumb dragged onto an overlay button.
func _input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		# Some mobile browsers follow a touch with an unmarked synthetic mouse click.
		ignore_mouse_until = Time.get_ticks_msec()+500
	if event is InputEventScreenDrag:
		_drag(event.index,event.position)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_drag(1000,event.position)
	elif event is InputEventScreenTouch and not event.pressed and (touches.has(event.index) or attack_id==event.index or actor.melee.block_id==event.index):
		if event.canceled:
			if touches.has(event.index): touches[event.index].drag=true
			if attack_id==event.index: actor.melee.cancel()
		_pointer(event.index,event.position,false)
	elif event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT and (touches.has(1000) or attack_id==1000 or actor.melee.block_id==1000):
		_pointer(1000,event.position,false)

func _unhandled_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventScreenTouch and event.pressed:
		_pointer(event.index, event.position, true)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if Time.get_ticks_msec()>=ignore_mouse_until: _pointer(1000, event.position, true)
	elif event is InputEventKey and not event.echo and locked():
		if event.keycode==KEY_SPACE:
			if event.pressed: _begin_attack(1001)
			else: _pointer(1001,Vector2.ZERO,false)
		elif event.keycode==KEY_Q:
			if event.pressed: actor.melee.begin_block(1002)
			else: _pointer(1002,Vector2.ZERO,false)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED and is_instance_valid(actor): actor.melee.end_block()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		reset_controls()

func movement(axis: Vector2) -> Vector3:
	if axis.length() <= 0.1:
		indoor_axis = Vector2.ZERO
		return Vector3.ZERO
	var heading := yaw
	if cinematic:
		# Use the fixed camera's heading on a new gesture, not mid-stride.
		if indoor_axis == Vector2.ZERO or absf(indoor_axis.angle_to(axis)) > 0.45:
			var right := get_viewport().get_camera_3d().global_basis.x
			indoor_heading = atan2(-right.z,right.x)
			indoor_axis = axis.normalized()
		heading = indoor_heading
	if locked():
		var to := target.global_position - actor.global_position
		heading = atan2(-to.x, -to.z)
	return Vector3(axis.x, 0, axis.y).normalized().rotated(Vector3.UP, heading)

func _physics_process(delta: float) -> void:
	release_invalid_target()
	if cinematic:
		lift = 0.0
		bias = Vector2.ZERO
		hud.queue_redraw()
		return
	manual_time = maxf(0, manual_time - delta)
	var blend := 1.0 - exp(-8.0 * delta)
	if locked():
		blocked_time = 0.0 if _visible_enemy(target) else blocked_time + delta
		if blocked_time > 0.45 or actor.global_position.distance_to(target.global_position) > MAX_RANGE:
			_select(null)
	focus = lerpf(focus, float(locked()), blend)
	var height := lerpf(1.75, 1.71, focus)
	var shoulder := lerpf(0.25, 0.89, focus)
	var length := lerpf(3.6, 2.49, focus)
	# Visual offsets only: never change the player's chosen yaw or steering.
	var attention := 0.0
	if interest.is_finite() and not locked() and not recenter and manual_time <= 0.0 and look_id == -1:
		var toward := interest - actor.global_position
		var horizontal := Vector3(toward.x,0,toward.z)
		var forward := Vector3.FORWARD.rotated(Vector3.UP,yaw)
		attention = (1.0-smoothstep(1.2,3.55,horizontal.length())) * smoothstep(-.6,.12,forward.dot(horizontal.normalized()))
	var attention_blend := 1.0 - exp(-delta * (9.0 if look_id != -1 or locked() else 3.8))
	lift = lerpf(lift, attention * .22, attention_blend)
	var pivot := Vector3.UP * (height + lift)
	if locked():
		var diff := _aim(target) - actor.global_position - pivot
		var flat := Vector2(diff.x, diff.z).length()
		if manual_time <= 0.0 or look_id == -1: look_offset = look_offset.lerp(Vector2.ZERO, blend)
		yaw = lerp_angle(yaw, atan2(-diff.x,-diff.z) + look_offset.x, blend)
		pitch = lerpf(pitch, atan2(diff.y, flat + length) + look_offset.y, blend)
	elif recenter:
		yaw = lerp_angle(yaw, desired_yaw, blend)
		pitch = lerpf(pitch, -0.14, blend)
		if absf(angle_difference(yaw, desired_yaw)) < 0.01 and absf(pitch + 0.14) < 0.01:
			recenter = false
	var orbit := pitch + lerpf(0.14, 0.0, focus)
	var offset := Vector3(shoulder, -sin(orbit) * length, cos(orbit) * length).rotated(Vector3.UP, yaw)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.transform = Transform3D(Basis.IDENTITY, actor.global_position + pivot)
	query.motion = offset
	query.exclude = [actor.get_rid()]
	var limit := offset.length() * get_world_3d().direct_space_state.cast_motion(query)[0]
	boom = minf(limit, lerpf(boom, limit, blend))
	camera.position = pivot + offset.normalized() * boom
	var aim_offset := Vector2.ZERO
	if attention > 0.0:
		var local := (interest - camera.global_position).rotated(Vector3.UP,-yaw)
		if local.z < -0.3:
			var item_pitch := atan2(local.y,Vector2(local.x,local.z).length())
			aim_offset.x = clampf(atan2(-local.x,-local.z)*.32,-.13,.13)
			aim_offset.y = clampf((item_pitch-pitch)*.4-.025,-.10,.06)
	bias = bias.lerp(aim_offset*attention,attention_blend)
	# Frame slightly between combatants so the raised weapon doesn't obscure the windup.
	var shoulder_yaw := focus * atan2(shoulder, length + (actor.global_position.distance_to(target.global_position)*.69 if locked() else 3.0))
	camera.rotation = Vector3(pitch + bias.y, yaw + shoulder_yaw + bias.x, 0)
	camera.fov = lerpf(58,50,focus)
	hud.queue_redraw()

func _draw_controls() -> void:
	if not is_inside_tree(): return
	var s := _size_factor()
	var ink := Color(0.98,0.94,0.8,0.9)
	if move_id != -1 and touches[move_id].drag:
		var pos: Vector2 = touches[move_id].origin
		var radius := 110.0 * s
		hud.draw_arc(pos, radius, 0, TAU, 80, Color(1,1,1,0.35), 2*s,true)
		hud.draw_circle(pos + stick * radius, 28*s, Color(1,1,1,0.42))
	if not locked(): return
	var center := _attack_center()
	hud.draw_circle(center, 41*s, Color(0.05,0.04,0.04,0.58))
	var combat:Node=actor.melee
	var progress:=1.0
	var label:="Attack"
	if target.get_meta("down",false): label="Stomp" if combat.can_finish() else "Closer"
	if combat.state=="windup" and not combat.stomp:
		progress=minf(1.0,combat.elapsed/combat.HOLD)
		if progress>=1: label="Heavy"; ink=Color("f7b86b")
	elif combat.state=="swing": progress=clampf(combat.elapsed/combat.duration,0,1)
	hud.draw_arc(center,39*s,-PI/2,TAU*progress-PI/2,64,ink,2*s,true)
	hud.draw_string(ThemeDB.fallback_font,center+Vector2(-40,5)*s,label,HORIZONTAL_ALIGNMENT_CENTER,80*s,roundi(16*s),ink)
	if combat.equipped!=&"fists":
		var button:=_block_center()
		var glow:=Color("ffd58c") if combat.block_flash>0 else Color("efe6ce")
		hud.draw_circle(button,35*s,Color(.31,.27,.2,.85) if combat.block_id!=-1 else Color(.05,.04,.04,.58))
		hud.draw_arc(button,33*s,0,TAU,64,glow,(4.0 if combat.block_flash>0 else 1.5)*s,true)
		hud.draw_string(ThemeDB.fallback_font,button+Vector2(-35,5)*s,"Perfect" if combat.block_flash>0 else "Block",HORIZONTAL_ALIGNMENT_CENTER,70*s,roundi(15*s),glow)
	if camera.is_position_behind(_aim(target)): return
	var marker := camera.unproject_position(_aim(target))
	for i in 4:
		hud.draw_arc(marker,17*s,i*PI/2+0.26,i*PI/2+1.31,12,ink,2*s,true)
