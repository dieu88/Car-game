extends Node
## Réglages visuel uniquement. Le gameplay et les RNG ne sont jamais modifiés ici.

const SAVE_PATH := "user://neon_rush_3d_settings.cfg"
const DecorLodController = preload("res://scripts/quality/decor_lod_controller.gd")

const PRESETS := {
	"low": {
		"render_scale": 0.70,
		"msaa": 0,
		"directional_shadows": false,
		"directional_shadow_mode": 1,
		"directional_shadow_distance": 70.0,
		"directional_shadow_atlas": 1024,
		"spot_shadows": false,
		"positional_shadow_atlas": 512,
		"extended_shadow_casters": false,
		"bloom_enabled": true,
		"bloom_intensity": 0.18,
		"bloom_amount": 0.0,
		"bloom_threshold": 1.20,
		"nebula_volume": false,
		"nebula_density": 0.004,
		"nebula_noise": Vector3i(24, 16, 24),
		"nebula_sky_octaves": 2,
		"greeble_density": 0.25,
		"camera_far": 320.0,
		"lod_scale": 0.55,
		"decor_model_lod": true,
		"vehicle_lod_near": 35.0,
		"vehicle_lod_far": 80.0,
		"max_lights": 4,
		"show_fps": true,
	},
	"medium": {
		"render_scale": 0.85,
		"msaa": 1,
		"directional_shadows": true,
		"directional_shadow_mode": 1,
		"directional_shadow_distance": 70.0,
		"directional_shadow_atlas": 2048,
		"spot_shadows": true,
		"positional_shadow_atlas": 1024,
		"extended_shadow_casters": false,
		"bloom_enabled": true,
		"bloom_intensity": 0.30,
		"bloom_amount": 0.02,
		"bloom_threshold": 1.10,
		"nebula_volume": true,
		"nebula_density": 0.004,
		"nebula_noise": Vector3i(24, 16, 24),
		"nebula_sky_octaves": 4,
		"greeble_density": 0.50,
		"camera_far": 480.0,
		"lod_scale": 0.75,
		"decor_model_lod": true,
		"vehicle_lod_near": 70.0,
		"vehicle_lod_far": 140.0,
		"max_lights": 8,
		"show_fps": true,
	},
	"high": {
		"render_scale": 1.0,
		"msaa": 1,
		"directional_shadows": true,
		"directional_shadow_mode": 2,
		"directional_shadow_distance": 120.0,
		"directional_shadow_atlas": 4096,
		"spot_shadows": true,
		"positional_shadow_atlas": 2048,
		"extended_shadow_casters": true,
		"bloom_enabled": true,
		"bloom_intensity": 0.42,
		"bloom_amount": 0.04,
		"bloom_threshold": 1.0,
		"nebula_volume": true,
		"nebula_density": 0.008,
		"nebula_noise": Vector3i(48, 32, 48),
		"nebula_sky_octaves": 4,
		"greeble_density": 1.0,
		"camera_far": 1200.0,
		"lod_scale": 1.0,
		"decor_model_lod": false,
		"vehicle_lod_near": 230.0,
		"vehicle_lod_far": 260.0,
		"max_lights": 0,
		"show_fps": true,
	},
}

var game: Node
var settings: Dictionary = {}
var current_preset := "high"
var save_path := SAVE_PATH
var fps_label: Label
var fps_smoothed := 0.0
var fps_update_accumulator := 0.0
var lod_controllers: Array[Node] = []
var decor_lod_update_accumulator := 0.0


func _ready() -> void:
	settings = PRESETS["high"].duplicate(true)
	load_settings()
	_build_fps_counter()


func _process(delta: float) -> void:
	if fps_label == null or not fps_label.visible:
		return
	fps_update_accumulator += delta
	if fps_update_accumulator >= 0.25:
		fps_update_accumulator = 0.0
		fps_smoothed = Performance.get_monitor(Performance.TIME_FPS)
		_update_fps_text()


func _build_fps_counter() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	fps_label = Label.new()
	fps_label.position = Vector2(690, 22)
	fps_label.size = Vector2(240, 26)
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fps_label.add_theme_font_size_override("font_size", 12)
	fps_label.add_theme_color_override("font_color", Color(0.68, 0.72, 0.74))
	fps_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.90))
	fps_label.add_theme_constant_override("outline_size", 2)
	layer.add_child(fps_label)
	fps_label.visible = bool(settings.get("show_fps", true))
	_update_fps_text()


func preset_display_name() -> String:
	match current_preset:
		"low":
			return "BAS"
		"medium":
			return "MOYEN"
		"high":
			return "ÉLEVÉ"
		_:
			return "PERSONNALISÉ"


func _update_fps_text() -> void:
	if fps_label != null:
		fps_label.text = "FPS %d  ·  %s" % [int(round(fps_smoothed)), preset_display_name()]


func load_settings() -> void:
	settings = PRESETS["high"].duplicate(true)
	current_preset = "high"
	var config := ConfigFile.new()
	if config.load(save_path) != OK:
		return
	current_preset = String(config.get_value("quality", "preset", "high"))
	if current_preset in PRESETS:
		settings = PRESETS[current_preset].duplicate(true)
	elif current_preset == "custom":
		for key in settings.keys():
			settings[key] = config.get_value("quality", key, settings[key])
	else:
		current_preset = "high"
	_sanitize_settings()


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("quality", "preset", current_preset)
	for key in settings.keys():
		config.set_value("quality", key, settings[key])
	var error := config.save(save_path)
	if error != OK:
		push_warning("Impossible de sauvegarder les réglages de qualité : %s" % error_string(error))


func set_preset(preset: String, persist: bool = true) -> void:
	if not preset in PRESETS:
		return
	current_preset = preset
	settings = PRESETS[preset].duplicate(true)
	apply_all()
	if persist:
		save_settings()


func set_parameter(key: String, value: Variant, persist: bool = true) -> void:
	if not settings.has(key):
		return
	settings[key] = value
	current_preset = "custom"
	_sanitize_settings()
	apply_all()
	if persist:
		save_settings()


func _sanitize_settings() -> void:
	settings["render_scale"] = clampf(float(settings["render_scale"]), 0.50, 1.0)
	settings["msaa"] = clampi(int(settings["msaa"]), 0, 1)
	settings["directional_shadow_mode"] = clampi(int(settings["directional_shadow_mode"]), 1, 2)
	settings["directional_shadow_distance"] = clampf(float(settings["directional_shadow_distance"]), 30.0, 120.0)
	settings["directional_shadow_atlas"] = clampi(int(settings["directional_shadow_atlas"]), 512, 4096)
	settings["positional_shadow_atlas"] = clampi(int(settings["positional_shadow_atlas"]), 512, 2048)
	settings["bloom_intensity"] = clampf(float(settings["bloom_intensity"]), 0.0, 1.0)
	settings["bloom_amount"] = clampf(float(settings["bloom_amount"]), 0.0, 0.20)
	settings["bloom_threshold"] = clampf(float(settings["bloom_threshold"]), 0.50, 3.0)
	settings["nebula_density"] = clampf(float(settings["nebula_density"]), 0.0, 0.02)
	var noise: Vector3i = settings["nebula_noise"]
	settings["nebula_noise"] = Vector3i(clampi(noise.x, 8, 64), clampi(noise.y, 8, 64), clampi(noise.z, 8, 64))
	settings["nebula_sky_octaves"] = clampi(int(settings["nebula_sky_octaves"]), 0, 4)
	settings["greeble_density"] = clampf(float(settings["greeble_density"]), 0.0, 1.0)
	settings["camera_far"] = clampf(float(settings["camera_far"]), 250.0, 1200.0)
	settings["lod_scale"] = clampf(float(settings["lod_scale"]), 0.40, 1.0)
	settings["vehicle_lod_near"] = clampf(float(settings["vehicle_lod_near"]), 20.0, 230.0)
	settings["vehicle_lod_far"] = clampf(maxf(float(settings["vehicle_lod_far"]), float(settings["vehicle_lod_near"]) + 5.0), 30.0, 400.0)
	settings["max_lights"] = clampi(int(settings["max_lights"]), 0, 22)


func apply_all() -> void:
	if game == null:
		return
	if game.biome_decor != null:
		if bool(settings["decor_model_lod"]):
			wrap_decor_lods(game.biome_decor)
		else:
			unwrap_decor_lods(game.biome_decor)
	_apply_viewport()
	apply_atmosphere()
	apply_to_node(game)
	_update_fps_text()


func apply_atmosphere() -> void:
	if game == null:
		return
	_apply_environment()
	_apply_sky_quality()
	_apply_nebula_quality()
	_apply_base_light_quality()


func _apply_viewport() -> void:
	var viewport := game.get_viewport()
	viewport.scaling_3d_scale = float(settings["render_scale"])
	viewport.msaa_3d = int(settings["msaa"])
	viewport.positional_shadow_atlas_size = int(settings["positional_shadow_atlas"])
	RenderingServer.directional_shadow_atlas_set_size(int(settings["directional_shadow_atlas"]), true)
	if game.camera != null:
		game.camera.far = float(settings["camera_far"])


func _apply_environment() -> void:
	var environment: Environment = game.environment
	if environment != null:
		environment.glow_enabled = bool(settings["bloom_enabled"])
		environment.glow_intensity = float(settings["bloom_intensity"])
		environment.glow_bloom = float(settings["bloom_amount"])
		environment.glow_hdr_threshold = float(settings["bloom_threshold"])
	if game.key_light != null:
		game.key_light.shadow_enabled = bool(settings["directional_shadows"])
		game.key_light.directional_shadow_mode = int(settings["directional_shadow_mode"])
		game.key_light.directional_shadow_max_distance = float(settings["directional_shadow_distance"])


func _apply_sky_quality() -> void:
	if game.environment == null or game.environment.sky == null:
		return
	var material := game.environment.sky.sky_material as ShaderMaterial
	if material != null:
		material.set_shader_parameter("nebula_octaves", int(settings["nebula_sky_octaves"]))


func _apply_nebula_quality() -> void:
	if game.nebula != null and game.nebula.has_method("apply_quality_settings"):
		game.nebula.apply_quality_settings(self)


func _cache_light(light: Light3D) -> void:
	if not light.has_meta("quality_original_visible"):
		light.set_meta("quality_original_visible", light.visible)
	if not light.has_meta("quality_original_shadow"):
		light.set_meta("quality_original_shadow", light.shadow_enabled)


func _player_spotlights() -> Array[Light3D]:
	var lights: Array[Light3D] = []
	if game.player != null:
		_collect_spotlights(game.player, lights)
	return lights


func _collect_spotlights(node: Node, lights: Array[Light3D]) -> void:
	if node is SpotLight3D:
		lights.append(node)
	for child in node.get_children():
		_collect_spotlights(child, lights)


func _base_lights() -> Array[Light3D]:
	var lights: Array[Light3D] = []
	if game.key_light != null:
		lights.append(game.key_light)
	if game.fill_light != null:
		lights.append(game.fill_light)
	lights.append_array(_player_spotlights())
	return lights


func _apply_base_light_quality() -> void:
	for light in _base_lights():
		_cache_light(light)
		light.visible = bool(light.get_meta("quality_original_visible"))
		if light == game.key_light:
			light.shadow_enabled = bool(settings["directional_shadows"]) and bool(light.get_meta("quality_original_shadow"))
		elif light is SpotLight3D:
			light.shadow_enabled = bool(settings["spot_shadows"]) and bool(light.get_meta("quality_original_shadow"))
		else:
			light.shadow_enabled = bool(light.get_meta("quality_original_shadow"))


func apply_to_node(node: Node) -> void:
	_apply_node_recursive(node)
	_apply_light_budget()


func _apply_node_recursive(node: Node) -> void:
	if node is Light3D:
		_cache_light(node)
	if node.has_method("apply_quality_settings"):
		node.apply_quality_settings(self)
	if node is GeometryInstance3D:
		_apply_geometry_quality(node)
		_apply_greeble_density(node)
	for child in node.get_children():
		_apply_node_recursive(child)


func _apply_geometry_quality(geometry: GeometryInstance3D) -> void:
	if not geometry.has_meta("quality_original_range_end"):
		geometry.set_meta("quality_original_range_end", geometry.visibility_range_end)
	if not geometry.has_meta("quality_original_cast_shadow"):
		geometry.set_meta("quality_original_cast_shadow", geometry.cast_shadow)
	if not geometry.has_meta("quality_ignore_lod"):
		var original_end := float(geometry.get_meta("quality_original_range_end"))
		geometry.visibility_range_end = original_end * float(settings["lod_scale"])
	var original_shadow: int = geometry.get_meta("quality_original_cast_shadow")
	if bool(settings["extended_shadow_casters"]):
		geometry.cast_shadow = original_shadow
	elif _is_reduced_shadow_caster(geometry):
		geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		geometry.cast_shadow = original_shadow


func _is_reduced_shadow_caster(geometry: GeometryInstance3D) -> bool:
	if geometry.has_meta("framed_windows") or geometry.has_meta("quality_small_caster"):
		return true
	var current: Node = geometry
	while current != null:
		if current.has_meta("quality_road_caster"):
			return true
		current = current.get_parent()
	if geometry is MeshInstance3D:
		var mesh_instance := geometry as MeshInstance3D
		if mesh_instance.mesh != null:
			var size := mesh_instance.mesh.get_aabb().size
			var largest := maxf(size.x, maxf(size.y, size.z))
			return largest < 5.0
	return false


func _is_greeble(node: Node) -> bool:
	for meta in node.get_meta_list():
		if "greeble" in String(meta):
			return true
	return false


func _apply_greeble_density(node: Node) -> void:
	if not node is MultiMeshInstance3D or not _is_greeble(node):
		return
	var instance := node as MultiMeshInstance3D
	var multi := instance.multimesh
	if multi == null:
		return
	if not instance.has_meta("quality_greeble_transforms"):
		var transforms: Array[Transform3D] = []
		var colors: Array[Color] = []
		for index in range(multi.instance_count):
			transforms.append(multi.get_instance_transform(index))
			if multi.use_colors:
				colors.append(multi.get_instance_color(index))
		instance.set_meta("quality_greeble_transforms", transforms)
		instance.set_meta("quality_greeble_colors", colors)
		instance.set_meta("quality_original_visible_count", multi.visible_instance_count)
	var density := float(settings["greeble_density"])
	var transforms: Array[Transform3D] = instance.get_meta("quality_greeble_transforms")
	var colors: Array[Color] = instance.get_meta("quality_greeble_colors")
	if density >= 0.999:
		if bool(instance.get_meta("quality_density_applied", false)):
			for index in range(transforms.size()):
				multi.set_instance_transform(index, transforms[index])
				if multi.use_colors and index < colors.size():
					multi.set_instance_color(index, colors[index])
			multi.visible_instance_count = int(instance.get_meta("quality_original_visible_count"))
			instance.set_meta("quality_density_applied", false)
		return
	var selected: Array[int] = []
	var threshold := int(round(density * 1000.0))
	var path := String(instance.get_path())
	for index in range(transforms.size()):
		if posmod(hash(path + ":" + str(index)), 1000) < threshold:
			selected.append(index)
	for output_index in range(selected.size()):
		var source_index := selected[output_index]
		multi.set_instance_transform(output_index, transforms[source_index])
		if multi.use_colors and source_index < colors.size():
			multi.set_instance_color(output_index, colors[source_index])
	multi.visible_instance_count = selected.size()
	instance.set_meta("quality_density_applied", true)


func _apply_light_budget() -> void:
	var lights: Array[Light3D] = []
	_collect_lights(game, lights)
	var base := _base_lights()
	var budget := int(settings["max_lights"])
	if budget <= 0:
		for light in lights:
			light.visible = bool(light.get_meta("quality_original_visible", light.visible))
		return
	for light in lights:
		_cache_light(light)
		if not light in base:
			light.visible = false
	var remaining := maxi(0, budget - base.size())
	if remaining == 0 or game.camera == null:
		return
	var candidates: Array[Dictionary] = []
	for light in lights:
		if light in base:
			continue
		candidates.append({
			"light": light,
			"distance": game.camera.global_position.distance_to(light.global_position),
		})
	candidates.sort_custom(_sort_light_candidates)
	for index in range(mini(remaining, candidates.size())):
		var light: Light3D = candidates[index]["light"]
		light.visible = bool(light.get_meta("quality_original_visible"))


func _collect_lights(node: Node, lights: Array[Light3D]) -> void:
	if node is Light3D:
		lights.append(node)
	for child in node.get_children():
		_collect_lights(child, lights)


func _sort_light_candidates(a: Dictionary, b: Dictionary) -> bool:
	return float(a["distance"]) < float(b["distance"])


func register_lod_controller(controller: Node) -> void:
	if not controller in lod_controllers:
		lod_controllers.append(controller)


func wrap_decor_lods(node: Node) -> void:
	if not bool(settings["decor_model_lod"]):
		return
	if node.has_meta("quality_lod_kind") and not node.has_meta("quality_lod_wrapped"):
		var controller := DecorLodController.new()
		node.add_child(controller)
		controller.setup(node, self)
		return
	for child in node.get_children():
		wrap_decor_lods(child)


func unwrap_decor_lods(node: Node) -> void:
	for child in node.get_children():
		if child.has_meta("quality_lod_controller"):
			child.unwrap()
		else:
			unwrap_decor_lods(child)


func update_visual_lods(delta: float = 0.0) -> void:
	if game == null:
		return
	for car in game.traffic:
		if is_instance_valid(car) and car.has_method("update_visual_lod"):
			car.update_visual_lod()
	decor_lod_update_accumulator += delta
	if decor_lod_update_accumulator < 0.20:
		return
	decor_lod_update_accumulator = 0.0
	for index in range(lod_controllers.size() - 1, -1, -1):
		var controller := lod_controllers[index]
		if not is_instance_valid(controller):
			lod_controllers.remove_at(index)
		elif controller.is_inside_tree() and controller.has_method("update_visual_lod"):
			controller.update_visual_lod()
