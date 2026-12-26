extends SceneTree
# 2.40 펫 오두막: 진주밭에서 펫들이 일하는 움직임, 네 칸의 단추, 뽑기 연출이 등급마다 끝까지 가고 건너뛰어지는지
var failures: Array = []
func check(ok: bool, label: String) -> void:
	if not ok: failures.append(label)
func _initialize() -> void: call_deferred("run")
func draw(u) -> void: u.queue_redraw();await process_frame;await process_frame
func run() -> void:
	var U = load("res://addons/reservoir/pet_hut/pet_hut_ui.gd");var M = load("res://addons/reservoir/pet_hut/pearl_mine.gd");var S = load("res://addons/reservoir/pet_hut/pet_stage.gd")
	# 펫 스물둘 모두 캐는 동작과 닿는 자리가 있다
	for k in U.PETS:
		check(M.DIG.has(k) and M.DIG[k][0] >= 0 and M.DIG[k][0] <= 8, "캐는 자리 " + k)
		for kind in ["dig", "fx_dig", "move", "fx_move", "fx_rv"]: check(ResourceLoader.exists("res://art/pet_hut/pets/%s_%s.png" % [k, kind]), "그림 %s %s" % [k, kind])
		check(S.scene(k) != null and S.scene(k).get_size() == S.SIZE, "등장 풍경 " + k)      # 뽑기에서 나오는 곳이자 보관함의 무대
		var a: Texture2D = load("res://art/pet_hut/pets/%s_dig.png" % k);check(a.get_width() == a.get_height() * 9, "아홉 장면 " + k)
	# 어떤 펫이든 조개를 열고, 진주를 이고, 상자에 넣는다. 진주 계산은 시간만큼만 는다
	var u = U.new();u.size = Vector2(270, 660);u.panel_y = 190.0;root.add_child(u);u.set_process(false)
	for i in range(0, U.PETS.size(), 3):
		var trio: Array = U.PETS.slice(i, i + 3);u.counts = {};for k in trio: u.counts[k] = 1
		u._sync_owned();u.equipped = trio.duplicate();u.stored = 0.0;u._reset_pets();var tossed := {};var inside := true;var before: float = u.stored
		for f in 30 * 20:
			u.step(1.0 / 30.0)
			for p in u._mine.pets:
				if p.st == "toss": tossed[p.k] = true
				if p.pos.x < 20.0 or p.pos.x > 218.0 or p.pos.y < 120.0 or p.pos.y > 176.0: inside = false
		check(tossed.size() == trio.size(), "20초 안에 모두 진주를 넣음 %s" % [trio]);check(inside, "풍경 안에서만 다님 %s" % [trio])
		check(absf(u.stored - before - u.rate_per_hour() * 20.0 / 3600.0) < 0.0005, "쌓이는 진주는 그대로 %s" % [trio])
	# 네 칸과 덧창의 누를 자리
	u.counts = {};for k in U.PETS: u.counts[k] = 2
	u._sync_owned();u.equipped = ["d_chick", "ss_storm", "sss_seraph"];u._reset_pets();u.stored = 9.4;u.pearl_total = 500;u.frags = 5000;u.tab = "pets";await draw(u)
	for key in ["tab:pets", "tab:box", "tab:gacha", "tab:plans"]: check(u.rects.has(key) and u.rects[key].size.x >= 44.0 and u.rects[key].size.y >= 36.0, "큰 칸 단추 " + key)
	for i in 3: check(u.rects["slot:%d" % i].size.x >= 60.0, "일하는 펫 칸 %d" % i)
	u.press(u.rects["collect"].get_center());check(u.pearl_total == 509 and absf(u.stored - 0.4) < 0.001 and u._mine.leaving.size() > 0, "진주 받기")
	for f in 60: u.step(1.0 / 30.0)
	check(u._mine.leaving.is_empty(), "날아간 진주가 사라짐")
	u.press(u.rects["slot:1"].get_center());await draw(u);check(u.picker == 1 and u.rects.has("pick:a_owl"), "펫 고르기 열림")
	u.press(u.rects["pick:a_owl"].get_center());await draw(u);check(u.equipped[1] == "a_owl" and u._mine.pets.size() == 3 and u._mine.pets[1].k == "a_owl", "고른 펫이 그 조개로")
	u.press(u.rects["tab:plans"].get_center());await draw(u);check(u.tab == "plans" and u.rects.has("buy") and u.rects.has("bp:a_fennec"), "도면 칸")
	var had: int = u.counts["a_fennec"];u.press(u.rects["bp:a_fennec"].get_center());await draw(u);u.press(u.rects["buy"].get_center());check(u.counts["a_fennec"] == had + 1 and u.frags == 4850, "도면으로 만들기")
	u.press(u.rects["tab:gacha"].get_center());await draw(u);check(u.rects["pull"].size.y >= 40.0 and u.rects["pull10"].size.y >= 40.0, "뽑기 단추")
	u.press(u.rects["odds"].get_center());await draw(u);check(u.show_odds and u.rects.has("odds_close"), "확률 창");u.press(u.rects["odds_close"].get_center());check(not u.show_odds, "확률 창 닫기")
	u.set_process(true)
	# 등급마다 연출이 끝까지 가고, 끝난 뒤 눌러야 닫힌다
	Engine.time_scale = 12.0
	for g in 7:
		var k: String = U.pets_of(g)[0];u._start_slot(k);var opened := false;var spent := 0.0;var early := 0.0
		while u._slot != null and spent < 40.0:
			await process_frame;spent += u.get_process_delta_time()
			if u._machine == null: continue
			if u._machine._rv_open and not opened:
				opened = true;early = spent;var reels = u._machine.reels;var wrong := 0      # 멈춘 릴에 보이는 카드가 정해진 결과와 같은지
				for c in 3: for r in 3:
					var seen: Texture2D = null
					for sp in reels._strips[c].get_children():
						if absf(sp.position.y + reels._strips[c].position.y - reels.cell_size.y * (r + 0.5)) < 2.0: seen = sp.texture
					if seen != reels.symbols[u._machine._grid[r][c]]: wrong += 1
				check(wrong == 0, "%s 등급 멈춘 카드가 결과와 다른 칸 %d" % [U.GRADE_NAME[g], wrong])
			if g >= 4 and u._machine._rv_t >= 0.0 and not u._machine._rv_open: u.press(Vector2(135, 300))      # S 이상은 뚜껑이 열리기 전에 눌러도 넘어가지 않는다
			if u._machine != null and u._machine._rv_wait: u.press(Vector2(135, 300))
		check(opened and u._slot == null, "%s 등급 연출 끝까지 (%.1f초)" % [U.GRADE_NAME[g], spent])
	# 자주 나오는 등급은 도는 중에도, 나온 뒤에도 바로 넘긴다
	u._start_slot("d_chick");var t := 0.0;var spun := false
	while u._slot != null and t < 20.0:
		await process_frame;t += u.get_process_delta_time()
		if u._machine != null and u._machine.reels.spinning: spun = true
		if spun: u.press(Vector2(135, 300))
	check(u._slot == null and t < 6.0, "D 등급은 눌러서 바로 넘김 (%.1f초)" % t)
	Engine.time_scale = 1.0
	# 넘기려고 두드리던 손은 곧바로 다음 뽑기를 사지 않고, 손을 멈췄다 누르면 산다
	u.tab = "gacha";await draw(u);u.pearl_total = 100
	for i in 3: u.press(u.rects["pull"].get_center());await process_frame
	check(u.pearl_total == 100 and u._slot == null, "두드리던 손이 다음 뽑기를 사지 않음 (진주 %d)" % u.pearl_total)
	await create_timer(0.5).timeout;u.press(u.rects["pull"].get_center());check(u.pearl_total == 90 and u._slot != null, "손을 멈췄다 누르면 뽑힘")
	# 연출 층은 어디서도 누름을 가로막지 않는다. 하나라도 막으면 그 자리에서 "화면을 눌러 계속"이 먹지 않는다
	await process_frame;var wall: Array = u._slot.find_children("*", "Control", true, false).filter(func(c): return c.mouse_filter != Control.MOUSE_FILTER_IGNORE)
	check(wall.is_empty(), "누름을 가로막는 칸 %s" % [wall])
	u.queue_free();await process_frame
	print("PET_MINE_VERIFY failures=", failures);quit()
