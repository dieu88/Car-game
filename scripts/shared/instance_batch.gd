extends RefCounted
## Batches GPU réutilisables pour les éléments procéduraux répétés.

static var _shared_unit_box: BoxMesh
static var _shared_unit_cylinders: Dictionary = {}


static func unit_box() -> BoxMesh:
	if _shared_unit_box == null:
		_shared_unit_box = BoxMesh.new()
		_shared_unit_box.size = Vector3.ONE
	return _shared_unit_box


static func unit_cylinder(segments: int = 12) -> CylinderMesh:
	if not _shared_unit_cylinders.has(segments):
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = 0.5
		mesh.top_radius = 0.5
		mesh.height = 1.0
		mesh.radial_segments = segments
		mesh.rings = 1
		_shared_unit_cylinders[segments] = mesh
	return _shared_unit_cylinders[segments]



static func box_transform(at: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> Transform3D:
	return Transform3D(basis * Basis.from_scale(size), at)


static func cylinder_transform(at: Vector3, radius: float, height: float, basis: Basis = Basis.IDENTITY) -> Transform3D:
	return Transform3D(basis * Basis.from_scale(Vector3(radius * 2.0, height, radius * 2.0)), at)


static func cylinder_between_transform(start: Vector3, end: Vector3, radius: float) -> Transform3D:
	var direction := end - start
	var length := direction.length()
	if length < 0.001:
		return Transform3D.IDENTITY
	var basis := Basis(Quaternion(Vector3.UP, direction.normalized()))
	return Transform3D(basis * Basis.from_scale(Vector3(radius * 2.0, length, radius * 2.0)), (start + end) * 0.5)


static func build(parent: Node3D, mesh: Mesh, material: Material, transforms: Array, colors: Array, meta: String, lod_end: float = 0.0, casts_shadows: bool = true) -> MultiMeshInstance3D:
	if transforms.is_empty():
		return null
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = not colors.is_empty()
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for index in range(transforms.size()):
		multi.set_instance_transform(index, transforms[index])
		if not colors.is_empty() and index < colors.size():
			multi.set_instance_color(index, colors[index])
	if not colors.is_empty():
		var standard := material as StandardMaterial3D
		if standard != null:
			standard.vertex_color_use_as_albedo = true
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = multi
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if casts_shadows and lod_end > 0.0 and lod_end <= 90.0:
		instance.set_meta("quality_small_caster", true)
	instance.set_meta("gpu_batch", true)
	instance.set_meta(meta, true)
	instance.set_meta("instance_count", transforms.size())
	if lod_end > 0.0:
		instance.set_meta("lod_end", lod_end)
		instance.visibility_range_end = lod_end
	parent.add_child(instance)
	return instance
