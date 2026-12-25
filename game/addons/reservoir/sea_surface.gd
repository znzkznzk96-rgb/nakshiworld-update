extends ColorRect
## 낚시터 수면 효과(반사·반짝임). 배경 그림 좌표의 rect 위에 얹는다. 시작은 setup().
func setup(rect: Rect2, sun_x: float, glint: Color) -> void:
	name = "SeaSurface";mouse_filter = Control.MOUSE_FILTER_IGNORE;color = Color.WHITE
	position = rect.position;size = rect.size
	var mat := ShaderMaterial.new();mat.shader = load("res://addons/reservoir/sea_surface.gdshader")
	mat.set_shader_parameter("band_px", rect.size.y)
	mat.set_shader_parameter("sun_x", sun_x)
	mat.set_shader_parameter("glint_color", glint)
	material = mat
func fit(land: Sprite2D, spot: int) -> void:   # 배·잔교·바위 위로 물결이 번지지 않게, 배경 그림에서 물인 도트에만 그린다
	var mat := material as ShaderMaterial;var from := get_global_transform();var into := land.get_global_transform();var whole := land.texture.get_size() * into.get_scale()
	var at := (from.origin - into.origin) / whole;var span := size * from.get_scale() / whole
	mat.set_shader_parameter("water", load("res://art/bg/spots/%d_water.png" % spot));mat.set_shader_parameter("water_rect", Vector4(at.x, at.y, span.x, span.y))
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
