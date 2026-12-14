extends Node2D
# 6번 낚시터 하늘 별 반짝임(PVFX 청백색 별, CC0). 좌표는 배경 그림 기준, 화면 배치는 layout()에서 한다.
const PV = preload("res://addons/reservoir/fx_pvfx_data.gd")
const COUNT = 16
var stars: Array = []
var tex: Texture2D
var origin := Vector2.ZERO
var scale_px := 1.0
var clock := 0.0
func setup(source: Vector2, horizon: float) -> void:
	name = "SpaceSky";tex = load("res://art/fx_pvfx/star.png");texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var rng := RandomNumberGenerator.new();rng.seed = 6006
	while stars.size() < COUNT:
		var p := Vector2(rng.randf_range(14.0, source.x - 14.0), rng.randf_range(330.0, horizon - 40.0))
		if p.x > 100.0 and p.y > 500.0: continue # 큰 행성·고리 자리(화면 위쪽 330 아래만 보임)
		var ok := true
		for s in stars:
			if (s.p as Vector2).distance_to(p) < 60.0: ok = false
		if ok: stars.append({"p": p, "period": rng.randf_range(2.6, 6.0), "phase": rng.randf_range(0.0, 6.0), "big": rng.randf() < 0.3})
func layout(top_left: Vector2, scale: float) -> void:
	origin = top_left;scale_px = scale;queue_redraw()
func update(dt: float) -> void:
	clock += dt;queue_redraw()
func _draw() -> void:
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
				var sc := 1.0 if s.big else 0.5
				var pos: Vector2 = origin + (s.p as Vector2) * scale_px
				draw_texture_rect_region(tex, Rect2(pos - Vector2(d.px, d.py) * sc, Vector2(f[2], f[3]) * sc), Rect2(f[0], f[1], f[2], f[3]))
				break
