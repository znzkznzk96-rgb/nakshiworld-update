extends RefCounted
# 인벤토리 탭 화면. 아이템 데이터·장착·사용은 equipment.gd 의 기존 것을 그대로 쓰고 보기만 바꾼다.
const Art := preload("res://addons/reservoir/shop_restyle.gd")
const Stage := preload("res://addons/reservoir/desk_stage.gd")
const COLS := 5
const SLOT := 42.0
const GAP := 5.0
const PITCH := SLOT + GAP
const FILTERS: = ["전체", "소모품", "장비", "파츠"]
const CATS: = ["", "소모품", "장비", "파츠"]
var filter := 0
var selected := ""
var filter_rects: Array = []
var slot_rects: Array = []
var action_rect := Rect2()
var action_name := ""
var pick_t := -10.0      # 고른 때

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

## 가죽 주머니 한 칸: 실땀을 두른 홈
func pocket(m, r: Rect2, full: bool) -> void:
	m._ui_rect(r, Color("7a4e2a") if full else Color("a98658", 0.75));m._ui_rect(r.grow(-1), Color("c99b62") if full else Color("cdb084", 0.8))
	var q := r.grow(-3);m._ui_rect(q, Color("fff3d6") if full else Color("e6d3aa", 0.85));m._ui_rect(Rect2(q.position, Vector2(q.size.x, 2)), Color(0.35, 0.2, 0.08, 0.20));m._ui_rect(Rect2(q.position, Vector2(2, q.size.y)), Color(0.35, 0.2, 0.08, 0.12))
	for i in 7: var a := 4.0 + i * 5.0;m._ui_rect(Rect2(r.position + Vector2(a, 1), Vector2(3, 1)), Color("fbe6b8", 0.75));m._ui_rect(Rect2(r.position + Vector2(a, r.size.y - 2), Vector2(3, 1)), Color("fbe6b8", 0.55))

func draw(m, eq, r: Rect2) -> void:
	var all: Array = collect(m, eq)
	if not m.SET.has("bag_seen"):
		m.SET.bag_seen = all.map(func(d): return d.key);m._save_set()
	var list: Array = all.filter(func(d): return filter == 0 or d.cat == CATS[filter])
	var keys: Array = list.map(func(d): return d.key)
	if selected not in keys: selected = "" if list.is_empty() else String(list[0].key)
	filter_rects = [];slot_rects = [];action_rect = Rect2();action_name = ""
	for i in 4:
		var fr := Rect2(r.position + Vector2(12 + i * 58, 83), Vector2(56, 24));var on := i == filter
		Art.draw_art(m, "button" if on else "card", fr);m._text(FILTERS[i], fr.get_center() + Vector2(0, 4), 10, Color("fff0d1") if on else Color("6e5c49"), true, 50)
		filter_rects.append(fr)
	var detail := Rect2(r.position.x + 12, r.end.y - 109, 230, 98)
	var vp := Rect2(r.position.x + 12, r.position.y + 113, 230, detail.position.y - r.position.y - 113 - 5)
	eq.inventory_viewport = vp;eq.inventory_count = list.size()
	var rows: int = ceili(list.size() / float(COLS))
	eq.slots_content = maxf(0, rows * PITCH - GAP)
	eq.inventory_scroll["inventory"] = clampf(float(eq.inventory_scroll["inventory"]), 0, eq.inventory_max_scroll())
	var scroll: float = roundf(float(eq.inventory_scroll["inventory"]));var t: float = m.ui_clock;var inv = m.inventory
	var first_command: int = m.ui_commands.size();var first_text: int = m.text_items.size()
	var cells: int = maxi(list.size(), 0) + COLS * (ceili(vp.size.y / PITCH) + 1)
	cells = ceili(cells / float(COLS)) * COLS
	for i in cells:
		var cell := Rect2(vp.position + Vector2((i % COLS) * PITCH, (i / COLS) * PITCH - scroll), Vector2(SLOT, SLOT))
		var visible: Rect2 = cell.intersection(vp)
		if not visible.has_area(): continue
		if i >= list.size(): pocket(m, cell, false);continue
		if inv.pointer and not inv.dragged and cell.has_point(inv.last): cell.position.y += 1.0
		var d: Dictionary = list[i]
		var picked: bool = d.key == selected;var hop := roundf(maxf(0.0, sin(t * 3.2)) * 2.0) if picked else 0.0;if picked and t - pick_t < 0.5: hop += roundf(absf(sin((t - pick_t) * 13.0)) * 5.0 * (1.0 - (t - pick_t) * 2.0))
		pocket(m, cell, true);m.ui_commands.append(["mark", cell])
		if picked: m._ui_texture_rect(m.desk.sheet("glow"), Rect2(cell.get_center() - Vector2(20, 20), Vector2(40, 40)), false, Color(1.0, 0.82, 0.4, 0.75))
		m._ui_rect(Rect2(cell.position + Vector2(11, 34), Vector2(20, 2)), Color(0.25, 0.14, 0.06, 0.22))
		if d.icon: m._ui_texture_rect(d.icon, Rect2(cell.position + Vector2(5, 4 - hop), Vector2(32, 32)))
		if int(d.count) > 0:
			var n := "%d" % int(d.count);var w: float = m._text_w(n, 9) + 5.0;m._ui_rect(Rect2(cell.end - Vector2(w + 3, 14), Vector2(w, 11)), Color("4a2c18", 0.88))
			m._text(n, cell.end - Vector2(w, 5), 9, Color("fff6dc"), false, 34)
		if d.key not in seen(m):
			var np := cell.position + Vector2(1, 1 - roundf(maxf(0.0, sin(t * 3.0 + i))));m._ui_rect(Rect2(np, Vector2(21, 10)), Color("6a1512"));m._ui_rect(Rect2(np, Vector2(20, 9)), Color("d8402f"))
			m._text("NEW", np + Vector2(10.5, 8), 7, Color.WHITE, true, 18)
		if picked:
			var gold: Color = Color("e0a030").lerp(Color("fff0b0"), 0.5 + 0.5 * sin(t * 5.0));var o := cell.grow(-1.0)
			for c in 4:      # 네 귀퉁이 꺾쇠
				var at := Vector2(o.position.x if c % 2 == 0 else o.end.x, o.position.y if c < 2 else o.end.y);var sx := 1.0 if c % 2 == 0 else -1.0;var sy := 1.0 if c < 2 else -1.0
				m._ui_rect(Rect2(Vector2(minf(at.x, at.x + 9 * sx), minf(at.y, at.y + 2 * sy)), Vector2(9, 2)), gold);m._ui_rect(Rect2(Vector2(minf(at.x, at.x + 2 * sx), minf(at.y, at.y + 9 * sy)), Vector2(2, 9)), gold)
		slot_rects.append({"rect": visible, "key": d.key})
	if list.is_empty(): var c := vp.get_center();m._ui_rect(Rect2(c - Vector2(62, 13), Vector2(124, 26)), Color("fffaea", 0.94));m._ui_rect(Rect2(c - Vector2(62, 13), Vector2(124, 26)), Color("b89a68"), false, 1.0);m._text("비어 있어요", c + Vector2(0, 4), 11, Color("6e5c49"), true, 110)
	var cmds: Array = m.ui_commands.slice(first_command);var txts: Array = m.text_items.slice(first_text)
	m.ui_commands.resize(first_command);m.text_items.resize(first_text)
	m.ui_commands.append(["clip_group", vp, cmds, txts])
	var maximum: float = eq.inventory_max_scroll()
	if maximum > 0:
		var thumb: float = maxf(20, vp.size.y * vp.size.y / eq.slots_content)
		m._ui_rect(Rect2(vp.end.x + 1, vp.position.y, 2, vp.size.y), Color("d3c39e"))
		m._ui_rect(Rect2(vp.end.x + 1, vp.position.y + float(eq.inventory_scroll["inventory"]) / maximum * (vp.size.y - thumb), 2, thumb), Color("9d7c4c"))
	Art.draw_art(m, "card", detail)
	var sel: Dictionary = {}
	for d in list:
		if d.key == selected: sel = d
	if sel.is_empty():
		m._text("물건을 고르면 설명이 나와요", detail.get_center() + Vector2(0, 4), 10, Color("7a6248"), true, 210);return
	# 고른 물건: 둥근 단 위에서 천천히 떠오르내린다
	var ib := Rect2(detail.position + Vector2(9, 9), Vector2(52, 52));m._ui_rect(ib, Color("5a3a20"));m._ui_rect(ib.grow(-1), Color("d9a94a"));m._ui_rect(ib.grow(-2), Color("2c4438"))
	for i in 4: m._ui_rect(Rect2(ib.position + Vector2(2, 2 + i * 12), Vector2(48, 12)), Color("3f6a54").lerp(Color("1f3a30"), i / 3.0))
	m._ui_texture_rect(m.desk.sheet("glow"), Rect2(ib.position + Vector2(2, 2), Vector2(48, 48)), false, Color(1.0, 0.9, 0.55, 0.55 + 0.15 * sin(t * 2.4)))
	m._ui_rect(Rect2(ib.position + Vector2(12, 43), Vector2(28, 3)), Color(0, 0, 0, 0.35));if sel.icon: m._ui_texture_rect(sel.icon, Rect2(ib.position + Vector2(6, 5 + roundf(sin(t * 2.2) * 2.0)), Vector2(40, 40)))
	for i in 4: var k := fposmod(t * 0.4 + i * 0.27, 1.0);m._ui_rect(Rect2((ib.position + Vector2(10 + i * 10 + sin(t * 2.0 + i) * 2.0, 44 - k * 36.0)).round(), Vector2.ONE), Color(1, 0.95, 0.7, sin(k * PI)))
	var has_btn: bool = sel.action != ""
	var tw: float = 94.0 if has_btn else 152.0
	m._text(sel.name, detail.position + Vector2(69, 25), 12, Color("382619"), false, tw)
	var own: String = "보유 %d개" % int(sel.count) if int(sel.count) > 0 else "보유 중"
	m._text("%s · %s" % [sel.cat, own], detail.position + Vector2(69, 41), 9, Color("7a6248"), false, tw)
	m._text(m._ui_wrap(sel.effect, 9, 208, 2), detail.position + Vector2(11, 76), 9, Color("513b29"), false, 212)
	if has_btn:
		action_rect = Rect2(detail.end.x - 65, detail.position.y + 12, 56, 32)
		Art.draw_art(m, "button", action_rect);m.desk.gleams.append(action_rect)
		m._text(sel.action, action_rect.get_center() + Vector2(0, 4), 12, Color("fff0d1"), true, 50)
		action_name = "pouch" if sel.key == "pouch" else "on:" + String(sel.key)
	if t - eq.notice_at < 3.5: m._text(eq.notice, detail.position + Vector2(69, 57), 8, Color("a34a40"), false, 155)

func press(m, eq, p: Vector2) -> bool:
	for i in filter_rects.size():
		if filter_rects[i].has_point(p):
			if filter != i: m.audio_feedback.sound(m, "shop_slip", -12.0);m.desk.tab_t = m.ui_clock;m.desk.tab_from = signi(i - filter)
			filter = i;eq.inventory_scroll["inventory"] = 0.0;m.inventory.glide.stop();return true
	if action_rect.has_point(p):
		if action_name == "pouch": m.inventory.pouch.open(m)
		elif eq.equip(m, action_name.trim_prefix("on:"), true): eq.gear.worn(m, action_rect.get_center())
		return true
	for s in slot_rects:
		if s.rect.has_point(p): selected = s.key;pick_t = m.ui_clock;m.play("ui");mark_seen(m, s.key);return true
	return false
