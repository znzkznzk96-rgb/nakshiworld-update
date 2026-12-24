extends RefCounted
# 낚시터에 가끔 나타나는 고래와 괴물. 보기만 하는 연출이라 낚시·보상·확률·저장은 건드리지 않고 난수도 따로 쓴다.
# 좌표는 모두 그 낚시터 도트 그림의 칸이다.
const Times = preload("res://addons/reservoir/spot_time.gd")
const FIRST := Vector2(25.0, 55.0)    # 낚시터에 들어와 처음 나타나기까지(초)
const REST := Vector2(75.0, 160.0)    # 그다음부터 쉬는 시간(초)
# 낚시터(6 = 백룸)마다 나올 수 있는 일과 길이(초)
const EVENTS := {
	0: {"monster": 11.0, "catfish": 17.0, "meteors": 7.0},
	1: {"giant": 9.0, "carp": 9.5, "meteors": 7.0},
	2: {"whale": 6.0, "whale_shadow": 19.0, "meteors": 7.0},
	3: {"tear_eye": 10.0, "tentacles": 10.0, "whale": 6.0},
	4: {"figure": 7.0, "eel": 16.0},
	5: {"space_whale": 30.0, "ufo": 12.0, "whale": 6.0},
	6: {"room": 9.0, "door_figure": 7.0},
}
const FRAMES := {"whale": 10, "whale_swim": 10, "monster": 8, "catfish": 8, "tentacle": 10, "eye": 6, "eye_fire": 6, "eel": 10, "space_whale": 10, "ufo": 3, "carp": 6, "figure_0": 1, "figure_1": 1, "figure_2": 1}
const BREACH := {2: Vector2(150, 306), 3: Vector2(190, 304), 5: Vector2(196, 384)}   # 고래가 뛰어오르는 자리
const DEEP_TINT := [Color("9cb4dc"), Color("8cc4e8"), Color("a88cc8"), Color("6c90c8")]
class Canvas extends Node2D:
	var secrets: RefCounted
	var front := false
	func _draw() -> void:
		if secrets != null and secrets.now != "": secrets.paint(self, front)
var spot := 0
var game
var back: Canvas
var front: Canvas
var rng := RandomNumberGenerator.new()
var wait := 0.0
var now := ""
var last := ""
var t := 0.0
var hour := 12.0
var flip := false
var room := 0
var calm := 1.0       # 물고기와 겨루는 동안 물속 그림자는 숨는다
var played := 0
var sheets := {}
func setup(m, index: int, back_parent: Node, front_parent: Node) -> void:
	game = m;spot = index;rng.randomize();wait = rng.randf_range(FIRST.x, FIRST.y)
	back = _canvas(back_parent, "SecretsBack", false);front = _canvas(front_parent, "SecretsFront", true)
func _canvas(parent: Node, label: String, is_front: bool) -> Canvas:
	var c := Canvas.new();c.name = label;c.secrets = self;c.front = is_front;c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST;parent.add_child(c);return c
func follow(land: Sprite2D) -> void:
	for c in [back, front]: c.position = land.position;c.scale = land.scale
func busy() -> bool: return str(game.S.get("phase", "")) in ["hook", "pre", "fight", "catch"]
func play(which: String) -> void:
	now = which;last = which;t = 0.0;played = 0;flip = rng.randf() < 0.5;calm = 1.0;_redraw()
func stop() -> void:
	now = "";wait = rng.randf_range(REST.x, REST.y);_redraw()
func _redraw() -> void:
	back.queue_redraw();front.queue_redraw()
func update(dt: float, h: float, shown: bool) -> void:
	if not shown or game.scene != "fish":
		if now != "": stop()
		return
	hour = h
	if now == "":
		if not busy(): wait -= dt
		if wait <= 0.0: play(_choose())
		return
	t += dt;calm = move_toward(calm, 0.0 if busy() else 1.0, dt * 2.0)
	if t >= float(EVENTS[spot][now]): stop()
	else: _redraw()
func _choose() -> String:
	var list: Array = EVENTS[spot].keys().filter(func(k): return k != last and (k != "meteors" or Times.weight(hour, 3) > 0.9))
	return list[rng.randi() % list.size()]
func _sound(step: int, at: float, key: String, vol: float, pitch: float) -> void:   # 한 번씩만 울린다
	if played <= step and t >= at: played = step + 1;game.play(key, vol, pitch)

# ── 그리기 도구 ──
func sheet(key: String) -> Texture2D:
	if not sheets.has(key): sheets[key] = load("res://art/bg/spots/fx_%s.png" % key)
	return sheets[key]
func stamp(c: Canvas, key: String, index: int, at: Vector2, color := Color.WHITE, mirror := false, below := INF) -> void:
	# at = 그림 왼쪽 위. below = 이 줄 아래(물에 잠긴 곳)는 그리지 않는다
	var tex := sheet(key);var size := Vector2(tex.get_width() / float(FRAMES[key]), tex.get_height())
	at = at.round();var tall := minf(size.y, below - at.y)
	if tall <= 0.0: return
	c.draw_texture_rect_region(tex, Rect2(at.x + (size.x if mirror else 0.0), at.y, -size.x if mirror else size.x, tall), Rect2(size.x * posmod(index, FRAMES[key]), 0, size.x, tall), color)
func dot(c: Canvas, x: float, y: float, w: float, h: float, color: Color) -> void:
	c.draw_rect(Rect2(roundf(x), roundf(y), maxf(1.0, roundf(w)), maxf(1.0, roundf(h))), color)
func tint() -> Color: return Times.pick(hour, [Color(0.92, 0.84, 0.96), Color.WHITE, Color(1.0, 0.82, 0.76), Color(0.58, 0.68, 0.96)])
func foam() -> Color: return Times.pick(hour, [Color("ffeee6"), Color("ffffff"), Color("ffe6bc"), Color("b4d0ff")])
static func noise(n: float) -> float: return fposmod(sin(n * 127.1 + 11.7) * 43758.5453, 1.0)
func ripples(c: Canvas, x: float, y: float, half: float, power: float) -> void:   # 몸 둘레에 이는 물결
	for i in 7:
		var side := -1.0 if i % 2 else 1.0;var off := half * (0.55 + 0.22 * i) + 3.0 * sin(t * 2.0 + i)
		dot(c, x + side * off - 5.0, y + (i % 3) * 2.0, 6.0 + 4.0 * noise(i + floorf(t * 3.0)), 1.0, Color(foam(), 0.75 * power))
	dot(c, x - half, y, half * 2.0, 1.0, Color(foam(), 0.85 * power))
func splash(c: Canvas, x: float, y: float, since: float, power: float) -> void:   # 물보라: 방울이 포물선으로 흩어진다
	if since < 0.0 or since > 1.7: return
	for i in 46:
		var vx := (noise(i) - 0.5) * 74.0 * power;var vy := -(26.0 + 62.0 * noise(i + 50.0)) * power * (1.0 - absf(noise(i) - 0.5))
		var p := Vector2(x + vx * since, y + vy * since + 62.0 * since * since)
		if p.y < y: dot(c, p.x, p.y, 2.0 if i % 3 == 0 else 1.0, 2.0 if i % 4 == 0 else 1.0, Color(foam(), clampf(1.6 - since, 0.0, 1.0)))
	for i in 5:
		var r := (10.0 + i * 8.0) * power * (0.5 + since)
		dot(c, x - r, y + i, r * 0.8, 1.0, Color(foam(), clampf(1.4 - since, 0.0, 1.0) * 0.7));dot(c, x + r * 0.25, y + i, r * 0.8, 1.0, Color(foam(), clampf(1.4 - since, 0.0, 1.0) * 0.7))
func edge(length: float, fade: float) -> float: return clampf(minf(t, length - t) / fade, 0.0, 1.0)
func crossing(key: String, c: Canvas, wide: float, y: float, bob: float, color: Color, fps: float) -> void:   # 물속을 가로지르는 큰 몸
	var length: float = EVENTS[spot][now];var span := 330.0 + wide;var k := t / length
	var x := (-wide + span * k) if not flip else (330.0 - span * k)
	stamp(c, key, int(t * fps), Vector2(x, y + sin(t * 0.7) * bob), Color(color, color.a * edge(length, 2.0) * calm), flip)

# ── 저마다의 연출 ──
func paint(c: Canvas, is_front: bool) -> void:
	match now:
		"meteors": if not is_front: _meteors(c)
		"monster": if is_front: _monster(c)
		"catfish": if is_front: crossing("catfish", c, 132.0, 420.0, 5.0, Color(Times.pick(hour, DEEP_TINT), 0.62), 6.0)
		"giant": if is_front: _giant(c)
		"carp": if is_front: _carp(c)
		"whale": if is_front: _whale(c)
		"whale_shadow": if is_front: crossing("whale_swim", c, 176.0, 392.0, 8.0, Color(Times.pick(hour, DEEP_TINT), 0.66), 4.0)
		"tear_eye": if not is_front: _tear_eye(c)
		"tentacles": if is_front: _tentacles(c)
		"figure": if is_front: _figure(c)
		"eel": if is_front: crossing("eel", c, 196.0, 530.0, 10.0, Color(1, 1, 1, 0.92), 8.0)
		"space_whale": if not is_front: _space_whale(c)
		"ufo": if is_front: _ufo(c)
		"room": if is_front: _room(c)
		"door_figure": if is_front: _door_figure(c)
func _meteors(c: Canvas) -> void:   # 밤하늘에 별똥별이 쏟아진다
	for i in 9:
		var s := t - i * 0.62 - noise(i) * 0.4
		if s < 0.0 or s > 0.75: continue
		var head := Vector2(70.0 + noise(i + 3.0) * 210.0, 62.0 + noise(i + 9.0) * 60.0) + Vector2(-88.0, 46.0) * s
		for j in 13: dot(c, head.x + j * 1.7, head.y - j * 0.9, 1.0, 1.0, Color(1.0, 0.98, 0.9, (1.0 - j / 13.0) * clampf((0.75 - s) * 4.0, 0.0, 1.0)))
		dot(c, head.x - 1.0, head.y, 2.0, 2.0, Color(1, 1, 1, clampf((0.75 - s) * 4.0, 0.0, 1.0)))
func _monster(c: Canvas) -> void:   # 목 긴 녀석이 먼 물 위로 고개를 내민다
	var up := smoothstep(0.3, 2.4, t) - smoothstep(8.6, 10.4, t);var row := 274.0;var x := 176.0 - t * 1.6
	_sound(0, 0.5, "splash_s", -10.0, 0.6);_sound(1, 9.4, "splash_s", -12.0, 0.6)
	var index: int = 6 if (t > 4.6 and t < 4.8) or (t > 7.0 and t < 7.2) else [0, 1, 2, 3, 4, 5, 7][int(t * 2.2) % 7]
	stamp(c, "monster", index, Vector2(x, row - 50.0 * up), tint(), false, row)
	if up > 0.02: ripples(c, x + 14.0, row, 9.0, up);ripples(c, x + 48.0, row, 13.0, up * 0.8)
func _whale(c: Canvas) -> void:   # 물기둥을 한 번 뿜고 온몸으로 솟구친다
	var p: Vector2 = BREACH[spot];var dir := -1.0 if flip else 1.0
	if t < 1.5:
		for i in 26:
			var s := fposmod(noise(i) + t * 1.5, 1.0);dot(c, p.x - 30.0 * dir + (noise(i + 20.0) - 0.5) * 16.0 * s, p.y - 34.0 * s * (2.0 - s) * clampf(t * 2.0, 0.0, 1.0), 1.0, 2.0, Color(foam(), clampf(1.5 - t, 0.0, 1.0) * (1.0 - s)))
		ripples(c, p.x - 30.0 * dir, p.y, 14.0, clampf(t, 0.0, 1.0))
	var s := t - 1.5;var fly := 2.7
	_sound(0, 0.1, "splash_s", -8.0, 0.55);_sound(1, 1.55, "splash_b", -4.0, 0.7);_sound(2, 1.5 + fly * 0.86, "splash_b", 0.0, 0.55)
	if s >= 0.0 and s <= fly:
		var u := s / fly
		stamp(c, "whale", mini(9, int(u * 10.0)), Vector2(p.x - 42.0 + (u - 0.5) * 72.0 * dir, p.y + 34.0 - 4.0 * 88.0 * u * (1.0 - u) - 42.0), tint(), flip, p.y)
	splash(c, p.x - 28.0 * dir, p.y, s - 0.12, 0.8);splash(c, p.x + 30.0 * dir, p.y, s - fly * 0.84, 1.35)
	if s > fly * 0.84: ripples(c, p.x + 30.0 * dir, p.y, 26.0, clampf(4.5 - s, 0.0, 1.0))
func _giant(c: Canvas) -> void:   # 이끼 절벽인 줄 알았던 거인이 눈을 뜬다
	var open := smoothstep(0.6, 1.8, t) - smoothstep(7.2, 8.4, t)
	if (t > 3.4 and t < 3.6) or (t > 5.8 and t < 6.0): open = 0.12
	var look := roundf(sin(t * 0.9) * 3.0);var a := clampf(open * 3.0, 0.0, 1.0);var dark := Color(0.05, 0.10, 0.12, 0.78 * a);var tall := roundf(6.0 * open)
	for side in 2:
		var x := 100.0 + side * 25.0;var y := 214.0
		dot(c, x - 8.0, y - 5.0, 16.0, 2.0, Color(dark, dark.a * 0.7));dot(c, x - 7.0, y - 3.0, 14.0, 7.0, dark)   # 눈두덩
		if tall < 1.0: continue
		dot(c, x - 6.0, y - tall * 0.5, 12.0, tall, Color(1.0, 0.86, 0.36, a));dot(c, x - 5.0, y - tall * 0.5 + 1.0, 10.0, tall - 2.0, Color(1.0, 0.97, 0.66, a))
		dot(c, x - 2.0 + look, y - tall * 0.5, 4.0, tall, Color(0.10, 0.24, 0.12, a));dot(c, x - 1.0 + look, y - tall * 0.5 + 1.0, 1.0, 1.0, Color(1, 1, 1, a))
	dot(c, 107.0, 222.0, 11.0, 2.0, Color(dark, dark.a * 0.6));dot(c, 96.0, 232.0, 33.0, 2.0, Color(dark, dark.a * 0.8));dot(c, 93.0, 230.0, 4.0, 2.0, Color(dark, dark.a * 0.6));dot(c, 128.0, 230.0, 4.0, 2.0, Color(dark, dark.a * 0.6))
	for i in 12:   # 눈을 뜰 때 떨어지는 흙과 이끼
		var s := t - 0.6 - noise(i) * 1.6
		if s > 0.0 and s < 2.2: dot(c, 88.0 + noise(i + 7.0) * 52.0, 206.0 + s * s * 26.0, 1.0, 2.0, Color(0.55, 0.68, 0.30, 0.9 - s * 0.4))
func _carp(c: Canvas) -> void:   # 거꾸로 흐르는 물기둥을 황금 잉어가 거슬러 오른다
	var foot := 336.0;var top := lerpf(foot, 74.0, smoothstep(0.0, 1.4, t));var cut := lerpf(foot, 74.0, smoothstep(7.4, 9.2, t));var x := 213.0
	_sound(0, 0.1, "splash_s", -8.0, 0.8);_sound(1, 1.5, "splash_s", -8.0, 1.1)
	if cut - top > 1.0:
		c.draw_rect(Rect2(x - 6.0, top, 12.0, cut - top), Color(tint() * Color("4cc8e8"), 0.62));c.draw_rect(Rect2(x - 3.0, top, 6.0, cut - top), Color(tint() * Color("a8f4ff"), 0.62))
		for i in 58:
			var y := foot - fposmod(t * (70.0 + 40.0 * noise(i)) + noise(i + 5.0) * 262.0, 262.0)
			if y > top and y < cut: dot(c, x - 6.0 + noise(i + 11.0) * 11.0, y, 1.0, 3.0 + i % 4, Color(foam(), 0.85))
		for i in 10: dot(c, x - 10.0 + noise(i + floorf(t * 10.0)) * 20.0, top - 2.0 + noise(i + 3.0 + floorf(t * 8.0)) * 7.0, 1.0, 1.0, Color(foam(), 0.9))
	if t < 7.6: ripples(c, x, foot, 12.0, 1.0)
	var k := (t - 1.6) / 5.2
	if k > 0.0 and k < 1.0:
		var at := Vector2(x + sin(t * 3.4) * 4.0, lerpf(foot - 6.0, 92.0, k * k * (3.0 - 2.0 * k)))
		stamp(c, "carp", int(t * 11.0), at - Vector2(26, 26), Color.WHITE, false, foot)
		for i in 9: dot(c, at.x - 7.0 + noise(i + floorf(t * 6.0)) * 14.0, at.y + 14.0 + i * 3.0, 1.0, 1.0, Color(1.0, 0.88, 0.4, 0.9 - i * 0.09))
	elif k >= 1.0 and k < 1.5:   # 꼭대기에서 금빛으로 흩어진다
		for i in 34:
			var a := i * 0.618 * TAU;var r := (k - 1.0) * 2.0 * (14.0 + 40.0 * noise(i));dot(c, x + cos(a) * r, 92.0 + sin(a) * r * 0.8, 2.0 if i % 3 == 0 else 1.0, 2.0 if i % 3 == 0 else 1.0, Color(1.0, 0.86 + 0.14 * noise(i), 0.45, 1.5 - (k - 1.0) * 3.0))
func _tear_eye(c: Canvas) -> void:   # 하늘 균열 안쪽에서 누가 내다본다
	var index := 3
	if t < 0.9: index = int(t / 0.3)
	elif t > 9.1: index = clampi(int((10.0 - t) / 0.3), 0, 2)
	elif t > 5.0 and t < 5.24: index = [1, 0, 1][int((t - 5.0) / 0.08)]
	elif t > 2.4 and t < 4.6: index = 4
	elif t > 5.6 and t < 7.6: index = 5
	stamp(c, "eye", index, Vector2(98, 104))
func _tentacles(c: Canvas) -> void:
	var row := 305.0
	_sound(0, 0.4, "splash_b", -8.0, 0.6);_sound(1, 8.8, "splash_s", -8.0, 0.6)
	for i in 4:
		var delay := i * 0.35;var up := smoothstep(0.3 + delay, 1.9 + delay, t) - smoothstep(7.6 + delay * 0.5, 9.4, t);var x: float = [138.0, 176.0, 208.0, 236.0][i];var tall: float = [52.0, 72.0, 62.0, 44.0][i]
		if up <= 0.01: continue
		stamp(c, "tentacle", int(t * 7.0) + i * 3, Vector2(x - 19.0, row - tall * up), tint(), i % 2 == 1, row);ripples(c, x, row, 8.0, up);splash(c, x, row, t - 0.5 - delay, 0.45)
func _flicker(c: Canvas, spans: Array, cover: Rect2) -> bool:   # 불이 나갔는지
	for s in spans:
		if t >= s[0] and t < s[1]: c.draw_rect(cover, Color(0.01, 0.015, 0.03, 0.86));return true
	return false
func _figure(c: Canvas) -> void:   # 불이 깜박일 때마다 복도 끝의 무언가가 가까워진다
	var spans := [[0.0, 0.12], [0.3, 0.7], [2.5, 2.8], [4.4, 4.75], [5.7, 6.2], [6.4, 6.5]];var glim := Color(1, 1, 1, 0.96)
	if t > 0.7 and t < 2.5: stamp(c, "figure_0", 0, Vector2(243, 236), glim)
	elif t > 2.8 and t < 4.4: stamp(c, "figure_1", 0, Vector2(258, 254), glim)
	elif t > 4.75 and t < 5.7: stamp(c, "figure_2", 0, Vector2(249, 251), glim)
	if _flicker(c, spans, Rect2(0, 0, 310, 431)) and played < 1: played = 1;game.play("creak", -10.0, 0.7)
func _space_whale(c: Canvas) -> void:   # 행성 뒤로 헤엄쳐 가는 별고래
	var k := t / 30.0;var x := (-150.0 + 470.0 * k) if not flip else (320.0 - 470.0 * k);var y := 158.0 + sin(t * 0.5) * 7.0 - 12.0 * sin(k * PI)
	for i in 34:   # 지나간 자리에 남는 별가루
		var s := fposmod(noise(i) + t * 0.12, 1.0);dot(c, x + (20.0 - 120.0 * s if not flip else 130.0 + 120.0 * s), y + 22.0 + noise(i + 4.0) * 34.0, 1.0, 1.0, Color(0.75, 0.92, 1.0, (1.0 - s) * 0.9))
	stamp(c, "space_whale", int(t * 5.0), Vector2(x, y), Color(1, 1, 1, 0.94), flip)
func _ufo(c: Canvas) -> void:   # 물고기 한 마리를 끌어올려 데려간다
	var hover := Vector2(204.0, 236.0);var p := hover
	if t < 2.0: p = Vector2(330.0, 168.0).lerp(hover, 1.0 - pow(1.0 - t / 2.0, 3.0))
	elif t > 9.6: p = hover + Vector2(-250.0, -120.0) * pow((t - 9.6) / 2.4, 3.0) * 2.4
	p += Vector2(sin(t * 2.3) * 3.0, sin(t * 3.1) * 2.0);var beam := smoothstep(2.2, 2.9, t) - smoothstep(8.6, 9.3, t);var row := 396.0
	if beam > 0.0:
		for y in range(int(p.y) + 5, int(row)):
			var half := 4.0 + (y - p.y) * 0.13
			if (y + int(t * 14.0)) % 4 != 0: dot(c, p.x - half, y, half * 2.0, 1.0, Color(0.55, 1.0, 0.86, (0.34 if y % 2 else 0.24) * beam))
		ripples(c, p.x, row, 22.0, beam)
		var k := clampf((t - 3.6) / 4.6, 0.0, 1.0)
		if k > 0.0 and k < 1.0: stamp(c, "carp", int(t * 9.0), Vector2(p.x - 26.0 + sin(t * 5.0) * 2.0, lerpf(row - 6.0, p.y + 2.0, k * k) - 26.0), Color(0.80, 1.0, 0.94), false, row)
	_sound(0, 3.6, "splash_s", -8.0, 1.2)
	stamp(c, "ufo", int(t * 6.0), p - Vector2(17, 9))
# 백룸은 방마다 다르다
func _door_figure(c: Canvas) -> void:   # 문 앞을 가로막고 선 것
	var spans := [[0.0, 0.1], [0.28, 0.6], [3.4, 3.6], [3.75, 3.85], [5.6, 6.1]]
	if t > 0.6 and t < 5.6: stamp(c, "figure_1", 0, Vector2(120.0, 135.0) + Vector2(0.0, 0.0 if t < 3.5 else 2.0))
	if _flicker(c, spans, Rect2(0, 0, 201, 279)) and played < 1: played = 1;game.play("creak", -10.0, 0.7)
func _room(c: Canvas) -> void:
	var on := edge(9.0, 0.8)
	match room:
		0:   # 주차장: 아무도 없는 차에 불이 들어온다
			var lit := 1.0 if (t > 0.5 and t < 0.62) or t > 0.9 else 0.0
			if t > 8.2: lit = 0.0
			var x := 158.0 - smoothstep(3.0, 7.0, t) * 14.0
			for i in 2:
				for r in 5: c.draw_circle(Vector2(x + i * 17.0, 166.0).round(), 9.0 - r * 1.8, Color(1.0, 0.95, 0.72, 0.16 * lit), true, -1.0, false)
				dot(c, x + i * 17.0 - 2.0, 165.0, 4.0, 3.0, Color(1.0, 0.99, 0.9, lit))
				for y in 46: dot(c, x + i * 17.0 - 2.0 - y * 0.7, 178.0 + y, 5.0 + y * 0.35 + 2.0 * noise(y + floorf(t * 5.0)), 1.0, Color(1.0, 0.93, 0.66, lit * (0.42 - y * 0.008) * (1.0 if y % 3 else 0.4)))
			if lit > 0.0 and played < 1: played = 1;game.play("creak", -12.0, 0.5)
		1:   # 수영장: 이렇게 큰 게 들어올 수가 없다
			var k := t / 9.0;stamp(c, "whale_swim", int(t * 4.0), Vector2(-176.0 + 380.0 * k if not flip else 204.0 - 380.0 * k, 316.0 + sin(t) * 5.0), Color(0.62, 0.86, 0.92, 0.80 * edge(9.0, 1.2) * calm), flip)
		2:   # 창고: 상자 틈마다 눈
			for i in 11:
				var s := t - 0.4 - i * 0.42
				if s < 0.0 or t > 7.8 - i * 0.05: continue
				var p: Vector2 = [Vector2(15, 85), Vector2(34, 101), Vector2(6, 118), Vector2(48, 88), Vector2(26, 134), Vector2(52, 118), Vector2(9, 152), Vector2(42, 150), Vector2(186, 118), Vector2(178, 140), Vector2(192, 150)][i];var shut := fposmod(s + noise(i) * 2.0, 2.6) < 0.14
				for e in 2:
					dot(c, p.x + e * 5.0, p.y + (1.0 if shut else 0.0), 3.0, 1.0 if shut else 3.0, Color("ffd84a"))
					if not shut: dot(c, p.x + e * 5.0 + 1.0, p.y + 1.0, 1.0, 2.0, Color("2a1406"))
		3:   # 호텔: 왼쪽 객실 문이 저절로 열린다
			var gap := roundf(20.0 * (smoothstep(0.6, 3.0, t) - smoothstep(7.4, 7.7, t)))
			if gap >= 1.0:
				dot(c, 24.0 - gap, 98.0, gap, 78.0, Color(0.02, 0.01, 0.02, 0.97))
				if t > 3.6 and t < 7.0 and not (t > 5.0 and t < 5.15): dot(c, 11.0, 118.0, 3.0, 2.0, Color("fff4d8"));dot(c, 17.0, 118.0, 3.0, 2.0, Color("fff4d8"));dot(c, 9.0 + sin(t) * 1.5, 128.0, 13.0, 1.0, Color(0.5, 0.06, 0.08, 0.9))
			_sound(0, 0.6, "creak", -10.0, 0.6);_sound(1, 7.5, "land", -10.0, 0.7)
		4:   # 보일러실: 화덕 안에서 눈을 뜬다
			var index := 3
			if t < 0.9: index = int(t / 0.3)
			elif t > 8.1: index = clampi(int((9.0 - t) / 0.3), 0, 2)
			elif t > 2.6 and t < 4.2: index = 5
			elif t > 4.8 and t < 5.0: index = 0
			stamp(c, "eye_fire", index, Vector2(60, 152))
		5:   # 서버실: 불빛이 모여 얼굴이 된다
			var beat := 0.75 + 0.25 * sin(t * 9.0);var ink := Color(0.35, 1.0, 0.72, on * beat);var blink := t > 4.4 and t < 4.6
			dot(c, 24.0, 98.0, 44.0, 44.0, Color(0.0, 0.03, 0.05, 0.85 * on))
			for i in 2:
				for n in (5 if blink else 25):
					var x := n % 5;var y := 2 if blink else n / 5
					dot(c, 29.0 + i * 20.0 + x * 3.0, 106.0 + y * 3.0, 2.0, 2.0, Color(0.9, 1.0, 1.0, on) if not blink and y == 2 and x == 2 + int(roundf(sin(t * 1.4))) else ink)
			for x in 11: dot(c, 30.0 + x * 3.0, 126.0 + roundf(4.0 * sin(PI * x / 10.0)) + (1.0 if noise(x + floorf(t * 12.0)) > 0.8 else 0.0), 2.0, 2.0, ink)
func dispose() -> void:
	for c in [back, front]:
		if is_instance_valid(c): c.secrets = null
	game = null
