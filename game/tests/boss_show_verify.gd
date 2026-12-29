extends SceneTree
# 주인전 연출(boss_show.gd): 싸움터 고르기, 분노가 되돌아가지 않는지, 끝나면 다 걷히는지, 난이도가 그대로인지
var failures: Array = []
func check(ok: bool, label: String) -> void:
	if not ok: failures.append(label);push_error(label)
const STILL := "extends RefCounted\nvar which:=-1\nfunc quake(): return Vector2.ZERO\nfunc update(_m,_d): pass\nfunc grow_of(_m): return 1.0\nfunc grow_art(_m): return 1.0\nfunc light(): return Color.WHITE\nfunc holds(_m): return false\nfunc intro(_m): return false\nfunc under(_m,_a,_l): pass\nfunc over(_m,_a,_l): pass\nfunc floor_y(_m): return -INF\nfunc dispose(): pass\n"
func _initialize() -> void: call_deferred("run")
func hook(m, area: int, sp: int) -> void:
	m.active_region = area;m.scene = "fish";m._layout()
	m.S = {"phase": "pre", "t": 0.0, "encounter_at": m.clock, "star": 4, "star0": 4, "grade": 2, "lf": 1.0, "size": 1, "sp": sp, "judge": "GREAT", "owner": true, "owner_region": area, "len": m.FISH_LEN[sp], "weight": 3.0, "biteAt": m.clock, "realUntil": m.clock + 9.0}
func trace(m, seed_no: int) -> Array:
	seed(seed_no);m.clock = 100.0;m.fclock = 100.0;hook(m, 3, 79);m.shake_t = 0.0;var out: Array = [];var started := 0
	for i in 1500:
		if m.S.phase == "fight": m.holding = float(m.S.tension) < 62.0
		m._process(1.0 / 60.0)
		if m.S.phase == "fight": if started == 0: started = i
		if m.S.phase not in ["pre", "fight"]: out.append(m.S.phase);break
		out.append([snappedf(float(m.S.get("dist", 0.0)), 0.0001), snappedf(float(m.S.get("tension", 0.0)), 0.0001), m.S.get("beh", "")])
	out.append(started);m.holding = false;return out
func run() -> void:
	var m = load("res://main.gd").new();m.SET.sfx = 0;m.SET.music = 0;m.title_open = false;root.add_child(m);await process_frame;m.set_process(false)
	m.development_preview = true;m.TUT.done = true;m.TUT.seen = m.BOOK_KEYS.duplicate();m.lesson_open = false;m.guide.opened = false;m.mailbox.opened = false;m.trans = {};m.region_shop.unlocked = [0, 1, 2, 3, 4, 5];m.rod_lv = 5;m.rod_owned = 5
	var b = m.boss
	# 싸움터: 백룸이 먼저, 그다음 침식 구역, 나머지는 낚시터 번호
	for area in 6: hook(m, area, area * 20 + 19);check(b.arena_of(m) == area and b.region(m) == area, "낚시터 %d의 싸움터" % area)
	m.erosion.opened = 2;m.erosion.visited = 2
	for z in [1, 2]: m.erosion.zone = z;hook(m, 2, m.erosion.owner_sp(m));check(b.arena_of(m) == 5 + z and b.region(m) == 2, "침식 구역 %d의 싸움터" % z)
	m.rooms.active = true;hook(m, 2, 19);check(b.arena_of(m) == 8, "백룸이 가장 먼저");m.rooms.active = false;m.erosion.zone = 0
	for which in 9: check(b.TONE[which].size() == 9 and b.FURY[which].size() == 2 and ResourceLoader.exists("res://art/boss/coil_%s_front.png" % b.COIL[which]), "싸움터 %d의 재료" % which)
	# 보통 물고기는 아무것도 바뀌지 않는다
	hook(m, 0, 5);m.S.owner = false;b.update(m, 0.1);check(b.which == -1 and not b.holds(m) and b.grow_of(m) == 1.0 and b.light() == Color.WHITE and b.floor_y(m) == -INF, "보통 물고기에는 없다")
	# 분노: 끌어온 거리의 가장 먼 곳만 본다
	hook(m, 0, 19);for i in 30: m.S.t += 0.05;b.update(m, 0.05)
	check(b.on and b.which == 0 and is_instance_valid(b.glass) and b.glass.visible and b.intro(m), "등장하면 싸움터가 선다")
	m.start_fight();check(not b.intro(m) and b.holds(m), "겨루는 동안 체력바")
	for step in [[20.0, 0], [35.0, 1], [10.0, 1], [66.0, 1], [68.0, 2], [0.0, 2], [99.0, 2]]: m.S.dist = step[0];b.update(m, 0.05);check(b.rage == step[1], "분노 %s" % str(step))
	check(absf(b.health(m) - 0.01) < 0.001, "체력은 남은 거리")
	# 다시 걸면 처음부터
	hook(m, 0, 19);m.S.encounter_at = m.clock + 5.0;b.update(m, 0.05);check(b.rage == 0 and b.peak == 0.0 and b.age == 0.0, "다시 걸면 처음부터")
	# 놓치거나 잡으면 걷힌다. 장면을 옮기면 바로 걷힌다
	m.start_fight();b.update(m, 0.3);m.S.phase = "fail";m.S.t = 0.0
	for i in 40: b.update(m, 0.05)
	check(b.which == -1 and not b.glass.visible and not b.stand.visible and not b.behind.visible and b.light() == Color.WHITE and b.quake() == Vector2.ZERO, "놓치면 걷힌다")
	hook(m, 1, 39);b.update(m, 0.05);check(b.which == 1, "다시 선다");m.scene = "village";b.update(m, 0.05);check(b.which == -1 and not b.glass.visible, "마을로 가면 바로 걷힌다");m.scene = "fish"
	hook(m, 4, 99);b.update(m, 0.05);m.S.owner_at = 1;m.S.phase = "catch";m.S.t = 0.1;m.S.netEnd = 2.0;check(b.holds(m) and b.health(m) == 0.0, "떠올리는 동안 빈 체력바");m.S.t = 2.1;check(not b.holds(m), "재는 동안에는 없다")
	for i in 40: b.update(m, 0.05)
	check(b.which == -1, "잡으면 걷힌다")
	# 난이도: 같은 씨앗으로 겨루면 연출이 있을 때와 없을 때 거리와 장력이 똑같다
	var still := GDScript.new();still.source_code = STILL;still.reload()
	m.boss = still.new();trace(m, 1);m.boss = b      # 앞 시험에서 남은 것을 한 판으로 털어 낸다
	for s in [3, 11, 29, 3]:
		m.boss = b;var a := trace(m, s);m.boss = still.new();var c := trace(m, s);m.boss = b;b.stop()
		check(a.size() > 200 and a == c, "씨앗 %d: 겨루기가 그대로(%d/%d)" % [s, a.size(), c.size()]);if s == 3: print("겨루기 시작 ", a[-1], "째 장면, 길이 ", a.size())
	print("BOSS_SHOW_VERIFY failures=", failures);m.queue_free();await process_frame;quit(1 if failures.size() else 0)
