extends Node

signal footfall(point:Vector3,radius:float)

# Render short original mono samples once, not from the real-time audio callback.
const RATE := 16000
const SURFACES := [&"pavement", &"grit", &"boards", &"tile", &"rug"]
const SITES = preload("res://town_sites.gd")
var sounds := {}
var rng := RandomNumberGenerator.new()
var player: CharacterBody3D
var kit: CanvasLayer
var district: Node3D
var listener := AudioListener3D.new()
var heart := AudioStreamPlayer.new()
var breathing := AudioStreamPlayer.new()
var wind := AudioStreamPlayer.new()
var draft := AudioStreamPlayer.new()
var buzz := AudioStreamPlayer3D.new()
var motor := AudioStreamPlayer3D.new()
var distant := AudioStreamPlayer3D.new()
var feet: Array[AudioStreamPlayer] = []
var foot_index := 0
var last_contact := -1
var last_position := Vector3.ZERO
var last_variant := -1
var scan_time := 0.0
var next_sound := 12.0
var last_sound := -1
var gust_time := 0.0
var hum_level := -75.0
var hum_pause:=0.0
var motor_level := -75.0
var wind_ready := false
var build_thread := Thread.new()

func _ready() -> void:
	var street := get_parent()
	player = street.get_node("Player")
	kit = street.get_node("FieldKit")
	district = street.get_node("LakeRoad")
	rng.randomize()
	last_position = player.position
	add_child(listener)
	listener.make_current()
	for node in [wind,draft,buzz,motor,distant,heart,breathing]:
		node.volume_db = -75.0
		add_child(node)
	for node in [buzz,motor,distant]:
		node.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		node.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	for i in 4:
		var foot := AudioStreamPlayer.new()
		add_child(foot)
		feet.append(foot)
	if OS.has_feature("web"):
		# Single-threaded browser builds need no cross-origin isolation headers.
		var bank_file := FileAccess.open("res://web_audio.bin",FileAccess.READ)
		if bank_file:
			var bank:Dictionary=bank_file.get_var(false)
			_install(bank)
		else:
			_install(_render_bank())
		return
	var status := build_thread.start(_render_bank)
	if status != OK: _install(_render_bank())

func _exit_tree() -> void:
	if build_thread.is_started(): build_thread.wait_to_finish()

func _render_bank() -> Dictionary:
	# No scene or audio server access on the worker thread.
	var gen := RandomNumberGenerator.new()
	gen.seed = 19681157
	var bank := {}
	for surface in SURFACES:
		for i in 3: bank[str(surface,i)] = _sample(surface,.32,gen)
	for entry in [["wind",6.0],["draft",4.0],["buzz",1.0],["motor",3.0],["scrape",2.6],["bell",4.0],["knocks",2.0],["heart",.61],["breathing",2.34],["swish",.24],["thud",.26],["wood",.28],["clang",.48],["chop",.33],["drag",.55],["rattle",1.96],["gasp",.61],["groan",.83]]:
		bank[entry[0]] = _sample(entry[0],entry[1],gen)
	return bank

func _sample(kind: StringName, seconds: float, gen: RandomNumberGenerator) -> PackedByteArray:
	var count := roundi(seconds*RATE)
	var pcm := PackedByteArray()
	pcm.resize(count*2)
	var low := 0.0
	var mid := 0.0
	var air := 0.0
	var tone := gen.randf_range(.91,1.09)
	var second := gen.randf_range(.065,.11)
	var gravel := 0.0
	var peak := 0.001
	var samples := PackedFloat32Array()
	samples.resize(count)
	for i in count:
		var t := float(i)/RATE
		var phase := TAU*t
		var white := gen.randf_range(-1,1)
		low += (white-low)*.027
		mid += (white-mid)*.13
		air += (white-air)*.49
		var a := 0.0
		match kind:
			&"wind", &"draft":
				var gust := .67+.19*sin(phase/seconds*2.0)+.12*sin(phase/seconds*3.0)
				if kind==&"wind":
					a = gust*(low+.15*(mid-low)+.014*(air-mid))
				else:
					a = gust*((mid-low)*.48+low*.27+.026*sin(phase*296.0+1.8*sin(phase*.75)))
			&"buzz":
				var hum := sin(phase*120)+.32*sin(phase*240)+.14*sin(phase*480)
				a = (.72+mid*.29)*hum+.10*(air-mid)+.07*sin(phase*1940)
			&"motor":
				var beat := phase*7.0+sin(phase/3.0)*.27
				a = (.78+.14*sin(beat))*(.46*sin(phase*59)+.31*sin(phase*89)+.3*low)+.14*sin(phase*178+sin(beat))
			&"scrape":
				var grit := .55+mid*.44+.15*sin(phase*5.0)
				a = sin(PI*t/seconds)*grit*(.37*mid+.23*sin(phase*(321-26*t)+.66*sin(phase*8))+.1*sin(phase*(503-39*t)))
			&"bell":
				a = exp(-t*1.15)*(.5*sin(phase*174)+.29*sin(phase*176.1)+.18*sin(phase*420.8)+.074*sin(phase*549)*exp(-2*t))
			&"drag":
				var scuff:=maxf(0.0,t-.11)
				a=exp(-t*23)*(.55*sin(phase*79)+mid)+scuff*exp(-scuff*8)*5*(air+sin(phase*(248+t*95))*.18)
				if white>.99: gravel=.32
				gravel*=.955
				a+=gravel*sin(phase*410)*exp(-t*4)
			&"rattle",&"gasp",&"groan":
				var f:=t/seconds
				var rise:=kind==&"gasp"
				var pitch:=113.0+61.0*f if rise else (121.0-32.0*f if kind==&"groan" else 77.0)
				var rasp:=sin(phase*pitch+1.9*sin(phase*6)+low*1.2)
				var choke:=.66+.22*sin(phase*14)+.12*sin(phase*31)
				a=sin(PI*f)*choke*(mid+.16*air+(.23 if rise else .4)*rasp+.085*sin(phase*351+rasp*2))
			&"swish": a=pow(sin(t/seconds*PI),3)*(mid-low+.14*(air-mid))
			&"thud",&"wood",&"clang",&"chop":
				a=exp(-24*t)*(.55*sin(phase*(114-139*t))+mid)+exp(-76*t)*white
				if kind==&"clang": a+=exp(-9*t)*(.42*sin(phase*754)+.24*sin(phase*1643))
				if kind==&"wood": a+=exp(-23*t)*.77*sin(phase*338)
				if kind==&"chop": a+=exp(-19*t)*(air-mid)+exp(-14*t)*.45*sin(phase*83)
			&"heart":
				var beat_time := t if t<.18 else t-.18
				a=exp(-beat_time*31)*(sin(TAU*beat_time*(96-90*beat_time))+.38*sin(TAU*beat_time*166)+mid*.32)*(.68 if t>=.18 else 1.0)
			&"breathing":
				var inhale := sin(PI*clampf(t/.89,0,1))
				var exhale := sin(PI*clampf((t-1.03)/1.15,0,1))
				a=inhale*inhale*(air-mid)*.22+exhale*exhale*(mid-low+.023*sin(phase*137+sin(phase*3)))
			&"knocks":
				var since := t if t < .37 else (t-.37 if t<1.22 else t-1.22)
				a = exp(-since*13)*(.44*sin(since*TAU*123)+.24*sin(since*TAU*262)+mid*.22)
			_:
				var heel := exp(-t*27.0)
				var toe := maxf(0.0,t-second)
				var scuff := toe*44.0*exp(-toe*32.0)
				var impact := sin(phase*tone*(108.0-76.0*t))*heel
				var sole := (heel+.59*scuff)*(mid+.28*air)
				match kind:
					&"pavement": a = .65*impact+.88*sole+.13*white*exp(-t*58)
					&"grit":
						gravel = 1.0 if white>.982 else gravel*.94
						a = .42*impact+.65*sole+gravel*(air-mid)*(.68*heel+scuff)
					&"boards": a = .62*impact+.58*sole+.27*sin(phase*158*tone)*exp(-t*12)+.13*sin(phase*322*tone)*exp(-t*23)
					&"tile": a = .48*impact+sole+.35*air*exp(-t*63)+.14*sin(phase*710*tone)*exp(-t*29)
					&"rug": a = .53*impact+.68*low*(heel+scuff)+.12*mid*scuff
		var fade := minf(1.0,minf(t,seconds-t)*350.0)
		samples[i]=a*fade
		peak=maxf(peak,absf(samples[i]))
	for i in count: pcm.encode_s16(i*2,roundi(samples[i]*29500.0/peak))
	return pcm

func _install(bank: Dictionary) -> void:
	for key in bank:
		var sample := AudioStreamWAV.new()
		sample.mix_rate = RATE
		sample.format = AudioStreamWAV.FORMAT_16_BITS
		sample.data = bank[key]
		if key in ["wind","draft","motor","buzz","heart","breathing"]:
			sample.loop_mode = AudioStreamWAV.LOOP_FORWARD
			sample.loop_end = bank[key].size()/2
		sounds[key] = sample
	heart.stream=sounds.heart
	breathing.stream=sounds.breathing
	wind.stream=sounds.wind
	draft.stream=sounds.draft
	buzz.stream=sounds.buzz
	motor.stream=sounds.motor
	for node in [wind,draft,buzz,motor]: node.play()
	wind_ready=true

func _surface() -> StringName:
	var p := player.global_position
	if kit.inside:
		if not kit.room: return &"rug" if absf(p.x)<1.65 and p.z< -16.1 else &"boards"
		var plan: String = SITES.SITES[kit.current_site][2]
		if plan in ["room","flat","chapel"]: return &"rug" if absf(p.x)<1.45 and absf(p.z)<2.9 else &"boards"
		return &"pavement" if plan in ["garage","pump","store"] else &"tile"
	if absf(p.x)<13 and p.z> -27 and p.z<1.1: return &"pavement"
	if absf(p.x)<12 and absf(p.z+127)<14: return &"tile"
	if p.x< -24 and p.x> -54 and p.z< -2 and p.z> -33: return &"pavement"
	if absf(absf(p.x)-18)<5.9 and p.z<9 and p.z> -150: return &"pavement"
	if absf(p.x)<5.9 and (p.z>0 or p.z< -148): return &"pavement"
	for z in [5,-36,-59,-107,-148]:
		if absf(p.z-z)<(2.3 if z==-59 else 5.9): return &"pavement"
	return &"grit"

func _steps() -> void:
	var moved := player.global_position-last_position
	last_position=player.global_position
	moved.y=0.0
	var anim: AnimationPlayer = player.animator
	var running := anim.current_animation==&"Movement/Run"
	if kit.transitioning or not player.is_on_floor() or moved.length_squared()<.000001 or moved.length()>1.0 or (not running and anim.current_animation!=&"Movement/Walk"):
		last_contact=-1
		return
	var half := int(anim.current_animation_position*2.0/maxf(.001,anim.current_animation_length))%2
	if half==last_contact: return
	last_contact=half
	footfall.emit(player.global_position,10.5 if running else 3.25)
	var surface := _surface()
	last_variant=(last_variant+rng.randi_range(1,2))%3
	var foot := feet[foot_index]
	foot_index=(foot_index+1)%feet.size()
	foot.stream=sounds[str(surface,last_variant)]
	foot.pitch_scale=rng.randf_range(.91,1.06)*(1.05 if running else 1.0)
	foot.volume_db=linear_to_db(0.5)+(-9.0 if running else -13.0)+rng.randf_range(-1,.6)-(6.0 if surface==&"rug" else 0.0)
	foot.play()

func _sources() -> void:
	var pos := player.global_position
	var closest := 13.0
	var address := buzz.position
	if kit.inside:
		address = Vector3(260,3.7,-4.4) if kit.room else Vector3(.96,1.8,-20.5)
		closest = pos.distance_to(address)
	else:
		for lamp in district.lamps:
			var dist := pos.distance_to(lamp.global_position)
			if dist<closest:
				closest=dist
				address=lamp.global_position
		for point in [Vector3(0,3.4,-12.1),Vector3(7.85,2,-21.2),Vector3(-38,4,-11)]:
			if pos.distance_to(point)<closest:
				closest=pos.distance_to(point)
				address=point
	buzz.position=address
	hum_level = -34.0-2.2*maxf(0.0,closest-4.0) if closest<12.0 else -75.0
	var machine := Vector3(0,5,-208)
	if kit.inside:
		machine = Vector3(257,1,-2) if kit.room else Vector3(-4,1,-21)
		motor_level = -23.0 if kit.current_site in [&"pump",&"wash",&"garage"] else -43.0
	else:
		for point in [Vector3(37,2,-21),Vector3(-38,1,-11),Vector3(0,1,-48),Vector3(9,1,-17)]:
			if pos.distance_squared_to(point)<pos.distance_squared_to(machine): machine=point
		motor_level = -25.0-1.05*pos.distance_to(machine) if pos.distance_to(machine)<36 else -75.0
	motor.position=machine

func _physics_process(delta: float) -> void:
	if not wind_ready:
		if build_thread.is_started() and not build_thread.is_alive(): _install(build_thread.wait_to_finish())
		return
	listener.position=player.global_position+Vector3.UP*1.5
	var camera := get_viewport().get_camera_3d()
	if camera: listener.global_basis=camera.global_basis
	_steps()
	var condition:int=player.vitals.stage
	if condition==3:
		heart.volume_db=-15
		if not heart.playing: heart.play()
	else: heart.stop()
	if condition in [1,2,3]:
		breathing.volume_db=-35+condition*5
		breathing.pitch_scale=.75+.14*condition
		if not breathing.playing: breathing.play()
	else: breathing.stop()
	gust_time+=delta
	scan_time-=delta
	if scan_time<=0:
		_sources()
		scan_time=.2
	var mix_rate := 1.0-exp(-delta*3.0)
	wind.volume_db=lerpf(wind.volume_db,(-39.0 if kit.inside else -22.0)+sin(gust_time*.41)*2.4,mix_rate)
	draft.volume_db=lerpf(draft.volume_db,(-46.0 if kit.inside else -30.0)+sin(gust_time*.7)*3.5,mix_rate)
	draft.pitch_scale=.85+sin(gust_time*.32)*.08
	hum_pause=maxf(0,hum_pause-delta)
	buzz.volume_db=lerpf(buzz.volume_db,-75.0 if hum_pause>0 else hum_level,mix_rate)
	motor.volume_db=lerpf(motor.volume_db,motor_level,mix_rate)
	if kit.transitioning:
		distant.stop()
		return
	next_sound-=delta
	if next_sound<=0:
		next_sound=rng.randf_range(21,49)
		last_sound=(last_sound+rng.randi_range(1,2))%3
		var cue: String = ["bell","scrape","knocks"][last_sound]
		distant.stream=sounds[cue]
		distant.pitch_scale=rng.randf_range(.72,1.02)
		distant.position=listener.position+Vector3.FORWARD.rotated(Vector3.UP,rng.randf_range(0,TAU))*18.0
		distant.volume_db=-24.0 if kit.inside else -20.0
		distant.play()
