extends Node3D
## Passant procédural avec cycle de marche sur les trottoirs secondaires.

const CarFactory = preload("res://scripts/shared/car_factory.gd")

var coat_color := Color(0.20, 0.24, 0.26)
var travel_range := 4.0
var speed := 0.45
var phase := 0.0
var origin := Vector3.ZERO
var time := 0.0
var left_leg: Node3D
var right_leg: Node3D
var left_arm: Node3D
var right_arm: Node3D


func _ready() -> void:
	set_meta("ambient_walker", true)
	origin = position
	_build()


func _build() -> void:
	var coat := CarFactory.make_material(coat_color, 0.0, 0.90)
	var dark := CarFactory.make_material(Color(0.035, 0.040, 0.045), 0.0, 0.95)
	var skin := CarFactory.make_material(Color(0.45, 0.32, 0.24), 0.0, 0.85)
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.20
	body_mesh.height = 0.75
	body_mesh.radial_segments = 8
	CarFactory.add_mesh(self, body_mesh, coat, Vector3(0, 0.95, 0))
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.16
	head_mesh.height = 0.32
	head_mesh.radial_segments = 8
	head_mesh.rings = 4
	CarFactory.add_mesh(self, head_mesh, skin, Vector3(0, 1.48, 0))
	left_leg = _make_limb(Vector3(-0.11, 0.65, 0), Vector3(0.11, 0.55, 0.13), dark)
	right_leg = _make_limb(Vector3(0.11, 0.65, 0), Vector3(0.11, 0.55, 0.13), dark)
	left_arm = _make_limb(Vector3(-0.28, 1.25, 0), Vector3(0.09, 0.45, 0.10), coat)
	right_arm = _make_limb(Vector3(0.28, 1.25, 0), Vector3(0.09, 0.45, 0.10), coat)


func _make_limb(at: Vector3, size: Vector3, material: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	add_child(pivot)
	CarFactory.add_box(pivot, size, Vector3(0, -size.y * 0.5, 0), material)
	return pivot


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	time += delta
	var wave := time * speed + phase
	position.z = origin.z + sin(wave) * travel_range
	position.y = origin.y + absf(sin(time * 6.0 + phase)) * 0.025
	rotation.y = 0.0 if cos(wave) < 0.0 else PI
	var cycle := time * 6.0 + phase
	left_leg.rotation.x = sin(cycle) * 0.45
	right_leg.rotation.x = -sin(cycle) * 0.45
	left_arm.rotation.x = -sin(cycle) * 0.30
	right_arm.rotation.x = sin(cycle) * 0.30
