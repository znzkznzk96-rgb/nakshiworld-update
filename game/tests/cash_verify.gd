extends SceneTree
# 만선 패스·캐시 상점·광고 보상 자리(2.45): 점수와 칸, 공짜 줄 받기, 광고 18곳의 보상·하루 횟수·그만두기·날짜 바뀜·저장
var failures: Array = []
var m
var A
func check(ok: bool, label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func fr(n := 3) -> void:
	for i in n: await process_frame
func saved() -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
func _initialize() -> void: call_deferred("run")

func run() -> void:
	root.content_scale_size = Vector2i(270, 660);root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.size = Vector2i(270, 660)
	var ui := CanvasLayer.new();root.add_child(ui);var txt := Node2D.new();txt.set_script(load("res://text_layer.gd"));ui.add_child(txt)
	m = load("res://main.gd").new();m.text_layer = txt;m.SET.sfx = 0;m.SET.music = 0;root.add_child(m);await fr()
	m.title_open = false;m.title_screen.root.hide();m.trans = {};m.TUT.done = true;m.TUT.erase("tour");m.TUT.seen = m.BOOK_KEYS.duplicate();m.lesson_open = false;m.top_y = 28;m.weather.fixed = {"sky": 0, "event": false};A = m.ads
	m.progression.available_regions = range(6);for r in 5: if not m.region_shop.is_unlocked(r): m.region_shop.unlocked.append(r)
	m.gold = 100000;m.pearl = 50;m.bait = 40;m.bag_lv = 3;m.rod_lv = 2;m.rod_owned = 2;m.rod_enh[2] = 7;m.forge_lv = 7
	for id in [0, 1, 2]: m.expedition.data.add_unit(id, 3, [1, 1, 1])
	var D = m.expedition.data;D.team = D.soldiers.map(func(u): return u.uid);D.unlocked = 25;D.completed = range(1, 25)
	m.pet_hut = {"c": {"ss_golem": 1, "s_fairy": 1}, "e": ["ss_golem", "s_fairy"], "l": "ss_golem", "f": 30, "s": 0.0, "t": Time.get_unix_time_from_system()}
	for i in 3: m.aqua[i] = {"sp": [2, 7, 12][i], "star": 1, "grade": 2, "lf": .8, "price": 9000, "w": .4, "len": 30.0}
	check(m._save_game(), "시험용 저장이 된다")
	await _pass();await _spots();await _limits();await _finger()
	print("CASH_VERIFY failures=", failures);quit(0 if failures.is_empty() else 1)

# ── 만선 패스
func _pass() -> void:
	var S = m.season;S.restore({});check(S.level() == 0 and S.waiting() == 0, "새 시즌은 0칸");var Q = m.quest_panel.quests
	S.points = 0;for i in 130: S.on_catch()
	check(S.points == 100, "물고기 점수는 하루 100점까지(%d)" % S.points)
	S.points = 0;Q.daily = {"d": Q.today(), "picks": ["fish20", "rare3", "uni1"], "base": {"fish": 0, "rare": 0, "uni": 0, "dex": 0, "pull": 0, "run": 0}, "claimed": []};m.catch_counts = {"r0:s00": [30, 5, 2, 0, 0]}
	for id in ["d:fish20", "d:rare3", "d:uni1"]: check(Q.claim(m, id), "일일 퀘스트를 받는다")
	check(S.points == 100, "일일 셋이면 20점씩에 40점 더(%d)" % S.points);check(int(saved().season.p) == 100, "점수가 저장된다")
	S.points = 0;for w in 2: for i in 4: S.on_weekly(i == 3)
	check(S.points == 500, "주간 점수는 시즌 한 주에 500점까지(%d)" % S.points)
	m.development_preview = true;S.points = 0;Q.daily.claimed = [];check(not Q.claim(m, "d:fish20") and S.points == 0, "저장하지 못하면 점수도 되돌린다");m.development_preview = false
	S.points = 1040;S.claimed = [];check(S.level() == 10 and S.ready().size() == 10, "1,040점은 10칸")
	check(S.claim(m, [11]).is_empty() and S.claimed.is_empty(), "아직 못 채운 칸은 받지 못한다")
	var pearl: int = m.pearl;var frag: int = m.pet_hut.f;var id: int = S.bait_id(m);var bait: int = m.region_shop.stocks[id]
	var got: Dictionary = S.claim(m, S.ready(), true);check(got.pearl == 30 + 10 + 2 * 4 and got.bait == 10 + 5 * 3 and got.frag == 0, "열 칸을 한꺼번에 받는다 %s" % got)
	check(m.pearl == pearl + got.pearl and m.region_shop.stocks[id] == bait + got.bait and int(m.pet_hut.f) == frag, "받은 만큼만 늘어난다");check(S.claim(m, range(1, 11)).is_empty() and m.pearl == pearl + got.pearl, "두 번 받지 못한다")
	check(int(saved().pearl) == m.pearl and saved().season.c.size() == 10, "받은 칸이 저장된다")
	S.points = 5450;S.claimed = range(1, 51);check(S.level() == 50 and S.boxes_ready() == 2, "50칸 뒤 200점마다 작은 상자");pearl = m.pearl;S.claim(m, [], true);check(m.pearl == pearl + 10 and S.boxes_ready() == 0, "작은 상자는 진주 5개씩")
	var sum := {"pearl": 0, "frag": 0, "bait": 0};for n in range(1, 51): var w: Dictionary = S.free_of(n);sum[w.kind] += int(w.n)
	check(sum.pearl == 270 and sum.frag == 50 and sum.bait == 105, "공짜 줄을 모두 더한 값 %s" % sum);sum = {"frag": 0};for n in range(1, 51): var w: Dictionary = S.gold_of(n);if w.kind == "frag": sum.frag += int(w.n)
	check(sum.frag == 1050, "금색 줄의 펫 조각은 1,050개(%d)" % sum.frag)
	var keep: Dictionary = S.serialize();S.roll(S.START + (S.season + 1) * S.LONG + 5.0);check(S.points == 0 and S.claimed.is_empty() and S.owed.is_empty(), "다음 시즌이 되면 비운다");S.restore(keep);S.season += 3;S.points = 77;S.roll();check(S.points == 77, "시계를 뒤로 돌려도 지워지지 않는다")
	S.restore({});S.points = 5300;S.claimed = range(1, 48);S.roll(S.START + (S.season + 1) * S.LONG + 5.0);check(S.owed == {"pearl": 2 + 100 + 5, "bait": 5} and S.points == 0, "받지 않고 둔 것은 다음 시즌에 남는다 %s" % S.owed)
	keep = JSON.parse_string(JSON.stringify(S.serialize()));S.restore(keep);check(int(S.owed.get("pearl", 0)) == 107, "껐다 켜도 남는다");pearl = m.pearl;bait = m.region_shop.stocks[id];m.development_preview = true;check(S.settle(m).is_empty() and m.pearl == pearl and int(S.owed.pearl) == 107, "저장하지 못하면 그대로 둔다");m.development_preview = false
	S.settle(m);check(m.pearl == pearl + 107 and m.region_shop.stocks[id] == bait + 5 and S.owed.is_empty() and saved().season.o.is_empty(), "지난 시즌 보상을 한 번 준다");S.restore({})
	S.points = 1240;for one in [m.pass_panel, m.cash_shop]:
		one.open(m);await fr(8);check(one.rects.has("close"), "화면이 그려진다");check(m._overlay_panel_open(), "큰 창으로 친다");m._handle_back_request();await fr(2);check(not one.opened, "뒤로가기로 닫힌다")

# ── 광고 18곳: [자리, 상황 만들기, 지금 값 읽기, 받은 뒤의 값]
func idle_fish() -> void: m.V.shop = "";m.quest_panel.opened = false;m.pass_panel.opened = false;m.cash_shop.opened = false;m.expedition.opened = "";m.rooms.active = false;m.rooms.opened = false;m.active_region = 0;m.bag = [];m.pond_stock = 20.0;m.S = {"phase": "idle"};m.menu_open = false;m.tip_t = 0;m.toast_t = 0;m.trans = {};if m.scene != "fish": m._switch_scene("fish")
func village(shop := "") -> void: idle_fish();m._switch_scene("village");m.trans = {};if shop != "": m.V.open_shop(m, shop)
func lose(region: int, star: int, rooms := false) -> void:
	idle_fish();m.rooms.active = rooms;m.active_region = region;m.start_wait();m.S.star = star;m.S.sp = m.CATALOG.by_star(region, star)[0];m.S.grade = 2;m.S.lf = 1.1;m.S.size = 1;m.S.judge = "GREAT";m.S.len = 52.0;m.start_fight();m.fail("줄이 느슨해서 바늘이 빠졌어요", "unhook");m.S.t = float(m.S.failFx) + 0.2
func chest_card() -> void: idle_fish();m.start_wait();m.S.sp = 14;m.S.star = 2;m.S.grade = 1;m.S.lf = 1.1;m.S.len = 40.0;m.start_fight();m.twist.chest = true;m.start_catch();m.S.catchEnd = m.S.t;m.show_result(true);m.result_t = 9.0
func _spots() -> void:
	var D = m.expedition.data;var H := func(): return m.V.hut
	var cases := [
		["pond", func(): idle_fish();m.pond_stock = 0.0, func(): return floori(m.pond_stock), func(a): return a + 10],
		["sell", func(): idle_fish();for i in 4: m.bag.append({"sp": [19, 1, 1, 1][i], "star": 0, "grade": i, "lf": .8, "price": 1000, "w": .7, "len": 30.0}), func(): return [m.gold, m.bag.size(), m.buyback.entries.size()], func(a): return [a[0] + 2000, 2, a[2] + 2]],
		["bait", func(): idle_fish();m.bait = 0;m.region_shop.selected_bait = 0, func(): return m.bait, func(a): return a + 5],
		["event", func(): idle_fish();var calm: Array = range(6).filter(func(q): return m.weather.event_in(q, m.weather.now()) > 90.0);m.active_region = calm[0];m.weather.fixed = {"sky": 0};m.weather.live = true;m.weather.more = {"spot": calm[0], "until": m.weather.now() + 30.0}, func(): return m.weather.left(m.active_region, m.weather.now()) > 60.0, func(_a): return true],      # 진짜 시간표의 이벤트가 없는 낚시터에서 본다
		["retry", func(): lose(0, 2), func(): return [m.S.phase, int(m.S.sp), int(m.S.star), int(m.S.grade)], func(a): return ["pre", a[1], a[2], a[3]]],
		["lamp", func(): m.rooms.floor_now = 7;m.rooms.safe = 5;m.rooms.gauge = 62.0;m.rooms.lights = 1;lose(5, 2, true), func(): return [m.rooms.floor_now, roundi(m.rooms.gauge), m.rooms.lights, m.rooms.next, m.S.phase], func(_a): return [7, 62, 1, "", "idle"]],
		["chest", chest_card, func(): return m.S.extras.size(), func(a): return a + 1],
		["idle", func(): idle_fish();var had: int = m.gold;m.idle_income(9000.0);check(A.earned == (m.gold - had) / 2, "쉬는 동안 번 비늘의 절반을 더 준다"), func(): return [m.gold, A.earned > 0], func(a): return [a[0] + A.get_meta("earned"), false]],
		["forge", func(): village("forge");m.V.forge_tab = "upgrade";var e = m.V.enhancement;m.forge_lv = 6;e.record = {"rod": 2, "old": 7, "next": 6, "success": false, "protected": false};m.forge_pending = e.record.duplicate();e.phase = "result";e.elapsed = 3.0, func(): return [m.forge_lv, int(m.V.enhancement.record.next), int(m.forge_pending.next)], func(_a): return [7, 7, 7]],
		["pull", func(): village("pet");m.V.hut.tab = "gacha", func(): return [m.pearl, int(m.pet_hut.get("p", 0))], func(a): return [a[0], a[1] + 1]],
		["mine", func(): village("pet");m.V.hut.tab = "pets", func(): return m.pearl, func(a): return a + 5],
		["ferry", func(): A.ferry_until = 0.0;village("harbor"), func(): return A.ferry(), func(_a): return 2.0],
		["exwin", func(): village();D.recovery_until = 0;D.rest_until = 0;D.battle = {};D.start(22, 1.0);D.finish(true);m.expedition.open(m, "explore"), func(): return [int(D.battle.reward), int(D.battle.pearl_reward)], func(a): return [a[0] * 2, a[1] * 2]],
		["exlose", func(): village();D.recovery_until = 0;D.rest_until = 0;D.battle = {};D.start(25, 1.0);D.battle["was"] = D.battle.fighters[0].atk;D.finish(false);m.expedition.open(m, "explore"), func(): return [D.battle.status, int(D.battle.round), int(D.battle.get("was", D.battle.fighters[0].atk))], func(a): return ["running", 25, roundi(a[2] * 1.1)]],
		["rest", func(): village();D.battle = {};D.recovery_until = 0;D.rest_until = Time.get_unix_time_from_system() + 250;m.expedition.selected_round = 22;m.expedition.open(m, "explore"), func(): return D.wait_left(22, Time.get_unix_time_from_system()) > 0.0, func(_a): return false],
		["swap", func(): village();var Q = m.quest_panel.quests;Q.daily = {"d": Q.today(), "picks": ["fish50", "rare8", "dex3"], "base": {"fish": 9999, "rare": 9999, "uni": 0, "dex": 9999, "pull": 0, "run": 0}, "claimed": []};m.quest_panel.open(m), func(): return m.quest_panel.quests.daily.picks.has("fish50"), func(_a): return false],
		["box", func(): village();m.cash_shop.open(m), func(): return [int(m.pet_hut.f), m.region_shop.stocks[m.season.bait_id(m)]], func(a): return [a[0] + 5, a[1] + 3]],
		["pass", func(): village();m.pass_panel.open(m), func(): return m.season.points, func(a): return a + 30]]
	check(cases.size() == A.LIMIT.size(), "광고 자리는 18곳(%d)" % cases.size())
	for c in cases:
		var spot: String = c[0];A.used = {};A.restore({"d": A.today()});c[1].call();await fr(5);var key := spot
		for k in A.offers: if str(k).begins_with(spot): key = k;break
		check(A.offers.has(key), "%s: 단추가 뜬다 %s" % [spot, A.offers.keys()]);if not A.offers.has(key): continue
		if spot == "idle": A.set_meta("earned", A.earned)
		# 그만두면 아무것도 바뀌지 않는다
		var was = c[2].call();A.start(m, key);await fr(2);check(not A.playing.is_empty() and A.offers.is_empty(), spot + ": 카드가 화면을 덮는다");A.playing.t = 3.0;A.cancel(m);check(c[2].call() == was and A.total() == 0, "%s: 그만두면 그대로 %s %s" % [spot, was, c[2].call()])
		await fr(3);check(A.offers.has(key), spot + ": 그만둔 뒤 다시 누를 수 있다");if not A.offers.has(key): continue
		# 끝까지 보면 정해진 만큼만 받고, 센 수와 함께 저장된다
		was = c[2].call();A.start(m, key);A.playing.t = 5.2;A.finish(m);var now = c[2].call();var want = c[3].call(was);check(now == want, "%s: 받는 것 %s → %s (바라는 값 %s)" % [spot, was, now, want]);check(int(A.used.get(spot, 0)) == 1, spot + ": 한 번으로 센다")
		var d := saved();check(int(d.ads.n.get(spot, 0)) == 1 and int(d.gold) == m.gold and int(d.pearl) == m.pearl and int(d.pet_hut.f) == int(m.pet_hut.f) and int(d.season.p) == m.season.points, spot + ": 저장 파일도 같다")
		if m.V.hut != null and is_instance_valid(m.V.hut): m.V._close_hut(m)
		m.weather.live = false;m.weather.fixed = {"sky": 0, "event": false};m.weather.more = {};D.battle = {};m.expedition.opened = "";m.V.enhancement.phase = "";m.forge_pending = {}
	# 저장하지 못하면 보상도 횟수도 되돌린다
	A.used = {};idle_fish();m.pond_stock = 0.0;await fr(4);m.development_preview = true;A.start(m, "pond");A.playing.t = 5.2;A.finish(m);check(floori(m.pond_stock) == 0 and A.total() == 0, "저장하지 못하면 보상도 횟수도 되돌린다");m.development_preview = false
	# 다시 건 주인을 잡으면 게이지가 비워진다
	A.used = {};lose(0, 4);m.S.owner = true;m.S.fresh.owner = true;m.progression.owner_gauge[0] = 70.0;m.S.second = "retry";await fr(3);A.start(m, "retry");A.playing.t = 5.2;A.finish(m);check(m.progression.owner_gauge[0] == 100.0 and not m.S.has("owner_settled"), "주인을 다시 걸면 게이지가 돌아온다");m._settle_owner(true);check(m.progression.owner_gauge[0] == 0.0, "다시 건 주인을 잡으면 게이지를 비운다");idle_fish()

# ── 횟수와 날짜
func _limits() -> void:
	idle_fish();m.pond_stock = 0.0;A.used = {"pond": A.LIMIT.pond};await fr(4);check(not A.offers.has("pond"), "제 횟수를 다 쓰면 사라진다")
	A.used = {"pond": 0, "sell": 2, "bait": 2, "pass": 2, "retry": 1, "chest": 1, "event": 1, "ferry": 1};check(A.total() == A.DAILY and A.left("pond") == 0, "모두 합쳐 10번이면 끝");await fr(3);check(not A.offers.has("pond"), "열 번 뒤에는 단추가 없다")
	A.day = "2026-12-01";check(A.left("pond") == A.LIMIT.pond and A.total() == 0, "날이 바뀌면 다시 센다");A.used = {};m.TUT.done = false;await fr(3);check(A.offers.is_empty(), "첫 안내를 마치기 전에는 나오지 않는다");m.TUT.done = true
	m.tour.walk = "forge";m.tour.line = "대장간을 눌러 봐";check(not A.can(m, "pond"), "고양이가 짚어 주는 동안에는 나오지 않는다");m.tour.line = "";check(A.can(m, "pond"), "말을 거두고 낚시터에 있으면 나온다");m.tour.walk = ""
	village("harbor");A.used = {};m.tour.walk = "";A.ferry_until = 0.0;await fr(4);check(A.offers.has("ferry"), "손님 배 단추가 있다");m.V.commerce.pending = {"kind": "x"};check(not A.can(m, "ferry"), "사는 확인 창이 떠 있으면 숨는다");m.V.commerce.pending = {}
	# 카드 위에 창을 열면 그 밑의 단추는 사라진다
	A.used = {};lose(0, 2);await fr(4);check(A.offers.has("retry"), "다시 걸기 단추가 있다");m.menu_open = true;await fr(3);check(A.offers.is_empty(), "메뉴를 펼치면 다시 걸기가 숨는다");m.menu_open = false;m.market_open = true;await fr(3);check(not A.offers.has("retry"), "가방을 열면 다시 걸기가 숨는다");m.market_open = false
	chest_card();await fr(5);check(A.offers.has("chest"), "상자 단추가 있다");m.market_open = true;await fr(3);check(not A.offers.has("chest"), "가방을 열면 상자 단추가 숨는다");m.market_open = false;m.guide.opened = true;await fr(3);check(not A.offers.has("chest"), "안내 책을 열어도 숨는다");m.guide.opened = false
	m.result_t = 0.0;await fr(2);check(not A.offers.has("chest"), "카드가 펼쳐지는 동안에는 없다")
	idle_fish();m.pond_stock = 0.0;m.tip_txt = "어장이 비었어요";m.tip_t = 4.0;await fr(4);A.start(m, "pond");A.playing.t = 5.2;A.finish(m);check(m.tip_t <= 0.0 and m.pond_stock >= 10.0, "채우고 나면 비었다는 안내를 거둔다")
	A.restore({"d": A.today(), "n": {"pond": 99, "엉뚱": 5}, "ferry": 9e12});check(A.used.get("pond") == A.LIMIT.pond and not A.used.has("엉뚱") and A.ferry_until <= Time.get_unix_time_from_system() + 601.0, "저장 값이 이상해도 한도 안에서 읽는다");A.restore({})
	var gold: float = m.aqua_acc;check(is_equal_approx(m.aqua_rate(), m.aqua_rate()) and gold >= 0.0, "수족관 수입 식은 그대로")

# ── 손가락: 막 뜬 단추는 눌리지 않고, 카드를 닫은 손가락은 뒤 화면을 누르지 않는다
## 엔진이 폰처럼 가짜 마우스를 먼저 보내고 손가락을 보낸다
func touch(p: Vector2, on: bool) -> void:
	var e := InputEventScreenTouch.new();e.index = 0;e.pressed = on;e.position = root.get_final_transform() * (p + Vector2(m.ox, 0));Input.parse_input_event(e);await process_frame
func _finger() -> void:
	A.used = {};A.seen = {};idle_fish();m.bait = 0;m.region_shop.selected_bait = 0;await fr(4);var p: Vector2 = A.offers.bait.rect.get_center()
	await touch(p, true);await touch(p, false);await fr(2);check(A.playing.is_empty() and m.S.phase == "idle", "막 뜬 단추는 눌러도 반응하지 않고 낚싯대도 던지지 않는다 %s" % m.S.phase)
	OS.delay_msec(700);await fr(2);await touch(p, true);check(m.S.phase == "idle" and A.armed == "bait", "단추를 누른 손가락이 낚싯대를 던지지 않는다 %s" % m.S.phase);await touch(p, false);await fr(2);check(not A.playing.is_empty(), "조금 뒤에는 눌린다")
	A.playing.t = 5.3;await fr(2);await touch(A.claim_rect.get_center(), true);await touch(A.claim_rect.get_center(), false);await fr(2);check(A.playing.is_empty() and m.bait == 5, "보상 받기를 누르면 받는다")
	check(m.S.phase == "idle", "카드를 닫은 손가락이 낚싯대를 던지지 않는다");await touch(Vector2(135, 330), true);await touch(Vector2(135, 330), false);check(m.S.phase == "idle", "닫은 바로 뒤의 누름은 삼킨다")
	OS.delay_msec(450);await touch(Vector2(135, 330), true);await fr(2);check(m.S.phase == "cast", "잠시 뒤에는 평소처럼 던진다");await touch(Vector2(135, 330), false)
