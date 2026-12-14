extends Node2D
# 6번 낚시터 물속: PVFX(CC0) 빛줄기·물결빛·먼지·기포를 가산 합성으로 깔아 밋밋한 물속을 채운다. 좌표는 논리 화면 기준.
const PV = preload("res://addons/reservoir/fx_pvfx_data.gd")
var tex := {}
var origin := Vector2.ZERO
var scale_px := 1.0
var water_top := 0.0
var bottom := 0.0
var width := 270.0
var clock := 0.0
var items: Array = []
func setup() -> void:
	name = "SpaceDeep";texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var add := CanvasItemMaterial.new();add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD;material = add
	for k in ["beam", "caustic", "motes", "bubble"]: tex[k] = load("res://art/fx_pvfx/%s.png" % k)
	var rng := RandomNumberGenerator.new();rng.seed = 6007
	for i in 4: items.append({"k": "beam", "x": 25.0 + i * 70.0 + rng.randf_range(-10, 10), "y": 55.0, "sc": 1.8, "a": 0.25, "per": 0.0, "ph": rng.randf_range(0, 3)})
	for i in 0: items.append({"k": "caustic", "x": 20.0 + i * 100.0, "y": 90.0, "sc": 2.0, "a": 0.07, "per": 0.0, "ph": rng.randf_range(0, 3)})
	for i in 8: items.append({"k": "motes", "x": rng.randf_range(10, 260), "y": rng.randf_range(0.2, 0.9), "sc": 1.0, "a": 0.35, "per": 0.0, "ph": rng.randf_range(0, 3)})
	for i in 7: items.append({"k": "bubble", "x": rng.randf_range(10, 260), "y": rng.randf_range(0.15, 0.95), "sc": 1.0, "a": 0.5, "per": rng.randf_range(5.0, 11.0), "ph": rng.randf_range(0, 11)})
func layout(top_left: Vector2, scale: float, water_y: float, bottom_y: float, view_w: float) -> void:
	origin = top_left;scale_px = scale;water_top = water_y;bottom = bottom_y;width = view_w;queue_redraw()
func update(dt: float) -> void:
	clock += dt;queue_redraw()
func _frame(k: String, t_ms: float) -> Array:
	var d: Dictionary = PV.DATA[k]
	var total := 0.0
	for f in d.frames: total += float(f[4])
	var u := fposmod(t_ms, total)
	var acc := 0.0
	for f in d.frames:
		acc += float(f[4])
		if u < acc: return f
	return d.frames[0]
func _draw() -> void:
	var span := maxf(bottom - water_top, 1.0)
	for it in items:
		var k: String = it.k
		var d: Dictionary = PV.DATA[k]
		var sc: float = it.sc
		var x: float = it.x
		var y: float
		var t_ms := (clock + float(it.ph)) * 1000.0
		if k == "beam": y = water_top + float(it.y)
		elif k == "caustic": y = water_top + float(it.y)
		elif k == "motes": y = water_top + span * float(it.y) + sin((clock + float(it.ph)) * 0.5) * 6.0;x += sin((clock + float(it.ph)) * 0.3) * 8.0
		else:
			var per: float = it.per;var u := fposmod(clock + float(it.ph), per) / per
			y = water_top + span * (1.0 - u) * 0.9 + 10.0 # 천천히 올라가다 터진다
			x += sin((clock + float(it.ph)) * 1.2) * 3.0
			if u < 0.8: continue
			t_ms = (u - 0.8) / 0.2 * 720.0
		var f: Array = _frame(k, t_ms)
		var pos := Vector2(x, y).round()
		draw_texture_rect_region(tex[k], Rect2(pos - Vector2(d.px, d.py) * sc, Vector2(f[2], f[3]) * sc), Rect2(f[0], f[1], f[2], f[3]), Color(1, 1, 1, float(it.a)))
