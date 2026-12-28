extends SceneTree
# 만선 패스 시제품과 고양이 조수(2.46): 산 셈 치기, 금색 줄, 낚싯대 고르기, 일곱 가지 일과 저장 실패·하루 횟수·손 넘기기, 마을 확대 배율
var failures: Array = []
var m
func check(ok: bool, label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func fish(sp: int, price: int, w: float) -> Dictionary: return {"sp": sp, "star": 0, "grade": 0, "len": 20.0, "w": w, "price": price, "lf": 1.0, "shoulder": false}
func step(n := 1) -> void:
	for i in n: m._process(1.0 / 60)
func fill(n: int, price: int, room: float) -> void:
	m.bag = [];for i in n: m.bag.append(fish(2, price + i, m.bag_cap() / room))

func run() -> void:
	root.content_scale_size = Vector2i(270, 660);root.size = Vector2i(270, 660);var app = load("res://tests/valley_native_root.gd").new();root.add_child(app);await app._start()
	m = app.box.get_child(0).get_child(0);m.set_process(false);m.top_y = 28.0;m.SET.vib = false;m.SET.fight_hints = 9;m.title_open = false;m.title_screen.root.hide();m.TUT.done = true;m.TUT.erase("tour");m.TUT.boss = true;m.TUT.bite_hint_seen = true;m.TUT.seen = m.BOOK_KEYS.duplicate();m.progress_loaded = true;m.weather.fixed = {"sky": 0, "event": false}
	m.region_shop.unlocked = [0, 1];m._switch_scene("fish");m.trans = {};m.season.roll()
	_gold();_sell();_care();_soldiers();_reel();_saved();_zoom(app)
	print("CAT_HELPER_VERIFY failures=", failures);quit(0 if failures.is_empty() else 1)

# ── 산 셈 치기와 금색 줄
func _gold() -> void:
	var S = m.season;check(not S.bought() and S.stage() == -1 and S.look() == -1 and S.gold_waiting().is_empty() and not S.duty("sell"), "사지 않으면 금색 줄도 일도 없다")
	S.points = 340;S.claimed = [];S.try_on(true);check(S.bought() and S.gold_level() == 3 and S.stage() == 0, "켜면 지금 칸에서 시작한다");check(S.duty("sell") and S.duty("send") and S.duty("reel") and not S.duty("care"), "사자마자 세 가지 일")
	S.try_up();check(S.gold_level() == 10 and S.level() == 3 and S.points == 340, "10칸 올리기는 금색 줄만 올리고 진짜 점수는 그대로");check(S.duty("care") and not S.duty("reel2"), "10칸부터 보상 챙기기");check(S.ready() == [1, 2, 3], "공짜 줄은 진짜 칸만큼만")
	m.pet_hut = {"c": {}, "e": [], "l": "", "f": 0};var got: Dictionary = S.claim_gold(m, [1, 10, 11]);check(got.get("frag", 0) == 150 and int(m.pet_hut.f) == 150 and S.trial.c == [1, 10], "금색 1·10칸은 받고 11칸은 못 받는다");check(S.claim_gold(m, [1]).is_empty(), "두 번 받지 못한다")
	for i in 4: S.try_up()
	check(S.gold_level() == 50 and S.stage() == 5 and S.look() == 5, "50칸까지 자란다");check(not S.gold_open(20) and not S.gold_open(40) and not S.gold_open(50), "그림이 없는 보상은 받을 수 없다")
	m.resetting = true;check(S.claim_gold(m, S.gold_waiting()).has("failed") and int(m.pet_hut.f) == 150 and S.trial.c == [1, 10], "저장하지 못하면 되돌린다");m.resetting = false
	S.claim_gold(m, S.gold_waiting());check(int(m.pet_hut.f) == 1050 and S.gold_waiting().is_empty(), "금색 줄 조각은 모두 1,050개")
	S.trial.look = 2;check(S.look() == 2, "자란 낚싯대를 골라 든다");S.try_again();check(S.stage() == 0 and S.look() == 0 and S.trial.c.is_empty(), "처음부터")
	S.switch("sell");check(not S.duty("sell"), "일을 쉬게 한다");S.switch("sell");check(S.duty("sell"), "다시 맡긴다")
	for k in 6: S.trial.plus = k * 10;m.angler_scene.skin_of(m);check(m.angler_scene.skin_of(m).size() == 5, "낚싯대 색 다섯 가지 %d" % k)

# ── 팔기와 수족관
func _sell() -> void:
	var S = m.season;var H = m.helper;S.try_on(false);S.trial.plus = 0;m.gold = 1000;fill(6, 100, 6.2);step(20);check(m.bag.size() == 6 and m.gold == 1000, "끄면 팔지 않는다")
	S.try_on(true);S.trial.off = ["send", "reel"];for i in m.aqua.size(): m.aqua[i] = fish(3, 104, 1.0)
	var out: Array = H.spare(m);var gain: int = m.ads.worth(m, out);check(not out.is_empty() and out.all(func(i): return int(m.bag[i].price) <= 104), "수족관보다 비싼 물고기는 남긴다");step(2);check(m.gold == 1000 + gain and m.bag.size() == 6 - out.size() and S.did("sell") == 1, "차면 그 자리에서 판다")
	fill(6, 90, 6.2);var gold: int = m.gold;m.resetting = true;step(2);check(m.bag.size() == 6 and m.gold == gold and S.did("sell") == 1, "저장하지 못하면 팔지 않은 것");m.resetting = false;H.hold_t = 0.0
	fill(3, 900, 3.1);step(2);check(m.bag.size() == 3 and H.line.contains("수족관"), "수족관감만 남으면 알린다");var at: float = H.line_t;step(60);check(H.line_t == at, "되풀이해 말하지 않는다")
	S.trial.plus = 50;m.aqua[1] = null;m.aqua[2] = fish(19, 99999, 3.0);var had: int = m.ads.loot(m).size();step(4);var tank: Array = m.aqua.map(func(f): return 0 if f == null else int(f.price));check(tank.has(99999) and not tank.has(0), "빈칸부터 채우고 주인은 두고 간다");check(tank.filter(func(v): return v >= 900 and v < 1000).size() == mini(had, m.aqua.size() - 1), "비싼 물고기로 바꾼다");m.bag = [];step(2)
	fill(3, 10, 30.0);step(2);check(H.dry == 3, "바꿔 넣을 것이 없으면 마릿수가 바뀔 때까지 다시 따지지 않는다");m.bag = []

# ── 보상 챙기기와 미끼
func _care() -> void:
	var S = m.season;var H = m.helper;S.trial.off = ["send", "reel", "sell", "aqua", "bait"];for q in m.quest_panel.quests.main_list: if q.id not in m.quest_panel.quests.claimed: m.quest_panel.quests.claimed.append(q.id)
	m.pearl = 0;m.pet_hut = {"c": {"a_otter": 1}, "e": ["a_otter"], "l": "a_otter", "f": 0, "s": 3.6, "t": Time.get_unix_time_from_system()};H.round_t = 99.0;step();check(m.pearl == 3 and absf(float(m.pet_hut.s) - 0.6) < 0.05, "진주밭에서 정수만큼 캔다")
	m.pet_hut.s = 5.0;m.resetting = true;H.round_t = 99.0;step();check(m.pearl == 3 and float(m.pet_hut.s) == 5.0, "저장하지 못하면 진주도 그대로");m.resetting = false;H.hold_t = 0.0;m.pet_hut.s = 0.0
	m.capture_robot.owned = true;m.capture_robot.fish = [m.capture_robot.make_fish(m)];m.capture_robot.fish[0].w = 0.1;H.round_t = 99.0;step();check(m.bag.size() == 1 and m.capture_robot.fish.is_empty(), "로봇 물고기를 옮긴다");m.bag = []
	S.trial.off = ["send", "reel", "sell", "aqua", "care"];m.active_region = 0;m.region_shop.selected_bait = 6;m.region_shop.stocks[6] = 0;m.gold = 1000;H.round_t = 99.0;step();check(m.region_shop.stock(m, 6) == 5 and m.gold == 960, "떨어진 미끼 다섯 개를 사 온다")
	m.region_shop.stocks[6] = 0;m.gold = 300;H.round_t = 99.0;step();check(m.region_shop.stock(m, 6) == 0 and m.gold == 300, "가진 비늘의 10분의 1을 넘게 쓰지 않는다")

# ── 병사
func _soldiers() -> void:
	var S = m.season;var D = m.expedition.data;S.trial.off = ["reel", "care", "sell", "aqua", "bait"];S.trial.plus = 0;for i in 3: D.add_unit(i, 3, [8, 8, 8]).level = 3
	D.team = D.soldiers.slice(0, 3).map(func(u): return int(u.uid));D.completed = [1, 2, 3];D.unlocked = 4;var now := Time.get_unix_time_from_system();var rest := func(): D.recovery_until = 0.0;D.rest_until = 0.0
	D.start(3, now);D.finish(true, now - 40.0);var gold: int = m.gold;step();check(D.battle.is_empty() and m.gold > gold and int(S.trial.again) == 3, "이기고 오면 보상을 받는다");step();check(D.active() and int(D.battle.round) == 3 and S.did("send") == 1, "같은 방으로 다시 보낸다")
	D.finish(true, Time.get_unix_time_from_system());step(3);check(D.battle.is_empty() and S.did("send") == 1, "쉬는 동안에는 기다린다");rest.call();step();check(D.active() and S.did("send") == 2, "쉬고 나면 보낸다")
	D.finish(false, now - 40.0);step(3);check(not D.battle.is_empty() and int(S.trial.again) == 0, "지면 멈추고 결과를 남긴다");D.claim();rest.call();step(3);check(D.battle.is_empty(), "진 뒤에는 보내지 않는다")
	D.start(4, now);D.finish(true, now - 40.0);step(3);check(not D.battle.is_empty(), "처음 깬 방의 보상은 사람이 받는다");D.claim();rest.call()
	D.start(3, now);D.finish(true, now - 40.0);gold = m.gold;m.resetting = true;step();check(not D.battle.is_empty() and m.gold == gold, "저장하지 못하면 받지 않은 것");m.resetting = false;m.helper.hold_t = 0.0;step();check(D.battle.is_empty(), "다음에 받는다");S.trial.did["send"] = 30;rest.call();step(3);check(D.battle.is_empty(), "하루 30번까지");S.trial.did["send"] = 0;S.trial.again = 0
	m._switch_scene("village");m.trans = {};rest.call();D.start(3, now);D.finish(true, now - 40.0);step();check(m.expedition.opened == "" and D.battle.is_empty(), "마을에서도 결과 창 없이 받는다");rest.call();step();D.finish(true, now - 40.0);S.switch("send");step(2);check(m.expedition.opened == "explore", "맡기지 않으면 결과 창이 뜬다")
	m.expedition.opened = "";D.claim();rest.call();S.switch("send");step(3);check(D.battle.is_empty(), "다시 맡겨도 앞서 보내던 방으로 멋대로 보내지 않는다")
	# 마을에서 지거나 처음 깬 결과 창을 사람이 받은 뒤에는, 고양이가 앞서 돌리던 방으로 보내지 않는다
	for q in [[3, false, "마을에서 진 뒤"], [4, true, "마을에서 새 방을 깬 뒤"]]:
		D.completed = [1, 2, 3];D.unlocked = 4;rest.call();S.trial.again = 3;D.start(q[0], now);D.finish(q[1], now - 40.0);step();check(m.expedition.opened == "explore" and int(S.trial.again) == 0, q[2] + " 결과 창이 뜬다");D.claim();m.expedition.opened = "";rest.call();step(3);check(D.battle.is_empty(), q[2] + "에는 보내지 않는다")
	rest.call();D.start(3, now);D.finish(true, now - 40.0);m.V.shop = "work";step(2);check(not D.battle.is_empty(), "가게가 열려 있는 동안에는 기다린다");m.V.shop = "";step();check(D.battle.is_empty(), "가게를 닫으면 받는다");S.trial.again = 0;rest.call()
	m._switch_scene("fish");m.trans = {}

# ── 감기
func _bite(sp: int, star: int, grade: int) -> void: m.bag = [];m.S = {"phase": "wait", "star": star, "grade": grade, "sp": sp, "lf": 1.0, "size": 1, "owner": false, "owner_region": 0, "fakes": [], "fakeI": 0, "biteBuzzed": true, "biteAt": m.clock - 1.3, "realUntil": m.clock + 0.2, "bare": false, "bait_id": -1}
func _reel() -> void:
	var S = m.season;var H = m.helper;S.trial.off = ["send"];S.trial.plus = 0;seed(4);var known: Array = m.catch_counts.get(m.fish_key(1), [1, 0, 0, 0, 0]).duplicate();known[0] = maxi(1, int(known[0]));m.catch_counts[m.fish_key(1)] = known;m.DEX[m.fish_key(1)] = [0, 1, 2, 3, 4];m.progression.owner_gauge[0] = 0.0
	for q in [[7, 0, 0, "처음 보는 종"], [1, 1, 0, "20칸 전의 ★2"], [1, 2, 0, "★3"], [1, 0, 3, "전설"]]: m.catch_counts.erase(m.fish_key(7));_bite(q[0], q[1], q[2]);check(not H.takes(m), "사람 몫: " + q[3])
	_bite(1, 0, 0);m.S.guest = true;check(not H.takes(m), "사람 몫: 다른 바다의 물고기")
	_bite(1, 0, 0);step();check(H.reeling and m.S.phase == "hook", "입질이 끝나 갈 때 고양이가 챈다");var n := 0
	while m.S.get("phase", "") != "idle" and n < 6000: step();n += 1
	check(m.bag.size() == 1 and S.did("reel") == 1 and m.S.get("phase", "") == "idle", "감아서 담는 것까지 한다(%d초)" % (n / 60));check(int(m.catch_counts[m.fish_key(1)][0]) + int(m.catch_counts[m.fish_key(1)][1]) >= 2, "잡은 수에 든다")
	_bite(1, 0, 0);step();check(H.reeling and m.S.phase == "hook", "다시 챈다");m.press(Vector2(135, 400));check(m.S.phase == "hook" and not H.reeling and not m.S.has("judge"), "늦게 챈 손가락은 별 맞추기를 놓치지 않고 이어받는다");m.holding = false;m.S.pos = 0.5;m.press(Vector2(135, 400));check(m.S.phase == "pre" and str(m.S.judge) != "MISS", "이어서 사람이 맞춘다");m.holding = false
	for q in [[1, 3, "전설로 바뀐 물고기"], [2, 0, "★3으로 바뀐 물고기"]]:
		_bite(1, 0, 0);step();n = 0
		while m.S.get("phase", "") != "result" and n < 6000:
			if m.S.phase == "fight" and n % 30 == 0: m.S.grade = q[0] * 0 + (3 if q[1] == 3 else 0);m.S.star = 2 if q[0] == 2 else 0
			step();n += 1
		step(900);check(m.S.get("phase", "") == "result" and m.bag.is_empty(), q[2] + "의 카드는 사람이 볼 때까지 남긴다")
	_bite(1, 0, 0);n = 0;while m.S.phase != "fight" and n < 900: step();n += 1
	step(12);check(H.reeling, "고양이가 감는 중");m.press(Vector2(135, 400));check(not H.reeling and m.holding, "누르면 사람 손으로 돌아온다");m.holding = false;m.S = {"phase": "idle"}
	H.talk(m, "시험");H.draw(m);check(H.seat(m).has_area(), "말풍선 자리")

# ── 저장
func _saved() -> void:
	var S = m.season;S.trial.plus = 20;S.trial.c = [1, 2];S.trial.look = 1;S.trial.off = ["bait"];var T = load("res://addons/reservoir/cash/season_pass.gd").new();T.restore(JSON.parse_string(JSON.stringify(S.serialize())))
	check(T.bought() and T.gold_level() == S.gold_level() and T.trial.c == [1, 2] and T.look() == 1 and T.trial.off == ["bait"] and T.did("send") == S.did("send"), "저장했다 읽어도 같다");T.roll(T.now() + T.LONG);check(int(T.trial.plus) == 0 and T.trial.c.is_empty() and T.bought(), "새 시즌이면 칸만 비운다")
	T.restore({"i": T.season, "p": 100});check(not T.bought() and T.trial.is_empty() and T.level() == 1, "옛 저장은 사지 않은 상태")

# ── 마을 확대: 도트가 딱 떨어지는 배율로 붙고, 그동안만 폰 해상도로 그린다
func _zoom(app) -> void:
	root.size = Vector2i(1080, 2640);m._switch_scene("village");m.trans = {};var V = m.V;var k: float = root.get_stretch_transform().x.x;check(is_equal_approx(k, 4.0), "폭 1080은 네 배")
	for q in [[0.65, 0.75], [0.9, 1.0], [1.1, 1.0], [1.13, 1.25], [1.6, 1.5]]:
		V.zoom = q[0];for i in 40: V.process(m, 1.0 / 60)
		check(is_equal_approx(V.zoom, q[1]), "%.2f배는 %.2f배로" % q)
	var view: SubViewport = m.get_viewport()
	for q in [[1.25, 4], [1.0, 1], [0.75, 4]]:
		V.zoom = q[0];for i in 3: V.sharpen(m)
		check(view.size == Vector2i(270, 660) * q[1] and m.get_viewport_rect().size == Vector2(270, 660), "%.2f배의 화면 %s" % [q[0], view.size])
	m.scene = "fish";V.sharpen(m);check(view.size == Vector2i(270, 660) and app.box.stretch, "마을을 나가면 원래대로")
