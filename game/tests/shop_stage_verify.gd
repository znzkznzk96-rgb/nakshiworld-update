extends SceneTree
# 마을 가게 무대(v2.38): 여덟 곳이 어떤 화면 크기에서도 자리를 지키고, 움직임이 끝나면 제자리로 오며, 빌려 쓴 틀을 돌려놓는지
var failures: Array = []
func check(ok: bool, label: String) -> void:
	if not ok and label not in failures: failures.append(label)
func _init() -> void: _go.call_deferred()
func paint(m, h: float) -> void:
	m.ui_commands = [];m.text_items = [];m.V.draw_shop(m, h)
func places(m) -> Array:
	var out: Array = []
	for i in range(m.V.stage.body_command, m.ui_commands.size()):
		var c: Array = m.ui_commands[i];if c[0] in ["region", "texture", "style"]: out.append(c[2])
	return out
func _go() -> void:
	var m = load("res://main.gd").new();m.development_preview = true;m.SET.sfx = 0;m.SET.music = 0;root.add_child(m);await process_frame;m.set_process(false);m.title_open = false;m.TUT.done = true;m.scene = "village";m.S = {"phase": "idle"};m.gold = 500000;m.souls = 200
	for i in 6: m.bag.append({"sp": i, "star": i % 4, "grade": i % 5, "lf": 0.8, "price": 200, "g": 300, "w": 300, "len": 30.0, "uid": 900 + i})
	var v = m.V;var stage = v.stage;var mine := [m.sb_btn, m.sb_panel, m.sb_primary, m.sb_chip, m.hud_reference_style]
	for shop in ["work", "up", "forge", "aqua", "hall", "museum", "harbor"]:
		for h in [480.0, 540.0, 600.0, 660.0, 760.0]:
			for top_y in [2.0, 28.0]:
				if h - top_y < 470.0: continue
				m.top_y = top_y;m.ui_clock += 5.0;stage.shop = "";v.open_shop(m, shop);paint(m, h);m.ui_clock += 0.1;paint(m, h);var early := places(m)
				check(stage.shop == shop, "%s: 무대가 가게를 따라간다" % shop)
				m.ui_clock += 2.4;paint(m, h);var still_a := places(m);stage.still = true;paint(m, h);var still_b := places(m);stage.still = false
				check(still_a == still_b, "%s %d: 움직임이 끝나면 제자리" % [shop, h]);check(early != still_a, "%s: 들어설 때 움직인다" % shop)
				var panel: Rect2 = stage.panel
				check(panel.position.y >= stage.top(m) and panel.end.y <= maxf(h, 480.0) + 2.0 and panel.position.x >= 0.0 and panel.end.x <= 270.0, "%s %d/%d: 판이 화면 안 %s" % [shop, h, top_y, panel])
				var rows: Array = v.bundle_preview.rects.values() if shop == "museum" else v.rects.rows.map(func(r): return r[0])
				for r in rows:
					if r is Rect2 and r.size.x > 0.0: check(panel.grow(2.0).encloses(r), "%s %d: 누르는 자리가 판 안 %s" % [shop, h, r])
				for it in m.text_items:      # 말풍선은 판을 가리지 않고 화면을 넘지 않는다
					if it[1].y > stage.top(m) + 20.0 and it[1].y < panel.position.y - 2.0: check(it[1].x >= 4.0 and it[1].x + m._text_w(it[2], it[5]) * 1.0 <= 268.0, "%s %d: 말풍선이 화면 안 '%s'" % [shop, h, it[2]])
				check([m.sb_btn, m.sb_panel, m.sb_primary, m.sb_chip, m.hud_reference_style] == mine and preload("res://addons/reservoir/shop_restyle.gd").dress == "", "%s: 틀을 돌려놓는다" % shop)
	# 하는 일: 칸 바꾸기, 반응, 창, 나가기
	m.top_y = 2.0;m.ui_clock += 5.0;v.open_shop(m, "work");paint(m, 660.0);m.ui_clock += 2.0;paint(m, 660.0);v.tab = "clean";paint(m, 660.0);check(stage.tab == "clean" and stage.tab_t == m.ui_clock, "칸을 바꾸면 미끄러진다")
	var said: String = stage.say;check(said in stage.LINES.work.clean, "칸에 맞는 말을 한다")
	stage.react(m, "sold");check(stage.cheer_t == m.ui_clock and stage.say in stage.LINES.work.sold, "팔면 기뻐한다");stage.cheer_t = -10.0;stage.react(m, "poor");check(stage.cheer_t < 0.0, "모자랄 때는 뛰지 않는다")
	check(stage.press(m, stage.keeper_rect.get_center()) and v.shop == "work", "주인을 눌러도 가게가 닫히지 않는다");check(stage.cat_rect.has_area() and stage.press(m, stage.cat_rect.get_center()), "고양이를 누를 수 있다")
	stage.wear(m);check(m.sb_panel != mine[1], "창이 가게 옷을 입는다");stage.bare(m, "buy");check(m.sb_panel == mine[1] and stage.opened.has("buy"), "옷을 벗고 뜬 때를 적는다");paint(m, 660.0);check(not stage.opened.has("buy"), "닫으면 지운다")
	v.open_shop(m, "up");v.tab = "bait";paint(m, 660.0);v.commerce.request(v, m, "bait:0:5");paint(m, 660.0);v.commerce.draw(v, m, 660.0);check([m.sb_btn, m.sb_panel, m.sb_primary, m.sb_chip, m.hud_reference_style] == mine and stage.opened.has("buy"), "구매 확인 창이 옷을 입고 벗는다");v.commerce.pending = {};v.open_shop(m, "work");paint(m, 660.0);check(stage.opened.is_empty(), "창을 닫으면 다시 뜰 때 또 튀어나온다")
	for i in 400: m.ui_clock += 0.05;paint(m, 660.0)
	check(stage.bits.size() <= 16, "떠다니는 것은 열여섯 개까지")
	v.shop = "";paint(m, 660.0);check(stage.shop == "" and stage.bits.is_empty(), "나가면 무대를 접는다")
	var said_any := 0
	for shop in stage.LINES: for kind in stage.LINES[shop]: for s in stage.LINES[shop][kind]: said_any += 1;check(m._ui_wrap(s, 9, 138.0, 9).split("\n").size() <= 2, "말이 두 줄을 넘지 않는다: " + s)
	check(said_any >= 40, "할 말이 넉넉하다 %d" % said_any)
	print("SHOP_STAGE_VERIFY failures=", failures);m.audio_feedback.dispose();m.queue_free();await process_frame;quit(1 if failures else 0)
