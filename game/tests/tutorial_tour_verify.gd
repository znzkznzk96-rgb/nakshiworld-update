extends SceneTree
# 기본 튜토리얼: 건너뛰기 확인창, 이어하기, 기존 플레이어 처리, 완료 우편 선물
var failures: Array = []
func _initialize() -> void: call_deferred("run")
func check(ok: bool, what: String) -> void:
	if not ok: failures.append(what)
func boot():
	var holder := Node2D.new();root.add_child(holder)
	var txt := Node2D.new();txt.set_script(load("res://text_layer.gd"));holder.add_child(txt)
	var m = load("res://main.gd").new();m.text_layer = txt;m.SET.sfx = 0;m.SET.music = 0;root.add_child(m)
	for i in 10: await process_frame
	m.title_open = false;m.scene = "village";m.V.enter(m)
	for i in 4: await process_frame
	return m
func run() -> void:
	var m = await boot()
	# 새 플레이어로 시작
	m.TUT.erase("tour");m.TUT.erase("tour_mail");m.intro_new_player = true;m.tour.force = true;m.tour.setup(m)
	check(m.tour.step(m) == 0 and not m.mailbox.tour_mail, "new player starts at 0")
	m.tour._go(m, 2);for i in 3: await process_frame
	# 이어하기: 다시 켜도 같은 단계
	m.get_parent().remove_child(m);m.free();await process_frame
	m = await boot();m.tour.force = true;m.tour.setup(m)
	check(m.tour.step(m) == 2, "resume keeps step 2")
	# 건너뛰기 → 아니요 → 그대로, 건너뛰기 → 예 → 완료 + 우편
	for i in 3: await process_frame
	var skip: Rect2 = m.tour.rects.get("skip", Rect2())
	check(skip.size != Vector2.ZERO, "skip button drawn")
	check(m.tour.intercept(m, skip.get_center()) and m.tour.confirm, "skip opens confirm")
	for i in 2: await process_frame
	m.tour.intercept(m, m.tour.rects.no.get_center())
	check(not m.tour.confirm and m.tour.active(m), "no keeps tutorial")
	m.tour.intercept(m, skip.get_center());for i in 2: await process_frame
	m.tour.intercept(m, m.tour.rects.yes.get_center())
	check(not m.tour.active(m) and m.mailbox.tour_mail, "yes finishes with mail")
	check(m.mailbox.visible_letters().any(func(l): return l.id == "tour"), "tour letter listed")
	m.testing_grants.erase("tutorial-reward-163")   # 이전 실행 저장분 제거
	var g0: int = m.gold;var p0: int = m.pearl
	check(load("res://addons/reservoir/mail_gifts.gd").claim(m, "tour"), "gift claim")
	check(m.gold == g0 + 100 and m.pearl == p0 + 10, "gift amounts")
	# 기존 플레이어: 튜토리얼 없이 완료 + 우편
	m.TUT.erase("tour");m.TUT.erase("tour_mail");m.intro_new_player = false;m.tour.force = true;m.tour.setup(m)
	check(not m.tour.active(m) and m.mailbox.tour_mail, "existing player gets mail only")
	# 중간 안내: 조건이 되면 한 번만, 누르면 닫히고 입력은 막지 않는다
	m.TUT.hints = [];m.testing_grants.erase("tutorial-reward-163");m.tour.finish_t = -1.0;m.tour.end_t = -1.0;m.tour.hint = ""
	for i in 3: await process_frame
	check(m.tour.hint == "mail", "mail hint shows")
	check(not m.tour.intercept(m, Vector2(135, 300)) and m.tour.hint == "", "hint closes without blocking")
	for i in 3: await process_frame
	check(m.tour.hint != "mail", "mail hint only once")
	# 화면 따라가는 안내(연성): 메뉴를 누르는 입력은 막지 않고, 연성 창이 열리면 다음 단계로 간다
	m.tour.walk = "alch";m.tour.sub = 0;m.menu_open = false
	for i in 2: await process_frame
	check(m.tour.target.size != Vector2.ZERO and not m.tour.explain, "alch walk points at the menu")
	check(not m.tour.intercept(m, m.tour.target.get_center()), "alch walk lets the menu tap through")
	m.menu_open = true
	m.expedition.open(m, "alchemy");m.expedition.tab = 0
	for i in 3: await process_frame
	check(m.tour.sub >= 1 and m.tour.explain, "alch walk follows into the alchemy screen")
	m.tour.gate_frame = -1
	var nx: Rect2 = m.tour.rects.get("next", Rect2())
	m.tour.intercept(m, nx.get_center())
	check(m.tour.sub >= 2, "next button advances an explain page")
	m.expedition.opened = "";m.tour.walk = "";m.tour.sub = -1
	# 연성·강화 튜토리얼 재료와 강화 부족 안내
	var xd = m.expedition.data
	# 연성 뒤 결과를 이미 받았어도(병사가 있으면) 연성 안내가 끝나야 한다
	m.tour.walk = "alch";m.tour.sub = 6;m.expedition.open(m, "alchemy");m.expedition.tab = 2
	var had: Array = xd.soldiers.duplicate(true)
	if xd.soldiers.is_empty(): xd.soldiers.append({"uid": 1, "id": 0, "level": 0, "star": 0, "locked": false})
	for i in 3: await process_frame
	check(m.tour.sub >= 7, "alch walk ends once a soldier exists even on another tab")
	xd.soldiers = had;m.expedition.opened = "";m.tour.walk = "";m.tour.sub = -1
	m.TUT.erase("alch_gift");xd.souls = [0, 0, 0, 0, 0]
	m.tour._alch_gift(m, xd)
	check(int(xd.souls[0]) >= 1 and int(xd.souls[1]) >= 1, "alch walk gives flying swordsman ingredients")
	var fu: Dictionary = xd.add_unit(m.tour.FLYING)
	m.TUT.erase("up_gift");xd.souls = [0, 0, 0, 0, 0];m.gold = 0
	m.tour._up_gift(m, xd)
	check(int(xd.souls[0]) >= 1 and m.gold >= 100, "upgrade walk gives one soul and 100 scales")
	m.expedition.training_uid = int(fu.uid);xd.souls = [0, 0, 0, 0, 0];m.gold = 0
	check("부족" in m.expedition.train_lack(m), "train lack message names the shortage")
	# 상점 안내: 다음으로 넘기고, 미끼 선물은 한 번만
	m.TUT.tour = 1;m.TUT.erase("tour_bait");m.tour.sub = 6 + m.tour.INTRO;m.bait = 0
	m.V.open_shop(m, "up");m.V.tab = "bait"
	for i in 3: await process_frame
	check(m.bait == 3 and m.tour.sub == 7 + m.tour.INTRO, "shop bait gift given once")
	for i in 3: await process_frame
	check(m.bait == 3, "shop bait gift not repeated")
	print("TUTORIAL_TOUR_VERIFY failures=", failures)
	quit(1 if failures else 0)
