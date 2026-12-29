extends SceneTree
# 다이아와 다이아 장비(2.47): 받기·사기·끄기·실험실과 저장 실패, 보관통 두 배, 두 번째 낚싯대, 가게 가방 왕복, 어군탐지기, 전동릴
var failures: Array = []
var m
func check(ok: bool, label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func step(n := 1) -> void:
	for i in n: m._process(1.0 / 60)
func lift() -> void: var e := InputEventMouseButton.new();e.button_index = MOUSE_BUTTON_LEFT;e.pressed = false;m._unhandled_input(e)
func read() -> Dictionary: return preload("res://addons/reservoir/save_store.gd").read("user://save.json")
func idle() -> void: m._switch_scene("fish");m.trans = {};m.S = {"phase": "idle"};m.holding = false;m.tip_t = 0.0

func run() -> void:
	root.content_scale_size = Vector2i(270, 660);root.size = Vector2i(270, 660);var app = load("res://tests/valley_native_root.gd").new();root.add_child(app);await app._start()
	m = app.box.get_child(0).get_child(0);m.set_process(false);m.top_y = 28.0;m.SET.vib = false;m.SET.fight_hints = 9;m.title_open = false;m.title_screen.root.hide();m.TUT.done = true;m.TUT.erase("tour");m.TUT.boss = true;m.TUT.bite_hint_seen = true;m.TUT.seen = m.BOOK_KEYS.duplicate();m.progress_loaded = true;m.weather.fixed = {"sky": 0, "event": false}
	m.region_shop.unlocked = [0, 1];idle()
	_purse();_quests();_shop();_ice();_rod();_bag();_sonar();_reel();_lab()
	print("DIAMOND_VERIFY failures=", failures);quit(0 if failures.is_empty() else 1)

# ── 장부
func _purse() -> void:
	var D = m.dia;check(D.total() == 0 and D.own.is_empty() and D.GEAR.size() == 5, "빈 지갑에서 시작한다");check(not D.buy(m, "rod") and not D.has("rod"), "다이아가 없으면 못 산다")
	D.n = 600;D.lab = 500;check(D.buy(m, "rod") and D.total() == 200 and D.lab == 0 and D.n == 200 and int(D.own.rod) == 400, "실험실 다이아부터 쓰고, 모은 다이아로 낸 만큼을 적는다");check(not D.buy(m, "rod") and D.total() == 200, "두 번 사지 않는다")
	check(D.on("rod") and D.switch(m, "rod") and D.has("rod") and not D.on("rod") and D.switch(m, "rod") and D.on("rod"), "켜고 끈다");check(not D.switch(m, "bag"), "없는 장비는 켜지 않는다")
	var d := read();check(int(d.dia.n) == 200 and d.dia.own.has("rod"), "저장에 남는다");D.restore({});check(D.total() == 0 and not D.has("rod"), "빈 저장");D.restore(d.dia);check(D.n == 200 and D.has("rod") and int(D.own.rod) == 400, "다시 켜도 그대로")
	D.restore({"n": -5, "lab": "x", "own": {"rod": 99999, "없는것": 1}, "off": ["ice", "rod", 3]});check(D.n == 0 and D.own == {"rod": 900} and D.off == ["rod"], "망가진 저장은 다듬는다")
	D.restore({"n": 900});m.resetting = true;check(not D.buy(m, "bag") and D.n == 900 and not D.has("bag"), "저장하지 못하면 사지 않은 것");m.resetting = false;D.restore({})

# ── 퀘스트에서 받기
func _quests() -> void:
	var Q = m.quest_panel.quests;var D = m.dia
	for kind in [["daily", "d:", D.DAILY], ["weekly", "w:", D.WEEKLY]]:
		Q.refresh(m);var book: Dictionary = Q.get(kind[0]);book.claimed = [];for id in book.picks: var p: Dictionary = Q.daily_quest(id) if kind[0] == "daily" else Q.weekly_quest(id);book.base[str(p.metric)] = -9999
		var rows: Array = Q.daily_rows(m) if kind[0] == "daily" else Q.weekly_rows(m);var was: int = D.n;check(int(Q.preview(m, rows).dia) == kind[2], "모두 받기에 다이아가 적힌다 " + kind[0])
		for i in rows.size() - 1: check(Q.claim(m, rows[i].id) and D.n == was, "다 깨기 전에는 다이아가 없다")
		m.resetting = true;check(not Q.claim(m, rows[-1].id) and D.n == was, "저장하지 못하면 다이아도 되돌린다 " + kind[0]);m.resetting = false;check(Q.claim(m, rows[-1].id) and D.n == was + kind[2], "마지막 하나를 받으면 다이아 " + kind[0])
	D.restore({})

# ── 상점 화면에서 사기
func _paint(h := 660.0) -> void: m.ui_commands = [];m.text_items = [];m.ui_clock += 0.5;m.ads.begin();m.cash_shop.draw(m, h);m.desk.finish(m)
func _shop() -> void:
	var C = m.cash_shop;var D = m.dia;m._switch_scene("village");m.trans = {};C.open(m);_paint();check(C.rects.tabs.size() == 2 and C.rects.gear.is_empty() and C.rects.buy.size() > 0, "첫 칸은 상품");C.press(m, C.rects.tabs[1].get_center());_paint();check(C.tab == 1 and C.rects.gear.has("rod") and C.rects.buy.is_empty(), "다이아 장비 칸")
	C.press(m, C.rects.gear.rod.get_center());check(C.ask == "" and not D.has("rod"), "모자라면 묻지도 않는다");D.n = 900;_paint();C.press(m, C.rects.gear.rod.get_center());check(C.ask == "rod" and D.total() == 900, "먼저 묻는다");_paint();C.press(m, C.rects.no.get_center());check(C.ask == "" and D.total() == 900, "그만두기")
	C.press(m, C.rects.gear.rod.get_center());m.V.shop = "";load("res://addons/reservoir/back_navigation.gd").close_top(m);check(C.ask == "" and C.opened, "뒤로 가기는 묻는 창부터 닫는다");C.press(m, C.rects.gear.rod.get_center());_paint();C.press(m, C.rects.yes.get_center());check(D.has("rod") and D.total() == 0, "사기");_paint();check(C.rects.swap.has("rod") and not C.rects.gear.has("rod"), "산 뒤에는 켬·끔 단추");C.press(m, C.rects.swap.rod.get_center());check(not D.on("rod"), "카드에서 끈다")
	for h in [480.0, 540.0, 660.0]: for t in 2: C.tab = t;_paint(h);check(C.rects.panel.end.y <= h, "짧은 화면에서도 창이 화면 안에 %d" % int(h))
	C.tab = 0;C.opened = false;D.restore({})

# ── 대형 아이스박스
func _ice() -> void:
	m.bag_lv = 3;var cap: float = m.bag_cap();check(is_equal_approx(cap, m.BAG_CAP[3]), "사기 전 용량");m.dia.restore({"own": {"ice": 700}});check(is_equal_approx(m.bag_cap(), cap * 2.0) and is_equal_approx(m.cap_of(4), m.BAG_CAP[4] * 2.0), "보관통이 두 배");check(not m.dia.switch(m, "ice"), "아이스박스는 끌 수 없다")
	m.equipment.bags = [2, 3];m.bag = [{"sp": 1, "star": 0, "grade": 0, "len": 10.0, "w": m.BAG_CAP[2] * 1.5, "price": 10, "shoulder": false}];check(m.bag_weight() <= m.cap_of(2), "작은 통으로 바꿀 때도 두 배로 따진다");m.bag = [];m.dia.restore({})

# ── 두 번째 낚싯대
func _rod() -> void:
	var R = m.rod2;var D = m.dia;idle();m.DEX = {};m.catch_counts = {};m.pond_stock = 20.0;D.restore({"own": {"rod": 900}});R.restore({});check(R.shown(m) and is_equal_approx(R.left, R.EVERY), "사면 물가에 선다");R.left = 0.01;step(2);check(R.fish.is_empty() and is_equal_approx(m.pond_stock, m.pond_stock) and m.pond_stock >= 20.0, "만나 본 물고기가 없으면 울리지 않고 어장도 줄지 않는다")
	for sp in 20: m.DEX[m.fish_key(sp)] = [0]
	var stock: float = m.pond_stock;R.left = 0.01;step(2);check(not R.fish.is_empty() and m.pond_stock < stock - 0.9, "물면 어장이 한 마리 준다");check(read().rod2.fish.has("sp"), "매달린 물고기는 저장에 남는다")
	for i in 400: var f: Dictionary = R.make(m);if int(f.star) > R.TOP_STAR or int(f.grade) > R.TOP_GRADE or not R.known(m, int(f.sp)) or float(f.w) <= 0.0 or int(f.price) <= 0: check(false, "나올 수 없는 물고기 %s" % f);break
	var hung: Dictionary = R.fish.duplicate(true);step(600);check(R.fish == hung, "누를 때까지 기다린다");R.restore(read().rod2);check(int(R.fish.sp) == int(hung.sp), "껐다 켜도 매달려 있다")
	for bad in [{"sp": 500}, {"sp": 3, "star": 4, "grade": 0, "w": 1.0}, "x", {"sp": 3, "star": 0, "grade": 0, "w": -1}]: R.restore({"fish": bad});check(R.fish.is_empty(), "망가진 물고기는 버린다")
	R.fish = hung.duplicate(true);m.bag = [];var at: Vector2 = R.area(m).get_center();m.press(Vector2(40, 600));check(m.S.phase == "cast" and not R.fish.is_empty(), "다른 곳을 누르면 던진다");idle();m.press(at);check(R.fish.is_empty() and m.bag.size() == 1 and m.S.phase == "idle" and R.left > R.EVERY * 0.7, "방울을 누르면 건진다");check(m.catch_counts[m.fish_key(int(hung.sp))][int(hung.grade)] == 1, "잡은 수에 들어간다")
	m.press(at);check(m.S.phase == "idle", "건진 손가락이 이어서 던지지 않는다");m.ui_clock += 1.0;m.press(at);check(m.S.phase == "cast", "잠시 뒤에는 던져진다")
	# 기다리는 동안과 입질
	idle();m.S = {"phase": "cast", "t": 0.0};m.start_wait();m.S.star = 0;m.S.biteAt = m.clock + 5.0;m.S.realUntil = m.S.biteAt + 1.0;R.fish = hung.duplicate(true);m.ui_clock += 1.0;m.press(at);check(m.S.phase == "wait" and m.bag.size() == 2, "기다리는 동안에도 건진다");m.ui_clock += 1.0;R.fish = hung.duplicate(true);m.S.biteAt = m.clock - 0.1;m.S.realUntil = m.clock + 1.0;m.press(at);check(m.S.phase == "hook" and m.bag.size() == 2, "입질이 오면 그 자리도 챔질이다")
	# 자리가 없을 때, 저장하지 못할 때
	idle();m.ui_clock += 1.0;m.bag = [{"sp": 1, "star": 0, "grade": 0, "len": 10.0, "w": m.bag_cap(), "price": 10, "shoulder": false}];m.press(at);check(not R.fish.is_empty() and m.bag.size() == 1 and m.S.phase == "idle", "가득 차면 매달아 둔다");m.bag = [];var counts: Dictionary = m.catch_counts.duplicate(true);m.resetting = true;m.press(at);check(not R.fish.is_empty() and m.bag.is_empty() and m.catch_counts == counts, "저장하지 못하면 되돌린다");m.resetting = false
	R.fish = {};stock = m.pond_stock;m.resetting = true;R.left = 0.01;step(2);check(R.fish.is_empty() and m.pond_stock >= stock, "울릴 때 저장하지 못하면 어장을 돌려준다");m.resetting = false
	m.pond_stock = 0.2;R.left = 0.01;step(3);check(R.fish.is_empty(), "어장이 비면 물지 않는다");m.pond_stock = 20.0;D.off = ["rod"];R.left = 0.01;step(3);check(R.fish.is_empty() and not R.shown(m), "꺼 두면 쉰다")
	D.off = [];for r in 6: m.active_region = r;m._layout();var s: Array = R.SEAT[r];check(R.area(m).end.x < 236.0 and s[4] < 166 and s[2] > s[0], "로봇과 큰 찌를 가리지 않는다 %d" % r)
	m.active_region = 0;m._layout();D.restore({});R.restore({});m.bag = []

# ── 가게 가방
func _bag() -> void:
	var P = m.pack;idle();check(not P.shown(m), "사기 전에는 없다");m.dia.restore({"own": {"bag": 900}});m.ui_commands = [];m.text_items = [];m.ui_clock += 1.0;m.queue_redraw();P.draw_button(m, 540.0);check(P.shown(m) and P.button.has_area(), "단추가 생긴다")
	m.press(P.button.get_center());P.draw_popup(m);check(P.opened and P.cells.size() == 8 and m._overlay_panel_open(), "여덟 가게를 고른다");check(P.cells.all(func(b): return b.position.x >= 7 and b.end.x <= 263 and b.position.y > 100.0), "칸이 화면 안에 있다");load("res://addons/reservoir/back_navigation.gd").close_top(m);check(not P.opened, "뒤로 가기로 닫는다")
	for i in P.SHOPS.size():
		var key: String = P.SHOPS[i][0];idle();m.ui_clock += 1.0;P.opened = true;P.draw_popup(m);m.press(P.cells[i].get_center());check(m.scene == "village" and m.V.shop == key and P.away and not P.opened, "%s 바로 열기" % key);step(3);check(m.V.shop == key and m.scene == "village", "%s 안에 머문다" % key)
		load("res://addons/reservoir/back_navigation.gd").close_top(m);check(m.V.shop == "", "%s 닫기" % key);step(1);check(m.scene == "fish" and m.S.phase == "idle" and not P.away, "%s 닫으면 낚시터로" % key);m.press(Vector2(40, 600));check(m.S.phase == "idle", "돌아온 순간의 누름은 던지지 않는다")
	m.ui_clock += 1.0;m.press(Vector2(40, 600));check(m.S.phase == "cast", "그다음에는 던진다");check(not P.shown(m), "던진 동안에는 단추가 없다")
	idle();P.go(m, "work");m.expedition.data.battle = {};m._switch_scene("spots");step(1);check(not P.away and m.scene == "spots", "가게에서 다른 곳으로 떠나면 끌고 오지 않는다");m._switch_scene("village");step(2);check(m.scene == "village", "마을에 걸어 들어온 것은 그대로");m.dia.restore({})

# ── 어군탐지기
func _bite(star: int, sp: int) -> void: idle();m.S = {"phase": "cast", "t": 0.0};m.start_wait();m.S.star = star;m.S.sp = sp;m.S.grade = 0;m.S.biteAt = m.clock + 4.0;m.S.realUntil = m.S.biteAt + 1.0;m.S.fakes = []
func _sonar() -> void:
	var F = m.finder;m.dia.restore({"own": {"sonar": 500}});m.progression.owner_gauge[0] = 0.0;_bite(2, 9);step(1);var at: float = m.S.sonarAt;check(at > m.clock + 0.7 and at < m.S.biteAt - 1.0, "입질보다 한참 앞서, 던지자마자는 아니게 알아본다");check(not m.S.has("sonarT"), "아직 찾는 중");while m.clock < at + 0.05: step(1)
	check(m.S.has("sonarT") and m.S.phase == "wait", "알아봤다");m.DEX.erase(m.fish_key(9));check(F.fresh(m), "도감에 없으면 새 물고기");m.DEX[m.fish_key(9)] = [0];check(not F.fresh(m), "있으면 아니다");check(not F.big_one(m), "주인이 아니다")
	for k in 6: m.S.star = k % 5;m.ui_commands = [];m.text_items = [];m.ui_clock += 0.3;F.draw(m, 540.0);check(m.ui_commands.size() > 20, "기계를 그린다")
	_bite(0, 1);m.S.biteAt = m.clock + 0.4;step(1);check(m.S.sonarAt <= m.S.biteAt - 0.1, "빨리 물어도 그 전에");m.dia.off = ["sonar"];_bite(0, 1);step(3);check(not m.S.has("sonarAt"), "꺼 두면 조용하다");m.dia.restore({})

# ── 전동릴
func _fight(beh: String) -> void: idle();m.S = {"phase": "wait", "star": 0, "grade": 0, "lf": 1.0, "size": 1, "sp": 1, "tutFish": false, "judge": "GREAT", "owner": false, "len": 20.0};m.power.finger = false;m.start_fight();m.S.tut = false;m.S.beh = beh;m.S.bt = 9.0;m.S.chaos = 0.0;step(1)
func _reel() -> void:
	var W = m.power;var here := Vector2(135, 400);_fight("swim");check(not m.holding and not W.on(m), "사기 전에는 누르지 않으면 감기지 않는다");m.press(here);check(m.holding, "누르면 감긴다");lift()
	m.dia.restore({"own": {"reel": 500}});_fight("swim");check(W.on(m) and m.holding, "손을 떼고 있으면 감긴다");var far: float = m.S.dist;step(30);check(m.S.dist > far + 1.0, "정말 감긴다");m.press(here);step(1);check(not m.holding, "누르면 멈춘다");far = m.S.dist;step(20);check(m.S.dist <= far, "멈춘 동안 감기지 않는다");lift();step(1);check(m.holding, "떼면 다시 감긴다")
	for beh in W.TAPS: _fight(beh if beh not in ["beat", "storm", "tired", "hop", "shake", "sand", "sulk", "jump"] else "swim");m.S.beh = beh;m.S.merge({"beatJ": [], "hopJ": [0], "hopAt": [0.8], "hopT": 0.0, "shDone": true, "shT": 0.0, "shI": 0, "saT": 0.0, "saAt": 1.0, "saTap": 0, "taps": 0, "pumps": 0, "jumpT": 0.0, "holdT": 0.0, "stormG": 0.0, "stormDone": true}, true);W.hand(m);check(not m.holding, "탭 몸짓에서는 릴이 쉰다 " + beh)
	_fight("swim");m.press(here);step(1);m.S.beh = "rise";W.hand(m);check(not m.holding, "앞 몸짓부터 누르고 있던 손가락은 새로 누른 것으로 치지 않는다");lift();m.press(here);W.hand(m);check(m.holding, "새로 누르면 보통 때처럼");lift()
	_fight("sulk");m.S.pumpN = 6;m.S.pumps = 0;m.S.holdT = 0.0
	for i in 3: m.S.handT = 0.2;m.clock += 0.3;m.press(here);lift()
	check(int(m.S.pumps) == 3 or m.S.beh != "sulk", "톡톡은 그대로 톡톡")
	_fight("swim");m.S.handT = 0.3;var hits: Array = m.S.hits.duplicate();m.S.beh = "rise";m.S.bt = 9.0;W.hand(m);m.moves.update(m, 0.01);check(float(m.S.handT) > 8.0 and m.S.hits == hits, "릴이 저절로 선 것은 손을 맞게 바꾼 것이 아니다")
	_fight("run");check(m.fight_telegraph.word(m) == "누르고 버텨!", "안내판은 손가락 말 " + m.fight_telegraph.word(m));_fight("charge");check(m.fight_telegraph.word(m) == "그대로 감아!", "떼고 있으면 그대로");m.press(here);check(m.fight_telegraph.word(m) == "손 떼!", "누르고 있으면 떼라고");lift();_fight("swim");m.S.beh = "rise";check(m.fight_telegraph.word(m) == "기다려!", "점프 앞에서는 기다리라고")
	for w in m.fight_telegraph.WORDS.values() + ["지금 감아!", "감아!", "잠깐 떼!", "꾹 감다가…", "떼!!"]: if w.contains("떼") or w.contains("감아") and not w.begins_with("톡톡"): check(W.SAY.has(w), "바꿀 말이 있다 " + w)
	_fight("swim");m.S.merge({"thT": 0.0, "turnT": 0.0}, true);m.S.beh = "thrash";m.S.tension = 200.0;m.update_fight(0.01);check(m.S.failText == "몸부림칠 땐 눌러서 멈춰요", "놓친 까닭도 손가락 말 " + str(m.S.get("failText", "")))
	_fight("swim");m.S.tutFish = true;check(not W.on(m), "처음 배우는 물고기는 원래대로");m.S.tutFish = false;m.helper.reeling = true;check(not W.on(m), "고양이가 감는 동안은 고양이 손");m.helper.reeling = false;m.lesson_open = true;W.hand(m);check(not m.holding, "몸짓 카드가 떠 있는 동안은 쉰다");m.lesson_open = false;idle();m.dia.restore({})

# ── 실험실
func _lab() -> void:
	var L = preload("res://addons/reservoir/settings65.gd");var D = m.dia;var give := func(what: String): return L.GRANTS.filter(func(g): return g.what == what)[0]
	D.restore({"n": 40});check(L.grant(m, give.call("dia")) and D.lab == 1000 and D.n == 40, "실험실 다이아는 따로 센다");check(D.buy(m, "ice") and D.lab == 300 and D.n == 40, "실험실 다이아로 산다");m.bag_lv = 0;m.bag = [{"sp": 1, "star": 0, "grade": 0, "len": 10.0, "w": m.BAG_CAP[0] * 1.5, "price": 10, "shoulder": false}];check(not L.grant(m, give.call("dia_off")) and D.has("ice"), "넘칠 물고기가 있으면 비우지 않는다");m.bag = [];check(L.grant(m, give.call("dia_off")) and D.own.is_empty() and D.lab == 0 and D.n == 40, "비우면 모은 다이아만 남는다")
	D.restore({"n": 700});D.buy(m, "ice");L.grant(m, give.call("dia_off"));check(D.n == 700, "모은 다이아로 산 것은 돌려받는다");m.resetting = true;check(not L.grant(m, give.call("dia")) and D.lab == 0, "저장하지 못하면 받지 않은 것");m.resetting = false;D.restore({})
