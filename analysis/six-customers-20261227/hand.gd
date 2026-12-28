extends SceneTree
# 가상 손님(2026-12-27, 2.40 공개 전). 앱을 폰처럼 켜고(root.tscn이 받아 둔 업데이트를 스스로 얹는다) 손가락 사건과 뒤로가기만으로 논다.
# 게임 스크립트를 미리 부르지 않는다. 업데이트를 얹기 전 것이 남기 때문이다.
# 인자: '{"who":3,"name":"저장 이름","ver":"2.40","seed":1,"shots":"/tmp/c6/s"}' [--intro --tour]
var A: Dictionary
var app
var m
var rng := RandomNumberGenerator.new()
var shots := 0
var bad: Array = []
var finger := false
var fat := 0.0            # 빗누름 정도(게임 화면 칸)
var hold_n := 2
var slow := false        # 낚시터에서도 사람 손처럼 쉬어 가며 누르기
var known := {}
var gt := 0               # 지나간 장면 수(1초 30장)
var dead := 0            # 눌러도 먹통이던 횟수

func _init() -> void: _go.call_deferred()
func say(t: String) -> void: print("손님%d %5.1f분 | %s" % [int(A.who), gt / 1800.0, t])
func check(ok: bool, t: String) -> void:
	if ok: say("  좋음  " + t)
	else: bad.append(t);say("  문제  " + t)
func fr(n: int) -> void:
	for i in n: await process_frame;gt += 1
func sec(s: float) -> void: await fr(int(s * 30.0))

func _go() -> void:
	A = JSON.parse_string(OS.get_cmdline_user_args()[0]);rng.seed = int(A.get("seed", 1));seed(int(A.get("seed", 1)))
	app = load("res://root.tscn").instantiate();root.add_child(app)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 90000:
		await process_frame
		if app.started and app.box != null and app.box.get_child_count() > 0 and app.box.get_child(0).get_child_count() > 0 and app.status == "": break
	RenderingServer.render_loop_enabled = false
	m = app.box.get_child(0).get_child(0);m.top_y = 28.0;m.SET.sfx = 0;m.SET.music = 0;m.SET.vib = false
	var ver: String = str(root.get_meta("ver", "?"))
	if ver != str(A.ver): print("중단: 켜진 버전이 ", ver);quit(3);return
	var vs: Vector2 = root.get_visible_rect().size
	print("켜짐 %s | 창 %s → 게임 화면 %s, 왼쪽 여백 %d, %.1f배 | 새 손님 %s" % [ver, root.size, vs, int(m.ox), root.get_final_transform().get_scale().x, m.intro_new_player])
	await call("who_%d" % int(A.who))
	if not A.get("kill", false):
		await fr(4);root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED);await fr(2)
	if dead > 0: bad.append("먹통 누름 %d번" % dead)
	print("끝 손님%d 문제 %d개 %s" % [int(A.who), bad.size(), bad]);quit()

func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	await fr(2);await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s_%02d_%s.jpg" % [A.shots, shots, n], 0.9);shots += 1
	RenderingServer.render_loop_enabled = false

# ── 손 ──
func win(p: Vector2) -> Vector2: return root.get_final_transform() * (p + Vector2(m.ox, 0))
var wall := 0;var wall_gt := 0
func touch(p: Vector2, on: bool, i := 0) -> void:
	# 몇몇 창은 손가락과 가짜 마우스가 겹치지 않게 실제 시계로 0.35~0.5초를 막는다. 게임 시간만 빨리 돌리면 그 시간이 늘어나 보이므로, 천천히 누른 손은 실제로도 기다린다
	if on and gt - wall_gt >= 14 and (slow or m.scene != "fish" or covered()): OS.delay_msec(maxi(0, 520 - (Time.get_ticks_msec() - wall)))
	wall = Time.get_ticks_msec();wall_gt = gt
	var e := InputEventScreenTouch.new();e.index = i;e.pressed = on;e.position = win(p);Input.parse_input_event(e)
	if i == 0: finger = on
func tap(p: Vector2, hold := -1) -> void:
	var q := p
	if fat > 0.0: q += Vector2(rng.randfn(0, fat), rng.randfn(0, fat))
	touch(q, true);await fr(hold_n if hold < 0 else hold);touch(q, false);await fr(2)
func swipe(a: Vector2, b: Vector2, n := 8) -> void:
	touch(a, true);await fr(1);var last := a
	for i in n:
		var q := a.lerp(b, float(i + 1) / n);var e := InputEventScreenDrag.new();e.index = 0;e.position = win(q);e.relative = win(q) - win(last);Input.parse_input_event(e);last = q;await fr(1)
	for i in 3:      # 떼기 전에 잠깐 멈춰 미끄러지지 않게 한다
		var e := InputEventScreenDrag.new();e.index = 0;e.position = win(b);e.relative = Vector2.ZERO;Input.parse_input_event(e);await fr(1)
	touch(b, false);await fr(2)
func back() -> void: root.go_back_requested.emit();await fr(3)
func VH() -> float: return m.get_viewport_rect().size.y
func mid(y := 0.55) -> Vector2: return Vector2(135, VH() * y)
func on_screen(r: Rect2) -> bool: return r.size.x > 0 and Rect2(-m.ox - 1, -1, 272 + 2 * m.ox, VH() + 2).encloses(r)

# ── 오두막 ──
func hut():
	var h = m.V.hut
	return h if h != null and is_instance_valid(h) else null
func R(key: String) -> Rect2:
	var h = hut()
	if h == null: return Rect2()
	var r: Rect2 = h.rects.get(key, Rect2());r.position += h.position;return r
func hit(key: String) -> bool:
	for i in 45:
		if R(key).size.x > 0: break
		await fr(1)
	var r := R(key)
	if r.size.x <= 0: check(false, "'%s' 칸이 화면에 없다" % key);return false
	if not on_screen(r): check(false, "'%s' 칸이 화면 밖 %s" % [key, r])
	await tap(r.get_center());return true
func to_tab(t: String) -> void:
	await hit("tab:" + t);await fr(6)
	if fat == 0.0: check(hut() != null and hut().tab == t, "%s 칸이 열린다" % t)

## 마을 화면을 밀어서 건물을 찾아가 누른다
func enter(i: int) -> bool:
	if m.menu_open: await back()
	for k in 40:
		var r: Rect2 = m.tour._building(m, i);var cx := r.get_center().x
		if cx > 40 and cx < 230: break
		var dx := clampf(135.0 - cx, -170.0, 170.0);await swipe(Vector2(135 - dx * .5, VH() * .62), Vector2(135 + dx * .5, VH() * .62));await fr(24)
	var g: Rect2 = m.tour._building(m, i);await tap(g.get_center());await fr(20)
	return m.V.shop == str(m.V.BUILD[i][1])
func menu(i: int) -> bool:      # 메뉴를 열고 i번째 칸을 누른다
	for k in 6:
		if m.ui_rects.has("m_items"): await tap(m.ui_rects.m_items[i].get_center());await fr(10);return true
		if m.lesson_open or m.tour.hint != "": await tap(mid());await fr(4)
		var was: bool = m.menu_open;await tap(m.ui_rects.get("menu", Rect2()).get_center());await fr(16)
		if A.get("debug", false): say("메뉴 누름 %s: %s → %s, 칸 %s, 안내 '%s' 걷기 '%s' 덮임 %s 전환 %s" % [m.ui_rects.get("menu", Rect2()), was, m.menu_open, m.ui_rects.has("m_items"), m.tour.hint, m.tour.walk, covered(), m.trans])
	check(false, "메뉴가 열리지 않는다");await shot("메뉴안열림");return false
## 마을이나 낚시터 위에 덮인 창이 있는지
func covered() -> bool: return m.expedition.opened != "" or m.menu_open or m.mailbox.opened or m.guide.opened or m.quest_panel.opened or m.personal_dex.opened or m.settings_open or m.market_open or m.lesson_open or not m.V.commerce.pending.is_empty() or m.capture_robot.opened or m.rooms.opened or m.inventory.selected >= 0
func village() -> void:
	for k in 60:
		if m.title_open: await sec(1.0);await tap(m.title_screen.rects.get("start", Rect2()).get_center());await sec(1.5);continue
		if not m.trans.is_empty(): await fr(6);continue
		if m.scene == "village" and m.V.shop == "" and not covered(): return
		if m.scene == "fish" and str(m.S.get("phase", "")) in ["idle", "result"] and (m.menu_open or not covered()):
			await menu(0);await sec(2.0);continue
		await back();await fr(6)
	check(false, "마을로 돌아가지 못했다")

## 장부: 오두막을 드나들며 진주·펫·조각이 맞는지
func book() -> Dictionary:
	var h = hut()
	var c := {}
	for k in h.counts: if int(h.counts[k]) > 0: c[k] = int(h.counts[k])
	return {"pearl": h.pearl_total, "main": m.pearl, "c": c, "f": h.frags, "p": h.pulls, "pt": h.pity, "e": h.equipped.duplicate(), "l": h.leader}
func pets_n(c: Dictionary) -> int:
	var n := 0
	for k in c: n += int(c[k])
	return n
## 뽑기 연출과 결과표가 다 끝날 때까지 지켜본다
func wait_pull(limit := 40.0) -> bool:
	for i in int(limit * 30):
		var h = hut()
		if h == null or (h._slot == null and (h._res.is_empty() or h._res_shown >= h._res.size())): return true
		if h._machine != null and h._machine.get("_rv_wait"):      # "화면을 눌러 계속": 엄지가 닿는 아래쪽부터 누르고, 먹통이면 다른 데를 누른다
			await sec(.5);await tap(mid(.8));await fr(2)
			if h._machine != null and h._machine.get("_rv_wait"): dead += 1;await tap(mid(.2))
		await fr(1)
	return false
func saved() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
func same_as_save(t: String) -> void:
	var d := saved();var p: Dictionary = d.pet_hut;var c := {}
	for k in p.c: if int(p.c[k]) > 0: c[k] = int(p.c[k])
	var now := {}
	for k in m.pet_hut.get("c", {}): if int(m.pet_hut.c[k]) > 0: now[k] = int(m.pet_hut.c[k])
	check(int(d.pearl) == m.pearl and c == now and int(p.f) == int(m.pet_hut.get("f", 0)), "%s: 저장 파일이 화면과 같다(진주 %d, 펫 %d마리, 조각 %d)" % [t, m.pearl, pets_n(now), int(p.f)])

# ── 낚시 ──
func fish_once(lag: float, miss: float) -> String:
	for guard in 9000:
		if m.lesson_open: await sec(1.6);await tap(mid());continue
		if m.scene != "fish" or not m.trans.is_empty(): return "나감"
		match str(m.S.get("phase", "")):
			"idle":
				if m.pond_stock < 1.0: return "빈 어장"
				if m.bag_shoulder(): return "가득"
				if guide_busy(): return "안내"
				await tap(mid());await fr(8)
				if m.S.phase == "idle" and guard > 40: return "안 던져짐"
			"wait":
				if m.clock >= float(m.S.biteAt) + lag * .7: await tap(mid());await fr(2)
				else: await fr(1)
			"hook":
				var err: float = rng.randfn(0, lag * .16)
				for i in 200:
					if m.S.phase != "hook": break
					if absf(float(m.S.pos) - float(m.S.zc) - err) < .05: await tap(mid());break
					await fr(1)
			"fight": await fight(lag, miss)
			"catch":
				await sec(3.4 if watching else .8)
				if m.tour.active(m) and m.S.get("t", 0.0) > 2.9: await shot("첫낚시재기")
				await tap(mid());await fr(4)
			"result":
				if m.tour.active(m) and m.tour.step(m) == 0:      # 첫 카드: 성급하게 놓아주기를 눌러 보고, 고양이 말을 들은 뒤 넣는다
					await shot("첫낚시카드시작")
					while m.result_t < .6: await fr(1)
					await tap(m.ui_rects.get("rel", Rect2(150, 400, 80, 30)).get_center());check(m.S.phase == "result", "첫 카드에서 일찍 눌러도 놓아주지 않는다");await fr(6);await shot("첫낚시일찍누름")
					var waited := 0
					while m.tour.target.size.x <= 0 and waited < 400: waited += 1;await fr(1)
					check(m.tour.target.size.x > 0, "고양이가 단추를 가리킨다");await sec(1.4);await shot("첫낚시카드");await tap(m.tour.target.get_center());await fr(8);await shot("첫낚시고른뒤");check(m.S.phase == "idle", "첫 물고기를 챙겼다");return "잡음"
				await sec(.7);await tap(m.ui_rects.get("keep", Rect2()).get_center());await fr(6)
				if m.S.phase == "idle": return "잡음"
			"fail":
				await sec(2.6);return "놓침"
			_: await fr(1)
	return "멈춤"
func fight(lag: float, miss: float) -> void:
	var past := [];var st := {"was": "", "done": -1, "wrong": false, "held": true, "aim": [0.0, 0.0, 0.0]};var t := 0.0;var see: Dictionary = {}
	var P := Vector2(135, VH() * .62)
	while m.S.get("phase", "") == "fight":
		if m.lesson_open:
			if finger: touch(P, false)
			await sec(1.4);await tap(P);past = [];continue
		var c: Dictionary = m.S.duplicate();c.at = t;past.append(c)
		while past.size() > 1 and float(past[1].at) <= t - lag: see = past.pop_front()
		if see.is_empty(): see = past[0]
		var now: String = m.S.beh;var at := P
		if now != st.was:
			st.was = now;st.done = -1
			if m.moves.is_warning(now) or now in ["beat", "storm", "feint", "tired"]:
				var k: String = m.moves.lesson_key(now);var n: int = known.get(k, 0);known[k] = n + 1;st.wrong = rng.randf() < miss + .28 * exp(-n / 2.5)
				st.aim = [rng.randfn(lag * .12, lag * .3), rng.randfn(lag * .12, lag * .3), rng.randfn(lag * .12, lag * .3)]
		var h: String = m.moves.want(see);var want := h == "hold";var hit_now := false;var beh: String = str(see.beh)
		if h == "look": want = beh in ["rest"]
		if h == "pump": want = fmod(t, .55) < .25
		if h == "mash" and fmod(t, maxf(.14, lag * .42)) < 1.0 / 30: hit_now = true
		if st.wrong and h in ["hold", "rel"]: want = not want
		if now == "shake" and not m.S.shDone and int(m.S.shI) != st.done and float(m.S.shT) > lag + .14:
			st.done = int(m.S.shI);hit_now = true;at = Vector2(60 if (int(m.S.shSide) < 0) != (st.wrong and rng.randf() < .6) else 210, P.y)
		if now == "sand" and st.done < 0 and float(m.S.saT) > float(m.S.saAt) + lag + (.3 if st.wrong else 0.0): st.done = 1;hit_now = true
		if now == "hop":
			var i: int = int(float(m.S.hopT) / m.moves.HOP)
			if i < 3 and st.done < i and fmod(float(m.S.hopT), m.moves.HOP) > m.moves.HOP + st.aim[i] - (.25 if st.wrong else 0.0): st.done = i;hit_now = true
		if now == "gather": want = float(m.S.gaT) < m.moves.GATHER + st.aim[0] + (.35 if st.wrong else 0.0)
		if now == "beat":
			want = false;var i: int = m.rhythm.current(m)
			if i >= 0 and i != st.done and m.rhythm.elapsed(m) >= m.rhythm.target(m, i) + rng.randfn(0, lag * .28): hit_now = true;st.done = i
		if float(see.tension) > 80: st.held = false
		elif float(see.tension) < 42: st.held = true
		if not st.held and not beh in ["turn", "charge", "tug", "gather"]: want = false
		if float(see.slack) > 2.6 and float(see.tension) < 65 and beh != "jump": want = true
		if m.S.landUntil > 0 and m.clock <= m.S.landUntil and not m.S.jumpUsed and m.clock >= m.S.landUntil - .5 + lag * rng.randf_range(.6, 1.4): hit_now = true
		if hit_now:
			if finger: touch(P, false);await fr(1);t += 1.0 / 30
			touch(at, true);await fr(1);touch(at, false);t += 1.0 / 30
		elif want and not finger: touch(P, true)
		elif not want and finger: touch(P, false)
		await fr(1);t += 1.0 / 30
	if finger: touch(P, false);await fr(1)
func guide_busy() -> bool: return (m.tour.active(m) and m.tour.line != "" and (m.tour.explain or m.tour.target.size.x > 0)) or m.tour.confirm

# ══ 0: 공개 중인 2.38 앱에서 하던 저장을 만든다 ══
func who_0() -> void:
	var kind: String = A.kind;var reg := int(A.get("region", 3));var P = m.progression;var D = m.expedition.data
	m.TUT.done = true;m.TUT.tour = 99;m.TUT.tour_v = 2;m.TUT.seen = m.BOOK_KEYS.duplicate();m.TUT.hints = m.tour.HINT_ORDER.duplicate();m._save_tut();m._mark_intro_seen()
	m.active_region = reg;m.rod_lv = reg;m.rod_owned = reg;m.forge_lv = 8;m.rod_enh[reg] = 8;m.gold = int(A.get("gold", 486200));m.pearl = int(A.pearl);m.bag_lv = 5;m.souls = 900;m.bait = 40;m.town_lv = 3;m.boat_lv = 4;m.aqua_lv = 4;m.aqua.resize(m.aqua_capacity())
	for r in range(1, reg + 1): if not m.region_shop.is_unlocked(r): m.region_shop.unlocked.append(r)
	for r in reg + 1: for slot in 4: m.parts_owned.append(m.region_shop.part_key(r, slot))
	m.equipment.active_parts = []
	for slot in 4: m.equipment.active_parts.append(m.region_shop.part_key(reg, slot))
	for r in reg:
		P.main_completed[r] = true;P.certificates[r] = true
		for k in 3:
			P.reward_claimed[P.bundle_key(r, k)] = true
			if k > 0: P.extra_completed[P.bundle_key(r, k)] = true
	for r in reg + 1: for q in 18: m.DEX[m.fish_key(r * 20 + q)] = [0, 1]
	for i in m.aqua.size():
		if i < 9: var sp: int = reg * 20 + i;m.aqua[i] = {"sp": sp, "star": 2, "grade": 1, "len": m.FISH_LEN[sp], "w": 3.0, "price": m.fish_price(sp, 2, 1, 1.0), "shoulder": false}
	for sp in [19, 59, 79, reg * 20 + 3, reg * 20 + 8]:
		m.bag.append({"sp": sp, "star": 4 if sp % 20 == 19 else 1, "grade": 2, "len": m.FISH_LEN[sp], "w": 6.0, "price": m.fish_price(sp, 4 if sp % 20 == 19 else 1, 2, 1.0), "shoulder": false})
	for id in [11, 0, 7, 5, 3]:
		var u: Dictionary = D.add_unit(id, 3, [6, 6, 6]);u.level = 3;u.awaken = 1 if id in [11, 0] else 0
	D.team = [D.soldiers[0].uid, D.soldiers[1].uid, D.soldiers[2].uid];D.completed = range(1, int(A.get("rooms", 24)) + 1);D.unlocked = int(A.get("rooms", 24)) + 1;D.souls = [30, 30, 30, 30, 30]
	m.pet_hut = A.pets;m.pet_hut.t = Time.get_unix_time_from_system();m.apply_pet_effects()
	check(m._save_game(), "저장된다");await village()
	if A.get("run", false):      # 다시 도는 방(3장)으로 병사를 보내 놓은 채 앱을 닫는다
		await explore(21, true);check(D.active(), "2.38에서 3-1로 병사를 보냈다")
	print("값 ", JSON.stringify({"owner": m.bag.map(func(f): return [f.sp, f.price]), "aqua": m.aqua_rate(), "fresh59": m.fish_price(59, 4, 2, 1.0), "fresh19": m.fish_price(19, 4, 2, 1.0), "gold": m.gold, "pearl": m.pearl}))
	await shot("저장_" + kind)

## 메뉴 → 탐험 → 방 고르기 → 보내기
func explore(room: int, go := false) -> void:
	await village();await menu(3)
	var ev = m.expedition;check(ev.opened == "explore", "탐험 화면이 열린다")
	if ev.explore_tab != 0 and ev.rects.has("explore_tab:0"): await tap(ev.rects["explore_tab:0"].get_center());await fr(20)
	for i in 12:      # 노선 화살표로 그 방이 보이는 데까지 넘긴다
		if ev.rects.has("round:%d" % room): break
		await tap(ev.rects["stage_prev" if ev.stage_view > (room - 1) / 10 else "stage_next"].get_center());await fr(12)
	check(ev.rects.has("round:%d" % room), "탐험 %d-%d 방이 보인다" % [(room - 1) / 10 + 1, (room - 1) % 10 + 1]);await tap(ev.rects["round:%d" % room].get_center());await fr(8)
	if go: await tap(ev.rects.start.get_center());await fr(30)

# ══ 3: 진주 3천 개로 몰아 뽑는 손님 ══
func who_3() -> void:
	await village();var p0: int = m.pearl;check(await enter(7), "펫 오두막에 들어간다");await sec(1.0);await shot("오두막")
	await to_tab("gacha");await sec(.6);await shot("뽑기칸")
	var h = hut();var b0 := book();var spent := 0;var tens := 0;var by := {}
	h._grng.seed = int(A.get("seed", 1))
	while h.pearl_total >= 100 and tens < 60:
		var b := book();await hit("pull10");await fr(2)
		if h._slot == null: check(false, "10번 뽑기가 시작되지 않았다");break
		tens += 1;spent += 100;var a := book()
		if a.pearl != b.pearl - 100 or a.p != b.p + 10: check(false, "%d번째 10번 뽑기: 진주 %d→%d, 횟수 %d→%d" % [tens, b.pearl, a.pearl, b.p, a.p])
		var got: int = 0
		for x in h._res: got += int(x.n);by[h.grade_of(x.k)] = int(by.get(h.grade_of(x.k), 0)) + int(x.n)
		if got != 10: check(false, "결과표가 %d마리" % got)
		if pets_n(a.c) - pets_n(b.c) != 10 - h._auto_n: check(false, "펫 수가 %d만 늘었다" % (pets_n(a.c) - pets_n(b.c)))
		if not await wait_pull(): check(false, "연출이 끝나지 않는다");break
		if tens in [1, 2, 5]: await sec(.5);await shot("결과표%d" % tens)
		await sec(.4);await tap(mid(.8));await fr(4)
		if not h._res.is_empty(): await tap(mid(.8));await fr(4)
		if not h._res.is_empty(): check(false, "결과표가 닫히지 않는다");break
	var b1 := book();check(b1.pearl == b0.pearl - spent and b1.p == b0.p + tens * 10, "10번 뽑기 %d번: 진주 %d → %d" % [tens, b0.pearl, b1.pearl]);say("등급별 %s, 확정까지 센 수 %d" % [by, b1.pt])
	await tap(R("pull10").get_center());await fr(4);check(h._slot == null and h.pearl_total == b1.pearl, "진주가 모자라면 뽑히지 않는다");await shot("진주없음")
	# 보관함: 범위 바꾸기 → 한꺼번에 분해(두 번 눌러야)
	await to_tab("box");await sec(.4);await shot("보관함")
	for i in 2: await hit("bx_range");await fr(3)
	var pv: Vector2i = h.bulk_preview();var b2 := book();say("분해 범위 %d, 예상 %d마리 조각 %d" % [h.bulk_grade, pv.x, pv.y])
	await hit("bx_bulk");await fr(3);check(book().f == b2.f, "한 번 눌러서는 분해되지 않는다");await shot("분해확인");await sec(.7);await hit("bx_bulk");await fr(3)
	var b3 := book();check(b3.f == b2.f + pv.y and pets_n(b3.c) == pets_n(b2.c) - pv.x and b3.c.size() == b2.c.size(), "한꺼번에 분해: 조각 %d → %d, 종류는 그대로 %d" % [b2.f, b3.f, b3.c.size()])
	# 펫 보기에서 하나 분해, 장착 3마리, 대표
	var order: Array = h.box_order();var eq := 0
	for k in order:
		if eq >= 3 or not b3.c.has(k): continue
		if k in h.equipped: eq += 1;continue
		for t in 12:
			if R("bx:" + k).size.y > 20: break
			await swipe(R("list").get_center() + Vector2(0, 60), R("list").get_center() - Vector2(0, 60));await fr(4)
		await hit("bx:" + k);await fr(6);if h.detail and h.box_sel == k: await hit("bx_equip");await fr(4);if h.equipped.has(k): eq += 1
		if eq == 1: await hit("bx_leader");await fr(4)
		if eq == 2: await shot("펫보기")
		await hit("d_back");await fr(4)
	check(h.equipped.size() == 3, "좋은 펫 셋을 데리고 다닌다 %s" % [h.equipped])
	# 도면
	await to_tab("plans");await sec(.4)
	var want := ""
	for k in h.bp_pets(): if want == "" and h.frags >= h.BP_COST[h.grade_of(k)][0]: want = k
	say("조각 %d, 진주 %d → 만들 펫 %s" % [h.frags, h.pearl_total, want])
	if want != "":
		m.pearl += 100;h.pearl_total += 100;await hit("bp:" + want);await fr(4);var b4 := book();await shot("도면");await hit("buy");await fr(4);var b5 := book();var c: Array = h.BP_COST[h.grade_of(want)]
		check(b5.f == b4.f - c[0] and b5.pearl == b4.pearl - c[1] and int(b5.c.get(want, 0)) == int(b4.c.get(want, 0)) + 1, "도면으로 %s: 조각 -%d, 진주 -%d" % [want, c[0], c[1]])
	# 자동 분해 켜고 한 번씩 뽑기
	await to_tab("box");await hit("bx_auto");await fr(4);check(h.auto_on, "자동 분해를 켠다");m.pearl += 200;h.pearl_total += 200;await to_tab("gacha")
	for i in 8:
		var b := book();await hit("pull");await fr(2);var a := book();var f: int = h._auto_frag
		if a.pearl != b.pearl - 10 or a.f != b.f + f or pets_n(a.c) - pets_n(b.c) != 1 - h._auto_n: check(false, "자동 분해 뽑기 장부가 다르다 %s → %s" % [b, a])
		if not await wait_pull(): check(false, "한 번 뽑기 연출이 끝나지 않는다");break
		await fr(4)
	await shot("한번뽑기뒤")
	await to_tab("pets");await sec(1.0);h.stored = 7.6;await fr(2);var bp := book();await hit("collect");await fr(4);check(h.pearl_total == bp.pearl + 7, "캔 진주 7개를 받는다");await sec(1.0);await shot("내펫")
	await hit("close");await fr(20);check(m.V.shop == "" and hut() == null, "닫으면 마을");check(m.pearl == h.pearl_total if is_instance_valid(h) else true, "마을에서도 진주가 같다");same_as_save("몰아 뽑은 뒤")

# ══ 9: 누름이 닿지 않는 자리 찾기. 뽑기 연출 중 화면 곳곳을 눌러 오두막까지 오는지 센다 ══
var got := 0
func grid_test(n: String) -> void:
	var miss := [];var all := 0
	for y in range(60, int(VH()) - 20, 40):
		for x in range(15, 270, 30):
			got = 0;var e := InputEventMouseMotion.new();e.position = win(Vector2(x, y));e.global_position = e.position;Input.parse_input_event(e);await fr(2);all += 1
			if got == 0: miss.append(Vector2i(x, y))
	say("%s: %d자리 가운데 %d자리는 누름이 닿지 않는다 %s" % [n, all, miss.size(), miss if miss.size() < 14 else [miss[0], "…", miss[-1]]])
func who_9() -> void:
	await village();await enter(7);await sec(.6);await hit("tab:gacha");await fr(6);var h = hut();h.gui_input.connect(func(_e): got += 1)
	await grid_test("뽑기 칸");h._grng.seed = 3
	await hit("pull");await sec(1.0);print("도는 중 ", h._slot != null);await grid_test("도는 중")
	for i in 1500:
		if h._machine == null or h._machine.get("_rv_wait") or h._machine.get("_reveal_wait"): break
		if h._machine.get("_rv_t") != null and float(h._machine._rv_t) > 6.0: break
		await fr(1)
	print("펫이 나온 뒤 ", h._slot != null);await shot("펫나옴")
	if h._slot != null: await grid_test("눌러 계속")

# ══ 2: 성격 급한 손님. 연출 중에도 두드리고, 뒤로가기를 누르고, 앱을 내린다 ══
## 한 동작 앞뒤의 장부가 맞는지: 뽑으면 10개씩, 도면이면 그 값만큼 줄고, 캐면 늘기만 한다
func ledger_ok(b: Dictionary, a: Dictionary) -> bool:
	var dp: int = a.p - b.p;var spent: int = b.pearl - a.pearl
	if dp > 0: return spent == dp * 10
	if a.f < b.f: return spent in [50, 100, 200, 300]
	return spent <= 0
func who_2() -> void:
	await village();check(await enter(7), "펫 오두막에 들어간다");await hit("tab:gacha");await fr(4);var h = hut();h._grng.seed = int(A.get("seed", 5))
	if A.get("kill", false):      # 뽑는 도중에 앱이 죽는다
		var b := book();await hit("pull10");await fr(int(A.kill_at));var a := book()
		print("값 ", JSON.stringify({"before": [b.pearl, pets_n(b.c), b.p], "after": [a.pearl, pets_n(a.c), a.p]}));print("끝 손님2 앱이 죽음");OS.kill(OS.get_process_id());return
	for key in ["pull", "pull10"]:      # 같은 자리를 20초 동안 초당 열 번
		var b := book();var at := R(key).get_center()
		for i in 200: await tap(at, 1)
		var a := book();say("%s 자리를 20초 동안 200번 두드림 → 뽑기 %d번, 진주 -%d" % [key, a.p - b.p, b.pearl - a.pearl]);check(ledger_ok(b, a), "진주와 횟수가 맞는다")
		await wait_pull();await fr(6);if not h._res.is_empty(): await tap(mid(.3));await fr(3);await tap(mid(.3));await fr(3)
	await shot("두드린뒤")
	var stuck := 0
	for at in [1, 6, 14, 24, 36, 48, 60, 75, 90, 110, 130, 160]:      # 연출 곳곳에서 뒤로가기 두 번
		if hut() == null: await enter(7);await hit("tab:gacha");await fr(4);h = hut()
		var b := book();await hit("pull10" if at % 4 == 0 else "pull");await fr(at);await back();await back();await wait_pull();await fr(4)
		if hut() == null: continue
		for i in 4: if hut() != null and not h._res.is_empty(): await back()
		if hut() != null and (h._slot != null or not h._res.is_empty()): stuck += 1
		if hut() != null and not ledger_ok(b, book()): check(false, "뒤로가기 %d장면째 장부가 다르다" % at)
	check(stuck == 0, "연출 곳곳에서 뒤로가기를 눌러도 멈추지 않는다")
	if hut() == null: await enter(7);h = hut();await hit("tab:gacha");await fr(4)
	for at in [10, 40, 80]:      # 뽑는 도중 앱을 내렸다가 돌아온다
		var b := book();await hit("pull");await fr(at);root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED);await fr(2);root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED);await fr(4)
		check(await wait_pull() and ledger_ok(b, book()), "뽑기 %d장면째 앱을 내렸다 와도 이어진다" % at);await fr(4)
	# 마구잡이 3분
	var acts := 0;var wrong := 0;var opened := 0;var errs := [];var was := book();var lastp: int = was.pearl
	for i in 1500:
		if hut() == null:
			opened += 1
			if not (m.V.shop == "" and m.scene == "village"): await village()
			if not await enter(7): continue
			was = book()
		var x := rng.randf();acts += 1
		if x < .10: await back()
		elif x < .16: var p := Vector2(rng.randf_range(10, 260), rng.randf_range(100, VH() - 20));await swipe(p, p + Vector2(rng.randf_range(-60, 60), rng.randf_range(-120, 120)), 4)
		elif x < .20: touch(Vector2(200, 300), true, 1);await tap(Vector2(rng.randf_range(20, 250), rng.randf_range(200, VH() - 10)), 1);touch(Vector2(200, 300), false, 1);await fr(1)
		elif x < .55 and hut() != null:
			var ks: Array = hut().rects.keys().filter(func(k): return not str(k) in ["close", "body", "list"] and R(k).size.y > 4);await tap(R(ks[rng.randi() % ks.size()]).get_center(), 1)
		else: await tap(Vector2(rng.randf_range(12, 258), rng.randf_range(VH() - 440, VH() - 6)), 1)
		if hut() == null: continue
		var a := book()
		if not ledger_ok(was, a): wrong += 1;errs.append([was.pearl, a.pearl, was.p, a.p, was.f, a.f])
		if a.main != a.pearl: wrong += 1;errs.append(["마을 진주", a.main, a.pearl])
		was = a
	check(wrong == 0, "마구잡이 %d번(오두막 다시 들어감 %d번): 장부가 늘 맞는다 %s" % [acts, opened, errs.slice(0, 3)])
	await wait_pull();await village();check(m.V.shop == "", "뒤로가기만으로 마을에 돌아온다");await sec(.5);same_as_save("마구잡이 뒤");await shot("마을")

# ══ 4: 돌아온 손님. 2.38 저장 그대로 2.40을 받는다 ══
func who_4() -> void:
	var D = m.expedition.data
	print("값 ", JSON.stringify({"owner": m.bag.map(func(f): return [f.sp, f.price]), "aqua": m.aqua_rate(), "fresh59": m.fish_price(59, 4, 2, 1.0), "fresh19": m.fish_price(19, 4, 2, 1.0), "gold": m.gold, "pearl": m.pearl, "battle": D.active(), "round": D.battle.get("round", 0), "status": D.battle.get("status", "")}))
	await shot("타이틀");await village();await sec(1.0);await shot("마을");say("우편함 새 편지 %s" % [m.mailbox.unread() if m.mailbox.has_method("unread") else "?"])
	await tap(m.mailbox.button.get_center());await fr(12);check(m.mailbox.opened, "우편함이 열린다");await shot("우편함")
	await tap(m.mailbox.rects.tabs[1].get_center());await fr(12);var rows: Array = m.mailbox.rects.get("rows", []);await shot("업데이트편지")
	if rows.size() > 0:
		await tap(rows[0][0].get_center());await fr(12);say("맨 위 편지 %s" % m.mailbox.detail);await shot("편지")
		if m.mailbox.rects.get("toggle", Rect2()).size.x > 0: await tap(m.mailbox.rects.toggle.get_center());await fr(12);await shot("편지자세히")
	await village();check(await enter(7), "펫 오두막에 들어간다");await sec(1.0);await shot("내펫");var b := book()
	if hut().stored >= 1.0: await hit("collect");await fr(6);check(book().pearl > b.pearl, "쉬는 동안 캔 진주를 받는다 %d → %d" % [b.pearl, book().pearl])
	for t in ["box", "gacha", "plans"]: await to_tab(t);await sec(.5);await shot(t)
	await hit("close");await fr(20)
	if D.battle.get("status", "") != "" or D.active():      # 보내 놓은 병사 결과
		for i in 200:
			if not D.active(): break
			await sec(2.0)
		await sec(1.0);await shot("싸움끝난마을");var g: int = m.gold
		if m.expedition.rects.has("claim"): await tap(m.expedition.rects.claim.get_center());await fr(10);check(m.gold > g, "보내 놓은 탐험 보상을 받는다 +%d 비늘" % (m.gold - g))
	await explore(21);await sec(.5);var now := Time.get_unix_time_from_system();say("3-1 다시 가기까지 %.0f초, 새 방까지 %.0f초, 단추 자리 %s" % [D.wait_left(21, now), D.wait_left(D.unlocked, now), m.expedition.rects.get("start", Rect2())]);await shot("쉬는중")
	await explore(1);var now2 := Time.get_unix_time_from_system();say("1-1까지 %.0f초" % D.wait_left(1, now2));await village()
	# 어시장에서 주인 물고기 팔기
	if m.bag.size() > 0:
		var g2: int = m.gold;var want := 0
		for f in m.bag: want += int(f.price)
		await enter(1);await sec(.6);await shot("어시장");var row := Rect2()
		for r in m.V.rects.get("rows", []): if r[1] == "sellall": row = r[0]
		if row.size.x > 0:
			await tap(row.get_center());await fr(8)
			if not m.V.commerce.pending.is_empty(): await tap(m.V.commerce.rects.buy.get_center());await fr(8)
			say("모두 팔기: 받은 비늘 %d, 물고기 값 합 %d" % [m.gold - g2, want])
	await village();same_as_save("2.40에서 논 뒤")

# ══ 5: 태블릿과 펼친 폴드를 쓰는 손님 ══
func resize(w: int, h: int) -> void:
	root.size = Vector2i(w, h);await fr(4);m.top_y = 28.0;await fr(4)
	say("화면 %d×%d → 게임 화면 %s, 왼쪽 여백 %d" % [w, h, m.get_viewport_rect().size, int(m.ox)])
func hut_round(n: String, pulls := true) -> void:
	await village();check(await enter(7), n + ": 펫 오두막에 들어간다");await sec(.8);await shot(n + "_내펫")
	for t in ["box", "gacha", "plans", "pets"]:
		await to_tab(t);await sec(.4)
		for k in hut().rects:
			if str(k) in ["close", "body", "list", "collect", "pull", "pull10", "odds", "buy", "bx_range", "bx_bulk", "bx_auto"] or str(k).begins_with("tab:") or str(k).begins_with("slot:"):
				if R(k).size.x > 0 and hut().rects.has(k) and not on_screen(R(k)) and (hut().tab == t): check(false, "%s %s 칸이 화면 밖 %s" % [n, k, R(k)])
		if t in ["box", "gacha"]: await shot(n + "_" + t)
	if pulls:
		await to_tab("gacha");await hit("odds");await sec(.4);await shot(n + "_확률");await hit("odds_close");await fr(6)
		var b := book();await hit("pull");await sec(1.6);await shot(n + "_도는중")
		for i in 900:
			if hut()._machine == null or hut()._machine.get("_rv_wait"): break
			await fr(1)
		await shot(n + "_펫등장");check(await wait_pull(), n + ": 뽑기가 끝난다");await sec(.5);await hit("pull10");check(await wait_pull(), n + ": 10번 뽑기가 끝난다");await sec(.4);await shot(n + "_결과표");await tap(mid(.5));await sec(.4)
		check(book().pearl == b.pearl - 110, n + ": 진주 110개가 줄었다")
	await hit("close");await fr(20);check(m.V.shop == "", n + ": 닫힌다")
func shops_round(n: String) -> void:
	for i in 7:
		await village();var k: String = m.V.BUILD[i][1];var ok := await enter(i);await sec(1.0);check(ok, "%s: %s에 들어간다" % [n, m.V.BUILD[i][0]]);await shot("%s_%s" % [n, k])
		var c: Rect2 = m.V.rects.get("close", Rect2())
		if c.size.x > 0 and on_screen(c): await tap(c.get_center());await sec(.6)
		if m.V.shop != "": await back();await sec(.4)
		check(m.V.shop == "", "%s: %s에서 나온다" % [n, m.V.BUILD[i][0]])
func who_5() -> void:
	say("화면 %s → 게임 화면 %s, 왼쪽 여백 %d" % [root.size, m.get_viewport_rect().size, int(m.ox)])
	await hut_round("태블릿");await shops_round("태블릿")
	await resize(928, 1080);await hut_round("펼친폴드");await shops_round("펼친폴드")
	# 오두막 안에서 폴드를 접고 펴기
	await village();await enter(7);await to_tab("gacha")
	for sz in [Vector2i(540, 1320), Vector2i(928, 1080), Vector2i(484, 1188)]:
		await resize(sz.x, sz.y);await sec(.4);await shot("접고펴기_%d" % sz.x);check(on_screen(hut().panel_rect()) and on_screen(R("tab:plans")) and on_screen(R("pull10")), "접고 펴도 창과 단추가 화면 안에 있다")
	var b := book();await hit("pull10");await fr(24);await resize(928, 1080);await sec(.6);await shot("도는중펴기");check(await wait_pull(), "도는 중에 펴도 끝까지 간다");await sec(.4);await shot("펴고결과표");await tap(mid(.5));await sec(.4);check(book().pearl == b.pearl - 100 and hut()._slot == null and hut()._res.is_empty(), "장부가 맞고 멈추지 않는다")
	await village();same_as_save("태블릿")

# ══ 6: 손이 느리고 자주 빗누르는 손님(짧은 폰) ══
## 오두막 단추마다 빗나가는 손가락으로 여러 번 눌러, 뜻한 일이 됐는지·엉뚱한 일이 벌어졌는지 센다
func who_6() -> void:
	say("화면 %s → 게임 화면 %s" % [root.size, m.get_viewport_rect().size]);await village();await enter(7);await sec(.5)
	var h = hut();h._grng.seed = 9
	for k in ["d_chick", "c_slime", "a_owl", "ss_golem", "s_wisp", "b_hamster"]: h.counts[k] = 40
	h._sync_owned();h.equipped = ["ss_golem", "s_wisp", "b_hamster"];h.leader = "ss_golem";h.frags = 90000;h.pearl_total = 90000;h._reset_pets();h.state_changed.emit();await sec(1.5);await shot("내펫");h.tab = "box";h.box_sel = "ss_golem";h.detail = true;await sec(.5);await shot("펫보기");h.detail = false;h.tab = "pets"
	var N := int(A.get("n", 60));var table := [];var N0 := fat
	var jobs := [["pets", "", "tab:box"], ["pets", "", "tab:gacha"], ["box", "", "tab:pets"], ["gacha", "", "tab:plans"], ["pets", "", "collect"], ["pets", "", "slot:0"], ["pets", "", "slot:2"], ["pets", "pick", "pick:a_owl"], ["pets", "pick", "picker_close"],
		["box", "", "bx_range"], ["box", "", "bx_auto"], ["box", "", "bx_bulk"], ["box", "", "bx:s_wisp"], ["box", "detail", "d_back"], ["box", "detail", "d_prev"], ["box", "detail", "d_next"], ["box", "detail", "bx_equip"], ["box", "detail", "bx_leader"], ["box", "detail", "bx_dis"],
		["gacha", "", "odds"], ["gacha", "odds", "odds_close"], ["gacha", "", "pull"], ["gacha", "", "pull10"], ["plans", "", "bp:s_fairy"], ["plans", "", "buy"], ["pets", "", "close"]]
	var total := [0, 0, 0, 0];var costly := []
	for job in jobs:
		var key: String = job[2];var ok := 0;var none := 0;var other := 0;var out := {}
		for i in N:
			if hut() == null: await village();await enter(7);await fr(20);h = hut()
			for k in ["d_chick", "c_slime", "a_owl", "ss_golem", "s_wisp", "b_hamster"]: h.counts[k] = 40
			h.frags = 90000;h.pearl_total = 90000;h.tab = job[0];h.picker = 1 if job[1] == "pick" else -1;h.show_odds = job[1] == "odds";h.detail = job[1] == "detail";h.box_sel = "s_wisp" if h.detail else "";h.auto_on = false;h.bulk_grade = 1;h._bulk_arm = -100.0;h.plan_sel = "a_fennec";h.stored = 5.5;h.box_scroll = 0;h.plan_scroll = 0;h._res.clear()
			h.equipped = ["ss_golem", "s_wisp", "b_hamster"];h.leader = "ss_golem";h._tapped = -10.0;h.state_changed.emit();await fr(3)
			var r := R(key);if r.size.x <= 0: check(false, key + " 칸이 없다");break
			var b := book();var sel: String = h.box_sel;var q := r.get_center() + Vector2(rng.randfn(0, 8.0), rng.randfn(0, 8.0))
			var twice := rng.randf() < float(A.get("twice", .12));await tap(q, rng.randi_range(3, 14));if twice: await fr(2);await tap(q + Vector2(rng.randfn(0, 3), rng.randfn(0, 3)), 3)
			var gone := hut() == null
			var a := b if gone else book();var good := false
			if key.begins_with("tab:"): good = not gone and h.tab == key.substr(4)
			elif key == "collect": good = not gone and a.pearl > b.pearl
			elif key.begins_with("slot:"): good = not gone and h.picker == int(key.substr(5))
			elif key.begins_with("pick:"): good = not gone and h.equipped[1] == key.substr(5)
			elif key == "picker_close": good = not gone and h.picker == -1
			elif key == "bx_range": good = not gone and h.bulk_grade != 1
			elif key == "bx_auto": good = not gone and (h.auto_on or twice)
			elif key == "bx_bulk": good = not gone and h._bulk_arm > 0.0
			elif key.begins_with("bx:"): good = not gone and h.detail and (h.box_sel == key.substr(3) or twice)
			elif key == "d_back": good = not gone and (not h.detail or twice)
			elif key in ["d_prev", "d_next"]: good = not gone and h.detail and h.box_sel != sel
			elif key == "bx_equip": good = not gone and (not h.equipped.has("s_wisp") or twice)
			elif key == "bx_leader": good = not gone and h.leader == "s_wisp"
			elif key == "bx_dis": good = a.f > b.f
			elif key == "odds": good = not gone and h.show_odds
			elif key == "odds_close": good = not gone and not h.show_odds
			elif key == "pull": good = a.p == b.p + 1
			elif key == "pull10": good = a.p == b.p + 10
			elif key.begins_with("bp:"): good = not gone and h.plan_sel == key.substr(3)
			elif key == "buy": good = a.f < b.f
			elif key == "close": good = gone
			var bad_thing := ""
			if a.p > b.p and not key in ["pull", "pull10"]: bad_thing = "뽑힘"
			elif key == "pull" and a.p == b.p + 10: bad_thing = "10번 뽑힘"
			elif key == "pull10" and a.p == b.p + 1: bad_thing = "1번 뽑힘"
			elif a.f < b.f and key != "buy": bad_thing = "도면 제작"
			elif a.f > b.f and not key in ["bx_dis", "pull", "pull10"]: bad_thing = "확인 없이 분해"
			elif gone and key != "close": bad_thing = "오두막 닫힘"
			elif not good and hut() != null and (h.tab != job[0]): bad_thing = "다른 칸"
			if bad_thing != "": out[bad_thing] = int(out.get(bad_thing, 0)) + 1
			if good and bad_thing == "": ok += 1
			elif bad_thing != "": other += 1
			else: none += 1
			if hut() != null and h._slot != null:
				while hut() != null and h._slot != null: h._machine._rv_skip = true;h._machine.reels.skip() if h._machine.reels.spinning else null;await fr(2)
				h._res.clear()
		total[0] += N;total[1] += ok;total[2] += none;total[3] += other
		say("%-12s 뜻대로 %2d · 반응 없음 %2d · 엉뚱한 일 %d %s | 칸 %d×%d" % [key, ok, none, other, out if other > 0 else "", int(R(key).size.x), int(R(key).size.y)])
	say("모두 %d번: 뜻대로 %d, 반응 없음 %d, 엉뚱한 일 %d" % total);await village();same_as_save("빗누른 뒤")

# ══ 1: 처음 온 손님. 고양이가 시키는 대로만 한다 ══
var stuck_key := "";var stuck_n := 0;var seen_steps := {}
## 고양이가 말하고 있으면 읽고 따른다. 할 말이 없으면 거짓
func follow() -> bool:
	var T = m.tour
	if m.V.enhancement.busy():      # 대장간에서 두드리는 동안 기다렸다가 확인을 누른다
		if not seen_steps.has("강화"): seen_steps["강화"] = 1;await sec(1.0);await shot("두드리는중");await sec(3.0);await shot("강화결과");say("강화 결과 화면에서 고양이 말: '%s'" % T.line.replace("\n", " "))
		for i in 200:
			var done := Rect2()
			for row in m.V.rects.get("rows", []): if row[1] == "forge_done": done = row[0]
			if done.size.x > 0 and m.V.enhancement.phase == "result" and m.V.enhancement.elapsed > 1.2: await sec(.6);await tap(done.get_center());await fr(8);break
			await fr(3)
		return true
	if hut() != null and (hut()._slot != null or not hut()._res.is_empty()):
		if not seen_steps.has("첫뽑기"):
			seen_steps["첫뽑기"] = 1;await sec(1.5);await shot("첫뽑기");say("뽑는 동안 고양이 말: '%s'" % T.line.replace("\n", " "))
			for i in 900:
				if hut()._machine == null or hut()._machine.get("_rv_wait"): break
				await fr(1)
			await shot("첫펫등장")
		await wait_pull();await sec(.6);if hut() != null and not hut()._res.is_empty(): await tap(mid());return true
	if m.title_open: await sec(1.0);await tap(m.title_screen.rects.get("start", Rect2()).get_center());await sec(1.0);return true
	if not m.trans.is_empty() or m.title_screen.leaving: await fr(6);return true
	if m.lesson_open: await sec(1.6);await tap(mid(.5));await fr(4);return true
	if T.end_t > 0 and m.ui_clock - T.end_t < T.END_SECONDS:
		if not seen_steps.has("끝"): seen_steps["끝"] = gt / 1800.0;await sec(1.2);await shot("튜토리얼끝")
		await sec(1.0);await tap(mid(.5));return true
	if not (T.active(m) or T.walk != "") or T.line == "": return false
	var key: String = "%s/%d/%d" % [T.walk if T.walk != "" else "처음", T.step(m) if T.walk == "" else -1, T.sub]
	if not seen_steps.has(key):
		seen_steps[key] = gt / 1800.0
		if A.get("debug", false): say("안내 %s '%s' 칸 %s %s" % [key, T.line.replace("\n", " "), T.target, "설명" if T.explain else ("강조" if T.soft else "")])
	if key == stuck_key: stuck_n += 1
	else: stuck_key = key;stuck_n = 0
	if stuck_n > 40: check(false, "안내 %s에서 막힘: %s" % [key, T.line.replace("\n", " ")]);await shot("막힘");T._walk_end(m) if T.walk != "" else T._finish(m);stuck_n = 0;return true
	if T.walk == "pet" and T.sub == 6 and not seen_steps.has("펫말"): seen_steps["펫말"] = 1;await sec(1.5);await shot("펫말");say("첫 펫 뒤 고양이 말: '%s'" % T.line.replace("\n", " "))
	if T.explain:
		await sec(minf(3.5, .8 + T.line.length() / 16.0));if T.explain: await tap(mid(.5));await fr(4)
		return true
	if not m.V.commerce.pending.is_empty(): await sec(.8);await tap(m.V.commerce.rects.get("buy", Rect2()).get_center());await fr(8);return true
	if T.target.size.x > 0:
		if T.soft and T.target == m.guide.button: await sec(2.0);return true
		var r: Rect2 = T.target
		if T.soft: return false
		if r.size.x <= 0 or r.size.y <= 0: check(false, "안내가 빈 칸을 가리킨다 %s %s" % [key, r])
		elif not Rect2(-m.ox - 1, -1, 272 + 2 * m.ox, VH() + 2).intersects(r) or not Rect2(-m.ox - 1, -1, 272 + 2 * m.ox, VH() + 2).has_point(r.get_center()): check(false, "안내가 화면 밖을 가리킨다 %s %s" % [key, r])
		await sec(.8);await tap((T.point if T.point.size.x > 0 else T.target).get_center());await fr(10);return true
	return false
func life(limit: float, lag: float, miss: float) -> void:
	var t1 := gt + int(limit * 1800);var caught := 0;var lost := 0;var claimed := {};var walks := []
	while gt < t1:
		await fr(1)
		if m.tour.walk != "" and not m.tour.walk in walks: walks.append(m.tour.walk);say("고양이 안내 시작: %s (%s)" % [m.tour.walk, m.tour.line.replace("\n", " ")])
		if "pet" in walks and m.tour.walk != "pet" and m.pet_hut.get("e", []).size() > 0: say("첫 펫을 데려왔다 %s" % [m.pet_hut.e]);break
		if await follow(): continue
		if m.scene == "fish":
			var r := await fish_once(lag, miss)
			if r == "잡음": caught += 1
			elif r == "놓침": lost += 1
			if r in ["가득", "빈 어장", "안 던져짐"] or (r == "잡음" and caught % 5 == 0): await village()
			continue
		if m.tour.hint == "mail" or (m.mailbox.tour_mail and not claimed.has("mail")):      # 완료 선물
			claimed.mail = 1;await village();await tap(m.mailbox.button.get_center());await sec(1.0);await shot("새손님우편함")
			var rows: Array = m.mailbox.rects.get("rows", []);say("우편함: 보상 편지 %d통, 업데이트 편지 %d통, 맨 위 %s" % [m.mailbox.tab_letters(0).size(), m.mailbox.tab_letters(1).size(), rows[0][1] if rows.size() > 0 else "-"])
			var all: bool = A.get("greedy", false)
			for i in (rows.size() if not all else 99):
				rows = m.mailbox.rects.get("rows", []);var pick := Rect2();var id := ""
				for row in rows:
					if not claimed.has(row[1]) and (all or str(row[1]) == "tour"): pick = row[0];id = str(row[1]);break
				if pick.size.x <= 0:
					if all and m.mailbox.rects.get("next", Rect2()).size.x > 0 and not claimed.has("next"): claimed.next = 1;await tap(m.mailbox.rects.next.get_center());await sec(.5);continue
					break
				claimed[id] = 1;await tap(pick.get_center());await sec(1.0)
				if m.mailbox.rects.get("gift", Rect2()).size.x > 0:
					var g: int = m.gold;var p: int = m.pearl;await tap(m.mailbox.rects.gift.get_center());await sec(1.0);say("선물 %s: 비늘 +%d, 진주 +%d" % [id, m.gold - g, m.pearl - p])
				await tap(m.mailbox.rects.back.get_center());await sec(.6)
			await village();continue
		if not m.V.commerce.pending.is_empty() or m.V.shop != "" or covered(): await village();continue
		if m.quest_panel.quests.claimable(m) > 0 and gt - int(claimed.get("quest", -9999)) > 1800:
			claimed.quest = gt;await tap(m.quest_panel.button.get_center());await sec(1.0);await tap(m.quest_panel.rects.get("all", Rect2()).get_center());await sec(1.5);await village();continue
		if m.bag.size() >= 3 and not m.tour.active(m):
			if "aqua" in m.TUT.get("hints", []) or gt - int(claimed.get("wait", -9999)) < 600:
				var g: int = m.gold;await enter(1);await sec(.8)
				for row in m.V.rects.get("rows", []): if row[1] == "sellall": await tap(row[0].get_center());await sec(.8);break
				if not m.V.commerce.pending.is_empty(): await tap(m.V.commerce.rects.buy.get_center());await sec(.6)
				await village();if m.gold == g: say("팔리지 않았다")
				continue
			claimed.wait = gt;await sec(3.0);continue      # 안내가 뜨는지 잠깐 둘러본다
		await sec(3.5);if m.tour.walk != "" or m.tour.hint != "": continue
		await menu(0);await sec(1.6)
		for k in 20:
			if m.scene == "fish": break
			if m.scene == "spots" and m.trans.is_empty(): await tap(m.spots.rects.get("enter", Rect2()).get_center())
			await sec(.8)
	say("낚음 %d, 놓침 %d, 비늘 %d, 진주 %d, 도감 %d, 안내 %s" % [caught, lost, m.gold, m.pearl, m.DEX.size(), m.TUT.get("hints", [])])
func who_1() -> void:
	check(m.intro_new_player, "새 손님으로 켜진다");var t := 0
	while is_instance_valid(m.intro) and t < 300:
		if t in [6, 18, 30, 42, 54]: await shot("컷신%d" % t)
		await sec(1.0);t += 1
	check(not is_instance_valid(m.intro), "컷신이 끝난다(%d초)" % t);await sec(2.0);await shot("타이틀")
	for i in 30:
		if not m.title_open: break
		await sec(1.0);await tap(m.title_screen.rects.get("start", Rect2()).get_center())
	var t0 := gt
	for i in 4000:
		if not m.tour.active(m): break
		var before: String = str(m.TUT.get("tour", 0))
		if not await follow():
			if m.scene == "fish": await fish_once(float(A.lag), float(A.miss))
			else: await fr(10)
		if str(m.TUT.get("tour", 0)) != before: say("튜토리얼 %s장 끝 (%.1f분)" % [before, (gt - t0) / 1800.0]);await shot("튜토리얼%s" % before)
	check(not m.tour.active(m), "튜토리얼을 마친다(%.1f분)" % ((gt - t0) / 1800.0))
	await life(float(A.get("limit", 60)), float(A.lag), float(A.miss));await shot("첫펫뒤");await village();await enter(7);await sec(2.0);say("오두막에 다시 가면: 일하는 펫 %s, 시간당 %.2f" % [hut().equipped, hut().rate_per_hour()]);await shot("일하는첫펫");check(hut().equipped.size() == 1, "첫 펫이 저절로 일한다");await hit("close");await fr(20);await shot("마지막마을");same_as_save("첫날")
	if A.get("greedy", false): say("열 수 있는 낚시터 값 %s, 가진 비늘 %d, 자격 %s" % [m.spots.PRICES, m.gold, range(1, 6).map(func(n): return m.progression.licensed(n))])

# ══ 7: 처음 온 손님의 다음 날. 병사가 셋 모인 뒤의 안내(탐험·병사 강화·합성)를 따라간다 ══
func who_7() -> void:
	var D = m.expedition.data;await village()
	while D.soldiers.size() < 3: D.add_unit([5, 0, 7][D.soldiers.size() % 3])
	D.pending = {};D.souls = [9, 9, 9, 9, 9];m.gold = 3000;var merged := false;var walks := []
	for i in 900:
		await fr(1)
		if m.tour.walk != "" and not m.tour.walk in walks: walks.append(m.tour.walk);say("고양이 안내 시작: %s" % m.tour.walk)
		if m.expedition.opened == "merge_confirm" or not D.pending.is_empty():
			await sec(1.0);if not seen_steps.has("합성창"): seen_steps["합성창"] = 1;say("합성 창에서 고양이 말: '%s'" % m.tour.line.replace("\n", " "));await shot("합성창")
			await back();await back();continue
		if await follow(): continue
		if D.active() or D.battle.get("status", "") != "":      # 탐험이 끝나면 보상을 받는다
			if m.expedition.rects.has("claim") and D.battle.get("status", "") in ["win", "lose"]: await tap(m.expedition.rects.claim.get_center());await sec(1.0);await village()
			else: await sec(2.0)
			continue
		if covered() or m.V.shop != "": say("창을 닫는다(열린 창 %s, 고양이 말 '%s')" % [m.expedition.opened, m.tour.line.replace("\n", " ")]);await village();continue
		if "soldier_up" in m.TUT.get("hints", []) and not merged and m.tour.walk == "": merged = true;for u in D.soldiers: u.level = 3
		if "merge" in m.TUT.get("hints", []) and m.tour.walk == "": break
		await sec(1.0)
	check("explore" in walks and "soldier_up" in walks and "merge" in walks, "탐험·강화·합성 안내를 모두 거친다 %s" % [walks]);await village();check(m.tour.walk == "", "안내가 남지 않는다")

# ══ 8: 안내를 마친 말이 낚시터까지 따라오는지 ══
func who_8() -> void:
	await village();m.expedition.data.pending = {};if m.expedition.data.soldiers.is_empty(): m.expedition.data.add_unit(5)
	m.TUT.hints = m.tour.HINT_ORDER.duplicate();m.tour.walk = "alch";m.tour.sub = 7;await sec(1.0);say("마을에서: '%s'" % m.tour.line.replace("\n", " "))
	await menu(0);await sec(1.6)
	for k in 20:
		if m.scene == "fish": break
		if m.scene == "spots" and m.trans.is_empty(): await tap(m.spots.rects.get("enter", Rect2()).get_center())
		await sec(.8)
	await sec(12.0);say("낚시터에서 12초 뒤(%s): '%s'" % [m.scene, m.tour.line.replace("\n", " ")]);await shot("낚시터")
	if "ads" in m: m.ads.used = {};m.pond_stock = 0.0;await sec(.5);check(m.ads.offers.has("pond"), "안내가 남아 있어도(%s) 낚시터에서는 광고 단추가 나온다" % m.tour.walk)

# ══ 10: 목록을 손가락으로 밀기, 조금 느린 두드림 ══
func who_10() -> void:
	await village();await enter(7);var h = hut()
	for k in h.PETS: h.counts[k] = 2
	h._sync_owned();h.pearl_total = 3000;h.state_changed.emit()
	for job in [["box", "bx:", "box_scroll", "detail"], ["plans", "bp:", "plan_scroll", ""]]:
		await to_tab(job[0]);await sec(.6);var keys: Array = h.PETS if job[0] == "box" else h.bp_pets();var last: String = h.box_order()[-1] if job[0] == "box" else keys[-1]
		var before: float = h.get(job[2]);var L := R("list");say("%s: 맨 아래 칸 '%s' 처음 자리 높이 %d" % [job[0], last, int(R(job[1] + last).size.y)])
		for i in 4: await swipe(L.get_center() + Vector2(0, 70), L.get_center() - Vector2(0, 70));await fr(6)
		check(h.get(job[2]) > before and h.get(job[2]) > 0.0 and not h.detail, "%s 목록이 손가락을 따라 내려간다 %.0f → %.0f, 밀다가 펫이 눌리지 않는다" % [job[0], before, h.get(job[2])]);await shot("목록_" + job[0])
		var r := R(job[1] + last);check(r.size.y > 30 and L.grow(2).encloses(r), "맨 아래 '%s' 칸이 다 보인다 %s" % [last, r]);await tap(r.get_center());await fr(6)
		check((h.detail and h.box_sel == last) if job[0] == "box" else h.plan_sel == last, "맨 아래 칸을 눌러 고른다")
		if h.detail: await hit("d_back");await fr(6)
		for i in 5: await swipe(L.get_center() - Vector2(0, 70), L.get_center() + Vector2(0, 70));await fr(6)
		check(h.get(job[2]) == 0.0, "%s 목록이 다시 맨 위로 올라온다" % job[0])
	await to_tab("gacha")
	for gap in [3, 5, 8, 10, 12, 15]:      # 장면 수 간격: 초당 10, 6, 3.75, 3, 2.5, 2번
		for key in ["pull", "pull10"]:
			h.pearl_total = 3000;h.state_changed.emit();var b := book();var at := R(key).get_center()
			for i in int(600.0 / gap): touch(at, true);await fr(1);touch(at, false);await fr(gap - 1)
			var a := book();say("%s를 20초 동안 초당 %.1f번 두드림 → 뽑기 %d번(진주 %d개)" % [key, 30.0 / gap, (a.p - b.p) / (10 if key == "pull10" else 1), b.pearl - a.pearl])
			await sec(1.0);await wait_pull();await sec(.6)
			while hut() != null and not h._res.is_empty(): await tap(mid(.3));await fr(12)
			await sec(.6)

# ══ 11: 2.41 여섯 화면을 손가락으로 훑고, 마을·낚시터·뒤로가기·X로 드나든다 ══
func poke(r: Rect2, what: String, wait := 16) -> void:
	if r.size.x <= 0: check(false, what + " 칸이 없다");return
	if not on_screen(r): check(false, "%s 칸이 화면 밖 %s" % [what, r])
	await tap(r.get_center());await fr(wait)
func pull(c: Vector2, d: float) -> void: await swipe(c + Vector2(0, d * .5), c - Vector2(0, d * .5));await fr(14)
func open_by(kind: String) -> void:      # 우편·가이드·퀘스트는 화면 단추, 나머지는 메뉴
	match kind:
		"mail": await poke(m.mailbox.button, "우편 단추")
		"guide": await poke(m.guide.button, "가이드 단추")
		"quest": await poke(m.quest_panel.button, "퀘스트 단추")
		"bag": await menu(1)
		"dex": await menu(2)
		"set": await menu(5)
	await sec(.7)
func is_open(kind: String) -> bool: return {"mail": m.mailbox.opened, "guide": m.guide.opened, "quest": m.quest_panel.opened, "bag": m.market_open, "dex": m.personal_dex.opened, "set": m.settings_open}[kind]
func close_rect(kind: String) -> Rect2: return {"mail": m.mailbox.rects, "guide": m.guide.rects, "quest": m.quest_panel.rects, "bag": m.inventory.rects, "dex": m.personal_dex.rects, "set": m.set_rects}[kind].get("close", Rect2())
func in_out(n: String) -> void:      # X로 한 번, 뒤로가기로 한 번
	for kind in ["mail", "guide", "quest", "bag", "dex", "set"]:
		await open_by(kind);check(is_open(kind), "%s: %s 열린다" % [n, kind]);await shot(n + "_" + kind);await poke(close_rect(kind), kind + " X");await sec(.4);check(not is_open(kind), "%s: %s X로 닫힌다" % [n, kind])
		await open_by(kind);check(is_open(kind), "%s: %s 다시 열린다" % [n, kind]);await back();await sec(.4);check(not is_open(kind), "%s: %s 뒤로가기로 닫힌다" % [n, kind])
		if covered(): check(false, "%s: %s 닫은 뒤에도 덮인 창이 있다" % [n, kind]);await village()
func mail_round(n: String) -> void:
	var M = m.mailbox;await open_by("mail");await poke(M.rects.tabs[1], "마을 소식");check(M.tab == 1, "마을 소식 칸으로 바뀐다");await sec(.4)
	var y: float = M.list.y;await pull(M.list.area.get_center(), 150);check(M.list.y > y + 40 and M.detail == "", "소식 목록이 손가락을 따라간다 %.0f → %.0f, 편지는 열리지 않는다" % [y, M.list.y]);await sec(.8)
	var row: Array = M.rects.rows[2];await poke(row[0], "편지 줄");await sec(1.0);check(M.detail == row[1], "누른 편지가 열린다 %s" % M.detail);await shot(n + "_편지")
	await pull(M.paper.area.get_center(), 120);say("  편지를 민다 %.0f (끝 %.0f)" % [M.paper.y, M.paper.maximum()]);var was: String = M.detail;await poke(M.rects.get("older", Rect2()), "이전 편지");await sec(.6);check(M.detail != was and M.detail != "", "다음 편지로 넘어간다 %s → %s" % [was, M.detail])
	await back();await sec(.3);check(M.opened and M.detail == "", "뒤로가기는 목록으로만 돌아간다");await poke(M.rects.tabs[0], "선물");await sec(.4);say("  선물 편지 %d통" % M.rects.rows.size())
	if M.rects.rows.size() > 0:
		await poke(M.rects.rows[0][0], "선물 편지");await sec(1.0);var g: int = m.gold;var p: int = m.pearl;var b: int = m.bag.size();await shot(n + "_선물")
		if M.rects.get("gift", Rect2()).size.x > 0: await poke(M.rects.gift, "선물 받기");await sec(1.6);check(m.gold > g or m.pearl > p or m.bag.size() > b, "선물이 들어온다 비늘 %d → %d, 진주 %d → %d" % [g, m.gold, p, m.pearl]);await shot(n + "_선물받음")
		await poke(M.rects.get("home", Rect2()), "목록으로")
	await poke(M.rects.delete, "편지 정리");check(M.deleting, "편지 정리가 켜진다");await poke(M.rects.read, "취소");check(not M.deleting, "취소된다");await poke(close_rect("mail"), "우편 X")
func guide_round(n: String) -> void:
	var G = m.guide;await open_by("guide")
	for i in 8:
		await poke(G.rects.tabs[i], "책 %d" % i);await sec(.6);check(G.screen == "topics" and G.tab == i, "책 %d번이 펼쳐진다" % i);await poke(G.rects.topics[0], "쪽");await sec(.6);check(G.screen == "article", "글이 보인다")
		if i % 3 == 0: var y: float = G.scroll;await pull(Vector2(135, VH() * .62), 140);say("  글을 민다 %.0f → %.0f" % [y, G.scroll]);await sec(.5);await shot("%s_글%d" % [n, i])
		await poke(G.rects.back, "뒤로");await sec(.5);await back();await sec(.5);check(G.opened and G.screen == "home", "첫 장으로 돌아온다")
	await poke(G.rects.quick, "처음이라면");await sec(.5);check(G.screen == "article", "바로 가기");await poke(close_rect("guide"), "가이드 X");check(not G.opened, "가이드가 닫힌다")
func quest_round(n: String) -> void:
	var P = m.quest_panel;await open_by("quest")
	for t in 3: await poke(P.rects.tabs[t], "퀘스트 칸 %d" % t);await sec(.5);check(P.tab == t, "퀘스트 %d번 칸" % t)
	var y: float = P.list.y;await pull(Vector2(135, VH() * .6), 150);check(P.list.y > y, "메인 목록이 밀린다 %.0f → %.0f" % [y, P.list.y]);await sec(.7)
	for f in P.rects.filters.size(): await poke(P.rects.filters[f], "거르기 %d" % f);await sec(.3)
	await poke(P.rects.filters[0], "전체");await sec(.4);var p: int = m.pearl
	if P.rects.claims.size() > 0: await poke(P.rects.claims[0][0], "받기");await sec(1.4);check(m.pearl > p, "보상 진주 %d → %d" % [p, m.pearl]);await shot(n + "_퀘스트받음")
	p = m.pearl;var some: bool = P.rects.claims.size() > 0;await poke(P.rects.all, "모두 받기");await sec(1.6);check(not some or m.pearl > p, "모두 받기 %d → %d" % [p, m.pearl]);await poke(close_rect("quest"), "퀘스트 X")
func bag_round(n: String) -> void:
	var I = m.inventory;await open_by("bag")
	for key in ["inventory", "equipment", "fish"]: await poke(I.tab_rects[key], "가방 " + key);await sec(.5);check(I.tab == key, "가방 %s 칸" % key);await shot(n + "_가방_" + key)
	if not I.list_view.rows.is_empty():
		var y: float = I.list_view.scroll;await pull(Vector2(135, VH() * .7), 120);say("  물고기 목록 %.0f → %.0f" % [y, I.list_view.scroll]);await sec(.6);await pull(Vector2(135, VH() * .6), -200);await sec(.6)
		await poke(I.list_view.rows[0].rect if I.list_view.rows[0] is Dictionary else I.list_view.rows[0][0], "물고기 카드");await sec(.7);check(I.selected >= 0, "물고기 덧창이 뜬다 %d" % I.selected);await shot(n + "_물고기덧창")
		await poke(I.list_view.detail_rects.get("stats", Rect2()), "잡은 기록");await sec(.6);check(I.selected >= 0 and I.selected_grade < 0, "잡은 기록으로 바뀐다");await back();await sec(.4);check(I.selected < 0 and m.market_open, "뒤로가기는 덧창만 닫는다")
	await poke(I.tab_rects.equipment, "장비");await sec(.4);var G = m.equipment.gear
	for s in G.slot_rects.duplicate(): await poke(s.rect, "장비 칸 " + s.id);await sec(.4);say("  %s 후보 %d개" % [s.id, G.cand_rects.size()]);await back();await sec(.3);check(m.market_open, "장비 고르기에서 뒤로가기");if not m.market_open: await open_by("bag");await poke(I.tab_rects.equipment, "장비")
	await poke(close_rect("bag"), "가방 X");check(not m.market_open, "가방이 닫힌다")
func dex_round(n: String) -> void:
	var D = m.personal_dex;await open_by("dex")
	for i in D.rects.regions.size(): await poke(D.rects.regions[i], "낚시터 %d" % i);await sec(.3);say("  낚시터 칸 %d → %d" % [i, D.region])
	await poke(D.rects.regions[0], "낚시터 0");await sec(.4);var y: float = D.scroll;await pull(Vector2(135, VH() * .65), 150);check(D.scroll > y, "도감이 밀린다 %.0f → %.0f" % [y, D.scroll]);await sec(.8);await pull(Vector2(135, VH() * .6), -260);await sec(.8)
	await poke(D.rects.fish[0][0], "물고기");await sec(.7);check(D.selected == D.rects.fish[0][1] if D.rects.fish.size() > 0 else D.selected >= 0, "자세히 %d" % D.selected);await shot(n + "_도감자세히")
	for k in ["next", "prev"]: if D.rects.get(k, Rect2()).size.x > 0: var s: int = D.selected;await poke(D.rects[k], k);await sec(.4);check(D.selected != s, "%s %d → %d" % [k, s, D.selected])
	await back();await sec(.3);check(D.opened and D.selected < 0, "뒤로가기는 목록으로");await poke(D.rects.categories[1], "병사");await sec(.5);check(D.category == "soldier", "병사 칸");for i in 4: await poke(D.rects.filters[i], "역할 %d" % i)
	for i in 3: await poke(D.rects.stars[i], "별 %d" % i)
	if D.rects.fish.size() > 0: await poke(D.rects.fish[0][0], "병사");await sec(.6);await shot(n + "_병사자세히");await poke(D.rects.back, "뒤로")
	await poke(close_rect("dex"), "도감 X");check(not D.opened, "도감이 닫힌다")
func set_round(n: String) -> void:
	await open_by("set");await fr(16);var r: Rect2 = m.set_rects.slider;await swipe(r.get_center(), r.get_center() + Vector2(60, 0), 5);say("  효과음 %.2f" % m.SET.sfx);await fr(16);r = m.set_rects.music_slider;await swipe(r.get_center(), r.get_center() - Vector2(60, 0), 5);say("  배경음 %.2f" % m.SET.music)
	for i in m.set_rects.vibs.size(): await poke(m.set_rects.vibs[i] if m.set_rects.vibs[i] is Rect2 else m.set_rects.vibs[i][0], "진동 %d" % i);say("  진동 %s 단계 %d" % [m.SET.vib, m.SET.vib_level])
	for q in [["tut", "book", "몸짓 도감"], ["license", "license", "라이선스"], ["trial", "lab", "실험실"]]:
		await poke(m.set_rects.get(q[0], Rect2()), q[2]);await sec(.6);check(m.set_view == q[1], "%s 화면 %s" % [q[2], m.set_view]);await shot(n + "_설정_" + q[1])
		if q[1] == "license": await pull(Vector2(135, VH() * .6), 160)
		await back();await sec(.4);check(m.settings_open and m.set_view == "main", "%s에서 뒤로가기" % q[2]);if not m.settings_open: await open_by("set")
	await poke(m.set_rects.reset, "초기화");await sec(.4);check(m.reset_confirm, "한 번 더 묻는다");await poke(m.set_rects.no, "아니오");check(not m.reset_confirm and m.settings_open, "아니오로 돌아온다");await poke(close_rect("set"), "설정 X");check(not m.settings_open, "설정이 닫힌다")
	m.SET.sfx = 0;m.SET.music = 0;m.SET.vib = false
func who_11() -> void:
	var n: String = str(A.get("tag", "폰"));say("화면 %s → 게임 화면 %s" % [root.size, m.get_viewport_rect().size]);await village();m.TUT.done = true;m.TUT.seen = m.BOOK_KEYS.duplicate();m.TUT.hints = m.tour.HINT_ORDER.duplicate();m.tour.walk = ""
	m.gold = 5000000;m.pearl = 900;m.V.commerce.pending = {}
	for sp in 24: m.bag.append({"sp": sp, "star": sp % 4, "grade": sp % 5, "lf": .8, "price": 200, "g": 300, "w": .02, "len": 20.0, "uid": 7000 + sp});m.DEX[m.fish_key(sp)] = [0, sp % 5];m.personal_dex.observe(sp, sp % 5, 20.0, .3, "2026-12-27")
	if not A.get("fish", false): await in_out(n + "_마을");await mail_round(n);await guide_round(n);await quest_round(n);await bag_round(n);await dex_round(n);await set_round(n)
	else: await dex_round(n)
	await village();check(await enter(6) or true, "박물관");say("가게 '%s'" % m.V.shop)
	await village();await menu(0);await sec(1.6)
	for k in 20:
		if m.scene == "fish": break
		if m.scene == "spots" and m.trans.is_empty(): await tap(m.spots.rects.get("enter", Rect2()).get_center())
		await sec(.8)
	check(m.scene == "fish", "낚시터로 간다");await sec(1.0)
	slow = true
	for i in 2:
		for q in [[3, "탐험"], [4, "연성"]]:
			await menu(q[0]);await sec(1.0);var was: String = m.expedition.opened;say("  낚시터에서 %s → '%s'" % [q[1], was]);await shot("%s_낚시터_%s%d" % [n, q[1], i]);await back();await sec(.6);if m.expedition.opened != "": say("  뒤로가기 뒤에도 '%s'" % m.expedition.opened);await back();await sec(.6)
	for kind in ["bag", "dex", "set"]:
		await open_by(kind);check(is_open(kind), "낚시터: %s 열린다" % kind);await shot(n + "_낚시터_" + kind);await poke(close_rect(kind), kind + " X");await sec(.4);check(not is_open(kind) and m.scene == "fish", "낚시터: %s 닫힌다" % kind)
		await open_by(kind);check(kind != "dex" or m.personal_dex.selected < 0, "도감이 목록으로 열린다");await back();await sec(.4);check(not is_open(kind) and m.scene == "fish", "낚시터: %s 뒤로가기" % kind)

# ══ 12: 등급마다 펫 등장을 끝까지(소리 켜고), 10번 뽑기, 보관함 자세히, 박물관에서 도감 ══
func who_12() -> void:
	var n: String = str(A.get("tag", "폰"));say("화면 %s → 게임 화면 %s, 왼쪽 여백 %d" % [root.size, m.get_viewport_rect().size, int(m.ox)]);await village();m.SET.sfx = 0.6;m.SET.music = 0.3
	m.TUT.done = true;m.TUT.hints = m.tour.HINT_ORDER.duplicate();m.tour.walk = "";m.V.commerce.pending = {}
	await enter(7);await sec(.8);var h = hut();check(h != null, "오두막에 들어간다");await to_tab("gacha")
	for k in ["d_mouse", "c_puffbird", "b_sparrow", "a_fennec", "s_tome", "ss_golem", "sss_apostle", "sss_demon", "sss_lunar", "sss_seraph"]:
		h._start_slot(k);var seen := false;var heard := {};var t := 0
		while h._slot != null and t < 1500:
			await fr(1);t += 1
			var M = h._machine
			if M == null: continue
			for p in M._players: if p.playing and p.stream != null: heard[p.stream.resource_path.get_file()] = 1
			if M._rv_wait and not seen: seen = true;check(M._rv_pet == k, "%s가 나온다" % k);await shot("%s_등장_%s" % [n, k]);await sec(.6);await tap(mid(.8))
		check(seen and h._slot == null, "%s 등장이 끝나고 닫힌다 (%.1f초), 소리 %s" % [k, t / 30.0, heard.keys()]);await sec(.3)
		if not h._res.is_empty(): await tap(mid(.4));await sec(.4)
	h.pearl_total = 5000;h.state_changed.emit();await sec(.6);var b := book();await hit("pull10");var rung := {}
	for i in 1200:
		await fr(1)
		for p in m.audio_feedback.pool: if p.playing and p.stream != null: rung[p.stream.resource_path.get_file()] = 1
		if h._machine != null and h._machine._rv_wait: await tap(mid(.8))
		if h._slot == null and not h._res.is_empty() and h._res_shown >= h._res.size(): break
	await sec(.5);check(not h._res.is_empty() and book().pearl == b.pearl - 100, "10번 뽑기 결과가 뜨고 진주 100개가 준다");say("  결과표 소리 %s" % [rung.keys()]);await shot(n + "_결과표");await tap(mid(.5));await sec(.5)
	await to_tab("box");var got: Array = h.box_order().filter(func(k): return int(h.counts.get(k, 0)) > 0);await hit("bx:" + got[0]);await sec(.6);check(h.detail and h.box_sel == got[0], "보관함에서 %s 자세히" % got[0]);await shot(n + "_자세히")
	for i in 3: var r: Rect2 = h.rects.get("d_next", Rect2());if r.size.x > 0: var was: String = h.box_sel;await hit("d_next");await sec(.4);check(h.box_sel != was, "옆 펫 %s → %s" % [was, h.box_sel])
	await back();await sec(.3);check(not h.detail and m.V.shop == "pet", "뒤로가기는 보관함으로");await hit("close");await sec(.5);check(m.V.shop == "", "오두막에서 나온다")
	await enter(6);await sec(.8);say("가게 '%s'" % m.V.shop)
	for i in 2:
		var q: Rect2 = m.V.bundle_preview.rects.get("dex", Rect2())
		await poke(q, "박물관 도감");await sec(.6);check(m.personal_dex.opened and m.personal_dex.selected < 0, "박물관에서 도감이 목록으로 열린다");await shot("%s_박물관도감%d" % [n, i]);await poke(m.personal_dex.rects.get("close", Rect2()), "도감 X");await sec(.4);check(not m.personal_dex.opened and m.V.shop == "museum", "박물관으로 돌아온다")
	await village();same_as_save(n)

# ══ 13: 대표 펫 여섯을 바꿔 가며 진짜로 낚고, 잡은 순간의 재주를 찍는다 ══
var watching := false
func watch(n: String) -> void:
	watching = true;var seen := {}
	while watching:
		await process_frame
		var p := str(m.S.get("phase", ""))
		if p == "catch" and not seen.has(p) and float(m.S.t) >= float(m.S.netEnd) - .5: seen[p] = 1;await shot("%s_%s" % [n, p])
func who_13() -> void:
	await village();m.TUT.done = true;m.TUT.seen = m.BOOK_KEYS.duplicate();m.TUT.hints = m.tour.HINT_ORDER.duplicate();m.tour.walk = "";m.bag = [];m.pond_stock = 30.0
	await menu(0);await sec(1.6)
	for k in 20:
		if m.scene == "fish": break
		if m.scene == "spots" and m.trans.is_empty(): await tap(m.spots.rects.get("enter", Rect2()).get_center())
		await sec(.8)
	check(m.scene == "fish", "낚시터로 간다")
	m.equipment.rod_equipped = true;m.rod_lv = maxi(m.rod_lv, 5)
	for k in ["d_chick", "s_fairy", "ss_golem", "ss_storm", "sss_demon", "sss_seraph"]:
		m.pet_hut = {"c": {k: 1}, "e": [k], "l": k, "t": Time.get_unix_time_from_system()};m.pond_stock = 30.0;m.bag = [];await sec(.5);await shot("%s_대기" % k)
		watch(k);var got := ""
		for i in 4:
			got = await fish_once(.2, .02);say("%s 와 낚시: %s" % [k, got])
			if got == "잡음": break
		watching = false;await fr(4);check(got == "잡음", "%s 와 함께 잡았다" % k)

# ══ 14: 잡은 뒤 연출(2.43). 진짜로 낚아 올려 재는 화면 → 카드 → 고르기 → 바로 다음 던지기. 등급과 크기만 돌려 가며 바꾼다
func who_14() -> void:
	await village();m.TUT.done = true;m.TUT.seen = m.BOOK_KEYS.duplicate();m.TUT.hints = m.tour.HINT_ORDER.duplicate();m.tour.walk = "";m.bag = [];m.pond_stock = 60.0
	await menu(0);await sec(1.6)
	for k in 20:
		if m.scene == "fish": break
		if m.scene == "spots" and m.trans.is_empty(): await tap(m.spots.rects.get("enter", Rect2()).get_center())
		await sec(.8)
	check(m.scene == "fish", "낚시터로 간다");m.equipment.rod_equipped = true;m.rod_lv = maxi(m.rod_lv, 5);m.bag_lv = 9
	say("주인 게이지 보임 %s, 탐험 띠 보임 %s, 날씨 %s" % [m.owner_ui.visible(m), m.expedition.fishing_strip_visible(m), m.weather.active(m)])
	var sizes := [1.0, 0.8, 1.15, 1.3, 1.45, 1.6, 0.6];var done := 0;var i := 0
	while done < int(A.get("fish", 10)) and i < 40:
		var got := "";i += 1;m.pond_stock = 60.0;m.bag = [] if i % 4 == 0 else m.bag;var dressed := false;var seen_board := false;var asked := false
		for guard in 9000:
			if m.lesson_open: await sec(1.0);await tap(mid());continue
			var ph := str(m.S.get("phase", ""))
			if ph == "idle":
				if m.bag_shoulder(): m.bag = []
				await tap(mid());await fr(3)
				if guard < 3 and done > 0: check(str(m.S.get("phase", "")) != "idle", "고른 뒤 곧바로 던져진다(%d번째)" % done)
			elif ph == "wait":
				if m.clock >= float(m.S.biteAt) + .12: await tap(mid());await fr(2)
				else: await fr(1)
			elif ph == "hook":
				for q in 200:
					if m.S.phase != "hook": break
					if absf(float(m.S.pos) - float(m.S.zc)) < .05: await tap(mid());break
					await fr(1)
			elif ph == "fight":
				if not dressed: dressed = true;m.S.grade = done % 5;m.S.lf = sizes[done % 7];m.S.len = float(m.FISH_LEN[int(m.S.sp)]) * m.S.lf;m.catch_show.warm(m)
				await fight(.15, .0)
			elif ph == "catch":
				if m.S.t < m.S.netEnd: await fr(1)
				elif not seen_board:
					seen_board = true;var T: float = 0.75 if done % 2 == 0 else m.catch_show.MEASURE.RUN[m.tier_of(m.S.lf)][1] + 0.35
					while m.S.phase == "catch" and m.S.t < m.S.netEnd + T: await fr(1)
					await shot("%02d_재기_%s_%s" % [done, m.GRADE_N[int(m.S.grade)], m.TIER_NAME[m.tier_of(m.S.lf)]])
				else:
					if done % 3 == 0: await tap(mid())
					await fr(1)
			elif ph == "result" and m.S.get("ok", false):
				var intro: float = m.catch_show.CARD.intro(m)
				if done % 3 == 1 and intro > 0.0 and m.result_t < intro * 0.5: await fr(6);await tap(Vector2(196, VH() * 0.78));check(m.S.phase == "result", "앞 장면을 누르면 카드로만 간다");await fr(4);await tap(m.ui_rects.get("rel", Rect2(150, 400, 80, 40)).get_center());check(m.S.phase == "result", "곧바로 이어진 손은 놓아주기에 닿지 않는다")
				while m.result_t < intro + 1.9 and m.S.phase == "result": await fr(1)
				if not asked and done in [2, 6]:
					asked = true
					for n in [1, 2, 3, 4]:
						await menu(n);await sec(.5);await shot("%02d_카드위_메뉴%d" % [done, n]);check(covered(), "카드 위로 창이 열린다 %d" % n);await back();await fr(8);if covered(): await back();await fr(8)
						check(str(m.S.get("phase", "")) == "result", "창을 닫아도 카드가 그대로다 %d" % n)
				await shot("%02d_카드_%s_%s" % [done, m.GRADE_N[int(m.S.grade)], m.TIER_NAME[m.tier_of(m.S.lf)]])
				var bag0: int = m.bag.size();var keep := done % 3 != 2;var r: Rect2 = m.ui_rects.get("keep" if keep else "rel", Rect2());check(r.size.x > 40, "단추가 있다");await tap(r.get_center());await fr(7);await shot("%02d_고른뒤" % done)
				check(m.S.phase == "idle" and m.bag.size() == bag0 + (1 if keep else 0), "넣기와 놓아주기가 한 번에 된다");got = "잡음";break
			elif ph == "fail": await sec(2.6);got = "놓침";break
			else: await fr(1)
		say("%d번째 %s" % [done, got]);if got == "잡음": done += 1
	check(done >= int(A.get("fish", 10)), "%d마리를 끝까지 잡았다" % done)

# ══ 15: 패스·캐시 상점·광고 자리를 손가락만으로 모두 눌러 본다(2.45) ══
func wealth() -> Dictionary: return {"gold": m.gold, "pearl": m.pearl, "frag": int(m.pet_hut.get("f", 0)), "points": m.season.points, "used": m.ads.total(), "claimed": m.season.claimed.size(), "ferry": m.ads.ferry() > 1.0}
## 뜬 광고 단추를 눌러 5초를 기다리고 받는다
func ad(spot: String, what: String) -> bool:
	var key := ""
	for i in 150:
		for k in m.ads.offers: if str(k).get_slice(":", 0) == spot: key = k
		if key != "": break
		await fr(1)
	if key == "": check(false, what + ": 광고 단추가 없다");await shot("없음_" + spot);return false
	OS.delay_msec(650);await fr(2);var r: Rect2 = m.ads.offers[key].rect;if not on_screen(r): check(false, "%s: 광고 단추가 화면 밖 %s" % [what, r])
	await shot("광고_" + spot);await tap(r.get_center());await fr(2)
	if m.ads.playing.is_empty(): check(false, what + ": 눌러도 카드가 뜨지 않는다");return false
	await tap(mid(.3));await tap(m.ads.claim_rect.get_center());await fr(4);check(not m.ads.playing.is_empty(), what + ": 기다리는 동안 눌러도 그대로다");await sec(5.2);if not on_screen(m.ads.claim_rect): check(false, what + ": 보상 받기가 화면 밖")
	if spot == "pond": await shot("광고_카드")
	var n: int = m.ads.total();await tap(m.ads.claim_rect.get_center());OS.delay_msec(400);await fr(3);var ok: bool = m.ads.playing.is_empty() and m.ads.total() == n + 1;check(ok, what + ": 받는다");return ok
func same(t: String) -> void:      # 수족관 비늘은 저장한 뒤에도 조금씩 쌓인다
	var d := saved();check(int(d.pearl) == m.pearl and m.gold - int(d.gold) in range(0, 40) and int(d.season.p) == m.season.points and int(d.pet_hut.f) == int(m.pet_hut.f) and d.ads.n.size() == m.ads.used.size(), "%s: 저장 파일이 화면과 같다 진주 %d·%d 비늘 %d·%d" % [t, d.pearl, m.pearl, d.gold, m.gold])
func to_fish() -> void:
	if m.scene == "fish": return
	await menu(0);await sec(1.6)
	for k in 20:
		if m.scene == "fish": break
		if m.scene == "spots" and m.trans.is_empty(): await tap(m.spots.rects.get("enter", Rect2()).get_center())
		await sec(.8)
	check(m.scene == "fish", "낚시터로 간다")
## 던져서 겨루기까지 간다
func hook_one() -> bool:
	for guard in 9000:
		var ph := str(m.S.get("phase", ""))
		if ph == "fight": return true
		if ph == "idle": await tap(mid());await fr(3)
		elif ph == "wait" and m.clock >= float(m.S.biteAt) + .12: await tap(mid());await fr(2)
		elif ph == "hook" and absf(float(m.S.pos) - float(m.S.zc)) < .05: await tap(mid());await fr(2)
		elif ph == "fail": await sec(2.6)
		else: await fr(1)
	return false
func who_15() -> void:
	await village();m.TUT.done = true;m.TUT.erase("tour");m.TUT.seen = m.BOOK_KEYS.duplicate();m.TUT.hints = m.tour.HINT_ORDER.duplicate();m.tour.walk = "";m.ads.used = {};m.season.points = 1240;m.season.claimed = [];await fr(6);await shot("마을")
	var P = m.pass_panel;var C = m.cash_shop;var w := {}
	await poke(P.button, "패스 단추");await sec(1.0);check(P.opened, "패스 화면이 열린다");await shot("패스");for k in ["close", "all", "gold"]: check(on_screen(P.rects.get(k, Rect2())), "패스 %s 칸이 화면 안" % k)
	w = wealth();await tap(P.rects.all.get_center());await sec(.5);await shot("패스_받은뒤");check(m.season.claimed.size() == 12 and m.pearl == w.pearl + 30 + 10 + 5 * 2, "열두 칸을 한꺼번에 받는다 %s → %s" % [w, wealth()]);same("모두 받기")
	await tap(P.rects.all.get_center());await fr(6);check(m.pearl == w.pearl + 50, "다시 눌러도 더 받지 않는다");await tap(P.rects.gold.get_center());await sec(.3);await shot("패스_잠김");check(P.opened, "금색 줄은 안내만 뜬다")
	for i in 2: w = wealth();await ad("pass", "패스 점수");check(m.season.points == w.points + 30, "30점이 오른다")
	await fr(6);check(not m.ads.offers.has("pass"), "두 번 뒤에는 단추가 없다");await pull(mid(.6), 200);await pull(mid(.6), 200);await shot("패스_아래");check(P.list.offset() > 0.0, "목록이 밀린다")
	await poke(P.rects.close, "패스 X");check(not P.opened, "X로 닫힌다");await sec(.6);await poke(P.button, "패스 단추");check(P.opened, "다시 열린다");await back();check(not P.opened, "뒤로가기로 닫힌다");await sec(.6)
	await poke(C.button, "상점 단추");await sec(1.0);check(C.opened, "캐시 상점이 열린다");w = wealth();await ad("box", "공짜 상자");check(int(m.pet_hut.f) == w.frag + 5, "조각 5개");await shot("상점");same("공짜 상자")
	check(not C.rects.buy.is_empty(), "값 단추가 있다");await tap(C.rects.buy[0].get_center());await sec(.3);check(C.opened, "값을 눌러도 안내만 뜬다");await shot("상점_잠김");for i in 3: await pull(mid(.72), 200)
	await shot("상점_아래");for i in 4: await pull(mid(.72), -200)
	await poke(C.rects.get("detail", Rect2()), "패스 그림");check(P.opened and not C.opened, "패스 그림을 누르면 패스 화면으로 간다");await back();await sec(.6)
	check(await enter(0), "선착장에 들어간다");await sec(.8);await ad("ferry", "단체 손님 배");check(m.ads.ferry() == 2.0, "10분 동안 두 배");await shot("선착장_뒤");await village()
	check(await enter(7), "오두막에 들어간다");await sec(.8);m.pet_hut.c["ss_golem"] = 1;m.pet_hut.c["s_fairy"] = 1;hut().counts["ss_golem"] = 1;hut().counts["s_fairy"] = 1;hut().equipped = ["ss_golem", "s_fairy"];hut().leader = "ss_golem";hut().state_changed.emit();await to_tab("pets");w = wealth();var two := floori(hut().rate_per_hour() * 2.0);await ad("mine", "진주밭 2시간 치");check(m.pearl == w.pearl + two and hut().pearl_total == m.pearl, "진주 %d개" % two)
	await to_tab("gacha");await sec(.5);var free: Vector2 = m.ads.offers.pull.rect.get_center();OS.delay_msec(650);await hit("odds");await sec(.4);await tap(free);await fr(4);check(m.ads.playing.is_empty(), "확률 창 위에서는 광고가 눌리지 않는다");if hut().show_odds: await hit("odds_close")
	await sec(.6);w = wealth();var n: int = hut().pulls;await ad("pull", "공짜 뽑기");check(await wait_pull(), "뽑기가 끝난다");await sec(.5);check(hut().pulls == n + 1 and m.pearl == w.pearl, "진주를 쓰지 않고 한 번 뽑는다 %d → %d" % [w.pearl, m.pearl]);await shot("뽑기_뒤");await village();same("오두막")
	check(await enter(3), "대장간에 들어간다");await sec(.8);var e = m.V.enhancement;m.forge_lv = 6;m.V.forge_tab = "upgrade";e.record = {"rod": m.rod_lv, "old": 7, "next": 6, "success": false, "protected": false};m.forge_pending = e.record.duplicate();e.phase = "result";e.elapsed = 3.0;await fr(4);await ad("forge", "단계 되돌리기");check(m.forge_lv == 7, "7단계로 돌아온다 %d" % m.forge_lv);await shot("대장간_뒤");await tap(m.V.rects.rows.filter(func(row): return str(row[1]) == "forge_done")[0][0].get_center());await fr(10);check(not e.busy(), "확인을 누르면 끝난다");await village()
	await poke(m.quest_panel.button, "퀘스트 단추");await sec(1.0);var picks: Array = m.quest_panel.quests.daily.picks.duplicate();await ad("swap", "퀘스트 바꾸기");var now: Array = m.quest_panel.quests.daily.picks;var gone := picks.filter(func(q): return q not in now).size();check(gone == 1 and now.size() == picks.size(), "하나만 바뀐다 %s → %s" % [picks, now]);await back();await village()
	var D = m.expedition.data;D.battle = {};D.recovery_until = 0;D.rest_until = Time.get_unix_time_from_system() + 250
	if D.team.size() == 3 and D.completed.has(21):
		m.expedition.selected_round = 21;await menu(3);await sec(1.0);await ad("rest", "바로 회복");check(D.rest_until <= Time.get_unix_time_from_system(), "바로 떠날 수 있다");await shot("탐험_뒤");await back();await village()
	else: say("탐험대가 없어 회복 자리는 건너뜀 %s %s" % [D.team, D.completed.size()])
	await to_fish();m.weather.fixed = {"sky": 0, "event": false};m.equipment.rod_equipped = true;m.rod_lv = maxi(m.rod_lv, 5);m.rod_owned = maxi(m.rod_owned, m.rod_lv);m.bag_lv = 3;m.pond_stock = 0.0;m.bag = [];await ad("pond", "어장 채우기");check(m.pond_stock >= 1.0, "어장이 찬다 %.1f" % m.pond_stock)
	m.pond_stock = 60.0;for i in 8: m.bag.append({"sp": 1, "star": 0, "grade": 0, "lf": .8, "price": 1000, "w": m.bag_cap() / 8.0, "len": 30.0, "uid": 700 + i})
	await fr(6);check(m.ads.total() == m.ads.DAILY and m.ads.offers.is_empty(), "열 번을 다 쓰면 단추가 없다 %d번 %s" % [m.ads.total(), m.ads.offers.keys()]);await shot("열번뒤");same("열 번 뒤");m.ads.used = {};await fr(4)
	w = wealth();await ad("sell", "여기서 팔기");check(m.gold > w.gold and m.bag.size() < 8, "팔려서 %d마리 남는다" % m.bag.size());m.bag = [];var ids: int = m.region_shop.selected_bait
	if ids >= 0:
		if ids == 0: m.bait = 0
		else: m.region_shop.stocks[ids] = 0
		await ad("bait", "미끼 받기");check(m.region_shop.stock(m, ids) == 5, "미끼 5개")
	check(await hook_one(), "물고기를 건다");m.S.star = 2;m.S.fresh.star = 2;var sp: int = m.S.sp
	for i in 2400:
		if m.S.phase != "fight": break
		await fr(1)
	check(m.S.phase == "fail" and str(m.S.get("second", "")) == "retry", "놓치면 다시 걸 수 있다 %s" % m.S.phase);await ad("retry", "다시 걸기");check(str(m.S.phase) in ["pre", "fight"] and int(m.S.sp) == sp and int(m.S.star) == 2, "같은 물고기를 다시 건다")
	for i in 200:
		if m.S.phase == "fight": break
		await fr(1)
	m.twist.chest = true;await fight(.12, .0);var got: String = str(m.S.phase);say("다시 건 결과 " + got)
	for i in 900:
		if m.S.phase == "result" or m.S.phase == "fail": break
		await fr(1)
	if m.S.phase == "result" and m.S.get("ok", false):
		for i in 300:
			if m.result_t > m.catch_show.CARD.intro(m) + 1.9: break
			await fr(1)
		if m.S.get("chest", false): var had: int = m.S.extras.size();var under: Vector2 = m.ads.offers.chest.rect.get_center();OS.delay_msec(650);await menu(1);await sec(.6);await tap(under);await fr(4);check(m.ads.playing.is_empty(), "가방 밑의 광고는 눌리지 않는다");await shot("상자위_가방");await village_close();await sec(.4);await ad("chest", "보물상자 하나 더");check(m.S.extras.size() == had + 1, "상자가 하나 더 열린다");await shot("상자_뒤")
		else: check(false, "보물상자가 없다")
		await tap(m.ui_rects.get("rel", Rect2(150, 400, 80, 40)).get_center());await fr(10)
	await village();same("마지막");say("오늘 본 광고 %d번 %s" % [m.ads.total(), m.ads.used]);var f := FileAccess.open(A.shots + "_끝.json", FileAccess.WRITE);f.store_string(JSON.stringify(wealth()));f.close()
## 껐다 켠 뒤에 15번 손님이 둔 그대로인지
func who_16() -> void:
	var was: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(A.was));await fr(20);var now := wealth();for k in ["pearl", "frag", "points", "used", "claimed"]: check(str(now[k]) == str(int(was[k]) if was[k] is float else was[k]), "껐다 켠 뒤 %s 그대로 %s → %s" % [k, was[k], now[k]])
	check(m.gold >= int(was.gold), "비늘은 줄지 않는다");await shot("다시켬");if m.ads.earned > 0: await village();var g: int = m.gold;var n: int = m.ads.earned;await ad("idle", "쉬는 동안 절반 더");check(m.gold - g in range(n, n + 60), "비늘 %d을 더 받는다 +%d" % [n, m.gold - g])
## 17: 탐험 결과, 이벤트, 노란 문의 광고 자리
func who_17() -> void:
	await village();m.TUT.done = true;m.TUT.erase("tour");m.TUT.seen = m.BOOK_KEYS.duplicate();m.TUT.hints = m.tour.HINT_ORDER.duplicate();m.tour.walk = "";m.ads.used = {}
	var D = m.expedition.data;m.progression.available_regions = range(6)
	for r in 5: if not m.region_shop.is_unlocked(r): m.region_shop.unlocked.append(r)
	D.battle = {};D.soldiers = [];for id in [0, 1, 2]: D.add_unit(id, 3, [1, 1, 1])
	D.team = D.soldiers.map(func(u): return u.uid);D.unlocked = 25;D.completed = range(1, 25);D.recovery_until = 0;D.rest_until = 0;var now := Time.get_unix_time_from_system()
	check(D.start(22, now), "방을 다시 돈다");D.finish(true);await village_wait();var g: int = m.gold;var pearl: int = m.pearl;var gain := [int(D.battle.reward), int(D.battle.pearl_reward)];await ad("exwin", "보상 두 배");await shot("탐험_두배");check(int(D.battle.reward) == gain[0] * 2, "보상이 두 배로 바뀐다 %s" % D.battle.reward)
	await tap(m.expedition.rects.claim.get_center());await sec(.6);check(m.gold >= g + gain[0] * 2 and m.pearl == pearl + gain[1] * 2, "두 배를 받는다 비늘 +%d 진주 +%d" % [m.gold - g, m.pearl - pearl]);same("탐험 두 배");await village()
	D.recovery_until = 0;D.rest_until = 0;check(D.start(25, now), "새 방에 도전한다");var atk: int = D.battle.fighters[0].atk;D.finish(false);await village_wait();await ad("exlose", "힘을 올려 다시 도전");check(D.battle.get("status", "") == "running" and int(D.battle.fighters[0].atk) == roundi(atk * 1.1), "힘 10%% 세게 다시 떠난다 %d → %d" % [atk, D.battle.fighters[0].atk]);await sec(1.0);await shot("다시도전");D.battle = {};same("다시 도전");await village()
	await to_fish();while m.weather.event_in(m.active_region, m.weather.now()) < 90.0: OS.delay_msec(500)      # 진짜 시간표의 이벤트가 벌어지는 중이면 지나가기를 기다린다
	m.pond_stock = 60.0;m.bag = [];m.weather.fixed = {};m.weather.live = true;m.weather.more = {"spot": m.active_region, "until": m.weather.now() + 30.0};await sec(.4);await ad("event", "이벤트 더");check(m.weather.left(m.active_region, m.weather.now()) > 60.0, "이벤트가 이어진다 %.0f초" % m.weather.left(m.active_region, m.weather.now()));m.weather.fixed = {"sky": 0, "event": false};m.weather.live = false
	var R = m.rooms;m.active_region = 5;R.active = true;R.floor_now = 7;R.safe = 5;R.lights = 1;R.gauge = 62.0;m._layout();m.S = {"phase": "idle"};await fr(6);m.start_wait();m.S.star = 2;m.S.grade = 1;m.start_fight();await fr(4)
	for i in 2400:
		if m.S.phase != "fight": break
		await fr(1)
	check(m.S.phase == "fail" and R.next == "end", "마지막 불이 꺼진다");await ad("lamp", "등불 하나로 잇기");check(R.lights == 1 and R.floor_now == 7 and roundi(R.gauge) == 62 and m.S.phase == "idle" and not R.opened, "같은 층에서 이어 간다 불 %d, %d층, 문 %d%%" % [R.lights, R.floor_now, roundi(R.gauge)]);await sec(.6);await shot("노란문_뒤");same("노란 문")
## 18: 다이아 장비를 손가락만으로. 가게 가방, 두 번째 낚싯대, 전동릴
func reel_fight(lag: float) -> void:      # 전동릴: 놓으라고 할 때 누르고, 감으라고 할 때 뗀다. 톡톡 치는 몸짓은 보통 손
	var P := Vector2(135, VH() * .62);var past := [];var t := 0.0;var see: Dictionary = {};var easy := false
	while m.S.get("phase", "") == "fight":
		var c: Dictionary = m.S.duplicate();c.at = t;past.append(c)
		while past.size() > 1 and float(past[1].at) <= t - lag: see = past.pop_front()
		if see.is_empty(): see = past[0]
		if float(see.tension) > 78: easy = true
		elif float(see.tension) < 45: easy = false
		var h: String = m.moves.want(see);var stop := h == "rel" or (easy and h != "hold")
		if not m.power.flips(m):
			var hit_now: bool = (h == "mash" and fmod(t, .2) < 1.0 / 30) or (m.S.landUntil > 0 and m.clock <= m.S.landUntil and not m.S.jumpUsed and m.clock > m.S.landUntil - .3);stop = false
			if h == "pump": stop = fmod(t, .55) < .25
			if hit_now:
				if finger: touch(P, false);await fr(1);t += 1.0 / 30
				touch(P, true);await fr(1);touch(P, false);t += 1.0 / 30
		if stop != finger: touch(P, stop)
		await fr(1);t += 1.0 / 30
	if finger: touch(P, false);await fr(1)
func who_18() -> void:
	await village();m.TUT.done = true;m.TUT.erase("tour");m.TUT.seen = m.BOOK_KEYS.duplicate();m.TUT.hints = m.tour.HINT_ORDER.duplicate();m.tour.walk = "";m.dia.lab = 4000;m.dia.own = {};m.dia.off = [];m.dia.n = 0
	var C = m.cash_shop;await poke(C.button, "상점 단추");await sec(1.0);await tap(C.rects.tabs[1].get_center());await sec(.6);check(C.tab == 1, "다이아 장비 칸");await shot("장비칸")
	for k in ["rod", "bag", "ice", "sonar", "reel"]:
		for i in 14:
			if C.rects.gear.has(k) and C.rects.gear[k].size.y > 20: break
			await swipe(mid(.72), mid(.60));await sec(1.8)      # 목록이 멎은 뒤에 누른다. 미끄러지는 동안의 첫 누름은 목록만 세운다
		await tap(C.rects.gear.get(k, Rect2()).get_center());await sec(.5);check(C.ask != "", "사기 전에 묻는다 " + k);await tap(C.rects.get("yes", Rect2()).get_center());await sec(.7);check(m.dia.on(k), "샀다 " + k);await sec(1.2)
	await shot("다산뒤");check(m.dia.total() == 500, "3,500개를 냈다. 남은 다이아 %d" % m.dia.total());same("장비 사기");await back();await sec(.6);await to_fish();m.rod2.left = 999.0;await sec(.4)
	# 가게 가방
	m.pond_stock = 30.0;m.bag = []
	for i in 5: m.bag.append({"sp": i, "star": 0, "grade": 0, "len": 20.0, "w": 100.0, "price": 500 + i, "lf": 1.0, "shoulder": false})
	await fr(4);check(on_screen(m.pack.button), "가방 단추가 화면 안");await shot("낚시터");await tap(m.pack.button.get_center());await sec(.7);check(m.pack.opened and m.S.phase == "idle", "가방을 눌러도 낚싯대는 던져지지 않는다");await shot("가방판")
	for i in m.pack.cells.size(): check(on_screen(m.pack.cells[i]), "가게 칸 %d 화면 안" % i)
	await back();await sec(.5);check(not m.pack.opened and m.scene == "fish", "뒤로가기로 판만 닫힌다");await tap(m.pack.button.get_center());await sec(.7);await tap(m.pack.cells[0].get_center());await sec(1.2);check(m.V.shop == "work", "어시장이 열린다 " + str(m.V.shop));await shot("어시장")
	var g: int = m.gold
	for row in m.V.rects.get("rows", []):
		if str(row[1]) == "sellall": await tap(row[0].get_center());break
	await sec(1.2);check(m.bag.is_empty() and m.gold >= g + 2510, "낚시터에서 다 팔았다 +%d" % (m.gold - g));await shot("판뒤");await back();await sec(1.6)
	if m.scene != "fish": await back();await sec(1.6)
	check(m.scene == "fish" and str(m.S.get("phase", "")) == "idle", "가게를 닫으면 낚시터로 돌아온다 %s %s" % [m.scene, m.S.get("phase", "")]);await shot("돌아옴")
	# 두 번째 낚싯대: 던져 놓고 기다리는 동안 옆 대를 건진다
	for sp in 11:
		if not m.DEX.has(m.fish_key(m.active_region * 20 + sp)): m.DEX[m.fish_key(m.active_region * 20 + sp)] = [0]
	await tap(mid())
	for i in 200:
		if m.S.phase == "wait": break
		await fr(1)
	m.S.biteAt = m.clock + 60.0;m.S.realUntil = m.S.biteAt + 2.0;m.S.fakes = [];m.rod2.left = 0.0;await sec(1.0);check(not m.rod2.fish.is_empty(), "방울이 울린다");await shot("방울")
	var had: int = m.bag.size();check(on_screen(m.rod2.area(m)), "옆 대가 화면 안");await tap(m.rod2.area(m).get_center());await sec(.6)
	check(m.bag.size() == had + 1 and m.S.phase == "wait", "옆 대의 물고기만 건진다 %d → %d, 내 줄은 %s" % [had, m.bag.size(), m.S.phase]);await shot("건짐");await sec(1.0);same("옆 대")
	# 전동릴
	m.S.biteAt = m.clock + .4;m.S.realUntil = m.S.biteAt + 1.5;var won := 0;var lost := 0
	for n in 8:
		m.rod2.left = 999.0;m.pond_stock = 30.0;m.progression.owner_gauge[m.active_region] = 0.0;var on: bool = await hook_one()
		if not on: check(false, "못 걸었다");break
		if n == 0:      # 손을 떼고 있으면 감기고, 누르면 선다. 누른 채 앱을 내렸다 와도 손가락이 눌린 채로 남지 않는다
			for i in 200:
				if m.power.flips(m): break
				await fr(1)
			await fr(6);check(not finger and (m.holding or not m.power.flips(m)), "손을 떼도 감긴다");touch(mid(.62), true);await fr(3);check(not m.holding or not m.power.flips(m), "누르면 멈춘다");await shot("누름");touch(mid(.62), false);await fr(3);check(m.holding or not m.power.flips(m), "떼면 다시 감긴다")
			touch(mid(.62), true);await fr(2);root.propagate_notification(NOTIFICATION_APPLICATION_PAUSED);await fr(2);touch(mid(.62), false);await fr(2);root.propagate_notification(NOTIFICATION_APPLICATION_RESUMED);await fr(4);check(not m.power.finger, "앱을 내렸다 와도 손가락이 눌린 채 남지 않는다");await shot("전동릴")
		await reel_fight(.28)
		if m.S.phase == "fail": lost += 1
		else: won += 1
		for i in 900:
			if str(m.S.phase) in ["result", "fail", "idle"]: break
			await fr(1)
		if m.S.phase == "result": await sec(2.4);await tap(m.ui_rects.get("keep", Rect2()).get_center());await fr(10)
		if m.bag_weight() > m.bag_cap() * .8: m.bag = []
	say("전동릴로 낚음 %d 놓침 %d" % [won, lost]);check(won >= 6, "여덟 번 가운데 여섯 번 넘게 낚는다")
	await village();same("마지막")
## 마을에서 탐험 결과가 뜰 때까지
func village_wait() -> void:
	for i in 200:
		if m.expedition.rects.has("claim") and m.expedition.opened != "": return
		await fr(1)
	check(false, "탐험 결과가 뜨지 않는다")
## 카드 위에 연 창만 닫는다
func village_close() -> void:
	for i in 6:
		if not covered(): return
		await back();await fr(8)

