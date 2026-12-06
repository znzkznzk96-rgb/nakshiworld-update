extends RefCounted
# 퀘스트 창: 일일(날마다 3개)과 메인(낚시터·탐험 단계가 열릴수록 늘어나는 과제). 가이드 버튼 옆에서 연다.
var quests = preload("res://addons/reservoir/quests.gd").new()
var opened := false
var tab := 0   # 0 일일 · 1 메인
var page := 0
var button := Rect2()
var rects := {}

func draw_button(m) -> void:
	button = Rect2(141, m.get_viewport_rect().size.y - m.bot_pad - 100, 34, 32)
	m._ui_texture_rect(preload("res://art/guide64/box.png"), button)
	m._ui_texture_rect(preload("res://art/guide64/quest.png"), Rect2(button.position + Vector2(5, 4), Vector2(24, 24)))
	m._text("퀘스트", button.position + Vector2(17, 41), 8, Color("fff0d1"), true, 42, true)
	if quests.claimable(m) > 0:
		m._ui_rect(Rect2(button.position + Vector2(27, 1), Vector2(6, 6)), Color("a43b30"))
		m._ui_rect(Rect2(button.position + Vector2(28, 2), Vector2(2, 2)), Color("ffb999"))

func _ellipsis(m, value: String, size: int, width: float) -> String:
	if m._text_w(value, size) <= width: return value
	while not value.is_empty() and m._text_w(value + "...", size) > width: value = value.left(-1)
	return value.rstrip(" ") + "..."

func rows(m) -> Array:
	return quests.daily_rows(m) if tab == 0 else quests.main_ordered(m)

func draw(m, h: float) -> void:
	var r := Rect2(13, maxf(8, (h - 364.0) / 2), 244, minf(364.0, h - 88))
	m.text_items = m.text_items.filter(func(it): return it[1].y < m.top_y + 35)
	m._ui_rect(Rect2(-m.ox, 0, m.VW + 2 * m.ox, h), Color(0.015, 0.025, 0.04, 0.86))
	m.expedition.panel(m, r)
	preload("res://addons/reservoir/ui_theme.gd").title(m, r, "퀘스트")
	var close := Rect2(r.end.x - 36, r.position.y + 11, 22, 23)
	m._ui_texture(m.icons.close, close.position)
	rects = {"close": close.grow(3), "tabs": [], "claims": []}
	var counts := [quests.claimable_daily(m), quests.claimable_main(m)]
	for t in 2:
		var tb := Rect2(r.position.x + 10 + t * 114, r.position.y + 47, 110, 22)
		preload("res://addons/reservoir/shop_restyle.gd").button(m, tb, ["일일", "메인"][t] + (" (%d)" % counts[t] if counts[t] > 0 else ""), t == tab)
		rects.tabs.append(tb)
	var list: Array = rows(m)
	var pages := maxi(1, ceili(list.size() / 4.0));page = clampi(page, 0, pages - 1)
	for i in 4:
		var index := page * 4 + i
		if index >= list.size(): break
		var q: Dictionary = list[index]
		var row := Rect2(r.position.x + 10, r.position.y + 73 + i * 52, 224, 48)
		m._ui_style_box(m.sb_chip, row)
		var got: bool = quests.is_claimed(q.id)
		var ready: bool = not got and quests.done(m, q)
		var ink := Color("8a7d68") if got else Color("513b29")
		m._text(_ellipsis(m, str(q.title), 10, 128), Vector2(row.position.x + 8, row.position.y + 15), 10, ink, false, 132)
		m._text(_ellipsis(m, quests.reward_text(q), 9, 128), Vector2(row.position.x + 8, row.position.y + 35), 9, ink, false, 132)
		var box := Rect2(row.end.x - 76, row.position.y + 8, 68, 32)
		if ready:
			m._ui_style_box(m.sb_btn, box);m._text("받기", box.get_center() + Vector2(0, 4), 10, Color("513b29"), true, 62)
			rects.claims.append([box, q.id])
		elif got: m._text("완료", box.get_center() + Vector2(0, 4), 10, Color("3c654a"), true, 62)
		else: m._text("%d/%d" % [mini(quests.value(m, q), int(q.goal)), int(q.goal)], box.get_center() + Vector2(0, 4), 10, Color("796b58"), true, 62)
	if list.is_empty(): m._text("지금 할 수 있는 퀘스트가 없어요", Vector2(135, r.position.y + 150), 12, Color("796b58"), true, 220)
	if tab == 0:
		var bonus_text := "3개 모두 받으면 진주 +%d" % quests.DAILY_BONUS
		if quests.daily_bonus_ready(): bonus_text = "오늘 보너스 진주 +%d 받음" % quests.DAILY_BONUS
		m._text(bonus_text, Vector2(135, r.end.y - 62), 10, Color("513b29"), true, 220)
	else:
		m._text("%d / %d" % [page + 1, pages], Vector2(135, r.end.y - 64), 9, Color("513b29"), true, 80)
		rects.prev = Rect2(35, r.end.y - 80, 28, 25);rects.next = Rect2(207, r.end.y - 80, 28, 25)
		for key in ["prev", "next"]:
			m._ui_style_box(m.sb_chip, rects[key]);m._text("<" if key == "prev" else ">", rects[key].get_center() + Vector2(0, 4), 10, Color("513b29"), true, 24)
	rects.all = Rect2(25, r.end.y - 42, 220, 28)
	m._ui_style_box(m.sb_btn, rects.all)
	var n: int = counts[tab]
	m._text("모두 받기 (%d)" % n if n > 0 else "받을 보상이 없어요", rects.all.get_center() + Vector2(0, 4), 10, Color("513b29") if n > 0 else Color("8a7d68"), true, 210)

func press(m, p: Vector2) -> void:
	if rects.get("close", Rect2()).has_point(p): opened = false;return
	for t in rects.get("tabs", []).size():
		if rects.tabs[t].has_point(p): tab = t;page = 0;return
	if rects.get("prev", Rect2()).has_point(p): page = maxi(0, page - 1);return
	if rects.get("next", Rect2()).has_point(p): page += 1;return
	for c in rects.get("claims", []):
		if c[0].has_point(p):
			var q: Dictionary = quests.quest(c[1])
			var bonus: bool = q.get("daily", false) and quests.daily_bonus_ready()
			if quests.claim(m, c[1]):
				var extra: String = " + 보너스 진주 %d" % quests.DAILY_BONUS if q.get("daily", false) and quests.daily_bonus_ready() and not bonus else ""
				m.show_toast("%s · %s%s" % [q.title, quests.reward_text(q), extra], Color("91e8dc"))
			else: m.show_toast("저장하지 못했어요. 다시 눌러 주세요")
			return
	if rects.get("all", Rect2()).has_point(p):
		var n := 0
		for q in rows(m):
			if quests.can_claim(m, q) and quests.claim(m, q.id): n += 1
		if n > 0: m.show_toast("퀘스트 보상 %d개를 받았어요" % n, Color("91e8dc"))
