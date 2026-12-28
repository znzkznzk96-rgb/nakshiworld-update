extends RefCounted
# 광고 보상 자리(2.45). 눌러야만 나오고, 자리마다 하루 횟수가 있으며 모두 합쳐 하루 10번까지다.
# 지금 앱에는 광고가 붙지 않아 영상 대신 5초 카드를 보여 준다. 스토어판에서는 playing이 켜져 있는 동안(update·draw)만 진짜 광고로 바꾸면 된다.
const DAILY := 10
const WAIT := 5.0
const GUARD := 600        # 단추가 뜨고 나서 눌리기까지(밀리초). 화면을 두드리던 손가락이 잘못 누르지 않게
const FERRY := 600.0      # 단체 손님 배가 머무는 시간(초)
# 진도를 가장 당기는 것은 쉬는 동안 번 비늘과 다시 걸기다(analysis/pass-20261228). 횟수를 늘리려면 다시 재 본다
const LIMIT := {"pond": 2, "retry": 1, "sell": 2, "idle": 1, "forge": 1, "pull": 1, "box": 1, "pass": 2, "chest": 1, "bait": 2, "event": 1, "mine": 1, "ferry": 1, "exwin": 1, "exlose": 1, "rest": 1, "swap": 1, "lamp": 1}
const Art := preload("res://addons/reservoir/shop_restyle.gd")
const INK := Color("fff0d1")
var day := ""
var used := {}
var ferry_until := 0.0
var offers := {}          # 지금 화면에 있는 단추 {자리: {rect, run, note}}
var seen := {}            # 자리: [처음 보인 때, 마지막으로 보인 프레임]
var playing := {}         # 보는 중 {spot, note, run, t}
var armed := ""           # 손가락이 눌러 둔 단추
var quiet := 0            # 이때까지는 누름을 삼킨다. 카드를 닫은 손가락이 뒤 화면을 누르지 않게
var claim_rect := Rect2()
var stop_rect := Rect2()

func today() -> String: return Time.get_date_string_from_system()
func _roll() -> void:
	if day != today(): day = today();used = {}
func total() -> int:
	_roll();var n := 0
	for k in used: n += int(used[k])
	return n
func left(spot: String) -> int:
	_roll();return maxi(0, mini(int(LIMIT[spot]) - int(used.get(spot, 0)), DAILY - total()))
func ferry() -> float: return 2.0 if Time.get_unix_time_from_system() < ferry_until else 1.0
func serialize() -> Dictionary: return {"d": day, "n": used.duplicate(), "ferry": ferry_until}
func restore(d) -> void:
	day = "";used = {};ferry_until = 0.0
	if not d is Dictionary: return
	day = str(d.get("d", ""));ferry_until = minf(float(d.get("ferry", 0.0)), Time.get_unix_time_from_system() + FERRY)
	var n = d.get("n", {})
	if n is Dictionary: for k in n: if LIMIT.has(k): used[k] = clampi(int(n[k]), 0, int(LIMIT[k]))

# ── 단추 놓기
func begin() -> void: offers = {}
## 자리 이름 뒤에 ":"로 덧붙인 것(퀘스트 번호)은 횟수를 셀 때 떼어 낸다. 고양이가 말로 짚어 주는 동안에는 숨기고, 말을 거두면(낚시터에 나와 있을 때) 다시 보인다. 사고파는 확인 창이 떠 있을 때도 숨긴다
func can(m, spot: String) -> bool: return playing.is_empty() and left(spot.get_slice(":", 0)) > 0 and m.TUT.get("done", false) and not m.tour.active(m) and (m.tour.walk == "" or m.tour.line == "") and not m.lab.active and m.V.commerce.pending.is_empty() and m.equipment.pending_sale.is_empty()
## 단추를 그리지 않고 자리만 알린다(펫 오두막처럼 스스로 그리는 화면). run은 보상을 주고 되돌리는 함수를 돌려주거나, 스스로 저장했으면 성공 여부를 돌려준다
func place(m, spot: String, r: Rect2, note: String, run: Callable) -> bool:
	if not can(m, spot): return false
	var f := Engine.get_process_frames();var was: Array = seen.get(spot, [0, -9])
	seen[spot] = [Time.get_ticks_msec() if f - int(was[1]) > 3 else was[0], f]
	offers[spot] = {"rect": r, "note": note, "run": run};return true
## 단추 하나: 왼쪽에 "광고" 표, 가운데 글, 오른쪽에 오늘 남은 횟수
func offer(m, spot: String, r: Rect2, label: String, note: String, run: Callable, size := 10) -> bool:
	if not place(m, spot, r, note, run): return false
	button(m, r, label, left(spot), armed == spot, size);return true
## 좁은 자리에 놓는 작은 단추(세모와 글만)
func offer_small(m, spot: String, r: Rect2, label: String, note: String, run: Callable) -> bool:
	if not place(m, spot, r, note, run): return false
	var q := Rect2(r.position + Vector2(0, 1 if armed == spot else 0), r.size);m._ui_rect(q, Color("0d1626"));m._ui_rect(q.grow(-1), Color("e2a63c"));m._ui_rect(Rect2(q.position + Vector2(1, 1), Vector2(q.size.x - 2, 1)), Color("ffe08a"));m._ui_rect(Rect2(q.position.x + 1, q.end.y - 3, q.size.x - 2, 2), Color("b8791e"))
	var w: float = m._text_w(label, 9);var x := roundf(q.get_center().x - (w + 7.0) * 0.5);for i in 4: m._ui_rect(Rect2(x + i, roundf(q.get_center().y) - 4 + i, 1, 8 - i * 2), Color("3a220c"))
	m._text(label, Vector2(x + 7, q.get_center().y + 3), 9, Color("3a220c"), false, w + 4);return true
static func button(m, r: Rect2, label: String, count: int, down := false, size := 10) -> void:
	r = Rect2(r.position + Vector2(0, 1 if down else 0), r.size)
	m._ui_rect(r.grow(1), Color("0d1626"));m._ui_rect(r, Color("e2a63c"));m._ui_rect(r.grow(-1), Color("1d3a5c") if not down else Color("16304d"))
	m._ui_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), Color("5d86b4"));m._ui_rect(Rect2(r.position.x + 1, r.end.y - 3, r.size.x - 2, 2), Color("12263f"))
	var tag := Rect2(r.position.x + 4, roundf(r.get_center().y - 7), 33, 14);m._ui_rect(tag, Color("e2a63c"));m._ui_rect(Rect2(tag.position, Vector2(tag.size.x, 1)), Color("ffe08a"))
	for i in 4: m._ui_rect(Rect2(tag.position.x + 4 + i, tag.position.y + 3 + i, 1, 8 - i * 2), Color("3a220c"))      # 작은 세모(재생)
	m._text("광고", Vector2(tag.position.x + 11, tag.position.y + 11), 9, Color("3a220c"), false, 22)
	var tail := "%d" % count;var w: float = m._text_w(tail, 9);var dot := Rect2(r.end.x - w - 12, roundf(r.get_center().y - 6), w + 8, 12);m._ui_rect(dot, Color("0f2036"))
	m._text(tail, Vector2(dot.position.x + 4, dot.position.y + 10), 9, Color("9fd8ff"), false, 20)
	var a := tag.end.x + 3.0;var b := dot.position.x - 3.0;m._text(label, Vector2((a + b) * 0.5, r.get_center().y + 4), size, INK, true, b - a)

# ── 누르기. 참이면 이 사건은 여기서 끝난다
func input(m, e: InputEvent) -> bool:
	var touch: bool = e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)
	var ghost: bool = e is InputEventMouse and e.device == InputEvent.DEVICE_ID_EMULATION
	if not playing.is_empty():
		if touch and not ghost and not e.pressed and armed == "":
			var p: Vector2 = e.position - Vector2(m.ox, 0)
			if float(playing.t) >= WAIT and claim_rect.grow(6).has_point(p): finish(m)
			elif float(playing.t) < WAIT and stop_rect.grow(6).has_point(p): cancel(m)
		if touch and not e.pressed: armed = ""
		return e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag
	if touch or e is InputEventMouseMotion or e is InputEventScreenDrag:
		if Time.get_ticks_msec() < quiet: return true
	if not touch: return armed != "" and (e is InputEventMouseMotion or e is InputEventScreenDrag)
	var at: Vector2 = e.position - Vector2(m.ox, 0)
	if e.pressed:      # 안드로이드는 손가락보다 가짜 마우스를 먼저 보낸다. 단추 위의 가짜 누름도 삼켜야 뒤 화면이 눌리지 않는다
		for spot in offers:
			if not offers[spot].rect.grow(3).has_point(at): continue
			if not ghost: armed = spot if Time.get_ticks_msec() - int(seen[spot][0]) >= GUARD else "-"      # 막 뜬 단추는 눌러도 반응하지 않지만, 뒤 화면으로도 넘기지 않는다
			return true
		return ghost and armed != ""
	if armed == "": return false
	if ghost: return true
	var spot := armed;armed = "";quiet = Time.get_ticks_msec() + 120
	if offers.has(spot) and offers[spot].rect.grow(8).has_point(at): start(m, spot)
	return true

# ── 보기
func start(m, spot: String) -> void:
	if not can(m, spot) or not offers.has(spot): return
	playing = {"spot": spot.get_slice(":", 0), "note": offers[spot].note, "run": offers[spot].run, "t": 0.0};m.holding = false;m.menu_open = false;armed = ""
	m.audio_feedback.sound(m, "shop_open", -9.0, 1.1)
func update(m, dt: float) -> void:
	var was: float = playing.t;playing.t += dt
	if was < WAIT and playing.t >= WAIT: m.audio_feedback.sound(m, "ui_pin", -6.0, 1.2);m.buzz(30)
func _close(m) -> void: playing = {};armed = "";quiet = Time.get_ticks_msec() + 350;m.holding = false
func cancel(m) -> void: _close(m);m.audio_feedback.sound(m, "shop_close", -12.0)
func finish(m) -> void:
	var p := playing;_close(m);_roll();used[p.spot] = int(used.get(p.spot, 0)) + 1
	var done = p.run.call();var ok: bool = done if done is bool else m._save_game()
	if ok:
		m.audio_feedback.sound(m, "record", -7.0, 1.1);m.buzz([40, 30, 60]);m.tip_t = 0.0      # "어장이 비었어요" 같은 지난 안내를 거둔다
		if p.spot not in ["box", "pass", "retry", "pull"]: m.show_toast("받았어요 · " + str(p.note), Color("ffe08a"))
		return
	used[p.spot] -= 1
	if done is Callable and done.is_valid(): done.call()
	m.show_toast("저장하지 못했어요. 다시 눌러 주세요", Color("ffdc96"))

# ── 낚시터: 할 일이 없는 동안 가장 급한 것 하나만 띄운다
const Pass := preload("res://addons/reservoir/cash/season_pass.gd")
var pick: Array = []      # 팔 물고기를 미리 세어 둔 것
var pick_n := -1
var pick_at := -9
static func short(v: int) -> String: return preload("res://addons/reservoir/market_ui.gd").short(v)
func draw_chip(m, y0: float) -> void:
	if m.rooms.active or m.bait_picker.opened or m.weather_ui.open_t >= 0.0 or not m._overlay_free(): return
	var r := Rect2(40, y0 - 38, 190, 28)
	if (m.bag_shoulder() or m.bag_weight() >= m.bag_cap() * 0.9) and left("sell") > 0:
		var f := Engine.get_process_frames();if f - pick_at > 3 or pick_n != m.bag.size(): pick = loot(m);pick_n = m.bag.size()      # 번들을 따지는 데 몇 밀리초가 걸려 단추가 새로 뜰 때만 센다
		pick_at = f;if not pick.is_empty(): offer(m, "sell", r, "여기서 %d마리 팔기" % pick.size(), "물고기 %d마리 · 비늘 %s" % [pick.size(), short(worth(m, pick))], sell.bind(m));return
	if m.pond_stock < 1.0:
		var n := pond_gain(m);if offer(m, "pond", r, "물고기 %d마리 채우기" % n, "어장에 물고기 %d마리" % n, fill.bind(m)): return
	var id: int = m.region_shop.selected_bait
	if id >= 0 and m.region_shop.bait_unlocked(id) and m.region_shop.bait_usable(m, id) and m.region_shop.stock(m, id) == 0:
		var name: String = m.region_shop.BAIT_NAMES[id];if offer(m, "bait", r, "%s 5개" % name, "%s 5개" % name, bait.bind(m, id)): return
	var more: float = m.weather.ending(m)
	if more >= 0.0: var name: String = m.weather.EVENT[m.weather.spot][0];offer(m, "event", r, "%s 75초 더" % name, "%s 75초 더 이어지기" % name, m.weather.stretch)
## 어장 회복 10분 치
func pond_gain(m) -> int: return maxi(1, mini(ceili(m.pond_recovery() / 6.0), floori(m.pond_max() - m.pond_stock)))
func fill(m):
	var was: float = m.pond_stock;m.pond_stock = minf(m.pond_max(), was + pond_gain(m));m.audio_feedback.sound(m, "splash_b", -9.0);return func(): m.pond_stock = was
func bait(m, id: int):
	var was: int = m.region_shop.stock(m, id)
	if id == 0: m.bait += 5
	else: m.region_shop.stocks[id] += 5
	return func():
		if id == 0: m.bait = was
		else: m.region_shop.stocks[id] = was
## 팔 물고기의 번호들. 번들에 모자란 물고기와 주인은 남긴다
func loot(m) -> Array:
	var keep := {}
	for area in 6:
		if not m.region_shop.is_unlocked(area): continue
		for kind in 3: for one in m.progression.donation_plan(m, area, kind): keep[int(one.index)] = true
	return range(m.bag.size()).filter(func(i): return not keep.has(i) and int(m.bag[i].sp) % 20 != 19)
func worth(m, out: Array) -> int:
	var sum := 0;for i in out: sum += int(m.bag[i].price)
	return sum
func sell(m, out: Array = []):
	if out.is_empty(): out = loot(m)
	var gain := worth(m, out);var gold: int = m.gold;var bag: Array = m.bag.duplicate(true);var back: Dictionary = m.buyback.serialize();var rest: Array = []
	for i in m.bag.size():
		if i in out: m.buyback.remember(m.bag[i])
		else: rest.append(m.bag[i])
	m.bag = rest;m.gold += gain;if m.bag_weight() <= m.bag_cap(): for f in m.bag: f.erase("shoulder")      # 자리가 나면 어깨에 멘 물고기도 통에 넣는다
	m.play("catch");return func(): m.gold = gold;m.bag = bag;m.buyback.restore(back)

# ── 놓친 물고기 다시 걸기 · 백룸 등불
func second_chance(m, fought: bool) -> String:
	if not fought or m.S.get("tutFish", false): return ""
	if m.rooms.active: return "lamp" if m.rooms.next == "end" and can(m, "lamp") else ""
	return "retry" if int(m.S.get("star", 0)) >= 2 and can(m, "retry") else ""
## 놓친 화면이 단추를 고를 때까지 7초 동안 기다린다
func hold(m, dt: float) -> void:
	if m.S.get("second", "") == "": return
	var stay := float(m.S.failFx) + 1.0;if m.S.t < stay: return
	m.S.wait = float(m.S.get("wait", 7.0)) - dt;if m.S.wait > 0.0: m.S.t = stay
func let_go(m) -> void:
	if m.S.get("second", "") != "" and float(m.S.get("wait", 7.0)) < 6.2: m.S.second = "";m.S.t = float(m.S.failFx) + 1.7
func draw_second(m, r: Rect2) -> bool:
	var kind: String = m.S.get("second", "");if kind == "" or m.menu_open or not m._overlay_free(): return false
	var label := "%s 다시 걸기" % ("주인" if m.S.get("owner", false) else "★%d" % (int(m.S.star) + 1)) if kind == "retry" else "등불 1개로 이어 하기";var ok := offer(m, kind, Rect2(r.position.x + 16, r.end.y - 58, r.size.x - 32, 28), label, label, (again if kind == "retry" else relight).bind(m))
	if ok: m._text("다른 곳을 누르면 보내 줘요 %d" % ceili(float(m.S.get("wait", 7.0))), Vector2(135, r.end.y - 14), 9, Color("77644d"), true, 205)
	return ok
func again(m):
	var lost: Dictionary = m.S;var area := int(lost.get("owner_region", m.active_region));var gauge: float = m.progression.owner_gauge[area];var fish: Dictionary = lost.fresh.duplicate();fish.phase = "pre";fish.t = 0.0;fish.encounter_at = m.clock;fish.erase("owner_settled");fish.erase("fresh")
	if fish.get("owner", false): m.progression.owner_gauge[area] = 100.0      # 주인을 놓치면 내려간 게이지를 되돌린다
	m.S = fish;m.msg = "";m.set_anim("idle");m.pet_missed = false;m.reveal_c = Vector2.INF;return func(): m.S = lost;m.progression.owner_gauge[area] = gauge
func relight(m):
	var R = m.rooms;var was := [R.floor_now, R.gauge, R.lights, R.next, R.held, m.S];R.floor_now = int(R.held.floor);R.gauge = float(R.held.gauge);R.lights = 1;R.next = "";R.held = {};m.S = {"phase": "idle"};m.set_anim("idle");m.msg = ""
	return func(): R.floor_now = was[0];R.gauge = was[1];R.lights = was[2];R.next = was[3];R.held = was[4];m.S = was[5]

# ── 결과 카드: 보물상자 하나 더
func draw_chest(m) -> void:
	if not m.S.get("chest", false) or m.rooms.active or not m.ui_rects.has("keep") or m.menu_open or not m._overlay_free(): return      # 카드 위에 연 창 밑에서 눌리지 않게
	var k: Rect2 = m.ui_rects.keep;var r := Rect2(k.position.x + 25, k.end.y + 5, 190, 27);var low: Rect2 = m.ui_rects.get("menu", Rect2())
	if low.has_area() and r.end.y > low.position.y - 1.0: r = Rect2(90, r.position.y, 170, 27)      # 낮은 화면에서는 메뉴와 미끼 옆으로 비킨다
	offer(m, "chest", r, "보물상자 하나 더", "보물상자 하나 더", chest.bind(m))
func chest(m):
	var was := [m.gold, m.pearl, m.expedition.data.pouches, m.S.extras.duplicate(true)];m.twist.chest = true;m.twist.settle(m);m.audio_feedback.sound(m, "tw_chest", -5.0, 1.1)
	return func(): m.gold = was[0];m.pearl = was[1];m.expedition.data.pouches = was[2];m.S.extras = was[3]

func call_ferry(m): var was := ferry_until;ferry_until = Time.get_unix_time_from_system() + FERRY;m.audio_feedback.sound(m, "gull1", -8.0);return func(): ferry_until = was

# ── 다시 들어왔을 때: 쉬는 동안 번 비늘의 절반을 더
var earned := 0      # 더 받을 비늘
var greet := 0.0
func welcome(earn: int, away: float) -> void:
	if away >= 600.0: earned = earn / 2;greet = 20.0
func draw_welcome(m) -> void:
	if earned <= 0: return
	if greet <= 0.0 or m.scene not in ["fish", "village"] or m.V.shop != "" or m.menu_open or not m._overlay_free() or str(m.S.get("phase", "")) != "idle": 
		if greet <= 0.0: earned = 0
		return
	greet -= m.get_process_delta_time();var y: float = (m.tip_rect().end.y if m.tip_t > 0.0 else m.top_y + (164.0 if m.scene == "village" else 74.0)) + 6.0
	offer(m, "idle", Rect2(40, y, 190, 28), "절반 더 받기 +%s" % short(earned), "쉬는 동안 번 비늘 %s 더" % short(earned), bonus.bind(m))
func bonus(m):
	var n := earned;var gold: int = m.gold;m.gold += n;earned = 0;return func(): m.gold = gold;earned = n;greet = 10.0

# ── 5초 카드: 텔레비전 앞에 앉은 고양이
func draw(m, h: float) -> void:
	var t: float = playing.t;var wide: float = m.VW + 2.0 * m.ox;var c := Vector2(135, roundf(h * 0.36))
	m._ui_rect(Rect2(-m.ox - 2, -2, wide + 4, h + 4), Color("0b1220"))
	var wall: Texture2D = m.desk.sheet("wall_cash");var top := c.y - 118.0;m._ui_texture_rect_region(wall, Rect2(-m.ox, top, wide, 150), Rect2(200.0 - 135.0 - m.ox, 0, wide, 150), Color(0.42, 0.44, 0.60))
	var ground: Texture2D = m.desk.sheet("floor_cash");m._ui_texture_rect_region(ground, Rect2(-m.ox, top + 150, wide, 74), Rect2(200.0 - 135.0 - m.ox, 0, wide, 74), Color(0.40, 0.42, 0.56))
	var glow: Texture2D = m.desk.sheet("glow");m._ui_texture_rect(glow, Rect2(c - Vector2(118, 104), Vector2(236, 208)), false, Color(0.45, 0.78, 1.0, 0.34 + 0.05 * sin(t * 9.0)))
	var tv: Texture2D = m.desk.sheet("tv");var at := (c - Vector2(68, 62)).round();var screen := Rect2(at + Vector2(12, 26), Vector2(112, 66))
	m._ui_texture_rect(tv, Rect2(at, tv.get_size()));_show(m, screen, t)
	for i in range(0, 66, 2): m._ui_rect(Rect2(screen.position + Vector2(0, i), Vector2(112, 1)), Color(0, 0, 0, 0.10))      # 화면 주사선
	var f := int(fposmod(m.ui_clock, 3.6) / 3.6 * 16.0) % 16;var joy := t - WAIT;if joy >= 0.0 and joy < 1.1: f = 28 + clampi(int(joy / 1.1 * 12.0), 0, 11)
	m._ui_texture_rect_region(m.desk.sheet("cat"), Rect2(Vector2(20, top + 128), Vector2(64, 64)), Rect2(f % 8 * 64, f / 8 * 64, 64, 64))
	var card := Rect2(20, roundf(top + 214), 230, 126);m._ui_style_box(m.sb_panel, card)
	m._text("광고가 나올 자리예요", Vector2(135, card.position.y + 25), 14, Color("4a2c18"), true, 210)
	m._text("지금은 시험 중이라 %d초만 기다리면 돼요" % int(WAIT), Vector2(135, card.position.y + 42), 10, Color("6b4a2c"), true, 212)
	m._text("보상 · " + str(playing.note), Vector2(135, card.position.y + 60), 11, Color("08646b"), true, 212)
	var k := clampf(t / WAIT, 0.0, 1.0);claim_rect = Rect2(37, card.position.y + 72, 196, 34)
	if k < 1.0:
		var bar := Rect2(37, card.position.y + 78, 196, 12);m._ui_rect(bar, Color("3b2414"));m._ui_rect(bar.grow(-1), Color("7a5a3a"));m._ui_rect(Rect2(bar.position + Vector2(1, 1), Vector2(roundf(194.0 * k), 10)), Color("5fae54"));m._ui_rect(Rect2(bar.position + Vector2(1, 1), Vector2(roundf(194.0 * k), 2)), Color("b8f0a0"))
		m._text("%d초" % ceili(WAIT - t), Vector2(135, bar.end.y + 14), 10, Color("6b4a2c"), true, 90)
		stop_rect = Rect2(200, card.end.y + 8, 50, 22);m._text("그만 보기", stop_rect.get_center() + Vector2(0, 4), 10, Color("9fb2c8"), true, 60)
	else: Art.button(m, claim_rect, "", true);m._text("보상 받기", claim_rect.get_center() + Vector2(0, 5), 14, INK, true, 180)
func _show(m, r: Rect2, t: float) -> void:
	var a: Array = m.ui_commands;var b: Array = m.text_items;m.ui_commands = [];m.text_items = []
	m._ui_rect(r, Color("1f6f9c"))
	for i in 6: m._ui_rect(Rect2(r.position + Vector2(0, i * 11), Vector2(r.size.x, 11)), Color("3fa0c4").lerp(Color("123c66"), i / 5.0))
	for i in 9: var x := fposmod(i * 37.0 + sin(t + i) * 3.0, r.size.x);m._ui_rect(Rect2((r.position + Vector2(x, r.size.y - fposmod(t * (9.0 + i % 4 * 4.0) + i * 23.0, r.size.y + 6.0))).round(), Vector2.ONE * (2 if i % 3 == 0 else 1)), Color(0.85, 1, 1, 0.6))
	for i in 3:
		var sp: int = [3, 8, 16][i];var tex: Texture2D = m.fish_tex[sp];var src := Rect2(m.fish_used[sp]);var z: float = [34.0, 44.0, 58.0][i] / src.size.x
		var way := r.size.x + 90.0;var x := fposmod(t * [21.0, 15.0, 11.0][i] + i * 60.0, way) - 70.0;var y: float = [14.0, 34.0, 45.0][i] + sin(t * 2.0 + i * 2.0) * 2.0
		m._ui_texture_rect_region(tex, Rect2((r.position + Vector2(x, y - src.size.y * z * 0.5)).round(), Vector2(src.size.x * z, src.size.y * z)), src)
	var cut: Array = m.ui_commands;m.ui_commands = a;m.text_items = b;m.ui_commands.append(["clip_group", r, cut, []])
