extends RefCounted
# 인벤토리 탭 화면. 아이템 데이터·장착·사용은 equipment.gd 의 기존 것을 그대로 쓰고 보기만 바꾼다.
const COLS := 5
const SLOT := 40.0
const GAP := 7.0
const PITCH := SLOT + GAP
const FILTERS: = ["전체", "소모품", "장비", "파츠"]
const CATS: = ["", "소모품", "장비", "파츠"]
var filter := 0
var selected := ""
var filter_rects: Array = []
var slot_rects: Array = []
var action_rect := Rect2()
var action_name := ""

func collect(m, eq) -> Array:
	var out: Array = []
	if int(m.expedition.data.pouches) > 0:
		out.append({"key": "pouch", "cat": "소모품", "name": "어혼 주머니", "icon": preload("res://addons/reservoir/soul_pouch_shop.gd").icon(), "count": int(m.expedition.data.pouches), "effect": "열면 어혼을 얻어요", "action": "열기"})
	for d in eq.entries(m, false):
		var kind: String = String(d.key).get_slice(":", 0)
		out.append({"key": d.key, "cat": "파츠" if kind == "part" else "장비", "name": d.name, "icon": d.icon, "count": 0, "effect": "%s\n장착하면 바로 적용돼요" % d.desc, "action": "장착"})
	if int(m.bait) > 0: out.append({"key": "bait", "cat": "소모품", "name": "지렁이", "icon": m.V.tool_icons.worm, "count": int(m.bait), "effect": "기본 미끼예요\n사용할 미끼는 상점에서 골라요", "action": ""})
	for i in range(1, m.region_shop.BAIT_NAMES.size()):
		var n: int = m.region_shop.stock(m, i)
		if n > 0: out.append({"key": "bait%d" % i, "cat": "소모품", "name": m.region_shop.BAIT_NAMES[i], "icon": m.region_shop.bait_icon(i), "count": n, "effect": "지역 미끼예요\n사용할 미끼는 상점에서 골라요", "action": ""})
	if int(m.protection_tickets) > 0:
		out.append({"key": "ticket", "cat": "소모품", "name": "하락 보호권", "icon": preload("res://art/ui/ticket_32.png"), "count": int(m.protection_tickets), "effect": "강화가 하락할 때 막아 줘요", "action": ""})
	return out

func seen(m) -> Array:
	if not m.SET.has("bag_seen"): return []
	return m.SET.bag_seen

func mark_seen(m, key: String) -> void:
	var list: Array = seen(m).duplicate()
	if key in list: return
	list.append(key);m.SET.bag_seen = list;m._save_set()

func empty_slot(m, r: Rect2) -> void:
	m._ui_rect(r, Color("c9b88f", 0.45))
	m._ui_rect(r.grow(-1), Color("e3d8b8", 0.5))

func draw(m, eq, r: Rect2) -> void:
	var all: Array = collect(m, eq)
	if not m.SET.has("bag_seen"):
		m.SET.bag_seen = all.map(func(d): return d.key);m._save_set()
	var list: Array = all.filter(func(d): return filter == 0 or d.cat == CATS[filter])
	var keys: Array = list.map(func(d): return d.key)
	if selected not in keys: selected = "" if list.is_empty() else String(list[0].key)
	filter_rects = [];slot_rects = [];action_rect = Rect2();action_name = ""
	for i in 4:
		var fr := Rect2(r.position + Vector2(10 + i * 58, 77), Vector2(56, 24))
		if i == filter: m._ui_style_box(m.sb_btn, fr);m._ui_rect(fr.grow(-3), Color("e0a93c"))
		else: m._ui_style_box(m.sb_chip, fr)
		m._text(FILTERS[i], fr.get_center() + Vector2(0, 4), 10, Color("3a2410") if i == filter else Color("513b29"), true, 50)
		filter_rects.append(fr)
	var detail := Rect2(r.position.x + 10, r.end.y - 104, 230, 94)
	var vp := Rect2(r.position.x + 11, r.position.y + 109, 228, detail.position.y - r.position.y - 109 - 6)
	eq.inventory_viewport = vp;eq.inventory_count = list.size()
	var rows: int = ceili(list.size() / float(COLS))
	eq.slots_content = maxf(0, rows * PITCH - GAP)
	eq.inventory_scroll["inventory"] = clampf(float(eq.inventory_scroll["inventory"]), 0, eq.inventory_max_scroll())
	var scroll: float = roundf(float(eq.inventory_scroll["inventory"]))
	var first_command: int = m.ui_commands.size();var first_text: int = m.text_items.size()
	var cells: int = maxi(list.size(), 0) + COLS * (ceili(vp.size.y / PITCH) + 1)
	cells = ceili(cells / float(COLS)) * COLS
	for i in cells:
		var cell := Rect2(vp.position + Vector2((i % COLS) * PITCH, (i / COLS) * PITCH - scroll), Vector2(SLOT, SLOT))
		var visible: Rect2 = cell.intersection(vp)
		if not visible.has_area(): continue
		if i >= list.size(): empty_slot(m, cell);continue
		var d: Dictionary = list[i]
		var picked: bool = d.key == selected
		m._ui_rect(cell, Color("a39373"))
		m._ui_rect(cell.grow(-1), Color("e6dcc0"))
		if d.icon: m._ui_texture_rect(d.icon, Rect2(cell.position + Vector2(4, 4), Vector2(32, 32)))
		if int(d.count) > 0:
			var t := "%d" % int(d.count)
			m._text(t, cell.position + Vector2(SLOT - 3 - m._text_w(t, 8), SLOT - 4), 8, Color("fff6dc"), false, 34, true)
		if d.key not in seen(m):
			m._ui_rect(Rect2(cell.position + Vector2(1, 1), Vector2(19, 9)), Color("c0392b"))
			m._text("NEW", cell.position + Vector2(10.5, 8.5), 7, Color.WHITE, true, 18)
		if picked:
			var pulse: float = 0.5 + 0.5 * sin(m.ui_clock * 5.0)
			var gold: Color = Color("f2c14e").lerp(Color("fff0b0"), pulse * 0.5)
			for e in [Rect2(cell.position, Vector2(SLOT, 2)), Rect2(cell.position + Vector2(0, SLOT - 2), Vector2(SLOT, 2)), Rect2(cell.position, Vector2(2, SLOT)), Rect2(cell.position + Vector2(SLOT - 2, 0), Vector2(2, SLOT))]: m._ui_rect(e, gold)
		slot_rects.append({"rect": visible, "key": d.key})
	if list.is_empty(): m._text("비어 있어요", vp.get_center(), 10, Color("796b58"), true, 200)
	var cmds: Array = m.ui_commands.slice(first_command);var txts: Array = m.text_items.slice(first_text)
	m.ui_commands.resize(first_command);m.text_items.resize(first_text)
	m.ui_commands.append(["clip_group", vp, cmds, txts])
	var maximum: float = eq.inventory_max_scroll()
	if maximum > 0:
		var thumb: float = maxf(20, vp.size.y * vp.size.y / eq.slots_content)
		m._ui_rect(Rect2(vp.end.x + 1, vp.position.y, 2, vp.size.y), Color("d3c39e"))
		m._ui_rect(Rect2(vp.end.x + 1, vp.position.y + float(eq.inventory_scroll["inventory"]) / maximum * (vp.size.y - thumb), 2, thumb), Color("9d7c4c"))
	m._ui_style_box(m.sb_chip, detail)
	var sel: Dictionary = {}
	for d in list:
		if d.key == selected: sel = d
	if sel.is_empty():
		m._text("아이템을 고르면 설명이 나와요", detail.get_center() + Vector2(0, 4), 9, Color("796b58"), true, 210);return
	var ib := Rect2(detail.position + Vector2(8, 8), Vector2(48, 48))
	m._ui_rect(ib, Color("a39373"));m._ui_rect(ib.grow(-1), Color("e6dcc0"))
	if sel.icon: m._ui_texture_rect(sel.icon, Rect2(ib.position + Vector2(4, 4), Vector2(40, 40)))
	var has_btn: bool = sel.action != ""
	var tw: float = 100.0 if has_btn else 160.0
	m._text(sel.name, detail.position + Vector2(64, 24), 11, Color("382619"), false, tw)
	var own: String = "보유 %d개" % int(sel.count) if int(sel.count) > 0 else "보유 중"
	m._text("%s · %s" % [sel.cat, own], detail.position + Vector2(64, 40), 8, Color("77644d"), false, tw)
	m._text(m._ui_wrap(sel.effect, 8, 214, 2), detail.position + Vector2(8, 70), 8, Color("513b29"), false, 214)
	if has_btn:
		action_rect = Rect2(detail.end.x - 62, detail.position.y + 12, 54, 28)
		m._ui_style_box(m.sb_primary, action_rect)
		m._text(sel.action, action_rect.get_center() + Vector2(0, 4), 10, Color("fff0d1"), true, 48)
		action_name = "pouch" if sel.key == "pouch" else "on:" + String(sel.key)
	if m.ui_clock - eq.notice_at < 3.5: m._text(eq.notice, detail.position + Vector2(64, 56), 8, Color("a34a40"), false, 160)

func press(m, eq, p: Vector2) -> bool:
	for i in filter_rects.size():
		if filter_rects[i].has_point(p): filter = i;eq.inventory_scroll["inventory"] = 0.0;return true
	if action_rect.has_point(p):
		if action_name == "pouch": m.inventory.pouch.open(m)
		else: eq.equip(m, action_name.trim_prefix("on:"), true)
		return true
	for s in slot_rects:
		if s.rect.has_point(p): selected = s.key;mark_seen(m, s.key);return true
	return false
