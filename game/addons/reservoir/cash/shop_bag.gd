extends RefCounted
# 가게 가방(다이아 장비, 2.47): 낚시터에서 마을 가게 여덟 곳을 바로 연다. 장면을 잠깐 마을로 바꿔 늘 쓰던 그 가게를 열고, 가게를 닫으면 낚시터로 돌아온다.
const Art := preload("res://addons/reservoir/shop_restyle.gd")
const SHOPS := [["work", "어시장", "k_bait", 25], ["up", "낚시 상점", "k_up", 27], ["forge", "대장간", "k_work", 31], ["aqua", "수족관", "k_aqua", 17], ["hall", "마을 회관", "keeper_chief", 30], ["museum", "박물관", "k_museum", 28], ["harbor", "선착장", "keeper_captain", 27], ["pet", "펫 오두막", "", 0]]
const FADE := 0.16
const GUARD := 0.35        # 돌아온 직후의 누름은 던지기로 치지 않는다
var opened := false        # 가게를 고르는 판
var open_t := -10.0
var away := false          # 가방으로 연 가게 안에 있다
var veil_t := -10.0        # 장면이 바뀐 때
var back_t := -10.0
var button := Rect2()
var panel := Rect2()
var cells: Array = []

func shown(m) -> bool: return m.dia.on("bag") and m.scene == "fish" and m.S.get("phase", "") == "idle" and not m.menu_open and not m.rooms.active and not m.lab.active and m.TUT.get("done", false) and not m.tour.active(m) and not m.bait_picker.opened
## 매 순간 맨 먼저: 가게가 닫혔으면 탐험 결과 같은 마을 일이 끼어들기 전에 낚시터로 돌아온다
func update(m) -> void:
	if not away: return
	if m.scene != "village" or not m.trans.is_empty(): away = false;return      # 가게 안에서 다른 곳으로 떠났다
	if m.V.shop != "" or m.market_open or m.settings_open or not m.V.commerce.pending.is_empty(): return
	away = false;back_t = m.ui_clock;veil_t = m.ui_clock;m._switch_scene("fish");m.holding = false
func go(m, key: String) -> void:
	opened = false;away = true;veil_t = m.ui_clock;m.holding = false;m._switch_scene("village");m.V.open_shop(m, key)
## 참이면 이 누름은 여기서 끝난다
func press(m, p: Vector2) -> bool:
	if m.scene == "fish" and m.ui_clock - back_t < GUARD: return true
	if opened:
		for i in cells.size(): if cells[i].has_point(p): go(m, SHOPS[i][0]);return true
		if not panel.has_point(p): opened = false;m.play("ui")
		return true
	if not shown(m) or not button.grow(2).has_point(p): return false
	opened = true;open_t = m.ui_clock;m.holding = false;m.audio_feedback.sound(m, "ui_pack", -8.0);return true

func draw_button(m, y0: float) -> void:
	button = Rect2();if not shown(m): opened = false;return
	button = Rect2(90, y0 + 3, 32, 32);m._ui_texture_rect(m.e_slots.slot, button);var full: bool = m.bag_shoulder() or m.bag_weight() >= m.bag_cap() * 0.9;var hop := roundf(absf(sin(m.ui_clock * 5.0)) * 2.0) if full and fposmod(m.ui_clock, 2.4) < 0.63 else 0.0      # 보관통이 차면 들썩인다
	m._ui_texture_rect_region(m.desk.sheet("gear_dia"), Rect2(button.position + Vector2(1, 1 - hop), Vector2(30, 30)), Rect2(40, 0, 40, 40))
func draw_popup(m) -> void:
	if not opened: return
	var k := 1.0 - pow(1.0 - clampf((m.ui_clock - open_t) / 0.18, 0.0, 1.0), 3.0);m._ui_rect(Rect2(-m.ox, 0, 270 + 2 * m.ox, m.get_viewport_rect().size.y), Color(0.03, 0.05, 0.09, 0.45 * k))
	panel = Rect2(7, roundf(button.position.y - 178.0 + 12.0 * (1.0 - k)), 256, 170);Art.panel(m, panel);Art.header(m, Rect2(panel.position + Vector2(5, 5), Vector2(246, 25)));m._text("어느 가게를 열까요?", Vector2(135, panel.position.y + 22), 12, Color("fff0d1"), true, 200);cells = []
	for i in SHOPS.size():
		var s: Array = SHOPS[i];var b := Rect2(panel.position.x + 9 + (i % 4) * 60, panel.position.y + 34 + (i / 4) * 65, 58, 62);Art.draw_art(m, "card", b);var pit := Rect2(b.position + Vector2(5, 5), Vector2(48, 38));m._ui_rect(pit, Color("5a3a22"));m._ui_rect(pit.grow(-1), Color("9cc4d8"));m._ui_rect(Rect2(pit.position + Vector2(1, 26), Vector2(46, 11)), Color("7fb0c8"))
		if s[2] == "": m.quest_panel._fit(m, m.quest_panel.quest_icon("pet"), pit.grow(-3))
		else:
			var pic: Texture2D = m.V.stage._who(m.V, s[2]);var w := minf(46.0, pic.get_width());var from := clampf(float(s[3]) - w * 0.5, 0.0, pic.get_width() - w);m._ui_texture_rect_region(pic, Rect2(pit.position.x + 1 + floorf((46.0 - w) * 0.5), pit.position.y + 2, w, 35), Rect2(roundf(from), 0, w, 35))
		m._ui_rect(pit, Color("5a3a22"), false, 1);m._text(s[1], Vector2(b.get_center().x, b.end.y - 7), 9, Color("4a2c18"), true, 56);cells.append(b)
## 장면이 바뀌는 순간을 짧게 덮는다
func draw_veil(m) -> void:
	var a: float = 1.0 - (m.ui_clock - veil_t) / FADE;if a > 0.0 and a <= 1.0: m._ui_rect(Rect2(-m.ox, 0, 270 + 2 * m.ox, m.get_viewport_rect().size.y), Color(0.05, 0.07, 0.12, a))
