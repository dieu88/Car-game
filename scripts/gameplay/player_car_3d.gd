extends Node3D
## Voiture 3D du joueur : conduite arcade, nitro et positionnement sur le tracé.

const VehicleFactory = preload("res://scripts/vehicles/vehicle_factory.gd")

const MAX_SPEED := 36.0
const BOOST_MAX_SPEED := 52.0
const MIN_SPEED := 6.0
const CRUISE_SPEED := 16.0
const ACCELERATION := 12.0
const BOOST_ACCELERATION := 23.0
const BRAKE_FORCE := 25.0
const COAST_FORCE := 3.0
const MAX_NITRO := 100.0
const NITRO_DRAIN := 30.0
const NITRO_REGEN := 5.0

var speed := CRUISE_SPEED
var lateral_speed := 0.0
var nitro := MAX_NITRO
var boosting := false
var hit_wall := false
var road_offset := 1.65
var progress_z := 5.0
var road_left := -5.6
var road_right := 5.6
var visual_yaw := 0.0
var visual_roll := 0.0
var visual_time := 0.0
var flames: Array = []


func _ready() -> void:
	flames = VehicleFactory.build_player_sport(self, VehicleFactory.PLAYER_PAINT)


func reset(start_position: Vector3) -> void:
	road_offset = start_position.x
	progress_z = start_position.z
	position = start_position
	speed = CRUISE_SPEED
	lateral_speed = 0.0
	nitro = MAX_NITRO
	boosting = false
	hit_wall = false
	visual_yaw = 0.0
	visual_roll = 0.0
	rotation = Vector3.ZERO
	visual_time = 0.0
	visible = true
	_update_flames()


func drive(delta: float, throttle: bool, brake: bool, steering: float, boost_requested: bool) -> void:
	hit_wall = false
	visual_time += delta
	boosting = boost_requested and not brake and nitro > 0.5

	if boosting:
		nitro = maxf(0.0, nitro - NITRO_DRAIN * delta)
		speed = move_toward(speed, BOOST_MAX_SPEED, BOOST_ACCELERATION * delta)
	else:
		nitro = minf(MAX_NITRO, nitro + NITRO_REGEN * delta)
		if brake:
			speed = move_toward(speed, MIN_SPEED, BRAKE_FORCE * delta)
		elif throttle:
			speed = move_toward(speed, MAX_SPEED, ACCELERATION * delta)
		else:
			speed = move_toward(speed, CRUISE_SPEED, COAST_FORCE * delta)

	# La progression et le décalage latéral sont relatifs à la route courbe.
	progress_z -= speed * delta
	var steering_force := lerpf(8.5, 5.5, clampf(speed / BOOST_MAX_SPEED, 0.0, 1.0))
	var target_lateral := steering * steering_force
	var steering_response := 18.0 if absf(steering) > 0.01 else 13.0
	lateral_speed = move_toward(lateral_speed, target_lateral, steering_response * delta)
	road_offset += lateral_speed * delta

	if road_offset < road_left:
		road_offset = road_left
		lateral_speed = 0.0
		hit_wall = true
	elif road_offset > road_right:
		road_offset = road_right
		lateral_speed = 0.0
		hit_wall = true

	var target_yaw := -steering * 0.12 - lateral_speed * 0.025
	visual_yaw = lerp_angle(visual_yaw, target_yaw, clampf(delta * 8.0, 0.0, 1.0))
	visual_roll = lerp_angle(visual_roll, -steering * 0.045, clampf(delta * 7.0, 0.0, 1.0))
	_update_flames()


func _update_flames() -> void:
	for flame in flames:
		flame.visible = boosting
		if boosting and flame is MeshInstance3D:
			flame.scale = Vector3(1.0, 0.85 + sin(visual_time * 35.0) * 0.25, 1.0)


func add_nitro(amount: float) -> void:
	nitro = clampf(nitro + amount, 0.0, MAX_NITRO)


func speed_kph() -> int:
	return int(round(speed * 7.2))
