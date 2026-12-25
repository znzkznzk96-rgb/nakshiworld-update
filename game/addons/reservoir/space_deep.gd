extends Node2D
# 6번 낚시터 물속: 비껴 드는 빛줄기, 떠다니는 먼지(PVFX, CC0), 도트 기포를 가산 합성으로 깔아 밋밋한 물속을 채운다. 좌표는 논리 화면 기준.
const PV = preload("res://addons/reservoir/fx_pvfx_data.gd")
const Times = preload("res://addons/reservoir/spot_time.gd")
var motes: Texture2D
var beams: Array[Texture2D] = []
var dot := 0.75   # 배경 도트 한 칸의 크기
var water_top := 0.0
var bottom := 0.0
var clock := 0.0
var items: Array = []
func setup() -> void:
	name = "SpaceDeep";texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var add := CanvasItemMaterial.new();add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD;material = add
	motes = load("res://art/fx_pvfx/motes.png")
	for i in 2: beams.append(load("res://art/bg/spots/5_beam_%d.png" % i))
	var rng := RandomNumberGenerator.new();rng.seed = 6007
	for i in 4: items.append({"k": "beam", "x": -34.0 + i * 76.0 + rng.randf_range(-8, 8), "ph": rng.randf_range(0, 6)})
	for i in 8: items.append({"k": "motes", "x": rng.randf_range(10, 260), "y": rng.randf_range(0.2, 0.9), "ph": rng.randf_range(0, 3)})
	for i in 9: items.append({"k": "bubble", "x": rng.randf_range(10, 260), "per": rng.randf_range(11.0, 19.0), "ph": rng.randf_range(0, 19)})
func layout(water_y: float, bottom_y: float) -> void:
	water_top = water_y;bottom = bottom_y;queue_redraw()
func update(dt: float) -> void:
	clock += dt;queue_redraw()
func _draw() -> void:
	var span := maxf(bottom - water_top, 1.0)
	for i in items.size():
		var it: Dictionary = items[i]
		var t := clock + float(it.ph)
		if it.k == "beam":   # 도트 칸에 맞춰 아주 천천히 옮겨 다니며 밝아졌다 어두워진다
			var tex: Texture2D = beams[i % 2]
			draw_texture_rect(tex, Rect2((Vector2(float(it.x) + sin(t * 0.11) * 6.0, water_top + 2.0) / dot).round() * dot, tex.get_size() * dot), false, Color(0.42, 0.72, 1.0, 0.20 + 0.10 * sin(t * 0.45)))
		elif it.k == "motes":
			var d: Dictionary = PV.DATA.motes
			var f: Array = d.frames[int(t * 1000.0 / float(d.frames[0][4])) % d.frames.size()]
			var pos := Vector2(float(it.x) + sin(t * 0.3) * 8.0, water_top + span * float(it.y) + sin(t * 0.5) * 6.0).round()
			draw_texture_rect_region(motes, Rect2(pos - Vector2(d.px, d.py), Vector2(f[2], f[3])), Rect2(f[0], f[1], f[2], f[3]), Color(1, 1, 1, 0.35))
		else:
			var u := fposmod(t, float(it.per)) / float(it.per)
			Times.bubble(self, Vector2(float(it.x) + sin(t * 1.2) * 3.0, bottom - (span - 8.0) * u), i % 3 == 0, dot, Color(0.50, 0.84, 1.0, 0.55 * minf(1.0, minf(u * 8.0, (1.0 - u) * 12.0))))
