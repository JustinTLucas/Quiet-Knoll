extends CanvasLayer

# Keep the gameplay cameras in screen coordinates for touch picking and HUD projection.
# Only their shared 3D world is drawn into the low-resolution buffer.
const WIDTH := 240
var buffer := SubViewport.new()
var lens := Camera3D.new()
var screen := TextureRect.new()
var host: Viewport
var previous_disable := false

func _ready() -> void:
	layer = -1
	process_priority = 100
	host = get_viewport()
	previous_disable = host.disable_3d
	buffer.name = "WorldPixels"
	buffer.world_3d = host.world_3d
	buffer.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	buffer.gui_disable_input = true
	buffer.msaa_3d = Viewport.MSAA_DISABLED
	buffer.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	add_child(buffer)
	buffer.add_child(lens)
	lens.make_current()
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.texture = buffer.get_texture()
	var grade := ShaderMaterial.new()
	grade.shader = preload("res://retro_color.gdshader")
	screen.material = grade
	_apply_geometry(get_parent())
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.size_changed.connect(_resize)
	_resize()
	host.disable_3d = true
	_process(0.0)

func _apply_geometry(world: Node) -> void:
	# Use instance overrides so inventory previews and imported assets stay intact.
	for node in world.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if not part.mesh or part.mesh.get_surface_count() != 1: continue
		var base := part.get_active_material(0) as StandardMaterial3D
		if not base or base.vertex_color_use_as_albedo or base.emission_enabled or base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED: continue
		var retro := ShaderMaterial.new()
		retro.shader = preload("res://retro_geometry.gdshader")
		retro.set_shader_parameter("tint",base.albedo_color)
		if base.albedo_texture:
			retro.set_shader_parameter("skin",base.albedo_texture)
			retro.set_shader_parameter("snap",0.32)
		part.material_override = retro

func _resize() -> void:
	var size := host.get_visible_rect().size
	if size.x > 0 and size.y > 0:
		if OS.has_feature("web") and size.x>size.y:
			# On wide displays keep 240 vertical pixels instead of cropping detail to 135.
			buffer.size=Vector2i(roundi(WIDTH*size.x/size.y),WIDTH)
		else:
			buffer.size = Vector2i(WIDTH, maxi(2,roundi(WIDTH*size.y/size.x)))

func _process(_delta: float) -> void:
	var active := host.get_camera_3d()
	if active == null: return
	lens.global_transform = active.global_transform
	lens.fov = active.fov
	lens.near = active.near
	lens.far = active.far
	lens.keep_aspect = active.keep_aspect
	lens.cull_mask = active.cull_mask

func _exit_tree() -> void:
	if is_instance_valid(host):
		host.disable_3d = previous_disable
		if host.size_changed.is_connected(_resize): host.size_changed.disconnect(_resize)
