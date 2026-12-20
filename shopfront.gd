extends RefCounted

const EAVES := "393e3b"
const PUTTY := "b6ac8e"
const WOOD := "775437"
const IRON := "585c58"
const INK := "272526"
const RED := "993924"

static func decorate(lot:Node3D,x:float,z:float,width:float,title:String,trim:String) -> void:
	var tall := title.contains("SCHOOL") or title.contains("COURT")
	var roof := 4.67
	if tall: roof += 6.48 if title.contains("COURT") else 3.24
	var center := Vector3(x,0,z)
	var canopy := title.contains("DINER") or title.contains("BAKERY") or title.contains("GROCERY")
	lot.box(center+Vector3(0,roof,-.05),Vector3(width+.66,.29,.97),EAVES,4)
	lot.box(center+Vector3(0,roof-.13,.49),Vector3(width+.68,.13,.17),IRON)
	lot.box(center+Vector3(0,3.08,.25),Vector3(width,.092,.15),PUTTY,5)
	lot.box(center+Vector3(0,4.28,.25),Vector3(width,.092,.15),PUTTY,5)
	if canopy:
		for i in 13:
			var stripe := PUTTY if i%2 else trim
			var dx: float = (i-6)*width/13
			lot._draw_part(center+Vector3(dx,2.85,.81),Vector3(width/13,.085,1.49),stripe,5,0,Basis(Vector3.RIGHT,.235))
			lot.box(center+Vector3(dx,2.56,1.51),Vector3(width/13,.23,.09),stripe,5)
	for s in [-1,1]:
		var edge := center+Vector3((width*.5-.24)*s,0,0)
		lot.box(edge+Vector3(0,roof*.5,.33),Vector3(.17,roof,.18),IRON,4)
		for i in range(1,int(roof),2): lot.box(edge+Vector3(0,i,.33),Vector3(.23,.12,.25),EAVES)
		lot.line(edge+Vector3(0,.49,.33),edge+Vector3(0,.14,.65),.16,IRON)
		var wing := center+Vector3((width*.25+.29)*s,0,0)
		lot.box(wing+Vector3(0,.29,.27),Vector3(width*.5-1.5,.58,.48),trim,4)
		lot.box(wing+Vector3(0,.59,.32),Vector3(width*.5-1.32,.11,.63),PUTTY,5)
		lot.box(wing+Vector3(0,2.19,.38),Vector3(width*.5-1.5,.07,.06),PUTTY)
		for j in [-1,1]: lot.box(wing+Vector3(j*(width*.25-.76),1.59,.39),Vector3(.1,2.07,.12),PUTTY,5)
		# Deep jambs and a shadow line around the inset door.
		lot.box(center+Vector3(.91*s,1.31,.28),Vector3(.24,2.62,.57),EAVES)
		lot.box(center+Vector3(.92*s,1.32,.57),Vector3(.18,2.64,.08),trim,5)
		lot.box(center+Vector3(.77*s,1.25,.24),Vector3(.073,2.51,.13),PUTTY)
		lot.box(center+Vector3(1.05*s,2.44,.53),Vector3(.13,.42,.12),EAVES)
		lot.box(center+Vector3(1.05*s,2.44,.604),Vector3(.096,.31,.07),"ffb466",6)
		if s>0 and not title.contains("AUTO"):
			for k in 3:
				var h := 1.04+.49*k
				lot.line(wing+Vector3(-width*.1,h,.46),wing+Vector3(width*.11,h+.26-.24*k,.46),.17,WOOD)
			var crack := wing+Vector3(-width*.17,1.97,.31)
			for end in [Vector3(-.34,.56,0),Vector3(.13,.34,0),Vector3(.52,-.43,0),Vector3(-.47,-.67,0)]: lot.line(crack,crack+end,.02,"adbfc1")
		if s<0 and not title.contains("AUTO"):
			var poster := center+Vector3(-1.79,1.47,.43)
			lot.box(poster,Vector3(.67,.97,.037),PUTTY,5)
			var missing := title.contains("LAUNDRY") or title.contains("SHERIFF") or title.contains("MINI")
			lot.lettering(poster+Vector3(0,.35,.035),"MISSING" if missing else "LAKE  FAIR",.125,RED)
			lot.box(poster+Vector3(0,.014,.026),Vector3(.42,.39,.03),INK,5)
			if missing:
				lot.box(poster+Vector3(0,.052,.046),Vector3(.188,.22,.01),"95725b")
				lot.box(poster+Vector3(0,-.119,.047),Vector3(.325,.112,.015),"645648")
			else:
				lot._draw_part(poster+Vector3(0,0,.055),Vector3(.31,.34,.045),"9a6439",0,2)
			for k in 3: lot.box(poster+Vector3(0,-.266-k*.057,.027),Vector3(.43,.023,.025),IRON)
		var vent := edge+Vector3(-s*1.94,roof+.56,-1.72)
		lot.box(vent,Vector3(2.15,1.15,1.53),IRON,4)
		for k in 4: lot.box(vent+Vector3(0,-.3+.19*k,.78),Vector3(1.72,.084,.042),EAVES)
		lot.drum(vent+Vector3(-1.83*s,.31,-1),.36,1.83,IRON)
		lot.drum(vent+Vector3(-1.83*s,1.21,-1),.68,.26,EAVES)
	lot.box(center+Vector3(0,2.58,.29),Vector3(1.79,.21,.48),trim)
	lot.box(center+Vector3(0,.046,.82),Vector3(1.72,.078,1.42),EAVES,5)
	lot.box(center+Vector3(0,.38,.189),Vector3(1.26,.21,.048),IRON,5)
	if not title.contains("MINI"):
		lot.box(center+Vector3(-.14,1.68,.237),Vector3(.63,.252,.046),INK)
		lot.lettering(center+Vector3(-.14,1.68,.267),"CLOSED",.13,PUTTY)
