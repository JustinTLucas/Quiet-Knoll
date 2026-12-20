extends SkeletonModifier3D

# Additive performance layer, applied after the imported clips and restored by Skeleton3D.
var actor: CharacterBody3D
var rig: Skeleton3D
var bones := {}
var torch := Node3D.new()
var lens := StandardMaterial3D.new()
var beam: SpotLight3D
var clock := 0.0
var effort := 0.0
var turn := 0.0
var glance := Vector2.ZERO
var side := 0.0
var focus := 0.0
var stride := 0.0
var breath := 0.0

func _ready() -> void:
	rig=get_skeleton()
	actor=rig.get_parent().get_parent()
	for i in rig.get_bone_count(): bones[String(rig.get_bone_name(i))]=i
	torch.name="CoatLight"
	rig.add_child(torch)
	torch.hide()
	# Short lamp and a vertical spring clip against the coat pocket.
	var clip:=MeshInstance3D.new()
	var plate:=BoxMesh.new()
	plate.size=Vector3(.065,.15,.044)
	var steel:=StandardMaterial3D.new()
	steel.albedo_color=Color("4b4940")
	plate.material=steel
	clip.mesh=plate
	clip.position=Vector3(0,-.015,-.025)
	torch.add_child(clip)
	_barrel(.004,.054,.044,"393a34")
	_barrel(.032,.016,.048,"997344")
	_barrel(.054,.036,.055,"262829")
	_barrel(.072,.012,.056,"ada589")
	lens=_barrel(.08,.008,.046,"bdbca8")
	lens.emission=Color("ffebbb")
	lens.emission_energy_multiplier=2.1

func _barrel(z:float,h:float,r:float,tint:String) -> StandardMaterial3D:
	var piece := MeshInstance3D.new()
	var tube := CylinderMesh.new()
	tube.radial_segments=8
	tube.rings=1
	tube.top_radius=r
	tube.bottom_radius=r
	tube.height=h
	var finish := StandardMaterial3D.new()
	finish.albedo_color=Color(tint)
	tube.material=finish
	piece.mesh=tube
	piece.rotation.x=PI/2
	piece.position.z=z
	torch.add_child(piece)
	return finish

func mount(light:SpotLight3D) -> void:
	beam=light
	torch.add_child(beam)
	beam.position=Vector3(0,0,.103)
	beam.rotation.y=PI
	beam.visibility_changed.connect(_switch)

func _switch() -> void:
	lens.emission_enabled=beam.visible

func update_motion(delta:float,error:float,moving:bool,running:bool,lateral:float) -> void:
	clock+=delta
	var follow := 1.0-exp(-9.0*delta)
	turn=lerpf(turn,clampf(error,-1,1),follow)
	stride=lerpf(stride,float(moving),follow)
	effort=lerpf(effort,float(moving and running),follow)
	side=lerpf(side,lateral if moving else 0.0,follow)
	focus=lerpf(focus,float(actor.view.locked()),follow)
	breath=lerpf(breath,effort,1.0-exp(-delta*(1.7 if running else .42)))
	var goal := Vector2.ZERO
	var target := Vector3.INF
	if actor.view.locked(): target=actor.view._aim(actor.view.target)
	elif actor.view.manual_time<=0 and not actor.indoors: target=actor.view.interest
	if target.is_finite():
		var offset:Vector3=rig.to_local(target)-Vector3.UP*1.46
		if offset.z>0 and offset.length()< (17.0 if actor.view.locked() else 3.6):
			goal.x=clampf(atan2(offset.x,offset.z),-.48,.48)
			goal.y=clampf(atan2(-offset.y,Vector2(offset.x,offset.z).length()),-.23,.39)
	glance=glance.lerp(goal,1.0-exp(-5.0*delta))

func _add(bone:String,angles:Vector3) -> void:
	var i:int=bones[bone]
	rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i)*Quaternion.from_euler(angles))

func _arm(bone:String,angles:Vector3,amount:float) -> void:
	var i:int=bones[bone]
	rig.set_bone_pose_rotation(i,rig.get_bone_pose_rotation(i).slerp(Quaternion.from_euler(angles),amount))

func _injuries(cycle:float) -> void:
	var health:Node=actor.vitals
	var pain:float=health.injury
	var fall:float=health.collapse
	var flinch:float=health.impact
	if pain+fall+flinch<=0: return
	var limp := maxf(0,pain-.2)*stride*maxf(0,cos(cycle-.43))
	var gasp := sin(clock*4.8)*pain*.034
	var bend := smoothstep(.04,.65,fall)
	var fold := smoothstep(.33,.96,fall)
	var hit:Vector3=health.recoil*flinch*flinch
	var hips:int=bones["Hips"]
	var base := rig.get_bone_pose_position(hips)
	base.y=lerpf(base.y-.045*limp,.48,bend)
	rig.set_bone_pose_position(hips,base)
	_add("Spine",Vector3(.16*pain+gasp+.71*fold,0,.095*limp)+hit*.37)
	_add("Chest",Vector3(.073*pain+.12*limp+.39*fold,0,-.085*pain)+hit*.21)
	_add("Head",Vector3(.1*pain+.34*fold,0,.07*pain)-hit*.24)
	_arm("UpperArm_L",Vector3(-.4,.25,-.23),pain*.8)
	_arm("Forearm_L",Vector3(-1.1,-.97,-.4),pain*.83)
	_add("Thigh_R",Vector3(-.21*limp,0,0))
	_add("Shin_R",Vector3(.39*limp,0,0))
	_add("Foot_R",Vector3(-.18*limp,0,0))
	if bend>0:
		for suffix in ["_R","_L"]:
			_arm("Thigh"+suffix,Vector3(-.32*sin(bend*PI),0,0),bend)
			_arm("Shin"+suffix,Vector3(1.67,0,0),bend)
			_arm("Foot"+suffix,Vector3(-.69,0,0),bend)
			_arm("UpperArm"+suffix,Vector3(1.0,0,0),fold)
			_arm("Forearm"+suffix,Vector3(-.38,0,0),fold)

func _process_modification() -> void:
	if not actor: return
	var cycle:float=actor.animator.current_animation_position*TAU/maxf(.01,actor.animator.current_animation_length)
	var inhale := sin(clock*1.91)*.017+sin(clock*3.82)*.021*breath
	var roll := sin(cycle)*stride
	var weight := .016*sin(clock*.94)*(1-stride)
	_add("Spine",Vector3(.049*effort+.025*focus,turn*.085,weight-.075*turn*stride+.046*side))
	_add("Chest",Vector3(inhale,.052*roll+.11*turn+.19*glance.x,.018*roll))
	_add("Head",Vector3(glance.y-.036*effort-inhale*.7,glance.x*.78+turn*.23,-weight))
	_add("Forearm_L",Vector3(-.24*focus*(1-effort),0,0))
	# Redirect forward thigh swing sideways while keeping the knees flexed.
	if absf(side)>.01:
		for suffix in ["_L","_R"]:
			var thigh:int=bones["Thigh"+suffix]
			var shin:int=bones["Shin"+suffix]
			var swing:float=rig.get_bone_pose_rotation(thigh).get_euler().x+rig.get_bone_pose_rotation(shin).get_euler().x*.5
			var outward := 1.0 if suffix=="_L" else -1.0
			var spread := clampf(-swing*side,-.19,.19)+outward*.16*absf(side)
			_add("Thigh"+suffix,Vector3(-swing*absf(side)*.87,0,spread))
			_add("Foot"+suffix,Vector3(swing*absf(side)*.87,0,-spread))
	_injuries(cycle)
	actor.melee.animate(self)
	if not torch.visible: return
	var chest:=rig.get_bone_global_pose(bones["Chest"])
	torch.transform=chest*Transform3D(Basis(Vector3.RIGHT,.11),Vector3(.09,.095,.137))
