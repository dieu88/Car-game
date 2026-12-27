extends RefCounted
## Versions simplifiées uniquement visuelles des véhicules de trafic.

const CarFactory = preload("res://scripts/shared/car_factory.gd")
const InstanceBatch = preload("res://scripts/shared/instance_batch.gd")

static var _materials: Dictionary = {}


static func _material(key: String, color: Color, metallic: float, roughness: float, emission: float = 0.0, surface: String = "") -> StandardMaterial3D:
	if not _materials.has(key):
		_materials[key] = CarFactory.make_material(color, metallic, roughness, emission, surface)
	return _materials[key]


static func _add_box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = InstanceBatch.unit_box()
	instance.material_override = material
	instance.position = at
	instance.scale = size
	instance.set_meta("quality_ignore_lod", true)
	parent.add_child(instance)
	return instance


static func _add_wheels(parent: Node3D, category: String, level: int, radius: float, width: float, x: float, y: float, z_values: Array, wheel: Material, hub: Material) -> void:
	var tire_transforms: Array[Transform3D] = []
	var hub_transforms: Array[Transform3D] = []
	var wheel_basis := Basis(Vector3.BACK, PI * 0.5)
	for side in [-1, 1]:
		for z in z_values:
			tire_transforms.append(InstanceBatch.cylinder_transform(Vector3(float(side) * x, y, float(z)), radius, width, wheel_basis))
			hub_transforms.append(InstanceBatch.cylinder_transform(Vector3(float(side) * (x + 0.01), y, float(z)), radius * 0.50, width + 0.04, wheel_basis))
	var prefix := "lod_" + category + "_level" + str(level)
	InstanceBatch.build(parent, InstanceBatch.unit_cylinder(8 if level == 2 else 12), wheel, tire_transforms, [], prefix + "_tires", 0.0, level == 1)
	if level == 1:
		InstanceBatch.build(parent, InstanceBatch.unit_cylinder(8), hub, hub_transforms, [], prefix + "_hubs", 0.0, false)


static func _add_lights(parent: Node3D, category: String, level: int, y: float, front_z: float, rear_z: float, half_width: float) -> void:
	var headlight := _material("lod_headlight", Color(0.72, 0.78, 0.82), 0.10, 0.30, 0.85, "neon")
	var taillight := _material("lod_taillight", Color(0.72, 0.08, 0.16), 0.10, 0.35, 0.75, "neon")
	var head: Array[Transform3D] = []
	var tail: Array[Transform3D] = []
	for side in [-1, 1]:
		head.append(InstanceBatch.box_transform(Vector3(float(side) * half_width, y, front_z), Vector3(0.38, 0.10, 0.055)))
		tail.append(InstanceBatch.box_transform(Vector3(float(side) * half_width, y, rear_z), Vector3(0.38, 0.10, 0.055)))
	var prefix := "lod_" + category + "_level" + str(level)
	InstanceBatch.build(parent, InstanceBatch.unit_box(), headlight, head, [], prefix + "_headlights", 0.0, false)
	InstanceBatch.build(parent, InstanceBatch.unit_box(), taillight, tail, [], prefix + "_taillights", 0.0, false)


static func build(parent: Node3D, category: String, body_color: Color, level: int) -> void:
	var body := CarFactory.make_material(body_color, 0.45, 0.36, 0.0, "paint")
	var glass := _material("lod_glass", Color(0.055, 0.070, 0.085), 0.35, 0.18, 0.0, "glass")
	var dark := _material("lod_dark", Color(0.025, 0.028, 0.032), 0.10, 0.72, 0.0, "rubber")
	var wheel := _material("lod_wheel", Color(0.014, 0.016, 0.018), 0.0, 0.90, 0.0, "rubber")
	var hub := _material("lod_hub", Color(0.58, 0.60, 0.62), 0.35, 0.38, 0.0, "metal")
	parent.set_meta("traffic_lod_level", level)
	var wheel_radius := 0.36
	var wheel_width := 0.28
	var wheel_x := 0.96
	var wheel_y := 0.38
	var wheel_z := [-1.18, 1.18]
	var light_y := 0.68
	var front_z := -1.91
	var rear_z := 1.91
	var half_width := 0.55

	if level == 2:
		match category:
			"suv":
				_add_box(parent, Vector3(1.88, 1.10, 3.70), Vector3(0, 0.85, 0), body)
				wheel_radius = 0.40
				wheel_y = 0.42
				light_y = 0.78
			"camionnette":
				_add_box(parent, Vector3(1.86, 1.50, 3.95), Vector3(0, 0.98, 0), body)
				wheel_radius = 0.38
				wheel_y = 0.40
				front_z = -2.04
				rear_z = 2.04
			"ancienne":
				_add_box(parent, Vector3(1.76, 0.62, 3.95), Vector3(0, 0.66, 0), body)
				wheel_radius = 0.34
				wheel_width = 0.24
				wheel_y = 0.36
				front_z = -2.04
				rear_z = 2.00
			_:
				_add_box(parent, Vector3(1.82, 0.72, 3.62), Vector3(0, 0.70, 0), body)
		_add_wheels(parent, category, level, wheel_radius, wheel_width, wheel_x, wheel_y, wheel_z, wheel, hub)
		_add_lights(parent, category, level, light_y, front_z, rear_z, half_width)
		return

	match category:
		"suv":
			_add_box(parent, Vector3(1.88, 0.50, 3.70), Vector3(0, 0.60, 0), body)
			_add_box(parent, Vector3(1.44, 0.56, 1.76), Vector3(0, 1.19, 0.18), glass)
			_add_box(parent, Vector3(1.52, 0.12, 1.52), Vector3(0, 1.53, 0.22), body)
			wheel_radius = 0.40
			wheel_width = 0.30
			wheel_x = 0.98
			wheel_y = 0.42
			wheel_z = [-1.22, 1.22]
			light_y = 0.78
			front_z = -1.96
			rear_z = 1.96
		"camionnette":
			_add_box(parent, Vector3(1.88, 0.28, 3.95), Vector3(0, 0.45, 0), dark)
			_add_box(parent, Vector3(1.82, 0.62, 1.42), Vector3(0, 0.78, -1.20), body)
			_add_box(parent, Vector3(1.56, 0.52, 1.30), Vector3(0, 1.22, -1.20), glass)
			_add_box(parent, Vector3(1.86, 1.12, 2.28), Vector3(0, 1.02, 0.72), body)
			wheel_radius = 0.38
			wheel_y = 0.40
			wheel_z = [-1.25, 1.25]
			light_y = 0.72
			front_z = -2.04
			rear_z = 2.04
		"ancienne":
			_add_box(parent, Vector3(1.76, 0.34, 3.80), Vector3(0, 0.57, 0), body)
			_add_box(parent, Vector3(1.58, 0.20, 1.85), Vector3(0, 0.81, -1.10), body)
			_add_box(parent, Vector3(1.12, 0.46, 1.08), Vector3(0, 1.04, 0.62), glass)
			wheel_radius = 0.34
			wheel_width = 0.24
			wheel_x = 0.94
			wheel_y = 0.36
			wheel_z = [-1.22, 1.22]
			light_y = 0.78
			front_z = -2.04
			rear_z = 2.00
		_:
			_add_box(parent, Vector3(1.82, 0.40, 3.62), Vector3(0, 0.53, 0), body)
			_add_box(parent, Vector3(1.30, 0.44, 1.42), Vector3(0, 1.03, 0.25), glass)
			_add_box(parent, Vector3(1.38, 0.10, 1.04), Vector3(0, 1.30, 0.28), body)
			if category == "taxi":
				var sign_material := _material("lod_taxi_sign", Color(0.878431, 0.701961, 0.309804), 0.15, 0.30, 0.55, "neon")
				_add_box(parent, Vector3(0.52, 0.16, 0.26), Vector3(0, 1.50, 0.28), sign_material)
	_add_wheels(parent, category, level, wheel_radius, wheel_width, wheel_x, wheel_y, wheel_z, wheel, hub)
	_add_lights(parent, category, level, light_y, front_z, rear_z, half_width)
