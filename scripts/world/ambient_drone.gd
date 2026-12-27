extends Node3D
## Drone industriel avec rotors animés et vol stationnaire.

const CarFactory = preload("res://scripts/shared/car_factory.gd")

var phase := 0.0
var origin := Vector3.ZERO
var time := 0.0
var rotors: Array[Node3D] = []


func _ready() -> void:
	set_meta("ambient_drone", true)
	origin = position
	_build()


func _build() -> void:
	var dark := CarFactory.make_material(Color(0.045, 0.050, 0.055), 0.70, 0.38)
	var rotor_material := CarFactory.make_material(Color(0.12, 0.14, 0.15), 0.65, 0.35)
	var light_material := CarFactory.make_material(Color(0.35, 0.45, 0.50), 0.20, 0.30, 0.30, "signal")
	CarFactory.add_box(self, Vector3(0.55, 0.18, 0.70), Vector3.ZERO, dark)
	CarFactory.add_box(self, Vector3(1.15, 0.06, 0.08), Vector3.ZERO, dark)
	CarFactory.add_box(self, Vector3(1.15, 0.06, 0.08), Vector3.ZERO, dark, Vector3(0, PI * 0.5, 0))
	for x in [-0.45, 0.45]:
		for z in [-0.45, 0.45]:
			var rotor := Node3D.new()
			rotor.position = Vector3(x, 0.08, z)
			add_child(rotor)
			CarFactory.add_box(rotor, Vector3(0.42, 0.025, 0.06), Vector3.ZERO, rotor_material)
			rotors.append(rotor)
	var light_mesh := SphereMesh.new()
	light_mesh.radius = 0.07
	light_mesh.height = 0.14
	light_mesh.radial_segments = 6
	light_mesh.rings = 3
	CarFactory.add_mesh(self, light_mesh, light_material, Vector3(0, -0.02, -0.38))
	_no_shadow(self)


func _no_shadow(node: Node) -> void:
	if node is GeometryInstance3D:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_no_shadow(child)


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	time += delta
	position = origin + Vector3(
		sin(time * 0.7 + phase) * 2.0,
		sin(time * 2.0 + phase) * 0.30,
		cos(time * 0.5 + phase) * 1.0
	)
	rotation.y = fposmod(rotation.y + delta * 0.35, TAU)
	for rotor in rotors:
		rotor.rotation.y = fposmod(rotor.rotation.y + delta * 24.0, TAU)
