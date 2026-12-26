extends SceneTree
# 겨루는 동안 물고기와 낚시꾼이 제자리에서 앞뒤로 떨지 않고, 물고기는 머리 쪽으로 헤엄친다
var failures: Array = []
func check(ok: bool, label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func turns(a: Array) -> int:   # 1칸 넘게 움직이다가 되돌아간 횟수
	var n := 0;var way := 0.0;var from: float = a[0]
	for v in a:
		if absf(v - from) < 1.0: continue
		var w := signf(v - from)
		if way != 0.0 and w != way: n += 1
		way = w;from = v
	return n
func start(m) -> void:
	seed(3);m.start_wait();m.S.sp = 0;m.S.star = 0;m.S.grade = 0;m.S.lf = 1.0;m.S.size = 0;m.S.judge = "GREAT";m.S.len = 20.0;m.start_fight()
func run() -> void:
	var m = load("res://main.gd").new();m.SET.sfx = 0;m.SET.music = 0;m.title_open = false;root.add_child(m);await process_frame
	m.set_process(false);m.development_preview = true;m.TUT.done = true;m.lesson_open = false;m.active_region = 0;m._layout();m._switch_scene("fish");m.trans = {}
	for b in ["swim", "rest", "sulk", "tell", "run", "charge"]:
		start(m)
		var xs: Array = [];var ahead := 0.0;var back := 0.0;var flip_at: Array = [];var head := 0.0;var px := 0.0
		for i in 420:
			m.S.beh = b if i >= 180 else "swim";m.S.bt = 99.0;m.S.dist = 46.0;m.S.tension = 0.0;m.S.slack = 0.0;m.holding = false
			m._process(1.0 / 60.0);m.queue_redraw();await process_frame
			if i < 180: px = m.S.lastF.p.x;continue
			var x: float = m.S.lastF.p.x;var h := signf(m.fish_mouth.x - x)
			if signf(x - px) == h: ahead += absf(x - px)
			else: back += absf(x - px)
			if head != 0.0 and h != head: flip_at.append(i / 60.0)
			head = h;px = x;xs.append(x)
		if b in ["swim", "rest", "sulk"]: check(xs.max() - xs.min() < 1.0, "%s 제자리에서 앞뒤로 미끄러지지 않음 %.1f" % [b, xs.max() - xs.min()])
		check(turns(xs) <= (4 if b == "run" else 0), "%s 앞뒤로 떨지 않음 %d" % [b, turns(xs)])
		if b in ["run", "charge"]: check(ahead > back * 4.0, "%s 머리 쪽으로 헤엄 %.0f:%.0f" % [b, ahead, back])
		for k in range(1, flip_at.size()): check(flip_at[k] - flip_at[k - 1] > 0.6, "%s 금방 다시 뒤집히지 않음" % b)
	# 몸짓을 하는 동안 그림이 눌려 줄어들지 않는다: 보이는 몸길이가 제 길이에서 크게 모자라지 않아야 한다
	m.TUT.seen = m.BOOK_KEYS.duplicate();m.TUT.tiers = {}
	for fish in [[0, 0], [8, 0], [50, 2], [65, 3], [85, 4], [112, 5]]:
		var low := 1.0;var where := "";var sum := 0.0;var count := 0
		for key in m.moves.UNLOCK:
			start(m);m.S.sp = fish[0];m.S.F = 0.0;m.S.combo = [];m.moves.begin(m, key);var length := 0.0
			for i in 170:
				m.lesson_open = false;m.S.dist = 30.0;m.S.tension = 40.0;m.S.slack = 0.0;m.S.combo = [];m.holding = m.moves.want(m.S) == "hold";m._process(1.0 / 60.0);m.queue_redraw();await process_frame
				if m.S.get("phase", "") != "fight": break
				if not m.motion.rig.shape.has("L"): continue
				length = m.motion.rig.shape.L;var see: float = m.motion.rig.shown(m.motion.rig.bones(Vector2.ZERO, length, m.motion.rig.shape.hw), length);sum += see;count += 1
				if see < low: low = see;where = key
		print("  물고기 %d 보이는 몸길이: 가장 짧을 때 %.2f (%s) 평균 %.2f · %d장면" % [fish[0], low, where, sum / maxi(1, count), count])
		check(count > 1500 and low > 0.66 and sum / maxi(1, count) > 0.88, "물고기 %d 몸이 눌려 보이지 않음 %.2f %s" % [fish[0], low, where])
	for rate in [0.0, 1.0, 4.0]:   # 계속 누르기, 1초에 한 번, 네 번
		start(m);var body: Array = []
		for i in 360:
			m.holding = rate == 0.0 or fmod(i / 60.0 * rate, 1.0) < 0.5;m.S.beh = "swim";m.S.bt = 99.0;m.S.dist = 30.0;m.S.tension = 60.0 if m.holding else 40.0;m.S.slack = 0.0
			m._process(1.0 / 60.0);m.queue_redraw();await process_frame
			if i > 150: body.append(rad_to_deg(m.angler_scene.upper.get_rotation()))
		check(body.max() - body.min() < 2.5, "1초에 %.0f번 눌러도 몸이 앞뒤로 까딱이지 않음 %.1f도" % [rate, body.max() - body.min()])
	m.audio_feedback.dispose();m.queue_free();await process_frame
	print("FIGHT_MOTION_VERIFY failures=", failures);quit(0 if failures.is_empty() else 1)
