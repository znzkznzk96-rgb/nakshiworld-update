extends RefCounted
# 날씨와 이벤트를 알려 주는 것들(v2.36): 상단 아래의 작은 표, 바뀔 때 지나가는 띠, 눌러 보는 설명 카드, 낚시터 고르는 카드의 한 줄.
const W = preload("res://addons/reservoir/weather.gd")
const ICONS := preload("res://art/ui/weather_icons.png")
const CREAM := Color("fff0d1")
const EVENT_ICON := 3
const SUN := 9      # 뒤로 달, 별, 머그잔
var chip := Rect2()
var open_t := -1.0       # 설명 카드를 연 뒤 지난 시간. 닫혀 있으면 음수
static func clock_text(seconds: float) -> String: return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]
static func sky_icon(m, sky: int, region: int) -> int:
	if sky != W.CLEAR: return sky - 1
	return SUN + 3 if region == 4 else SUN + 2 if region == 5 else SUN + (1 if preload("res://addons/reservoir/environment.gd")._night(m.environment.hour()) > 0.5 else 0)
func icon(m, index: int, at: Vector2, k: float = 1.0, color := Color.WHITE) -> void:
	m._ui_texture_rect_region(ICONS, Rect2(at.round(), Vector2(15, 15) * k), Rect2(index * 15, 0, 15, 15), color)
func calm(m) -> bool: return str(m.S.get("phase", "")) in ["idle", "cast", "wait"] and not m.menu_open and not m.settings_open and not m.lesson_open
func top(m) -> float: return m.top_y + 70.0 + (53.0 if m.owner_ui.visible(m) else 0.0) + (27.0 if m.expedition.fishing_strip_visible(m) else 0.0)
## 찌가 잠겼는지. 이때 누른 것은 언제나 챔질이다
func biting(m) -> bool: return str(m.S.get("phase", "")) == "wait" and m.clock >= float(m.S.get("biteAt", INF))
func press(m, p: Vector2) -> bool:
	var free: bool = str(m.S.get("phase", "")) in ["idle", "wait"] and not biting(m)
	if open_t >= 0.0: open_t = -1.0;return free
	if not free: return false
	if chip.has_area() and chip.grow(5).has_point(p):
		open_t = 0.0;m.play("ui")
		if not m.TUT.get("sky_seen", false): m.TUT.sky_seen = true;m._save_tut()
		return true
	return false
func draw(m, dt: float) -> void:
	chip = Rect2()
	var w = m.weather
	if not w.active(m): open_t = -1.0;return
	if calm(m) and m.tip_t <= 0.0 and m.ads.earned <= 0: _chip(m, w)      # 안내 상자와 자리가 겹친다
	if open_t >= 0.0:
		open_t += dt
		if open_t > 9.0 or not calm(m) or biting(m): open_t = -1.0
		else: _card(m, w)
	elif not w.banner.is_empty() and str(m.S.get("phase", "")) not in ["hook", "pre", "fight", "catch"]: _banner(m, w)
func _chip(m, w) -> void:
	var next: float = W.event_in(w.spot, W.now());var going: bool = w.event;var tail := "지금!" if going else clock_text(next);var wide: float = 43.0 + m._text_w(tail, 9);var y := top(m)
	chip = Rect2(262.0 - wide, y, wide, 21.0);m._ui_style_box(m.hud_reference_style, chip)
	icon(m, sky_icon(m, w.sky, w.spot), chip.position + Vector2(3, 3))
	var beat := 0.5 + 0.5 * sin(m.ui_clock * 6.0)
	if going: m._ui_rect(Rect2(chip.position + Vector2(18, 2), Vector2(17, 17)), Color(W.EVENT_INK[w.spot], 0.25 + 0.35 * beat))
	icon(m, EVENT_ICON + w.spot, chip.position + Vector2(19, 3), 1.0, Color.WHITE if going else Color(1, 1, 1, 0.55))
	m._text(tail, chip.position + Vector2(37, 14), 9, W.EVENT_INK[w.spot].lerp(Color.WHITE, 0.4 * beat) if going else Color("d8c8a4"), false, 40)
	if not m.TUT.get("sky_seen", false) and w.banner.is_empty() and open_t < 0.0:      # 처음 한 번만 눌러 보라고 알려 준다
		var hop := roundf(absf(sin(m.ui_clock * 3.2)) * 3.0);var r := Rect2(chip.end.x - 84.0, chip.end.y + 6.0 + hop, 84.0, 20.0);m._ui_polygon(PackedVector2Array([Vector2(chip.get_center().x - 4.0, r.position.y), Vector2(chip.get_center().x + 4.0, r.position.y), Vector2(chip.get_center().x, r.position.y - 5.0)]), PackedColorArray([CREAM, CREAM, CREAM]))
		m._ui_style_box(m.sb_chip, r);m._text("눌러 보세요!", r.get_center() + Vector2(0, 4), 9, Color("513b29"), true, 80)
func _card(m, w) -> void:
	var k := 1.0 - pow(1.0 - minf(1.0, open_t / 0.22), 3.0);var at := W.now();var y := top(m) + 24.0;var r := Rect2(14.0, y - 6.0 * (1.0 - k), 242.0, 112.0)
	m._ui_rect(Rect2(-m.ox, 0, m.VW + 2 * m.ox, m.get_viewport_rect().size.y), Color(0.02, 0.03, 0.07, 0.42 * k));m._ui_style_box(m.sb_panel, r)
	var going: bool = w.event;var next: float = W.event_in(w.spot, at)
	var rows := [[sky_icon(m, w.sky, w.spot), W.SKY[w.spot][w.sky], W.HINT[w.sky], "%s 뒤 바뀜" % clock_text(W.sky_left(at)), Color("2f6d8a")], [EVENT_ICON + w.spot, W.EVENT[w.spot][0], W.EVENT[w.spot][2], "%s 남음" % clock_text(w.left(w.spot, at)) if going else "%s 뒤" % clock_text(next), Color("a8501f") if going else Color("7a6248")]]
	for i in 2:
		var row: Array = rows[i];var p := r.position + Vector2(12, 14 + i * 47)
		if i == 1: m._ui_rect(Rect2(p + Vector2(0, -6), Vector2(218, 1)), Color(0.45, 0.33, 0.20, 0.35))
		m._ui_rect(Rect2(p, Vector2(32, 32)), Color("2b3e55"));icon(m, row[0], p + Vector2(1, 1), 2.0)
		m._text(row[1], p + Vector2(40, 12), 12, Color("4a3222"), false, 110);m._text(row[3], p + Vector2(218 - m._text_w(row[3], 9), 11), 9, row[4])
		m._text(m._ui_wrap(row[2], 9, 176, 2), p + Vector2(40, 26), 9, Color("6d563f"), false, 178)
func _banner(m, w) -> void:
	var t: float = w.banner.t;var big: bool = w.banner.kind == "event";var ink: Color = W.EVENT_INK[w.spot] if big else W.INK[w.sky];var y := top(m) + 28.0
	var name: String = W.EVENT[w.spot][0] if big else W.SKY[w.spot][w.sky];var hint: String = W.EVENT[w.spot][2] if big else W.HINT[w.sky]
	if name == "": return
	var into := 1.0 - pow(1.0 - clampf(t / 0.38, 0.0, 1.0), 3.0);var away := pow(clampf((t - 3.2) / 0.4, 0.0, 1.0), 2.0);var show := into * (1.0 - away);var tall := (52.0 if big else 42.0) * show;var mid := y + (26.0 if big else 21.0)
	var left: float = -m.ox;var wide: float = m.VW + 2.0 * m.ox
	m._ui_rect(Rect2(left, mid - tall * 0.5, wide, tall), Color(0.03, 0.05, 0.12, 0.80))
	for side in [-1.0, 1.0]: m._ui_rect(Rect2(left, mid + side * tall * 0.5 - 0.5, wide, 1.0), ink);m._ui_rect(Rect2(left, mid + side * (tall * 0.5 - 2.5) - 0.5, wide, 1.0), Color(ink, 0.30))
	for i in 16:      # 띠 위를 스치는 빛 줄기
		var u := fposmod(i * 0.377 + t * (0.7 + 0.05 * i), 1.0);m._ui_rect(Rect2(left + wide * u, mid + (fposmod(i * 0.619, 1.0) - 0.5) * tall * 0.86, 10.0 + 14.0 * fposmod(i * 0.23, 1.0), 0.5), Color(ink, 0.35 * show))
	if show < 0.55: return
	var slide := (1.0 - into) * 40.0 - away * 60.0;var k := 2.0;var size := 18 if big else 15;var span: float = 15.0 * k + 8.0 + maxf(m._text_w(name, size), m._text_w(hint, 9));var x: float = m.VW * 0.5 - span * 0.5 + slide;var bump := maxf(0.0, 1.0 - t / 0.5) * 4.0
	icon(m, (EVENT_ICON + w.spot) if big else sky_icon(m, w.sky, w.spot), Vector2(x, mid - 15.0 - bump), k, Color(1, 1, 1, show))
	if big and t < 0.55: m._ui_rect(Rect2(left, mid - tall * 0.5, wide, tall), Color(ink, 0.55 * (1.0 - t / 0.55)))
	m._text(name, Vector2(x + 38.0, mid - 1.0 + (1.0 if big else 0.0)), size, ink.lerp(Color.WHITE, 0.25));m._text(hint, Vector2(x + 38.0, mid + (16.0 if big else 14.0)), 9, CREAM)
## 낚시터 고르는 화면: 그림 아래쪽에 지금 하늘과 다음 이벤트
func card_strip(m, region: int, box: Rect2) -> void:
	var at := W.now();var sky := W.sky_at(region, at);var next := W.event_in(region, at);var going := next <= 0.0;var beat := 0.5 + 0.5 * sin(m.ui_clock * 6.0);var r := Rect2(box.position.x, box.end.y - 22.0, box.size.x, 22.0)
	m._ui_rect(r, Color(0.03, 0.05, 0.12, 0.72))
	if going: m._ui_rect(Rect2(r.position + Vector2(r.size.x * 0.44, 0), Vector2(r.size.x * 0.56, r.size.y)), Color(W.EVENT_INK[region], 0.18 + 0.20 * beat))
	icon(m, sky_icon(m, sky, region), r.position + Vector2(5, 4));m._text(W.SKY[region][sky], r.position + Vector2(24, 15), 9, CREAM, false, 70)
	var tail: String = W.EVENT[region][0] + (" 중!" if going else " %s 뒤" % clock_text(next));var x: float = r.end.x - m._text_w(tail, 9) - 6.0
	icon(m, EVENT_ICON + region, Vector2(x - 18.0, r.position.y + 4.0), 1.0, Color.WHITE if going else Color(1, 1, 1, 0.7));m._text(tail, Vector2(x, r.position.y + 15.0), 9, W.EVENT_INK[region] if going else Color("d8c8a4"))
