extends Skeleton3D

# Rigid segmented skin, one textured surface per joint. Local +Z is forward.
const OIL := "231e1b"
const TAR := "100f12"
const HIDE := "503e34"
const GOLD := "aa692e"
const RAIN := "c18a45"
const SEAM := "693f27"
const TAPE := "d0b582"
const MOSS := "494936"
const BIB := "35403f"
const WET := "222a2c"
const FLESH := "a5aaa0"
const LIP := "645454"
const BONE := "c6b894"
const HAIR := "211e1c"
var cloth:=StandardMaterial3D.new()
var rng:=RandomNumberGenerator.new()
var surface:SurfaceTool
var pivot:=Vector3.ZERO
var joint:=-1
var time:=0.0
var base:Array[Vector3]=[]

func _ready() -> void:
	rng.seed=19681157
	var img:=Image.create(64,64,false,Image.FORMAT_RGB8)
	for x in 64:
		var run:=rng.randf_range(.78,1.0)
		for y in 64:
			if y%8==0: run=rng.randf_range(.71,1.0)
			var v:=run*rng.randf_range(.81,1.09)
			if rng.randf()<.056: v*=.52
			img.set_pixel(x,y,Color(v,v,v*.98))
	cloth.albedo_texture=ImageTexture.create_from_image(img)
	cloth.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	cloth.vertex_color_use_as_albedo=true
	cloth.vertex_color_is_srgb=true
	cloth.cull_mode=BaseMaterial3D.CULL_DISABLED
	cloth.roughness=.64
	_body()
	_face()
	for s in [-1,1]:
		_arm(s)
		_leg(s)
	_finish()
	reset_bone_poses()

func _finish() -> void:
	if not surface: return
	var socket:=BoneAttachment3D.new()
	add_child(socket)
	socket.bone_idx=joint
	var part:=MeshInstance3D.new()
	part.mesh=surface.commit()
	part.material_override=cloth
	socket.add_child(part)

func _begin(label:String,parent:int,at:Vector3) -> int:
	_finish()
	joint=add_bone(label)
	if parent>=0: set_bone_parent(joint,parent)
	base.append(at)
	pivot=at
	set_bone_rest(joint,Transform3D(Basis.IDENTITY,at-base[parent] if parent>=0 else at))
	surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	return joint

func _tri(a:Vector3,b:Vector3,c:Vector3,color:String) -> void:
	var n:=(b-a).cross(c-a).normalized()
	if n.is_zero_approx(): return
	var tint:=Color(color)*rng.randf_range(.87,1.06)
	tint.a=1
	for v:Vector3 in [a,c,b]:
		surface.set_normal(n)
		surface.set_color(tint)
		surface.set_uv(Vector2(v.x+v.z*.71,v.y+v.z*.26)*1.92)
		surface.add_vertex(v-pivot)

# Rings: height, x radius, z radius, centre x, centre z, optional cant.
func _shape(rows:Array,color:String,count:=8) -> void:
	var prev:Array[Vector3]=[]
	for row in rows:
		var ring:Array[Vector3]=[]
		for i in count:
			var angle:float=(i+.5)*TAU/count
			ring.append(Vector3(row[3]+row[1]*sin(angle),row[0]+(row[5]*sin(angle) if row.size()>5 else 0.0),row[4]+row[2]*cos(angle)))
		var hub:=Vector3(row[3],row[0],row[4])
		for i in count:
			var j:=(i+1)%count
			if prev.is_empty(): _tri(hub,ring[j],ring[i],color)
			else:
				_tri(prev[i],prev[j],ring[j],color)
				_tri(prev[i],ring[j],ring[i],color)
				if row==rows.back(): _tri(hub,ring[i],ring[j],color)
		prev=ring

func _rod(a:Vector3,b:Vector3,r:float,end:float,tint:String,n:=5) -> void:
	var axis:=(b-a).normalized()
	var u:=axis.cross(Vector3.RIGHT if absf(axis.x)<.9 else Vector3.UP).normalized()
	var v:=axis.cross(u)
	for i in n:
		var p:=u*cos(TAU*i/n)+v*sin(TAU*i/n)
		var q:=u*cos(TAU*(i+1)/n)+v*sin(TAU*(i+1)/n)
		_tri(a+p*r,a+q*r,b+q*end,tint)
		_tri(a+p*r,b+q*end,b+p*end,tint)
		_tri(b,b+p*end,b+q*end,tint)
		_tri(a,a+q*r,a+p*r,tint)

func _body() -> void:
	var hips:=_begin("Pelvis",-1,Vector3(0,.93,0))
	_shape([[.78,.184,.14,0,0],[.94,.205,.166,0,0],[1.1,.16,.125,.01,0]],WET)
	_begin("Back",hips,Vector3(0,1.01,0))
	_shape([[.94,.237,.165,0,-.024,-.021],[1.04,.19,.151,.01,-.026],[1.23,.227,.177,.027,-.044],[1.5,.288,.224,.04,-.055,.066],[1.68,.237,.181,.044,-.076,.068],[1.76,.126,.122,.068,-.065,.022]],GOLD,10)
	_shape([[.9,.213,.055,.005,.13],[1.14,.175,.056,.01,.12],[1.41,.158,.046,.01,.158,.038]],BIB)
	for s in [-1,1]:
		_rod(Vector3(.118*s,1.35,.173),Vector3(.17*s,1.62+.06*s,.09),.033,.039,WET,4)
		_rod(Vector3(.125*s,1.4,.185),Vector3(.134*s,1.44,.17),.034,.034,TAPE,4)
		_rod(Vector3(.205*s,.83,0),Vector3(.12*s,1.53,.132),.046,.033,SEAM)
		_rod(Vector3(.185*s,.86,.075),Vector3(.162*s,1.48,.127),.024,.038,RAIN)
		for i in 6:
			var x:float=s*(.126+i*.018)
			_rod(Vector3(x,.957,.088),Vector3(x+s*.009,rng.randf_range(.69,.84),.106),.032,.003,SEAM if i%2 else GOLD,4)
	_shape([[.966,.226,.189,0,0,-.029],[1.048,.219,.184,0,0,-.029]],HIDE)
	_rod(Vector3(-.034,1.01,.184),Vector3(.042,1,.184),.034,.034,"9d8357",4)
	for i in 6: _rod(Vector3(-.1,1.18+i*.022,.17),Vector3(.105,1.18+i*.022,.172),.014,.014,"414c48",4)
	# A loop of old logging cable runs over the high shoulder.
	for i in 3:
		var last:=Vector3(.24,1.735,-.185)
		for k in 19:
			var t:=TAU*k/18
			var here:=Vector3(.244+.019*i+.044*cos(t),1.506+.264*cos(t)-.016*i,-.018+.222*sin(t))
			if k>0: _rod(last,here,.016,.016,"816846" if i%2 else "594a35")
			last=here
	for i in 5:
		_rod(Vector3(.256+i*.009,1.34,.134),Vector3(.26+i*.019,1.02-rng.randf()*.17,.175),.011,.002,MOSS)
	_shape([[1.46,.18,.146,.0,.048],[1.65,.119,.146,-.026,.133],[1.76,.093,.108,-.055,.202]],"776f61")
	_shape([[1.51,.223,.188,.022,.013,.05],[1.72,.226,.186,.036,.019,.089]],SEAM)
	for i in 3: _rod(Vector3(-.21,1.38+i*.019,-.17),Vector3(.267,1.49+i*.019,-.238),.016,.016,TAPE)

func _face() -> void:
	_begin("Head",1,Vector3(-.054,1.714,.19))
	_shape([[1.555,.057,.061,-.058,.292],[1.636,.12,.112,-.059,.266],[1.772,.142,.146,-.065,.239],[1.886,.12,.126,-.062,.221],[1.927,.068,.078,-.062,.221]],FLESH,10)
	# A recessed, elongated mouth and one light-catching eye.
	_shape([[1.508,.021,.029,-.045,.341],[1.571,.051,.034,-.06,.347],[1.66,.048,.042,-.069,.352],[1.688,.032,.025,-.069,.362]],LIP)
	_shape([[1.522,.012,.013,-.053,.368],[1.557,.033,.016,-.055,.374],[1.653,.037,.018,-.067,.38],[1.673,.022,.009,-.069,.386]],TAR)
	for i in 5:
		var x:float=-.09+i*.011
		_rod(Vector3(x,1.667,.394),Vector3(x,1.648+rng.randf()*.01,.396),.006,.004,BONE,4)
	for s in [-1,1]:
		var x:float=-.064+s*.062
		_rod(Vector3(x-.041,1.75,.357),Vector3(x+.042,1.746+.01*s,.36),.024,.032,"353235")
		_rod(Vector3(x-.043,1.775,.356),Vector3(x+.045,1.797,.349),.026,.019,"929183")
		_rod(Vector3(x+.045*s,1.722,.317),Vector3(x+.007*s,1.612,.357),.035,.014,"848376")
		for k in 3: _rod(Vector3(x+.013*k,1.739,.377),Vector3(x+.014*k,1.687-rng.randf()*.035,.368),.006,.001,"534d45")
	_rod(Vector3(-.005,1.746,.382),Vector3(.014,1.746,.381),.009,.009,"fff1bc",6)
	_rod(Vector3(-.062,1.76,.371),Vector3(-.075,1.69,.409),.014,.024,"888178",4)
	_shape([[1.765,.146,.146,-.068,.218,.026],[1.87,.146,.148,-.066,.218],[1.948,.076,.091,-.06,.21]],HAIR,10)
	for i in 29:
		var t:=TAU*i/29
		if cos(t)>.5 and sin(t)>-.09: continue
		var edge:=Vector3(-.063+.136*sin(t),1.821,.228+.145*cos(t))
		var tip:=edge+Vector3(-.025,rng.randf_range(-.325,-.111),.039+.024*cos(t))
		_rod(edge,tip,rng.randf_range(.017,.037),.003,HAIR if i%3 else "37322a",4)
	for i in 5:
		_rod(Vector3(-.181+.017*i,1.865,.316),Vector3(-.152+.015*i,1.593+rng.randf()*.119,.404),.028,.002,HAIR,4)

func _arm(s:int) -> void:
	var long:=s<0
	var x:=.289*s+.033
	var h:=1.498+.093*s
	var elbow:=h-(.448 if long else .36)
	var wrist:=elbow-(.488 if long else .317)
	var hand_x:=x+.11*s
	var suffix:="_R" if long else "_L"
	var shoulder:=_begin("Shoulder"+suffix,1,Vector3(x,h,0))
	_shape([[elbow-.042,.084,.099,x+.1*s,.02],[elbow+.092,.119,.12,x+.085*s,-.006],[h-.08,.136,.148,x+.042*s,-.029],[h+.075,.143,.15,x,-.043],[h+.142,.083,.094,x-.032*s,-.042]],GOLD)
	for i in 2:
		var y:=h-.17-i*.067
		_shape([[y-.035,.133,.138,x+.061*s,-.015,.024*s],[y,.133,.14,x+.061*s,-.015,.024*s]],TAPE if i==0 else SEAM)
	var fore:=_begin("Elbow"+suffix,shoulder,Vector3(x+.1*s,elbow,.02))
	var cuff:=elbow-.097 if long else wrist+.038
	_shape([[wrist-.026,.057,.055,hand_x,.173],[elbow-.14,.084,.092,hand_x,.084],[elbow+.043,.074,.077,x+.1*s,.015]],FLESH)
	_shape([[cuff,.099,.102,hand_x,.114 if not long else .072],[elbow-.07,.122,.124,hand_x,.058],[elbow+.044,.099,.1,x+.1*s,.019]],SEAM if long else GOLD)
	if long:
		for i in 9:
			var t:=TAU*i/9
			var p:=Vector3(hand_x+.09*sin(t),cuff+.037,.069+.09*cos(t))
			_rod(p,p+Vector3(.02*sin(t),-rng.randf_range(.06,.229),.042),.037,.004,GOLD if i%2 else MOSS,4)
		for k in 4: _rod(Vector3(hand_x-.046+k*.025,wrist+.28,.182),Vector3(hand_x-.02+k*.018,wrist+.028,.223),.009,.003,LIP)
	else:
		_shape([[wrist,.092,.092,hand_x,.16],[wrist+.088,.1,.105,hand_x,.133]],HIDE)
	_begin("Hand"+suffix,fore,Vector3(hand_x,wrist,.173))
	var skin:=FLESH if long else HIDE
	_shape([[wrist-.138,.069,.048,hand_x,.199],[wrist-.043,.082,.059,hand_x,.183],[wrist+.023,.055,.047,hand_x,.164]],skin)
	for i in 4:
		var start:=Vector3(hand_x+(i-1.5)*.032,wrist-.108,.206)
		var knuckle:=start+Vector3((i-1.5)*.017,(-.144 if long else -.069)+absf(i-1.4)*.022,.024)
		var tip:=knuckle+Vector3(-s*.017,-.069 if long else -.026,-.042)
		_rod(start,knuckle,.021,.015,skin)
		_rod(knuckle,tip,.017,.008,LIP if long else OIL)
	_rod(Vector3(hand_x-s*.05,wrist-.04,.21),Vector3(hand_x-s*.113,wrist-.142,.241),.028,.015,skin)

func _leg(s:int) -> void:
	var x:=s*.121
	var z:=s*.124
	var thigh:=_begin("Thigh"+str(s),0,Vector3(x,.912,0))
	_shape([[.438,.103,.1,x,.105+z],[.59,.107,.124,x,.07+z],[.872,.136,.15,x,.015],[.946,.109,.108,x,0]],BIB)
	_begin("Shin"+str(s),thigh,Vector3(x,.49,.101+z))
	_shape([[.16,.081,.084,x*1.47,z],[.32,.114,.126,x*1.29,z+.032],[.48,.103,.126,x,z+.099],[.544,.087,.098,x,z+.111]],WET)
	var foot:=x*1.47
	_shape([[.036,.117,.2,foot,z+.064],[.133,.11,.185,foot,z+.074],[.19,.099,.112,foot,z],[.323,.104,.116,foot,z+.017]],HIDE)
	_shape([[.006,.118,.21,foot,z+.064],[.06,.124,.211,foot,z+.064]],OIL)
	_shape([[.294,.112,.133,foot,z+.021],[.343,.12,.133,foot,z+.021]],OIL)
	for k in 4: _rod(Vector3(foot-.057,.161+.033*k,z+.15-.009*k),Vector3(foot+.057,.177+.033*k,z+.14-.009*k),.009,.009,"957b56")

func _process(delta:float) -> void:
	time+=delta
	var breath:=sin(time*2.24)
	var twitch:=pow(maxf(0,sin(time*1.07)),24)*sin(time*31)
	set_bone_pose_rotation(1,Quaternion.from_euler(Vector3(.041+.019*breath,.038*sin(time*.91),.039)))
	set_bone_pose_rotation(2,Quaternion.from_euler(Vector3(.085-.046*breath+.038*twitch,-.17+.134*sin(time*.83),-.265+.062*twitch)))
	set_bone_pose_rotation(find_bone("Shoulder_R"),Quaternion.from_euler(Vector3(.064*sin(time*1.42),.035*breath,-.036)))
	set_bone_pose_rotation(find_bone("Shoulder_L"),Quaternion.from_euler(Vector3(-.084+.033*sin(time*1.7),0,.027)))
