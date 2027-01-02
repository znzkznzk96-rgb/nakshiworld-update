extends RefCounted
## 결과 카드. 물결이 재는 판을 쓸고 가면 카드가 떠오른다. 카드 창은 그 물고기가 사는 낚시터의 지금 풍경이고 물고기는 그 안에서 헤엄친다.
## 등급은 무대와 테두리, 별은 별이 와서 박히는 모습, 크기는 물고기와 창틀의 관계를 정한다. T = 카드가 나온 뒤 흐른 시간(초)
const STAGE := preload("res://addons/reservoir/catch_show/stage.gd")
const M := preload("res://addons/reservoir/catch_show/measure.gd")
const TIMES := preload("res://addons/reservoir/spot_time.gd")
const OWNERS := preload("res://addons/reservoir/catch_show/owners.gd")
const LONG := [180.0, 290.0, 400.0, 500.0, 620.0, 900.0, 1160.0]      # 크기마다 창에서 보이는 몸길이(폰 픽셀)
const HIGH := [170.0, 230.0, 290.0, 330.0, 380.0, 540.0, 700.0]
const INTRO := [0.0, 0.0, 0.0, 0.95, 1.6]      # 등급마다 카드보다 먼저 나오는 장면의 길이
const DIM := ["060c1a9e", "061430ae", "0c0420d8", "1a0a02c4", "030624e6"]
const BIG := ["4a2c14", "1c3a66", "42206a", "6a1c08", "eaf6ff"]      # 큰 글씨
const SOFT := ["7a5a38", "4a6a92", "745a94", "95592a", "9fc4ee"]      # 작은 글씨
const TOP := 70.0
const STAR_AT := 0.42

## 해구의 거대 물고기는 작은 개체도 창을 꽉 채운다
static func grand(m, tier: int) -> int: return maxi(tier, 4) if m.CATALOG.region(int(m.S.sp)) == 9 else tier
static func fit(size: Vector2, tier: int) -> float: return clampf(minf(roundf(LONG[tier] / size.x), roundf(HIGH[tier] / size.y)), 1.0, 24.0)
## 카드가 놓일 자리와 줄인 길이 [위, 창에서 줄인 칸, 글판에서 줄인 칸(받은 것이 많으면 -로 늘린다)]
static func place(show, m) -> Array:
	var rows: int = mini(5, show.rows(m).size());var need := maxf(0.0, 91.0 + 23.0 * (rows - 1) + 10.0 + (18.0 if m.S.newRec else 0.0) - 146.0)
	var area: Rect2 = show.area(m);var room := area.size.y - 24.0 - 92.0;var over := maxf(0.0, 376.0 + need - room);var cw := minf(over, 66.0 if rows < 5 else 88.0);var cp := minf(over - cw, 52.0) - need
	return [roundf(area.position.y + 24.0 - 16.0 + maxf(0.0, room - 376.0 - need) * 0.30), cw, cp]
static func bottom(show, m) -> float: var p := place(show, m);return p[0] + 396.0 - p[1] - p[2]
static func boss(m) -> bool: return int(m.S.star) == 4 and int(m.S.sp) % 20 == 19
static func intro(m) -> float: return OWNERS.LONG if boss(m) else INTRO[int(m.S.grade)]

static func draw(m, show, s: STAGE, T: float) -> void:
	var S: Dictionary = m.S;var g := int(S.grade);var tier: int = m.tier_of(S.lf);var B: float = T - intro(m);var lord := boss(m);var spot := place(show, m);var cy: float = spot[0]
	if T >= 0.20: s.box(s.BACK, Rect2(-s.edge - 20, -20, 400 + s.edge * 2, s.tall + 40), Color(0.02, 0.04, 0.09, 0.62).lerp(Color(DIM[g]), M.out((T - 0.20) / 0.4)))      # 그 전에는 재던 화면의 어둠이 남아 있다
	if lord: OWNERS.draw(m, show, s, T, cy)
	if g == 4: _night(m, show, s, S, T + (9.0 if lord else 0.0) if not lord or B > 0.0 else -1.0)
	if g == 3 and (not lord or B > 0.0): _pillar(m, show, s, S, T, cy)
	if g < 3 or lord: _wash(s, g, T if not lord else B + 0.12)
	if B < 0.0: return
	var rise := roundf((1.0 - M.pop((B - 0.10) / 0.30)) * 150.0);var c := Vector2(4, cy + rise)
	if B < 0.10: return
	var box := Rect2(c.x + 26, c.y + 46, 300, 168 - spot[1])
	_window(m, show, s, S, tier, g, box, B)
	_frame(s, g, c, spot)
	if tier >= 5 and not show.gone: s.lay(s.FISH, show.swimmer)
	_edge(s, g, c, 404.0 - spot[1] - spot[2], B)
	# 이름판과 별, 등급판, 도장
	var plate := c + Vector2(176, 46);s.pic(s.FRONT, "name", g, plate)
	var gold := int(S.star) >= 3;var ink := Color("ffd94f") if gold else Color(M.NAME_INK[g])
	if B > 0.22: m._text(m.FISH_NAME[int(S.sp)], (plate + Vector2(0, 6)) * s.DOT, 14, Color(ink, clampf((B - 0.22) / 0.12, 0.0, 1.0)), true, 142)
	_stars(m, show, s, S, c, B)
	var gq := B - 0.62
	if gq > 0.0:
		var z := 2.0 if gq < 0.05 else 1.0;var at := c + Vector2(176, 223 - spot[1]) + Vector2(0, roundf(3.0 * maxf(0.0, 1.0 - gq / 0.2) * sin(gq * 70.0)));s.pic(s.FRONT, "grade", g, at, Color(1, 1, 1, 0.6 if z > 1.0 else 1.0), false, z)
		if gq > 0.05: for side in [-1.0, 1.0]: s.play(s.WET, "ripple", gq - 0.05, 16.0, at + Vector2(side * 58.0, 18), s.dye(g))
		if fmod(B, 2.6) > 1.2: s.play(s.TOP, "twinkle", fmod(B, 2.6) - 1.2, 11.0, at + Vector2(-44 + 88 * M.noise(floorf(B / 2.6)), -10))
	_facts(m, show, s, S, g, tier, c + Vector2(26, 232 - spot[1]), 146.0 - spot[2], B)
	_sound(m, show, S, g, T, B)

# ── 재는 판을 쓸고 가는 물결
static func _wash(s: STAGE, g: int, T: float) -> void:
	if T < 0.0 or T > 0.62: return
	var up := M.out(T / 0.17) if T < 0.17 else 1.0 - smoothstep(0.0, 1.0, (T - 0.20) / 0.40);var y := roundf(s.tall + 40.0 - (s.tall * 0.86) * up);var f := floori(T * 22.0) % 8;var ink: Color = s.dye(g)
	var from := -s.edge - 20.0 - fposmod(-s.edge - 20.0 + T * 260.0, 360.0)
	while from < 380.0 + s.edge:
		s.region(s.WET, s.tex("wave"), Rect2(roundf(from), y, 360, 88), s.cell("wave", f), ink);var yy := y + 88.0
		while yy < s.tall + 20.0: s.region(s.WET, s.tex("wave_in"), Rect2(roundf(from), yy, 360, 96), s.cell("wave_in", f), ink);yy += 96.0
		from += 360.0

# ── 창: 풍경, 거품, 물고기
const WINDOWS := ["win_dark", "win_trench", "win_past", "win_next"]
static func view(m) -> String: return "win_room_%d" % maxi(0, m.environment.rooms.theme) if m.rooms.active else "win_room_1" if m.erosion.inside(m) else WINDOWS[m.CATALOG.region(int(m.S.sp)) - 8] if int(m.S.sp) >= 160 else "win_%d_%d" % [m.CATALOG.scenery(int(m.S.sp)), int(TIMES.phase(m.environment.hour()).to)]
static func _window(m, show, s: STAGE, S: Dictionary, tier: int, g: int, box: Rect2, B: float) -> void:
	var cut := 168.0 - box.size.y;var line := box.position.y + 70.0 - roundf(cut * 0.45)
	s.glass.set_shader_parameter("hole", Vector3.ZERO);s.glass.set_shader_parameter("box", Vector4(box.position.x, box.position.y, box.end.x, box.end.y))
	var scene: Texture2D = s.tex(view(m));var grain := scene.get_width() / 300.0;s.region(s.GLASS, scene, box, Rect2(0, roundf(cut * 0.45), 300, box.size.y) if grain == 1.0 else Rect2(0, cut * 0.45 * grain, 300.0 * grain, box.size.y * grain))
	for i in 11:      # 바닥에서 올라오는 거품
		var speed := 22.0 + 20.0 * M.noise(i + 2.0);var way := box.end.y + 8.0 - line;var q := fposmod(B * speed + M.noise(i) * way, way);var p := Vector2(box.position.x + 14 + 272 * M.noise(i * 1.9), box.end.y + 6 - q) + Vector2(roundf(sin(B * 2.2 + i) * 2.0), 0)
		s.pic(s.GLASS, "pop" if i % 5 == 0 else "drops", 0 if i % 5 == 0 else i % 3 + 1, p, Color(0.80, 1.05, 1.25, 0.70))
	if show.gone: return
	var sp := int(S.sp);var size: Vector2 = s.size_of(m, sp);var k := fit(size, grand(m, tier));var rig = show.swim
	var lap := fmod(B + 2.6, 5.2);var back := smoothstep(0.0, 1.0, lap / 4.4);var rush := smoothstep(0.0, 1.0, (lap - 4.4) / 0.8)      # 물살에 천천히 밀리다가 꼬리를 세게 쳐서 앞으로 나온다
	var drift := (1.0 - 2.0 * back + 2.0 * rush) * (15.0 if tier < 5 else 7.0);var sway := sin(B * 1.7) * 3.0 + sin(B * 2.9) * 1.2;var dart := exp(-pow((lap - 4.75) / 0.34, 2.0))
	rig.step(show.dt, {"head": cos(B * 1.7) * 0.07 + 0.02, "rate": 8.0, "face": 1.0, "turn": 9.0, "coil": 0.0, "snap": 150.0, "damp": 15.0, "neck": 0.0, "wave": 0.17 + 0.22 * dart, "beat": 1.25 + 2.6 * dart, "reach": 0.85, "flick": 0.46 + 0.5 * dart, "lag": 0.15})
	var water := box.end.y - line;var c := Vector2(box.get_center().x + drift, clampf(line + water * 0.52, box.position.y + 30.0, box.end.y - size.y * k / 6.0 - 4.0) if tier < 5 else box.get_center().y + 8.0) + Vector2(0, sway)
	var one: Array = s.mesh(m, sp, rig, c, k, B)
	var glint: float = [0.0, 0.62, 0.45, 0.85, 0.8][g]
	if glint > 0.0: s.gleam(one, fposmod(B * 0.62 - 0.55, 2.1), glint)
	if tier < 5:
		s.shade(s.GLASS, one, Vector2(0, box.end.y - 7 - c.y), Color(0, 0.03, 0.10, 0.34), 0.16, c.y);s.lay(s.GLASS, one)
	else: s.shade(s.GLASS, one, Vector2(5, 7), Color(0, 0.02, 0.08, 0.40))
	show.swimmer = one;show.swim_at = c
static func _frame(s: STAGE, g: int, c: Vector2, spot: Array) -> void:
	var t: Texture2D = s.tex("card_%d" % g);var y := c.y
	for row in [[0, TOP], [70, 120 - spot[1]], [190, 50], [240, 106 - maxf(0.0, spot[2])], [262, maxf(0.0, -spot[2])], [346, 58]]: s.region(s.FISH, t, Rect2(c.x, y, 352, row[1]), Rect2(0, row[0], 352, row[1]));y += row[1]

# ── 등급마다 테두리에서 벌어지는 일
static func _edge(s: STAGE, g: int, c: Vector2, high: float, B: float) -> void:
	var r := Rect2(c.x + 12, c.y + 16, 328, high - 28)
	match g:
		0:      # 물에서 막 건진 나무틀: 물방울이 맺혔다 떨어진다
			for i in 9:
				var life := 1.5 + M.noise(i + 1.0);var q := fposmod(B + M.noise(i) * life, life) / life;var x := r.position.x + 8 + 312 * M.noise(i * 3.1 + floorf((B + M.noise(i) * life) / life));var y := r.end.y - 3 if i % 3 else r.position.y + 14
				if q < 0.55: s.drop(s.WET, clampi(floori(q * 6.0), 0, 3), Vector2(x, y + q * 5.0))
				else: var f := (q - 0.55) / 0.45;s.drop(s.WET, 3, Vector2(x, y + 3.0 + 150.0 * f * f), 0, 1.0 - f)
		1:      # 물결이 테두리를 돈다
			for i in (2 if B < 2.6 else 1) if B > 0.48 else 0: _lap(s, r, fposmod(B * 330.0 + i * (r.size.x + r.size.y), 2.0 * (r.size.x + r.size.y)), 1)
		2:      # 모서리에서 수정이 자란다
			var f := clampi(floori((B - 0.30) * 15.0), -1, 9)
			if f >= 0:
				for i in 4:
					var right := i % 2 == 1;var low := i > 1;var cell: Rect2 = s.cell("grow", mini(f, 3) if low else f);var p := Vector2(r.end.x + 22 - 144 if right else r.position.x - 22, r.end.y + 34 - 144 if low else r.position.y - 22)      # 아래쪽은 글씨를 가리지 않게 작게
					s.region(s.FRONT, s.tex("grow"), Rect2(p, Vector2(144, 144)), Rect2(cell.position, Vector2(-144 if right else 144, -144 if low else 144)))
					var beat := B * 0.8 + i * 0.7;s.play(s.TOP, "twinkle", fmod(beat, 1.7) * 1.4, 9.0, p + Vector2(72, 72) + Vector2(-34 if right else 34, -34 if low else 34) * (0.4 + 0.9 * M.noise(floorf(beat / 1.7) + i)))
		3, 4:
			for i in 7:
				var beat := B * 0.9 + M.noise(i) * 2.0;var n := floorf(beat / 2.0);var a := M.noise(n * 3.7 + i) * 2.0 * (r.size.x + r.size.y);s.play(s.TOP, "twinkle", fmod(beat, 2.0), 9.0, _round(r, a)[0])
			if g == 4: for i in 2: _lap(s, r, fposmod(B * 170.0 + i * (r.size.x + r.size.y), 2.0 * (r.size.x + r.size.y)), 4)
## 둘레를 a칸 돌았을 때의 자리와 방향(위 왼쪽에서 시계 방향)
static func _round(r: Rect2, a: float) -> Array:
	if a < r.size.x: return [r.position + Vector2(a, 0), 0.0]
	a -= r.size.x
	if a < r.size.y: return [Vector2(r.end.x, r.position.y + a), PI * 0.5]
	a -= r.size.y
	if a < r.size.x: return [Vector2(r.end.x - a, r.end.y), PI]
	return [Vector2(r.position.x, r.end.y - (a - r.size.x)), -PI * 0.5]
static func _lap(s: STAGE, r: Rect2, a: float, row: int) -> void:
	var round_ := 2.0 * (r.size.x + r.size.y);var here := _round(r, a);var f := posmod(floori(a / 14.0), 6);var out := Vector2(0, -15).rotated(here[1])
	s.spun(s.WET, "lap", f, (here[0] + out).round(), here[1], Vector2.ONE, s.dye(row))
	for i in 12:      # 지나간 자리에 남는 물방울
		var back := 26.0 + i * 15.0;var was := _round(r, fposmod(a - back, round_));var lift := Vector2(0, -4.0 - 9.0 * M.noise(i + floorf(a / 60.0))).rotated(was[1]);s.drop(s.WET, clampi(3 - i / 4, 0, 3), was[0] + lift + Vector2(0, i * i * 0.10), row, 1.0 - i / 12.0)

# ── 전설: 시간이 느려지고, 금빛 물기둥에서 뛰어오른다
static func _pillar(m, show, s: STAGE, S: Dictionary, T: float, cy: float) -> void:
	var grow := M.out(T / 0.42);var sink := smoothstep(0.0, 1.0, (T - 0.95) / 0.55);var head: float = lerpf(s.tall + 60.0, cy + 250.0, grow) + sink * s.tall * 0.9;var f := floori(T * 15.0)
	if head < s.tall + 40.0:
		for side in [-1.0, 1.0]: if T < 1.0: for i in 9: var q := fmod(T * 1.1 + M.noise(i + side) * 0.9, 0.9);s.drop(s.WET_BACK, 4 - i % 3, Vector2(180 + side * (40 + 150 * q * (0.4 + M.noise(i * 2.0))), head + 30 - 260 * q + 330 * q * q), 3)
		var y := head + 116.0
		while y < s.tall + 20.0: s.region(s.WET_BACK, s.tex("column"), Rect2(114, y, 132, 96), s.cell("column", f % 8), s.dye(3));y += 96.0
		s.region(s.WET_BACK, s.tex("plume"), Rect2(50, head, 260, 150), s.cell("plume", f % 8), s.dye(3))
	if T > 0.95:      # 물기둥이 가라앉은 자리에 금빛 물결이 남는다
		var y := roundf(s.tall - 132.0 * M.out((T - 0.95) / 0.7) + sin(T * 1.6) * 4.0);var from := -s.edge - 20.0 - fposmod(T * 34.0, 360.0)
		while from < 380.0 + s.edge:
			s.region(s.WET_BACK, s.tex("wave"), Rect2(roundf(from), y, 360, 88), s.cell("wave", floori(T * 9.0) % 8), s.dye(3, 0.85));s.region(s.WET_BACK, s.tex("wave_in"), Rect2(roundf(from), y + 88, 360, 96), s.cell("wave_in", floori(T * 9.0) % 8), s.dye(3, 0.85));from += 360.0
	for i in 24:      # 떠오르는 금빛 물방울
		var life := 1.6 + M.noise(i + 3.0);var q := fposmod(T + M.noise(i) * life, life) / life;s.drop(s.WET_BACK, i % 3, Vector2(8 + 344 * M.noise(i * 1.7) + sin(T * 2.0 + i) * 4.0, s.tall * (0.95 - 0.8 * q)), 3, sin(q * PI) * minf(1.0, T * 3.0))
	if T < 1.30:
		var sp := int(S.sp);var size: Vector2 = s.size_of(m, sp);var k := fit(size, grand(m, mini(m.tier_of(S.lf), 4)));var u := clampf((T - 0.26) / 0.70, 0.0, 1.0);var land := clampf((T - 0.96) / 0.30, 0.0, 1.0)
		if u > 0.0 and land < 1.0:
			var top := cy + 128.0;var at := Vector2(180, lerpf(head + 90.0, top, sin(u * PI * 0.5)) + 40.0 * land)
			show.swim.step(show.dt, {"head": -1.05 * (1.0 - u) - 0.15, "rate": 12.0, "face": 1.0, "turn": 6.0, "coil": 1.25 * sin(T * 8.5) * (1.0 - u * 0.5), "snap": 260.0, "damp": 18.0, "neck": 0.0, "wave": 0.12, "beat": 1.2, "reach": 0.8, "flick": 0.35, "lag": 0.10})
			var one: Array = s.mesh(m, sp, show.swim, at, k, T, Color(1.0, 0.92, 0.72, 1.0 - land));s.gleam(one, 1.25 - u * 1.4, 1.3, 0.14)
			for i in 3: s.shade(s.BACK, one, Vector2(0, 16.0 + i * 15.0) * (1.0 - u * 0.6), Color(1.0, 0.72, 0.20, 0.30 - i * 0.08))
			s.lay(s.FISH, one)
			for i in 12: var q := fmod(u * 1.4 + M.noise(i) * 1.0, 1.0);s.drop(s.WET, 3 - i % 3, at + Vector2((M.noise(i + 5.0) - 0.5) * size.x * k / 3.0, 12.0 + 90.0 * q * q), 3, 1.0 - q)

# ── 신화: 밤하늘에 별자리가 이어져 물고기가 된다
static func _night(m, show, s: STAGE, S: Dictionary, T: float) -> void:
	if T < 0.0: return
	var on := M.out(T / 0.5)
	for i in 70:
		var p := Vector2(-s.edge + (360 + 2 * s.edge) * M.noise(i * 1.31), s.tall * 0.92 * M.noise(i * 2.17));var a := (0.35 + 0.65 * absf(sin(T * (0.8 + M.noise(i)) + i))) * on
		if i % 9 == 0: s.pic(s.BACK, "twinkle", 1 + int(T * 3.0 + i) % 3, p, Color(0.75, 0.92, 1.0, a))
		else: s.box(s.BACK, Rect2(p.round(), Vector2(1, 1) * (2 if i % 4 == 0 else 1)), Color(0.80, 0.92, 1.0, a))
	var from := -s.edge - 20.0 - fposmod(T * 9.0, 360.0)      # 오로라 휘장
	while from < 380.0 + s.edge: s.region(s.WET_BACK, s.tex("aurora"), Rect2(roundf(from), roundf(96.0 + sin(T * 0.8) * 5.0), 360, 150), s.cell("aurora", floori(T * 7.0) % 8), s.dye(4, on * 0.95));from += 360.0
	if T > 1.9: return
	var pts: PackedVector2Array = show.outline(m, int(S.sp));var spot := place(show, m);var size: Vector2 = s.size_of(m, int(S.sp));var k := maxf(2.0, fit(size, 4));var c := Vector2(180, spot[0] + 140.0);var n := pts.size();var fade := 1.0 - clampf((T - 1.55) / 0.35, 0.0, 1.0);var run := clampf((T - 0.18) / 0.95, 0.0, 1.0) * n
	var at := func(i: int) -> Vector2: return c + (pts[i % n] - Vector2(0.5, 0.5)) * size * k / 3.0
	for i in n:
		if run < i: break
		var a: Vector2 = at.call(i);var b: Vector2 = at.call(i + 1);var part := clampf(run - i, 0.0, 1.0);var steps := maxi(1, int(a.distance_to(b) / 4.0))
		for j in steps: if j / float(steps) <= part: s.box(s.BACK, Rect2(a.lerp(b, j / float(steps)).round(), Vector2(2, 2)), Color(0.62, 0.90, 1.0, 0.75 * fade))
	for i in n:
		var born := T - 0.18 - 0.95 * i / n
		if born > 0.0: s.pic(s.TOP, "twinkle", mini(floori(born * 14.0), 2 + int(T * 5.0 + i) % 2), at.call(i), Color(0.82, 0.96, 1.0, fade))
	var show_up := clampf((T - 1.10) / 0.42, 0.0, 1.0)
	if show_up > 0.0 and T < 1.72:
		show.swim.step(show.dt, {"head": 0.0, "rate": 10.0, "face": 1.0, "turn": 30.0, "coil": 0.0, "snap": 150.0, "damp": 15.0, "neck": 0.0, "wave": 0.14, "beat": 1.0, "reach": 0.85, "flick": 0.3, "lag": 0.15})
		var one: Array = s.mesh(m, int(S.sp), show.swim, c - Vector2(size.x * k / 3.0 * 0.07, 0) * -1.0, k, T, Color(0.55 + 0.45 * show_up, 0.80 + 0.2 * show_up, 1.0, show_up * (1.0 - clampf((T - 1.60) / 0.12, 0.0, 1.0))));s.gleam(one, 1.2 - 1.5 * show_up, 1.6, 0.16);s.lay(s.FISH, one)

# ── 별: 수에 따라 오는 길이 다르다
static func slot(c: Vector2, i: int, n: int) -> Vector2:
	var u := i - (n - 1) * 0.5;return c + Vector2(176.0 + u * 43.0, 6.0 + u * u * 2.6)
static func _stars(m, show, s: STAGE, S: Dictionary, c: Vector2, B: float) -> void:
	var n := int(S.star) + 1;var look := n - 1
	for i in n:
		var home := slot(c, i, n);var t: float = B - STAR_AT - i * [0.0, 0.16, 0.10, 0.13, 0.11][look];var there := 0.0
		if t <= 0.0: continue
		match n:
			1:      # 물방울이 톡 터지며 하나
				s.play(s.WET, "pop", t, 17.0, home + Vector2(0, roundf(maxf(0.0, 0.29 - t) * 160.0)), s.dye(int(S.grade)));there = t - 0.27
				if show.cue("pop", t - 0.26): show.snd(m, "pop", -3.0)
			2:      # 물수제비처럼 통통
				var fly := 0.46;there = t - fly
				if t < fly:
					var u: float = t / fly;var hop := absf(sin(u * PI * 2.5)) * lerpf(64.0, 20.0, u);s.pic(s.TOP, "star", look, Vector2(lerpf(-30.0, home.x, u), home.y + 6.0 * (1.0 - u) - hop).round())
				for j in 2: var when := fly * (0.4 + 0.4 * j);s.play(s.WET, "ripple", t - when, 18.0, Vector2(lerpf(-30.0, home.x, 0.4 + 0.4 * j), home.y + 16.0), s.dye(int(S.grade)));if show.cue("skip%d%d" % [i, j], t - when): show.snd(m, "skip", -4.0 - i * 2.0, 0.95 + 0.12 * j + 0.05 * i)
			3:
				there = _strung(s, S, c, home, i, n, B)
				if show.cue("reel", t): show.snd(m, "reel", -2.0)
			4:      # 별똥별
				var fly := 0.24;there = t - fly
				if show.cue("meteor%d" % i, t): show.snd(m, "meteor", -6.0, 0.92 + 0.06 * i)
				if t < fly: var u: float = t / fly;s.pic(s.TOP, "meteor", floori(t * 24.0) % 4, home + Vector2(lerpf(-330.0, -42.0, u), lerpf(-215.0, -26.0, u)))
			5: there = t - 0.12
		if there > 0.0:
			var z := 2.0 if there < 0.045 else 1.0;var bob := roundf(sin(B * 2.4 + i * 0.8) * 1.0)
			s.pic(s.TOP, "star", look, home + Vector2(0, bob), Color.WHITE, false, z);s.play(s.TOP, "twinkle", there, 16.0, home)
			if n >= 4: s.play(s.WET, "ripple", there, 17.0, home + Vector2(0, 12), s.dye(3))
			var again := fmod(B * 0.9 + i * 0.31, 2.4);if n >= 3 and there > 0.5: s.play(s.TOP, "twinkle", again, 10.0, home + Vector2(8, -8))
			if show.cue("star%d" % i, there): show.snd(m, "star", -4.0, 0.90 + 0.08 * i);m.buzz([14])
## 별 셋이 낚싯줄에 꿰여 올라와 제자리로 흩어진다
static func _strung(s: STAGE, S: Dictionary, c: Vector2, home: Vector2, i: int, n: int, B: float) -> float:
	var t := B - STAR_AT;var lift := 0.42;var let := 0.46 + i * 0.09;var y := lerpf(330.0, 42.0, M.out(t / lift));var on := c + Vector2(176.0 + sin(t * 17.0) * 5.0 * maxf(0.0, 1.0 - t / 0.5), y + i * 33.0)
	if i == 0 and t < 1.0:
		var away := smoothstep(0.0, 1.0, (t - 0.70) / 0.28) * (c.y + 160.0);var foot := y + n * 33.0 - away;s.box(s.FRONT, Rect2(c.x + 176, -10, 1, c.y + foot + 10), Color(0.95, 0.97, 1.0, 0.95));s.pic(s.TOP, "hook", 0, c + Vector2(172, foot + 4))
		for j in 8: var q := t - 0.05 * j;if q > 0.0 and q < 0.6: s.drop(s.WET, 2 + j % 2, c + Vector2(176 + (M.noise(j) - 0.5) * 60.0, y + 90.0 - 40.0 * M.noise(j + 2.0)) + Vector2(0, 300.0 * q * q), int(S.grade), 1.0 - q / 0.6)
	if t < let: s.pic(s.TOP, "star", n - 1, on.round());return 0.0
	var u := clampf((t - let) / 0.20, 0.0, 1.0)
	if u < 1.0: s.pic(s.TOP, "star", n - 1, (on.lerp(home, u) - Vector2(0, sin(u * PI) * 26.0)).round());return 0.0
	return t - let - 0.20

# ── 글판: 길이, 무게, 크기표, 성격, 받은 것, 솜씨 도장
static func _facts(m, show, s: STAGE, S: Dictionary, g: int, tier: int, at: Vector2, high: float, B: float) -> void:
	var a := clampf((B - 0.40) / 0.15, 0.0, 1.0)
	if a <= 0.0: return
	var big := Color(BIG[g], a);var soft := Color(SOFT[g], a);var D: float = s.DOT;var x := at.x * D
	var ranked: bool = S.get("rank", "") != "" and not S.get("tutFish", false);var wide := 152.0 if ranked else 205.0
	var y := (at.y + 40.0) * D;var one: String = "%.1fcm" % S.len;var two: String = m._wtxt(S.weight)
	m.text_items.append([m.fonts[3], Vector2(x + 12, y + 2), one, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, big, 1.4]);var w1: float = m.fonts[3].get_string_size(one, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * 1.4
	s.pic(s.FRONT, "tag", tier, Vector2((x + 18 + w1) / D + 35.0, at.y + 34.0), Color(1, 1, 1, a))
	m._text(two, Vector2(x + 12, y + 19), 12, big);m._text("%s · %s" % [S.get("persona", "평범함"), S.get("judge", "GREAT")], Vector2(x + 18 + m._text_w(two, 12), y + 19), 10, soft, false, wide - 6.0 - m._text_w(two, 12))
	var list: Array = show.rows(m);var line := y + 38.0
	var step := clampf((high - 101.0 - (18.0 if S.newRec else 0.0)) / maxf(1.0, mini(5, list.size()) - 1.0), 17.5, 23.0) * D      # 낮은 화면에서는 줄 사이를 좁힌다
	if list.is_empty():
		var row: Array = m.catch_counts.get(m.fish_key(int(S.sp)), [0, 0, 0, 0, 0]);var sum := 0
		for v in row: sum += int(v)
		m._text("지금까지 %d마리" % sum, Vector2(x + 12, line), 10, soft, false, wide);m._text("최대어 %.1fcm" % maxf(float(S.len), float(S.get("prevRec", 0.0))), Vector2(x + 12, line + step - 1.0), 10, soft, false, wide)
	var nth := 0
	for i in mini(list.size(), 5): for row in list[i]:
		var q := (B - 1.05 - nth * 0.15) / 0.18;nth += 1
		if q <= 0.0: continue
		var on := M.pop(q);var p := Vector2(x + 12 + float(row[2]) - (1.0 - on) * 26.0, line - 11.0 + i * step);var pic: Texture2D = show.icon(m, row[0]);var size := Vector2(13, 13) * Vector2(pic.get_size()) / maxf(pic.get_width(), pic.get_height())
		m._ui_texture_rect(pic, Rect2(p + (Vector2(14, 14) - size) * 0.5, size));m._text(row[1], p + Vector2(17, 11), 10, big, false, wide - 17.0);s.play(s.TOP, "twinkle", q * 0.18, 15.0, (p + Vector2(7, 7)) / D)
		if show.cue("gift%d" % nth, q): show.snd(m, "gift", -5.0, 0.90 + nth * 0.06)
	if ranked:
		var q := B - 0.95
		if q > 0.0:
			var z := 3.0 if q < 0.04 else 2.0 if q < 0.09 else 1.0;var c := at + Vector2(262, 60);s.pic(s.FRONT, "seal", {"S": 0, "A": 1, "B": 2, "C": 3}[S.rank], c, Color(1, 1, 1, 0.5 if z > 1.0 else 1.0), false, z)
			if q > 0.09:
				for j in 6: s.play(s.TOP, "twinkle", q - 0.09 - 0.02 * j, 17.0, c + Vector2(cos(j * 1.05 + 0.5) * 40.0, sin(j * 1.05 + 0.5) * 34.0 - 8.0))
				m._text("솜씨", Vector2(c.x * D, (at.y + 110.0) * D), 9, soft, true, 60)
				if int(S.get("rankGold", 0)) > 0:
					var t2: String = "+" + preload("res://addons/reservoir/market_ui.gd").short(int(S.rankGold));var w: float = m._text_w(t2, 11) + 13.0;var gx: float = minf(c.x * D - w * 0.5, (at.x + 297.0) * D - w);var gy := (at.y + 126.0) * D
					m._ui_texture_rect(m.icons["coin_s"], Rect2(gx, gy - 10.0, 11, 11));m._text(t2, Vector2(gx + 13.0, gy), 11, Color("ffe07a") if g == 4 else Color("b0520c"), false, 60)
	if S.newRec:
		var q := (B - 1.15) / 0.24
		if q > 0.0: _ribbon(s, Vector2(180, at.y + high + 10.0), M.out(q), B - 1.15)
static func _ribbon(s: STAGE, c: Vector2, open: float, t: float) -> void:
	var half := roundf(110.0 * open);var cell: Rect2 = s.cell("ribbon", 0)
	s.region(s.FRONT, s.tex("ribbon"), Rect2(c.x - half, c.y - 24, half * 2.0, 48), Rect2(cell.position.x + 110 - half, cell.position.y, half * 2.0, 48))
	for side in [-1.0, 1.0]: if open < 1.0: s.pic(s.TOP, "roll", 0, Vector2(c.x + side * half, c.y))
	if open >= 1.0: s.play(s.TOP, "twinkle", fmod(t, 1.9), 11.0, c + Vector2(-90 + 180 * M.noise(floorf(t / 1.9)), -8))

static func _sound(m, show, S: Dictionary, g: int, T: float, B: float) -> void:
	var lord := boss(m)
	if (g < 3 or lord) and show.cue("wash", T if not lord else B + 0.12): show.snd(m, "wash", -3.0, [1.0, 1.06, 0.92, 1.0, 1.0][g])
	if g >= 3 and not lord and show.cue("intro", T): show.snd(m, "pillar" if g == 3 else "night", -2.0);m.buzz([60, 40, 160] if g == 3 else [30, 60, 30, 60, 200])
	if g == 2 and show.cue("grow", B - 0.30): show.snd(m, "crystal", -4.0)
	if show.cue("grade", B - 0.62): show.snd(m, "plate", -3.0, [0.9, 1.0, 1.06, 1.12, 1.2][g]);m.buzz([[20], [30], [40, 30, 40], [70, 40, 90], [90, 40, 90, 40, 160]][g])
	if S.get("rank", "") != "" and not S.get("tutFish", false) and show.cue("seal", B - 0.97): show.snd(m, "seal", -3.0);m.buzz([25])
	if S.newRec and show.cue("ribbon", B - 1.15): show.snd(m, "ribbon", -3.0);m.buzz([40, 40, 40, 40, 160])
