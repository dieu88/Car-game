extends SceneTree

var game
var passes := 0
var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, label: String) -> void:
	if condition:
		passes += 1
		print("PASS : ", label)
	else:
		errors += 1
		push_error("FAIL : " + label)


func count_visible_lights(node: Node) -> int:
	var count := 0
	if node is Light3D and (node as Light3D).is_visible_in_tree():
		count += 1
	for child in node.get_children():
		count += count_visible_lights(child)
	return count


func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.start_game()
	var quality = game.quality
	var test_path := "user://quality_test.cfg"
	quality.save_path = test_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	quality.load_settings()
	check(quality.current_preset == "high", "Élevé est le préréglage par défaut")
	quality.set_preset("high", false)
	check(is_equal_approx(root.scaling_3d_scale, 1.0), "Élevé conserve le render scale 1.0")
	check(root.msaa_3d == 1, "Élevé conserve le MSAA 2x")
	check(game.key_light.directional_shadow_mode == 2 and is_equal_approx(game.key_light.directional_shadow_max_distance, 120.0), "Élevé conserve les ombres 4 splits à 120 m")
	check(quality.fps_label != null and quality.fps_label.visible, "Le compteur FPS est visible")
	var initial_lights := count_visible_lights(game)
	var road: MeshInstance3D = game.road_segments[0].get_meta("road_surface")
	var original_shadow: int = road.cast_shadow
	var original_range := road.visibility_range_end

	quality.set_preset("low", false)
	check(is_equal_approx(root.scaling_3d_scale, 0.70), "Bas applique le render scale 0.70")
	check(root.msaa_3d == 0, "Bas désactive le MSAA")
	check(not game.key_light.shadow_enabled, "Bas désactive les ombres directionnelles")
	check(is_equal_approx(game.camera.far, 320.0), "Bas réduit la distance à 320 m")
	check(not game.nebula.volume.visible, "Bas désactive le FogVolume")
	check(count_visible_lights(game) <= 4, "Bas limite les lumières à quatre")
	check(road.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Bas désactive les casters de route")
	check(is_equal_approx(float(quality.settings["greeble_density"]), 0.25), "Bas applique 25 % de greebles")
	check(is_equal_approx(float(quality.settings["vehicle_lod_near"]), 35.0) and is_equal_approx(float(quality.settings["vehicle_lod_far"]), 80.0), "Bas applique les LOD véhicules 35/80 m")

	quality.set_preset("medium", false)
	check(is_equal_approx(root.scaling_3d_scale, 0.85), "Moyen applique le render scale 0.85")
	check(game.key_light.directional_shadow_mode == 1 and is_equal_approx(game.key_light.directional_shadow_max_distance, 70.0), "Moyen applique deux splits à 70 m")
	check(is_equal_approx(game.environment.glow_intensity, 0.30), "Moyen applique le bloom modéré")
	check(is_equal_approx(game.nebula.material.density, 0.004), "Moyen réduit la densité de nébuleuse")
	check(count_visible_lights(game) <= 8, "Moyen limite les lumières à huit")
	check(is_equal_approx(game.camera.far, 480.0) and is_equal_approx(float(quality.settings["lod_scale"]), 0.75), "Moyen applique les distances 480 m et LOD 0.75")
	check(is_equal_approx(float(quality.settings["greeble_density"]), 0.50), "Moyen applique 50 % de greebles")

	quality.set_preset("high", false)
	check(is_equal_approx(root.scaling_3d_scale, 1.0) and root.msaa_3d == 1, "Le retour à Élevé restaure le rendu")
	check(road.cast_shadow == original_shadow and is_equal_approx(road.visibility_range_end, original_range), "Le retour à Élevé restaure les casters et distances d’origine")
	check(game.nebula.volume.visible and is_equal_approx(game.nebula.material.density, 0.008), "Le retour à Élevé restaure la nébuleuse")
	check(count_visible_lights(game) == initial_lights, "Le retour à Élevé restaure toutes les lumières")
	check(quality.lod_controllers.is_empty(), "Élevé ne conserve aucun contrôleur de décor actif")

	game.rng.seed = 12345
	game.visual_rng.seed = 12345
	for _index in range(3):
		game._spawn_traffic()
	var logical_count: int = game.traffic.size()
	var gameplay_rng_state: int = game.rng.state
	var visual_rng_state: int = game.visual_rng.state
	quality.set_preset("low", false)
	check(game.rng.state == gameplay_rng_state and game.visual_rng.state == visual_rng_state, "Les préréglages ne consomment aucun RNG")
	check(game.traffic.size() == logical_count, "Les préréglages ne changent pas le nombre de véhicules logiques")
	check(not quality.lod_controllers.is_empty(), "Bas crée les contrôleurs LOD nécessaires")
	var car = game.traffic[0]
	check(car.simplified_root != null and car.simple_root != null, "Les deux modèles simplifiés du trafic existent")
	quality.set_preset("high", false)
	check(quality.lod_controllers.is_empty(), "Le retour à Élevé supprime les contrôleurs de décor")
	check(car.current_lod == 0 and car.detailed_root.visible, "Élevé conserve le modèle détaillé du trafic")

	game.toggle_pause()
	game.hud.show_settings(quality)
	var menu = game.hud.settings_menu
	check(game.hud.mode == "settings" and menu.visible, "Le menu de réglages s’ouvre depuis la pause")
	check(menu.preset_buttons.size() == 3, "Les trois préréglages sont présents")
	check(menu.rows.size() == 25, "Les 25 paramètres avancés sont présents")
	check(quality.fps_label.visible, "Le compteur FPS reste visible dans les réglages")
	menu._on_preset_pressed("low")
	check(quality.current_preset == "low" and is_equal_approx(root.scaling_3d_scale, 0.70), "Le bouton Bas applique tout le préréglage")
	var config := ConfigFile.new()
	check(config.load(test_path) == OK and String(config.get_value("quality", "preset", "")) == "low", "Le préréglage Bas est sauvegardé")
	var slider: HSlider = menu.rows["render_scale"]["control"]
	slider.value = 0.65
	check(quality.current_preset == "custom" and is_equal_approx(root.scaling_3d_scale, 0.65), "Un curseur crée un mode personnalisé")
	config = ConfigFile.new()
	check(config.load(test_path) == OK and String(config.get_value("quality", "preset", "")) == "custom" and is_equal_approx(float(config.get_value("quality", "render_scale", 0.0)), 0.65), "Le mode personnalisé est sauvegardé")
	var bloom_check: CheckBox = menu.rows["bloom_enabled"]["control"]
	bloom_check.button_pressed = false
	check(not bool(quality.settings["bloom_enabled"]) and bloom_check.text == "Désactivé", "Une case modifie son paramètre et son libellé")
	var noise_option: OptionButton = menu.rows["nebula_noise"]["control"]
	noise_option.select(0)
	noise_option.item_selected.emit(0)
	check(quality.settings["nebula_noise"] == Vector3i(24, 16, 24), "Une option modifie la résolution du bruit")
	game.hud.close_settings()
	check(game.hud.mode == "paused" and game.state == game.GameState.PAUSED, "Fermer les réglages restitue la pause sans reprendre")
	game.toggle_pause()
	game._show_menu()
	game.hud.show_settings(quality)
	game.hud.close_settings()
	check(game.hud.mode == "menu" and game.state == game.GameState.MENU, "Fermer les réglages restitue le menu principal")

	quality.set_preset("high", false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	print("QUALITY_TEST PASS_COUNT=", passes, " ERROR_COUNT=", errors)
	quit(0 if errors == 0 else 1)
