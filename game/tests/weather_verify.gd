extends SceneTree
# 낚시터 날씨와 이벤트(v2.36): 시간표가 고르게 도는지, 힘이 너무 크지 않은지, 안내 표가 챔질을 가로채지 않는지, 여섯 낚시터에서 그림이 오류 없이 그려지는지
const W := preload("res://addons/reservoir/weather.gd")
var failures: Array = []
var m
func _init() -> void: _go.call_deferred()
func check(ok: bool, what: String) -> void: if not ok: failures.append(what)
func _go() -> void:
	seed(5);root.size = Vector2i(270, 660)
	# 시간표
	for region in 6:
		var start := int(1800000000 / 3000) * 3000.0
		for deck in 6:
			var got := [0, 0, 0, 0]
			for i in 10: got[W.sky_at(region, start - region * 900.0 + deck * 3000.0 + i * 300.0 + 1.0)] += 1
			check(got == [4, 3, 2, 1], "날씨 패가 고르지 않다 %d %s" % [region, got])
		var on := 0
		for s in range(0, 7200, 5): if W.event_in(region, start + s) <= 0.0: on += 5
		check(on == 750, "이벤트 시간이 다르다 %d %d" % [region, on]);check(W.SKY[region].size() == 4 and W.EVENT[region].size() == 3, "이름이 빠졌다")
	var app = load("res://tests/valley_native_root.gd").new();root.add_child(app);await app._start()
	m = app.box.get_child(0).get_child(0);m.set_process(false);m.development_preview = true;m.title_open = false;m.title_screen.root.hide();m.TUT.done = true;m.TUT.erase("tour");m.TUT.seen = m.BOOK_KEYS.duplicate();m.SET.vib = false;m.SET.sfx = 0;m.SET.music = 0
	# 검사와 PC에서는 저절로 돌지 않는다
	check(not W.live and not m.weather.active(m), "검사에서 날씨가 저절로 돈다");m.weather.update(m, 1.0);check(m.weather.sky == 0 and not m.weather.event and m.weather.wait_mul() == 1.0 and m.weather.grade_mul(4) == 1.0 and m.weather.star_mul() == 1.0 and m.weather.fight_mul() == 1.0 and m.weather.scale_bonus() == 0.0 and m.weather.guest_region(m) == -1, "꺼져 있는데 힘이 남는다")
	for region in 6:
		for look in [[0, false], [1, false], [2, true], [3, true]]:
			m._switch_scene("fish");m.active_region = region;m._layout();m.bg_node.show();m.environment.show_scene(true);m.weather.fixed = {"sky": look[0], "event": look[1]};m.S = {"phase": "idle"};m.start_wait()
			m._process(0.05);for i in 14: m.weather.update(m, 1.0)
			for i in 24: m._process(0.05);m.queue_redraw();await process_frame
			var w = m.weather;var tag := "%d번 %s" % [region + 1, look]
			check(is_equal_approx(w.rain, 1.0 if look[0] in [1, 3] else 0.0) and is_equal_approx(w.wind, 1.0 if look[0] in [2, 3] else 0.0) and is_equal_approx(w.show, 1.0 if look[1] else 0.0), tag + " 세기가 다 차지 않았다")
			check(w.wait_mul() >= 0.5 and w.wait_mul() <= 1.2 and w.grade_mul(4) <= 2.2 and w.star_mul() <= 1.75 and w.fight_mul() <= 1.1 and w.scale_bonus() <= 0.25, tag + " 힘이 너무 크다")
			check(w.grade_mul(0) == 1.0, tag + " 노멀이 늘었다")
	# 표: 기다릴 때는 눌러 볼 수 있고, 찌가 잠긴 순간에는 언제나 챔질이다
	m._switch_scene("fish");m.active_region = 0;m._layout();m.weather.fixed = {"sky": 1, "event": false};m.weather.update(m, 9.0);m.S = {"phase": "idle"};m.start_wait();m.S.biteAt = m.clock + 5.0;m.S.realUntil = m.S.biteAt + 1.0;m.S.fakes = []
	for i in 3: m.queue_redraw();await process_frame
	var at: Vector2 = m.weather_ui.chip.get_center();check(m.weather_ui.chip.has_area(), "표가 보이지 않는다");m.press(at);check(m.S.phase == "wait" and m.weather_ui.open_t >= 0.0, "기다리는 동안 표가 열리지 않는다");m.holding = false;m.press(Vector2(135, 400));check(m.S.phase == "wait" and m.weather_ui.open_t < 0.0, "설명을 닫는 누름이 챔질이 됐다")
	m.press(at);m.holding = false;m.clock = m.S.biteAt + 0.1;m.press(at);check(m.S.phase == "hook", "표가 챔질을 가로챘다")
	print("WEATHER_VERIFY failures=", failures);m.weather.fixed = {};m.audio_feedback.dispose();quit(1 if failures else 0)
