extends Node2D
# 태고의 바다와 멈춘 미래에서 움직이는 것들. 좌표는 art/era 배경 그림의 도트 자리(360×880, 물낯 438)
const CRATER := Vector2(287, 245)
const DIAL := Vector2(248, 280)
const SKY := 364.0
const SEA := 439.0
const NEON := [Color("6ff0ff"), Color("ff6ac4"), Color("ffe07a"), Color("8affb0")]
var game
var home
static func noise(n: float) -> float: return fposmod(sin(n * 127.1 + 11.7) * 43758.5453, 1.0)
func box(x: float, y: float, w: float, h: float, ink: Color) -> void: draw_rect(Rect2(roundf(x), roundf(y), w, h), ink)
func _draw() -> void:
	if home == null or home.shown == 0: return
	if home.shown == 1: _past(game.ui_clock)
	else: _next(game.ui_clock)
func _shape(sp: int, at: Vector2, long: float, ink: Color, t: float) -> void:      # 멀리 지나가는 그림자
	var tex: Texture2D = game.rift_art.texture(sp, false);var src: Rect2 = game.rift_art.source_rect(sp, t, false);var size := src.size * (long / src.size.x if long > 0.0 else 1.0);draw_texture_rect_region(tex, Rect2((at - size * 0.5).round(), size), src, ink)

# ── 태고의 바다
func _past(t: float) -> void:
	# 익룡 세 마리가 화산 앞을 맴돈다
	for i in 3:
		var u := fposmod(t / (34.0 + i * 7.0) + i * 0.37, 1.0);var p := Vector2(lerpf(400.0, -40.0, u), 168.0 + i * 24.0 + 12.0 * sin(t * 0.4 + i * 2.0));var flap := sin(t * (5.0 - i * 0.6) + i * 2.0) * (1.0 if fposmod(t * 0.13 + i * 0.4, 1.0) < 0.6 else 0.25);var big: float = [1.6, 1.2, 0.9][i];var ink := Color(0.13, 0.04, 0.08)
		for k in 15:      # 날개
			var w := k * big;var lift := -flap * w * (0.62 if k < 7 else 0.62 - 0.05 * (k - 7)) + maxf(0.0, k - 7.0) * 0.35 * big;var deep := maxf(1.0, (7.0 - absf(k - 4.0) * 0.55) * big * 0.55)
			for side in [-1.0, 1.0]: box(p.x + side * w, p.y + lift, 1.0 + big * 0.5, deep, ink)
		box(p.x - 9.0 * big, p.y - 3.0 * big, 9.0 * big, 2, ink);box(p.x - 3.0 * big, p.y - 5.0 * big, 7.0 * big, 1.5, ink);box(p.x, p.y, 3, 7.0 * big, ink)
	# 분화구에서 튀는 불똥. 19초에 한 번, 그리고 물고기가 물 때마다 크게 터진다
	var since := minf(fposmod(t, 19.0), t - home.struck if t >= home.struck else 99.0);var boom := clampf(1.0 - since / 2.6, 0.0, 1.0)
	for i in 4: box(CRATER.x - 15.0 + i * 2, CRATER.y - 5.0 + i * 2.0 - 3.0 * boom, 30.0 - i * 4, 3, Color(1.0, 0.45 + 0.14 * i, 0.14 + 0.1 * i, 0.16 + 0.10 * sin(t * 3.0 + i) + 0.4 * boom))
	for i in 14: var q := fposmod(t * (0.16 + 0.10 * noise(i)) + noise(i * 1.3), 1.0);box(CRATER.x + (noise(i * 2.1) - 0.5) * (18.0 + 60.0 * q) + 20.0 * q * q, CRATER.y - 6.0 - 92.0 * q, 1 + i % 2, 1 + i % 2, Color(1.0, 0.75 - 0.4 * q, 0.25, sin(q * PI)))
	if since < 2.8:
		for i in 46:
			var n := noise(i * 1.9);var late := since - 0.5 * noise(i * 3.7);if late < 0.0: continue
			var p := CRATER + Vector2((n - 0.5) * 92.0 * late, -(118.0 + 74.0 * noise(i * 5.1)) * late + 92.0 * late * late);if p.y > SKY - 6.0 - 20.0 * noise(i) or late > 2.3: continue
			var s: float = [1.0, 2.0, 3.0, 2.0][i % 4]
			for k in 3: box(p.x - (n - 0.5) * 92.0 * 0.03 * k, p.y + (118.0 - 184.0 * late) * 0.025 * k, s, s, Color(1.0, 0.86 - 0.26 * k, 0.40 - 0.16 * k, (1.0 - 0.3 * k) * clampf(2.3 - late, 0.0, 1.0)))
	# 흩날리는 재
	for i in 26: var q := fposmod(t * 0.045 * (0.6 + noise(i)) + noise(i * 2.3), 1.0);box(fposmod(360.0 * noise(i * 3.7) - t * 9.0 * (0.5 + noise(i * 1.1)) + 10.0 * sin(t * 0.7 + i), 380.0) - 10.0, lerpf(60.0, SEA - 6.0, q), 1 + i % 2, 1, Color(0.78, 0.56, 0.52, 0.55 * sin(q * PI)))
	# 물에 어리는 용암 빛
	for i in 12: var y := SKY + 6.0 + i * 5.6;var w := 20.0 - i * 0.7 + 7.0 * sin(t * 1.7 + i * 1.9);box(CRATER.x + sin(t * 1.2 + i * 0.9) * (3.0 + i * 0.6) - w * 0.5, y, w, 1, Color(1.0, 0.66, 0.26, 0.34 + 0.3 * boom))
	# 머리뼈 눈 속의 불씨
	var ember := 0.5 + 0.5 * sin(t * 2.3) * sin(t * 0.9 + 1.0);for i in 3: box(207.0 - 3 + i, 810.0 - 3 + i, 7 - i * 2, 7 - i * 2, Color(1.0, 0.45 + 0.22 * i, 0.10 + 0.25 * i, 0.20 + 0.55 * ember))
	# 깊은 곳을 지나는 거대한 그림자와 뼈 물고기 떼
	var beat := t / 31.0 + 0.3;var k0 := floorf(beat);var u0 := beat - k0;_shape(200 + [18, 14, 15, 8][int(noise(k0 * 5.1) * 3.99)], Vector2(lerpf(480.0, -130.0, u0), 690.0 + 34.0 * sin(u0 * 6.0)), 0.0, Color(0.10, 0.03, 0.07, 0.50), t)
	for g in 2:
		var span := 24.0 + 7.0 * g;var b := t / span + g * 0.5;var u := b - floorf(b)
		for i in 5: _shape(207 if g else 201, Vector2(lerpf(400.0, -70.0, u) + i * 21.0 + 6.0 * noise(i), 530.0 + g * 86.0 + 11.0 * (i % 3) + 5.0 * sin(t * 1.1 + i)), 24.0, Color(0.55, 0.34, 0.30, 0.55), t + i * 0.2)
	# 바닥에서 올라오는 불씨와 기포
	for i in 34:
		var q := fposmod(t * (0.035 + 0.035 * noise(i)) + noise(i * 1.7), 1.0);var s := 1 + int(i % 5 == 0);var a := 0.75 * sin(q * PI);var ink := Color(1.0, 0.62, 0.24, a) if i % 3 else Color(1.0, 0.86, 0.70, a * 0.5)
		box(360.0 * noise(i * 4.3) + 9.0 * sin(t * 0.8 + i), lerpf(868.0, SEA + 8.0, q), s, s, ink)

# ── 멈춘 미래
func _next(t: float) -> void:
	var p0: float = home.pace(t);var go: float = home.moving(t);var wake: float = home.still(t - home.struck)
	# 하늘에 멈춰 선 번개. 시간이 흐르는 순간에만 번쩍인다
	var which := int(fposmod(floorf(p0 + 0.001), 3.0));var x := [42.0, 176.0, 96.0][which] as float;var y := 24.0;var ink := Color(0.62, 0.86, 1.0, 0.34 + 0.66 * go)
	for i in 17:
		var n := x + (noise(i * 3.1 + which * 7.0) - 0.47) * 22.0;var steps := 9
		for k in steps: var u := k / float(steps);box(lerpf(x, n, u), y + 11.0 * u, 2, 2, ink);if go > 0.0: box(lerpf(x, n, u) - 2, y + 11.0 * u, 6, 2, Color(0.5, 0.8, 1.0, 0.25 * go))
		if i in [5, 10]:
			for k in 16: box(n + (k if i == 5 else -k) * 1.4 + 2.0 * noise(k + i), y + 11.0 + k * 1.9, 1, 2, Color(ink, ink.a * (1.0 - k / 17.0)))
		x = n;y += 11.0
	# 공중에 멈춘 빗방울. 한 칸씩 툭 떨어졌다가 다시 멈춘다
	for i in 96:
		var fall := 30.0 + 26.0 * noise(i * 1.3);var q := fposmod(noise(i * 2.9) * (SEA + 20.0) + p0 * fall, SEA + 20.0) - 10.0;var px := fposmod(noise(i * 4.7) * 380.0 - p0 * fall * 0.18, 380.0) - 10.0;var tall := 4.0 + 3.0 * noise(i * 6.1) + 16.0 * go;var a := 0.45 + 0.35 * noise(i * 7.7)
		if q > SEA - 3.0: continue
		box(px, q - tall, 1, tall, Color(0.62, 0.86, 1.0, a * (0.7 + 0.3 * go)));if go == 0.0: box(px, q, 1, 2, Color(0.92, 1.0, 1.0, minf(1.0, a * 1.7)))
	for i in 15:      # 물낯에 튄 채 멈춘 물방울 왕관
		var c := Vector2(360.0 * fposmod(noise(i * 5.3) + floorf(p0 + 0.001) * 0.37, 1.0), lerpf(SKY + 12.0, SEA - 4.0, noise(i * 2.2)));var s := 1.0 + 1.6 * (c.y - SKY) / (SEA - SKY)
		for k in [[-3, 0], [-2, -1], [-3, -3], [0, -2], [0, -5], [2, -1], [3, 0], [3, -3]]: box(c.x + k[0] * s, c.y + k[1] * s, 1, 1, Color(0.70, 0.95, 1.0, 0.75))
	# 시간이 흐르는 순간 시계에서 고리가 번진다
	if go > 0.0 or wake > 0.0:
		var u := 1.0 - maxf(go, wake * 0.6);for i in 72: var g := TAU * i / 72.0;box(DIAL.x + cos(g) * (60.0 + 90.0 * u), DIAL.y + sin(g) * (60.0 + 90.0 * u), 2, 2, Color(0.55, 0.95, 1.0, 0.8 * (1.0 - u)))
	var hand := Color("bff6ff") if fposmod(t, 1.0) < 0.5 else Color("ff8ad0");box(DIAL.x - 1, DIAL.y - 1, 3, 3, hand)      # 초침 대신 가운데만 깜박인다
	for i in 9:      # 물에 어리는 네온
		var c: Color = NEON[i % 4];var at: float = [75.0, 159.0, 353.0, 215.0, 61.0, 141.0, 300.0, 98.0, 190.0][i]
		for k in 5: var w := 9.0 - k + 4.0 * sin(t * 1.5 + k * 1.7 + i);box(at + sin(t * 1.1 + k + i) * (1.5 + k) - w * 0.5, SKY + 8.0 + k * 12.0 + i % 3 * 3, w, 1, Color(c, 0.34))
	# 쇠뼈의 마디에 불이 차례로 들어오고, 눈이 이따금 감긴다
	for i in 13: var on := fposmod(t * 6.0 - i, 13.0) < 2.0;if on: box(174.7 + i * 11.0 + 4.2, 843.0, 3, 5, Color(0.92, 1.0, 1.0, 0.95));box(174.7 + i * 11.0 + 3.2, 841.0, 5, 9, Color(0.35, 0.90, 1.0, 0.35))
	if fposmod(t, 5.3) < 0.16: box(144, 819, 19, 18, Color("1a2350"))
	# 멀리 지나가는 기계 물고기 떼와 잠수하는 큰 기계
	var beat := t / 29.0 + 0.2;var k0 := floorf(beat);var u0 := beat - k0;var at0 := Vector2(lerpf(470.0, -120.0, u0), 660.0 + 24.0 * sin(u0 * 7.0));_shape(220 + [18, 15, 14, 17][int(noise(k0 * 5.1) * 3.99)], at0, 0.0, Color(0.04, 0.06, 0.20, 0.60), t);box(at0.x - 66.0, at0.y - 4.0, 3, 3, Color(0.5, 0.95, 1.0, 0.7))
	for g in 2:
		var b := t / (21.0 + 6.0 * g) + g * 0.5;var u := b - floorf(b)
		for i in 5: var at := Vector2(lerpf(-70.0, 400.0, u) - i * 20.0, 520.0 + g * 96.0 + 10.0 * (i % 3) + 4.0 * sin(t * 1.3 + i));box(at.x - 4, at.y, 8, 2, Color(0.35, 0.50, 0.85, 0.6));box(at.x - 6, at.y - 1, 2, 4, Color(0.35, 0.50, 0.85, 0.5));box(at.x + 3, at.y, 2, 1, Color(NEON[g * 2], 0.6 + 0.4 * sin(t * 5.0 + i)))
	for i in 30:
		var q := fposmod(t * (0.03 + 0.03 * noise(i)) + noise(i * 1.7), 1.0);var c: Color = NEON[i % 4];box(360.0 * noise(i * 4.3) + 8.0 * sin(t * 0.7 + i), lerpf(868.0, SEA + 8.0, q), 1 + int(i % 6 == 0), 1 + int(i % 6 == 0), Color(c.lerp(Color.WHITE, 0.3), 0.55 * sin(q * PI)))
