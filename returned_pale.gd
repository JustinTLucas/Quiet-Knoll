extends "res://returned.gd"

const ASH := "d6b6a3"
const SILT := "bc998b"
const CHALK := "dfbfaa"
const HOLLOW := "755452"
const DEEP := "885e55"

func _ready() -> void:
	super()
	cloth.albedo_texture=null
	cloth.roughness=.83
	cloth.metallic_specular=.18

func _body() -> void:
	var hips:=_begin("Pelvis",-1,Vector3(0,1,0))
	_shape([[.884,.089,.062,0,-.008],[.97,.141,.098,0,-.019,.016],[1.03,.128,.082,.005,-.034,.022],[1.092,.08,.059,.009,-.044]],SILT,10)
	_begin("Back",hips,Vector3(0,1.02,-.034))
	_shape([[1.009,.101,.068,.003,-.031],[1.115,.078,.061,.01,-.055],[1.21,.092,.072,.017,-.066],[1.284,.139,.103,.023,-.065,.013],[1.405,.166,.123,.026,-.05,.018],[1.499,.185,.112,.022,-.019,.046],[1.559,.159,.096,.021,-.023,.054],[1.63,.076,.077,.018,-.009,.007],[1.66,.047,.052,.012,.012]],ASH,10)
	# Soft planes along the bottom of the ribcage, rather than exposed bones.
	for s in [-1,1]:
		for i in 3:
			var mid:=Vector3(.02+s*(.072+.004*i),1.304+i*.039+s*.009,.035+i*.012)
			var inner:=Vector3(.021+s*.014,mid.y+.031,mid.z+.015)
			var outer:=Vector3(.022+s*(.13+i*.006),mid.y-.024,-.027+i*.008)
			_tri(inner,mid,mid-Vector3.UP*.012,SILT)
			_tri(mid,outer,mid-Vector3.UP*.012,SILT)
		_rod(Vector3(.016,1.494,.093),Vector3(.017+s*.143,1.537+s*.048,.043),.007,.011,CHALK)
	_shape([[1.51,.07,.061,.013,.016],[1.63,.056,.066,.003,.065],[1.75,.046,.063,-.02,.149],[1.82,.059,.059,-.037,.173]],SILT,9)

func _face() -> void:
	_begin("Head",1,Vector3(-.029,1.738,.147))
	# One closed silhouette, with a slight ridge at the bridge of the nose.
	_shape([[1.606,.034,.038,-.04,.276],[1.643,.058,.067,-.04,.257],[1.697,.072,.094,-.04,.245],[1.74,.088,.117,-.04,.23],[1.784,.094,.116,-.04,.221],[1.864,.1,.122,-.04,.207],[1.922,.069,.085,-.04,.193],[1.94,.023,.035,-.04,.188]],CHALK,10)

func _tri(a:Vector3,b:Vector3,c:Vector3,color:String) -> void:
	if joint!=2:
		super(a,b,c,color)
		return
	var normal:=(b-a).cross(c-a).normalized()
	for p:Vector3 in [a,c,b]:
		var u:=clampf(.5+(p.x+.04)/.2,.015,.985)
		if p.z<.234: u=.015 if p.x<-.04 else .985
		if (a.z+b.z+c.z)/3<.215: u=.015
		surface.set_uv(Vector2(u,clampf((1.94-p.y)/.334,.01,.99)))
		surface.set_color(Color.WHITE)
		surface.set_normal(normal)
		surface.add_vertex(p-pivot)

func _finish() -> void:
	super()
	if joint!=2: return
	var face:=cloth.duplicate() as StandardMaterial3D
	face.albedo_texture=_portrait()
	face.texture_repeat=false
	get_child(-1).get_child(0).material_override=face

func _portrait() -> ImageTexture:
	var img:=Image.create(40,64,false,Image.FORMAT_RGB8)
	var brush:=RandomNumberGenerator.new()
	brush.seed=68
	for y in 64:
		for x in 40:
			var dx:=x-19.5
			var d:=absf(dx)
			var col:=Color(CHALK)
			var eye:=Vector2((d-8)/6.6,(y-30.5)/4.4).length()
			col=col.lerp(Color("715251"),.87*(1-smoothstep(.44,1.35,eye)))
			if d>3 and d<14:
				var line:=30.0+(d-8)*.14+(.5 if dx<0 else 0.0)
				if absf(y-line)<1.55: col=Color("422e30")
				if absf(y-line)<.64 and d<12 and d>4: col=Color("baafa0") if absf(d-8)>.96 else Color("302327")
				if absf(y-line+3.4)<.88: col=Color("987464")
				if y>34 and y<48: col=col.lerp(Color(HOLLOW),.48*maxf(0,1-absf(d-(13-(y-34)*.52))*.24))
			if y>29 and y<40 and d<1.8+(y-29)*.17:
				col=Color("ebc9af") if dx<.7 else Color("b08c7c")
			if y==39 and d>1 and d<4: col=Color("61403a")
			if y==40 and d<3: col=Color("9a7466")
			var mouth:=Vector2((dx+.36)/5.7,(y-50.0)/7.25).length()
			if mouth<1.26: col=col.lerp(Color("855552"),clampf((1.26-mouth)*3,0,1))
			if mouth<.91: col=Color("301e20") if y<54 else Color("583332")
			if y==45 and d<3.8: col=Color("bc9f85")
			if y==57 and d<4: col=Color("bf887c")
			col*=brush.randf_range(.95,1.02)
			img.set_pixel(x,y,col)
	return ImageTexture.create_from_image(img)

func _arm(s:int) -> void:
	var x:=.022+s*.183
	var h:=1.507+.047*s
	var e:=h-.403
	var w:=e-.408
	var suffix:="_R" if s<0 else "_L"
	var shoulder:=_begin("Shoulder"+suffix,1,Vector3(x,h,0))
	_shape([[e-.024,.035,.04,x+s*.079,-.03],[e+.044,.037,.043,x+s*.071,-.04],[h-.184,.041,.051,x+s*.048,-.024],[h-.063,.056,.06,x+s*.028,-.005],[h+.019,.062,.072,x,0],[h+.064,.031,.043,x-s*.017,-.01]],ASH)
	var fore:=_begin("Elbow"+suffix,shoulder,Vector3(x+s*.079,e,-.03))
	_shape([[w-.022,.023,.029,x+s*.105,.129],[w+.083,.027,.033,x+s*.108,.094],[e-.114,.043,.048,x+s*.102,.0],[e-.036,.046,.05,x+s*.089,-.026],[e+.024,.032,.036,x+s*.079,-.036]],ASH)
	var palm:=x+s*.105
	_begin("Hand"+suffix,fore,Vector3(palm,w,.129))
	_shape([[w-.117,.042,.024,palm,.156],[w-.064,.046,.029,palm,.147],[w+.013,.023,.03,palm,.121]],SILT)
	for i in 4:
		var a:=Vector3(palm+(i-1.5)*.021,w-.104,.159)
		var b:=a+Vector3((i-1.5)*.012,-.118+absf(i-1.35)*.026,.015)
		_rod(a,b,.012,.009,SILT)
		_rod(b,b+Vector3(-s*.016,-.055,-.031),.009,.002,DEEP)
	_rod(Vector3(palm-s*.028,w-.047,.148),Vector3(palm-s*.069,w-.133,.182),.019,.004,SILT)

func _leg(s:int) -> void:
	var x:=s*.083
	var z:=s*.094
	var thigh:=_begin("Thigh"+str(s),0,Vector3(x,.965,0))
	_shape([[.481,.046,.052,x*.93,z+.084],[.543,.049,.064,x*.91,z+.093],[.719,.051,.066,x*1.08,z*.64+.033],[.913,.071,.087,x,-.012],[.99,.054,.068,x,-.027]],SILT)
	_begin("Shin"+str(s),thigh,Vector3(x,.502,z+.089))
	var ankle:=x*1.71
	_shape([[.065,.036,.037,ankle,z-.036],[.187,.031,.039,x*1.6,z-.016],[.366,.049,.062,x*1.29,z+.019],[.459,.04,.047,x,z+.065],[.51,.048,.066,x*.93,z+.09],[.557,.037,.045,x*.93,z+.092]],ASH)
	_begin("Foot"+str(s),joint,Vector3(ankle,.076,z-.026))
	_shape([[.006,.06,.145,ankle,z+.048],[.038,.056,.146,ankle,z+.049],[.083,.042,.084,ankle,z-.006],[.125,.034,.041,ankle,z-.026]],SILT)
	for i in 3:
		var p:=Vector3(ankle+(i-1)*.03,.023,z+.132)
		_rod(p,p+Vector3(.007*s,-.01,.08-.014*absf(i-1)),.021,.012,SILT)
