extends CanvasLayer
## Étalonnage plein écran placé sous le HUD pour préserver sa netteté.

const GRADE_SHADER = preload("res://shaders/color_grade.gdshader")

var rect: ColorRect
var material: ShaderMaterial


func _ready() -> void:
	layer = 5
	rect = ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.color = Color.WHITE
	material = ShaderMaterial.new()
	material.shader = GRADE_SHADER
	rect.material = material
	add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
