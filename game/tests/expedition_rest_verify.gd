extends SceneTree
# 이미 깬 방을 다시 돌고 나면 5분 쉬고, 못 깬 방은 예전처럼 30초만 쉰다(v2.39). 첫 돌파 비늘은 다음 낚시터 값의 4분의 1쯤을 넘지 않는다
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
	var d = M.new();squad(d);d.unlocked = 5;d.completed = [1, 2, 3, 4]
	play(d, 4, true, 1000.0)
	check(d.wait_left(4, 1000.0) == M.REST and d.wait_left(1, 1000.0) == M.REST and d.wait_left(5, 1000.0) == 30.0, "다시 돌고 온 뒤 기다리는 시간")
	check(not d.start(4, 1299.0) and not d.start(5, 1029.0), "쉬는 동안 떠났다");check(d.start(5, 1030.0), "새 방이 막혔다")
	d.finish(false, 1100.0);d.claim();check(d.wait_left(5, 1100.0) == 30.0 and d.wait_left(4, 1100.0) == 200.0, "새 방에서 진 뒤")
	play(d, 5, true, 1130.0);check(d.wait_left(5, 1300.0) == 0.0 and d.wait_left(6, 1130.0) == 30.0, "처음 깬 뒤")
	play(d, 3, false, 1300.0);check(d.wait_left(3, 1300.0) == 30.0, "다시 돌다 진 뒤")
	play(d, 3, true, 1330.0);var copy = M.new();copy.restore(d.serialize());check(copy.wait_left(3, 1331.0) == M.REST - 1.0, "저장하고 다시 켠 뒤");check(copy.start(3, 1330.0 + M.REST), "다 쉬고도 막혔다")
	for c in [3, 4, 5]:
		var all := 0
		for r in 10: all += int(M.FIRST_GOLD[c * 10 + r])
		check(all <= SPOTS.PRICES[c] * 0.27, "%d장 첫 돌파 비늘이 너무 많다 %d" % [c + 1, all])
	# 화면: 남은 시간을 분과 초로 보여 주고, 새 방이 열려 있으면 알려 준다
	var ui := CanvasLayer.new();ui.layer = 10;root.add_child(ui);var text := Node2D.new();text.set_script(load("res://text_layer.gd"));ui.add_child(text)
	var m = load("res://main.gd").new();m.text_layer = text;m.SET.music = 0;m.SET.sfx = 0;m.SET.vib = false;m.development_preview = true;root.add_child(m);await process_frame;m.set_process(false)
	m.title_open = false;m.title_screen.root.hide();m.lesson_open = false;m.trans = {};m.TUT.done = true;m.tip_t = 0.0;m._switch_scene("village")
	var e = m.expedition;var now := Time.get_unix_time_from_system()
	for look in [[[1, 2, 3], 4, 3, " · 새 방은 바로 가요"], [range(1, 11), 11, 10, ""], [range(1, 61), 60, 60, ""]]:
		squad(e.data);e.data.completed = Array(look[0]);e.data.unlocked = look[1];e.data.rest_until = now + M.REST - 40.0
		if look[1] == 11: m.progression.certificates[0] = false;m.progression.main_completed[0] = false
		e.open(m, "explore");e.explore_tab = 0;e.selected_round = look[2];m.text_items = [];m.ui_commands = [];e.draw(m, 660)
		var label := ""
		for t in m.text_items:
			for part in t: if part is String and part.begins_with("회복 중"): label = part
		check(label.begins_with("회복 중 4:") and label.trim_prefix("회복 중 4:").substr(2) == look[3], "쉬는 글 %s" % label)
	squad(e.data);e.data.completed = [1, 2, 3];e.data.unlocked = 4;e.data.rest_until = now + M.REST - 40.0;e.open(m, "explore");e.explore_tab = 0;e.selected_round = 4;m.text_items = [];m.ui_commands = [];e.draw(m, 660)
	e.press(m, e.rects.start.get_center());check(e.data.active() and int(e.data.battle.round) == 4, "새 방으로 바로 떠나지 못했다")
	m.audio_feedback.dispose();print("EXPEDITION_REST_VERIFY failures=", failures);quit(1 if failures else 0)
