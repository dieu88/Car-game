extends RefCounted
## Détails mécaniques modérés, regroupés dans des batches GPU.

const CarFactory = preload("res://scripts/shared/car_factory.gd")
const InstanceBatch = preload("res://scripts/shared/instance_batch.gd")


static func _placed(track, z: float, lateral: float, vertical: float, local: Transform3D) -> Transform3D:
	var forward: Vector3 = track.road_forward(z)
	var right: Vector3 = forward.cross(Vector3.UP).normalized()
	var up: Vector3 = right.cross(forward).normalized()
	var basis := Basis(right, up, -forward)
	var origin: Vector3 = track.road_center(z) + right * lateral + up * vertical
	return Transform3D(basis, origin) * local


static func add_building(parent: Node3D, width: float, depth: float, height: float, side: int, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var dark := CarFactory.make_material(Color(0.065, 0.075, 0.085), 0.72, 0.40, 0.0, "metal")
	var metal := CarFactory.make_material(Color(0.16, 0.18, 0.20), 0.82, 0.32, 0.0, "metal")
	var boxes: Array[Transform3D] = []
	var cylinders: Array[Transform3D] = []
	var facade_x: float = -side * (width * 0.5 + 0.06)
	for ratio in [0.38, 0.68]:
		boxes.append(InstanceBatch.box_transform(Vector3(facade_x, height * ratio, 0), Vector3(0.07, 0.09, depth * 0.62)))
	boxes.append(InstanceBatch.box_transform(Vector3(facade_x, height * 0.52, depth * 0.32), Vector3(0.07, height * 0.22, 0.16)))
	var cable_x := facade_x - side * 0.05
	cylinders.append(InstanceBatch.cylinder_between_transform(
		Vector3(cable_x, height * 0.25, -depth * 0.35),
		Vector3(cable_x, height * 0.75, depth * 0.35),
		0.025
	))
	if rng.randf() < 0.55:
		var ac_x := facade_x - side * 0.28
		var ac_y := height * 0.58
		var ac_z := -depth * 0.22
		boxes.append(InstanceBatch.box_transform(Vector3(ac_x, ac_y, ac_z), Vector3(0.55, 0.42, 0.72)))
		cylinders.append(InstanceBatch.cylinder_transform(Vector3(ac_x - side * 0.30, ac_y, ac_z), 0.16, 0.06, Basis(Vector3.BACK, PI * 0.5)))
	if rng.randf() < 0.30:
		var antenna_x := width * 0.30
		var antenna_z := depth * 0.22
		cylinders.append(InstanceBatch.cylinder_transform(Vector3(antenna_x, height + 0.65, antenna_z), 0.025, 1.30))
		boxes.append(InstanceBatch.box_transform(Vector3(antenna_x, height + 1.0, antenna_z), Vector3(0.55, 0.035, 0.035)))
	InstanceBatch.build(parent, InstanceBatch.unit_box(), dark, boxes, [], "building_greeble_boxes", 170.0, false)
	InstanceBatch.build(parent, InstanceBatch.unit_cylinder(8), metal, cylinders, [], "building_greeble_cylinders", 170.0, false)


static func add_roadside(root: Node3D, track, z: float, biome: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(z * 37.0 + biome * 101.0)
	var dark := CarFactory.make_material(Color(0.055, 0.065, 0.075), 0.72, 0.42, 0.0, "metal")
	var metal := CarFactory.make_material(Color(0.15, 0.17, 0.19), 0.82, 0.32, 0.0, "metal")
	var marker_material := CarFactory.make_material(Color(0.32, 0.38, 0.42), 0.25, 0.25, 0.20, "signal")
	var asphalt := CarFactory.make_material(Color(0.32, 0.34, 0.36), 0.05, 0.72, 0.0, "asphalt")
	asphalt.albedo_texture = CarFactory.get_asphalt_texture()
	var boxes: Array[Transform3D] = []
	var cylinders: Array[Transform3D] = []
	var markers: Array[Transform3D] = []
	var patches: Array[Transform3D] = []
	for side in [-1, 1]:
		var drain_z: float = z + float(side) * 2.0
		boxes.append(_placed(track, drain_z, side * 6.95, 0.0, InstanceBatch.box_transform(Vector3(0, 0.04, 0), Vector3(0.55, 0.035, 0.85))))
		for offset in [-0.25, 0.0, 0.25]:
			boxes.append(_placed(track, drain_z, side * 6.95, 0.0, InstanceBatch.box_transform(Vector3(0, 0.065, offset), Vector3(0.45, 0.02, 0.055))))
		boxes.append(_placed(track, z - side * 3.0, side * 9.5, -0.12, InstanceBatch.box_transform(Vector3(0, 0.35, 0), Vector3(0.48, 0.70, 0.38))))
		var cable_start := _placed(track, z - 5.0, side * 9.0, -0.02, Transform3D(Basis.IDENTITY, Vector3(0, 0.18, 0))).origin
		var cable_end := _placed(track, z + 5.0, side * 9.0, -0.02, Transform3D(Basis.IDENTITY, Vector3(0, 0.18, 0))).origin
		cylinders.append(InstanceBatch.cylinder_between_transform(cable_start, cable_end, 0.025))
		boxes.append(_placed(track, z + 4.0, side * 7.1, -0.03, InstanceBatch.box_transform(Vector3(0, 0.25, 0), Vector3(0.05, 0.50, 0.05))))
		markers.append(_placed(track, z + 4.0, side * 7.1, -0.03, InstanceBatch.box_transform(Vector3(0, 0.55, 0), Vector3(0.12, 0.18, 0.08))))
		if rng.randf() < 0.45:
			patches.append(_placed(track, z + rng.randf_range(-4.0, 4.0), side * 6.25, 0.008, InstanceBatch.box_transform(Vector3.ZERO, Vector3(0.32, 0.015, 1.10))))
	InstanceBatch.build(root, InstanceBatch.unit_box(), dark, boxes, [], "road_greeble_boxes", 140.0, false)
	InstanceBatch.build(root, InstanceBatch.unit_cylinder(8), metal, cylinders, [], "road_greeble_cylinders", 140.0, false)
	InstanceBatch.build(root, InstanceBatch.unit_box(), marker_material, markers, [], "road_greeble_markers", 90.0, false)
	InstanceBatch.build(root, InstanceBatch.unit_box(), asphalt, patches, [], "road_greeble_patches", 90.0, false)
