extends RefCounted
# 장비 탭: 낚시 장비 도면. 장착·탈착·강화 계산은 equipment.gd 와 기존 로직을 그대로 쓴다.
const FishingDifficulty = preload("res://addons/reservoir/fishing_difficulty.gd")
const SLOT_SIZE := 52.0
const SLOTS: = ["float", "hook", "line", "reel", "rod", "bag"]
const LABELS: = {"float": "찌", "hook": "바늘", "line": "낚싯줄", "reel": "릴", "rod": "낚싯대", "bag": "보관 장비"}
var slot := ""
var pick := ""
var slot_rects: Array = []
var back_rect := Rect2()
var detach_rect := Rect2()
var swap_rect := Rect2()
var cand_rects: Array = []
var last_draw := -100.0
var big_cache := {}

func reset() -> void:
	slot = "";pick = ""

# --- 데이터 ---------------------------------------------------------------
func equipped(m, eq, id: String) -> Dictionary:
	if id == "rod": return eq.item(m, "rod:%d" % m.rod_lv) if eq.rod_equipped else {}
	if id == "bag": return eq.item(m, "bag:%d" % m.bag_lv) if m.bag_lv > 0 else {}
	for key in eq.active_parts:
		if m.region_shop.slot_key(key) == id: return eq.item(m, "part:" + key)
	return {}

func candidates(m, eq, id: String) -> Array:
	var out: Array = []
	for d in eq.entries(m, false):
		var kind: String = String(d.key).get_slice(":", 0)
		if id == "rod" and kind == "rod": out.append(d)
		elif id == "bag" and kind == "bag": out.append(d)
		elif kind == "part" and m.region_shop.slot_key(String(d.key).get_slice(":", 1)) == id: out.append(d)
	return out

func rod_n(d: Dictionary) -> int: return int(String(d.key).get_slice(":", 1))
func rod_force(m, n: int) -> float: return FishingDifficulty.rod_power(n) * (1.0 + 0.06 * int(m.rod_enh[n]))
func bag_cap(m, d: Dictionary) -> float: return float(m.BAG_CAP[rod_n(d)])
func part_effect(d: Dictionary) -> String: return String(d.desc).get_slice(" · ", 1)
func part_region(d: Dictionary) -> int: return int(String(d.desc).get_slice(" · ", 0).replace("지역 ", ""))

func effect_text(m, d: Dictionary) -> String:
	if d.is_empty(): return "비어 있어요"
	match String(d.key).get_slice(":", 0):
		"rod": return "강화 +%d (최대 +%d)\n힘 ×%.1f" % [int(m.rod_enh[rod_n(d)]), int(m.ROD_MAX[rod_n(d)]), rod_force(m, rod_n(d))]
		"bag": return "보관 용량 %s" % m._wtxt(bag_cap(m, d))
		_: return String(d.desc)

# 변경 전후 비교 줄: {label, before, after, sign}
func compare_rows(m, before: Dictionary, after: Dictionary) -> Array:
	var rows: Array = []
	var kind: String = String(after.key).get_slice(":", 0)
	if kind == "rod":
		var a: int = rod_n(before) if not before.is_empty() else -1
		var b: int = rod_n(after)
		var ea: int = int(m.rod_enh[a]) if a >= 0 else 0
		var eb: int = int(m.rod_enh[b])
		rows.append({"label": "강화", "before": "+%d" % ea if a >= 0 else "-", "after": "+%d" % eb, "sign": signi(eb - ea)})
		var fa: float = rod_force(m, a) if a >= 0 else 0.0
		var fb: float = rod_force(m, b)
		rows.append({"label": "힘", "before": "×%.1f" % fa if a >= 0 else "-", "after": "×%.1f" % fb, "sign": signi(roundi((fb - fa) * 10))})
	elif kind == "bag":
		var ca: float = bag_cap(m, before) if not before.is_empty() else float(m.BAG_CAP[0])
		var cb: float = bag_cap(m, after)
		rows.append({"label": "용량", "before": m._wtxt(ca), "after": m._wtxt(cb), "sign": signi(roundi((cb - ca) * 10))})
	else:
		rows.append({"label": "지역", "before": "%d" % part_region(before) if not before.is_empty() else "-", "after": "%d" % part_region(after), "sign": 0})
		rows.append({"label": "효과", "before": part_effect(before) if not before.is_empty() else "없음", "after": part_effect(after), "sign": 0})
	return rows

# --- 그리기 ---------------------------------------------------------------
func icon_box(m, tex: Texture2D, center: Vector2, tint: Color = Color.WHITE, fixed: float = 0.0) -> void:
	if tex == null: return
	var w: float = tex.get_width()
	var s: float = fixed / w if fixed > 0 else (float(maxi(1, floori(48.0 / w))) if w <= 32 else 32.0 / w)
	var size := Vector2(w, tex.get_height()) * s
	m._ui_texture_rect(tex, Rect2((center - size / 2).round(), size), false, tint)

# 도트를 정수 배율로만 키워 깨지지 않게 한다(회전은 이 한 장을 그대로 돌린다).
func big_rod(tex: Texture2D, limit: Vector2, shadow: bool = false) -> Texture2D:
	var key: String = "%d:%d:%d:%s" % [tex.get_rid().get_id(), int(limit.x), int(limit.y), shadow]
	if big_cache.has(key): return big_cache[key]
	var img: Image = tex.get_image()
	img.convert(Image.FORMAT_RGBA8)
	img = img.get_region(img.get_used_rect())   # 투명 여백은 빼고 실제 그려진 부분만 기준으로
	var k: int = maxi(1, mini(floori(limit.x / img.get_width()), floori(limit.y / img.get_height())))
	img.resize(img.get_width() * k, img.get_height() * k, Image.INTERPOLATE_NEAREST)
	if shadow:
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0.1: img.set_pixel(x, y, Color(0.16, 0.12, 0.08, 0.28))
	var out: Texture2D = ImageTexture.create_from_image(img)
	big_cache[key] = out
	return out

func slot_icon(m, id: String) -> Texture2D:
	if id == "rod": return m.V.rods[0]
	if id == "bag": return m.V.tool_icons.get("bag3")
	return m.V.tool_icons.get(id)

func gear_slot(m, eq, id: String, r: Rect2) -> void:
	var d: Dictionary = equipped(m, eq, id)
	var on: bool = not d.is_empty()
	m._ui_rect(r, Color("5fb3a8") if on else Color("34666b"))
	m._ui_rect(r.grow(-2), Color("e6dcc0") if on else Color("2a5a60"))
	var fixed: float = 32.0 if id != "bag" else 0.0   # 찌·바늘·줄·릴은 같은 크기
	if on: icon_box(m, d.icon, r.get_center(), Color.WHITE, fixed)
	else: icon_box(m, slot_icon(m, id), r.get_center(), Color(0.55, 0.78, 0.78, 0.7), fixed)
	slot_rects.append({"rect": r, "id": id})

func blueprint(m, r: Rect2) -> void:
	m._ui_rect(r, Color("0f2428"))
	m._ui_rect(r.grow(-2), Color("173a40"))
	var inner: Rect2 = r.grow(-2)
	var x: float = inner.position.x
	while x < inner.end.x:
		m._ui_rect(Rect2(x, inner.position.y, 1, inner.size.y), Color("2a4f53", 0.3));x += 12
	var y: float = inner.position.y
	while y < inner.end.y:
		m._ui_rect(Rect2(inner.position.x, y, inner.size.x, 1), Color("2a4f53", 0.3));y += 12

func draw(m, eq, r: Rect2) -> void:
	if m.ui_clock - last_draw > 0.4: reset()
	last_draw = m.ui_clock
	slot_rects = [];cand_rects = [];back_rect = Rect2();detach_rect = Rect2();swap_rect = Rect2()
	eq.inventory_viewport = Rect2();eq.slots_content = 0.0
	if slot != "": detail(m, eq, r);return
	var a := Rect2(r.position + Vector2(10, 78), Vector2(230, 198))
	blueprint(m, a)
	var side: float = SLOT_SIZE
	var cx: float = a.get_center().x
	var cells := {"float": Vector2(a.position.x + 8, a.position.y + 12), "hook": Vector2(a.position.x + 8, a.position.y + 84), "line": Vector2(a.end.x - 8 - side, a.position.y + 12), "reel": Vector2(a.end.x - 8 - side, a.position.y + 84)}
	for id in cells:
		var cell := Rect2(cells[id], Vector2(side, side))
		gear_slot(m, eq, id, cell)
		m._text(LABELS[id], cell.position + Vector2(side / 2, side + 11), 9, Color("c4e6e0"), true, 56)
	# 낚싯대 전시 칸: 밝은 바탕에 한 장 그림을 크게, 좌우 장비와 대칭
	var rod: Dictionary = equipped(m, eq, "rod")
	var case := Rect2(cx - 49, a.position.y + 6, 98, 102)
	m._ui_rect(case, Color("0f2428"));m._ui_rect(case.grow(-1), Color("7fc3b8"));m._ui_rect(case.grow(-3), Color("ece2c6"))
	var inner: Rect2 = case.grow(-5)
	var tex: Texture2D = big_rod(rod.icon if not rod.is_empty() else m.V.rods[0], inner.size)
	var shadow: Texture2D = big_rod(rod.icon if not rod.is_empty() else m.V.rods[0], inner.size, true)
	var pos: Vector2 = case.get_center().round()
	if rod.is_empty(): m._ui_texture_rect(tex, Rect2(pos - tex.get_size() / 2, tex.get_size()), false, Color(0.45, 0.55, 0.55, 0.6))
	else:
		var sway: float = sin(m.ui_clock * 1.3) * 0.05
		m.ui_commands.append(["rotated_texture", shadow, pos + Vector2(2, 3), sway])
		m.ui_commands.append(["rotated_texture", tex, pos, sway])
	slot_rects.append({"rect": case, "id": "rod"})
	m._text(rod.name if not rod.is_empty() else "낚싯대 없음", Vector2(cx, a.position.y + 123), 10, Color("fff6dc"), true, 120)
	if not rod.is_empty():
		var chip := Rect2(cx - 22, a.position.y + 128, 44, 17)
		m._ui_rect(chip, Color("2b1a0e"));m._ui_rect(chip.grow(-1), Color("e0a93c"))
		m._text("+%d" % int(m.rod_enh[rod_n(rod)]), chip.get_center() + Vector2(0, 4), 10, Color("3a2410"), true, 40)
	# 보관 장비: 아래 가로 슬롯
	var bag: Dictionary = equipped(m, eq, "bag")
	var bs := Rect2(a.position.x + 8, a.end.y - 46, 214, 40)
	m._ui_rect(bs, Color("5fb3a8") if not bag.is_empty() else Color("34666b"))
	m._ui_rect(bs.grow(-2), Color("e6dcc0") if not bag.is_empty() else Color("2a5a60"))
	var ic := Vector2(bs.position.x + 22, bs.get_center().y)
	if not bag.is_empty(): icon_box(m, bag.icon, ic, Color.WHITE, 32.0)
	else: icon_box(m, slot_icon(m, "bag"), ic, Color(0.55, 0.78, 0.78, 0.7), 32.0)
	var dark: Color = Color("382619") if not bag.is_empty() else Color("c4e6e0")
	m._text(bag.name if not bag.is_empty() else "맨손", Vector2(bs.position.x + 46, bs.position.y + 17), 10, dark, false, 110)
	m._text("보관 용량 %s" % m._wtxt(bag_cap(m, bag) if not bag.is_empty() else float(m.BAG_CAP[0])), Vector2(bs.position.x + 46, bs.position.y + 32), 9, Color("77644d") if not bag.is_empty() else Color("a9d8d0"), false, 150)
	m._text("보관 장비", Vector2(bs.end.x - 8 - m._text_w("보관 장비", 8), bs.position.y + 17), 8, Color("8a5a1c") if not bag.is_empty() else Color("a9d8d0"), false, 60)
	slot_rects.append({"rect": bs, "id": "bag"})
	# 하단: 장비 효과 설명(고정 정보창)
	var b := Rect2(r.position.x + 10, a.end.y + 6, 230, r.end.y - a.end.y - 16)
	m._ui_style_box(m.sb_chip, b)
	var line_col := Color("b89a68", 0.55)
	var tx: float = b.get_center().x
	var tw: float = m._text_w("장비 효과", 10)
	m._text("장비 효과", Vector2(tx - tw / 2, b.position.y + 17), 10, Color("6c4a22"), false, 70)
	m._ui_rect(Rect2(b.position.x + 14, b.position.y + 13, tx - tw / 2 - 8 - b.position.x - 14, 1), line_col)
	m._ui_rect(Rect2(tx + tw / 2 + 8, b.position.y + 13, b.end.x - 14 - tx - tw / 2 - 8, 1), line_col)
	var top: float = b.position.y + 24
	var usable: float = b.end.y - 8 - top
	var pitch: float = minf(26.0, floorf((usable - 12.0) / 3.0))
	var left: float = b.position.x + 12
	var right: float = b.end.x - 12
	var rod_name: String = "%s +%d" % [rod.name, int(m.rod_enh[rod_n(rod)])] if not rod.is_empty() else "장착 안 함"
	var rows: Array = [
		{"icon": m.V.tool_icons.rod, "label": "낚싯대 힘", "sub": rod_name, "value": ("×%.1f" % rod_force(m, rod_n(rod))) if not rod.is_empty() else "-"},
		{"icon": bag.icon if not bag.is_empty() else slot_icon(m, "bag"), "label": "보관 용량", "sub": bag.name if not bag.is_empty() else "맨손", "value": m._wtxt(bag_cap(m, bag) if not bag.is_empty() else float(m.BAG_CAP[0]))},
		{"icon": m.V.tool_icons.hook, "label": "입질 해금", "sub": "주인 자격" if m.region_shop.has_active(m, "reel") else "", "value": ""},
	]
	for i in rows.size():
		var d: Dictionary = rows[i]
		var yc: float = top + pitch * i + pitch / 2.0
		m._ui_texture_rect(d.icon, Rect2(left + 2, yc - 7, 14, 14))
		var lx: float = left + 24
		m._text(d.label, Vector2(lx, yc + 4), 9, Color("8a5a1c"), false, 56)
		if d.sub != "": m._text(d.sub, Vector2(lx + 54, yc + 4), 8, Color("8f7d62"), false, 76)
		if i < 2: m._text(d.value, Vector2(right - m._text_w(d.value, 12), yc + 5), 12, Color("382619"), false, 60)
		else:
			var x: float = right
			for s in [["★4", "line"], ["★3", "hook"], ["★2", "float"], ["★1", ""]]:
				var on: bool = s[1] == "" or m.region_shop.has_active(m, s[1])
				x -= m._text_w(s[0], 11)
				m._text(s[0], Vector2(x, yc + 5), 11, Color("d19a1e") if on else Color("c9bda3"), false, 24)
				x -= 5
		if i < rows.size() - 1: m._ui_rect(Rect2(left, top + pitch * (i + 1), right - left, 1), line_col)
	var empties: Array = []
	for id in ["float", "hook", "line", "reel"]:
		if equipped(m, eq, id).is_empty(): empties.append(LABELS[id])
	m._ui_rect(Rect2(left, top + pitch * 3 + 1, right - left, 1), line_col)
	m._text(("미장착: " + " · ".join(empties)) if not empties.is_empty() else "모든 장비 장착 중", Vector2(left, b.end.y - 10), 8, Color("9a8a70"), false, 200)


func detail(m, eq, r: Rect2) -> void:
	var cur: Dictionary = equipped(m, eq, slot)
	back_rect = Rect2(r.position + Vector2(10, 78), Vector2(70, 24))
	m._ui_style_box(m.sb_chip, back_rect)
	m._text("< 도면", back_rect.get_center() + Vector2(0, 4), 10, Color("513b29"), true, 64)
	m._text(LABELS[slot] + " 칸", Vector2(r.end.x - 12 - m._text_w(LABELS[slot] + " 칸", 11), r.position.y + 95), 11, Color("382619"), false, 120)
	var card := Rect2(r.position + Vector2(10, 108), Vector2(230, 72))
	m._ui_style_box(m.sb_chip, card)
	var ib := Rect2(card.position + Vector2(8, 10), Vector2(52, 52))
	m._ui_rect(ib, Color("34666b") if cur.is_empty() else Color("5fb3a8"));m._ui_rect(ib.grow(-2), Color("1b3f45") if cur.is_empty() else Color("e6dcc0"))
	if cur.is_empty(): icon_box(m, slot_icon(m, slot), ib.get_center(), Color(0.05, 0.12, 0.14, 0.55))
	else: icon_box(m, cur.icon, ib.get_center(), Color.WHITE, 40.0 if slot != "bag" and slot != "rod" else 0.0)
	var tw: float = 100.0 if not cur.is_empty() else 150.0
	m._text(cur.name if not cur.is_empty() else "장착한 장비 없음", card.position + Vector2(68, 24), 11, Color("382619"), false, tw)
	m._text(m._ui_wrap(effect_text(m, cur), 8, 92 if not cur.is_empty() else 150, 3), card.position + Vector2(68, 40), 8, Color("513b29"), false, 92 if not cur.is_empty() else 150)
	if not cur.is_empty():
		detach_rect = Rect2(card.end.x - 62, card.position.y + 8, 54, 26)
		m._ui_style_box(m.sb_btn, detach_rect)
		m._text("탈착", detach_rect.get_center() + Vector2(0, 4), 10, Color("513b29"), true, 48)
	var list: Array = candidates(m, eq, slot)
	var keys: Array = list.map(func(d): return d.key)
	if pick not in keys: pick = ""
	m._text("바꿀 수 있는 장비", Vector2(r.position.x + 12, r.position.y + 196), 9, Color("6c5843"), false, 150)
	var vp := Rect2(r.position + Vector2(11, 202), Vector2(228, 46))
	eq.inventory_viewport = vp;eq.inventory_count = list.size()
	eq.slots_content = maxf(0, ceilf(list.size() / 5.0) * 47.0 - 7.0)
	eq.inventory_scroll["equipment"] = clampf(float(eq.inventory_scroll["equipment"]), 0, eq.inventory_max_scroll())
	var scroll: float = roundf(float(eq.inventory_scroll["equipment"]))
	var fc: int = m.ui_commands.size();var ft: int = m.text_items.size()
	if list.is_empty(): m._text("바꿀 수 있는 장비가 없어요", vp.get_center() + Vector2(0, 4), 9, Color("796b58"), true, 210)
	for i in list.size():
		var cell := Rect2(vp.position + Vector2((i % 5) * 47.0, (i / 5) * 47.0 - scroll), Vector2(40, 40))
		var visible: Rect2 = cell.intersection(vp)
		if not visible.has_area(): continue
		m._ui_rect(cell, Color("a39373"));m._ui_rect(cell.grow(-1), Color("e6dcc0"))
		icon_box(m, list[i].icon, cell.get_center(), Color.WHITE, 32.0 if slot != "bag" and slot != "rod" else 0.0)
		if list[i].key == pick:
			var gold: Color = Color("f2c14e").lerp(Color("fff0b0"), 0.25 + 0.25 * sin(m.ui_clock * 5.0))
			for e in [Rect2(cell.position, Vector2(40, 2)), Rect2(cell.position + Vector2(0, 38), Vector2(40, 2)), Rect2(cell.position, Vector2(2, 40)), Rect2(cell.position + Vector2(38, 0), Vector2(2, 40))]: m._ui_rect(e, gold)
		cand_rects.append({"rect": visible, "key": list[i].key})
	var cmds: Array = m.ui_commands.slice(fc);var txts: Array = m.text_items.slice(ft)
	m.ui_commands.resize(fc);m.text_items.resize(ft)
	m.ui_commands.append(["clip_group", vp, cmds, txts])
	var cmp := Rect2(r.position.x + 10, vp.end.y + 6, 230, r.end.y - vp.end.y - 16)
	m._ui_style_box(m.sb_chip, cmp)
	if pick == "":
		m._text("장비를 고르면 바뀌는 점을 비교해요", cmp.get_center() + Vector2(0, 4), 9, Color("796b58"), true, 210);return
	var after: Dictionary = eq.item(m, pick)
	var left := Rect2(cmp.position + Vector2(8, 6), Vector2(96, 26))
	var right := Rect2(cmp.end.x - 8 - 96, cmp.position.y + 6, 96, 26)
	for pair in [[left, cur], [right, after]]:
		var rr: Rect2 = pair[0];var dd: Dictionary = pair[1]
		if not dd.is_empty(): m._ui_texture_rect(dd.icon, Rect2(rr.position, Vector2(24, 24)))
		m._text(dd.name if not dd.is_empty() else "없음", rr.position + Vector2(27, 15), 8, Color("382619"), false, 68)
	m._text("▶", Vector2(cmp.get_center().x, cmp.position.y + 23), 11, Color("e0a93c"), true, 20)
	var y: float = cmp.position.y + 44
	for row in compare_rows(m, cur, after):
		m._text(row.label, Vector2(cmp.position.x + 8, y), 8, Color("8a5a1c"), false, 28)
		var col: Color = Color("2f7d3a") if row.sign > 0 else (Color("b0382f") if row.sign < 0 else Color("513b29"))
		var mark: String = "▲" if row.sign > 0 else ("▼" if row.sign < 0 else "")
		m._text(row.before, Vector2(cmp.position.x + 42, y), 8, Color("513b29"), false, 66)
		m._text("→", Vector2(cmp.get_center().x + 2, y), 8, Color("9a8a6a"), true, 12)
		m._text(row.after + mark, Vector2(cmp.get_center().x + 14, y), 8, col, false, 84)
		y += 14
	if String(pick).begins_with("bag:") and m.bag_weight() > float(m.BAG_CAP[int(String(pick).get_slice(":", 1))]):
		m._text("물고기를 먼저 비워야 바꿀 수 있어요", Vector2(cmp.get_center().x, cmp.end.y - 41), 8, Color("a34a40"), true, 210)
	elif String(pick).begins_with("part:") and not m.region_shop.is_unlocked(part_region(after)):
		m._text("지역 %d 낚시터를 먼저 열어야 해요" % part_region(after), Vector2(cmp.get_center().x, cmp.end.y - 41), 8, Color("a34a40"), true, 210)
	elif m.ui_clock - eq.notice_at < 3.5:
		m._text(eq.notice, Vector2(cmp.get_center().x, cmp.end.y - 41), 8, Color("a34a40"), true, 210)
	swap_rect = Rect2(cmp.position.x + 28, cmp.end.y - 33, 174, 26)
	m._ui_style_box(m.sb_primary, swap_rect)
	m._text("교체", swap_rect.get_center() + Vector2(0, 4), 11, Color("fff0d1"), true, 100)

func press(m, eq, p: Vector2) -> bool:
	if slot == "":
		for s in slot_rects:
			if s.rect.has_point(p): slot = s.id;pick = "";eq.inventory_scroll["equipment"] = 0.0;return true
		return false
	if back_rect.has_point(p): reset();return true
	if detach_rect.has_point(p): eq.equip(m, String(equipped(m, eq, slot).key), false);pick = "";return true
	if swap_rect.has_point(p):
		if pick != "" and eq.equip(m, pick, true): pick = ""
		return true
	for c in cand_rects:
		if c.rect.has_point(p): pick = c.key;return true
	return false
