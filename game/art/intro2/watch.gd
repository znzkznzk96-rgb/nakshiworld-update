extends RefCounted
# 게임용 사본: docs/design/intro-cutscene-v2/install_into_game.py 가 만든다. 직접 고치지 말고 시안을 고친 뒤 다시 돌린다.
# 손목시계의 바늘과 화면, 팔을 들어 올리는 움직임(2컷과 4컷이 함께 쓴다). 도트 한 칸씩 찍는다. c=시계판 한가운데(칸 경계)
const INK := Color(0.09, 0.12, 0.19)
const RED := Color(0.92, 0.27, 0.15)
const ORG := Color(1.0, 0.60, 0.20)

## 팔 자리: 0 화면 오른쪽 아래 밖 → 1 제자리(살짝 지나쳤다가 내려앉는다)
static func rise(k: float) -> Vector2:
	var e := 1.0 - pow(1.0 - k, 3.0)
	return Vector2(roundf(250.0 * (1.0 - e)), roundf(340.0 * (1.0 - e) - 9.0 * sin(PI * clampf((k - 0.42) / 0.58, 0.0, 1.0))))

static func _hand(cv: CanvasItem, c: Vector2, deg: float, r0: float, r1: float, w0: float, w1: float, col: Color) -> void:
	var d := Vector2.from_angle(deg_to_rad(deg - 90.0)); var n := d.orthogonal(); var seen := {}; var s := r0
	while s <= r1:
		var w := lerpf(w0, w1, (s - r0) / (r1 - r0)) * 0.5; var q := -w
		while q <= w + 0.01:
			var p := (c + d * s + n * q).floor()
			if not seen.has(p):
				seen[p] = true; cv.draw_rect(Rect2(p, Vector2.ONE), col)
			q += 0.4
		s += 0.5

## 바늘 시계. dm, ds=지난 화면 뒤로 돈 각도(빨리 돌면 지나온 자리에 잔상이 남는다)
static func analog(cv: CanvasItem, c: Vector2, hr: float, mn: float, sc: float, dm := 0.0, ds := 0.0) -> void:
	var sh := Color(0.36, 0.55, 0.55, 0.65); var o := Vector2(1, 2)
	_hand(cv, c + o, hr, -3.0, 11.5, 3.4, 2.6, sh); _hand(cv, c + o, mn, -4.0, 17.5, 2.8, 1.8, sh)
	for g in [[dm, mn, 17.5, INK], [ds, sc, 20.0, RED]]:
		var k := mini(int(absf(g[0]) / 5.0), 14)
		for i in range(k, 0, -1): _hand(cv, c, g[1] - g[0] * i / k, 5.0, g[2], 1.0, 1.0, Color(g[3], 0.34 * (1.0 - float(i) / (k + 1))))
	_hand(cv, c, hr, -3.0, 11.5, 3.4, 2.6, INK); _hand(cv, c, mn, -4.0, 17.5, 2.8, 1.8, INK); _hand(cv, c, sc, -6.0, 20.0, 1.0, 1.0, RED)
	cv.draw_rect(Rect2(c - Vector2(3, 2), Vector2(6, 4)), RED); cv.draw_rect(Rect2(c - Vector2(2, 3), Vector2(4, 6)), RED); cv.draw_rect(Rect2(c - Vector2(1, 1), Vector2(2, 2)), Color(1.0, 0.86, 0.62))

static func _disc(cv: CanvasItem, c: Vector2, r: float, a: Color, b: Color) -> void:
	for y in range(-int(r), int(r)):
		var hw := floorf(sqrt(maxf(0.0, r * r - (y + 0.5) * (y + 0.5))) + 0.5); cv.draw_rect(Rect2(c.x - hw, c.y + y, hw * 2.0, 1), a if y % 2 == 0 else b)

## 경고 화면. u=뜬 뒤 지난 시간: 번쩍 → 지직거림 → 글자가 한 줄씩 켜지고 깜빡인다. 돌려주는 값=밝기(손에 번지는 빛)
static func alert(cv: CanvasItem, c: Vector2, font: Font, u: float) -> float:
	if u < 0.05: _disc(cv, c, 25.0, Color(1.0, 0.95, 0.84), Color(1.0, 0.90, 0.74)); return 1.0
	_disc(cv, c, 25.0, Color(0.035, 0.035, 0.05), Color(0.075, 0.06, 0.06))
	if u < 0.20:
		var r := RandomNumberGenerator.new(); r.seed = 7 + int(u * 30.0)
		for i in 11:
			var y := r.randi_range(-21, 20); var hw := sqrt(maxf(0.0, 529.0 - y * y)); var x := r.randf_range(-hw, hw * 0.6)
			cv.draw_rect(Rect2((c + Vector2(x, y)).floor(), Vector2(minf(r.randf_range(4, 22), hw - x), 1)), Color(ORG, r.randf_range(0.35, 1.0)))
		return 0.5
	var v := fmod(u - 0.20, 0.72); var on := v < 0.50 or u < 0.5
	var ring := Color(1.0, 0.42, 0.12, 1.0) if on else Color(0.36, 0.14, 0.06, 1.0); var n := 150
	for i in n: cv.draw_rect(Rect2((c + Vector2.from_angle(TAU * i / n) * 23.6).floor(), Vector2.ONE), ring)
	var col := ORG if on else Color(0.34, 0.15, 0.07); var halo := Color(0.42, 0.15, 0.03) if on else Color(0.0, 0.0, 0.0, 0.0)
	for li in (1 if u < 0.30 else 2):
		var at := c + Vector2(-16, -3 + li * 16); var s: String = ["위치", "불명"][li]
		if on:
			for q in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]: cv.draw_string(font, at + q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, halo)
		cv.draw_string(font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)
	return 1.0 if on else 0.12
