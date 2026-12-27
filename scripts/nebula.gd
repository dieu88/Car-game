extends Node3D
## Nébuleuse sombre : un volume 3D localisé et un ciel procédural complémentaire.

var camera: Camera3D
var environment: Environment
var volume: FogVolume
var material: FogMaterial
var _noise_size := Vector3i(48, 32, 48)


func _ready() -> void:
	_configure_environment()
	_build_volume()
	_update_position()


func _configure_environment() -> void:
	if environment == null:
		return
	environment.volumetric_fog_enabled = true
	environment.volumetric_fog_density = 0.0
	environment.volumetric_fog_albedo = Color(0.18, 0.14, 0.28)
	environment.volumetric_fog_emission = Color(0.02, 0.01, 0.04)
	environment.volumetric_fog_emission_energy = 0.15
	environment.volumetric_fog_anisotropy = 0.25
	environment.volumetric_fog_length = 64.0
	environment.volumetric_fog_detail_spread = 1.5
	environment.volumetric_fog_ambient_inject = 0.25
	environment.volumetric_fog_gi_inject = 0.40
	environment.volumetric_fog_sky_affect = 0.35
	environment.volumetric_fog_temporal_reprojection_enabled = true
	environment.volumetric_fog_temporal_reprojection_amount = 0.85


func _build_volume() -> void:
	material = FogMaterial.new()
	_update_noise_texture(_noise_size)
	material.density = 0.008
	material.albedo = Color(0.10, 0.06, 0.18)
	material.emission = Color(0.025, 0.012, 0.055)
	material.height_falloff = 0.35
	material.edge_fade = 0.65
	volume = FogVolume.new()
	volume.shape = RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	volume.size = Vector3(240.0, 80.0, 240.0)
	volume.material = material
	add_child(volume)


func _update_noise_texture(size: Vector3i) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 71367
	noise.frequency = 0.045
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.55
	var texture := NoiseTexture3D.new()
	texture.width = size.x
	texture.height = size.y
	texture.depth = size.z
	texture.noise = noise
	texture.seamless = false
	material.density_texture = texture
	_noise_size = size


func apply_quality_settings(manager: Node) -> void:
	var requested_size: Vector3i = manager.settings["nebula_noise"]
	if material != null and requested_size != _noise_size:
		_update_noise_texture(requested_size)
	if material != null:
		material.density = float(manager.settings["nebula_density"])
	var enabled := bool(manager.settings["nebula_volume"])
	if volume != null:
		volume.visible = enabled
	if environment != null:
		environment.volumetric_fog_enabled = enabled


func _process(_delta: float) -> void:
	_update_position()


func _update_position() -> void:
	if camera == null or volume == null:
		return
	var forward := -camera.global_transform.basis.z.normalized()
	volume.global_position = camera.global_position + Vector3.UP * 55.0 + forward * 140.0


func apply_biome(_biome: int, fog: Color) -> void:
	if material == null:
		return
	material.albedo = Color(fog.r * 0.65, fog.g * 0.55, fog.b * 0.95)
	material.emission = Color(fog.r * 0.16, fog.g * 0.10, fog.b * 0.28)
