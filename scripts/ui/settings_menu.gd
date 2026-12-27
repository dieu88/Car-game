extends Control
## Page de réglages sobre, pilotée uniquement par les valeurs du QualityManager.

signal close_requested

const SCREEN_SIZE := Vector2(960.0, 640.0)
const TEXT := Color(0.68, 0.72, 0.74)
const MUTED := Color(0.38, 0.43, 0.46)
const LINE := Color(0.52, 0.60, 0.64)

var quality: Node
var built := false
var updating := false
var rows: Dictionary = {}
var preset_buttons: Dictionary = {}
var preset_group := ButtonGroup.new()
var preset_caption: Label
var close_button: Button


func open(manager: Node) -> void:
	quality = manager
	if not built:
		_build()
	visible = true
	refresh_values()
	close_button.grab_focus()


func _build() -> void:
	built = true
	preset_group.allow_unpress = true
	position = Vector2.ZERO
	size = SCREEN_SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	var background := ColorRect.new()
	background.position = Vector2.ZERO
	background.size = SCREEN_SIZE
	background.color = Color(0.008, 0.012, 0.016, 0.975)
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(background)
	_make_label("RÉGLAGES DE QUALITÉ", Vector2(60, 30), Vector2(700, 34), 22, TEXT)
	_make_label("Élevé conserve le rendu validé. Chaque choix est sauvegardé automatiquement.", Vector2(60, 68), Vector2(780, 22), 11, MUTED)

	var presets := [["low", "BAS"], ["medium", "MOYEN"], ["high", "ÉLEVÉ"]]
	for index in range(presets.size()):
		var data: Array = presets[index]
		var button := _make_button(String(data[1]), Vector2(60 + index * 152, 104), Vector2(140, 34))
		button.toggle_mode = true
		button.button_group = preset_group
		button.pressed.connect(_on_preset_pressed.bind(String(data[0])))
		preset_buttons[String(data[0])] = button
	preset_caption = _make_label("", Vector2(530, 110), Vector2(370, 24), 12, MUTED)
	preset_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(60, 154)
	scroll.size = Vector2(840, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(810, 0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 4)
	scroll.add_child(column)

	_add_slider(column, "render_scale", "Échelle de rendu 3D", 0.50, 1.0, 0.05, "%.2f")
	_add_option(column, "msaa", "Anticrénelage MSAA", [{"label": "Désactivé", "value": 0}, {"label": "2×", "value": 1}])
	_add_check(column, "directional_shadows", "Ombre directionnelle")
	_add_option(column, "directional_shadow_mode", "Nombre de splits", [{"label": "2 splits", "value": 1}, {"label": "4 splits", "value": 2}])
	_add_slider(column, "directional_shadow_distance", "Distance des ombres", 30.0, 120.0, 5.0, "%.0f m")
	_add_option(column, "directional_shadow_atlas", "Atlas directionnel", _int_options([512, 1024, 2048, 4096]))
	_add_check(column, "spot_shadows", "Ombres des phares")
	_add_option(column, "positional_shadow_atlas", "Atlas des ombres locales", _int_options([512, 1024, 2048]))
	_add_check(column, "extended_shadow_casters", "Petits casters et route")
	_add_check(column, "bloom_enabled", "Bloom HDR")
	_add_slider(column, "bloom_intensity", "Intensité du bloom", 0.0, 1.0, 0.01, "%.2f")
	_add_slider(column, "bloom_amount", "Quantité de bloom", 0.0, 0.20, 0.01, "%.2f")
	_add_slider(column, "bloom_threshold", "Seuil HDR du bloom", 0.50, 3.0, 0.05, "%.2f")
	_add_check(column, "nebula_volume", "Nébuleuse volumétrique")
	_add_slider(column, "nebula_density", "Densité de la nébuleuse", 0.0, 0.02, 0.001, "%.3f")
	_add_option(column, "nebula_noise", "Résolution du bruit 3D", [
		{"label": "24 × 16 × 24", "value": Vector3i(24, 16, 24)},
		{"label": "48 × 32 × 48", "value": Vector3i(48, 32, 48)},
	])
	_add_slider(column, "nebula_sky_octaves", "Octaves du ciel (0 = sans nébuleuse)", 0.0, 4.0, 1.0, "%d")
	_add_slider(column, "greeble_density", "Densité des greebles", 0.0, 1.0, 0.05, "percent")
	_add_slider(column, "camera_far", "Distance de la caméra", 250.0, 1200.0, 10.0, "%.0f m")
	_add_slider(column, "lod_scale", "Multiplicateur des distances LOD", 0.40, 1.0, 0.05, "%.2f")
	_add_check(column, "decor_model_lod", "Modèles LOD des décors")
	_add_slider(column, "vehicle_lod_near", "LOD véhicules : détaillé jusqu’à", 20.0, 230.0, 5.0, "%.0f m")
	_add_slider(column, "vehicle_lod_far", "LOD véhicules : simplifié jusqu’à", 30.0, 400.0, 5.0, "%.0f m")
	_add_slider(column, "max_lights", "Lumières dynamiques (0 = illimité)", 0.0, 22.0, 1.0, "%d")
	_add_check(column, "show_fps", "Afficher le compteur FPS")

	close_button = _make_button("FERMER", Vector2(390, 574), Vector2(180, 38))
	close_button.pressed.connect(_on_close_pressed)
	var hint := _make_label("ÉCHAP ou P pour fermer", Vector2(0, 618), Vector2(960, 18), 10, MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _int_options(values: Array) -> Array:
	var result: Array = []
	for value in values:
		result.append({"label": str(value), "value": value})
	return result


func _make_label(value: String, at: Vector2, box_size: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.position = at
	label.size = box_size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	add_child(label)
	return label


func _make_button(value: String, at: Vector2, box_size: Vector2) -> Button:
	var button := Button.new()
	button.text = value
	button.position = at
	button.size = box_size
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", TEXT)
	button.add_theme_color_override("font_pressed_color", TEXT)
	button.add_theme_stylebox_override("normal", _button_style(Color(0.10, 0.12, 0.14, 0.92), MUTED))
	button.add_theme_stylebox_override("hover", _button_style(Color(0.16, 0.18, 0.20, 0.96), LINE))
	button.add_theme_stylebox_override("pressed", _button_style(Color(0.20, 0.24, 0.26, 0.98), LINE))
	add_child(button)
	return button


func _button_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	return style


func _row(parent: VBoxContainer, title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(790, 30)
	row.add_theme_constant_override("separation", 14)
	parent.add_child(row)
	var label := Label.new()
	label.text = title
	label.custom_minimum_size = Vector2(360, 28)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", TEXT)
	row.add_child(label)
	return row


func _value_label(row: HBoxContainer) -> Label:
	var label := Label.new()
	label.custom_minimum_size = Vector2(90, 28)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", MUTED)
	row.add_child(label)
	return label


func _add_slider(parent: VBoxContainer, key: String, title: String, minimum: float, maximum: float, step: float, format: String) -> void:
	var row := _row(parent, title)
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.custom_minimum_size = Vector2(300, 28)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)
	var value_label := _value_label(row)
	slider.value_changed.connect(_on_slider_changed.bind(key, value_label, format))
	rows[key] = {"control": slider, "value_label": value_label, "kind": "slider", "format": format}


func _add_check(parent: VBoxContainer, key: String, title: String) -> void:
	var row := _row(parent, title)
	var check := CheckBox.new()
	check.text = "Désactivé"
	check.custom_minimum_size = Vector2(300, 28)
	check.add_theme_font_size_override("font_size", 11)
	check.add_theme_color_override("font_color", MUTED)
	row.add_child(check)
	check.toggled.connect(_on_check_toggled.bind(key))
	rows[key] = {"control": check, "kind": "check"}


func _add_option(parent: VBoxContainer, key: String, title: String, values: Array) -> void:
	var row := _row(parent, title)
	var option := OptionButton.new()
	option.custom_minimum_size = Vector2(300, 28)
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.add_theme_font_size_override("font_size", 11)
	option.add_theme_color_override("font_color", TEXT)
	for data in values:
		option.add_item(String(data["label"]))
		option.set_item_metadata(option.item_count - 1, data["value"])
	row.add_child(option)
	option.item_selected.connect(_on_option_selected.bind(key, option))
	rows[key] = {"control": option, "kind": "option"}


func refresh_values() -> void:
	if quality == null:
		return
	updating = true
	for key in rows.keys():
		var record: Dictionary = rows[key]
		var control: Control = record["control"]
		var value: Variant = quality.settings[key]
		match String(record["kind"]):
			"slider":
				var slider := control as HSlider
				slider.value = float(value)
				var value_label: Label = record["value_label"]
				value_label.text = _format_value(key, float(value), String(record["format"]))
			"check":
				var check := control as CheckBox
				check.set_pressed_no_signal(bool(value))
				check.text = "Activé" if bool(value) else "Désactivé"
			"option":
				var option := control as OptionButton
				for index in range(option.item_count):
					if option.get_item_metadata(index) == value:
						option.select(index)
						break
	for preset in preset_buttons.keys():
		(preset_buttons[preset] as Button).set_pressed_no_signal(preset == quality.current_preset)
	preset_caption.text = "Mode : " + quality.preset_display_name()
	updating = false


func _format_value(key: String, value: float, format: String) -> String:
	if key == "greeble_density":
		return "%d %%" % int(round(value * 100.0))
	if key == "max_lights" and int(round(value)) == 0:
		return "Illimité"
	if format == "%d":
		return str(int(round(value)))
	return format % value


func _on_preset_pressed(preset: String) -> void:
	if updating:
		return
	quality.set_preset(preset)
	refresh_values()


func _on_slider_changed(value: float, key: String, value_label: Label, format: String) -> void:
	if updating:
		return
	quality.set_parameter(key, value)
	value_label.text = _format_value(key, value, format)
	preset_caption.text = "Mode : " + quality.preset_display_name()
	for preset in preset_buttons.keys():
		(preset_buttons[preset] as Button).set_pressed_no_signal(false)


func _on_check_toggled(pressed: bool, key: String) -> void:
	if updating:
		return
	quality.set_parameter(key, pressed)
	var check := rows[key]["control"] as CheckBox
	check.text = "Activé" if pressed else "Désactivé"
	preset_caption.text = "Mode : " + quality.preset_display_name()


func _on_option_selected(index: int, key: String, option: OptionButton) -> void:
	if updating:
		return
	quality.set_parameter(key, option.get_item_metadata(index))
	preset_caption.text = "Mode : " + quality.preset_display_name()


func _on_close_pressed() -> void:
	close_requested.emit()
