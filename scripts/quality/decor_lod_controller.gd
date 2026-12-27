extends Node3D
## Contrôle visuel de trois niveaux pour un groupe de décor procédural.

const InstanceBatch = preload("res://scripts/shared/instance_batch.gd")

static var _sphere_cache: Dictionary = {}

var manager: Node
var target: Node3D
var camera: Camera3D
var detailed_root: Node3D
var simplified_root: Node3D
var simple_root: Node3D
var kind := ""
var enabled := false
var near_distance := 170.0
var far_distance := 340.0
var base_near := 170.0
var base_far := 340.0
var current_lod := -1


func setup(group: Node3D, quality_manager: Node) -> void:
	manager = quality_manager
	target = group
	kind = String(group.get_meta("quality_lod_kind"))
	match kind:
		"house":
			base_near = 90.0
			base_far = 180.0
		"neon_tree":
			base_near = 90.0
			base_far = 180.0
		"tree":
			base_near = 75.0
			base_far = 150.0
		"factory":
			base_near = 110.0
			base_far = 220.0
		_:
			base_near = 170.0
			base_far = 340.0
	detailed_root = Node3D.new()
	detailed_root.name = "DetailedModel"
	group.add_child(detailed_root)
	for child in group.get_children():
		if child == self or child == detailed_root:
			continue
		group.remove_child(child)
		detailed_root.add_child(child)
	simplified_root = Node3D.new()
	simplified_root.name = "SimplifiedModel"
	group.add_child(simplified_root)
	simple_root = Node3D.new()
	simple_root.name = "SimpleModel"
	group.add_child(simple_root)
	_build_proxies(group)
	group.set_meta("quality_lod_wrapped", true)
	set_meta("quality_lod_controller", true)
	manager.register_lod_controller(self)
	apply_quality_settings(manager)


func _build_proxies(group: Node3D) -> void:
	var size: Vector3 = group.get_meta("quality_lod_size", Vector3.ONE)
	var primary: Material = group.get_meta("quality_lod_material", null)
	var secondary: Material = group.get_meta("quality_lod_secondary", primary)
	var offset: Vector3 = group.get_meta("quality_lod_offset", Vector3.ZERO)
	match kind:
		"neon_tree":
			_add_cylinder(simplified_root, Vector3(0, 1.1, 0), 0.14, 2.2, primary, true)
			_add_sphere(simplified_root, Vector3(0, 2.9, 0), 1.25, Vector3(1.0, 0.85, 1.0), secondary, true, 8, 4)
			_add_sphere(simplified_root, Vector3(0.65, 3.25, 0.20), 1.25, Vector3(0.65, 0.65, 0.65), secondary, true, 8, 4)
			_add_cylinder(simple_root, Vector3(0, 1.1, 0), 0.14, 2.2, primary, false)
			_add_sphere(simple_root, Vector3(0, 2.9, 0), 1.25, Vector3(1.0, 0.85, 1.0), secondary, false, 6, 3)
		"tree":
			var radius := maxf(0.08, size.x)
			var height := maxf(0.5, size.y)
			_add_cylinder(simplified_root, Vector3(0, height * 0.5, 0), radius, height, primary, true)
			_add_cylinder_between(simplified_root, Vector3(0, height * 0.45, 0), Vector3(radius * 4.0, height * 0.75, 0), radius * 0.35, primary)
			_add_cylinder_between(simplified_root, Vector3(0, height * 0.60, 0), Vector3(-radius * 3.0, height * 0.90, radius * 2.0), radius * 0.30, primary)
			_add_cylinder(simple_root, Vector3(0, height * 0.5, 0), radius, height, primary, false)
		"factory":
			var width := maxf(1.0, size.x)
			var depth := maxf(1.0, size.z)
			var height := maxf(1.0, size.y)
			_add_box(simplified_root, Vector3(width, height * 0.55, depth), offset + Vector3(0, height * 0.275, 0), primary, true)
			_add_box(simplified_root, Vector3(width * 1.05, 0.20, depth * 1.05), offset + Vector3(0, height * 0.55, 0), secondary, true)
			_add_cylinder(simplified_root, offset + Vector3(width * 0.28, height * 0.80, -depth * 0.25), maxf(0.20, width * 0.045), height * 0.50, secondary, true)
			_add_box(simple_root, Vector3(width, height * 0.55, depth), offset + Vector3(0, height * 0.275, 0), primary, false)
			_add_cylinder(simple_root, offset + Vector3(width * 0.28, height * 0.80, -depth * 0.25), maxf(0.20, width * 0.045), height * 0.50, secondary, false)
		"house":
			var width := maxf(1.0, size.x)
			var depth := maxf(1.0, size.z)
			var height := maxf(1.0, size.y)
			_add_box(simplified_root, Vector3(width, height, depth), offset + Vector3(0, height * 0.5, 0), primary, true)
			_add_box(simplified_root, Vector3(width * 1.10, 0.18, depth * 1.10), offset + Vector3(0, height + 0.12, 0), secondary, true)
			_add_box(simple_root, Vector3(width, height, depth), offset + Vector3(0, height * 0.5, 0), primary, false)
		_:
			var width := maxf(1.0, size.x)
			var depth := maxf(1.0, size.z)
			var height := maxf(1.0, size.y)
			var podium := minf(1.2, height * 0.15)
			var lower_height := (height - podium) * 0.65
			var upper_height := height - podium - lower_height
			_add_box(simplified_root, Vector3(width, lower_height, depth), offset + Vector3(0, podium + lower_height * 0.5, 0), primary, true)
			_add_box(simplified_root, Vector3(width * 0.78, upper_height, depth * 0.78), offset + Vector3(0, podium + lower_height + upper_height * 0.5, 0), secondary, true)
			_add_box(simple_root, Vector3(width, height, depth), offset + Vector3(0, height * 0.5, 0), primary, false)


func _add_box(parent: Node3D, size: Vector3, at: Vector3, material: Material, casts_shadow: bool) -> void:
	if material == null:
		return
	var instance := MeshInstance3D.new()
	instance.mesh = InstanceBatch.unit_box()
	instance.material_override = material
	instance.position = at
	instance.scale = size
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.set_meta("quality_ignore_lod", true)
	parent.add_child(instance)


func _add_cylinder(parent: Node3D, at: Vector3, radius: float, height: float, material: Material, casts_shadow: bool) -> void:
	if material == null:
		return
	var instance := MeshInstance3D.new()
	instance.mesh = InstanceBatch.unit_cylinder(8)
	instance.material_override = material
	instance.transform = InstanceBatch.cylinder_transform(at, radius, height)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.set_meta("quality_ignore_lod", true)
	parent.add_child(instance)


func _add_cylinder_between(parent: Node3D, start: Vector3, end: Vector3, radius: float, material: Material) -> void:
	if material == null:
		return
	var instance := MeshInstance3D.new()
	instance.mesh = InstanceBatch.unit_cylinder(6)
	instance.material_override = material
	instance.transform = InstanceBatch.cylinder_between_transform(start, end, radius)
	instance.set_meta("quality_ignore_lod", true)
	parent.add_child(instance)


func _add_sphere(parent: Node3D, at: Vector3, radius: float, scale_values: Vector3, material: Material, casts_shadow: bool, segments: int, rings: int) -> void:
	if material == null:
		return
	var key := str(radius) + ":" + str(segments) + ":" + str(rings)
	if not _sphere_cache.has(key):
		var mesh := SphereMesh.new()
		mesh.radius = radius
		mesh.height = radius * 2.0
		mesh.radial_segments = segments
		mesh.rings = rings
		_sphere_cache[key] = mesh
	var instance := MeshInstance3D.new()
	instance.mesh = _sphere_cache[key]
	instance.material_override = material
	instance.position = at
	instance.scale = scale_values
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.set_meta("quality_ignore_lod", true)
	parent.add_child(instance)


func apply_quality_settings(quality_manager: Node) -> void:
	manager = quality_manager
	enabled = bool(manager.settings["decor_model_lod"])
	var scale := float(manager.settings["lod_scale"])
	near_distance = base_near * scale
	far_distance = base_far * scale
	if manager.game != null:
		camera = manager.game.camera
	update_visual_lod()


func update_visual_lod() -> void:
	if detailed_root == null:
		return
	if not enabled or camera == null or target == null:
		_set_lod(0)
		return
	var distance := camera.global_position.distance_to(target.global_position)
	if distance > far_distance:
		_set_lod(2)
	elif distance > near_distance:
		_set_lod(1)
	else:
		_set_lod(0)


func _set_lod(lod: int) -> void:
	if lod == current_lod:
		return
	current_lod = lod
	detailed_root.visible = lod == 0
	simplified_root.visible = lod == 1
	simple_root.visible = lod == 2


func unwrap() -> void:
	if target == null or detailed_root == null:
		return
	current_lod = -1
	for child in detailed_root.get_children():
		detailed_root.remove_child(child)
		target.add_child(child)
	detailed_root.visible = false
	simplified_root.visible = false
	simple_root.visible = false
	target.remove_child(detailed_root)
	target.remove_child(simplified_root)
	target.remove_child(simple_root)
	detailed_root.queue_free()
	simplified_root.queue_free()
	simple_root.queue_free()
	target.remove_meta("quality_lod_wrapped")
	if manager != null:
		manager.lod_controllers.erase(self)
	target.remove_child(self)
	queue_free()
