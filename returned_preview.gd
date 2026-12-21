extends Node3D

var subject:=preload("res://returned.tscn").instantiate() as Skeleton3D
var camera:=Camera3D.new()
var zoom:=false
var last:=Vector2.ZERO
var pressed:=false
var travel:=0.0
var finger:=-1
var caption:=Button.new()
var selector:=HBoxContainer.new()
var clip:=3
var demo:=true
var timer:=0.0
const ORDER:=[&"Dormant",&"Alert",&"Idle",&"Walk",&"Pursuit",&"Swipe",&"Lunge",&"Hit",&"Stagger",&"Knockdown",&"Down",&"Get up",&"Death"]

func _ready() -> void:
	var world:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("5a7178")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("aab9c5")
	env.ambient_light_energy=.56
	env.fog_enabled=true
	env.fog_density=.095
	env.fog_light_color=Color("668086")
	env.fog_light_energy=.61
	world.environment=env
	add_child(world)
	var rand:=RandomNumberGenerator.new()
	rand.seed=1968
	for i in 25:
		_block(Vector3(0,-.056,2-i*.255),Vector3(9,.11,.249),Color("363739").lightened(rand.randf_range(-.03,.06)))
	for s in [-1,1]:
		for i in 5:
			_block(Vector3(s*1.23,.47,1-i*1.15),Vector3(.15,1.03,.15),Color("38302b"))
		_block(Vector3(s*1.23,.91,-1.4),Vector3(.1,.095,5.5),Color("504338"))
	for i in 74:
		var h:=rand.randf_range(3.2,9.1)
		var pine:=MeshInstance3D.new()
		var cone:=CylinderMesh.new()
		cone.top_radius=0
		cone.bottom_radius=rand.randf_range(.53,1.3)
		cone.radial_segments=6
		cone.height=h
		pine.mesh=cone
		pine.position=Vector3(rand.randf_range(-6,6),h*.5-2.55,rand.randf_range(-16,-5))
		_paint(pine,Color("111f20"))
	_block(Vector3(0,-.56,-9),Vector3(28,.1,18),Color("36484b"))
	for spec in [[Vector3(-1.55,2.53,2.1),"ffead3",3.2],[Vector3(1.06,2.42,-.8),"a6e4ff",4.3],[Vector3(.8,1.53,1.5),"adc8d3",1.6]]:
		var lamp:=OmniLight3D.new()
		lamp.position=spec[0]
		lamp.light_color=Color(spec[1])
		lamp.light_energy=spec[2]
		lamp.omni_range=4.8
		lamp.shadow_enabled=spec[2]>4
		add_child(lamp)
	add_child(camera)
	camera.make_current()
	_frame()
	get_viewport().size_changed.connect(_frame)
	var retro:=preload("res://retro_display.gd").new()
	add_child(retro)
	# Keep the creature's vertex-painted material out of the scenery override pass.
	add_child(subject)
	subject.rotation.y=.49
	var layer:=CanvasLayer.new()
	add_child(layer)
	layer.add_child(selector)
	for item in [[Button.new(),"‹",_advance.bind(-1)],[caption,"",_toggle],[Button.new(),"›",_advance.bind(1)]]:
		var btn:Button=item[0]
		selector.add_child(btn)
		btn.text=item[1]
		btn.focus_mode=Control.FOCUS_NONE
		btn.pressed.connect(item[2])
		var style:=StyleBoxFlat.new()
		style.bg_color=Color("101b1de6")
		style.set_corner_radius_all(5)
		for state in ["normal","hover","pressed"]: btn.add_theme_stylebox_override(state,style)
		btn.add_theme_color_override("font_color",Color("e8d7b3"))
	_show_clip()

func _show_clip() -> void:
	var action:StringName=ORDER[clip]
	var length:float=subject.LENGTH[action]
	timer=length*(3 if action==&"Pursuit" else 2 if action==&"Walk" else 1)+(.48 if action not in subject.LOOP else 0.0)
	var cut:bool=subject.action==&"Death" or (action==&"Get up" and subject.action!=&"Down")
	subject.play_motion(action,0.0 if cut else .12)
	caption.text=("AUTO   /   " if demo else "SOLO   /   ")+str(action).to_upper()
	_frame()

func _advance(amount:int) -> void:
	demo=false
	clip=wrapi(clip+amount,0,ORDER.size())
	_show_clip()

func _toggle() -> void:
	demo=not demo
	_show_clip()

func _process(delta:float) -> void:
	timer-=delta
	if timer>0: return
	if demo: clip=(clip+1)%ORDER.size()
	elif ORDER[clip] in subject.LOOP: return
	_show_clip()

func _frame() -> void:
	var size:=get_viewport().get_visible_rect().size
	camera.position=Vector3(0,1.69,1.59) if zoom else Vector3(0,1.19,3.16)
	camera.fov=rad_to_deg(2*atan(maxf(.352,.18*size.y/size.x))) if zoom else rad_to_deg(2*atan(maxf(.374,.197*size.y/size.x)))
	camera.look_at(Vector3(0,1.58 if zoom else .983,0))
	if not zoom:
		camera.fov+=6
		camera.look_at(Vector3(0,.865,0))
	if subject.action in [&"Knockdown",&"Down",&"Get up",&"Death"]:
		camera.position=Vector3(0,2.34,3.72)
		camera.fov=rad_to_deg(2*atan(maxf(.36,.32*size.y/size.x)))
		camera.look_at(Vector3(0,.08 if subject.action==&"Down" else .7,0))
	if selector.get_child_count()!=3: return
	var unit:=minf(size.x/390.0,size.y/510.0)
	selector.add_theme_constant_override("separation",int(unit*4))
	for btn:Button in selector.get_children():
		btn.custom_minimum_size=Vector2(205 if btn==caption else 55,48)*unit
		btn.add_theme_font_size_override("font_size",int(unit*(14 if btn==caption else 30)))
	selector.size=Vector2(323,48)*unit
	selector.position=Vector2((size.x-selector.size.x)*.5,size.y-65*unit)

func _paint(obj:MeshInstance3D,tint:Color) -> void:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tint
	obj.material_override=mat
	add_child(obj)

func _block(at:Vector3,dims:Vector3,tint:Color) -> void:
	var obj:=MeshInstance3D.new()
	var cube:=BoxMesh.new()
	cube.size=dims
	obj.mesh=cube
	obj.position=at
	_paint(obj,tint)

func _input(event:InputEvent) -> void:
	if event.device==InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event is InputEventMouseButton and event.button_index!=MOUSE_BUTTON_LEFT: return
		if event is InputEventScreenTouch and pressed and event.index!=finger: return
		if event.pressed:
			if selector.get_global_rect().has_point(event.position): return
			finger=event.index if event is InputEventScreenTouch else -1
			travel=0
			last=event.position
		elif pressed and travel<10:
			zoom=not zoom
			_frame()
		pressed=event.pressed
	elif pressed and (event is InputEventScreenDrag or event is InputEventMouseMotion):
		if event is InputEventScreenDrag and event.index!=finger: return
		var change:Vector2=event.position-last
		travel+=change.length()
		subject.rotation.y+=change.x*TAU/get_viewport().get_visible_rect().size.x
		last=event.position
