extends RefCounted
## 재는 화면. 젖은 판에 물고기가 떨어지고, 줄자가 꼬리까지 따라가며 크기 관문을 하나씩 넘는다.
## 등급은 판의 재질과 물빛을, 크기는 떨어지는 무게와 길이를 정한다. T = 판이 나온 뒤 흐른 시간(초)
const STAGE := preload("res://addons/reservoir/catch_show/stage.gd")
const LAND := 0.24      # 떨어져 닿는 때
const RUN := [[0.38, 1.0], [0.60, 1.0], [0.38, 1.0], [0.42, 1.0], [0.46, 1.45], [0.55, 1.95], [0.75, 3.1]]      # 크기마다 줄자가 달리는 때
const EXTRA := [0.0, 0.0, 0.0, 0.0, 0.6, 1.2, 2.5]      # 크기마다 더 보여 주는 시간
const LONG := [165.0, 320.0, 430.0, 570.0, 760.0, 1090.0, 1900.0]      # 크기마다 판에 놓이는 몸길이(폰 픽셀)
const HIGH := [260.0, 330.0, 400.0, 430.0, 520.0, 660.0, 1050.0]
const NOSE := 28.0      # 코를 대는 자리(판 눈금의 0)
const RULE := ["5a3a1c", "2c4a70", "e6ccff", "6a1a08", "c8ecff"]      # 판 눈금 글씨
const TAPE_INK := ["3a1e08", "1c3a66", "2c1050", "6a1404", "bff4ff"]      # 줄자 날에 찍힌 눈금과 숫자, 큰 눈금
const TAPE_MARK := ["c8281e", "2f7ad0", "c0288c", "c8200e", "ff9ad8"]
const NAME_INK := ["fff3d8", "ffffff", "f6e6ff", "ffe9a8", "e8f8ff"]
const NAME_RIM := ["3a1e0c", "12305c", "2a0f46", "4a0c08", "0a1440"]

static func span(m) -> float:
	var S: Dictionary = m.S;return 1.9 + (0.6 if S.get("newRec", false) else 0.0) + EXTRA[m.tier_of(S.lf)] + (1.1 if S.get("chest", false) else 0.0)
static func fit(size: Vector2, tier: int) -> float: return clampf(minf(roundf(LONG[tier] / size.x), roundf(HIGH[tier] / size.y)), 1.0, 24.0)
## 줄자가 나아간 정도. 월척부터는 한 번 걸렸다가 더 풀려 나간다
static func pulled(T: float, tier: int) -> float:
	var u := clampf((T - RUN[tier][0]) / (RUN[tier][1] - RUN[tier][0]), 0.0, 1.0)
	if tier < 4: return u
	return 0.80 * smoothstep(0.0, 0.52, u) + 0.20 * smoothstep(0.66, 1.0, u)
static func out(k: float) -> float: return 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)
static func pop(k: float) -> float: var q := clampf(k, 0.0, 1.0);return 1.0 + 2.7 * pow(q - 1.0, 3.0) + 1.7 * pow(q - 1.0, 2.0)      # 조금 넘쳤다 돌아온다
static func noise(n: float) -> float: return fposmod(sin(n * 127.1 + 11.7) * 43758.5453, 1.0)

static func draw(m, show, s: STAGE, T: float) -> void:
	var S: Dictionary = m.S;var sp := int(S.sp);var tier: int = m.tier_of(S.lf);var g := int(S.grade);var row: int = [0, 1, 2, 3, 4][g]
	var size: Vector2 = s.size_of(m, sp);var k := fit(size, maxi(tier, 4) if m.CATALOG.region(sp) == 9 else tier);var fish_l := size.x * k / 3.0;var fish_h := size.y * k / 3.0
	var area: Rect2 = show.area(m);var by := area.position.y + 46.0 + maxf(0.0, area.size.y - 350.0) * 0.34
	by = roundf(clampf(area.position.y + fish_h - 134.0, by, maxf(by, area.end.y - 330.0)))      # 등이 높은 물고기는 판을 내려서 위 표시줄에 가리지 않게
	var into := pop(T / 0.20);var slide := roundf((1.0 - into) * (s.tall - by) * 0.75)
	var hit := T - LAND;var heavy: float = [0.0, 1.0, 2.0, 5.0, 8.0, 11.0, 15.0][tier]
	var quake := Vector2(0, roundf(heavy * maxf(0.0, 1.0 - hit / 0.32) * cos(hit * 46.0))) if hit > 0.0 else Vector2.ZERO
	var stamped: float = T - RUN[tier][1] - 0.18
	if tier >= 4 and stamped > 0.0 and stamped < 0.25: quake += Vector2(roundf(sin(stamped * 90.0) * 4.0), roundf(cos(stamped * 74.0) * 5.0)) * (1.0 - stamped / 0.25)
	var at := Vector2(4, by + slide) + quake
	s.box(s.BACK, Rect2(-s.edge - 20, -20, 400 + s.edge * 2, s.tall + 40), Color(0.02, 0.04, 0.09, 0.62 * out(T / 0.18)))
	# 물고기: 떨어지고, 파닥거리고, 잠잠해진다
	var ground := at.y + 142.0
	var p := pulled(T, tier);var tip := NOSE + fish_l * p;var pan := roundf(clampf(tip - 294.0, 0.0, maxf(0.0, NOSE + fish_l - 294.0)))
	at.x -= pan
	_board(s, g, tier, at, hit)
	var rig = show.rig;var calm := clampf(1.0 - hit / 0.62, 0.0, 1.0);var lively: float = [1.25, 1.2, 1.0, 0.9, 0.75, 0.6, 0.42][tier]
	var w := {"head": 0.0, "rate": 30.0, "face": -1.0, "turn": 30.0, "coil": 0.0, "snap": 420.0, "damp": 22.0, "neck": 0.0, "wave": 0.05, "beat": 2.0, "reach": 0.7, "flick": 0.16, "lag": 0.05}
	var body := Vector2(at.x - 4 + NOSE + fish_l * 6.0 / 14.0, ground - fish_h * 0.5)
	if hit < 0.0:
		var f := clampf(T / LAND, 0.0, 1.0);body.y = lerpf(-fish_h, ground - fish_h * 0.5, f * f);body.x += 300.0 - fish_l if tier == 1 else 0.0;w.head = -0.55 * (1.0 - f);w.coil = 0.9;rig.head = w.head
	else:
		w.coil = lively * 2.1 * calm * sin(hit * 24.0 + 1.2);body.y -= roundf(absf(sin(hit * 12.0)) * (26.0 if tier != 1 else 44.0) * calm * lively)
		if tier == 1: body.x += roundf((300.0 - fish_l) * (1.0 - smoothstep(0.0, 1.0, hit / 0.36)))      # 소형은 판 구석에 떨어져 폴짝폴짝 뛰어온다
		var rest := fmod(hit, 1.25)      # 가만히 있다가도 가끔 꼬리를 친다
		if calm <= 0.0 and rest < 0.34: w.coil = lively * 0.85 * sin(rest / 0.34 * TAU) * (1.0 - rest / 0.34)
	rig.step(show.dt, w)
	var one: Array = s.mesh(m, sp, rig, body, k, T)
	if hit > -0.1: s.shade(s.BACK, one, Vector2(3, 4), Color(0, 0, 0, 0.42 * clampf(1.0 + hit * 10.0, 0.0, 1.0)))
	if g > 0 and hit > 0.0: s.gleam(one, fposmod(hit * 0.9 - 0.2, 2.2), [0.0, 0.55, 0.5, 0.75, 0.7][g])
	s.lay(s.FISH, one)
	_splash(s, tier, row, at.x - 4 + NOSE + (300.0 - fish_l if tier == 1 else 0.0), fish_l, ground, hit)
	if tier == 0: _lens(m, show, s, sp, g, k, Vector2(at.x - 4 + NOSE + fish_l * 0.5, ground - fish_h * 0.5), T)
	_ruler(m, s, S, g, tier, at, fish_l, tip, p, pan, T)
	_stamp(s, tier, at.x + pan, by + quake.y, stamped)
	# 이름판
	var drop := pop((T - 0.10) / 0.20);var plate := Vector2(180, by - 22.0 - (1.0 - drop) * 220.0) + quake * 0.5
	s.pic(s.FRONT, "name", g, plate);m._text(m.FISH_NAME[sp], (plate + Vector2(0, 6)) * s.DOT, 14, Color(NAME_INK[g]), true, 142)
	_numbers(m, show, s, S, tier, by + slide, p, T)
	_sound(m, show, S, tier, p, T, hit, stamped)

## 판. 대물은 금이 가고 못이 튀며, 괴물은 두 동강이 난다
static func _board(s: STAGE, g: int, tier: int, at: Vector2, hit: float) -> void:
	var t: Texture2D = s.tex("board_%d" % g)
	if tier < 6 or hit < 0.10:
		var sag := roundf(4.0 * maxf(0.0, 1.0 - hit / 0.5)) if tier >= 5 and hit > 0.0 else 0.0
		s.region(s.BACK, t, Rect2(at + Vector2(0, sag), Vector2(352, 212)), Rect2(0, 0, 352, 212))
		if tier >= 5 and hit > 0.0: s.pic(s.BACK, "split" if tier == 6 else "crack", floori(hit * 26.0), at + Vector2(176, 106 + sag))
	else:
		var fall := out((hit - 0.10) / 0.35);s.pic(s.BACK, "split", 3, at + Vector2(176, 106))
		for side in 2:      # 갈라진 두 쪽이 가운데로 내려앉는다
			var way := -1.0 if side == 0 else 1.0;var c := at + Vector2(88 + side * 176, 106) + Vector2(way * 7.0 * fall, 9.0 * fall)
			s.lists[s.BACK].append([3, c, -way * 0.075 * fall, Vector2.ONE]);s.region(s.BACK, t, Rect2(-88, -106, 176, 212), Rect2(side * 176, 0, 176, 212));s.lists[s.BACK].append([4])
	if tier >= 5 and hit > 0.02:
		for i in 14:
			var q := hit - 0.02 - noise(i) * 0.05;var v := Vector2((noise(i + 3.0) - 0.5) * 420.0, -170.0 - 190.0 * noise(i + 7.0));var p := at + Vector2(30 + 292 * noise(i + 1.0), 40 + 120 * noise(i + 5.0)) + v * q + Vector2(0, 620.0 * q * q)
			if q > 0.0 and q < 1.1: s.pic(s.TOP, "nail" if i < 5 else "splinter", (i + floori(q * 16.0)) % (3 if i < 5 else 6), p, Color.WHITE, i % 2 == 0, 2.0 if i < 5 or tier == 6 else 1.0)

static func _splash(s: STAGE, tier: int, row: int, x: float, long: float, y: float, hit: float) -> void:
	if hit < 0.0: return
	var c := x + long * 0.5
	if tier <= 1:      # 작은 물고기: 물방울 몇 개가 톡톡
		for i in 5 + tier * 4:
			var q := hit - 0.02 * i;s.play(s.WET, "pop", q * 0.8, 20.0, Vector2(c + (noise(i) - 0.5) * (long + 40.0), y - 8.0 - noise(i + 4.0) * 34.0), s.dye(row))
	else:
		s.play(s.WET, "land", hit, 23.0, Vector2(c, y + 12), s.dye(row), false, 1.0, true)
		if tier >= 3:
			for side in [-1.0, 1.0]: s.play(s.WET, "land", hit - 0.06, 21.0, Vector2(c + side * minf(long * 0.36, 130.0), y + 12), s.dye(row), side > 0.0, 1.0, true)
			for side in 2: s.play(s.TOP, "dust", hit, 18.0, Vector2(c + (side * 2 - 1) * 60.0, y + 44), Color(1, 1, 1, 0.9), side == 0)
	for i in 10 + tier * 5:      # 파닥거릴 때마다 튀는 방울
		var born := 0.12 + noise(i * 1.7) * 0.75;var q := hit - born;var v := Vector2((noise(i + 9.0) - 0.5) * 190.0, -90.0 - 120.0 * noise(i + 2.0))
		if q > 0.0 and q < 0.55: s.drop(s.WET, clampi(3 - floori(q * 6.0) + i % 2, 0, 4), Vector2(x + long * noise(i * 2.3), y - 20.0) + v * q + Vector2(0, 460.0 * q * q), row)

## 치어는 돋보기로 들여다본다
static func _lens(m, show, s: STAGE, sp: int, g: int, k: float, c: Vector2, T: float) -> void:
	var u := out((T - 0.46) / 0.26)
	if u <= 0.0: return
	var over := c + Vector2(26.0 + sin(T * 1.9) * 7.0, -71.0 + sin(T * 2.3) * 2.0);var eye := (over + Vector2((1.0 - u) * 240.0, -(1.0 - u) * 50.0)).round();s.glass.set_shader_parameter("hole", Vector3(eye.x, eye.y, 43.0));s.glass.set_shader_parameter("box", Vector4(-9999, -9999, 9999, 9999))
	s.region(s.GLASS, s.tex("board_%d" % g), Rect2(eye - Vector2(66, 66), Vector2(132, 132)), Rect2(120, 60, 44, 44), Color(1.12, 1.12, 1.12))
	show.twin.step(show.dt, {"head": 0.0, "rate": 20.0, "face": -1.0, "turn": 30.0, "coil": 0.5 * sin(T * 9.0) * exp(-fmod(T, 1.1) * 3.0), "snap": 300.0, "damp": 20.0, "neck": 0.0, "wave": 0.14, "beat": 2.4, "reach": 0.8, "flick": 0.4, "lag": 0.08})
	var big: Array = s.mesh(m, sp, show.twin, eye + Vector2(sin(T * 1.9) * -9.0, 2.0), maxf(2.0, roundf(96.0 * 3.0 / s.size_of(m, sp).x)), T);s.shade(s.GLASS, big, Vector2(4, 5), Color(0, 0, 0, 0.4));s.lay(s.GLASS, big)
	s.pic(s.TOP, "lens", 0, eye + Vector2(4, 18.5))

## 눈금, 줄자, 크기 관문의 찌, 지난 기록 줄
static func _ruler(m, s: STAGE, S: Dictionary, g: int, tier: int, at: Vector2, long: float, tip: float, p: float, pan: float, T: float) -> void:
	var x0 := at.x - 4 + NOSE;var cm: float = long / float(S.len);var step := 1.0
	for v in [0.5, 1.0, 2.0, 5.0, 10.0, 20.0, 50.0, 100.0, 200.0]:
		step = v
		if v * cm >= 40.0: break
	var ink := Color(RULE[g]);var y := at.y + 148.0;var i := 0;var sub := step * cm / 10.0
	while i * sub < 318.0 + pan:
		var x := roundf(x0 + i * sub)
		if x > -s.edge - 4 and x < 364 + s.edge and x - at.x < 330.0:
			var deep: float = 10.0 if i % 10 == 0 else 7.0 if i % 5 == 0 else 4.0;var thick: float = 2.0 if i % 10 == 0 else 1.0
			s.box(s.FRONT, Rect2(x + thick, y + 1.0, 1, deep), Color(1, 1, 1, 0.16 if g in [2, 4] else 0.45));s.box(s.FRONT, Rect2(x, y, thick, deep), Color(ink, 0.95))      # 새긴 자국: 어두운 홈 옆에 빛이 걸린다
			if i % 10 == 0 and absf(x - 180.0) < 159.0 + s.edge: m._text(m.measurement_tick(i / 10 * step), Vector2(x * s.DOT, (y + 22.0) * s.DOT), 8, ink, true, 30)
		i += 1
	var seen := clampf((T - 0.30) / 0.15, 0.0, 1.0)
	# 지난 기록
	var prev := float(S.get("prevRec", 0.0))
	if prev > 0.0 and seen > 0.0:
		var rx := roundf(x0 + prev * cm);var broke: float = T - _when(prev / float(S.len), tier)
		if broke < 0.0 or prev > float(S.len):
			for j in 14: s.box(s.TOP, Rect2(rx, at.y + 24 + j * 9, 2, 5), Color(1.0, 0.36, 0.28, 0.9 * seen))
			m._text("지난 기록", Vector2(clampf(rx * s.DOT, 26, 242), (at.y + 19.0) * s.DOT), 8, Color(1.0, 0.78, 0.70, seen), true, 60, true)
		else:
			for j in 14:
				var v := Vector2((_n(j) - 0.5) * 150.0, -60.0 * _n(j + 5.0));var q := broke
				if q < 0.6: s.box(s.TOP, Rect2((Vector2(rx, at.y + 24 + j * 9) + v * q + Vector2(0, 420.0 * q * q)).round(), Vector2(2, 5)), Color(1.0, 0.46, 0.34, 1.0 - q / 0.6))
			s.play(s.TOP, "twinkle", broke, 14.0, Vector2(rx, at.y + 60))
	_tape(m, s, g, tier, x0, y, long, step, cm, T)
	# 관문의 찌
	var last := -1
	for i2 in range(1, 7):
		if float(S.lf) * p >= m.TIER_MIN[i2] and p > 0.0: last = i2
	for i2 in range(1, 7):
		var gx := roundf(x0 + long * m.TIER_MIN[i2] / float(S.lf))
		if gx < -s.edge - 20 or gx > 352 or seen <= 0.0: continue
		var lit := i2 <= last;var ago: float = T - _when(m.TIER_MIN[i2] / float(S.lf), tier) if lit else -1.0
		var jump := roundf(-9.0 * sin(clampf(ago / 0.26, 0.0, 1.0) * PI)) if lit else 0.0;var bob := roundf(sin(T * 3.0 + i2 * 1.3))
		s.pic(s.FRONT, "float", i2 * 2 + (1 if lit else 0), Vector2(gx, at.y + 190 + jump + bob + (1.0 - seen) * 30.0), Color(1, 1, 1, 1.0 if lit else 0.86))
		if lit and ago < 0.45:
			s.play(s.TOP, "twinkle", ago, 15.0, Vector2(gx, at.y + 186));s.play(s.WET, "ripple", ago, 18.0, Vector2(gx, at.y + 200), s.dye([0, 1, 2, 3, 4][g]))
		var gap: float = long * (m.TIER_MIN[i2] - m.TIER_MIN[i2 - 1]) / float(S.lf)
		if i2 == last or (i2 == last + 1 and (i2 == 1 or gap > 44.0)): m._text(m.TIER_NAME[i2], Vector2(gx * s.DOT, (at.y + 220.0) * s.DOT), 9, Color("ffe27a") if lit else Color(0.78, 0.84, 0.92, 0.75 * seen), true, 40, true)
## 줄자: 걸쇠를 코에 걸고, 몸통이 손잡이를 돌리며 꼬리까지 달린다. 멈추면 단추가 딸깍 잠기고 날이 떨린다
static func _tape(m, s: STAGE, g: int, tier: int, x0: float, y: float, long: float, step: float, cm: float, T: float) -> void:
	if T <= 0.26: return
	var from: float = RUN[tier][0];var done: float = T - RUN[tier][1];var going: bool = T > from and done < 0.0;var p := pulled(T, tier);var fast := (p - pulled(T - 0.02, tier)) * long / 0.02
	var stuck: bool = tier >= 4 and p > 0.795 and p < 0.81;var ink := Color(TAPE_INK[g]);var mark := Color(TAPE_MARK[g])
	var nose := Vector2(x0, y - 13.0 - roundf((1.0 - out((T - 0.26) / 0.10)) * 100.0));var jolt := 0.0
	if stuck: jolt = roundf(sin(T * 64.0) * 2.0)
	elif done > 0.0: jolt = roundf(5.0 * sin(done * 22.0) * exp(-done * 9.0))      # 조금 지나쳤다 돌아온다
	var length := long * p + jolt
	# 날: 달리는 동안 잔물결이 지나고, 멈추면 튕긴 줄처럼 떨다 잠잠해진다
	var wave := func(x: float) -> float:
		var u := clampf(x / maxf(1.0, length), 0.0, 1.0)
		if done > 0.0: return roundf(sin(u * PI * 3.0) * cos(done * 74.0) * 3.0 * exp(-done * 8.0)) if done < 0.42 else 0.0
		return roundf(sin(u * PI) * sin(x * 0.07 - T * 44.0) * minf(1.6, fast / 260.0 + (1.2 if stuck else 0.0)))
	var t: Texture2D = s.tex("blade");var calm: bool = done >= 0.42;var each := 320.0 if calm else 8.0;var at := maxf(0.0, floorf((-s.edge - 8.0 - x0) / each) * each)
	while at < length and x0 + at < 364.0 + s.edge:
		var part := minf(each, length - at);s.region(s.FRONT, t, Rect2(x0 + at, nose.y + wave.call(at + each * 0.5), part, 18), Rect2(fmod(at, 320.0), g * 20, part, 18));at += each
	var sub := step * cm / 10.0;var i := 1
	while i * sub < length - 3.0:
		var x := roundf(x0 + i * sub);var top: float = nose.y + wave.call(i * sub)
		if x > -s.edge - 30.0 and x < 364.0 + s.edge:
			s.box(s.FRONT, Rect2(x, top + 1.0, 2 if i % 10 == 0 else 1, 13 if i % 10 == 0 else 5 if i % 5 == 0 else 3), mark if i % 10 == 0 else ink)
			if i % 10 == 0:
				var pen := x + 4.0
				for c in m.measurement_tick(i / 10 * step):
					if c == ".": s.box(s.FRONT, Rect2(pen, top + 11.0, 2, 2), ink);pen += 3.0
					else: s.region(s.FRONT, s.tex("digit"), Rect2(pen, top + 6.0, 5, 7), Rect2(int(c) * 6, 0, 5, 7), ink);pen += 6.0
		i += 1
	if done > 0.05 and done < 0.36:      # 잠긴 자리에서 코까지 빛이 훑고 지나간다
		var sx := x0 + length * (1.0 - (done - 0.05) / 0.31)
		for j in 13: for k in 2: s.box(s.FRONT, Rect2(roundf(sx + j * 0.6 + k * 11.0), nose.y + 1.0 + j, 7 - k * 4, 1), Color(1, 1, 1, 0.8 - k * 0.2))
	# 걸쇠
	s.pic(s.TOP, "clasp", g, nose + Vector2(4.0, 8.0));s.play(s.TOP, "twinkle", T - 0.35, 17.0, nose + Vector2(-1, 4));s.play(s.TOP, "twinkle", done - 0.36, 17.0, nose + Vector2(0, 5))
	# 몸통: 지나온 자리에 잔상이 남는다
	var seat := func(gone: float) -> Vector2: return Vector2(x0 + gone + 29.5, nose.y - 9.0)
	if going and fast > 140.0:
		for j in [3, 2, 1]: s.pic(s.TOP, "tape", g, seat.call(long * pulled(T - 0.024 * j, tier)), Color(1.2, 1.2, 1.2, 0.26 - j * 0.06))
		for j in 5:      # 바람 가르는 줄
			var streak := roundf(minf(minf(70.0, length), fast * 0.11) * (0.5 + 0.5 * noise(j + floorf(T * 24.0))));s.box(s.TOP, Rect2(roundf(x0 + length - streak - 6.0), nose.y - 36.0 + j * 9.0, streak, 1), Color(1, 1, 1, 0.42))
	var c: Vector2 = seat.call(length) + Vector2(0, roundf(sin(T * 88.0) * clampf(fast / 420.0, 0.0, 1.0)))
	s.pic(s.TOP, "tape", g, c + Vector2(3, 4), Color(0, 0, 0, 0.32));s.pic(s.TOP, "tape", g + (5 if done > 0.0 else 0), c);s.pic(s.TOP, "reel", g * 12 + posmod(floori(length / 5.0) + (1 if stuck and sin(T * 50.0) > 0.0 else 0), 12), c + Vector2(2.5, 0))
	# 날에 묻어 나오는 물방울, 걸려 버틸 때의 불꽃
	var mouth := c + Vector2(-30.0, 16.0)
	for j in 14:
		var born := lerpf(from, RUN[tier][1], (j + 0.5) / 14.0);var q := T - born
		if q > 0.0 and q < 0.40: s.drop(s.WET, clampi(2 - floori(q * 7.0) + j % 2, 0, 3), Vector2(x0 + long * pulled(born, tier), nose.y + 3.0) + Vector2(-30.0 - 90.0 * noise(j), -100.0 - 90.0 * noise(j + 3.0)) * q + Vector2(0, 540.0 * q * q), g, 1.0 - q * 1.6)
	if tier >= 4:
		var grip := _when(0.7951, tier)
		for j in 26:
			var q := T - grip - 0.012 * j
			if q > 0.0 and q < 0.26: s.box(s.TOP, Rect2((mouth + Vector2(-50.0 - 190.0 * noise(j), -130.0 + 200.0 * noise(j + 5.0)) * q + Vector2(0, 420.0 * q * q)).round(), Vector2(3, 2) if j % 3 == 0 else Vector2(2, 2)), Color("fffbd0") if q < 0.07 else Color(Color("ffb02e") if q < 0.16 else Color("e8501c"), 1.0 - q * 2.4))
	s.play(s.TOP, "twinkle", done, 16.0, c + Vector2(-12.0, -20.0));s.play(s.TOP, "twinkle", done - 0.12, 16.0, c + Vector2(20.0, -9.0))

## 줄자가 몸의 그만큼까지 갔을 때의 시간
static func _when(part: float, tier: int) -> float:
	var a := 0.0;var b := 6.0
	for i in 18:
		var c := (a + b) * 0.5
		if pulled(c, tier) >= part: b = c
		else: a = c
	return b
static func _n(n: float) -> float: return noise(n)

static func _stamp(s: STAGE, tier: int, x: float, y: float, t: float) -> void:
	if tier < 4 or t < 0.0: return
	var c := Vector2(x + [268.0, 246.0, 226.0][tier - 4], y + 50.0);var z := 3.0 if t < 0.04 else 2.0 if t < 0.09 else 1.0
	s.pic(s.TOP, "stamp", tier - 4, c, Color(1, 1, 1, 0.55 if z > 1.0 else 1.0), false, z)
	if t > 0.09:
		for side in [-1.0, 1.0]: s.play(s.FRONT, "dust", t - 0.09, 20.0, c + Vector2(side * 56.0, 34), Color.WHITE, side < 0.0)

## 올라가는 길이, 바늘이 휘청이는 저울, 크기 이름표
static func _numbers(m, show, s: STAGE, S: Dictionary, tier: int, by: float, p: float, T: float) -> void:
	var y := by + 246.0;var on := out((T - 0.22) / 0.16)
	if on <= 0.0: return
	var done: float = T - RUN[tier][1];var jump := roundf(-7.0 * sin(clampf(done / 0.2, 0.0, 1.0) * PI)) if done > 0.0 else 0.0
	m._outline_text("%.1fcm" % (float(S.len) * p), Vector2(180, y + 14 + jump) * s.DOT, Color("fff6d8") if done < 0.0 else (Color("ffe27a") if S.newRec else Color.WHITE), Color("241408"), 1.9)
	# 저울: 바늘이 넘쳤다가 돌아온다
	var u := clampf((T - 0.34) / 0.9, 0.0, 1.0);var swing := (1.0 - exp(-6.0 * u) * cos(u * 19.0)) if u > 0.0 else 0.0;var load := clampf(sqrt(float(S.weight) / maxf(0.001, m.bag_cap())), 0.06, 1.0)
	s.pic(s.FRONT, "dial", clampi(roundi(swing * load * 16.0), 0, 16), Vector2(310, y + 4 + (1.0 - on) * 60.0))
	m._text(m._wtxt(S.weight), Vector2(310 * s.DOT, (y + 52.0) * s.DOT), 11, Color("fff3d8"), true, 60, true)
	if done > 0.03:
		var q := pop((done - 0.03) / 0.16);s.pic(s.FRONT, "tag", tier, Vector2(52, y + 6 - (1.0 - q) * 40.0))
		s.play(s.TOP, "twinkle", done - 0.05, 14.0, Vector2(26, y - 4))
	if done > 0.35 and not S.get("chest", false): m._text("터치하면 결과 보기", Vector2(135, (y + 76.0) * s.DOT), 10, Color(1.0, 0.96, 0.84, 0.55 + 0.35 * sin(T * 6.0)), true, 200, true)
	if S.get("chest", false): _chest(m, show, s, S, minf(y + 188.0, show.area(m).end.y - 4.0), done - 0.10)

## 줄에 걸려 온 보물상자가 떨어지고, 들썩이다 열린다. u = 상자가 나온 뒤 흐른 시간(초)
static func _chest(m, show, s: STAGE, S: Dictionary, floor_y: float, u: float) -> void:
	if u < 0.0: return
	var drop := clampf(u / 0.26, 0.0, 1.0);var hop := absf(sin(clampf((u - 0.26) / 0.20, 0.0, 1.0) * PI)) * 9.0;var shake := roundf(sin(u * 80.0) * 2.0) if u > 0.52 and u < 0.80 else 0.0;var foot := Vector2(180 + shake, floor_y - (1.0 - drop * drop) * 330.0 - hop).round()
	var open := u - 0.80;var i := 0 if open < 0.0 else 1 if open < 0.05 else 2 if open < 0.11 else 3
	if open > 0.0: s.pic(s.WET_BACK, "halo_big", 0, foot - Vector2(0, 66), s.dye(3, 0.75 * minf(1.0, open * 6.0)))
	s.foot(s.FRONT, "chest", i, foot)
	for side in 2: s.play(s.FRONT, "dust", u - 0.24, 20.0, foot + Vector2(side * 90 - 45, -8), Color.WHITE, side == 0)
	if u > 0.24: for j in 12: var q := u - 0.24;var v := Vector2((noise(j) - 0.5) * 240.0, -90.0 - 110.0 * noise(j + 4.0));if q < 0.5: s.drop(s.WET, 3 - j % 3, foot + v * q + Vector2(0, 420.0 * q * q - 8.0), 0, 1.0 - q * 2.0)
	if show.cue("chest_land", u - 0.24): show.snd(m, "thud", -3.0, 0.85);m.buzz([40])
	if show.cue("chest_open", open): m.audio_feedback.sound(m, "tw_chest", -5.0, 1.1);m.buzz([40, 30, 90])
	if open < 0.0: return
	for j in 9: s.play(s.TOP, "twinkle", fmod(open + noise(j) * 0.9, 0.9), 11.0, foot + Vector2(-58 + 116 * noise(j * 2.3 + floorf(open + noise(j) * 0.9)), -58 - 34 * noise(j + 6.0)))
	for row in S.get("extras", []):
		if not str(row[1]).begins_with("보물상자"): continue
		var up := pop(open / 0.30);var p := Vector2(135, (foot.y - 78.0 - 34.0 * up) * s.DOT);var pic: Texture2D = show.icon(m, row[0]);var size := Vector2(24, 24) * Vector2(pic.get_size()) / maxf(pic.get_width(), pic.get_height());m._ui_texture_rect(pic, Rect2((p - size * 0.5).round(), size));m._outline_text(row[1], Vector2(135, (foot.y - 16.0) * s.DOT), Color("fff0b0"), Color("3a1c08"), 1.0)

static func _sound(m, show, S: Dictionary, tier: int, p: float, T: float, hit: float, stamped: float) -> void:
	if show.cue("land", hit):
		show.snd(m, ["slap_s", "slap_s", "slap_m", "slap_m", "slap_l", "slap_l", "slap_l"][tier], [-5.0, -4.0, -4.0, -2.0, -3.0, -2.0, -1.0][tier], [1.2, 1.05, 1.06, 0.92, 1.0, 0.9, 0.78][tier]);m.buzz([[8], [10], [18], [40], [60, 30, 40], [90, 40, 60], [140, 50, 90]][tier])
		if tier >= 5: show.snd(m, "crack", -3.0, 1.05 if tier == 5 else 0.82)
	for i in 2: if show.cue("flop%d" % i, hit - 0.262 * (i + 1)): show.snd(m, "flop", -5.0 - i * 4.0, [1.3, 1.2, 1.05, 0.95, 0.88, 0.8, 0.72][tier])
	if show.cue("hook", T - 0.35): show.snd(m, "latch", -7.0, 1.15)
	if show.cue("tape", T - RUN[tier][0]): show.snd(m, "tape", -2.0, 1.05 if tier < 4 else 0.95)
	if show.cue("lock", T - RUN[tier][1]): show.snd(m, "latch", -4.0, 0.86);m.buzz([10])
	if tier >= 4 and show.cue("tape2", T - RUN[tier][0] - 0.66 * (RUN[tier][1] - RUN[tier][0])): show.snd(m, "tape", -1.0, 0.86)
	if tier == 0 and show.cue("lens", T - 0.5): show.snd(m, "lens", -4.0)
	for i in range(1, 7):
		if float(S.lf) * p >= m.TIER_MIN[i] and p > 0.0 and show.cue("gate%d" % i, 0.0): show.snd(m, "gate", -7.0 + i * 0.7, 0.82 + i * 0.085);if i > 2: m.buzz([12 + i * 5])
	var prev := float(S.get("prevRec", 0.0))
	if prev > 0.0 and prev <= float(S.len) and p * float(S.len) >= prev and show.cue("line", 0.0): show.snd(m, "line", -3.0);m.buzz([25])
	if show.cue("tag", T - RUN[tier][1] - 0.03): show.snd(m, "pop", -5.0)
	if tier >= 4 and show.cue("stamp", stamped): show.snd(m, "stamp", -1.0, [1.12, 1.0, 0.86][tier - 4]);m.buzz([20, 60, 100, 30, 60])
