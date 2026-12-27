extends RefCounted
## Fabrique de meshes et de matériaux partagés par les voitures et le décor.

const InstanceBatch = preload("res://scripts/shared/instance_batch.gd")


static func make_material(color: Color, metallic: float = 0.0, roughness: float = 0.5, emission_energy: float = 0.0, surface: String = "") -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = _sober_color(color, 0.45)
	material.metallic = metallic
	material.roughness = roughness
	material.metallic_specular = 0.55
	match surface:
		"paint":
			material.metallic = 0.48
			material.roughness = 0.26
			material.metallic_specular = 0.82
			material.clearcoat_enabled = true
			material.clearcoat = 0.75
			material.clearcoat_roughness = 0.12
			material.roughness_texture = get_fine_roughness_texture()
		"glass":
			material.metallic = 0.45
			material.roughness = 0.12
			material.metallic_specular = 0.95
			material.roughness_texture = get_fine_roughness_texture()
			material.normal_enabled = true
			material.normal_texture = get_fine_normal_texture()
			material.normal_scale = 0.025
		"asphalt":
			material.metallic = 0.03
			material.roughness = 0.68
			material.metallic_specular = 0.55
			material.roughness_texture = get_matte_roughness_texture()
			material.normal_enabled = true
			material.normal_texture = get_matte_normal_texture()
			material.normal_scale = 0.28
			material.uv1_scale = Vector3(4.0, 8.0, 4.0)
			material.texture_repeat = true
		"metal":
			_use_brushed_surface(material, 0.18)
		"rubber":
			_use_matte_surface(material, 0.20)
		_:
			if emission_energy <= 0.0:
				if metallic >= 0.55:
					_use_brushed_surface(material, 0.18)
				elif roughness >= 0.55:
					_use_matte_surface(material, 0.20)
	if emission_energy > 0.0:
		if surface == "neon":
			# HDR réservé aux enseignes, liserés et phares explicitement ciblés.
			material.emission_enabled = true
			material.emission = color
			material.emission_energy_multiplier = clampf(emission_energy, 0.0, 2.0)
			material.albedo_color = _sober_color(color, 0.25).darkened(0.30)
			material.metallic = maxf(material.metallic, 0.25)
			material.roughness = minf(material.roughness, 0.32)
			material.set_meta("cyber_neon", true)
		elif surface in ["light", "signal"]:
			material.emission_enabled = true
			material.emission = _sober_color(color, 0.35)
			material.emission_energy_multiplier = minf(emission_energy, 0.55 if surface == "light" else 0.30)
			material.albedo_color = _sober_color(color, 0.35)
		else:
			# Les anciennes enseignes non ciblées restent des surfaces peintes mates.
			material.albedo_color = _sober_color(color, 0.65).darkened(0.25)
			material.roughness = maxf(material.roughness, 0.50)
			_use_matte_surface(material, 0.16)
	return material


static func _sober_color(color: Color, amount: float) -> Color:
	var grey := color.get_luminance()
	return color.lerp(Color(grey, grey, grey, color.a), amount)


static func _use_matte_surface(material: StandardMaterial3D, normal_strength: float) -> void:
	material.roughness_texture = get_matte_roughness_texture()
	material.normal_enabled = true
	material.normal_texture = get_matte_normal_texture()
	material.normal_scale = normal_strength
	material.uv1_scale = Vector3(2.0, 2.0, 2.0)
	material.texture_repeat = true


static func _use_brushed_surface(material: StandardMaterial3D, normal_strength: float) -> void:
	material.roughness_texture = get_brushed_roughness_texture()
	material.normal_enabled = true
	material.normal_texture = get_brushed_normal_texture()
	material.normal_scale = normal_strength
	material.metallic_specular = 0.75
	material.uv1_scale = Vector3(2.0, 2.0, 2.0)
	material.texture_repeat = true


static var _shared_matte_normal_texture: ImageTexture
static var _shared_brushed_normal_texture: ImageTexture
static var _shared_fine_normal_texture: ImageTexture
static var _shared_matte_roughness_texture: ImageTexture
static var _shared_brushed_roughness_texture: ImageTexture
static var _shared_fine_roughness_texture: ImageTexture


static func get_matte_normal_texture() -> ImageTexture:
	if _shared_matte_normal_texture == null:
		_shared_matte_normal_texture = _make_normal_texture(7319, 0.09, false, 2.2)
	return _shared_matte_normal_texture


static func get_brushed_normal_texture() -> ImageTexture:
	if _shared_brushed_normal_texture == null:
		_shared_brushed_normal_texture = _make_normal_texture(9127, 0.12, true, 1.2)
	return _shared_brushed_normal_texture


static func get_fine_normal_texture() -> ImageTexture:
	if _shared_fine_normal_texture == null:
		_shared_fine_normal_texture = _make_normal_texture(4177, 0.28, false, 0.45)
	return _shared_fine_normal_texture


static func get_matte_roughness_texture() -> ImageTexture:
	if _shared_matte_roughness_texture == null:
		_shared_matte_roughness_texture = _make_roughness_texture(8819, 0.90, 0.16, false)
	return _shared_matte_roughness_texture


static func get_brushed_roughness_texture() -> ImageTexture:
	if _shared_brushed_roughness_texture == null:
		_shared_brushed_roughness_texture = _make_roughness_texture(9917, 0.88, 0.18, true)
	return _shared_brushed_roughness_texture


static func get_fine_roughness_texture() -> ImageTexture:
	if _shared_fine_roughness_texture == null:
		_shared_fine_roughness_texture = _make_roughness_texture(6613, 0.94, 0.08, false)
	return _shared_fine_roughness_texture


static func _make_normal_texture(seed_value: int, frequency: float, brushed: bool, strength: float) -> ImageTexture:
	var texture_size := 128
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = frequency
	noise.fractal_octaves = 3
	var heights := PackedFloat32Array()
	heights.resize(texture_size * texture_size)
	for x in range(texture_size):
		for y in range(texture_size):
			var sample := Vector2(float(x), float(y))
			if brushed:
				sample = Vector2(float(x) * 0.08, float(y) * 2.8)
			heights[x + y * texture_size] = noise.get_noise_2d(sample.x, sample.y)
	var image := Image.create(texture_size, texture_size, false, Image.FORMAT_RGBA8)
	for x in range(texture_size):
		for y in range(texture_size):
			var left := (x - 1 + texture_size) % texture_size
			var right := (x + 1) % texture_size
			var up := (y - 1 + texture_size) % texture_size
			var down := (y + 1) % texture_size
			var dx := (heights[left + y * texture_size] - heights[right + y * texture_size]) * strength
			var dy := (heights[x + up * texture_size] - heights[x + down * texture_size]) * strength
			var normal := Vector3(dx, dy, 1.0).normalized()
			image.set_pixel(x, y, Color(normal.x * 0.5 + 0.5, normal.y * 0.5 + 0.5, normal.z * 0.5 + 0.5, 1.0))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static func _make_roughness_texture(seed_value: int, base: float, variation: float, brushed: bool) -> ImageTexture:
	var texture_size := 128
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.16
	noise.fractal_octaves = 3
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 97
	var image := Image.create(texture_size, texture_size, false, Image.FORMAT_RGBA8)
	for x in range(texture_size):
		for y in range(texture_size):
			var sample := Vector2(float(x), float(y))
			if brushed:
				sample = Vector2(float(x) * 0.08, float(y) * 2.8)
			var value := clampf(base + noise.get_noise_2d(sample.x, sample.y) * variation + rng.randf_range(-0.025, 0.025), 0.0, 1.0)
			image.set_pixel(x, y, Color(value, value, value, 1.0))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static var _shared_asphalt_texture: ImageTexture


static func get_asphalt_texture() -> ImageTexture:
	if _shared_asphalt_texture == null:
		_shared_asphalt_texture = make_asphalt_texture()
	return _shared_asphalt_texture


static func make_asphalt_texture() -> ImageTexture:
	var texture_size := 256
	var image := Image.create(texture_size, texture_size, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 9127
	noise.frequency = 0.085
	noise.fractal_octaves = 4
	var rng := RandomNumberGenerator.new()
	rng.seed = 41177
	var stains: Array[Vector3] = []
	for index in range(7):
		stains.append(Vector3(rng.randf_range(0, 255), rng.randf_range(0, 255), rng.randf_range(12, 38)))
	for x in range(texture_size):
		for y in range(texture_size):
			var broad := noise.get_noise_2d(x, y)
			var fine := noise.get_noise_2d(x * 3.7, y * 3.7)
			var value := 0.20 + broad * 0.050 + fine * 0.025
			for stain in stains:
				var distance: float = Vector2(x - stain.x, y - stain.y).length() / stain.z
				if distance < 1.0:
					value -= (1.0 - distance) * 0.075
			var aggregate := rng.randf()
			if aggregate > 0.985:
				value += 0.08
			elif aggregate < 0.015:
				value -= 0.06
			value = clampf(value, 0.055, 0.34)
			image.set_pixel(x, y, Color(value * 0.94, value * 0.97, value))
	for crack in range(7):
		var px := rng.randi_range(0, texture_size - 1)
		var py := rng.randi_range(0, texture_size - 1)
		var angle := rng.randf_range(0.0, TAU)
		for step in range(rng.randi_range(25, 70)):
			angle += rng.randf_range(-0.35, 0.35)
			px += int(round(cos(angle) * 2.0))
			py += int(round(sin(angle) * 2.0))
			if px < 0 or py < 0 or px >= texture_size or py >= texture_size:
				break
			image.set_pixel(px, py, Color(0.035, 0.038, 0.040))
			if step % 3 == 0 and px + 1 < texture_size:
				image.set_pixel(px + 1, py, Color(0.050, 0.052, 0.054))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


static func make_box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func make_cylinder(radius: float, height: float, segments: int = 16, top_radius: float = -1.0) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = radius if top_radius < 0.0 else top_radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 1
	return mesh


static func add_mesh(parent: Node3D, mesh: Mesh, material: Material, at: Vector3, rotation_values: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	instance.rotation = rotation_values
	parent.add_child(instance)
	return instance


static func add_box(parent: Node3D, size: Vector3, at: Vector3, material: Material, rotation_values: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return add_mesh(parent, make_box(size), material, at, rotation_values)


static func build_body(car: Node3D, body_color: Color, is_player: bool) -> Array:
	var body := make_material(body_color, 0.55, 0.30, 0.0, "paint")
	var glass := make_material(Color(0.055, 0.070, 0.085), 0.35, 0.18, 0.0, "glass")
	var dark := make_material(Color(0.025, 0.028, 0.032), 0.10, 0.72, 0.0, "rubber")
	var wheel := make_material(Color(0.014, 0.016, 0.018), 0.0, 0.90, 0.0, "rubber")
	var hub := make_material(Color(0.30, 0.32, 0.34), 0.80, 0.30, 0.0, "metal")
	var trim := make_material(Color(0.075, 0.085, 0.095), 0.85, 0.32, 0.0, "metal")
	var headlight := make_material(Color(0.72, 0.78, 0.82), 0.10, 0.30, 1.65 if is_player else 1.15, "neon")
	var taillight := make_material(Color(0.72, 0.08, 0.16), 0.10, 0.35, 1.35 if is_player else 0.95, "neon")

	add_box(car, Vector3(1.85, 0.55, 3.70), Vector3(0, 0.65, 0), body)
	add_box(car, Vector3(1.68, 0.18, 1.30), Vector3(0, 0.96, -1.18), body, Vector3(-0.08, 0, 0))
	add_box(car, Vector3(1.55, 0.16, 0.85), Vector3(0, 0.93, 1.35), body, Vector3(0.06, 0, 0))
	add_box(car, Vector3(1.38, 0.42, 1.50), Vector3(0, 1.08, 0.35), glass)
	add_box(car, Vector3(1.32, 0.10, 0.82), Vector3(0, 1.30, -0.48), glass, Vector3(-0.38, 0, 0))
	add_box(car, Vector3(1.32, 0.10, 0.72), Vector3(0, 1.30, 1.16), glass, Vector3(0.42, 0, 0))
	for side in [-1, 1]:
		add_box(car, Vector3(0.07, 0.44, 1.18), Vector3(side * 0.70, 1.23, 0.35), glass)
	add_box(car, Vector3(1.42, 0.12, 1.34), Vector3(0, 1.55, 0.35), body)
	add_box(car, Vector3(1.92, 0.18, 0.25), Vector3(0, 0.45, -1.86), dark)
	add_box(car, Vector3(1.92, 0.18, 0.25), Vector3(0, 0.45, 1.86), dark)
	add_box(car, Vector3(0.55, 0.16, 0.04), Vector3(0, 0.50, -1.94), dark)
	add_box(car, Vector3(0.55, 0.16, 0.04), Vector3(0, 0.50, 1.94), dark)

	# Détails de carrosserie visibles de près.
	for y in [0.44, 0.50, 0.56]:
		add_box(car, Vector3(0.75, 0.025, 0.04), Vector3(0, y, -1.95), trim)
	add_box(car, Vector3(2.0, 0.08, 0.35), Vector3(0, 0.32, -1.80), trim)
	add_box(car, Vector3(1.75, 0.12, 0.30), Vector3(0, 0.32, 1.82), trim)
	for x in [-0.55, 0.0, 0.55]:
		add_box(car, Vector3(0.06, 0.18, 0.35), Vector3(x, 0.32, 1.95), hub)
	for x in [-0.45, 0.45]:
		add_mesh(car, make_cylinder(0.07, 0.18, 12), hub, Vector3(x, 0.34, 2.0), Vector3(PI * 0.5, 0, 0))
		add_mesh(car, make_cylinder(0.045, 0.19, 12), dark, Vector3(x, 0.34, 2.01), Vector3(PI * 0.5, 0, 0))
	for side in [-1, 1]:
		add_box(car, Vector3(0.22, 0.12, 0.28), Vector3(side * 1.02, 1.12, -0.55), body)
		add_box(car, Vector3(0.05, 0.08, 0.20), Vector3(side * 1.14, 1.12, -0.55), hub)
		add_box(car, Vector3(0.08, 0.60, 0.12), Vector3(side * 0.74, 1.20, 0.35), body)
		add_box(car, Vector3(0.08, 0.08, 1.34), Vector3(side * 0.70, 1.55, 0.35), body)
		for z in [-0.25, 0.75]:
			add_box(car, Vector3(0.06, 0.05, 0.32), Vector3(side * 0.96, 0.92, z), hub)
		add_box(car, Vector3(0.025, 0.42, 0.035), Vector3(side * 0.935, 0.72, 0.25), dark)

	for x in [-0.96, 0.96]:
		add_box(car, Vector3(0.12, 0.18, 2.80), Vector3(x, 0.43, 0), dark)
		for z in [-1.15, 1.15]:
			add_mesh(car, make_cylinder(0.38, 0.30), wheel, Vector3(x, 0.42, z), Vector3(0, 0, PI * 0.5))
			add_mesh(car, make_cylinder(0.17, 0.32, 12), hub, Vector3(x, 0.42, z), Vector3(0, 0, PI * 0.5))
			add_box(car, Vector3(0.10, 0.12, 0.95), Vector3(x * 0.98, 0.82, z), dark)
	_add_wheel_spokes(car, hub)

	for x in [-0.55, 0.55]:
		add_box(car, Vector3(0.38, 0.12, 0.06), Vector3(x, 0.74, -1.89), headlight)
		add_box(car, Vector3(0.38, 0.12, 0.06), Vector3(x, 0.74, 1.89), taillight)

	_add_car_greebles(car, dark, hub, is_player)

	var flames: Array = []
	if is_player:
		for x in [-0.55, 0.55]:
			var spotlight := SpotLight3D.new()
			spotlight.position = Vector3(x, 0.80, -1.85)
			spotlight.light_color = Color(0.72, 0.80, 0.88)
			spotlight.light_energy = 0.75
			spotlight.spot_range = 24.0
			spotlight.spot_angle = 28.0
			spotlight.shadow_enabled = true
			spotlight.shadow_bias = 0.05
			spotlight.shadow_normal_bias = 1.0
			spotlight.shadow_blur = 1.0
			car.add_child(spotlight)
	# Le nitro conserve sa mécanique, sans flammes ni effet arcade.
	return flames


static func _add_car_greebles(car: Node3D, dark: Material, hub: Material, is_player: bool) -> void:
	var boxes: Array[Transform3D] = []
	var cylinders: Array[Transform3D] = []
	for z in [-1.45, -1.25, -1.05]:
		boxes.append(InstanceBatch.box_transform(Vector3(0, 1.07, z), Vector3(0.55, 0.025, 0.07)))
	for side in [-1, 1]:
		for z in [-0.55, 0.85]:
			boxes.append(InstanceBatch.box_transform(Vector3(side * 0.931, 0.74, z), Vector3(0.025, 0.38, 0.025)))
	for z in [-1.97, 1.97]:
		boxes.append(InstanceBatch.box_transform(Vector3(0, 0.55, z), Vector3(0.42, 0.14, 0.025)))
		for x in [-0.14, 0.14]:
			cylinders.append(InstanceBatch.cylinder_transform(Vector3(x, 0.55, z + sign(z) * 0.02), 0.018, 0.025, Basis(Vector3.RIGHT, PI * 0.5)))
	var antenna_height := 0.42 if is_player else 0.30
	boxes.append(InstanceBatch.box_transform(Vector3(0, 1.64, 0.65), Vector3(0.12, 0.05, 0.12)))
	cylinders.append(InstanceBatch.cylinder_transform(Vector3(0, 1.64 + antenna_height * 0.5, 0.65), 0.025, antenna_height))
	InstanceBatch.build(car, InstanceBatch.unit_box(), dark, boxes, [], "car_greeble_boxes", 90.0, false)
	InstanceBatch.build(car, InstanceBatch.unit_cylinder(8), hub, cylinders, [], "car_greeble_cylinders", 90.0, false)


static func _add_wheel_spokes(car: Node3D, material: Material) -> void:
	var transforms: Array[Transform3D] = []
	for side in [-1, 1]:
		for z in [-1.15, 1.15]:
			for spoke in range(5):
				var angle := TAU * float(spoke) / 5.0
				var offset := Vector3(side * 1.13, sin(angle) * 0.10, z + cos(angle) * 0.10)
				transforms.append(Transform3D(Basis(Vector3.RIGHT, angle), offset))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = make_box(Vector3(0.035, 0.045, 0.24))
	multi.instance_count = transforms.size()
	for index in range(transforms.size()):
		multi.set_instance_transform(index, transforms[index])
	var spokes := MultiMeshInstance3D.new()
	spokes.multimesh = multi
	spokes.material_override = material
	car.add_child(spokes)
