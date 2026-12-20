extends Node3D

var env: Environment
var sky_light: DirectionalLight3D
var kit: CanvasLayer
var district: Node3D
var inside := false
var entries: Array[OmniLight3D] = []
var elapsed := 0.0
var refresh := 0.0
var erratic: OmniLight3D
var spill := OmniLight3D.new()

func setup(environment: Environment, sun: DirectionalLight3D, field: CanvasLayer, roads: Node3D) -> void:
	env = environment
	sky_light = sun
	kit = field
	district = roads

func _ready() -> void:
	# Door lamps make the accessible storefronts legible through the fog.
	for data in preload("res://town_sites.gd").SITES.values():
		if data[2]=="room": continue
		var tint := "afdbcd" if data[2] in ["shop","wash","office","pump"] else "ffae62"
		_entry(data[1]+Vector3(0,2.65,.7),tint,3.9,2.9)
	_entry(Vector3(-38,3.52,-11),"c6dbd8",8.2,4.2)
	_entry(Vector3(-7.4,4.52,.18),"ff703d",5.2,2.4)
	_entry(Vector3(0,4.25,-12.43),"ff9c59",5.7,2.5)
	_entry(Vector3(7.52,2.45,-16.1),"ffa460",3.8,1.7)
	_entry(Vector3(-7.52,2.45,-16.1),"ffa460",3.8,1.7)
	for lamp in district.lamps:
		if lamp.position.distance_to(Vector3(2.73,5.08,-5.8))<.5: erratic=lamp
	spill.light_color=Color("ffedcd")
	spill.omni_range=2.65
	spill.light_energy=.68
	kit.light.add_child(spill)
	spill.position=Vector3(0,0,-.76)

func _entry(pos: Vector3, color: String, radius: float, strength: float) -> void:
	var bulb := OmniLight3D.new()
	bulb.position=pos
	bulb.light_color=Color(color)
	bulb.light_energy=strength
	bulb.omni_range=radius
	bulb.hide()
	add_child(bulb)
	entries.append(bulb)

func _process(delta: float) -> void:
	elapsed+=delta
	refresh-=delta
	if inside!=kit.inside:
		inside=kit.inside
		# Switch while the doorway fade is black; keep the outside sun out of rooms.
		sky_light.visible=not inside
		env.fog_enabled=not inside
		env.ambient_light_energy=.27 if inside else .43
		env.ambient_light_color=Color("97a4b8" if inside else "9db6d6")
		refresh=0.0
	if refresh<=0.0:
		refresh=.24
		for bulb in entries:
			bulb.visible=not inside and bulb.position.distance_squared_to(kit.player.position)<625
	if erratic and erratic.visible:
		var dip := maxf(0.0,1.0-absf(fmod(elapsed,9.7)-6.4)*3.0)
		erratic.light_energy=9.0-5.0*dip*dip
