extends RefCounted

# Statically batched with the street, using a separate seed to keep the forest stable.
const STEEL := "414848"
const TAR := "242426"
const ZINC := "92948a"
const PALE := "d8cca5"
const RUST := "8c4932"
const SIGNAL := "bf402a"
const BLUE := "345161"
const BRASS := "c58a43"
const WOOD := "796047"
var lot: Node3D
var rng := RandomNumberGenerator.new()

func _init(parent: Node3D) -> void:
	lot=parent
	rng.seed=197610

func build() -> void:
	for z in [5,-36,-107,-148]:
		for x in [-18,18]:
			if z in [-36,-107]: _signal(x,z)
			else: _stop(x-4.78,z+5.55)
			_hydrant(x+5.37,z+4.48)
			_grille(x-7.22,z+3.47)
			_manhole(x+2.36,z-1.88)
		for x in [-60,-42,-29,0,33,49,65]:
			_patch(x+rng.randf_range(-2,2),z+rng.randf_range(-3.25,3.25))
			_grille(x,z-3.48)
			_weeds(x,z+5.82)
		for x in [-34,32]: _mailbox(x,z-5.11)
	for x in [-18,18]:
		for z in [-12,-29,-48,-71,-90,-125,-142]:
			_patch(x+rng.randf_range(-3.1,3.1),z)
			_manhole(x-2.12,z-2.61)
			_weeds(x+5.8,z)
			_weeds(x-5.8,z-4)
		_speed(x+4.19,-64)
	for z in [18,29,39]:
		_patch(-1.23,z)
		_weeds(-5.86,z-2)
	_speed(4.44,24)
	_hydrant(-5.52,1.73)
	_mailbox(5.91,.47)
	_manhole(-1.18,2.34)
	_patch(1.68,2.45)
	_grille(-2.64,1.31)
	_stop(4.6,10.54)
	_phone(-3.51,-.94)
	_phone(-34.18,-18.6)
	_phone(-31.6,-44.25)
	_bike(Vector3(2.48,.045,-145.6))
	_cart(Vector3(32.2,.05,-91.65))
	_escape()
	for x in [-66,25,56]: _fence(x,13,9,false)
	_fence(49,-24.12,4,true)
	_fence(49,-15.71,4,true)
	_fence(-51,-61,8,true)
	_fence(55,-158,8,true)
	for p in [Vector3(-18,0,-51),Vector3(17,0,-84),Vector3(-26,0,-110),Vector3(27,0,-152)]:
		for k in 7:
			var page: Vector3 = p+Vector3(rng.randf_range(-1.3,1.3),.038,rng.randf_range(-1.1,1.1))
			lot.box(page,Vector3(.26,.009,.33),PALE,5,false,rng.randf_range(0,PI))

func _grille(x:float,z:float) -> void:
	lot.box(Vector3(x,.022,z),Vector3(1.09,.02,.52),TAR)
	for i in 10: lot.box(Vector3(x-.46+i*.102,.04,z),Vector3(.037,.015,.49),STEEL)
	lot.box(Vector3(x,.044,z),Vector3(1,.017,.046),RUST)

func _manhole(x:float,z:float) -> void:
	var p := Vector3(x,.024,z)
	lot.drum(p,1.05,.025,TAR)
	lot.drum(p+Vector3.UP*.015,.91,.019,"555049",4)
	lot.drum(p+Vector3.UP*.026,.46,.015,STEEL)
	for s in [-1,1]: lot.box(p+Vector3(s*.33,.03,0),Vector3(.075,.03,.17),TAR)

func _patch(x:float,z:float) -> void:
	var p := Vector3(x,.021,z)
	var rot := Basis(Vector3.UP,rng.randf_range(-.7,.7))
	lot._draw_part(p,Vector3(1.96,.014,1.06),"393835",1,1,rot)
	lot._draw_part(p+Vector3.UP*.014,Vector3(1.52,.012,.81),TAR,0,1,rot)
	lot._draw_part(p+Vector3(.1,.026,0),Vector3(1.25,.01,.65),"52606a",8,1,rot)
	for i in 3:
		var edge := p+Vector3(rng.randf_range(-.29,.34),.035,rng.randf_range(-.17,.17))
		lot.box(edge,Vector3(rng.randf_range(.09,.4),.004,.023),"87908b")

func _weeds(x:float,z:float) -> void:
	for i in 6:
		var p := Vector3(x+rng.randf_range(-.47,.47),.05,z+rng.randf_range(-.44,.44))
		var height := rng.randf_range(.19,.55)
		var axis := Basis(Vector3.FORWARD,rng.randf_range(-.56,.56))
		lot._draw_part(p+Vector3.UP*height*.39,Vector3(.09,height,.085),["7d793f","585e32","535a37"][i%3],7,2,axis)

func _hydrant(x:float,z:float) -> void:
	var p := Vector3(x,.07,z)
	lot.drum(p+Vector3.UP*.41,.29,.82,SIGNAL,5)
	for h in [.1,.75]: lot.drum(p+Vector3.UP*h,.4,.065,RUST)
	lot._draw_part(p+Vector3.UP*.9,Vector3(.39,.21,.39),SIGNAL,0,2)
	lot.drum(p+Vector3.UP*.997,.105,.09,STEEL)
	lot.line(p+Vector3(-.276,.54,0),p+Vector3(.276,.54,0),.17,RUST)
	lot.line(p+Vector3(0,.43,0),p+Vector3(0,.43,.27),.21,BRASS)
	lot._solid(p+Vector3.UP*.44,Vector3(.38,.9,.38))

func _mailbox(x:float,z:float) -> void:
	var p := Vector3(x,.058,z)
	lot.box(p+Vector3.UP*.79,Vector3(.83,1.17,.63),BLUE,4,true)
	lot._draw_part(p+Vector3.UP*1.35,Vector3(.64,.83,.64),BLUE,0,1,Basis(Vector3.BACK,PI/2))
	lot.box(p+Vector3(0,1.16,.335),Vector3(.69,.16,.07),TAR)
	lot.box(p+Vector3(0,1.27,.386),Vector3(.75,.045,.18),ZINC)
	lot.box(p+Vector3(0,.77,.32),Vector3(.41,.26,.03),PALE,5)
	for s in [-1,1]: lot.box(p+Vector3(s*.31,.11,0),Vector3(.13,.3,.57),STEEL)

func _signal(x:float,z:float) -> void:
	for s in [-1,1]:
		var p := Vector3(x+s*4.92,0,z-s*5.18)
		lot.drum(p+Vector3.UP*2.86,.18,5.72,STEEL)
		lot._solid(p+Vector3.UP*2.5,Vector3(.26,5,.26))
		var end := p+Vector3(-s*6.7,5.65,0)
		lot.line(p+Vector3.UP*5.65,end,.14,STEEL)
		lot.line(p+Vector3.UP*4.74,p+Vector3(-s*1.54,5.65,0),.088,STEEL)
		for i in 2:
			var head := end+Vector3(s*i*3.22,-.71,0)
			lot.box(head,Vector3(.58,1.46,.38),"93672e",5)
			lot.box(head+Vector3(0,0,s*.2),Vector3(.48,1.35,.042),TAR)
			for k in 3:
				var pos := head+Vector3(0,.44-k*.44,s*.247)
				var lit := k==0 and i==0
				lot._draw_part(pos,Vector3(.32,.11,.32),"ec3919" if lit else ["672921","655125","1e4b36"][k],6 if lit else 0,1,Basis(Vector3.RIGHT,PI/2))
				lot.box(pos+Vector3(0,.178,s*.125),Vector3(.41,.045,.32),TAR)

func _stop(x:float,z:float) -> void:
	var p := Vector3(x,0,z)
	lot.box(p+Vector3.UP*1.19,Vector3(.075,2.38,.075),ZINC)
	for i in 2:
		var d := 1.02-.095*i
		lot._draw_part(p+Vector3(0,2.23,.054+.046*i),Vector3(d,.052,d),PALE if i==0 else SIGNAL,0,1,Basis(Vector3.RIGHT,PI/2))
	lot.lettering(p+Vector3(0,2.25,.14),"STOP",.271,"fff6d8")

func _speed(x:float,z:float) -> void:
	lot.box(Vector3(x,1.24,z),Vector3(.087,2.48,.08),ZINC)
	lot.box(Vector3(x,2.16,z+.07),Vector3(.8,1.06,.065),PALE,5)
	lot.lettering(Vector3(x,2.42,z+.12),"SPEED",.18,TAR)
	lot.lettering(Vector3(x,2.05,z+.12),"25",.43,TAR)

func _fence(x:float,z:float,panels:int,wire:bool) -> void:
	var base := Vector3(x,0,z)
	var step := Vector3.BACK*1.84 if x==49 else Vector3.RIGHT*1.84
	var tall := 1.96 if wire else 1.26
	for k in panels+1:
		var p := base+step*k
		lot.box(p+Vector3.UP*tall*.5,Vector3(.1,tall+.12,.1),STEEL if wire else WOOD)
		if k==panels: break
		for h in [.21,tall-.08]: lot.line(p+Vector3.UP*h,p+step+Vector3.UP*h,.065,STEEL if wire else WOOD)
		if wire:
			var axes := Basis(Vector3.UP,PI/2) if x==49 else Basis.IDENTITY
			lot._draw_part(p+step*.5+Vector3.UP*1.03,Vector3(1.84,1.7,.024),ZINC,9,0,axes)
		else:
			for j in 8: lot.box(p+step*(j+.5)/8+Vector3(0,.6,.07),Vector3(.2,rng.randf_range(1.21,1.52),.08),WOOD,4)
	lot._solid(base+step*panels*.5+Vector3.UP*tall*.5,step*panels+Vector3(.085,tall,.085))

func _phone(x:float,z:float) -> void:
	var p := Vector3(x,0,z)
	lot.box(p+Vector3.UP*.65,Vector3(.21,1.3,.29),STEEL)
	lot.box(p+Vector3.UP*1.52,Vector3(.76,1.15,.32),BLUE,4,true)
	lot.box(p+Vector3(0,2.19,0),Vector3(.9,.27,.62),PALE)
	lot.lettering(p+Vector3(0,2.19,.32),"PHONE",.17,BLUE)
	lot.box(p+Vector3(.08,1.53,.19),Vector3(.4,.82,.09),ZINC,5)
	for i in 3:
		for j in 4: lot.box(p+Vector3(.01+i*.078,1.59-j*.078,.248),Vector3(.054,.05,.028),TAR)
	var last := p+Vector3(-.14,1.36,.22)
	for i in 9:
		var next := p+Vector3(-.14-.038*(i+1),1.36-.145*i+.28*pow(i/8.0,6),.24)
		lot.line(last,next,.022,TAR)
		last=next
	lot.line(last,last+Vector3(-.05,-.35,0),.072,TAR)
	for off in [Vector3.ZERO,Vector3(-.05,-.35,0)]: lot.box(last+off,Vector3(.15,.117,.11),TAR)

func _bike(p:Vector3) -> void:
	for s in [-1,1]:
		var center := p+Vector3(.53*s,.02,0)
		for i in 12:
			var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/12)*.31
			var b := Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+1)/12)*.31
			lot.line(center+a,center+b,.048,TAR)
			if i%2==0: lot.line(center,center+a,.015,ZINC)
		lot.line(center,p+Vector3(0,.12,.22),.06,SIGNAL)
		lot.line(center,p+Vector3(-.14,.08,-.25),.051,SIGNAL)
	lot.line(p+Vector3(-.14,.08,-.25),p+Vector3(0,.12,.22),.064,SIGNAL)
	lot.line(p+Vector3(.53,.03,0),p+Vector3(.35,.12,-.42),.055,ZINC)
	lot.box(p+Vector3(-.18,.11,-.28),Vector3(.27,.12,.16),TAR)
	lot.line(p+Vector3(.35,.015,-.42),p+Vector3(.35,.42,-.42),.048,ZINC)

func _cart(p:Vector3) -> void:
	for i in [-1,1]:
		for j in [-1,1]:
			lot.drum(p+Vector3(.42*i,.39+j*.25,0),.16,.08,STEEL)
			lot.line(p+Vector3(.42*i,.39+j*.25,0),p+Vector3(.42*i,.39+j*.25,.94),.045,ZINC)
		for k in 6: lot.line(p+Vector3(-.42,.39+i*.25,.32+k*.12),p+Vector3(.42,.39+i*.25,.32+k*.12),.021,ZINC)
	lot.line(p+Vector3(-.45,.05,.94),p+Vector3(-.45,.74,.94),.075,SIGNAL)
	for i in 7: lot.drum(p+Vector3(rng.randf_range(-1.7,.3),.065,rng.randf_range(.9,1.7)),.1,.15,RUST if i%2 else GREEN_CAN)

const GREEN_CAN := "526249"

func _escape() -> void:
	for y in [4.92,8.16]:
		var p := Vector3(-44,y,-120.18)
		lot.box(p,Vector3(5.4,.11,1.49),STEEL,4)
		lot.line(p+Vector3(-2.7,1,.71),p+Vector3(2.7,1,.71),.084,TAR)
		for i in 13: lot.box(p+Vector3(-2.65+i*.44,.5,.71),Vector3(.044,1.01,.044),TAR)
		for i in [-1,1]:
			lot.line(p+Vector3(i*2.53,0,.65),p+Vector3(i*2.53,-1,-.75),.085,STEEL)
			lot.line(p+Vector3(-1.72,-3.23,i*.51),p+Vector3(1.72,0,i*.51),.11,TAR)
		for k in 12: lot.box(p+Vector3(1.72-.29*k,-.27*k,0),Vector3(.32,.084,1.07),STEEL)
