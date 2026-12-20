extends CharacterBody3D

@onready var model: Node3D = $Evan
@onready var animator: AnimationPlayer = $Evan/AnimationPlayer
var melee := preload("res://melee.gd").new()
var pose := preload("res://evan_pose.gd").new()
var view := preload("res://view_controls.gd").new()

func _ready() -> void:
	var mesh: MeshInstance3D = $Evan/Skeleton3D/Evan_v8
	# Includes the ear binding fix, narrower head and blended rear hip seam.
	mesh.mesh = preload("res://evan_rounded.res")
	var bounds: AABB = (global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
	if bounds.size.y > 0.01:
		var factor := 1.8 / bounds.size.y
		model.scale *= factor
		model.position.y = (model.position.y - bounds.position.y) * factor
	# Evan faces local +Z. Start him facing down the street (-Z).
	model.rotation.y = PI
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.8
	capsule.radius = 0.32
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = 0.9
	add_child(collider)
	var clips := AnimationLibrary.new()
	for clip in [&"Idle", &"Walk", &"Run"]:
		var anim := animator.get_animation(clip).duplicate() as Animation
		anim.loop_mode = Animation.LOOP_LINEAR
		if clip == &"Walk":
			_relax_walk(anim)
		elif clip == &"Run":
			_shape_run(anim)
		clips.add_animation(clip, anim)
	animator.add_animation_library(&"Movement", clips)
	animator.play(&"Movement/Idle")
	view.name = "ViewControls"
	add_child(view)
	vitals.name = "Vitals"
	add_child(vitals)
	pose.name = "Performance"
	$Evan/Skeleton3D.add_child(pose)
	melee.name="Melee"
	add_child(melee)

func _shape_run(anim: Animation) -> void:
	# Local X angles, starting at right foot contact. Fold the shin during
	# knee drive so the foot stays underneath rather than kicking forward.
	var poses := {
		"Thigh":    [-29, -21, -6, 12, 23, 24, 15, -6, -35, -57, -63, -49],
		"Shin":     [ 21,  35, 23, 13, 24, 55, 85, 99,  96,  84,  67,  39],
		"Foot":     [  8, -14,-17, -9,-14,-23,-32,-37, -26, -10,   5,  10],
		"UpperArm": [ 43,  28,  7,-13,-24,-21,-12,  1,  20,  39,  52,  51],
		"Forearm":  [-54, -57,-62,-67,-70,-67,-63,-59, -56, -54, -52, -52],
	}
	var hip_height := [0.883, 0.899, 0.924, 0.941, 0.967, 0.945]
	for track in anim.get_track_count():
		var bone := String(anim.track_get_path(track).get_subname(0))
		var limb := bone.get_slice("_", 0)
		var hips := bone == "Hips" and anim.track_get_type(track) == Animation.TYPE_POSITION_3D
		if not hips and (not poses.has(limb) or anim.track_get_type(track) != Animation.TYPE_ROTATION_3D):
			continue
		var offset := 6 if bone.ends_with("_L") else 0
		var path := anim.track_get_path(track)
		var type := anim.track_get_type(track)
		anim.remove_track(track)
		anim.add_track(type, track)
		anim.track_set_path(track, path)
		for step in 13:
			var time := anim.length * step / 12.0
			if hips:
				anim.position_track_insert_key(track, time, Vector3(0, hip_height[step % 6], 0))
			else:
				var angle := deg_to_rad(poses[limb][(step + offset) % 12])
				anim.rotation_track_insert_key(track, time, Quaternion(Vector3.RIGHT, angle))

func _relax_walk(anim: Animation) -> void:
	# Match the existing heel strikes: right foot forward at time zero.
	for track in anim.get_track_count():
		if anim.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var bone := String(anim.track_get_path(track).get_subname(0))
		if not (bone.begins_with("UpperArm_") or bone.begins_with("Forearm_")):
			continue
		var side := 1.0 if bone.ends_with("_R") else -1.0
		for key in anim.track_get_key_count(track):
			var phase := TAU * anim.track_get_key_time(track, key) / anim.length
			# Offset the chest lean and let the forearm trail the shoulder.
			var pitch := -5.0 + side * 11.0 * cos(phase - 0.12)
			if bone.begins_with("Forearm_"):
				pitch = -3.0 + side * 2.0 * cos(phase - 0.48)
			anim.track_set_key_value(track, key, Quaternion(Vector3.RIGHT, deg_to_rad(pitch)))

var indoors := false
var vitals := preload("res://vitals.gd").new()

func take_damage(amount:int, source:=Vector3.INF) -> void:
	vitals.damage(amount,source)

func _physics_process(delta: float) -> void:
	var axis := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var running := Input.is_key_pressed(KEY_SHIFT)
	if view.move_id != -1:
		axis = view.stick
		running = axis.length() > 0.9
	var focused := view.locked()
	var direction := view.movement(axis)
	if melee.dodge_time>0:
		direction=melee.step
		running=true
	var facing := view.target.global_position - global_position if focused else direction
	var error := 0.0
	if facing.length_squared() > 0.001:
		error = angle_difference(model.rotation.y, atan2(facing.x, facing.z))
		model.rotation.y += error * (1.0 - exp(-14.0 * delta))
	var clip := &"Movement/Idle"
	if direction != Vector3.ZERO:
		clip = &"Movement/Run" if running else &"Movement/Walk"
	animator.speed_scale = -1.0 if focused and axis.y > 0.3 else 1.0
	var run_speed := 3.5 if indoors else 5.4
	var speed := run_speed if running else 1.3
	if clip == &"Movement/Run":
		# Keep a quick stride even at the lower indoor travel speed.
		animator.speed_scale *= 1.08 if indoors else 1.44
	if melee.dodge_time>0: speed=4.85
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	move_and_slide()
	var moving := direction != Vector3.ZERO and get_position_delta().length_squared() > delta*delta*.01
	if not moving:
		clip = &"Movement/Idle"
		animator.speed_scale = 1.0
	pose.update_motion(delta,error,moving,running,axis.normalized().x if focused else 0.0)
	if animator.current_animation != clip:
		var match_stride := moving and animator.current_animation != &"Movement/Idle"
		var phase := animator.current_animation_position / maxf(.01,animator.current_animation_length)
		animator.play(clip, .13 if moving else .19)
		if match_stride: animator.seek(phase*animator.current_animation_length)
