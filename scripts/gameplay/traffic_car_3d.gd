extends Node3D
## Voiture 3D de circulation qui suit également les courbes et le relief.

const VehicleFactory = preload("res://scripts/vehicles/vehicle_factory.gd")
const VehicleLodFactory = preload("res://scripts/vehicles/vehicle_lod_factory.gd")
const CATEGORIES := ["berline", "suv", "camionnette", "taxi", "ancienne"]

var speed := 10.0
var lane := 0
var road_offset := 0.0
var progress_z := 0.0
var body_color := Color(0.95, 0.25, 0.35)
var passed := false
var vehicle_category := ""
var visual_seed := 0
var quality: Node
var camera: Camera3D
var detailed_root: Node3D
var simplified_root: Node3D
var simple_root: Node3D
var current_lod := -1


func _ready() -> void:
	# Ce RNG est exclusivement visuel : il ne consomme jamais main.rng.
	var visual_rng := RandomNumberGenerator.new()
	if visual_seed == 0:
		visual_rng.randomize()
	else:
		visual_rng.seed = visual_seed
	if vehicle_category.is_empty():
		vehicle_category = CATEGORIES[visual_rng.randi_range(0, CATEGORIES.size() - 1)]
	body_color = VehicleFactory.traffic_color(vehicle_category, visual_rng)
	VehicleFactory.build_traffic(self, vehicle_category, body_color)
	_wrap_detailed_model()
	simplified_root = Node3D.new()
	simplified_root.name = "SimplifiedModel"
	add_child(simplified_root)
	VehicleLodFactory.build(simplified_root, vehicle_category, body_color, 1)
	simple_root = Node3D.new()
	simple_root.name = "SimpleModel"
	add_child(simple_root)
	VehicleLodFactory.build(simple_root, vehicle_category, body_color, 2)
	if quality == null and get_parent() != null:
		quality = get_parent().get("quality")
	if camera == null:
		camera = get_viewport().get_camera_3d()
	update_visual_lod()
	if quality != null:
		quality.apply_to_node(self)


func _wrap_detailed_model() -> void:
	detailed_root = Node3D.new()
	detailed_root.name = "DetailedModel"
	add_child(detailed_root)
	for child in get_children():
		if child == detailed_root:
			continue
		remove_child(child)
		detailed_root.add_child(child)


func apply_quality_settings(manager: Node) -> void:
	quality = manager
	if manager.game != null:
		camera = manager.game.camera
	update_visual_lod()


func update_visual_lod() -> void:
	if detailed_root == null:
		return
	var lod := 0
	if quality != null and camera != null:
		var distance := camera.global_position.distance_to(global_position)
		var near := float(quality.settings["vehicle_lod_near"])
		var far := float(quality.settings["vehicle_lod_far"])
		if distance > far:
			lod = 2
		elif distance > near:
			lod = 1
	_set_lod(lod)


func _set_lod(lod: int) -> void:
	if lod == current_lod:
		return
	current_lod = lod
	detailed_root.visible = lod == 0
	simplified_root.visible = lod == 1
	simple_root.visible = lod == 2


func _process(_delta: float) -> void:
	update_visual_lod()


func advance(delta: float) -> void:
	progress_z -= speed * delta
