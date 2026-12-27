extends SceneTree
## Tests 3D : godot --headless --path . --script res://tests/integration/smoke_test.gd

const MainScript = preload("res://scripts/core/main.gd")
const WorldStyle = preload("res://scripts/core/world_style.gd")
const BiomeDecorScript = preload("res://scripts/world/biome_decor.gd")
const WildDecor = preload("res://scripts/world/wild_decor.gd")
const TrafficCarScript = preload("res://scripts/gameplay/traffic_car_3d.gd")

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, message: String) -> void:
	if condition:
		print("PASS : ", message)
	else:
		failures.append(message)
		printerr("FAIL : ", message)


func contains_unapproved_label(node: Node) -> bool:
	if node is Label3D and not node.has_meta("japanese_billboard"):
		return true
	for child in node.get_children():
		if contains_unapproved_label(child):
			return true
	return false


func has_lod(node: Node) -> bool:
	if node is GeometryInstance3D and node.visibility_range_end > 0.0:
		return true
	for child in node.get_children():
		if has_lod(child):
			return true
	return false


func has_multimesh(node: Node) -> bool:
	if node is MultiMeshInstance3D:
		return true
	for child in node.get_children():
		if has_multimesh(child):
			return true
	return false


func has_framed_windows(node: Node) -> bool:
	if node is MultiMeshInstance3D and node.has_meta("framed_windows"):
		return node.multimesh != null and node.multimesh.instance_count > 0 and node.multimesh.instance_count % 2 == 0
	for child in node.get_children():
		if has_framed_windows(child):
			return true
	return false


func has_meta_recursive(node: Node, meta: String) -> bool:
	if node.has_meta(meta):
		return true
	for child in node.get_children():
		if has_meta_recursive(child, meta):
			return true
	return false


func find_meta_node(node: Node, meta: String) -> Node:
	if node.has_meta(meta):
		return node
	for child in node.get_children():
		var found := find_meta_node(child, meta)
		if found != null:
			return found
	return null


func has_japanese_characters(text: String) -> bool:
	for index in range(text.length()):
		var code := text.unicode_at(index)
		if (code >= 0x3040 and code <= 0x30ff) or (code >= 0x4e00 and code <= 0x9fff):
			return true
	return false


func has_valid_japanese_billboard(node: Node) -> bool:
	if node is Label3D and node.has_meta("japanese_billboard"):
		return node.font is SystemFont and has_japanese_characters(node.text)
	for child in node.get_children():
		if has_valid_japanese_billboard(child):
			return true
	return false


func has_excessive_emission(node: Node) -> bool:
	if node is GeometryInstance3D:
		var material := node.material_override as StandardMaterial3D
		if material != null and material.emission_enabled:
			var limit := 2.0 if material.has_meta("cyber_neon") else 0.55
			if material.emission_energy_multiplier > limit:
				return true
	for child in node.get_children():
		if has_excessive_emission(child):
			return true
	return false


func has_hdr_neon(node: Node) -> bool:
	if node is Label3D and node.has_meta("hdr_neon"):
		return true
	if node is GeometryInstance3D:
		var material := node.material_override as StandardMaterial3D
		if material != null and material.has_meta("cyber_neon"):
			return true
	for child in node.get_children():
		if has_hdr_neon(child):
			return true
	return false


func has_soft_billboard_light(node: Node) -> bool:
	if node is OmniLight3D and node.has_meta("neon_billboard_light"):
		return node.light_energy <= 0.35 and not node.shadow_enabled
	for child in node.get_children():
		if has_soft_billboard_light(child):
			return true
	return false


func has_shadow_spotlight(node: Node) -> bool:
	if node is SpotLight3D and node.shadow_enabled:
		return true
	for child in node.get_children():
		if has_shadow_spotlight(child):
			return true
	return false


func has_additive_material(node: Node) -> bool:
	if node is GeometryInstance3D:
		var material := node.material_override as StandardMaterial3D
		if material != null and material.blend_mode == BaseMaterial3D.BLEND_MODE_ADD:
			return true
	for child in node.get_children():
		if has_additive_material(child):
			return true
	return false


func has_light_3d(node: Node) -> bool:
	if node is Light3D:
		return true
	for child in node.get_children():
		if has_light_3d(child):
			return true
	return false


func check_biome(game, travel: float, biome: int, message: String) -> void:
	game.player.progress_z = MainScript.START_Z - travel
	game._place_player_on_road()
	game.last_road_center_index = 2147483647
	game._update_road_segments()
	game.biome_decor.last_center_index = 2147483647
	game.biome_decor.update_decor()
	game.current_biome = biome
	game._apply_biome_atmosphere(biome)
	check(game.biome_decor.active_biome_count(biome) > 0, message)
	check(not contains_unapproved_label(game.biome_decor), "aucun texte hors panneaux japonais : " + message)
	check(has_lod(game.biome_decor), "LOD par distance actif : " + message)


func check_traffic_model(game, category: String, batch_prefix: String, extra_batch: String = "") -> void:
	var car = TrafficCarScript.new()
	car.vehicle_category = category
	car.visual_seed = 12345
	game.add_child(car)
	check(car.get_meta("vehicle_category", "") == category, "catégorie visuelle dédiée : " + category)
	var batches_ok := has_meta_recursive(car, batch_prefix + "_tires") and has_meta_recursive(car, batch_prefix + "_greeble_boxes")
	if not extra_batch.is_empty():
		batches_ok = batches_ok and has_meta_recursive(car, extra_batch)
	check(batches_ok, "géométries et détails instanciés : " + category)
	game.remove_child(car)
	car.free()


func _run() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	check(packed != null, "la scène 3D principale se charge")
	if packed == null:
		quit(1)
		return

	var game = packed.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await process_frame

	check(game is Node3D, "la racine du jeu est bien un Node3D")
	check(game.state == MainScript.GameState.MENU, "le jeu 3D démarre sur le menu")
	check(game.camera != null and game.camera.current, "la caméra 3D est active")
	check(is_equal_approx(game.camera.fov, 62.0), "le champ de vision est resserré à 62 degrés")
	var camera_attributes := game.camera.attributes as CameraAttributesPractical
	check(camera_attributes != null and camera_attributes.dof_blur_far_enabled and is_equal_approx(camera_attributes.dof_blur_amount, 0.025), "la profondeur de champ lointaine reste légère")
	check(game.key_light.shadow_enabled and game.key_light.shadow_blur >= 2.0 and game.environment.adjustment_saturation >= 0.65 and game.environment.adjustment_saturation <= 0.85, "la lumière directionnelle est douce et la palette cyberpunk contrôlée")
	check(game.environment.glow_enabled and game.environment.glow_hdr_threshold >= 0.9 and game.environment.glow_intensity <= 0.5 and game.environment.glow_bloom <= 0.08, "le bloom HDR est subtil et borné")
	check(game.environment.background_mode == Environment.BG_SKY and game.environment.ambient_light_source == Environment.AMBIENT_SOURCE_SKY and game.environment.reflected_light_source == Environment.REFLECTION_SOURCE_SKY and game.environment.sky.sky_material is ShaderMaterial, "le ciel procédural alimente le fond, l'ambiance et les reflets IBL")
	check(game.nebula != null and game.nebula.volume is FogVolume and game.nebula.material is FogMaterial and game.environment.volumetric_fog_enabled and is_zero_approx(game.environment.fog_sky_affect), "la nébuleuse volumétrique localisée est active sans noyer le ciel")
	check(game.color_grade is CanvasLayer and game.color_grade.layer < 10 and game.color_grade.rect is ColorRect and game.color_grade.material.shader != null and game.hud.get_parent().layer == 10, "l'étalonnage cyberpunk est sous le HUD et préserve sa netteté")
	check(game.key_light.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS and int(ProjectSettings.get_setting("rendering/lights_and_shadows/positional_shadow/atlas_size")) == 2048, "les ombres directionnelles et l'atlas positionnel équilibré sont configurés")
	check(game.smog_clouds.size() == 18 and game.smog_particles != null and game.smog_particles.amount <= 24 and game.sky_backdrop != null, "le ciel nocturne limite les nuages et les cendres")
	check(not game.stars.visible, "le ciel sombre n'affiche plus les étoiles")
	check(game.lane_dashes.size() > 100, "les marquages de la route sont construits")
	check(game.road_segments.size() == MainScript.SEGMENT_COUNT, "les segments de route sont construits")
	check(is_equal_approx(MainScript.ROAD_WIDTH, 13.2), "la route est élargie à 13,2 unités")
	check(BiomeDecorScript.LAKE_GATE_HEIGHT >= 9.5 and WildDecor.PIPE_BRIDGE_HEIGHT >= 11.0, "les portiques sont surélevés pour préserver la vue")
	var road_surface: MeshInstance3D = game.road_segments[0].get_meta("road_surface")
	var road_material: StandardMaterial3D = road_surface.material_override
	check(road_material != null and road_material.albedo_texture != null, "l'asphalte utilise une texture procédurale usée")
	check(road_material.normal_enabled and road_material.normal_texture != null and road_material.roughness_texture != null, "l'asphalte possède un relief et une rugosité procéduraux")

	var start_center: Vector3 = game.road_center(MainScript.START_Z)
	var ahead_center: Vector3 = game.road_center(MainScript.START_Z - 80.0)
	check(absf(ahead_center.x - start_center.x) > 1.0, "le tracé comporte de vraies courbes")
	check(absf(ahead_center.y - start_center.y) > 0.5, "le tracé comporte du relief")

	check(game.biome_decor != null, "le gestionnaire de décors est actif")
	check(BiomeDecorScript.SLOT_COUNT >= 30 and BiomeDecorScript.SLOT_SPACING <= 16.0, "la densité des décors est augmentée")
	check(WorldStyle.biome_at_travel(40.0) == WorldStyle.Biome.CITY, "la zone ville est définie")
	check(WorldStyle.biome_at_travel(480.0) == WorldStyle.Biome.LAKE, "la zone lac est définie")
	check(WorldStyle.biome_at_travel(800.0) == WorldStyle.Biome.VILLAGE, "la zone village est définie")
	check(WorldStyle.biome_at_travel(1160.0) == WorldStyle.Biome.INDUSTRY, "la zone industrielle est définie")
	check(WorldStyle.is_bridge_travel(480.0), "le pont est placé dans la zone lac")
	check_biome(game, 40.0, WorldStyle.Biome.CITY, "les gratte-ciel urbains sont générés")
	var sidewalk_batch = find_meta_node(game.biome_decor, "sidewalk_batch")
	check(sidewalk_batch is MultiMeshInstance3D and sidewalk_batch.multimesh.instance_count > 0, "les trottoirs et lampadaires utilisent l'instancing GPU")
	check(has_meta_recursive(game.biome_decor, "tower_concrete_batch") and has_meta_recursive(game.biome_decor, "building_greeble_boxes") and has_meta_recursive(game.biome_decor, "road_greeble_boxes"), "les tours et les greebles sont regroupés en batches GPU")
	check(has_framed_windows(game.biome_decor), "les fenêtres ont un cadre et un vitrage dans la même MultiMesh")
	check_biome(game, 480.0, WorldStyle.Biome.LAKE, "le lac et le pont sont générés")
	var lake_terrain_hidden := false
	for segment in game.road_segments:
		if not segment.get_meta("terrain").visible:
			lake_terrain_hidden = true
	check(lake_terrain_hidden, "le terrain laisse place à l'eau dans le lac")
	check(game.biome_decor._water_level(480.0) < game.road_center(MainScript.START_Z - 480.0).y, "le lac reste sous le pont")
	check_biome(game, 800.0, WorldStyle.Biome.VILLAGE, "les maisons et arbres du village sont générés")
	check(has_meta_recursive(game.biome_decor, "background_house"), "des maisons arrière donnent de la profondeur au village")
	check(has_meta_recursive(game.biome_decor, "rural_road"), "des routes décoratives traversent les arrière-plans ruraux")
	check(has_valid_japanese_billboard(game.biome_decor), "le village affiche un panneau avec de vrais caractères japonais")
	check(has_meta_recursive(game.biome_decor, "ambient_walker"), "des passants animent les trottoirs ruraux")
	check_biome(game, 1160.0, WorldStyle.Biome.INDUSTRY, "les usines et réservoirs sont générés")
	check(has_meta_recursive(game.biome_decor, "industrial_backdrop"), "des usines secondaires approfondissent la zone industrielle")
	check(has_meta_recursive(game.biome_decor, "industrial_road"), "des routes de service industrielle sont générées")
	check(has_valid_japanese_billboard(game.biome_decor), "la zone industrielle affiche un panneau japonais")
	check(has_meta_recursive(game.biome_decor, "ambient_drone"), "des drones animent la zone industrielle")
	check(has_meta_recursive(game.biome_decor, "industrial_vehicle"), "des véhicules circulent sur les routes de service")
	var billboard = find_meta_node(game.biome_decor, "cyber_billboard")
	check(billboard != null and billboard.label != null and has_hdr_neon(billboard), "les panneaux japonais utilisent des néons HDR ciblés")
	check(billboard != null and has_soft_billboard_light(billboard), "les enseignes japonaises ont une lumière locale sobre sans ombre")
	check(not has_excessive_emission(game.biome_decor), "les émissions HDR restent limitées aux néons ciblés")
	check(not has_additive_material(game.biome_decor), "aucun halo additif ne subsiste dans les décors")
	check(WorldStyle.biome_at_travel(1520.0) == WorldStyle.Biome.DESERT, "la zone désertique est définie")
	check(WorldStyle.biome_at_travel(1880.0) == WorldStyle.Biome.DEAD_FOREST, "la zone de forêt morte est définie")
	check_biome(game, 1520.0, WorldStyle.Biome.DESERT, "les dunes, cactus et panneaux solaires sont générés")
	check(game.environment.fog_density > 0.005 and not game.stars.visible and game.sky_orb.visible, "le désert a une brume froide et un astre voilé")
	check_biome(game, 1880.0, WorldStyle.Biome.DEAD_FOREST, "les arbres morts et champignons sont générés")
	check(game.environment.fog_density >= 0.009 and not game.stars.visible and not game.sky_orb.visible, "la forêt morte a une brume froide sans étoiles")

	game.start_game()
	check(game.state == MainScript.GameState.PLAYING, "Commencer lance la course 3D")
	check(game.lives == 3 and game.score == 0, "la course réinitialise les vies et le score")
	check(is_equal_approx(game.player.road_offset, MainScript.LANE_CENTERS[2]), "la voiture démarre au centre d'une voie")
	check(not game.hud.has_method("_draw_heart") and not game.hud.has_method("_panel") and game.hud.score_label.get_theme_font_size("font_size") <= 14, "le HUD ne contient ni cœurs vectoriels ni gros panneaux")
	game.hud.update_game(0, 0, 1, 0, 100.0, false)
	check(game.hud.current_lives == 1, "le HUD suit le nombre de vies restantes")
	game.hud.update_game(0, 0, 3, 0, 38.0, true)
	check(game.hud.current_boosting and is_equal_approx(game.hud.current_nitro, 38.0), "le trait de nitro suit uniquement son utilisation")
	game.hud.update_game(0, 0, 3, 0, 100.0, false)
	check(has_multimesh(game.player), "les rayons de roues sont regroupés en MultiMesh")
	check(has_meta_recursive(game.player, "car_greeble_boxes") and has_meta_recursive(game.player, "car_greeble_cylinders"), "les greebles de la voiture sont instanciés sans changer sa conduite")
	check(has_shadow_spotlight(game.player), "les phares du joueur projettent des ombres dynamiques")
	check(game.player.get_meta("player_sport", false) and game.player.get_meta("vehicle_kind", "") == "player_sport", "la voiture de sport du joueur possède son identité visuelle")
	check(has_meta_recursive(game.player, "sport_tires") and has_meta_recursive(game.player, "sport_wheel_spokes") and has_meta_recursive(game.player, "sport_neon_strips"), "les roues et liserés de la voiture de sport sont instanciés")
	check_traffic_model(game, "berline", "sedan")
	check_traffic_model(game, "suv", "suv")
	check_traffic_model(game, "camionnette", "van")
	check_traffic_model(game, "taxi", "taxi", "taxi_roof_sign")
	check_traffic_model(game, "ancienne", "classic", "classic_fenders")
	check(game.heart_pickups.is_empty() and is_equal_approx(game.next_heart_distance, MainScript.HEART_FIRST_DISTANCE), "la course réinitialise les cœurs ramassables")

	game._clear_traffic()
	game.distance = game.next_heart_distance
	game._update_heart_spawning()
	check(game.heart_pickups.size() == 1 and game.heart_pickups[0] is Node3D, "un cœur apparaît périodiquement sur la route")
	check(game.next_heart_distance >= game.distance + MainScript.HEART_INTERVAL_MIN, "les cœurs sont espacés dans le temps")
	var heart = game.heart_pickups[0]
	check(heart.heart_mesh != null and heart.heart_mesh.mesh.get_surface_count() > 0, "le cœur ramassable possède un vrai maillage 3D")
	var old_heart_rotation: float = heart.visual.rotation.y
	heart.advance(0.25)
	check(not is_equal_approx(heart.visual.rotation.y, old_heart_rotation), "le cœur ramassable est animé")
	game.lives = 2
	heart.progress_z = game.player.progress_z
	heart.road_offset = game.player.road_offset
	game._place_on_road(heart, heart.progress_z, heart.road_offset, 1.35)
	game._update_heart_pickups(0.0)
	check(game.lives == 3 and game.heart_pickups.is_empty(), "ramasser un cœur restaure une vie")

	game._clear_traffic()
	game.distance = game.next_heart_distance
	game._update_heart_spawning()
	var full_heart = game.heart_pickups[0]
	full_heart.progress_z = game.player.progress_z
	full_heart.road_offset = game.player.road_offset
	game._place_on_road(full_heart, full_heart.progress_z, full_heart.road_offset, 1.35)
	game.bonus_score = 0
	game.lives = MainScript.MAX_LIVES
	game._update_heart_pickups(0.0)
	check(game.lives == MainScript.MAX_LIVES and game.bonus_score == MainScript.HEART_FULL_BONUS and game.heart_pickups.is_empty(), "à vies pleines le cœur donne le bonus sans dépasser le maximum")

	var initial_speed: float = game.player.speed
	var initial_progress: float = game.player.progress_z
	game.player.drive(1.0, true, false, 0.0, false)
	check(game.player.speed > initial_speed, "l'accélérateur augmente la vitesse 3D")
	check(game.player.progress_z < initial_progress, "la voiture avance réellement sur le tracé")

	var initial_offset: float = game.player.road_offset
	game.player.drive(0.2, false, false, 1.0, false)
	check(game.player.road_offset > initial_offset, "la direction change la position latérale")

	game.player.nitro = 100.0
	game.player.drive(0.5, true, false, 0.0, true)
	check(game.player.boosting and game.player.nitro < 100.0, "le nitro 3D accélère et consomme la jauge")
	check(game.player.flames.is_empty(), "le nitro ne produit plus de flammes arcade")

	game.player.road_offset = game.player.road_right - 0.1
	game.player.drive(1.0, false, false, 1.0, false)
	check(game.player.hit_wall and game.player.road_offset <= game.player.road_right, "la voiture reste dans la route élargie")

	game._place_player_on_road()
	var player_center: Vector3 = game.road_center(game.player.progress_z)
	check(game.player.position.distance_to(player_center) < 6.0, "la voiture suit la courbe et l'altitude")

	var segment = game.road_segments[0]
	var old_segment_position: Vector3 = segment.position
	game.player.progress_z -= MainScript.SEGMENT_LENGTH
	game._place_player_on_road()
	game._update_road_segments()
	check(segment.position.distance_to(old_segment_position) > 0.1, "les segments se recyclent autour du joueur")

	game.start_game()
	game._spawn_traffic()
	check(game.traffic.size() == 1 and game.traffic[0] is Node3D, "le trafic 3D apparaît")

	var near_car = game.traffic[0]
	near_car.progress_z = game.player.progress_z + 3.1
	near_car.road_offset = game.player.road_offset + 3.3
	game._place_on_road(near_car, near_car.progress_z, near_car.road_offset, 0.02)
	game.player.nitro = 50.0
	game.bonus_score = 0
	game.invincibility = 0.0
	game._update_traffic(0.0)
	check(game.bonus_score == 50, "une rasade 3D rapporte 50 points")
	check(is_equal_approx(game.player.nitro, 68.0), "une rasade 3D recharge le nitro")
	check(game.floating_texts.is_empty(), "une rasade ne crée plus de texte flottant")

	game._clear_traffic()
	game._spawn_traffic()
	game.traffic[0].progress_z = game.player.progress_z
	game.traffic[0].road_offset = game.player.road_offset
	game._place_on_road(game.traffic[0], game.player.progress_z, game.player.road_offset, 0.02)
	game.invincibility = 0.0
	game._update_traffic(0.0)
	check(game.lives == 2, "une collision 3D retire une vie")
	check(game.invincibility > 0.0, "une collision 3D accorde une invulnérabilité")
	check(game.particles.is_empty(), "une collision ne crée plus de gerbe de particules")
	game._update_playing(0.0)
	check(game.player.visible and is_equal_approx(game.camera.h_offset, 0.0) and is_equal_approx(game.camera.v_offset, 0.0), "ni clignotement ni secousse ne masque la course")

	for index in range(2):
		game._clear_traffic()
		game._spawn_traffic()
		game.traffic[0].progress_z = game.player.progress_z
		game.traffic[0].road_offset = game.player.road_offset
		game._place_on_road(game.traffic[0], game.player.progress_z, game.player.road_offset, 0.02)
		game.invincibility = 0.0
		game._update_traffic(0.0)
	check(game.lives == 0 and game.state == MainScript.GameState.GAME_OVER, "zéro vie affiche le game over 3D")

	game.start_game()
	game.toggle_pause()
	check(game.state == MainScript.GameState.PAUSED, "la pause interrompt la course 3D")
	game.toggle_pause()
	check(game.state == MainScript.GameState.PLAYING, "la course 3D peut reprendre")

	for index in range(30):
		game._update_playing(1.0 / 60.0)
	check(game.score > 0, "la distance 3D alimente le score")
	check(game.player.speed > 0.0, "la voiture 3D conserve sa vitesse de croisière")

	game._clear_traffic()
	game.distance = game.next_heart_distance
	game._update_heart_spawning()
	game.start_game()
	check(game.lives == 3 and game.score == 0 and game.traffic.is_empty() and game.heart_pickups.is_empty(), "Rejouer réinitialise la partie 3D et les cœurs")

	game.queue_free()
	await process_frame
	if failures.is_empty():
		print("SMOKE TEST 3D OK : tous les contrôles sont passés.")
		quit(0)
	else:
		printerr("SMOKE TEST 3D ÉCHEC : ", failures.size(), " contrôle(s) en échec.")
		quit(1)
