extends RefCounted

# Static details join Lake Road's existing instanced batches before baking.
const DARK := "252c2b"
const TRIM := "b5a580"
const PATINA := "37635a"
const WINE := "78382b"
const COPPER := "ac7749"
const BULB := "ffae57"
var lot: Node3D
var dice := RandomNumberGenerator.new()

func build(district: Node3D) -> void:
	lot = district
	dice.seed = 609
	_frontage()
	_courtyard()
	_rooms()
	_lobby()

func block(x:float,y:float,z:float,w:float,h:float,d:float,color:String,style:=0) -> void:
	lot.box(Vector3(x,y,z),Vector3(w,h,d),color,style)

func _frontage() -> void:
	# Enamel marquee, twin neon strips and pine tree emblems.
	block(0,4.31,-13.96,8.48,1.64,.19,DARK)
	for y in [3.62,5.015]:
		block(0,y,-13.63,8.18,.1,.09,COPPER)
		block(0,y,-13.57,8.12,.033,.035,BULB,6)
	for s in [-1,1]:
		var x: float = s*3.58
		block(x,4.22,-13.55,.063,.82,.06,"86c197",6)
		for i in 3:
			for direction in [-1,1]:
				lot.line(Vector3(x,4.79-i*.2,-13.55),Vector3(x+direction*(.19+.05*i),4.53-i*.2,-13.55),.064,"85c6a7")
		block(4.19*s,3.39,-13.92,.19,1.99,.2,DARK)
		# Window casings and vertical trim.
		for edge in [-1,1]:
			block(s*2.65+edge*1.43,1.67,-13.78,.095,2.01,.15,TRIM,5)
			block(s*2.65,1.67+edge*.98,-13.77,2.95,.095,.26,TRIM,5)
		block(s*2.65,1.67,-13.75,.068,1.96,.07,PATINA)
		block(s*4.2,.46,-12.35,.4,.92,.41,"875740",3)
		block(s*4.2,.94,-12.35,.47,.11,.48,TRIM,2)
		for dx in [-.57,.57]: lot.line(Vector3(s*4.2,2.65,-12.35),Vector3(s*4.2+dx,3.29,-12.35),.1,PATINA)
		block(s*4.46,1.75,-13.79,.12,3.48,.12,"64513c",4)
		for y in [.4,2.56]: block(s*4.46,y,-13.79,.16,.09,.15,DARK)
		lot.line(Vector3(s*4.46,.34,-13.78),Vector3(s*4.46,.13,-13.46),.13,"64513c")
		block(s*5.6,3.84,-13.97,2.26,.43,.18,PATINA,4)
		block(s*5.6,3.63,-13.84,2.32,.064,.08,TRIM)
		for i in 4: block(s*(.7+i*.92),3.24,-12.53,.48,.04,.1,BULB,6)
	block(0,.034,-12.91,2.14,.025,1.01,"63342a",5)
	for i in 11: block(0,.05,-13.33+i*.08,1.94,.01,.014,"382e27")
	# News box, coin return and curled page.
	block(-2.4,1.247,-9.3,.93,.085,.73,WINE,5)
	block(-2.4,.49,-8.952,.67,.08,.07,DARK)
	block(-2.11,.84,-8.916,.087,.26,.075,TRIM)
	block(-2.11,.91,-8.869,.052,.023,.01,DARK)
	for k in 5: block(-2.4,.935-.047*k,-8.905,.27 if k else .34,.013,.012,DARK)
	# The plywood flashlight crate.
	for x in [.65,1.39]: block(x,.44,-2.709,.1,.81,.065,"876348",4)
	for y in [.115,.76]: block(1.02,y,-2.69,.85,.09,.055,"99714e",5)
	lot.line(Vector3(.72,.14,-2.685),Vector3(1.32,.72,-2.685),.08,"9e7856")
	block(.86,.57,-2.679,.22,.12,.016,"c7bc8a",5)

func _courtyard() -> void:
	# Drain grilles and wheel stops sit just above the asphalt.
	for s in [-1,1]:
		for z in [-2.83,-5.63,-8.38]:
			block(s*8.52,.102,z,.24,.18,1.7,"928878",2)
			for end in [-1,1]: block(s*8.385,.116,z+end*.58,.033,.115,.33,"d5ae52",5)
		for z in [-1.6,-10.4]:
			block(3.83*s,.028,z,.67,.02,.88,DARK)
			for slot in 8: block(3.83*s,.042,z-.36+slot*.1,.6,.014,.045,"646056")
		# Tied bags clustered at the metal bins.
		for j in 2:
			var bag := Vector3(s*(4.44+j*.35),.04,-4.7+j*.27)
			var h := .42-j*.1
			lot.drum(bag+Vector3.UP*h*.44,h*1.31,h,"242526",5)
			lot._draw_part(bag+Vector3.UP*h*1.16,Vector3(h*1.32,h*.55,h*1.32),"242526",5,2)
			lot.drum(bag+Vector3.UP*h*1.47,.11,.11,DARK)
		for i in 9:
			var patch := Vector3(s*dice.randf_range(4.7,8.1),.041,dice.randf_range(-10,-1.2))
			lot.box(patch,Vector3(dice.randf_range(.3,1.1),.005,.35),"393836",5,false,dice.randf_range(-1,1))
		for i in 7:
			var start := Vector3(dice.randf_range(.9,4.3)*s,.032,dice.randf_range(-10.8,.3))
			for j in 4:
				var next := start+Vector3(dice.randf_range(-.28,.28),0,.27)
				lot.line(start,next,.018,"282627")
				start=next
		for i in 48:
			var p := Vector3(s*dice.randf_range(2.4,8.4),.056,dice.randf_range(-11.9,.15))
			lot.box(p,Vector3(.095,.008,.045),["86623e","a98654","6f633d"][i%3],0,false,dice.randf_range(-PI,PI))
		for i in 21:
			var p := Vector3(s*dice.randf_range(7.77,8.03),.04,dice.randf_range(-20,-10))
			for j in 3: lot.line(p,p+Vector3(dice.randf_range(-.15,.15),dice.randf_range(.13,.44),dice.randf_range(-.13,.13)),.035,"636238")
	# A small leather case, two buckles and a room tag beside the parked sedan.
	block(-5.29,.292,-2.02,.86,.55,.37,WINE,5)
	block(-5.29,.582,-2.02,.29,.09,.09,DARK)
	for x in [-5.55,-5.03]:
		block(x,.297,-2.02,.062,.565,.388,"452d21")
		block(x,.43,-1.819,.093,.076,.029,COPPER)
	block(-5.23,.48,-1.81,.19,.16,.022,TRIM)
	lot.lettering(Vector3(-5.23,.473,-1.794),"06",.106,DARK)
	lot._solid(Vector3(-5.29,.292,-2.02),Vector3(.86,.55,.37))
	for x in [-6.7,6.55]:
		var z := -3.04 if x<0 else -7.95
		block(x,.58,z+2.206,.47,.18,.03,TRIM,5)
		block(x,.766,z+2.192,.68,.22,.03,DARK,4)
		for s in [-1,1]:
			block(x+s*.84,1.1,z+.88,.09,.55,.095,IRON_COLOR)
			block(x+s*.84,1.1,z-1.24,.09,.55,.095,IRON_COLOR)
			block(x+s*.99,1.03,z+.76,.19,.1,.16,DARK)
			for end in [-1,1]: lot._draw_part(Vector3(x+s*1.047,.36,z+end*1.41),Vector3(.35,.027,.35),"7a786c",5,1,Basis(Vector3.FORWARD,PI/2))

const IRON_COLOR := "393d38"

func _rooms() -> void:
	for s in [-1,1]:
		block(s*7.61,3.5,-16.1,.16,.26,12.4,PATINA,4)
		block(s*7.58,3.36,-16.1,.14,.053,12.4,TRIM)
		block(s*7.78,.055,-16.1,.88,.076,12.25,"8b8375",2)
		for i in 3:
			var z := -12.0-i*4.1
			var warm: bool = s==1 and i==2
			for offset in [-.66,.66]: block(s*8.11,1.23,z+offset,.09,2.46,.085,TRIM,5)
			block(s*8.11,2.42,z,.09,.09,1.4,TRIM,5)
			block(s*8.064,1.04,z+.44,.14,.22,.092,COPPER)
			block(s*8.07,1.4,z-1.35,.17,1.37,1.1,DARK)
			for j in 7:
				var color := "ffb769" if warm else "444745"
				block(s*7.975,1.43,z-1.78+j*.146,.04,1.21,.115,color,6 if warm else 5)
			block(s*7.92,1.43,z-1.35,.07,.065,1.16,PATINA)
			block(s*7.99,.53,z-1.35,.38,.38,1.03,"938473",4)
			for k in 4: block(s*7.79,.425+k*.065,z-1.35,.03,.031,.88,DARK)
			if warm:
				block(s*8.056,1.65,z,.061,.34,.43,WINE)
				block(s*8.066,.121,z,.042,.035,1.16,BULB,6)
				lot.lettering(Vector3(s*8.018,1.65,z),"06",.22,TRIM,-PI/2)

func _lobby() -> void:
	block(0,1.78,-21.8,4.44,.87,.04,"775338",4)
	for i in 9:
		lot.lettering(Vector3((i-4)*.46,2.17,-21.741),"0%d"%(i+1),.127,TRIM)
	for i in 13: block((i-6)*.42,.53,-20.012,.056,1.02,.046,"402d24")
	block(0,.96,-19.99,5.54,.064,.067,COPPER)
	block(0,.12,-20,5.55,.18,.07,DARK)
	for side in [-1,1]:
		for i in 7: block(side*.15,1.173,-20.43+i*.041,.21,.004,.009,DARK)
		for z in [-16.35,-20.58]:
			block(side*4.51,1.95,z,.14,1.17,1.66,COPPER)
			block(side*4.42,1.95,z,.05,1.03,1.5,"354f43",7)
		for j in 7: block(1.43*side,.05,-16.6-j*.61,.09,.008,.22,COPPER,5)
	lot.drum(Vector3(-.75,1.167,-20.24),.3,.063,DARK)
	lot.drum(Vector3(-.75,1.23,-20.24),.22,.1,COPPER)
	lot.drum(Vector3(-.75,1.309,-20.24),.066,.065,TRIM)
	block(-1.96,1.23,-20.52,.46,.2,.36,"1b2524")
	block(-1.96,1.393,-20.52,.57,.09,.135,DARK)
	for x in [-2.18,-1.74]: block(x,1.36,-20.52,.14,.14,.19,DARK)
	for i in 4: block(1.95,1.17+i*.065,-20.46,.5,.061,.34,TRIM if i%2==0 else WINE,5)
	lot._draw_part(Vector3(3.18,2.53,-21.72),Vector3(.84,.14,.84),DARK,0,1,Basis(Vector3.RIGHT,PI/2))
	lot._draw_part(Vector3(3.18,2.53,-21.632),Vector3(.71,.04,.71),TRIM,0,1,Basis(Vector3.RIGHT,PI/2))
	lot.line(Vector3(3.18,2.53,-21.59),Vector3(3.09,2.81,-21.59),.019,DARK)
	lot.line(Vector3(3.18,2.53,-21.59),Vector3(3.16,2.73,-21.59),.03,DARK)
