extends Node3D
## Cœur ramassable procédural : restaurer une vie sans asset externe.

const CarFactory = preload("res://scripts/shared/car_factory.gd")

var progress_z := 0.0
var road_offset := 0.0
var visual: Node3D
var heart_mesh: MeshInstance3D
var time := 0.0


func _ready() -> void:
	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)

	var heart_material := CarFactory.make_material(Color(0.32, 0.12, 0.14), 0.45, 0.30, 0.30, "signal")
	heart_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	heart_mesh = CarFactory.add_mesh(visual, _build_heart_mesh(), heart_material, Vector3.ZERO)
	heart_mesh.name = "Coeur3D"

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.82
	ring_mesh.outer_radius = 0.88
	ring_mesh.rings = 32
	ring_mesh.ring_segments = 8
	var ring_material := CarFactory.make_material(Color(0.28, 0.30, 0.32), 0.75, 0.35, 0.0, "metal")
	var ring := CarFactory.add_mesh(visual, ring_mesh, ring_material, Vector3(0, 0, -0.08), Vector3(PI * 0.5, 0, 0))
	ring.name = "AnneauMetal"

	var light := OmniLight3D.new()
	light.light_color = Color(0.42, 0.32, 0.34)
	light.light_energy = 0.18
	light.omni_range = 2.5
	light.position = Vector3(0, 0, 0.4)
	visual.add_child(light)


func advance(delta: float) -> void:
	time += delta
	if visual != null:
		visual.rotation.y = fposmod(visual.rotation.y + delta * 0.45, TAU)
		visual.position.y = sin(time * 2.6) * 0.05


func _build_heart_mesh() -> ArrayMesh:
	var points := PackedVector2Array()
	var heart_scale := 0.045
	for index in range(40):
		var angle := TAU * float(index) / 40.0
		var sine := sin(angle)
		var x := 16.0 * sine * sine * sine
		var y := 13.0 * cos(angle) - 5.0 * cos(2.0 * angle) - 2.0 * cos(3.0 * angle) - cos(4.0 * angle)
		points.append(Vector2(x, y) * heart_scale)

	var indices := Geometry2D.triangulate_polygon(points)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var depth := 0.16
	for index in range(0, indices.size(), 3):
		var a := points[indices[index]]
		var b := points[indices[index + 1]]
		var c := points[indices[index + 2]]
		_add_triangle(surface, Vector3(a.x, a.y, depth), Vector3(b.x, b.y, depth), Vector3(c.x, c.y, depth))
		_add_triangle(surface, Vector3(c.x, c.y, -depth), Vector3(b.x, b.y, -depth), Vector3(a.x, a.y, -depth))
	for index in range(points.size()):
		var next_index := (index + 1) % points.size()
		var a := points[index]
		var b := points[next_index]
		var a_front := Vector3(a.x, a.y, depth)
		var b_front := Vector3(b.x, b.y, depth)
		var a_back := Vector3(a.x, a.y, -depth)
		var b_back := Vector3(b.x, b.y, -depth)
		_add_triangle(surface, a_back, b_back, b_front)
		_add_triangle(surface, a_back, b_front, a_front)
	return surface.commit()


func _add_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (b - a).cross(c - a).normalized()
	for vertex in [a, b, c]:
		surface.set_normal(normal)
		surface.add_vertex(vertex)
