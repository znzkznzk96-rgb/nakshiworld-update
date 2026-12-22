extends RefCounted
# 낚시 상점(장비·미끼·어혼·팔기) 화면. 가격·효과·확률·해금 조건은 기존 데이터를 그대로 읽어 그리기만 한다.
const INK := Color("382619")
const SUB := Color("675c4b")
const CREAM := Color("fff0d1")
const TEAL := Color("0f6f73")
const GOLD := Color("8a5a14")
const GREEN := Color("2f7a3c")
const GRAY := Color("817767")
const PLATE := Color("e6d6b0")
const Art = preload("res://addons/reservoir/shop_restyle.gd")
const MU = preload("res://addons/reservoir/market_ui.gd")

static func lock(m, p: Vector2, c: Color = GRAY) -> void:
	m._ui_rect(Rect2(p + Vector2(0, 4), Vector2(7, 5)), c)
	m._ui_rect(Rect2(p + Vector2(1, 1), Vector2(1, 3)), c);m._ui_rect(Rect2(p + Vector2(5, 1), Vector2(1, 3)), c)
	m._ui_rect(Rect2(p + Vector2(2, 0), Vector2(3, 1)), c)

static func check(m, p: Vector2) -> void:
	m._ui_rect(Rect2(p, Vector2(11, 11)), TEAL)
	for k in [[2, 5], [3, 6], [4, 7], [5, 6], [6, 5], [7, 4], [8, 3]]:
		m._ui_rect(Rect2(p + Vector2(k[0], k[1] - 1), Vector2(1, 2)), CREAM)

static func fit(tex: Texture2D, box: Rect2, step: bool = true) -> Rect2:
	var s := tex.get_size()
	var k := minf(box.size.x / s.x, box.size.y / s.y)
	if step and k >= 1.0: k = floorf(k * 2.0) / 2.0
	var sz := (s * k).round()
	return Rect2((box.get_center() - sz / 2).round(), sz)

static func plate(m, r: Rect2) -> void:
	m._ui_rect(r, PLATE);m._ui_rect(r, Color("c8b184"), false, 1.0)

static func scale_price(m, b: Rect2, price: int, label: String, col: Color, sub: Color) -> void:
	m._ui_texture_rect(m.icons.scale, Rect2(b.position + Vector2(4, (b.size.y - 18) / 2), Vector2(18, 18)), false)
	var t := MU.num(price)
	m._text(t, Vector2(b.end.x - 6 - m._text_w(label, 9) - 4 - m._text_w(t, 10), b.position.y + b.size.y / 2 + 4), 10, col)
	m._text(label, Vector2(b.end.x - 6 - m._text_w(label, 9), b.position.y + b.size.y / 2 + 4), 9, sub)

static func tabs(v, m, r: Rect2) -> float:
	var defs := [["sell", "장비", v.tool_icons.reel], ["bait", "미끼", v.tool_icons.worm], ["pouches", "어혼", preload("res://addons/reservoir/soul_pouch_shop.gd").icon()], ["gear_sell", "팔기", m.icons.scale]]
	var y := r.position.y + 57
	for i in 4:
		var tb := Rect2(r.position.x + 12 + i * 58, y, 55, 28)
		var on: bool = v.tab == defs[i][0]
		if on: Art.draw_art(m, "teal", tb);m._ui_rect(tb.grow(-1), Color("d9a94a"), false, 1.0)
		else: Art.draw_art(m, "card", tb)
		m._ui_texture_rect(defs[i][2], Rect2(tb.position + Vector2(5, 6), Vector2(16, 16)), false)
		m._text(defs[i][1], Vector2(tb.position.x + 24, tb.position.y + 19), 10, CREAM if on else Color("6e5c49"), false, 28)
		v.rects.rows.append([tb, "tab:" + defs[i][0]])
	return y + 37

static func draw(v, m, r: Rect2) -> void:
	var y := tabs(v, m, r)
	var avail := r.end.y - 10 - y
	match v.tab:
		"sell": equipment(v, m, r, y, avail)
		"bait": bait(v, m, r, y, avail)
		"pouches": pouch(v, m, r, y, avail)
		"gear_sell": resale(v, m, r, y, avail)

# ───────────────────────── 장비 ─────────────────────────
static func equipment(v, m, r: Rect2, y: float, avail: float) -> void:
	var rs = m.region_shop
	var x0 := r.position.x + 12
	m._text("낚시터 파츠 · " + rs.SPOTS.NAMES[rs.region], Vector2(x0 + 2, y + 8), 10, INK, false, 150)
	if rs.region != m.active_region:
		var s := "열람 중 · 현재는 %d" % (m.active_region + 1)
		m._text(s, Vector2(r.end.x - 14 - m._text_w(s, 8), y + 8), 8, GOLD)
	y += 13
	for n in 6:
		var b := Rect2(x0 + n * 38, y, 35, 26)
		var tex: Texture2D = m.spots.images[n]
		var ts := tex.get_size();var k := maxf(35.0 / ts.x, 26.0 / ts.y)
		var src := Rect2((ts - Vector2(35, 26) / k) / 2, Vector2(35, 26) / k)
		m._ui_texture_rect_region(tex, b, src)
		if not rs.is_unlocked(n):
			m._ui_rect(b, Color(0.05, 0.06, 0.1, 0.62));lock(m, b.position + Vector2(14, 8), Color("d8cdb4"))
		m._ui_rect(Rect2(b.position, Vector2(9, 9)), Color(0.08, 0.06, 0.04, 0.8))
		m._text(str(n + 1), b.position + Vector2(5, 8), 8, CREAM, true, 8)
		m._ui_rect(b.grow(1), Color("e8b84a") if n == rs.region else Color("5a3d24"), false, 2.0 if n == rs.region else 1.0)
		v.rects.rows.append([b, "region:%d" % n])
	y += 33
	var bag_h := 120.0 if avail >= 330 else 62.0   # 낮은 화면에서는 가방 업그레이드를 한 줄로
	var ch: float = clampf(floorf((avail - 46 - bag_h - 12) / 2.0), 74, 88)
	for slot in 4:
		var key: String = rs.part_key(rs.region, slot)
		var owned: bool = key in m.parts_owned
		var prev := true
		for j in slot:
			if rs.part_key(rs.region, j) not in m.equipment.unlocked_parts: prev = false
		var avail_p: bool = rs.is_unlocked(rs.region) and prev
		var cost: int = rs.price(m, rs.region, slot)
		var c := Rect2(x0 + (slot % 2) * 118, y + floori(slot / 2.0) * (ch + 4), 114, ch)
		Art.draw_art(m, "card", c)
		var equipped: bool = key in m.equipment.active_parts
		m._text(v.PARTS[slot][1], c.position + Vector2(10, 14), 8, SUB)
		if equipped: check(m, c.position + Vector2(c.size.x - 19, 7))
		var pl := Rect2(c.position + Vector2(c.size.x / 2 - 24, 15), Vector2(48, ch - 56))
		plate(m, pl)
		var ic: Texture2D = rs.icon(m, rs.region, slot)
		var dim := not avail_p and not owned
		m._ui_texture_rect(ic, fit(ic, pl.grow(-2)), false, Color(0.5, 0.5, 0.55) if dim else Color.WHITE)
		m._text(v._short(m, rs.TITLES[rs.region] + " " + v.PARTS[slot][1], 10, 104), Vector2(c.get_center().x, c.end.y - 31), 10, INK if not dim else GRAY, true, 104)
		m._text(["★2 입질 해금", "★3 입질 해금", "★4 입질 해금", "주인 낚시 준비"][slot], Vector2(c.get_center().x, c.end.y - 20), 8, SUB, true, 104)
		if owned:
			m._text("장착 중" if equipped else "보유 중", Vector2(c.get_center().x, c.end.y - 5), 9, TEAL if equipped else SUB, true, 100)
		elif not rs.is_unlocked(rs.region):
			lock(m, Vector2(c.get_center().x - 22, c.end.y - 12));m._text("잠김", Vector2(c.get_center().x + 6, c.end.y - 5), 9, GRAY, true, 60)
		elif not prev:
			lock(m, Vector2(c.get_center().x - 32, c.end.y - 12));m._text("이전 파츠 필요", Vector2(c.get_center().x + 6, c.end.y - 5), 8, GRAY, true, 74)
		else:
			var b := Rect2(c.position.x + 8, c.end.y - 17, c.size.x - 16, 15)
			m._ui_style_box(v.active_style.header, b)
			var t := MU.num(cost)
			m._ui_texture_rect(m.icons.scale, Rect2(b.position + Vector2(2, -1), Vector2(16, 16)), false)
			m._text(t, Vector2(b.end.x - 4 - m._text_w(t, 9), b.position.y + 11), 9, CREAM if m.gold >= cost else Color("e0a090"))
			v.rects.rows.append([b, "rpart:%d:%d" % [rs.region, slot]])
		v.rects["part:%d" % slot] = c
	y += 2 * ch + 10
	bag_box(v, m, r, y, bag_h)

static func bag_box(v, m, r: Rect2, y: float, h: float) -> void:
	var box := Rect2(r.position.x + 12, y, r.size.x - 24, h)
	Art.draw_art(m, "card", box)
	m._text("보관 장비 업그레이드", Vector2(box.position.x + 8, y + 12), 9, SUB)
	var cur: int = m.equipment.bag_progress
	var nx: int = cur + 1
	var EA = preload("res://addons/reservoir/equipment_art.gd")
	if h < 100:
		var sb := Rect2(box.position + Vector2(8, 16), Vector2(32, 32))
		plate(m, sb)
		if cur > 0 and v.tool_icons.has(EA.container_name(cur)):
			var si: Texture2D = v.tool_icons[EA.container_name(cur)];m._ui_texture_rect(si, fit(si, sb.grow(-3)), false)
		else: m._text("맨손", sb.get_center() + Vector2(0, 4), 8, SUB, true, 30)
		if nx >= m.BAG_CAP.size():
			m._text("지금은 이게 최고예요", Vector2(box.position.x + 52, y + 34), 10, TEAL, false, box.size.x - 60);return
		var sn := Rect2(box.position + Vector2(48, 16), Vector2(32, 32))
		m._ui_rect(sn.grow(1), Color("e8b84a"), false, 1.0);plate(m, sn)
		var sni: Texture2D = v.tool_icons[EA.container_name(nx)];m._ui_texture_rect(sni, fit(sni, sn.grow(-3)), false)
		m._text(m.BAG_NAME[nx], Vector2(box.position.x + 88, y + 25), 9, INK, false, box.size.x - 96)
		m._text("용량 +%s" % m._wtxt(m.BAG_CAP[nx] - m.bag_cap()), Vector2(box.position.x + 88, y + 35), 8, GREEN, false, box.size.x - 96)
		var sbuy := Rect2(box.position.x + 88, y + h - 24, box.size.x - 96, 20)
		m._ui_style_box(v.active_style.header, sbuy)
		m._ui_texture_rect(m.icons.scale, Rect2(sbuy.position + Vector2(2, 1), Vector2(18, 18)), false)
		m._text("%s · 구매" % MU.num(m.BAG_PRICE[nx]), Vector2(sbuy.position.x + 24, sbuy.position.y + 14), 9, CREAM if m.gold >= m.BAG_PRICE[nx] else Color("e0a090"))
		v.rects.rows.append([sbuy, "bag"]);return
	var cb := Rect2(box.position + Vector2(10, 20), Vector2(40, 40))
	plate(m, cb)
	if cur > 0 and v.tool_icons.has(EA.container_name(cur)):
		var ci: Texture2D = v.tool_icons[EA.container_name(cur)];m._ui_texture_rect(ci, fit(ci, cb.grow(-3)), false)
	else: m._text("맨손", cb.get_center() + Vector2(0, 4), 9, SUB, true, 36)
	if nx >= m.BAG_CAP.size():
		m._text("지금은 이게 최고예요", Vector2(box.get_center().x + 20, y + 44), 10, TEAL, true, 150)
		m._text("%s %s" % [m.BAG_NAME[cur], m._wtxt(m.bag_cap())], Vector2(box.get_center().x + 20, y + 60), 9, SUB, true, 150)
		return
	var nb := Rect2(box.end - Vector2(60, 0) - Vector2(0, h - 17), Vector2(50, 48))
	m._ui_rect(Rect2(nb.position + Vector2(-2, -2), nb.size + Vector2(4, 4)), Color("e8b84a"), false, 1.0)
	plate(m, nb)
	var ni: Texture2D = v.tool_icons[EA.container_name(nx)];m._ui_texture_rect(ni, fit(ni, nb.grow(-3)), false)
	# 화살표
	var ax := box.position.x + 62
	for k in 6: m._ui_rect(Rect2(Vector2(ax + k, y + 42), Vector2(1, 2)), SUB)
	m._ui_rect(Rect2(Vector2(ax + 6, y + 40), Vector2(1, 6)), SUB);m._ui_rect(Rect2(Vector2(ax + 7, y + 41), Vector2(1, 4)), SUB);m._ui_rect(Rect2(Vector2(ax + 8, y + 42), Vector2(1, 2)), SUB)
	m._text(m.BAG_NAME[cur] if cur > 0 else "맨손", Vector2(cb.get_center().x, y + 70), 8, SUB, true, 60)
	m._text(m._wtxt(m.bag_cap()), Vector2(cb.get_center().x, y + 80), 8, SUB, true, 60)
	m._text(m.BAG_NAME[nx], Vector2(nb.get_center().x, y + 76), 8, INK, true, 62)
	m._text(m._wtxt(m.BAG_CAP[nx]), Vector2(nb.get_center().x, y + 86), 8, INK, true, 62)
	m._text("보관 용량 +%s" % m._wtxt(m.BAG_CAP[nx] - m.bag_cap()), Vector2(box.get_center().x, y + 38), 9, GREEN, true, 60)
	var buy := Rect2(box.position.x + 10, y + h - 25, box.size.x - 20, 21)
	var ok: bool = m.gold >= m.BAG_PRICE[nx]
	m._ui_style_box(v.active_style.header, buy)
	m._ui_texture_rect(m.icons.scale, Rect2(buy.position + Vector2(52, 1), Vector2(18, 18)), false)
	m._text("%s · 구매하기" % MU.num(m.BAG_PRICE[nx]), Vector2(buy.position.x + 74, buy.position.y + 15), 10, CREAM if ok else Color("e0a090"))
	v.rects.rows.append([buy, "bag"])

# ───────────────────────── 미끼 ─────────────────────────
static func effect(m, i: int) -> String:
	var s: String = m.region_shop.bait_description(m, i)
	return s.get_slice(" · ", 1) if s.contains(" · ") else s

static var others_open := false

# 미끼 한 줄(구매 가능한 미끼). 이 낚시터 전용이면 금색 테두리로 강조한다.
static func bait_row(v, m, x0: float, w: float, y: float, i: int, sel: int, glow: bool, h: float = 34.0) -> float:
	var rs = m.region_shop
	var c := Rect2(x0, y, w, h)
	Art.draw_art(m, "card", c)
	if glow: m._ui_rect(c, Color("d9a94a"), false, 1.0)
	var ibx := Rect2(c.position + Vector2(4, 3), Vector2(h - 6, h - 6))
	plate(m, ibx)
	var tex: Texture2D = rs.bait_icon(i)
	m._ui_texture_rect(tex, fit(tex, ibx.grow(-2), false), false)
	var nm: String = rs.BAIT_NAMES[i]
	m._text(nm, c.position + Vector2(h + 3, 13 if h >= 34 else 12), 10, INK, false, 90)
	m._text(effect(m, i), c.position + Vector2(h + 3, 27 if h >= 34 else 25), 8, SUB, false, 104)
	var cnt := "%d개" % rs.stock(m, i)
	m._text(cnt, Vector2(c.end.x - 96 - m._text_w(cnt, 8), c.position.y + (13 if h >= 34 else 12)), 8, SUB)
	var b := Rect2(c.end.x - 90, c.position.y + 4, 84, h - 8)
	m._ui_style_box(v.active_style.header, b)
	scale_price(m, b, rs.BAIT_PRICES[i], "구매", CREAM if m.gold >= rs.BAIT_PRICES[i] else Color("e0a090"), Color("f1d9a6"))
	v.rects.rows.append([b, "bait:%d:1" % i])
	if rs.stock(m, i) > 0: v.rects.rows.append([Rect2(c.position, Vector2(c.size.x - 96, h)), "baitselect:%d" % i])
	if i == sel:
		m._ui_rect(Rect2(c.position + Vector2(1, 1), Vector2(3, h - 2)), TEAL)
		m._ui_rect(ibx, TEAL, false, 2.0)
	return h + 3

# 다른 낚시터 미끼 칸(작게). 해금 전이면 잠금 표시.
static func bait_tile(v, m, c: Rect2, i: int) -> void:
	var rs = m.region_shop
	var open: bool = rs.bait_unlocked(i)
	Art.draw_art(m, "card", c)
	var ibx := Rect2(c.position + Vector2(3, 3), Vector2(c.size.y - 6, c.size.y - 6))
	plate(m, ibx)
	var tex: Texture2D = rs.bait_icon(i)
	m._ui_texture_rect(tex, fit(tex, ibx.grow(-2), false), false, Color.WHITE if open else Color(0.42, 0.42, 0.48))
	m._text(rs.BAIT_NAMES[i], c.position + Vector2(c.size.y + 1, 14), 9, INK if open else GRAY, false, c.size.x - c.size.y - 4)
	if open:
		var t := MU.num(rs.BAIT_PRICES[i])
		m._ui_texture_rect(m.icons.scale, Rect2(c.position + Vector2(c.size.y + 1, 18), Vector2(12, 12)), false)
		m._text(t, c.position + Vector2(c.size.y + 15, 28), 9, GOLD, false, c.size.x - c.size.y - 18)
		v.rects.rows.append([c, "bait:%d:1" % i])
	else:
		lock(m, c.position + Vector2(c.size.y + 1, 20), GRAY)
		m._text("잠김", c.position + Vector2(c.size.y + 12, 28), 8, GRAY)

static func bait(v, m, r: Rect2, y: float, avail: float) -> void:
	var rs = m.region_shop
	var x0 := r.position.x + 12
	var w := r.size.x - 24
	var sel: int = rs.selected_bait
	var usable: bool = sel >= 0 and rs.bait_usable(m, sel)
	# 현재 미끼 선반 (낮은 화면에서 다른 낚시터 미끼를 펼치면 5곳이 다 들어가게 숨긴다)
	if avail >= 300 or not others_open:
		var shelf := Rect2(x0, y, w, 42)
		Art.draw_art(m, "card", shelf)
		m._ui_rect(Rect2(shelf.position.x + 4, shelf.end.y - 4, w - 8, 2), Color("8a6238"))
		var ib := Rect2(shelf.position + Vector2(6, 5), Vector2(32, 32))
		plate(m, ib)
		if sel >= 0: m._ui_texture_rect(rs.bait_icon(sel), fit(rs.bait_icon(sel), ib.grow(-2), false), false)
		var stock: int = rs.stock(m, sel)
		m._text(("사용 미끼 · " + rs.BAIT_NAMES[sel]) if sel >= 0 else "사용 미끼 · 빈 바늘", Vector2(shelf.position.x + 44, y + 16), 10, INK, false, 150)
		var line := "빈 바늘로 낚시해요"
		if sel >= 0: line = "여기선 못 써요 · 빈 바늘" if not usable else (effect(m, sel) if stock > 0 else "소진 · 빈 바늘 사용 중")
		m._text(line, Vector2(shelf.position.x + 44, y + 31), 8, SUB if (stock > 0 and usable) or sel < 0 else Color("a0442e"), false, 128)
		m._text("남은", Vector2(shelf.end.x - 46, y + 16), 8, SUB, true, 30)
		m._text(str(stock if sel >= 0 else 0), Vector2(shelf.end.x - 24, y + 34), 16, INK if stock > 0 and usable else Color("a0442e"), true, 34)
		y += 48
	var here: int = m.active_region
	var rh := 34.0 if avail >= 300 else 30.0   # 낮은 화면에서는 줄 높이를 줄인다
	if not others_open:
		m._text("공용 미끼 · 모든 낚시터", Vector2(x0 + 2, y + 10), 9, SUB)
		y += 14
		for i in 3: y += bait_row(v, m, x0, w, y, i, sel, false, rh)
		m._ui_rect(Rect2(x0, y + 2, w, 1), Color("b79a72"))
		m._text("이 낚시터 미끼 · " + rs.SPOTS.NAMES[here], Vector2(x0 + 2, y + 14), 9, GOLD)
		y += 18
		for i in rs.SPOT_BAITS[here]: y += bait_row(v, m, x0, w, y, i, sel, true, rh)
		var tg := Rect2(x0, y + 1, w, 24)
		Art.draw_art(m, "card", tg)
		m._text("다른 낚시터 미끼 보기  ▼", tg.get_center() + Vector2(0, 4), 9, SUB, true, w - 8)
		v.rects.rows.append([tg, "baitmore:1"])
	else:
		var tg := Rect2(x0, y, w, 24)
		Art.draw_art(m, "card", tg)
		m._text("접기  ▲  다른 낚시터 미끼", tg.get_center() + Vector2(0, 4), 9, SUB, true, w - 8)
		v.rects.rows.append([tg, "baitmore:0"])
		y += 28
		for n in rs.SPOT_BAITS.size():
			if n == here: continue
			m._text("%d · %s" % [n + 1, rs.SPOTS.NAMES[n]], Vector2(x0 + 2, y + 10), 9, INK if rs.is_unlocked(n) else GRAY)
			if not rs.is_unlocked(n): lock(m, Vector2(x0 + 6 + m._text_w("%d · %s" % [n + 1, rs.SPOTS.NAMES[n]], 9), y + 3), GRAY)
			y += 14
			var tw := (w - 4) / 2.0
			for k in 2: bait_tile(v, m, Rect2(x0 + k * (tw + 4), y, tw, 34), rs.SPOT_BAITS[n][k])
			y += 38
	if avail >= 300: m._text("이름을 눌러 선택 · 소진 시 빈 바늘", Vector2(135, r.end.y - 12), 8, SUB, true, 230)

# ───────────────────────── 어혼 ─────────────────────────
static func pouch(v, m, r: Rect2, y: float, avail: float) -> void:
	var d = m.expedition.data
	var x0 := r.position.x + 12
	var w := r.size.x - 24
	var sh := clampf(avail - 178, 96, 112)
	var show := Rect2(x0, y, w, sh)
	m._ui_rect(show, Color("0b2230"));m._ui_rect(Rect2(show.position, Vector2(w, sh * 0.5)), Color("0d2c3a"))
	m._ui_rect(show, Color("d9a94a"), false, 1.0);m._ui_rect(show.grow(-2), Color("1d4a55"), false, 1.0)
	var cc := show.position + Vector2(w / 2, sh * 0.52)
	var tm: float = Time.get_ticks_msec() / 1000.0   # 연출용 시간(저장·확률과 무관)
	for ring in [[58.0, 22.0, 28, 0.35], [38.0, 14.0, 20, -0.55]]:
		for k in ring[2]:
			var a: float = k * TAU / ring[2] + tm * ring[3]
			var tw: float = 0.18 + 0.16 * (0.5 + 0.5 * sin(tm * 2.0 + k))
			m._ui_rect(Rect2((cc + Vector2(cos(a) * ring[0], sin(a) * ring[1])).round(), Vector2(2, 1)), Color(0.35, 0.75, 0.8, tw))
	for k in 8:
		var a2: float = k * TAU / 8 + 0.4 + tm * 0.5
		var tw2: float = 0.2 + 0.3 * (0.5 + 0.5 * sin(tm * 3.0 + k * 1.7))
		m._ui_rect(Rect2((cc + Vector2(cos(a2) * 62, sin(a2) * 24)).round(), Vector2(2, 2)), Color(0.5, 0.85, 0.85, tw2))
	for k in 12:
		var rise: float = fposmod(k * 17.0 + tm * 12.0, 46.0)
		var q := Vector2(sin(k * 2.7 + tm * 0.6) * 56, -8 - rise)
		m._ui_rect(Rect2((cc + q).round(), Vector2(2, 2)), Color(0.6, 0.95, 0.95, 0.6 * (1.0 - rise / 46.0)))
	for k in 5: m._ui_rect(Rect2(cc + Vector2(-26 + k * 3, 21 + k), Vector2(52 - k * 6, 2)), Color(0.02, 0.06, 0.1, 0.55 - k * 0.07))
	var bob: float = roundf(sin(tm * 2.0) * 1.5)
	m._ui_rect(Rect2((cc + Vector2(-9, -26 + bob)).round(), Vector2(18, 10)), Color(0.4, 0.9, 0.95, 0.10 + 0.08 * sin(tm * 3.0)))
	var pic: Texture2D = preload("res://addons/reservoir/soul_pouch_shop.gd").icon()
	m._ui_texture_rect(pic, Rect2(cc + Vector2(-32, -44 + bob), Vector2(64, 64)), false)
	m._text("어혼 주머니", Vector2(show.get_center().x, show.end.y - 22), 12, CREAM, true, 200)
	m._text("개봉 시 무작위 어혼 1개", Vector2(show.get_center().x, show.end.y - 8), 9, Color("a8d8d4"), true, 200)
	y += sh + 5
	for i in 5:
		var cx := x0 + 23 + i * 46
		var t: Texture2D = m.expedition.textures[m.expedition.EFILES[i]]
		m._ui_texture_rect(t, Rect2(cx - 14, y, 28, 28), false)
		m._text("%s 20%%" % d.ELEMENTS[i], Vector2(cx, y + 38), 8, INK, true, 44)
	y += 44
	var own := "보유 " + MU.num(m.gold)
	m._ui_texture_rect(m.icons.scale, Rect2(x0 + 2, y - 3, 14, 14), false)
	m._text(own, Vector2(x0 + 19, y + 8), 9, SUB)
	m._text("1개 %d비늘" % d.POUCH_PRICE, Vector2(r.end.x - 14 - m._text_w("1개 %d비늘" % d.POUCH_PRICE, 9), y + 8), 9, SUB)
	y += 13
	for i in 3:
		var n: int = [1, 5, 10][i]
		var b := Rect2(x0 + i * 78, y, 74, 38)
		Art.draw_art(m, "button", b)
		var cost: int = d.POUCH_PRICE * n
		var ok: bool = m.gold >= cost
		m._text("%d개 구매" % n, Vector2(b.get_center().x, b.position.y + 15), 10, CREAM if ok else Color("c9b9a0"), true, 66)
		m._ui_texture_rect(m.icons.scale, Rect2(b.position + Vector2(8, 19), Vector2(14, 14)), false)
		m._text(MU.num(cost), Vector2(b.end.x - 8 - m._text_w(MU.num(cost), 10), b.position.y + 31), 10, Color("ffe08a") if ok else Color("c9b9a0"))
		v.rects.rows.append([b, "soul_pouch:%d" % n])
	y += 43
	m._ui_rect(Rect2(x0, y, w, 3), Color("7a5233"));m._ui_rect(Rect2(x0, y, w, 1), Color("b98a55"))
	y += 8
	m._ui_texture_rect(pic, Rect2(x0 + 2, y - 2, 22, 22), false)
	m._text("보유 주머니", Vector2(x0 + 30, y + 14), 11, INK)
	var cnt := str(d.pouches)
	m._text(cnt, Vector2(r.end.x - 16 - m._text_w(cnt, 16), y + 17), 16, INK)
	y += 26
	for i in 2:
		var b2 := Rect2(x0 + i * 118, y, 114, 28)
		var on: bool = d.pouches > 0
		Art.draw_art(m, "button" if on else "card", b2)
		m._text(["1개 열기", "모두 열기"][i], b2.get_center() + Vector2(0, 4), 10, CREAM if on else GRAY, true, 100)
		if on: v.rects.rows.append([b2, "pouch_open:%d" % [1, 0][i]])

# ───────────────────────── 팔기 ─────────────────────────
static func resale(v, m, r: Rect2, y: float, avail: float) -> void:
	var eq = m.equipment
	var list: Array = eq.entries(m, false).filter(func(d): return int(d.price) > 0)
	var x0 := r.position.x + 12
	var w := r.size.x - 24
	var total := 0
	for d in list: total += int(d.price)
	var sb := Rect2(x0, y, w, 44)
	Art.draw_art(m, "card", sb)
	m._text("판매 가능 장비 %d개" % list.size(), Vector2(sb.position.x + 8, y + 15), 10, INK)
	m._text("기본 구매가의 50%로 매입", Vector2(sb.position.x + 8, y + 33), 8, SUB)
	var t := MU.num(total)
	m._text("예상 판매 금액", Vector2(sb.end.x - 8 - m._text_w("예상 판매 금액", 8), y + 13), 8, SUB)
	m._ui_texture_rect(m.icons.scale, Rect2(sb.end.x - 12 - m._text_w(t, 15) - 16, y + 19, 18, 18), false)
	m._text(t, Vector2(sb.end.x - 8 - m._text_w(t, 15), y + 35), 15, GOLD)
	y += 50
	var per := 5
	var pages := maxi(1, ceili(list.size() / float(per)))
	eq.sale_page = clampi(eq.sale_page, 0, pages - 1)
	if list.is_empty():
		m._ui_texture_rect(m.icons.m_bag, Rect2(r.get_center().x - 14, y + 30, 28, 28), false)
		m._text("팔 수 있는 탈착 장비가 없어요", Vector2(135, y + 76), 10, SUB, true, 225)
	for i in per:
		var idx: int = eq.sale_page * per + i
		if idx >= list.size(): break
		var e: Dictionary = list[idx]
		var c := Rect2(x0, y + i * 44, w, 40)
		Art.draw_art(m, "card", c)
		var pl := Rect2(c.position + Vector2(4, 4), Vector2(36, 32))
		plate(m, pl)
		m._ui_texture_rect(e.icon, fit(e.icon, pl.grow(-2)), false)
		m._text(v._short(m, e.name, 11, 80), c.position + Vector2(46, 17), 11, INK, false, 80)
		m._text(str(e.desc).replace("보관 ", "보관 장비 "), c.position + Vector2(46, 31), 8, SUB, false, 86)
		var b := Rect2(c.end.x - 94, c.position.y + 5, 90, 30)
		m.sb_btn.modulate_color = Color(1.0, 0.82, 0.5);m._ui_style_box(m.sb_btn, b);m.sb_btn.modulate_color = Color.WHITE
		m._ui_texture_rect(m.icons.scale, Rect2(b.position + Vector2(4, 6), Vector2(18, 18)), false)
		var pt := MU.num(int(e.price))
		m._text(pt, Vector2(b.end.x - 30 - m._text_w(pt, 10), b.position.y + 20), 10, Color("4a2f10"))
		m._text("판매", Vector2(b.end.x - 17, b.position.y + 19), 9, Color("4a2f10"), true, 24)
		if eq.can_sell(m, e.key): v.rects.rows.append([b, "sellgear:" + e.key])
	if pages > 1:
		for i in 2:
			var nb := Rect2(55 + i * 130, r.end.y - 36, 30, 24)
			m._ui_style_box(m.sb_btn, nb);m._text("<" if i == 0 else ">", nb.get_center() + Vector2(0, 4), 10, Color("513b29"), true, 25)
			v.rects.rows.append([nb, "gearpage:-1" if i == 0 else "gearpage:1"])
		m._text("%d / %d" % [eq.sale_page + 1, pages], Vector2(135, r.end.y - 19), 10, INK, true, 70)
	m._text("장착 중인 장비는 판매할 수 없습니다.", Vector2(135, r.end.y - 9), 8, SUB, true, 230)
