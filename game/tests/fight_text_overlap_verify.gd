extends SceneTree
# 겨루는 동안 뜨는 글이 서로, 또는 장력 게이지와 겹치지 않는지 모든 몸짓·단계·물고기 크기로 본다
const MOVES := preload("res://addons/reservoir/moves.gd")
var failures: Array = []
var frames := 0
var m
func _init() -> void: _go.call_deferred()
## 화면에 놓인 글 상자. 그림자로 겹쳐 그린 같은 글은 하나로 센다
func boxes() -> Array:
	var out: Array = []
	for it in m.text_items:
		var f: Font = it[0];var px: int = it[5];var sc: float = it[7];var wide: float = f.get_string_size(it[2], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * sc
		if it[6].a < 0.15 or it[2] == "": continue
		var left: float = it[1].x + (float(it[4]) * sc - wide) * 0.5 if it[3] == HORIZONTAL_ALIGNMENT_CENTER else it[1].x
		var r := Rect2(left, it[1].y - f.get_ascent(px) * sc * 0.78, wide, f.get_ascent(px) * sc * 0.78)
		if out.any(func(o): return o[0] == it[2] and o[1].position.distance_to(r.position) < 2.0): continue
		out.append([it[2], r])
	return out
func look(tag: String) -> void:
	frames += 1;m.queue_redraw();await process_frame
	if m.S.get("phase", "") != "fight" or not m.S.has("tensionHud"): return
	var lift := Vector2(0, m.oy);var plate: Rect2 = m.fight_telegraph.icon_bounds;var word: String = m.fight_telegraph.word(m);var all: Array = boxes().filter(func(b): return b[0] != word)
	all.append(["게이지", Rect2(m.S.tensionHud + lift, Vector2(44, 15))])
	if plate.size.x > 0.0: all.append(["안내판", Rect2(plate.position + lift, plate.size)])
	if m.S.beh == "storm" and int(m.S.stormCombo) >= 2: var n: Vector2 = m.rhythm.num_pos(m) + lift;var wide: float = 18.0 * str(m.S.stormCombo).length();all.append(["연타 횟수", Rect2(n - Vector2(wide * 0.5, 0), Vector2(wide, 36))])
	for c in m.ui_commands: if c[0] == "style" and c[2].size.x == 242.0: all.append(["알림 칸", c[2]]);all = all.filter(func(b): return b[0] != m._ui_wrap(m.toast_txt, 12, 210, 2))
	for one in all:
		if one[1].position.x < -1.0 or one[1].end.x > 271.0:
			var note := "%s: '%s' 화면 밖" % [tag, one[0]]
			if note not in failures: failures.append(note)
	for i in all.size():
		for j in i:
			if all[i][0].length() == 1 and all[j][0].length() == 1: continue      # 출현 글자는 한 글자씩 겹쳐 그린다
			var hit: Rect2 = all[i][1].intersection(all[j][1])
			if hit.size.x > 1.0 and hit.size.y > 1.0:
				var note := "%s: '%s' ↔ '%s'" % [tag, all[j][0], all[i][0]]
				if note not in failures: failures.append(note)
func play() -> void:
	var w: String = m.moves.want(m.S);var b: String = m.S.beh;m.S.dist = clampf(m.S.dist, 10, 90);m.S.slack = 0.0;m.S.tension = clampf(m.S.tension, 12, 74)
	var hold: bool = w == "hold" or (m.moves.is_warning(b) and b in ["tell", "nose", "rise"] and m.S.bt > 0.17)
	if b == "sulk": hold = fmod(m.clock, 0.42) < 0.2
	if b in ["tired", "storm"]: hold = fmod(m.clock, 0.2) < 0.1
	if b == "gather": hold = m.S.gaT < m.moves.gather_end(m.S)
	var press: bool = hold and not m.holding
	if b == "shake" and not m.S.shDone and m.S.shT > 0.34: m.moves.on_press(m, true, Vector2(40 if m.S.shSide < 0 else 230, 400))
	if b == "hop" and absf(m.moves.hop_gap(m.S, m.S.hopT)) < 0.06: m.moves.on_press(m, true, Vector2(135, 400))
	if b == "sand" and int(m.S.saTap) == 0 and m.S.saT > m.S.saAt + 0.2: m.moves.on_press(m, true, Vector2(135, 400))
	if b == "beat" and m.rhythm.current(m) >= 0 and m.rhythm.elapsed(m) >= m.rhythm.target(m, m.rhythm.current(m)): m.rhythm.on_press(m, true)
	if press: m.moves.on_press(m, true, Vector2(135, 400));m.fight_telegraph.on_press(m, true);m.rhythm.on_press(m, true)
	if m.S.landUntil > m.clock and not m.S.jumpUsed and m.S.landUntil - m.clock < 0.36: m.press(Vector2(135, 400))
	m.holding = hold
func _go() -> void:
	seed(3);root.size = Vector2i(270, 660)
	var app = load("res://tests/valley_native_root.gd").new();root.add_child(app);await app._start()
	m = app.box.get_child(0).get_child(0);m.set_process(false);m.development_preview = true;m.title_open = false;m.title_screen.root.hide();m.TUT.done = true;m.TUT.erase("tour");m.TUT.seen = m.BOOK_KEYS.duplicate();m.TUT.tiers = {};m.SET.vib = false
	for fish in [[3, 0, 0], [8, 1, 1], [50, 2, 2], [85, 3, 4], [112, 4, 5]]:      # 작은 것부터 큰 것까지
		for key in MOVES.UNLOCK:
			for tier in [1, 3]:
				m._switch_scene("fish");m.active_region = fish[2];m.rod_lv = fish[2];m._layout();m.bg_node.show();m.S = {"sp": fish[0], "star": 2, "grade": fish[1], "lf": 1.0, "judge": "GREAT", "tutFish": false};m.S.len = 40.0;m.start_fight();m.reveal_t = 0
				m.S.dist = [20.0, 55.0, 85.0].pick_random();m.S.mo = 2;m.S.encounter_at = m.clock - 0.65
				for i in 14: play();m._process(1.0 / 20)      # 물고기가 한 번 헤엄친 뒤 첫 몸짓이 온다
				m.moves.begin(m, key);m.S.tier = tier;if not MOVES.WARN.has(key): m.moves.act(m, key)
				m.show_toast("%s %d단계!" % [MOVES.NAMES[key], tier], Color("ffd166"), tier == 3)
				var t := 0.0
				while t < 3.4 and m.S.get("phase", "") == "fight":
					m.lesson_open = false;play();m._process(1.0 / 20);t += 1.0 / 20;await look("%s %d단계 물고기%d" % [MOVES.NAMES[key], tier, fish[0]])
	if frames < 9000: failures.append("본 장면이 모자란다 %d" % frames)
	print("FIGHT_TEXT_OVERLAP frames=", frames, " failures=", failures);quit(1 if failures else 0)
