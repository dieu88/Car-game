extends Node3D
## Enseigne japonaise cyberpunk : néon HDR ciblé et lumière locale discrète.

const CarFactory = preload("res://scripts/shared/car_factory.gd")

var track
var road_z := 0.0
var lateral := 0.0
var seed_value := 0
var industrial := false
var label: Label3D


func _ready() -> void:
	set_meta("cyber_billboard", true)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	track._place_on_road(self, road_z, lateral, -0.15)
	_build(rng)


func _build(rng: RandomNumberGenerator) -> void:
	var vertical_chance := 0.30 if industrial else 0.55
	var vertical := rng.randf() < vertical_chance
	var texts: Array[String] = []
	if vertical:
		if industrial:
			texts = ["電\n脳\n街", "未\n来\n都\n市"]
		else:
			texts = ["龍\nの\nホ\nテ\nル", "電\n脳\n街", "夜\nの\n市"]
	else:
		if industrial:
			texts = ["電脳都市", "電気街", "未来へ", "東京"]
		else:
			texts = ["夜の市場", "ラーメン", "酒場", "電脳都市"]
	var text := texts[rng.randi_range(0, texts.size() - 1)]
	var sign_width := rng.randf_range(3.8, 4.6) if vertical else rng.randf_range(6.5, 8.5)
	var sign_height := rng.randf_range(6.5, 8.5) if vertical else rng.randf_range(3.0, 4.2)
	var base_y := rng.randf_range(10.0, 12.0) if industrial else rng.randf_range(5.5, 7.0)
	var center_y := base_y + sign_height * 0.5
	var dark := CarFactory.make_material(Color(0.055, 0.065, 0.075), 0.70, 0.42, 0.0, "metal")
	var frame := CarFactory.make_material(Color(0.20, 0.23, 0.25), 0.65, 0.42, 0.0, "metal")

	for x in [-sign_width * 0.32, sign_width * 0.32]:
		var pole_height := base_y + sign_height
		CarFactory.add_box(self, Vector3(0.65, 0.25, 0.65), Vector3(x, 0.125, -0.20), dark)
		CarFactory.add_box(self, Vector3(0.18, pole_height, 0.18), Vector3(x, pole_height * 0.5, -0.20), dark)
	CarFactory.add_box(self, Vector3(sign_width + 0.8, 0.18, 0.25), Vector3(0, base_y - 0.25, -0.20), dark)
	CarFactory.add_box(self, Vector3(sign_width, sign_height, 0.35), Vector3(0, center_y, 0), dark)
	for y in [base_y, base_y + sign_height]:
		CarFactory.add_box(self, Vector3(sign_width + 0.20, 0.10, 0.10), Vector3(0, y, 0.22), frame)
	for x in [-sign_width * 0.5, sign_width * 0.5]:
		CarFactory.add_box(self, Vector3(0.10, sign_height, 0.10), Vector3(x, center_y, 0.22), frame)

	var neon_color := Color(0.20, 0.65, 0.72) if posmod(seed_value, 2) == 0 else Color(0.72, 0.20, 0.42)
	var neon_material := CarFactory.make_material(neon_color, 0.25, 0.28, 1.35, "neon")
	for y in [base_y + 0.08, base_y + sign_height - 0.08]:
		var strip := CarFactory.add_box(self, Vector3(sign_width * 0.92, 0.035, 0.035), Vector3(0, y, 0.31), neon_material)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		strip.set_meta("neon_strip", true)
	for x in [-sign_width * 0.47, sign_width * 0.47]:
		var strip := CarFactory.add_box(self, Vector3(0.035, sign_height * 0.88, 0.035), Vector3(x, center_y, 0.31), neon_material)
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		strip.set_meta("neon_strip", true)
	var spill := OmniLight3D.new()
	spill.light_color = neon_color
	spill.light_energy = 0.22
	spill.omni_range = 7.0
	spill.omni_attenuation = 1.4
	spill.position = Vector3(0, center_y, 1.0)
	spill.set_meta("neon_billboard_light", true)
	add_child(spill)

	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Yu Gothic", "MS Gothic", "Meiryo", "Noto Sans CJK JP"])
	font.font_weight = 500
	label = Label3D.new()
	label.text = text
	label.font = font
	label.font_size = 64
	label.pixel_size = 0.022 if vertical else 0.018
	label.position = Vector3(0, center_y, 0.28)
	label.modulate = Color(neon_color.r * 1.65, neon_color.g * 1.65, neon_color.b * 1.65, 0.94)
	label.outline_modulate = Color(0.015, 0.020, 0.030, 0.95)
	label.outline_size = 4
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.shaded = false
	label.double_sided = false
	label.render_priority = 2
	label.set_meta("japanese_billboard", true)
	label.set_meta("hdr_neon", true)
	label.set_meta("lod_end", 240.0)
	add_child(label)
