extends SceneTree
## Vérifie le dégagement réel de la caméra sous les structures qui enjambent la route.

const START_Z := 5.0
const WorldStyle = preload("res://scripts/core/world_style.gd")

var game
var candidates: Array = []
var min_distance := INF
var worst := ""
var violations := 0


func _initialize() -> void:
	call_deferred("_run")


func collect_overhead(node: Node) -> void:
	if node is MeshInstance3D and node.mesh != null:
		var box: AABB = node.global_transform * node.mesh.get_aabb()
		var size := box.size
		if size.x > 10.0 and size.y < 3.0 and size.z < 4.0:
			if box.get_center().distance_to(game.camera.global_position) < 260.0:
				candidates.append(node)
	for child in node.get_children():
		collect_overhead(child)


func run_segment(start_travel: float, frames: int) -> Dictionary:
	game._clear_traffic()
	game._clear_heart_pickups()
	game._clear_effects()
	game.player.progress_z = START_Z - start_travel
	game.player.road_offset = 1.65
	game.player.speed = 16.0
	game.distance = start_travel
	game.current_biome = WorldStyle.biome_at_travel(start_travel)
	game._apply_biome_atmosphere(game.current_biome)
	game._place_player_on_road()
	game.last_road_center_index = 2147483647
	game._update_road_segments()
	game.biome_decor.last_center_index = 2147483647
	game.biome_decor.update_decor()
	game._update_camera(1.0)
	candidates.clear()
	min_distance = INF
	worst = ""
	violations = 0
	for frame in range(frames):
		game.invincibility = 9999.0
		game.player.speed = 16.0
		game._update_playing(1.0 / 60.0)
		if frame % 10 == 0:
			candidates.clear()
			collect_overhead(game.biome_decor)
		for mesh in candidates:
			if not is_instance_valid(mesh) or not mesh.is_inside_tree():
				continue
			var box: AABB = mesh.global_transform * mesh.mesh.get_aabb()
			var point: Vector3 = game.camera.global_position
			var closest := Vector3(
				clampf(point.x, box.position.x, box.end.x),
				clampf(point.y, box.position.y, box.end.y),
				clampf(point.z, box.position.z, box.end.z)
			)
			var distance := point.distance_to(closest)
			if distance < min_distance:
				min_distance = distance
				worst = "%s | taille=%s | camera=%s | boite=%s" % [mesh.get_path(), box.size, point, box]
			if box.grow(0.20).has_point(point):
				violations += 1
		if frame % 120 == 0:
			await process_frame
	return {"min": min_distance, "contacts": violations, "worst": worst}


func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.start_game()
	game.set_physics_process(false)
	var lake: Dictionary = await run_segment(0.0, 2200)
	var industry: Dictionary = await run_segment(1000.0, 2200)
	var lake_min := float(lake["min"])
	var industry_min := float(industry["min"])
	print("CAMERA CLEARANCE : lac=", lake_min, ", industrie=", industry_min)
	var valid := lake_min >= 3.0 and industry_min >= 4.0
	valid = valid and int(lake["contacts"]) == 0 and int(industry["contacts"]) == 0
	if valid:
		print("CAMERA CLEARANCE OK : aucun portique ne masque la caméra.")
		quit(0)
	else:
		printerr("CAMERA CLEARANCE ÉCHEC : ", lake["worst"], " | ", industry["worst"])
		quit(1)
