extends RefCounted
# 백룸 화면: 위쪽 층 표시, 아래 능력치 칸, 결과 카드의 게이지, 준비 창
const ART = preload("res://addons/reservoir/shop_restyle.gd")
const CLOSE = preload("res://addons/reservoir/close_control.gd")
const CREAM := Color("fff0d1")
const INK := Color("382619")
const GOLD := Color("ffd24d")
const NAMES := {"pull": "힘", "line": "줄", "hook": "챔질", "luck": "행운"}
const ICONS := {"pull": "reel", "line": "line", "hook": "hook", "luck": "float"}
const WHAT := {"pull": "감는 힘", "line": "버티는 힘", "hook": "챔질 칸 넓이", "luck": "등급이 오를 확률"}
var rects := {}

func effect(rooms, k: String, lv: int) -> String:
	match k:
		"hook": return "+%d%%" % (3 * lv)
		"luck": return "%d%%" % lv
	return "+%d%%" % roundi(100.0 * (pow(rooms.STEP, lv) - 1.0))
func lamps(m, at: Vector2, count: int, total: int, step: float, scale: float) -> void:
	for i in total: m._ui_texture_rect(preload("res://art/bg/rooms_lamp_on.png") if i < count else preload("res://art/bg/rooms_lamp_off.png"), Rect2(at + Vector2(i * step, 0), Vector2(9, 11) * scale))
func bar(m, r: Rect2, gauge: float) -> void:
	m._ui_rect(r, Color("1b1712"))
	var inner := r.grow(-1);var w := floorf(inner.size.x * clampf(gauge, 0, 100) / 100.0)
	if w > 0:
		m._ui_rect(Rect2(inner.position, Vector2(w, inner.size.y)), Color("f0a92e"));m._ui_rect(Rect2(inner.position, Vector2(w, 1)), Color("fff2ae"))

# 보관통·어장 칸 자리에 층 정보를 놓는다
func draw_hud(m, rooms, y: float) -> void:
	var v: Dictionary = rooms.shown()
	var r := Rect2(8, y, 254, 36)
	m._ui_style_box(m.hud_reference_style, r)
	m._text("백룸 %d층" % int(v.floor), Vector2(18, y + 23), 14, CREAM, false, 78)
	var boss: bool = int(v.floor) % 5 == 0 and float(v.gauge) >= 100.0
	m._text("층 주인을 잡아요" if boss else "문 %d%%" % int(v.gauge), Vector2(98, y + 15), 9, Color("ffb175") if boss else CREAM, false, 104)
	bar(m, Rect2(98, y + 20, 104, 7), v.gauge)
	lamps(m, Vector2(209, y + 9), int(v.lights), rooms.LIGHTS, 16.0, 1.5)
	if m.S.phase == "pre" and m.S.get("owner", false): m.encounter.draw_owner(m, m.FISH_NAME[int(m.S.sp)])
# 낚싯대·파츠 칸 자리에 능력치를 놓는다. 누르면 준비 창이 열린다
func draw_chips(m, rooms, y: float) -> void:
	rects.chips = Rect2(16, y, 238, 36)
	for i in 4:
		var k: String = rooms.STATS[i];var c := Rect2(16 + i * 60, y, 58, 36)
		m._ui_style_box(m.hud_reference_style, c)
		m._ui_texture_rect(m.icons[ICONS[k]], Rect2(c.position + Vector2(4, 7), Vector2(22, 22)))
		m._text(NAMES[k], c.position + Vector2(41, 15), 9, CREAM, true, 28)
		m._text(str(rooms.stats[k]), c.position + Vector2(41, 29), 11, GOLD, true, 28)
func draw_result(m, rooms, r: Rect2) -> void:
	var v: Dictionary = rooms.shown()
	var box := Rect2(r.position.x, r.end.y + 4, r.size.x, 34)
	m._ui_style_box(m.hud_reference_style, box)
	var line: String = "안전지대 확보 · 불 3개가 다시 켜졌어요" if m.S.get("owner", false) else "문이 열렸어요!" if rooms.next == "down" else "문 게이지 +%d" % rooms.last_gain
	m._text(line, Vector2(135, box.position.y + 14), 10, GOLD if rooms.next == "down" else CREAM, true, 220)
	bar(m, Rect2(box.position.x + 14, box.position.y + 20, box.size.x - 28, 7), v.gauge)
	var b := Rect2(60, box.end.y + 5, 150, 32)
	ART.draw_art(m, "button", b);m._text("아래층으로" if rooms.next == "down" else "계속 낚시하기", b.get_center() + Vector2(0, 4), 12, CREAM, true, 138)

func panel_rect(m) -> Rect2:
	var h: float = m.get_viewport_rect().size.y
	return Rect2(8, clampf(h * 0.47 - 205, m.top_y + 36, h - 420), 254, 410)
func draw_panel(m, rooms) -> void:
	if not rooms.opened: return
	var h: float = m.get_viewport_rect().size.y
	m._ui_rect(Rect2(-m.ox, 0, m.VW + 2 * m.ox, h), Color(0.03, 0.05, 0.08, 0.62))
	var r := panel_rect(m);var x := r.position.x;var y := r.position.y
	m.text_items = m.text_items.filter(func(it): return not r.grow(4).has_point(it[1]))   # 뒤 글씨가 창 위로 비치지 않게
	ART.panel(m, r)
	ART.header(m, Rect2(x + 10, y + 9, 208, 28));m._text("노란 문 체험" if rooms.trial else "노란 문", Vector2(x + 114, y + 28), 14, CREAM, true, 180)
	rects.close = Rect2(r.end.x - 32, y + 11, 22, 23);CLOSE.draw(m, rects.close)
	var card := Rect2(x + 12, y + 45, 230, 74);ART.draw_art(m, "teal", card)
	m._text("백룸", card.position + Vector2(14, 20), 10, Color("a8e3dc"))
	m._text("%d층" % rooms.floor_now, card.position + Vector2(14, 41), 20, CREAM, false, 84)
	lamps(m, card.position + Vector2(92, 9), rooms.lights, rooms.LIGHTS, 18.0, 1.7)
	m._text("안전지대 %s" % ("%d층" % rooms.safe if rooms.safe > 0 else "없음"), card.position + Vector2(151, 18), 9, CREAM, false, 70)
	m._text("최고 %s" % ("%d층" % rooms.best if rooms.best > 0 else "-"), card.position + Vector2(151, 33), 9, CREAM, false, 70)
	m._text("문 %d%%" % int(rooms.gauge), card.position + Vector2(14, 61), 9, GOLD);bar(m, Rect2(card.position + Vector2(58, 53), Vector2(160, 8)), rooms.gauge)
	var said: String = rooms.notice
	if said == "": said = "무전 · 조사관님, 살아 계셨군요. 그 아래로 몇 층이 더 있는지 아무도 몰라요" if rooms.best == 0 else "싸우다 놓치면 불이 하나 꺼져요. 5층마다 주인을 잡으면 안전지대가 생겨요"
	m._text(m._ui_wrap(said, 9, 222, 2), Vector2(135, y + 133), 9, Color("a23b2c") if rooms.notice != "" else Color("6a4a2a"), true, 226)
	for i in 4:
		var k: String = rooms.STATS[i];var row := Rect2(x + 12, y + 156 + i * 49, 230, 45);var lv: int = rooms.stats[k]
		ART.draw_art(m, "card", row)
		m._ui_texture_rect(m.icons[ICONS[k]], Rect2(row.position + Vector2(8, 8), Vector2(28, 28)))
		m._text("%s %d단계" % [NAMES[k], lv], row.position + Vector2(43, 18), 11, INK, false, 108)
		var now := effect(rooms, k, lv)
		m._text("%s %s" % [WHAT[k], now if rooms.maxed(k) else "%s→%s" % [now, effect(rooms, k, lv + 1)]], row.position + Vector2(43, 34), 8, Color("08646b"), false, 114)
		var b := Rect2(row.end.x - 70, row.position.y + 6, 64, 33);rects[k] = b
		var can: bool = not rooms.trial and not rooms.maxed(k) and m.gold >= rooms.price(k)
		ART.button(m, b, "", can)
		m._text("완료" if rooms.maxed(k) else m.spots.price_text(rooms.price(k)), b.get_center() + Vector2(0, 4), 11, CREAM if can else Color("8a7b67"), true, 58)
	var go := Rect2(x + 37, r.end.y - 46, 180, 34);rects.go = go
	ART.button(m, go, "", true);m._text("낚시하러 가기" if m.scene == "fish" else "%d층으로 내려가기" % rooms.floor_now, go.get_center() + Vector2(0, 5), 13, CREAM, true, 168)
func press_panel(m, rooms, p: Vector2) -> void:
	if rects.close.grow(6).has_point(p): rooms.close();m.play("ui", -5.0);return
	if rects.go.has_point(p):
		if m.scene == "fish": rooms.close();m.play("ui", -5.0)
		else: rooms.enter(m)
		return
	for k in rooms.STATS:
		if not rects[k].has_point(p): continue
		if rooms.trial: rooms.notice = "체험에서는 능력치를 올릴 수 없어요"
		elif rooms.buy(m, k): rooms.notice = "";m.play("catch", -6.0);m.buzz(30)
		elif not rooms.maxed(k) and m.gold < rooms.price(k): rooms.notice = "비늘이 %s 모자라요" % m.spots.price_text(ceili((rooms.price(k) - m.gold) / 1000000.0) * 1000000)
		return
