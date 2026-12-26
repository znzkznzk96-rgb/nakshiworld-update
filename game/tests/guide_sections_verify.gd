extends SceneTree
# 안내 책(v2.36): 묶음의 줄 번호가 내용을 빠짐없이 덮는지, 없는 줄을 가리키지 않는지, 글이 화면 폭에 들어가는지
var failures: Array = []
func _init() -> void: _go.call_deferred()
func _go() -> void:
	root.size = Vector2i(270, 660);var app = load("res://tests/valley_native_root.gd").new();root.add_child(app);await app._start()
	var m = app.box.get_child(0).get_child(0);m.set_process(false);m.development_preview = true;m.title_open = false;m.title_screen.root.hide();m.TUT.done = true;m.TUT.erase("tour");m._switch_scene("village");m.TUT.twists = {"gulp": 2}
	var g = m.guide;var topics := 0
	if g.TABS.size() != g.TOPICS.size() or g.TABS.size() != g.SUBTITLES.size() or g.TABS.size() != g.HOME_ICONS.size(): failures.append("칸 수가 다르다")
	for tab in g.TABS.size():
		for topic in g.TOPICS[tab].size():
			topics += 1;g.tab = tab;g.topic = topic;var name: String = g.TOPICS[tab][topic];var lines: Array = g.content(m)
			if lines.is_empty(): failures.append("%s: 내용이 없다" % name);continue
			if tab == 0 and topic == 0: continue      # 그림으로 보여 주는 기본 조작
			var at := 0
			for spec in g.section_specs():
				if int(spec[1]) != at and not (tab == 0 and topic == 1): failures.append("%s: %d번째 줄부터 비었다" % [name, at])
				if int(spec[2]) > lines.size(): failures.append("%s: 없는 줄을 가리킨다 %s" % [name, spec])
				at = int(spec[2])
			if at != lines.size(): failures.append("%s: %d줄 가운데 %d줄만 나온다" % [name, lines.size(), at])
			g.opened = true;g.screen = "article";g.scroll = 0.0;m.queue_redraw();await process_frame;await process_frame
			for it in g.body_text:
				var wide: float = it[0].get_string_size(it[2], HORIZONTAL_ALIGNMENT_LEFT, -1, it[5]).x * it[7]
				if wide > 224.0: failures.append("%s: 줄이 넘친다 '%s'" % [name, it[2]])
	if topics < 34: failures.append("항목이 모자란다 %d" % topics)
	print("GUIDE_SECTIONS_VERIFY topics=", topics, " failures=", failures);m.audio_feedback.dispose();quit(1 if failures else 0)
