extends Node3D

var stations := {}
var door: Node3D
var key: Node3D
var torch: Node3D
var indicator: Label3D
var lobby_camera: Camera3D
const WOOD := "563b31"
const STEEL := "263535"
const BRASS := "cd9950"
const PAPER := "efdcb0"

func piece(parent: Node3D, p: Vector3, size: Vector3, color: String, solid := false, glow := false) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	if glow:
		mat.emission_enabled = true
		mat.emission = Color(color)
		mat.emission_energy_multiplier = 1.8
	box.material = mat
	part.mesh = box
	part.position = p
	parent.add_child(part)
	if solid:
		var body := StaticBody3D.new()
		var collider := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collider.shape = shape
		body.add_child(collider)
		part.add_child(body)
	return part

func sign_text(p: Vector3, text: String, height: float, color := PAPER) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.outline_size = 0
	label.modulate = Color(color)
	label.position = p
	add_child(label)
	return label

func lamp(p: Vector3, radius: float, energy: float) -> void:
	var light := OmniLight3D.new()
	light.position = p
	light.omni_range = radius
	light.light_color = Color("ffbc72")
	light.light_energy = energy
	add_child(light)

static func item(id: StringName) -> Node3D:
	var root := Node3D.new()
	var parts: Array
	match id:
		&"key":
			parts = [[0,0,0,.25,.035,.03,BRASS],[-.15,0,0,.09,.12,.037,BRASS],[.1,-.032,0,.032,.065,.03,BRASS],[.045,-.032,0,.021,.065,.03,BRASS],[-.15,0,.02,.045,.064,.01,STEEL],[-.25,0,0,.11,.18,.022,"933e2c"]]
		&"torch":
			parts = [[0,0,0,.32,.086,.086,STEEL],[.13,0,0,.11,.14,.14,"434b48"],[.192,0,0,.018,.112,.112,PAPER],[-.157,0,0,.038,.095,.095,BRASS],[0,.05,0,.056,.021,.032,"bb472d"]]
		_:
			parts = [[0,0,0,.29,.36,.012,PAPER],[0,.1,.008,.22,.012,.006,WOOD]]
			for i in 5: parts.append([-.015,.05-i*.035,.01,.19,.006,.006,WOOD])
	for data in parts:
		var part := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(data[3],data[4],data[5])
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(data[6])
		mat.metallic = 0.35 if data[6] == BRASS else 0.0
		box.material = mat
		part.mesh = box
		part.position = Vector3(data[0],data[1],data[2])
		root.add_child(part)
	return root

func station(id: StringName, pos: Vector3, radius: float, inside := false) -> void:
	stations[id] = {"pos":pos,"radius":radius,"inside":inside}

func nearest(pos: Vector3, inside: bool) -> StringName:
	var best := &""
	var distance := INF
	for id in stations:
		var spot: Dictionary = stations[id]
		if spot.inside != inside: continue
		var d := pos.distance_to(spot.pos)
		if d < spot.radius and d < distance:
			best = id
			distance = d
	return best

func _ready() -> void:
	# The front desk closes off the old road. North is negative Z.
	piece(self,Vector3(0,2.1,-14.25),Vector3(14.1,4.2,.45),"55443e",true)
	piece(self,Vector3(0,3.41,-13.32),Vector3(14.1,.25,2.4),STEEL)
	piece(self,Vector3(0,3.4,-12.11),Vector3(14,.046,.026),"e39056",false,true)
	piece(self,Vector3(0,4.32,-13.87),Vector3(7.8,1.35,.3),"193132")
	sign_text(Vector3(0,4.34,-13.5),"PINE REST",.93,"ffda92")
	for side in [-1,1]:
		piece(self,Vector3(side*2.65,1.67,-13.93),Vector3(2.8,1.86,.18),"152323")
		for k in range(11):
			piece(self,Vector3(side*2.65,.89+k*.15,-13.821),Vector3(2.72,.055,.04),"735444")
		piece(self,Vector3(side*4.2,1.65,-12.35),Vector3(.18,3.3,.18),STEEL,true)
		piece(self,Vector3(side*.92,1.29,-13.87),Vector3(.13,2.58,.25),STEEL)
	piece(self,Vector3(0,2.85,-13.76),Vector3(2.7,.55,.22),STEEL)
	sign_text(Vector3(0,2.86,-13.63),"RECEPTION",.31)
	piece(self,Vector3(0,1.26,-13.98),Vector3(1.72,2.52,.06),"090c0c")
	door = Node3D.new()
	add_child(door)
	door.position = Vector3(-.85,0,-13.78)
	piece(door,Vector3(.85,1.26,0),Vector3(1.7,2.52,.12),"713931")
	piece(door,Vector3(.85,1.73,.07),Vector3(1.32,1.04,.04),"223435")
	piece(door,Vector3(1.5,1.04,.13),Vector3(.13,.28,.16),BRASS)
	indicator = sign_text(Vector3(0,1.71,-13.65),"CLOSED",.17,"eead79")
	lamp(Vector3(0,2.76,-12.8),4.5,2.3)
	station(&"door", Vector3(0,0,-13.58),2.4)
	# Red newspaper box and service entrance on opposite sides.
	piece(self,Vector3(-2.4,.61,-9.3),Vector3(.85,1.22,.65),"8b392e",true)
	piece(self,Vector3(-2.4,.82,-8.96),Vector3(.72,.47,.04),STEEL)
	piece(self,Vector3(-2.4,.83,-8.92),Vector3(.42,.34,.02),PAPER)
	sign_text(Vector3(-2.4,1.13,-8.95),"GAZETTE",.125)
	station(&"note",Vector3(-2.4,0,-9.3),2.15)
	piece(self,Vector3(5.5,1.2,-13.88),Vector3(1.64,2.4,.22),"334c49")
	sign_text(Vector3(5.5,2.67,-13.78),"MAINTENANCE",.2)
	piece(self,Vector3(5.5,.72,-13.32),Vector3(1.4,.12,.68),WOOD,true)
	key = item(&"key")
	add_child(key)
	key.position = Vector3(5.53,.91,-13.23)
	key.rotation.x = -0.52
	lamp(Vector3(5.5,1.88,-12.8),3,1.6)
	station(&"key",Vector3(5.5,0,-13.1),2.17)
	piece(self,Vector3(1.02,.44,-3.1),Vector3(.85,.88,.74),WOOD,true)
	piece(self,Vector3(1.02,.86,-3.1),Vector3(.9,.075,.78),STEEL)
	torch = item(&"torch")
	add_child(torch)
	torch.position = Vector3(1.02,.98,-3.1)
	torch.rotation.y = -.7
	lamp(Vector3(1.1,1.37,-3.0),2.2,1.7)
	station(&"torch",Vector3(1.02,0,-3.1),2.35)
	station(&"case",Vector3(-5.29,0,-2.02),1.86)
	station(&"six",Vector3(7.86,0,-20.2),1.65)
	lamp(Vector3(7.52,1.57,-21.38),2.55,2.1)
	_lobby()

func _lobby() -> void:
	piece(self,Vector3(0,1.9,-22),Vector3(10,3.8,.35),"41302a",true)
	piece(self,Vector3(0,3.9,-18.2),Vector3(10,.25,8),STEEL)
	piece(self,Vector3(0,.012,-18.2),Vector3(10,.024,8),"473b32")
	piece(self,Vector3(0,.032,-18.5),Vector3(3.3,.02,4.7),"69322c")
	for side in [-1,1]:
		piece(self,Vector3(4.7*side,1.9,-18.1),Vector3(.25,3.8,8),WOOD,true)
		piece(self,Vector3(1.6*side,.045,-18.5),Vector3(.038,.008,4.55),BRASS)
	piece(self,Vector3(0,.53,-20.5),Vector3(5.5,1.06,.94),WOOD,true)
	piece(self,Vector3(0,1.095,-20.5),Vector3(5.68,.08,1.08),STEEL)
	piece(self,Vector3(0,1.15,-20.3),Vector3(.61,.04,.35),PAPER)
	piece(self,Vector3(.96,1.46,-20.5),Vector3(.05,.72,.05),BRASS)
	piece(self,Vector3(.96,1.81,-20.5),Vector3(.46,.36,.46),"ffc67c",false,true)
	lamp(Vector3(.9,1.62,-20),4.8,2.5)
	sign_text(Vector3(0,2.6,-21.795),"P I N E   R E S T",.48)
	for k in 9:
		piece(self,Vector3((k-4)*.46,1.85,-21.77),Vector3(.42,.48,.08),STEEL)
		if k!=5: piece(self,Vector3((k-4)*.46,1.83,-21.7),Vector3(.08,.18,.07),BRASS)
	station(&"ledger",Vector3(0,0,-20),2.05,true)
	station(&"exit",Vector3(0,0,-14.6),2.4,true)
	lobby_camera = Camera3D.new()
	add_child(lobby_camera)
	lobby_camera.position = Vector3(0,3.52,-14.7)
	lobby_camera.fov = 72
	lobby_camera.look_at(Vector3(0,1,-19.2))

func open_door() -> void:
	indicator.hide()
	create_tween().tween_property(door,"rotation:y",-1.45,0.5).set_trans(Tween.TRANS_SINE)
