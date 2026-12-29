extends SceneTree
# 3장부터 이미 깬 방을 다시 돌고 나면 5분 쉬고, 새 방과 1·2장은 예전처럼 30초만 쉰다(v2.39). 첫 돌파 비늘은 다음 낚시터 값의 4분의 1쯤을 넘지 않는다
const M := preload("res://addons/expedition/model.gd")
const SPOTS := preload("res://addons/reservoir/spot_selection.gd")
var failures: Array = []
func check(ok: bool, what: String) -> void: if not ok: failures.append(what)
func _init() -> void: _go.call_deferred()
func squad(d) -> void:
	d.battle = {};d.pending = {};d.soldiers = [];d.team = [];d.next_uid = 1;d.recovery_until = 0.0;d.rest_until = 0.0
	for id in [11, 0, 7]:
		var u: Dictionary = d.add_unit(id, 3, [4, 4, 4]);u.level = 3;d.team.append(u.uid)
func play(d, round_no: int, win: bool, now: float) -> void:
	check(d.start(round_no, now), "%d번 방 출발" % round_no);d.finish(win, now);d.claim()
func _go() -> void:
	var d = M.new();squad(d);d.unlocked = 25;d.completed = range(1, 25)
	play(d, 24, true, 1000.0)
	check(d.wait_left(24, 1000.0) == M.REST and d.wait_left(21, 1000.0) == M.REST and d.wait_left(25, 1000.0) == 30.0 and d.wait_left(20, 1000.0) == 30.0, "다시 돌고 온 뒤 기다리는 시간")
	check(not d.start(24, 1299.0) and not d.start(25, 1029.0), "쉬는 동안 떠났다");check(d.start(25, 1030.0), "새 방이 막혔다")
	d.finish(false, 1100.0);d.claim();check(d.wait_left(25, 1100.0) == 30.0 and d.wait_left(24, 1100.0) == 200.0, "새 방에서 진 뒤")
	play(d, 25, true, 1130.0);check(d.wait_left(25, 1300.0) == 0.0 and d.wait_left(26, 1130.0) == 30.0, "처음 깬 뒤")
	play(d, 23, false, 1300.0);check(d.wait_left(23, 1300.0) == 30.0, "다시 돌다 진 뒤")
	for r in [3, 10, 20]: play(d, r, true, 1300.0 + r * 40.0);check(d.wait_left(r, 1300.0 + r * 40.0) == 30.0 and d.wait_left(23, 1300.0 + r * 40.0) == 30.0, "1·2장을 다시 돈 뒤 %d" % r)
	play(d, 23, true, 2330.0);var copy = M.new();copy.restore(d.serialize());check(copy.wait_left(23, 2331.0) == M.REST - 1.0, "저장하고 다시 켠 뒤");check(copy.start(23, 2330.0 + M.REST), "다 쉬고도 막혔다")
	for c in [3, 4, 5]:
		var all := 0
		for r in 10: all += int(M.FIRST_GOLD[c * 10 + r])
		check(all <= SPOTS.PRICES[c] * 0.27, "%d장 첫 돌파 비늘이 너무 많다 %d" % [c + 1, all])
	# 화면: 남은 시간을 분과 초로 보여 주고, 새 방이 열려 있으면 알려 준다
	var ui := CanvasLayer.new();ui.layer = 10;root.add_child(ui);var text := Node2D.new();text.set_script(load("res://text_layer.gd"));ui.add_child(text)
	var m = load("res://main.gd").new();m.text_layer = text;m.SET.music = 0;m.SET.sfx = 0;m.SET.vib = false;m.development_preview = true;root.add_child(m);await process_frame;m.set_process(false)
	m.title_open = false;m.title_screen.root.hide();m.lesson_open = false;m.trans = {};m.TUT.done = true;m.tip_t = 0.0;m._switch_scene("village")
	var e = m.expedition;var now := Time.get_unix_time_from_system()
	for look in [[range(1, 24), 24, 23, " · 쉬는 동안에도 새 방은 바로 갈 수 있어요"], [range(1, 31), 31, 30, ""], [range(1, 61), 60, 60, ""]]:
		squad(e.data);e.data.completed = Array(look[0]);e.data.unlocked = look[1];e.data.rest_until = now + M.REST - 40.0
		if look[1] == 31: m.progression.certificates[2] = false;m.progression.main_completed[2] = false
		e.open(m, "explore");e.explore_tab = 0;e.selected_round = look[2];m.text_items = [];m.ui_commands = [];e.draw(m, 660)
		var said := func() -> String:
			var out: Array = []
			for t in m.text_items: for part in t: if part is String and (part.begins_with("회복 중") or part.begins_with("쉬는 동안에도")) and part not in out: out.append(part)
			out.reverse();return " · ".join(out)
		var label: String = said.call();check(m.ads.offers.has("rest"), "바로 회복 단추가 없다");check(label.begins_with("회복 중 4:") and label.trim_prefix("회복 중 4:").substr(2) == look[3], "광고 단추가 있을 때의 쉬는 글 %s" % label)
		m.ads.used = {"rest": 3};m.ads.offers = {};m.text_items = [];m.ui_commands = [];e.draw(m, 660);label = said.call();m.ads.used = {};check(m.ads.offers.is_empty() and label.begins_with("회복 중 4:") and label.trim_prefix("회복 중 4:").substr(2) == look[3], "쉬는 글 %s" % label)
	squad(e.data);e.data.completed = range(1, 24);e.data.unlocked = 24;e.data.rest_until = now + M.REST - 40.0;e.open(m, "explore");e.explore_tab = 0;e.selected_round = 24;m.text_items = [];m.ui_commands = [];e.draw(m, 660)
	e.press(m, e.rects.start.get_center());check(e.data.active() and int(e.data.battle.round) == 24, "새 방으로 바로 떠나지 못했다")
	m.audio_feedback.dispose();print("EXPEDITION_REST_VERIFY failures=", failures);quit(1 if failures else 0)
