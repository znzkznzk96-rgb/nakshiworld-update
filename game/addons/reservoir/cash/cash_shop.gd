extends RefCounted
# 캐시 상점 화면(2.45): 오늘의 공짜 상자와 상품. 지금 앱에서는 결제를 받을 수 없어 값만 보이고, 스토어판에서 locked 자리에 결제를 붙인다.
const Art := preload("res://addons/reservoir/shop_restyle.gd")
const Board := preload("res://addons/reservoir/cash/pass_panel.gd")
const Pass := preload("res://addons/reservoir/cash/season_pass.gd")
const CREAM := Color("fff0d1")
const INK := Color("4a2c18")
const SOFT := Color("7a5a3a")
const BOX := {"frag": 5, "bait": 3}      # 오늘의 공짜 상자
# 이름, 값, 얼마 동안, 받는 것, 그림
const GOODS := [
	["만선 패스", "9,900원", "4주마다", "금색 줄, 자라는 낚싯대, 심부름하는 고양이", "res://art/guide64/pass.png"],
	["만선 패스 플러스", "19,900원", "4주마다", "10칸 바로 열기, 금빛 펫 먼저", "res://art/shops/badge_pass_plus.png"],
	["시작 꾸러미", "2,900원", "한 번만", "S급 펫 골라 받기, 미끼 묶음", "res://art/pet_hut/prop_chest.png"],
	["도감 패스", "9,900원", "평생", "도감 10종마다 선물 하나", "res://art/quest/dex.png"],
	["광고 제거", "14,900원", "평생", "광고 보상을 기다림 없이 바로", "res://art/shops/badge_noads.png"]]
const LATER := [["탐험 패스", "9,900원", "res://art/quest/explore.png"], ["낚시터 패스", "9,900원", "res://art/quest/map.png"], ["출석 패스", "4,900원", "res://art/shops/badge_calendar.png"], ["수족관 꾸미기", "5,500원", "res://art/quest/aqua.png"], ["낚싯대·찌 꾸미기", "3,300원", "res://art/icons/float.png"]]
var opened := false
var button := Rect2()
var rects := {}
var list = preload("res://addons/reservoir/desk_list.gd").new()
var box_t := -10.0
var _t := -10.0
var _tex := {}
func tex(path: String) -> Texture2D:
	if not _tex.has(path): _tex[path] = load(path)
	return _tex[path]
func draw_button(m) -> void:
	button = Rect2();if not m.pass_panel.shown(m): return
	button = Rect2(231, m.get_viewport_rect().size.y - m.bot_pad - 100, 34, 32);m._ui_texture_rect(preload("res://art/guide64/box.png"), button);m._ui_texture_rect(tex("res://art/guide64/cash.png"), Rect2(button.position + Vector2(5, 4), Vector2(24, 24)));m._text("상점", button.position + Vector2(17, 41), 8, CREAM, true, 42, true)
	if m.ads.left("box") > 0: m._ui_rect(Rect2(button.position + Vector2(27, 1), Vector2(6, 6)), Color("a43b30"));m._ui_rect(Rect2(button.position + Vector2(28, 2), Vector2(2, 2)), Color("ffb999"))
func open(_m) -> void: opened = true;list.reset();list.shown = false

func draw(m, h: float) -> void:
	var t: float = m.ui_clock;var dt := 0.016 if t - _t > 0.4 else clampf(t - _t, 0.0, 0.1);_t = t
	var r: Rect2 = m.desk.panel_for(m, h, "cash", "캐시 상점", 446.0);var x := r.position.x + 10.0;rects = {"close": m.desk.close_rect, "panel": r, "buy": []}
	_box(m, Rect2(x, r.position.y + 49, 234, 52))
	var view := Rect2(x, r.position.y + 105, 231, r.end.y - 12 - (r.position.y + 105));list.lay(view, 134.0 + 4 * 72.0 + 24.0 + LATER.size() * 38.0 + 26.0, dt)
	var fc: int = m.ui_commands.size();var ft: int = m.text_items.size();var y := view.position.y - list.offset()
	for i in GOODS.size():
		var tall := 130.0 if i == 0 else 68.0;var b := Rect2(view.position.x, y, view.size.x, tall);if b.intersects(view.grow(12)): _good(m, i, b, view)
		y += tall + 4.0
	m._text("곧 나와요", Vector2(135, y + 14), 10, SOFT, true, 120);for s in [-1.0, 1.0]: m._ui_rect(Rect2(135 + (s * 74.0 - 40.0), y + 10, 80, 1), Color("cdb98e"))
	y += 24.0
	for g in LATER:
		var b := Rect2(view.position.x, y, view.size.x, 34);y += 38.0;if not b.intersects(view.grow(12)): continue
		m._ui_rect(b, Color("cdb98e"));m._ui_rect(b.grow(-1), Color("f1e6c9"));m.ui_commands.append(["mark", b]);m.quest_panel._fit(m, tex(g[2]), Rect2(b.position + Vector2(7, 5), Vector2(24, 24)));m._text(g[0], b.position + Vector2(38, 21), 10, SOFT, false, 110);m._text(g[1], Vector2(b.end.x - 10 - m._text_w(g[1], 10), b.position.y + 21), 10, Color("9a835f"), false, 70)
	m._text("결제는 플레이 스토어에 나올 때 열려요", Vector2(135, y + 14), 9, SOFT, true, 220)
	var cmds: Array = m.ui_commands.slice(fc);var txts: Array = m.text_items.slice(ft);m.ui_commands.resize(fc);m.text_items.resize(ft);m.ui_commands.append(["clip_group", view, cmds, txts]);list.bar(m, Color("3f2462"))
## 오늘의 공짜 상자
func _box(m, b: Rect2) -> void:
	Art.draw_art(m, "teal", b);var t: float = m.ui_clock;var c := b.position + Vector2(30, 26);var left: int = m.ads.left("box");var age := t - box_t;var frame := 0
	if age < 0.9: frame = clampi(int(age / 0.1), 0, 8)
	elif left > 0 and fposmod(t, 2.2) < 0.5: c.x += roundf(sin(t * 50.0) * 1.2)
	m._ui_texture_rect(m.desk.sheet("glow"), Rect2(c - Vector2(30, 28), Vector2(60, 56)), false, Color(1.0, 0.85, 0.45, (0.5 if left > 0 else 0.15) + 0.1 * sin(t * 4.0)));m._ui_texture_rect_region(tex("res://art/pet_hut/prop_chest.png"), Rect2((c - Vector2(20, 20)).round(), Vector2(40, 40)), Rect2(frame * 32, 0, 32, 32), Color.WHITE if left > 0 or age < 0.9 else Color(0.7, 0.66, 0.74))
	m._text("오늘의 공짜 상자", b.position + Vector2(56, 18), 10, CREAM, false, 90);m._text("펫 조각 %d" % BOX.frag, b.position + Vector2(56, 31), 9, Color("e4d0ff"), false, 80);m._text("미끼 %d" % BOX.bait, b.position + Vector2(56, 43), 9, Color("e4d0ff"), false, 80)
	if not m.ads.offer(m, "box", Rect2(b.end.x - 90, b.position.y + 14, 83, 26), "열기", "펫 조각 %d · 미끼 %d" % [BOX.frag, BOX.bait], func():
		var f: int = int(m.pet_hut.get("f", 0));var id := Pass.bait_id(m);for k in BOX: Pass.give(m, {"kind": k, "n": BOX[k]})
		box_t = m.ui_clock;m.desk.react(m, "buy");return func(): m.pet_hut["f"] = f;m.region_shop.stocks[id] -= int(BOX.bait)) and m.ads.left("box") <= 0: m._text("내일 또 받아요", Vector2(b.end.x - 12 - m._text_w("내일 또 받아요", 9), b.position.y + 30), 9, Color("c9b2e8"), false, 90)
func _good(m, i: int, b: Rect2, view: Rect2) -> void:
	var g: Array = GOODS[i];var t: float = m.ui_clock;Art.draw_art(m, "card", b);var buy := Rect2(b.end.x - 78, b.end.y - 34, 70, 26)
	if i == 0:      # 만선 패스는 짐을 가득 실은 배와 함께 크게
		var win := Rect2(b.position + Vector2(7, 7), Vector2(b.size.x - 14, 60));m._ui_rect(win.grow(1), Color("3a1c0a"));m._ui_texture_rect_region(m.desk.sheet("wall_pass"), win, Rect2(90, 74, win.size.x, 60));var bob := roundf(sin(t * 1.3) * 1.4)
		m._ui_texture_rect_region(m.desk.sheet("boat_pass"), Rect2(win.position.x + 2, win.position.y + 2 + bob, win.size.x - 4, 56.0 - bob), Rect2(222 * 5 + 4, 44, win.size.x - 4, 56.0 - bob));m._ui_rect(Rect2(win.position.x, win.end.y - 7, win.size.x, 7), Color("5b6fae"));for k in 7: m._ui_rect(Rect2(win.position.x + fposmod(k * 34.0 + t * 5.0, win.size.x - 9), win.end.y - 6 + k % 3 * 2, 8, 1), Color(1, 0.93, 0.8, 0.55))
		m._text(g[0], b.position + Vector2(12, 85), 14, INK, false, 110);m._text(g[2], b.position + Vector2(18 + m._text_w(g[0], 14), 84), 9, Color("a8701c"), false, 50);m._text(m._ui_wrap(g[3], 9, 136, 2), b.position + Vector2(12, 101), 9, SOFT, false, 138);rects.detail = Rect2(win.position, Vector2(win.size.x, 90)).intersection(view)
	else:
		var pit := Rect2(b.position + Vector2(8, 9), Vector2(50, 50));m._ui_rect(pit, Color("8a6d4c"));m._ui_rect(pit.grow(-1), Color("e7dcf4"));m._ui_rect(Rect2(pit.position + Vector2(1, 32), Vector2(48, 17)), Color("cdb9e6"));var pic := tex(g[4])
		if i == 2: m._ui_texture_rect_region(pic, Rect2(pit.position + Vector2(5, 5), Vector2(40, 40)), Rect2(0, 0, 32, 32))
		else: m.quest_panel._fit(m, pic, pit.grow(-5))
		m._text(g[0], b.position + Vector2(66, 20), 12, INK, false, 120);m._text(m._ui_wrap(g[3], 9, 82, 3), b.position + Vector2(66, 35), 9, SOFT, false, 90);m._text(g[2], Vector2(b.end.x - 12 - m._text_w(g[2], 9), b.position.y + 20), 9, Color("a8701c"), false, 60)
	Board._gold_button(m, buy, g[1], t + i * 0.7);var hit := buy.grow(4).intersection(view);if hit.has_area(): rects.buy.append(hit)

func input_event(m, e: InputEvent) -> bool:
	if not opened: return false
	list.input(m, e, func(p): press(m, p));return true
func press(m, p: Vector2) -> void:
	if rects.get("close", Rect2()).has_point(p): m.play("ui");opened = false;list.shown = false;return
	if m.desk.press(m, p): return
	for r in rects.get("buy", []): if r.has_point(p): m.pass_panel.locked(m);return
	if rects.get("detail", Rect2()).has_point(p): m.play("ui");opened = false;list.shown = false;m.pass_panel.open(m)
