extends RefCounted
# 캐시 상점 화면(2.45): 상품 칸(오늘의 공짜 상자와 상품)과 다이아 장비 칸(2.47). 지금 앱에서는 결제를 받을 수 없어 값만 보이고, 스토어판에서 locked 자리에 결제를 붙인다.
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
	["광고 제거 한 달", "3,300원", "30일", "광고 보상을 기다림 없이 바로", "res://art/shops/badge_noads.png"],
	["광고 제거 평생", "14,900원", "평생", "한 번 사면 계속 기다림 없이", "res://art/shops/badge_noads.png"]]
const LATER := [["탐험 패스", "9,900원", "res://art/quest/explore.png"], ["낚시터 패스", "9,900원", "res://art/quest/map.png"], ["출석 패스", "4,900원", "res://art/shops/badge_calendar.png"], ["수족관 꾸미기", "5,500원", "res://art/quest/aqua.png"], ["낚싯대·찌 꾸미기", "3,300원", "res://art/icons/float.png"]]
const PACKS := [[100, "1,100원"], [550, "5,500원"], [1200, "11,000원"], [3900, "33,000원"]]      # 다이아 충전
const DONE := {"rod": "낚시터 물가에 한 대 더 세웠어요!", "bag": "낚시터 미끼 칸 옆에 가방을 뒀어요!", "sonar": "던지면 오른쪽 아래에 떠요!", "reel": "이제 누르고 있지 않아도 감겨요!"}
var opened := false
var tab := 0               # 0 상품 · 1 다이아 장비
var ask := ""              # 살지 묻고 있는 장비
var ask_t := -10.0
var sold := {}             # 장비 → 산 시각
var short_t := -10.0       # 다이아가 모자랐던 시각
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
func open(_m) -> void: opened = true;ask = "";list.reset();list.shown = false

func draw(m, h: float) -> void:
	var t: float = m.ui_clock;var dt := 0.016 if t - _t > 0.4 else clampf(t - _t, 0.0, 0.1);_t = t
	var r: Rect2 = m.desk.panel_for(m, h, "cash", "캐시 상점", 462.0);var x := r.position.x + 10.0;rects = {"close": m.desk.close_rect, "panel": r, "buy": [], "tabs": [], "gear": {}, "swap": {}};m.desk.at_tab(m, ["goods", "gear"][tab], tab)
	for i in 2:
		var b := Rect2(x + i * 118, r.position.y + 49, 116, 25);Art.draw_art(m, "button" if i == tab else "card", b);m._text(["상품", "다이아 장비"][i], b.get_center() + Vector2(0, 4), 11, CREAM if i == tab else Color("6e5c49"), true, 104);rects.tabs.append(b)
	var top := Rect2(x, r.position.y + 78, 234, 52);var view := Rect2(x, r.position.y + 134, 231, r.end.y - 12 - (r.position.y + 134))
	if tab == 0: _box(m, top);_goods(m, view, dt);return
	_purse(m, top);_gear(m, view, dt);if ask != "": _ask(m, h)
func _goods(m, view: Rect2, dt: float) -> void:
	list.lay(view, 134.0 + (GOODS.size() - 1) * 72.0 + 24.0 + LATER.size() * 38.0 + 26.0, dt)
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
		if i >= 4: var tag := Rect2(pit.position + Vector2(9, 38), Vector2(32, 11));m._ui_rect(tag, Color("3a1c0a"));m._ui_rect(tag.grow(-1), Color("f2c04e") if i == 5 else Color("fff0d1"));m._text(g[2], tag.get_center() + Vector2(0, 3), 8, INK, true, 30)
		m._text(g[0], b.position + Vector2(66, 20), 12, INK, false, 120);m._text(m._ui_wrap(g[3], 9, 82, 3), b.position + Vector2(66, 35), 9, SOFT, false, 90);m._text(g[2], Vector2(b.end.x - 12 - m._text_w(g[2], 9), b.position.y + 20), 9, Color("a8701c"), false, 60)
	Board._gold_button(m, buy, g[1], t + i * 0.7);var hit := buy.grow(4).intersection(view);if hit.has_area(): rects.buy.append(hit)

# ── 다이아 장비 칸
static func comma(n: int) -> String:
	var t := str(n);var i := t.length() - 3
	while i > 0: t = t.insert(i, ",");i -= 3
	return t
static func gem(m, p: Vector2, side: float, tint := Color.WHITE) -> void: m._ui_texture_rect(m.desk.sheet("gem"), Rect2((p - Vector2(side, side) * 0.5).round(), Vector2(side, side)), false, tint)
func _purse(m, b: Rect2) -> void:
	Art.draw_art(m, "teal", b);var t: float = m.ui_clock;var c := b.position + Vector2(30, 26);m._ui_texture_rect(m.desk.sheet("glow"), Rect2(c - Vector2(30, 28), Vector2(60, 56)), false, Color(0.45, 0.85, 1.0, 0.4 + 0.1 * sin(t * 3.0)));gem(m, c + Vector2(0, roundf(sin(t * 1.8) * 1.4)), 24.0)
	var shake := roundf(sin((t - short_t) * 60.0) * 3.0) if t - short_t < 0.35 else 0.0;m._text(comma(m.dia.total()), b.position + Vector2(56 + shake, 23), 16, Color("ffb9a0") if t - short_t < 0.9 else CREAM, false, 120);m._text("퀘스트를 다 깨면", b.position + Vector2(56, 39), 9, Color("bfe6f2"), false, 104)
	for i in 2:
		var tag := Rect2(b.end.x - 66, b.position.y + 9 + i * 18, 58, 15);m._ui_rect(tag, Color("0c3440"));m._text(["일일", "주간"][i], tag.position + Vector2(5, 11), 9, Color("bfe6f2"), false, 24);var n := str([m.dia.DAILY, m.dia.WEEKLY][i]);m._text(n, Vector2(tag.end.x - 5 - m._text_w(n, 10), tag.position.y + 11), 10, CREAM, false, 20);gem(m, Vector2(tag.end.x - 13 - m._text_w(n, 10), tag.get_center().y), 12.0)
func _gear(m, view: Rect2, dt: float) -> void:
	list.lay(view, m.dia.GEAR.size() * 72.0 + 24.0 + 72.0 + 26.0, dt);var fc: int = m.ui_commands.size();var ft: int = m.text_items.size();var y := view.position.y - list.offset()
	for i in m.dia.GEAR.size():
		var b := Rect2(view.position.x, y, view.size.x, 68);y += 72.0;if b.intersects(view.grow(12)): _piece(m, i, b, view)
	m._text("다이아 충전", Vector2(135, y + 14), 10, SOFT, true, 120);for s in [-1.0, 1.0]: m._ui_rect(Rect2(135 + (s * 74.0 - 36.0), y + 10, 72, 1), Color("cdb98e"))
	y += 24.0
	for i in PACKS.size():
		var b := Rect2(view.position.x + i * 58, y, 56, 68);Art.draw_art(m, "card", b);for k in i + 1: gem(m, b.position + Vector2(28 + [[0], [-6, 6], [-9, 9, 0], [-11, 11, -4, 5]][i][k], 17 + [[0], [2, -1], [3, 3, -3], [4, 4, -4, 3]][i][k]), 18.0)
		m._text(comma(PACKS[i][0]), Vector2(b.get_center().x, b.position.y + 40), 11, INK, true, 52);var tag := Rect2(b.position.x + 4, b.end.y - 20, 48, 15);m._ui_rect(tag, Color("3a1c0a"));m._ui_rect(tag.grow(-1), Color("f2c04e"));m._text(PACKS[i][1], tag.get_center() + Vector2(0, 4), 9, Color("4a2408"), true, 46)
		var hit := b.intersection(view);if hit.has_area(): rects.buy.append(hit)
	y += 72.0;m._text("결제는 플레이 스토어에 나올 때 열려요", Vector2(135, y + 14), 9, SOFT, true, 220)
	var cmds: Array = m.ui_commands.slice(fc);var txts: Array = m.text_items.slice(ft);m.ui_commands.resize(fc);m.text_items.resize(ft);m.ui_commands.append(["clip_group", view, cmds, txts]);list.bar(m, Color("3f2462"))
func _piece(m, i: int, b: Rect2, view: Rect2) -> void:
	var g: Array = m.dia.GEAR[i];var key: String = g[0];var has: bool = m.dia.has(key);var t: float = m.ui_clock;var age := t - float(sold.get(key, -10.0));Art.draw_art(m, "card", b)
	var pit := Rect2(b.position + Vector2(8, 9), Vector2(50, 50));m._ui_rect(pit, Color("8a6d4c"));m._ui_rect(pit.grow(-1), Color("d3ecf6") if has else Color("e7dcf4"));m._ui_rect(Rect2(pit.position + Vector2(1, 32), Vector2(48, 17)), Color("a9d3e6") if has else Color("cdb9e6"))
	var hop := roundf(4.0 * absf(sin(age * 9.0)) * exp(-age * 2.4)) if age < 1.6 else 0.0;m._ui_texture_rect_region(m.desk.sheet("gear_dia"), Rect2(pit.position + Vector2(5, 5 - hop), Vector2(40, 40)), Rect2(40 * i, 0, 40, 40))
	m._text(g[1], b.position + Vector2(66, 20), 12, INK, false, 150);m._text(m._ui_wrap(g[3], 9, 86, 3), b.position + Vector2(66, 34), 9, SOFT, false, 92)
	var r := Rect2(b.end.x - 70, b.end.y - 34, 62, 26)
	if has:
		if key == "ice": m._text("쓰는 중", r.get_center() + Vector2(0, 4), 10, Color("3f8a4a"), true, 60);return
		var on: bool = m.dia.on(key);preload("res://addons/reservoir/settings65.gd")._switch(m, Rect2(r.end.x - 36, r.position.y + 5, 34, 16), on);m._text("켬" if on else "끔", Vector2(r.position.x + 12, r.position.y + 17), 10, Color("3f8a4a") if on else SOFT, true, 24);var spot := r.grow(4).intersection(view);if spot.has_area(): rects.swap[key] = spot
		return
	var rich: bool = m.dia.total() >= g[2];m._ui_rect(r, Color("0c2638"));m._ui_rect(r.grow(-1), Color("a8ecff") if rich else Color("c9bfae"));m._ui_rect(r.grow(-2), Color("2a86c4") if rich else Color("a2937c"));m._ui_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 10)), Color("48aee4") if rich else Color("b3a58e"))
	var n := comma(g[2]);var w: float = m._text_w(n, 12) + 16.0;gem(m, Vector2(r.get_center().x - w * 0.5 + 6.0, r.get_center().y), 12.0);m._text(n, Vector2(roundf(r.get_center().x - w * 0.5 + 16.0), r.get_center().y + 4), 12, Color.WHITE if rich else Color("fff0d1"), false, 40, true)
	if rich: m.desk.glint(m, r, fposmod(t * 0.5 + i * 0.37, 2.4) / 0.36, Color(1, 1, 1, 0.4))
	var hit := r.grow(4).intersection(view);if hit.has_area(): rects.gear[key] = hit
## 살지 한 번 더 묻는다
func _ask(m, h: float) -> void:
	var g: Array = m.dia.GEAR.filter(func(q): return q[0] == ask)[0];var i: int = m.dia.GEAR.find(g)
	m.desk.above(m, func():
		var k := 1.0 - pow(1.0 - clampf((m.ui_clock - ask_t) / 0.16, 0.0, 1.0), 3.0);m._ui_rect(Rect2(-m.ox, 0, 270 + 2 * m.ox, h), Color(0.03, 0.04, 0.08, 0.62 * k));var r := Rect2(31, roundf(h * 0.5) - 82 + roundf(10.0 * (1.0 - k)), 208, 164);Art.panel(m, r)
		m._ui_texture_rect(m.desk.sheet("glow"), Rect2(r.get_center().x - 46, r.position.y - 4, 92, 86), false, Color(0.5, 0.85, 1.0, 0.45));m._ui_texture_rect_region(m.desk.sheet("gear_dia"), Rect2(r.get_center().x - 20, r.position.y + 18, 40, 40), Rect2(40 * i, 0, 40, 40));m._text(g[1], Vector2(135, r.position.y + 78), 14, INK, true, 190)
		var line := "다이아 %s개로 살까요?" % comma(g[2]);m._text(line, Vector2(135, r.position.y + 97), 11, INK, true, 190);m._text("사고 나면 %s개 남아요" % comma(m.dia.total() - int(g[2])), Vector2(135, r.position.y + 113), 10, SOFT, true, 194)
		rects.no = Rect2(r.position.x + 14, r.end.y - 39, 86, 27);rects.yes = Rect2(r.end.x - 100, r.end.y - 39, 86, 27);Art.button(m, rects.no, "그만두기", false);Art.button(m, rects.yes, "사기", true))
func _buy(m) -> void:
	var key := ask;ask = "";if not m.dia.buy(m, key): m.show_toast("저장하지 못했어요. 다시 눌러 주세요");m.audio_feedback.sound(m, "spend_deny", -8.0);return
	sold[key] = m.ui_clock;m.desk.react(m, "buy");m.audio_feedback.sound(m, "tw_chest", -7.0);m.audio_feedback.sound(m, "dia_ping", -10.0, 1.3);m.buzz([30, 30, 90]);m.desk.blast(m, Vector2(135, rects.panel.get_center().y), "star", 1.6)
	m.show_toast("보관통에 이제 %s까지 들어가요!" % m._wtxt(m.bag_cap()) if key == "ice" else DONE[key], Color("9fe6ff"))

func input_event(m, e: InputEvent) -> bool:
	if not opened: return false
	list.input(m, e, func(p): press(m, p));return true
func press(m, p: Vector2) -> void:
	if ask != "":
		if rects.get("yes", Rect2()).has_point(p): _buy(m)
		elif rects.get("no", Rect2()).has_point(p) or m.ui_clock - ask_t > 0.3: ask = "";m.play("ui")
		return
	if rects.get("close", Rect2()).has_point(p): m.play("ui");opened = false;list.shown = false;return
	if m.desk.press(m, p): return
	for i in rects.get("tabs", []).size(): if rects.tabs[i].has_point(p) and i != tab: tab = i;list.reset();m.play("ui");return
	for key in rects.get("gear", {}):
		if not rects.gear[key].has_point(p): continue
		if m.dia.total() < m.dia.price(key): short_t = m.ui_clock;m.show_toast("다이아가 %s개 모자라요" % comma(m.dia.price(key) - m.dia.total()), Color("ffdc96"));m.audio_feedback.sound(m, "spend_deny", -10.0);return
		ask = key;ask_t = m.ui_clock;m.play("ui");return
	for key in rects.get("swap", {}):
		if rects.swap[key].has_point(p):
			if m.dia.switch(m, key): m.play("ui");m.desk.spin(2.0)
			else: m.show_toast("저장하지 못했어요. 다시 눌러 주세요")
			return
	for r in rects.get("buy", []): if r.has_point(p): m.pass_panel.locked(m);return
	if rects.get("detail", Rect2()).has_point(p): m.play("ui");opened = false;list.shown = false;m.pass_panel.open(m)
