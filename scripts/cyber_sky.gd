extends RefCounted
## Ciel procédural partagé par le fond, la lumière ambiante et les reflets IBL.

const SKY_SHADER = preload("res://shaders/cyber_sky.gdshader")


static func create() -> Sky:
	var material := ShaderMaterial.new()
	material.shader = SKY_SHADER
	var sky := Sky.new()
	sky.sky_material = material
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	return sky
