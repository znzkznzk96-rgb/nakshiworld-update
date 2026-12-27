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
	check(m.tour.home(m) == "fish", "new player goes straight to the lake")
	m.TUT.tour = 4;m.TUT.tour_v = 1;m.TUT.tour_caught = true;m.TUT.tour_sold = true;m.tour.setup(m);check(m.tour.step(m) == 3 and m.tour.home(m) == "village", "old progress moves to the new order")
	m.TUT.tour = 0;m.TUT.tour_v = 1;m.TUT.erase("tour_caught");m.TUT.erase("tour_sold");m.tour.setup(m);check(m.tour.step(m) == 0 and m.TUT.tour_v == 2, "fresh start keeps chapter one")
	# 첫 카드: 재는 동안과 카드가 펼쳐지는 동안은 비켜 있고, 누르면 놓아주지 않고 다 펼친다. 말판은 단추 아래에 뜬다
	m.scene = "fish";m._layout();m.S = {"phase": "catch", "ok": true, "sp": 1, "star": 0, "grade": 0, "lf": 1.0, "len": m.FISH_LEN[1], "weight": 0.1, "persona": "느긋함", "judge": "GREAT", "newRec": true, "prevRec": 0.0, "rank": "", "extras": [], "netEnd": 0.0, "catchEnd": 99.0, "t": 1.0, "beh": "swim", "size": 1, "tutFish": true}
	m.catch_show.begin(m);m.tour.line = "지난 말";for i in 3: await process_frame
	check(m.tour.line == "" and m.tour.target.size == Vector2.ZERO, "quiet while measuring")
	m.S.phase = "result";m.result_t = 0.0;for i in 3: await process_frame
	var cheer := func(): return m.tour.overlay.items.filter(func(it): return str(it[2]) == "첫 낚시 성공!")
	check(m.tour.line == "" and m.TUT.get("tour_caught", false) and cheer.call().is_empty(), "first card opens without words")
	m.result_t = 0.6;for i in 3: await process_frame
	m.ui_clock += 0.3;for i in 2: await process_frame
	check(cheer.call().size() > 0 and cheer.call()[0][1].y > m.ui_rects.rel.end.y, "the cheer pops below the buttons")
	check(m.tour.intercept(m, m.ui_rects.rel.get_center()) and m.S.phase == "result" and m.result_t >= m.tour.CARD_SHOW, "a tap opens the whole card")
	for i in 3: await process_frame
	check(m.tour.target == m.ui_rects.keep and m.tour.rects.skip.position.y > m.ui_rects.keep.end.y and cheer.call().is_empty(), "words stay below the buttons, without the cheer on top")
	check(m.tour.intercept(m, m.ui_rects.rel.get_center()) and not m.tour.intercept(m, m.ui_rects.keep.get_center()), "only the keep button answers")
	m.S = {"phase": "idle"};m.scene = "village"
	m.tour._go(m, 3);for i in 3: await process_frame
	# 이어하기: 다시 켜도 같은 단계
	m.get_parent().remove_child(m);m.free();await process_frame
	m = await boot();m.tour.force = true;m.tour.setup(m)
	check(m.tour.step(m) == 3, "resume keeps step 3")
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
	m.TUT.hints = [];m.testing_grants.erase("tutorial-reward-163");m.tour.finish_t = -1.0;m.tour.end_t = -1.0;m.tour.hint = "";m.quest_panel.quests.claimed = {} if m.quest_panel.quests.get("claimed") is Dictionary else m.quest_panel.quests.get("claimed")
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
	m.tour.line_t = -9.0;m.tour.intercept(m, nx.get_center())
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
	m.TUT.tour = 3;m.TUT.erase("tour_bait");m.tour.sub = 1;m.bait = 0
	m.V.open_shop(m, "up");m.V.tab = "bait"
	for i in 3: await process_frame
	check(m.bait == 3 and m.tour.sub == 1 and m.tour.explain, "shop bait gift given once")
	for i in 3: await process_frame
	check(m.bait == 3, "shop bait gift not repeated")
	# 할 일을 마친 뒤 보이는 화면 위에 지난 말이 남지 않는다(강화 결과의 "확인", 뽑기 연출의 "눌러 계속"을 가리던 문제)
	m.TUT.tour = m.tour.DONE;m.tour.walk = "forge";m.tour.sub = 6;m.V.shop = "forge";m.V.forge_tab = "upgrade";m.V.enhancement.record = {"rod": 0, "old": 0, "next": 0, "success": false, "protected": false};m.V.enhancement.phase = "result"
	for i in 3: await process_frame
	check(m.tour.line == "", "강화 결과 위에 남은 말: " + m.tour.line)
	m.V.enhancement.phase = "";for i in 3: await process_frame
	check(m.tour.line.begins_with("강화를 해 봤어"), "강화를 마친 뒤의 말: " + m.tour.line)
	m.V.open_shop(m, "pet");m.tour.walk = "pet";m.tour.sub = 5;m.V.hut.tab = "gacha";m.V.hut._start_slot("d_chick")
	for i in 3: await process_frame
	check(m.tour.line == "", "뽑기 연출 위에 남은 말: " + m.tour.line)
	m.V._close_hut(m);m.tour.walk = "alch";m.tour.sub = 7;m.expedition.open(m, "alchemy")
	for i in 3: await process_frame
	check(m.tour.line == "", "연성 결과 위에 남은 말: " + m.tour.line)
	m.expedition.opened = "";m.tour.walk = "";m.tour.sub = -1
	# 말풍선은 세 줄까지다. 넘치면 뒤가 잘리므로 안내 글을 모두 재 본다
	var re := RegEx.new();re.compile("\"((?:[^\"\\\\]|\\\\.)*)\"")
	for hit in re.search_all(FileAccess.get_file_as_string("res://addons/reservoir/tutorial_tour.gd")):
		var t: String = hit.get_string(1).c_unescape()
		if t.length() < 12 or t.begins_with("res://"): continue
		check(m._ui_wrap(t.replace("%s", "가나다").replace("%d", "10"), 12, 172, 99).count("\n") < 3, "안내 글이 말풍선에서 잘림: " + t)
	print("TUTORIAL_TOUR_VERIFY failures=", failures)
	quit(1 if failures else 0)
