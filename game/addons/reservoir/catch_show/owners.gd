extends RefCounted
## ★5 낚시터 주인 여섯 마리의 등장 장면. 결과 카드보다 먼저 나오고, 누르면 카드로 넘어간다. t = 장면이 시작된 뒤 흐른 시간(초)
const STAGE := preload("res://addons/reservoir/catch_show/stage.gd")
const M := preload("res://addons/reservoir/catch_show/measure.gd")
const LONG := 2.15
const GLOW := ["7fd4ff", "ff7a5a", "5ff0dc", "a8d8ff", "ffe07a", "e0a0ff"]

static func draw(m, show, s: STAGE, t: float, cy: float) -> void:
	var sp := int(m.S.sp);var who: int = m.CATALOG.scenery(sp);var fade := 1.0 - smoothstep(0.0, 1.0, (t - LONG) / 0.3)
	if fade <= 0.0: return
	var size: Vector2 = s.size_of(m, sp);var k := maxf(1.0, roundf(810.0 / size.x));var c := Vector2(180, cy + 176.0)
	s.box(s.BACK, Rect2(-s.edge - 20, -20, 400 + s.edge * 2, s.tall + 40), Color(Color(["061430", "050c1c", "031a22", "04081a", "010204", "05030e"][who]), 0.94 * fade))
	match who:
		0: _gate(m, show, s, sp, k, c, t, fade)
		1: _behind(m, show, s, sp, k, c, t, fade)
		2: _glass(m, show, s, sp, k, c, t, fade)
		3: _storm(m, show, s, sp, k, c, t, fade)
		4: _lure(m, show, s, sp, k, c, t, fade)
		5: _abyss(m, show, s, sp, k, c, t, fade)
	var on := clampf((t - 1.42) / 0.16, 0.0, 1.0) * (1.0 - clampf((t - LONG + 0.22) / 0.10, 0.0, 1.0))
	if on > 0.0 and t < LONG:
		var y := (c.y + size.y * k / 6.0 + 58.0) * s.DOT;var push := (1.0 - M.out((t - 1.42) / 0.25)) * 26.0
		m._text("%d번 낚시터의 주인" % (who + 1), Vector2(135.0 - push, y), 12, Color(Color(GLOW[who]), on), true, 220, true);m._outline_text(m.FISH_NAME[sp], Vector2(135.0 + push, y + 28.0), Color(1, 1, 1, on), Color(Color("0a0a18"), on), 1.5)

static func _pose(show, w: Dictionary) -> void:
	var all := {"head": 0.0, "rate": 14.0, "face": 1.0, "turn": 9.0, "coil": 0.0, "snap": 240.0, "damp": 17.0, "neck": 0.0, "wave": 0.22, "beat": 1.8, "reach": 0.85, "flick": 0.5, "lag": 0.12}
	all.merge(w, true);show.swim.step(show.dt, all)
static func _flash(s: STAGE, t: float, at: float, ink := Color.WHITE, power := 0.85) -> void:
	var q := t - at
	if q > 0.0 and q < 0.16: s.box(s.TOP, Rect2(-s.edge - 20, -20, 400 + s.edge * 2, s.tall + 40), Color(ink, power * (1.0 - q / 0.16)))
static func _tiles(s: STAGE, layer: int, name: String, x0: float, x1: float, y0: float, y1: float, t: float, fps: float, ink: Color) -> void:
	var c := s.cell(name, posmod(floori(t * fps), s.count(name)));var y := y0
	while y < y1:
		var x := x0;var h := minf(c.size.y, y1 - y)
		while x < x1: var w := minf(c.size.x, x1 - x);s.region(layer, s.tex(name), Rect2(x, y, w, h), Rect2(c.position, Vector2(w, h)), ink);x += c.size.x
		y += c.size.y

## 청룡잉어: 폭포를 거슬러 올라 번개를 맞고 용이 된다
static func _gate(m, show, s: STAGE, sp: int, k: float, c: Vector2, t: float, fade: float) -> void:
	var top := c.y - 230.0;var pour := s.tall * M.out(t / 0.35)
	_tiles(s, s.WET_BACK, "fall", 88.0, 272.0, top + 40.0, minf(s.tall + 20.0, top + 40.0 + pour), t, 16.0, s.dye(1, fade))
	for i in 7: s.pic(s.FISH if i > 3 else s.BACK, "cloud", i % 3, Vector2(24 + i * 54 + sin(t * 1.3 + i) * 5.0, top + 26 + (i * 37) % 34), Color(1, 1, 1, fade * clampf(t * 6.0, 0.0, 1.0)), i % 2 == 0)
	var x := 0.0
	while x < 720.0: s.region(s.WET, s.tex("mist"), Rect2(-s.edge - 20 + x, s.tall - 86.0, 360, 60), s.cell("mist", floori(t * 13.0) % 8), s.dye(1, fade));x += 360.0
	var up := clampf((t - 0.18) / 0.92, 0.0, 1.0);var turn := smoothstep(0.0, 1.0, (t - 1.12) / 0.20);var small := maxf(1.0, k - 3.0)
	var at := Vector2(180.0 + sin(t * 9.0) * 9.0 * (1.0 - turn), lerpf(s.tall + 120.0, c.y - 40.0, 1.0 - pow(1.0 - up, 1.6))).lerp(c, turn)
	_pose(show, {"head": -PI * 0.5 * (1.0 - turn), "rate": 40.0 if t < 0.2 else 16.0, "wave": lerpf(0.62, 0.20, turn), "beat": lerpf(5.6, 1.6, turn), "flick": 0.9, "coil": 0.5 * sin(t * 13.0) * (1.0 - turn)})
	var z := small if t < 1.14 else k;var one: Array = s.mesh(m, sp, show.swim, at, z, t, Color(1, 1, 1, fade))
	if t > 1.10: s.gleam(one, 1.3 - (t - 1.14) * 2.2, 1.8, 0.16)
	s.shade(s.FISH, one, Vector2(5, 8), Color(0.0, 0.05, 0.18, 0.45 * fade));s.lay(s.FISH, one)
	if up < 1.0:      # 몸이 물살을 가른다
		for i in 16: var q := fposmod(t * 2.4 + M.noise(i), 1.0);var side := -1.0 if i % 2 else 1.0;s.drop(s.WET, 4 - i % 3, at + Vector2(side * (14.0 + 62.0 * q), -30.0 + 70.0 * q + 70.0 * q * q), 1, 1.0 - q)
	for i in 3:
		var when: float = [1.06, 1.14, 1.30][i];if t > when and t < when + 0.13: s.foot(s.WET, "bolt", i, Vector2(180 + [0, -86, 92][i], top + 250), s.dye(7))
	_flash(s, t, 1.12);_flash(s, t, 1.30, Color("bfe4ff"), 0.45)
	if show.cue("boss1", t - 0.02): show.snd(m, "pillar", -3.0, 0.85)
	if show.cue("boss2", t - 1.06): show.snd(m, "thunder", -1.0, 1.1);m.buzz([120, 40, 200])

## 배후의 산천어: 폭포 뒤를 지나는 그림자, 붉은 눈빛, 물막을 찢고 나온다
static func _behind(m, show, s: STAGE, sp: int, k: float, c: Vector2, t: float, fade: float) -> void:
	var tear := M.out((t - 1.16) / 0.26);var gap := 118.0 * tear;var mid := 180.0
	_tiles(s, s.WET_BACK, "fall", -s.edge - 80.0 - gap, mid - gap, -20.0, s.tall + 20.0, t, 17.0, s.dye(0, fade));_tiles(s, s.WET_BACK, "fall", mid + gap, 460.0 + s.edge + gap, -20.0, s.tall + 20.0, t, 17.0, s.dye(0, fade))
	s.box(s.FISH, Rect2(-s.edge - 20, -20, 400 + s.edge * 2, s.tall + 40), Color(0.01, 0.04, 0.14, 0.55 * (1.0 - tear) * fade))
	var one: Array
	if t < 1.16:      # 뒤에서 지나간다: 왼쪽으로 갔다가 돌아온다
		var u := t / 1.16;var x := lerpf(470.0, -110.0, smoothstep(0.0, 0.52, u)) if u < 0.52 else lerpf(-110.0, 180.0, smoothstep(0.58, 1.0, u));_pose(show, {"face": -1.0 if u < 0.54 else 1.0, "turn": 60.0, "wave": 0.34, "beat": 3.0, "flick": 0.8})
		one = s.mesh(m, sp, show.swim, Vector2(x, c.y + sin(t * 5.0) * 7.0), k, t);s.shade(s.FISH, one, Vector2.ZERO, Color(0.0, 0.02, 0.07, 0.72));s.shade(s.FISH, one, Vector2(0, 6), Color(0.0, 0.02, 0.07, 0.30))
		if u > 0.86: for i in 2: var eye: Vector2 = (one[2].pts[0] as Vector2).lerp(one[2].pts[2], 0.9) + Vector2(0, -6.0);s.box(s.TOP, Rect2((eye + Vector2(-3 - i * 2, -1 + i)).round(), Vector2(8 + i * 4 - i * i, 3 - i)), Color(1.0, 0.30, 0.16, [0.95, 0.5][i]));s.play(s.TOP, "twinkle", t - 1.0, 12.0, eye, Color(1.0, 0.45, 0.35))
	else:
		_pose(show, {"wave": 0.30, "beat": 3.2, "coil": 1.1 * exp(-(t - 1.16) * 5.0) * sin(t * 26.0)});one = s.mesh(m, sp, show.swim, c, k, t, Color(1, 1, 1, fade));s.gleam(one, 1.2 - (t - 1.16) * 1.9, 1.2, 0.16);s.lay(s.FISH, one)
		for side in [-1.0, 1.0]: for i in 3: s.play(s.WET, "land", t - 1.16 - i * 0.05, 19.0, Vector2(180 + side * (50 + i * 62), c.y + 30 + i * 66), s.dye(0, fade), side < 0.0, 1.0, true)
		for i in 34: var q := t - 1.16;var a := M.noise(i) * TAU;var v := Vector2(cos(a), sin(a) * 0.8) * (150.0 + 260.0 * M.noise(i + 3.0));if q < 0.7: s.drop(s.WET, 4 - i % 3, c + v * q + Vector2(0, 300.0 * q * q), 0, 1.0 - q / 0.7)
	_flash(s, t, 1.16, Color("dff4ff"), 0.7)
	if show.cue("boss1", t - 0.02): show.snd(m, "wash", -5.0, 0.72)
	if show.cue("boss2", t - 1.0): show.snd(m, "lens", -5.0, 0.72)
	if show.cue("boss3", t - 1.16): show.snd(m, "slap_l", -1.0, 0.8);show.snd(m, "crack", -7.0, 1.2);m.buzz([140, 40, 160])

## 심청유리 실러캔스: 유리 조각이 날아와 물고기 모양으로 맞춰진다
static func _glass(m, show, s: STAGE, sp: int, k: float, c: Vector2, t: float, fade: float) -> void:
	var pts: PackedVector2Array = show.outline(m, sp);var size: Vector2 = s.size_of(m, sp) * k / 3.0;var fuse := 1.12;var n := 92
	for i in 26: var q := fposmod(t * 0.35 + M.noise(i), 1.0);s.pic(s.BACK, "shard", i % 8, Vector2(360.0 * M.noise(i * 1.9), s.tall * (1.0 - q)), Color(0.3, 0.9, 0.95, 0.32 * sin(q * PI) * fade), i % 2 == 0)
	if t < fuse + 0.10:
		for i in n:
			var u := M.noise(i * 1.37);var j := int(u * 8.0) % 8;var a: Vector2 = pts[j % pts.size()];var b: Vector2 = pts[(pts.size() - 1 - j) % pts.size()];var spot := c + (Vector2(a.x, lerpf(a.y, b.y, M.noise(i * 2.11))) + Vector2((M.noise(i * 3.3) - 0.5) * 0.10, 0) - Vector2(0.5, 0.5)) * size
			var born := 0.62 * M.noise(i * 0.77);var f := M.out((t - born) / 0.42)
			if t < born: continue
			var ang := M.noise(i * 5.1) * TAU;var from := spot + Vector2(cos(ang), sin(ang)) * (240.0 + 160.0 * M.noise(i));var p := from.lerp(spot, f);s.pic(s.TOP, "shard", (i + int((1.0 - f) * 9.0)) % 8, p, Color(1, 1, 1, minf(1.0, f * 2.0)), i % 2 == 0, 2.0 if i % 3 == 0 else 1.0)
	if t > fuse:
		_pose(show, {"wave": 0.12, "beat": 1.0, "flick": 0.3});var one: Array = s.mesh(m, sp, show.swim, c, k, t, Color(1, 1, 1, fade));s.gleam(one, (t - fuse) * 1.7 - 0.2, 2.0, 0.10);s.shade(s.FISH, one, Vector2(6, 9), Color(0, 0.05, 0.10, 0.5 * fade));s.lay(s.FISH, one)
		for i in 44: var q := t - fuse;var a := M.noise(i * 1.7) * TAU;var v := Vector2(cos(a), sin(a)) * (120.0 + 260.0 * M.noise(i + 4.0));if q < 0.62: s.pic(s.TOP, "shard", (i + int(q * 20.0)) % 8, c + v * q + Vector2(0, 240.0 * q * q), Color(1, 1, 1, 1.0 - q / 0.62), i % 2 == 0)
	_flash(s, t, fuse, Color("c8fff4"), 0.8)
	if show.cue("boss1", t - fuse + 0.98): show.snd(m, "glass", -2.0)
	if show.cue("fuse", t - fuse): m.buzz([40, 30, 120])

## 폭풍다랑어: 번개가 칠 때마다 가까워지는 그림자
static func _storm(m, show, s: STAGE, sp: int, k: float, c: Vector2, t: float, fade: float) -> void:
	for i in 7: s.pic(s.BACK, "cloud", i % 3, Vector2(10 + i * 58 - fposmod(t * 40.0 + i * 11.0, 60.0), 150 + (i * 41) % 40), Color(1, 1, 1, fade), i % 2 == 0)
	for i in 70: var fallen := fposmod(M.noise(i) + t * (1.9 + M.noise(i + 1.0)), 1.0);var p := Vector2(-s.edge - 30 + (430 + 2 * s.edge) * M.noise(i * 1.3) - fallen * 110.0 + 60.0, 150.0 + (s.tall - 150.0) * fallen);for j in 4: s.box(s.TOP, Rect2((p + Vector2(j * -1.6, j * 5.0)).round(), Vector2(1, 5)), Color(0.62, 0.80, 1.0, 0.42 * fade))
	for row in 2:
		var y := roundf(s.tall - 250.0 + row * 86.0 + sin(t * (2.6 + row) + row) * 12.0);var from := -s.edge - 20.0 - fposmod(t * (120.0 + row * 90.0), 360.0)
		while from < 380.0 + s.edge:
			var layer: int = s.WET_BACK if row == 0 else s.WET;s.region(layer, s.tex("wave"), Rect2(roundf(from), y, 360, 88), s.cell("wave", floori(t * 13.0) % 8), s.dye(6, fade));s.region(layer, s.tex("wave_in"), Rect2(roundf(from), y + 88, 360, 96), s.cell("wave_in", floori(t * 13.0) % 8), s.dye(6, fade));if row == 1: s.region(layer, s.tex("wave_in"), Rect2(roundf(from), y + 184, 360, 96), s.cell("wave_in", floori(t * 13.0) % 8), s.dye(6, fade))
			from += 360.0
	var hits := [0.16, 0.56, 0.98]
	for i in 3:
		var q: float = t - hits[i]
		if q > 0.0 and q < 0.20:
			if fmod(q, 0.08) < 0.055: s.foot(s.TOP if i == 2 else s.BACK, "bolt", i, Vector2([84, 286, 180][i], 390), Color.WHITE)
			if i < 2:
				_pose(show, {"face": [1.0, -1.0][i], "turn": 90.0, "head": -0.5, "coil": 0.8});var far: Array = s.mesh(m, sp, show.swim, Vector2([250, 118][i], [c.y + 40, c.y + 10][i]), maxf(1.0, k - 2.0 + i), t);s.shade(s.FISH, far, Vector2.ZERO, Color(0.01, 0.02, 0.06, 1.0))
		_flash(s, t, hits[i], Color("dfeaff"), [0.75, 0.75, 1.0][i])
		if show.cue("boss%d" % i, q): show.snd(m, "thunder", [-7.0, -4.0, -1.0][i], [1.3, 1.15, 0.95][i]);m.buzz([[60], [80], [160, 50, 220]][i])
	if t > 0.98:
		var u := clampf((t - 0.98) / 0.42, 0.0, 1.0);_pose(show, {"head": -0.75 * (1.0 - u), "coil": 1.3 * sin(t * 15.0) * (1.0 - u * 0.8), "wave": 0.24, "beat": 2.4});var one: Array = s.mesh(m, sp, show.swim, Vector2(lerpf(60.0, c.x, M.out(u)), lerpf(c.y + 210.0, c.y, M.out(u))), k, t, Color(1, 1, 1, fade));s.gleam(one, 1.3 - u * 1.6, 1.5, 0.14);s.lay(s.FISH, one)
		s.play(s.WET, "land", t - 0.98, 17.0, Vector2(96, s.tall - 170.0), s.dye(1, fade), false, 1.0, true);s.play(s.WET, "land", t - 1.02, 17.0, Vector2(196, s.tall - 150.0), s.dye(1, fade), true, 1.0, true)

## 심해 용고기: 불이 모두 꺼지고, 흔들리는 등불 하나가 몸을 훑는다
static func _lure(m, show, s: STAGE, sp: int, k: float, c: Vector2, t: float, fade: float) -> void:
	var wide: float = s.size_of(m, sp).x * k / 3.0;var bright := smoothstep(0.0, 1.0, (t - 1.28) / 0.16);_pose(show, {"face": 1.0, "wave": 0.10, "beat": 0.8, "flick": 0.25, "head": 0.03 * sin(t * 2.0)})
	var u := clampf((t - 0.30) / 0.86, 0.0, 1.0);var lamp := Vector2(c.x + wide * lerpf(0.52, -0.42, u * u * (3.0 - 2.0 * u)) + sin(t * 4.2) * 7.0, c.y - 34.0 + absf(cos(t * 4.2)) * 6.0)
	if t < 0.30: lamp = lamp.lerp(Vector2(lamp.x, -40.0), 1.0 - M.out(t / 0.30))
	var one: Array = s.mesh(m, sp, show.swim, c, k, t, Color(1, 1, 1, fade))
	if bright < 1.0:
		var ink := (s.lists[s.FISH] as Array).size();s.shade(s.FISH, one, Vector2.ZERO, Color(0.02, 0.05, 0.05, 1.0));s.glass.set_shader_parameter("box", Vector4(-9999, -9999, 9999, 9999));s.glass.set_shader_parameter("hole", Vector3(lamp.x, lamp.y + 16.0, 58.0 + 3.0 * sin(t * 13.0)))
		s.lists[s.GLASS].append([2, s.lists[s.FISH][ink][1], one[1]]);s.lists[s.GLASS].append([2, one[0], one[1]]);s.lists[s.FISH].remove_at(ink)
		s.pic(s.WET_BACK, "halo", 0, lamp, s.dye(3, 0.75));s.box(s.FRONT, Rect2(lamp.x, -20, 1, lamp.y + 8.0), Color(0.75, 0.70, 0.45, 0.8));s.pic(s.TOP, "twinkle", 3 if fmod(t, 0.3) < 0.2 else 2, lamp + Vector2(0, -8));s.pic(s.WET, "drops", 4, lamp + Vector2(0, -8), s.dye(3))
	if bright > 0.0:
		s.gleam(one, (t - 1.28) * 1.5 - 0.1, 1.7, 0.12);var lit: Array = one[0][2];s.lay(s.FISH, one);s.pic(s.WET_BACK, "halo_big", 0, c + Vector2(-50, 0), s.dye(3, 0.5 * bright * fade));s.pic(s.WET_BACK, "halo_big", 0, c + Vector2(70, 0), s.dye(3, 0.5 * bright * fade))
		for i in 9:      # 옆구리 등불이 차례로 켜진다
			var q := t - 1.30 - i * 0.035;var j := 3 + i;var p: Vector2 = one[2].pts[mini(j, 13)];if q > 0.0: s.play(s.TOP, "twinkle", q, 11.0, p, Color(0.6, 1.0, 0.7, fade))
	_flash(s, t, 1.28, Color("fff2c0"), 0.55)
	if show.cue("boss1", t - 0.02): show.snd(m, "lamp", -2.0);m.buzz([30])
	if show.cue("boss2", t - 1.28): show.snd(m, "crystal", -3.0, 0.8);show.snd(m, "stamp", -7.0, 0.8);m.buzz([50, 40, 50, 40, 160])

## 블랙홀백상아리: 검은 구멍이 별을 삼키고, 그 속에서 상어가 나온다
static func _abyss(m, show, s: STAGE, sp: int, k: float, c: Vector2, t: float, fade: float) -> void:
	var open := M.out(t / 0.30);var shut := smoothstep(0.0, 1.0, (t - 1.30) / 0.30);var hub := Vector2(180, c.y - 6.0)
	for i in 120:
		var life := 0.9 + 0.8 * M.noise(i + 1.0);var q := fposmod(t + M.noise(i * 1.3) * life, life) / life;var r := 330.0 * pow(1.0 - q, 1.7) + 10.0;var a := M.noise(i * 2.7) * TAU + 3.4 / (0.25 + r / 200.0);var p := hub + Vector2(cos(a), sin(a) * 0.55) * r;var tail := Vector2(-sin(a), cos(a) * 0.55) * (3.0 + 9.0 * q)
		for j in 3: s.box(s.BACK, Rect2((p - tail * j * 0.5).round(), Vector2(2, 2) if i % 5 == 0 else Vector2(1, 1)), Color([Color("ffe0b0"), Color("ff9a5a"), Color("c07cff")][i % 3], (0.9 - j * 0.28) * fade * (1.0 - shut) * open))
	if shut < 1.0: s.pic(s.BACK, "hole", posmod(floori(t * 16.0), 8), hub, Color(1, 1, 1, open * (1.0 - shut)), false, 2.0 if t > 0.10 else 1.0)
	if t > 0.46:
		var u := clampf((t - 0.46) / 0.74, 0.0, 1.0);var z := maxf(1.0, roundf(k * (0.25 + 0.75 * u * u)));_pose(show, {"wave": 0.30, "beat": 2.6, "flick": 0.7, "head": 0.05});var at := hub.lerp(c, u);var one: Array = s.mesh(m, sp, show.swim, at, z, t, Color(minf(1.0, 0.25 + u), minf(1.0, 0.2 + u), minf(1.0, 0.35 + u), fade * minf(1.0, u * 5.0)));s.gleam(one, 1.3 - u * 1.5, 1.2, 0.14)
		for i in 3: s.shade(s.FISH, one, (hub - at) * 0.0 + Vector2(-9.0 - 9.0 * i, 0) * (1.0 - shut), Color(0.62, 0.30, 1.0, (0.24 - i * 0.07) * fade * (1.0 - shut)))
		s.lay(s.FISH, one)
	_flash(s, t, 1.20, Color("e8c8ff"), 0.7)
	if show.cue("boss1", t - 0.02): show.snd(m, "hole", -1.0);m.buzz([20, 20, 30, 20, 40, 20, 50])
	if show.cue("boss2", t - 1.20): m.buzz([160, 40, 200])
