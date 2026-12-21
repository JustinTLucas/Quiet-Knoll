extends Node3D

func _ready() -> void:
	if OS.has_feature("web"): print("QK: Building Lake Road")
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("525f6b")
	env.fog_enabled = true
	env.fog_light_color = env.background_color
	env.fog_density = 0.042
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9db6d6")
	env.ambient_light_energy = 0.43
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-29, -38, 0)
	sun.light_color = Color("acbfda")
	sun.light_energy = 0.42
	sun.directional_shadow_max_distance = 36.0
	sun.shadow_enabled = true
	add_child(sun)
	var district := preload("res://lake_road.gd").new()
	district.name = "LakeRoad"
	add_child(district)
	# Temporary targets exercise the same lock-on group as future enemies.
	$Player.position = Vector3(0,.06,5.3)
	_spawn_dummy(Vector3(1.85,0,16.0))
	_spawn_dummy(Vector3(-1.8,0,20.0))
	var motel := preload("res://motel.gd").new()
	motel.name = "PineRest"
	add_child(motel)
	motel.station(&"map", Vector3(-38,0,-19.65),2.5)
	if OS.has_feature("web"): print("QK: Preparing controls")
	var kit := preload("res://field_kit.gd").new()
	kit.name = "FieldKit"
	kit.setup($Player, motel)
	add_child(kit)
	var lighting := preload("res://dusk.gd").new()
	lighting.name = "Dusk"
	lighting.setup(env,sun,kit,district)
	add_child(lighting)
	var display := preload("res://retro_display.gd").new()
	display.name = "RetroDisplay"
	add_child(display)
	var ambience := preload("res://soundscape.gd").new()
	ambience.name = "Soundscape"
	add_child(ambience)
	$Player.melee.outdoor_pickups()
	kit.maintenance_key_taken.connect(_first_encounter,CONNECT_ONE_SHOT)
	if OS.has_feature("web"):
		print("QK: Drawing first frame")
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		if kit.bag.is_visible_in_tree() and display.lens.is_current() and get_viewport().get_camera_3d()!=null:
			print("QK: Ready")

func _first_encounter() -> void:
	var returned:=preload("res://returned_actor.gd").new()
	returned.name="Returned"
	returned.position=Vector3(-4.73,.08,-5.62)
	add_child(returned)
	$Soundscape.hum_pause=2.4

func _spawn_dummy(pos: Vector3) -> void:
	var dummy := preload("res://practice_target.gd").new()
	dummy.name = "PracticeTarget"
	add_child(dummy, true)
	dummy.position = pos
	dummy.rotation.y = PI
	dummy.add_to_group(&"enemies")
	dummy.set_meta("aim_height",1.23)
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.37
	shape.height = 1.8
	collision.shape = shape
	collision.position.y = 0.9
	dummy.add_child(collision)
	var stand := Node3D.new()
	stand.name = "Stand"
	dummy.add_child(stand)
	for data in [[0.0,0.06,0.34,0.12,"282524"],[0.0,0.8,0.075,1.48,"554233"],[0.0,1.65,0.145,0.29,"42372e"],[0.0,1.23,0.36,0.12,"432d24"],[0.065,1.23,0.31,0.014,"d5bf98"],[0.08,1.23,0.23,0.014,"853829"],[0.095,1.23,0.145,0.014,"d5bf98"],[0.11,1.23,0.08,0.014,"853829"]]:
		var part := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = data[2]
		cylinder.bottom_radius = data[2]
		cylinder.height = data[3]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(data[4])
		cylinder.material = mat
		part.mesh = cylinder
		part.position = Vector3(0,data[1],data[0])
		if data[1] == 1.23: part.rotation.x = PI/2
		stand.add_child(part)

