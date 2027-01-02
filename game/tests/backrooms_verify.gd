extends SceneTree
# 백룸 낚시: 입장 조건, 층·불·문 게이지, 층 주인과 안전지대, 능력치, 저장, 바깥 낚시터에 영향 없음
var failures: Array = []
func check(ok: bool, what: String) -> void:
	if not ok: failures.append(what)
func _initialize(): call_deferred("run")
func fight_result(m, caught: bool, star := 2, grade := 0, owner := false) -> void:
	m.S = {"phase": "wait", "sp": 5, "star": star, "grade": grade, "lf": 1.0, "judge": "GREAT", "size": 1, "len": 12.0, "owner": owner, "persona": "느긋함"}
	m.start_fight();m.S.tut = false
	if caught: m.start_catch();m.show_result(true);m._after_choice()
	else:
		m.fail("시험", "snap");m.S = {"phase": "idle"};m.rooms.proceed(m)
func finish_trans(m) -> void:
	if not m.trans.is_empty(): m._switch_scene(m.trans.to);m.trans = {}
func run() -> void:
	var m = load("res://main.gd").new();m.SET.sfx = 0;m.SET.music = 0;m.SET.vib = false;root.add_child(m);await process_frame;await process_frame
	m.set_process(false);m.title_open = false;m.TUT.done = true;m.TUT.seen = m.BOOK_KEYS.duplicate();m.SET.fight_hints = 9
	var r = m.rooms
	# 입장 조건
	m.DEX = {};m.scene = "spots";m.spots.draw(m, 660.0)
	check(m.spots.count == 6 and not r.unlocked(m), "주인을 잡기 전에는 카드가 6장")
	m.DEX[m.fish_key(119)] = [0];m.spots.draw(m, 660.0)
	check(m.spots.count == 7, "우주 바다 주인을 잡으면 7번째 카드")
	for i in 9: m.spots.change(1)
	check(m.spots.index == 6, "맨 끝 카드까지 이동")
	m.region_shop.unlocked = [0, 1, 2, 3, 4, 5];m.active_region = 2;m._layout()
	m.spots.scroll = 6.0;m.spots.draw(m, 660.0);m.spots.press(m, m.spots.rects.enter.get_center())
	check(r.opened and not r.active, "카드를 누르면 준비 창")
	# 능력치
	m.ui_commands = [];m.text_items = [];r.ui.draw_panel(m, r)
	m.gold = 100;r.ui.press_panel(m, r, r.ui.rects.pull.get_center());check(r.stats.pull == 0 and m.gold == 100 and r.notice != "", "비늘이 모자라면 못 산다")
	m.gold = 500000000;r.ui.press_panel(m, r, r.ui.rects.pull.get_center());check(r.stats.pull == 1 and m.gold == 350000000, "힘 1단계 1.5억")
	check(r.price("pull") == 161000000 and r.price("hook") == 200000000, "다음 값")
	r.stats.hook = 20;m.gold = 900000000000;check(not r.buy(m, "hook"), "챔질은 20단계까지")
	r.stats = {"pull": 0, "line": 0, "hook": 0, "luck": 0}
	# 입장
	r.ui.press_panel(m, r, r.ui.rects.go.get_center());check(r.active and m.active_region == 5 and m.trans.to == "fish", "내려가기")
	check(r.saved_region(m) == 2, "저장에는 원래 낚시터가 남는다")
	finish_trans(m);m.environment.show_scene(true);check(m.environment.rooms.root.visible and not m.environment.space.root.visible, "백룸 배경만 보인다")
	# 어장 재고·미끼를 쓰지 않는다
	m.pond_stock = 0.0;m.bait = 5;m.region_shop.selected_bait = 0;m.equipment.rod_equipped = true;m.S = {"phase": "idle"};m.start_cast()
	check(m.S.phase == "cast" and m.pond_stock == 0.0, "재고 없이 던진다")
	var stars := [0, 0, 0, 0, 0]
	for i in 400: m.S = {"phase": "cast"};m.start_wait();stars[int(m.S.star)] += 1;check(int(m.S.sp) < 20, "1층은 저수지 물고기")
	check(m.bait == 5 and stars[3] > 20 and stars[3] < 90 and stars[4] == 0, "미끼를 안 쓰고 별 비율 %s" % str(stars))
	# 문 게이지와 층
	var gold0: int = m.gold;var pearl0: int = m.pearl;var bag0: int = m.bag.size()
	fight_result(m, true, 2);check(r.gauge == 30.0 and r.floor_now == 1 and m.trans.is_empty(), "★3은 30점")
	fight_result(m, true, 3, 2);check(r.floor_now == 2 and r.gauge == 0.0 and r.best == 1 and m.trans.get("to", "") == "fish", "100점이면 다음 층")
	check(int(r.shown().floor) == 1, "넘어가기 전에는 방금 층을 보여 준다")
	finish_trans(m);check(int(r.shown().floor) == 2, "도착하면 새 층")
	check(m.gold == gold0 and m.pearl == pearl0 and m.bag.size() == bag0, "비늘·진주·보관통은 그대로")
	# 5층마다 다른 방
	var env = m.environment.rooms;var seen := []
	for n in [1, 5, 6, 11, 16, 21, 26, 31]:
		r.floor_now = n;r.held = {};m.environment.update(0.1);seen.append(env.theme)
		check(env.plate.texture != null and env.shut.texture != null and env.sign_label.text == "%d층" % n, "%d층 그림과 번호" % n)
	check(seen == [0, 0, 1, 2, 3, 4, 5, 0], "5층마다 방이 바뀌고 31층부터 다시 %s" % str(seen))
	r.floor_now = 2
	# 불
	fight_result(m, true, 1);fight_result(m, false);check(r.lights == 2 and r.gauge == 18.0, "싸우다 놓치면 불 하나")
	m.S = {"phase": "wait", "sp": 1, "star": 0, "grade": 0};m.fail("시험", "early");check(r.lights == 2, "챔질 실패는 불을 끄지 않는다");m.S = {"phase": "idle"};r.proceed(m)
	fight_result(m, false);fight_result(m, false);check(r.opened and r.floor_now == 1 and r.lights == 3 and r.gauge == 0.0, "불이 다 꺼지면 처음부터");r.close()
	# 층 주인
	r.floor_now = 5;r.gauge = 90.0;r.lights = 1;fight_result(m, true, 1);check(r.gauge == 100.0 and r.floor_now == 5 and r.boss_ready(), "5층은 주인이 막는다")
	m.S = {"phase": "hook", "star": 1, "grade": 0, "pos": 0.5, "zc": 0.5, "sp": 3, "lf": 1.0};m.hook_tap();check(m.S.owner and m.S.sp == 19 and m.S.star == 4, "저수지 주인")
	fight_result(m, true, 4, 0, true);check(r.safe == 5 and r.lights == 3 and r.floor_now == 6, "안전지대");finish_trans(m)
	check(r.fish_region() == 1, "6층부터 계곡 물고기")
	r.floor_now = 30;check(r.boss_sp() == 119 and r.fish_region() == 5, "30층");r.floor_now = 35;check(r.boss_sp() == 19, "35층은 다시 저수지 주인");r.floor_now = 6
	r.lights = 1;fight_result(m, false);check(r.floor_now == 6 and r.opened, "안전지대부터 다시");r.close()
	# 난이도: 힘·줄 10단계면 11층이 1층과 같다
	m.rod_lv = 5;m.forge_lv = 10
	var base := {"sp": 100, "star": 3, "grade": 0, "lf": 1.0, "judge": "GREAT"}
	r.floor_now = 1;m.S = base.duplicate();m.start_fight();var a := [m.S.reelMul, m.S.tensionMul, m.S.slackMul]
	r.floor_now = 11;m.S = base.duplicate();m.start_fight();var b := [m.S.reelMul, m.S.tensionMul, m.S.slackMul]
	r.stats.pull = 10;r.stats.line = 10;m.S = base.duplicate();m.start_fight();var c := [m.S.reelMul, m.S.tensionMul, m.S.slackMul]
	check(b[0] < a[0] and b[1] > a[1] and b[2] > a[2], "깊을수록 세다")
	for i in 3: check(is_equal_approx(a[i], c[i]), "한 단계는 한 층 몫 %d" % i)
	# 저장과 복원
	r.floor_now = 12;r.safe = 10;r.best = 11;r.lights = 2;r.gauge = 48.0
	var saved: Dictionary = JSON.parse_string(JSON.stringify(r.serialize()));var other = load("res://addons/reservoir/backrooms.gd").new();other.restore(saved)
	check(other.serialize() == r.serialize(), "저장 복원");other.restore({});check(other.floor_now == 1 and other.lights == 3, "예전 저장은 처음 상태")
	# 나가면 원래대로
	m._switch_scene("village");check(not r.active and m.active_region == 2, "마을로 나가면 원래 낚시터")
	m.active_region = 5;m.S = {"sp": 100, "star": 0, "grade": 0, "lf": 1.0};m.start_fight();var d: float = m.S.reelMul
	r.stats.pull = 40;m.S = {"sp": 100, "star": 0, "grade": 0, "lf": 1.0};m.start_fight();check(is_equal_approx(d, m.S.reelMul) and r.hook_mul() == 1.0, "능력치는 백룸 안에서만")
	# 실험실 체험: 약한 낚싯대로도 은하 +10 세기, 기록과 저장은 그대로
	r.floor_now = 12;r.safe = 10;r.best = 11;r.lights = 2;r.gauge = 48.0
	var real: Dictionary = r.serialize();var dex1: String = str(m.DEX);var rec1: String = str(m.REC);var n1: String = str(m.catch_counts);var own1: String = str(m.personal_dex.records);var pass1: String = str(m.season.serialize())
	m.rod_lv = 5;m.forge_lv = 10;r.active = true;r.restore({});m.S = base.duplicate();m.start_fight();var want: Array = [m.S.reelMul, m.S.tensionMul, m.S.slackMul];r.active = false;r.restore(real)
	m.rod_lv = 0;m.forge_lv = 0;m.active_region = 2;m.scene = "fish";m.S = {"phase": "fight"};m.trans = {};m.settings_open = true;m.set_view = "lab";m.ui_commands = [];m.text_items = []
	r.try_out(m);check(r.trial and r.active and r.floor_now == 1 and r.lights == 3 and r.stats.pull == 0 and not m.trans.is_empty(), "체험은 1층부터");finish_trans(m)
	check(r.serialize() == real and r.saved_region(m) == 2, "체험 중에 저장해도 진짜 기록이 남는다")
	m.S = base.duplicate();m.start_fight();var lent: Array = [m.S.reelMul, m.S.tensionMul, m.S.slackMul]
	for i in 3: check(is_equal_approx(want[i], lent[i]), "은하 +10을 빌린 세기 %d" % i)
	fight_result(m, true, 3, 4);check(r.best == 1 and r.floor_now == 2, "체험 안에서는 내려간다");finish_trans(m)
	r.opened = true;m.gold = 900000000000;r.ui.draw_panel(m, r);r.ui.press_panel(m, r, r.ui.rects.pull.get_center());check(r.stats.pull == 0 and m.gold == 900000000000 and r.notice != "", "체험에서는 비늘을 쓰지 않는다");r.close()
	m.capture_robot.owned = true;m.capture_robot.enabled = true;m.capture_robot.fish = [];m.capture_robot.job = {};m.pond_stock = 5.0;m.capture_robot.update(m, 5.0);check(m.capture_robot.job.is_empty() and m.pond_stock == 5.0, "체험 중에는 로봇이 쉰다")
	m._switch_scene("village");check(not r.trial and not r.active and m.active_region == 2 and r.serialize() == real and m.rod_lv == 0, "마치면 모두 원래대로")
	check(str(m.DEX) == dex1 and str(m.REC) == rec1 and str(m.catch_counts) == n1 and str(m.personal_dex.records) == own1 and str(m.season.serialize()) == pass1, "도감·기록·패스 점수는 그대로")
	print("BACKROOMS failures=", failures)
	m.audio_feedback.dispose();m.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
