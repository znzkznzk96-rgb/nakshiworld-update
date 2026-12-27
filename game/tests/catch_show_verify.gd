extends SceneTree
# 잡은 뒤 연출: 등급 5 × 크기 7 × 별 5와 120종 모두를 시간마다 그려 보고, 글씨가 화면을 벗어나지 않는지, 단추가 제자리에 있는지, 수치를 건드리지 않는지 본다
var failures: Array = []
func check(ok: bool, label: String) -> void:
	if not ok and label not in failures: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func wide(it: Array) -> float: return (it[0] as Font).get_string_size(str(it[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, it[5]).x * float(it[7])
func inside(m, where: String) -> void:
	for it in m.text_items:
		if it[6].a < 0.05: continue
		check(it[1].x >= -m.ox - 1.0 and it[1].x + wide(it) <= 270.0 + m.ox + 1.0, "text leaves the screen: %s in %s" % [it[2], where])
func run() -> void:
	var m = load("res://main.gd").new();m.SET.sfx = 0;m.SET.music = 0;root.add_child(m);await process_frame
	m.set_process(false);m.development_preview = true;m.title_open = false;m.TUT.done = true;m.scene = "fish"
	var show = m.catch_show;var measure = show.MEASURE;var card = show.CARD;var names := ["land", "wave", "chest", "plume"]
	for n in names: check(show.STAGE.tex(n) != null and show.STAGE.count(n) > 0, "art %s" % n)
	for n in ["slap_m", "gate", "stamp", "wash", "plate", "star", "ribbon", "plop", "thunder"]: check(m.audio_feedback.streams.has("cs_" + n), "sound %s" % n)
	var before := [m.gold, m.pearl, m.bag.size(), m.souls];var turn := 0
	for sp in 120:
		var tier := sp % 7;var grade := (sp / 7) % 5;var star := 4 if sp % 20 == 19 else sp % 4;var lf: float = m.TIER_MIN[tier] + 0.02 if tier > 0 else 0.6;var many := sp % 3
		m.S = {"phase": "catch", "ok": true, "sp": sp, "star": star, "grade": grade, "lf": lf, "len": m.FISH_LEN[sp] * lf, "weight": m.W_BASE[star] * pow(lf, 3) * m.W_GRADE[grade], "persona": "느긋함", "judge": "PERFECT", "newRec": sp % 2 == 0, "prevRec": m.FISH_LEN[sp] * (0.8 if sp % 2 == 0 else 2.0), "rank": ["S", "A", "B", "C", ""][sp % 5], "rankGold": 12345678, "chest": many == 1, "extras": [] if many == 0 else [["coin_s", "보물상자 +1.2만", Color.WHITE], ["pearl_s", "균열을 넘어온 물고기 +2", Color.WHITE], ["coin_s", "신전의 축복 +300", Color.WHITE]], "netEnd": 2.68, "t": 2.68}
		m.S.catchEnd = m.S.netEnd + measure.span(m);show.begin(m);show.first = many == 2;m.rooms.active = sp % 11 == 10;turn += 1
		var where := "sp%d g%d t%d" % [sp, grade, tier]
		check(m.S.catchEnd - m.S.netEnd >= measure.RUN[tier][1] + 0.5, "time to read the number " + where)
		for t in [0.0, 0.2, 0.3, 0.55, 0.9, 1.3, measure.span(m) - 0.02]:
			m.S.t = m.S.netEnd + t;m.text_items = [];m.ui_commands = [];show.draw_measure(m);inside(m, where)
			if t > 1.0: check(m.text_items.any(func(it): return str(it[2]).ends_with("cm")), "length on the board " + where)
			await process_frame
		check(m.text_items.any(func(it): return str(it[2]) == "%.1fcm" % m.S.len), "the full length shows at the end " + where)
		m.S.phase = "result"
		var intro: float = card.intro(m)
		for t in [0.0, 0.1, 0.25, 0.6, 1.0, 1.5, intro + 0.35, intro + 0.9, intro + 1.2, intro + 2.4]:
			m.result_t = t;m.text_items = [];m.ui_commands = [];m.ui_rects = {};show.draw_card(m);inside(m, where);await process_frame
		check(m.text_items.any(func(it): return str(it[2]) == m.FISH_NAME[sp]) and m.text_items.any(func(it): return str(it[2]) == "%.1fcm" % m.S.len), "name and length on the card " + where)
		if not m.rooms.active:
			var keep: Rect2 = m.ui_rects.get("keep", Rect2());var rel: Rect2 = m.ui_rects.get("rel", Rect2());var low: float = maxf(m.uw_bot + m.oy + 29.0, m.get_viewport_rect().size.y - 108.0 - m.bot_pad) + 40.0
			check(keep.size.y >= 32.0 and rel.size.y >= 32.0 and not keep.intersects(rel), "two buttons " + where);check(keep.position.y >= m.result_rect.end.y - 4.0 and keep.end.y <= low, "buttons between the card and the slots " + where)
			check(m.result_rect.position.y >= m.top_y + 60.0, "card below the top bar " + where)
	check([m.gold, m.pearl, m.bag.size(), m.souls] == before, "drawing never changes what the player owns")
	# 평범한 물고기는 전보다 길어지지 않는다
	m.S.lf = 1.0;m.S.newRec = false;m.S.chest = false;m.S.grade = 0;m.S.star = 0;m.S.sp = 1;check(is_equal_approx(measure.span(m), 1.9) and card.intro(m) == 0.0, "a normal catch keeps its old length")
	# 고른 뒤의 장면은 다음 낚시를 막지 않는다
	m.rooms.active = false
	for kind in ["keep", "shoulder", "release"]:
		m.S.phase = "result";show.draw_card(m);await process_frame;show.after(m, kind);check(show.past.get("kind", "") == kind, "after " + kind);var was = m.S;m.S = {"phase": "idle"}
		for i in 40: m.ui_clock += 0.05;m.text_items = [];m.ui_commands = [];show.draw_after(m);await process_frame;check(m.S.phase == "idle", "after never changes the phase")
		check(show.past.is_empty() and not show.stage.visible, "after ends by itself " + kind);m.S = was
	m.S.phase = "result";show.draw_card(m);show.after(m, "keep");m.S = {"phase": "idle"};m.scene = "village";show.draw_after(m);check(show.past.is_empty(), "leaving the spot ends it")
	m.audio_feedback.dispose();m.queue_free();await process_frame
	print("CATCH_SHOW_VERIFY failures=", failures);quit(0 if failures.is_empty() else 1)
