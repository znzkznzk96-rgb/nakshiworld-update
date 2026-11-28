extends RefCounted
## 낚시터 수면(옆에서 본 바다 띠) 위에 마을 물과 같은 완만한 물결 띠를 더한다. rect는 배경 그림 좌표.
static func make(rect: Rect2, waves: float = 5.0, left_fade: float = 0.0) -> ColorRect:
	var r := ColorRect.new()
	r.name = "SeaWaves";r.mouse_filter = Control.MOUSE_FILTER_IGNORE;r.color = Color.WHITE
	r.position = rect.position;r.size = rect.size
	var mat := ShaderMaterial.new();mat.shader = load("res://addons/reservoir/water_reflect.gdshader")
	mat.set_shader_parameter("wave_count", waves)
	mat.set_shader_parameter("alpha_strength", 0.5)
	mat.set_shader_parameter("left_fade", left_fade)
	r.material = mat
	return r
## 밤에는 은은하게
static func set_night(r: ColorRect, night: float) -> void:
	if is_instance_valid(r): (r.material as ShaderMaterial).set_shader_parameter("alpha_strength", lerpf(0.5, 0.26, night))
