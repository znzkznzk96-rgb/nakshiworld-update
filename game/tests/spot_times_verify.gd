extends SceneTree
# 낚시터 여섯 곳의 시간대 그림과 이스터에그(고래·괴물): 그림이 다 있는지, 시각에 맞게 바뀌는지, 낚시에 영향이 없는지.
const Times = preload("res://addons/reservoir/spot_time.gd")
var failures: Array = []
func check(ok: bool, label: String) -> void:
	if not ok: failures.append(label)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	for i in 6:
		for t in 4:
			for layer in (["land"] if i == 4 else ["sky", "land"]): check(ResourceLoader.exists("res://art/bg/spots/%d_%s_%d.png" % [i, layer, t]), "%d번 %s %d" % [i + 1, layer, t])
		check(ResourceLoader.exists("res://art/bg/spots/%d_water.png" % i), "%d번 물 자리" % (i + 1))
	for plant in ["0_weed", "2_weed", "2_vine", "3_weed"]:
		for t in 4: check(ResourceLoader.exists("res://art/bg/spots/%s_%d.png" % [plant, t]), "흔들리는 풀 %s %d" % [plant, t])
	for row in [[5.6, 0], [12.0, 1], [18.0, 2], [23.0, 3], [2.0, 3]]:
		var p := Times.phase(row[0]);check(p.to == row[1] and is_equal_approx(p.amount, 1.0), "시간대 %s" % row[0])
	var turn := Times.phase(16.8);check(turn.from == 1 and turn.to == 2 and is_equal_approx(turn.amount, 0.5), "낮에서 저녁으로 절반")
	for h in 240:   # 어느 시각에도 두 시간대의 합은 1
		var sum := 0.0
		for k in 4: sum += Times.weight(h * 0.1, k)
		check(is_equal_approx(sum, 1.0), "시간대 합 %.1f" % (h * 0.1))
	var m = load("res://main.gd").new();m.SET.sfx = 0;m.SET.music = 0;m.title_open = false;root.add_child(m);await process_frame
	m.set_process(false);m.development_preview = true;m.TUT.done = true;m.lesson_open = false;m.region_shop.unlocked = [0, 1, 2, 3, 4, 5]
	var e = m.environment
	check(e.secrets.size() == 7, "낚시터 여섯 곳과 백룸")
	# 물속 깊이는 그림이 바뀌어도 그대로다(난이도에 쓰인다)
	var depth := {270660: [[336, 523], [337, 523], [329, 523], [329, 523], [337, 523], [337, 523]]}
	for size in depth:
		root.size = Vector2i(size / 1000, size % 1000);await process_frame
		for i in 6:
			m.active_region = i;m._layout();check(m.WATER == depth[size][i][0] and int(m.uw_bot) == depth[size][i][1], "%d번 물 깊이 %d %d" % [i + 1, m.WATER, int(m.uw_bot)])
	for one in e.secrets:
		var events: Dictionary = one.EVENTS[one.spot]
		if one.spot == 6: m.rooms.active = true
		else: m.active_region = one.spot
		m._layout();m._switch_scene("fish");m.trans = {};m.S = {"phase": "idle"};e.show_scene(true)
		for h in [12.0, 23.0]:
			e.set_hour(h)
			for which in events:
				check(one.now == "", "겹쳐 나오지 않음");var gold: int = m.gold;var state: String = JSON.stringify(m.S)
				seed(77);var expected := randf();seed(77)
				for room in (6 if which == "room" else 1):
					one.play(which);one.room = room
					var steps := 0
					while one.now != "" and steps < 400:
						one.update(0.1, h, true);steps += 1
						if steps % 7 == 0: await process_frame
					check(one.now == "" and absf(steps * 0.1 - float(events[which])) < 0.3, "%d번 %s 끝남" % [one.spot + 1, which])
				check(randf() == expected, "%s 난수에 영향 없음" % which);check(m.gold == gold and JSON.stringify(m.S) == state, "%s 낚시 상태 그대로" % which)
		# 겨루는 동안에는 새로 나오지 않고, 나와 있던 물속 그림자는 숨는다
		one.wait = 0.05;m.S = {"phase": "fight"};one.update(0.2, 12.0, true);check(one.now != "" or one.wait > 0.0, "겨루는 동안 기다림")
		one.stop();one.wait = 5.0;one.update(1.0, 12.0, true);check(is_equal_approx(one.wait, 5.0), "겨루는 동안 시계가 멈춤")
		one.play(events.keys()[0]);one.update(0.6, 12.0, true);check(one.calm < 0.01, "겨루는 동안 그림자가 숨음");m.S = {"phase": "idle"}
		one.update(0.1, 12.0, false);check(one.now == "", "낚시터를 떠나면 사라짐")
		check(one._choose() in events, "나올 수 있는 일만 고름")
		if one.spot == 6: m.rooms.active = false
	# 늘 움직이는 연출과 짧은 연출: 제 낚시터에서만 보이고 난수와 낚시 상태를 건드리지 않는다
	check(e.shows.size() == 6, "연출 여섯 곳")
	for one in e.shows:
		m.active_region = one.spot;m._layout();m._switch_scene("fish");m.trans = {};m.S = {"phase": "idle"};e.show_scene(true)
		for other in e.shows:
			for c in other.canvases(): check(c.is_visible_in_tree() == (other == one), "%d번 연출은 제자리에서만(%d번)" % [other.spot + 1, one.spot + 1])
		var moments: Dictionary = one.MOMENTS[one.spot]
		for h in [12.0, 23.0]:
			e.set_hour(h);one.now = "";one.wait = INF;var gold: int = m.gold;var state: String = JSON.stringify(m.S);seed(78);var expected := randf();seed(78)
			for step in 30:
				one.update_show(0.1, h, true, false)
				if step % 6 == 0: await process_frame
			for which in moments:
				one.play(which);var steps := 0
				while one.now != "" and steps < 500:
					one.update_show(0.1, h, true, false);one.wait = INF if one.now == "" else one.wait;steps += 1
					if steps % 7 == 0: await process_frame
				check(one.now == "" and absf(steps * 0.1 - float(moments[which][0])) < 0.3, "%d번 %s 끝남" % [one.spot + 1, which])
			check(randf() == expected, "%d번 연출 난수에 영향 없음" % (one.spot + 1));check(m.gold == gold and JSON.stringify(m.S) == state, "%d번 연출 낚시 상태 그대로" % (one.spot + 1))
		one.wait = 0.05;m.S = {"phase": "fight"};one.update_show(0.2, 12.0, true, false);check(one.now == "", "겨루는 동안 새 연출 없음");m.S = {"phase": "idle"}
		one.wait = 0.05;one.update_show(0.2, 12.0, true, true);check(one.now == "", "이스터에그와 겹치지 않음")
		one.update_show(0.2, 12.0, true, false);check(one.now in moments, "쉬고 나면 나옴")
		one.update_show(0.1, 12.0, false, false);check(one.now == "" and one.wait < 20.0, "떠나면 사라지고 다시 오면 곧 나옴")
		one.hour = 12.0
		for n in 20: check(one._choose() != "fireworks", "낮에는 불꽃놀이 없음")
	for key in load("res://addons/reservoir/spot_secrets.gd").FRAMES:
		var tex: Texture2D = load("res://art/bg/spots/fx_%s.png" % key);check(tex != null and tex.get_width() % int(load("res://addons/reservoir/spot_secrets.gd").FRAMES[key]) == 0, "그림 칸 수 " + key)
	print("SPOT_TIMES_VERIFY failures=", failures)
	m.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
