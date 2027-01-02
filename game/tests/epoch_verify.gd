extends SceneTree
# 4번 낚시터 태고의 바다·멈춘 미래(2.51): 물고기 40종, 그림과 헤엄, 값과 별, 게이지와 문지기, 저장, 번들, 위젯, 포획 로봇, 시간 연출, 주인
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
	m.region_shop.unlocked = [0, 1, 2, 3];m.rod_lv = 3;m.active_region = 3;seed(7)
	for slot in 4: m.parts_owned.append(m.region_shop.part_key(3, slot))
	m.equipment.active_parts = [];for slot in 4: m.equipment.active_parts.append(m.region_shop.part_key(3, slot))
	_species();_art();_prices();_cast();_gates();_save();_bundle();_robot();_time();_owners();_screens()
	print("EPOCH_VERIFY failures=", failures);quit(0 if failures.is_empty() else 1)

func _species() -> void:
	var C = m.CATALOG
	for sp in range(200, 240):
		check(C.NAMES[sp].ends_with(C.NAMES[C.base(sp)]) and C.base(sp) == 60 + sp % 20 and C.scenery(sp) == 3, "이름과 원래 물고기 %d" % sp);check(C.star_of(sp) == maxi(C.star_of(sp % 20), sp / 20 - 9), "별 %d" % sp);check(C.zone(sp) == sp / 20 - 9, "구역 %d" % sp)
		check(m.species_max_cm(sp) == m.species_max_cm(C.base(sp)) and m._fight_body_length(sp, 1.2, 2) == m._fight_body_length(C.base(sp), 1.2, 2), "원래 물고기와 같은 크기 %d" % sp)
	for sp in range(120, 200): check(C.scenery(sp) == (2 if sp < 160 else 4), "다른 낚시터의 구역은 그대로 %d" % sp)
func _art() -> void:      # 그림이 판 밖으로 잘리지 않고, 열여섯 장면이 서로 다르다
	var a = m.rift_art
	for sp in range(200, 240):
		check(a.has_species(sp) and int(a.entry(sp).frames) == 16, "그림 %d" % sp);var ink: Image = a.texture(sp).get_image();if ink.is_compressed(): ink.decompress()
		var size := Vector2i(int(a.entry(sp).canvas[0]), int(a.entry(sp).canvas[1]));check(ink.get_size() == size * 4, "판 크기 %d" % sp);var seen := {}
		for f in 16:
			var cell := ink.get_region(Rect2i(Vector2i(f % 4, f / 4) * size, size));var used := cell.get_used_rect();var src: Rect2 = a.source_rect(sp, (f + 0.5) / float(a.entry(sp).fps));seen[cell.get_data().hex_encode().md5_text()] = 1
			check(src.encloses(Rect2(Vector2(f % 4, f / 4) * Vector2(size) + Vector2(used.position), used.size)) and used.size.x > 90, "장면이 잘리지 않는다 %d-%d" % [sp, f])
		check(seen.size() >= 8, "헤엄친다 %d %d" % [sp, seen.size()])
		for t in [0.0, 0.4, 0.8]: check(m.bite_preview.mouth_uv(m, sp, t).x * a.texture(sp).get_width() < a.source_rect(sp, t).position.x + a.source_rect(sp, t).size.x * 0.35 or sp % 20 == 4, "입은 앞쪽에 있다 %d" % sp)
func _prices() -> void:
	var B: Array = m.FISH_ECONOMY.BASE;var S: Array = m.CATALOG.BY_STAR;var P: Array = m.OTHER_REGION_STAR_P;var avg := [0.0, 0.0, 0.0, 0.0]
	for i in 4:
		var row: Array = B[[3, 10, 11, 4][i]]
		for star in 4: for q in S[star]: avg[i] += float(P[star]) * float(row[q]) / S[star].size()
	check(absf(avg[1] / avg[0] - 1.5) < 0.03 and absf(avg[2] / avg[0] - 2.0) < 0.03, "평균 값 1.5배와 2배 %s" % str(avg));check(avg[2] < avg[3], "5번 낚시터보다 싸다")
	for z in [1, 2]:
		for q in 20: var star: int = m.CATALOG.star_of(180 + z * 20 + q);check(B[z + 9][q] < S[star].map(func(k): return B[4][k]).min(), "같은 별은 5번을 넘지 않는다 %d-%d" % [z, q])
	for q in 20: check(B[3][q] < B[10][q] and B[10][q] < B[11][q], "깊을수록 비싸다 %d" % q)
func _cast() -> void:
	for z in [1, 2]:
		place(z);m.erosion.step[z] = 0;var seen := {};var stars := {}
		for i in 400: m.start_cast();m.pond_stock = 30.0;m.start_wait();seen[int(m.S.sp)] = 1;stars[int(m.S.star)] = 1
		check(seen.size() == 5 and seen.keys().all(func(sp): return sp >= m.epoch.FIRST[z] and sp < m.epoch.FIRST[z] + 19), "첫 칸에는 다섯 종만 %s" % str(seen.keys()));check(stars.keys().min() >= z, "낮은 별은 나오지 않는다")
	place(0);m.start_wait();check(m.S.sp >= 60 and m.S.sp < 80 or m.S.get("guest", false), "균열 해역은 그대로")
func _land(gate := false) -> void: m.S.merge({"grade": 0, "lf": 1.0, "judge": "GREAT", "len": 30.0, "size": 1, "gate": gate}, true);m.start_fight();m.S.tut = false;m.start_catch()
func _gates() -> void:
	var e = m.epoch;var others := [m.tiles.serialize(), m.abyss.serialize()];e.restore({}, false);place(0);check(m.erosion == e, "4번에서는 시간의 구역을 쓴다")
	e.gauge[0] = e.NEED[0];m.S = {"phase": "wait", "sp": 61, "star": 0, "grade": 0, "owner": false, "judge": "GREAT"};e.hook(m);check(m.S.sp == 77, "차원창 청새치가 문다");_land(true);check(e.opened == 1, "태고의 바다가 열린다")
	place(1);e.gauge[1] = e.NEED[1];m.S = {"phase": "wait", "sp": 201, "star": 1, "grade": 0, "owner": false, "judge": "GREAT"};e.hook(m);check(m.S.sp == 218 and m.FISH_NAME[218] == "화석 균열유리 상어", "화석 상어가 문다");_land(true);check(e.opened == 2, "멈춘 미래가 열린다")
	place(2);check(e.owner_sp(m) == 239, "멈춘 미래의 주인");for q in 20: m.DEX[m.fish_key(220 + q)] = [0]
	var p: int = m.pearl;m.S.extras = [];e.reward(m);e.reward(m);check(m.pearl == p + e.REWARD[2], "도감 보상은 한 번만");check([m.tiles.serialize(), m.abyss.serialize()] == others, "3번과 5번의 구역은 건드리지 않는다")
	e.restore({}, true);check(e.opened == 2 and e.zone == 0, "5번을 연 사람은 다 열린 채로")
	m.environment.set_hour(12.0);check(m.lantern.strength(m) == 0.0, "균열 해역의 낮에는 랜턴을 끈다");place(2);check(m.lantern.strength(m) > 0.5 and m.environment.night_strength() == 1.0 and not m.weather.active(m), "멈춘 미래는 늘 밤이고 날씨가 없다")
func _save() -> void:
	m.tiles.restore({"opened": 1, "zone": 1, "gauge": [200, 90, 0], "step": [0, 1, 0]}, false);m.epoch.restore({"opened": 2, "zone": 2, "gauge": [m.epoch.NEED[0], m.epoch.NEED[1], 120], "step": [0, 3, 1]}, false);m.aqua[0] = {"sp": 205, "star": 1, "star0": 0, "grade": 1, "len": 20.0, "w": 100.0, "price": 900};m.aqua[1] = {"sp": 232, "star": 2, "star0": 0, "grade": 1, "len": 20.0, "w": 100.0, "price": 900};m.bag = [{"sp": 225, "star": 2, "star0": 0, "grade": 0, "len": 20.0, "w": 100.0, "price": 900}]
	check(m._save_game(), "저장");var d := read();check(int(d.aqua[0].sp) == 65 and int(d.aqua[1].sp) == 72, "위젯이 읽는 수족관에는 원래 번호로 적는다")
	m.epoch.restore({}, false);m.tiles.restore({}, false);m.aqua[0] = null;m.aqua[1] = null;m._load_game();check(m.epoch.zone == 2 and m.epoch.gauge[2] == 120.0 and m.tiles.zone == 1 and m.tiles.gauge[1] == 90.0, "낚시터마다 구역이 따로 남는다");check(int(m.aqua[0].sp) == 205 and int(m.aqua[1].sp) == 232 and int(m.bag[0].sp) == 225, "물고기가 돌아온다 %s" % str([m.aqua[0], m.aqua[1]]))
func _bundle() -> void:
	m.active_region = 3;var need: String = str(m.progression.bundle_targets(3, 0)[0].species);var local := int(need.right(2));m.bag = [{"sp": 220 + local, "star": 2, "star0": 0, "grade": 4, "len": 20.0, "w": 10.0, "price": 500}];check(m.progression.matching_bag(m, 3, 0, 0) == [0], "기계 물고기도 균열 번들에 낼 수 있다 %s" % need);m.bag = []
func _robot() -> void:
	var r = m.capture_robot;r.owned = true;r.enabled = true;r.fish = [];r.job = {};r.escrow = 0.0;m.pond_stock = 20.0;place(2);r.update(m, 500.0);check(r.job.is_empty() and r.state(m) == "error" and "시간 멈춤" in r.words(m)[0], "멈춘 미래에서는 로봇도 멈춘다");m.ui_commands = [];r.draw_surface(m)
	place(1);r.update(m, 1.0);check(int(r.job.sp) >= 200 and int(r.job.sp) < 220 and r.valid_fish(r.job), "태고의 바다에서는 화석을 잡는다");for sp in range(200, 240): r.job = {"sp": sp, "star": 1, "grade": 0, "w": 1.0, "price": 1};check(m._text_w(r.short(m)[0], 9) <= r.BUBBLE - 36.0, "말풍선에 이름이 다 들어간다 %s" % m.FISH_NAME[sp])
	r.job = {};r.enabled = false
func _time() -> void:
	var e = m.epoch;var o = m.environment.rift;place(2);check(e.wall.visible and e.life.visible and not o.layers.rocks.visible and not o.vein.visible, "멈춘 미래의 배경")
	e.struck = -99.0;check(e.pace(15.0) == e.pace(20.5) and e.moving(17.0) == 0.0, "시간이 멈춰 있다");check(e.pace(21.5) - e.pace(20.5) > 0.9, "이따금 한 칸 흐른다")
	m.S = {"phase": "hook", "sp": 231, "star": 2, "star0": 1, "grade": 0, "lf": 1.0, "size": 1, "owner": false, "pos": 0.5, "zc": 0.5, "quickHook": false};m.hook_tap();check(is_equal_approx(e.struck, m.ui_clock), "물면 시간이 튄다");check(e.still(0.2) > 0.9 and e.still(1.0) == 0.0, "색이 빠졌다가 돌아온다");m.ui_clock += 0.2;e.update(m);check(float(e.wall.material.get_shader_parameter("still")) > 0.5, "배경의 색이 빠진다")
	place(0);e.struck = -99.0;m.S = {"phase": "hook", "sp": 61, "star": 0, "star0": 0, "grade": 0, "lf": 1.0, "size": 1, "owner": false, "pos": 0.5, "zc": 0.5, "quickHook": false};m.hook_tap();check(e.struck == -99.0 and not e.wall.visible and o.layers.rocks.visible and o.vein.visible and o.back.visible, "균열 해역은 그대로");m.S = {"phase": "idle"}
func _owners() -> void:
	for z in [1, 2]:
		place(z);m.S = {"phase": "pre", "sp": m.epoch.owner_sp(m), "star": 4, "star0": 4, "grade": 0, "lf": 1.0, "size": 1, "judge": "GREAT", "owner": true, "owner_region": 3, "len": 400.0, "t": 0.0, "encounter_at": m.clock + z};check(m.boss.arena_of(m) == 10 + z, "구역마다 다른 싸움터")
		for i in 40: m.S.t += 0.08;m.boss.update(m, 0.08);m.ui_commands = [];m.text_items = [];m.boss.entrance(m);m.boss.draw_hud(m)
		check(m.boss.PLACE[10 + z] == m.epoch.NAMES[z] and m.boss.TONE.size() == 13 and m.boss.COIL.size() == 13 and m.boss.CRY.size() == 13 and m.boss.FURY.size() == 13 and m.boss.LINE.size() == 13, "싸움터 이름");m.boss.stop()
	m.S = {"phase": "idle"}
func _screens() -> void:
	var ui = m.epoch.ui;m.epoch.opened = 2
	for h in [480, 585, 660, 720]:
		root.size = Vector2i(270, h);ui.opened = true;m.ui_commands = [];m.text_items = [];ui.draw_panel(m, m.epoch)
		for key in ui.rects: if ui.rects[key].has_area(): check(Rect2(0, 0, 270, m.get_viewport_rect().size.y).encloses(ui.rects[key]), "구역 창 단추 %s %d" % [key, h])
		for it in m.text_items: check(it[1].x >= 0.0, "글이 화면 안 %s" % it[2])
	root.size = Vector2i(270, 660);place(2);ui.opened = true;ui.draw_panel(m, m.epoch);m.press(ui.rects.go1.get_center());check(m.epoch.zone == 1 and not ui.opened, "눌러서 구역을 옮긴다");m.trans = {}
	for part in [m.epoch.WORDS.what, m.epoch.WORDS.lock, m.epoch.WORDS.note]: for w in part: check(m._text_w(w, 9) <= 138.0 or w == part[2] and m._text_w(w, 8) <= 140.0, "창 글이 한 줄에 들어간다 %s" % w)
	m.personal_dex.open(m);check(m.personal_dex.region == 10 and m.personal_dex.area_ids().size() == 20, "도감이 태고의 바다로 열린다");m.ui_commands = [];m.text_items = [];m.personal_dex.draw(m, 660.0);check(m.personal_dex.rects.zones.size() == 3, "도감 구역 세 개");m.personal_dex.opened = false
