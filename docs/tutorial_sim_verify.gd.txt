extends SceneTree
# 튜토리얼 안내(연성·강화·합성·탐험·수족관·대장간·펫)를 플레이어처럼 눌러 끝까지 가 보는 시뮬레이션.
# 막히거나(칸이 없음·눌러도 변화 없음) 끝나지 않으면 failures에 어디서 막혔는지 남긴다.
var failures: Array = []
func _initialize() -> void: call_deferred("run")
func boot():
	var holder := Node2D.new();root.add_child(holder)
	var txt := Node2D.new();txt.set_script(load("res://text_layer.gd"));holder.add_child(txt)
	var m = load("res://main.gd").new();m.text_layer = txt;m.SET.sfx = 0;m.SET.music = 0;root.add_child(m)
	for i in 10: await process_frame
	m.title_open = false;m.scene = "village";m.V.enter(m)
	for i in 4: await process_frame
	return m

func reset(m, seen: Array) -> void:
	m.trans.clear();m.scene = "village";m.V.enter(m)
	m.expedition.opened = "";m.menu_open = false;m.V.shop = "";m.market_open = false;m.settings_open = false
	m.mailbox.opened = false;m.guide.opened = false
	m.tour.walk = "";m.tour.sub = 0;m.tour.hint = "";m.tour.lv0 = -1
	m.TUT.tour = 99;m.TUT.tour_mail = true;m.mailbox.tour_mail = true;m.TUT.hints = seen.duplicate()
	m.TUT.erase("alch_gift");m.TUT.erase("up_gift")
	m.testing_grants.append("tutorial-reward-163")
	var xd = m.expedition.data
	xd.soldiers.clear();xd.team.clear();xd.souls = [0, 0, 0, 0, 0];xd.completed.clear();xd.pending = {};xd.battle = {}
	m.gold = 0;m.pearl = 0;m.bag = [];m.souls = 0

func tap(m, p: Vector2) -> void:
	await process_frame
	if m.tour._gate_press(m, p): return
	if m.expedition.opened != "": m.expedition.press(m, p)
	else: m.press(p)

## 안내를 따라 누른다. done이 참이 되면 성공(빈 문자열), 막히면 이유를 돌려준다.
func play(m, name: String, done: Callable, max_iter: int = 90) -> String:
	var stuck := 0;var last := "";var started := false;var idle := 0
	for it in max_iter:
		for i in 3: await process_frame
		if done.call(): return ""
		var t = m.tour
		if t.walk != "": started = true
		elif started: return "안내가 목표 전에 끝남 (sub=%d)" % t.sub
		var key := "%s|%d|%s|%s|%s|%s" % [t.walk, t.sub, t.line, str(t.target), m.expedition.opened, str(m.expedition.tab)]
		if t.walk == "" :
			idle += 1
			if idle > 25: return "안내가 시작되지 않음"
			continue
		if t.explain: await tap(m, Vector2(135, 300))
		elif t.target.size != Vector2.ZERO: await tap(m, t.target.get_center())
		else:
			idle += 1
			if idle > 25: return "눌러야 할 칸이 없음 (sub=%d, line=%s)" % [t.sub, t.line.replace("\n", " ")]
			continue
		idle = 0
		if key == last:
			stuck += 1
			if stuck >= 7: return "눌러도 변화 없음 (sub=%d, line=%s, target=%s)" % [t.sub, t.line.replace("\n", " "), str(t.target)]
		else: stuck = 0;last = key
	return "시간 초과 (sub=%d, line=%s)" % [m.tour.sub, m.tour.line.replace("\n", " ")]

## 실제 화면 입력과 같은 길(_input → 각 창)로 한 번 누른다
func click(m, p: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT;e.pressed = down;e.position = p + Vector2(m.ox, 0);e.device = 0
		if not m.tour.gate(m, e): m._unhandled_input(e)   # main._input과 같은 순서(화면 배율 변환은 건너뜀)
		await process_frame

## 첫 플레이 튜토리얼(상점·낚시터 가기): 설명 쪽은 "다음"을, 행동 쪽은 밝힌 칸을 누른다
func play_tour(m, done: Callable, max_iter: int = 90) -> String:
	var stuck := 0;var last := "";var idle := 0
	for it in max_iter:
		for i in 3: await process_frame
		if done.call(): return ""
		var t = m.tour
		if t._blocked(m):
			idle += 1
			if idle > 200: return "화면 전환이 끝나지 않음 (scene=%s)" % m.scene
			continue
		var key := "%d|%d|%s|%s|%s|%s" % [t.step(m), t.sub, t.line, str(t.target), m.V.shop, m.scene]
		await process_frame
		if t.confirm: return "건너뛰기 확인창이 떠 있음"
		if t.explain:
			var nx: Rect2 = t.rects.get("next", Rect2())
			if nx.size == Vector2.ZERO: return "다음 버튼이 없음 (sub=%d)" % t.sub
			await click(m, nx.get_center())
		elif t.target.size != Vector2.ZERO: await click(m, t.target.get_center())
		else:
			idle += 1
			if idle > 25: return "눌러야 할 칸이 없음 (step=%d sub=%d line=%s)" % [t.step(m), t.sub, t.line.replace("\n", " ")]
			continue
		idle = 0
		if key == last:
			stuck += 1
			if stuck >= 7:
				var hit: PackedStringArray = []
				for row in m.V.rects.get("rows", []):
					if row[0].has_point(t.target.get_center()): hit.append(str(row[1]))
				return "눌러도 변화 없음 (step=%d sub=%d line=%s target=%s shop=%s 겹친 칸=%s busy=%s)" % [t.step(m), t.sub, t.line.replace("\n", " "), str(t.target), m.V.shop, ",".join(hit), str(m.V.enhancement.busy())]
		else: stuck = 0;last = key
	return "시간 초과 (step=%d sub=%d scene=%s menu=%s trans=%s line=%s target=%s)" % [m.tour.step(m), m.tour.sub, m.scene, str(m.menu_open), str(m.trans.keys()), m.tour.line.replace("\n", " "), str(m.tour.target)]

func report(name: String, r: String) -> void:
	print("SIM ", name, " ", "OK" if r == "" else "STUCK: " + r)
	if r != "": failures.append(name + ": " + r)

func run() -> void:
	var m = await boot()
	var xd = m.expedition.data
	# 6) 첫 플레이 튜토리얼: 낚시 상점 설명 → 미끼 선물
	reset(m, []);m.TUT.tour = 1;m.TUT.erase("tour_bait");m.bait = 0;m.tour.sub = -1;m.tour._go(m, 1);m.tour.force = true
	report("tour_shop", await play_tour(m, func(): return m.tour.step(m) >= 2))
	if m.bait < 3: failures.append("tour_shop: 미끼 선물을 받지 못함")
	# 7) 메뉴 → 낚시터 → 첫 낚시터 들어가기
	m.V.shop = "";m.menu_open = false
	report("tour_spots", await play_tour(m, func(): return m.scene == "fish" or m.tour.step(m) >= 3, 500))
	# 1) 연성: 어혼이 엉뚱한 속성이어도 날치 검객을 만들게 이끈다
	reset(m, ["mail", "moves", "aqua", "forge"]);xd.souls = [0, 0, 1, 1, 0]
	report("alch", await play(m, "alch", func(): return xd.soldiers.size() >= 1))
	if xd.soldiers.size() >= 1 and int(xd.soldiers[0].id) != 5: failures.append("alch: 날치 검객이 아님")
	# 2) 병사 강화: 재료가 하나도 없어도 날치 검객 강화에 필요한 재료를 주고 눌러 보게 한다
	reset(m, ["mail", "moves", "aqua", "forge", "alch", "explore"])
	var fu: Dictionary = xd.add_unit(5);xd.add_unit(1);xd.add_unit(2)
	report("soldier_up", await play(m, "soldier_up", func(): return int(xd.unit(int(fu.uid)).get("level", 0)) >= 1))
	# 3) 합성
	reset(m, ["mail", "moves", "aqua", "forge", "alch", "explore", "soldier_up"])
	for i in 2: xd.add_unit(5).level = 3
	report("merge", await play(m, "merge", func(): return m.expedition.opened == "merge_confirm"))
	# 4) 탐험
	reset(m, ["mail", "moves", "aqua", "forge", "alch"])
	for i in 3: xd.add_unit(i)
	report("explore", await play(m, "explore", func(): return xd.active()))
	# 5) 건물 안내
	reset(m, ["mail", "moves"]);m.gold = 100000;m.souls = 100000
	m.bag = [{"sp": 0, "grade": 0, "w": 1.2, "len": 20.0, "price": 30}, {"sp": 1, "grade": 1, "w": 1.2, "len": 20.0, "price": 30}, {"sp": 0, "grade": 2, "w": 1.2, "len": 20.0, "price": 30}]
	report("aqua", await play(m, "aqua", func(): return m.tour._aqua_count(m) > 0))
	reset(m, ["mail", "moves", "aqua"]);m.gold = 100000;m.souls = 100000
	var g0: int = m.gold
	report("forge", await play(m, "forge", func(): return m.gold < g0))
	reset(m, ["mail", "moves", "aqua", "forge", "alch", "explore", "soldier_up", "merge"]);m.pearl = 50
	report("pet", await play(m, "pet", func(): return m.pearl < 50))
	print("TUTORIAL_SIM_VERIFY failures=", failures)
	quit(1 if failures else 0)
