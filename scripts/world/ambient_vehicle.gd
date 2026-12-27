extends Node3D
## Petit véhicule décoratif animé sur une route secondaire.

const CarFactory = preload("res://scripts/shared/car_factory.gd")

var body_color := Color(0.32, 0.38, 0.40)
var travel_range := 5.0
var speed := 0.55
var phase := 0.0
var movement_axis := 0
var origin := Vector3.ZERO
var time := 0.0
var wheels: Array[Node3D] = []


func _ready() -> void:
	set_meta("ambient_vehicle", true)
	origin = position
	_build()


func _build() -> void:
	var body := CarFactory.make_material(body_color, 0.55, 0.30, 0.0, "paint")
	var glass := CarFactory.make_material(Color(0.055, 0.070, 0.085), 0.35, 0.18, 0.0, "glass")
	var dark := CarFactory.make_material(Color(0.025, 0.028, 0.032), 0.10, 0.72, 0.0, "rubber")
	var headlight := CarFactory.make_material(Color(0.72, 0.78, 0.82), 0.10, 0.30, 0.45, "light")
	var taillight := CarFactory.make_material(Color(0.32, 0.08, 0.07), 0.10, 0.35, 0.35, "light")
	CarFactory.add_box(self, Vector3(1.45, 0.42, 2.80), Vector3(0, 0.48, 0), body)
	CarFactory.add_box(self, Vector3(1.15, 0.38, 1.35), Vector3(0, 0.85, 0.15), glass)
	CarFactory.add_box(self, Vector3(1.50, 0.12, 0.18), Vector3(0, 0.32, -1.40), dark)
	CarFactory.add_box(self, Vector3(1.50, 0.12, 0.18), Vector3(0, 0.32, 1.40), dark)
	for x in [-0.75, 0.75]:
		for z in [-0.85, 0.85]:
			var wheel := CarFactory.add_mesh(self, CarFactory.make_cylinder(0.28, 0.20, 10), dark, Vector3(x, 0.32, z), Vector3(0, 0, PI * 0.5))
			wheels.append(wheel)
	for x in [-0.45, 0.45]:
		CarFactory.add_box(self, Vector3(0.28, 0.12, 0.05), Vector3(x, 0.55, -1.43), headlight)
		CarFactory.add_box(self, Vector3(0.28, 0.12, 0.05), Vector3(x, 0.55, 1.43), taillight)


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	time += delta
	var wave := time * speed + phase
	var offset := sin(wave) * travel_range
	var direction := cos(wave)
	if movement_axis == 0:
		position.z = origin.z + offset
		rotation.y = 0.0 if direction < 0.0 else PI
	else:
		position.x = origin.x + offset
		rotation.y = -PI * 0.5 if direction > 0.0 else PI * 0.5
	for wheel in wheels:
		wheel.rotate_object_local(Vector3.UP, delta * speed * 5.0)
