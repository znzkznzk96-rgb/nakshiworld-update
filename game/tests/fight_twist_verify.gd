extends SceneTree
# 겨루는 도중의 뜻밖의 일 일곱 가지(v2.36): 여섯 낚시터에서 끝까지 돌고, 끝나거나 끊겨도 시간과 화면이 제자리로 오는지
var failures: Array = []
var m
func _init() -> void: _go.call_deferred()
func check(ok: bool, what: String) -> void: if not ok: failures.append(what)
func normal(tag: String) -> void:
	check(m.twist.kind == "" and is_equal_approx(Engine.time_scale, 1.0) and root.global_canvas_transform == Transform2D.IDENTITY and m.motion.pace == 1.0, "%s: 시간이나 화면이 제자리로 오지 않았다 (%s, %s)" % [tag, Engine.time_scale, root.global_canvas_transform])
func begin(kind: String, region: int, star: int, grade: int) -> void:
	m._switch_scene("fish");m.active_region = region;m._layout();m.bg_node.show();m.S = {"phase": "idle"};m.start_wait();var list: Array = m.CATALOG.by_star(region, star);m.S.merge({"sp": list[randi() % list.size()], "star": star, "grade": grade, "lf": 1.0, "judge": "GREAT"}, true);m.S.len = 40.0;m.twist.force = kind;m.start_fight();m.reveal_t = 0.0;m.S.encounter_at = -99.0
	for i in 200:
		if m.twist.kind != "": break
		m.S.merge({"beh": "swim", "bt": 1.0, "tension": 30.0, "dist": 30.0, "slack": 0.0, "spike": 0.0, "spikeWarn": 0.0, "landUntil": 0.0}, true);m.lesson_open = false;await step()
	check(m.twist.kind == kind, "%s %d번: 시작하지 않았다" % [kind, region + 1])
func step() -> void: m._process(1.0 / 30 * Engine.time_scale);m.queue_redraw();await process_frame
func _go() -> void:
	seed(9);root.size = Vector2i(270, 660)
	var app = load("res://tests/valley_native_root.gd").new();root.add_child(app);await app._start()
	m = app.box.get_child(0).get_child(0);m.set_process(false);m.development_preview = true;m.title_open = false;m.title_screen.root.hide();m.TUT.done = true;m.TUT.erase("tour");m.TUT.seen = m.BOOK_KEYS.duplicate();m.SET.vib = false;m.SET.sfx = 0;m.SET.music = 0
	# 검사와 PC에서는 저절로 나오지 않는다
	for i in 60: m.S = {"sp": 1, "star": 0, "grade": 0, "lf": 1.0, "judge": "GREAT", "len": 20.0};m.start_fight();check(m.twist.plan == "", "저절로 정해졌다")
	for kind in m.twist.NAME:
		for region in 6:
			await begin(kind, region, 1, 1);var tag := "%s %d번" % [kind, region + 1];var n := 0;var was: Dictionary = {"sp": m.S.sp, "star": m.S.star, "grade": m.S.grade};var least := 1.0
			while m.twist.kind != "" and n < 400: n += 1;least = minf(least, Engine.time_scale);await step()
			check(n < 400, tag + ": 끝나지 않는다");check(least < 0.6, tag + ": 느려지지 않았다");normal(tag);check(m.S.phase == "fight" and m.S.bt > 0.5 and m.S.tension <= 40.0, tag + ": 숨 돌릴 틈이 없다")
			match kind:
				"gulp": check(m.S.star > was.star and m.S.star <= 3 and m.S.grade > was.grade and m.CATALOG.by_star(region, int(m.S.star)).has(int(m.S.sp)), tag + ": 더 좋은 물고기가 아니다 %s" % [m.S.star])
				"awaken": check(m.S.grade == was.grade + 1 and m.S.sp == was.sp, tag + ": 등급이 오르지 않았다")
				"giant": check(m.S.hypno > 2.0, tag + ": 얼어붙지 않았다")
				"paw": check(m.S.dist > 45.0, tag + ": 띄워 주지 않았다")
			var gold: int = m.gold;var pearl: int = m.pearl;var pouch: int = m.expedition.data.pouches;m.S.dist = 140.0;m.S.tension = 10.0
			for i in 5: await step()
			check(m.S.phase == "catch", tag + ": 잡히지 않는다 " + str(m.S.phase))
			if kind in ["double", "treasure", "gold"]: check(m.S.extras.filter(func(e): return e[1].begins_with({"double": "쌍걸이", "treasure": "보물상자", "gold": "황금 물고기"}[kind])).size() == 1 and (m.gold > gold or m.pearl > pearl or m.expedition.data.pouches > pouch), tag + ": 덤이 없다")
			for i in 130: await step()
	# 도중에 끊기는 일들
	for how in ["설정", "장면", "앱"]:
		for at in [0.5, 1.5]:
			await begin("gulp", 0, 0, 0);var n := 0
			while m.twist.t < at and n < 200: n += 1;await step()
			match how:
				"설정": m.settings_open = true
				"장면": m._switch_scene("village")
				"앱": m.twist.beat_ms -= 900
			await step();normal("%s %.1f초" % [how, at]);m.settings_open = false;check(int(m.S.get("star", 9)) >= 1 or how == "장면", how + ": 삼키던 물고기가 사라졌다")
	print("FIGHT_TWIST_VERIFY failures=", failures);m.twist.force = "";m.audio_feedback.dispose();quit(1 if failures else 0)
