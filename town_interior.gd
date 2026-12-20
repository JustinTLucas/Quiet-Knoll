extends "res://lake_road.gd"

# One off-street set is loaded at a time. Its camera is anchored above the entrance.
const Sites = preload("res://town_sites.gd")
const ORIGIN := Vector3(260,0,0)
const DESK := Vector3(0,0,-3.75)
const EXIT := Vector3(0,0,4.25)
const INK := "202526"
const IVORY := "cabc9b"
const RED := "79332c"
const GOLD := "cd9953"
var id: StringName
const Plans = preload("res://room_plans.gd")
var layout: Plans
var wing := 0
var cam := Camera3D.new()
var display_item: Node3D
var accent := GREEN

func _ready() -> void:
	set_process(false)
	position = ORIGIN
	add_child(solids)
	var data: Array = Sites.SITES[id]
	var plan: String = data[2]
	rng.seed = hash(id)
	accent = [GREEN,RED,"4c5867","725239"][rng.randi_range(0,3)]
	layout = Plans.new(self)
	if wing != 0:
		layout.side_space(layout.wings[wing])
		_bake()
		var side_offset := .0 if layout.width<3 else -wing*.64
		_anchor(Vector3(side_offset,minf(4.6,layout.depth+.8),layout.depth+.29))
		return
	var industrial := plan in ["garage","store","pump","hardware"]
	var home := plan in ["flat","room","chapel"]
	_shell(data[0],industrial,home)
	match plan:
		"room": _bedroom()
		"school", "flat": layout.corridor(plan=="school")
		"chapel": _assembly()
		"diner": _booths()
		"wash": _laundry()
		"office": _office()
		"garage", "pump", "store": _industrial(plan)
		_: _shelves(plan)
	layout.extras(plan)
	_counter(plan)
	_bake()
	_anchor(Vector3(0,4.62,5.36))

func _anchor(point:Vector3) -> void:
	cam.position=point
	cam.fov=80 if get_viewport().get_visible_rect().size.aspect()<0.8 else 68
	add_child(cam)
	cam.look_at(ORIGIN+Vector3(0,1,-1))

func _shell(title:String, industrial:bool, home:bool) -> void:
	var wall := "69675a" if industrial else ("88745d" if home else "878576")
	box(Vector3(0,-.13,0),Vector3(11,.26,12),"715143" if home else "706e65",4 if home else 2,true)
	box(Vector3(0,2.6,-5.67),Vector3(10.8,5.2,.25),wall,3 if industrial else 4,true)
	box(Vector3(0,5.36,0),Vector3(11,.22,12),IRON)
	_solid(Vector3(0,1,4.95),Vector3(11,2,.3))
	box(Vector3(0,.022,4.15),Vector3(2.4,.04,1.15),accent,5)
	var exit_label := Label3D.new()
	exit_label.position=Vector3(0,.06,4.09)
	exit_label.rotation.x=-PI/2
	exit_label.pixel_size=.007
	exit_label.font_size=54
	exit_label.text="E X I T"
	exit_label.modulate=Color(IVORY)
	add_child(exit_label)
	for s in [-1,1]:
		box(Vector3(5.2*s,2.6,0),Vector3(.25,5.2,12),wall,4,true)
		box(Vector3(5.01*s,.68,0),Vector3(.12,1.36,11.1),accent,4)
		box(Vector3(5*s,1.39,0),Vector3(.18,.08,11.1),IVORY)
		if layout.wings.has(s):
			layout.entrance(s)
			continue
		box(Vector3(3.24*s,2.2,-5.48),Vector3(2.32,2.5,.11),INK)
		for k in 8:
			box(Vector3(3.24*s,1.31+k*.28,-5.39),Vector3(2.22,.12,.12),"514b40",4)
		box(Vector3(s*3.24,2.27,-5.33),Vector3(.084,2.43,.12),WOOD)
		box(Vector3(3.5*s,3.89,-5.3),Vector3(2.54,.09,.18),"d1ba89" if home else "afc7c4",6)
	box(Vector3(0,2.66,-5.51),Vector3(3.8,.84,.14),accent)
	lettering(Vector3(0,2.67,-5.41),title.to_upper(),minf(.54,4.75/title.length()))
	var key_light := OmniLight3D.new()
	key_light.position=Vector3(-1,3.66,-2.4)
	key_light.light_color=Color("ffbf85" if home or id==&"diner" else "b5d8d2")
	key_light.light_energy=2.4
	key_light.omni_range=6.2
	add_child(key_light)
	if not home:
		var tube := MeshInstance3D.new()
		var casing := BoxMesh.new()
		casing.size = Vector3(2.9,.082,.16)
		var phosphor := StandardMaterial3D.new()
		phosphor.albedo_color = Color("415353")
		phosphor.emission_enabled = true
		phosphor.emission = Color("bddbcf")
		casing.material = phosphor
		tube.mesh = casing
		tube.position = Vector3(0,3.45,-5.24)
		add_child(tube)
		var wash := OmniLight3D.new()
		wash.position = Vector3(0,3.23,-4.78)
		wash.light_color = Color("b8d8ce")
		wash.omni_range = 4.6
		wash.light_energy = 1.85
		add_child(wash)
		var flutter := create_tween().set_loops()
		flutter.tween_interval(rng.randf_range(5.4,10.2))
		flutter.tween_property(wash,"light_energy",.6,.14)
		flutter.parallel().tween_property(phosphor,"emission_energy_multiplier",.18,.14)
		flutter.tween_property(wash,"light_energy",1.85,.34)
		flutter.parallel().tween_property(phosphor,"emission_energy_multiplier",1.0,.34)

func _counter(plan:String) -> void:
	box(Vector3(0,.47,-4.15),Vector3(2.63,.94,.84),WOOD if plan!="pump" else IRON,4,true)
	box(Vector3(0,.99,-4.15),Vector3(2.8,.12,1),INK)
	box(Vector3(0,.85,-3.717),Vector3(2.6,.06,.04),GOLD)
	for x in [-.9,.9]:
		box(Vector3(x,1.09,-4.3),Vector3(.42,.075,.38),accent,5)
		box(Vector3(x,1.15,-4.32),Vector3(.31,.045,.34),IVORY)
	if id==&"hardware":
		display_item = Node3D.new()
		add_child(display_item)
		for s in [-1,1]:
			for segment in [[Vector3(s*.23,1.09,-4.31),Vector3(0,1.09,-3.94),.066,RED],[Vector3(0,1.09,-3.94),Vector3(s*.1,1.09,-3.8),.082,CONCRETE]]:
				var part := MeshInstance3D.new()
				var bar := BoxMesh.new()
				bar.size = Vector3(segment[2],segment[2],segment[0].distance_to(segment[1]))
				var material := StandardMaterial3D.new()
				material.albedo_color = Color(segment[3])
				bar.material = material
				part.mesh = bar
				part.transform = Transform3D(Basis.looking_at(segment[1]-segment[0]),(segment[0]+segment[1])*.5)
				display_item.add_child(part)
	elif id==&"six" or id==&"video":
		box(Vector3(0,1.16,-4),Vector3(.6,.22,.34),IRON,4)
		for s in [-1,1]: drum(Vector3(s*.13,1.29,-4),.19,.04,IVORY)
		box(Vector3(.22,1.17,-3.82),Vector3(.05,.035,.02),"ff4636",6)
	elif id==&"pump":
		_draw_part(Vector3(0,1.55,-4.21),Vector3(.86,.21,.86),IVORY,0,1,Basis(Vector3.RIGHT,PI/2))
		line(Vector3(0,1.55,-4.09),Vector3(.22,1.8,-4.09),.038,RED)
	else:
		box(Vector3(0,1.069,-4),Vector3(.51,.026,.34),PAINT,0,false,.17)
		for i in 4: box(Vector3(0,1.087,-4.08+i*.055),Vector3(.33,.006,.017),WOOD)

func _bedroom() -> void:
	var s := -1 if id in [&"room1",&"room3",&"room5"] else 1
	var x := 3.36*s
	box(Vector3(x,.32,-1.28),Vector3(2.39,.64,3.56),WOOD,4,true)
	box(Vector3(x,.72,-1.28),Vector3(2.43,.22,3.61),IVORY)
	box(Vector3(x,.93,-3.14),Vector3(2.52,1.85,.16),WOOD,4)
	box(Vector3(x,.86,-.84),Vector3(2.46,.11,2.66),accent,5)
	for j in [-1,1]: box(Vector3(x+j*.57,.93,-2.55),Vector3(.95,.21,.53),PAINT)
	box(Vector3(0,.012,-.3),Vector3(3,.024,4.8),accent,5)
	for off in [-1.38,1.38]: box(Vector3(off,.03,-.3),Vector3(.06,.009,4.6),GOLD)
	box(Vector3(-x,.47,-2.38),Vector3(2.18,.94,1.1),WOOD,4,true)
	box(Vector3(-x,1.51,-2.38),Vector3(1.52,1.14,.94),INK)
	box(Vector3(-x-.1,1.51,-1.89),Vector3(1.12,.86,.07),"9abfc3" if id==&"six" else GLASS,6 if id==&"six" else 0)
	for j in 2: box(Vector3(-x+.59,1.41+j*.27,-1.88),Vector3(.12,.12,.1),IRON)
	box(Vector3(-x,.46,.58),Vector3(2.1,.92,1.3),accent,5,true)
	box(Vector3(-x,1,.04),Vector3(2.1,.87,.29),accent)
	if id==&"six":
		for k in 9: box(Vector3(sin(k*.75)*.27,.042,3.15-k*.71),Vector3(.14,.018,.3),"352720",0,false,k*.32)

func _assembly() -> void:
	for s in [-1,1]:
		for i in 3:
			var p := Vector3(s*2.95,.47,1.53-i*1.68)
			box(p,Vector3(2.94,.16,.65),WOOD,4,true)
			box(p+Vector3(0,.34,.29),Vector3(2.94,.72,.12),WOOD,4)
			for j in [-1,1]: box(p+Vector3(1.25*j,-.24,0),Vector3(.1,.47,.51),IRON)
	box(Vector3(0,3.64,-5.25),Vector3(.18,1.32,.17),GOLD)
	box(Vector3(0,3.9,-5.25),Vector3(.95,.14,.17),GOLD)
	box(Vector3(0,.017,-.52),Vector3(2.26,.034,6.9),RED,5)

func _booths() -> void:
	for s in [-1,1]:
		for k in 2:
			var p := Vector3(3.33*s,.76,1.34-3.14*k)
			box(p,Vector3(2,.1,.93),IVORY,2,true)
			drum(p-Vector3.UP*.39,.19,.77,IRON)
			for j in [-1,1]:
				box(p+Vector3(0,-.46,j*1.05),Vector3(2.35,.62,.73),RED,5,true)
				box(p+Vector3(0,.07,j*1.34),Vector3(2.35,1,.19),RED)
				drum(p+Vector3(.4*j,.075,0),.42,.034,PAINT)
				drum(p+Vector3(.7*j,.16,.15),.16,.21,IVORY)
			drum(p+Vector3.UP*.22,.11,.32,RED)
	if id==&"cafe":
		for j in 3: drum(Vector3(0,1.15+.17*j,-4.8),.8-j*.19,.17,PAINT)

func _laundry() -> void:
	for s in [-1,1]:
		for j in 5:
			var p := Vector3(s*4.21,.72,2.65-1.33*j)
			box(p,Vector3(1.38,1.44,1.26),"9daba0",2,true)
			for layer in 2:
				var dia := .87-layer*.18
				_draw_part(p+Vector3(-s*(.72+.04*layer),0,0),Vector3(dia,.1,dia),IRON if layer==0 else GLASS,0,1,Basis(Vector3.BACK,PI/2))
			box(p+Vector3(-s*.72,.55,0),Vector3(.08,.16,1.2),GREEN)
		box(Vector3(s*2,.49,-1.4),Vector3(.87,.98,3),WOOD,4,true)
		for j in 4: box(Vector3(s*2,1+j*.07,-1.85),Vector3(.61,.07,.8),IVORY if j%2 else GREEN)

func _shelves(plan:String) -> void:
	var colors := [RED,GOLD,GREEN,IVORY,"506282"]
	for s in [-1,1]:
		for k in 2:
			var x: float = s*(1.93+2.48*k)
			box(Vector3(x,.85,-.72),Vector3(.13,1.7,4.27),IRON,4)
			_solid(Vector3(x,.76,-.72),Vector3(.92,1.52,4.29))
			for j in 4:
				var y := .12+j*.46
				box(Vector3(x,y,-.72),Vector3(1,.085,4.27),WOOD)
				for i in 13:
					if rng.randf()<.31: continue
					var p := Vector3(x-.29*s,y+.21,-2.65+i*.32)
					var color: String = colors[rng.randi_range(0,4)]
					if id==&"pharmacy":
						drum(p,.16,.29,IVORY)
						drum(p+Vector3.UP*.16,.16,.05,color)
					elif plan=="hardware": drum(p,.28,.34,color,4)
					elif plan=="video":
						box(p,Vector3(.29,.34,.176),INK)
						box(p+Vector3(-.15*s,0,0),Vector3(.02,.23,.13),color)
					else: box(p,Vector3(.31,.34,.23),color,5)
	if id==&"pharmacy":
		box(Vector3(0,3.68,-5.37),Vector3(.22,1,.1),"56c37b",6)
		box(Vector3(0,3.68,-5.32),Vector3(1,.22,.1),"56c37b",6)

func _office() -> void:
	for s in [-1,1]:
		for j in 3:
			var p := Vector3(s*3.48,.47,1.67-j*1.97)
			box(p,Vector3(2.12,.94,1.05),WOOD,4,true)
			box(p+Vector3(0,.85,0),Vector3(.82,.73,.68),IVORY)
			box(p+Vector3(0,.85,.35),Vector3(.64,.49,.06),GLASS)
			box(p+Vector3(0,.53,.4),Vector3(.79,.07,.28),IRON)

func _industrial(plan:String) -> void:
	for s in [-1,1]:
		var x: float = 3.33*s
		if plan=="pump":
			drum(Vector3(x,1.68,-1.63),2.4,3.36,IRON,4)
			_solid(Vector3(x,1.68,-1.63),Vector3(2.38,3.36,2.38))
			for y in [.34,2.9]: drum(Vector3(x,y,-1.63),2.52,.14,RED)
			line(Vector3(x,2.9,-1.63),Vector3(x,2.9,2.5),.38,OXIDE_PIPE)
			drum(Vector3(x,1.45,2.5),.45,2.9,OXIDE_PIPE)
		elif plan=="garage" and s==1:
			car(x,-.42,"644033")
			for offset in [-1.32,1.32]: box(Vector3(x+offset,1.62,-.41),Vector3(.31,3.24,.52),RED,4,true)
		else:
			for j in 3:
				for k in range(1+rng.randi_range(0,2)):
					var p := Vector3(x,k*1.13+.56,.43-j*1.47)
					box(p,Vector3(2.08,1.1,1.38),WOOD,4,true)
					box(p+Vector3(0,.11,.7),Vector3(.56,.29,.036),PAINT,5)

const OXIDE_PIPE := "8a452e"
