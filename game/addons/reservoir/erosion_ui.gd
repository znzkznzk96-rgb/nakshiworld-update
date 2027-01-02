extends RefCounted
# 침식 구역의 이름표(낚시 화면 왼쪽 위)와 구역을 고르는 창, 오류 구역에서 화면이 깨지는 연출.
const ART := preload("res://addons/reservoir/shop_restyle.gd")
const CLOSE := preload("res://addons/reservoir/close_control.gd")
const CREAM := Color("fff0d1")
const INK := Color("382619")
var opened := false
var opened_at := -99.0      # 새 구역이 열린 때
var torn := -99.0           # 화면이 깨지기 시작한 때
var cry := ""
var chip := Rect2()
var rects := {}
func shut() -> void: opened = false
func calm(m) -> bool: return m.weather_ui.calm(m) and m.TUT.get("done", false) and not m.lab.active and not m.tour.active(m)
func bar(m, r: Rect2, e, z: int) -> void:
	m._ui_rect(r, Color("1c130c"));var w := roundf((r.size.x - 2) * e.part(z));m._ui_rect(Rect2(r.position + Vector2.ONE, Vector2(w, r.size.y - 2)), e.WORDS.tint[mini(2, z + 1)])
	if z > 0: for i in 3: m._ui_rect(Rect2(r.position.x + roundf(r.size.x * (i + 1) / 4.0), r.position.y, 1, r.size.y), Color("1c130c"))
func draw(m, e) -> void:
	chip = Rect2();_tear(m, e)
	if not e.at(m) or not calm(m) or m.tip_t > 0.0: return
	var z: int = e.zone;var ready: bool = e.gate_ready(m);chip = Rect2(8, m.weather_ui.top(m), 118 if z < 2 else 88, 23);m._ui_style_box(m.hud_reference_style, chip)
	var beat := 0.5 + 0.5 * sin(m.ui_clock * 6.0)
	m._text("문지기가 나타났어요!" if ready else e.NAMES[z], chip.position + Vector2(7, 12), 9, e.WORDS.tint[z].lerp(Color.WHITE, 0.6 * beat) if ready else e.WORDS.tint[z], false, chip.size.x - 26)
	bar(m, Rect2(chip.position + Vector2(7, 15), Vector2(chip.size.x - 28, 4)), e, z)
	for i in 3: m._ui_rect(Rect2(chip.end.x - 13 + i, chip.position.y + 9 + i, 7 - i * 2, 1), CREAM)
	if e.opened > e.visited:      # 새로 열린 구역을 아직 가 보지 않았다
		var hop := roundf(absf(sin(m.ui_clock * 3.2)) * 3.0);var r := Rect2(chip.position.x, chip.end.y + 24.0 + hop, 118, 20)
		m._ui_polygon(PackedVector2Array([Vector2(r.position.x + 20, r.position.y + 2), Vector2(r.position.x + 25, r.position.y - 5), Vector2(r.position.x + 30, r.position.y + 2)]), PackedColorArray([Color("f3dfb3"), Color("f3dfb3"), Color("f3dfb3")]))
		m._ui_style_box(m.sb_chip, r);m._text("%s 열렸어요!" % e.WORDS.gate[e.opened - 1], r.get_center() + Vector2(0, 4), 9, Color("513b29"), true, 114)
## 화면이 가로로 찢어지며 청록·자홍 줄이 지나간다
func tear(m, words: String) -> void: cry = words;torn = m.ui_clock;m.shake_t = maxf(m.shake_t, 0.25);m.buzz([20, 20, 20, 20, 160]);m.audio_feedback.sound(m, "thunder", -16.0, 1.7 if m.tiles.at(m) else 0.8)
func _tear(m, e) -> void:
	var t: float = m.ui_clock - torn;if t < 0.0 or t > 0.9 or not e.at(m): return
	if e.HOME == 4:      # 사무실: 비상등이 켜지듯 글자만 묵직하게 뜬다
		var pop := 1.0 - clampf(t / 0.12, 0.0, 1.0);m._text(cry, Vector2(150, m.WATER + m.oy - 26 - 10.0 * pop), 22, Color(e.WORDS.ink, 1.0 - smoothstep(0.65, 0.9, t)), true, 200, true);return
	var h: float = m.get_viewport_rect().size.y;var beat := int(t * 24.0);var fade := 1.0 - t / 0.9
	for i in 14:
		var n := absf(sin(beat * 12.9898 + i * 78.233) * 43758.5453);n -= floorf(n);var k := absf(sin(beat * 39.3 + i * 11.7));var c: Color = [Color("28f0ff"), Color("ff4096"), Color("e6cc70"), Color("08161f")][i % 4]
		m._ui_rect(Rect2(roundf(-20.0 + k * 200.0), roundf(m.top_y + 70.0 + n * (h - 220.0)), roundf(40.0 + n * 190.0), 2.0 + 2.0 * float(i % 3)), Color(c, 0.75 * fade))
	if beat % 6 < 4: m._text(cry, Vector2(150 + (beat % 3 - 1) * 3, m.WATER + m.oy - 26), 22, Color("ffe08a"), true, 200, true)
func press(m, e, p: Vector2) -> bool:
	if opened: return _press_panel(m, e, p)
	if not chip.has_area() or not chip.grow(5).has_point(p) or m.weather_ui.biting(m) or str(m.S.get("phase", "")) not in ["idle", "wait"]: return false
	opened = true;m.holding = false;m.play("ui");return true
func _press_panel(m, e, p: Vector2) -> bool:
	if rects.get("close", Rect2()).grow(6).has_point(p): shut();m.play("ui", -5.0);return true
	for z in 3:
		if not rects.get("go%d" % z, Rect2()).has_point(p): continue
		m.play("ui");if z == e.zone: shut()
		else: m.S = {"phase": "idle"};e.go(m, z)
	return true
func draw_panel(m, e) -> void:
	if not opened: return
	rects = {};var h: float = m.get_viewport_rect().size.y;var r := Rect2(8, clampf(h * 0.47 - 187, m.top_y + 36, maxf(m.top_y + 36, h - 384)), 254, 374);var x := r.position.x
	var fade: Array = [];for item in m.text_items: if not r.grow(4).has_point(item[1]): fade.append(item)
	m.text_items = fade;m._ui_rect(Rect2(-m.ox, 0, m.VW + 2 * m.ox, h), Color(0.03, 0.05, 0.08, 0.62));ART.panel(m, r)
	ART.header(m, Rect2(x + 10, r.position.y + 9, 208, 28));m._text(e.WORDS.title, Vector2(x + 114, r.position.y + 28), 14, CREAM, true, 180)
	rects.close = Rect2(r.end.x - 32, r.position.y + 11, 22, 23);CLOSE.draw(m, rects.close)
	for z in 3:
		var row := Rect2(x + 12, r.position.y + 46 + z * 107, 230, 102);var open: bool = z <= e.opened;ART.draw_art(m, "card", row)
		var win := Rect2(row.position + Vector2(8, 8), Vector2(70, 86));m._ui_rect(win.grow(1), Color("3a2412"));_window(m, e, win, z, open)
		var tx := win.end.x + 8.0;m._text(e.NAMES[z] if open else "???", Vector2(tx, row.position.y + 21), 13, INK, false, 130)
		m._text(e.WORDS.what[z] if open else e.WORDS.lock[z], Vector2(tx, row.position.y + 36), 9, Color("7a5a3a"), false, 138)
		if open and e.WORDS.note[z] != "": m._text(e.WORDS.note[z], Vector2(tx, row.position.y + 49), 8 if z == 2 else 9, Color("a23b2c") if z == 2 else Color("08646b"), false, 140)
		if open:
			var n: int = e.found(m, z);m._text("도감 %d / 20" % n, Vector2(tx, row.position.y + 62), 9, Color("a8641c") if n == 20 else Color("6e5c49"), false, 70)
			if z < 2 or e.part(z) < 1.0: bar(m, Rect2(tx + 66, row.position.y + 55, 68, 7), e, z)
		var b := Rect2(tx, row.position.y + 68, 134, 27);rects["go%d" % z] = b if open else Rect2()
		if open: ART.button(m, b, "", z != e.zone);m._text("지금 여기" if z == e.zone else "들어가기", b.get_center() + Vector2(0, 4), 11, CREAM if z != e.zone else Color("6e5c49"), true, 120)
		else: m._text("게이지를 채우면 나타나요", Vector2(tx, b.get_center().y + 3), 8, Color("8a7b67"), false, 140)
func _window(m, e, win: Rect2, z: int, open: bool) -> void:
	var dim := Color.WHITE if open else Color(0.25, 0.28, 0.34)
	if z < 2 or not open: var pic: Texture2D = m.spots.images[e.HOME];var s: Vector2 = pic.get_size();var w := minf(s.x, s.y * win.size.x / win.size.y);m._ui_texture_rect_region(pic, win, Rect2((s.x - w) * 0.5, (s.y - w * win.size.y / win.size.x) * 0.5, w, w * win.size.y / win.size.x), dim)
	if e.HOME == 4:
		if z > 0 and open: m._ui_texture_rect_region(e.pic(["", "dark", "trench"][z]), win, Rect2([0, 150, 206][z], [0, 250, 205][z], 200, 246))
		if not open: m._text("?", win.get_center() + Vector2(0, 9), 26, Color(1, 1, 1, 0.7), true)
		return
	if e.HOME == 3:
		if z > 0 and open: m._ui_texture_rect_region(e.pic(["", "past", "next"][z]), win, Rect2([0, 168, 196][z], [0, 218, 78][z], 160 if z == 1 else 164, 197 if z == 1 else 201))
		if not open: m._text("?", win.get_center() + Vector2(0, 9), 26, Color(1, 1, 1, 0.7), true)
		return
	var room: Texture2D = e.veil.texture
	if z == 2 and open: m._ui_texture_rect_region(room, win, Rect2(300, 560, 470, 577));return
	if z == 1 and open:
		for i in 7: for j in 9:
			var n := absf(sin(i * 12.9898 + j * 78.233) * 43758.5453);n -= floorf(n)
			if n < i / 7.0 * 0.95 - 0.08: m._ui_texture_rect_region(room, Rect2(win.position + Vector2(i * 10, j * 9.6).floor(), Vector2(10, 10)).intersection(win), Rect2(300 + i * 67, 560 + j * 64, 67, 64))
	if not open: m._text("?", win.get_center() + Vector2(0, 9), 26, Color(1, 1, 1, 0.7), true)
