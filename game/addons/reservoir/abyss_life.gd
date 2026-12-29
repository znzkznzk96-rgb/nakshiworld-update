extends Node2D
# 정전 구역과 해구에서 늘 움직이는 것들. 좌표는 art/deep 배경 그림의 도트 자리(413×1005)
const SIGN := Rect2(262, 331, 31, 14)
const SCREEN := Rect2(250, 415, 26, 17)
const GLOW := [Color("62f5b4"), Color("7fe4ff"), Color("ffd257"), Color("ff8ad0"), Color("b79cff")]
var game
var home
static func noise(n: float) -> float: return fposmod(sin(n * 127.1 + 11.7) * 43758.5453, 1.0)
func box(x: float, y: float, w: float, h: float, ink: Color) -> void: draw_rect(Rect2(roundf(x), roundf(y), w, h), ink)
func _draw() -> void:
	if home == null or home.shown == 0: return
	var t: float = game.ui_clock
	if home.shown == 1: _office(t)
	else: _trench(t)
func _office(t: float) -> void:
	# 비상구 등이 이따금 깜박이고, 남은 화면 하나에 글줄이 흐른다
	if noise(floorf(t * 9.0)) < 0.05 or fposmod(t, 11.0) > 10.6 and fposmod(t * 14.0, 2.0) < 1.0: draw_rect(SIGN.grow(3), Color(0.0, 0.02, 0.05, 0.72))
	box(SCREEN.position.x + 2, SCREEN.position.y + 2 + fposmod(t * 5.0, SCREEN.size.y - 4), SCREEN.size.x - 4, 1, Color(0.75, 1.0, 0.80, 0.55))
	if fposmod(t, 1.0) < 0.5: box(SCREEN.position.x + 5, SCREEN.end.y - 5, 3, 2, Color(0.8, 1.0, 0.85))
	# 물에 어른거리는 초록 불빛
	for i in 9: var w := 14.0 - i + 4.0 * sin(t * 1.6 + i * 1.9);box(277.0 + sin(t * 1.1 + i * 0.8) * (2.0 + i) - w * 0.5, 582.0 + i * 5.0, w, 1, Color(0.2, 1.0, 0.55, 0.42 * (1.0 - i / 9.0)))
	# 먼 데서 떼 지어 지나가는 불빛들. 무리마다 빛깔이 하나다
	for g in 5:
		var span := 26.0 + 9.0 * noise(g);var beat := t / span + noise(g * 1.7);var k := floorf(beat);var u := beat - k;var way := 1.0 if noise(g + k * 3.1) > 0.5 else -1.0;var at := Vector2(lerpf(-40.0, 453.0, u if way > 0.0 else 1.0 - u), 690.0 + 210.0 * noise(g * 5.3 + k));var ink: Color = GLOW[int(noise(g * 2.3 + k) * 4.99)]
		for i in 7: var p := at + Vector2(-way * (i * 6.0 + 5.0 * noise(i * 3.7 + g)), 9.0 * sin(t * 1.3 + i * 0.7 + g) + 16.0 * (noise(i * 1.9 + g) - 0.5));var a := 0.35 + 0.35 * sin(t * 3.0 + i * 1.7);box(p.x - 1, p.y - 1, 4, 4, Color(ink, a * 0.22));box(p.x, p.y, 2, 2, Color(ink, a))
func _trench(t: float) -> void:
	# 매달린 형광등이 파직거리고 부서진 천장에서 가루가 떨어진다
	if noise(floorf(t * 11.0)) < 0.10:
		for i in 5: box(242.0 + noise(i + floorf(t * 11.0)) * 40.0, 262.0 + noise(i * 2.0 + floorf(t * 11.0)) * 28.0, 2, 2, Color(1.0, 0.95, 0.65, 0.9))
	for i in 8: var q := fposmod(t * 0.10 * (0.6 + noise(i)) + noise(i * 1.7), 1.0);box(205.0 + 150.0 * noise(i * 2.9), 170.0 + 300.0 * q * q, 1 + i % 2, 1 + i % 2, Color(0.75, 0.80, 0.78, 0.55 * sin(q * PI)))
	# 뚫린 벽 너머 바다를 아주 큰 것이 지나간다
	var span := 34.0;var beat := t / span;var k := floorf(beat);var u := beat - k
	if u < 0.55:
		var v := u / 0.55;_shape(int(noise(k * 3.3) * 18.99), Vector2(lerpf(385.0, 235.0, v), 225.0 + 18.0 * sin(v * 5.0)), 96.0, Color(0.01, 0.07, 0.10, 0.55 * sin(v * PI)), t)
	# 절벽 사이 깊은 곳의 그림자와 기포, 가라앉는 눈
	beat = t / 27.0 + 0.4;k = floorf(beat);u = beat - k;_shape(int(noise(k * 5.1) * 18.99), Vector2(lerpf(520.0, -110.0, u), 860.0 + 40.0 * sin(u * 6.0)), 250.0, Color(0.0, 0.03, 0.06, 0.50), t)
	for i in 14: var q := fposmod(t * (0.05 + 0.05 * noise(i)) + noise(i * 1.3), 1.0);var s := 1.0 + i % 3;box((70.0 if i % 2 else 318.0) + 26.0 * noise(i * 4.1) + 4.0 * sin(t * 2.0 + i), lerpf(1000.0, 582.0, q), s, s, Color(0.65, 0.95, 1.0, 0.55 * sin(q * PI)))
	for i in 26: var q := fposmod(t * 0.02 * (0.6 + noise(i)) + noise(i * 2.1), 1.0);box(413.0 * noise(i * 3.7) + 6.0 * sin(t * 0.6 + i), lerpf(580.0, 1005.0, q), 1 + i % 2, 1 + i % 2, Color(0.75, 0.95, 1.0, 0.30 * sin(q * PI)))
	# 벽인 줄 알았던 곳이 이따금 눈을 뜬다
	beat = t / 17.0;k = floorf(beat);u = (beat - k) * 17.0
	if u < 3.4:
		var on := clampf(minf(u, 3.4 - u) / 0.5, 0.0, 1.0);var i := clampi(int(on * 5.99), 0, 5);var at := Vector2(52.0 if noise(k * 1.9) > 0.5 else 361.0, 700.0 + 150.0 * noise(k * 2.7));draw_texture_rect_region(EYES, Rect2((at - Vector2(40, 22)).round(), Vector2(80, 44)), Rect2(Vector2(i % 2, i / 2) * Vector2(80, 44), Vector2(80, 44)), Color(0.72, 0.80, 0.86, minf(1.0, u * 4.0) * minf(1.0, (3.4 - u) * 4.0)))
const EYES := preload("res://art/deep/eye_s.png")
func _shape(which: int, at: Vector2, long: float, ink: Color, t: float) -> void:
	var sp := 180 + which;var tex: Texture2D = game.rift_art.texture(sp, false);var src: Rect2 = game.rift_art.source_rect(sp, t, false);var size := src.size * long / src.size.x;draw_texture_rect_region(tex, Rect2((at - size * 0.5).round(), size), src, ink)
