extends RefCounted
# 만선 패스 화면(2.45): 칸 목록, 공짜 줄 받기, 금색 줄·자라는 낚싯대·고양이 일. 규칙은 season_pass.gd, 광고는 ads.gd, 고양이가 일하는 법은 cat_helper.gd.
# 금색 줄은 사기 전에는 잠겨 있고, 실험실에서 산 셈 치면(시제품) 받고 고를 수 있다.
const Art := preload("res://addons/reservoir/shop_restyle.gd")
const Stage := preload("res://addons/reservoir/desk_stage.gd")
const Pass := preload("res://addons/reservoir/cash/season_pass.gd")
const CREAM := Color("fff0d1")
const INK := Color("4a2c18")
const SOFT := Color("7a5a3a")
const ROW := 44.0
const TALL := 106.0      # 낚싯대가 나오는 칸(0·10·…·50)
const WHEN := "플레이 스토어에 나올 때 열려요"
var opened := false
var button := Rect2()
var rects := {}
var list = preload("res://addons/reservoir/desk_list.gd").new()
var aim := false          # 막 열어서 지금 칸이 보이게 밀어 두어야 할 때
var got_t := {}           # 칸: 받은 때(금색 줄은 100을 더한다)
var floats: Array = []
var last := -1            # 지난번에 본 칸 수(칸이 오르면 한 번 알려 준다)
var owed_t := 0.0         # 지난 시즌 보상을 저장하지 못했을 때 다시 해 볼 때
var _t := -10.0
var _tex := {}

func tex(path: String) -> Texture2D:
	if not _tex.has(path): _tex[path] = load(path)
	return _tex[path]
func shown(m) -> bool: return m.TUT.get("done", false) and not m.tour.active(m)
func draw_button(m) -> void:
	button = Rect2();if not shown(m): return
	button = Rect2(186, m.get_viewport_rect().size.y - m.bot_pad - 100, 34, 32);m._ui_texture_rect(preload("res://art/guide64/box.png"), button);m._ui_texture_rect(tex("res://art/guide64/pass.png"), Rect2(button.position + Vector2(5, 4), Vector2(24, 24)));m._text("패스", button.position + Vector2(17, 41), 8, CREAM, true, 42, true)
	if m.season.waiting() > 0: m._ui_rect(Rect2(button.position + Vector2(27, 1), Vector2(6, 6)), Color("a43b30"));m._ui_rect(Rect2(button.position + Vector2(28, 2), Vector2(2, 2)), Color("ffb999"))
func open(_m) -> void: opened = true;aim = true;list.reset();list.shown = false;got_t = {};floats = []
## 칸이 오르면 한 번 알린다. 겨루는 동안에는 미뤄 둔다
func tick(m) -> void:
	var now: int = m.season.level()
	if last < 0 or now < last or opened: last = now
	if (now == last and m.season.owed.is_empty()) or m.S.get("phase", "idle") not in ["idle", "wait"] or m._overlay_panel_open() or not shown(m): return
	if not m.season.owed.is_empty():
		var got: Dictionary = m.season.settle(m) if m.ui_clock > owed_t else {};if not got.is_empty(): m.show_toast("지난 시즌 보상 · " + words(m, got), Color("ffe08a"));m.audio_feedback.sound(m, "ui_stamp", -7.0)
		owed_t = m.ui_clock + 30.0;return
	last = now;m.show_toast(("만선 패스 %d칸! 마을에서 받아요" if m.scene != "village" else "만선 패스 %d칸! 보상을 받아 보세요") % now, Color("ffe08a"));m.audio_feedback.sound(m, "ui_pin", -8.0, 1.1)

# ── 받는 것의 이름과 그림
func name_of(what: Dictionary) -> String:
	match str(what.kind):
		"pearl": return "진주 %d" % int(what.n)
		"frag": return "펫 조각 %d" % int(what.n)
		"bait": return "미끼 %d" % int(what.n)
		"pet": return "시즌 펫"
		"petup": return "시즌 펫이 금빛 SS급으로"
		"card": return "카드와 줄자"
		"view": return "수족관 배경"
	return ""
func icon_of(m, what: Dictionary) -> Texture2D:
	match str(what.kind):
		"pearl": return tex("res://art/icons/pearl.png")
		"frag": return tex("res://art/pet_hut/icon/frag16.png")
		"bait": return m.region_shop.bait_icon(Pass.bait_id(m))
		"card": return tex("res://art/quest/dex.png")
		"view": return tex("res://art/quest/aqua.png")
	return tex("res://art/quest/pet.png")
static func lock(m, p: Vector2, open := false) -> void:      # 작은 자물쇠 11×13
	p = p.round();var o := Color("3a1c0a")
	m._ui_rect(Rect2(p + Vector2(2, 0), Vector2(7, 7)), o);m._ui_rect(Rect2(p + Vector2(3, 1), Vector2(5, 6)), Color("cfd6e0"));m._ui_rect(Rect2(p + Vector2(4, 2), Vector2(3, 5)), o if not open else Color("fff0c4"))
	m._ui_rect(Rect2(p + Vector2(0, 5), Vector2(11, 8)), o);m._ui_rect(Rect2(p + Vector2(1, 6), Vector2(9, 6)), Color("e2a63c"));m._ui_rect(Rect2(p + Vector2(1, 6), Vector2(9, 1)), Color("ffe08a"));m._ui_rect(Rect2(p + Vector2(5, 8), Vector2(1, 3)), o)

# ── 그리기
func draw(m, h: float) -> void:
	var t: float = m.ui_clock;var dt := 0.016 if t - _t > 0.4 else clampf(t - _t, 0.0, 0.1);_t = t;var S = m.season;S.roll()
	var r: Rect2 = m.desk.panel_for(m, h, "pass", "만선 패스", 446.0);var x := r.position.x + 10.0;var lv: int = S.level();rects = {"close": m.desk.close_rect, "panel": r, "claims": [], "rods": [], "duty": []}
	_season(m, Rect2(x, r.position.y + 49, 234, 47), S, lv)
	var y := r.position.y + 99.0;m._text("일일 20점 · 주간 100점", Vector2(x + 2, y + 11), 9, SOFT, false, 120);m._text("물고기 한 마리 1점", Vector2(x + 2, y + 23), 9, SOFT, false, 120)
	if not m.ads.offer(m, "pass", Rect2(x + 118, y + 1, 115, 25), "점수 30", "만선 패스 점수 30", func():
		var was: Dictionary = S.serialize();S.add(Pass.AD);m.desk.react(m, "buy");return func(): S.restore(was)) and m.ads.left("pass") <= 0: m._text("광고 점수는 내일 또 받아요", Vector2(x + 176, y + 17), 9, Color("8a7350"), true, 114)
	y += 29.0;m._ui_rect(Rect2(x, y, 234, 17), Color("24335c"));m._ui_rect(Rect2(x + 110, y, 124, 17), Color("a8701c"));m._ui_rect(Rect2(x + 110, y, 124, 1), Color("ffd978"));m._text("칸", Vector2(x + 17, y + 12), 9, CREAM, true, 30);m._text("공짜 줄", Vector2(x + 72, y + 12), 9, CREAM, true, 70);m._text("금색 줄" if not S.bought() else "금색 줄 %d칸" % S.gold_level(), Vector2(x + 168, y + 12), 9, Color("fff3c8"), true, 90);if not S.bought(): lock(m, Vector2(x + 218, y + 2))
	var view := Rect2(x, y + 18, 231, r.end.y - 45 - (y + 18));_rows(m, view, S, lv, dt)
	var foot := r.end.y - 40.0;var n: int = S.waiting();rects.all = Rect2(x + 2, foot, 108, 29);rects.gold = Rect2(x + 114, foot, 118, 29)
	Art.button(m, rects.all, "모두 받기 %d" % n if n > 0 else "받을 것이 없어요", n > 0);if n > 0: m.desk.gleams.append(rects.all)
	if not S.bought(): _gold_button(m, rects.gold, "금색 줄 9,900원", t)
	else: Art.button(m, rects.gold, "시험 · 10칸 올리기" if S.gold_level() < Pass.TIERS else "다 자랐어요", S.gold_level() < Pass.TIERS)
	var keep: Array = [];m.desk.above(m, func():
		for f in floats:
			var u: float = (t - float(f.t0)) / 1.5;if u >= 1.0: continue
			keep.append(f);var a := 1.0 - u * u * u;var w: float = m._text_w(str(f.text), 12) + 18.0;var c: Vector2 = (f.pos + Vector2(0, -22.0 * Stage._soft(minf(1.0, u * 1.6)))).round();c.x = clampf(c.x, r.position.x + w * 0.5 + 4.0, r.end.x - w * 0.5 - 4.0)
			var pill := Rect2(roundf(c.x - w * 0.5), c.y - 14, w, 20);m._ui_rect(pill, Color(0.89, 0.65, 0.24, a));m._ui_rect(pill.grow(-1), Color(0.18, 0.10, 0.05, a));m._text(str(f.text), Vector2(c.x, c.y), 12, Color(1.0, 0.93, 0.62, a), true, w));floats = keep
## 금빛 잠긴 단추
static func _gold_button(m, r: Rect2, label: String, t: float) -> void:
	m.ui_commands.append(["mark", r]);m._ui_rect(r, Color("3a1c0a"));m._ui_rect(r.grow(-1), Color("fff0a8"));m._ui_rect(r.grow(-2), Color("e2a63c"));m._ui_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, roundf(r.size.y * 0.42))), Color("f2c04e"));m._ui_rect(Rect2(r.position.x + 2, r.end.y - 5, r.size.x - 4, 3), Color("b8791e"))
	Stage.glint(m, r, fposmod(t * 0.55, 2.4) / 0.36, Color(1, 1, 1, 0.42));var w: float = m._text_w(label, 10);var x0 := roundf(r.get_center().x - (w + 15.0) * 0.5);lock(m, Vector2(x0, r.get_center().y - 7));m._text(label, Vector2(x0 + 15, r.get_center().y + 4), 10, Color("4a2408"), false, w + 6)
func _season(m, b: Rect2, S, lv: int) -> void:
	Art.draw_art(m, "teal", b);var c := b.position + Vector2(26, 23);m._ui_circle(c, 19, Color("3a1c0a"));m._ui_circle(c, 18, Color("f2c04e"));m._ui_circle(c, 15, Color("fff3cf"));m._text(str(lv), c + Vector2(0, 3), 16, INK, true, 34);m._text("칸", c + Vector2(0, 13), 8, SOFT, true, 30)
	var left: int = S.remain(S.now());var d := left / 86400;var tail := "%d일 남음" % d if d > 0 else "%d시간 남음" % maxi(1, left / 3600);m._text("시범 시즌", b.position + Vector2(52, 17), 11, CREAM, false, 90);if S.bought(): var tag := Rect2(b.position + Vector2(58 + m._text_w("시범 시즌", 11), 7), Vector2(33, 13));m._ui_rect(tag, Color("3a1c0a"));m._ui_rect(tag.grow(-1), Color("f2c04e"));m._text("산 셈", Vector2(tag.get_center().x, tag.end.y - 3), 9, Color("4a2408"), true, 32)
	m._text(tail, Vector2(b.end.x - 10 - m._text_w(tail, 9), b.position.y + 16), 9, Color("ffe08a"), false, 90)
	var full: bool = lv >= Pass.TIERS;var step: int = Pass.OVER if full else Pass.STEP;var into: int = (S.points - Pass.TIERS * Pass.STEP) % step if full else S.points % step;var ct := "%d / %d점" % [into, step];var cw: float = m._text_w(ct, 9)
	m.quest_panel._gauge(m, Rect2(b.position + Vector2(52, 23), Vector2(b.size.x - 68 - cw, 9)), float(into) / step, full);m._text(ct, Vector2(b.end.x - 10 - cw, b.position.y + 31), 9, CREAM, false, cw + 6)
	if full: m._text("만선! 200점마다 진주 5개", b.position + Vector2(52, 42), 8, Color("9fd8ff"), false, 150)
	else: m._text("다음 칸까지 %d점" % (step - into), b.position + Vector2(52, 42), 8, Color("9fb8d8"), false, 150)
static func tall_of(n: int) -> float: return TALL if n % 10 == 0 else ROW
static func top_of(n: int) -> float: return 0.0 if n == 0 else TALL + (n - 1) * ROW + ((n - 1) / 10) * (TALL - ROW)
func _rows(m, view: Rect2, S, lv: int, dt: float) -> void:
	var whole := top_of(Pass.TIERS) + TALL
	if aim: aim = false;list.area = view;list.content = whole;list.y = clampf(top_of(lv) - 58.0, 0.0, list.maximum())
	list.lay(view, whole, dt);var fc: int = m.ui_commands.size();var ft: int = m.text_items.size()
	for n in range(0, Pass.TIERS + 1):
		var row := Rect2(view.position.x, view.position.y + top_of(n) - list.offset(), view.size.x, tall_of(n) - 4.0);if row.end.y < view.position.y - 6.0 or row.position.y > view.end.y + 6.0: continue
		_row(m, n, row, S, lv, view)
	var cmds: Array = m.ui_commands.slice(fc);var txts: Array = m.text_items.slice(ft);m.ui_commands.resize(fc);m.text_items.resize(ft);m.ui_commands.append(["clip_group", view, cmds, txts]);list.bar(m, Color("24335c"))
func _row(m, n: int, row: Rect2, S, lv: int, view: Rect2) -> void:
	var t: float = m.ui_clock;var on: bool = n <= lv;var big := n % 10 == 0;var c := Vector2(row.position.x + 17, row.position.y + (row.size.y) * 0.5);var gold := Color("e2a63c")
	if n > 0: m._ui_rect(Rect2(c.x - 2, row.position.y - 4, 4, row.size.y * 0.5 + 4), gold if on else Color("cdb98e"))
	if n < Pass.TIERS: m._ui_rect(Rect2(c.x - 2, c.y, 4, row.size.y * 0.5 + 1), gold if n < lv else Color("cdb98e"))
	var R := 14.0 if big else 11.0;m._ui_circle(c, R + 1, Color("3a1c0a") if on else Color("a08a62"));m._ui_circle(c, R, gold if on else Color("e4d6b0"));m._ui_circle(c, R - 2.5, Color("fff3cf") if on else Color("efe5c8"))
	if n == lv and n > 0: var beat := fposmod(t * 0.7, 1.0);m._ui_arc(c, R + 2 + 7.0 * beat, 0, TAU, 24, Color(1.0, 0.82, 0.35, 0.8 * (1.0 - beat)), 1.5)
	if n > 0: m._text(str(n), c + Vector2(0, 4), 11 if big else 10, INK if on else Color("9a835f"), true, 28)
	else: m._ui_texture_rect(tex("res://art/guide64/pass.png"), Rect2(c - Vector2(9, 9), Vector2(18, 18)))
	if n > 0: _free(m, n, Rect2(row.position.x + 36, row.position.y, 71, row.size.y), S, on, view)
	else:      # 사자마자 고양이가 맡는 일
		var b := Rect2(row.position.x + 36, row.position.y, 71, row.size.y);_plank(m, b, true);m._text("고양이 조수", Vector2(b.get_center().x, b.position.y + 16), 10, Color("5a3208"), true, 68);m._ui_rect(Rect2(b.position + Vector2(8, 21), Vector2(55, 1)), Color("c99a3c"))
		for i in Pass.JOBS[0].size(): _job(m, S, Pass.KEYS[0][i], Pass.JOBS[0][i], b.position + Vector2(4 if S.bought() else 8, 36 + i * 15), Rect2(b.position + Vector2(2, 26 + i * 15), Vector2(67, 15)), view)
		m._ui_rect(Rect2(b.position + Vector2(8, 74), Vector2(55, 1)), Color("c99a3c"));m._text("사자마자" if not S.bought() else "오늘 %d번" % S.did_all(), Vector2(b.get_center().x, b.position.y + 87), 9, Color("8a5a1c"), true, 68);if S.bought(): m._text("대신했어요", Vector2(b.get_center().x, b.position.y + 97), 8, Color("8a5a1c"), true, 68)
	_gold(m, n, Rect2(row.position.x + 110, row.position.y, 120, row.size.y), big, S, view)
## 고양이가 맡는 일 한 줄. 산 뒤에는 앞의 네모를 눌러 맡기거나 쉬게 한다
func _job(m, S, key: String, words: String, p: Vector2, hit: Rect2, view: Rect2, size := 9) -> void:
	var x := p.x
	if S.bought():
		var on: bool = S.duty(key);var box := Rect2(p.x, p.y - 8, 9, 9);m._ui_rect(box, Color("5a3208"));m._ui_rect(box.grow(-1), Color("5fae54") if on else Color("fff6dc"))
		if on: for q in [[2, 4], [3, 5], [4, 6], [5, 4], [6, 3], [7, 2]]: m._ui_rect(Rect2(box.position + Vector2(q[0], q[1]), Vector2(1, 2)), Color.WHITE)
		x += 11.0;var a := hit.intersection(view);if a.has_area(): rects.duty.append([a, key])
	m._text(words, Vector2(x, p.y), size, Color("5a3208") if not S.bought() or S.duty(key) else Color("a5824e"), false, 60)
func _free(m, n: int, b: Rect2, S, on: bool, view: Rect2) -> void:
	var t: float = m.ui_clock;var what := Pass.free_of(n);var got: bool = n in S.claimed;var ready: bool = on and not got;var edge := Color("c9ae7a")
	if ready: edge = Color("e2a63c").lerp(Color("fff3b8"), 0.4 + 0.4 * sin(t * 5.0 + n))
	m._ui_rect(Rect2(b.position + Vector2(1, 2), b.size), Color(0.28, 0.15, 0.06, 0.20));m._ui_rect(b, edge);m._ui_rect(b.grow(-1), Color("fff8e2") if ready else (Color("e3d5b0") if got else Color("f6ebcd")));m._ui_rect(Rect2(b.position + Vector2(1, 1), Vector2(b.size.x - 2, 1)), Color(1, 1, 1, 0.8));m.ui_commands.append(["mark", b])
	var pic := icon_of(m, what);var size := 22.0;var c := Vector2(b.get_center().x, b.position.y + b.size.y * 0.5 - 6.0);var bob := roundf(sin(t * 4.0 + n) * 1.2) if ready else 0.0;var dim := Color(1, 1, 1, 0.45) if got else Color.WHITE
	m._ui_texture_rect(pic, Rect2((c - Vector2(size, size) * 0.5 + Vector2(0, bob)).round(), Vector2(size, size)), false, dim);m._text(name_of(what), Vector2(b.get_center().x, b.end.y - 5), 9, Color("a08a62") if got else INK, true, b.size.x - 4)
	if ready:
		var hit := b.intersection(view);if hit.has_area(): rects.claims.append([hit, n])
		m.desk.dot(m, b.position + Vector2(b.size.x - 4, 4))
	elif got:
		var age := t - float(got_t.get(n, -10.0));m.desk.stamp(m, "got", b.get_center() - Vector2(0, 3), age, -0.2, 0.72)
static func _plank(m, b: Rect2, big: bool) -> void:      # 금색 줄의 칸
	m._ui_rect(Rect2(b.position + Vector2(1, 2), b.size), Color(0.28, 0.15, 0.06, 0.22));m._ui_rect(b, Color("8a5a1c"));m._ui_rect(b.grow(-1), Color("f6cf72") if big else Color("fbe3a4"));m._ui_rect(Rect2(b.position + Vector2(1, 1), Vector2(b.size.x - 2, 1)), Color("fff6cf"));m._ui_rect(Rect2(b.position.x + 1, b.end.y - 3, b.size.x - 2, 2), Color("d8a23c") if big else Color("e6c06a"));m.ui_commands.append(["mark", b])
func _gold(m, n: int, b: Rect2, big: bool, S, view: Rect2) -> void:
	var what := Pass.gold_of(n);var t: float = m.ui_clock;var mine: bool = S.bought();var grown: bool = mine and n <= S.gold_level();var ready: bool = S.gold_open(n);var got: bool = mine and n in S.trial.c;_plank(m, b, big)
	var pet: bool = str(what.kind) in ["pet", "petup"];var ink := Color("5a3208") if not got else Color("a5824e");var pic := icon_of(m, what);var strip := Rect2(b.position, Vector2(b.size.x, 25.0 if big else b.size.y))
	if ready:
		var glow := Color("fff6cf").lerp(Color("ff9a3c"), 0.5 + 0.5 * sin(t * 5.0 + n));for e in [Rect2(strip.position, Vector2(strip.size.x, 1)), Rect2(strip.position, Vector2(1, strip.size.y)), Rect2(strip.position + Vector2(0, strip.size.y - 1), Vector2(strip.size.x, 1)), Rect2(strip.position + Vector2(strip.size.x - 1, 0), Vector2(1, strip.size.y))]: m._ui_rect(e, glow)
		var hit := strip.intersection(view);if hit.has_area(): rects.claims.append([hit, n, true])
	var bob := roundf(sin(t * 4.0 + n) * 1.2) if ready else 0.0;var dim := Color(1, 1, 1, 0.45) if got else Color.WHITE
	if not big:
		m._ui_texture_rect(pic, Rect2(b.position + Vector2(10, 9 + bob), Vector2(22, 22)), false, dim);m._text(name_of(what), Vector2(b.position.x + 38, b.get_center().y + 4), 10, ink, false, 62);if not mine: lock(m, Vector2(b.end.x - 16, b.position.y + 13))
	else:
		m._ui_texture_rect(pic, Rect2(b.position + Vector2(6, 3 + bob), Vector2(20, 20)), false, Color(0.20, 0.13, 0.10, 0.92) if pet else dim);if pet: m._text("?", b.position + Vector2(16, 17), 11, Color("ffe08a"), true, 14)
		m._text("금빛 SS 펫" if str(what.kind) == "petup" else name_of(what), b.position + Vector2(27, 17), 9, ink, false, 76);if not mine: lock(m, Vector2(b.end.x - 15, b.position.y + 5))
		elif grown and not Pass.gold_ready_made(n): m._text("준비 중", Vector2(b.end.x - 16, b.position.y + 16), 8, Color("8a5a1c"), true, 44)
		_rod(m, n / 10, b, S, mine, grown, view)
	if ready: m.desk.dot(m, strip.position + Vector2(strip.size.x - 4, 4))
	elif got: m.desk.stamp(m, "got", strip.position + Vector2(strip.size.x - 16, strip.size.y * 0.5), t - float(got_t.get(n + 100, -10.0)), -0.2, 0.52)
## 자라는 낚싯대 그림(136×136 도트를 68칸에). 오른쪽 글은 이름과 그 칸부터 고양이가 맡는 일. 자란 것은 눌러서 들 수 있다
func _rod(m, s: int, b: Rect2, S, mine: bool, grown: bool, view: Rect2) -> void:
	var t: float = m.ui_clock;var pit := Rect2(b.position + Vector2(4, 28), Vector2(70, 70));var held: bool = mine and S.look() == s
	m._ui_rect(pit, Color("5a3208") if not held else Color("fff3b8").lerp(Color("ff9a3c"), 0.5 + 0.5 * sin(t * 4.0)));m._ui_rect(pit.grow(-1), Color("3b4f8c"));m._ui_rect(Rect2(pit.position + Vector2(1, 46), Vector2(68, 23)), Color("2b3a6c"))
	m._ui_texture_rect(m.desk.sheet("glow"), pit.grow(-1), false, Color(1.0, 0.86, 0.5, (0.75 if grown or not mine else 0.25) + 0.2 * sin(t * 2.0 + s)));m._ui_texture_rect_region(m.desk.sheet("rods_pass"), pit.grow(-1), Rect2(136 * s, 0, 136, 136), Color.WHITE if grown or not mine else Color(0.46, 0.46, 0.58))
	if mine and not grown: m._text("%d칸" % (s * 10), pit.position + Vector2(55, 65), 9, Color("cfe0ff"), true, 30, true)
	if mine: var hit := pit.intersection(view);if hit.has_area(): rects.rods.append([hit, s])
	var x := b.position.x + 78.0;var y := b.position.y + 37.0;var soft := Color("8a5a1c");var ink := Color("5a3208");m._text("낚싯대" if not held else "든 것", Vector2(x, y), 8, soft if not held else Color("b8402c"), false, 40)
	for part in str(Pass.RODS[s]).split(" ", false, 1): y += 11.0;m._text(part, Vector2(x, y), 9, ink, false, 40)
	y = b.position.y + 73.0
	if s in [1, 2, 3, 4]:
		var words: PackedStringArray = str(Pass.JOBS[s][0]).split(" ", false, 1);if grown: _job(m, S, Pass.KEYS[s][0], "고양이", Vector2(x, y), Rect2(x - 2, y - 11, 42, 34), view, 8)
		else: m._text("고양이", Vector2(x, y), 8, soft, false, 40)
		for part in words: y += 11.0;m._text(part, Vector2(x, y), 9, ink, false, 40)
	else: for part in ["모습은", "평생"] if s == 0 else ["만선", "깃발도"]: y += 11.0;m._text(part, Vector2(x, y), 8, soft, false, 40)

# ── 누르기
func input_event(m, e: InputEvent) -> bool:
	if not opened: return false
	list.input(m, e, func(p): press(m, p));return true
func words(m, got: Dictionary) -> String:
	var out: Array = [];if got.get("pearl", 0) > 0: out.append("진주 +%d" % got.pearl)
	if got.get("frag", 0) > 0: out.append("펫 조각 +%d" % got.frag)
	if got.get("bait", 0) > 0: out.append("%s +%d" % [m.region_shop.BAIT_NAMES[Pass.bait_id(m)], got.bait])
	return " · ".join(out)
func _after(m, got: Dictionary, at: Vector2) -> void:
	floats.append({"t0": m.ui_clock, "pos": at, "text": words(m, got)});m.desk.react(m, "full" if m.season.level() >= Pass.TIERS else "buy");m.audio_feedback.sound(m, "ui_stamp", -7.0);m.buzz([35])
func press(m, p: Vector2) -> void:
	if rects.get("close", Rect2()).has_point(p): m.play("ui");opened = false;list.shown = false;return
	if m.desk.press(m, p): return
	for c in rects.get("claims", []):
		if not c[0].has_point(p): continue
		var gold: bool = c.size() > 2;var old: int = m.pearl;var got: Dictionary = m.season.claim(m, [c[1]]) if not gold else m.season.claim_gold(m, [c[1]])
		if got.has("failed"): m.show_toast("저장하지 못했어요. 다시 눌러 주세요");return
		if got.is_empty(): return
		got_t[c[1] + (100 if gold else 0)] = m.ui_clock;if got.pearl > 0: m.spend_fx.gain(m, "pearl", got.pearl, old, m.pearl, c[0])
		_after(m, got, c[0].get_center() - Vector2(-20, 16));return
	if rects.get("all", Rect2()).has_point(p) and m.season.waiting() > 0:
		var old: int = m.pearl;var tiers: Array = m.season.ready();var golds: Array = m.season.gold_waiting();var got: Dictionary = m.season.claim(m, tiers, true);var more: Dictionary = m.season.claim_gold(m, golds) if not got.has("failed") else {}
		if got.has("failed") or more.has("failed"): m.show_toast("저장하지 못했어요. 다시 눌러 주세요");return
		for k in more: got[k] = int(got.get(k, 0)) + int(more[k])
		if got.is_empty(): return
		for i in tiers.size(): got_t[tiers[i]] = m.ui_clock + minf(i, 8) * 0.06
		for i in golds.size(): got_t[golds[i] + 100] = m.ui_clock + minf(i, 8) * 0.06
		if got.pearl > 0: m.spend_fx.gain(m, "pearl", got.pearl, old, m.pearl, rects.all)
		_after(m, got, rects.all.get_center() - Vector2(-54, 24));return
	if m.season.bought(): _own(m, p);return
	var gold := Rect2(rects.panel.position.x + 120, rects.panel.position.y + 128, 122, rects.panel.size.y - 172)
	if rects.get("gold", Rect2()).has_point(p) or gold.has_point(p): locked(m)
## 산 뒤에 누르는 것: 맡길 일 고르기, 들 낚싯대 고르기, 시험 삼아 10칸 올리기
func _own(m, p: Vector2) -> void:
	var S = m.season;var was: Dictionary = S.serialize();var words := ""
	if rects.gold.has_point(p) and S.gold_level() < Pass.TIERS: S.try_up();aim_gold(S);words = "%s 낚싯대로 자랐어요!" % Pass.RODS[S.stage()];m.desk.react(m, "full" if S.stage() == 5 else "buy")
	for q in rects.duty: if words == "" and q[0].has_point(p): S.switch(q[1]);words = "고양이가 다시 맡을게요" if S.duty(q[1]) else "이 일은 직접 할게요"
	for q in rects.rods: if words == "" and q[0].has_point(p):
		if q[1] <= S.stage(): S.trial.look = q[1];words = "%s 낚싯대를 들었어요" % Pass.RODS[q[1]]
		else: m.play("ui");floats.append({"t0": m.ui_clock, "pos": p, "text": "%d칸이 되면 자라요" % (q[1] * 10)});return
	if words == "": return
	if not m._save_game(): S.restore(was);m.show_toast("저장하지 못했어요. 다시 눌러 주세요");return
	m.audio_feedback.sound(m, "ui_pin", -7.0, 1.1);floats.append({"t0": m.ui_clock, "pos": p - Vector2(0, 12), "text": words})
func aim_gold(S) -> void: S.trial.look = -1;list.y = clampf(top_of(S.gold_level() / 10 * 10) - 30.0, 0.0, list.maximum())
func locked(m) -> void: m.play("ui");m.desk.talk(m, "lock");m.show_toast(WHEN, Color("ffe08a"))
