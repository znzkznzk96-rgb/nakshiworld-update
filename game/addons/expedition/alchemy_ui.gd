extends RefCounted
# 어혼 연성 탭: 재료 두 칸 → 에너지 연결 → 마법진 위의 결과 병사 → 짧은 스킬 설명 → 보유 어혼 → 연성하기
const NAVY := Color("08182a")
const INK := Color("4a2e17")
const GOLD := Color("f4bd4d")

static func ellipse(m, c: Vector2, rx: float, ry: float, col: Color) -> void:
	var y := -ry
	while y <= ry:
		var w: float = rx * sqrt(maxf(0.0, 1.0 - (y * y) / (ry * ry)))
		m._ui_rect(Rect2((c + Vector2(-w, y)).round(), Vector2(w * 2, 2)), col)
		y += 2.0

static func dot(m, p: Vector2, s: float, col: Color) -> void:
	m._ui_rect(Rect2(p.round() - Vector2(s, s) / 2.0, Vector2(s, s)), col)

static func ring(m, c: Vector2, rx: float, ry: float, n: int, rot: float, c0: Color, c1: Color, alpha: float) -> void:
	for j in n:
		var a: float = j * TAU / n + rot
		var col: Color = c0.lerp(c1, 0.5 + 0.5 * sin(a))
		dot(m, c + Vector2(cos(a) * rx, sin(a) * ry), 3.0 if j % 4 == 0 else 2.0, Color(col.r, col.g, col.b, alpha))

static func star_shape(m, c: Vector2, rx: float, ry: float, rot: float, col: Color) -> void:
	for tri in 2:
		var pts: Array[Vector2] = []
		for k in 3:
			var a: float = rot + tri * PI / 3.0 + k * TAU / 3.0
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		for k in 3:
			for s in 9:
				dot(m, pts[k].lerp(pts[(k + 1) % 3], s / 9.0), 2.0, col)

static func bez(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	return a.lerp(b, t).lerp(b.lerp(c, t), t)

static func draw(v, m, y: float, bottom: float) -> void:
	var d = v.data
	var L: Dictionary = v.flow_layout if not v.flow_layout.is_empty() else v.craft_geometry(y, bottom)
	var S: float = L.size
	var Z: float = L.zone_h
	var zy: float = L.zone_y
	var cx := 135.0
	var t: float = m.ui_clock
	var c0: Color = v.ECOLORS[int(v.pair[0])]
	var c1: Color = v.ECOLORS[int(v.pair[1])]
	var mix: Color = c0.lerp(c1, .5)
	var hint: String = v.notice if v.notice != "" else "어혼 두 개를 선택하세요"
	m._text(hint, Vector2(cx, y + 9), 9, Color("9b4329") if v.notice != "" else INK, true, 234)
	# 무대: 가장자리를 깎은 어두운 배경(목재 테두리 없음)
	var top: float = y + 13
	var h: float = zy + Z - top + 2
	m._ui_rect(Rect2(17, top + 3, 236, h - 6), NAVY)
	m._ui_rect(Rect2(20, top, 230, h), NAVY)
	m._ui_rect(Rect2(17, top + h * .55, 236, h * .45 - 3), Color(.1, .06, .22, .5))
	m._ui_rect(Rect2(20, top, 230, 1), Color(.35, .6, .8, .5))
	# 재료 두 칸(가운데로 모아 배치)
	var slots: Array[Rect2] = []
	for i in 2:
		var r := Rect2(cx + (i * 2 - 1) * (S / 2.0 + 13) - S / 2.0, y + 18, S, S)
		var col: Color = v.ECOLORS[int(v.pair[i])]
		ellipse(m, r.get_center(), S * .8, S * .8, Color(col.r, col.g, col.b, .16))
		m._ui_rect(r, Color(col.r, col.g, col.b, .9 if v.pair_slot == i else .5))
		m._ui_rect(r.grow(-1), Color("0b2230"))
		if v.pair_slot == i:
			m._ui_rect(r.grow(-1), GOLD, false, 1)
		m._ui_texture_rect(v.textures[v.EFILES[int(v.pair[i])]], r.grow(-5))
		var b := Rect2(r.end.x - 9, r.position.y - 3, 12, 10)
		m._ui_rect(b, GOLD if v.pair_slot == i else Color("8a7a66"))
		m._text(str(i + 1), b.position + Vector2(6, 8), 7, Color("2a1a0c"), true, 12)
		v.rects["pair:%d" % i] = r
		slots.append(r)
	var mid := Vector2(cx, y + 18 + S / 2.0)
	var pl: float = .6 + .4 * sin(t * 3)
	m._ui_rect(Rect2(mid - Vector2(5, 1), Vector2(10, 2)), Color(1, .9, .6, pl))
	m._ui_rect(Rect2(mid - Vector2(1, 5), Vector2(2, 10)), Color(1, .9, .6, pl))
	# 마법진(발밑) + 오라
	var ctr := Vector2(cx, zy + Z * .5)
	var feet := Vector2(cx, zy + Z * .74)
	var rx: float = minf(88.0, 70.0 + Z * .2)
	var ry: float = Z * .2
	ellipse(m, ctr, rx * .8, Z * .5, Color(mix.r, mix.g, mix.b, .07))
	ellipse(m, ctr, rx * .55, Z * .4, Color(mix.r, mix.g, mix.b, .09 + .03 * sin(t * 2)))
	ring(m, feet, rx, ry, 56, t * .25, c0, c1, .55)
	ring(m, feet, rx * .66, ry * .66, 36, -t * .4, c1, c0, .5)
	star_shape(m, feet, rx * .86, ry * .86, t * .3, Color(mix.r, mix.g, mix.b, .34))
	for k in 6:
		var a: float = k * TAU / 6.0 + t * .25
		var p: Vector2 = feet + Vector2(cos(a) * rx * 1.0, sin(a) * ry * 1.0)
		var tw: float = 1.5 + absf(sin(t * 4 + k))
		var col2: Color = c0.lerp(c1, .5 + .5 * sin(a))
		m._ui_rect(Rect2(p.round() - Vector2(tw, .5), Vector2(tw * 2, 1.5)), Color(col2.r, col2.g, col2.b, .9))
		m._ui_rect(Rect2(p.round() - Vector2(.5, tw), Vector2(1.5, tw * 2)), Color(col2.r, col2.g, col2.b, .9))
	# 에너지 연결: 두 재료에서 곡선을 그리며 결과 병사 머리 위로 모인다
	var target := Vector2(cx, zy + Z * .2)
	for i in 2:
		var a0: Vector2 = slots[i].get_center() + Vector2(0, S / 2.0 + 2)
		var ctl := Vector2(a0.x + (a0.x - cx) * .9, a0.y + (target.y - a0.y) * .55)
		var col3: Color = v.ECOLORS[int(v.pair[i])]
		for k in 22:
			var p2: Vector2 = bez(a0, ctl, target, k / 21.0)
			dot(m, p2, 1.0, Color(col3.r, col3.g, col3.b, .28))
		for k in 7:
			var u: float = fmod(float(k) / 7.0 + t * .55, 1.0)
			var p3: Vector2 = bez(a0, ctl, target, u)
			var cc: Color = col3.lerp(mix, u)
			dot(m, p3, 4.0 if k % 3 == 0 else 3.0, Color(cc.r, cc.g, cc.b, .35 + .65 * sin(u * PI)))
			dot(m, p3, 1.0, Color(1, 1, 1, .9))
	ellipse(m, target, 7 + 2 * sin(t * 5), 5, Color(mix.r, mix.g, mix.b, .3))
	# 결과 병사(핵심)
	var id: int = d.recipe(int(v.pair[0]), int(v.pair[1]))
	var u: Dictionary = d.catalog.soldiers[id]
	var found: bool = d.is_discovered(id)
	var nm: String = "아직 만들지 않은 병사"
	if found:
		v.sprite(m, id, Rect2(cx - 66, zy + 1, 132, Z - 6), int(t * 7), 1.0, 1, true)
		nm = str(u.name)
	else:
		m._text("?", Vector2(cx, feet.y - 6), 34, Color("b6ccc9"), true, 60)
	v.rects["preview"] = Rect2(cx - 66, zy, 132, Z)
	# 반짝이는 도트 입자
	for i in 16:
		var ph: float = fmod(t * .22 + i * .381, 1.0)
		var px: float = cx - 92 + fmod(i * 47.0, 184.0)
		var py: float = feet.y + 6 - ph * (Z * .9)
		var cc2: Color = [c0, c1, Color.WHITE, mix][i % 4]
		dot(m, Vector2(px, py), 2.0 if i % 3 else 3.0, Color(cc2.r, cc2.g, cc2.b, sin(ph * PI) * .85))
	# 이름 · 역할: 결과 바로 아래
	var ny: float = zy + Z + 12
	if found:
		var role: String = v.ROLES[u.role]
		var wn: float = m._text_w(nm, 10)
		var wr: float = m._text_w(role, 8)
		var total: float = 12 + wn + 6 + wr
		var x0: float = cx - total / 2.0
		m._ui_texture_rect(v.textures["role_" + str(u.role)], Rect2(x0, ny - 9, 11, 11))
		m._text(nm, Vector2(x0 + 14, ny), 10, INK, false, wn + 2)
		m._text(role, Vector2(x0 + 14 + wn + 6, ny), 8, Color("8a5a2a"), false, wr + 2)
	else:
		m._text(nm, Vector2(cx, ny), 10, INK, true, 220)
	# 스킬 설명: 별도의 가는 정보 띠
	var sr := Rect2(24, zy + Z + 17, 222, 30)
	var mc: float = sr.size.y / 2.0
	m._ui_rect(sr, Color("e6d3a2"))
	m._ui_rect(Rect2(sr.position, Vector2(sr.size.x, 1)), Color("c7a96c"))
	m._ui_rect(Rect2(sr.position + Vector2(0, sr.size.y - 1), Vector2(sr.size.x, 1)), Color("c7a96c"))
	m._ui_rect(Rect2(sr.position + Vector2(5, mc - 7), Vector2(26, 14)), Color("7a4f26"))
	m._text("효과", sr.position + Vector2(18, mc + 4), 7, Color("fff0d1"), true, 26)
	var dl: PackedStringArray = (m._ui_wrap(str(d.TIER_SKILLS.info(id, 1).description), 7, 178, 2) if found else "연성하면 알 수 있어요").split("\n")
	for li in dl.size():
		var ly: float = mc + 4 if dl.size() == 1 else mc - 2 + li * 11
		m._text(dl[li], sr.position + Vector2(38, ly), 7, INK, false, 178)
	# 보유 어혼 5종: 그림 · 속성명 · 수량이 한 카드에
	var oy: float = L.owned_y
	for i in 5:
		var r := Rect2(17 + i * 48, oy, 44, 46)
		var col4: Color = v.ECOLORS[i]
		var chosen: bool = i in v.pair
		m._ui_rect(r, GOLD if chosen else Color(col4.r, col4.g, col4.b, .55))
		m._ui_rect(r.grow(-(2 if chosen else 1)), Color("0b2230"))
		m._ui_rect(Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6, 1)), Color(col4.r, col4.g, col4.b, .35))
		m._ui_texture_rect(v.textures[v.EFILES[i]], Rect2(r.position + Vector2(10, 5), Vector2(24, 24)))
		m._text(d.ELEMENTS[i], r.position + Vector2(13, 41), 8, Color(col4.r, col4.g, col4.b).lightened(.35), true, 22)
		m._text(str(d.souls[i]), r.position + Vector2(33, 41), 8, Color("fff0d1") if int(d.souls[i]) > 0 else Color("e0705a"), true, 20)
		if chosen:
			var n: int = 2 if (int(v.pair[0]) == i and int(v.pair[1]) == i) else 1
			var b := Rect2(r.end.x - 15, r.position.y - 3, 17, 11)
			m._ui_rect(b, GOLD)
			m._text("×%d" % n, b.position + Vector2(8.5, 9), 7, Color("2a1a0c"), true, 17)
		v.rects["element:%d" % i] = r
	# 연성하기: 제목과 소모 안내를 나눈다
	var a: int = int(v.pair[0])
	var b2: int = int(v.pair[1])
	var ok: bool = int(d.souls[a]) >= 1 and int(d.souls[b2]) >= (2 if a == b2 else 1)
	v.primary(m, "craft", Rect2(18, float(L.craft_y), 234, 24), "연성하기", ok)
	var cost: String = ("%s 어혼 2개" % d.ELEMENTS[a]) if a == b2 else ("%s 1 + %s 1" % [d.ELEMENTS[a], d.ELEMENTS[b2]])
	m._text("소모 · " + cost if ok else "어혼이 부족해요 · " + cost, Vector2(cx, float(L.craft_y) + 36), 8, INK if ok else Color("9b4329"), true, 234)
