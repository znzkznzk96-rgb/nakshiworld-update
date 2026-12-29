extends RefCounted
# 어혼 주머니 여는 창. 주머니가 내려앉아 들썩이다 움츠리고, 아가리가 터지며 어혼이 솟아 제 병으로 헤엄쳐 들어간다.
# 주머니와 빛기둥 그림은 automation/shop_art/pouch.py, 무대·마법진·병은 연성소와 같은 붓(expedition/quarters.gd)
const Art := preload("res://addons/reservoir/shop_restyle.gd")
const Stage := preload("res://addons/reservoir/desk_stage.gd")
const Shop := preload("res://addons/reservoir/soul_pouch_shop.gd")
const Q := preload("res://addons/expedition/quarters.gd")
const Close := preload("res://addons/reservoir/close_control.gd")
const GLOW := [Color("5fc8ff"), Color("ffe05a"), Color("7fe05a"), Color("fff0b8"), Color("a878f0")]      # 물 전기 독 빛 어둠
const KICKS := [0.40, 0.68, 0.92, 1.10]      # 들썩이는 때
const HUSH := 1.24                           # 숨죽이고 움츠린다
const BURST := 1.48                          # 터진다
const K := 1.75                              # 주머니 그림 배율
const MOST := 16                             # 한꺼번에 여러 개를 열 때 날아가는 어혼 수의 끝
var opened: bool = false
var result: Array = []
var started: float = 0.0
var error: String = ""
var rects: Dictionary = {}
var shots: Array = []      # 솟는 어혼들: [종류, 몇 개 몫, 나서는 때, 나는 동안, 꼭대기 자리]
var length: float = 0.0
var heard: float = -1.0    # 여기까지의 소리를 냈다
func open(_m) -> void:
	opened = true;result = [];error = "";rects = {}
func busy(m) -> bool:
	return not result.is_empty() and m.ui_clock - started < length
func open_count(m, count: int) -> bool:
	if not result.is_empty(): return false
	if not Shop.open(m.V, m, count): error = m.V.pouch_error;return false
	result = m.V.pouch_last_open.duplicate();started = m.ui_clock;error = "";heard = -1.0;_plan();return true
## 나온 어혼을 날아갈 차례로 나눈다. 많이 열면 한 마리가 여러 개 몫을 한다
func _plan() -> void:
	var sum: int = result.reduce(func(a, b): return a + int(b), 0);var each: Array = [];shots = []
	for e in 5:
		var n := int(result[e]);if n <= 0: continue
		var parts := clampi(ceili(n * float(MOST) / sum), 1, n) if sum > MOST else n
		for i in parts: each.append([fposmod(i * 0.618 + e * 0.27, 1.0), e, n * (i + 1) / parts - n * i / parts])
	each.sort();var alone := each.size() == 1
	for i in each.size(): shots.append([each[i][1], each[i][2], BURST + 0.06 + i * minf(0.12, 1.1 / each.size()), 2.0 if alone else 1.25, 0.5 if alone else fposmod(0.18 + i * 0.382, 1.0)])
	length = shots[-1][2] + shots[-1][3] + 0.25
static func _spot(m) -> Dictionary:
	var h: float = m.get_viewport_rect().size.y;var tall := minf(h - m.top_y - 88.0, 412.0);var r := Rect2(14, maxf(m.top_y + 74, (h - tall) / 2), 242, tall)
	var stage := Rect2(r.position + Vector2(10, 42), Vector2(222, tall - 42 - 140));return {"r": r, "stage": stage, "foot": Vector2(135, stage.end.y - 25), "jars": stage.end.y + 9}
static func _jar(s: Dictionary, e: int) -> Rect2: return Rect2(26 + e * 45.0, s.jars, 38, 44)
## 한 마리의 자리: 아가리에서 솟아 꼭대기를 돌고 제 병으로 내려간다. [자리, 크기]
func _fly(s: Dictionary, q: Array, k: float) -> Array:
	var from: Vector2 = s.foot - Vector2(0, 76);var to: Vector2 = _jar(s, q[0]).position + Vector2(19, 8);var top: float = s.stage.position.y + 34.0;var x: float = s.stage.position.x + 26 + q[4] * (s.stage.size.x - 52)
	var peak := Vector2(x, top + 16.0 * sin(q[4] * 9.0));if shots.size() == 1: peak = Vector2(135, s.stage.position.y + s.stage.size.y * 0.34)
	if k < 0.36: var u := 1.0 - pow(1.0 - k / 0.36, 3.0);return [from.lerp(Vector2(from.x, peak.y - 14), u).lerp(from.lerp(peak, u), u), lerpf(12.0, 38.0 if shots.size() > 1 else 62.0, u)]
	var low := 0.52 if shots.size() > 1 else 0.68
	if k < low: var u := (k - 0.36) / (low - 0.36);return [peak + Vector2(sin(u * TAU) * 9.0, -sin(u * PI) * 5.0), 38.0 if shots.size() > 1 else 62.0]
	var u := (k - low) / (1.0 - low);u = u * u * (3.0 - 2.0 * u);var mid := Vector2(to.x, lerpf(peak.y, to.y, 0.25));return [peak.lerp(mid, u).lerp(mid.lerp(to, u), u), lerpf(38.0 if shots.size() > 1 else 62.0, 18.0, u)]
## 몸을 물결치며 헤엄치는 어혼
static func _soul(m, e: int, p: Vector2, s: float, t: float) -> void:
	var tex: Texture2D = m.expedition.textures[m.expedition.EFILES[e]];var z := tex.get_size();Q.glow(m, p, s * 1.9, Color(GLOW[e], 0.62))
	for i in 8: m._ui_texture_rect_region(tex, Rect2(p + Vector2((i / 8.0 - 0.5) * s, -s * 0.5 + sin(t * 9.0 - i * 0.75) * s * 0.045), Vector2(s / 8.0 + 0.3, s)), Rect2(z.x * i / 8.0, 0, z.x / 8.0, z.y))
## 속성마다 다른 자취. k = 태어난 뒤 0~1
static func _mote(m, e: int, p: Vector2, k: float, seed: float) -> void:
	var c: Color = GLOW[e];var a := 1.0 - k
	match e:
		0: m._ui_rect(Rect2((p + Vector2(sin(seed * 7.0) * 5.0, k * k * 26.0)).round(), Vector2(2, 3)), Color(c.lightened(0.3), a))
		1:
			var at := p + Vector2(sin(seed * 9.0) * 8.0, cos(seed * 5.0) * 8.0);for i in 3: var d := Vector2(3 if i % 2 == 0 else -2, 3) * i;m._ui_rect(Rect2((at + d).round(), Vector2(3, 1) if i % 2 == 0 else Vector2(1, 3)), Color(c.lightened(0.45), a if int(k * 9.0) % 2 == 0 else a * 0.25))
		2: var s := 2.0 + fposmod(seed * 3.0, 3.0);m._ui_rect(Rect2((p + Vector2(sin(seed * 4.0 + k * 5.0) * 6.0, -k * 18.0)).round(), Vector2(s, s)), Color(c, a), false, 1.0)
		3: var at := (p + Vector2(sin(seed * 8.0), cos(seed * 6.0)) * 9.0).round();var s := roundf(3.0 * sin(k * PI));m._ui_rect(Rect2(at - Vector2(s, 0), Vector2(s * 2 + 1, 1)), Color(c.lightened(0.4), a));m._ui_rect(Rect2(at - Vector2(0, s), Vector2(1, s * 2 + 1)), Color(c.lightened(0.4), a))
		4: var s := roundf(5.0 - 3.0 * k);m._ui_rect(Rect2((p + Vector2(sin(seed * 5.0 + k * 3.0) * 7.0, -k * 10.0) - Vector2(s, s) * 0.5).round(), Vector2(s, s)), Color(Color("5a2ca0") if int(seed * 10.0) % 2 else c, a * 0.75))
func _sounds(m, age: float) -> void:
	var cues: Array = [[0.0, "shop_slip", -8.0, 1.1], [0.24, "cs_thud", -7.0, 1.0], [HUSH, "cs_line", -10.0, 1.3], [BURST, "cs_pop", -3.0, 0.8], [BURST, "cs_pillar", -7.0, 1.15], [length - 0.2, "spend_done", -7.0, 1.0]]
	for i in KICKS.size(): cues.append([KICKS[i], "cs_slap_s", -9.0 + i, 0.8 + i * 0.12])
	for i in shots.size(): cues.append([shots[i][2], "bubbles", -13.0, 1.1 + 0.03 * i]);cues.append([shots[i][2] + shots[i][3], "cs_glass" if i % 2 else "dia_ping", -10.0, minf(1.7, 0.95 + 0.05 * i)])
	for c in cues: if c[0] > heard and c[0] <= age: m.audio_feedback.sound(m, c[1], c[2], c[3])
	if heard < 0.24 and age >= 0.24: m.buzz(30)
	if heard < BURST and age >= BURST: m.buzz([90, 40, 50])
	heard = maxf(heard, age)
func draw(m) -> void:
	var h: float = m.get_viewport_rect().size.y;var t: float = m.ui_clock;var s := _spot(m);var r: Rect2 = s.r;var stage: Rect2 = s.stage;var foot: Vector2 = s.foot;var v = m.expedition;var d = v.data
	var age: float = t - started if not result.is_empty() else -1.0;var done := age >= length;if age >= 0.0: _sounds(m, age)
	rects = {};m.text_items.clear();m._ui_rect(Rect2(-m.ox, 0, 270 + 2 * m.ox, h), Color(.025, .04, .07, .82));Art.panel(m, r)
	var head := Rect2(r.position + Vector2(5, 5), Vector2(232, 30));Art.header(m, head);m._text("어혼 주머니", head.get_center() + Vector2(0, 5), 14, Color("fff0d1"), true, 170)
	if age < 0.0: var x := Rect2(head.end.x - 26, head.position.y + 4, 22, 23);Close.draw(m, x);rects["close"] = x.grow(5)
	# 무대와 마법진. 들썩일수록 빛나고, 숨죽일 때 어두워진다
	var charge := clampf(age / HUSH, 0.0, 1.0) if age >= 0.0 else 0.0;var hush := clampf((age - HUSH) / 0.12, 0.0, 1.0) if age < BURST else 0.0;var after := age - BURST
	var jolt := Vector2(roundf(sin(age * 90.0) * 3.0 * clampf(1.0 - after / 0.3, 0.0, 1.0)), 0) if after >= 0.0 else Vector2.ZERO;foot += jolt
	Q.stage(m, "brew", stage);Q.circle(m, "gold" if after >= 0.0 else "brew", foot + Vector2(0, 2), 0.95, 0.45 + 0.55 * charge, 6.0 + 16.0 * charge)
	if hush > 0.0: m._ui_rect(stage, Color(0.02, 0.01, 0.06, 0.55 * hush))
	Q.plinth(m, "brew", foot, 1.12);var ink: Color = Color("7fe8ff")
	if not shots.is_empty() and age >= 0.0: ink = GLOW[shots[int(age * 6.0) % shots.size()][0]]
	if age >= 0.0 and age < BURST:      # 빛이 주머니로 빨려 든다
		for i in 26: var k := fposmod(age * 1.5 + i * 0.377, 1.0);var a := i * 2.4;var from := Vector2(cos(a) * 104.0, sin(a) * 62.0) * (1.0 - k * k);m._ui_rect(Rect2((foot - Vector2(0, 44) + from).round(), Vector2.ONE * (2.0 if i % 3 else 3.0)), Color(GLOW[i % 5], k * charge * 0.9))
	Q.glow(m, foot - Vector2(0, 46), 150.0 + 60.0 * charge, Color(ink, 0.26 + 0.40 * charge + 0.05 * sin(t * 3.0)))
	# 주머니의 몸짓: [그림, 뜬 높이]
	var frame := 0;var up := 0.0
	if age < 0.0: frame = 1 if sin(t * 2.4) > 0.3 else 0
	elif age < 0.24: frame = 4;up = 30.0 * sin(age / 0.24 * PI)
	elif age < 0.34: frame = 5
	elif age < HUSH:
		for i in KICKS.size(): var q: float = age - KICKS[i];if q >= 0.0 and q < 0.20: frame = 2 + i % 2 if q < 0.14 else 5;up = (5.0 + i * 3.0) * sin(clampf(q / 0.14, 0.0, 1.0) * PI)
	elif age < BURST: frame = 5
	elif not done:
		frame = 6 if after < 0.09 else (7 if after < 0.24 else 8);up = 12.0 * sin(clampf(after / 0.24, 0.0, 1.0) * PI)
		for q in shots: if after > 0.24 and age >= q[2] and age < q[2] + 0.07: frame = 7
		if age > shots[-1][2] + 0.4: frame = 9
	else: frame = 9
	var pouch: Texture2D = Q.pic("pouch");var shiver := roundf(sin(age * 110.0) * 1.0) if hush > 0.0 else 0.0;var box := Rect2((foot + Vector2(-48.0 * K + shiver, -88.0 * K - up + 2)).round(), Vector2(96, 96) * K)
	m._ui_rect(Rect2(foot + Vector2(-34 + up * 0.5, 0), Vector2(68 - up, 3)), Color(0, 0, 0, 0.4));if after >= 0.0 and after < 1.1: _beam(m, foot, stage, after)
	m._ui_texture_rect_region(pouch, box, Rect2(frame * 96, 0, 96, 96))
	if age >= 0.0 and age < BURST: Q.glow(m, foot - Vector2(4, 78.0 * (0.72 if frame == 5 else 1.0) + up), 26.0 + 46.0 * charge, Color(ink.lightened(0.25), 0.35 + 0.6 * charge))      # 아가리로 새는 빛
	if age >= 0.24 and age < 0.6: for i in 10: var k := (age - 0.24) / 0.36;var side := -1.0 if i % 2 else 1.0;m._ui_rect(Rect2((foot + Vector2(side * (30 + (14 + i * 3) * k), 1 - (i % 4) * 3 * k)).round(), Vector2(3, 2)), Color(0.78, 0.72, 1.0, (1.0 - k) * 0.8))
	if after >= 0.0: _blast(m, foot, stage, after)
	# 어혼 병: 들어온 만큼만 는다
	var got := [0, 0, 0, 0, 0];var hit := [9.0, 9.0, 9.0, 9.0, 9.0]
	for q in shots:
		var past: float = age - q[2] - q[3];if age >= 0.0 and (past >= 0.0 or done): got[q[0]] += q[1];hit[q[0]] = minf(hit[q[0]], maxf(past, 0.0))
	for e in 5:
		var j := _jar(s, e);var fresh := clampf(1.0 - hit[e] / 0.3, 0.0, 1.0);var own: int = int(d.souls[e]) - (int(result[e]) - got[e] if age >= 0.0 else 0);j.position.y -= roundf(5.0 * sin(fresh * PI));Q.jar(v, m, e, j, own, got[e] > 0)
		var tag := Rect2(j.position.x - 2, s.jars + 45, 42, 13);Q.plate(m, tag, Color("ffc53a") if got[e] > 0 else Color("5a4c78"));m._text(d.ELEMENTS[e], tag.position + Vector2(4, 10), 8, GLOW[e].lightened(0.2), false, 24);m._text(str(own), Vector2(tag.end.x - 4 - m._text_w(str(own), 8), tag.position.y + 10), 8, Color("fff0d1"), false, 30)
		if got[e] > 0:
			if hit[e] < 0.6: for i in 9: _mote(m, e, j.position + Vector2(19 + sin(i * 2.4) * 16.0 * (0.4 + hit[e]), 6), hit[e] / 0.6, i + e * 0.7)
			var word := "+%d" % got[e];var w: float = m._text_w(word, 11) + 10.0;var badge := Rect2(roundf(j.get_center().x - w * 0.5), j.position.y - 5 - roundf(5.0 * fresh), w, 15);Q.plate(m, badge, Color("fff3c0"), Color("c8721c").lerp(Color("ffd35c"), fresh));m._text(word, badge.get_center() + Vector2(0, 4), 11, Color("fffbe6"), true, w)
	# 솟아 헤엄치는 어혼들
	if age >= BURST and not done: for n in shots.size():
		var q: Array = shots[n];var k: float = (age - q[2]) / q[3];if k < 0.0 or k >= 1.0: continue
		for i in 9: var back: float = k - (0.02 + i * 0.022) * (1.25 / q[3]);if back > 0.0: _mote(m, q[0], _fly(s, q, back)[0], i / 9.0, n * 1.3 + i + floorf(age * 12.0))
		var at := _fly(s, q, k)
		if shots.size() == 1 and k > 0.2 and k < 0.72:      # 하나만 열었을 때는 잠깐 멈춰 이름을 보여 준다
			var show := clampf((k - 0.2) / 0.1, 0.0, 1.0) * clampf((0.72 - k) / 0.06, 0.0, 1.0);Q.glow(m, at[0], 190.0, Color(GLOW[q[0]], 0.5 * show))
			for i in 20: var a := i * TAU / 20.0 + age * 1.8;var life := fposmod(age * 0.9 + i * 0.37, 1.0);_mote(m, q[0], at[0] + Vector2(cos(a) * 52.0, sin(a) * 34.0) * (0.7 + 0.3 * show), 1.0 - (1.0 - life) * show, i * 1.7)
			if show > 0.9: var tag := Rect2(at[0] + Vector2(-36, 40), Vector2(72, 18));tag.position = tag.position.round();Q.plate(m, tag, GLOW[q[0]]);m._text("%s 어혼" % d.ELEMENTS[q[0]], tag.get_center() + Vector2(0, 5), 12, GLOW[q[0]].lightened(0.35), true, 70)
		_soul(m, q[0], at[0], at[1], t + n)
	# 글과 단추
	var y: float = s.jars + 76.0;var low: float = r.end.y - 44.0
	if age < 0.0:
		var chip := Rect2(stage.position + Vector2(6, 6), Vector2(74, 15));Q.plate(m, chip);m._text("주머니 %d개" % d.pouches, chip.get_center() + Vector2(0, 4), 10, Color("ffe9a8"), true, 70)
		m._text(error if error != "" else "하나에 어혼 하나 · 다섯 종류 모두 20%", Vector2(135, y + 6), 9, Color("a34a40") if error != "" else Color("7a6248"), true, 222)
		var has: bool = d.pouches > 0;button(m, "one", Rect2(r.position.x + 11, low, 108, 33), "1개 열기", has);button(m, "all", Rect2(r.end.x - 119, low, 108, 33), "모두 열기", has, true)
	elif not done: m._text("누르면 바로 볼 수 있어요" if age > 0.5 else "", Vector2(135, low + 20), 9, Color("7a6248"), true, 220)
	else:
		var sum: int = result.reduce(func(a, b): return a + int(b), 0);var only: int = result.find(result.max());var word: String = "%s 어혼을 얻었어요!" % d.ELEMENTS[only] if sum == 1 else "어혼 %d개를 얻었어요!" % sum
		var k := Stage._pop(clampf((age - length) / 0.25, 0.0, 1.0));var plate := Rect2(135 - 88 * k, stage.position.y + 14, 176 * k, 22);Q.plate(m, plate);if k > 0.8: m._text(word, plate.get_center() + Vector2(0, 5), 13, Color("ffe9a8"), true, 172)
		Q.sparks(m, stage.grow(-18), [Color("ffe08a"), GLOW[only], Color.WHITE], 18);button(m, "confirm", Rect2(70, low, 130, 34), "확인", true, true)
## 아가리에서 솟는 빛기둥
static func _beam(m, foot: Vector2, stage: Rect2, after: float) -> void:
	var a := clampf(after / 0.05, 0.0, 1.0) * clampf((1.1 - after) / 0.7, 0.0, 1.0);var wide := 92.0 * (0.55 + 0.45 * clampf(1.0 - after / 0.5, 0.0, 1.0));var top := stage.position.y;var low := foot.y - 62.0
	m._ui_texture_rect_region(Q.pic("beam"), Rect2(roundf(foot.x - wide * 0.5), top, wide, low - top), Rect2((int(after * 16.0) % 4) * 64, 160 - minf(160.0, low - top), 64, minf(160.0, low - top)), Color(1.0, 0.97, 0.86, a))
## 터지는 순간: 번쩍임 한 번, 바닥을 도는 고리, 튀는 불티, 끊어진 끈
static func _blast(m, foot: Vector2, stage: Rect2, after: float) -> void:
	if after < 0.18: m._ui_rect(stage, Color(1.0, 0.98, 0.9, 0.85 * pow(1.0 - after / 0.18, 2.0)))
	for j in 3:      # 바닥에 붙어 퍼지는 고리
		var k := after / 0.6 - j * 0.28;if k <= 0.0 or k >= 1.0: continue
		var ink: Color = [Color("fff6d8"), Color("ffd35c"), Color("c8a8ff")][j];var wide := 34.0 + 76.0 * (1.0 - pow(1.0 - k, 2.0))
		for i in 72: var a := i * TAU / 72.0;var p := foot + Vector2(cos(a) * wide, 2 + sin(a) * wide * 0.28);if stage.has_point(p): m._ui_rect(Rect2(p.round() - Vector2(2, 1), Vector2(4, 2)), Color(ink, (1.0 - k) * (1.0 if i % 3 else 0.6)))
	if after < 1.3: for i in 38:
		var side := sin(i * 12.9898) * 43758.5;side = (side - floorf(side)) * 2.0 - 1.0;var rise := 150.0 + 90.0 * fposmod(i * 0.618, 1.0);var p := foot + Vector2(side * 105.0 * after, -78.0 - rise * after + 190.0 * after * after);if not stage.has_point(p): continue
		m._ui_rect(Rect2(p.round(), Vector2(2, 2) if i % 3 else Vector2(3, 3)), Color(GLOW[i % 5].lightened(0.25), clampf(1.3 - after, 0.0, 1.0)))
	if after < 0.35: Q.glow(m, foot - Vector2(0, 96), 150.0 + 260.0 * after, Color(1.0, 0.97, 0.85, 1.0 - after / 0.35))
	if after < 0.9: for i in 7:
		var p := foot + Vector2((i - 3) * 62.0 * after, -60.0 - (120.0 - absf(i - 3) * 12.0) * after + 210.0 * after * after);var turn := int(after * 14.0 + i) % 2 == 0;if not stage.has_point(p): continue
		m._ui_rect(Rect2(p.round(), Vector2(6, 3) if turn else Vector2(3, 6)), Color("0b3a40"));m._ui_rect(Rect2(p.round() + Vector2.ONE, Vector2(4, 1) if turn else Vector2(1, 4)), Color("2fb0ac"))
func button(m, key: String, r: Rect2, label: String, enabled: bool, strong := false) -> void:
	Art.draw_art(m, "button" if strong and enabled else "card", r, Color.WHITE if enabled else Color(1, 1, 1, 0.5))
	m._text(label, r.get_center() + Vector2(0, 4), 12, (Color("fff0d1") if strong else Color("382619")) if enabled else Color("9a8a68"), true, r.size.x - 8)
	if enabled: rects[key] = r
func press(m, p: Vector2) -> void:
	if busy(m):      # 기다리기 싫으면 눌러 넘긴다. 막 누른 손가락은 치지 않는다
		if m.ui_clock - started > 0.5: started = m.ui_clock - length;heard = length - 0.21
		return
	for key in rects:
		if not rects[key].has_point(p): continue
		if key in ["close", "confirm"]: opened = false;result = [];rects = {}
		elif key == "one": open_count(m, 1)
		elif key == "all": open_count(m, 0)
		return
