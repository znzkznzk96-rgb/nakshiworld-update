extends SceneTree
# 탐험 전투 무대(v2.37): 전투 결과를 바꾸지 않고, 그림이 무대를 벗어나지 않고, 피해 숫자가 빠짐없이 뜨고, 도중에 닫거나 다시 열어도 멀쩡한지
var failures: Array = []
var m
func check(ok: bool, what: String) -> void: if not ok and failures.size() < 20: failures.append(what)
func _initialize() -> void: run.call_deferred()
func team(d, ids: Array, star: int, level: int, awaken: int) -> void:
	d.battle = {};d.pending = {};d.team = [];d.soldiers = [];d.next_uid = 1;d.recovery_until = 0.0;d.unlocked = 60;d.completed = [];d.rng.seed = 3
	for id in ids: var u = d.add_unit(id, star, [4, 4, 4]);u.level = level;u.awaken = awaken;d.team.append(u.uid)
## 무대 없이 같은 전투를 끝까지
func plain(ids: Array, star: int, level: int, awaken: int, round_no: int) -> Dictionary:
	var d = load("res://addons/expedition/model.gd").new();team(d, ids, star, level, awaken);d.start(round_no, 1000.0);var n := 0
	while d.active() and n < 60000: n += 1;d.update(0.05, 1000.0)
	return d.battle
func inside(tag: String) -> void:
	var box: Rect2 = m.expedition.stage.R.grow(0.05)
	for c in m.ui_commands:
		match c[0]:
			"triangles": for p in c[2]: if not box.has_point(p): check(false, tag + ": 무대 밖에 그린다 %s" % p);return
			"rect": if not box.encloses(c[1]): check(false, tag + ": 무대 밖 네모 %s" % c[1]);return
func run() -> void:
	m = load("res://main.gd").new();m.development_preview = true;m.SET.sfx = 0;m.SET.music = 0;m.SET.vib = false;root.add_child(m);await process_frame;m.set_process(false)
	m.title_open = false;m.trans = {};m.TUT.done = true;m.scene = "village";m.V.enter(m);var v = m.expedition;var d = v.data;var s = v.stage
	# 적 104종의 몸 자리가 그림과 맞고 무대에 들어온다
	for e in d.catalog.enemies:
		var id: String = str(e.id) if e.id is String else str(int(e.id));var f: Dictionary = s._measure(id);var b: Array = s.bounds.get(id, []);check(b.size() == 6, id + ": 몸 자리가 없다")
		if b.is_empty(): continue
		var t = v.enemy_tex(id);var im: Image = (t if t is Texture2D else t[0]).get_image();var n := int(b[4]);var used := im.get_region(Rect2i(0, 0, n, n)).get_used_rect()
		check(absf(used.position.y - b[1]) <= 6 and absf(used.end.y - b[3]) <= 6 and absf(used.position.x - b[0]) <= 6, "%s: 몸 자리가 그림과 다르다 %s %s" % [id, used, b]);check(f.h <= 120.0 and f.w <= 130.0 and f.x - f.w * 0.5 > 90.0, id + ": 무대에 비해 크다")
	var cases := [[[3, 0, 7], 1, 3, 0, 3], [[2, 1, 12], 2, 2, 0, 15], [[11, 13, 9], 3, 3, 0, 27], [[14, 5, 4], 3, 3, 1, 35], [[8, 10, 6], 3, 3, 3, 50], [[0, 5, 13], 1, 0, 0, 9]]
	for c in cases:
		var tag := "%s 방%d" % [c[0], c[4]];var want: Dictionary = plain(c[0], c[1], c[2], c[3], c[4]);var status: Array = []
		for how in ["창", "띠"]:
			team(d, c[0], c[1], c[2], c[3]);d.start(c[4], 1000.0);v.opened = "explore" if how == "창" else "";v.explore_tab = 0;s.reset();var n := 0;var slow := 0.0;var shown := 0;var kinds := {}
			while d.active() and n < 24000:
				n += 1;m.clock += 0.05;v.update(m, 0.05);if not d.active(): break
				if n % 2 == 0: m.ui_commands = [];m.text_items = [];s.draw(m, d, Rect2(17, 180, 236, 205) if how == "창" else Rect2(12, 90, 246, 59));inside(tag + " " + how)
				shown = maxi(shown, s.nums.size());for e in s.fx: kinds[e.k] = true
				check(s.bits.size() <= 330 and s.fx.size() <= 60 and s.later.size() <= 40, tag + ": 효과가 쌓인다 %d %d %d" % [s.bits.size(), s.fx.size(), s.later.size()]);check(float(s.foe.hp) <= float(d.battle.enemy.max_hp) + 1.0 and float(s.foe.hp) >= -0.5, tag + ": 보이는 체력이 이상하다")
			check(n < 24000, tag + ": 끝나지 않는다");check(shown > 1 and kinds.size() >= 4, tag + ": 효과가 안 뜬다 %d %s" % [shown, kinds.keys()]);var got: Dictionary = d.battle
			check(got.status == want.status and got.fighters.map(func(f): return int(f.hp)) == want.fighters.map(func(f): return int(f.hp)) and int(got.enemy.hp) == int(want.enemy.hp), "%s %s: 무대가 결과를 바꿨다 %s %s" % [tag, how, got.status, want.status]);d.battle = {}
	# 두목의 강공: 모으고, 모두가 맞고, 기절하면 끊긴다
	team(d, [3, 0, 7], 3, 3, 3);d.start(23, 1000.0);d.battle.index = 2;d.spawn_enemy();d.battle.phase = "fight";v.opened = "explore";s.reset();var charged := false;var hit := false;var n2 := 0
	while d.active() and n2 < 6000 and not hit: n2 += 1;v.update(m, 0.03);charged = charged or bool(d.battle.charge);if int(d.battle.smash_count) > 0: hit = true;check(d.battle.fx.smash.size() == 3, "강공은 셋 모두에게");check(s.nums.size() >= 3, "강공 숫자");check(d.battle.fighters[1].hp < d.battle.fighters[1].max_hp, "뒤도 맞는다")
	check(charged and hit, "강공이 나오지 않는다")
	while d.active() and not bool(d.battle.charge): v.update(m, 0.03)
	if d.active(): d.battle.stun_left = 0.5;d.battle.enemy.hp = d.battle.enemy.max_hp;v.update(m, 0.2);v.update(m, 0.2);v.update(m, 0.2);check(not bool(d.battle.charge) and int(d.battle.break_count) == 1, "기절로 강공을 끊는다")
	# 닫았다 열기, 다른 장면, 예전 규칙의 전투
	v.opened = "";m._switch_scene("fish");v.update(m, 0.05);check(s.key == "", "낚시터에서는 무대를 접는다");m.trans = {};m.scene = "village";v.opened = "explore";m.ui_commands = [];s.draw(m, d, Rect2(17, 180, 236, 205));check(s.key != "" and m.ui_commands.size() > 8, "다시 열면 바로 그린다")
	d.battle.erase("tier_skill_revision");d.battle.erase("balance_revision");d.battle.erase("charge")
	for i in 200: v.update(m, 0.05);m.ui_commands = [];m.text_items = [];if d.active(): s.draw(m, d, Rect2(17, 180, 236, 205))
	check(Engine.time_scale == 1.0, "게임 전체 시간은 건드리지 않는다")
	print("BATTLE_STAGE_VERIFY failures=", failures);m.audio_feedback.dispose();m.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
