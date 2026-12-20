extends RefCounted

# Left/right rear doors. The primary room is always the route back to the street.
const ROOMS := {
	&"school":["Class 2B","Art room"], &"flats":["Unit 1A","Unit 1B"],
	&"sheriff":["Holding cells","Evidence"], &"diner":["Kitchen","Pantry"],
	&"cafe":["Bakehouse"], &"chapel":["Vestry"], &"wash":["Boiler room"],
	&"garage":["Workshop"], &"pump":["Control room"], &"storage":["Unit 12"],
	&"mart":["Cold room"], &"grocer":["Stockroom","Cold room"],
	&"pharmacy":["Dispensary"], &"video":["Screening"], &"hardware":["Tool cage"]
}
const NOTES := {
	"Bathroom": ["Mirror", "Someone wiped a circle in the condensation. The glass is cold."],
	"Class 2B": ["Roll call", "Twenty desks on the seating chart. Twenty-one names. The last name has been rubbed out."],
	"Art room": ["Charcoal sketch", "The children drew the school from above. Fish are swimming through the hall."],
	"Unit 1A": ["Family portrait", "A couple standing by the old bridge. On the back: ‘The last dry Sunday.’"],
	"Unit 1B": ["Moving boxes", "Every box is marked KEEP UPSTAIRS. There isn’t a second floor in this unit."],
	"Holding cells": ["Booking slip", "Released at 11:57 PM. Under destination, someone wrote ‘home’ six times."],
	"Evidence": ["Sealed bag", "Six wet brass keys. Each is stamped 06."],
	"Kitchen": ["Last order", "Two coffees, one black. Send them to Pine Rest. Don’t knock."],
	"Pantry": ["Chalk marks", "The lowest shelf is stained dark. All the tins above it are still clean."],
	"Bakehouse": ["Proofing timer", "The dial has been jammed at three minutes to midnight."],
	"Vestry": ["Bell rope", "The frayed end smells of lake mud. There’s a knot for every house on the old road."],
	"Boiler room": ["Intake filter", "Pine needles and strands of blue wool are caught in the mesh."],
	"Workshop": ["Bench vise", "A key blank is clamped in the jaws. Someone was making copies."],
	"Control room": ["Shift log", "11:57 — Reverse flow. 11:58 — Water climbing the service road. 11:59 — No reply from town."],
	"Unit 12": ["Shipment", "A crate of street signs. All the names are familiar, but they’re spelled backwards."],
	"Cold room": ["Frost", "A line of tiny handprints runs across the inside of the freezer glass."],
	"Stockroom": ["Returns", "A whole month of unopened milk bottles. Every cap is dated tomorrow."],
	"Dispensary": ["Prescription", "‘For recurring dreams of drowning.’ The patient’s address is beneath the reservoir."],
	"Screening": ["Paused tape", "That’s the motel parking lot. I can see my own back in the frame."],
	"Tool cage": ["Borrowers’ book", "The county borrowed a pump in 1968. The return date keeps changing."]
}
const WOOD := "674837"
const RUST := "804332"
const DARK := "23272a"
const IVORY := "d9cfad"
const GREEN := "3f6156"
const COLD := "71878a"
const GOLD := "c7934b"
var r: Node3D
var wings := {}
var width := 4.0
var depth := 4.5
var clue := Vector3.ZERO
var back := 0.0
var entry := 0.0

func _init(room: Node3D) -> void:
	r=room
	if str(r.id).begins_with("room") or r.id==&"six":
		var side := 1 if r.id in [&"room1",&"room3",&"room5"] else -1
		wings[side]="Bathroom"
	else:
		var names: Array = ROOMS.get(r.id,[])
		for i in names.size(): wings[2*i-1]=names[i]

func part(x:float,y:float,z:float,w:float,h:float,d:float,color:String,style:=0,solid:=false) -> void:
	r.box(Vector3(x,y,z),Vector3(w,h,d),color,style,solid)

func door_point(side:int) -> Vector3:
	return Vector3(side*3.24,0,-5.17)

func entrance(side:int) -> void:
	var x := side*3.24
	part(x,1.34,-5.408,1.96,2.68,.2,DARK)
	part(x,1.28,-5.286,1.65,2.55,.085,r.accent,4)
	for s in [-1,1]: part(x+s*.87,1.32,-5.21,.1,2.66,.17,IVORY,5)
	part(x,2.61,-5.2,1.88,.11,.17,IVORY)
	part(x,1.77,-5.19,1.46,.45,.045,DARK)
	r.lettering(Vector3(x,1.77,-5.155),str(wings[side]).to_upper(),.157,IVORY)
	part(x+.58,1.04,-5.14,.11,.27,.16,GOLD)
	part(x,.035,-5,1.67,.05,.43,GOLD,5)
	part(x,2.83,-5.27,.59,.104,.25,"ffe6a3",6)

func corridor(school:bool) -> void:
	for side in [-1,1]:
		var x:float=side*2.26
		part(x,2.3,.58,.27,4.6,6.8,"776f5d",4,true)
		part(x-side*.15,.77,.58,.06,1.54,6.8,r.accent,4)
		part(x-side*.19,1.55,.58,.11,.1,6.8,IVORY)
		for i in (10 if school else 3):
			var z:float = -2.24+i*(.621 if school else 2.34)
			if school:
				part(x-side*.29,1.1,z,.42,2.19,.59,GREEN if i%3 else COLD,0,true)
				for k in 4: part(x-side*.514,1.71+.067*k,z,.032,.025,.39,DARK)
				part(x-side*.54,1.02,z-.18,.1,.22,.049,IVORY)
			else:
				part(x-side*.22,1.22,z,.17,2.44,1.39,WOOD,4)
				part(x-side*.36,1.14,z+.45,.15,.12,.1,GOLD)
				part(x-side*.32,1.71,z,.04,.23,.41,GOLD)
				part(x-side*.34,.21,z,.09,.19,1.2,DARK)
		for i in 4: part(side*1.3,.023,-2+i*1.54,.068,.018,1.46,GOLD,5)
	part(0,.014,.3,2.83,.016,7.1,"645245" if not school else "77837a",2)
	for side in [-1,1]:
		part(side*1.63,1.04,-4.93,.14,2.08,.18,r.accent)
		part(side*1.63,2.21,-4.93,.26,.27,.26,"edb373",6)

func extras(plan:String) -> void:
	match plan:
		"room":
			var side: int=wings.keys()[0]
			var x := side*3.8
			for edge in [-1,1]: part(x+edge*.96,1.37,3.33,.105,2.74,1.12,WOOD,4,true)
			part(x,2.68,3.33,2.01,.11,1.12,WOOD)
			part(x,2.19,3.28,1.95,.04,.05,GOLD)
			for i in 4:
				part(x-.64+i*.31,1.54,3.29,.24,1.31,.41,[DARK,r.accent,RUST,WOOD][i],4)
			part(x,.28,3.38,1.7,.56,.88,WOOD,4,true)
			# Side wall projects into the bedroom to frame the washroom entrance.
			part(side*1.88,1.49,-4.92,.15,2.98,1.08,WOOD,4,true)
		"shop", "video", "hardware":
			for side in [-1,1]:
				var x:float=side*2.47
				part(x,.44,2.33,1.56,.88,1.79,r.accent,4,true)
				part(x,.94,2.33,1.65,.16,1.89,DARK)
				part(x,1.19,2.69,.77,.36,.55,IVORY)
				part(x,1.46,2.56,.62,.27,.26,DARK)
				part(x,1.46,2.706,.49,.13,.03,"61976e",6)
				for i in 4: part(x-.22+i*.15,1.386,2.84,.091,.025,.076,DARK)
				if r.id==&"grocer":
					part(x+side*.6,1.56,1.65,.055,1.42,.055,COLD)
					part(x+side*.6,2.38,1.65,.61,.49,.08,GREEN)
					r.lettering(Vector3(x+side*.6,2.39,1.7),"1" if side<0 else "2",.34,IVORY)
		"chapel":
			for side in [-1,1]:
				var x:float=side*3.73
				part(x,1.32,3.39,2.35,2.64,1.12,WOOD,4,true)
				part(x,1.22,3.98,1.6,2.42,.09,RUST,4)
				part(x,1.7,4.04,.64,.73,.06,DARK)
				for k in 5: part(x-.24+k*.12,1.7,4.09,.035,.71,.035,GOLD)
				part(x,2.69,3.39,2.48,.15,1.29,GOLD,5)
				for i in 3:
					r.drum(Vector3(side*(.62+i*.23),1.28,-4.01),.082,.46,IVORY)
					r.drum(Vector3(side*(.62+i*.23),1.54,-4.01),.047,.086,"ffc45e",6)
		"office":
			part(3.36,.57,2.95,3.27,1.14,.62,WOOD,4,true)
			for i in 13: part(1.87+.247*i,1.99,2.95,.042,1.74,.04,DARK)
			part(3.36,2.86,2.95,3.27,.12,.13,DARK)
		"garage":
			part(-3.6,.52,1.46,2.22,1.04,.91,RUST,4,true)
			for i in 5: part(-3.6,.18+.17*i,1.93,1.84,.051,.055,COLD)
		"diner":
			for side in [-1,1]:
				part(1.71*side,.6,2.89,.18,1.2,2.22,WOOD,4,true)
				part(1.71*side,1.26,2.89,.25,.12,2.22,IVORY)

func side_space(label:String) -> void:
	var warm := label in ["Bakehouse","Vestry","Unit 1A","Unit 1B","Screening"]
	match label:
		"Bathroom": width=2.08; depth=2.74
		"Vestry","Pantry","Dispensary","Tool cage","Unit 12","Evidence": width=2.84; depth=3.55
		"Holding cells","Unit 1A","Unit 1B": width=4.93; depth=4.08
		"Class 2B","Art room": width=4.77; depth=5.62
		"Kitchen","Bakehouse": width=3.94; depth=4.75
	back = -depth
	entry = depth-.44
	var finish := "7f857b" if not warm else "8a6b54"
	# Extend the floor below the fixed camera so steep pans never reveal the sky.
	part(0,-.13,1.6,width*2+.35,.26,depth*2+3.56,WOOD if warm else "787871",4 if warm else 2,true)
	part(0,2.5,back-.1,width*2+.42,5,.2,finish,4 if warm else 2,true)
	part(0,5.1,0,width*2+.5,.18,depth*2+.6,DARK)
	r._solid(Vector3(0,1,depth+.08),Vector3(width*2,2,.18))
	for s in [-1,1]:
		part(s*(width+.1),2.5,1.6,.2,5,depth*2+3.2,finish,4 if warm else 2,true)
		part(s*(width-.04),.51,0,.11,1.02,depth*2,r.accent,4)
		part(s*(width-.077),1.05,0,.16,.066,depth*2,IVORY)
	part(0,3.18,back+.12,minf(3,width*1.6),.71,.16,r.accent)
	r.lettering(Vector3(0,3.17,back+.219),label.to_upper(),.316,IVORY)
	part(0,.016,entry,1.98,.024,.84,r.accent,5)
	var exit_mark := Label3D.new()
	exit_mark.position=Vector3(0,.047,entry)
	exit_mark.rotation.x=-PI/2
	exit_mark.text="B A C K"
	exit_mark.font_size=54
	exit_mark.pixel_size=.006
	r.add_child(exit_mark)
	part(0,2.64,back+.24,1.37,.092,.18,"ffc787" if warm else "bef3e1",6)
	var glow := OmniLight3D.new()
	glow.position=Vector3(-.4,2.52,back+1.24)
	glow.light_color=Color("ffb87c" if warm else "aad8d2")
	glow.omni_range=depth+3.3
	glow.light_energy=2.13
	r.add_child(glow)
	clue=Vector3(0,0,back+.9)
	match label:
		"Bathroom": _bath()
		"Kitchen","Bakehouse": _kitchen(label=="Bakehouse")
		"Holding cells": _cells()
		"Unit 1A","Unit 1B": _unit(label=="Unit 1B")
		"Class 2B","Art room": _classroom(label=="Art room")
		"Control room","Boiler room","Workshop","Tool cage": _workshop(label)
		"Screening","Vestry": _parlor(label=="Screening")
		_: _stock(label)
	if label!="Bathroom":
		part(0,.49,back+.46,1.94,.98,.74,WOOD if warm else r.accent,4,true)
		part(0,1.026,back+.46,2.01,.095,.83,DARK)
		part(0,1.095,back+.55,.52,.022,.36,IVORY)
		for k in 4: part(0,1.113,back+.45+k*.062,.34,.008,.017,WOOD)

func _bath() -> void:
	part(0,.79,back+.39,1.37,1.01,.74,IVORY,0,true)
	part(0,1.31,back+.38,1.11,.035,.55,DARK)
	part(0,1.342,back+.38,.91,.034,.43,COLD)
	part(0,1.87,back+.069,1.43,1.31,.11,DARK)
	part(0,1.89,back+.134,1.29,1.13,.034,"82999b",5)
	for i in 3: r.line(Vector3(.18,1.98,back+.16),Vector3(-.53+i*.53,1.49,back+.16),.015,DARK)
	part(0,1.5,back+.22,.067,.37,.08,COLD)
	part(0,1.67,back+.34,.079,.072,.32,COLD)
	part(-1.48,.32,-.42,1.03,.64,2.49,IVORY,0,true)
	part(-1.48,.65,-.42,.83,.021,2.24,"3d5354")
	part(-.99,2.33,-.42,.04,.04,2.6,COLD)
	for i in 7: part(-1+.03*(i%2),1.49,.79-i*.13,.09,1.6,.133,GREEN,5)
	part(1.7,.59,-.57,.42,1.18,.77,IVORY,0,true)
	r.drum(Vector3(1.31,.29,-.57),.66,.57,IVORY)
	r.drum(Vector3(1.31,.589,-.57),.44,.026,DARK)
	r._solid(Vector3(1.35,.29,-.57),Vector3(.64,.58,.62))
	part(0,.013,.12,1.34,.025,1.06,r.accent,5)
	if r.id==&"six":
		for k in 5: part(.22*(-1 if k%2 else 1),.039,1.41-k*.56,.14,.012,.29,"422b24")

func _kitchen(bakery:bool) -> void:
	for s in [-1,1]:
		part(s*3.23,.5,-.69,1.28,1,6.81,COLD,4,true)
		part(s*3.23,1.03,-.69,1.39,.072,6.97,IVORY)
		for i in 5:
			var z := -3.14+i*1.16
			if s<0:
				r.drum(Vector3(s*3.21,1.095,z),.76,.067,DARK)
				r.drum(Vector3(s*3.21,1.171,z),.5,.13,GOLD if bakery else RUST)
			else:
				part(3.21,1.08,z,.82,.03,.88,DARK)
				for j in 3: r.drum(Vector3(3.27,1.12+j*.042,z),.63,.04,IVORY)
	part(-3.21,2.58,-.68,1.48,.38,5.82,IRON_HOOD,4)
	part(-3.27,3.29,-1.87,.89,1.18,.85,COLD)
	part(1.44,.51,.31,.97,1.02,3.12,WOOD,4,true)
	for i in 5: part(1.48,1.09,.89-i*.37,.45,.15,.24,IVORY if bakery else RUST)

const IRON_HOOD := "505b5c"

func _cells() -> void:
	for s in [-1,1]:
		for j in 2:
			var z := -2.04+j*3.92
			part(s*3.27,1.55,z-1.88,3.29,3.1,.16,COLD,2,true)
			part(s*3.27,1.55,z+1.88,3.29,3.1,.16,COLD,2,true)
			part(s*4.16,.41,z,1.14,.82,2.17,IVORY,5,true)
			part(s*4.16,.88,z-.73,.76,.14,.49,GREEN)
			var open:bool = s==1 and j==1
			for k in 18:
				if open and k in range(6,13): continue
				part(s*1.61,1.55,z-1.7+k*.2,.062,3.1,.06,DARK)
			for y in [2.43,3.08]: part(s*1.61,y,z,.16,.102,3.77,DARK)
			if open:
				for dir in [-1,1]: r._solid(Vector3(s*1.61,1.18,z+dir*1.32),Vector3(.11,2.36,1.16))
			else: r._solid(Vector3(s*1.61,1.18,z),Vector3(.11,2.36,3.74))

func _unit(abandoned:bool) -> void:
	var s := -1 if abandoned else 1
	part(s*2.15,1.72,-1.76,.17,3.44,4.29,WOOD,4,true)
	part(s*4.31,1.6,.36,1.27,3.2,.14,WOOD,4,true)
	part(s*3.56,.37,-1.95,2.12,.74,3,WOOD,4,true)
	part(s*3.56,.81,-1.95,2.18,.15,3.04,r.accent,5)
	part(s*3.56,.95,-3.03,1.72,.17,.64,IVORY)
	part(-s*4.11,.52,-1.47,1.46,1.04,4.35,WOOD,4,true)
	part(-s*4.11,1.1,-1.47,1.52,.113,4.43,COLD)
	part(-s*1.91,.59,1.6,2.41,1.18,1.27,r.accent,5,true)
	part(-s*1.91,1.22,1.1,2.4,.57,.23,r.accent)
	if abandoned:
		for k in 3: part(s*3.8,.38+.75*k,2.54,1.12,.74,.79,WOOD,4,true)
	else:
		part(-2.03,2,back+.16,1.6,1.93,.16,GOLD)
		part(-2.03,2,back+.27,1.4,1.73,.085,GREEN,5)

func _classroom(art:bool) -> void:
	part(0,2.01,back+.18,5.39,1.64,.1,GREEN)
	r.lettering(Vector3(0,2.22,back+.26),"THE LAKE" if art else "OCTOBER  1968",.39,IVORY)
	for s in [-1,1]:
		for i in (2 if art else 4):
			var z:float = -2.81+i*(3.2 if art else 1.68)
			var x:float = s*2.59
			part(x,.72,z,2.67,.13,1.42 if art else .82,WOOD,4,true)
			for off in [-1.07,1.07]: part(x+off,.34,z,.09,.68,.64,DARK)
			if art:
				for k in 3: part(x+.53*k-.53,.819,z,.39,.024,.63,[IVORY,GOLD,RUST][k])
			else:
				for off in [-.62,.62]:
					part(x+off,.31,z+.68,.45,.62,.39,COLD,4,true)
					part(x+off,.79,z+.86,.45,.51,.1,COLD)
					part(x+off,.813,z,.36,.034,.26,IVORY)

func _workshop(label:String) -> void:
	for s in [-1,1]:
		var x:float = s*3.22
		part(x,.47,-.57,1.4,.94,6.8,RUST,4,true)
		part(x,.99,-.57,1.47,.1,6.84,COLD)
		for i in 4:
			var z := -2.89+i*1.52
			if label=="Control room":
				part(x,1.54,z,1.11,1,1.31,DARK)
				for k in 4: part(s*2.65,1.56,z-.42+k*.24,.065,.28,.11,"61c597" if i!=3 else "d35534",6)
			elif label=="Boiler room":
				r.drum(Vector3(x,2.22,z),1.13,2.36,GREEN,4)
				r.drum(Vector3(x,3.78,z),.29,.78,RUST)
			else:
				part(x,1.14,z,.94,.17,.24,WOOD)
				part(x+.4,1.19,z,.25,.31,.55,DARK)
	if label=="Tool cage":
		for s in [-1,1]: part(s*2.33,1.18,2.53,2.83,2.36,.12,IRON_HOOD,9,true)

func _parlor(screening:bool) -> void:
	part(0,1.94,back+.211,3.31,1.68,.18,DARK,4)
	if screening:
		part(0,1.96,back+.316,3.1,1.48,.03,"7d9b9a",6)
		for i in 9: part(0,1.37+i*.147,back+.35,3.1,.024,.02,COLD)
	else:
		for i in 6: r.drum(Vector3(-.88+i*.35,1.89,back+.38),.046,1.42,GOLD)
	for s in [-1,1]:
		for i in 3:
			part(s*2.52,.39,-1.62+i*1.62,2.17,.78,.96,r.accent,5,true)
			part(s*2.52,.96,-1.2+i*1.62,2.18,.59,.13,r.accent)

func _stock(label:String) -> void:
	for s in [-1,1]:
		var x:float = s*(width-.68)
		part(x,1.22,0,1.05,2.44,depth*1.64,COLD if label=="Cold room" else WOOD,4,true)
		for j in 4:
			part(x-s*.55,.24+j*.54,0,.27,.086,depth*1.64,DARK)
			for k in 8:
				var z := (k-3.5)*depth*.19
				var tint:String = [RUST,IVORY,GREEN,GOLD][(k+j)%4]
				if label=="Cold room" or label=="Dispensary": r.drum(Vector3(x-s*.57,.46+j*.54,z),.19,.35,IVORY)
				else: part(x-s*.55,.46+j*.54,z,.23,.34,.37,tint,5)
