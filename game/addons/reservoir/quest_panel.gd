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

const TEAL := Color("1f9d94")
const TEAL_DARK := Color("08646b")
const INK := Color("513b29")
var _tex := {}

func tex(path: String) -> Texture2D:
	if not _tex.has(path): _tex[path] = load(path)
	return _tex[path]

## 가로로 이어 붙인 32px 그림에서 한 칸만 쓴다
func frame(path: String, n: int) -> Texture2D:
	var key := "%s#%d" % [path, n]
	if not _tex.has(key):
		var a := AtlasTexture.new()
		a.atlas = load(path);a.region = Rect2(n * 32, 0, 32, 32)
		_tex[key] = a
	return _tex[key]

## 과제 종류별 도트 아이콘(art/quest)
func quest_icon(name: String) -> Texture2D: return tex("res://art/quest/%s.png" % name)

func icon_for(m, q: Dictionary) -> Texture2D:
	var kind := str(q.get("kind", q.get("metric", "")))
	var grades := ["fish", "rare", "unique", "legend", "mythic"]
	match kind:
		"grade": return quest_icon(grades[clampi(int(q.arg), 0, 4)])
		"spot_grade": return quest_icon(grades[clampi(int(q.grade), 0, 4)])
		"fish", "aqua": return quest_icon("aqua" if kind == "aqua" else "fish")
		"rare": return quest_icon("rare")
		"uni": return quest_icon("unique")
		"part": return m.icons[["float", "hook", "line", "reel"][clampi(int(q.slot), 0, 3)]]
		"dex", "spot_dex": return quest_icon("dex")
		"spot": return quest_icon("map")
		"pull", "pulls": return quest_icon("pull")
		"pets": return quest_icon("pet")
		"run", "round": return quest_icon("explore")
		"soldiers": return quest_icon("forge")
	return tex("res://art/guide64/quest.png")

func _fit(m, t: Texture2D, box: Rect2) -> void:
	var sc := minf(box.size.x / t.get_width(), box.size.y / t.get_height())
	var sz := (t.get_size() * sc).round()
	m._ui_texture_rect(t, Rect2((box.get_center() - sz / 2).round(), sz))

func _gauge(m, r: Rect2, value: int, goal: int) -> void:
	m._ui_rect(r, Color("3b2a1c"))
	m._ui_rect(Rect2(r.position + Vector2(1, 1), r.size - Vector2(2, 2)), Color("6b5239"))
	var w := roundf((r.size.x - 2) * clampf(float(value) / maxf(1.0, goal), 0.0, 1.0))
	if w > 0:
		m._ui_rect(Rect2(r.position + Vector2(1, 1), Vector2(w, r.size.y - 2)), TEAL)
		m._ui_rect(Rect2(r.position + Vector2(1, 1), Vector2(w, 1)), Color("7ee8dc"))

func _check(m, c: Vector2, col: Color) -> void:
	for i in 3: m._ui_rect(Rect2(c + Vector2(i, i + 2), Vector2(1, 2)), col)
	for i in 5: m._ui_rect(Rect2(c + Vector2(3 + i, 4 - i), Vector2(1, 2)), col)

func _reward(m, q: Dictionary, at: Vector2, ink: Color) -> void:
	m._ui_texture(m.icons.pearl_s, at)
	var x: float = at.x + m.icons.pearl_s.get_width() + 3
	m._text("+%d" % int(q.pearl), Vector2(x, at.y + 10), 9, ink, false, 30)
	if int(q.get("pouch", 0)) > 0:
		m._ui_texture_rect(tex("res://art/items/soul_pouch_brown.png"), Rect2(Vector2(x + 26, at.y - 1), Vector2(13, 13)))
		m._text("+%d" % int(q.pouch), Vector2(x + 41, at.y + 10), 9, ink, false, 24)

func draw(m, h: float) -> void:
	var r := Rect2(13, maxf(8, (h - 364.0) / 2), 244, minf(364.0, h - 88))
	m.text_items = m.text_items.filter(func(it): return it[1].y < m.top_y + 35)
	m._ui_rect(Rect2(-m.ox, 0, m.VW + 2 * m.ox, h), Color(0.015, 0.025, 0.04, 0.86))
	m.expedition.panel(m, r)
	preload("res://addons/reservoir/ui_theme.gd").title(m, r, "퀘스트")
	m._ui_texture_rect(tex("res://art/guide64/quest.png"), Rect2(r.position + Vector2(20, 12), Vector2(22, 22)))
	var close := Rect2(r.end.x - 36, r.position.y + 11, 22, 23)
	m._ui_texture(m.icons.close, close.position)
	rects = {"close": close.grow(3), "tabs": [], "claims": []}
	var counts := [quests.claimable_daily(m), quests.claimable_main(m)]
	for t in 2:
		var tb := Rect2(r.position.x + 10 + t * 114, r.position.y + 47, 110, 22)
		preload("res://addons/reservoir/shop_restyle.gd").button(m, tb, ["일일", "메인"][t] + (" (%d)" % counts[t] if counts[t] > 0 else ""), t == tab)
		rects.tabs.append(tb)
	var list: Array = rows(m)
	var per_page := 3 if tab == 0 else 4
	var pages := maxi(1, ceili(list.size() / float(per_page)));page = clampi(page, 0, pages - 1)
	for i in per_page:
		var index := page * per_page + i
		if index >= list.size(): break
		_draw_row(m, list[index], Rect2(r.position.x + 10, r.position.y + 75 + i * 52, 224, 48))
	if list.is_empty(): m._text("지금 할 수 있는 퀘스트가 없어요", Vector2(135, r.position.y + 150), 12, Color("796b58"), true, 220)
	if tab == 0:
		_draw_chest(m, Rect2(r.position.x + 10, r.end.y - 112, 224, 54))
	else:
		m._text("%d / %d" % [page + 1, pages], Vector2(135, r.end.y - 64), 9, INK, true, 80)
		rects.prev = Rect2(35, r.end.y - 80, 28, 25);rects.next = Rect2(207, r.end.y - 80, 28, 25)
		for key in ["prev", "next"]:
			m._ui_style_box(m.sb_chip, rects[key]);m._text("<" if key == "prev" else ">", rects[key].get_center() + Vector2(0, 4), 10, INK, true, 24)
	rects.all = Rect2(25, r.end.y - 42, 220, 28)
	var n: int = counts[tab]
	preload("res://addons/reservoir/shop_restyle.gd").button(m, rects.all, "모두 받기 (%d)" % n if n > 0 else "받을 보상이 없어요", n > 0)

func _draw_row(m, q: Dictionary, row: Rect2) -> void:
	var got: bool = quests.is_claimed(q.id)
	var ready: bool = not got and quests.done(m, q)
	# 얇은 테두리 한 겹(금장 틀 없음)
	m._ui_rect(row, Color("9a7646"))
	m._ui_rect(Rect2(row.position + Vector2(1, 1), row.size - Vector2(2, 2)), Color("d9efc8") if got else Color("f6e8c8"))
	var ink := Color("6c8a5c") if got else INK
	var ib := Rect2(row.position + Vector2(6, 8), Vector2(32, 32))
	m._ui_rect(ib, Color("b7d9a6") if got else Color("e2cc9d"))
	m._ui_rect(Rect2(ib.position + Vector2(1, 1), ib.size - Vector2(2, 2)), Color("cfe8bf") if got else Color("efdcb0"))
	_fit(m, icon_for(m, q), ib.grow(-2))
	var value := mini(quests.value(m, q), int(q.goal))
	m._text(_ellipsis(m, str(q.title), 10, 108), Vector2(row.position.x + 44, row.position.y + 15), 10, ink, false, 108)
	_gauge(m, Rect2(row.position + Vector2(44, 21), Vector2(58, 7)), int(q.goal) if got else value, int(q.goal))
	m._text("%d/%d" % [int(q.goal) if got else value, int(q.goal)], Vector2(row.position.x + 107, row.position.y + 28), 9, ink, false, 44)
	_reward(m, q, row.position + Vector2(44, 32), ink)
	var box := Rect2(row.end.x - 70, row.position.y + 9, 62, 30)
	if ready:
		preload("res://addons/reservoir/shop_restyle.gd").button(m, box, "받기", true)
		rects.claims.append([box, q.id])
	elif got:
		_check(m, box.position + Vector2(8, 11), Color("3c8a4a"))
		m._text("완료", box.get_center() + Vector2(8, 4), 10, Color("3c8a4a"), true, 40)

## 오늘 3개를 모두 받으면 보물상자 보너스: 3칸 게이지
func _draw_chest(m, a: Rect2) -> void:
	var total: int = maxi(1, quests.daily.picks.size())
	var done_n: int = quests.daily.claimed.size()
	var open: bool = quests.daily_bonus_ready()
	m._ui_rect(a, Color("9a7646"))
	m._ui_rect(Rect2(a.position + Vector2(1, 1), a.size - Vector2(2, 2)), Color("d9efc8") if open else Color("f6e8c8"))
	m._ui_texture_rect(frame("res://art/pet_hut/prop_chest.png", 4 if open else 0), Rect2(a.position + Vector2(8, 11), Vector2(32, 32)))
	m._text("오늘 보너스" if not open else "보너스 받음", Vector2(a.position.x + 52, a.position.y + 16), 10, INK, false, 90)
	for k in 3:
		var seg := Rect2(a.position + Vector2(52 + k * 42, 24), Vector2(38, 9))
		_gauge(m, seg, 1 if k < done_n else 0, 1)
	m._text("%d/%d" % [done_n, total], Vector2(a.position.x + 52, a.position.y + 48), 9, INK, false, 40)
	# 진주 보상: 게이지 오른쪽 옆, 게이지 줄(세로 가운데)에 맞춰 놓는다
	var gx: float = a.position.x + 52 + 2 * 42 + 38 + 7
	var gy: float = a.position.y + 24 + 4.5
	var ps: Vector2 = m.icons.pearl_s.get_size()
	m._ui_texture(m.icons.pearl_s, Vector2(gx, roundf(gy - ps.y / 2)))
	m._text("+%d" % quests.DAILY_BONUS, Vector2(gx + ps.x + 3, roundf(gy + 4)), 10, INK, false, 36)

func press(m, p: Vector2) -> void:
	if rects.get("close", Rect2()).has_point(p): opened = false;return
	for t in rects.get("tabs", []).size():
		if rects.tabs[t].has_point(p): tab = t;page = 0;return
	if rects.get("prev", Rect2()).has_point(p): page = maxi(0, page - 1);return
	if rects.get("next", Rect2()).has_point(p): page += 1;return
	for c in rects.get("claims", []):
		if c[0].has_point(p):
			var old: int = m.pearl
			if quests.claim(m, c[1]): m.spend_fx.gain(m, "pearl", m.pearl - old, old, m.pearl, c[0])
			else: m.show_toast("저장하지 못했어요. 다시 눌러 주세요")
			return
	if rects.get("all", Rect2()).has_point(p):
		var old: int = m.pearl;var n := 0
		for q in rows(m):
			if quests.can_claim(m, q) and quests.claim(m, q.id): n += 1
		if n > 0: m.spend_fx.gain(m, "pearl", m.pearl - old, old, m.pearl, rects.all)
