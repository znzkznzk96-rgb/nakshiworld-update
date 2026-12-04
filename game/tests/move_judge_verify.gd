extends SceneTree
var fails: Array = []
func check(c: bool, msg: String) -> void:
	if not c: fails.append(msg)
func _initialize() -> void: call_deferred("run")
func fresh(m, region: int) -> void:
	m.active_region = region;m.start_wait();m.S.sp = region * 20 + 3;m.S.star = 2;m.S.grade = 2;m.start_fight()
	m.S.tut = false;m.S.dist = 40.0;m.S.tension = 20.0;m.S.beh = "swim";m.S.bt = 1.0;m.S.stunT = 0.0
func run() -> void:
	var m = load("res://main.gd").new();m.SET.sfx = 0;m.SET.music = 0;root.add_child(m);await process_frame;m.set_process(false)
	m.title_open = false;m.TUT.done = true;m.TUT.seen = m.BOOK_KEYS.duplicate()
	check(m.move_judge_tier(1.0) == 2 and m.move_judge_tier(0.7) == 2 and m.move_judge_tier(0.5) == 1 and m.move_judge_tier(0.35) == 1 and m.move_judge_tier(0.2) == 0, "tier thresholds")
	fresh(m, 3)
	m.S.progress_bonus_factor = 1.0;var d0: float = m.S.dist
	m.move_judge(0, "landing");check(is_equal_approx(m.S.dist - d0, 6.0) and m.judge_txt == "GREAT" and m.S.stunT == 0.0, "GREAT no stun")
	fresh(m, 3);m.S.progress_bonus_factor = 1.0;d0 = m.S.dist
	m.move_judge(1, "skim");check(is_equal_approx(m.S.dist - d0, 6.0) and m.judge_txt == "PERFECT" and m.S.stunT == 1.2 and m.S.beh == "rest" and m.S.bt >= 1.2, "PERFECT stun 1.2")
	fresh(m, 3);m.S.progress_bonus_factor = 1.0;d0 = m.S.dist
	m.move_judge(2, "landing");check(is_equal_approx(m.S.dist - d0, 12.0) and m.judge_txt == "EXCELLENT" and m.S.stunT == 2.0 and m.S.beh == "rest" and m.S.bt >= 2.0, "EXCELLENT stun 2")
	# 스턴은 시간이 지나면 풀리고, 몸짓이 끝나야만 다음 몸짓이 나온다
	for i in 130: m.S.bt = maxf(m.S.bt, 0.5);m.update_fight(1.0 / 60.0)
	check(m.S.stunT == 0.0, "stun expires")
	# 최소 간격: 4·5번은 몸짓 직후 반드시 swim 휴식, 1~3번은 영향 없음
	for region in [2, 3, 4]:
		var gaps: int = 0;var runs: int = 0
		for trial in 60:
			fresh(m, region);m.S.beh = "run";m.S.bt = 0.0;m.S.needGap = true
			m.next_behavior();runs += 1
			if m.S.beh == "swim" and m.S.bt >= m.MOVE_GAP_MIN[region] - 0.001: gaps += 1
		if region >= 3: check(gaps == runs, "gap enforced region %d (%d/%d)" % [region, gaps, runs])
		else: check(gaps < runs, "no forced gap region %d" % region)
	fresh(m, 4);m.S.needGap = false;m.next_behavior();check(m.S.get("needGap", false) == (m.S.beh in m.ACTION_BEH), "needGap follows action")
	print("MOVE_JUDGE_VERIFY failures=", fails)
	m.audio_feedback.dispose();m.queue_free();await process_frame;quit()
