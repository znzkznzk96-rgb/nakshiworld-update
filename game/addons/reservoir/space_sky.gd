extends Node2D
# 6번 낚시터 하늘 별 반짝임(PVFX 청백색 별, CC0). 좌표는 배경 그림 기준, 화면 배치는 layout()에서 한다.
const PV = preload("res://addons/reservoir/fx_pvfx_data.gd")
const COUNT = 16
var stars: Array = []
var tex: Texture2D
var origin := Vector2.ZERO
var scale_px := 1.0
var clock := 0.0
const PLANET_C = Vector2(510, 558) # 큰 행성 원(배경 그림 좌표)
const PLANET_R = 200.0
# 레이어: [그림, 배경좌표 중심, 논리 화면 배율(픽셀 1칸=배율), 투명도, 떠다니는 폭, 주기]
var layers: Array = []
func setup(source: Vector2, horizon: float) -> void:
	var add := CanvasItemMaterial.new();add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD;material = add
	name = "SpaceSky";tex = load("res://art/fx_pvfx/star.png");texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for L in [["nebula", Vector2(235, 480), 1.0, 0.5, 5.0, 40.0, "res://art/bg/space_nebula.png"], ["moon", Vector2(196, 716), 0.75, 0.85, 1.5, 18.0, "res://art/bg/spots/5_moon_1.png"]]:
		layers.append({"tex": load(L[6]), "p": L[1], "k": L[2], "a": L[3], "amp": L[4], "per": L[5], "flip": L[0] == "nebula"})
	var rng := RandomNumberGenerator.new();rng.seed = 6006
	while stars.size() < COUNT:
		var p := Vector2(rng.randf_range(60.0, source.x - 60.0), rng.randf_range(420.0, horizon - 40.0))
		if p.distance_to(PLANET_C) < PLANET_R + 20.0: continue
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
	for L in layers:
		var t: Texture2D = L.tex
		var sz := t.get_size() * float(L.k)
		var tl := (origin + (L.p as Vector2) * scale_px + Vector2(sin(clock * TAU / float(L.per)) * float(L.amp), 0.0) - sz * 0.5).round()
		if L.flip: draw_texture_rect(t, Rect2(tl, Vector2(-sz.x, sz.y)), false, Color(0.7, 0.8, 1.2, float(L.a)))
		else: draw_texture_rect(t, Rect2(tl, sz), false, Color(1, 1, 1, float(L.a)))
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
