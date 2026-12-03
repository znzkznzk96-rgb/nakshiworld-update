extends SceneTree
var fails: Array = []
func check(c: bool, msg: String) -> void:
	if not c: fails.append(msg)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var m = load("res://main.gd").new();m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame;m.set_process(false)
	m.title_open=false;m.TUT.done=true;m.TUT.seen=m.BOOK_KEYS.duplicate()
	var region0: int = m.active_region;var rod0: int = m.rod_lv;var gold0 = m.gold;var bag0: int = m.bag.size()
	m.lab.open(m)
	check(m.lab.active and m.development_preview, "open")
	for r in 5:
		m.lab._act(m, "region%d" % r);check(m.active_region == r, "region")
		for g in [0, 4]:
			m.lab._act(m, "grade%d" % g)
			for k in 3: m.lab._act(m, "sp+")
			m.lab._act(m, "summon");check(m.S.phase == "fight" and m.S.sp / 20 == r and m.S.grade == g, "summon r%d g%d" % [r, g])
			for mi in m.lab.MOVES.size():
				m.lab.move_i = mi;m.lab._act(m, "play")
				check(m.S.phase == "fight", "fight %s" % m.lab.MOVES[mi][0])
				for f in 40:
					m.clock += 1.0 / 60.0;m.fclock += 1.0 / 60.0;m.update_fight(1.0 / 60.0)
					if m.S.phase != "fight": m.lab._act(m, "summon")
	m.lab._act(m, "remove");check(m.S.phase == "idle", "remove")
	m.lab.guard = false;m.lab._act(m, "summon");m.S.tension = 120.0;m.update_fight(0.016)
	check(m.S.phase == "idle", "fail handled without record")
	for i in 4: m.lab._act(m, "hour%d" % i)
	m.lab._act(m, "rod+");m.lab._act(m, "enh+")
	m.lab.close(m)
	check(not m.lab.active and m.active_region == region0 and m.rod_lv == rod0 and m.gold == gold0 and m.bag.size() == bag0 and not m.development_preview, "restore")
	print("TEST_LAB_VERIFY failures=", fails)
	m.audio_feedback.dispose();m.queue_free();await process_frame;quit()
