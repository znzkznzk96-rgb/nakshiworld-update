extends RefCounted
# 광고 보상 자리(2.45). 눌러야만 나오고, 자리마다 하루 횟수가 있으며 모두 합쳐 하루 20번까지다.
# 지금 앱에는 광고가 붙지 않아 영상 대신 5초 카드를 보여 준다. 스토어판에서는 playing이 켜져 있는 동안(update·draw)만 진짜 광고로 바꾸면 된다.
const DAILY := 20
const WAIT := 5.0
const GUARD := 600        # 단추가 뜨고 나서 눌리기까지(밀리초). 화면을 두드리던 손가락이 잘못 누르지 않게
const FERRY := 600.0      # 단체 손님 배가 머무는 시간(초)
const LIMIT := {"pond": 2, "retry": 3, "sell": 3, "idle": 1, "forge": 2, "pull": 1, "box": 1, "pass": 2, "chest": 2, "bait": 2, "event": 2, "mine": 1, "ferry": 2, "exwin": 2, "exlose": 2, "rest": 3, "swap": 1, "lamp": 1}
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
func can(m, spot: String) -> bool: return playing.is_empty() and left(spot) > 0 and m.TUT.get("done", false) and not m.tour.active(m) and not m.lab.active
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
	if e.pressed:
		if ghost: return armed != ""
		for spot in offers:
			if not offers[spot].rect.grow(3).has_point(at): continue
			if Time.get_ticks_msec() - int(seen[spot][0]) >= GUARD: armed = spot
			else: armed = "-"      # 막 뜬 단추는 눌러도 반응하지 않지만, 뒤 화면으로도 넘기지 않는다
			return true
		return false
	if armed == "": return false
	if ghost: return true
	var spot := armed;armed = "";quiet = Time.get_ticks_msec() + 120
	if offers.has(spot) and offers[spot].rect.grow(8).has_point(at): start(m, spot)
	return true

# ── 보기
func start(m, spot: String) -> void:
	if not can(m, spot) or not offers.has(spot): return
	playing = {"spot": spot, "note": offers[spot].note, "run": offers[spot].run, "t": 0.0};m.holding = false;m.menu_open = false;armed = ""
	m.audio_feedback.sound(m, "shop_open", -9.0, 1.1)
func update(m, dt: float) -> void:
	var was: float = playing.t;playing.t += dt
	if was < WAIT and playing.t >= WAIT: m.audio_feedback.sound(m, "ui_pin", -6.0, 1.2);m.buzz(30)
func _close(m) -> void: playing = {};armed = "";quiet = Time.get_ticks_msec() + 350;m.holding = false
func cancel(m) -> void: _close(m);m.audio_feedback.sound(m, "shop_close", -12.0)
func finish(m) -> void:
	var p := playing;_close(m);_roll();used[p.spot] = int(used.get(p.spot, 0)) + 1
	var done = p.run.call();var ok: bool = done if done is bool else m._save_game()
	if ok: m.audio_feedback.sound(m, "record", -7.0, 1.1);m.buzz([40, 30, 60]);return
	used[p.spot] -= 1
	if done is Callable and done.is_valid(): done.call()
	m.show_toast("저장하지 못했어요. 다시 눌러 주세요", Color("ffdc96"))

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
