extends RefCounted
# 퀘스트 창: 일일(날마다 3개)과 메인(낚시터·탐험 단계가 열릴수록 늘어나는 과제). 가이드 버튼 옆에서 연다.
var quests = preload("res://addons/reservoir/quests.gd").new()
var opened := false
var tab := 0   # 0 일일 · 1 주간 · 2 메인
var page := 0   # 예전 페이지 방식 호환용(쓰지 않는다)
var filter := 0   # 메인 분류 0 전체 · 1 낚시 · 2 성장 · 3 탐험 · 4 수집
var show_done := false   # 메인: 받은 기록 펼치기
var scroll := 0.0
var list_view := Rect2()
var content_h := 0.0
var button := Rect2()
var rects := {}
# 연출 상태(화면에서만 쓰며 저장하지 않는다)
var seen := {}   # 과제 id → 마지막으로 그린 진행 비율(창을 다시 열면 늘어난 만큼 차오른다)
var pops := {}   # 과제 id → 막 달성한 시각
var claim_t := {}   # 과제 id → 받은 시각
var floats: Array = []
var chest_t0 := -10.0
var spark_t0 := -10.0
var chest_tab := 0   # 상자가 열린 탭(그 탭에서만 연출)
var _all_done := {}
var _last_t := -10.0
var _dt := 0.0
# 목록 끌기
var pointer := false
var dragged := false
var origin := Vector2.ZERO
var last := Vector2.ZERO
var touch_id := -1
var native_until := 0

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

const TEAL := Color("1f9d94")
const TEAL_DARK := Color("08646b")
const INK := Color("513b29")
const CREAM := Color("fff0d1")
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
		"spot_fish": return quest_icon("fish")
		"spot_rare": return quest_icon("rare")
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

func _gauge(m, r: Rect2, frac: float, full: bool = false) -> void:
	m._ui_rect(r, Color("3b2a1c"))
	m._ui_rect(Rect2(r.position + Vector2(1, 1), r.size - Vector2(2, 2)), Color("6b5239"))
	var w := roundf((r.size.x - 2) * clampf(frac, 0.0, 1.0))
	if w > 0:
		m._ui_rect(Rect2(r.position + Vector2(1, 1), Vector2(w, r.size.y - 2)), Color("26b8ad") if full else TEAL)
		m._ui_rect(Rect2(r.position + Vector2(1, 1), Vector2(w, 1)), Color("a5f3ea") if full else Color("7ee8dc"))

func _check(m, c: Vector2, col: Color) -> void:
	for i in 3: m._ui_rect(Rect2(c + Vector2(i, i + 2), Vector2(1, 2)), col)
	for i in 5: m._ui_rect(Rect2(c + Vector2(3 + i, 4 - i), Vector2(1, 2)), col)

## 작은 반짝임(십자). ph 0~1
func _spark(m, c: Vector2, ph: float) -> void:
	if ph <= 0.0 or ph >= 1.0: return
	var a := sin(PI * ph)
	var n := int(1 + 3 * a)
	var col := Color(1.0, 0.94, 0.62, a)
	c = c.round()
	m._ui_rect(Rect2(c.x - n, c.y, 2 * n + 1, 1), col)
	m._ui_rect(Rect2(c.x, c.y - n, 1, 2 * n + 1), col)

func _accent(q: Dictionary, t: float):
	var kind := str(q.get("kind", ""))
	var g := -1
	if kind == "grade": g = int(q.arg)
	elif kind == "spot_grade": g = int(q.grade)
	match g:
		2: return Color("b06cff")
		3: return Color("ffb340")
		4: return Color.from_hsv(fmod(t * 0.25, 1.0), 0.55, 1.0)
	return null

func _plate_text(m, text: String, size: int, at: Vector2, col: Color) -> void:
	m._text(text, at, size, col, false, 40)

## 오른쪽 보상 칸: 진주(와 어혼 주머니)를 크게 보여 주고 받을 수 있으면 눌러서 받는다
func _plate(m, q: Dictionary, pl: Rect2, got: bool, ready: bool, clip: Rect2) -> void:
	var t: float = m.ui_clock
	var ink := INK
	if got:
		m._ui_rect(pl, Color("d7dec3"))
		ink = Color("7d8a6c")
	elif ready:
		var pulse := 0.5 + 0.5 * sin(t * 5.0)
		m._ui_rect(pl, Color("e0a93c").lerp(Color("fff0a8"), pulse * 0.6))
		m._ui_rect(pl.grow(-1), Color("0f6f73"))
		ink = Color("fff0d1")
	else:
		m._ui_rect(pl, Color("ead9b0"))
	var ca: float = t - float(claim_t.get(q.id, -10.0))
	var pop := 1.0 + 0.25 * sin(PI * ca / 0.45) if ca >= 0.0 and ca < 0.45 else 1.0
	var tint := Color(1, 1, 1, 0.5) if got and pop == 1.0 else Color.WHITE
	var pearl_t: Texture2D = m.icons.pearl_s
	var has_pouch := int(q.get("pouch", 0)) > 0
	var top := pl.position.y + (pl.size.y - 40.0) / 2.0
	var label := "받기" if ready else ("완료" if got else "")
	var shift := 0.0 if label != "" else 5.0
	var ptxt := "+%d" % int(q.pearl)
	if not has_pouch:
		var tw: float = m._text_w(ptxt, 11)
		var x0 := pl.position.x + (pl.size.x - (20 + 3 + tw)) / 2.0
		var c := Vector2(x0 + 10, top + 14 + shift)
		var sz := 20.0 * pop
		m._ui_texture_rect(pearl_t, Rect2((c - Vector2(sz, sz) / 2).round(), Vector2(sz, sz)), false, tint)
		m._text(ptxt, Vector2(x0 + 23, top + 19 + shift), 11, ink, false, 40)
	else:
		var tw1: float = m._text_w(ptxt, 10)
		var x1 := pl.position.x + (pl.size.x - (10 + 3 + tw1)) / 2.0
		var s1 := 10.0 * pop
		m._ui_texture_rect(pearl_t, Rect2((Vector2(x1 + 5, top + 9 + shift) - Vector2(s1, s1) / 2).round(), Vector2(s1, s1)), false, tint)
		m._text(ptxt, Vector2(x1 + 13, top + 13 + shift), 10, ink, false, 40)
		var qtxt := "+%d" % int(q.pouch)
		var tw2: float = m._text_w(qtxt, 10)
		var x2 := pl.position.x + (pl.size.x - (13 + 3 + tw2)) / 2.0
		var s2 := 13.0 * pop
		m._ui_texture_rect(tex("res://art/items/soul_pouch_brown.png"), Rect2((Vector2(x2 + 6.5, top + 22 + shift) - Vector2(s2, s2) / 2).round(), Vector2(s2, s2)), false, tint)
		m._text(qtxt, Vector2(x2 + 16, top + 26 + shift), 10, ink, false, 40)
	if label != "":
		m._text(label, Vector2(pl.get_center().x, top + (35 if not has_pouch else 37) - (2.0 if pl.size.y < 40.0 else 0.0)), 9 if not has_pouch else 8, Color("ffe08a") if ready else Color("5f8a50"), true, 44)
	if ready:
		var hit := pl.grow(4)
		if clip.has_area(): hit = hit.intersection(clip)
		if hit.has_area(): rects.claims.append([hit, q.id])

func _draw_row(m, q: Dictionary, row: Rect2, clip: Rect2) -> void:
	var t: float = m.ui_clock
	var got: bool = quests.is_claimed(q.id)
	var ready: bool = not got and quests.done(m, q)
	var goal := int(q.goal)
	var value := mini(quests.value(m, q), goal)
	var target := 1.0 if got else clampf(float(value) / maxf(1.0, goal), 0.0, 1.0)
	var cur: float = seen.get(q.id, target)
	var before := cur
	cur = move_toward(cur, target, _dt * 1.5)
	seen[q.id] = cur
	if before < 1.0 and cur >= 1.0 and not got: pops[q.id] = t
	var pop_age: float = t - float(pops.get(q.id, -10.0))
	# 카드: 얇은 테두리 한 겹. 받을 수 있으면 금색 테두리와 밝은 바탕
	var border := Color("9a7646")
	var fill := Color("f6e8c8")
	if got:
		border = Color("93a77c");fill = Color("e6ecd2")
	elif ready:
		border = Color("e0a93c").lerp(Color("fff0a8"), (0.5 + 0.5 * sin(t * 5.0)) * 0.5);fill = Color("fcf3d6")
	if pop_age >= 0.0 and pop_age < 0.5: border = border.lerp(Color.WHITE, 1.0 - pop_age / 0.5)
	m._ui_rect(row, border)
	m._ui_rect(Rect2(row.position + Vector2(1, 1), row.size - Vector2(2, 2)), fill)
	# 아이콘: 청회색 양피지 받침. 중요한 낚시 업적은 받침 테두리에만 등급색
	var cyr := row.size.y / 2.0
	var isz := minf(36.0, row.size.y - 10.0)
	var ib := Rect2(row.position + Vector2(5, cyr - isz / 2), Vector2(isz, isz))
	var acc = _accent(q, t)
	var bw := 1 if acc == null else 2
	m._ui_rect(ib, Color("bdb9a4") if acc == null else acc)
	m._ui_rect(ib.grow(-bw), Color("e3e1d0"))
	_fit(m, icon_for(m, q), ib.grow(-3))
	var pl := Rect2(row.position.x + row.size.x - 52, row.position.y + 3, 48, row.size.y - 6)
	var tx := row.position.x + 47
	var title := _ellipsis(m, str(q.title), 10, pl.position.x - 4 - tx - (11 if ready or got else 0))
	m._text(title, Vector2(tx, row.position.y + cyr - 5), 10, Color("6d6450") if got else INK, false, 130)
	if ready or got:
		_check(m, Vector2(tx + m._text_w(title, 10) + 3, row.position.y + cyr - 13), Color("1f9d94") if ready else Color("3c8a4a"))
	_gauge(m, Rect2(tx, row.position.y + cyr + 3, 78, 9), cur, cur >= 1.0)
	m._text("%d/%d" % [goal if got else value, goal], Vector2(tx + 82, row.position.y + cyr + 12), 9, Color("6d6450") if got else INK, false, 40)
	_plate(m, q, pl, got, ready, clip)
	if pop_age >= 0.0 and pop_age < 0.7:
		for i in 4:
			var pos: Vector2 = [pl.position + Vector2(3, 3), pl.end - Vector2(3, 3), Vector2(pl.end.x - 3, pl.position.y + 3), Vector2(pl.position.x + 3, pl.end.y - 3)][i]
			_spark(m, pos, (pop_age - i * 0.07) / 0.4)

# ── 일일 ───────────────────────────────────────────────────────
func _band(m, b: Rect2) -> void:
	m._ui_rect(b, Color("0a3f45"))
	m._ui_rect(Rect2(b.position + Vector2(1, 1), b.size - Vector2(2, 2)), Color("0e5a60"))
	m._ui_rect(Rect2(b.position + Vector2(1, 1), Vector2(b.size.x - 2, 1)), Color("1b8a8a"))

func _reset_text() -> String:
	var rem: int = quests.weekly_remain() if tab == 1 else 86400 - (int(Time.get_time_dict_from_system().hour) * 3600 + int(Time.get_time_dict_from_system().minute) * 60 + int(Time.get_time_dict_from_system().second))
	var days := rem / 86400
	var hrs := (rem % 86400) / 3600
	var mins := (rem % 3600) / 60
	if days > 0: return "갱신 %d일 %d시간 후" % [days, hrs]
	return "갱신 %d시간 %d분 후" % [hrs, mins] if hrs > 0 else "갱신 %d분 후" % maxi(1, mins)

func _summary_daily(m, b: Rect2, list: Array) -> void:
	_band(m, b)
	var weekly := tab == 1
	var total: int = quests.weekly_total() if weekly else quests.daily_total()
	var earned: int = quests.weekly_earned() if weekly else quests.daily_earned()
	m._ui_texture_rect(m.icons.pearl_s, Rect2(b.position + Vector2(7, 5), Vector2(10, 10)), false)
	m._text("%s %d / %d" % ["이번 주 진주" if weekly else "오늘의 진주", earned, total], Vector2(b.position.x + 22, b.position.y + 15), 10, CREAM, false, 120)
	var dn := "임무 달성 %d / %d" % [quests.weekly_done_count(m) if weekly else quests.daily_done_count(m), list.size()]
	m._text(dn, Vector2(b.end.x - 8 - m._text_w(dn, 9), b.position.y + 15), 9, Color("c8efe8"), false, 100)
	_gauge(m, Rect2(b.position + Vector2(8, 24), Vector2(108, 8)), float(earned) / maxf(1.0, total), earned >= total and total > 0)
	var rt := _reset_text()
	m._text(rt, Vector2(b.end.x - 8 - m._text_w(rt, 8), b.position.y + 31), 8, Color("a9d4cf"), false, 100)

func _lock(m, c: Vector2) -> void:
	var o := c.round()
	m._ui_rect(Rect2(o.x + 1, o.y - 4, 5, 1), Color("3b2a1c"))
	m._ui_rect(Rect2(o.x + 1, o.y - 3, 1, 3), Color("3b2a1c"))
	m._ui_rect(Rect2(o.x + 5, o.y - 3, 1, 3), Color("3b2a1c"))
	m._ui_rect(Rect2(o.x, o.y, 7, 6), Color("3b2a1c"))
	m._ui_rect(Rect2(o.x + 1, o.y + 1, 5, 4), Color("e0a93c"))
	m._ui_rect(Rect2(o.x + 3, o.y + 2, 1, 2), Color("3b2a1c"))

func _chest_frame(t: float, open: bool) -> int:
	var age := t - chest_t0
	if chest_tab == tab and age >= 0.0 and age < 0.8: return [1, 2, 3, 4, 5, 6, 7, 4][mini(int(age / 0.1), 7)]
	return 4 if open else 0

## 완주 보상: 단계 노드가 이어지다 보물상자로 끝난다(주간은 낮은 칸)
func _draw_chest(m, a: Rect2, list: Array) -> void:
	var t: float = m.ui_clock
	var weekly := tab == 1
	var picks: Array = quests.weekly.picks if weekly else quests.daily.picks
	var n: int = maxi(1, picks.size())
	var done_n: int = mini(n, quests.weekly_done_count(m) if weekly else quests.daily_done_count(m))
	var open: bool = quests.weekly_bonus_ready() if weekly else quests.daily_bonus_ready()
	var bonus: int = quests.WEEKLY_BONUS if weekly else quests.DAILY_BONUS
	var all_done: bool = done_n >= n and not picks.is_empty()
	if all_done and not _all_done.get(tab, false): spark_t0 = t
	_all_done[tab] = all_done
	var gold_edge: bool = all_done and not open
	m._ui_rect(a, Color("e0a93c").lerp(Color("fff0a8"), 0.5 + 0.5 * sin(t * 4.0)) if gold_edge else Color("9a7646"))
	m._ui_rect(a.grow(-1), Color("e4ecc8") if open else Color("f6e8c8"))
	m._text("주간 완주 보너스" if weekly else "일일 완주 보너스", Vector2(a.position.x + 10, a.position.y + 16), 10, INK, false, 110)
	var hint := "받음" if open else ("모두 받으면 열려요" if all_done else "%d / %d" % [done_n, n])
	m._text(hint, Vector2(a.end.x - 10 - m._text_w(hint, 9), a.position.y + 15), 9, Color("3c8a4a") if open else (Color("a8681a") if all_done else Color("6d6450")), false, 110)
	var x0 := a.position.x + 26.0
	var x1 := a.end.x - 36.0
	var step := (x1 - x0) / n
	var cy := a.position.y + (36.0 if weekly else 40.0)
	for k in n:
		var from: float = x0 + k * step + 10
		var to: float = x0 + (k + 1) * step - (19 if k == n - 1 else 10)
		m._ui_rect(Rect2(from, cy - 2, to - from, 4), Color("3b2a1c"))
		var lit: bool = (done_n > k + 1) or (k == n - 1 and all_done)
		m._ui_rect(Rect2(from + 1, cy - 1, to - from - 2, 2), Color("e0a93c") if lit else Color("a8957a"))
	for k in n:
		var c := Vector2(x0 + k * step, cy)
		var on := k < done_n
		m._ui_rect(Rect2(c.x - 7, c.y - 9, 14, 18), Color("3b2a1c"))
		m._ui_rect(Rect2(c.x - 9, c.y - 7, 18, 14), Color("3b2a1c"))
		var col := Color("1f9d94") if on else Color("b3a186")
		m._ui_rect(Rect2(c.x - 6, c.y - 8, 12, 16), Color("e0a93c") if on else Color("8a7658"))
		m._ui_rect(Rect2(c.x - 8, c.y - 6, 16, 12), Color("e0a93c") if on else Color("8a7658"))
		m._ui_rect(Rect2(c.x - 5, c.y - 7, 10, 14), col)
		m._ui_rect(Rect2(c.x - 7, c.y - 5, 14, 10), col)
		if on: _check(m, c + Vector2(-4, -4), Color.WHITE)
		else: m._text("%d" % (k + 1), c + Vector2(0, 4), 9, Color("f3e8d0"), true, 12)
		if not weekly: m._text("%d단계" % (k + 1), Vector2(c.x, a.position.y + 62), 8, INK if on else Color("8a7658"), true, 36)
	var cc := Vector2(a.end.x - 34.0, cy)
	var frame_i := _chest_frame(t, open)
	var chest_rect := Rect2(cc - Vector2(16, 20 if not weekly else 18), Vector2(32, 32))
	m._ui_texture_rect(frame("res://art/pet_hut/prop_chest.png", frame_i), chest_rect, false, Color.WHITE if open or frame_i > 0 else Color(0.66, 0.62, 0.6))
	if not open and not all_done: _lock(m, cc + Vector2(5, 3))
	if gold_edge:
		m._ui_rect(chest_rect.grow(1), Color(1.0, 0.85, 0.35, 0.5 + 0.4 * sin(t * 6.0)), false, 1.0)
	if weekly:
		if not open:
			m._ui_texture_rect(m.icons.pearl_s, Rect2(a.position.x + 100, a.position.y + 7, 10, 10), false)
			m._text("+%d" % bonus, Vector2(a.position.x + 113, a.position.y + 16), 10, INK, false, 30)
	elif open:
		m._text("완주!", Vector2(cc.x, a.position.y + 64), 9, Color("3c8a4a"), true, 40)
	else:
		m._ui_texture_rect(m.icons.pearl_s, Rect2(cc.x - 17, a.position.y + 55, 10, 10), false)
		m._text("+%d" % bonus, Vector2(cc.x - 4, a.position.y + 64), 10, INK, false, 30)
	var sa := t - spark_t0
	if sa >= 0.0 and sa < 0.9:
		for i in 5: _spark(m, cc + [Vector2(-18, -18), Vector2(17, -15), Vector2(-14, 12), Vector2(18, 10), Vector2(0, -23)][i], (sa - i * 0.09) / 0.45)
	var oa := t - chest_t0
	if chest_tab == tab and oa >= 0.0 and oa < 1.0:
		for i in 6: _spark(m, cc + [Vector2(-20, -8), Vector2(19, -10), Vector2(-9, -22), Vector2(10, -22), Vector2(-17, 12), Vector2(17, 13)][i], (oa - 0.15 - i * 0.07) / 0.5)

func _footer(m, r: Rect2, list: Array) -> void:
	var pv: Dictionary = quests.preview(m, list)
	rects.all = Rect2(r.position.x + 12, r.end.y - 42, 220, 28)
	var label := "받을 보상이 없어요"
	if int(pv.n) > 0:
		label = "모두 수령 · 진주 +%d" % int(pv.pearl) + (" · 주머니 +%d" % int(pv.pouch) if int(pv.pouch) > 0 else "")
	preload("res://addons/reservoir/shop_restyle.gd").button(m, rects.all, label, int(pv.n) > 0)
	if int(pv.n) > 0: m._ui_rect(rects.all.grow(1), Color("e0a93c"), false, 1.0)

# ── 메인 ───────────────────────────────────────────────────────
func _summary_main(m, b: Rect2) -> void:
	_band(m, b)
	var st: Dictionary = quests.main_stats(m)
	_fit(m, quest_icon("legend"), Rect2(b.position + Vector2(5, 4), Vector2(32, 32)))
	m._text("나의 모험 기록", Vector2(b.position.x + 42, b.position.y + 15), 11, CREAM, false, 110)
	var cnt := "달성 %d / %d" % [int(st.done), int(st.total)]
	m._text(cnt, Vector2(b.end.x - 8 - m._text_w(cnt, 9), b.position.y + 15), 9, Color("c8efe8"), false, 90)
	var ready: int = int(st.ready)
	var bw := b.size.x - 50 - (74 if ready > 0 else 0)
	_gauge(m, Rect2(b.position + Vector2(42, 24), Vector2(bw, 8)), float(st.done) / maxf(1.0, st.total), int(st.done) >= int(st.total))
	if ready > 0:
		var rt := "받을 보상 %d" % ready
		m._text(rt, Vector2(b.end.x - 8 - m._text_w(rt, 8), b.position.y + 31), 8, Color("ffe08a"), false, 70)

func _filters(m, r: Rect2) -> void:
	rects.filters = []
	var ready_by := [0, 0, 0, 0, 0]
	for q in quests.main_list:
		if quests.visible(m, q) and quests.can_claim(m, q): ready_by[quests.category(q)] = 1
	var any: bool = ready_by.has(1)
	var icons := [tex("res://art/guide64/quest.png"), quest_icon("fish"), quest_icon("forge"), quest_icon("explore"), quest_icon("dex")]
	for i in 5:
		var c := Rect2(r.position.x + 10 + i * 45.5, r.position.y + 121, 42, 20)
		var on := i == filter
		preload("res://addons/reservoir/shop_restyle.gd").button(m, c, "", on)
		_fit(m, icons[i], Rect2(c.position + Vector2(4, 4), Vector2(12, 12)))
		m._text(quests.CATEGORY_NAMES[i], Vector2(c.position.x + 18, c.position.y + 14), 9, CREAM if on else INK, false, 24)
		if (i == 0 and any) or (i > 0 and ready_by[i] == 1):
			m._ui_rect(Rect2(c.end.x - 7, c.position.y - 2, 7, 7), Color("5a1f18"))
			m._ui_rect(Rect2(c.end.x - 6, c.position.y - 1, 5, 5), Color("c9483a"))
		rects.filters.append(c)

func _main_entries(m) -> Dictionary:
	var ready: Array = [];var going: Array = [];var zero: Array = [];var got: Array = []
	var idx := 0
	for q in quests.main_list:
		idx += 1
		if not quests.visible(m, q): continue
		if filter > 0 and quests.category(q) != filter: continue
		if quests.is_claimed(q.id): got.append(q)
		elif quests.done(m, q): ready.append(q)
		else:
			var frac := float(mini(quests.value(m, q), int(q.goal))) / maxf(1.0, int(q.goal))
			if frac > 0.0: going.append([frac, idx, q])
			else: zero.append(q)
	going.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	var rows: Array = ready
	for g in going: rows.append(g[2])
	rows.append_array(zero)
	return {"rows": rows, "got": got}

func _draw_main(m, r: Rect2) -> void:
	_summary_main(m, Rect2(r.position.x + 10, r.position.y + 75, 224, 40))
	_filters(m, r)
	var data: Dictionary = _main_entries(m)
	var rows: Array = data.rows
	var got: Array = data.got
	list_view = Rect2(r.position.x + 10, r.position.y + 147, 224, r.end.y - 48 - (r.position.y + 147))
	var pitch := 50.0
	content_h = rows.size() * pitch
	if not got.is_empty():
		content_h += 26.0
		if show_done: content_h += got.size() * pitch
	content_h = maxf(0.0, content_h - 4.0)
	scroll = clampf(scroll, 0.0, maxf(0.0, content_h - list_view.size.y))
	var fc: int = m.ui_commands.size();var ft: int = m.text_items.size()
	var y := list_view.position.y - roundf(scroll)
	var rw := list_view.size.x - 6.0
	for q in rows:
		var row := Rect2(list_view.position.x, y, rw, 46)
		if row.intersects(list_view): _draw_row(m, q, row, list_view)
		y += pitch
	if not got.is_empty():
		var hr := Rect2(list_view.position.x, y, rw, 22)
		if hr.intersects(list_view):
			m._ui_rect(Rect2(hr.position.x, hr.position.y + 10, hr.size.x, 1), Color("b79a72"))
			var ht := "받은 기록 %d개  %s" % [got.size(), "접기 ▲" if show_done else "보기 ▼"]
			var tw: float = m._text_w(ht, 9)
			m._ui_rect(Rect2(hr.get_center().x - tw / 2 - 6, hr.position.y, tw + 12, 21), Color("f6e6c1"))
			m._text(ht, Vector2(hr.get_center().x, hr.position.y + 14), 9, Color("6d6450"), true, 200)
			var hit := hr.intersection(list_view)
			if hit.has_area(): rects.done_toggle = hit
		y += 26.0
		if show_done:
			for q in got:
				var row := Rect2(list_view.position.x, y, rw, 46)
				if row.intersects(list_view): _draw_row(m, q, row, list_view)
				y += pitch
	var cmds: Array = m.ui_commands.slice(fc);var txts: Array = m.text_items.slice(ft)
	m.ui_commands.resize(fc);m.text_items.resize(ft)
	m.ui_commands.append(["clip_group", list_view, cmds, txts])
	if rows.is_empty() and got.is_empty():
		m._text("이 분류에는 아직 기록이 없어요", Vector2(list_view.get_center().x, list_view.position.y + 50), 10, Color("796b58"), true, 200)
	var mx := maxf(0.0, content_h - list_view.size.y)
	if mx > 0.0:
		var track := Rect2(list_view.end.x - 3, list_view.position.y, 2, list_view.size.y)
		m._ui_rect(track, Color("bba387"))
		var thumb := maxf(14.0, list_view.size.y * list_view.size.y / content_h)
		m._ui_rect(Rect2(track.position + Vector2(0, (track.size.y - thumb) * scroll / mx), Vector2(2, thumb)), Color("705139"))
	_footer(m, r, rows)

# ── 창 ────────────────────────────────────────────────────────
func draw(m, h: float) -> void:
	var t: float = m.ui_clock
	var fresh: bool = t - _last_t > 0.4
	_dt = 0.016 if fresh else clampf(t - _last_t, 0.0, 0.1)
	_last_t = t
	var ph := minf(404.0, h - 72.0)
	var r := Rect2(13, maxf(8, (h - ph) / 2), 244, ph)
	m.text_items = m.text_items.filter(func(it): return it[1].y < m.top_y + 35)
	m._ui_rect(Rect2(-m.ox, 0, m.VW + 2 * m.ox, h), Color(0.015, 0.025, 0.04, 0.86))
	m.expedition.panel(m, r)
	preload("res://addons/reservoir/ui_theme.gd").title(m, r, "퀘스트")
	m._ui_texture_rect(tex("res://art/guide64/quest.png"), Rect2(r.position + Vector2(20, 12), Vector2(22, 22)))
	var close := Rect2(r.end.x - 36, r.position.y + 11, 22, 23)
	m._ui_texture(m.icons.close, close.position)
	rects = {"close": close.grow(3), "tabs": [], "claims": []}
	var counts := [quests.claimable_daily(m), quests.claimable_weekly(m), quests.claimable_main(m)]
	for i in 3:
		var tb := Rect2(r.position.x + 10 + i * 76, r.position.y + 47, 72, 22)
		preload("res://addons/reservoir/shop_restyle.gd").button(m, tb, ["일일", "주간", "메인"][i], i == tab)
		rects.tabs.append(tb)
		if counts[i] > 0:
			m._ui_rect(Rect2(tb.end.x - 9, tb.position.y - 3, 9, 9), Color("5a1f18"))
			m._ui_rect(Rect2(tb.end.x - 8, tb.position.y - 2, 7, 7), Color("c9483a"))
			m._ui_rect(Rect2(tb.end.x - 7, tb.position.y - 1, 2, 2), Color("ffb999"))
	if tab == 0:
		var list: Array = rows(m)
		_summary_daily(m, Rect2(r.position.x + 10, r.position.y + 75, 224, 40), list)
		for i in list.size(): _draw_row(m, list[i], Rect2(r.position.x + 10, r.position.y + 120 + i * 50, 224, 46), Rect2())
		if list.is_empty(): m._text("지금 할 수 있는 퀘스트가 없어요", Vector2(135, r.position.y + 170), 12, Color("796b58"), true, 220)
		_draw_chest(m, Rect2(r.position.x + 10, r.end.y - 124, 224, 76), list)
		_footer(m, r, list)
	elif tab == 1:
		var list: Array = rows(m)
		_summary_daily(m, Rect2(r.position.x + 10, r.position.y + 75, 224, 40), list)
		for i in list.size(): _draw_row(m, list[i], Rect2(r.position.x + 10, r.position.y + 120 + i * 46, 224, 42), Rect2())
		if list.is_empty(): m._text("지금 할 수 있는 퀘스트가 없어요", Vector2(135, r.position.y + 170), 12, Color("796b58"), true, 220)
		_draw_chest(m, Rect2(r.position.x + 10, r.end.y - 102, 224, 56), list)
		_footer(m, r, list)
	else:
		_draw_main(m, r)
	# 떠오르는 "+진주" 글자
	var keep: Array = []
	for f in floats:
		var age: float = t - float(f.t0)
		if age >= float(f.dur): continue
		keep.append(f)
		var u: float = age / float(f.dur)
		m._text(str(f.text), f.pos + Vector2(0, -22.0 * u), int(f.size), Color(1.0, 0.9, 0.4, 1.0 - u * u), true, 160, true)
	floats = keep

func rows(m) -> Array:
	if tab == 0: return quests.daily_rows(m)
	return quests.weekly_rows(m) if tab == 1 else _main_entries(m).rows

# ── 입력 ───────────────────────────────────────────────────────
func _in_list(p: Vector2) -> bool: return tab == 2 and list_view.has_point(p)

func _down(m, p: Vector2) -> void:
	if _in_list(p):
		pointer = true;dragged = false;origin = p;last = p
	else:
		pointer = false;press(m, p)

func _move(p: Vector2) -> void:
	if not pointer: return
	if p.distance_to(origin) > 6.0: dragged = true
	if dragged: scroll = clampf(scroll + last.y - p.y, 0.0, maxf(0.0, content_h - list_view.size.y))
	last = p

func _up(m, p: Vector2) -> void:
	if not pointer: return
	pointer = false
	if not dragged: press(m, p)

## 창이 열려 있는 동안 모든 입력을 여기서 받는다(메인 목록은 끌어서 넘긴다)
func input_event(m, e: InputEvent) -> bool:
	if not opened: return false
	if (e is InputEventMouseButton or e is InputEventMouseMotion) and Time.get_ticks_msec() < native_until: return true
	var off := Vector2(m.ox, 0)
	if e is InputEventScreenTouch:
		var p: Vector2 = e.position - off
		if e.pressed and touch_id < 0:
			touch_id = e.index;native_until = Time.get_ticks_msec() + 350;_down(m, p)
		elif e.index == touch_id and not e.pressed:
			native_until = Time.get_ticks_msec() + 350
			if e.canceled: pointer = false
			else: _up(m, p)
			touch_id = -1
		return true
	if e is InputEventScreenDrag:
		if e.index == touch_id:
			native_until = Time.get_ticks_msec() + 350;_move(e.position - off)
		return true
	if e is InputEventMouseButton:
		var p: Vector2 = e.position - off
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if _in_list(p): scroll = clampf(scroll + (40.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -40.0), 0.0, maxf(0.0, content_h - list_view.size.y))
			return true
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: _down(m, p)
			else: _up(m, p)
		return true
	if e is InputEventMouseMotion:
		_move(e.position - off)
	return true

func _bonus_now() -> bool:
	return quests.weekly_bonus_ready() if tab == 1 else quests.daily_bonus_ready()

func _burst(m, text: String, at: Vector2, size: int, dur: float) -> void:
	floats.append({"t0": m.ui_clock, "dur": dur, "pos": at, "text": text, "size": size})

func _after_claims(m, was_bonus: bool, old: int, rect: Rect2, label: String, size: int, dur: float) -> void:
	m.spend_fx.gain(m, "pearl", m.pearl - old, old, m.pearl, rect)
	_burst(m, label, rect.get_center() + Vector2(0, -6), size, dur)
	if not was_bonus and _bonus_now():
		chest_t0 = m.ui_clock;chest_tab = tab

func press(m, p: Vector2) -> void:
	if rects.get("close", Rect2()).has_point(p): opened = false;return
	for t in rects.get("tabs", []).size():
		if rects.tabs[t].has_point(p):
			if tab != t: scroll = 0.0
			tab = t;page = 0;return
	if tab == 2:
		for i in rects.get("filters", []).size():
			if rects.filters[i].has_point(p):
				if filter != i: scroll = 0.0
				filter = i;return
		if rects.get("done_toggle", Rect2()).has_point(p): show_done = not show_done;return
	for c in rects.get("claims", []):
		if c[0].has_point(p):
			var old: int = m.pearl;var was_bonus: bool = _bonus_now()
			var q: Dictionary = quests.quest(c[1])
			if quests.claim(m, c[1]):
				claim_t[c[1]] = m.ui_clock
				var gained: int = m.pearl - old
				_after_claims(m, was_bonus, old, c[0], "+%d" % gained, 12, 0.6)
			else: m.show_toast("저장하지 못했어요. 다시 눌러 주세요")
			return
	if rects.get("all", Rect2()).has_point(p):
		var pv: Dictionary = quests.preview(m, rows(m))
		if int(pv.n) <= 0: return
		var old: int = m.pearl;var n := 0;var was_bonus: bool = _bonus_now()
		for q in rows(m):
			if quests.can_claim(m, q):
				var id: String = q.id
				if quests.claim(m, id):
					n += 1;claim_t[id] = m.ui_clock
		if n > 0:
			var label := "진주 +%d" % (m.pearl - old) + (" · 주머니 +%d" % int(pv.pouch) if int(pv.pouch) > 0 else "")
			_after_claims(m, was_bonus, old, rects.all, label, 13, 0.9)
		else: m.show_toast("저장하지 못했어요. 다시 눌러 주세요")
