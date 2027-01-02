extends RefCounted
# 저녁부터 새벽까지 안전모 랜턴이 비추는 빛. 머리가 움직이면 빛줄기도 따라 움직이고, 빛 속에 먼지와 날벌레가 떠다닌다
const BOX := Rect2(-70, -110, 290, 250)
var sheet: CanvasLayer      # 낚시터 배경은 게임 화면이 아니라 폰 해상도 층(layer -1)에 그려진다. 그 바로 위에 얹는다
var light: Sprite2D
var amount := 0.0
static func strength(m) -> float:
	if m.scene != "fish" or m.title_open or m.rooms.active or m.erosion.inside(m): return 0.0
	if m.abyss.here(m) > 0: return 1.0
	if m.epoch.here(m) > 0: return [0.0, 0.35, 0.6][m.epoch.here(m)]
	var h: float = m.environment.hour();return maxf(maxf(smoothstep(17.2, 20.0, h), 1.0 - smoothstep(5.6, 7.0, h)), m.weather.show if int(m.active_region) == 4 else 0.0)      # 정전이면 낮에도 랜턴이 켜진다
func sync(m) -> void:
	amount = strength(m) if m.headlamp_light.enabled else 0.0
	if not is_instance_valid(light):
		if amount <= 0.0: return
		light = Sprite2D.new();light.name = "Lantern";light.centered = false;light.texture = PlaceholderTexture2D.new();light.texture.size = BOX.size;light.material = ShaderMaterial.new();light.material.shader = load("res://addons/reservoir/lantern.gdshader")
		sheet = CanvasLayer.new();sheet.name = "LanternLayer";sheet.layer = -1;sheet.add_child(light);(m.text_layer.get_viewport() if is_instance_valid(m.text_layer) else m).add_child(sheet)
	if sheet.get_index() < sheet.get_parent().get_child_count() - 1: sheet.get_parent().move_child(sheet, -1)
	light.visible = amount > 0.0
	if amount <= 0.0: return
	var at: Vector2 = m.angler_scene.headlamp_world + Vector2(0, m.oy);var aim: Vector2 = m.angler_scene.headlamp_transform.x.normalized().rotated(0.16)
	light.position = (at + BOX.position + m.position).snapped(Vector2(0.75, 0.75))
	for part in [["lamp", at + m.position - light.position], ["aim", aim], ["strength", amount], ["time", m.anim_t], ["shore", m.WATER + m.oy - light.position.y]]: light.material.set_shader_parameter(part[0], part[1])
	# 빛줄기 속을 떠도는 먼지와 날벌레
	for i in 12:
		var far: float = 18.0 + fposmod(i * 37.0 + m.anim_t * (3.0 + i % 4), 118.0);var side: float = sin(m.anim_t * (0.5 + 0.13 * (i % 5)) + i * 2.1) * 0.34
		var p: Vector2 = (m.angler_scene.headlamp_world + aim.rotated(side) * far).round()
		if p.y > m.WATER - 4: continue
		m.draw_rect(Rect2(p, Vector2.ONE), Color(1.0, 0.93, 0.66, amount * (0.30 + 0.45 * absf(sin(m.anim_t * 1.7 + i))) * (1.0 - far / 150.0)))
	var glint: Vector2 = m.angler_scene.headlamp_world.round()
	for arm in [[7, 0.30], [4, 0.65], [2, 1.0]]: m.draw_rect(Rect2(glint - Vector2(arm[0], 0), Vector2(arm[0] * 2 + 1, 1)), Color(1.0, 0.95, 0.75, amount * arm[1]));m.draw_rect(Rect2(glint - Vector2(0, arm[0]), Vector2(1, arm[0] * 2 + 1)), Color(1.0, 0.95, 0.75, amount * arm[1]))
func hide() -> void: if is_instance_valid(light): light.hide()
func dispose() -> void: if is_instance_valid(sheet): sheet.queue_free()
