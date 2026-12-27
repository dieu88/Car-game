extends Control
## Interface sobre : informations essentielles, sans panneau ni effet arcade.

const SettingsMenu = preload("res://scripts/ui/settings_menu.gd")

signal start_requested
signal resume_requested
signal restart_requested
signal settings_requested

const SCREEN_SIZE := Vector2(960.0, 640.0)
const TEXT := Color(0.68, 0.72, 0.74)
const MUTED := Color(0.38, 0.43, 0.46)
const LINE := Color(0.52, 0.60, 0.64)
const FAINT := Color(0.18, 0.22, 0.25, 0.65)

var mode := "menu"
var current_nitro := 100.0
var current_lives := 3
var current_boosting := false
var current_score := 0
var current_best := 0
var ui_font: SystemFont

var score_label: Label
var speed_label: Label
var footer_label: Label
var overlay: ColorRect
var title_label: Label
var subtitle_label: Label
var info_label: Label
var hint_label: Label
var primary_button: Button
var settings_button: Button
var settings_menu: Control
var settings_return_mode := "menu"


func _ready() -> void:
	position = Vector2.ZERO
	size = SCREEN_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Segoe UI", "Noto Sans", "Arial"])
	ui_font.font_weight = 300
	_build_hud()
	_build_overlay()
	show_menu(0)


func _build_hud() -> void:
	score_label = _make_label(self, "SCORE  000000", Vector2(32, 28), Vector2(220, 24), 14, TEXT)
	speed_label = _make_label(self, "000  km/h", Vector2(790, 588), Vector2(140, 28), 18, TEXT)
	speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	footer_label = _make_label(self, "P / ÉCHAP  PAUSE", Vector2(32, 606), Vector2(180, 20), 10, MUTED)


func _build_overlay() -> void:
	overlay = ColorRect.new()
	overlay.position = Vector2.ZERO
	overlay.size = SCREEN_SIZE
	overlay.color = Color(0.008, 0.012, 0.016, 0.90)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	title_label = _make_label(overlay, "NEON RUSH 3D", Vector2(0, 154), Vector2(960, 44), 28, TEXT)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_label = _make_label(overlay, "", Vector2(0, 204), Vector2(960, 26), 12, MUTED)
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label = _make_label(overlay, "", Vector2(180, 262), Vector2(600, 150), 14, TEXT)
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	primary_button = Button.new()
	primary_button.position = Vector2(390, 438)
	primary_button.size = Vector2(180, 40)
	primary_button.text = "COMMENCER"
	primary_button.add_theme_font_override("font", ui_font)
	primary_button.add_theme_font_size_override("font_size", 14)
	primary_button.add_theme_color_override("font_color", TEXT)
	primary_button.add_theme_color_override("font_hover_color", TEXT)
	primary_button.add_theme_color_override("font_pressed_color", TEXT)
	primary_button.add_theme_stylebox_override("normal", _button_style(Color(0.10, 0.12, 0.14, 0.88), MUTED))
	primary_button.add_theme_stylebox_override("hover", _button_style(Color(0.16, 0.18, 0.20, 0.92), LINE))
	primary_button.add_theme_stylebox_override("pressed", _button_style(Color(0.12, 0.14, 0.16, 0.92), LINE))
	primary_button.add_theme_stylebox_override("focus", _button_style(Color(0.0, 0.0, 0.0, 0.0), MUTED))
	primary_button.pressed.connect(_on_primary_pressed)
	overlay.add_child(primary_button)

	settings_button = Button.new()
	settings_button.position = Vector2(390, 488)
	settings_button.size = Vector2(180, 30)
	settings_button.text = "RÉGLAGES"
	settings_button.add_theme_font_override("font", ui_font)
	settings_button.add_theme_font_size_override("font_size", 12)
	settings_button.add_theme_color_override("font_color", TEXT)
	settings_button.add_theme_color_override("font_hover_color", TEXT)
	settings_button.add_theme_color_override("font_pressed_color", TEXT)
	settings_button.add_theme_stylebox_override("normal", _button_style(Color(0.10, 0.12, 0.14, 0.88), MUTED))
	settings_button.add_theme_stylebox_override("hover", _button_style(Color(0.16, 0.18, 0.20, 0.92), LINE))
	settings_button.add_theme_stylebox_override("pressed", _button_style(Color(0.12, 0.14, 0.16, 0.92), LINE))
	settings_button.pressed.connect(_on_settings_pressed)
	overlay.add_child(settings_button)

	hint_label = _make_label(overlay, "", Vector2(0, 540), Vector2(960, 24), 11, MUTED)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_menu = SettingsMenu.new()
	overlay.add_child(settings_menu)
	settings_menu.visible = false
	settings_menu.close_requested.connect(close_settings)


func _make_label(parent: Control, value: String, pos: Vector2, box_size: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.position = pos
	label.size = box_size
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_override("font", ui_font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _button_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(1)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	return style


func update_game(score: int, best: int, lives: int, speed: int, nitro: float, boosting: bool) -> void:
	current_score = score
	current_best = best
	current_nitro = nitro
	current_lives = lives
	current_boosting = boosting
	score_label.text = "SCORE  %06d" % score
	speed_label.text = "%03d  km/h" % speed
	queue_redraw()


func show_menu(best: int) -> void:
	mode = "menu"
	settings_menu.visible = false
	settings_button.visible = true
	current_best = best
	_set_playing_hud_visible(false)
	overlay.visible = true
	title_label.text = "NEON RUSH 3D"
	subtitle_label.text = "CYBERPUNK NÉON · NUIT URBAINE"
	info_label.text = "Record : %d\n\nÉvitez le trafic. Ramassez les cœurs pour restaurer une vie.\nHAUT / W / Z : accélérer    BAS / S : freiner\nFlèches / Q / A / D : diriger    MAJ : nitro" % best
	primary_button.text = "COMMENCER"
	hint_label.text = "ENTRÉE pour démarrer    •    P / ÉCHAP : pause    •    R : recommencer"
	primary_button.grab_focus()
	queue_redraw()


func show_playing() -> void:
	mode = "playing"
	settings_menu.visible = false
	_set_playing_hud_visible(true)
	overlay.visible = false
	primary_button.release_focus()
	queue_redraw()


func show_pause() -> void:
	mode = "paused"
	settings_menu.visible = false
	settings_button.visible = true
	_set_playing_hud_visible(false)
	overlay.visible = true
	title_label.text = "PAUSE"
	subtitle_label.text = "Course en attente"
	info_label.text = "Score : %d     Record : %d\n\nP / ÉCHAP : reprendre\nR : recommencer" % [current_score, current_best]
	primary_button.text = "REPRENDRE"
	hint_label.text = "ENTRÉE pour reprendre"
	primary_button.grab_focus()
	queue_redraw()


func show_game_over(score: int, best: int) -> void:
	mode = "game_over"
	settings_menu.visible = false
	settings_button.visible = true
	current_score = score
	current_best = best
	_set_playing_hud_visible(false)
	overlay.visible = true
	title_label.text = "COURSE TERMINÉE"
	subtitle_label.text = "Score : %d     •     Record : %d" % [score, best]
	info_label.text = "La distance parcourue et les rasades alimentent le score.\nLes cœurs restaurent une vie, sans dépasser le maximum."
	primary_button.text = "REJOUER"
	hint_label.text = "ENTRÉE ou R pour rejouer"
	primary_button.grab_focus()
	queue_redraw()


func show_settings(manager: Node) -> void:
	settings_return_mode = mode
	mode = "settings"
	_set_playing_hud_visible(false)
	overlay.visible = true
	settings_button.visible = false
	settings_menu.open(manager)


func close_settings() -> void:
	if mode != "settings":
		return
	settings_menu.visible = false
	match settings_return_mode:
		"paused":
			show_pause()
		"game_over":
			show_game_over(current_score, current_best)
		_:
			show_menu(current_best)


func _on_settings_pressed() -> void:
	settings_requested.emit()


func _set_playing_hud_visible(value: bool) -> void:
	score_label.visible = value
	speed_label.visible = value
	footer_label.visible = value


func _on_primary_pressed() -> void:
	match mode:
		"menu":
			start_requested.emit()
		"paused":
			resume_requested.emit()
		"game_over":
			restart_requested.emit()


func _draw() -> void:
	if mode != "playing":
		return
	# Trois fines marques remplacent les cœurs et leur pulsation.
	for index in range(3):
		var color := LINE if index < current_lives else FAINT
		var start := Vector2(32.0 + index * 22.0, 64.0)
		draw_line(start, start + Vector2(14.0, 0.0), color, 2.0, true)
	# Le nitro n'apparaît que pendant son utilisation, sous forme d'un trait fin.
	if current_boosting:
		var bar := Rect2(810, 576, 120, 2)
		draw_rect(bar, FAINT)
		var fill_width := bar.size.x * clampf(current_nitro / 100.0, 0.0, 1.0)
		if fill_width > 0.0:
			draw_rect(Rect2(bar.position, Vector2(fill_width, bar.size.y)), LINE)
