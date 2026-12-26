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
	# 몸짓과 몸짓 사이에는 어느 낚시터든 빈틈과 대기가 있다
	for region in 6:
		for trial in 20:
			fresh(m, region);m.S.beh = "run";m.S.bt = 0.0;m.S.chain = false;m.S.mo = 0;m.moves.finish(m)
			check(m.S.beh == "rest" and m.S.bt >= 0.85, "opening after action %d" % region);m.moves.finish(m)
			check(m.S.beh in ["swim", "rest"] and m.S.bt >= 0.45, "idle before next move %d" % region)
	print("MOVE_JUDGE_VERIFY failures=", fails)
	m.audio_feedback.dispose();m.queue_free();await process_frame;quit()
