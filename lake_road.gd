extends Node3D

# Lake Road runs east-west at Z -36. Shapes share a mesh per 24 m block.
const IRON := "303b3b"
const RUST := "804737"
const GLASS := "1d2d31"
const PAINT := "e2cd9b"
const WOOD := "695043"
const AMBER := "ffa54b"
const GREEN := "365b52"
const ROAD := "474749"
const CONCRETE := "898779"
const SURFACE = preload("res://district.gdshader")
var rng := RandomNumberGenerator.new()
var batches := {}
var lamps: Array[OmniLight3D] = []
var solids := StaticBody3D.new()
var clock := 0.0
var map_pickup: Node3D
var bin_count := 0

func _solid(p: Vector3, size: Vector3, axes := Basis.IDENTITY) -> void:
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.transform = Transform3D(axes,p)
	solids.add_child(col)

func _draw_part(p: Vector3, size: Vector3, tint: String, style := 0, shape := 0, axes := Basis.IDENTITY) -> void:
	var cell := Vector3i(floori(p.x/24),shape,floori(p.z/24))
	if size.length()>30: cell.x = 999
	if not batches.has(cell): batches[cell] = []
	batches[cell].append([Transform3D(axes*Basis.from_scale(size),p), Color(tint).srgb_to_linear(), Color(style*.1,0,0)])

func box(p: Vector3, size: Vector3, tint: String, style := 0, solid := false, yaw := 0.0) -> void:
	var axes := Basis(Vector3.UP,yaw)
	_draw_part(p,size,tint,style,0,axes)
	if solid: _solid(p,size,axes)

func drum(p: Vector3, diameter: float, h: float, tint: String, style := 0) -> void:
	_draw_part(p,Vector3(diameter,h,diameter),tint,style,1)

func line(a: Vector3,b: Vector3,width: float,tint: String) -> void:
	var up := Vector3.UP if absf((a-b).normalized().y)<.98 else Vector3.RIGHT
	_draw_part((a+b)*.5,Vector3(width,width,a.distance_to(b)),tint,0,0,Basis.looking_at(b-a,up))

func _bake() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE
	var cube := BoxMesh.new()
	var tube := CylinderMesh.new()
	tube.height=1
	tube.radial_segments=10
	tube.rings=0
	var cone := CylinderMesh.new()
	cone.top_radius=0
	cone.height=1
	cone.radial_segments=7
	cone.rings=0
	var shapes := [cube,tube,cone]
	for cell in batches:
		var batch: Array = batches[cell]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.use_custom_data = true
		multi.mesh = shapes[cell.y]
		multi.instance_count = batch.size()
		# Keep culling origins in each block, not at the centre of the town.
		var origin := Vector3(cell.x*24+12,0,cell.z*24+12) if cell.x!=999 else Vector3.ZERO
		for i in batch.size():
			var pose: Transform3D = batch[i][0]
			pose.origin -= origin
			multi.set_instance_transform(i,pose)
			multi.set_instance_color(i,batch[i][1])
			multi.set_instance_custom_data(i,batch[i][2])
		var node := MultiMeshInstance3D.new()
		node.position = origin
		if cell.x!=999: node.visibility_range_end = 86.0
		node.multimesh = multi
		node.material_override = mat
		add_child(node)
	batches.clear()

func lettering(p: Vector3, words: String, h: float, color := PAINT, yaw := 0.0) -> void:
	var label := Label3D.new()
	label.text=words
	label.font_size=64
	label.pixel_size=h/64.0
	label.modulate=Color(color)
	label.outline_size=0
	label.position=p
	label.rotation.y=yaw
	label.visibility_range_end=56
	add_child(label)

func streetlamp(x: float,z: float,side: int) -> void:
	var base := Vector3(x,0,z)
	var tip := base+Vector3(side*1.15,5.45,0)
	drum(base+Vector3.UP*.35,.36,.7,IRON)
	drum(base+Vector3.UP*2.83,.14,5.3,"4c5048")
	drum(base+Vector3.UP*.76,.25,.12,WOOD)
	line(base+Vector3.UP*5.38,tip,.12,IRON)
	line(base+Vector3.UP*4.78,tip-Vector3(.28*side,.03,0),.07,IRON)
	box(tip,Vector3(.94,.19,.4),IRON)
	box(tip-Vector3.UP*.14,Vector3(.75,.11,.33),"ffbd63",6)
	_solid(base+Vector3.UP*2.5,Vector3(.28,5,.28))
	var light := OmniLight3D.new()
	light.position=tip-Vector3.UP*.37
	light.light_color=Color("ffad60")
	light.light_energy=9.0
	light.omni_range=8.3
	light.omni_attenuation=.96
	light.hide()
	add_child(light)
	lamps.append(light)

func trash(x: float,z: float) -> void:
	bin_count+=1
	var p := Vector3(x,0,z)
	var steel := "67766d" if bin_count%2 else "475b51"
	drum(p+Vector3.UP*.48,.57,.91,steel,4)
	for y in [.09,.77,.93]: drum(p+Vector3.UP*y,.62,.056,IRON)
	drum(p+Vector3.UP*.98,.64,.065,steel)
	box(p+Vector3.UP*1.04,Vector3(.18,.065,.065),IRON)
	for i in [-1,1]: box(p+Vector3(i*.301,.71,0),Vector3(.074,.12,.16),IRON)
	_solid(p+Vector3.UP*.5,Vector3(.57,1,.57))
	for k in 4:
		box(p+Vector3(rng.randf_range(-.85,.85),.122,rng.randf_range(-.65,.65)) if z>0 or absf(z+36)<6 or absf(z+107)<6 or absf(z+148)<6 else p+Vector3(rng.randf_range(-.85,.85),.064,rng.randf_range(-.65,.65)),Vector3(.16,.006,.10),"ad9f80",5,false,rng.randf_range(-2,2))

func road(x: float,z: float,span: float,horizontal: bool) -> void:
	var along := Vector3.RIGHT if horizontal else Vector3.BACK
	var across := Vector3.BACK if horizontal else Vector3.RIGHT
	var p := Vector3(x,0,z)
	box(p+Vector3.UP*.004,along*span+across*7.6+Vector3.UP*.008,ROAD,1)
	for i in range(2,int(span)-1,5):
		var here := p+along*(i-span*.5)
		if horizontal and (absf(absf(here.x)-18)<5 or absf(here.x)<4): continue
		for s in [-1,1]:
			box(here+across*.12*s+Vector3.UP*.016,along*2.75+across*.084+Vector3.UP*.008,"dcb04f",5)
	var run_start := -1
	for i in range(1,int(span)+2,2):
		var here := p+along*(i-span*.5)
		var gap := absf(absf(here.x)-18)<5.8 or absf(here.x)<5.8
		if not horizontal: gap = absf(here.z+36)<5.8 or absf(here.z-5)<5.8 or absf(here.z+107)<5.8 or absf(here.z+148)<5.8
		if gap or i>=span:
			if run_start>=0:
				for s in [-1,1]: _walkway(p+along*((run_start+i)*.5-1-span*.5)+across*4.82*s,along,across,i-run_start)
				run_start=-1
			continue
		if run_start<0: run_start=i
		for s in [-1,1]:
			box(here+across*4.82*s+Vector3.UP*.052,along*1.99+across*2+Vector3.UP*.102,CONCRETE,2)
			box(here+across*3.86*s+Vector3.UP*.055,along*1.99+across*.18+Vector3.UP*.11,"aaa597",2)
			box(here+across*3.76*s+Vector3.UP*.036,along*1.99+across*.06+Vector3.UP*.064,"625f54",2)

func _walkway(center: Vector3, along: Vector3, across: Vector3, length: float) -> void:
	# One low, bevelled hull per continuous pavement run. No vertical lip to snag Evan.
	var points := PackedVector3Array()
	for a in [-1,1]:
		for b in [-1,1]:
			points.append(along*a*(length*.5+.14)+across*b*1.17-Vector3.UP*.025)
			points.append(along*a*(length*.5-.08)+across*b*.92+Vector3.UP*.105)
	var hull := ConvexPolygonShape3D.new()
	hull.points = points
	var col := CollisionShape3D.new()
	col.shape = hull
	col.position = center
	solids.add_child(col)

func storefront(x: float,z: float,width: float,title: String,wall: String,trim: String,style := 3) -> void:
	box(Vector3(x,2.26,z-5),Vector3(width,4.52,10),wall,style,true)
	box(Vector3(x,4.55,z-5),Vector3(width+.44,.26,10.54),IRON)
	box(Vector3(x,3.67,z+.1),Vector3(width-.16,1.22,.26),trim)
	lettering(Vector3(x,3.68,z+.245),title,minf(.82,width/(title.length()*.82)))
	box(Vector3(x,2.92,z+.45),Vector3(width+.18,.19,1.06),trim)
	box(Vector3(x,2.83,z+.97),Vector3(width+.18,.085,.08),PAINT,5)
	box(Vector3(x,1.23,z+.075),Vector3(1.46,2.46,.18),trim)
	box(Vector3(x,1.59,z+.18),Vector3(1.18,1.44,.055),GLASS)
	box(Vector3(x+.5,1.1,z+.24),Vector3(.08,.32,.1),PAINT)
	for s in [-1,1]:
		var wx: float = x+s*(width*.25+.29)
		box(Vector3(wx,1.61,z+.06),Vector3(width*.5-1.54,1.86,.16),GLASS)
		box(Vector3(wx,.61,z+.16),Vector3(width*.5-1.35,.15,.35),trim)
		for k in [-1,0,1]: box(Vector3(wx+k*(width*.5-1.62)/3,1.61,z+.16),Vector3(.066,1.88,.08),trim)
		if s==1: line(Vector3(wx-width*.13,1.1,z+.28),Vector3(wx+width*.13,2.22,z+.28),.19,WOOD)
	trash(x-width*.44,z+1.4)
	preload("res://shopfront.gd").decorate(self,x,z,width,title,trim)

func car(x: float,z: float,tint: String) -> void:
	preload("res://parked_vehicle.gd").build(self,x,z,tint)

func pine(x: float,z: float,h: float,solid := true) -> void:
	var base := Vector3(x,0,z)
	drum(base+Vector3.UP*h*.28,.41,h*.56,WOOD,4)
	for i in 3:
		var width := h*(.46-i*.073)
		_draw_part(base+Vector3.UP*h*(.41+i*.18),Vector3(width,h*.51,width),["243c34","304838","405447"][i],7,2,Basis(Vector3.UP,rng.randf()*PI))
	if solid: _solid(base+Vector3.UP*1.8,Vector3(.42,3.6,.42))

func _ready() -> void:
	rng.seed=1987
	add_child(solids)
	box(Vector3(0,-.18,-24),Vector3(194,.36,176),"535747",7,true)
	road(0,-36,178,true)
	road(0,5,156,true)
	road(0,30,50,false)
	for s in [-1,1]: road(s*18,-36,92,false)
	for x in [-25,-11,11,25]:
		for i in 8: box(Vector3(x,.022,-39.15+.9*i),Vector3(2.25,.009,.45),PAINT,5)
	for z in [-36,5]:
		for x in [-70,-51,-32,-14,6,26,45,64]:
			streetlamp(x,z-4.52,1)
			streetlamp(x+3,z+4.65,-1)
			trash(x+1,z-4.94)
	for z in [15,32,48]:
		streetlamp(-4.55,z,1)
		trash(4.7,z-1)
	for s in [-1,1]:
		for z in [-74,-57,-24,-6]: streetlamp(18*s+4.57*s,z,-s)
	_motel_lot()
	preload("res://pine_rest_details.gd").new().build(self)
	_shops()
	_edges()
	preload("res://north_hill.gd").new().build(self)
	preload("res://roadside.gd").new(self).build()
	_bake()
	_update_lamps()

func _motel_lot() -> void:
	box(Vector3(0,.006,-12.75),Vector3(24,.012,27.5),"4c4946",1)
	box(Vector3(0,1.77,-22.42),Vector3(14,3.54,.69),RUST,3,true)
	for s in [-1,1]:
		box(Vector3(s*5.96,1.84,-18.25),Vector3(2.12,3.68,7.5),"895747",3,true)
		box(Vector3(s*2.66,1.65,-14.005),Vector3(3.34,3.3,.066),"845447",3)
		streetlamp(s*3.88,-5.8,-s)
		trash(s*3.92,-4.68)
		for i in 4:
			box(Vector3(s*6.6,.025,-1.5-i*2.75),Vector3(4.75,.009,.085),PAINT,5)
		for i in 3:
			var z := -12.0-i*4.1
			box(Vector3(s*10.52,1.74,z),Vector3(4.6,3.48,4.08),"874e3e",3,true)
			box(Vector3(s*10.35,3.53,z),Vector3(5.46,.22,4.11),IRON)
			box(Vector3(s*8.18,1.18,z),Vector3(.13,2.36,1.22),GREEN)
			if s != 1 or i != 2:
				lettering(Vector3(s*8.1,1.65,z),"0%d"%(i+1 if s<0 else i+4),.22,PAINT,-s*PI/2)
			box(Vector3(s*8.17,2.68,z),Vector3(.21,.15,.34),AMBER,6)
	car(-6.7,-3.04,"764235")
	car(6.55,-7.95,"496264")
	box(Vector3(-7.4,2.75,-.63),Vector3(.22,5.5,.22),IRON,0,true)
	box(Vector3(-7.4,5,-.63),Vector3(3.76,2,.3),GREEN)
	lettering(Vector3(-7.4,5.31,-.46),"MOTEL",.8)
	lettering(Vector3(-7.4,4.53,-.46),"NO VACANCY",.34,AMBER)

func _shops() -> void:
	box(Vector3(-39,.005,-18),Vector3(29,.01,31),ROAD,1)
	storefront(-38,-20,18,"CEDAR   •   MINI MART","9c876c",GREEN)
	box(Vector3(-38,4.15,-11),Vector3(18,.64,8),RUST,4)
	box(Vector3(-38,3.95,-11),Vector3(18.1,.15,8.12),PAINT)
	lettering(Vector3(-38,4.18,-6.63),"N O R T H S T A R     F U E L",.44)
	for x in [-43,-33]:
		box(Vector3(x,2,-11),Vector3(.28,4,.38),IRON,0,true)
		for z in [-9.7,-12.3]:
			box(Vector3(x,.62,z),Vector3(.86,1.24,.62),RUST,0,true)
			box(Vector3(x,1.39,z),Vector3(.94,.7,.69),PAINT)
			box(Vector3(x,1.5,z+.35),Vector3(.68,.32,.04),GLASS)
			lettering(Vector3(x,1.5,z+.38),"1.29",.21)
	map_pickup = preload("res://motel.gd").item(&"map")
	add_child(map_pickup)
	map_pickup.position=Vector3(-38,1.25,-19.7)
	lettering(Vector3(-38,1.88,-19.75),"FREE MAPS",.2)
	car(-48,-10,GREEN)
	storefront(37,-18,21,"HALE   AUTO   REPAIR","72665c",RUST,4)
	for x in [31,43]:
		box(Vector3(x,1.39,-17.62),Vector3(5.72,2.78,.13),"686761",4)
		for j in 9: box(Vector3(x,.3+j*.3,-17.54),Vector3(5.7,.022,.05),IRON)
	car(32,-12,"af945e")
	for x in range(52,77,6):
		for z in [-27,-20,-13]: car(x,z, [RUST,WOOD,GREEN][rng.randi_range(0,2)])
	for z in [-31,-8]:
		box(Vector3(64,1.11,z),Vector3(31,2.22,.15),"756354",4,true)
		box(Vector3(79,1.11,z-5 if z==-8 else z+5),Vector3(.2,2.22,10),WOOD,4,true)
	storefront(-37,-46,22,"LAKEVIEW   DINER","a6664f",RUST)
	storefront(0,-46,19,"SPIN   CYCLE   LAUNDRY","826650",GREEN)
	storefront(36,-46,19,"LOCK   &   STORE","79715e",IRON,4)
	box(Vector3(0,.006,-59.1),Vector3(107,.012,4.5),ROAD,1)
	for x in [-39,-4,35]:
		box(Vector3(x,2.8,-68),Vector3(19,5.6,11),WOOD,4,true)
		box(Vector3(x,1,-61.3),Vector3(2.6,2,1.52),GREEN,4,true)
		trash(x+2.2,-61.5)
		streetlamp(x-4,-56.6,1)
	for x in [-18,18]:
		box(Vector3(x+4.4,1.68,-40.9),Vector3(.095,3.36,.095),IRON)
		box(Vector3(x+4.4,3.1,-40.9),Vector3(2.45,.44,.12),GREEN)
		lettering(Vector3(x+4.4,3.1,-40.83),"LAKE RD",.3)
		car(x+2.41,-67,WOOD)

func _edges() -> void:
	car(1.86,34,"8a8880")
	for z in range(-78,49,18):
		var x := -24.6 if z<6 else -6.8
		drum(Vector3(x,4.45,z),.25,8.9,WOOD,4)
		_solid(Vector3(x,2,z),Vector3(.27,4,.27))
		box(Vector3(x,8.42,z),Vector3(2.3,.16,.15),WOOD)
		if z>28: continue
		for s in [-1,1]:
			var next_x := -24.6 if z+18<6 else -6.8
			var last := Vector3(x+s,8.5,z)
			for k in range(1,7):
				var f := k/6.0
				var point := Vector3(lerpf(x,next_x,f)+s,8.5-sin(f*PI)*.95,z+18*f)
				line(last,point,.045,IRON)
				last=point
	for i in 180:
		var x := rng.randf_range(-84,84)
		var z := rng.randf_range(-98,52)
		if (z>13 and absf(x)>7) or (absf(x)>54 and z< -43) or (x< -56 and z> -29 and z< -2): pine(x,z,rng.randf_range(6,14))
	for s in [-1,1]:
		for z in range(-106,61,3): pine(s*rng.randf_range(88,95),z,rng.randf_range(10,23),false)
		if s>0:
			for x in range(-90,91,3): pine(x,-24+rng.randf_range(79,85),rng.randf_range(10,23),false)
		box(Vector3(s*87,1.1,-24),Vector3(.8,2.2,160),WOOD,4,true)
	box(Vector3(0,1.1,54),Vector3(175,2.2,.8),WOOD,4,true)
	for p in [Vector3(0,0,49),Vector3(83,0,-36),Vector3(-83,0,-36)]:
		var horizontal: bool = absf(p.x)<50
		var axis := Vector3.RIGHT if horizontal else Vector3.BACK
		for j in range(-4,5):
			var slot: Vector3 = p+axis*j*1.24
			box(slot+Vector3.UP*.64,Vector3(1.34,1.28,1.3),"5c574f",2,true,rng.randf_range(-.2,.2))
			box(slot+Vector3.UP*1.32,Vector3(.32,.13,.32),AMBER,6)

func _update_lamps() -> void:
	var player := get_parent().get_node("Player") as Node3D
	for light in lamps: light.visible = light.global_position.distance_squared_to(player.global_position)<22.0*22.0

func _process(delta: float) -> void:
	clock-=delta
	if clock<=0:
		clock=.35
		_update_lamps()
