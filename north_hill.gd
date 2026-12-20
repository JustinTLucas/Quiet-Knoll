extends RefCounted

const IRON := "303839"
const WOOD := "664738"
const CREAM := "c6b78c"
const OXIDE := "874e3f"
const MOSS := "36564b"
var lot: Node3D

func build(district: Node3D) -> void:
	lot = district
	lot.box(Vector3(0,-.18,-170),Vector3(194,.36,116),"525544",7,true)
	for z in [-107,-148]:
		lot.road(0,z,172,true)
		for x in [-70,-51,-32,-14,6,26,45,64]:
			lot.streetlamp(x,z-4.55,1)
			lot.streetlamp(x+3,z+4.6,-1)
			lot.trash(x+1.36,z-4.8)
		for x in [-25,-11,11,25]:
			for i in 8: lot.box(Vector3(x,.022,z-3.15+.9*i),Vector3(2.25,.009,.45),CREAM,5)
		for s in [-1,1]:
			var post := Vector3(s*22.72,0,z-4.82)
			lot.drum(post+Vector3.UP*1.65,.09,3.3,IRON)
			lot.box(post+Vector3.UP*3.1,Vector3(2.42,.5,.14),MOSS)
			lot.lettering(post+Vector3(0,3.1,.08),"MAIN ST" if z==-107 else "ASH ST",.31)
	for s in [-1,1]:
		lot.road(s*18,-115,66,false)
		for z in [-88,-98,-121,-137]: lot.streetlamp(s*22.68,z,-s)
		lot.box(Vector3(s*87,1.1,-161),Vector3(.8,2.2,114),WOOD,4,true)
		for z in range(-220,-105,3): lot.pine(s*lot.rng.randf_range(88,95),z,lot.rng.randf_range(10,21),false)
		for z in range(-201,-154,12):
			lot.streetlamp(4.52*s,z,-s)
			lot.pine(s*lot.rng.randf_range(19,26),z,14)
		for z in [-107,-148]:
			for i in range(-4,5): lot.box(Vector3(81*s,.63,z+i*1.15),Vector3(1.22,1.26,1.13),"726c5e",2,true)
		for i in 68:
			var z: float = lot.rng.randf_range(-213,-74)
			var x: float = lot.rng.randf_range(28 if z< -176 else 67,85)
			if absf(z+107)>7 and absf(z+148)>7: lot.pine(x*s,z,lot.rng.randf_range(6,16))
	lot.road(0,-178,60,false)
	for x in range(-90,91,3): lot.pine(x,lot.rng.randf_range(-224,-217),lot.rng.randf_range(11,21),false)
	lot.box(Vector3(0,1.1,-216),Vector3(175,2.2,.8),WOOD,4,true)
	# Main Street shops face south. Leave a service route behind them.
	for shop in [[-39,19,"HEARTH   BAKERY",OXIDE,"6f342e"],[-6,11,"PHARMACY","a89d84",MOSS],[6,11,"REWIND  VIDEO",OXIDE,"333651"],[34,17,"BELL'S   GROCERY",OXIDE,MOSS],[55,18,"HARDWARE","746c60","7a3327"]]:
		lot.storefront(shop[0],-94,shop[1],shop[2],shop[3],shop[4])
		for i in [-1,1]:
			var side_x: float = shop[0]+i*shop[1]*.37
			lot.box(Vector3(side_x,1.04,-93.25),Vector3(.45,2.08,.55),WOOD,4)
			lot.box(Vector3(side_x,2.12,-93.25),Vector3(.55,.1,.6),CREAM)
	lot.car(29,-97,OXIDE)
	lot.car(-46,-114,MOSS)
	lot.car(41,-154,"b5aa8c")
	lot.storefront(-38,-121,22,"KNOLL  COURT",OXIDE,IRON)
	lot.storefront(38,-121,20,"COUNTY   SHERIFF","8c8172",MOSS)
	lot.storefront(38,-162,32,"QUIET  KNOLL   SCHOOL","935740",IRON)
	for floor_id in range(2): _upper(-38,-121,22,4.64+floor_id*3.24)
	_upper(38,-162,32,4.64)
	_square()
	_churchyard()
	_tower()

func _upper(x:float,z:float,width:float,y:float) -> void:
	lot.box(Vector3(x,y+1.6,z-5),Vector3(width,3.2,10),OXIDE,3)
	lot.box(Vector3(x,y+3.22,z-5),Vector3(width+.5,.21,10.5),IRON)
	var count := int(width/3)
	for i in count:
		var wx := x-width*.5+(i+.5)*width/count
		lot.box(Vector3(wx,y+1.68,z+.08),Vector3(1.72,1.84,.14),"223136")
		lot.box(Vector3(wx,y+.72,z+.18),Vector3(1.93,.13,.4),CREAM,2)
		lot.box(Vector3(wx,y+1.68,z+.19),Vector3(.08,1.84,.1),WOOD)
		if i%4==1: lot.box(Vector3(wx,y+1,z+.27),Vector3(1.48,.28,.33),"756e5c",4)

func _square() -> void:
	lot.box(Vector3(0,.006,-127),Vector3(23,.012,27),"867f71",2)
	for s in [-1,1]:
		for z in [-118,-135]:
			lot.pine(9*s,z,9)
			lot.streetlamp(6.4*s,z,-s)
			lot.trash(7.38*s,z+1.4)
			lot.box(Vector3(s*5,.45,z),Vector3(2.1,.15,.6),WOOD,4,true)
			lot.box(Vector3(s*5,.84,z-.3),Vector3(2.1,.61,.1),WOOD,4)
			for off in [-.83,.83]: lot.box(Vector3(5*s+off,.2,z),Vector3(.1,.4,.49),IRON)
	for row in [[.2,5.6,.4,"736859"],[.49,4.65,.18,"333f3e"],[1,1.1,1.32,"625c51"],[1.78,2.55,.23,"807866"],[2.27,.61,.89,MOSS],[2.75,1.5,.19,"807866"]]:
		lot.drum(Vector3(0,row[0],-127),row[1],row[2],row[3])
	lot._solid(Vector3(0,.34,-127),Vector3(4.9,.68,4.9))
	lot._solid(Vector3(0,1.47,-127),Vector3(1.3,2.94,1.3))
	lot.lettering(Vector3(0,1.13,-126.425),"1968",.22)

func _churchyard() -> void:
	lot.box(Vector3(-38,3.25,-172),Vector3(13,6.5,20),"94806a",4,true)
	for s in [-1,1]:
		lot._draw_part(Vector3(-38+s*3.47,8.04,-172),Vector3(8.4,.39,21),IRON,4,0,Basis(Vector3.BACK,-s*.48))
		lot.box(Vector3(-38+3.75*s,3.45,-161.88),Vector3(1.6,3.4,.18),"293339")
		lot.box(Vector3(-38+3.75*s,3.45,-161.7),Vector3(.14,3.4,.14),WOOD)
	lot.box(Vector3(-38,5.95,-163.7),Vector3(4,11.9,3.64),"96816c",4)
	lot.box(Vector3(-38,1.55,-161.79),Vector3(2.2,3.1,.22),WOOD,4)
	lot.box(Vector3(-38,9.98,-161.78),Vector3(2.6,2.24,.19),IRON,4)
	lot._draw_part(Vector3(-38,14,-163.7),Vector3(6,4.4,6),IRON,0,2)
	lot.box(Vector3(-38,16.34,-163.7),Vector3(.18,2.65,.18),CREAM)
	lot.box(Vector3(-38,16.65,-163.7),Vector3(1.51,.16,.18),CREAM)
	lot.lettering(Vector3(-38,4.34,-161.74),"ST. ALDER",.49)
	for i in 6:
		for j in 6:
			var p := Vector3(-25+i*2.89,.47,-162-j*3.8)
			lot.box(p,Vector3(.74,.94,.22),"77776b",2,true)
			lot.box(p+Vector3(0,-.36,.12),Vector3(1.04,.22,.56),"5b584d",2)
			if (i+j)%3==0:
				lot.box(p+Vector3.UP*.59,Vector3(.12,.79,.12),CREAM)
				lot.box(p+Vector3.UP*.68,Vector3(.51,.12,.12),CREAM)
	for x in [-28,-7]:
		lot.box(Vector3(x,.68,-172),Vector3(.12,1.36,24),IRON,4,true)
		lot.pine(x,-158,13)

func _tower() -> void:
	lot.storefront(11,-203,10,"PUMP   02","665948",IRON,4)
	for x in [-3,3]:
		for z in [-211,-205]:
			lot.box(Vector3(x,7,z),Vector3(.38,14,.38),IRON,0,true)
			for y in [0,6]: lot.line(Vector3(x,y,z),Vector3(-x,y+6,z),.15,OXIDE)
	lot.drum(Vector3(0,14,-208),10,.6,IRON)
	lot.drum(Vector3(0,17.2,-208),9.1,6.3,"835448",4)
	for y in [14.6,19.9]: lot.drum(Vector3(0,y,-208),9.38,.38,CREAM)
	lot._draw_part(Vector3(0,21.54,-208),Vector3(10.4,2.6,10.4),IRON,0,2)
	lot.lettering(Vector3(0,17,-203.37),"K N O L L",1.19)
	lot.drum(Vector3(0,22.96,-208),.36,.47,"f23821",6)
