extends "res://addons/reservoir/spot_secrets.gd"
# 낚시터마다 늘 움직이는 연출과 자주 짧게 지나가는 연출. 드물게 나오는 고래·괴물(spot_secrets.gd)과 따로 돈다.
# 보기만 하는 연출이라 낚시·보상·확률·저장은 건드리지 않고 난수도 따로 쓴다. 그림은 automation/spot_art/moments.py가 만든다.
# [길이, 들어와서 처음 나올 때까지, 쉬는 시간 최소, 최대(초)]. 밤에만·낮에만 나오는 것은 _choose()에서 고른다
const MOMENTS := {
	0: {"leap": [7.0, 8.0, 24.0, 46.0]},
	1: {"climb": [9.0, 6.0, 18.0, 36.0]},
	2: {"dolphins": [8.5, 7.0, 24.0, 44.0], "fireworks": [17.0, 5.0, 20.0, 36.0]},
	3: {"bolt": [0.9, 6.0, 12.0, 26.0]},
	4: {"school": [13.0, 4.0, 10.0, 24.0]},
	5: {"meteor": [2.2, 4.0, 6.0, 14.0]},
}
var mid: Canvas       # 땅 그림 바로 위(물낯 반짝임보다 아래라 물에 함께 비친다)
var clock := 0.0
var lit: Sprite2D     # 타일 바다: 물빛이 일렁이는 벽과 기둥
var floats: Array = []   # 심해 사무실: 물에 떠다니는 것들 [그림, 비친 그림, 자리]
func stage(m, index: int, back_parent: Node, mid_parent: Node, front_parent: Node) -> void:
	setup(m, index, back_parent, front_parent);mid = _canvas(mid_parent, "ShowMid", false);back.name = "ShowBack";front.name = "ShowFront"
	front.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED;wait = _first()
	if spot == 2: _add_lit()
	elif spot == 4: _add_floats()
func canvases() -> Array: return [back, mid, front]
func _first() -> float: return MOMENTS[spot].values()[0][1]
func stop() -> void:
	var rest: Array = MOMENTS[spot][now];now = "";wait = rng.randf_range(rest[2], rest[3])
func _choose() -> String:
	var night := Times.weight(hour, 3) > 0.9
	var list: Array = MOMENTS[spot].keys().filter(func(k): return k != "fireworks" or night)
	if night and spot == 2 and last != "fireworks": return "fireworks"   # 밤에는 불꽃놀이부터, 그다음 번갈아
	return list[rng.randi() % list.size()]
func update_show(dt: float, h: float, shown: bool, quiet: bool) -> void:
	if not shown or game.scene != "fish":
		now = "";wait = _first();return
	hour = h;clock += dt;calm = move_toward(calm, 0.0 if busy() else 1.0, dt * 1.6)
	if now != "":
		t += dt
		if now == "bolt" and t >= 0.7 and t - dt < 0.7 and not busy(): game.audio_feedback.sound(game, "thunder", -25.0, rng.randf_range(0.75, 0.95))   # 번쩍인 뒤에 멀리서 울린다
		if t >= float(MOMENTS[spot][now][0]): stop()
	elif not quiet and not busy():
		wait -= dt
		if wait <= 0.0: play(_choose())
	_redraw()
func speck(c: Canvas, x: float, y: float, w: float, h: float, color: Color) -> void:   # 배경 도트 크기의 점. 움직임은 폰 픽셀로 잇는다
	c.draw_rect(Rect2(snappedf(x, 0.25), snappedf(y, 0.25), maxf(1.0, roundf(w)) * 0.75, maxf(1.0, roundf(h)) * 0.75), color)
## 잠깐 반짝이는 십자 빛. 자리마다 박자가 다르다
func glint(c: Canvas, at: Vector2, seed: float, ink: Color, every := 4.6) -> void:
	var beat := clock / (every * (0.75 + 0.5 * noise(seed))) + noise(seed + 9.0);var life := (beat - floorf(beat)) * every / 0.7
	if life > 1.0: return
	var k := sin(life * PI);var arm := roundf(k * (2.0 + 2.0 * noise(seed + floorf(beat))))
	speck(c, at.x, at.y, 1.0, 1.0, Color(1, 1, 1, k))
	for q in int(arm): for way in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]: speck(c, at.x + way.x * (q + 1) * 0.75, at.y + way.y * (q + 1) * 0.75, 1.0, 1.0, Color(ink, k * (1.0 - q / (arm + 1.0))))
func haze(c: Canvas, at: Vector2, size: Vector2, color: Color) -> void: c.draw_texture_rect(game.environment.glow, Rect2(at - size * 0.5, size), false, color)
## 나뭇잎·꽃잎이 바람 없이 살랑살랑 떨어진다. box = 떨어지기 시작하는 띠, fall = 떨어지는 거리
func flutter(c: Canvas, key: String, count: int, box: Rect2, fall: float, frames: int, from: int) -> void:
	for i in count:
		var span := 9.0 + 5.0 * noise(i + 40.0);var beat := clock / span + noise(i * 1.9 + 3.0);var k := floorf(beat);var u := beat - k;var swing := sin(u * 15.0 + i * 2.0)
		if noise(k * 1.3 + i) < 0.35: continue      # 끊이지 않되 늘 같은 수는 아니게
		var p := box.position + box.size * Vector2(noise(i * 2.7 + k), noise(i * 4.1 + k)) + Vector2(swing * 8.0 + u * 16.0, u * fall + absf(swing) * 3.0)
		stamp(c, key, from + int((swing * 0.5 + 0.5) * (frames - 0.01)), p, Color(tint(), clampf(minf(u * 10.0, (1.0 - u) * 6.0), 0.0, 1.0)))
func ramp(from: float, till: float, up: float, down: float) -> float: return clampf((t - from) / up, 0.0, 1.0) * clampf((till - t) / down, 0.0, 1.0)
func bobber_x() -> float: return (front.get_global_transform().affine_inverse() * (game.get_global_transform() * Vector2(float(game.LX), 0.0))).x if game.get_viewport() == front.get_viewport() else (front.get_global_transform().affine_inverse() * Vector2(float(game.LX) + game.ox, 0.0)).x

func draw_on(c: Canvas) -> void:
	match spot:
		0: _reservoir(c)
		1: _valley(c)
		2: _tile(c)
		3: _rift(c)
		4: if c == front: _office(c)
		5: _space(c)
# 낚시꾼 앞을 스치는 것. 게임 화면 칸(270칸)에 그린다
func near(_m) -> void: pass

# ── 저수지: 댐 물과 물안개, 지는 잎, 뛰어오르는 물고기
const BAYS := [208.0, 233.33, 246.0]   # 물이 쏟아지는 수문 가운데
const LEAPS := [[0.4, 232.0, 296.0, -1.0, 1], [2.1, 196.0, 304.0, -1.0, 0], [3.3, 172.0, 288.0, 1.0, 4], [4.8, 250.0, 312.0, -1.0, 2]]   # [뛰는 때, 가로, 물낯 줄, 방향, 어종]
func _reservoir(c: Canvas) -> void:
	if c == mid:
		for i in BAYS.size(): stamp(c, "spill", int(clock * 14.0) + i * 3, Vector2(BAYS[i] - 12.0, 217.0), tint())
		for i in 5: haze(c, Vector2(204.0 + i * 13.0 + sin(clock * 0.37 + i * 1.7) * 7.0, 259.0 + sin(clock * 0.53 + i) * 2.0), Vector2(44, 15), Color(foam(), 0.15 + 0.05 * sin(clock * 0.8 + i * 2.0)))   # 댐 아래 물안개
	elif c == front:
		flutter(c, "leaf", 6, Rect2(6, 150, 92, 46), 176.0, 6, 0)
		for i in 7:   # 벌레가 앉았다 뜨거나 물고기가 건드린 자리
			var span := 3.4 + 2.2 * noise(i);var beat := clock / span + noise(i + 2.0);var k := floorf(beat);var life := (beat - k) * span / 0.8;var p := Vector2(142.0 + noise(i * 2.0 + k) * 124.0, 262.0 + noise(i * 3.3 + k) * 60.0)
			if life < 1.0: stamp(c, "ring", int(life * 6.0), p, Color(foam(), 0.55 * (1.0 - life) * (0.5 + (p.y - 262.0) / 90.0)))
		for i in 26: glint(c, Vector2(140.0 + noise(i * 1.7) * 128.0, 268.0 + noise(i * 2.9) * 60.0), i, foam(), 3.6)
		if now == "leap":
			for one in LEAPS: _leap(c, t - one[0], Vector2(one[1], one[2]), one[3], one[4], 15.0 + (one[2] - 280.0) * 0.20)
## 물고기 한 마리가 물을 튀기며 뛰어올랐다가 몸을 뒤집으며 들어간다
func _leap(c: Canvas, s: float, foot: Vector2, dir: float, sp: int, wide: float) -> void:
	var fly := 0.85
	if s < 0.0 or s > fly + 1.0: return
	splash(c, foot.x, foot.y, s, 0.28);splash(c, foot.x + dir * 26.0, foot.y, s - fly, 0.34)
	for q in [[0.0, 0.0], [fly, 26.0]]:
		var since: float = s - q[0]
		if since > 0.0 and since < 0.9: stamp(c, "ring", int(since / 0.9 * 6.0), foot + Vector2(dir * q[1] - 5.25, -4.0), Color(foam(), 0.9 - since))
	if s > fly: return
	var u := s / fly;var used: Rect2i = game.fish_used[sp];var size := Vector2(wide, wide * used.size.y / used.size.x);var p := foot + Vector2(dir * 26.0 * u, -96.0 * u * (1.0 - u) + size.y * 0.3);var way := Vector2(26.0, -96.0 * (1.0 - 2.0 * u))
	c.draw_set_transform((p * 4.0).round() * 0.25, way.angle() * dir if dir > 0 else -way.angle(), Vector2(dir, 1.0));c.draw_texture_rect_region(game.fish_tex[sp], Rect2(-size * 0.5, size), Rect2(used), tint());c.draw_set_transform(Vector2.ZERO)

# ── 계곡: 하늘로 떠오르는 물방울, 거슬러 오르는 물고기, 밤 풍등
const LANTERNS := [[52.0, 0], [150.0, 0], [88.0, 0], [196.0, 0], [226.0, 0], [154.0, 0], [74.0, 0], [186.0, 0], [250.0, 0], [118.0, 0], [240.0, 0], [100.0, 0], [184.0, 1], [252.0, 1], [197.0, 1], [236.0, 1], [226.0, 1], [268.0, 1]]   # [풍등이 떠오르는 가로 자리, 가까운지]
func _valley(c: Canvas) -> void:
	var dark := Times.weight(hour, 3)
	if c != front and dark > 0.02:   # 밤: 먼 풍등은 절벽 뒤에서, 가까운 풍등은 물안개 속에서 떠오른다
		for i in LANTERNS.size():
			var near_one: bool = LANTERNS[i][1] == 1
			if near_one != (c == mid): continue
			var life := fposmod(clock / (46.0 if near_one else 60.0) + noise(i * 2.3), 1.0);var half := Vector2(6.75, 9.0) if near_one else Vector2(3.75, 5.25)
			var p := Vector2(LANTERNS[i][0] + sin(clock * 0.31 + i * 1.9) * 7.0 + life * 14.0, lerpf(334.0, -24.0, life));var seen := dark * (clampf((330.0 - p.y) / 34.0, 0.0, 1.0) if near_one else 1.0)
			c.draw_texture_rect(game.environment.glow, Rect2(p - half * 4.0, half * 8.0), false, Color(1.0, 0.62, 0.24, 0.26 * seen))
			stamp(c, "lantern" if near_one else "lantern_far", int(clock * 5.0) + i, p - half, Color(1, 1, 1, seen))
	if c == front:
		var bobber := bobber_x()
		for i in 38:   # 물기둥 둘레의 물이 방울져 떠오른다
			var beat := clock * (0.085 + 0.075 * noise(i)) + noise(i + 4.0);var k := floorf(beat);var life := beat - k;var side := -1.0 if i % 2 else 1.0
			var reach := 15.0 + 66.0 * pow(noise(i * 1.3 + k), 1.5);var x := 211.0 + side * lerpf(reach, 11.0 + reach * 0.30, life) + sin(clock * 1.7 + i) * 2.0;var size := int(noise(i * 2.1 + k * 0.7) * 3.99)
			if life < 0.07 and absf(x - bobber) > 13.0: stamp(c, "ring", 5 - int(life / 0.07 * 4.0), Vector2(x - 5.25, 333.0), Color(foam(), 0.7))
			stamp(c, "drop", size, Vector2(x - 4.5, 332.0 - 172.0 * pow(life, 1.5)), Color(tint(), clampf(minf(life * 16.0, (1.0 - life) * 5.0), 0.0, 0.92)), false, 337.0)
		for i in 6: haze(c, Vector2(178.0 + i * 13.0 + sin(clock * 0.31 + i * 1.9) * 8.0, 326.0 + sin(clock * 0.47 + i) * 3.0), Vector2(56, 26), Color(foam(), 0.15 + 0.05 * sin(clock * 0.7 + i * 1.3)))
		flutter(c, "leaf", 7, Rect2(36, 126, 96, 60), 188.0, 6, 6)
		if now == "climb":   # 물고기들이 물기둥을 타고 하늘로 오른다
			for i in 7:
				var u := (t - 0.3 - i * 0.62) / 3.6
				if u < 0.0 or u > 1.0: continue
				var sp: int = [8, 9, 11, 13, 10, 12, 14][i];var used: Rect2i = game.fish_used[sp];var wide := 12.0 + 4.0 * noise(i);var size := Vector2(wide, wide * used.size.y / used.size.x);var rise := u * u * (3.0 - 2.0 * u);var p := Vector2(211.0 + sin(clock * 3.0 + i * 2.0) * 5.0, lerpf(336.0, 182.0, rise))
				if i == 0 or u > 0.02: splash(c, p.x, 336.0, u * 3.6 - 0.05, 0.22)
				for q in 5: speck(c, p.x + sin(clock * 5.0 + q * 2.0 + i) * 3.0, p.y + 6.0 + q * 4.0, 1.0, 2.0, Color(foam(), 0.8 - q * 0.15))
				c.draw_set_transform((p * 4.0).round() * 0.25, -PI * 0.5 + sin(clock * 11.0 + i) * 0.22);c.draw_texture_rect_region(game.fish_tex[sp], Rect2(-size * 0.5, size), Rect2(used), Color(tint(), clampf(minf(u * 9.0, (1.0 - u) * 7.0), 0.0, 1.0)));c.draw_set_transform(Vector2.ZERO)

# ── 타일 바다: 물빛, 돌고래, 밤 불꽃놀이
func _add_lit() -> void:
	lit = Sprite2D.new();lit.name = "WaterLight";lit.centered = false;lit.texture = load("res://art/bg/spots/2_lit.png");lit.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST;lit.position = Vector2(0, 60);lit.scale = Vector2.ONE * 0.75
	var mat := ShaderMaterial.new();mat.shader = load("res://addons/reservoir/spot_caustic.gdshader");mat.set_shader_parameter("sheet", sheet("caustic"));lit.material = mat;mid.add_child(lit)
func _tile(c: Canvas) -> void:
	if c == mid:
		(lit.material as ShaderMaterial).set_shader_parameter("clock", clock);(lit.material as ShaderMaterial).set_shader_parameter("glow", Times.pick(hour, [Color(1.0, 0.84, 0.76, 0.44), Color(0.86, 1.0, 0.94, 0.62), Color(1.0, 0.76, 0.52, 0.52), Color(0.50, 0.76, 1.0, 0.34)]))
	if c == front:   # 바다 위 햇살 조각과 기둥에서 지는 꽃잎
		for i in 44: glint(c, Vector2(152.0 + noise(i * 1.7) * 118.0, 283.0 + noise(i * 2.9) * 42.0), i, foam(), 2.9)
		flutter(c, "petal", 7, Rect2(8, 122, 118, 30), 196.0, 6, 6)
	if c == mid: pass
	elif now == "fireworks": _fireworks(c)
	elif now == "dolphins" and c == front:
		var dir := -1.0 if flip else 1.0
		for i in 3:
			var row := 296.0 + i * 5.0;var beat := (t - 0.3 - i * 0.55) / 1.75;var k := floorf(beat);var u := beat - k
			if beat < 0.0 or k > 3.0: continue
			var x := (165.0 if not flip else 268.0) + dir * (beat * 30.0 - i * 8.0);var up := 23.0 * 4.0 * (u / 0.62) * (1.0 - u / 0.62)
			if x < 150.0 or x > 282.0: continue
			if u < 0.62: stamp(c, "dolphin", int(u / 0.62 * 8.0), Vector2(x - 18.75, row - up - 13.0), Color(tint(), 1.0), flip, row)
			for q in [[k, 0.03], [k, 0.60], [k - 1.0, 0.60]]:   # 솟을 때와 들어갈 때의 물보라
				var since: float = (beat - q[0] - q[1]) * 1.75
				if q[0] >= 0.0 and since > 0.0 and since < 1.1: splash(c, x - dir * since * 17.0, row, since, 0.30)
const SHOTS := [[0.6, 226.0, 142.0, 0], [2.3, 190.0, 122.0, 1], [3.9, 244.0, 168.0, 2], [5.5, 206.0, 150.0, 0], [6.2, 168.0, 172.0, 1], [8.4, 232.0, 124.0, 2], [10.0, 186.0, 158.0, 0], [11.4, 248.0, 138.0, 1], [12.2, 210.0, 170.0, 2], [12.8, 176.0, 130.0, 0]]   # [쏘는 때, 가로, 터지는 높이, 색]
const SPARK := [Color("ffd45a"), Color("ff9484"), Color("86f2c8")]
func _fireworks(c: Canvas) -> void:   # 마을 뒤에서 쏘아 올린다. 하늘 그림 바로 앞이라 건물과 기둥에 가려진다
	for shot in SHOTS:
		var s: float = t - shot[0];var at := Vector2(shot[1], shot[2]);var ink: Color = SPARK[shot[3]]
		if s < 0.0 or s > 2.6: continue
		if s < 0.9:   # 꼬리를 끌며 오르는 불씨
			var k := 1.0 - pow(1.0 - s / 0.9, 2.0)
			if c == back:
				for q in 9: speck(c, at.x + sin((k - q * 0.02) * 9.0) * 1.4, lerpf(262.0, at.y, k) + q * 2.2, 1.0, 2.0, Color(ink.lerp(Color.WHITE, 0.5), (1.0 - q / 9.0) * 0.9))
			continue
		var frame := int((s - 0.9) / 0.11)
		if c == back and frame < 14: stamp(c, "burst_%d" % shot[3], frame, at - Vector2(49.5, 45.0))
		elif c == front:   # 바다에 비친 빛
			for q in 12:
				var bright := clampf(1.4 - (s - 0.9), 0.0, 1.0) * (1.0 - q / 12.0) * 0.55;var half := 3.0 + 9.0 * noise(q + floorf(clock * 9.0) + shot[0])
				if at.x - half > 150.0: speck(c, at.x - half, 281.0 + q * 3.6, half * 2.67, 1.0, Color(ink, bright))

# ── 균열 해역: 빨려 드는 빛 조각, 번개
const STREAMS := [[Vector2(26, 272), Vector2(8, 214), Vector2(48, 214), Vector2(76, 171)], [Vector2(92, 268), Vector2(132, 232), Vector2(74, 212), Vector2(106, 152)], [Vector2(154, 274), Vector2(108, 240), Vector2(176, 206), Vector2(134, 136)], [Vector2(212, 262), Vector2(248, 224), Vector2(168, 196), Vector2(158, 122)], [Vector2(262, 258), Vector2(226, 216), Vector2(214, 158), Vector2(176, 112)]]   # 수정밭에서 하늘 균열로 이어지는 빛의 물길(굽은 길의 네 점)
const STRIKES := [Vector2(101, 158), Vector2(165, 128), Vector2(149, 141)]   # 번개가 나오는 자리(그림의 뿌리)
const CRYSTALS := [Vector2(221.5, 81), Vector2(230, 86), Vector2(241.7, 92), Vector2(188, 96), Vector2(201.5, 96), Vector2(253.7, 96), Vector2(41, 234), Vector2(63, 231), Vector2(68, 239), Vector2(8.7, 243), Vector2(50, 242), Vector2(80.5, 250), Vector2(121.7, 265), Vector2(141, 262), Vector2(151.7, 268), Vector2(199, 254), Vector2(246, 241), Vector2(252, 240), Vector2(263.7, 245)]
const LAMP := Vector2(239, 189)   # 기운 등대의 등불
func _rift(c: Canvas) -> void:
	if c != mid: return
	for i in CRYSTALS.size(): glint(c, CRYSTALS[i], i, [Color("a8f4ff"), Color("ffb4f0"), Color("d8c4ff")][i % 3], 4.2)
	var dim := 0.16 + 0.40 * (Times.weight(hour, 3) + 0.6 * Times.weight(hour, 2));var turn := clock * 0.55
	for side in 2:   # 등대 불빛이 천천히 돌며 안개를 훑는다
		var a := turn + side * PI;var reach := cos(a) * 190.0;var near_by := 0.5 + 0.5 * sin(a);var wide := 5.0 + 20.0 * absf(cos(a)) + 7.0 * near_by
		if absf(reach) > 8.0: c.draw_polygon(PackedVector2Array([LAMP + Vector2(0, -1.2), LAMP + Vector2(reach, -wide - 14.0), LAMP + Vector2(reach, wide - 14.0), LAMP + Vector2(0, 1.2)]), PackedColorArray([Color(1.0, 0.95, 0.78, dim * (0.55 + 0.45 * near_by)), Color(1.0, 0.95, 0.78, 0.0), Color(1.0, 0.95, 0.78, 0.0), Color(1.0, 0.95, 0.78, dim * (0.55 + 0.45 * near_by))]))
	haze(c, LAMP, Vector2(26, 20) * (0.8 + 0.5 * maxf(0.0, sin(turn)) + 0.5 * maxf(0.0, -sin(turn))), Color(1.0, 0.94, 0.74, 0.35 + dim))
	for lane in STREAMS.size():
		var way: Array = STREAMS[lane]
		for i in 24:
			var life := fposmod(clock * 0.085 + i / 24.0 + 0.03 * noise(i + lane * 31.0), 1.0);var u := life * life * (3.0 - 2.0 * life) * 0.6 + life * 0.4;var spin := clock * 1.6 + u * 13.0 + i * 2.4
			var p: Vector2 = (way[0] as Vector2).bezier_interpolate(way[1], way[2], way[3], u) + Vector2(cos(spin), sin(spin) * 0.6) * (1.0 - u) * (3.0 + 9.0 * noise(i * 1.7 + lane))
			var seen := Color(1, 1, 1, clampf(minf(life * 8.0, (1.0 - life) * 10.0), 0.0, 1.0));var ink := (i + lane) % 2
			if i % 4 == 0: stamp(c, "shard", posmod(int(clock * 7.0) + i, 6) + ink * 6, p - Vector2(3.0, 3.75), seen)
			else: stamp(c, "mote", [1, 2, 0, 1, 1, 2, 1][i % 7] + ink * 4, p - Vector2(3.375, 3.375), seen)
	if now == "bolt":
		var which := int(played_shape);var stage := 0 if t < 0.10 or (t > 0.20 and t < 0.30) else 1 if t < 0.45 else 2
		stamp(c, "bolt", which * 3 + stage, STRIKES[which] - Vector2(33.75, 3.0), Color(1, 1, 1, calm * clampf((0.9 - t) * 3.0, 0.0, 1.0)))
var played_shape := 0

# ── 심해 사무실: 출렁이는 오리와 상자, 천장 물방울
const AFLOAT := [Rect2(33, 2, 26, 10), Rect2(73, 20, 17, 8), Rect2(109, 5, 21, 9), Rect2(5, 39, 22, 9), Rect2(131, 64, 19, 8), Rect2(132, 9, 32, 21), Rect2(84, 42, 37, 18), Rect2(25, 68, 24, 10)]   # 떠다니는 그림 안의 자리(도트): 종이 다섯, 오리, 상자, 튜브
const DRIPS := [Vector2(150, 398), Vector2(212, 377), Vector2(246, 418), Vector2(268, 392), Vector2(190, 424)]
func _add_floats() -> void:
	for i in AFLOAT.size():
		var one := [];var tall := i >= 5
		for flipped in ([true, false] if tall else [false]):   # 물에 비친 모습을 먼저 깐다
			var node := Times.sprite(4, "float");node.region_enabled = true;node.region_rect = AFLOAT[i];node.scale = Vector2(0.75, -0.75 if flipped else 0.75);front.add_child(node);one.append(node)
			if flipped: node.modulate = Color(0.55, 0.80, 0.80, 0.34)
		floats.append(one)
const CLOCK := Vector2(125.6, 199.5)   # 벽시계 가운데
const SCREENS := [Rect2(163.5, 312.5, 13, 11), Rect2(191.25, 312.5, 13, 11), Rect2(245.25, 308.75, 13.5, 11), Rect2(279.25, 308.75, 13.5, 11)]
func _hand(c: Canvas, turn: float, long: float, ink: Color) -> void:
	for q in int(long / 0.75) + 1: speck(c, CLOCK.x - 0.375 + sin(turn * TAU) * q * 0.75, CLOCK.y - 0.375 - cos(turn * TAU) * q * 0.75, 1.0, 1.0, ink)
func _desk(c: Canvas) -> void:   # 살아 있는 사무실: 시계, 모니터, 새는 물, 먼지
	var face := Times.pick(hour, [Color("dcf6e4"), Color("fdfee6"), Color("fedb8e"), Color("c4beac")]);var ink := Color("2a2230");var seconds := clock * 0.5
	c.draw_rect(Rect2(123.75, 189.75, 3.75, 11.25), face)
	_hand(c, fposmod(hour, 12.0) / 12.0, 4.2, ink);_hand(c, fposmod(hour, 1.0), 6.6, ink);_hand(c, (floorf(seconds) + minf(1.0, fposmod(seconds, 1.0) * 6.0)) / 60.0, 7.0, Color("d8442e"));speck(c, CLOCK.x - 0.75, CLOCK.y - 0.75, 2.0, 2.0, ink)
	for i in SCREENS.size():   # 글이 흘러 올라가는 초록 화면
		var box: Rect2 = SCREENS[i];var roll := clock * (0.7 + 0.3 * noise(i)) + i * 3.0
		c.draw_rect(box, Color(0.07, 0.16, 0.13, 0.92))
		for row in 5:
			var n := floorf(roll) + row;var y := box.position.y + (row - fposmod(roll, 1.0)) * 2.5 + 0.75
			if y > box.position.y and y < box.end.y - 1.0: speck(c, box.position.x + 1.0, y, 3.0 + floorf(noise(n * 1.7 + i) * 11.0) * (1.0 if row < 4 else fposmod(roll, 1.0)), 1.0, Color(0.42, 1.0, 0.62, 0.85))
		haze(c, box.get_center(), box.size * 2.6, Color(0.35, 1.0, 0.6, 0.07 + 0.03 * sin(clock * 9.0 + i * 2.0)))
	for i in 11: speck(c, 147.6 + (i % 3) * 1.1, 311.0 + fposmod(clock * 44.0 + i * 3.1 + (i % 3) * 7.0, 32.0), 1.0, 3.0, Color(foam(), 0.75))      # 창틀에서 흘러내리는 물
	for i in 22:   # 불빛 속을 떠도는 먼지
		var p := Vector2(28.0 + fposmod(noise(i) * 280.0 + clock * (1.2 + noise(i + 5.0) * 2.0), 280.0), 186.0 + noise(i * 2.3) * 170.0 + sin(clock * 0.45 + i * 1.7) * 7.0);speck(c, p.x, p.y, 1.0, 1.0, Color(1.0, 0.97, 0.80, 0.42 * maxf(0.0, sin(clock * 0.6 + i * 2.1))))
func _office(c: Canvas) -> void:
	_desk(c)
	if now == "school":   # 창밖을 지나는 물고기 떼. 앞의 큰 물고기를 작은 물고기들이 따라간다
		var water: Color = Times.pick(hour, [Color(0.86, 0.90, 1.0), Color.WHITE, Color(1.0, 0.88, 0.80), Color(0.52, 0.66, 0.92)])
		for i in 30:
			var lead := i < 5;var back_by := i * 11.0 if lead else 16.0 + 92.0 * noise(i * 1.3);var way := t * 26.0 - back_by - 14.0
			var x := 138.0 + way if flip else 312.0 - way;var y := 264.0 + sin(way * 0.028 + 0.6) * 12.0 + (noise(i * 2.7) - 0.5) * (18.0 if lead else 46.0) + sin(clock * 1.9 + i) * 1.5   # 블라인드 줄보다 아래로만
			through_window(c, "minnow", int(clock * (7.0 if lead else 10.0) + i) % 4 + (8 if lead else (i % 3 % 2) * 4), Vector2(x, y), water, flip)
	for i in floats.size():
		var rect: Rect2 = AFLOAT[i];var bob := roundf(sin(clock * (2.1 + 0.35 * (i % 3)) + i * 1.7) * (1.0 if i >= 5 else 0.6));var drift := roundf(sin(clock * (0.19 + 0.03 * i) + i * 2.0) * [5.0, 4.0, 5.0, 6.0, 5.0, 9.0, 4.0, 6.0][i % 8])
		var at := Vector2(138.0, 366.0) + (rect.position + Vector2(drift, bob)) * 0.75;var nodes: Array = floats[i];nodes[-1].position = at
		if nodes.size() > 1: nodes[0].position = at + Vector2(0.0, (rect.size.y * 2.0 - 3.0 - bob * 2.0) * 0.75)
		for n in nodes: Times.apply(n, hour)
	for i in DRIPS.size():   # 천장에서 떨어져 고리를 그리는 물방울
		var period := 3.1 + 1.3 * noise(i);var s := fposmod(clock + noise(i + 3.0) * period, period);var to: Vector2 = DRIPS[i];var y := 88.0 + 520.0 * s * s
		if y < to.y: speck(c, to.x, y, 1.0, 2.0 + minf(3.0, s * 4.0), Color(foam(), 0.9))
		else:
			var after := s - sqrt((to.y - 88.0) / 520.0)
			for wave in 2:
				var frame := int((after - wave * 0.22) / 0.09)
				if frame >= 0 and frame < 6: stamp(c, "ring", frame, to - Vector2(5.25, 4.5), Color(foam(), 0.85 - wave * 0.35))

# ── 우주 바다: 행성 고리를 도는 빛 알갱이, 별똥별
const RING_AT := Vector2(196, 214)
const PRISMS := [Vector2(131.7, 298), Vector2(148.5, 288), Vector2(162, 303), Vector2(179, 310), Vector2(293, 294), Vector2(297, 293), Vector2(102, 312)]
const BEACONS := [Vector2(41.3, 228.8), Vector2(233.8, 272.3), Vector2(280.2, 291.5)]
func _space(c: Canvas) -> void:
	if c == back:
		if now == "meteor":   # 큰 것 하나와 뒤따르는 작은 것 둘
			for i in 3:
				var since: float = t - [0.0, 0.32, 0.62][i]
				if since > 0.0 and since < 1.5: stamp(c, "meteor", (0 if flip else 1) + (2 if i > 0 else 0), start_at + [Vector2.ZERO, Vector2(34, 30), Vector2(-16, -6)][i] + Vector2(-0.894, 0.447) * (150.0 - i * 12.0) * since - Vector2(6.75, 40.5), Color(1, 1, 1, clampf(minf(since * 6.0, (1.5 - since) * 2.2), 0.0, 1.0)))
	elif c == mid:
		for i in PRISMS.size(): glint(c, PRISMS[i], i, [Color("a8f4ff"), Color("ffb4f0"), Color("d8c4ff")][i % 3], 4.0)
		for i in BEACONS.size():   # 로켓과 기지의 경고등
			var on := pow(maxf(0.0, sin(clock * 2.1 + i * 2.1)), 3.0);haze(c, BEACONS[i], Vector2(20, 20), Color(1.0, 0.30, 0.22, 0.85 * on));speck(c, BEACONS[i].x - 0.75, BEACONS[i].y - 0.75, 2.0, 2.0, Color(1.0, 0.75, 0.66, on))
		for i in 16:   # 반쪽 달에서 떨어져 나와 고리로 흘러가는 돌 조각
			var u := fposmod(clock * 0.017 * (0.7 + 0.6 * noise(i)) + noise(i * 1.7), 1.0);var p := Vector2(80.0, 188.0).lerp(Vector2(122.0, 214.0), u) + Vector2(sin(clock * 0.4 + i) * 2.0, (noise(i * 2.9) - 0.5) * 34.0 * (1.0 - u * 0.4) + cos(clock * 0.5 + i * 2.0) * 1.5)
			speck(c, p.x, p.y, 1.0 + (i % 2), 1.0 + (i % 3) / 2, Color(Color("b9c6dc").lerp(Color("6f7ea6"), noise(i + 4.0)) * tint(), minf(1.0, minf(u, 1.0 - u) * 8.0)))
		for i in 9:   # 로켓 밑에서 새는 김
			var beat := clock * 0.34 + i / 9.0;var u := beat - floorf(beat);var side := -1.0 if i % 2 else 1.0;haze(c, Vector2(41.0 + side * (13.0 + 26.0 * u), 325.0 - 12.0 * u), Vector2(18, 13) * (0.5 + 1.2 * u), Color(foam(), 0.42 * (1.0 - u) * minf(1.0, u * 6.0)))
		for i in 70: _orbit(c, lerpf(1.26, 1.84, noise(i * 1.7)), noise(i) * TAU, [1, 2, 0, 1][i % 4] + (i % 3) * 4, 0.60 + 0.40 * sin(clock * (1.6 + noise(i)) + i * 2.4))
		for i in 6:   # 꼬리를 끌며 도는 큰 알갱이
			_tail(c, 1.32 + 0.092 * i, i * 1.13, TRAIL[i % 3]);_orbit(c, 1.32 + 0.092 * i, i * 1.13, 3 + (i % 3) * 4, 1.0)
const TRAIL := [Color("28a4ff"), Color("ff3f92"), Color("ffa414")]
func _orbit(c: Canvas, far: float, from: float, index: int, seen: float) -> void:   # 안쪽일수록 빨리 돌고, 행성 뒤로 돌아가면 가려진다
	var a := from + clock * 0.42 / pow(far, 1.5);var u := Vector2(cos(a) * far, sin(a) * far * 0.20);var p := Vector2(u.x * 0.9638 + u.y * 0.2667, -u.x * 0.2667 + u.y * 0.9638)
	if u.y < 0.0 and p.length() < 1.02: return
	stamp(c, "mote", index, RING_AT + p * 78.0 - Vector2(3.375, 3.375), Color(1, 1, 1, seen))
## 큰 알갱이의 꼬리. 밝은 고리 위에서도 보이게 짙은 색을 두른다
func _tail(c: Canvas, far: float, from: float, ink: Color) -> void:
	var a := from + clock * 0.42 / pow(far, 1.5);var line := PackedVector2Array();var wide := PackedColorArray();var thin := PackedColorArray()
	for q in 22:
		var b := a - q * 0.030;var u := Vector2(cos(b) * far, sin(b) * far * 0.20);var p := Vector2(u.x * 0.9638 + u.y * 0.2667, -u.x * 0.2667 + u.y * 0.9638);var k := 1.0 - q / 21.0;var seen := 0.0 if u.y < 0.0 and p.length() < 1.02 else k      # 행성 뒤로 돌아가면 가려진다
		line.append(RING_AT + p * 78.0);wide.append(Color(ink.darkened(0.25), seen * 0.7 * minf(1.0, k * 2.0)));thin.append(Color(ink.lightened(k * 0.5), seen))
	c.draw_polyline_colors(line, wide, 2.25);c.draw_polyline_colors(line, thin, 0.75)
var start_at := Vector2.ZERO
func play(which: String) -> void:
	super(which)
	if which == "bolt": played_shape = rng.randi() % 3
	elif which == "meteor": start_at = Vector2(rng.randf_range(140.0, 185.0), rng.randf_range(118.0, 142.0))   # 위쪽 창에 가리지 않는 높이
