extends Node2D
# 6번 낚시터 하늘 별 반짝임(PVFX 청백색 별, CC0). 좌표는 배경 그림 기준, 화면 배치는 layout()에서 한다.
const PV = preload("res://addons/reservoir/fx_pvfx_data.gd")
const COUNT = 16
var stars: Array = []
var tex: Texture2D
var origin := Vector2.ZERO
var scale_px := 1.0
var clock := 0.0
const PLANET_C = Vector2(549, 757) # 큰 행성 원(배경 그림 좌표)
const PLANET_R = 262.0
# 레이어: [그림, 배경좌표 중심, 논리 화면 배율(픽셀 1칸=배율), 투명도, 떠다니는 폭, 주기]
var layers: Array = []
func setup(source: Vector2, horizon: float) -> void:
	var add := CanvasItemMaterial.new();add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD;material = add
	name = "SpaceSky";tex = load("res://art/fx_pvfx/star.png");texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for L in [["nebula", Vector2(150, 520), 1.0, 0.5, 7.0, 40.0], ["moon", Vector2(700, 480), 1.0, 0.75, 1.5, 18.0]]:
		layers.append({"tex": load("res://art/bg/space_%s.png" % L[0]), "p": L[1], "k": L[2], "a": L[3], "amp": L[4], "per": L[5]})
	var rng := RandomNumberGenerator.new();rng.seed = 6006
	while stars.size() < COUNT:
		var p := Vector2(rng.randf_range(60.0, source.x - 60.0), rng.randf_range(330.0, horizon - 40.0))
		if p.x > 100.0 and p.y > 500.0: continue # 큰 행성·고리 자리(화면 위쪽 330 아래만 보임)
		var ok := true
		for s in stars:
			if (s.p as Vector2).distance_to(p) < 60.0: ok = false
		if ok: stars.append({"p": p, "period": rng.randf_range(2.6, 6.0), "phase": rng.randf_range(0.0, 6.0), "big": rng.randf() < 0.3})
func show_phase(now: int) -> void:   # 낮에는 은하수가 옅어진다
	layers[0].a = [0.36, 0.16, 0.42, 0.62][now];layers[1].tex = load("res://art/bg/spots/5_moon_%d.png" % now)
func layout(top_left: Vector2, scale: float) -> void:
	origin = top_left;scale_px = scale;queue_redraw()
func update(dt: float) -> void:
	clock += dt;queue_redraw()
func _draw() -> void:
	var pc: Vector2 = origin + PLANET_C * scale_px # 큰 행성 원 안쪽은 은하수가 가리지 않게 비워 둔다
	var pr: float = (PLANET_R + 14.0) * scale_px
	for L in layers:
		var t: Texture2D = L.tex
		var sz := t.get_size() * float(L.k)
		var c: Vector2 = origin + (L.p as Vector2) * scale_px + Vector2(sin(clock * TAU / float(L.per)) * float(L.amp), 0.0)
		var tl := (c - sz * 0.5).round()
		var col := Color(0.7, 0.8, 1.2, float(L.a)) if L.k >= 1.0 else Color(1, 1, 1, float(L.a))
		if L.k < 1.0:
			draw_texture_rect(t, Rect2(tl, sz), false, col);continue
		var k: float = L.k
		for row in int(t.get_height()):
			var y := tl.y + row * k
			var dy: float = absf(y + k * 0.5 - pc.y)
			var x0 := tl.x;var x1 := tl.x + sz.x
			if dy < pr:
				var hw := sqrt(pr * pr - dy * dy)
				var a := pc.x - hw;var b := pc.x + hw
				if a > x0: draw_texture_rect_region(t, Rect2(x0, y, minf(a, x1) - x0, k), Rect2(0, row, (minf(a, x1) - x0) / k, 1), col)
				if b < x1: draw_texture_rect_region(t, Rect2(maxf(b, x0), y, x1 - maxf(b, x0), k), Rect2((maxf(b, x0) - x0) / k, row, (x1 - maxf(b, x0)) / k, 1), col)
			else:
				draw_texture_rect_region(t, Rect2(x0, y, sz.x, k), Rect2(0, row, t.get_width(), 1), col)
	var d: Dictionary = PV.DATA["star"]
	var total := 0.0
	for f in d.frames: total += float(f[4])
	for s in stars:
		var u: float = fposmod(clock + float(s.phase), float(s.period)) * 1000.0
		if u >= total: continue
		var acc := 0.0
		for f in d.frames:
			acc += float(f[4])
			if u < acc:
				var sc := 0.4
				var pos: Vector2 = origin + (s.p as Vector2) * scale_px
				draw_texture_rect_region(tex, Rect2(pos - Vector2(d.px, d.py) * sc, Vector2(f[2], f[3]) * sc), Rect2(f[0], f[1], f[2], f[3]))
				break
