extends Node2D
## 밤·새벽·저녁에 건물 창문과 등불이 켜지는 층. 색보정 위에 더해 그려서(더하기 혼합) 어두운 화면에서도 밝게 빛난다.
var v                      # village
var s := {}                # o(땅 기준점), st(시간대 값), t(마을 시간)

# [건물 이름]: 불빛 목록 [x, y, 가로, 세로, 종류] — 그림 왼쪽 위 기준. 종류 0=따뜻한 창, 1=등, 2=화로, 3=수조(청록)
const SPOTS := {
	"market": [[64, 32, 8, 7, 0], [68, 101, 6, 8, 0], [8, 92, 5, 7, 1], [118, 90, 5, 7, 1]],
	"tackle": [[60, 39, 8, 8, 0], [33, 92, 10, 12, 0], [63, 99, 8, 9, 0], [8, 90, 5, 7, 1], [114, 86, 5, 7, 1]],
	"forge": [[68, 48, 8, 8, 0], [65, 100, 24, 20, 2], [33, 95, 5, 7, 1], [92, 95, 5, 7, 1]],
	"aquarium": [[37, 54, 8, 8, 0], [174, 54, 8, 8, 0], [67, 102, 5, 7, 1], [146, 102, 5, 7, 1], [45, 100, 30, 36, 3], [167, 100, 30, 36, 3], [107, 76, 50, 22, 3], [107, 118, 24, 34, 3]],
	"hall": [[33, 112, 12, 15, 0], [109, 112, 12, 15, 0], [8, 105, 4, 6, 1]],
	"museum": [[75, 90, 10, 10, 0], [8, 80, 5, 7, 1], [118, 80, 5, 7, 1]],
	"pet": [[34, 88, 10, 12, 0], [98, 88, 10, 12, 0], [19, 86, 5, 7, 1]],
}
const TERMINAL := [[80, 46, 10, 9, 0], [23, 95, 5, 7, 1], [188, 99, 5, 7, 1]]
const NAMES := ["market", "tackle", "forge", "aquarium", "hall", "museum", "pet"]

func _ready() -> void:
	var cm := CanvasItemMaterial.new()
	cm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = cm

func _glow(p: Vector2, w: float, h: float, kind: int, a: float, t: float, seed_: float) -> void:
	var flick: float = 0.88 + 0.12 * sin(t * (2.2 + fmod(seed_, 1.3)) + seed_ * 3.0)
	a *= flick
	var warm := Color(1.0, 0.68, 0.3)
	if kind == 2: warm = Color(1.0, 0.5, 0.18)
	if kind == 3: warm = Color(0.25, 0.85, 1.0)
	# 네모 심지 없이 부드러운 타원 번짐만 쓴다. 창·수조의 가로세로 비율대로 퍼져서 창 모양이 사각형 틀로 보이지 않는다.
	var spread := Vector2(w, h) * (0.45 if kind == 3 else 0.5) + Vector2(10.0, 10.0)
	if kind == 1: spread = Vector2(13.0, 13.0)
	if kind == 2: spread = Vector2(24.0, 22.0)
	for k in 14:
		var f: float = 1.0 - k / 14.0
		var sc: float = 0.35 + 0.95 * f
		draw_set_transform(p, 0.0, Vector2(spread.x * sc, spread.y * sc))
		draw_circle(Vector2.ZERO, 1.0, Color(warm.r, warm.g, warm.b, a * (0.025 if kind == 3 else 0.04)))
	# 창 한가운데의 밝은 속불빛도 사각형이 아니라 작은 타원 번짐으로 쌓는다
	var inner := Vector2(w, h) * 0.55 + Vector2(2.0, 2.0)
	var hot := Color(1.0, 0.82, 0.5) if kind != 3 else Color(0.5, 0.95, 1.0)
	for k in 6:
		var sc: float = 0.4 + 0.6 * (1.0 - k / 6.0)
		draw_set_transform(p, 0.0, Vector2(inner.x * sc, inner.y * sc))
		draw_circle(Vector2.ZERO, 1.0, Color(hot.r, hot.g, hot.b, a * (0.032 if kind == 3 else 0.07)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw() -> void:
	if v == null or s.is_empty(): return
	var st: Dictionary = s.st
	var lamp: float = st.lamp
	if lamp < 0.02: return
	var o: Vector2 = s.o;var t: float = s.t
	var terminal: Vector2 = o + Vector2(0, -113)
	if v._visible(110, 140):
		for k in TERMINAL.size():
			var d: Array = TERMINAL[k]
			_glow(terminal + Vector2(d[0], d[1]), d[2], d[3], d[4], lamp, t, k)
	for i in NAMES.size():
		var b = v.BUILD[i + 1]
		var cx: float = b[2].get_center().x
		if not v._visible(cx, b[2].size.x / 2 + 30): continue
		var tex: Texture2D = v.tex[["market", "tackle", "forge", "aquarium", "hall", "museum", "pet"][i]]
		var sz: Vector2 = tex.get_size()
		var origin: Vector2 = o + Vector2(cx - sz.x / 2, 3 - sz.y)
		var spots: Array = SPOTS[NAMES[i]]
		for k in spots.size():
			var d: Array = spots[k]
			var a: float = lamp * (0.6 if d[4] == 3 else 1.0)
			_glow(origin + Vector2(d[0], d[1]), d[2], d[3], d[4], a, t, i * 7 + k)
