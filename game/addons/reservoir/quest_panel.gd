extends RefCounted
# 퀘스트 창: 일일(날마다 3개)과 메인(낚시터·탐험 단계가 열릴수록 늘어나는 과제). 가이드 버튼 옆에서 연다.
var quests = preload("res://addons/reservoir/quests.gd").new()
var opened := false
var tab := 0   # 0 일일 · 1 주간 · 2 메인
var page := 0   # 예전 페이지 방식 호환용(쓰지 않는다)
var filter := 0   # 메인 분류 0 전체 · 1 낚시 · 2 성장 · 3 탐험 · 4 수집
var show_done := false   # 메인: 받은 기록 펼치기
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
# 목록 밀기는 desk_list가 맡는다. 받은 쪽지는 도장이 찍힌 뒤 잠깐 남았다가 떨어져 나간다
var list = preload("res://addons/reservoir/desk_list.gd").new()
var ghosts := {}   # 과제 id → {q, t0, at(줄 번호)}
const Art := preload("res://addons/reservoir/shop_restyle.gd")
const Stage := preload("res://addons/reservoir/desk_stage.gd")
const GHOST_T := 0.95
func open(_m) -> void: opened = true;tab = 0;page = 0;list.reset();list.shown = false;ghosts = {}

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

const INK := Color("513b29")
const CREAM := Color("fff0d1")
var _tex := {}

func tex(path: String) -> Texture2D:
	if not _tex.has(path): _tex[path] = load(path)
	return _tex[path]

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
	m._ui_rect(r, Color("3b2414"));m._ui_rect(r.grow(-1), Color("7a5a3a"));m._ui_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), Color("5a3e26"))
	var w := roundf((r.size.x - 2) * clampf(frac, 0.0, 1.0))
	if w <= 0: return
	var ink := Color("e8a92e") if full else Color("5fae54");var b := Rect2(r.position + Vector2(1, 1), Vector2(w, r.size.y - 2))
	m._ui_rect(b, ink);m._ui_rect(Rect2(b.position, Vector2(w, 1)), ink.lightened(0.5));m._ui_rect(Rect2(b.position + Vector2(0, b.size.y - 1), Vector2(w, 1)), ink.darkened(0.28))
	if not full: m._ui_rect(Rect2(b.end.x - 1, b.position.y, 1, b.size.y), Color("d8ffc8"))
	else:      # 다 찬 막대에는 빛이 흐른다
		var x := b.position.x - 8.0 + fposmod(m.ui_clock * 46.0 + r.position.y, w + 40.0);var a := maxf(b.position.x, x);var e := minf(b.end.x, x + 7.0);if e > a: m._ui_rect(Rect2(a, b.position.y, e - a, b.size.y), Color(1, 1, 0.85, 0.55))

func _check(m, c: Vector2, col: Color) -> void:
	for i in 3: m._ui_rect(Rect2(c + Vector2(i, i + 2), Vector2(1, 2)), col)
	for i in 5: m._ui_rect(Rect2(c + Vector2(3 + i, 4 - i), Vector2(1, 2)), col)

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

## 보상 표: 진주(와 어혼 주머니). 받을 수 있으면 단추가 된다
func _plate(m, q: Dictionary, pl: Rect2, got: bool, ready: bool, clip: Rect2) -> void:
	var t: float = m.ui_clock;var pouch := int(q.get("pouch", 0));var ink := Color("8a7a5c") if got else (Color("fff4d8") if ready else INK)
	if ready: Art.draw_art(m, "button", pl)
	else:
		m._ui_rect(pl, Color("dccba0") if got else Color("ecd9ae"));for i in int(pl.size.y / 5.0): m._ui_rect(Rect2(pl.position.x - 1, pl.position.y + 2 + i * 5, 2, 2), Color("b99a66"))      # 뜯는 선
	var ca: float = t - float(claim_t.get(q.id, -10.0));var pop := 1.0 + 0.35 * sin(PI * ca / 0.4) if ca >= 0.0 and ca < 0.4 else (1.0 + 0.06 * sin(t * 5.0 + pl.position.y) if ready else 1.0);var tint := Color(1, 1, 1, 0.45) if got and ca > 0.5 else Color.WHITE
	var goods: Array = [[PEARL, "+%d" % int(q.pearl)]];if pouch > 0: goods.append([tex("res://art/items/soul_pouch_brown.png"), "+%d" % pouch])
	var mid := pl.get_center().y - (6.0 if ready else 0.0);var size := (18.0 if pouch == 0 else 14.0) if not ready or pl.size.y >= 34.0 else 12.0;var step := 15.0      # 낮은 화면의 좁은 줄에서는 아래 글자를 가리지 않게 작게
	for i in goods.size():
		var y := mid + (0.0 if goods.size() == 1 else (i - 0.5) * step);var tw: float = m._text_w(goods[i][1], 10);var x := pl.get_center().x - (size + 2.0 + tw) * 0.5;var s := size * pop
		m._ui_texture_rect(goods[i][0], Rect2((Vector2(x + size * 0.5, y) - Vector2(s, s) * 0.5).round(), Vector2(s, s).round()), false, tint);m._text(goods[i][1], Vector2(x + size + 2, y + 4), 10, ink, false, 34)
	if ready:
		if pouch == 0 or pl.size.y > 44: m._text("받기", Vector2(pl.get_center().x, pl.end.y - 6), 10, Color("ffe9a8"), true, 44)
		var hit := pl.grow(4);if clip.has_area(): hit = hit.intersection(clip)
		if hit.has_area(): rects.claims.append([hit, q.id])

const PEARL := preload("res://art/icons/pearl.png")
const PIN := [Color("d8402f"), Color("3a78a8"), Color("3f8a5a"), Color("e0a02c"), Color("8a5a34")]
## 핀으로 꽂은 쪽지 한 장
func _draw_row(m, q: Dictionary, row: Rect2, clip: Rect2, ghost := -1.0) -> void:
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
	var pop_age: float = t - float(pops.get(q.id, -10.0));var held: bool = row.has_point(list.held());var late := got and ghost < 0.0
	if held: row.position.y += 1.0
	m._ui_rect(Rect2(row.position + Vector2(2, 3), row.size - Vector2(1, 1)), Color(0.28, 0.15, 0.06, 0.24))
	var edge := Color("b08a55") if not ready else Color("e0a02c").lerp(Color("fff3b8"), 0.35 + 0.35 * sin(t * 5.0));var fill := Color("e9dcb8") if late else (Color("fff8e2") if ready else Color("fbf0d2"))
	if pop_age >= 0.0 and pop_age < 0.5: edge = edge.lerp(Color.WHITE, 1.0 - pop_age / 0.5)
	m._ui_rect(row, edge);m._ui_rect(row.grow(-1), fill);m._ui_rect(Rect2(row.position + Vector2(1, 1), Vector2(row.size.x - 2, 1)), Color(1, 1, 1, 0.75))
	m.ui_commands.append(["mark", row])
	for i in 4: m._ui_rect(Rect2(row.end.x - 1 - i, row.end.y - 4 + i, i + 1, 1), Color("c9b182") if i > 0 else edge)      # 접힌 귀퉁이
	# 그림칸: 낚시 업적은 등급 색 테두리
	var cyr := row.size.y / 2.0;var isz := minf(38.0, row.size.y - 10.0);var ib := Rect2(row.position + Vector2(8, cyr - isz / 2).round(), Vector2(isz, isz));var acc = _accent(q, t)
	m._ui_rect(ib, Color("c9b182") if acc == null else acc);m._ui_rect(ib.grow(-1 if acc == null else -2), Color("efe2c0") if not late else Color("dfd2ae"))
	var bob := roundf(sin(t * 3.0 + row.position.y) * 1.4) if ready else 0.0;_fit(m, icon_for(m, q), Rect2(ib.grow(-3).position + Vector2(0, bob), ib.grow(-3).size))
	var pin: Color = PIN[clampi(quests.category(q), 0, 4)] if q.has("metric") or q.has("kind") else PIN[0];var pc := row.position + Vector2(5, 4);m._ui_rect(Rect2(pc + Vector2(0, 1), Vector2(5, 5)), Color(0.2, 0.1, 0.05, 0.35));m._ui_rect(Rect2(pc - Vector2(1, 1), Vector2(5, 5)), pin.darkened(0.45));m._ui_rect(Rect2(pc, Vector2(3, 3)), pin);m._ui_rect(Rect2(pc, Vector2.ONE), pin.lightened(0.6))
	var pl := Rect2(row.end.x - 54, row.position.y + 4, 49, row.size.y - 8);var tx := ib.end.x + 7.0;var room := pl.position.x - 5.0 - tx
	m._text(_ellipsis(m, str(q.title), 10, room), Vector2(tx, row.position.y + cyr - 5), 10, Color("8a7a5c") if late else Color("4a2c18"), false, room)
	var count := "%d/%d" % [goal if got else value, goal];var cw: float = m._text_w(count, 9);_gauge(m, Rect2(tx, row.position.y + cyr + 4, room - cw - 5.0, 9), cur, cur >= 1.0)
	m._text(count, Vector2(pl.position.x - 5.0 - cw, row.position.y + cyr + 12), 9, Color("8a7a5c") if late else Color("6b4a2c"), false, cw + 4)
	var raw: String = str(q.id).trim_prefix("d:")      # 마음에 안 드는 일일 과제는 광고를 보고 하루 한 번 바꾼다
	if q.get("daily", false) and not got and not ready and m.ads.can(m, "swap") and not quests.spare(m, raw).is_empty():
		m.ads.offer_small(m, "swap:" + raw, Rect2(pl.position.x - 2, roundf(pl.get_center().y) + 1, 52, pl.end.y - roundf(pl.get_center().y) - 1), "바꾸기", "일일 퀘스트 하나 바꾸기", quests.swap.bind(m, raw));pl = Rect2(pl.position, Vector2(pl.size.x, roundf(pl.size.y * 0.5) - 1))
	_plate(m, q, pl, got, ready, clip)
	if ready: Stage.glint(m, row, fposmod(t * 0.8 - row.position.y * 0.004, 2.6) / 0.42, Color(1, 1, 1, 0.42))
	if got:
		var age: float = ghost if ghost >= 0.0 else t - float(claim_t.get(q.id, -10.0));m.desk.stamp(m, "done", pl.get_center() + Vector2(0, 1), age, -0.17, 0.98 if row.size.y > 44 else 0.86)
	if pop_age >= 0.0 and pop_age < 0.62: Stage.burst(m, "star", pl.get_center(), pop_age, 1.3)

# ── 일일 ───────────────────────────────────────────────────────
func _reset_text() -> String:
	var rem: int = quests.weekly_remain() if tab == 1 else 86400 - (int(Time.get_time_dict_from_system().hour) * 3600 + int(Time.get_time_dict_from_system().minute) * 60 + int(Time.get_time_dict_from_system().second))
	var days := rem / 86400
	var hrs := (rem % 86400) / 3600
	var mins := (rem % 3600) / 60
	if days > 0: return "갱신 %d일 %d시간 후" % [days, hrs]
	return "갱신 %d시간 %d분 후" % [hrs, mins] if hrs > 0 else "갱신 %d분 후" % maxi(1, mins)

func _summary_daily(m, b: Rect2, picks: Array) -> void:
	Art.draw_art(m, "teal", b)
	var weekly := tab == 1;var total: int = quests.weekly_total() if weekly else quests.daily_total();var earned: int = quests.weekly_earned() if weekly else quests.daily_earned()
	m._ui_texture_rect(PEARL, Rect2(b.position + Vector2(8, 8), Vector2(26, 26)));m._text("이번 주 진주" if weekly else "오늘 받은 진주", b.position + Vector2(41, 18), 10, Color("ffe9c4"), false, 110)
	var rt := _reset_text();m._text(rt, Vector2(b.end.x - 10 - m._text_w(rt, 9), b.position.y + 18), 9, Color("f3cfa4"), false, 100)
	var ct := "%d / %d" % [earned, total];var cw: float = m._text_w(ct, 10);_gauge(m, Rect2(b.position + Vector2(41, 25), Vector2(b.size.x - 57 - cw, 9)), float(earned) / maxf(1.0, total), earned >= total and total > 0);m._text(ct, Vector2(b.end.x - 10 - cw, b.position.y + 34), 10, CREAM, false, cw + 4)

## 완주 보상: 도장 칸이 이어지다 보물상자로 끝난다
func _draw_chest(m, a: Rect2, _list: Array) -> void:
	var t: float = m.ui_clock;var weekly := tab == 1
	var picks: Array = quests.weekly.picks if weekly else quests.daily.picks
	var n: int = maxi(1, picks.size())
	var done_n: int = mini(n, quests.weekly_done_count(m) if weekly else quests.daily_done_count(m))
	var open_now: bool = quests.weekly_bonus_ready() if weekly else quests.daily_bonus_ready()
	var bonus: int = quests.WEEKLY_BONUS if weekly else quests.DAILY_BONUS
	var all_done: bool = done_n >= n and not picks.is_empty()
	if all_done and not _all_done.get(tab, false): spark_t0 = t
	_all_done[tab] = all_done
	Art.draw_art(m, "card", a)
	m._text("이번 주 보물상자" if weekly else "오늘의 보물상자", a.position + Vector2(12, 18), 11, Color("4a2c18"), false, 120)
	var hint := "열었어요!" if open_now else ("보상을 다 받으면 열려요" if all_done else "%d개 남았어요" % (n - done_n));m._text(hint, Vector2(a.end.x - 12 - m._text_w(hint, 9), a.position.y + 18), 9, Color("3f8a4a") if open_now else (Color("b8621c") if all_done else Color("8a6d4c")), false, 120)
	var big := minf(56.0, a.size.y - 26.0);var cc := Vector2(a.end.x - 16.0 - big * 0.5, a.end.y - 7.0 - big * 0.5);var x0 := a.position.x + 24.0;var x1 := cc.x - big * 0.5 - 6.0;var step := (x1 - x0) / n;var cy := roundf(a.position.y + 26.0 + (a.size.y - 32.0) * 0.5)
	for k in n:
		var lit: bool = done_n > k + 1 or (k == n - 1 and all_done);var from: float = x0 + k * step + 9;var to: float = x0 + (k + 1) * step - (0 if k == n - 1 else 9)
		for i in int((to - from) / 5.0): m._ui_rect(Rect2(roundf(from) + 1 + i * 5, cy - 1, 3, 2), Color("d8942c") if lit else Color("c9b182"))
	for k in n:
		var c := Vector2(roundf(x0 + k * step), cy);var on := k < done_n
		m._ui_circle(c, 11, Color("8a5a2c") if on else Color("b99a6c"));m._ui_circle(c, 10, Color("fff3cf") if on else Color("efe0ba"))
		if on: m._ui_circle(c, 8, Color("c8382f"));m._ui_circle(c, 6.6, Color("fff3cf"));_check(m, c + Vector2(-4, -4), Color("c8382f"))
		else: m._text("%d" % (k + 1), c + Vector2(0, 4), 10, Color("9a7a50"), true, 14)
	var shake := Vector2.ZERO;var ready := all_done and not open_now
	if ready: var beat := fposmod(t, 1.7);if beat < 0.42: shake = Vector2(roundf(sin(beat * 62.0) * 1.8), -roundf(absf(sin(beat * 15.0)) * 3.0))
	var oa := t - chest_t0;var just: bool = chest_tab == tab and oa >= 0.0 and oa < 0.9;var hop := Stage._pop(clampf((oa - 0.16) / 0.22, 0.0, 1.0)) if just else 1.0;var size := Vector2(big, roundf(big * 56.0 / 62.0));var frame_i := (0 if just and oa < 0.16 else (1 if just and oa < 0.62 else 2)) if open_now else 0;var box := Rect2((Vector2(cc.x - size.x * 0.5, cc.y + size.y * 0.5 - size.y * lerpf(0.8, 1.0, hop)) + shake).round(), Vector2(size.x, roundf(size.y * lerpf(0.8, 1.0, hop))))
	if ready or open_now: m._ui_texture_rect(m.desk.sheet("glow"), Rect2(cc - Vector2(big, big) * 0.95, Vector2(big, big) * 1.9), false, Color(1.0, 0.82, 0.4, (0.42 if ready else 0.28) + 0.12 * sin(t * 4.0)))
	m._ui_rect(Rect2(cc.x - big * 0.38, a.end.y - 9.0, big * 0.76, 3), Color(0.25, 0.13, 0.05, 0.22));m._ui_texture_rect_region(m.desk.sheet("chest_box"), box, Rect2(frame_i * 62, 0, 62, 56), Color.WHITE if open_now or all_done else Color(0.86, 0.82, 0.78))
	if not open_now:
		var bt := "+%d" % bonus;var gt := "+%d" % (m.dia.WEEKLY if weekly else m.dia.DAILY);var bw: float = m._text_w(bt, 10);var w: float = bw + m._text_w(gt, 10) + 37.0;var tag := Rect2(roundf(minf(cc.x - w * 0.5, a.end.x - 6.0 - w)), a.end.y - 14.0, w, 13);Stage._pill(m, tag.grow(1), Color("5a2f12"));Stage._pill(m, tag, Color("fff0c4"));m._ui_texture_rect(PEARL, Rect2(tag.position + Vector2(4, 1), Vector2(11, 11)));m._text(bt, tag.position + Vector2(17, 10), 10, Color("5a2f12"), false, 40);m._ui_texture_rect(m.desk.sheet("gem"), Rect2(tag.position + Vector2(20 + bw, 1), Vector2(12, 12)));m._text(gt, tag.position + Vector2(33 + bw, 10), 10, Color("1d5f94"), false, 40)
	if chest_tab == tab and oa >= 0.0 and oa < 1.2:
		Stage.burst(m, "hit", cc - Vector2(0, big * 0.2), oa - 0.18, 1.2);Stage.burst(m, "shock_gold", cc, oa - 0.22, 0.8)
		for i in 7:      # 진주와 다이아가 튀어 오른다
			var k := (oa - 0.22 - i * 0.03) / 0.7;if k <= 0.0 or k >= 1.0: continue
			var p := cc + Vector2((i - 3) * 15.0 * k, -big * 0.2 - 52.0 * k * (1.0 - k) * 2.2 + 16.0 * k);m._ui_texture_rect(m.desk.sheet("gem") if i % 2 == 1 else PEARL, Rect2((p - Vector2(5, 5)).round(), Vector2(12, 12) if i % 2 == 1 else Vector2(10, 10)), false, Color(1, 1, 1, clampf((1.0 - k) * 3.0, 0.0, 1.0)))
	elif t - spark_t0 < 0.9: Stage.burst(m, "star", cc, t - spark_t0, 1.6)

func _footer(m, r: Rect2, picks: Array) -> void:
	var pv: Dictionary = quests.preview(m, picks);rects.all = Rect2(r.position.x + 12, r.end.y - 40, 230, 29)
	var label := "받을 보상이 없어요";if int(pv.n) > 0: label = "모두 받기 · 진주 +%d" % int(pv.pearl) + (" · 다이아 +%d" % int(pv.dia) if int(pv.dia) > 0 else "") + (" · 주머니 +%d" % int(pv.pouch) if int(pv.pouch) > 0 else "")
	Art.button(m, rects.all, label, int(pv.n) > 0);if int(pv.n) > 0: m.desk.gleams.append(rects.all)

# ── 메인 ───────────────────────────────────────────────────────
func _summary_main(m, b: Rect2) -> void:
	Art.draw_art(m, "teal", b);var st: Dictionary = quests.main_stats(m)
	_fit(m, quest_icon("map"), Rect2(b.position + Vector2(5, 4), Vector2(34, 34)));m._text("나의 모험 기록", b.position + Vector2(45, 18), 11, CREAM, false, 110)
	if int(st.ready) > 0: var rt := "받을 보상 %d" % int(st.ready);m._text(rt, Vector2(b.end.x - 10 - m._text_w(rt, 9), b.position.y + 18), 9, Color("ffe08a"), false, 80)
	var ct := "%d / %d" % [int(st.done), int(st.total)];var cw: float = m._text_w(ct, 10);_gauge(m, Rect2(b.position + Vector2(45, 25), Vector2(b.size.x - 61 - cw, 9)), float(st.done) / maxf(1.0, st.total), int(st.done) >= int(st.total));m._text(ct, Vector2(b.end.x - 10 - cw, b.position.y + 34), 10, CREAM, false, cw + 4)

func _filters(m, r: Rect2, y: float) -> void:
	rects.filters = [];var ready_by := [0, 0, 0, 0, 0]
	for q in quests.main_list: if quests.visible(m, q) and quests.can_claim(m, q): ready_by[quests.category(q)] = 1
	var pics := [m.desk.sheet("badge_quest"), quest_icon("fish"), quest_icon("forge"), quest_icon("explore"), quest_icon("dex")]
	for i in 5:
		var c := Rect2(r.position.x + 11 + i * 46.75, y, 45, 23);var on := i == filter;Art.draw_art(m, "button" if on else "card", c)
		_fit(m, pics[i], Rect2(c.position + Vector2(5, 5), Vector2(13, 13)));m._text(quests.CATEGORY_NAMES[i], Vector2(c.position.x + 20, c.position.y + 15), 9, CREAM if on else Color("6e5c49"), false, 24)
		if (i == 0 and ready_by.has(1)) or (i > 0 and ready_by[i] == 1): m.desk.dot(m, c.position + Vector2(c.size.x - 5, 3))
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

func _draw_main(m, r: Rect2, dt: float) -> void:
	_summary_main(m, Rect2(r.position.x + 10, r.position.y + 81, 234, 43));_filters(m, r, r.position.y + 128)
	var data: Dictionary = _main_entries(m);var got: Array = data.got;var pitch := 52.0;var t: float = m.ui_clock;var lines: Array = []      # [과제, 자리 높이, 떠나는 중이면 지난 때]
	for q in data.rows: lines.append([q, pitch, -1.0])
	var left: Array = ghosts.values();left.sort_custom(func(a, b): return int(a.at) < int(b.at))
	for g in left:
		var age: float = t - float(g.t0);if age >= GHOST_T or tab != 2: ghosts.erase(g.q.id);continue
		lines.insert(clampi(int(g.at), 0, lines.size()), [g.q, roundf(pitch * (1.0 - Stage._soft(clampf((age - 0.68) / 0.27, 0.0, 1.0)))), age])
	var tall := 0.0;for l in lines: tall += float(l[1])
	var fold := tall;if not got.is_empty(): tall += 28.0 + (got.size() * pitch if show_done else 0.0)
	var view := Rect2(r.position.x + 10, r.position.y + 155, 231, r.end.y - 46 - (r.position.y + 155));list.lay(view, maxf(0.0, tall - 4.0), dt)
	var fc: int = m.ui_commands.size();var ft: int = m.text_items.size();var y := view.position.y - list.offset()
	for l in lines:
		var row := Rect2(view.position.x, y, view.size.x, pitch - 6.0)
		if row.intersects(view.grow(20)) and float(l[2]) < 0.0: _draw_row(m, l[0], row, view)
		elif row.intersects(view.grow(20)):      # 도장이 찍힌 쪽지가 떨어져 나간다
			var off := clampf((float(l[2]) - 0.62) / 0.24, 0.0, 1.0);var a: int = m.ui_commands.size();var b: int = m.text_items.size();_draw_row(m, l[0], row, view, float(l[2]))
			if off > 0.0:
				for i in range(a, m.ui_commands.size()): Stage.shift(m.ui_commands[i], Vector2(roundf(150.0 * off * off), 0), 1.0 - off)
				for i in range(b, m.text_items.size()): m.text_items[i][1].x += roundf(150.0 * off * off);m.text_items[i][6] = Color(m.text_items[i][6], m.text_items[i][6].a * (1.0 - off))
		y += float(l[1])
	if not got.is_empty():
		var hr := Rect2(view.position.x, view.position.y - list.offset() + fold, view.size.x, 23)
		if hr.intersects(view):
			Art.draw_art(m, "card", hr);m._text("받은 기록 %d개" % got.size(), hr.position + Vector2(12, 15), 9, Color("6e5c49"), false, 150);m.desk.chevron(m, Vector2(hr.end.x - 16, hr.get_center().y), 1.0 if not show_done else -1.0, Color("8a6d4c"));var hit := hr.intersection(view);if hit.has_area(): rects.done_toggle = hit
		y = hr.position.y + 28.0
		if show_done:
			for q in got:
				var row := Rect2(view.position.x, y, view.size.x, pitch - 6.0);if row.intersects(view): _draw_row(m, q, row, view)
				y += pitch
	var cmds: Array = m.ui_commands.slice(fc);var txts: Array = m.text_items.slice(ft)
	m.ui_commands.resize(fc);m.text_items.resize(ft)
	m.ui_commands.append(["clip_group", view.grow_individual(2, 4, 2, 0), cmds, txts])
	if lines.is_empty() and got.is_empty(): m._text("이 분류에는 아직 기록이 없어요", view.get_center(), 11, Color("8a6d4c"), true, 200)
	list.bar(m);_footer(m, r, data.rows)

# ── 창 ────────────────────────────────────────────────────────
func draw(m, h: float) -> void:
	var t: float = m.ui_clock;var fresh: bool = t - _last_t > 0.4
	_dt = 0.016 if fresh else clampf(t - _last_t, 0.0, 0.1);_last_t = t
	var r: Rect2 = m.desk.panel_for(m, h, "quest", "퀘스트", 462.0);m.desk.at_tab(m, ["day", "week", "main"][tab], tab)
	rects = {"close": m.desk.close_rect, "panel": r, "tabs": [], "claims": []}
	var counts := [quests.claimable_daily(m), quests.claimable_weekly(m), quests.claimable_main(m)]
	for i in 3:
		var tb := Rect2(r.position.x + 11 + i * 78, r.position.y + 50, 76, 26);var on := i == tab;Art.draw_art(m, "button" if on else "card", tb);m._text(["일일", "주간", "메인"][i], tb.get_center() + Vector2(0, 4), 11, CREAM if on else Color("6e5c49"), true, 60);rects.tabs.append(tb)
		if counts[i] > 0: m.desk.dot(m, tb.position + Vector2(tb.size.x - 6, 3), counts[i])
	if tab == 2: _draw_main(m, r, _dt)
	else:
		list.lay(Rect2(), 0.0, 0.0);var picks: Array = rows(m);_summary_daily(m, Rect2(r.position.x + 10, r.position.y + 81, 234, 43), picks)
		var top := r.position.y + 130.0;var room := r.end.y - 46.0 - top;var chest := clampf(room * 0.34, 62.0, 100.0);var step := minf(58.0, (room - chest - 4.0) / maxf(1.0, picks.size()))
		for i in picks.size(): _draw_row(m, picks[i], Rect2(r.position.x + 10, roundf(top + i * step), 234, roundf(step) - 5.0), Rect2())
		if picks.is_empty(): m._text("지금 할 수 있는 퀘스트가 없어요", Vector2(135, top + 50), 12, Color("8a6d4c"), true, 220)
		_draw_chest(m, Rect2(r.position.x + 10, r.end.y - 46.0 - chest, 234, chest - 2.0), picks);_footer(m, r, picks)
	# 떠오르는 "+진주" 글자
	var keep: Array = []
	m.desk.above(m, func():
		for f in floats:
			var u: float = (t - float(f.t0)) / float(f.dur);if u >= 1.0: continue
			keep.append(f);m._text(str(f.text), f.pos + Vector2(0, -26.0 * Stage._soft(u)), int(f.size), Color(1.0, 0.93, 0.5, 1.0 - u * u), true, 200, true))
	floats = keep

func rows(m) -> Array:
	if tab == 0: return quests.daily_rows(m)
	return quests.weekly_rows(m) if tab == 1 else _main_entries(m).rows

# ── 입력 ───────────────────────────────────────────────────────
## 창이 열려 있는 동안 모든 입력을 여기서 받는다(메인 목록은 끌어서 넘긴다)
func input_event(m, e: InputEvent) -> bool:
	if not opened: return false
	list.input(m, e, func(p): press(m, p));return true

func _bonus_now() -> bool:
	return quests.weekly_bonus_ready() if tab == 1 else quests.daily_bonus_ready()

func _burst(m, text: String, at: Vector2, size: int, dur: float) -> void:
	floats.append({"t0": m.ui_clock, "dur": dur, "pos": at, "text": text, "size": size})

func _after_claims(m, was_bonus: bool, old: int, rect: Rect2, label: String, size: int, dur: float) -> void:
	m.spend_fx.gain(m, "pearl", m.pearl - old, old, m.pearl, rect)
	_burst(m, label, rect.get_center() + Vector2(0, -6), size, dur)
	if not was_bonus and _bonus_now():
		chest_t0 = m.ui_clock;chest_tab = tab;m.desk.react(m, "chest");m.audio_feedback.sound(m, "tw_chest", -8.0);m.show_toast("다이아 %d개도 받았어요!" % (m.dia.WEEKLY if tab == 1 else m.dia.DAILY), Color("9fe6ff"))
	else: m.desk.react(m, "buy")
	m.audio_feedback.sound(m, "ui_stamp", -7.0);m.buzz([35])

func press(m, p: Vector2) -> void:
	if rects.get("close", Rect2()).has_point(p): m.play("ui");opened = false;list.shown = false;return
	if m.desk.press(m, p): return
	for t in rects.get("tabs", []).size():
		if rects.tabs[t].has_point(p):
			if tab != t: list.reset();ghosts = {};m.play("ui")
			tab = t;page = 0;return
	if tab == 2:
		for i in rects.get("filters", []).size():
			if rects.filters[i].has_point(p):
				if filter != i: list.reset();ghosts = {};m.play("ui")
				filter = i;return
		if rects.get("done_toggle", Rect2()).has_point(p): show_done = not show_done;m.play("ui");return
	for c in rects.get("claims", []):
		if c[0].has_point(p):
			var old: int = m.pearl;var was_bonus: bool = _bonus_now();var at: int = rows(m).map(func(one): return one.id).find(c[1])
			var q: Dictionary = quests.quest(c[1])
			if quests.claim(m, c[1]):
				claim_t[c[1]] = m.ui_clock;if tab == 2: ghosts[c[1]] = {"q": q, "t0": m.ui_clock, "at": at}
				var gained: int = m.pearl - old
				_after_claims(m, was_bonus, old, c[0], "+%d" % gained, 12, 0.6)
			else: m.show_toast("저장하지 못했어요. 다시 눌러 주세요")
			return
	if rects.get("all", Rect2()).has_point(p):
		var pv: Dictionary = quests.preview(m, rows(m))
		if int(pv.n) <= 0: return
		var old: int = m.pearl;var n := 0;var was_bonus: bool = _bonus_now();var at := -1
		for q in rows(m):
			at += 1
			if quests.can_claim(m, q):
				var id: String = q.id
				if quests.claim(m, id):      # 위에서부터 차례로 도장이 찍힌다
					claim_t[id] = m.ui_clock + minf(n, 8) * 0.07;if tab == 2: ghosts[id] = {"q": q, "t0": claim_t[id], "at": at}
					n += 1
		if n > 0:
			var label := "진주 +%d" % (m.pearl - old) + (" · 주머니 +%d" % int(pv.pouch) if int(pv.pouch) > 0 else "")
			_after_claims(m, was_bonus, old, rects.all, label, 13, 0.9)
		else: m.show_toast("저장하지 못했어요. 다시 눌러 주세요")
