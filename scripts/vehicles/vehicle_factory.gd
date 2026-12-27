extends RefCounted
## Modèles de véhicules procéduraux légers, indépendants de la logique de conduite.

const CarFactory = preload("res://scripts/shared/car_factory.gd")
const InstanceBatch = preload("res://scripts/shared/instance_batch.gd")

const PLAYER_PAINT := Color(0.082, 0.596, 0.690)
const PLAYER_NEON := Color(0.20, 0.65, 0.72)

static var _shared_box: BoxMesh
static var _shared_cylinder: CylinderMesh
static var _shared_materials: Dictionary = {}


static func _box_mesh() -> BoxMesh:
	if _shared_box == null:
		_shared_box = BoxMesh.new()
		_shared_box.size = Vector3.ONE
	return _shared_box


static func _cylinder_mesh() -> CylinderMesh:
	if _shared_cylinder == null:
		_shared_cylinder = CylinderMesh.new()
		_shared_cylinder.bottom_radius = 0.5
		_shared_cylinder.top_radius = 0.5
		_shared_cylinder.height = 1.0
		_shared_cylinder.radial_segments = 12
		_shared_cylinder.rings = 1
	return _shared_cylinder


static func _shared_material(key: String, color: Color, metallic: float, roughness: float, emission: float = 0.0, surface: String = "") -> StandardMaterial3D:
	if not _shared_materials.has(key):
		_shared_materials[key] = CarFactory.make_material(color, metallic, roughness, emission, surface)
	return _shared_materials[key]


static func _add_box(parent: Node3D, size: Vector3, at: Vector3, material: Material, rotation_values: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = _box_mesh()
	instance.material_override = material
	instance.position = at
	instance.rotation = rotation_values
	instance.scale = size
	parent.add_child(instance)
	return instance


static func _add_cylinder(parent: Node3D, radius: float, height: float, at: Vector3, material: Material, rotation_values: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = _cylinder_mesh()
	instance.material_override = material
	instance.position = at
	instance.rotation = rotation_values
	instance.scale = Vector3(radius * 2.0, height, radius * 2.0)
	parent.add_child(instance)
	return instance


static func build_player_sport(car: Node3D, body_color: Color = PLAYER_PAINT) -> Array:
	car.set_meta("player_sport", true)
	car.set_meta("vehicle_kind", "player_sport")
	var body := CarFactory.make_material(body_color, 0.55, 0.30, 0.0, "paint")
	var glass := _shared_material("vehicle_glass", Color(0.055, 0.070, 0.085), 0.35, 0.18, 0.0, "glass")
	var dark := _shared_material("vehicle_dark", Color(0.025, 0.028, 0.032), 0.10, 0.72, 0.0, "rubber")
	var wheel := _shared_material("vehicle_wheel", Color(0.014, 0.016, 0.018), 0.0, 0.90, 0.0, "rubber")
	var hub := _shared_material("vehicle_hub", Color(0.58, 0.60, 0.62), 0.35, 0.38, 0.0, "metal")
	var trim := _shared_material("vehicle_trim", Color(0.075, 0.085, 0.095), 0.85, 0.32, 0.0, "metal")
	var headlight := _shared_material("player_headlight", Color(0.72, 0.78, 0.82), 0.10, 0.30, 1.65, "neon")
	var taillight := _shared_material("player_taillight", Color(0.72, 0.08, 0.16), 0.10, 0.35, 1.35, "neon")
	var neon := _shared_material("player_neon", PLAYER_NEON, 0.25, 0.28, 0.24, "neon")

	# Silhouette basse et large, avec un avant effilé et un habitacle compact.
	_add_box(car, Vector3(1.95, 0.28, 3.85), Vector3(0, 0.43, 0), body)
	_add_box(car, Vector3(2.08, 0.16, 2.70), Vector3(0, 0.38, 0.10), body)
	_add_box(car, Vector3(1.72, 0.16, 1.38), Vector3(0, 0.65, -1.18), body, Vector3(-0.10, 0, 0))
	_add_box(car, Vector3(1.42, 0.14, 0.52), Vector3(0, 0.55, -1.93), body, Vector3(-0.12, 0, 0))
	_add_box(car, Vector3(1.82, 0.14, 0.86), Vector3(0, 0.64, 1.46), body, Vector3(0.05, 0, 0))
	_add_box(car, Vector3(1.32, 0.36, 1.32), Vector3(0, 0.91, 0.30), glass)
	_add_box(car, Vector3(1.20, 0.10, 0.92), Vector3(0, 1.13, 0.38), body)
	_add_box(car, Vector3(1.22, 0.08, 0.64), Vector3(0, 1.00, -0.46), glass, Vector3(-0.35, 0, 0))
	_add_box(car, Vector3(1.20, 0.08, 0.56), Vector3(0, 1.00, 1.02), glass, Vector3(0.35, 0, 0))
	for side in [-1, 1]:
		_add_box(car, Vector3(0.06, 0.28, 1.00), Vector3(float(side) * 0.67, 0.98, 0.30), glass)
		_add_box(car, Vector3(0.18, 0.24, 0.92), Vector3(float(side) * 0.94, 0.57, -1.15), body)
		_add_box(car, Vector3(0.18, 0.24, 0.92), Vector3(float(side) * 0.94, 0.57, 1.15), body)
		_add_box(car, Vector3(0.20, 0.10, 0.28), Vector3(float(side) * 0.86, 0.93, -0.42), body)
		_add_box(car, Vector3(0.08, 0.08, 0.18), Vector3(float(side) * 0.99, 0.93, -0.42), trim)

	# Pare-chocs, diffuseur et sorties d’échappement.
	_add_box(car, Vector3(1.60, 0.14, 0.18), Vector3(0, 0.36, -2.00), dark)
	_add_box(car, Vector3(1.85, 0.14, 0.18), Vector3(0, 0.36, 2.00), dark)
	_add_box(car, Vector3(1.40, 0.10, 0.20), Vector3(0, 0.25, 1.98), trim)
	for x in [-0.55, 0.55]:
		_add_cylinder(car, 0.055, 0.22, Vector3(x, 0.30, 2.05), trim, Vector3(PI * 0.5, 0, 0))

	# Aileron discret, sans modifier les ancrages de conduite ou de collision.
	_add_box(car, Vector3(1.62, 0.07, 0.30), Vector3(0, 1.02, 1.72), trim)
	for side in [-1, 1]:
		_add_box(car, Vector3(0.07, 0.26, 0.10), Vector3(float(side) * 0.55, 0.86, 1.58), dark)
	var wing_light := _add_box(car, Vector3(0.85, 0.020, 0.025), Vector3(0, 1.07, 1.88), neon)
	wing_light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Roues et moyeux regroupés en instances GPU.
	var tire_transforms: Array[Transform3D] = []
	var hub_transforms: Array[Transform3D] = []
	var spoke_transforms: Array[Transform3D] = []
	for side in [-1, 1]:
		for z in [-1.25, 1.25]:
			var at := Vector3(float(side) * 1.00, 0.38, float(z))
			var hub_at := Vector3(float(side) * 1.01, 0.38, float(z))
			var wheel_basis := Basis(Vector3.BACK, PI * 0.5)
			tire_transforms.append(InstanceBatch.cylinder_transform(at, 0.36, 0.28, wheel_basis))
			hub_transforms.append(InstanceBatch.cylinder_transform(hub_at, 0.19, 0.34, wheel_basis))
			for spoke in range(5):
				var angle := TAU * float(spoke) / 5.0
				var spoke_radius := 0.08
				var spoke_at := Vector3(float(side) * 1.19, 0.38 + sin(angle) * spoke_radius, float(z) + cos(angle) * spoke_radius)
				spoke_transforms.append(InstanceBatch.box_transform(spoke_at, Vector3(0.035, 0.045, 0.17), Basis(Vector3.RIGHT, -angle)))
	InstanceBatch.build(car, InstanceBatch.unit_cylinder(12), wheel, tire_transforms, [], "sport_tires", 0.0, true)
	InstanceBatch.build(car, InstanceBatch.unit_cylinder(12), hub, hub_transforms, [], "sport_hubs", 0.0, true)
	InstanceBatch.build(car, InstanceBatch.unit_box(), trim, spoke_transforms, [], "sport_wheel_spokes", 0.0, false)

	# Phares, feux arrière et liserés néon en batches séparés.
	var headlight_transforms: Array[Transform3D] = []
	var taillight_transforms: Array[Transform3D] = []
	var neon_transforms: Array[Transform3D] = []
	for side in [-1, 1]:
		headlight_transforms.append(InstanceBatch.box_transform(Vector3(float(side) * 0.55, 0.60, -1.99), Vector3(0.42, 0.10, 0.06)))
		taillight_transforms.append(InstanceBatch.box_transform(Vector3(float(side) * 0.55, 0.62, 1.99), Vector3(0.48, 0.10, 0.06)))
		neon_transforms.append(InstanceBatch.box_transform(Vector3(float(side) * 1.03, 0.34, 0.10), Vector3(0.025, 0.025, 1.45)))
	neon_transforms.append(InstanceBatch.box_transform(Vector3(0, 0.78, 2.01), Vector3(0.85, 0.025, 0.025)))
	InstanceBatch.build(car, InstanceBatch.unit_box(), headlight, headlight_transforms, [], "sport_headlights", 0.0, false)
	InstanceBatch.build(car, InstanceBatch.unit_box(), taillight, taillight_transforms, [], "sport_taillights", 0.0, false)
	InstanceBatch.build(car, InstanceBatch.unit_box(), neon, neon_transforms, [], "sport_neon_strips", 0.0, false)

	_add_sport_greebles(car, dark, hub)
	_add_player_headlights(car)
	return []


static func _add_sport_greebles(car: Node3D, dark: Material, hub: Material) -> void:
	var boxes: Array[Transform3D] = []
	var cylinders: Array[Transform3D] = []
	for z in [-1.45, -1.25, -1.05]:
		boxes.append(InstanceBatch.box_transform(Vector3(0, 0.77, float(z)), Vector3(0.55, 0.025, 0.07)))
	for side in [-1, 1]:
		for z in [-0.55, 0.85]:
			boxes.append(InstanceBatch.box_transform(Vector3(float(side) * 0.96, 0.62, float(z)), Vector3(0.025, 0.30, 0.025)))
	boxes.append(InstanceBatch.box_transform(Vector3(0, 1.30, 0.65), Vector3(0.12, 0.05, 0.12)))
	cylinders.append(InstanceBatch.cylinder_transform(Vector3(0, 1.48, 0.65), 0.020, 0.36))
	for z in [-1.97, 1.97]:
		for x in [-0.14, 0.14]:
			cylinders.append(InstanceBatch.cylinder_transform(Vector3(float(x), 0.48, float(z)), 0.018, 0.025, Basis(Vector3.RIGHT, PI * 0.5)))
	InstanceBatch.build(car, InstanceBatch.unit_box(), dark, boxes, [], "car_greeble_boxes", 90.0, false)
	InstanceBatch.build(car, InstanceBatch.unit_cylinder(8), hub, cylinders, [], "car_greeble_cylinders", 90.0, false)


static func _add_player_headlights(car: Node3D) -> void:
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


const SEDAN_COLORS := [
	Color(0.243137, 0.274510, 0.301961), # graphite #3E464D
	Color(0.258824, 0.337255, 0.419608), # acier bleuté #42566B
	Color(0.478431, 0.509804, 0.533333), # argent #7A8288
]

const SUV_COLORS := [
	Color(0.274510, 0.321569, 0.282353), # gris vert #465248
	Color(0.478431, 0.431373, 0.345098), # sable sombre #7A6E58
	Color(0.239216, 0.254902, 0.258824), # anthracite #3D4142
]

const VAN_COLORS := [
	Color(0.294118, 0.376471, 0.439216), # bleu-gris #4B6070
	Color(0.541176, 0.415686, 0.239216), # ocre #8A6A3D
	Color(0.400000, 0.419608, 0.427451), # gris #666B6D
]

const TAXI_COLORS := [
	Color(0.772549, 0.603922, 0.239216), # ambre #C59A3D
]
const TAXI_BLACK := Color(0.141176, 0.156863, 0.172549) # #24282C
const TAXI_SIGN := Color(0.878431, 0.701961, 0.309804) # #E0B34F

const CLASSIC_COLORS := [
	Color(0.431373, 0.207843, 0.258824), # bordeaux #6E3542
	Color(0.717647, 0.662745, 0.541176), # crème #B7A98A
	Color(0.243137, 0.466667, 0.462745), # turquoise patiné #3E7776
]


static func traffic_palette(category: String) -> Array:
	match category:
		"berline":
			return SEDAN_COLORS
		"suv":
			return SUV_COLORS
		"camionnette":
			return VAN_COLORS
		"taxi":
			return TAXI_COLORS
		"ancienne":
			return CLASSIC_COLORS
		_:
			return SEDAN_COLORS


static func traffic_color(category: String, rng: RandomNumberGenerator) -> Color:
	var palette := traffic_palette(category)
	var color: Color = palette[rng.randi_range(0, palette.size() - 1)]
	# Variations légères de teinte et de valeur, sans modifier le RNG de gameplay.
	var hue: float = fposmod(color.h + rng.randf_range(-0.012, 0.012), 1.0)
	var saturation: float = clampf(color.s + rng.randf_range(-0.035, 0.035), 0.0, 1.0)
	var value: float = clampf(color.v + rng.randf_range(-0.045, 0.045), 0.0, 1.0)
	return Color.from_hsv(hue, saturation, value, color.a)


static func build_traffic(car: Node3D, category: String, body_color: Color) -> void:
	car.set_meta("vehicle_kind", category)
	car.set_meta("vehicle_category", category)
	car.set_meta("traffic_category", category)
	match category:
		"berline":
			build_sedan(car, body_color)
		"suv":
			build_suv(car, body_color)
		"camionnette":
			build_van(car, body_color)
		"taxi":
			build_taxi(car, body_color)
		"ancienne":
			build_classic(car, body_color)
		_:
			build_sedan(car, body_color)


static func _add_wheel_batches(car: Node3D, prefix: String, wheel: Material, hub: Material, radius: float, width: float, x: float, y: float, z_values: Array, spoke_count: int = 5, spoke_material: Material = null) -> void:
	var tire_transforms: Array[Transform3D] = []
	var hub_transforms: Array[Transform3D] = []
	var spoke_transforms: Array[Transform3D] = []
	var wheel_basis := Basis(Vector3.BACK, PI * 0.5)
	for side in [-1, 1]:
		for z in z_values:
			var wheel_z := float(z)
			var at := Vector3(float(side) * x, y, wheel_z)
			var hub_at := Vector3(float(side) * (x + 0.01), y, wheel_z)
			tire_transforms.append(InstanceBatch.cylinder_transform(at, radius, width, wheel_basis))
			hub_transforms.append(InstanceBatch.cylinder_transform(hub_at, radius * 0.50, width + 0.06, wheel_basis))
			for spoke in range(spoke_count):
				var angle := TAU * float(spoke) / float(spoke_count)
				var spoke_radius := radius * 0.22
				var spoke_at := Vector3(float(side) * (x + width * 0.5 + 0.05), y + sin(angle) * spoke_radius, wheel_z + cos(angle) * spoke_radius)
				spoke_transforms.append(InstanceBatch.box_transform(spoke_at, Vector3(0.035, 0.045, radius * 0.48), Basis(Vector3.RIGHT, -angle)))
	InstanceBatch.build(car, InstanceBatch.unit_cylinder(12), wheel, tire_transforms, [], prefix + "_tires", 0.0, true)
	InstanceBatch.build(car, InstanceBatch.unit_cylinder(12), hub, hub_transforms, [], prefix + "_hubs", 0.0, true)
	var spoke_surface: Material = hub if spoke_material == null else spoke_material
	InstanceBatch.build(car, InstanceBatch.unit_box(), spoke_surface, spoke_transforms, [], prefix + "_wheel_spokes", 0.0, false)


static func build_sedan(car: Node3D, body_color: Color) -> void:
	var body := CarFactory.make_material(body_color, 0.48, 0.32, 0.0, "paint")
	var glass := _shared_material("vehicle_glass", Color(0.055, 0.070, 0.085), 0.35, 0.18, 0.0, "glass")
	var dark := _shared_material("vehicle_dark", Color(0.025, 0.028, 0.032), 0.10, 0.72, 0.0, "rubber")
	var wheel := _shared_material("vehicle_wheel", Color(0.014, 0.016, 0.018), 0.0, 0.90, 0.0, "rubber")
	var hub := _shared_material("vehicle_hub", Color(0.58, 0.60, 0.62), 0.35, 0.38, 0.0, "metal")
	var trim := _shared_material("vehicle_trim", Color(0.075, 0.085, 0.095), 0.85, 0.32, 0.0, "metal")
	var headlight := _shared_material("traffic_headlight", Color(0.72, 0.78, 0.82), 0.10, 0.30, 0.85, "neon")
	var taillight := _shared_material("traffic_taillight", Color(0.72, 0.08, 0.16), 0.10, 0.35, 0.75, "neon")

	# Berline basse : capot, coffre et habitacle central bien distincts.
	_add_box(car, Vector3(1.82, 0.40, 3.62), Vector3(0, 0.53, 0), body)
	_add_box(car, Vector3(1.70, 0.14, 1.18), Vector3(0, 0.78, -1.20), body, Vector3(-0.06, 0, 0))
	_add_box(car, Vector3(1.64, 0.14, 0.86), Vector3(0, 0.77, 1.30), body, Vector3(0.04, 0, 0))
	_add_box(car, Vector3(1.30, 0.44, 1.42), Vector3(0, 1.03, 0.25), glass)
	_add_box(car, Vector3(1.38, 0.10, 1.04), Vector3(0, 1.30, 0.28), body)
	_add_box(car, Vector3(1.22, 0.08, 0.64), Vector3(0, 1.15, -0.57), glass, Vector3(-0.35, 0, 0))
	_add_box(car, Vector3(1.22, 0.08, 0.60), Vector3(0, 1.15, 1.05), glass, Vector3(0.35, 0, 0))
	for side in [-1, 1]:
		_add_box(car, Vector3(0.055, 0.34, 1.12), Vector3(float(side) * 0.66, 1.06, 0.25), glass)
		_add_box(car, Vector3(0.30, 0.05, 0.06), Vector3(float(side) * 0.78, 1.00, -0.48), trim)
		_add_box(car, Vector3(0.18, 0.12, 0.26), Vector3(float(side) * 0.98, 1.00, -0.48), body)
		_add_box(car, Vector3(0.06, 0.07, 0.18), Vector3(float(side) * 1.08, 1.00, -0.48), trim)
	_add_box(car, Vector3(1.88, 0.14, 0.18), Vector3(0, 0.39, -1.88), dark)
	_add_box(car, Vector3(1.88, 0.14, 0.18), Vector3(0, 0.39, 1.88), dark)
	_add_box(car, Vector3(1.42, 0.10, 0.16), Vector3(0, 0.30, -1.91), trim)
	_add_box(car, Vector3(1.42, 0.10, 0.16), Vector3(0, 0.30, 1.91), trim)

	_add_wheel_batches(car, "sedan", wheel, hub, 0.36, 0.28, 0.96, 0.38, [-1.18, 1.18], 5, trim)

	var headlight_transforms: Array[Transform3D] = []
	var taillight_transforms: Array[Transform3D] = []
	var detail_boxes: Array[Transform3D] = []
	for side in [-1, 1]:
		headlight_transforms.append(InstanceBatch.box_transform(Vector3(float(side) * 0.55, 0.68, -1.91), Vector3(0.38, 0.10, 0.055)))
		taillight_transforms.append(InstanceBatch.box_transform(Vector3(float(side) * 0.55, 0.68, 1.91), Vector3(0.38, 0.10, 0.055)))
		for z in [-0.45, 0.65]:
			detail_boxes.append(InstanceBatch.box_transform(Vector3(float(side) * 0.92, 0.72, float(z)), Vector3(0.035, 0.045, 0.22)))
	for x in [-0.42, 0.0, 0.42]:
		detail_boxes.append(InstanceBatch.box_transform(Vector3(float(x), 0.53, -1.94), Vector3(0.24, 0.16, 0.025)))
	detail_boxes.append(InstanceBatch.box_transform(Vector3(0, 1.39, 0.60), Vector3(0.10, 0.04, 0.10)))
	InstanceBatch.build(car, InstanceBatch.unit_box(), headlight, headlight_transforms, [], "sedan_headlights", 0.0, false)
	InstanceBatch.build(car, InstanceBatch.unit_box(), taillight, taillight_transforms, [], "sedan_taillights", 0.0, false)
	InstanceBatch.build(car, InstanceBatch.unit_box(), trim, detail_boxes, [], "sedan_greeble_boxes", 70.0, false)
	var antenna: Array[Transform3D] = [InstanceBatch.cylinder_transform(Vector3(0, 1.56, 0.60), 0.018, 0.30)]
	InstanceBatch.build(car, InstanceBatch.unit_cylinder(8), hub, antenna, [], "sedan_greeble_cylinders", 70.0, false)


static func build_suv(car: Node3D, body_color: Color) -> void:
	var body := CarFactory.make_material(body_color, 0.48, 0.34, 0.0, "paint")
	body.metallic = 0.28
	body.roughness = 0.40
	body.clearcoat = 0.40
	body.clearcoat_roughness = 0.18
	var glass := _shared_material("vehicle_glass", Color(0.055, 0.070, 0.085), 0.35, 0.18, 0.0, "glass")
	var dark := _shared_material("vehicle_dark", Color(0.025, 0.028, 0.032), 0.10, 0.72, 0.0, "rubber")
	var wheel := _shared_material("vehicle_wheel", Color(0.014, 0.016, 0.018), 0.0, 0.90, 0.0, "rubber")
	var hub := _shared_material("vehicle_hub", Color(0.58, 0.60, 0.62), 0.35, 0.38, 0.0, "metal")
	var trim := _shared_material("vehicle_trim", Color(0.075, 0.085, 0.095), 0.85, 0.32, 0.0, "metal")
	var headlight := _shared_material("traffic_headlight", Color(0.72, 0.78, 0.82), 0.10, 0.30, 0.85, "neon")
	var taillight := _shared_material("traffic_taillight", Color(0.72, 0.08, 0.16), 0.10, 0.35, 0.75, "neon")

	# SUV : caisse haute, capot court et habitacle presque vertical.
	_add_box(car, Vector3(1.88, 0.50, 3.70), Vector3(0, 0.60, 0), body)
	_add_box(car, Vector3(1.78, 0.28, 1.34), Vector3(0, 0.91, 1.12), body)
	_add_box(car, Vector3(1.72, 0.18, 0.90), Vector3(0, 0.91, -1.37), body, Vector3(-0.03, 0, 0))
	_add_box(car, Vector3(1.44, 0.56, 1.76), Vector3(0, 1.19, 0.18), glass)
	_add_box(car, Vector3(1.52, 0.12, 1.52), Vector3(0, 1.53, 0.22), body)
	_add_box(car, Vector3(1.34, 0.10, 0.68), Vector3(0, 1.30, -0.78), glass, Vector3(-0.18, 0, 0))
	_add_box(car, Vector3(1.34, 0.10, 0.58), Vector3(0, 1.30, 1.10), glass, Vector3(0.12, 0, 0))
	for side in [-1, 1]:
		_add_box(car, Vector3(0.06, 0.44, 1.40), Vector3(float(side) * 0.73, 1.22, 0.18), glass)
		_add_box(car, Vector3(0.30, 0.06, 0.07), Vector3(float(side) * 0.83, 1.13, -0.65), trim)
		_add_box(car, Vector3(0.20, 0.15, 0.28), Vector3(float(side) * 1.02, 1.13, -0.65), body)
		_add_box(car, Vector3(0.07, 0.09, 0.20), Vector3(float(side) * 1.13, 1.13, -0.65), trim)
	_add_box(car, Vector3(1.94, 0.18, 0.20), Vector3(0, 0.43, -1.93), dark)
	_add_box(car, Vector3(1.94, 0.18, 0.20), Vector3(0, 0.43, 1.93), dark)
	_add_box(car, Vector3(1.48, 0.10, 0.18), Vector3(0, 0.28, -1.96), trim)
	_add_box(car, Vector3(1.48, 0.10, 0.18), Vector3(0, 0.28, 1.96), trim)

	_add_wheel_batches(car, "suv", wheel, hub, 0.40, 0.30, 0.98, 0.42, [-1.22, 1.22], 5, trim)

	var headlight_transforms: Array[Transform3D] = []
	var taillight_transforms: Array[Transform3D] = []
	var detail_boxes: Array[Transform3D] = []
	var detail_cylinders: Array[Transform3D] = []
	for side in [-1, 1]:
		headlight_transforms.append(InstanceBatch.box_transform(Vector3(float(side) * 0.58, 0.78, -1.96), Vector3(0.40, 0.13, 0.055)))
		taillight_transforms.append(InstanceBatch.box_transform(Vector3(float(side) * 0.58, 0.80, 1.96), Vector3(0.40, 0.13, 0.055)))
		detail_boxes.append(InstanceBatch.box_transform(Vector3(float(side) * 0.63, 1.66, 0.22), Vector3(0.07, 0.08, 1.50)))
		for z in [-0.48, 0.72]:
			detail_boxes.append(InstanceBatch.box_transform(Vector3(float(side) * 0.63, 1.59, float(z)), Vector3(0.10, 0.10, 0.10)))
			detail_boxes.append(InstanceBatch.box_transform(Vector3(float(side) * 0.95, 0.82, float(z)), Vector3(0.035, 0.05, 0.24)))
		detail_cylinders.append(InstanceBatch.cylinder_transform(Vector3(float(side) * 0.55, 0.32, 2.03), 0.055, 0.20, Basis(Vector3.RIGHT, PI * 0.5)))
	for x in [-0.44, 0.0, 0.44]:
		detail_boxes.append(InstanceBatch.box_transform(Vector3(float(x), 0.62, -1.99), Vector3(0.26, 0.18, 0.025)))
	detail_boxes.append(InstanceBatch.box_transform(Vector3(0, 1.64, 0.72), Vector3(0.11, 0.05, 0.11)))
	detail_cylinders.append(InstanceBatch.cylinder_transform(Vector3(0, 1.82, 0.72), 0.020, 0.34))
	InstanceBatch.build(car, InstanceBatch.unit_box(), headlight, headlight_transforms, [], "suv_headlights", 0.0, false)
	InstanceBatch.build(car, InstanceBatch.unit_box(), taillight, taillight_transforms, [], "suv_taillights", 0.0, false)
	InstanceBatch.build(car, InstanceBatch.unit_box(), trim, detail_boxes, [], "suv_greeble_boxes", 70.0, false)
	InstanceBatch.build(car, InstanceBatch.unit_cylinder(8), hub, detail_cylinders, [], "suv_greeble_cylinders", 70.0, false)


static func build_van(car: Node3D, body_color: Color) -> void:
	var body := CarFactory.make_material(body_color, 0.40, 0.40, 0.0, "paint")
	body.metallic = 0.25
	body.roughness = 0.44
	body.clearcoat = 0.30
	body.clearcoat_roughness = 0.20
	var glass := _shared_material("vehicle_glass", Color(0.055, 0.070, 0.085), 0.35, 0.18, 0.0, "glass")
	var dark := _shared_material("vehicle_dark", Color(0.025, 0.028, 0.032), 0.10, 0.72, 0.0, "rubber")
	var wheel := _shared_material("vehicle_wheel", Color(0.014, 0.016, 0.018), 0.0, 0.90, 0.0, "rubber")
	var hub := _shared_material("vehicle_hub", Color(0.58, 0.60, 0.62), 0.35, 0.38, 0.0, "metal")
	var trim := _shared_material("vehicle_trim", Color(0.075, 0.085, 0.095), 0.85, 0.32, 0.0, "metal")
	var headlight := _shared_material("traffic_headlight", Color(0.72, 0.78, 0.82), 0.10, 0.30, 0.85, "neon")
	var taillight := _shared_material("traffic_taillight", Color(0.72, 0.08, 0.16), 0.10, 0.35, 0.75, "neon")

	# Cabine avant et caisse de chargement arrière, sur un châssis commun.
	_add_box(car, Vector3(1.88, 0.28, 3.95), Vector3(0, 0.45, 0), dark)
	_add_box(car, Vector3(1.82, 0.62, 1.42), Vector3(0, 0.78, -1.20), body)
	_add_box(car, Vector3(1.70, 0.16, 0.42), Vector3(0, 0.93, -1.72), body)
	_add_box(car, Vector3(1.56, 0.52, 1.30), Vector3(0, 1.22, -1.20), glass)
	_add_box(car, Vector3(1.82, 0.12, 1.42), Vector3(0, 1.52, -1.20), body)
	_add_box(car, Vector3(1.46, 0.42, 0.06), Vector3(0, 1.25, -1.94), glass)
	for side in [-1, 1]:
		_add_box(car, Vector3(0.06, 0.40, 1.10), Vector3(float(side) * 0.88, 1.25, -1.20), glass)
		for z in [-1.75, -0.65]:
			_add_box(car, Vector3(0.08, 0.52, 0.08), Vector3(float(side) * 0.86, 1.25, float(z)), body)
		_add_box(car, Vector3(0.30, 0.06, 0.07), Vector3(float(side) * 0.86, 1.20, -1.42), trim)
		_add_box(car, Vector3(0.20, 0.16, 0.26), Vector3(float(side) * 1.04, 1.20, -1.42), body)
	_add_box(car, Vector3(1.86, 1.12, 2.28), Vector3(0, 1.02, 0.72), body)
	_add_box(car, Vector3(1.90, 0.10, 2.30), Vector3(0, 1.63, 0.72), body)
	_add_box(car, Vector3(1.60, 0.94, 0.06), Vector3(0, 1.03, 1.89), dark)
	_add_box(car, Vector3(1.94, 0.16, 0.20), Vector3(0, 0.36, -2.02), dark)
	_add_box(car, Vector3(1.94, 0.16, 0.20), Vector3(0, 0.36, 2.02), dark)
	_add_box(car, Vector3(1.46, 0.10, 0.16), Vector3(0, 0.25, -2.04), trim)
	_add_box(car, Vector3(1.46, 0.10, 0.16), Vector3(0, 0.25, 2.04), trim)

	_add_wheel_batches(car, "van", wheel, hub, 0.38, 0.28, 0.96, 0.40, [-1.25, 1.25], 5, trim)

	var headlight_transforms: Array[Transform3D] = []
	var taillight_transforms: Array[Transform3D] = []
	var detail_boxes: Array[Transform3D] = []
	var detail_cylinders: Array[Transform3D] = []
	for side in [-1, 1]:
		headlight_transforms.append(InstanceBatch.box_transform(Vector3(float(side) * 0.58, 0.72, -2.04), Vector3(0.38, 0.14, 0.055)))
		taillight_transforms.append(InstanceBatch.box_transform(Vector3(float(side) * 0.58, 0.72, 2.04), Vector3(0.38, 0.14, 0.055)))
		for z in [-0.25, 0.35, 0.95, 1.55]:
			detail_boxes.append(InstanceBatch.box_transform(Vector3(float(side) * 0.95, 1.03, float(z)), Vector3(0.045, 0.92, 0.055)))
		detail_boxes.append(InstanceBatch.box_transform(Vector3(float(side) * 0.28, 1.00, 1.94), Vector3(0.20, 0.045, 0.035)))
		detail_cylinders.append(InstanceBatch.cylinder_transform(Vector3(float(side) * 0.55, 0.30, 2.10), 0.055, 0.20, Basis(Vector3.RIGHT, PI * 0.5)))
	for x in [-0.42, 0.0, 0.42]:
		detail_boxes.append(InstanceBatch.box_transform(Vector3(float(x), 0.60, -2.06), Vector3(0.25, 0.18, 0.025)))
	detail_boxes.append(InstanceBatch.box_transform(Vector3(0, 1.03, 1.94), Vector3(0.035, 0.94, 0.035)))
	for z in [0.20, 1.10]:
		detail_boxes.append(InstanceBatch.box_transform(Vector3(0, 1.72, float(z)), Vector3(0.52, 0.08, 0.34)))
	detail_boxes.append(InstanceBatch.box_transform(Vector3(0, 1.61, -0.95), Vector3(0.10, 0.05, 0.10)))
	detail_cylinders.append(InstanceBatch.cylinder_transform(Vector3(0, 1.79, -0.95), 0.018, 0.32))
	InstanceBatch.build(car, InstanceBatch.unit_box(), headlight, headlight_transforms, [], "van_headlights", 0.0, false)
	InstanceBatch.build(car, InstanceBatch.unit_box(), taillight, taillight_transforms, [], "van_taillights", 0.0, false)
	InstanceBatch.build(car, InstanceBatch.unit_box(), trim, detail_boxes, [], "van_greeble_boxes", 70.0, false)
	InstanceBatch.build(car, InstanceBatch.unit_cylinder(8), hub, detail_cylinders, [], "van_greeble_cylinders", 70.0, false)


static func build_taxi(car: Node3D, body_color: Color) -> void:
	var body := CarFactory.make_material(body_color, 0.42, 0.34, 0.0, "paint")
	body.metallic = 0.35
	body.roughness = 0.34
	body.clearcoat = 0.55
	var secondary := _shared_material("taxi_black", TAXI_BLACK, 0.35, 0.40, 0.0, "paint")
	var glass := _shared_material("vehicle_glass", Color(0.055, 0.070, 0.085), 0.35, 0.18, 0.0, "glass")
	var dark := _shared_material("vehicle_dark", Color(0.025, 0.028, 0.032), 0.10, 0.72, 0.0, "rubber")
	var wheel := _shared_material("vehicle_wheel", Color(0.014, 0.016, 0.018), 0.0, 0.90, 0.0, "rubber")
	var hub := _shared_material("vehicle_hub", Color(0.58, 0.60, 0.62), 0.35, 0.38, 0.0, "metal")
	var trim := _shared_material("vehicle_trim", Color(0.075, 0.085, 0.095), 0.85, 0.32, 0.0, "metal")
	var headlight := _shared_material("traffic_headlight", Color(0.72, 0.78, 0.82), 0.10, 0.30, 0.85, "neon")
	var taillight := _shared_material("traffic_taillight", Color(0.72, 0.08, 0.16), 0.10, 0.35, 0.75, "neon")
	var sign_material := _shared_material("taxi_sign", TAXI_SIGN, 0.15, 0.30, 0.55, "neon")

	# Base de berline avec un capot, un coffre et des flancs deux tons.
	_add_box(car, Vector3(1.82, 0.40, 3.62), Vector3(0, 0.53, 0), body)
	_add_box(car, Vector3(1.70, 0.14, 1.18), Vector3(0, 0.78, -1.20), secondary, Vector3(-0.06, 0, 0))
	_add_box(car, Vector3(1.64, 0.14, 0.86), Vector3(0, 0.77, 1.30), secondary, Vector3(0.04, 0, 0))
	_add_box(car, Vector3(1.30, 0.44, 1.42), Vector3(0, 1.03, 0.25), glass)
	_add_box(car, Vector3(1.38, 0.10, 1.04), Vector3(0, 1.30, 0.28), secondary)
	_add_box(car, Vector3(1.22, 0.08, 0.64), Vector3(0, 1.15, -0.57), glass, Vector3(-0.35, 0, 0))
	_add_box(car, Vector3(1.22, 0.08, 0.60), Vector3(0, 1.15, 1.05), glass, Vector3(0.35, 0, 0))
	for side in [-1, 1]:
		_add_box(car, Vector3(0.055, 0.34, 1.12), Vector3(float(side) * 0.66, 1.06, 0.25), glass)
		_add_box(car, Vector3(0.035, 0.16, 1.30), Vector3(float(side) * 0.92, 0.62, 0.25), secondary)
		_add_box(car, Vector3(0.30, 0.05, 0.06), Vector3(float(side) * 0.78, 1.00, -0.48), trim)
		_add_box(car, Vector3(0.18, 0.12, 0.26), Vector3(float(side) * 0.98, 1.00, -0.48), secondary)
		_add_box(car, Vector3(0.06, 0.07, 0.18), Vector3(float(side) * 1.08, 1.00, -0.48), trim)
	_add_box(car, Vector3(1.88, 0.14, 0.18), Vector3(0, 0.39, -1.88), dark)
	_add_box(car, Vector3(1.88, 0.14, 0.18), Vector3(0, 0.39, 1.88), dark)
	_add_box(car, Vector3(1.42, 0.10, 0.16), Vector3(0, 0.30, -1.91), trim)
	_add_box(car, Vector3(1.42, 0.10, 0.16), Vector3(0, 0.30, 1.91), trim)
	_add_box(car, Vector3(0.62, 0.06, 0.32), Vector3(0, 1.39, 0.28), dark)

	_add_wheel_batches(car, "taxi", wheel, hub, 0.36, 0.28, 0.96, 0.38, [-1.18, 1.18], 5, trim)

	var headlight_transforms: Array[Transform3D] = []
	var taillight_transforms: Array[Transform3D] = []
	var detail_boxes: Array[Transform3D] = []
	var detail_cylinders: Array[Transform3D] = []
	for side in [-1, 1]:
		headlight_transforms.append(InstanceBatch.box_transform(Vector3(float(side) * 0.55, 0.68, -1.91), Vector3(0.38, 0.10, 0.055)))
		taillight_transforms.append(InstanceBatch.box_transform(Vector3(float(side) * 0.55, 0.68, 1.91), Vector3(0.38, 0.10, 0.055)))
		for z in [-0.45, 0.65]:
			detail_boxes.append(InstanceBatch.box_transform(Vector3(float(side) * 0.94, 0.72, float(z)), Vector3(0.035, 0.045, 0.22)))
		detail_cylinders.append(InstanceBatch.cylinder_transform(Vector3(float(side) * 0.45, 0.32, 2.00), 0.050, 0.18, Basis(Vector3.RIGHT, PI * 0.5)))
	for x in [-0.42, 0.0, 0.42]:
		detail_boxes.append(InstanceBatch.box_transform(Vector3(float(x), 0.53, -1.94), Vector3(0.24, 0.16, 0.025)))
	var sign_transform: Array[Transform3D] = [InstanceBatch.box_transform(Vector3(0, 1.50, 0.28), Vector3(0.52, 0.16, 0.26))]
	InstanceBatch.build(car, InstanceBatch.unit_box(), headlight, headlight_transforms, [], "taxi_headlights", 0.0, false)
	InstanceBatch.build(car, InstanceBatch.unit_box(), taillight, taillight_transforms, [], "taxi_taillights", 0.0, false)
	InstanceBatch.build(car, InstanceBatch.unit_box(), sign_material, sign_transform, [], "taxi_roof_sign", 0.0, false)
	InstanceBatch.build(car, InstanceBatch.unit_box(), trim, detail_boxes, [], "taxi_greeble_boxes", 70.0, false)
	InstanceBatch.build(car, InstanceBatch.unit_cylinder(8), hub, detail_cylinders, [], "taxi_greeble_cylinders", 70.0, false)


static func build_classic(car: Node3D, body_color: Color) -> void:
	var body := CarFactory.make_material(body_color, 0.40, 0.38, 0.0, "paint")
	body.metallic = 0.32
	body.roughness = 0.40
	body.clearcoat = 0.45
	body.clearcoat_roughness = 0.18
	var glass := _shared_material("vehicle_glass", Color(0.055, 0.070, 0.085), 0.35, 0.18, 0.0, "glass")
	var dark := _shared_material("vehicle_dark", Color(0.025, 0.028, 0.032), 0.10, 0.72, 0.0, "rubber")
	var wheel := _shared_material("vehicle_wheel", Color(0.014, 0.016, 0.018), 0.0, 0.90, 0.0, "rubber")
	var hub := _shared_material("vehicle_hub", Color(0.58, 0.60, 0.62), 0.35, 0.38, 0.0, "metal")
	var chrome := _shared_material("classic_chrome", Color(0.62, 0.64, 0.65), 0.85, 0.22, 0.0, "metal")
	var headlight := _shared_material("classic_headlight", Color(0.78, 0.75, 0.64), 0.10, 0.28, 0.75, "neon")
	var taillight := _shared_material("traffic_taillight", Color(0.72, 0.08, 0.16), 0.10, 0.35, 0.75, "neon")

	# Long capot, habitacle étroit et ailes arrondies en cylindres horizontaux.
	_add_box(car, Vector3(1.80, 0.22, 3.95), Vector3(0, 0.38, 0), dark)
	_add_box(car, Vector3(1.76, 0.34, 3.80), Vector3(0, 0.57, 0), body)
	_add_box(car, Vector3(1.58, 0.20, 1.85), Vector3(0, 0.81, -1.10), body, Vector3(-0.03, 0, 0))
	_add_box(car, Vector3(1.56, 0.16, 0.86), Vector3(0, 0.78, 1.50), body)
	_add_box(car, Vector3(1.12, 0.46, 1.08), Vector3(0, 1.04, 0.62), glass)
	_add_box(car, Vector3(1.20, 0.10, 0.88), Vector3(0, 1.34, 0.65), body)
	_add_box(car, Vector3(1.04, 0.08, 0.52), Vector3(0, 1.13, 0.02), glass, Vector3(-0.28, 0, 0))
	_add_box(car, Vector3(1.04, 0.08, 0.46), Vector3(0, 1.13, 1.22), glass, Vector3(0.25, 0, 0))
	for side in [-1, 1]:
		_add_box(car, Vector3(0.05, 0.34, 0.78), Vector3(float(side) * 0.57, 1.07, 0.62), glass)
		_add_box(car, Vector3(0.20, 0.08, 1.60), Vector3(float(side) * 0.94, 0.37, 0.10), dark)
		_add_box(car, Vector3(0.24, 0.045, 0.045), Vector3(float(side) * 0.68, 1.04, 0.05), chrome)
		_add_cylinder(car, 0.09, 0.08, Vector3(float(side) * 0.86, 1.04, 0.05), chrome, Vector3(0, 0, PI * 0.5))
	_add_box(car, Vector3(1.92, 0.10, 0.16), Vector3(0, 0.36, -2.02), chrome)
	_add_box(car, Vector3(1.92, 0.10, 0.16), Vector3(0, 0.36, 2.02), chrome)
	_add_box(car, Vector3(0.72, 0.26, 0.06), Vector3(0, 0.60, -1.99), dark)

	_add_wheel_batches(car, "classic", wheel, hub, 0.34, 0.24, 0.94, 0.36, [-1.22, 1.22], 5, chrome)
	var fender_transforms: Array[Transform3D] = []
	var headlight_transforms: Array[Transform3D] = []
	var taillight_transforms: Array[Transform3D] = []
	var detail_boxes: Array[Transform3D] = []
	var detail_cylinders: Array[Transform3D] = []
	var fender_basis := Basis(Vector3.RIGHT, PI * 0.5)
	for side in [-1, 1]:
		for z in [-1.22, 1.22]:
			fender_transforms.append(InstanceBatch.cylinder_transform(Vector3(float(side) * 0.92, 0.73, float(z)), 0.17, 1.00, fender_basis))
		headlight_transforms.append(InstanceBatch.cylinder_transform(Vector3(float(side) * 0.53, 0.78, -2.04), 0.13, 0.08, fender_basis))
		taillight_transforms.append(InstanceBatch.cylinder_transform(Vector3(float(side) * 0.55, 0.67, 2.00), 0.10, 0.08, fender_basis))
		detail_boxes.append(InstanceBatch.box_transform(Vector3(float(side) * 0.80, 0.83, 0.55), Vector3(0.04, 0.04, 0.18)))
		detail_cylinders.append(InstanceBatch.cylinder_transform(Vector3(float(side) * 0.52, 0.29, 2.10), 0.045, 0.18, fender_basis))
	detail_boxes.append(InstanceBatch.box_transform(Vector3(0, 0.93, -1.10), Vector3(0.035, 0.025, 1.50)))
	for x in [-0.24, 0.0, 0.24]:
		detail_boxes.append(InstanceBatch.box_transform(Vector3(float(x), 0.60, -2.03), Vector3(0.035, 0.22, 0.025)))
	for z in [1.30, 1.70]:
		detail_boxes.append(InstanceBatch.box_transform(Vector3(0, 0.90, float(z)), Vector3(0.82, 0.035, 0.035)))
	detail_boxes.append(InstanceBatch.box_transform(Vector3(0, 1.41, 0.95), Vector3(0.10, 0.05, 0.10)))
	detail_cylinders.append(InstanceBatch.cylinder_transform(Vector3(0, 1.59, 0.95), 0.018, 0.32))
	InstanceBatch.build(car, InstanceBatch.unit_cylinder(12), body, fender_transforms, [], "classic_fenders", 0.0, true)
	InstanceBatch.build(car, InstanceBatch.unit_cylinder(16), headlight, headlight_transforms, [], "classic_headlights", 0.0, false)
	InstanceBatch.build(car, InstanceBatch.unit_cylinder(16), taillight, taillight_transforms, [], "classic_taillights", 0.0, false)
	InstanceBatch.build(car, InstanceBatch.unit_box(), chrome, detail_boxes, [], "classic_greeble_boxes", 70.0, false)
	InstanceBatch.build(car, InstanceBatch.unit_cylinder(8), chrome, detail_cylinders, [], "classic_greeble_cylinders", 70.0, false)
