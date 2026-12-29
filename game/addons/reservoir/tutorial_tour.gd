extends RefCounted
# 첫 플레이 튜토리얼(v2.35, 5장): 첫 낚시 → 마을 구경 → 물고기 팔기 → 낚시 상점 → 도감.
# 컷신이 끝나면 바로 호숫가에서 시작해 1분 안에 첫 물고기를 낚는다. 말은 짧게, 직접 해 보는 순서로 둔다.
# 흰 고양이가 말풍선으로 안내하고, 눌러야 할 곳만 조여 드는 구멍으로 비춘다. 진행은 TUT.tour(0~4, DONE)에 저장된다. 끝나거나 건너뛰면 우편 선물(TUT.tour_mail).
const DONE := 99
const STEPS := 5
const CHAPTERS := ["첫 낚시", "마을 구경", "물고기 팔기", "낚시 상점", "도감"]
const SWEEP := [[1, "어시장", "잡은 물고기를 팔아요"], [2, "낚시 상점", "장비와 미끼를 사요"], [3, "대장간", "낚싯대를 강화해요"], [4, "수족관", "쉬는 동안 비늘을 벌어요"], [7, "펫 오두막", "함께 다닐 친구를 만나요"]]
const SWEEP_SECONDS := 1.7
const NAVY := Color("101b36")
const GOLD := Color("e8b54a")
const CREAM := Color("fff2d2")
# 말 속에서 금색으로 짚어 줄 낱말
const KEYWORDS := ["낚시 상점", "어시장", "수족관", "대장간", "펫 오두막", "메뉴", "도감", "낚시터", "마을", "비늘조각", "비늘", "미끼", "찌", "장비 파츠", "모두 팔기", "보관통에 넣기", "가이드 책", "우편함", "몸짓 도감", "퀘스트", "탐험", "연성", "어혼", "병사", "강화", "진주", "합성", "포획 로봇", "각성", "노란 문", "물 어혼", "전기 어혼", "날치 검객", "떼", "감아"]
const PORTRAITS := {"idle": preload("res://art/tutorial/cat_idle.png"), "happy": preload("res://art/tutorial/cat_happy.png"), "wow": preload("res://art/tutorial/cat_wow.png")}
const PAW := preload("res://art/tutorial/paw.png")   # PixelLab 고양이 앞발(아래를 가리킴)
const POP_COLORS := [Color("ffd166"), Color("ff8fab"), Color("8be0c8"), Color("9fd3ff"), Color("ffffff")]
const BUILD_UP := 2      # village.gd BUILD 낚시 상점
const BUILD_WORK := 1    # village.gd BUILD 어시장
const BAIT_GIFT := 3
var target := Rect2()        # 지금 눌러야 할 곳(없으면 자유롭게 조작)
var sub := -1                # 낚시 상점 설명 순서(-1이면 아직 정하지 않음)
var explain := false         # 설명 쪽: 앞발 없이 밝게만 보여 주고, "다음"을 눌러야 넘어간다
var point := Rect2()         # 앞발이 가리킬 칸(없으면 target). 설명 중인 칸과 다음에 누를 칸을 같이 밝힐 때 쓴다
var line := ""
var face := "idle"
var bounce_t := -9.0
var pop_t := -9.0
var pop_text := ""
var cam0 := 0.0
var gold0 := 0
var confirm := false
var finish_t := -1.0
var centered_work := false
var step_t := 0.0
var rects := {}
var overlay: Node2D
const BAND_H := 68.0
const CARD_SHOW := 1.9      # 잡은 카드가 다 펼쳐지는 데 걸리는 시간
var hole := Rect2()      # 조여 드는 구멍
var seen_line := ""
var line_t := 0.0
var near_y := -1.0            # 낚는 동안 찌·물고기를 따라다니는 말풍선의 높이
var real_t := -1.0            # 첫 실전이 시작된 때
var paint_t := 0.0
var blips := 0
var chap_t := -9.0
var sweep := -1.0
var end_t := -1.0         # 완료 카드를 보여 주기 시작한 때
const END_SECONDS := 7.0
var force := false        # 검사용: PC에서도 시작
var hint := ""             # 지금 보여 주는 중간 안내 키(강제 아님, 한 번만)
var hint_t := 0.0
var walk := ""              # 화면을 따라가며 짚어 주는 안내(WALKS)의 키
var tap_adv := false        # 이번 칸을 누르면 다음 단계로
var soft := false           # 강조만 하고 다른 곳 입력은 막지 않음
var gate_frame := -1
var gate_res := false
var walk_t := -1.0
var lv0 := -1
## 중간 안내(말풍선 한 번): [키, 문구, 대상]. 대상 = "mail"/"guide"/"menu"
const HINTS := {
	"mail": ["우편함에 완료 선물이 왔어! 눌러서 받아 봐.", "mail"],
	"moves": ["만난 몸짓은 메뉴 → 설정 → 몸짓 도감에서 다시 볼 수 있어.", "menu"],
	"guide": ["궁금한 건 가이드 책에 다 있어. 언제든 눌러 봐!", "guide"],
	"quest": ["퀘스트를 하나 깼네! 눌러서 보상을 받아 가.", "quest"],
	"spots": ["새 낚시터를 열 수 있어! 메뉴에서 낚시터로 가 봐.", "menu"],
	"robot": ["대장간에서 포획 로봇을 만들 수 있게 됐어! 물고기를 대신 잡아 줘.", "robot"],
	"awaken": ["3성 +3 병사는 각성할 수 있어! 메뉴 → 연성 → 병사에서 봐.", "menu"],
	"rooms": ["낚시터 맨 끝에 이상한 노란 문이 떠올랐어. 들어가 볼래?", "menu"],
	"bundle": ["박물관 번들에 넣을 물고기를 잡았네! 메인 번들을 채우면 다음 낚시터를 열 수 있어.", "museum"],
	"twist": ["아까 정말 놀랐지? 뜻밖의 순간은 가이드 책에 하나씩 모여.", "guide"],
}
## 순서대로 조건이 되면 하나씩. 아래 WALKS에 있는 것은 실제 화면을 따라가며 짚어 주는 안내(누르는 건 막지 않고 단계가 따라간다)
const HINT_ORDER := ["mail", "quest", "bundle", "twist", "moves", "spots", "robot", "awaken", "rooms", "aqua", "forge", "alch", "explore", "soldier_up", "merge", "pet", "guide"]
const WALKS := ["aqua", "forge", "alch", "explore", "soldier_up", "merge", "pet"]
## 건물 안내: [건물 번호, 건물 앞에서 가리킬 말]. 안에서의 단계는 _forge_steps/_aqua_steps/_pet_steps
const BLD_WALKS := {
	"aqua": [4, "수족관에 물고기를 넣어 볼까? 눌러 봐!"],
	"forge": [3, "비늘이 모였네! 대장간을 눌러 봐."],
	"pet": [7, "진주가 모였어! 펫 오두막을 눌러 봐."],
}

func active(m) -> bool:
	return int(m.TUT.get("tour", DONE)) < DONE

func step(m) -> int:
	return int(m.TUT.get("tour", DONE))

## 저장을 읽은 뒤 한 번: 새 플레이어는 0단계부터, 기존 플레이어는 완료 처리하고 우편 선물만 준다.
func setup(m) -> void:
	# 컷신과 같이 폰에서만 시작한다. PC 실행·검사 장면은 새 저장이어도 끼어들지 않는다(보려면 --tour)
	var enabled: bool = OS.has_feature("mobile") or "--tour" in OS.get_cmdline_user_args() or force
	if not m.TUT.has("tour") and enabled:
		m.TUT.tour = 0 if m.intro_new_player else DONE;m.TUT.tour_v = 2
		if not m.intro_new_player: m.TUT.tour_mail = true
		m._save_tut()
	elif active(m) and int(m.TUT.get("tour_v", 1)) < 2:      # 옛 순서로 하다 만 저장: 한 일은 건너뛴다
		m.TUT.tour = 3 if m.TUT.get("tour_sold", false) else (1 if m.TUT.get("tour_caught", false) else 0);m.TUT.tour_v = 2;m._save_tut()
	m.mailbox.tour_mail = bool(m.TUT.get("tour_mail", false))

## 타이틀에서 시작을 누르면 갈 곳: 첫 낚시를 아직 안 했으면 바로 호숫가
func home(m) -> String: return "fish" if active(m) and step(m) == 0 and not m.TUT.get("tour_caught", false) else "village"

func _go(m, i: int) -> void:
	m.TUT.tour = i;m._save_tut();step_t = m.ui_clock;sub = -1;sweep = -1.0;chap_t = -9.0
	if i == 2: gold0 = m.gold

func _finish(m) -> void:
	m.TUT.tour = DONE;m.TUT.tour_mail = true;m._save_tut()
	m.mailbox.tour_mail = true;target = Rect2();line = "";confirm = false;end_t = m.ui_clock;m.audio_feedback.sound(m, "record", -5.0, 1.0)

func _pop(m, text: String) -> void:
	pop_t = m.ui_clock;pop_text = text;face = "happy"
	m.audio_feedback.sound(m, "catch", -6.0, 1.2)

func _card(m) -> bool: return m.scene == "fish" and m.S.get("phase", "") == "result" and m.S.get("ok", false)

func _blocked(m) -> bool:
	# 제목 화면·장면 전환·컷신 중에는 기다린다
	return m.title_open or m.title_screen.leaving or not m.trans.is_empty() or is_instance_valid(m.intro)

## 화면 좌표의 건물 칸(마을 지도 → 화면)
func _row(v, key: String) -> Rect2:
	for row in v.rects.get("rows", []):
		if row[1] == key: return row[0]
	return Rect2()

func _building(m, i: int) -> Rect2:
	var v = m.V;var b: Array = v.BUILD[i]
	var h: float = m.get_viewport_rect().size.y
	var o: Vector2 = v.map_origin(m, h);var anchor := Vector2(135, v.map_y)
	var p0: Vector2 = (b[2].position + o - anchor) * v.zoom + anchor
	return Rect2(p0, b[2].size * v.zoom)

func _center_on(m, i: int) -> void:
	var v = m.V;var b: Array = v.BUILD[i]
	v.camera_x = b[2].get_center().x - 135.0;v.clamp_camera(m);v.velocity = 0

func _menu_item(m, i: int) -> Rect2:
	if not m.menu_open: return m.ui_rects.get("menu", Rect2())
	var items: Array = m.ui_rects.get("m_items", [])
	return items[i] if i < items.size() else Rect2()

func update(m, _dt: float) -> void:
	target = Rect2();point = Rect2();explain = false;tap_adv = false;soft = false
	if not active(m):
		if finish_t > 0 and m.ui_clock - finish_t > 2.0: finish_t = -1.0
		if walk != "": _walk_update(m)
		else: _update_hint(m)
		return
	if _blocked(m): line = "";return
	if m.ui_clock - pop_t > 1.4: face = "idle"
	var v = m.V
	if chap_t < 0.0 and not m.lesson_open: chap_t = m.ui_clock
	match step(m):
		0: _step_fish(m)
		1: _step_village(m, v)
		2: _step_sell(m, v)
		3: _step_shop(m, v)
		4:   # 도감 열어 보기
			if m.personal_dex.opened:
				if finish_t < 0.0: finish_t = m.ui_clock;_pop(m, "도감 등록!")
				line = "방금 잡은 물고기가 도감에 올라갔어!\n하나씩 채워 보자."
				if m.ui_clock - finish_t > 2.6: m.personal_dex.shut(m);_finish(m)
				return
			if m.scene != "village": line = "마을로 돌아가자!";target = _menu_item(m, 0);return
			if v.shop != "": line = "가게를 닫고 나가자.";target = v.rects.get("close", Rect2());return
			line = "잡은 물고기는 도감에 모여.\n메뉴에서 열어 보자!" if not m.menu_open else "도감을 눌러!"
			target = _menu_item(m, 2)

## 1장. 던지기 → 챔질 → 겨루기 → 챙기기
func _step_fish(m) -> void:
	if m.scene == "spots": line = "첫 번째 낚시터로 들어가자!";target = m.spots.rects.get("enter", Rect2());return
	if m.scene != "fish":
		if m.V.shop != "": target = m.V.rects.get("close", Rect2());line = "가게를 닫고 낚시터로 가자.";return
		line = "메뉴를 열어 낚시터로 가 보자!" if not m.menu_open else "낚시터를 눌러!";target = _menu_item(m, 0);return
	if m.lesson_open: return
	match m.S.phase:
		"idle":
			if m.TUT.get("tour_caught", false): _go(m, 1);return
			if sub < 0: sub = 0
			if sub == 0: _say("안녕! 난 호숫가 고양이야.\n낚시는 내가 알려 줄게!", Rect2());face = "happy"
			else: line = "화면을 아무 데나 톡 눌러서\n낚싯대를 던져 봐!"
		"cast", "wait": line = "찌를 잘 봐. 쏙 들어가면\n바로 눌러!"
		"hook": line = "별이 가운데 왔을 때\n한 번 더 눌러!"
		"fight":
			if not m.S.get("tut", false):      # 실전에서는 잠깐만 말하고 비켜 준다(물고기 옆 글자가 이어서 알려 준다)
				if real_t < 0.0: real_t = m.ui_clock
				if m.ui_clock - real_t < 3.5: line = "이제 실전이야! 글자를 보면서\n끝까지 감아 올려 보자!";face = "happy" if m.S.dist > 60 else "idle"
				return
			real_t = -1.0
			line = {"swim": "꾹 눌러서 감아! 게이지가\n빨개지면 잠깐 놓아 줘.", "tell": "몸을 움츠리면 곧 튀어 나가!\n바로 손을 떼.", "run": "떼고 버텨! 지금 감으면\n줄이 끊어져.", "rest": "지쳤다! 지금이야,\n꾹 눌러 감아!"}.get(m.S.beh, "");face = "wow" if m.S.beh in ["tell", "run"] else "idle"
		"fail": line = "괜찮아, 누구나 놓쳐.\n다시 던져 보자!";face = "wow"
		"catch": line = ""      # 길이를 재는 동안은 비켜 준다
		"result":
			if not m.S.get("ok", false): return
			if not m.TUT.get("tour_caught", false): m.TUT.tour_caught = true;m._save_tut();_pop(m, "첫 낚시 성공!")
			line = ""
			if m.result_t < CARD_SHOW: return      # 첫 카드가 다 펼쳐진 다음에 말한다
			line = "해냈다! 여기를 눌러\n챙겨 가자.";target = m.ui_rects.get("keep", Rect2())

## 2장. 카메라가 건물을 차례로 훑으며 이름을 알려 준다
func _step_village(m, v) -> void:
	if m.scene == "spots": line = "마을로 가자!";target = m.spots.rects.get("back", m.spots.rects.get("village", Rect2()));return
	if m.scene != "village":
		line = "이제 마을로 가서 팔아 보자." if not m.menu_open else "마을을 눌러!"
		target = _menu_item(m, 0) if m.S.phase in ["idle", "result"] else Rect2();return
	if v.shop != "": target = v.rects.get("close", Rect2());line = "먼저 마을부터 둘러보자.";return
	if sub < 0: sub = 0
	if sub == 0: _say("여기가 낚시월드 마을이야!\n어떤 곳이 있는지 보여 줄게.", Rect2());sweep = -1.0;cam0 = v.camera_x;return
	if sub > SWEEP.size(): _go(m, 2);return
	if sweep < 0.0: sweep = m.ui_clock;cam0 = v.camera_x
	var t: float = (m.ui_clock - sweep) / SWEEP_SECONDS;var to: float = v.BUILD[SWEEP[sub - 1][0]][2].get_center().x - 135.0
	v.camera_x = lerpf(cam0, to, smoothstep(0.0, 1.0, minf(1.0, t * 2.2)));v.clamp_camera(m);v.velocity = 0
	if t >= 1.0: sub += 1;sweep = -1.0;m.audio_feedback.sound(m, "click", -14.0, 1.2 + 0.08 * sub)

## 3장. 어시장에서 모두 팔기
func _step_sell(m, v) -> void:
	if m.scene != "village": line = "마을로 돌아가서 팔아 보자." if not m.menu_open else "마을을 눌러!";target = _menu_item(m, 0);return
	if m.gold > gold0 or m.bag.is_empty():
		if not m.TUT.get("tour_sold", false): m.TUT.tour_sold = true;m._save_tut();_pop(m, "첫 비늘을 벌었다!")
		if v.shop == "": _go(m, 3);return
		line = "비늘로 장비를 사고 낚싯대도\n강화할 수 있어. 가게를 닫자!";target = v.rects.get("close", Rect2());return
	if not v.commerce.pending.is_empty(): line = "확인을 누르면 팔려!";return
	if v.shop == "work": line = "'모두 팔기'를 눌러!";target = _row(v, "sellall");return
	if v.shop != "": target = v.rects.get("close", Rect2());line = "여긴 아니야. 어시장으로 가자.";return
	if not centered_work: centered_work = true;_center_on(m, BUILD_WORK)
	line = "어시장에 물고기를 팔면\n비늘을 받아. 들어가 보자!";target = _building(m, BUILD_WORK)

## 4장. 파츠 한 마디, 미끼 선물
func _step_shop(m, v) -> void:
	if m.scene != "village": line = "마을로 가자!";target = _menu_item(m, 0);return
	if v.shop == "":
		if sub >= 2 or m.TUT.get("tour_bait", false): _go(m, 4);return
		if sub < 0: _center_on(m, BUILD_UP)
		sub = 0;line = "이번엔 낚시 상점이야.\n선물도 하나 줄게!";target = _building(m, BUILD_UP);return
	if v.shop != "up": target = v.rects.get("close", Rect2());line = "여긴 아니야. 닫고 낚시 상점으로 가자.";return
	if sub <= 0:
		if _need_tab(v, "sell", "장비 탭을 눌러 봐!"): return
		sub = 0;_say("★2부터는 장비 파츠가 필요해.\n찌부터 사면 돼!", _part_rect(v, 0))
	elif sub == 1:
		if _need_tab(v, "bait", "이제 미끼 탭을 눌러 봐!"): return
		if not m.TUT.get("tour_bait", false):
			m.bait += BAIT_GIFT;m.TUT.tour_bait = true;m._save_tut();m._save_game();_pop(m, "미끼 %d개 선물!" % BAIT_GIFT)
		_say("미끼를 쓰면 입질이 빨라져.\n낚시할 때 저절로 쓰여!", v.rects.get("baitcell:0", Rect2()))
	else: line = "좋아! 가게를 닫고 나가자.";target = v.rects.get("close", Rect2())

func _part_rect(v, slot: int) -> Rect2: return v.rects.get("part:%d" % slot, Rect2())
func _need_tab(v, key: String, ask: String) -> bool:
	if v.tab == key: return false
	line = ask;target = _row(v, "tab:" + key)
	return true

## ───────── 화면을 따라가는 안내(walk) ─────────
## 한 단계 = 지금 화면 상태를 보고 line/target을 정한다. 설명 쪽(explain)은 "다음"으로, 행동 쪽은 칸을 누르거나 상태가 바뀌면 넘어간다.
func _gate_press(m, pos: Vector2) -> bool:
	var f: int = Engine.get_process_frames()
	if gate_frame == f: return gate_res   # 같은 누름이 gate와 press에서 두 번 오더라도 한 번만 처리
	gate_frame = f;gate_res = _gate_calc(m, pos)
	return gate_res

func _gate_calc(m, pos: Vector2) -> bool:
	if rects.get("skip", Rect2()).grow(4).has_point(pos): _walk_end(m);m.audio_feedback.sound(m, "click", -8.0);return true
	if explain:
		if not _typed(m): line_t = -9.0;return true
		sub += 1;face = "idle";m.audio_feedback.sound(m, "click", -8.0, 1.3)   # 설명 쪽은 어디를 눌러도 다음으로
		return true
	if soft or target.size == Vector2.ZERO: return false
	if target.grow(4).has_point(pos):
		if tap_adv: sub += 1
		return false
	bounce_t = m.ui_clock;m.audio_feedback.sound(m, "click", -12.0, 0.8)
	return true

## 창이 먼저 입력을 가져가는 화면(병사 배치 등)에서도 막고 단계가 넘어가도록, main이 맨 앞에서 부른다.
func gate(m, e: InputEvent) -> bool:
	if walk == "" or _blocked(m) or not (e is InputEventMouseButton) or e.button_index != MOUSE_BUTTON_LEFT: return false
	if e.pressed: return _gate_press(m, e.position - Vector2(m.ox, 0))
	return gate_res

func _walk_end(m) -> void:
	_mark_seen(m, walk);walk = "";sub = 0;walk_t = -1.0;lv0 = -1

func _say(txt: String, rect: Rect2) -> void:
	line = txt;target = rect;explain = true

func _do(txt: String, rect: Rect2, tap: bool = true) -> void:
	line = txt;target = rect;tap_adv = tap

## 메뉴에서 화면을 열도록 안내(메뉴 → 해당 항목)
func _w_menu(m, key: String, label: String) -> void:
	var idx := -1
	for i in m.MENU.size():
		if m.MENU[i][0] == key: idx = i
	if not m.menu_open: line = "메뉴를 열어서 %s을 눌러 봐!" % label;target = m.ui_rects.get("menu", Rect2())
	else: line = "%s을 눌러!" % label;target = _menu_item(m, idx)

## 마무리: 화면을 닫고 마을로 돌아오면 가이드 책을 가리킨다(누름은 막지 않음).
func _walk_outro(m, txt: String) -> void:
	if m.scene != "village" or m.V.shop != "" or m.expedition.opened != "" or m.menu_open or m.guide.opened: line = "";return   # 할 일은 끝났으니 창을 보는 동안 지난 말은 거둔다
	if walk_t < 0.0: walk_t = m.ui_clock;face = "happy"
	line = txt;target = m.guide.button;soft = true
	if m.ui_clock - walk_t > 7.0: _walk_end(m)

func _walk_update(m) -> void:
	if _blocked(m): return
	var ev = m.expedition
	if m.scene != "village" and ev.opened == "": line = "";return   # 낚시터 등에 가 있으면 잠깐 멈춤
	match walk:
		"alch": _walk_alch(m, ev)
		"explore": _walk_explore(m, ev)
		"soldier_up": _walk_up(m, ev)
		"merge": _walk_merge(m, ev)
		_: _walk_building(m)

const FLYING := 5   # 튜토리얼 병사: 날치 검객(물+전기)

## 튜토리얼 재료: 날치 검객에 필요한 어혼이 모자라면 모자란 만큼만 한 번 채워 준다
func _alch_gift(m, d) -> void:
	if m.TUT.get("alch_gift", false): return
	var e: Array = d.catalog.soldiers[FLYING].elements
	var need := [0, 0, 0, 0, 0];need[int(e[0])] += 1;need[int(e[1])] += 1
	var given := false
	for i in 5:
		if int(d.souls[i]) < need[i]: d.souls[i] = need[i];given = true
	m.TUT.alch_gift = true;m._save_tut()
	if given: m._save_game();m.show_toast("고양이가 날치 검객 재료 어혼을 줬어요!", Color("ffd166"));face = "happy"

## 강화 튜토리얼 재료: 튜토리얼 병사의 +1 강화에 모자란 어혼·비늘을 한 번 채워 준다
func _up_target(d) -> Dictionary:
	var first := {}
	for su in d.soldiers:
		if int(su.get("level", 0)) >= 3: continue
		if int(su.id) == FLYING: return su
		if first.is_empty(): first = su
	return first

func _up_gift(m, d) -> void:
	if m.TUT.get("up_gift", false): return
	var u: Dictionary = _up_target(d)
	if u.is_empty(): return
	var c: Dictionary = d.training_cost(int(u.uid))
	if c.is_empty(): return
	var el := int(c.element)
	if int(d.souls[el]) < int(c.souls): d.souls[el] = int(c.souls)
	if m.gold < int(c.gold): m.gold = int(c.gold)
	m.TUT.up_gift = true;m._save_tut();m._save_game()
	m.show_toast("고양이가 %s 어혼 %d개와 %d비늘을 줬어요!" % [d.ELEMENTS[el], int(c.souls), int(c.gold)], Color("ffd166"));face = "happy"

func _walk_alch(m, ev) -> void:
	var R: Dictionary = ev.rects;var d = ev.data
	if sub >= 7: _walk_outro(m, "병사가 나왔어! 더 궁금한 건\n가이드 책을 읽어 봐.");return
	if not d.soldiers.is_empty(): sub = 7;_walk_outro(m, "병사가 나왔어! 더 궁금한 건\n가이드 책을 읽어 봐.");return   # 이미 병사가 있으면(연성을 마친 뒤 결과를 받았어도) 끝낸다
	if ev.opened != "alchemy": sub = 0;_w_menu(m, "alchemy", "연성");return
	if sub == 0: sub = 1
	if ev.tab != 0: _do("어혼 연성 탭을 눌러 봐!", R.get("tab:0", Rect2()), false);return
	_alch_gift(m, d)
	var fe: Array = d.catalog.soldiers[FLYING].elements
	if not d.pending.is_empty() or ev.effect_kind != "": sub = 7;return
	match sub:
		1: _say("여긴 연성 화면이야!\n어혼 두 개를 합쳐서 병사를 만들어.", R.get("tab:0", Rect2()))
		2: _say("위에 떠 있는 두 자리가 재료 자리야.\n여기에 어혼 두 개가 들어가.", R.get("pair:0", Rect2()).merge(R.get("pair:1", Rect2())))
		3: _do("날치 검객을 만들어 보자!\n물 어혼을 첫 번째 재료로 골라 봐!", R.get("element:%d" % int(fe[0]), Rect2()))
		4: _do("이번엔 전기 어혼을 두 번째 재료로 골라!", R.get("element:%d" % int(fe[1]), Rect2()))
		5: _say("물과 전기를 섞으면 날치 검객!\n?는 처음 만드는 병사야.", R.get("preview", Rect2()))
		_: _do("이제 연성하기를 눌러서\n병사를 만들어 봐!", R.get("craft", Rect2()), false)

func _walk_explore(m, ev) -> void:
	var R: Dictionary = ev.rects;var d = ev.data
	if sub >= 8: _walk_outro(m, "탐험을 보냈어! 더 궁금한 건\n가이드 책을 읽어 봐.");return
	if d.active() and sub < 8: sub = 8;return
	if ev.opened != "explore":
		sub = 0;_w_menu(m, "explore", "탐험");return
	if sub == 0: sub = 1
	if sub == 1: _say("여긴 탐험 화면이야! 병사 3마리를\n보내서 보상을 받아 와.", R.get("explore_tab:0", Rect2()));return
	if sub == 2:
		if ev.explore_tab == 1: sub = 3;return
		_do("먼저 병사 배치 탭을 눌러 봐!\n탐험은 병사 3마리가 있어야 가.", R.get("explore_tab:1", Rect2()), false);return
	if sub == 3:
		_say("위쪽 세 칸이 편성 자리야.\n왼쪽부터 뒤·중간·앞! 3칸을 모두 채워야 해.", R.get("slot:0", Rect2()).merge(R.get("slot:1", Rect2())).merge(R.get("slot:2", Rect2())));return
	if sub == 4:
		if d.team.size() >= 3 and ev.formation_uid < 0: sub = 5;return
		if ev.explore_tab != 1: sub = 2;return
		if ev.formation_uid >= 0:
			_do("배치 버튼을 눌러서 이 병사를\n출전시켜!", ev.formation_ui.modal_rects.get("confirm", Rect2()), false);return
		var pick := Rect2()
		for k in R:
			if str(k).begins_with("formation_unit:") and not (int(str(k).get_slice(":", 1)) in d.team): pick = R[k];break
		_do("아래 보유 병사를 눌러서 배치해 봐!\n(출전 %d/3)" % d.team.size(), pick, false);return
	if sub == 5:
		if ev.explore_tab != 0: _do("이제 탐사 노선 탭을 눌러 봐!", R.get("explore_tab:0", Rect2()), false);return
		sub = 6
	if sub == 6: _say("갈 노선을 골라. 처음엔 1번만\n열려 있어. 이 방으로 가자!", R.get("round:1", Rect2()));return
	_do("탐험 보내기를 눌러! 탐험 중에도\n낚시는 계속할 수 있어.", R.get("start", Rect2()), false)

func _walk_up(m, ev) -> void:
	var R: Dictionary = ev.rects;var d = ev.data
	if sub >= 9: _walk_outro(m, "강화 끝! 더 궁금한 건\n가이드 책을 읽어 봐.");return
	if ev.opened not in ["alchemy", "management", "training"]:
		sub = 0;_w_menu(m, "alchemy", "연성");return
	if sub == 0: sub = 1
	_up_gift(m, d)
	if ev.opened == "alchemy":
		if ev.tab != 2: _do("병사 탭을 눌러 봐!\n가진 병사를 볼 수 있어.", R.get("tab:2", Rect2()), false);return
		var pick := Rect2()
		var tu: Dictionary = _up_target(d)
		if not tu.is_empty() and R.has("select:%d" % int(tu.uid)): pick = R["select:%d" % int(tu.uid)]
		_do("강화할 병사를 눌러 봐!", pick, false);return
	if ev.opened == "management":
		_do("강화 버튼을 눌러!\n비늘과 같은 속성 어혼이 들어가.", R.get("upgrade:%d" % int(ev.management.uid), Rect2()), false);return
	var u: Dictionary = d.unit(ev.training_uid)
	if lv0 < 0: lv0 = int(u.get("level", 0))
	if int(u.get("level", 0)) > lv0: sub = 9;lv0 = -1;return
	if sub == 1: _say("현재 능력치와 강화 뒤 능력치,\n드는 비용을 확인해!", R.get("train", Rect2()))
	elif sub == 2: _say("강화는 +3까지 할 수 있어.\n+3이 되면 병사 합성도 할 수 있지!", R.get("train", Rect2()))
	else: _do("강화하기를 눌러 봐!", R.get("train", Rect2()), false)

func _walk_merge(m, ev) -> void:
	var R: Dictionary = ev.rects;var d = ev.data
	if sub >= 9: _walk_outro(m, "합성 안내는 여기까지!\n더 궁금한 건 가이드 책을 읽어 봐.");return
	if ev.opened == "merge_confirm":
		sub = 8;line = "재료 병사는 사라져. 소모되는 재료를 보고\n합성하거나 취소해!";soft = true;return
	if sub == 8: sub = 9;return
	if ev.opened != "alchemy":
		sub = 0;_w_menu(m, "alchemy", "연성");return
	if sub == 0: sub = 1
	if ev.tab != 1: _do("병사 합성 탭을 눌러 봐!", R.get("tab:1", Rect2()), false);return
	match sub:
		1: _say("같은 별이고 둘 다 +3인 병사 둘을\n합치면 더 높은 별 병사가 돼!", R.get("tab:1", Rect2()))
		2:
			var picks: Array = _merge_pair(d)
			var left: Array = ev.selected
			var pick := Rect2()
			for uid in picks:
				if not (int(uid) in left) and R.has("select:%d" % int(uid)): pick = R["select:%d" % int(uid)];break
			if left.size() >= 2: sub = 3;return
			_do("합성할 병사를 눌러 골라 봐! (%d/2)" % left.size(), pick, false)
		_: _do("합성 결과와 소모 재료를 확인해 봐.\n안 하고 싶으면 취소해도 돼!", R.get("merge_review", Rect2()), false)

func _merge_pair(d) -> Array:
	for i in d.soldiers.size():
		var a = d.soldiers[i]
		if int(a.level) < 3 or int(a.star) >= 3 or bool(a.locked): continue
		for j in range(i + 1, d.soldiers.size()):
			var b = d.soldiers[j]
			if int(b.star) == int(a.star) and int(b.level) >= 3 and not bool(b.locked): return [int(a.uid), int(b.uid)]
	return []

## 건물 안내(수족관·대장간·펫 오두막): 건물을 누르게 하고 → 안에서 설명 쪽 → 닫으면 가이드 책
## 대장간: 강화 탭 → 단계·비용 → 실패 주의 → 강화하기(눌러 보기)
func _forge_steps(m, v) -> void:
	var pn: Rect2 = v.rects.get("panel", Rect2())
	if sub == 2:
		if v.forge_tab != "upgrade": _do("먼저 강화 탭을 눌러 봐!", _row(v, "forgetab:upgrade"), false);return
		sub = 3
	match sub:
		3: _say("낚싯대를 강화하면 줄이 덜 끊기고\n센 물고기도 잡기 쉬워져!", pn)
		4: _say("높은 단계는 실패하면 내려가!\n보호권이 있으면 막아 줘.", pn)
		5:
			var b: Rect2 = _row(v, "forge")
			if b.size == Vector2.ZERO: _say("비늘이 모자라면 낚시로 모아 와!\n모이면 강화하기를 눌러.", pn)
			else: _do("강화하기를 눌러 봐!", b, true)
		_:      # 두드리는 동안과 결과 화면에서는 말풍선을 내린다. "확인" 단추를 가리지 않게
			soft = true
			line = "" if v.enhancement.busy() else "강화를 해 봤어! 상점을 닫고 나가면\n가이드 책을 알려 줄게."

func _row_pre(v, prefix: String) -> Rect2:
	for row in v.rects.get("rows", []):
		if str(row[1]).begins_with(prefix): return row[0]
	return Rect2()

func _aqua_count(m) -> int:
	var n := 0
	for f in m.aqua: if f != null: n += 1
	return n

## 수족관: 설명 → 물고기 관리 → 보관통 탭 → 넣기(실제로 넣어 봄)
func _aqua_steps(m, v) -> void:
	var pn: Rect2 = v.rects.get("panel", Rect2())
	if sub == 2:
		if lv0 < 0: lv0 = _aqua_count(m)
		_say("수족관에 물고기를 넣어 두면\n쉬는 동안에도 비늘을 벌어 줘!", pn);return
	if sub >= 3 and _aqua_count(m) > lv0: sub = 9
	if sub >= 9: soft = true;line = "물고기를 넣었어! 상점을 닫고 나가면\n가이드 책을 알려 줄게.";return
	if not v.aqua_manage: _do("물고기 관리를 눌러 봐!", _row(v, "amanage"), false);return
	if not v.aquarium.list_bag: _do("보관통 · 넣기 탭을 눌러 봐!", _row(v, "alist_bag"), false);return
	var b: Rect2 = _row_pre(v, "put:")
	if b.size == Vector2.ZERO: _say("보관통에 넣을 물고기가 없어.\n낚시로 물고기를 잡아 와서 넣어 보자!", pn);return
	_do("넣고 싶은 물고기의 넣기를 눌러 봐!", b, false)

## 펫 오두막: 뽑기 탭 → 설명 → 1회 뽑기(진주가 있으면 눌러 보기)
func _pet_steps(m, v) -> void:
	var h = v.hut
	if h == null or not is_instance_valid(h): return
	if h._slot != null or not h._res.is_empty(): line = "";return   # 뽑기 연출·결과표 중에는 안내를 잠깐 내린다
	var R: Dictionary = h.rects
	if sub == 2:
		if h.tab != "gacha": _do("뽑기 탭을 눌러 봐!", R.get("tab:gacha", Rect2()), false);return
		sub = 3
	match sub:
		3: _say("진주 10개로 펫을 한 번 뽑을 수 있어!\n뽑은 펫은 진주를 캐 줘.", R.get("pull", Rect2()).merge(R.get("pull10", Rect2())))
		4: _say("무엇이 나오는지 궁금하면\n확률을 눌러 확인해 봐!", R.get("odds", Rect2()))
		5:
			if m.pearl >= 10:
				if lv0 < 0: lv0 = m.pearl
				_do("1번 뽑기를 눌러 봐!", R.get("pull", Rect2()), true)
			else: _say("진주가 모자라면 낚시와 펫으로 모아 와!", R.get("pull", Rect2()))
		_:
			soft = true
			if m.pearl < lv0: line = "펫이 바로 진주를 캐러 갔어!\n모인 진주는 내 펫 칸에서 받아 가."

func _walk_building(m) -> void:
	var v = m.V;var row: Array = BLD_WALKS.get(walk, [])
	if row.is_empty(): _walk_end(m);return
	var code: String = v.BUILD[row[0]][1]
	if sub >= 100: _walk_outro(m, "더 궁금한 건 가이드 책을 읽어 봐!");return
	if v.shop == "":
		if sub == 0: _center_on(m, row[0]);sub = 1
		if sub >= 2: sub = 100;return   # 설명을 보고 닫았다
		if m.menu_open or m.market_open or m.settings_open or m.mailbox.opened or m.guide.opened or m.pass_panel.opened or m.cash_shop.opened: return
		line = row[1];target = _building(m, row[0]);return
	if v.shop != code: return
	if sub < 2: sub = 2
	match walk:
		"forge": _forge_steps(m, v)
		"aqua": _aqua_steps(m, v)
		_: _pet_steps(m, v)

func _hint_ready(m, k: String) -> bool:
	var ex = m.expedition.data
	match k:
		"mail": return m.mailbox.tour_mail and not ("tutorial-reward-163" in m.testing_grants)
		"moves": return m.TUT.seen.size() >= 2
		"aqua": return m.bag.size() >= 3
		"forge": return m.gold >= m.V.enhancement.cost(m.forge_lv, m.rod_lv) and m.souls >= m.V.enhancement.soul_cost(m.rod_lv, m.forge_lv)
		"alch": return int(ex.souls.reduce(func(a, b): return a + int(b), 0)) >= 2 and ex.soldiers.is_empty()   # 연성 1회 = 어혼 2개
		"explore": return ex.soldiers.size() >= 3 and ex.completed.is_empty()   # 탐험은 병사 3마리가 있어야 출발
		"pet": return m.pearl >= 10 and m.pet_hut.get("e", []).is_empty()
		"soldier_up": return ex.soldiers.size() >= 3 and "explore" in m.TUT.get("hints", []) and not ex.active() and ex.soldiers.any(func(u): return int(u.level) < 3)
		"merge": return _can_merge(ex)
		"guide": return m.TUT.get("hints", []).size() >= 3
		"quest": return m.quest_panel.quests.claimable(m) > 0
		"spots":
			for n in range(1, 6):
				if not m.region_shop.is_unlocked(n): return n in m.progression.available_regions and m.region_shop.is_unlocked(n - 1) and m.progression.licensed(n) and m.gold >= int(m.region_shop.SPOTS.PRICES[n])
		"robot": return not m.capture_robot.owned and m.capture_robot.can_level(m, 1)
		"awaken": return ex.soldiers.any(func(u): return int(u.star) == 3 and int(u.get("level", 0)) == 3 and int(u.get("awaken", 0)) == 0)
		"rooms": return m.rooms.unlocked(m)
		"bundle": return range(6).any(func(a): return m.region_shop.is_unlocked(a) and not m.progression.bundle_done(a, 0) and not m.progression.donation_plan(m, a, 0).is_empty())
		"twist": return not m.TUT.get("twists", {}).is_empty()
	return false

func _can_merge(ex) -> bool:
	for i in ex.soldiers.size():
		var a = ex.soldiers[i]
		if int(a.level) < 3 or int(a.star) >= 3: continue
		for j in range(i + 1, ex.soldiers.size()):
			var b = ex.soldiers[j]
			if int(b.star) == int(a.star) and int(b.level) >= 3: return true
	return false

func _hint_target(m, what) -> Rect2:
	match what:
		"mail": return m.mailbox.button
		"guide": return m.guide.button
		"quest": return m.quest_panel.button
		"robot": return _building(m, 3)
		"museum": return _building(m, 6)
		"menu": return m.ui_rects.get("menu", Rect2())
	return Rect2()

## 마을에서 아무 창도 안 열렸을 때만, 조건이 된 안내를 하나씩 시작한다.
func _update_hint(m) -> void:
	if not m.TUT.has("tour"): return   # 튜토리얼을 시작하지 않은 실행(PC·검사)에는 안내도 없다
	var free_view: bool = m.scene == "village" and m.V.shop == "" and not m.menu_open and not m.market_open and not m.settings_open \
		and not m.mailbox.opened and not m.guide.opened and not m.personal_dex.opened and not m.pass_panel.opened and not m.cash_shop.opened and m.expedition.opened == "" and not _blocked(m)
	if hint != "":
		if not free_view or m.ui_clock - hint_t > 6.0: hint = ""
		return
	if not free_view or finish_t > 0 or (end_t > 0 and m.ui_clock - end_t < END_SECONDS): return
	var seen: Array = m.TUT.get("hints", [])
	for k in HINT_ORDER:
		if k in seen or not _hint_ready(m, k): continue
		if k in WALKS: walk = k;sub = 0;face = "idle";m.audio_feedback.sound(m, "click", -10.0, 1.4);return
		hint = k;hint_t = m.ui_clock;face = "happy" if k == "mail" else "idle"
		_mark_seen(m, k)
		var at: int = {"robot": 3, "museum": 6}.get(HINTS[k][1], -1)
		if at >= 0: _center_on(m, at)      # 가리킬 건물이 화면 밖이면 데려간다
		m.audio_feedback.sound(m, "click", -10.0, 1.4)
		return

func _mark_seen(m, k: String) -> void:
	var seen: Array = m.TUT.get("hints", [])
	if not k in seen: seen.append(k);m.TUT.hints = seen;m._save_tut()

func _paint_hint(m, h: float) -> void:
	var row: Array = HINTS.get(hint, [])
	if row.is_empty(): return
	var r: Rect2 = _hint_target(m, row[1])
	if r.size != Vector2.ZERO and Rect2(0, 0, 270, h).intersects(r):
		var c := Color(1, 0.88, 0.45, 0.55 + 0.45 * sin(m.ui_clock * 6.0))
		var o := r.grow(3)
		m._ui_rect(Rect2(o.position, Vector2(o.size.x, 2)), c);m._ui_rect(Rect2(o.position.x, o.end.y - 2, o.size.x, 2), c)
		m._ui_rect(Rect2(o.position, Vector2(2, o.size.y)), c);m._ui_rect(Rect2(o.end.x - 2, o.position.y, 2, o.size.y), c)
	line = row[0];target = r
	_bubble(m, h)
	line = "";target = Rect2()

## 누른 곳이 지금 단계에서 허용되는지. true면 게임은 그 입력을 무시한다.
func intercept(m, p: Vector2) -> bool:
	if end_t > 0 and m.ui_clock - end_t < END_SECONDS:
		if m.ui_clock - end_t > 0.8: end_t = -9.0;m.audio_feedback.sound(m, "click", -8.0)
		return true
	if hint != "": hint = ""   # 한 줄 안내는 아무 곳이나 누르면 닫히고, 누른 입력은 그대로 게임으로 간다
	if walk != "": return false if _blocked(m) else _gate_press(m, p)
	if not active(m) or _blocked(m): return false
	if confirm:
		if rects.get("yes", Rect2()).has_point(p): _finish(m);m.lesson_open = false;m.audio_feedback.sound(m, "click", -8.0)
		elif rects.get("no", Rect2()).has_point(p): confirm = false
		return true
	if rects.get("skip", Rect2()).grow(4).has_point(p): confirm = true;m.audio_feedback.sound(m, "click", -8.0);return true
	if step(m) == 1 and sub > 0 and m.scene == "village" and m.V.shop == "": sub += 1;sweep = -1.0;m.audio_feedback.sound(m, "click", -10.0, 1.3);return true      # 둘러보기는 눌러서 빨리 넘긴다
	if step(m) == 0 and sub < 0 and m.scene == "fish" and m.S.get("phase", "") == "idle" and not m.TUT.get("tour_caught", false): return true      # 첫인사보다 먼저 던져지지 않게
	if explain:
		if not _typed(m): line_t = -9.0      # 글자가 다 나오기 전이면 먼저 다 보여 준다
		else: sub += 1;face = "idle";m.audio_feedback.sound(m, "click", -8.0, 1.3)
		return true
	if step(m) == 0 and _card(m) and m.result_t < CARD_SHOW:      # 펼쳐지는 동안 누르면 놓아주지 않고 다 펼쳐 준다
		if m.result_t > 0.4: m.result_t = CARD_SHOW
		return true
	if m.lesson_open or target.size == Vector2.ZERO: return false
	if target.grow(4).has_point(p): return false
	bounce_t = m.ui_clock;m.audio_feedback.sound(m, "click", -12.0, 0.8)
	return true

## 화면 위 덮개(어둡게·밝은 구멍·반짝 테두리·손가락·고양이 말풍선·진행 점·건너뛰기·팡). 글자까지 덮도록 별도 층에 그린다.
func draw(m, h: float) -> void:
	if overlay == null and m.text_layer != null:
		overlay = Node2D.new();overlay.set_script(load("res://text_layer.gd"));overlay.z_index = 50
		m.text_layer.get_parent().add_child(overlay)   # 글자 층 위(형제로 뒤에 붙임)
	if overlay == null: return
	overlay.position.x = m.ox
	var saved_cmd: Array = m.ui_commands;var saved_txt: Array = m.text_items
	m.ui_commands = [];m.text_items = []
	rects.skip = Rect2();rects.next = Rect2()
	if (active(m) or walk != "") and not _blocked(m) and not m.lesson_open: _paint(m, h)
	elif hint != "": _paint_hint(m, h)
	elif end_t > 0 and m.ui_clock - end_t < END_SECONDS and not _blocked(m): _paint_end(m, h)
	else: seen_line = ""
	if active(m) and not _blocked(m) and not m.lesson_open: _paint_chapter(m, h)
	if m.ui_clock - pop_t < 1.4: _paint_pop(m, h)
	paint_t = m.ui_clock
	overlay.commands = m.ui_commands;overlay.items = m.text_items;overlay.queue_redraw()
	m.ui_commands = saved_cmd;m.text_items = saved_txt

func _pace(m) -> float: return 95.0 if m.S.get("phase", "") == "fight" else 40.0      # 겨루는 중에는 말이 빨라야 한다
func _typed(m) -> bool: return (m.ui_clock - line_t) * _pace(m) >= line.length()

func _paint(m, h: float) -> void:
	var t: float = m.ui_clock;var x0: float = -m.ox;var w: float = m.VW + 2 * m.ox;var dt: float = clampf(t - paint_t, 0.0, 0.1)
	if target.size != Vector2.ZERO:
		var want := target.grow(3)
		if hole.size == Vector2.ZERO: hole = Rect2(x0 - 30, -30, w + 60, h + 60)      # 화면 밖에서부터 조여 든다
		var k: float = 1.0 - exp( - dt * 10.0)
		hole = Rect2(hole.position.lerp(want.position, k), hole.size.lerp(want.size, k))
		if hole.position.distance_to(want.position) + hole.size.distance_to(want.size) < 1.0: hole = want
		var r := Rect2(hole.position.round(), hole.size.round());var dim := Color(0.02, 0.03, 0.08, 0.66)
		m._ui_rect(Rect2(x0, 0, w, maxf(0.0, r.position.y)), dim);m._ui_rect(Rect2(x0, r.end.y, w, maxf(0.0, h - r.end.y)), dim)
		m._ui_rect(Rect2(x0, r.position.y, maxf(0.0, r.position.x - x0), r.size.y), dim);m._ui_rect(Rect2(r.end.x, r.position.y, maxf(0.0, x0 + w - r.end.x), r.size.y), dim)
		# 네 귀퉁이 꺾쇠가 숨 쉬듯 조였다 풀린다. 다른 곳을 누르면 크게 튄다
		var out: float = roundf(2.0 + 1.6 * sin(t * 5.0) + (5.0 if t - bounce_t < 0.18 else 0.0));var o := r.grow(out);var arm: float = minf(12.0, minf(r.size.x, r.size.y) * 0.5)
		for cx in [0, 1]:
			for cy in [0, 1]:
				var c := Vector2(o.end.x if cx else o.position.x, o.end.y if cy else o.position.y);var sx: float = -1.0 if cx else 1.0;var sy: float = -1.0 if cy else 1.0
				for pass_i in 2:
					var g: float = 1.0 - pass_i;var ink: Color = Color("3a2208") if pass_i == 0 else Color("ffd34e")
					m._ui_rect(Rect2(Vector2(minf(c.x, c.x + sx * arm), minf(c.y, c.y + sy * 3.0)), Vector2(arm, 3)).grow(g), ink);m._ui_rect(Rect2(Vector2(minf(c.x, c.x + sx * 3.0), minf(c.y, c.y + sy * arm)), Vector2(3, arm)).grow(g), ink)
		# 앞발은 칸의 오른쪽 위 모서리 바깥에서 비스듬히 찌른다(간판·글자를 가리지 않게). 화면 끝이면 뒤집는다
		var pr: Rect2 = point.grow(3) if point.size != Vector2.ZERO else r
		var fx: bool = pr.end.x > 236.0;var fy: bool = pr.position.y < m.top_y + 34
		var corner := Vector2(pr.position.x + 3 if fx else pr.end.x - 3, pr.end.y - 3 if fy else pr.position.y + 3);var dir := Vector2(-1.0 if fx else 1.0, 1.0 if fy else -1.0)
		var ph: float = fposmod(t, 1.4);var d: float = 5.0 + 2.5 * sin(t * 3.0)
		if ph > 1.1: d = lerpf(d, -1.0, sin((ph - 1.1) / 0.3 * PI))
		if ph > 1.2:
			var u: float = (ph - 1.2) / 0.2;var q: float = roundf(3 + 7 * u)
			for v in [Vector2(-q, 0), Vector2(q, 0), Vector2(0, -q), Vector2(0, q)]: m._ui_rect(Rect2((corner + v).round() - Vector2(1, 1), Vector2(2, 2)), Color(1, 0.95, 0.7, 0.85 * (1.0 - u)))
		if not explain and hole == want: _finger(m, corner + (dir * d).round(), fx, fy)
	else:
		hole = Rect2()
		if explain: m._ui_rect(Rect2(x0, 0, w, h), Color(0.02, 0.03, 0.08, 0.42))
		elif active(m) and step(m) == 0 and m.scene == "fish" and m.S.phase == "idle" and sub > 0:      # 던지기: 물 위를 톡 누르는 앞발
			var ph: float = fposmod(t, 1.2);var at := Vector2(170, roundf(h * 0.62));_finger(m, at + Vector2(6, -6) * (1.0 - smoothstep(0.7, 0.9, ph) + smoothstep(1.0, 1.2, ph)), false, false)
			if ph > 0.9:
				var q: float = roundf(4 + 40 * (ph - 0.9));for a in 12: m._ui_rect(Rect2((at + Vector2(cos(a * TAU / 12), sin(a * TAU / 12) * 0.6) * q).round(), Vector2(2, 2)), Color(1, 0.95, 0.7, 1.0 - (ph - 0.9) / 0.3))
	if active(m) and step(m) == 1 and sub >= 1 and sub <= SWEEP.size() and m.scene == "village" and m.V.shop == "": _paint_sweep(m, h);return
	if line != "": _bubble(m, h)
	else: rects.skip = Rect2();seen_line = ""
	if confirm: _confirm(m, h)

## 건물 이름표: 건물 위에 뚝 떨어져 붙는다
func _paint_sweep(m, h: float) -> void:
	var row: Array = SWEEP[sub - 1];var b: Rect2 = _building(m, row[0]);var t: float = m.ui_clock - sweep if sweep > 0.0 else 0.0
	for i in 2: m._ui_rect(Rect2(-m.ox, (0.0 if i == 0 else h - 46.0 * minf(1.0, t * 4.0 + sub)), m.VW + 2 * m.ox, 46.0 * minf(1.0, t * 4.0 + sub)), Color(0.02, 0.03, 0.08, 0.9))
	var drop: float = clampf((t - 0.35) / 0.22, 0.0, 1.0)
	if drop > 0.0:
		var y: float = clampf(b.position.y - 30, m.top_y + 60, h * 0.6) - 26.0 * (1.0 - drop) * (1.0 - drop);var wide: float = maxf(m._text_w(row[1], 14), m._text_w(row[2], 10)) + 24;var r := Rect2(roundf(clampf(b.get_center().x - wide * 0.5, 6, 264 - wide)), roundf(y - 40), wide, 40)
		_plate(m, r);m._text(row[1], Vector2(r.get_center().x, r.position.y + 17), 14, Color("ffd977"), true, wide, true);m._text(row[2], Vector2(r.get_center().x, r.position.y + 32), 10, CREAM, true, wide)
		for j in 6: m._ui_rect(Rect2(roundf(b.get_center().x) - 5 + j, r.end.y + 1 + j, 11 - j * 2, 1), GOLD)
	m._text("톡 누르면 다음", Vector2(135, h - m.bot_pad - 16), 10, Color(1, 1, 1, 0.75), true)

func _plate(m, r: Rect2) -> void:
	r = Rect2(r.position.round(), r.size.round())
	m._ui_rect(Rect2(r.position + Vector2(2, 3), r.size), Color(0, 0, 0, 0.4));m._ui_rect(r.grow(1), Color("060b1a"));m._ui_rect(r, GOLD);m._ui_rect(r.grow(-1), NAVY);m._ui_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 2)), Color("24386a"))
	for p in [r.position, Vector2(r.end.x - 4, r.position.y), Vector2(r.position.x, r.end.y - 4), r.end - Vector2(4, 4)]: m._ui_rect(Rect2(p, Vector2(4, 4)), GOLD);m._ui_rect(Rect2(p + Vector2(1, 1), Vector2(2, 2)), Color("fff3c4"))

## 장이 바뀔 때 가운데를 가로지르는 띠
func _paint_chapter(m, h: float) -> void:
	var t: float = m.ui_clock - chap_t
	if chap_t < 0.0 or t > 2.0: return
	var open: float = smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(1.7, 2.0, t));var tall: float = roundf(46.0 * open);var y: float = roundf(h * 0.30);var x0: float = -m.ox;var w: float = m.VW + 2 * m.ox
	if tall < 4: return
	m._ui_rect(Rect2(x0, y - tall * 0.5, w, tall), Color(NAVY, 0.94));m._ui_rect(Rect2(x0, y - tall * 0.5, w, 2), GOLD);m._ui_rect(Rect2(x0, y + tall * 0.5 - 2, w, 2), GOLD)
	if open < 0.9: return
	var slide: float = roundf(26.0 * pow(1.0 - clampf((t - 0.18) / 0.3, 0, 1), 3.0) - 5.0 * clampf(t - 0.5, 0, 2))
	m._text("%d장" % (step(m) + 1), Vector2(135 - slide, y - 6), 10, Color("ffd977"), true);m._text(CHAPTERS[step(m)], Vector2(135 + slide, y + 13), 16, CREAM, true, 220, true)

## 끝: 완료 도장과 선물
func _paint_end(m, h: float) -> void:
	var t: float = m.ui_clock - end_t;m._ui_rect(Rect2(-m.ox, 0, m.VW + 2 * m.ox, h), Color(0.02, 0.03, 0.08, 0.62 * minf(1.0, t * 4.0)))
	var r := Rect2(26, roundf(h * 0.5 - 98), 218, 176);var u: float = clampf(t / 0.22, 0.0, 1.0)
	if u < 1.0: _plate(m, Rect2(r.get_center() - r.size * u * 0.5, r.size * u));return
	_plate(m, r)
	m._ui_texture_rect(PORTRAITS.happy, Rect2(135 - 36, r.position.y - 44 + roundf(absf(sin(t * 4.0)) * -4.0), 72, 72))
	var stamp: float = clampf((t - 0.35) / 0.14, 0.0, 1.0)
	if stamp > 0.0: m._outline_text("튜토리얼 완료!", Vector2(135, r.position.y + 50), Color("ffd34e"), Color("3a2208"), lerpf(2.0, 1.25, stamp))
	m._text("이제 혼자서도 문제없겠다!", Vector2(135, r.position.y + 72), 12, CREAM, true, 200)
	var gifts := [["비늘", "+100"], ["진주", "+10"], ["비늘조각", "+3"]]
	for i in 3:
		if t < 0.7 + i * 0.18: continue
		var c := Rect2(r.position.x + 12 + i * 66, r.position.y + 88, 62, 36);m._ui_rect(c, GOLD);m._ui_rect(c.grow(-1), Color("1b2b56"));m._text(gifts[i][0], Vector2(c.get_center().x, c.position.y + 14), 10, Color("b9c8ee"), true);m._text(gifts[i][1], Vector2(c.get_center().x, c.position.y + 29), 12, Color("ffd977"), true)
	m._text("선물은 우편함에 넣어 뒀어요", Vector2(135, r.position.y + 142), 10, Color("b9c8ee"), true, 200)
	if t > 1.0: m._text("톡 누르면 시작", Vector2(135, r.end.y - 12), 10, Color(1, 0.92, 0.6, 0.6 + 0.4 * sin(t * 5.0)), true)
	for i in 34:      # 색종이
		var fall: float = fposmod(t * (0.28 + 0.06 * (i % 5)) + i * 0.137, 1.0);var p := Vector2(12 + fposmod(i * 47.3, 246) + sin(t * 2.0 + i) * 7.0, -8 + fall * (h * 0.75))
		var c: Color = POP_COLORS[i % POP_COLORS.size()];c.a = 1.0 - fall * fall;m._ui_rect(Rect2(p.round(), Vector2(3, 2) if int(t * 6.0 + i) % 2 else Vector2(2, 3)), c)

## 앞발 그림(↙로 찌름)의 발끝이 tip에 닿게 그린다. fx/fy면 좌우/상하로 뒤집는다
const PAW_TIP := Vector2(2, 23)
func _finger(m, tip: Vector2, fx: bool, fy: bool) -> void:
	var sz := PAW.get_size()
	var off := Vector2(sz.x - 1 - PAW_TIP.x if fx else PAW_TIP.x, sz.y - 1 - PAW_TIP.y if fy else PAW_TIP.y)
	var p := (tip - off).round()
	m._ui_texture_rect(PAW, Rect2(p.x + (sz.x if fx else 0.0), p.y + (sz.y if fy else 0.0), -sz.x if fx else sz.x, -sz.y if fy else sz.y))

func _band_top(m, h: float) -> bool:
	return target.size != Vector2.ZERO and target.grow(4).end.y > _band_y(m, h)

## 낚는 동안에는 찌·챔질 막대·물고기 바로 아래에 붙어 다닌다. 눈이 위아래로 오가지 않게
func _near_y(m, h: float) -> float:
	var sea: float = m.WATER + m.oy;var y: float = sea + 60.0
	if m.S.phase == "hook": y = sea + 112.0
	elif m.S.phase == "fight": y = maxf(m.S.get("fy", 0.0) + m.oy + 44.0, y)
	y = minf(y, maxf(m.uw_bot + m.oy + 69.0, h - 68.0 - m.bot_pad) - BAND_H - 6.0)      # 아래 장비 칸은 가리지 않는다
	if near_y < 0.0 or m.S.phase == "hook": near_y = y
	elif absf(y - near_y) > 12.0: near_y = lerpf(near_y, y, 1.0 - exp( - clampf(m.ui_clock - paint_t, 0.0, 0.1) * 4.0))      # 작은 흔들림은 따라가지 않아 글이 읽힌다
	return near_y

## 아래 띠 윗선: 얇은 띠를 하단 메뉴 줄 바로 위에 얹는다(메뉴 줄은 어둡게만 가린다)
func _band_y(m, h: float) -> float:
	var menu: Rect2 = m.ui_rects.get("menu", Rect2())
	var y: float = h - m.bot_pad - BAND_H
	if menu.size != Vector2.ZERO and menu.position.y - 6 < y + BAND_H: y = menu.position.y - 6 - BAND_H
	return roundf(y)

## 말풍선: 남색 판에 고양이 얼굴이 위로 삐죽 나오고, 글자가 또박또박 찍힌다
func _bubble(m, h: float) -> void:
	if line != seen_line: seen_line = line;line_t = m.ui_clock;blips = 0
	var y: float = _band_y(m, h) - 4.0;var fishing: bool = m.scene == "fish" and m.S.phase in ["cast", "wait", "pre", "hook", "fight"] and target.size == Vector2.ZERO
	if fishing: y = _near_y(m, h)
	else: near_y = -1.0
	if not fishing and _band_top(m, h):
		var ay: float = roundf(target.grow(4).position.y - PAW.get_height() - 16 - BAND_H)      # 눌러야 할 곳이 아래쪽이면 그 바로 위에 띄운다
		y = ay if target.size != Vector2.ZERO and ay > m.top_y + 60 else m.top_y + 26.0
		if _card(m): y = clampf(m.ui_rects.get("menu", Rect2()).end.y + 2.0 - BAND_H, target.end.y + 18.0, h - m.bot_pad - BAND_H - 2.0)      # 카드에 적힌 것을 가리지 않게 단추 아래에 띄운다
	var enter: float = 1.0 - pow(1.0 - clampf((m.ui_clock - line_t) / 0.18, 0.0, 1.0), 3.0)
	var r := Rect2(8, roundf(y), 254, BAND_H);_plate(m, r)
	var talk: bool = not _typed(m);var hop: float = roundf(-3.0 * absf(sin(m.ui_clock * 11.0))) if talk else 0.0
	m._ui_texture_rect(PORTRAITS.get(face, PORTRAITS.idle), Rect2(r.position.x + 1, r.end.y - 73 + hop, 72, 72))
	var tag := Rect2(r.position.x + 74, r.position.y - 9, 46, 16);m._ui_rect(tag.grow(1), Color("060b1a"));m._ui_rect(tag, GOLD);m._text("고양이", tag.get_center() + Vector2(0, 4), 10, Color("3a2208"), true, 44)
	var shown: int = int((m.ui_clock - line_t) * _pace(m))
	if talk and shown / 4 > blips: blips = shown / 4;m.audio_feedback.sound(m, "click", -24.0, 1.25 + 0.08 * (blips % 2))
	var text: String = m._ui_wrap(line, 12, 172, 3);var rows: PackedStringArray = text.split("\n");var ty: float = r.position.y + (34 if rows.size() == 1 else (26 if rows.size() == 2 else 21)) - (3 if explain or active(m) else 0)
	for part in rows:
		_say_row(m, part.left(maxi(0, shown)), part, Vector2(r.position.x + 78, ty));shown -= part.length();ty += 15.0
	if active(m) or walk != "":
		if active(m):
			for i in STEPS: m._ui_rect(Rect2(r.position.x + 128 + i * 9, r.position.y - 5, 6, 6), Color("060b1a"));m._ui_rect(Rect2(r.position.x + 129 + i * 9, r.position.y - 4, 4, 4), Color("ffd34e") if i <= step(m) else Color("40507e"))
		if fishing and m.S.phase in ["hook", "fight"]: return      # 손가락이 닿는 자리라 겨루는 동안에는 건너뛰기를 숨긴다
		rects.skip = Rect2(r.end.x - 62, r.position.y - 13, 56, 18);m._ui_rect(rects.skip.grow_individual(0, -2, 0, -1), Color("060b1a"));m._text("건너뛰기", rects.skip.get_center() + Vector2(0, 4), 10, Color("9fb0dc"), true, 56)
		if explain:
			rects.next = Rect2(r.end.x - 50, r.end.y - 18, 44, 15)
			if not talk: m._text("다음 >", rects.next.get_center() + Vector2(roundf(sin(m.ui_clock * 6.0) * 1.5), 4), 10, Color("ffd977"), true, 50)
## 한 줄. 중요한 낱말은 금색으로 덧쓴다
func _say_row(m, shown: String, full: String, at: Vector2) -> void:
	m._text(shown, at, 12, CREAM)
	for word in KEYWORDS:
		var i: int = full.find(word)
		if i >= 0 and shown.length() >= i + word.length(): m._text(word, at + Vector2(m._text_w(full.left(i), 12), 0), 12, Color("ffd34e"))

func _confirm(m, h: float) -> void:
	m._ui_rect(Rect2(-m.ox, 0, m.VW + 2 * m.ox, h), Color(0.02, 0.03, 0.06, 0.6))
	var r := Rect2(35, h * 0.5 - 70, 200, 130)
	_plate(m, r)
	m._text("튜토리얼을 건너뛸까요?", Vector2(135, r.position.y + 32), 12, CREAM, true, 180)
	m._text("완료 선물은 우편함으로 보내 드려요", Vector2(135, r.position.y + 58), 10, Color("b9c8ee"), true, 180)
	rects.no = Rect2(48, r.end.y - 45, 82, 30);rects.yes = Rect2(140, r.end.y - 45, 82, 30)
	m._ui_style_box(m.sb_btn, rects.no);m._text("계속하기", rects.no.get_center() + Vector2(0, 4), 10, Color("513b29"), true, 76)
	m._ui_style_box(m.sb_btn, rects.yes);m._text("건너뛰기", rects.yes.get_center() + Vector2(0, 4), 10, Color("513b29"), true, 76)

## 큰 팡: 첫 낚시 성공·도감 등록 때만
func _paint_pop(m, h: float) -> void:
	var c := Vector2(135, h * 0.38)
	if step(m) == 0 and _card(m):      # 첫 카드에서는 단추가 놓인 다음 그 아래에서 팡 하고, 고양이가 말을 시작하면 거둔다
		if not m.ui_rects.has("rel"): pop_t = m.ui_clock;return
		if line != "": return
		c.y = m.ui_rects.rel.end.y + 30.0
	var k: float = m.ui_clock - pop_t
	var s: float = lerpf(0.4, 1.15, k / 0.18) if k < 0.18 else (lerpf(1.15, 1.0, (k - 0.18) / 0.12) if k < 0.3 else 1.0)
	var a: float = clampf((1.4 - k) / 0.3, 0.0, 1.0)
	var sz := (Vector2(150, 34) * s).round()
	var box := Rect2((c - sz / 2.0).round(), sz)
	m._ui_style_box(m.sb_btn, box)
	if k > 0.12: m._text(pop_text, c + Vector2(0, 5), 14, Color(0.31, 0.2, 0.1, a), true, 150)
	for i in 30:
		var ang: float = TAU * i / 30.0 + 0.4 * sin(i * 5.0)
		var sp: float = 80.0 + 70.0 * fposmod(i * 0.618, 1.0)
		var p: Vector2 = c + Vector2(cos(ang), sin(ang) * 0.7) * (40.0 + sp * k) + Vector2(0, 120.0 * k * k)
		var col: Color = POP_COLORS[i % POP_COLORS.size()];col.a = clampf(1.0 - k / 1.2, 0.0, 1.0)
		m._ui_rect(Rect2(p.round(), Vector2(3, 3) if i % 3 == 0 else Vector2(2, 2)), col)
