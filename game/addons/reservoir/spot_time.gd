extends RefCounted
# 낚시터 시간대: 새벽 0, 낮 1, 저녁 2, 밤 3. 시각에 맞춰 그림 네 장과 효과 색을 고른다.
const STARTS := [4.0, 6.8, 16.2, 19.2]
const SPAN := 1.2   # 다음 시간대로 넘어가는 데 걸리는 게임 속 시간
const NAMES := ["dawn", "day", "dusk", "night"]
const CELLS := [270.0, 297.0, 270.0, 270.0, 310.0, 308.0]   # 연출 좌표가 쓰는 칸 수(그림 가로 전체)
static func phase(hour: float) -> Dictionary:
	for i in 4:
		var since := fposmod(hour - STARTS[i], 24.0)
		if since < fposmod(STARTS[(i + 1) % 4] - STARTS[i], 24.0): return {"from": (i + 3) % 4, "to": i, "amount": clampf(since / SPAN, 0.0, 1.0)}
	return {"from": 1, "to": 1, "amount": 1.0}
static func pick(hour: float, colors: Array) -> Color:
	var p := phase(hour);return (colors[p.from] as Color).lerp(colors[p.to], p.amount)
static func weight(hour: float, which: int) -> float:   # 그 시간대가 지금 얼마나 보이는지
	var p := phase(hour);return (float(p.amount) if p.to == which else 0.0) + (1.0 - float(p.amount) if p.from == which else 0.0)
static func sprite(spot: int, layer: String) -> Sprite2D:
	var node := Sprite2D.new();node.centered = false;node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST;dress(node, spot, layer);return node
static func dress(node: Sprite2D, spot: int, layer: String) -> void:
	var mat := ShaderMaterial.new();mat.shader = load("res://addons/reservoir/spot_time.gdshader")
	for i in 4: mat.set_shader_parameter(NAMES[i], load("res://art/bg/spots/%d_%s_%d.png" % [spot, layer, i]))
	node.texture = load("res://art/bg/spots/%d_%s_1.png" % [spot, layer]);node.material = mat
static func place(node: Sprite2D, map: Rect2, view: Vector2) -> void:
	# 그림 한 칸이 휴대폰 픽셀에 꼭 맞게 놓는다(플립6에서 한 칸 3픽셀, 게임 도트는 4픽셀)
	var size := node.texture.get_size();var k := maxf(map.size.y / size.y, minf(map.size.x, view.x) / size.x)
	if absf(k * 4.0 - roundf(k * 4.0)) < 0.03: k = roundf(k * 4.0) * 0.25
	node.scale = Vector2.ONE * k
	node.position = ((map.position + (map.size - size * k) * 0.5) * 4.0).round() * 0.25
static func unit(land: Sprite2D, spot: int) -> Vector2:   # 연출 좌표 한 칸의 화면 크기
	return land.scale * land.texture.get_width() / float(CELLS[spot])
static func apply(node: Sprite2D, hour: float) -> void:
	var p := phase(hour);var mat := node.material as ShaderMaterial
	mat.set_shader_parameter("from_phase", p.from);mat.set_shader_parameter("to_phase", p.to);mat.set_shader_parameter("amount", p.amount)
