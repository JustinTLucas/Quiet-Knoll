extends RefCounted

const DATA := {
	&"pills":["Painkillers",20,"A small amber bottle. A few tablets rattle inside."],
	&"first_aid":["First aid kit",50,"Gauze, antiseptic and a roll of medical tape."],
	&"emergency":["Emergency medical kit",100,"County rescue service. The seal is intact."]
}
# One supply per location. A room's main desk and its annexes are separate locations.
const CACHE := {
	"room1:1": &"pills", "room4:-1": &"pills", "six:-1": &"pills",
	"pharmacy:0": &"first_aid", "pharmacy:-1": &"emergency", "mart:0": &"pills",
	"garage:-1": &"first_aid", "school:0": &"first_aid", "sheriff:0": &"first_aid",
	"flats:1": &"pills", "pump:-1": &"emergency", "diner:-1": &"first_aid"
}

static func part(root:Node3D,p:Vector3,size:Vector3,color:String,round_piece:=false) -> void:
	var piece := MeshInstance3D.new()
	if round_piece:
		var bottle := CylinderMesh.new()
		bottle.top_radius=size.x*.5
		bottle.bottom_radius=bottle.top_radius
		bottle.height=size.y
		bottle.radial_segments=10
		bottle.rings=1
		piece.mesh=bottle
	else:
		var cube := BoxMesh.new()
		cube.size=size
		piece.mesh=cube
	var finish := StandardMaterial3D.new()
	finish.albedo_color=Color(color)
	finish.roughness=.85
	piece.material_override=finish
	piece.position=p
	root.add_child(piece)

static func model(id:StringName) -> Node3D:
	var root := Node3D.new()
	var paper := "e9dec1"
	var red := "ae3825"
	if id==&"pills":
		part(root,Vector3.ZERO,Vector3(.105,.16,0),"a34b17",true)
		part(root,Vector3.UP*.093,Vector3(.115,.037,0),paper,true)
		part(root,Vector3.ZERO,Vector3(.108,.098,0),paper,true)
		part(root,Vector3.UP*.034,Vector3(.11,.017,0),red,true)
		for i in 3: part(root,Vector3(0,.01-i*.014,.054),Vector3(.061,.006,.004),"443b31")
	else:
		var heavy := id==&"emergency"
		var body := "415548" if heavy else red
		part(root,Vector3.ZERO,Vector3(.31,.204,.14),body)
		part(root,Vector3.ZERO,Vector3(.316,.013,.145),"302e29")
		for s in [-1,1]:
			part(root,Vector3(.102*s,0,.077),Vector3(.033,.049,.013),"b29b70")
			part(root,Vector3(.061*s,.119,0),Vector3(.019,.04,.026),"2b302e")
			if heavy: part(root,Vector3(s*.138,0,0),Vector3(.023,.214,.148),"c59a54")
		part(root,Vector3(0,.14,0),Vector3(.14,.02,.026),"2b302e")
		part(root,Vector3(0,0,.078),Vector3(.125,.039,.009),paper)
		part(root,Vector3(0,0,.078),Vector3(.039,.125,.009),paper)
	return root
