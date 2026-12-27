extends Node3D
## Neon Rush 3D : route courbe avec relief, caméra, course et trafic.

const CarFactory = preload("res://scripts/shared/car_factory.gd")
const PlayerCarScript = preload("res://scripts/gameplay/player_car_3d.gd")
const TrafficCarScript = preload("res://scripts/gameplay/traffic_car_3d.gd")
const HeartPickupScript = preload("res://scripts/gameplay/heart_pickup.gd")
const HudScript = preload("res://scripts/ui/hud.gd")
const WorldStyle = preload("res://scripts/core/world_style.gd")
const BiomeDecorScript = preload("res://scripts/world/biome_decor.gd")
const CyberSky = preload("res://scripts/rendering/cyber_sky.gd")
const NebulaScript = preload("res://scripts/rendering/nebula.gd")
const ColorGradeScript = preload("res://scripts/rendering/color_grade.gd")
const QualityManager = preload("res://scripts/quality/quality_manager.gd")

enum GameState { MENU, PLAYING, PAUSED, GAME_OVER }

const ROAD_WIDTH := 13.2
const LANE_CENTERS := [-4.95, -1.65, 1.65, 4.95]
const LANE_BOUNDARIES := [-3.3, 0.0, 3.3]
const START_Z := 5.0
const SEGMENT_LENGTH := 8.0
const AHEAD_SEGMENTS := 45
const SEGMENT_COUNT := 54
const TRAFFIC_SPAWN_DISTANCE := 155.0
const MAX_LIVES := 3
const HEART_FIRST_DISTANCE := 160.0
const HEART_INTERVAL_MIN := 260.0
const HEART_INTERVAL_MAX := 380.0
const HEART_SPAWN_AHEAD := 150.0
const HEART_FULL_BONUS := 100
const SAVE_PATH := "user://neon_rush_3d.cfg"
const CYAN := Color(0.38, 0.60, 0.62)
const PINK := Color(0.72, 0.30, 0.20)
const HEART_COLOR := Color(0.72, 0.20, 0.16)
const TRAFFIC_COLORS := [
	Color(0.24, 0.22, 0.22), Color(0.30, 0.28, 0.25),
	Color(0.20, 0.24, 0.28), Color(0.23, 0.26, 0.25),
	Color(0.34, 0.35, 0.34)
]

var state := GameState.MENU
var player
var hud
var camera: Camera3D
var environment: Environment
var key_light: DirectionalLight3D
var fill_light: DirectionalLight3D
var sky_orb: MeshInstance3D
var sky_orb_material: StandardMaterial3D
var sky_halo: MeshInstance3D
var sky_halo_material: StandardMaterial3D
var sky_backdrop: MeshInstance3D
var sky_backdrop_material: StandardMaterial3D
var sky_gradient: Gradient
var stars: MultiMeshInstance3D
var smog_clouds: Array = []
var nebula
var color_grade
var quality
var smog_particles: CPUParticles3D
var sky_time := 0.0
var terrain_materials: Dictionary = {}
var traffic: Array = []
var heart_pickups: Array = []
var road_segments: Array = []
var lane_dashes: Array = []
var biome_decor
var current_biome := -1
var particles: Array = []
var floating_texts: Array = []
var rng := RandomNumberGenerator.new()
var visual_rng := RandomNumberGenerator.new()

var spawn_timer := 1.0
var next_heart_distance := HEART_FIRST_DISTANCE
var distance := 0.0
var bonus_score := 0
var score := 0
var best_score := 0
var lives := 3
var invincibility := 0.0
var wall_cooldown := 0.0
var shake := 0.0
var game_time := 0.0
var last_lane := -1
var last_road_center_index := 2147483647


func _ready() -> void:
	rng.randomize()
	visual_rng.randomize()
	quality = QualityManager.new()
	quality.game = self
	add_child(quality)
	_load_best()
	_build_environment()

	player = PlayerCarScript.new()
	add_child(player)
	_build_road()
	_build_biome_decor()
	_build_camera()
	color_grade = ColorGradeScript.new()
	add_child(color_grade)

	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 10
	add_child(hud_layer)
	hud = HudScript.new()
	hud_layer.add_child(hud)
	hud.start_requested.connect(start_game)
	hud.resume_requested.connect(toggle_pause)
	hud.restart_requested.connect(start_game)
	hud.settings_requested.connect(_show_quality_settings)
	_show_menu()
	quality.apply_all()


func _build_environment() -> void:
	var world := WorldEnvironment.new()
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.background_color = Color(0.015, 0.022, 0.032)
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.15
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.08
	environment.adjustment_saturation = 0.78
	# Bloom HDR discret : seuls les matériaux néon dépassent le seuil.
	environment.glow_enabled = true
	environment.glow_normalized = false
	environment.glow_intensity = 0.42
	environment.glow_strength = 1.0
	environment.glow_bloom = 0.04
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	environment.glow_hdr_threshold = 1.0
	environment.glow_hdr_scale = 2.0
	environment.glow_hdr_luminance_cap = 12.0
	for level in range(1, 8):
		environment.set("glow_levels/%d" % level, 0.0)
	environment.set("glow_levels/2", 0.12)
	environment.set("glow_levels/3", 0.28)
	environment.set("glow_levels/4", 0.18)
	environment.set("glow_levels/5", 0.06)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_color = Color(0.42, 0.48, 0.58)
	environment.ambient_light_energy = 0.70
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.10, 0.13, 0.17)
	environment.fog_density = 0.007
	# Ne pas noyer le ciel procédural dans le brouillard de profondeur.
	environment.fog_sky_affect = 0.0
	# Le même ciel procédural alimente le fond, l'ambiance et les reflets IBL.
	environment.sky = CyberSky.create()
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	world.environment = environment
	add_child(world)

	key_light = DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-52, -28, 0)
	key_light.light_color = Color(0.60, 0.70, 0.85)
	key_light.light_energy = 0.75
	key_light.shadow_enabled = true
	key_light.shadow_blur = 2.0
	key_light.shadow_bias = 0.08
	key_light.shadow_normal_bias = 1.5
	key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	key_light.directional_shadow_blend_splits = true
	key_light.directional_shadow_max_distance = 120.0
	add_child(key_light)

	fill_light = DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(-25, 145, 0)
	fill_light.light_color = Color(0.32, 0.40, 0.52)
	fill_light.light_energy = 0.22
	add_child(fill_light)


## Centre de la route à une position Z absolue. Les deux sinusoïdes créent
## des courbes larges et des collines continues, sans raccords brusques.
func road_center(z: float) -> Vector3:
	var travel := START_Z - z
	var x := sin(travel * 0.010) * 8.0 + sin(travel * 0.0035) * 12.0
	var y := sin(travel * 0.022) * 2.0 + sin(travel * 0.007) * 3.0
	return Vector3(x, y, z)


func road_forward(z: float) -> Vector3:
	return (road_center(z - 0.5) - road_center(z + 0.5)).normalized()


func _place_on_road(node: Node3D, z: float, lateral: float = 0.0, vertical: float = 0.0) -> void:
	var forward := road_forward(z)
	var right := forward.cross(Vector3.UP).normalized()
	var up := right.cross(forward).normalized()
	node.basis = Basis(right, up, -forward)
	node.position = road_center(z) + right * lateral + up * vertical
	if node.has_method("update_visual_lod"):
		node.update_visual_lod()


func _place_player_on_road() -> void:
	var z: float = player.progress_z
	var forward := road_forward(z)
	var right := forward.cross(Vector3.UP).normalized()
	var up := right.cross(forward).normalized()
	var road_basis := Basis(right, up, -forward)
	player.position = road_center(z) + right * player.road_offset + up * 0.02
	player.basis = road_basis * Basis(Vector3.UP, player.visual_yaw) * Basis(Vector3.BACK, player.visual_roll)


func _build_road() -> void:
	var ground_material := CarFactory.make_material(Color(0.045, 0.048, 0.050), 0.15, 0.82)
	terrain_materials = {
		WorldStyle.Biome.CITY: ground_material,
		WorldStyle.Biome.LAKE: ground_material,
		WorldStyle.Biome.VILLAGE: CarFactory.make_material(Color(0.065, 0.058, 0.055), 0.08, 0.92),
		WorldStyle.Biome.INDUSTRY: CarFactory.make_material(Color(0.070, 0.065, 0.058), 0.12, 0.88),
		WorldStyle.Biome.DESERT: CarFactory.make_material(Color(0.26, 0.22, 0.17), 0.0, 0.98),
		WorldStyle.Biome.DEAD_FOREST: CarFactory.make_material(Color(0.060, 0.072, 0.062), 0.0, 1.0)
	}
	var road_material := CarFactory.make_material(Color(0.48, 0.50, 0.52), 0.05, 0.55, 0.0, "asphalt")
	road_material.albedo_texture = CarFactory.get_asphalt_texture()
	road_material.uv1_scale = Vector3(4.0, 8.0, 4.0)
	road_material.texture_repeat = true
	var dash_materials := [
		CarFactory.make_material(Color(0.38, 0.37, 0.34), 0.10, 0.72),
		CarFactory.make_material(Color(0.30, 0.30, 0.28), 0.10, 0.78),
		CarFactory.make_material(Color(0.44, 0.42, 0.38), 0.10, 0.68)
	]
	var cyan_material := CarFactory.make_material(Color(0.12, 0.28, 0.30), 0.45, 0.42)
	var pink_material := CarFactory.make_material(Color(0.30, 0.14, 0.22), 0.45, 0.42)

	for index in range(SEGMENT_COUNT):
		var segment := Node3D.new()
		segment.set_meta("quality_road_caster", true)
		add_child(segment)
		# Le terrain suit la même altitude que la route pour former de vraies collines.
		var terrain := CarFactory.add_box(segment, Vector3(180, 0.20, SEGMENT_LENGTH + 0.25), Vector3(0, -0.25, 0), ground_material)
		segment.set_meta("terrain", terrain)
		var road_surface := CarFactory.add_box(segment, Vector3(ROAD_WIDTH, 0.30, SEGMENT_LENGTH + 0.25), Vector3(0, -0.15, 0), road_material)
		segment.set_meta("road_surface", road_surface)
		CarFactory.add_box(segment, Vector3(0.12, 0.04, SEGMENT_LENGTH + 0.25), Vector3(-ROAD_WIDTH * 0.5 - 0.05, 0.03, 0), cyan_material)
		CarFactory.add_box(segment, Vector3(0.12, 0.04, SEGMENT_LENGTH + 0.25), Vector3(ROAD_WIDTH * 0.5 + 0.05, 0.03, 0), pink_material)
		for x in LANE_BOUNDARIES:
			var dash := CarFactory.add_box(segment, Vector3(0.10, 0.035, 4.2), Vector3(x, 0.025, 0), dash_materials[index % dash_materials.size()])
			lane_dashes.append(dash)
		road_segments.append(segment)


func _update_road_segments() -> void:
	var center_index := int(floor(player.progress_z / SEGMENT_LENGTH))
	if center_index == last_road_center_index:
		return
	last_road_center_index = center_index
	for index in range(road_segments.size()):
		var road_index := center_index - AHEAD_SEGMENTS + index
		var z := road_index * SEGMENT_LENGTH
		var segment: Node3D = road_segments[index]
		_place_on_road(segment, z)
		var terrain: MeshInstance3D = segment.get_meta("terrain")
		var biome := WorldStyle.biome_at_travel(START_Z - z)
		terrain.visible = biome != WorldStyle.Biome.LAKE
		if terrain.visible:
			var material: Material = terrain_materials.get(biome, terrain_materials[WorldStyle.Biome.CITY])
			terrain.material_override = material


func _build_biome_decor() -> void:
	biome_decor = BiomeDecorScript.new()
	biome_decor.track = self
	biome_decor.player = player
	biome_decor.start_z = START_Z
	add_child(biome_decor)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 62.0
	camera.near = 0.1
	camera.far = 1200.0
	var dof := CameraAttributesPractical.new()
	dof.dof_blur_far_enabled = true
	dof.dof_blur_far_distance = 80.0
	dof.dof_blur_far_transition = 60.0
	dof.dof_blur_amount = 0.025
	camera.attributes = dof
	add_child(camera)
	camera.current = true
	_build_sky()
	_update_camera(1.0)
	nebula = NebulaScript.new()
	nebula.camera = camera
	nebula.environment = environment
	add_child(nebula)


func _build_sky_backdrop() -> void:
	sky_gradient = Gradient.new()
	sky_gradient.set_color(0, Color(0.008, 0.012, 0.018))
	sky_gradient.set_color(1, Color(0.10, 0.13, 0.17))
	sky_gradient.add_point(0.55, Color(0.030, 0.040, 0.055))
	var gradient_texture := GradientTexture2D.new()
	gradient_texture.gradient = sky_gradient
	gradient_texture.width = 8
	gradient_texture.height = 256
	gradient_texture.fill = GradientTexture2D.FILL_LINEAR
	gradient_texture.fill_from = Vector2(0, 0)
	gradient_texture.fill_to = Vector2(0, 1)
	var backdrop_mesh := QuadMesh.new()
	backdrop_mesh.size = Vector2(1200, 800)
	sky_backdrop_material = CarFactory.make_material(Color.WHITE, 0.0, 1.0)
	sky_backdrop_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky_backdrop_material.albedo_texture = gradient_texture
	sky_backdrop_material.disable_fog = true
	sky_backdrop_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	sky_backdrop_material.render_priority = -20
	sky_backdrop = CarFactory.add_mesh(camera, backdrop_mesh, sky_backdrop_material, Vector3(0, 60, -400))
	sky_backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky_backdrop.visible = false


func _build_sky() -> void:
	_build_sky_backdrop()
	var orb_mesh := SphereMesh.new()
	orb_mesh.radius = 8.0
	orb_mesh.height = 16.0
	orb_mesh.radial_segments = 32
	orb_mesh.rings = 16
	sky_orb_material = CarFactory.make_material(Color(0.42, 0.47, 0.54, 0.28), 0.0, 1.0, 0.10)
	sky_orb_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky_orb_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sky_orb_material.disable_fog = true
	sky_orb = CarFactory.add_mesh(camera, orb_mesh, sky_orb_material, Vector3(-85, 55, -240))
	sky_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Halo procédural additif : pas de texture externe et un rendu compatible OpenGL.
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1, 1, 1, 0.55))
	gradient.set_color(1, Color(1, 1, 1, 0.0))
	gradient.add_point(0.30, Color(1, 1, 1, 0.20))
	var halo_texture := GradientTexture2D.new()
	halo_texture.gradient = gradient
	halo_texture.width = 128
	halo_texture.height = 128
	halo_texture.fill = GradientTexture2D.FILL_RADIAL
	halo_texture.fill_from = Vector2(0.5, 0.5)
	halo_texture.fill_to = Vector2(1.0, 0.5)
	var halo_mesh := QuadMesh.new()
	halo_mesh.size = Vector2(52, 52)
	sky_halo_material = CarFactory.make_material(Color(0.42, 0.47, 0.54, 0.06), 0.0, 1.0)
	sky_halo_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky_halo_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sky_halo_material.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
	sky_halo_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sky_halo_material.albedo_texture = halo_texture
	sky_halo_material.disable_fog = true
	sky_halo = CarFactory.add_mesh(camera, halo_mesh, sky_halo_material, Vector3(-85, 55, -241))
	sky_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	var star_mesh := SphereMesh.new()
	star_mesh.radius = 0.18
	star_mesh.height = 0.36
	star_mesh.radial_segments = 6
	star_mesh.rings = 3
	multi.mesh = star_mesh
	multi.instance_count = 140
	var star_rng := RandomNumberGenerator.new()
	star_rng.seed = 84721
	var palette := [Color(0.65, 0.85, 1.0), Color(1.0, 0.75, 0.55), Color(0.65, 1.0, 0.85)]
	for index in range(multi.instance_count):
		var at := Vector3(star_rng.randf_range(-180.0, 180.0), star_rng.randf_range(35.0, 150.0), star_rng.randf_range(-280.0, -170.0))
		multi.set_instance_transform(index, Transform3D(Basis.IDENTITY, at))
		var color: Color = palette[star_rng.randi_range(0, palette.size() - 1)]
		multi.set_instance_color(index, color)
	var star_material := CarFactory.make_material(Color.WHITE, 0.0, 1.0)
	star_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_material.vertex_color_use_as_albedo = true
	star_material.disable_fog = true
	stars = MultiMeshInstance3D.new()
	stars.multimesh = multi
	stars.material_override = star_material
	stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(stars)
	stars.visible = false
	_build_smog()


func _build_smog() -> void:
	var cloud_texture := _make_cloud_texture()
	var cloud_rng := RandomNumberGenerator.new()
	cloud_rng.seed = 23091
	for layer in range(3):
		for index in range(6):
			var quad := QuadMesh.new()
			quad.size = Vector2(180.0 - layer * 30.0, 70.0 - layer * 12.0)
			var cloud_material := CarFactory.make_material(Color(0.12, 0.13, 0.12, 0.40), 0.0, 1.0)
			cloud_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			cloud_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			cloud_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			cloud_material.albedo_texture = cloud_texture
			cloud_material.disable_fog = true
			cloud_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			cloud_material.render_priority = layer
			var at := Vector3(
				-180.0 + index * 72.0 + cloud_rng.randf_range(-22.0, 22.0),
				65.0 - layer * 20.0 + cloud_rng.randf_range(-16.0, 16.0),
				-330.0 + layer * 55.0
			)
			var cloud := CarFactory.add_mesh(camera, quad, cloud_material, at)
			cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cloud.set_meta("base_x", at.x)
			cloud.set_meta("phase", cloud_rng.randf_range(0.0, TAU))
			cloud.set_meta("drift", cloud_rng.randf_range(0.025, 0.060))
			cloud.set_meta("alpha", 0.65 - layer * 0.08)
			cloud.set_meta("shade", 0.55 + layer * 0.18)
			smog_clouds.append(cloud)

	smog_particles = CPUParticles3D.new()
	smog_particles.amount = 24
	smog_particles.lifetime = 12.0
	smog_particles.preprocess = 12.0
	smog_particles.local_coords = true
	smog_particles.position = Vector3(0, 12, -30)
	smog_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	smog_particles.emission_box_extents = Vector3(55, 25, 35)
	smog_particles.direction = Vector3(0.35, -0.08, 1)
	smog_particles.spread = 30.0
	smog_particles.gravity = Vector3(0.03, -0.02, 0)
	smog_particles.initial_velocity_min = 0.4
	smog_particles.initial_velocity_max = 1.2
	smog_particles.scale_amount_min = 0.4
	smog_particles.scale_amount_max = 1.1
	smog_particles.color = Color(0.30, 0.34, 0.40, 0.20)
	var ash_mesh := SphereMesh.new()
	ash_mesh.radius = 0.035
	ash_mesh.height = 0.07
	ash_mesh.radial_segments = 6
	ash_mesh.rings = 3
	var ash_material := CarFactory.make_material(Color(0.42, 0.43, 0.38, 0.42), 0.0, 1.0)
	ash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ash_mesh.material = ash_material
	smog_particles.mesh = ash_mesh
	camera.add_child(smog_particles)


func _make_cloud_texture() -> ImageTexture:
	var image := Image.create(128, 64, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 7319
	noise.frequency = 0.055
	noise.fractal_octaves = 4
	for x in range(128):
		for y in range(64):
			var uv := Vector2((float(x) - 63.5) / 63.5, (float(y) - 31.5) / 31.5)
			var radial := maxf(0.0, 1.0 - uv.length())
			var cloud_noise := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var alpha := clampf(pow(radial, 1.10) * (0.45 + 0.75 * cloud_noise), 0.0, 1.0)
			image.set_pixel(x, y, Color(1, 1, 1, alpha))
	return ImageTexture.create_from_image(image)


func _process(delta: float) -> void:
	sky_time += delta
	for cloud in smog_clouds:
		var base_x := float(cloud.get_meta("base_x"))
		var phase := float(cloud.get_meta("phase"))
		var drift := float(cloud.get_meta("drift"))
		cloud.position.x = base_x + sin(sky_time * drift + phase) * 18.0


func _apply_biome_atmosphere(biome: int) -> void:
	if environment == null:
		return
	# Nuit cyberpunk lisible : violets profonds et bleus froids.
	var background := Color(0.020, 0.014, 0.038)
	var fog := Color(0.10, 0.08, 0.16)
	var fog_density := 0.007
	var ambient := Color(0.42, 0.48, 0.58)
	var ambient_energy := 0.85
	var key_color := Color(0.60, 0.70, 0.85)
	var key_energy := 0.75
	var fill_color := Color(0.42, 0.28, 0.52)
	var fill_energy := 0.22
	var orb_color := Color(0.42, 0.47, 0.54)
	var orb_scale := 1.0
	var show_orb := false
	var smog := Color(0.10, 0.08, 0.14)
	match biome:
		WorldStyle.Biome.CITY:
			pass
		WorldStyle.Biome.LAKE:
			background = Color(0.012, 0.020, 0.028)
			fog = Color(0.08, 0.11, 0.15)
			fog_density = 0.0075
			ambient = Color(0.38, 0.45, 0.55)
			ambient_energy = 0.82
			key_color = Color(0.52, 0.64, 0.78)
			key_energy = 0.70
			fill_color = Color(0.28, 0.38, 0.50)
			fill_energy = 0.18
			smog = Color(0.07, 0.10, 0.13)
		WorldStyle.Biome.VILLAGE:
			background = Color(0.024, 0.018, 0.038)
			fog = Color(0.11, 0.09, 0.15)
			fog_density = 0.008
			ambient = Color(0.44, 0.47, 0.53)
			ambient_energy = 0.88
			key_color = Color(0.62, 0.66, 0.74)
			key_energy = 0.72
			fill_color = Color(0.40, 0.30, 0.48)
			fill_energy = 0.20
			smog = Color(0.11, 0.09, 0.14)
		WorldStyle.Biome.INDUSTRY:
			background = Color(0.020, 0.016, 0.034)
			fog = Color(0.10, 0.08, 0.14)
			fog_density = 0.0085
			ambient = Color(0.40, 0.44, 0.50)
			ambient_energy = 0.84
			key_color = Color(0.58, 0.63, 0.70)
			key_energy = 0.70
			fill_color = Color(0.40, 0.28, 0.48)
			fill_energy = 0.20
			smog = Color(0.10, 0.08, 0.13)
		WorldStyle.Biome.DESERT:
			background = Color(0.025, 0.028, 0.032)
			fog = Color(0.13, 0.14, 0.15)
			fog_density = 0.0065
			ambient = Color(0.46, 0.48, 0.52)
			ambient_energy = 0.90
			key_color = Color(0.65, 0.68, 0.72)
			key_energy = 0.82
			fill_color = Color(0.36, 0.40, 0.46)
			fill_energy = 0.18
			orb_color = Color(0.42, 0.47, 0.54)
			show_orb = true
			smog = Color(0.13, 0.14, 0.15)
		WorldStyle.Biome.DEAD_FOREST:
			background = Color(0.012, 0.018, 0.022)
			fog = Color(0.07, 0.09, 0.11)
			fog_density = 0.010
			ambient = Color(0.36, 0.42, 0.48)
			ambient_energy = 0.84
			key_color = Color(0.48, 0.58, 0.68)
			key_energy = 0.68
			fill_color = Color(0.28, 0.36, 0.44)
			fill_energy = 0.18
			smog = Color(0.07, 0.09, 0.11)
	environment.background_color = background
	environment.fog_light_color = fog
	environment.fog_density = fog_density
	environment.ambient_light_color = ambient
	environment.ambient_light_energy = ambient_energy * 2.2
	key_light.light_color = key_color
	key_light.light_energy = key_energy
	fill_light.light_color = fill_color
	fill_light.light_energy = fill_energy
	if environment.sky != null:
		var sky_material := environment.sky.sky_material as ShaderMaterial
		if sky_material != null:
			sky_material.set_shader_parameter("top_color", background.darkened(0.25))
			sky_material.set_shader_parameter("horizon_color", background.lerp(fog, 0.70))
			sky_material.set_shader_parameter("ground_color", fog.darkened(0.60))
			sky_material.set_shader_parameter("energy", 1.25)
			var neon_strength := 0.10
			var nebula_strength := 0.30
			if biome in [WorldStyle.Biome.CITY, WorldStyle.Biome.VILLAGE, WorldStyle.Biome.INDUSTRY]:
				neon_strength = 0.30
				nebula_strength = 0.55
			sky_material.set_shader_parameter("neon_strength", neon_strength)
			sky_material.set_shader_parameter("nebula_strength", nebula_strength)
	if nebula != null:
		nebula.apply_biome(biome, fog)
	if sky_gradient != null:
		sky_gradient.set_color(0, background.darkened(0.45))
		sky_gradient.set_color(1, background.lerp(fog, 0.35))
		sky_gradient.set_color(2, fog.darkened(0.05))
	if sky_orb != null and sky_orb_material != null:
		sky_orb_material.albedo_color = Color(orb_color.r, orb_color.g, orb_color.b, 0.28)
		sky_orb_material.emission = orb_color
		sky_orb_material.emission_energy_multiplier = 0.10
		sky_orb.scale = Vector3.ONE * orb_scale
		sky_orb.visible = show_orb
	if sky_halo != null and sky_halo_material != null:
		sky_halo_material.albedo_color = Color(orb_color.r, orb_color.g, orb_color.b, 0.06)
		sky_halo.scale = Vector3.ONE * orb_scale
		sky_halo.visible = show_orb
	if stars != null:
		stars.visible = false
	for cloud in smog_clouds:
		var cloud_material: StandardMaterial3D = cloud.material_override
		var shade := float(cloud.get_meta("shade"))
		var alpha := float(cloud.get_meta("alpha"))
		cloud_material.albedo_color = Color(smog.r * 1.8 * shade, smog.g * 1.8 * shade, smog.b * 1.8 * shade, alpha)
	if smog_particles != null:
		smog_particles.color = Color(smog.r * 1.6, smog.g * 1.6, smog.b * 1.6, 0.18)
	if quality != null:
		quality.apply_atmosphere()


func _reset_track() -> void:
	player.reset(Vector3(LANE_CENTERS[2], 0, START_Z))
	current_biome = WorldStyle.biome_at_travel(START_Z - player.progress_z)
	_apply_biome_atmosphere(current_biome)
	_place_player_on_road()
	last_road_center_index = 2147483647
	_update_road_segments()
	biome_decor.update_decor()
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	_update_camera(1.0)


func _update_biome() -> void:
	var biome := WorldStyle.biome_at_travel(START_Z - player.progress_z)
	if biome == current_biome:
		return
	current_biome = biome
	_apply_biome_atmosphere(current_biome)
	_add_floating_text(WorldStyle.biome_name(biome), player.position + Vector3.UP * 1.5, WorldStyle.biome_color(biome))


func _show_menu() -> void:
	state = GameState.MENU
	_clear_traffic()
	_clear_heart_pickups()
	_clear_effects()
	score = 0
	distance = 0.0
	next_heart_distance = HEART_FIRST_DISTANCE
	bonus_score = 0
	lives = MAX_LIVES
	shake = 0.0
	_reset_track()
	hud.update_game(0, best_score, lives, 0, player.nitro, false)
	hud.show_menu(best_score)


func start_game() -> void:
	_clear_traffic()
	_clear_heart_pickups()
	_clear_effects()
	state = GameState.PLAYING
	distance = 0.0
	next_heart_distance = HEART_FIRST_DISTANCE
	bonus_score = 0
	score = 0
	lives = MAX_LIVES
	game_time = 0.0
	spawn_timer = 0.85
	invincibility = 0.8
	wall_cooldown = 0.0
	shake = 0.0
	last_lane = -1
	_reset_track()
	hud.show_playing()
	hud.update_game(0, best_score, lives, player.speed_kph(), player.nitro, false)
	_add_floating_text("GO !", player.position, CYAN)


func _show_quality_settings() -> void:
	hud.show_settings(quality)


func toggle_pause() -> void:
	if state == GameState.PLAYING:
		state = GameState.PAUSED
		player.boosting = false
		player._update_flames()
		shake = 0.0
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		hud.show_pause()
	elif state == GameState.PAUSED:
		state = GameState.PLAYING
		hud.show_playing()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	var key := key_event.keycode
	if key == 0:
		key = key_event.physical_keycode

	if hud != null and hud.mode == "settings":
		if key == KEY_P or key == KEY_ESCAPE:
			hud.close_settings()
			get_viewport().set_input_as_handled()
		return

	if key == KEY_P or key == KEY_ESCAPE:
		toggle_pause()
		get_viewport().set_input_as_handled()
	elif key == KEY_R and state != GameState.MENU:
		start_game()
		get_viewport().set_input_as_handled()
	elif key == KEY_ENTER or key == KEY_KP_ENTER:
		if state == GameState.MENU or state == GameState.GAME_OVER:
			start_game()
			get_viewport().set_input_as_handled()
		elif state == GameState.PAUSED:
			toggle_pause()
			get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	match state:
		GameState.MENU:
			_update_camera(delta)
		GameState.PLAYING:
			_update_playing(delta)
		GameState.GAME_OVER:
			_update_effects(delta)
			_update_camera(delta)


func _update_playing(delta: float) -> void:
	game_time += delta
	invincibility = maxf(0.0, invincibility - delta)
	wall_cooldown = maxf(0.0, wall_cooldown - delta)

	var throttle := _any_key_pressed([KEY_UP, KEY_W, KEY_Z])
	var brake := _any_key_pressed([KEY_DOWN, KEY_S])
	var boost := _any_key_pressed([KEY_SHIFT])
	var steering := 0.0
	if _any_key_pressed([KEY_RIGHT, KEY_D]):
		steering += 1.0
	if _any_key_pressed([KEY_LEFT, KEY_Q, KEY_A]):
		steering -= 1.0

	player.drive(delta, throttle, brake, steering, boost)
	_place_player_on_road()
	_update_road_segments()
	biome_decor.update_decor()
	_update_biome()

	if player.hit_wall and wall_cooldown <= 0.0:
		player.speed *= 0.82
		wall_cooldown = 0.35
		shake = maxf(shake, 0.45)
		_spawn_particles(player.position, CYAN, 10)

	player.visible = true
	distance += player.speed * delta
	score = int(distance * 0.60) + bonus_score
	best_score = maxi(best_score, score)
	_update_heart_spawning()

	spawn_timer -= delta
	if spawn_timer <= 0.0:
		_spawn_traffic()
		spawn_timer = maxf(0.42, 1.05 - game_time * 0.007) * rng.randf_range(0.82, 1.18)

	_update_traffic(delta)
	_update_heart_pickups(delta)
	_update_effects(delta)
	_update_camera(delta)
	hud.update_game(score, best_score, lives, player.speed_kph(), player.nitro, player.boosting)


func _any_key_pressed(keys: Array) -> bool:
	for key in keys:
		if Input.is_key_pressed(key) or Input.is_physical_key_pressed(key):
			return true
	return false


func _spawn_traffic() -> void:
	var lane := rng.randi_range(0, LANE_CENTERS.size() - 1)
	if lane == last_lane and rng.randf() < 0.65:
		lane = (lane + rng.randi_range(1, 3)) % LANE_CENTERS.size()
	var spawn_z: float = player.progress_z - TRAFFIC_SPAWN_DISTANCE

	for car in traffic:
		if car.lane == lane and absf(car.progress_z - spawn_z) < 25.0:
			return

	var car = TrafficCarScript.new()
	car.lane = lane
	car.speed = rng.randf_range(7.0, 16.0)
	car.road_offset = LANE_CENTERS[lane]
	car.progress_z = spawn_z
	car.body_color = TRAFFIC_COLORS[rng.randi_range(0, TRAFFIC_COLORS.size() - 1)]
	car.visual_seed = visual_rng.randi()
	car.quality = quality
	car.camera = camera
	add_child(car)
	_place_on_road(car, car.progress_z, car.road_offset, 0.02)
	traffic.append(car)
	last_lane = lane


func _update_traffic(delta: float) -> void:
	for index in range(traffic.size() - 1, -1, -1):
		var car = traffic[index]
		car.advance(delta)
		_place_on_road(car, car.progress_z, car.road_offset, 0.02)
		var relative: Vector3 = player.to_local(car.global_position)
		var gap_x := absf(relative.x)
		var gap_z := absf(relative.z)

		if invincibility <= 0.0 and gap_x < 1.55 and gap_z < 2.75 and absf(relative.y) < 1.4:
			_handle_collision(index)
			if state == GameState.GAME_OVER:
				return
			continue

		if not car.passed and car.progress_z > player.progress_z + 3.0:
			car.passed = true
			if gap_x > 1.60 and gap_x < 3.55:
				bonus_score += 50
				player.add_nitro(18.0)
				_add_floating_text("+50  NITRO", (car.position + player.position) * 0.5, CYAN)

		if car.progress_z > player.progress_z + 45.0 or car.progress_z < player.progress_z - 230.0:
			_remove_traffic_at(index)


func _update_heart_spawning() -> void:
	if distance < next_heart_distance or heart_pickups.size() >= 2:
		return
	var spawn_z: float = player.progress_z - HEART_SPAWN_AHEAD
	for _attempt in range(6):
		var lane := rng.randi_range(0, LANE_CENTERS.size() - 1)
		var offset: float = LANE_CENTERS[lane]
		var blocked := false
		for car in traffic:
			if absf(car.road_offset - offset) < 1.0 and absf(car.progress_z - spawn_z) < 22.0:
				blocked = true
				break
		if not blocked:
			for heart in heart_pickups:
				if absf(heart.progress_z - spawn_z) < 18.0:
					blocked = true
					break
		if blocked:
			continue
		var pickup = HeartPickupScript.new()
		pickup.progress_z = spawn_z
		pickup.road_offset = offset
		add_child(pickup)
		_place_on_road(pickup, spawn_z, offset, 1.35)
		heart_pickups.append(pickup)
		next_heart_distance = distance + rng.randf_range(HEART_INTERVAL_MIN, HEART_INTERVAL_MAX)
		return
	next_heart_distance = distance + 45.0


func _update_heart_pickups(delta: float) -> void:
	for index in range(heart_pickups.size() - 1, -1, -1):
		var pickup = heart_pickups[index]
		pickup.advance(delta)
		_place_on_road(pickup, pickup.progress_z, pickup.road_offset, 1.35)
		var gap_z := absf(pickup.progress_z - player.progress_z)
		var gap_x := absf(pickup.road_offset - player.road_offset)
		if gap_z < 2.5 and gap_x < 1.30:
			_collect_heart(index)
			continue
		if pickup.progress_z > player.progress_z + 30.0 or pickup.progress_z < player.progress_z - 230.0:
			_remove_heart_at(index)


func _collect_heart(index: int) -> void:
	var pickup = heart_pickups[index]
	var at: Vector3 = pickup.position
	_remove_heart_at(index)
	if lives < MAX_LIVES:
		lives += 1
		_spawn_particles(at, HEART_COLOR, 18)
		_add_floating_text("+1 VIE", at, HEART_COLOR)
	else:
		bonus_score += HEART_FULL_BONUS
		player.add_nitro(12.0)
		_spawn_particles(at, CYAN, 12)
		_add_floating_text("VIE MAX +%d" % HEART_FULL_BONUS, at, CYAN)


func _remove_heart_at(index: int) -> void:
	var pickup = heart_pickups[index]
	heart_pickups.remove_at(index)
	pickup.visible = false
	pickup.queue_free()


func _clear_heart_pickups() -> void:
	for pickup in heart_pickups:
		_remove_node(pickup)
	heart_pickups.clear()


func _handle_collision(index: int) -> void:
	var car = traffic[index]
	var collision_position: Vector3 = car.position
	_remove_traffic_at(index)
	lives -= 1
	invincibility = 1.8
	player.speed = maxf(6.0, player.speed * 0.42)
	player.lateral_speed *= -0.35
	shake = 0.8
	_spawn_particles(collision_position, PINK, 24)
	_add_floating_text("-1 VIE", player.position, PINK)
	if lives <= 0:
		_end_game()


func _end_game() -> void:
	if state == GameState.GAME_OVER:
		return
	state = GameState.GAME_OVER
	player.boosting = false
	player._update_flames()
	player.speed = 0.0
	player.visible = true
	best_score = maxi(best_score, score)
	_save_best()
	_spawn_particles(player.position, PINK, 40)
	hud.update_game(score, best_score, 0, 0, player.nitro, false)
	hud.show_game_over(score, best_score)


func _update_camera(delta: float) -> void:
	if camera == null or player == null:
		return
	var z: float = player.progress_z
	var forward := road_forward(z)
	var right := forward.cross(Vector3.UP).normalized()
	var up := right.cross(forward).normalized()
	var follow := clampf(delta * 4.5, 0.0, 1.0)
	var desired: Vector3 = road_center(z) + right * player.road_offset * 0.35
	desired -= forward * (9.5 + player.speed * 0.025)
	desired += up * (5.6 + player.speed * 0.015)
	camera.position = camera.position.lerp(desired, follow)

	# Regarder dans l'axe actuel, plutôt que suivre parfaitement le tracé,
	# laisse apparaître les virages et les changements de pente à l'écran.
	var flat_forward := Vector3(forward.x, 0.0, forward.z).normalized()
	var target: Vector3 = road_center(z) + right * player.road_offset * 0.15 + flat_forward * 28.0 + Vector3.UP * 1.4
	camera.look_at(target, Vector3.UP)

	shake = maxf(0.0, shake - delta * 2.2)
	if shake > 0.0:
		# Conserver les tirages d'origine pour ne pas modifier le trafic ultérieur.
		var _shake_h := rng.randf_range(-shake, shake) * 0.15
		var _shake_v := rng.randf_range(-shake, shake) * 0.15
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	if quality != null:
		quality.update_visual_lods(delta)
	else:
		for car in traffic:
			if is_instance_valid(car) and car.has_method("update_visual_lod"):
				car.update_visual_lod()


func _spawn_particles(at: Vector3, color: Color, count: int) -> void:
	# Les événements de jeu restent appelés, sans gerbe visuelle arcade.
	pass


func _add_floating_text(value: String, at: Vector3, color: Color) -> void:
	# Pas de texte de bonus ou d'annonce flottant dans le monde 3D.
	pass


func _update_effects(delta: float) -> void:
	for index in range(particles.size() - 1, -1, -1):
		var item: Dictionary = particles[index]
		item["life"] -= delta
		if item["life"] <= 0.0:
			_remove_node(item["node"])
			particles.remove_at(index)

	for index in range(floating_texts.size() - 1, -1, -1):
		var item: Dictionary = floating_texts[index]
		item["life"] -= delta
		var label: Label3D = item["node"]
		if is_instance_valid(label):
			label.position.y += 1.4 * delta
			var color := label.modulate
			color.a = clampf(item["life"], 0.0, 1.0)
			label.modulate = color
		if item["life"] <= 0.0:
			_remove_node(label)
			floating_texts.remove_at(index)


func _remove_traffic_at(index: int) -> void:
	var car = traffic[index]
	traffic.remove_at(index)
	car.visible = false
	car.queue_free()


func _clear_traffic() -> void:
	for car in traffic:
		_remove_node(car)
	traffic.clear()


func _clear_effects() -> void:
	for item in particles:
		_remove_node(item["node"])
	particles.clear()
	for item in floating_texts:
		_remove_node(item["node"])
	floating_texts.clear()


func _remove_node(node: Node) -> void:
	if not is_instance_valid(node):
		return
	var parent := node.get_parent()
	if parent != null:
		parent.remove_child(node)
	node.queue_free()


func _load_best() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		best_score = int(config.get_value("score", "best", 0))


func _save_best() -> void:
	var config := ConfigFile.new()
	config.set_value("score", "best", best_score)
	config.save(SAVE_PATH)
