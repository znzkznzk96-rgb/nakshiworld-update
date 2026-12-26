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
	if on and gt - wall_gt >= 14 and (m.scene != "fish" or covered()): OS.delay_msec(maxi(0, 520 - (Time.get_ticks_msec() - wall)))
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
		var was: bool = m.menu_open;await tap(m.ui_rects.get("menu", Rect2()).get_center());await fr(10)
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
			"catch": await sec(.8);await tap(mid());await fr(4)
			"result":
				if guide_busy() and m.tour.target.size.x > 0: await sec(.8);await tap(m.tour.target.get_center());return "잡음"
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
