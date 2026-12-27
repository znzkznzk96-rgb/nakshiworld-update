extends RefCounted
# 가방(2.41): 배낭 속. 판과 갈피는 여기, 물고기는 bag_list, 물건은 bag_slots, 장비는 gear_ui가 그린다.
const Art=preload("res://addons/reservoir/shop_restyle.gd")
var glide=preload("res://addons/reservoir/glide.gd").new()
var last_t:=0.0
var pouch = preload("res://addons/reservoir/pouch_inventory.gd").new()
var tab := "fish"
var tab_rects := {}
var displayed: = false
var opened_at: = 0.0
var selected: = -1
var selected_grade := -1
var list_view = preload("res://addons/reservoir/bag_list.gd").new()
var rects: = {}
var pointer := false
var dragged := false
var pointer_id := -1
var start := Vector2.ZERO
var last := Vector2.ZERO
var gesture_selected := -1
var gesture_grade := -1
var gesture_tab := ""
var gesture_scroll := false
var last_native_touch := -1000
var pointer_started := -1000

func cancel_pointer() -> void:
	pointer=false;dragged=false;pointer_id=-1;gesture_scroll=false;glide.stop()

func _area(m) -> Rect2:
	if pouch.opened: return Rect2()
	if selected>=0: return list_view.detail_viewport if selected_grade>=0 else Rect2()
	return list_view.viewport if tab=="fish" else m.equipment.inventory_viewport

func _scroll(m,delta: float) -> void:
	if selected>=0: list_view.move_scroll(delta,true)
	elif tab=="fish": list_view.move_scroll(delta,false)
	else: m.equipment.scroll_inventory(delta)

func _begin(m,p: Vector2,id: int) -> void:
	pointer=true;dragged=glide.v!=0.0 and _area(m).has_point(p);glide.stop();pointer_id=id;start=p;last=p      # 미끄러지는 목록을 잡아 세운 누름은 칸을 고르지 않는다
	pointer_started=Time.get_ticks_msec()
	gesture_selected=selected;gesture_grade=selected_grade;gesture_tab=tab
	gesture_scroll=_area(m).has_point(p)

func _move(m,p: Vector2) -> void:
	if p.distance_to(start)>5: dragged=true
	if dragged and gesture_scroll: _scroll(m,last.y-p.y);glide.feed(last.y-p.y)
	last=p

func _release(m,p: Vector2) -> void:
	pointer=false;pointer_id=-1
	if dragged and gesture_scroll: glide.release()
	# One pointer gesture belongs to the layer where it began, including Close.
	if dragged or selected!=gesture_selected or selected_grade!=gesture_grade or tab!=gesture_tab: return
	if selected>=0: detail_press(p)
	else: press(m,p)

func input_event(m,e: InputEvent) -> bool:
	var active: bool = not ((selected<0 and (not m.market_open or m.market_sell)) or m.settings_open or not m.trans.is_empty() or not m.equipment.pending_sale.is_empty() or not m.V.commerce.pending.is_empty())
	# Godot dispatches the emulated mouse BEFORE its native touch. A time-only
	# guard lets the first mouse-down after idle steal the native gesture.
	if (e is InputEventMouseButton or e is InputEventMouseMotion) and e.device==-1:
		if active or Time.get_ticks_msec()-last_native_touch<500: return true
	if not active: cancel_pointer();return false
	# Menu mouse-down can open this view before the native half of that same
	# event arrives. Ignore that opening gesture until the first layout exists.
	if selected<0 and not displayed: return true
	if e is InputEventScreenTouch:
		last_native_touch=Time.get_ticks_msec()
		var p: Vector2=e.position-Vector2(m.ox,0)
		if e.canceled:
			cancel_pointer();return true
		if e.pressed:
			# Recover a gesture whose release was lost to Android focus/gesture handling.
			if pointer and Time.get_ticks_msec()-pointer_started>2000: cancel_pointer()
			if not pointer: _begin(m,p,e.index)
		elif pointer and pointer_id==e.index: _release(m,p)
		return true
	if e is InputEventScreenDrag:
		last_native_touch=Time.get_ticks_msec()
		if pointer and pointer_id==e.index: _move(m,e.position-Vector2(m.ox,0))
		return true
	if e is InputEventMouseButton:
		var p: Vector2=e.position-Vector2(m.ox,0)
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if e.pressed and _area(m).has_point(p): _scroll(m,(50.0 if tab=="fish" or selected>=0 else 36.0)*(1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1))
			return true
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:
				if not pointer: _begin(m,p,-1)
			elif pointer and pointer_id==-1: _release(m,p)
			return true
	if e is InputEventMouseMotion and pointer and pointer_id==-1:
		_move(m,e.position-Vector2(m.ox,0));return true
	return false
func sync(m) -> void :
	if m.market_open and not displayed:
		cancel_pointer();displayed = true;opened_at = m.ui_clock;selected = -1;selected_grade=-1;list_view.reset();glide.stop()
	elif not m.market_open:
		displayed = false;cancel_pointer()
func open_species(sp: int) -> void : selected = sp;selected_grade=-1
func open_group(sp: int, grade: int) -> void:
	selected=sp;selected_grade=grade;list_view.detail_scroll=0
func counts(m, sp: int, where: String) -> Array:
	var result: Array = [0, 0, 0, 0, 0]
	var list: Array = m.bag if where == "bag" else m.aqua
	for f in list:
		if f != null and int(f.sp) == sp: result[clampi(int(f.grade), 0, 4)] += 1
	return result
func label(m, text: String, p: Vector2, width: float, size: int = 9) -> void :
	m._text(m._ui_wrap(text, size, width, 2), p, size, Color("513b29"), true, width)
func draw(m) -> void :
	sync(m)
	if not m.market_sell: _bag(m);return
	var h: float = m.get_viewport_rect().size.y
	m._ui_rect(Rect2( - m.ox, 0, m.VW + 2 * m.ox, h), Color(0.04, 0.06, 0.1, 0.78))
	var r: = Rect2(15, roundf(h * 0.5) - 185, 240, 370)
	m.text_items = m.text_items.filter( func(it): return it[1].y < r.position.y - 7)
	var k: float = 1.0
	var ease: float = 1 - pow(1 - k, 3)
	var scale: = Vector2(lerpf(0.88, 1, ease), lerpf(0.06, 1, ease))
	var anchor: = r.get_center()
	var first: int = m.text_items.size()
	m.ui_commands.append(["transform", anchor - anchor * scale, scale])
	m._ui_style_box(m.sb_panel, r)
	preload("res://addons/reservoir/ui_theme.gd").title(m, r, "어시장")
	var close: = Rect2(r.end.x - 36, r.position.y + 11, 22, 23);m._ui_texture(m.icons.close, close.position)
	rects = {"panel": r, "close": close.grow(4), "cells": []}
	var items: Array = m.bag_items(); var pages: int = maxi(1, ceili(items.size() / 12.0))
	m.bag_page = clampi(m.bag_page, 0, pages - 1)
	m._text("물고기 %d마리" % items.size(), r.position + Vector2(13, 53), 10, Color("513b29"))
	rects = {"panel": r, "close": close.grow(4), "cells": []}
	for i in 12:
		var cell: = Rect2(r.position + Vector2(12 + i % 4 * 55, 64 + floori(i / 4.0) * 72), Vector2(51, 68))
		m._ui_style_box(m.sb_chip, cell)
		var idx: int = m.bag_page * 12 + i
		if idx >= items.size(): continue
		var f: Dictionary = items[idx]; var sp: int = int(f.sp)
		m._ui_fish(sp, Rect2(cell.position + Vector2(5, 5), Vector2(41, 22)))
		var nm: String = m.FISH_NAME[sp]
		if m._text_w(nm, 9) > 45 and nm.length() > 3: nm = nm.left(nm.length() / 2) + "\n" + nm.substr(nm.length() / 2)   # 한 글자만 다음 줄로 떨어지지 않게 절반씩 나눔
		label(m, nm, Vector2(cell.get_center().x, cell.position.y + 40), 45, 9)
		m._text(m._wtxt(float(f.w)), Vector2(cell.get_center().x, cell.position.y + 61), 8, Color("7c6448"), true, 45)
		var grade: int = int(f.get("grade", 0));m._ui_rect(Rect2(cell.position + Vector2(5, 29), Vector2(41, 1)), m.GRADE_C[grade])
		rects.cells.append([cell, sp])
	var py: float = r.position.y + 290
	var prev: = Rect2(76, py - 8, 24, 24); var next: = Rect2(170, py - 8, 24, 24)
	m._ui_style_box(m.sb_chip, prev);m._ui_style_box(m.sb_chip, next)
	m._text("<", prev.get_center() + Vector2(0, 4), 10, Color("513b29"), true, 20);m._text(">", next.get_center() + Vector2(0, 4), 10, Color("513b29"), true, 20)
	m._text("%d / %d" % [m.bag_page + 1, pages], Vector2(135, py + 9), 10, Color("513b29"), true, 60)
	m._text("%s / %s" % [m._wtxt(m.bag_weight()), m._wtxt(m.bag_cap())], Vector2(135, r.end.y - 42), 10, Color("513b29"), true, 210)
	var sell: = Rect2(40, r.end.y - 33, 190, 25)
	var total: = 0
	for f in items: total += int(f.price)
	m._ui_style_box(m.sb_btn, sell);m._text("모두 팔기 %d 비늘" % total, sell.get_center() + Vector2(0, 4), 10, Color("513b29"), true, 180)
	rects.prev = prev.grow(3);rects.next = next.grow(3);rects.sell = sell
	_finish(m, first, anchor, scale, k)

## 배낭 속: 갈피 셋(물고기·물건·장비)
func _bag(m) -> void:
	var h: float = m.get_viewport_rect().size.y;var gear = m.equipment.gear
	var r: Rect2 = m.desk.panel_for(m, h, "bag", "가방", 474.0, -1.0, tab == "equipment" and gear.slot != "")
	if not pointer and glide.v != 0.0: _scroll(m, glide.step(clampf(m.ui_clock - last_t, 0.0, 0.05)))
	last_t = m.ui_clock;rects = {"panel": r, "close": m.desk.close_rect, "cells": []};tab_rects.clear()
	var keys := ["fish", "inventory", "equipment"];m.desk.at_tab(m, tab, keys.find(tab))
	for i in 3:
		var tr := Rect2(r.position + Vector2(12 + i * 77.5, 50), Vector2(75, 28));var on: bool = tab == keys[i];Art.draw_art(m, "button" if on else "card", tr)
		var lift := roundf(maxf(0.0, sin((m.ui_clock - m.desk.tab_t) * 11.0)) * 3.0 * exp(-(m.ui_clock - m.desk.tab_t) * 5.0)) if on else 0.0
		match i:
			0: m._ui_fish(0, Rect2(tr.position + Vector2(7, 8 - lift), Vector2(22, 13)))
			1: m._ui_texture_rect(m.desk.sheet("pack"), Rect2(tr.position + Vector2(8, 5 - lift), Vector2(17, 18)))
			2: m._ui_texture_rect(m.V.tool_icons.rod, Rect2(tr.position + Vector2(8, 6 - lift), Vector2(17, 17)))
		m._text(["물고기", "인벤토리", "장비"][i], tr.position + Vector2(49, 18), 11, Color("fff0d1") if on else Color("6e5c49"), true, 46);tab_rects[keys[i]] = tr
	if tab == "fish": list_view.draw(m, r)
	else: m.equipment.draw_inventory(m, r, tab)

func press(m, p: Vector2) -> void :
	if pouch.opened: pouch.press(m,p);return
	if not m.market_sell:
		if rects.get("close", Rect2()).has_point(p): m.play("ui");m.market_open = false;displayed = false;return
		for key in tab_rects:
			if tab_rects[key].has_point(p):
				if key != tab: m.play("ui")
				elif key == "equipment": m.equipment.gear.reset()
				tab = key;m.equipment.page = 0;glide.stop();return
		if tab == "equipment" and m.equipment.gear.press(m, m.equipment, p): return
		if m.desk.press(m, p): return
		if not rects.get("panel", Rect2()).has_point(p): m.market_open = false;displayed = false;return
		if tab == "fish": list_view.press(m, p)
		else: m.equipment.press_inventory(m, p)
		return
	if rects.get("close", Rect2()).has_point(p) or not rects.get("panel", Rect2()).has_point(p):
		m.market_open = false;displayed = false;return
	for cell in rects.get("cells", []):
		if cell[0].has_point(p): open_species(cell[1]);return
	if rects.get("prev", Rect2()).has_point(p): m.bag_page = maxi(0, m.bag_page - 1);return
	if rects.get("next", Rect2()).has_point(p): m.bag_page = mini(maxi(0, ceili(m.bag.size() / 12.0) - 1), m.bag_page + 1);return
	if rects.get("sell", Rect2()).has_point(p): m.sell_all();m.market_open = false;return
	if rects.get("close", Rect2()).has_point(p) or not rects.get("panel", Rect2()).has_point(p): m.market_open = false;displayed = false
func detail(m) -> void :
	if pouch.opened or selected>=0:
		# 목록 칸은 별도 잘림 층이라 팝업 위로 비치므로, 팝업이 뜨면 아래 칸 그림은 걷어낸다
		m.ui_commands=m.ui_commands.filter(func(c): return c[0]!="clip_group")
	var host = m.desk if m.market_open or m.V.shop=="" else m.V.stage
	if selected<0: host.opened.erase("fish")
	if not pouch.opened: host.opened.erase("pouch")
	if pouch.opened:
		if not m.market_open and m.V.shop=="": pouch.opened=false;return
		host.wear(m);pouch.draw(m);host.bare(m,"pouch");return
	if selected < 0: return
	host.wear(m)
	if selected_grade>=0: list_view.draw_detail(m)
	else: _stats(m)
	host.bare(m,"fish")
## 잡은 기록: 등급마다 지금 가진 수와 이제까지 잡은 수
func _stats(m) -> void:
	var sp: int = selected; var h: float = m.get_viewport_rect().size.y
	m.text_items = m.text_items.filter( func(it): return it[1].y < m.top_y + 70)
	m._ui_rect(Rect2( - m.ox, 0, m.VW + 2 * m.ox, h), Color(0.025, 0.04, 0.07, 0.82))
	var r: = Rect2(14, roundf(h * 0.5) - 176, 242, 352);Art.panel(m, r);var head := Rect2(r.position + Vector2(5, 5), Vector2(232, 30));Art.header(m, head)
	m._text(m.FISH_NAME[sp], head.get_center() + Vector2(0, 5), 14, Color("fff0d1"), true, 190)
	var tank := Rect2(r.position + Vector2(13, 43), Vector2(216, 78));preload("res://addons/reservoir/codex_ui.gd").tank_view(null, m, tank, sp, true)
	var cm := float(m.fish_record_cm(sp));var big := "가장 큰 기록 %.1fcm" % cm if cm > 0.0 else "아직 남은 길이 기록이 없어요";m._text(big, Vector2(135, tank.end.y + 17), 11, Color("a8641c"), true, 208)
	var bag: Array = counts(m, sp, "bag"); var aqua: Array = counts(m, sp, "aqua");var history: Array = m.fish_counts(sp)
	var x0 := r.position.x + 13.0;var y0 := tank.end.y + 26.0
	for j in 3: m._text(["가방", "수족관", "잡은 수"][j], Vector2(x0 + 100 + j * 46, y0 + 11), 10, Color("7c6448"), true, 46)
	for g in 5:
		var row := Rect2(x0, y0 + 17 + g * 27, 216, 25);var ink: Color = preload("res://addons/reservoir/codex_ui.gd").GRADE_INK[g];m._ui_rect(row, Color("b89a68", 0.55));m._ui_rect(row.grow(-1), Color("fffaea") if g % 2 == 0 else Color("fbf0d6"))
		preload("res://addons/reservoir/codex_ui.gd").gem(m, g, Rect2(row.position + Vector2(8, 4 - roundf(maxf(0.0, sin(m.ui_clock * 2.4 - g * 0.6)))), Vector2(11, 17)), int(history[g]) > 0);m._text(m.GRADE_N[g], row.position + Vector2(26, 17), 11, ink, false, 50)
		for j in 3:
			var value: String = str([bag[g], aqua[g], history[g]][j])
			if j == 2 and g in m.fish_legacy(sp): value = "≥" + value
			m._text(value, Vector2(x0 + 100 + j * 46, row.position.y + 17), 12, Color("382619") if value not in ["0", "≥0"] else Color("94846a"), true, 44)
	if not m.fish_legacy(sp).is_empty(): m._text("≥ 예전 기록은 확인된 만큼만 세었어요", Vector2(135, r.end.y - 47), 9, Color("7c6448"), true, 212)
	var close: = Rect2(78, r.end.y - 41, 114, 31);Art.draw_art(m, "button", close);m._text("닫기", close.get_center() + Vector2(0, 4), 12, Color("fff0d1"), true, 90)
	rects.detail = r;rects.detail_close = close
func detail_press(p: Vector2) -> void :
	if selected_grade>=0: list_view.detail_press(self,p);return
	if rects.get("detail_close", Rect2()).has_point(p) or not rects.get("detail", Rect2()).has_point(p): selected = -1

func _finish(m, _first: int, _anchor: Vector2, _scale: Vector2, _k: float) -> void:
	# Keep glyph raster size fixed; opening/closing never blocks on an animation.
	m.ui_commands.append(["reset_transform"])
