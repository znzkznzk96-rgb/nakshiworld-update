extends ColorRect
## 낚시터 수면 효과(반사·반짝임). 배경 그림 좌표의 rect 위에 얹는다. 시작은 setup().
func setup(rect: Rect2, sun_x: float, glint: Color, left_fade: float = 0.0) -> void:
	name = "SeaSurface";mouse_filter = Control.MOUSE_FILTER_IGNORE;color = Color.WHITE
	position = rect.position;size = rect.size
	var mat := ShaderMaterial.new();mat.shader = load("res://addons/reservoir/sea_surface.gdshader")
	mat.set_shader_parameter("band_px", rect.size.y)
	mat.set_shader_parameter("sun_x", sun_x)
	mat.set_shader_parameter("glint_color", glint)
	mat.set_shader_parameter("left_fade", left_fade)
	material = mat
func set_night(night: float) -> void:
	if material != null: (material as ShaderMaterial).set_shader_parameter("night", night)
func _process(_dt: float) -> void:
	if not is_visible_in_tree() or material == null: return
	var xf: Transform2D = get_global_transform_with_canvas()
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0: return
	var mat := material as ShaderMaterial
	mat.set_shader_parameter("shore_v", xf.origin.y / vp.y)
	mat.set_shader_parameter("v_per_px", Vector2(xf.get_scale().x / vp.x, xf.get_scale().y / vp.y))
