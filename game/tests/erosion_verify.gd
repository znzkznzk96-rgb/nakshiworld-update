extends SceneTree
# 3번 낚시터 침식 구역(2.47): 물고기 40종, 값과 별, 침식도와 문지기, 저장, 번들, 위젯, 포획 로봇, 오류 몸짓
var failures: Array = []
var m
func check(ok: bool, label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func read() -> Dictionary: return preload("res://addons/reservoir/save_store.gd").read("user://save.json")
func place(z: int) -> void: m.erosion.opened = maxi(m.erosion.opened, z);m.erosion.zone = z;m.S = {"phase": "idle"};m._layout();m._switch_scene("fish");m.trans = {}

func run() -> void:
	root.content_scale_size = Vector2i(270, 660);root.size = Vector2i(270, 660);var app = load("res://tests/valley_native_root.gd").new();root.add_child(app);await app._start()
	m = app.box.get_child(0).get_child(0);m.set_process(false);m.top_y = 28.0;m.SET.vib = false;m.SET.fight_hints = 9;m.title_open = false;m.title_screen.root.hide();m.TUT.done = true;m.TUT.erase("tour")
	m.region_shop.unlocked = [0, 1, 2];m.rod_lv = 2;m.active_region = 2;seed(7)
	for slot in 4: m.parts_owned.append(m.region_shop.part_key(2, slot))
	m.equipment.active_parts = [];for slot in 4: m.equipment.active_parts.append(m.region_shop.part_key(2, slot))
	_species();_prices();_cast();_gates();_save();_bundle();_robot();_glitch();_screens()
	print("EROSION_VERIFY failures=", failures);quit(0 if failures.is_empty() else 1)

func _species() -> void:
	var C = m.CATALOG;check(C.NAMES.size() == 240 and C.MEANS.size() == 240 and m.fish_tex.size() == 240, "물고기 240종");check(m.FISH_ECONOMY.BASE.size() == 12, "값 열두 줄")
	for sp in range(120, 160):
		check(C.NAMES[sp].ends_with(C.NAMES[C.base(sp)]) and C.base(sp) >= 40 and C.base(sp) < 60, "이름과 원래 물고기 %d" % sp)
		check(C.star_of(sp) >= sp / 20 - 5, "가장 낮은 별 %d" % sp);var a: Vector2i = m.fish_used[sp].size;var b: Vector2i = m.fish_used[C.base(sp)].size;check(a.x >= b.x * 0.9 and a.x <= b.x * 1.35, "몸 크기가 원래와 비슷하다 %d" % sp)
	for sp in range(0, 120): check(C.star_of(sp) == C.star_of(sp % 20) and C.base(sp) == sp, "예전 물고기는 그대로 %d" % sp)
func _prices() -> void:
	var B: Array = m.FISH_ECONOMY.BASE;var S: Array = m.CATALOG.BY_STAR;var P: Array = m.OTHER_REGION_STAR_P;var avg := [0.0, 0.0, 0.0, 0.0]
	for i in 4:
		var row: Array = B[[2, 6, 7, 3][i]]
		for star in 4: for q in S[star]: avg[i] += float(P[star]) * float(row[q]) / S[star].size()
	check(absf(avg[1] / avg[0] - 1.5) < 0.03 and absf(avg[2] / avg[0] - 2.0) < 0.03, "평균 값 1.5배와 2배");check(avg[2] < avg[3] * 0.4, "4번 낚시터보다 훨씬 싸다")
	for star in 5: check(S[star].map(func(q): return B[7][q]).max() < S[star].map(func(q): return B[3][q]).min(), "같은 별은 4번을 넘지 않는다 ★%d" % (star + 1))
	for q in 20: check(B[2][q] < B[6][q] and B[6][q] < B[7][q], "깊을수록 비싸다 %d" % q)
func _cast() -> void:
	for z in [1, 2]:
		place(z);m.erosion.step[z] = 0;var seen := {};var stars := {}
		for i in 600: m.start_cast();m.pond_stock = 30.0;m.start_wait();if not m.S.get("guest", false): seen[int(m.S.sp)] = 1;stars[int(m.S.star)] = 1
		check(seen.size() == 5 and seen.keys().all(func(sp): return sp >= m.erosion.FIRST[z] and sp < m.erosion.FIRST[z] + 19), "첫 칸에는 다섯 종만 %s" % str(seen.keys()));check(stars.keys().min() >= z, "낮은 별은 나오지 않는다 %s" % str(stars.keys()))
		var all := {};for step in 4: m.erosion.step[z] = step;for star in 4: for sp in m.erosion.pool(z, star): all[sp] = 1
		check(all.size() == 19, "다 풀리면 19종")
	place(0);m.start_wait();check(m.S.sp < 60 and not m.S.has("star0") or m.S.get("guest", false), "타일 바다는 그대로")
	place(2);m.erosion.step[2] = 0;var got: Dictionary = m.erosion.cast(m, 0);check(got.star == 2 and got.star0 == 0, "★1이 ★3으로");var up: Dictionary = {"star": 2, "star0": 0, "grade": 0};check(m.V.soul_of(up) == m.V.soul_of({"star": 0, "grade": 0}), "비늘조각은 원래 별로")
func _land(gate := false) -> void: m.S.merge({"grade": 0, "lf": 1.0, "judge": "GREAT", "len": 30.0, "size": 1, "gate": gate}, true);m.start_fight();m.S.tut = false;m.start_catch()
func _gates() -> void:
	var e = m.erosion;e.restore({}, false);check(e.opened == 0 and e.zone == 0, "처음에는 타일 바다만");place(0)
	e.go(m, 1);check(e.zone == 0, "닫힌 구역에는 못 간다");check(not e.gate_ready(m), "아직 문지기가 없다")
	m.S = {"phase": "wait", "sp": 41, "star": 0, "owner": false};_land();check(e.gauge[0] == 1.0, "한 마리에 한 칸")
	e.gauge[0] = 200.0;check(e.gate_ready(m), "가득 차면 문지기");m.S = {"phase": "wait", "sp": 41, "star": 0, "grade": 0, "owner": false, "judge": "GREAT"};e.hook(m);check(m.S.sp == 57 and m.S.star == 3 and m.S.gate, "유리타일돌돔이 문다")
	m.S.len = 40.0;m.start_fight();m.S.tut = false;m.fail("시험");check(e.opened == 0 and is_equal_approx(e.gauge[0], 180.0), "놓치면 조금 준다 %s" % str(e.gauge[0]))
	m.S = {"phase": "wait", "sp": 57, "star": 3, "star0": 3, "owner": false};_land(true);check(e.opened == 1, "잡으면 침식 지대가 열린다");check(m.S.extras.any(func(x): return "열렸어요" in x[1]), "결과 카드에 알린다")
	place(1);e.gauge[1] = 74.0;m.S = {"phase": "wait", "sp": 120, "star": 1, "star0": 0, "owner": false};_land();check(e.step[1] == 1, "한 칸이 차면 다섯 종이 더 풀린다")
	e.gauge[1] = 300.0;m.S = {"phase": "wait", "sp": 121, "star": 1, "grade": 0, "owner": false, "judge": "GREAT"};e.hook(m);check(m.S.sp == 138, "침식 대왕장어가 문다");m.S.sp = 138;_land(true);check(e.opened == 2, "오류 구역이 열린다")
	place(2);check(e.owner_sp(m) == 159 and not e.gate_ready(m), "오류 구역의 주인");var p: int = m.pearl
	for q in 20: m.DEX[m.fish_key(140 + q)] = [0]
	m.S.extras = [];e.reward(m);e.reward(m);check(m.pearl == p + 80 and e.paid[2], "도감 보상은 한 번만")
	e.restore({}, true);check(e.opened == 2 and e.zone == 0 and e.step == [0, 0, 0], "4번을 연 사람은 다 열린 채로");e.restore({"opened": 1}, true);check(e.opened == 1, "이 기능이 생긴 뒤의 저장은 스스로 연 만큼만");e.restore({"opened": 9, "zone": -4, "gauge": "x", "step": [1], "paid": [1, 1, 1, 1]}, false);check(e.opened == 2 and e.zone == 0 and e.gauge == [0.0, 0.0, 0.0] and e.step == [1, 0, 0], "망가진 저장은 다듬는다")
func _save() -> void:
	m.erosion.restore({"opened": 2, "zone": 2, "gauge": [200, 300, 120], "step": [0, 3, 1]}, false);m.aqua[0] = {"sp": 125, "star": 1, "star0": 0, "grade": 1, "len": 20.0, "w": 100.0, "price": 900};m.bag = [{"sp": 145, "star": 2, "star0": 0, "grade": 0, "len": 20.0, "w": 100.0, "price": 900}]
	check(m._save_game(), "저장");var d := read();check(int(d.aqua[0].sp) == 45 and int(d.aqua[0].zone) == 1, "위젯이 읽는 수족관에는 원래 번호로 적는다");check(int(m.aqua[0].sp) == 125, "게임 안의 수족관은 그대로")
	m.erosion.restore({}, false);m.aqua[0] = null;m._load_game();check(m.erosion.zone == 2 and m.erosion.gauge[2] == 120.0, "구역이 남는다");check(int(m.aqua[0].sp) == 125 and not m.aqua[0].has("zone") and int(m.bag[0].sp) == 145, "물고기가 돌아온다")
func _bundle() -> void:
	m.active_region = 2;m.bag = [{"sp": 140, "star": 2, "star0": 0, "grade": 0, "len": 20.0, "w": 10.0, "price": 500}];check(m.progression.matching_bag(m, 2, 0, 0) == [0], "오류 망둥어도 타일 바다 번들에 낼 수 있다");m.bag = []
func _robot() -> void:
	var r = m.capture_robot;r.owned = true;r.enabled = true;r.fish = [];r.job = {};r.escrow = 0.0;m.pond_stock = 20.0;place(2);r.update(m, 500.0);check(r.job.is_empty() and m.pond_stock == 20.0 and r.state(m) == "error", "오류 구역에서는 멈춘다")
	check("가동 불가" in r.words(m)[0] and "침식" in r.words(m)[0], "까닭을 알린다");place(1);r.update(m, 1.0);check(int(r.job.sp) >= 120 and int(r.job.sp) < 140 and r.state(m) == "work" and r.valid_fish(r.job), "침식 지대에서는 침식 물고기를 잡는다")
	check(m.FISH_NAME[int(r.job.sp)] in r.words(m)[0], "무엇을 잡는지 알린다");var name: String = m.FISH_NAME[int(r.job.sp)];r.update(m, 3600.0);check(r.state(m) == "got" and name in r.words(m)[0] and r.fish.size() >= 1, "잡은 것을 알린다");r.flash = 0.0;r.enabled = false;check(r.state(m) == "off", "꺼짐")
	r.enabled = true;for sp in range(0, 160): r.job = {"sp": sp, "star": 0, "grade": 0, "w": 1.0, "price": 1};check(m._text_w(r.short(m)[0], 9) <= r.BUBBLE - 36.0, "말풍선에 이름이 다 들어간다 %s" % m.FISH_NAME[sp])
	r.job = {};while r.fish.size() < r.CAPS[r.capacity]: r.fish.append(r.fish[0].duplicate())
	check(r.state(m) == "full", "가득");r.fish = [];m.pond_stock = 0.0;r.job = {};r.escrow = 0.0;check(r.state(m) == "wait", "어장이 빔")
	for st in 2:
		place([1, 2][st]);m.ui_commands = [];m.text_items = [];r.draw_surface(m);var box: Rect2 = r.surface_layout(m).bubble;check(box.position.x >= 150 and box.end.x <= 270, "말풍선이 화면 안")
		r.opened = true;for h in [480.0, 585.0, 660.0]: m.ui_commands = [];m.text_items = [];r.draw_panel(m, h);for key in r.rects: check(Rect2(0, 0, 270, h).encloses(r.rects[key]), "로봇 창 단추 %s" % key)
		r.opened = false
func _glitch() -> void:
	var V = m.moves;check(not V.vocabulary(5, 100, 4).has("glitch"), "다른 낚시터에는 오류가 없다")
	for z in [0, 1, 2]:
		place(z);m.S = {"phase": "wait", "sp": [41, 121, 141][z], "star": z, "star0": 0, "grade": 0, "lf": 1.0, "size": 1, "judge": "GREAT", "owner": false, "len": 30.0};m.start_fight();m.S.tut = false;var n := 0
		for i in 600: m.S.lastMove = "";m.S.lastMove2 = "";n += int(V.choose(m) == "glitch")
		check((n == 0) == (z == 0), "침식된 구역에만 있다 %d %d" % [z, n])
	m.S.tier = 1;V.act(m, "glitch");check(V.want(m.S) == "hold", "멈춘 동안 감는다");m.S.glT = V.glitch_span(m.S) - 0.1;check(V.want(m.S) == "rel" and m.fight_telegraph.word(m) == "떼!", "깨질 때 뗀다")
	var from := Vector2(m.S.fx, m.S.fy);V.update(m, 0.2);check(from.distance_to(Vector2(m.S.fx, m.S.fy)) > 30.0 and m.S.fy > m.WATER + 40 and m.S.fy < m.uw_bot, "다른 자리로 튄다")
	for n in [1, 2, 3]: check(m.book.length("glitch", n) > 3.0, "몸짓 도감 %d단계" % n)
func _screens() -> void:
	var ui = m.erosion.ui
	for h in [480, 585, 660, 720]:
		root.size = Vector2i(270, h);ui.opened = true;m.ui_commands = [];m.text_items = [];ui.draw_panel(m, m.erosion)
		for key in ui.rects: if ui.rects[key].has_area(): check(Rect2(0, 0, 270, m.get_viewport_rect().size.y).encloses(ui.rects[key]), "구역 창 단추 %s %d" % [key, h])
	root.size = Vector2i(270, 660);place(2);ui.opened = true;ui.draw_panel(m, m.erosion);m.press(ui.rects.go1.get_center());check(m.erosion.zone == 1 and not ui.opened, "눌러서 구역을 옮긴다");m.trans = {};place(1)
	m.S = {"phase": "idle"};m.tip_t = 0.0;m.ui_commands = [];m.text_items = [];ui.draw(m, m.erosion);check(ui.chip.has_area(), "이름표");m.press(ui.chip.get_center());check(ui.opened, "이름표를 누르면 열린다");check(preload("res://addons/reservoir/back_navigation.gd").close_top(m) and not ui.opened, "뒤로 가기로 닫는다")
	m.active_region = 1;m._layout();ui.draw(m, m.erosion);check(not ui.chip.has_area() and m.erosion.here(m) == 0, "다른 낚시터에는 없다")
