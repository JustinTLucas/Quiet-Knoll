extends RefCounted

const RUBBER := "202023"
const GLASS := "23353b"
const METAL := "918e80"
const BUMPER := "464848"
const LAMP := "ded5ae"
const TAIL := "91332a"
const RUST := "794635"

static func build(lot:Node3D,x:float,z:float,tint:String) -> void:
	var p := Vector3(x,0,z)
	var wreck := x>=52
	var pickup := x==32 or x==41 or (wreck and int(x)%3==1 and z==-20)
	var van := x==-48 or x==29 or (wreck and z==-27)
	var broken := wreck or x==1.86 or x==-46
	var ajar := x==1.86 or x==-46
	var motel := absf(x)<7 and z< -2
	lot.box(p+Vector3.UP*.58,Vector3(1.89,.57,4.35),tint,5,true)
	lot.box(p+Vector3.UP*.275,Vector3(1.5,.21,3.87),RUBBER)
	lot.box(p+Vector3(0,.868,1.54),Vector3(1.83,.145,1.23),tint,5)
	lot.box(p+Vector3(0,.725,2.189),Vector3(.77,.18,.044),RUBBER,4)
	var high := 1.96 if van else (1.63 if pickup else 1.43)
	var front := 1.63 if van else 1.12
	var back := -2.1 if van else (-.52 if pickup else -1.44)
	var sill := .925 if not van else 1.11
	var center := (front+back)*.5
	# Keep the cabin inside the chassis footprint, but block sight through the roofline.
	lot._solid(p+Vector3(0,(high+.86)*.5,center),Vector3(1.68,high-.86,front-back-.37))
	lot.box(p+Vector3(0,(high+sill)*.5,center),Vector3(1.68,high-sill,front-back-.37),GLASS)
	lot.box(p+Vector3(0,high,center),Vector3(1.78,.13,front-back-.29),tint,5)
	lot.box(p+Vector3(0,(sill+.82)*.5,0),Vector3(1.85,sill-.82,4.12),tint,5)
	var wind := Vector3(0,(sill+high)*.5,front-.117)
	var slope := atan2(.42,high-sill)
	lot._draw_part(p+wind,Vector3(1.69,hypot_length(high-sill,.42),.09),GLASS,0,0,Basis(Vector3.RIGHT,-slope))
	if broken:
		var hit := p+wind+Vector3(.29,0,.079)
		for j in 7:
			var end := Vector3(.295*cos(j*.89),.225*sin(j*.89),0).rotated(Vector3.RIGHT,-slope)
			lot.line(hit,hit+end,.023,"aab8af")
		lot.box(hit,Vector3(.14,.106,.036),RUBBER)
	if pickup:
		lot.box(p+Vector3(0,.93,-1.32),Vector3(1.65,.082,1.56),RUBBER,4)
		lot.box(p+Vector3(0,1.036,-2.107),Vector3(1.88,.42,.15),tint,5)
		for j in 3: lot.box(p+Vector3(-.42+j*.31,1.056,-1.22),Vector3(.27,.14,1.47),"7d624a",4,false,j*.036)
	elif van:
		lot.box(p+Vector3(0,1.39,-2.06),Vector3(1.81,1.14,.17),tint,5)
		lot.box(p+Vector3(0,1.38,-2.16),Vector3(.04,1,.03),RUBBER)
		lot.box(p+Vector3(0,1.33,1.97),Vector3(1.77,.44,.31),tint,5)
	else:
		lot.box(p+Vector3(0,.89,-1.76),Vector3(1.84,.16,.84),tint,5)
		lot._draw_part(p+Vector3(0,1.17,-1.32),Vector3(1.66,.74,.089),GLASS,0,0,Basis(Vector3.RIGHT,.68))
	for s in [-1,1]:
		lot.box(p+Vector3(0,.411,s*2.19),Vector3(1.95,.168,.16),BUMPER)
		lot.box(p+Vector3(0,.538,s*2.25),Vector3(.46,.14,.032),LAMP,5)
		lot.box(p+Vector3(s*.905,.74,0),Vector3(.108,.055,4.18),BUMPER)
		lot.box(p+Vector3(s*.863,(high+sill)*.5,front-1.0),Vector3(.074,high-sill,.1),tint)
		lot.line(p+Vector3(s*.83,sill,front+.09),p+Vector3(s*.83,high,front-.32),.089,tint)
		if not motel: lot.box(p+Vector3(1.01*s,sill+.11,front-.23),Vector3(.24,.11,.16),tint)
		if pickup: lot.box(p+Vector3(.88*s,1.075,-1.3),Vector3(.135,.32,1.65),tint)
		if van:
			lot.box(p+Vector3(.855*s,1.487,-.802),Vector3(.092,.86,2.44),tint,5)
			lot.box(p+Vector3(.91*s,1.222,-.8),Vector3(.034,.117,2.42),LAMP,5)
			lot.box(p+Vector3(.41*s,1.61,-2.166),Vector3(.69,.53,.05),GLASS)
		for end in [-1,1]:
			var flat: bool = broken and s==1 and end==-1
			var radius := .295 if flat else .36
			var hub := p+Vector3(.939*s,radius,end*1.406)
			var axis := Basis(Vector3.FORWARD,PI/2)
			lot._draw_part(hub,Vector3(radius*2,.232,.72),RUBBER,0,1,axis)
			lot._draw_part(hub+Vector3(s*.126,0,0),Vector3(.4,.039,.4),RUST if broken else METAL,5,1,axis)
			lot._draw_part(hub+Vector3(s*.151,0,0),Vector3(.18,.029,.18),BUMPER,0,1,axis)
			if flat: lot.box(hub-Vector3.UP*.228,Vector3(.33,.112,.51),RUBBER)
			var light := p+Vector3(s*.65,.73,end*2.196)
			lot.box(light,Vector3(.51,.216,.057),LAMP if end==1 else TAIL)
			lot.box(light+Vector3(.21*s,0,.037*end),Vector3(.105,.193,.048),"ce7029")
			lot.box(p+Vector3(.963*s,.813,.42*end),Vector3(.038,.05,.199),METAL)
	if ajar:
		var hinge := p+Vector3(-.961,.65,.85)
		var open := Basis(Vector3.UP,1.02)
		var middle := hinge+open*Vector3(0,0,-.59)
		lot._draw_part(middle,Vector3(.1,.56,1.18),tint,5,0,open)
		lot._solid(middle,Vector3(.1,.56,1.18),open)
		lot._draw_part(middle+Vector3.UP*.51,Vector3(.054,.48,1.17),GLASS,0,0,open)
		lot._draw_part(middle+Vector3.UP*.78,Vector3(.073,.055,1.22),tint,0,0,open)
		lot.box(p+Vector3(-.96,.66,.275),Vector3(.03,.56,1.15),RUBBER)

static func hypot_length(h:float,d:float) -> float:
	return sqrt(h*h+d*d)
