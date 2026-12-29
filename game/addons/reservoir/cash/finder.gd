extends RefCounted
# 어군탐지기(다이아 장비, 2.47): 던지면 오른쪽 아래에서 올라와, 물려는 물고기의 ★ 수와 도감에 없는 물고기인지를 챌 때까지 보여 준다.
# 언제 무는지는 알려 주지 않는다. 주인이 올 차례면 별을 말하지 않는다(★1이라고 해 놓고 주인이 나오면 거짓말이 된다).
const SIZE := Vector2(66, 50)
const LCD := Rect2(7, 10, 52, 30)
const DARK := Color("23401f")
const DIM := Color("7fa648")
const PAPER := Color("a9d06a")
const STAR := ["...a...", "...a...", "aaaaaaa", ".aaaaa.", "..aaa..", ".aa.aa.", ".a...a."]
var up := 0.0
var _t := -10.0

func ready(m) -> bool: return m.dia.on("sonar") and not m.lab.active and m.TUT.get("done", false) and not m.tour.active(m)
static func big_one(m) -> bool: return m.rooms.boss_ready() if m.rooms.active else m.progression.owner_ready(m, m.active_region)
## 물고기를 알아보는 때: 기다림의 열에 넷쯤. 무는 때를 짐작하게 하지 않는다
func update(m) -> void:
	if m.S.get("phase", "") != "wait" or not ready(m): return
	if not m.S.has("sonarAt"): m.S.sonarAt = minf(m.clock + maxf(0.8, (float(m.S.biteAt) - m.clock) * 0.4), float(m.S.biteAt) - 0.15);return
	if m.clock >= float(m.S.sonarAt) and not m.S.has("sonarT"): m.S.sonarT = m.ui_clock;var rare: bool = fresh(m) or int(m.S.star) >= 3 or big_one(m);m.audio_feedback.sound(m, "dia_ping", -13.0 if rare else -19.0, 1.22 if rare else 1.0)
static func fresh(m) -> bool: return not m.DEX.has(m.fish_key(int(m.S.sp)))
func draw(m, y0: float) -> void:
	var dt := clampf(m.ui_clock - _t, 0.0, 0.05);_t = m.ui_clock;var show: bool = ready(m) and m.S.get("phase", "") in ["wait", "hook", "pre"];up = move_toward(up, 1.0 if show else 0.0, dt * 4.5);if up <= 0.0: return
	var k := 1.0 - pow(1.0 - up, 3.0);var p := Vector2(199, roundf(y0 - 15.0 + (1.0 - k) * 150.0));m._ui_texture_rect(m.desk.sheet("finder"), Rect2(p, SIZE));var r := Rect2(p + LCD.position, LCD.size);var t: float = m.ui_clock
	if fposmod(t, 1.0) < 0.12: m._ui_rect(Rect2(p + Vector2(55, 0), Vector2(3, 2)), Color("ff6a50"))
	if not m.S.has("sonarAt"): return
	for i in 4: m._ui_rect(Rect2(r.position.x, r.position.y + 6 + i * 7, r.size.x, 1), Color(DIM, 0.35))
	var age := t - float(m.S.get("sonarT", t + 1.0));var sweep := fposmod(t * 34.0, r.size.x)
	if age < 0.0:      # 아직 찾는 중: 훑는 줄과 흐린 점
		for i in 9: var x := sweep - i;if x >= 0.0: m._ui_rect(Rect2(r.position.x + floorf(x), r.position.y, 1, r.size.y), Color(DARK, 0.5 * (1.0 - i / 9.0)))
		for i in 3: var a := t * (0.9 + i * 0.3) + i * 2.1;m._ui_rect(Rect2((r.get_center() + Vector2(cos(a) * 17.0, 2.0 + sin(a * 1.4) * 7.0)).floor(), Vector2(3, 2)), Color(DARK, 0.35 + 0.25 * sin(t * 6.0 + i)))
		m._text("찾는 중", r.position + Vector2(3, 10), 8, DARK, false, 48)
		for i in 1 + int(t * 3.0) % 3: m._ui_rect(Rect2(r.position + Vector2(5 + i * 5, 14), Vector2(2, 2)), DARK)
		return
	if big_one(m):
		if fposmod(t, 0.7) < 0.48: m._text("???", r.get_center() + Vector2(0, 0), 16, DARK, true, 50)
		m._text("커다란 것", Vector2(r.get_center().x, r.end.y - 4), 8, DARK, true, 50);return
	var n := int(m.S.star) + 1;var x0 := roundf(r.get_center().x - (n * 9 - 2) * 0.5)
	for i in n:      # 별은 하나씩 켜진다
		if age < 0.09 * i: break
		for y in STAR.size(): for x in 7: if STAR[y][x] == "a": m._ui_rect(Rect2(x0 + i * 9 + x, r.position.y + 1 + y - (1 if age < 0.09 * i + 0.08 else 0), 1, 1), DARK)
	var pic: Texture2D = m.fish_tex[int(m.S.sp)];var w := 24.0 + 3.0 * n;var h := w * pic.get_height() / pic.get_width();if h > 11.0: w *= 11.0 / h;h = 11.0
	var enter := 1.0 - pow(1.0 - clampf(age / 0.35, 0.0, 1.0), 2.0);var c := r.position + Vector2(r.size.x * 0.5 + (1.0 - enter) * 20.0 + sin(t * 1.7) * 2.0, 14.5 + sin(t * 2.6) * 0.8);m._ui_texture_rect(pic, Rect2((c - Vector2(w, h) * 0.5).round(), Vector2(w, h)), false, Color(DARK.r * 0.9, DARK.g * 0.9, DARK.b * 0.9, enter))
	if fresh(m):
		var flash := fposmod(age, 0.8) < 0.5;var b := Rect2(r.position.x, r.end.y - 9, r.size.x, 9);if flash: m._ui_rect(b, DARK)
		m._text("새 물고기!", Vector2(b.get_center().x, b.end.y - 1.5), 8, PAPER if flash else DARK, true, 50)
	else: m._text(m.FISH_NAME[int(m.S.sp)], Vector2(r.get_center().x, r.end.y - 2.5), 8, DARK, true, 50)
