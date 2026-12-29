extends SceneTree
# 5번 낚시터 정전 구역·해구(2.49): 물고기 40종, 값과 별, 탐사도와 문지기, 저장, 번들, 위젯, 포획 로봇, 큰 그림, 입질과 흔들림, 주인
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
	m.region_shop.unlocked = [0, 1, 2, 3, 4];m.rod_lv = 4;m.active_region = 4;seed(7)
	for slot in 4: m.parts_owned.append(m.region_shop.part_key(4, slot))
	m.equipment.active_parts = [];for slot in 4: m.equipment.active_parts.append(m.region_shop.part_key(4, slot))
	_species();_prices();_cast();_gates();_save();_bundle();_robot();_giant();_show();_owners();_screens()
	print("ABYSS_VERIFY failures=", failures);quit(0 if failures.is_empty() else 1)

func _species() -> void:
	var C = m.CATALOG
	for sp in range(160, 200):
		check(C.NAMES[sp].ends_with(C.NAMES[C.base(sp)]) and C.base(sp) >= 80 and C.base(sp) < 100 and C.scenery(sp) == 4, "이름과 원래 물고기 %d" % sp);check(C.star_of(sp) == maxi(C.star_of(sp % 20), sp / 20 - 7), "별 %d" % sp);check(C.zone(sp) == sp / 20 - 7, "구역 %d" % sp)
		check(m.rift_art.has_species(sp) and not C.tile_art(sp) and m.species_max_cm(sp) > m.FISH_LEN[sp], "그림과 가장 긴 길이 %d" % sp)
	for sp in range(120, 160): check(C.scenery(sp) == 2 and C.zone(sp) == sp / 20 - 5 and C.tile_art(sp), "타일 바다 구역은 그대로 %d" % sp)
func _prices() -> void:
	var B: Array = m.FISH_ECONOMY.BASE;var S: Array = m.CATALOG.BY_STAR;var P: Array = m.OTHER_REGION_STAR_P;var avg := [0.0, 0.0, 0.0, 0.0]
	for i in 4:
		var row: Array = B[[4, 8, 9, 5][i]]
		for star in 4: for q in S[star]: avg[i] += float(P[star]) * float(row[q]) / S[star].size()
	check(absf(avg[1] / avg[0] - 2.0) < 0.04 and absf(avg[2] / avg[0] - 3.0) < 0.04, "평균 값 2배와 3배 %s" % str(avg));check(avg[2] < avg[3], "6번 낚시터보다 싸다")
	for z in [1, 2]:      # 화면에 보이는 별끼리 견준다. 해구의 ★3은 6번의 가장 싼 ★3보다도 싸다
		for q in 20: var star: int = m.CATALOG.star_of(z * 20 + 140 + q);check(B[z + 7][q] < S[star].map(func(k): return B[5][k]).min(), "같은 별은 6번을 넘지 않는다 %d-%d" % [z, q])
	for q in 20: check(B[4][q] < B[8][q] and B[8][q] < B[9][q], "깊을수록 비싸다 %d" % q)
func _cast() -> void:
	for z in [1, 2]:
		place(z);m.erosion.step[z] = 0;var seen := {};var stars := {}
		for i in 400: m.start_cast();m.pond_stock = 30.0;m.start_wait();seen[int(m.S.sp)] = 1;stars[int(m.S.star)] = 1
		check(seen.size() == 5 and seen.keys().all(func(sp): return sp >= m.abyss.FIRST[z] and sp < m.abyss.FIRST[z] + 19), "첫 칸에는 다섯 종만 %s" % str(seen.keys()));check(stars.keys().min() >= z, "낮은 별은 나오지 않는다")
	place(0);m.start_wait();check(m.S.sp >= 80 and m.S.sp < 100 or m.S.get("guest", false), "사무실은 그대로")
func _land(gate := false) -> void: m.S.merge({"grade": 0, "lf": 1.0, "judge": "GREAT", "len": 30.0, "size": 1, "gate": gate}, true);m.start_fight();m.S.tut = false;m.start_catch()
func _gates() -> void:
	var e = m.abyss;var tiles: Dictionary = m.tiles.serialize();e.restore({}, false);place(0);check(m.erosion == e, "5번에서는 심해 구역을 쓴다")
	e.gauge[0] = e.NEED[0];m.S = {"phase": "wait", "sp": 81, "star": 0, "grade": 0, "owner": false, "judge": "GREAT"};e.hook(m);check(m.S.sp == 97, "산갈치가 문다");_land(true);check(e.opened == 1, "정전 구역이 열린다")
	place(1);e.gauge[1] = e.NEED[1];m.S = {"phase": "wait", "sp": 161, "star": 1, "grade": 0, "owner": false, "judge": "GREAT"};e.hook(m);check(m.S.sp == 178, "야광 메가마우스가 문다");_land(true);check(e.opened == 2, "해구가 열린다")
	place(2);check(e.owner_sp(m) == 199, "해구의 주인");for q in 20: m.DEX[m.fish_key(180 + q)] = [0]
	var p: int = m.pearl;m.S.extras = [];e.reward(m);e.reward(m);check(m.pearl == p + e.REWARD[2], "도감 보상은 한 번만");check(m.tiles.serialize() == tiles, "타일 바다의 구역은 건드리지 않는다")
	e.restore({}, true);check(e.opened == 2 and e.zone == 0, "6번을 연 사람은 다 열린 채로")
	check(m.lantern.strength(m) == 1.0 or e.here(m) == 0, "랜턴");e.zone = 1;m.environment.set_hour(12.0);check(m.lantern.strength(m) == 1.0 and m.environment.night_strength() == 1.0 and not m.weather.active(m), "정전 구역은 낮에도 랜턴을 켠다")
func _save() -> void:
	m.tiles.restore({"opened": 1, "zone": 1, "gauge": [200, 90, 0], "step": [0, 1, 0]}, false);m.abyss.restore({"opened": 2, "zone": 2, "gauge": [m.abyss.NEED[0], m.abyss.NEED[1], 120], "step": [0, 3, 1]}, false);m.aqua[0] = {"sp": 165, "star": 1, "star0": 0, "grade": 1, "len": 20.0, "w": 100.0, "price": 900};m.aqua[1] = {"sp": 192, "star": 2, "star0": 0, "grade": 1, "len": 20.0, "w": 100.0, "price": 900};m.bag = [{"sp": 185, "star": 2, "star0": 0, "grade": 0, "len": 20.0, "w": 100.0, "price": 900}]
	check(m._save_game(), "저장");var d := read();check(int(d.aqua[0].sp) == 85 and int(d.aqua[1].sp) == 92, "위젯이 읽는 수족관에는 원래 번호로 적는다")
	m.abyss.restore({}, false);m.tiles.restore({}, false);m.aqua[0] = null;m.aqua[1] = null;m._load_game();check(m.abyss.zone == 2 and m.abyss.gauge[2] == 120.0 and m.tiles.zone == 1 and m.tiles.gauge[1] == 90.0, "두 낚시터의 구역이 따로 남는다");check(int(m.aqua[0].sp) == 165 and int(m.aqua[1].sp) == 192 and int(m.bag[0].sp) == 185, "물고기가 돌아온다 %s" % str([m.aqua[0], m.aqua[1]]))
func _bundle() -> void:
	m.active_region = 4;var need: String = str(m.progression.bundle_targets(4, 0)[0].species);var local := int(need.right(2));m.bag = [{"sp": 180 + local, "star": 2, "star0": 0, "grade": 4, "len": 20.0, "w": 10.0, "price": 500}];check(m.progression.matching_bag(m, 4, 0, 0) == [0], "거대 물고기도 심해 번들에 낼 수 있다 %s" % need);m.bag = []
func _robot() -> void:
	var r = m.capture_robot;r.owned = true;r.enabled = true;r.fish = [];r.job = {};r.escrow = 0.0;m.pond_stock = 20.0;place(2);r.update(m, 500.0);check(r.job.is_empty() and r.state(m) == "error" and "수압" in r.words(m)[0], "해구에서는 수압으로 멈춘다");m.ui_commands = [];r.draw_surface(m)
	place(1);r.update(m, 1.0);check(int(r.job.sp) >= 160 and int(r.job.sp) < 180 and r.valid_fish(r.job), "정전 구역에서는 야광 물고기를 잡는다");for sp in range(160, 200): r.job = {"sp": sp, "star": 1, "grade": 0, "w": 1.0, "price": 1};check(m._text_w(r.short(m)[0], 9) <= r.BUBBLE - 36.0, "말풍선에 이름이 다 들어간다 %s" % m.FISH_NAME[sp])
	r.job = {};r.enabled = false
func _giant() -> void:
	var a = m.rift_art;for sp in range(180, 200):
		a.huge = -1;var low: float = a.source_rect(sp, 0.0).size.x;a.huge = sp;var tall: Rect2 = a.source_rect(sp, 0.0);check(tall.size.x > low * 2.3 and a.texture(sp).get_width() >= tall.end.x, "겨룰 때는 큰 그림 %d" % sp);check(a.snapped_length(sp, m._fight_body_length(sp, 1.3, 3)) >= tall.size.x * 0.5 - 1.0, "그림 한 점이 화면 한 점 %d" % sp)
		for t in [0.0, 0.5, 1.1]: check(m.bite_preview.mouth_uv(m, sp, t).x * a.texture(sp).get_width() < a.source_rect(sp, t).position.x + tall.size.x * 0.35, "입은 앞쪽에 있다 %d" % sp)
	a.huge = -1;place(2);m.S = {"phase": "wait", "sp": 195, "star": 2, "star0": 0, "grade": 0, "lf": 1.0, "size": 1, "judge": "GREAT", "owner": false, "len": 60.0, "biteAt": m.clock - 0.1, "realUntil": m.clock + 2.0, "fakes": []}
	m.ui_commands = [];m._draw_bite_shadow(0.0, 200.0, 5.0);check(a.huge == 195 and not m.ui_commands.is_empty(), "입질부터 큰 그림");m.start_fight();m.S.tut = false;m._draw_fight(16.0, Vector2(90, 200));m._draw_fight(32.0, Vector2(90, 200));check(m.fish_mouth.x < float(m.S.fx) and m.fish_mouth.y > m.WATER, "줄이 입에 닿는다")
	m.S.phase = "result";m.abyss.update(m);check(a.huge == -1, "끝나면 작은 그림");m.S = {"phase": "idle"}
func _show() -> void:
	place(2);m.S = {"phase": "hook", "sp": 191, "star": 2, "star0": 1, "grade": 0, "lf": 1.0, "size": 1, "owner": false, "pos": 0.5, "zc": 0.5, "quickHook": false};m.hook_tap();check(is_equal_approx(m.abyss.lurched, m.ui_clock), "거대 물고기가 물면 화면이 기운다")
	check(absf(m.abyss.lean(0.05)) > 0.03 and m.abyss.lean(m.abyss.LURCH + 0.01) == 0.0, "곧 바로 선다");m.ui_clock += 0.12;m.abyss.update(m);m.ui_clock += 3.0;m.abyss.update(m);check(not m.abyss.rolling, "화면이 제자리로 돌아온다")
	place(1);m.S = {"phase": "wait", "sp": 170, "star": 2, "star0": 1, "grade": 0, "size": 1, "biteAt": m.clock + 1.0, "fakes": []};m.ui_commands = [];m._draw_bite_shadow(0.0, 200.0, 0.0);check(m.ui_commands.size() >= 9, "야광 불빛이 다가온다")
	var o = m.environment.office;check(m.abyss.wall.visible and not o.lights.visible, "정전 구역의 배경");place(0);check(not m.abyss.wall.visible and o.lights.visible, "사무실로 돌아오면 불이 켜진다")
func _owners() -> void:
	for z in [1, 2]:
		place(z);m.S = {"phase": "pre", "sp": m.abyss.owner_sp(m), "star": 4, "star0": 4, "grade": 0, "lf": 1.0, "size": 1, "judge": "GREAT", "owner": true, "owner_region": 4, "len": 400.0, "t": 0.0, "encounter_at": m.clock + z};check(m.boss.arena_of(m) == 8 + z, "구역마다 다른 싸움터")
		for i in 40: m.S.t += 0.08;m.boss.update(m, 0.08);m.ui_commands = [];m.text_items = [];m.boss.entrance(m);m.boss.draw_hud(m)
		check(m.boss.PLACE[8 + z] == m.abyss.NAMES[z], "싸움터 이름");m.boss.stop()
	m.S = {"phase": "idle"}
func _screens() -> void:
	var ui = m.abyss.ui;m.abyss.opened = 2
	for h in [480, 585, 660, 720]:
		root.size = Vector2i(270, h);ui.opened = true;m.ui_commands = [];m.text_items = [];ui.draw_panel(m, m.abyss)
		for key in ui.rects: if ui.rects[key].has_area(): check(Rect2(0, 0, 270, m.get_viewport_rect().size.y).encloses(ui.rects[key]), "구역 창 단추 %s %d" % [key, h])
		for it in m.text_items: check(it[1].x >= 0.0, "글이 화면 안 %s" % it[2])
	root.size = Vector2i(270, 660);place(2);ui.opened = true;ui.draw_panel(m, m.abyss);m.press(ui.rects.go1.get_center());check(m.abyss.zone == 1 and not ui.opened, "눌러서 구역을 옮긴다");m.trans = {}
	for part in [m.abyss.WORDS.what, m.abyss.WORDS.lock, m.abyss.WORDS.note]: for w in part: check(m._text_w(w, 9) <= 138.0 or w == part[2] and m._text_w(w, 8) <= 140.0, "창 글이 한 줄에 들어간다 %s" % w)
	m.personal_dex.open(m);check(m.personal_dex.region == 8 and m.personal_dex.area_ids().size() == 20, "도감이 정전 구역으로 열린다");m.ui_commands = [];m.text_items = [];m.personal_dex.draw(m, 660.0);check(m.personal_dex.rects.zones.size() == 3, "도감 구역 세 개");m.personal_dex.opened = false
