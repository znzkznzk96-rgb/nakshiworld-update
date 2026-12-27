extends RefCounted
# 어시장(팔기/손질/재구매) 화면. 거래 계산은 건드리지 않고 그리기와 연출만 맡는다.
const INK := Color("382619")
const SUB := Color("675c4b")
const CREAM := Color("fff0d1")
const BLUE := Color("5f7f96")
const BLUE_INK := Color("23384a")
const PROTECT_GRADE := 2   # 유니크 이상은 '모두 손질'에서 제외
const ROW := 36.0
const PITCH := 44.0
static var flights: Array = []
static var pending_clean: Dictionary = {}
static var rects: Dictionary = {}

static func num(n: int) -> String:
	var s := str(absi(n));var out := ""
	while s.length() > 3: out = "," + s.right(3) + out;s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out

static func gem(m, p: Vector2, g: int) -> void:
	m._ui_rect(Rect2(p, Vector2(9, 9)), Color("3a2414"))
	m._ui_rect(Rect2(p + Vector2(1, 1), Vector2(7, 7)), m._aura_col(g, m.ui_clock * 1000, 1))

## 100만부터는 만·억으로 줄여 쓴 금액
static func short(price: int) -> String: return num(price) if price < 1000000 else "%d만" % (price / 10000) if price < 100000000 else "%.1f억" % (floorf(price / 10000000.0) / 10.0)

# 비늘 아이콘과 겹치지 않게: 6자리는 작은 글씨, 100만부터는 만·억으로 줄여 쓴다
static func price_button(m, b: Rect2, price: int, word: String, ink: Color, word_ink: Color) -> void:
	m._ui_texture_rect(m.icons.scale, Rect2(b.position + Vector2(4, 7), Vector2(15, 15)), false)
	var s := short(price)
	var size := 9 if price >= 100000 and price < 1000000 else 11
	m._text(s, Vector2(b.end.x - 32 - m._text_w(s, size), b.position.y + 20), size, ink)
	m._text(word, Vector2(b.end.x - 17, b.position.y + 19), 9, word_ink, true, 24)

static func tabs(v, m, r: Rect2) -> float:
	var defs := [["sell", "팔기", m.icons.scale], ["clean", "손질", v.tool_icons.soul], ["buyback", "재구매", m.icons.m_book]]
	var y := r.position.y + 57
	for i in 3:
		var tb := Rect2(r.position.x + 13 + i * 77, y, 74, 28)
		var on: bool = v.tab == defs[i][0]
		var art := preload("res://addons/reservoir/shop_restyle.gd")
		if on:
			art.draw_art(m, "teal", tb);m._ui_rect(tb.grow(-1), Color("d9a94a"), false, 1.0)
		else: art.draw_art(m, "card", tb)
		m._ui_texture_rect(defs[i][2], Rect2(tb.position + Vector2(6, 6), Vector2(16, 16)), false)
		m._text(defs[i][1], Vector2(tb.position.x + 26 + 20, tb.position.y + 19), 11, CREAM if on else Color("6e5c49"), true, 40)
		v.rects.rows.append([tb, "tab:" + defs[i][0]])
	return y + 37

static func total_weight(items: Array) -> float:
	var w := 0.0
	for f in items: w += float(f.get("w", 0))
	return w

static func draw(v, m, r: Rect2) -> void:
	body(v, m, r);fly(m)

static func body(v, m, r: Rect2) -> void:
	var y := tabs(v, m, r)
	var lst = v.market_list
	if v.tab == "buyback": buyback(v, m, r, y, lst);return
	var items: Array = m.bag_items()
	var sell: bool = v.tab == "sell"
	var kept := 0;var clean_n := 0;var clean_gain := 0;var total := 0
	for f in items:
		total += int(f.price)
		if int(f.grade) >= PROTECT_GRADE and not v.clean_high: kept += 1
		else: clean_n += 1;clean_gain += v.soul_of(f)
	# 상단 요약(고정)
	if sell:
		m._ui_texture_rect(m.icons.scale, Rect2(r.position.x + 14, y - 1, 16, 16), false)
		m._text("보유 비늘 %s" % num(m.gold), Vector2(r.position.x + 34, y + 11), 11, INK)
		m._text("%d마리 · %s" % [items.size(), m._wtxt(total_weight(items))], Vector2(r.end.x - 14 - m._text_w("%d마리 · %s" % [items.size(), m._wtxt(total_weight(items))], 10), y + 11), 10, SUB)
	else:
		m._ui_texture_rect(v.tool_icons.soul, Rect2(r.position.x + 14, y - 1, 16, 16), false)
		m._text("비늘조각 %s" % num(m.souls), Vector2(r.position.x + 34, y + 11), 11, BLUE_INK)
		m._text("손질 후 되돌릴 수 없어요", Vector2(r.end.x - 14 - m._text_w("손질 후 되돌릴 수 없어요", 9), y + 11), 9, SUB)
	y += 20
	var foot := 70.0 if sell else 92.0
	lst.count = items.size()
	lst.viewport = Rect2(r.position.x + 10, y, r.size.x - 20, maxf(0, r.end.y - foot - 8 - y))
	lst.scroll = clampf(lst.scroll, 0, lst.maximum());lst.visible = []
	if items.is_empty():
		lst.reset()
		m._ui_texture_rect(m.icons.m_bag if m.icons.has("m_bag") else m.icons.scale, Rect2(r.get_center().x - 14, y + 36, 28, 28), false)
		m._text("판매할 물고기가 없어요" if sell else "손질할 물고기가 없어요", Vector2(135, y + 82), 11, SUB, true, 220)
		m._text("낚시를 하고 다시 와요", Vector2(135, y + 98), 9, SUB, true, 220)
		return
	for i in items.size():
		var yy: float = y + i * PITCH - lst.scroll
		if yy < lst.viewport.position.y or yy + ROW > lst.viewport.end.y: continue
		sell_row(v, m, r, yy, items[i], i, sell)
		lst.visible.append(i)
	if lst.maximum() > 0:
		var track := Rect2(r.end.x - 7, lst.viewport.position.y, 2, lst.viewport.size.y)
		m._ui_rect(track, Color("bba387"))
		var thumb := maxf(12, lst.viewport.size.y * lst.viewport.size.y / (lst.count * PITCH - 8))
		m._ui_rect(Rect2(track.position + Vector2(0, (track.size.y - thumb) * lst.scroll / lst.maximum()), Vector2(2, thumb)), Color("705139"))
	footer(v, m, r, sell, items.size(), total, clean_n, clean_gain, kept)

static func fish_cell(m, cell: Rect2, f: Dictionary) -> void:
	m._ui_fish(int(f.sp), Rect2(cell.position + Vector2(3, 3), Vector2(42, 30)))

static func sell_row(v, m, r: Rect2, y: float, f: Dictionary, idx: int, sell: bool) -> void:
	var cell := Rect2(r.position.x + 11, y, r.size.x - 22, ROW)
	m._ui_style_box(v.active_style.card, cell)
	fish_cell(m, cell, f)
	var nm: String = m.FISH_NAME[int(f.sp)] + (" (어깨)" if f.get("shoulder", false) else "")
	m._text(v._short(m, nm, 12, 80), cell.position + Vector2(50, 15), 12, INK, false, 80)
	gem(m, cell.position + Vector2(50, 19), int(f.grade))
	m._text("%s %.1fcm" % [m.GRADE_N[int(f.grade)], float(f.len)], cell.position + Vector2(62, 28), 9, SUB, false, 78)
	var b := Rect2(cell.end.x - 94, y + 4, 90, 28)
	var val: int = int(f.price) if sell else v.soul_of(f)
	if sell:
		m._ui_style_box(v.active_style.header, b)
		price_button(m, b, val, "팔기", CREAM, Color("f1d9a6"))
	else:
		m.sb_btn.modulate_color = Color(0.6, 0.74, 0.88);m._ui_style_box(m.sb_btn, b);m.sb_btn.modulate_color = Color.WHITE
		m._ui_texture_rect(v.tool_icons.soul, Rect2(b.position + Vector2(4, 6), Vector2(18, 18)), false)
		m._text("+%d" % val, Vector2(b.end.x - 32 - m._text_w("+%d" % val, 11), b.position.y + 20), 11, BLUE_INK)
		m._text("손질", Vector2(b.end.x - 17, b.position.y + 19), 9, BLUE_INK, true, 24)
	v.rects.rows.append([b, "%s:%d" % [v.tab, idx]])

static func footer(v, m, r: Rect2, sell: bool, n: int, total: int, clean_n: int, clean_gain: int, kept: int) -> void:
	var fy := r.end.y - (70 if sell else 92)
	m._ui_rect(Rect2(r.position.x + 14, fy, r.size.x - 28, 1), Color("b79a72"))
	if sell:
		m._text("예상 수익", Vector2(r.position.x + 16, fy + 20), 10, SUB)
		var t := "+" + num(total)
		var w: float = m._text_w(t, 16)
		m._ui_texture_rect(m.icons.scale, Rect2(r.end.x - 16 - w - 22, fy + 6, 18, 18), false)
		m._text(t, Vector2(r.end.x - 16 - w, fy + 21), 16, Color("8a5a14"))
		var b := Rect2(r.position.x + 14, fy + 30, r.size.x - 28, 34)
		m._ui_style_box(v.active_style.header, b)
		m._text("모두 팔기 · %d마리" % n, b.get_center() + Vector2(0, 5), 12, CREAM, true, b.size.x - 12)
		v.rects.rows.append([b, "sellall"])
	else:
		# 유니크 이상 포함 스위치
		var sw := Rect2(r.position.x + 16, fy + 8, 12, 12)
		m._ui_rect(sw, Color("f4e7c7"));m._ui_rect(sw, Color("705139"), false, 1.0)
		if v.clean_high: m._ui_rect(sw.grow(-3), Color("a34a40"))
		m._text("유니크 이상 포함", Vector2(r.position.x + 34, fy + 18), 10, INK)
		var note := "함께 손질돼요" if v.clean_high else ("%d마리 남겨요" % kept if kept > 0 else "")
		if note != "": m._text(note, Vector2(r.end.x - 16 - m._text_w(note, 8), fy + 18), 8, Color("a34a40") if v.clean_high else SUB)
		v.rects.rows.append([Rect2(r.position.x + 10, fy + 3, r.size.x - 20, 22), "cleanhigh"])
		m._text("%d마리를 손질해요" % clean_n, Vector2(r.position.x + 16, fy + 45), 12, BLUE_INK)
		var gt := "%d개 받아요" % clean_gain
		var gw: float = m._text_w(gt, 12)
		m._ui_texture_rect(v.tool_icons.soul, Rect2(r.end.x - 16 - gw - 22, fy + 31, 18, 18), false)
		m._text(gt, Vector2(r.end.x - 16 - gw, fy + 45), 12, BLUE_INK)
		var b := Rect2(r.position.x + 14, fy + 54, r.size.x - 28, 34)
		m.sb_btn.modulate_color = Color(0.6, 0.74, 0.88) if clean_n > 0 else Color(0.7, 0.66, 0.6)
		m._ui_style_box(m.sb_btn, b);m.sb_btn.modulate_color = Color.WHITE
		m._ui_texture_rect(v.tool_icons.soul, Rect2(b.position + Vector2(52, 8), Vector2(18, 18)), false)
		m._text("모두 손질", b.get_center() + Vector2(14, 5), 12, BLUE_INK, true, 100)
		if clean_n > 0: v.rects.rows.append([b, "cleanall"])

static func buyback(v, m, r: Rect2, y: float, lst) -> void:
	var bb = m.buyback
	m._ui_texture_rect(m.icons.m_book, Rect2(r.position.x + 14, y - 1, 16, 16), false)
	m._text("최근 거래 장부", Vector2(r.position.x + 34, y + 11), 11, INK)
	var rc := "%d/%d건 · 판매가 +20%%" % [bb.entries.size(), bb.LIMIT]
	m._text(rc, Vector2(r.end.x - 14 - m._text_w(rc, 9), y + 11), 9, SUB)
	y += 20
	bb.viewport = Rect2(r.position.x + 10, y, r.size.x - 20, r.end.y - y - 30)
	bb.scroll = clampf(bb.scroll, 0, bb.max_scroll())
	if bb.entries.is_empty():
		m._ui_texture_rect(m.icons.m_book, Rect2(r.get_center().x - 14, y + 40, 28, 28), false)
		m._text("거래 기록이 없어요", Vector2(135, y + 86), 11, SUB, true, 220)
		m._text("판 물고기는 여기서 다시 살 수 있어요", Vector2(135, y + 102), 9, SUB, true, 220)
		return
	var foot := "구매하면 기록이 사라지고 물고기가 돌아와요"
	for i in bb.entries.size():
		var yy: float = bb.viewport.position.y + i * PITCH - bb.scroll
		if yy < bb.viewport.position.y or yy + ROW > bb.viewport.end.y: continue
		var e: Dictionary = bb.entries[i];var f: Dictionary = e.fish
		var cell := Rect2(r.position.x + 11, yy, r.size.x - 22, ROW)
		m._ui_style_box(v.active_style.card, cell)
		fish_cell(m, cell, f)
		m._text(v._short(m, m.FISH_NAME[int(f.sp)], 10, 78), cell.position + Vector2(50, 12), 10, INK, false, 78)
		gem(m, cell.position + Vector2(50, 14), int(f.grade))
		m._text("%s %.1fcm" % [m.GRADE_N[int(f.grade)], float(f.len)], cell.position + Vector2(62, 22), 8, SUB, false, 78)
		var b := Rect2(cell.end.x - 94, yy + 4, 90, 28)
		v.rects.rows.append([b, "buyback:%d" % int(e.id)])
		v.rects.rows.append([Rect2(r.position.x + 11, yy, r.size.x - 22, ROW), "buyback:%d" % int(e.id)])
		if bb.too_heavy(m, e):
			m._text("무게 %s" % m._wtxt(float(f.w)), cell.position + Vector2(50, 31), 8, Color("a8402c"), false, 80)
			m._ui_style_box(v.active_style.card, b)
			m._text("무게 초과", b.get_center() + Vector2(0, 5), 11, Color("a8402c"), true, 84)
			foot = "보관통 %s + 어깨 한 마리까지 들 수 있어요" % m._wtxt(m.bag_cap())
			continue
		m._text("판매 %s" % num(int(e.sold_price)), cell.position + Vector2(50, 31), 8, Color("8a7a63"), false, 80)
		m._ui_style_box(v.active_style.header if m.gold >= bb.price(e) else v.active_style.card, b)
		var ok: bool = m.gold >= bb.price(e)
		price_button(m, b, bb.price(e), "구매", CREAM if ok else Color("817767"), Color("f1d9a6") if ok else Color("817767"))
	m._text(foot, Vector2(135, r.end.y - 11), 9, SUB, true, 230)

# 판매 연출: 비늘 아이콘이 버튼에서 상단 비늘 숫자로 날아가고 +금액이 떠오른다(0.4초).
static func launch(m, from: Rect2, amount: int, count: int) -> void:
	flights.append({"t0": m.ui_clock, "from": from.get_center(), "amount": amount, "n": clampi(count, 1, 5)})
static func fly(m) -> void:
	var to: Vector2 = m.V.commerce.currency_anchors.get("gold", Vector2(195, m.top_y + 28)) + Vector2(0, -8)
	flights = flights.filter(func(f): return m.ui_clock - f.t0 < 0.55)
	for f in flights:
		var age: float = m.ui_clock - f.t0
		for i in f.n:
			var u := clampf((age - i * 0.05) / 0.32, 0.0, 1.0)
			if u <= 0.0 or u >= 1.0: continue
			var e := u * u * (3.0 - 2.0 * u)
			var mid: Vector2 = (f.from + to) * 0.5 + Vector2(0, -24)
			var p: Vector2 = f.from.lerp(mid, e).lerp(mid.lerp(to, e), e)
			m._ui_texture_rect(m.icons.scale, Rect2((p - Vector2(7, 7)).round(), Vector2(14, 14)), false)
		if age < 0.45:
			var rise := -14.0 * clampf(age / 0.3, 0, 1)
			m._text("+" + num(f.amount), f.from + Vector2(-28, -22 + rise), 13, Color("ffe08a"), true, 70)

# ── 모두 손질 확인창 ──
static func clean_targets(v, m) -> Dictionary:
	var n := 0;var gain := 0;var kept := 0
	var high := 0
	for f in m.bag_items():
		if int(f.grade) >= PROTECT_GRADE and not v.clean_high: kept += 1
		else:
			n += 1;gain += v.soul_of(f)
			if int(f.grade) >= PROTECT_GRADE: high += 1
	return {"n": n, "gain": gain, "kept": kept, "high": high}
static func ask_clean(v, m) -> void:
	var t := clean_targets(v, m)
	if int(t.n) > 0: pending_clean = t;m.play("ui", -8.0)
static func draw_confirm(m, h: float) -> void:
	if pending_clean.is_empty(): return
	m.text_items.clear()
	m.ui_commands = m.ui_commands.filter(func(c): return c[0] != "clip_group")
	m.V.stage.wear(m)
	m._ui_rect(Rect2(-m.ox, 0, 270 + 2 * m.ox, h), Color(0.025, 0.04, 0.07, 0.86))
	var r := Rect2(20, roundf(h * 0.5) - 120, 230, 240)
	m._ui_style_box(m.sb_panel, r)
	m._text("모두 손질 확인", Vector2(135, r.position.y + 34), 14, Color("513b29"), true, 208)
	m._ui_texture_rect(m.V.tool_icons.soul, Rect2(115, r.position.y + 48, 40, 40), false)
	m._text("%d마리를 손질해요" % int(pending_clean.n), Vector2(135, r.position.y + 112), 12, Color("513b29"), true, 208)
	m._text("비늘조각 +%d 예상" % int(pending_clean.gain), Vector2(135, r.position.y + 134), 12, BLUE_INK, true, 208)
	if int(pending_clean.high) > 0: m._text("유니크 이상 %d마리도 포함돼요" % int(pending_clean.high), Vector2(135, r.position.y + 154), 10, Color("a34a40"), true, 210)
	elif int(pending_clean.kept) > 0: m._text("유니크 이상 %d마리는 제외돼요" % int(pending_clean.kept), Vector2(135, r.position.y + 154), 9, SUB, true, 210)
	m._text("손질한 물고기는 되돌릴 수 없어요", Vector2(135, r.position.y + 172), 9, Color("a34a40"), true, 210)
	var cancel := Rect2(33, r.end.y - 49, 98, 31);var yes := Rect2(139, r.end.y - 49, 98, 31)
	m._ui_style_box(m.sb_btn, cancel);m._ui_style_box(m.sb_primary, yes)
	m._text("취소", cancel.get_center() + Vector2(0, 5), 11, Color("513b29"), true, 90)
	m._text("손질하기", yes.get_center() + Vector2(0, 5), 11, CREAM, true, 90)
	rects = {"cancel": cancel, "yes": yes};m.V.stage.bare(m, "clean")
static func press_confirm(m, p: Vector2) -> void:
	if rects.get("cancel", Rect2()).has_point(p): pending_clean = {}
	elif rects.get("yes", Rect2()).has_point(p):
		pending_clean = {};m.V._act(m, "cleanall_do")

static func rect_of(v, act: String) -> Rect2:
	for row in v.rects.get("rows", []):
		if row[1] == act: return row[0]
	return Rect2(Vector2(135, 300), Vector2(1, 1))
static func sold(v, m, act: String, old_gold: int, count: int) -> void:
	var gain: int = m.gold - old_gold
	if gain <= 0: return
	m.V.stage.react(m, "sold")
	launch(m, rect_of(v, act), gain, count)
	m.spend_fx.count["gold"] = {"old": old_gold, "new": m.gold, "t0": m.ui_clock}
