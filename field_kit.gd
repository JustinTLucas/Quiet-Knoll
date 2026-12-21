extends CanvasLayer

signal maintenance_key_taken

const Melee = preload("res://melee.gd")
var weapon_near:=&""
const Medicine = preload("res://medicine.gd")
const Pulse = preload("res://pulse_strip.gd")
var supplies := {}
var collected := {}
var cache_id := ""
var pickup: Node3D
var take := Button.new()
var dead := false
var last_hit := 0.0
var last_stain := 0.0
const Motel = preload("res://motel.gd")
const Sites = preload("res://town_sites.gd")
const Interior = preload("res://town_interior.gd")
var room: Interior
var current_site := &""
var seen := {}
const ITEMS := {
	&"cutters":["Bolt cutters", "Taken from the hardware store on Main Street. Use them at the chained door of Room 06."],
	&"map":["Quiet Knoll map", "Visitor guide • Lake Road to Old Mill Road."],
	&"torch":["Flashlight", "Clipped to Evan’s coat. The switch still works."],
	&"note":["Night shift  /  11:40 PM", "Mara —\n\nI left the brass reception key on the shelf outside Maintenance, to the right of the office.\n\nDon’t answer the bell after midnight. We have no guests.\n\n— Len"],
	&"key":["Brass key", "A red tag stamped PINE REST • FRONT DESK. Use it at the reception door."],
	&"ledger":["Guest register", "Room 06     /     Evan\nArrival         /     Tomorrow\nDeparture   /     —\n\nThat’s my signature. I’ve never been here before."]
}
var inventory: Array[StringName] = []
var inside := false
var unlocked := false
var active := &""
var player: CharacterBody3D
var view: Node3D
var motel: Motel
var light := SpotLight3D.new()
var root := Control.new()
var action := Button.new()
var bag := Button.new()
var toggle := Button.new()
var modal := ColorRect.new()
var panel := VBoxContainer.new()
var unit := 1.0
var preview: Node3D
var blackout := ColorRect.new()
var transitioning := false
var modal_open := false

func setup(actor: CharacterBody3D, location: Motel) -> void:
	player = actor
	view = player.get_node("ViewControls")
	motel = location

func _ready() -> void:
	for site in Sites.SITES:
		var data: Array = Sites.SITES[site]
		motel.station(site,data[1],1.63 if data[2]=="room" else 2.1)
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 4
	player.pose.mount(light)
	light.spot_range = 17
	light.spot_angle = 25
	light.spot_angle_attenuation = 1.9
	light.spot_attenuation = 1.42
	light.light_color = Color("fff0ce")
	light.light_energy = 19
	light.shadow_bias = 0.045
	light.shadow_enabled = true
	light.hide()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player.vitals.died.connect(_die)
	take.pressed.connect(_take_supply)
	take.hide()
	for button in [bag,toggle,action,take]:
		root.add_child(button)
		_style(button)
	bag.text = "Inventory"
	bag.pressed.connect(_inventory)
	toggle.text = "Light: off"
	toggle.hide()
	toggle.pressed.connect(_flashlight)
	action.pressed.connect(_use)
	action.hide()
	root.add_child(modal)
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.color = Color("101818f5")
	modal.hide()
	var scroll := ScrollContainer.new()
	modal.add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(panel)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(blackout)
	blackout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blackout.color = Color.BLACK
	blackout.hide()
	get_viewport().size_changed.connect(_layout)
	_layout()

func _style(button: Button) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_color_override("font_color",Color("f4e5c8"))
	var style := StyleBoxFlat.new()
	style.bg_color = Color("131b1ce0")
	style.set_border_width_all(1)
	style.border_color = Color("b2a488")
	style.set_corner_radius_all(5)
	button.add_theme_stylebox_override("normal",style)
	button.add_theme_stylebox_override("hover",style)

func _layout() -> void:
	var size := get_viewport().get_visible_rect().size
	unit = clampf(minf(size.x,size.y)/550.0,0.9,2.6)
	var edge := 22*unit
	for button in [bag,toggle,action,take]:
		button.add_theme_font_size_override("font_size",roundi(17*unit))
		button.size = Vector2(119,47)*unit
	bag.position = Vector2(edge,edge)
	toggle.position = Vector2(size.x-edge-toggle.size.x,edge)
	action.size = Vector2(196,57)*unit
	action.position = size-action.size-Vector2(25,69)*unit
	take.size = Vector2(255,54)*unit
	take.position = size-take.size-Vector2(25,137)*unit
	var margin := maxf(edge,(size.x-470*unit)*.5)
	modal.get_child(0).offset_left = margin
	modal.get_child(0).offset_right = -margin
	modal.get_child(0).offset_top = edge
	modal.get_child(0).offset_bottom = -edge
	panel.add_theme_constant_override("separation",int(13*unit))

func _nearby_item() -> Vector3:
	if room:
		if room.wing != 0:
			if seen.has(_wing_key()): return Vector3.INF
			return room.to_global(room.layout.clue + Vector3.UP*1.1)
		if seen.has(current_site): return Vector3.INF
		return room.to_global(Vector3(0,1.12,-4.0))
	var best := Vector3.INF
	var nearest := 3.6
	for id in [&"torch", &"note", &"key", &"ledger", &"map"]:
		if id in inventory or not motel.stations.has(id): continue
		var spot: Dictionary = motel.stations[id]
		if spot.inside != inside: continue
		var distance := player.global_position.distance_to(spot.pos)
		if distance >= nearest: continue
		nearest = distance
		match id:
			&"map": best = get_parent().get_node("LakeRoad").map_pickup.global_position
			&"torch": best = motel.torch.global_position
			&"key": best = motel.key.global_position
			&"note": best = motel.to_global(Vector3(-2.4,.83,-8.92))
			&"ledger": best = motel.to_global(Vector3(0,1.15,-20.3))
	return best

func _track_lobby(delta: float, item: Vector3, snap := false) -> void:
	var cam := room.cam if room else motel.lobby_camera
	var aim := player.global_position + Vector3(0,1.0,-.42)
	if item.is_finite():
		var weight := 1.0 - smoothstep(1.1,3.6,player.global_position.distance_to(item))
		aim = aim.lerp(item, weight * .18)
	var desired := Basis.looking_at(aim - cam.global_position, Vector3.UP)
	cam.global_basis = cam.global_basis.slerp(desired, 1.0 if snap else 1.0-exp(-8.0*delta)).orthonormalized()

func _wing_key() -> StringName:
	return StringName("%s:%d" % [current_site,room.wing])

func _process(delta: float) -> void:
	if modal_open or transitioning: return
	_feedback()
	if dead: return
	weapon_near=player.melee.nearest() if not view.locked() else &""
	take.visible = weapon_near!=&"" or (is_instance_valid(pickup) and pickup.global_position.distance_to(player.global_position+Vector3.UP)<1.75)
	if weapon_near!=&"": take.text="Take "+Melee.DATA[weapon_near][0]
	elif take.visible: take.text="Take "+Medicine.DATA[Medicine.CACHE[cache_id]][0]
	var item := _nearby_item()
	if inside:
		_track_lobby(delta,item)
	else:
		view.interest = item
	active = motel.nearest(player.global_position,inside)
	if room:
		var local := room.to_local(player.global_position)
		active = &""
		if room.wing != 0:
			if local.z > room.layout.entry-.69: active = &"return"
			elif local.distance_to(room.layout.clue)<1.71: active = &"wing_clue"
		else:
			if local.z > 3.06: active = &"exit"
			elif local.distance_to(Interior.DESK)<2.15: active = &"inspect_site"
			for side in room.layout.wings:
				if local.distance_to(room.layout.door_point(side)) < 1.73:
					active = &"left_door" if side<0 else &"right_door"
	elif active==&"mart" and &"map" not in inventory:
		active = &"map"
	if view.locked(): active = &""
	var prompt := ""
	if Sites.SITES.has(active): prompt = "Enter " + Sites.SITES[active][0]
	match active:
		&"left_door": prompt = room.layout.wings[-1]
		&"right_door": prompt = room.layout.wings[1]
		&"return": prompt = "Go back"
		&"wing_clue": prompt = "Examine"
		&"case": prompt = "Check suitcase"
		&"six": prompt = "Cut chain" if &"cutters" in inventory and not seen.has(&"chain") else ("Enter Room 06" if seen.has(&"chain") else "Try Room 06")
		&"inspect_site": prompt = "Take cutters" if current_site==&"hardware" and &"cutters" not in inventory else "Examine"
		&"map": prompt = "Take town map"
		&"torch": prompt = "Take flashlight"
		&"note": prompt = "Read note"
		&"key": prompt = "Examine" if &"key" in inventory else "Take brass key"
		&"door": prompt = "Enter" if unlocked else ("Unlock" if &"key" in inventory else "Try door")
		&"exit": prompt = "Go outside"
		&"ledger": prompt = "Read register"
	action.visible = not prompt.is_empty()
	action.text = prompt

func _flashlight() -> void:
	if &"torch" not in inventory: return
	light.visible = not light.visible
	toggle.text = "Light: on" if light.visible else "Light: off"

func _use() -> void:
	if dead or transitioning or modal_open: return
	match active:
		&"left_door", &"right_door": _cross(true,current_site,-1 if active==&"left_door" else 1)
		&"return": _cross(true,current_site)
		&"wing_clue":
			seen[_wing_key()]=true
			var entry: Array = Interior.Plans.NOTES[room.layout.wings[room.wing]]
			if current_site==&"six":
				_message("Mirror", "There’s a clean patch in the steam at exactly my height. Below it, someone wrote: ‘You left the tap running.’")
			else: _message(entry[0],entry[1])
		&"case":
			_message("Left behind", "The tag says Room 06. Someone scratched the name off.\n\nI know that split in the leather. I did it trying to shut the trunk.")
		&"six":
			if &"cutters" in inventory:
				seen[&"chain"] = true
				_cross(true,active)
			else:
				var thought := "The door opens a few inches, then the chain catches. There’s a light on inside."
				if &"ledger" in inventory: thought = "The register says this is my room. Who put the chain on from inside?"
				_message("Room 06",thought+"\n\nI could try the hardware store at the east end of Main Street.")
		&"inspect_site":
			var data: Array = Sites.SITES[current_site]
			seen[current_site] = true
			if current_site==&"hardware" and &"cutters" not in inventory:
				inventory.append(&"cutters")
				room.display_item.hide()
				_message("Bolt cutters taken",data[4])
			elif current_site==&"hardware": _message("Workbench","Only a few flecks of red paint remain.")
			else: _message(data[3],data[4])
		&"door":
			if unlocked: _cross(true)
			elif &"key" in inventory:
				unlocked = true
				motel.open_door()
			else: _message("Reception", "Locked. There’s a folded note in the red newspaper box to my left.")
		&"exit": _cross(false)
		&"key", &"torch", &"note", &"ledger", &"map":
			if active == &"key" and active in inventory:
				_message("Maintenance", "The door is bolted from inside. The brass key is for reception.")
				return
			if active not in inventory: inventory.append(active)
			if active == &"torch":
				player.pose.torch.show()
				motel.torch.hide()
				motel.stations.erase(active)
				toggle.show()
				_flashlight()
			elif active == &"map":
				get_parent().get_node("LakeRoad").map_pickup.hide()
				motel.stations.erase(active)
			elif active == &"key":
				motel.key.hide()
				maintenance_key_taken.emit()
			_show_item(active,false)
		_:
			if Sites.SITES.has(active): _cross(true,active)

func _cross(entering: bool, site: StringName = &"", wing := 0) -> void:
	transitioning = true
	player.melee.cancel()
	take.hide()
	pickup=null
	active = &""
	action.hide()
	view.reset_controls()
	view.cinematic = true
	player.set_physics_process(false)
	blackout.show()
	blackout.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(blackout,"modulate:a",1.0,.23)
	await tween.finished
	inside = entering
	player.indoors = inside
	player.velocity = Vector3.ZERO
	var spawn := Vector3(0,.08,-17.3) if inside else Vector3(0,.05,-11.95)
	var facing := PI if inside else 0.0
	if inside and site != &"":
		var previous := 0
		if room:
			previous = room.wing
			room.get_parent().remove_child(room)
			room.queue_free()
		current_site = site
		room = Interior.new()
		room.id = site
		room.wing = wing
		get_parent().add_child(room)
		_place_supply()
		if wing==0 and site in [&"garage",&"hardware"]:
			player.melee.place(room,&"pipe" if site==&"garage" else &"axe",Vector3(-.93,1.25,-3.86))
		if is_instance_valid(room.display_item) and &"cutters" in inventory: room.display_item.hide()
		spawn = Interior.ORIGIN + Vector3(0,.06,2.22)
		if wing!=0:
			spawn.z = room.layout.entry-1.38
		elif previous!=0:
			spawn = Interior.ORIGIN + room.layout.door_point(previous) + Vector3(0,.06,.72)
			facing = 0.0
	elif not entering and room:
		spawn = Sites.outside(current_site)
		if Sites.SITES[current_site][2]=="room": facing = -signf(spawn.x)*PI/2
		room.queue_free()
		room = null
		current_site = &""
	player.position = spawn
	player.get_node("Evan").rotation.y = facing
	view.yaw = 0.0 if inside else PI
	view.indoor_axis = Vector2.ZERO
	view.pitch = -.14
	view.cinematic = inside
	view.interest = Vector3.INF
	if inside:
		_track_lobby(0.0,_nearby_item(),true)
		if room: room.cam.make_current()
		else: motel.lobby_camera.make_current()
	else: view.camera.make_current()
	player.set_physics_process(true)
	await create_tween().tween_property(blackout,"modulate:a",0.0,.38).finished
	blackout.hide()
	transitioning = false

func _start_page(title: String) -> void:
	if transitioning: return
	view.reset_controls()
	get_tree().paused = true
	modal_open = true
	modal.show()
	preview = null
	for child in panel.get_children():
		panel.remove_child(child)
		child.queue_free()
	modal.get_child(0).scroll_vertical = 0
	_label("Q U I E T    K N O L L",12,"c09864")
	_label(title,27,"f3e6cb")

func _label(text: String, size: int, tint: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",int(size*unit))
	label.add_theme_color_override("font_color",Color(tint))
	panel.add_child(label)

func _button(text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = text
	_style(button)
	button.custom_minimum_size.y = unit*46
	button.add_theme_font_size_override("font_size",int(17*unit))
	button.pressed.connect(callback)
	panel.add_child(button)

func _feedback() -> void:
	var v:Node=player.vitals
	if last_hit!=v.impact:
		last_hit=v.impact
		get_parent().get_node("RetroDisplay").screen.material.set_shader_parameter("impact",last_hit)
	if last_stain!=v.stains:
		last_stain=v.stains
		var jacket := player.get_node("Evan/Skeleton3D/Evan_v8").material_override as ShaderMaterial
		if jacket: jacket.set_shader_parameter("stain",last_stain)

func _die() -> void:
	dead=true
	bag.hide()
	toggle.hide()
	action.hide()
	take.hide()
	view.reset_controls()
	view._select(null)
	view.set_process_input(false)
	view.set_process_unhandled_input(false)
	view.hud.hide()
	player.velocity=Vector3.ZERO
	player.set_physics_process(false)
	player.animator.speed_scale=1.0
	player.animator.play(&"Movement/Idle",.14)
	light.hide()
	await get_tree().create_timer(2.08).timeout
	blackout.modulate.a=0
	blackout.show()
	await create_tween().tween_property(blackout,"modulate:a",1.0,.75).finished
	_start_page("Game over")
	modal.color=Color("090d0e")
	_label("Evan died. Restarting will begin a new game at Pine Rest.",18,"c7b6a0")
	_button("Restart game",_restart)
	await create_tween().tween_property(blackout,"modulate:a",0.0,.42).finished
	blackout.hide()

func _restart() -> void:
	get_tree().paused=false
	get_tree().reload_current_scene()

func _place_supply() -> void:
	cache_id="%s:%d" % [current_site,room.wing]
	if collected.has(cache_id) or not Medicine.CACHE.has(cache_id): return
	var id:StringName=Medicine.CACHE[cache_id]
	pickup=Medicine.model(id)
	room.add_child(pickup)
	var bathroom:bool=room.wing!=0 and Sites.SITES[current_site][2]=="room"
	pickup.position=Vector3(.57,1.35+.08,room.layout.back+.53) if bathroom else (Vector3(.69,1.18,room.layout.back+.61) if room.wing!=0 else Vector3(.69,1.16,-3.86))
	pickup.rotation.y=-.26
	take.text="Take "+Medicine.DATA[id][0]

func _take_supply() -> void:
	if dead or transitioning or modal_open: return
	if weapon_near!=&"":
		var weapon:=weapon_near
		if player.melee.nearest()!=weapon: return
		player.melee.collect(weapon)
		take.hide()
		weapon_near=&""
		_weapon_page(weapon)
		return
	if not is_instance_valid(pickup): return
	var id:StringName=Medicine.CACHE[cache_id]
	supplies[id]=supplies.get(id,0)+1
	collected[cache_id]=true
	pickup.queue_free()
	pickup=null
	take.hide()
	_supply_page(id,false)

func _supply_page(id:StringName,from_bag:bool) -> void:
	var data:Array=Medicine.DATA[id]
	_start_page(data[0])
	_inspect(id)
	_label(data[2]+"\nRestores %d health." % data[1],18,"e0dacb")
	_condition()
	if player.vitals.hp<100: _button("Use",_treat.bind(id))
	else: _label("Already at full health.",16,"aaa99f")
	if from_bag: _button("Back to inventory",_inventory)
	_button("Close",_close)

func _treat(id:StringName) -> void:
	if supplies.get(id,0)<=0 or not player.vitals.heal(Medicine.DATA[id][1]): return
	supplies[id]-=1
	_inventory()

func _condition() -> void:
	var health:Node=player.vitals
	var index:int=health.stage
	_label("CONDITION    /    "+health.STATUS[index].to_upper(),15,health.COLORS[index])
	var ecg := Pulse.new()
	ecg.custom_minimum_size.y=63*unit
	ecg.stage=index
	ecg.ink=Color(health.COLORS[index])
	ecg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	panel.add_child(ecg)

func _weapon_page(id:StringName) -> void:
	var data:Array=Melee.DATA[id]
	_start_page(data[0])
	if id!=&"fists": _inspect(id)
	_label("Two-handed" if data[6]==2 else "Close quarters" if id==&"fists" else "One-handed",16,"c09864")
	_label("Lock on to a target. Tap Attack for a quick strike or hold until the ring turns amber and release for a heavy blow. Move close to a fallen target to stomp.",17,"e0dacb")
	if player.melee.equipped!=id: _button("Equip",_equip.bind(id))
	elif id!=&"fists": _button("Unequip",_equip.bind(&"fists"))
	_button("Back to inventory",_inventory)
	_button("Close",_close)

func _equip(id:StringName) -> void:
	player.melee.equip(id)
	_inventory()

func _inventory() -> void:
	if transitioning or dead or player.melee.state=="swing": return
	_start_page("Inventory")
	_condition()
	_label("WEAPONS",13,"c09864")
	for weapon in player.melee.owned:
		_button(Melee.DATA[weapon][0]+("   /   Equipped" if weapon==player.melee.equipped else ""),_weapon_page.bind(weapon))
	_label("MEDICAL SUPPLIES",13,"c09864")
	var empty := true
	for id in Medicine.DATA:
		if supplies.get(id,0)>0:
			empty=false
			_button("%s   × %d" % [Medicine.DATA[id][0],supplies[id]],_supply_page.bind(id,true))
	if empty: _label("No medical supplies.",16,"aaa99f")
	for section in [false,true]:
		_label("DOCUMENTS" if section else "BELONGINGS",13,"c09864")
		var count := 0
		for id in inventory:
			if (id in [&"note",&"ledger",&"map"]) == section:
				_button(ITEMS[id][0],_show_item.bind(id,true))
				count+=1
		if count==0: _label("Nothing collected yet.",16,"aaa99f")
	_button("Resume",_close)

func _message(title: String, body: String) -> void:
	_start_page(title)
	_label(body,19,"e0dacb")
	_button("Continue",_close)

func _show_item(id: StringName, from_bag: bool) -> void:
	_start_page(ITEMS[id][0])
	if id==&"map":
		var chart := preload("res://tour_map.gd").new()
		chart.here = Sites.outside(current_site) if room else player.global_position
		chart.custom_minimum_size.y = 610*unit
		panel.add_child(chart)
	if id in [&"torch",&"key"]: _inspect(id)
	_label(ITEMS[id][1],18,"e0dacb")
	if id==&"torch": _button("Toggle flashlight",_flashlight)
	if id==&"key" and not unlocked and active==&"door": _button("Use key",_use_key)
	if from_bag: _button("Back to inventory",_inventory)
	_button("Close",_close)

func _use_key() -> void:
	_close()
	_use()

func _inspect(id: StringName) -> void:
	var holder := SubViewportContainer.new()
	holder.custom_minimum_size.y = 152*unit
	holder.stretch = true
	panel.add_child(holder)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.transparent_bg = true
	holder.add_child(viewport)
	if Melee.DATA.has(id):
		preview=Node3D.new()
		var model:=Melee.model(id)
		preview.add_child(model)
		model.rotation.z=-1.16
		model.scale=Vector3.ONE*(.63 if id==&"iron" else .49)
		model.position=-model.transform.basis.y*(.14 if id==&"iron" else .28)
	else: preview = Medicine.model(id) if Medicine.DATA.has(id) else Motel.item(id)
	viewport.add_child(preview)
	var cam := Camera3D.new()
	cam.position = Vector3(-.07 if id==&"key" else 0.0,.06,.58)
	cam.rotation.x = -.10
	cam.fov = 36
	viewport.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-32,-32,0)
	sun.light_energy = 2.1
	viewport.add_child(sun)
	holder.gui_input.connect(_turn_item)
	_label("Drag to rotate",13,"b9ae98")

func _turn_item(event: InputEvent) -> void:
	if not is_instance_valid(preview) or event.device==InputEvent.DEVICE_ID_EMULATION: return
	if event is InputEventScreenDrag or (event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT):
		preview.rotation.y += event.relative.x*.017/unit
		preview.rotation.x += event.relative.y*.017/unit

func _close() -> void:
	modal.hide()
	modal_open = false
	get_tree().paused = false

func _unhandled_key_input(event: InputEvent) -> void:
	if dead or not event.pressed or event.echo or transitioning: return
	if modal_open:
		if event.keycode in [KEY_ESCAPE,KEY_I,KEY_E]: _close()
	elif event.keycode == KEY_I: _inventory()
	elif event.keycode == KEY_F: _flashlight()
	elif event.keycode == KEY_E: _use()
	elif event.keycode == KEY_T and take.visible: _take_supply()
