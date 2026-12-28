class_name PetHutUI
extends Control
# 펫 오두막 창(2.40에 새로 꾸밈): 위에 간판, 가운데 내용, 아래에 큰 칸 단추 넷(내 펫·보관함·뽑기·도면). 진주밭은 pearl_mine.gd, 뽑기 연출은 slot_machine.gd.
signal closed
signal pearls_collected(n: int)
signal state_changed        # 펫·진주·조각이 바뀔 때마다(저장용)
const PETS := ["d_chick", "d_frog", "d_mouse", "c_mushroom", "c_puffbird", "c_slime", "b_hamster", "b_hedgehog", "b_sparrow", "a_fennec", "a_otter", "a_owl", "s_fairy", "s_tome", "s_wisp", "ss_golem", "ss_knight", "ss_storm", "sss_apostle", "sss_demon", "sss_lunar", "sss_seraph"]
const NAME := {"d_chick": "병아리", "d_frog": "개구리", "d_mouse": "생쥐", "c_mushroom": "버섯", "c_puffbird": "퍼프버드", "c_slime": "슬라임", "b_hamster": "햄스터", "b_hedgehog": "고슴도치", "b_sparrow": "참새", "a_fennec": "사막여우", "a_otter": "수달", "a_owl": "부엉이", "s_fairy": "요정", "s_tome": "마도서", "s_wisp": "촛불정령", "ss_golem": "골렘", "ss_knight": "기사", "ss_storm": "폭풍룡", "sss_apostle": "별의 사도", "sss_demon": "심연의 악마", "sss_lunar": "달의 여인", "sss_seraph": "세라핌"}
const SHORT := {"sss_apostle": "사도", "sss_demon": "악마", "sss_lunar": "여인", "c_puffbird": "퍼프", "b_hedgehog": "고슴", "a_fennec": "여우", "s_wisp": "정령"}   # 선택 칸용 줄임 이름(3글자 이하)
const GRADE_NAME := ["D", "C", "B", "A", "S", "SS", "SSS"]
const GCOL := [Color("8a98ab"), Color("6fd08c"), Color("4aa3ff"), Color("b07cff"), Color("ff7a59"), Color("ffd24a"), Color("ff5fa8")]   # 등급별 테두리 색
const RATE := [0.1, 0.2, 0.35, 0.6, 1.0, 1.6, 2.5]   # 시간당 진주
const CAP_HOURS := 12.0
const FLYERS := ["s_fairy", "ss_knight", "ss_storm", "sss_seraph"]
## 창 높이(예전 380에서 세로로 늘림)
const PH := 440.0
const TABS := [["pets", "내 펫"], ["box", "보관함"], ["gacha", "뽑기"], ["plans", "도면"]]
const INK := Color("382619")
const CREAM := Color("fff0d1")
const MUTED := Color("5a4130")
const A := "res://art/pet_hut/"
const FRAG := [1, 3, 8, 20, 60, 200, 600]          # 분해로 얻는 조각(등급별)
const BP_COST := {3: [150, 50], 4: [450, 100], 5: [1200, 200], 6: [2100, 300]}   # 도면 제작: 조각, 진주
const COST := 10                                   # 슬롯 1회 진주
const COST10 := COST * 10                          # 10회 진주(할인 없음)
const GRADE_P := [69.9, 13.0, 8.0, 5.0, 3.0, 0.8, 0.3]   # 등급별 확률(%), 합 100
const PITY := 100                                  # SS 이상이 안 나온 채로 이만큼 뽑으면 다음 한 번은 SS 확정
var tab := "pets"
var owned: Array = []          # 가진 펫(counts 1 이상), PETS 순서
var counts := {}               # 펫별 보유 수
var equipped: Array = []
var stored := 0.0
var pearl_total := 0
var pulls := 0   # 펫 뽑기 누적 횟수(도전 과제용)
var pity := 0    # SS 이상이 안 나온 연속 횟수
var time_scale := 1.0          # 시험용: 시간 가속
var picker := -1               # 펫 고르는 슬롯 번호, -1이면 닫힘
const Stage := preload("res://addons/reservoir/pet_hut/pet_stage.gd")
const SlotRoom := preload("res://addons/reservoir/pet_hut/slot_room.gd")
signal noise(name: String, db: float, pitch: float)      # 게임의 효과음으로 낸다
var _mine = preload("res://addons/reservoir/pet_hut/pearl_mine.gd").new()      # 진주밭 풍경과 펫들의 움직임
var _clock := 0.0
var _tab_t := -10.0            # 칸을 바꾼 때
var rects := {}
var _tex := {}
var _font: FontFile
var last_pet := ""
var frags := 0
var plan_sel := "a_fennec"     # 도면 상점에서 고른 펫
var box_sel := ""
## 보관함·도면 목록 스크롤(위로 밀어 올려 보기)
var box_scroll := 0.0
var plan_scroll := 0.0
var _box_max := 0.0
var _plan_max := 0.0
var _clip := Rect2()
var _dn := Vector2.ZERO
var _dragged := false
var _drag_on := false
## 일괄·자동 분해 범위(이 등급 이하만, S 이상은 항상 제외)와 자동 분해 켜짐 여부
var bulk_grade := 1
var auto_on := false
var _bulk_arm := -100.0
var _auto_frag := 0   # 방금 뽑기에서 자동 분해로 얻은 조각
var _auto_n := 0
var dim_margin := 0.0          # 어둡게 할 때 좌우로 더 덮을 폭(레터박스)
var dim := true                # 뒤 화면을 어둡게
var panel_y := -1.0            # 창 윗변 위치(-1이면 화면 가운데)
var leader := ""               # 대표 펫(장착 중인 펫 중 하나)
var box_msg := ""
var dis_sel := ""
var plan_msg := ""
var last_new := false
var show_odds := false
var _grng := RandomNumberGenerator.new()
var _slot: Control = null
var _machine: SlotMachine = null
var loud := 1.0                 # 설정의 효과음 크기
var _tapped := -10.0              # 연출이나 결과표를 넘긴 때. 넘기려고 두드리던 손이 곧바로 다음 뽑기를 사지 않게 한다

func _ready() -> void:
	# main.gd의 글꼴 설정과 같게: 공유 리소스를 건드리지 않고 복사, 확대 보정 끄기, 갈무리 보조 글꼴
	_font = load("res://font/neodgm.ttf").duplicate(true)
	_font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	_font.hinting = TextServer.HINTING_NONE
	_font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	_font.oversampling = 1.0
	_font.fallbacks = [load("res://font/galmuri11.fnt")]
	_grng.randomize()
	_sync_owned()
	_reset_pets()
	mouse_filter = Control.MOUSE_FILTER_STOP

# ── 저장/불러오기 ──
func serialize() -> Dictionary:
	return {"c": counts.duplicate(), "e": equipped.duplicate(), "l": leader, "f": frags, "bg": bulk_grade, "ao": auto_on, "s": stored, "p": pulls, "pt": pity, "t": Time.get_unix_time_from_system()}

# now: 현재 시각. 저장 시각이 미래(시계를 돌림)면 그동안은 진주가 쌓이지 않는다.
func restore(d: Dictionary, now: float) -> void:
	counts = {}
	var c = d.get("c", {})
	if c is Dictionary:
		for k in c:
			if PETS.has(str(k)): counts[str(k)] = maxi(0, int(c[k]))
	equipped = []
	var e = d.get("e", [])
	if e is Array:
		for k in e:
			if PETS.has(str(k)) and counts.get(str(k), 0) >= 1 and not equipped.has(str(k)) and equipped.size() < 3: equipped.append(str(k))
	leader = str(d.get("l", ""))
	pulls = maxi(0, int(d.get("p", 0)))
	pity = clampi(int(d.get("pt", 0)), 0, PITY - 1)
	frags = maxi(0, int(d.get("f", 0)))
	bulk_grade = clampi(int(d.get("bg", 1)), 0, 3)
	auto_on = bool(d.get("ao", false))
	stored = maxf(0.0, float(d.get("s", 0.0)))
	var t := float(d.get("t", now))
	var hours := clampf((now - t) / 3600.0, 0.0, CAP_HOURS)
	stored = minf(stored + rate_per_hour() * hours, rate_per_hour() * CAP_HOURS)
	_sync_owned()
	_reset_pets()

func _t(n: String) -> Texture2D:
	if not _tex.has(n): _tex[n] = load(("res://art/shops/pet_" if n in ["panel", "card", "header", "teal", "button"] else A) + n + ".png")   # 틀은 상점들과 같은 오두막 색
	return _tex[n]

# 기존 shop_restyle.draw_art와 같은 9분할
func _art(name: String, r: Rect2) -> void:
	var tex: Texture2D = _t(name)
	var src := tex.get_size()
	var edge := 24.0
	var border := 9.0 if name == "panel" else 8.0
	var xs := [0.0, edge, src.x - edge, src.x]
	var ys := [0.0, edge, src.y - edge, src.y]
	var dx := [r.position.x, r.position.x + border, r.end.x - border, r.end.x]
	var dy := [r.position.y, r.position.y + border, r.end.y - border, r.end.y]
	for iy in 3:
		for ix in 3:
			var d := Rect2(dx[ix], dy[iy], dx[ix + 1] - dx[ix], dy[iy + 1] - dy[iy])
			if d.size.x <= 0 or d.size.y <= 0: continue
			draw_texture_rect_region(tex, d, Rect2(xs[ix], ys[iy], xs[ix + 1] - xs[ix], ys[iy + 1] - ys[iy]))

# 상점 X 버튼(close_control.gd)과 같은 모양: shop_repair/header.png 9분할 + 손으로 찍은 X
func _close_btn(box: Rect2) -> void:
	if not _tex.has("shop_close"): _tex["shop_close"] = load("res://art/shop_repair/header.png")
	var art: Texture2D = _tex["shop_close"]
	var r := Rect2(box.position.round(), Vector2(22, 23))
	draw_texture_rect_region(art, r, Rect2(16, 14, 224, 48))
	draw_rect(r, Color("2e1a0f"), false, 1.0)
	draw_rect(Rect2(r.position + Vector2(1, 1), r.size - Vector2(2, 2)), Color(0.95, 0.7, 0.3, 0.55), false, 1.0)
	var o := (r.get_center() - Vector2(5, 5)).floor()
	var pts := [Vector2i(0, 0), Vector2i(4, 0), Vector2i(1, 1), Vector2i(3, 1), Vector2i(2, 2), Vector2i(1, 3), Vector2i(3, 3), Vector2i(0, 4), Vector2i(4, 4)]
	for q in pts: draw_rect(Rect2(o + Vector2(q) * 2.0 + Vector2.ONE, Vector2(2, 2)), Color("392316"))
	for q in pts: draw_rect(Rect2(o + Vector2(q) * 2.0, Vector2(2, 2)), Color("fff0cc"))

func _txt(s: String, pos: Vector2, size: int, col: Color, center := false, w := 232.0) -> void:
	var x := roundf(pos.x - w / 2.0) if center else roundf(pos.x)
	# main.gd _font_idx와 같은 글자 크기 단계(10/12/14/16)만 써야 네오둥근모가 깨지지 않는다
	var px := 10 if size <= 10 else (12 if size <= 13 else (14 if size <= 15 else 16))
	# 게임 화면은 작은 해상도로 그려 확대하므로, 글자는 마을(main)의 글자 층(text_layer)으로 보내 폰 해상도로 그린다
	_text_next.append([_font, Vector2(x, roundf(pos.y)), s, HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT, w, px, col, 1.0])

func panel_rect() -> Rect2:
	return Rect2(8, panel_y if panel_y >= 0.0 else roundf((size.y - PH) / 2.0), 254, PH)

var text_out: Array = []          # 마을이 글자 층으로 가져가는 이번 프레임 글자 목록
var _text_next: Array = []

func texts() -> Array: return text_out if _slot == null else []      # 뽑는 동안 글자는 기계가 직접 그린다

func _draw() -> void:
	_text_next = []
	_paint()
	text_out = _text_next

## 화면 하나를 그린다: 위에 간판, 가운데 내용, 아래에 큰 칸 단추 넷
func _paint() -> void:
	rects = {}
	var r := panel_rect()
	draw_rect(Rect2(-dim_margin, 0, size.x + 2.0 * dim_margin, size.y) if dim else r, Color(0.04, 0.06, 0.1, 0.84) if dim else Color("2a170c"))
	_art("panel", r)
	var header := Rect2(r.position + Vector2(5, 5), Vector2(r.size.x - 10, 39))
	draw_texture_rect_region(_t("header"), header, Rect2(16, 14, 224, 48))
	draw_rect(header, Color("2e1a0f"), false, 1.0)
	draw_rect(Rect2(header.position + Vector2(1, 1), header.size - Vector2(2, 2)), Color(0.95, 0.7, 0.3, 0.55), false, 1.0)
	var plate := Rect2(header.position, Vector2(39, 39))
	draw_rect(plate, Color(0.02, 0.1, 0.12, 0.55))
	draw_rect(plate, Color(0.79, 0.6, 0.29, 0.9), false, 1.0)
	draw_texture(_t("badge"), (plate.position + Vector2(4, 6)).round())
	_txt("펫 오두막", Vector2(header.get_center().x, header.position.y + 23), 14, CREAM, true, header.size.x - 82)
	var cr := Rect2(header.end.x - 28, header.position.y + 7, 22, 23)
	_close_btn(cr)
	rects["close"] = cr.grow(3)
	var enter := 1.0 - clampf((_clock - _tab_t) / 0.16, 0.0, 1.0)      # 칸을 바꾸면 내용이 톡 올라온다
	var body := Rect2(r.position.x + 8, r.position.y + 46 + roundf(10.0 * enter * enter), 238, 343)
	rects["body"] = body
	match tab:
		"pets": _draw_pets_tab(body)
		"box": _draw_box_tab(body)
		"gacha": _draw_gacha_tab(body)
		_: _draw_plans_tab(body)
	_draw_nav(r)

func _draw_nav(r: Rect2) -> void:
	var y := r.end.y - 50.0
	draw_rect(Rect2(r.position.x + 7, y + 2, 240, 42), Color("2a140c"))
	draw_rect(Rect2(r.position.x + 7, y + 2, 240, 1), Color("8a5a2b"))
	for i in TABS.size():
		var key: String = TABS[i][0]
		var on := tab == key
		var b := Rect2(r.position.x + 9 + i * 59, y, 59, 42)
		draw_texture_rect_region(_u("nav"), b, Rect2(59 if on else 0, 0, 59, 42))
		var hop := roundf(absf(sin(clampf((_clock - _tab_t) / 0.30, 0.0, 1.0) * PI)) * 4.0) if on else 0.0
		draw_texture_rect_region(_u("icon"), Rect2(b.position + Vector2(18, (4 if on else 7) - hop), Vector2(24, 22)), Rect2(i * 24, 0, 24, 22), Color.WHITE if on else Color(0.80, 0.74, 0.70))
		_shade_txt(TABS[i][1], Vector2(b.get_center().x, y + 38), 12, Color("fff6dc") if on else Color("d8b48c"), true, 58)
		rects["tab:" + key] = b

# ── 광고 보상 단추. 오두막은 마을 위에 따로 얹은 창이라 자리만 알리고 그림은 스스로 그린다
func _ad_ready(spot: String) -> bool: var host = get_parent();return host != null and "ads" in host and host.ads.can(host, spot)
func _ad(spot: String, r: Rect2, label: String, note: String, run: Callable) -> void:
	var host = get_parent();var ads = host.ads;if not ads.place(host, spot, Rect2(r.position + position, r.size), note, run): return
	var down: bool = ads.armed == spot;r.position.y += 1.0 if down else 0.0;_nine("btn_blue", r, 8.0);var tag := Rect2(r.position.x + 7, roundf(r.get_center().y - 8), 34, 15);draw_rect(tag, Color("e2a63c"));draw_rect(Rect2(tag.position, Vector2(tag.size.x, 1)), Color("ffe08a"))
	for i in 4: draw_rect(Rect2(tag.position.x + 4 + i, tag.position.y + 4 + i, 1, 7 - i * 2 if i < 3 else 1), Color("3a220c"))
	_txt("광고", Vector2(tag.position.x + 11, tag.position.y + 11), 10, Color("3a220c"), false, 24);_shade_txt(label, Vector2((tag.end.x + r.end.x) * 0.5 - 1, r.get_center().y + 3), 12 if r.size.x > 120 else 10, Color("fffbe8"), true, r.size.x - 46)

# ── 꾸밈 조각(그림은 automation/pet_art/ui.py) ──
func _u(n: String) -> Texture2D:
	if not _tex.has("ui/" + n): _tex["ui/" + n] = load(A + "ui/" + n + ".png")
	return _tex["ui/" + n]
## 귀퉁이는 그대로 두고 가운데만 늘리는 틀. clip이면 목록 밖으로 나간 부분을 자른다
func _nine(n: String, r: Rect2, e := 8.0, clip := false, ink := Color.WHITE) -> void:
	var t := _u(n)
	var s := t.get_size()
	var v := minf(e, floorf(minf(r.size.y, s.y) * 0.5))
	var xs := [0.0, e, s.x - e, s.x]
	var ys := [0.0, v, s.y - v, s.y]
	var dx := [r.position.x, r.position.x + e, r.end.x - e, r.end.x]
	var dy := [r.position.y, r.position.y + v, r.end.y - v, r.end.y]
	for iy in 3:
		for ix in 3:
			var d := Rect2(dx[ix], dy[iy], dx[ix + 1] - dx[ix], dy[iy + 1] - dy[iy])
			if d.size.x <= 0.0 or d.size.y <= 0.0: continue
			var q := Rect2(xs[ix], ys[iy], xs[ix + 1] - xs[ix], ys[iy + 1] - ys[iy])
			if clip: _cr(t, d, q, ink)
			else: draw_texture_rect_region(t, d, q, ink)
## 어두운 바탕에 쓰는 글자: 아래에 그늘을 한 겹 깐다
func _shade_txt(s: String, pos: Vector2, size: int, col: Color, center := false, w := 232.0) -> void:
	_txt(s, pos + Vector2(0, 1), size, Color(0.07, 0.03, 0.05, col.a), center, w)
	_txt(s, pos, size, col, center, w)
func _btn(key: String, r: Rect2, label: String, kind: String, on := true, size := 12, side := 0.0) -> void:
	_nine("btn_" + (kind if on else "off"), r, 8.0)
	if label != "": _shade_txt(label, r.get_center() + Vector2(side, 3), size, Color("fffbe8") if on else Color("e4d8c8"), true, r.size.x - 8)
	rects[key] = r
func _pearl_at(p: Vector2, ink := Color.WHITE) -> void: draw_texture(_u("pearl"), (p - Vector2(6, 6)).round(), ink)
func _chip(r: Rect2, label: String, frag := false) -> void:
	_nine("slate", r, 7.0)
	if frag: draw_texture(_t("icon/frag16"), (r.position + Vector2(4, (r.size.y - 16) * 0.5)).round())
	else: _pearl_at(r.position + Vector2(12, r.size.y * 0.5))
	_txt(label, Vector2(r.position.x + 20, r.position.y + r.size.y * 0.5 + 4), 10, CREAM, false, r.size.x - 22)
func _gauge(r: Rect2, k: float, fill := "fill") -> void:
	_nine("tube", r, 7.0)
	var w := floorf((r.size.x - 8.0) * clampf(k, 0.0, 1.0))
	if w > 0.0: draw_texture_rect(_u(fill), Rect2(r.position + Vector2(4, 4), Vector2(w, r.size.y - 8)), false)
	if w > 14.0:      # 차오른 곳을 스치는 빛
		var x := fposmod(_clock * 46.0, r.size.x + 60.0) - 20.0
		if x < w - 6.0 and x > 0.0: draw_rect(Rect2(r.position + Vector2(4 + x, 4), Vector2(5, r.size.y - 8)), Color(1, 1, 1, 0.35))

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_dn = e.position; _dragged = false
			_drag_on = _slot == null and _res.is_empty() and rects.get("list", Rect2()).has_point(e.position)
			if not _drag_on: press(e.position)    # 목록 위에서는 놓을 때(끌지 않았으면) 누름으로 친다
		elif _drag_on:
			_drag_on = false
			if not _dragged: press(e.position)
	elif e is InputEventMouseButton and e.pressed and (e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		_scroll_by(-24.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 24.0)
	elif e is InputEventMouseMotion and _drag_on and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		if not _dragged and e.position.distance_to(_dn) > 6.0: _dragged = true
		if _dragged: _scroll_by(-e.relative.y)

func _scroll_by(d: float) -> void:
	if tab == "box": box_scroll = clampf(box_scroll + d, 0.0, _box_max)
	elif tab == "plans": plan_scroll = clampf(plan_scroll + d, 0.0, _plan_max)
	else: return
	queue_redraw()

# 목록 영역(_clip) 밖으로 나가는 부분은 잘라서 그린다
func _cr(tex: Texture2D, dst: Rect2, src: Rect2, mod := Color.WHITE) -> void:
	var c := dst.intersection(_clip)
	if c.size.x <= 0.0 or c.size.y <= 0.0: return
	var k := Vector2(src.size.x / dst.size.x, src.size.y / dst.size.y)
	draw_texture_rect_region(tex, c, Rect2(src.position + (c.position - dst.position) * k, c.size * k), mod)

func _crect(r: Rect2, col: Color) -> void:
	var c := r.intersection(_clip)
	if c.size.x > 0.0 and c.size.y > 0.0: draw_rect(c, col)

func _ctxt(s: String, pos: Vector2, size: int, col: Color, center := false, w := 232.0) -> void:
	if pos.y - 11.0 >= _clip.position.y and pos.y + 3.0 <= _clip.end.y: _txt(s, pos, size, col, center, w)

func press(p: Vector2) -> void:
	if _slot != null:                 # 슬롯 연출 중에는 오두막 창이 반응하지 않고, 누르면 연출을 건너뜀
		_tapped = _clock
		if _machine != null and _machine.busy: _machine.skip()
		return
	if not _res.is_empty():           # 10회 결과표: 누르면 한꺼번에 나타나고, 한 번 더 누르면 닫힘
		_tapped = _clock; _res_press(); return
	if rects.get("close", Rect2()).has_point(p) or not panel_rect().has_point(p):
		state_changed.emit(); closed.emit(); return
	if tab == "pets" and _pets_press(p): return
	if tab == "box" and _box_press(p): return
	if tab == "gacha" and _gacha_press(p): return
	if tab == "plans" and _plans_press(p): return
	for t in TABS:
		if rects.get("tab:" + t[0], Rect2()).has_point(p):
			if tab != t[0]: _tab_t = _clock
			tab = t[0]; picker = -1; show_odds = false; plan_msg = ""; box_msg = ""; detail = false; queue_redraw(); return

## 뒤로가기: 덧창부터 하나씩 닫는다. 닫을 것이 없으면 거짓
func back() -> bool:
	if _slot != null:
		if _machine != null and _machine.busy: _machine.skip()
	elif not _res.is_empty(): _res.clear(); _tapped = _clock
	elif picker >= 0: picker = -1
	elif show_odds: show_odds = false
	elif detail: detail = false; box_msg = ""
	else: return false
	queue_redraw()
	return true

# ───────── 내 펫 칸: 조개에서 진주 캐기 ─────────
static func grade_of(k: String) -> int:
	return {"d": 0, "c": 1, "b": 2, "a": 3, "s": 4, "ss": 5, "sss": 6}[k.split("_")[0]]

func rate_per_hour() -> float:
	var r := 0.0
	for k in equipped: r += RATE[grade_of(k)]
	return r

## 펫 그림 띠. 받은 크기 그대로인 것은 카드와 큰 무대에, 넷에 셋으로 줄인 것(_tiny)은 돌아다니는 펫에 쓴다
func _tiny(k: String, kind: String) -> Texture2D: return _strip("small/" + k, kind)
func _strip(k: String, kind: String) -> Texture2D:
	var n := "pets/%s_%s" % [k, kind]
	if not _tex.has(n): _tex[n] = load(A + n + ".png")
	return _tex[n]

func _reset_pets() -> void: _mine.reset(self)

# dt초만큼 진행 (시험에서 직접 호출 가능)
func step(dt: float) -> void:
	_clock += dt
	stored = minf(stored + rate_per_hour() * dt * time_scale / 3600.0, rate_per_hour() * CAP_HOURS)
	_mine.step(dt)
	queue_redraw()

func _process(delta: float) -> void:
	if not visible: return
	if tab == "pets": step(delta)
	else: _clock += delta;queue_redraw()

func _draw_pets_tab(body: Rect2) -> void:
	if picker >= 0: _draw_picker(body); return
	var b := body.position
	var cap := rate_per_hour() * CAP_HOURS
	var full := clampf(stored / cap, 0.0, 1.0) if cap > 0.0 else 0.0
	_mine.draw(self, b, full)
	draw_texture(_u("rim"), b)
	_chip(Rect2(b.x + 8, b.y + 8, 92, 18), "시간당 %.2f" % rate_per_hour())
	var owned_chip := Rect2(b.x + 238 - 8 - 62, b.y + 8, 62, 18)
	var pop := maxf(0.0, 1.0 - (_mine.clock - _mine.count_pop) * 5.0)
	_chip(owned_chip.grow(roundf(pop * 2.0)), "%d" % pearl_total)
	if equipped.is_empty():
		_nine("slate", Rect2(b.x + 29, b.y + 74, 180, 24), 7.0)
		_txt("펫을 보내면 조개에서 진주를 캐요", Vector2(b.x + 119, b.y + 90), 10, CREAM, true, 172)
	_mine.draw_over(self, b)
	# 상자에 모인 진주
	var gr := Rect2(b.x + 1, b.y + 181, 236, 18)
	_gauge(gr, full)
	_shade_txt("모인 진주 %.1f / %.1f" % [stored, cap], gr.position + Vector2(9, 13), 10, Color.WHITE, false, 130)
	var left := (cap - stored) / rate_per_hour() if rate_per_hour() > 0.0 else 0.0
	var note := "" if cap <= 0.0 else ("가득 찼어요!" if full >= 0.999 else ("%d시간 %d분 뒤 가득" % [int(left), int(fposmod(left, 1.0) * 60.0)] if left >= 1.0 else "%d분 뒤 가득" % maxi(1, int(left * 60.0))))
	if note != "": _shade_txt(note, Vector2(gr.end.x - 8 - _font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x, gr.position.y + 13), 10, Color("d8fff6"), false, 120)
	var can := stored >= 1.0
	var two := floori(rate_per_hour() * 2.0);var gift := two >= 1 and _ad_ready("mine");var cb := Rect2(b.x + 1, b.y + 202, 130 if gift else 236, 32)
	if gift: _ad("mine", Rect2(b.x + 134, b.y + 202, 103, 32), "2시간 치", "진주 %d개" % two, func(): pearl_total += two;_mine.collect(two, Vector2(180, 17));pearls_collected.emit(two);state_changed.emit();return true)
	_btn("collect", cb, "진주 %d개 받기" % floori(stored) if can else ("1개부터 받아요" if gift else "진주가 1개 모이면 받을 수 있어요"), "gold", can, 12 if gift else (14 if can else 12), 8.0 if gift and can else 0.0)
	if can: _pearl_at(Vector2(cb.position.x + (16 if gift else 52), cb.get_center().y - 2 + roundf(sin(_clock * 5.0))))
	# 일하는 펫 셋
	for i in 3:
		var sr := Rect2(b.x + 2 + i * 79, b.y + 239, 76, 100)
		rects["slot:%d" % i] = sr
		if i >= equipped.size():
			draw_texture_rect_region(_u("crew"), sr, Rect2(7 * 76, 0, 76, 100))
			var beat := 0.65 + 0.35 * sin(_clock * 3.0)
			draw_texture(_u("plus"), (sr.position + Vector2(32, 27)).round(), Color(1, 1, 1, beat))
			_txt("펫 고르기", sr.position + Vector2(38, 85), 12, Color("e8dccb"), true, 72)
			continue
		var k: String = equipped[i]
		var g := grade_of(k)
		draw_texture_rect_region(_u("crew"), sr, Rect2(g * 76, 0, 76, 100))
		_clip = Rect2(sr.position + Vector2(5, 5), Vector2(66, 55));_card_fx(k, _clip);_clip = Rect2();_portrait(k, Rect2(sr.position + Vector2(5, 5), Vector2(66, 54)), true)
		draw_rect(Rect2(sr.position + Vector2(5, 6), Vector2(5 + 6 * GRADE_NAME[g].length(), 13)), Color(0.06, 0.03, 0.06, 0.62))
		_shade_txt(GRADE_NAME[g], sr.position + Vector2(8, 17), 12, THEME[g][3], false, 30)
		if get_leader() == k: draw_texture(_u("crown"), sr.position + Vector2(59, 8))
		_txt(NAME[k], sr.position + Vector2(38, 80), 12, INK, true, 72)
		_txt("시간당 +%.2f" % RATE[g], sr.position + Vector2(38, 93), 10, MUTED, true, 72)
## 창(win) 안에 펫을 한 점에 한 칸으로 세운다. 키가 창보다 크면 윗몸을 보인다. live면 숨 쉬며 그 펫의 오라를 두른다
func _portrait(k: String, win: Rect2, live := false, ink := Color.WHITE) -> void:
	var b := _body(k);var tall := b.size.y > win.size.y - 2.0
	var mid := b.get_center().x if b.size.x <= win.size.x - 2.0 else _body(k, true).get_center().x      # 창보다 넓으면 머리를 가운데에
	var keep := _clip;_clip = win.intersection(keep) if keep.has_area() else win
	_put(k, Vector2(win.get_center().x - mid, win.position.y + 2.0 - b.position.y if tall else win.end.y - 1.0 - b.end.y).round(), 1.0, live, ink);_clip = keep
## 펫과 오라 한 장면을 칸의 왼쪽 위(at)에 맞춰 그린다. sc는 그림 한 점의 크기. _clip 밖은 자른다
func _put(k: String, at: Vector2, sc: float, live: bool, ink: Color) -> void:
	var tex := _strip(k, "idle");var s := tex.get_height();var f := int(_clock * 8.0) % 8 if live else 0
	_cr(tex, Rect2(at, Vector2(s, s) * sc), Rect2(f * s, 0, s, s), ink)
	if live: var fx := _strip(k, "fx_idle");var a := fx.get_height();_cr(fx, Rect2(at - Vector2(a - s, a - s) * 0.5 * sc, Vector2(a, a) * sc), Rect2(f * a, 0, a, a))

func _draw_picker(body: Rect2) -> void:
	var pr := body.grow_individual(-1, 0, -1, -1)
	_nine("paper", pr, 8.0)
	_txt("%d번 조개에서 일할 펫" % (picker + 1), Vector2(pr.position.x + 12, pr.position.y + 21), 12, INK, false, 150)
	_btn("picker_close", Rect2(pr.end.x - 56, pr.position.y + 5, 50, 23), "닫기", "red")
	for n in owned.size():
		var k: String = owned[n]
		var cr := Rect2(pr.position.x + 6 + (n % 5) * 45.0, pr.position.y + 32 + (n / 5) * 60.0, 44, 57)
		var here: int = equipped.find(k)
		if here >= 0: draw_rect(cr.grow(1), Color("2fb8a8") if here != picker else Color("ffd84c"))
		draw_texture_rect_region(_u("mini"), cr, Rect2(grade_of(k) * 44, 0, 44, 57))
		_portrait(k, Rect2(cr.position + Vector2(3, 3), Vector2(38, 37)))
		_txt(SHORT.get(k, NAME[k]), cr.position + Vector2(22, 52), 10, INK, true, 50)
		if here >= 0: draw_texture(_u("check"), cr.position + Vector2(33, 3))
		rects["pick:" + k] = cr

func _pets_press(p: Vector2) -> bool:
	if picker >= 0:
		if rects.get("picker_close", Rect2()).grow(4).has_point(p): picker = -1; queue_redraw(); return true
		for k in owned:
			if rects.get("pick:" + k, Rect2()).has_point(p):
				var other: int = equipped.find(k)
				if picker >= equipped.size():
					if other >= 0: equipped.remove_at(other)
					equipped.append(k)
				else:
					if get_leader() == equipped[picker]: leader = k
					if other >= 0 and other != picker: equipped[other] = equipped[picker]
					equipped[picker] = k
				picker = -1; _reset_pets(); state_changed.emit(); queue_redraw(); return true
		return true   # 고르는 창이 열려 있으면 다른 곳은 눌러도 반응 없음
	if rects.get("collect", Rect2()).has_point(p):
		var n := floori(stored)
		if n >= 1:
			stored -= n; pearl_total += n; _mine.collect(n, Vector2(180, 17)); pearls_collected.emit(n); state_changed.emit(); queue_redraw()
		return true
	for i in 3:
		if rects.get("slot:%d" % i, Rect2()).has_point(p): picker = i; queue_redraw(); return true
	return false

# ───────── 뽑기 탭: 진주 10개로 슬롯 한 판 ─────────
func _sync_owned() -> void:
	owned = PETS.filter(func(k): return counts.get(k, 0) >= 1)

static func pets_of(g: int) -> Array:
	return PETS.filter(func(k): return grade_of(k) == g)

static func pet_percent(k: String) -> float:
	return GRADE_P[grade_of(k)] / pets_of(grade_of(k)).size()

# 등급을 먼저 확률로 정하고, 같은 등급 안에서는 균등하게 한 마리를 정한다
func roll_pet() -> String:
	var g := 6
	if pity >= PITY - 1:
		g = 5
	else:
		var x := _grng.randf() * 100.0
		var acc := 0.0
		for i in 7:
			acc += GRADE_P[i]
			if x < acc: g = i; break
	pity = 0 if g >= 5 else pity + 1
	var list := pets_of(g)
	return list[_grng.randi() % list.size()]

func can_pull(n := 1) -> bool:
	return _slot == null and pearl_total >= COST * n

## 자동 분해: 이미 가진 펫이고 범위 안의 등급이면 새로 쌓지 않고 바로 조각으로 바꾼다
func _auto_dismantles(k: String) -> bool:
	return auto_on and grade_of(k) <= bulk_grade and counts.get(k, 0) >= 1

func pull() -> bool:
	if not can_pull(): return false
	pearl_total -= COST
	pulls += 1
	var k := roll_pet()
	last_new = counts.get(k, 0) == 0
	_auto_frag = 0; _auto_n = 0
	if _auto_dismantles(k): _auto_frag = frag_of(k); _auto_n = 1; frags += _auto_frag
	else: counts[k] = counts.get(k, 0) + 1
	last_pet = k
	_sync_owned()
	state_changed.emit()
	_start_slot(k)
	queue_redraw()
	return true

## 10회: 슬롯은 10마리 중 가장 높은 등급 기준으로 1번만 돌리고, 끝나면 같은 펫을 합친 결과표를 보여준다
var _res: Array = []          # 결과표 칸: {k, n, new}, 높은 등급 순
var _res_shown := 0

func pull10() -> bool:
	if not can_pull(10): return false
	pearl_total -= COST10
	pulls += 10
	var got: Dictionary = {}   # 펫 → {k, n, new}
	_auto_frag = 0; _auto_n = 0
	var top := ""
	for i in 10:
		var k := roll_pet()
		if not got.has(k): got[k] = {"k": k, "n": 0, "new": counts.get(k, 0) == 0}
		got[k].n += 1
		if _auto_dismantles(k): _auto_frag += frag_of(k); _auto_n += 1; frags += frag_of(k)
		else: counts[k] = counts.get(k, 0) + 1
		if top == "" or grade_of(k) > grade_of(top): top = k
	_res = got.values()
	_res.sort_custom(func(a, b): return grade_of(a.k) > grade_of(b.k) or (grade_of(a.k) == grade_of(b.k) and PETS.find(a.k) < PETS.find(b.k)))
	last_pet = top
	last_new = got[top].new
	_sync_owned()
	state_changed.emit()
	_start_slot(top)
	queue_redraw()
	return true

func _show_result() -> void:
	_res_shown = 0
	queue_redraw()
	for i in _res.size():
		await get_tree().create_timer(0.15).timeout
		if _res.is_empty(): return
		_res_shown = maxi(_res_shown, i + 1)
		_res[i]["at"] = _clock;var g := grade_of(_res[i].k);noise.emit(["shop_slip", "shop_slip", "shop_slip", "ui_pin", "tw_golden", "record", "record"][g], [-12.0, -12.0, -11.0, -7.0, -8.0, -5.0, -3.0][g], 1.0 + 0.03 * i)
		queue_redraw()

func _res_press() -> void:
	if _res_shown < _res.size(): _res_shown = _res.size()
	else: _res.clear()
	queue_redraw()

func _start_slot(k: String) -> void:
	_slot = Control.new()
	_slot.size = size
	_slot.z_index = 50
	_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 슬롯은 게임 화면(작은 해상도를 4배 확대)이 아니라 폰 실제 해상도 층에 올려야 도트가 곱게 나온다. 층이 없으면(시험 등) 기존처럼 안에 얹는다.
	var hires := get_tree().get_first_node_in_group("hires_layer") as Node2D
	if hires != null:
		hires.add_child(_slot)
		_slot.position = global_position
	else:
		add_child(_slot)
	# 상자 그림의 도트 한 칸이 폰 3픽셀이 되게 놓는다. 발은 화면 높이의 4분의 3 자리
	var k0 := SlotMachine.ART
	_machine = SlotMachine.new()
	_machine.scale = Vector2(k0, k0)
	_machine.position = (Vector2(size.x * 0.5 - SlotMachine.BOX.x * 0.5 * k0, 0) / k0).round() * k0 + Vector2(0, (floorf(size.y) - SlotMachine.BOX.y) * k0)
	_machine.view = Rect2((Vector2(-dim_margin, 0) - _machine.position) / k0, Vector2(size.x + 2.0 * dim_margin, size.y) / k0)
	_machine._font = _font;_machine.loud = loud
	_machine.fans = equipped.duplicate()
	_machine.reveal_pet = k
	_machine.reveal_note = "" if not _res.is_empty() else ("새 펫을 만났어요!" if last_new else ("중복 · 자동 분해로 조각 +%d" % _auto_frag if _auto_n > 0 else "중복 · %d마리째" % counts.get(k, 0)))
	_slot.add_child(_machine)
	_machine.finished.connect(_slot_done, CONNECT_ONE_SHOT)
	var g := grade_of(k)
	_machine.play(SlotMachine.make_grid(g, _grng, g == 6 and _grng.randf() < 0.25))

func _slot_done(_info: Dictionary) -> void:
	_slot.queue_free()
	_slot = null; _machine = null
	if equipped.is_empty(): equip(last_pet)      # 일하는 펫이 하나도 없으면 방금 온 펫이 바로 조개를 맡는다. 직접 넣어야 하는 줄 몰라 펫을 놀리지 않게
	if not _res.is_empty(): _show_result()
	queue_redraw()

func _draw_gacha_tab(body: Rect2) -> void:
	if show_odds: _draw_odds(body); return
	if not _res.is_empty(): _draw_result(body); return
	var b := body.position
	draw_texture(_u("gacha"), b)
	for i in 2:      # 등불이 흔들린다
		var k := 0.20 + 0.05 * sin(_clock * 7.0 + i * 2.0) + 0.03 * sin(_clock * 17.0 + i)
		draw_texture_rect(_t("room/halo"), Rect2(b + [Vector2(42, 38), Vector2(196, 38)][i] - Vector2(36, 36), Vector2(72, 72)), false, Color(1.0, 0.74, 0.36, k))
	draw_texture(_u("rim2"), b)
	_txt("펫 뽑기", b + Vector2(119, 22), 12, Color("4a2810"), true, 80)
	_btn("odds", Rect2(b.x + 9, b.y + 9, 48, 23), "확률", "blue")
	_chip(Rect2(b.x + 238 - 9 - 62, b.y + 10, 62, 18), "%d" % pearl_total)
	# SS 확정까지
	var gr := Rect2(b.x + 1, b.y + 189, 236, 18)
	_gauge(gr, float(pity) / PITY, "fill_gold")
	draw_texture(_u("star"), gr.position + Vector2(7, 3))
	_shade_txt("SS 확정까지 %d번" % (PITY - pity), gr.get_center() + Vector2(0, 4), 10, Color.WHITE, true, 200)
	# 뽑기 단추 둘
	for i in 2:
		var cost: int = [COST, COST10][i]
		var ok := pearl_total >= cost
		var pb := Rect2(b.x + 1 + i * 119, b.y + 210, 117, 48)
		_btn(["pull", "pull10"][i], pb, "", ["teal", "red"][i], ok)
		_shade_txt(["1번 뽑기", "10번 뽑기"][i], Vector2(pb.get_center().x, pb.position.y + 19), 14, Color("fffbe8") if ok else Color("e4d8c8"), true, 110)
		_pearl_at(Vector2(pb.get_center().x - 22, pb.position.y + 31), Color.WHITE if ok else Color(0.8, 0.8, 0.8))
		_shade_txt("%d개" % cost if ok else "모자라요", Vector2(pb.get_center().x - 13, pb.position.y + 35), 12, Color("fff0b0") if ok else Color("e4d8c8"), false, 60)
	# 방금 뽑은 펫
	var lr := Rect2(b.x + 1, b.y + 262, 236, 49)
	_nine("paper", lr, 8.0)
	if last_pet == "":
		_txt("진주로 새 펫을 만나 보세요", lr.get_center() + Vector2(0, 4), 12, MUTED, true, 220)
	else:
		var g := grade_of(last_pet)
		draw_rect(Rect2(lr.position + Vector2(5, 5), Vector2(44, 39)), THEME[g][2])
		draw_rect(Rect2(lr.position + Vector2(6, 6), Vector2(42, 37)), THEME[g][1])
		_portrait(last_pet, Rect2(lr.position + Vector2(6, 6), Vector2(42, 37)))
		_txt("방금 뽑은 펫", lr.position + Vector2(56, 18), 10, MUTED, false, 90)
		_txt("%s  %s" % [NAME[last_pet], GRADE_NAME[g]], lr.position + Vector2(56, 36), 12, INK, false, 110)
		var note := "새 펫!" if last_new else ("분해 +%d" % _auto_frag if _auto_n > 0 else "%d마리째" % counts.get(last_pet, 0))
		_nine("btn_gold" if last_new else "night", Rect2(lr.end.x - 64, lr.position.y + 13, 56, 22), 7.0)
		_txt(note, Vector2(lr.end.x - 36, lr.position.y + 27), 10, Color("5a2c08") if last_new else CREAM, true, 54)
	if _slot == null and _ad_ready("pull"): _ad("pull", Rect2(b.x + 1, b.y + 315, 236, 26), "공짜로 1번 뽑기", "펫 공짜 뽑기 1번", func(): pearl_total += COST;return pull())
	else:
		_txt("겹친 펫은 보관함에서 조각으로 바꿔요", Vector2(b.x + 119, b.y + 324), 10, MUTED, true, 230)
		_txt("진주는 낚시·탐험·펫이 캐서 얻어요", Vector2(b.x + 119, b.y + 338), 10, MUTED, true, 230)

## 10번 결과: 같은 펫은 한 장으로 합쳐 xN으로, 등급 높은 순. 카드가 한 장씩 번쩍 뒤집힌다
func _draw_result(body: Rect2) -> void:
	var pr := body.grow_individual(-1, 0, -1, -1)
	_nine("night", pr, 8.0)
	_shade_txt("10번 뽑기 결과", Vector2(pr.get_center().x, pr.position.y + 21), 14, Color("ffe6a0"), true, 200)
	var per := mini(4, maxi(1, _res.size()))
	var rows := ceili(_res.size() / 4.0)
	var top := pr.position.y + 32 + floorf((3 - rows) * 36.0)
	var cnt := {}
	var fresh := 0
	for i in _res.size():
		var e: Dictionary = _res[i]
		cnt[grade_of(e.k)] = cnt.get(grade_of(e.k), 0) + e.n
		if e.new: fresh += 1
		var in_row := mini(4, _res.size() - i / 4 * 4) if rows > 1 else per
		var cr := Rect2(floorf(pr.get_center().x - in_row * 28.5 + 1.5) + (i % 4) * 57.0, top + (i / 4) * 74.0, 54, 70)
		if i >= _res_shown:
			draw_texture_rect_region(_u("card"), cr, Rect2(7 * 54, 0, 54, 70))
			_txt("?", cr.position + Vector2(27, 34), 16, Color("a89c90"), true, 40)
			continue
		var age: float = _clock - float(e.get("at", -9.0))
		_clip = cr.grow(8.0)
		_card_face(e.k, cr, e.n, false)
		_clip = Rect2()
		if e.new:
			draw_rect(Rect2(cr.position + Vector2(11, 40), Vector2(32, 11)), Color("c8283c"))
			_txt("NEW", cr.position + Vector2(27, 49), 10, Color("fff4c0"), true, 40)
		if age < 0.22: draw_rect(cr, Color(1, 1, 1, 1.0 - age / 0.22))
		var hg := grade_of(e.k)
		if hg >= 3 and age < 0.8:      # 높은 등급은 빛알이 터지고 둘레가 물든다
			var u := age / 0.8;var ink: Color = THEME[hg][3];var many := 10 + hg * 4;Stage.glow(self, pr, cr.get_center(), 40.0 + 10.0 * hg, Color(ink, 0.7 * (1.0 - u)))
			for n in many: var d := Vector2.from_angle(TAU * n / many + 0.2);draw_rect(Rect2((cr.get_center() + d * (20.0 + (26.0 + 7.0 * hg) * (1.0 - pow(1.0 - u, 3.0)) * (1.0 if n % 2 else 0.7))).round(), Vector2(2, 2)), Color(ink.lerp(Color.WHITE, 0.5 if n % 2 else 0.1), 1.0 - u))
	var parts: Array = []
	for g in range(6, -1, -1):
		if cnt.has(g): parts.append("%s %d" % [GRADE_NAME[g], cnt[g]])
	var done := _res_shown >= _res.size()
	if done:
		_txt("  ".join(parts), Vector2(pr.get_center().x, pr.end.y - 56), 12, Color("fff0d1"), true, pr.size.x - 10)
		_txt(("새 펫 %d마리" % fresh if fresh > 0 else "새 펫 없음") + (" · 자동 분해로 조각 +%d" % _auto_frag if _auto_n > 0 else ""), Vector2(pr.get_center().x, pr.end.y - 38), 10, Color("ffe07a") if fresh > 0 else Color("a8b4d8"), true, pr.size.x - 10)
	_txt("누르면 닫혀요" if done else "누르면 한꺼번에 보여요", Vector2(pr.get_center().x, pr.end.y - 14), 10, Color(0.80, 0.86, 1.0, 0.65 + 0.35 * sin(_clock * 4.0)), true, 200)

func _draw_odds(body: Rect2) -> void:
	var pr := body.grow_individual(-1, 0, -1, -1)
	_nine("paper", pr, 8.0)
	_txt("등급별 확률", Vector2(pr.position.x + 12, pr.position.y + 21), 14, INK, false, 120)
	_btn("odds_close", Rect2(pr.end.x - 56, pr.position.y + 5, 50, 23), "닫기", "red")
	for g in 7:
		var n := pets_of(g).size()
		var rr := Rect2(pr.position.x + 6, pr.position.y + 34 + (6 - g) * 37.0, pr.size.x - 12, 34)
		_nine("night", rr, 7.0)
		draw_rect(Rect2(rr.position + Vector2(4, 4), Vector2(38, 26)), THEME[g][2])
		draw_rect(Rect2(rr.position + Vector2(5, 5), Vector2(36, 24)), THEME[g][1])
		_shade_txt(GRADE_NAME[g], rr.position + Vector2(23, 22), 14, THEME[g][3], true, 36)
		draw_rect(Rect2(rr.position + Vector2(50, 22), Vector2(rr.size.x - 60, 5)), Color(0, 0, 0, 0.45))
		draw_rect(Rect2(rr.position + Vector2(50, 22), Vector2(maxf(2.0, (rr.size.x - 60) * sqrt(GRADE_P[g] / GRADE_P[0])), 5)), THEME[g][2])
		_txt("%s%%" % String.num(GRADE_P[g], 1), rr.position + Vector2(50, 16), 12, CREAM, false, 60)
		_txt("%d종 · 한 마리 %s%%" % [n, String.num(GRADE_P[g] / n, 2)], rr.position + Vector2(108, 16), 10, Color("a8b4d8"), false, 116)
	_txt("같은 등급 안에서는 모두 같은 확률이에요", Vector2(pr.get_center().x, pr.end.y - 27), 10, MUTED, true, pr.size.x - 10)
	_txt("SS 이상이 안 나오면 %d번째는 SS 확정" % PITY, Vector2(pr.get_center().x, pr.end.y - 12), 10, MUTED, true, pr.size.x - 10)

func _gacha_press(p: Vector2) -> bool:
	if show_odds:
		if rects.get("odds_close", Rect2()).grow(4).has_point(p): show_odds = false; queue_redraw()
		return true
	if _clock - _tapped < 0.25 and (rects.get("pull", Rect2()).has_point(p) or rects.get("pull10", Rect2()).has_point(p)): _tapped = _clock; return true
	if rects.get("pull", Rect2()).has_point(p): pull(); return true
	if rects.get("pull10", Rect2()).has_point(p): pull10(); return true
	if rects.get("odds", Rect2()).grow(6).has_point(p): show_odds = true; queue_redraw(); return true
	return false

# ───────── 도면 탭: 중복 펫 분해 → 조각, 조각+진주로 도면 제작 ─────────
static func frag_of(k: String) -> int:
	return FRAG[grade_of(k)]

func can_dismantle(k: String) -> bool:
	return counts.get(k, 0) >= 2          # 처음 얻은 1마리는 도감용이라 분해 불가

func dismantle(k: String) -> bool:
	if not can_dismantle(k): return false
	counts[k] -= 1
	frags += frag_of(k)
	plan_msg = "%s 분해! 조각 +%d" % [NAME[k], frag_of(k)]
	state_changed.emit()
	return true

## 범위 안 등급의 중복(처음 1마리는 남김)을 한꺼번에 분해했을 때의 [마리 수, 조각]
func bulk_preview() -> Vector2i:
	var n := 0
	var f := 0
	for k in PETS:
		var extra: int = counts.get(k, 0) - 1
		if extra > 0 and grade_of(k) <= bulk_grade:
			n += extra; f += extra * frag_of(k)
	return Vector2i(n, f)

func dismantle_bulk() -> bool:
	var pv := bulk_preview()
	if pv.x <= 0: return false
	for k in PETS:
		if counts.get(k, 0) > 1 and grade_of(k) <= bulk_grade: counts[k] = 1
	frags += pv.y
	box_msg = "일괄 분해! %d마리 · 조각 +%d" % [pv.x, pv.y]
	state_changed.emit()
	return true

func can_craft(k: String) -> bool:
	var g := grade_of(k)
	return BP_COST.has(g) and frags >= BP_COST[g][0] and pearl_total >= BP_COST[g][1]

func craft(k: String) -> bool:
	if not can_craft(k): return false
	var c: Array = BP_COST[grade_of(k)]
	frags -= c[0]; pearl_total -= c[1]
	last_new = counts.get(k, 0) == 0
	counts[k] = counts.get(k, 0) + 1
	last_pet = k
	_sync_owned()
	plan_msg = "%s 완성! 펫을 얻었어요" % NAME[k]
	state_changed.emit()
	return true

func _draw_plans_tab(body: Rect2) -> void:
	var b := body.position
	draw_texture(_u("blueprint"), b)
	var k := plan_sel
	var g := grade_of(k)
	var c: Array = BP_COST[g]
	var line := _u("line_" + k)
	var s := line.get_size() * clampf(floorf(minf(106.0 / line.get_width(), 112.0 / line.get_height()) * 4.0) / 4.0, 1.0, 1.5)
	var ink := Color("d8ecff")
	# 왼쪽: 설계 그림과 치수선
	var mid := b + Vector2(64, 76)
	var o := (mid - s * 0.5).round()
	draw_texture_rect(line, Rect2(o, s), false)
	var faint := Color(0.80, 0.92, 1.0, 0.75)
	draw_rect(Rect2(o.x, b.y + 139, s.x, 1), faint)
	draw_rect(Rect2(o.x, b.y + 136, 1, 7), faint)
	draw_rect(Rect2(o.x + s.x - 1, b.y + 136, 1, 7), faint)
	for q in [Vector2(10, 14), Vector2(118, 14), Vector2(10, 130), Vector2(118, 130)]:
		draw_rect(Rect2(b + q - Vector2(3, 0), Vector2(7, 1)), faint)
		draw_rect(Rect2(b + q - Vector2(0, 3), Vector2(1, 7)), faint)
	var sweep := fposmod(_clock * 0.35, 1.6)      # 위에서 아래로 훑는 빛
	if sweep < 1.0: draw_rect(Rect2(b.x + 8, b.y + 10 + roundf(sweep * 126.0), 112, 1), Color(0.85, 1.0, 1.0, 0.55 * sin(sweep * PI)))
	# 오른쪽: 이름, 능력, 재료
	var x := b.x + 128
	draw_rect(Rect2(x, b.y + 17, 16 + 6 * GRADE_NAME[g].length(), 14), THEME[g][2])
	_txt(GRADE_NAME[g], Vector2(x + 8 + 3 * GRADE_NAME[g].length(), b.y + 28), 12, Color("1c120c"), true, 40)
	_shade_txt(NAME[k], Vector2(x + 21 + 6 * GRADE_NAME[g].length(), b.y + 29), 12, Color.WHITE, false, 84)
	var ly := b.y + 45
	for part in PetEffects.desc(k).split("  ", false):
		for one in _wrapped(part, 100.0, 10): _txt(one, Vector2(x, ly), 10, ink, false, 104);ly += 12
	var have_f: bool = frags >= c[0]
	var have_p: bool = pearl_total >= c[1]
	draw_texture(_t("icon/frag16"), Vector2(x - 3, b.y + 80))
	_txt("%d / %d" % [frags, c[0]], Vector2(x + 14, b.y + 92), 12, Color("9affc8") if have_f else Color("ffb0a0"), false, 90)
	_pearl_at(Vector2(x + 5, b.y + 105))
	_txt("%d / %d" % [pearl_total, c[1]], Vector2(x + 14, b.y + 109), 12, Color("9affc8") if have_p else Color("ffb0a0"), false, 90)
	_btn("buy", Rect2(x - 2, b.y + 114, 86, 28), "만들기" if can_craft(k) else "재료 부족", "gold", can_craft(k))
	# 가운데 줄: 알림이나 가진 재료
	var sr := Rect2(b.x + 1, b.y + 153, 236, 20)
	_nine("slate", sr, 7.0)
	if plan_msg != "": _txt(plan_msg, sr.get_center() + Vector2(0, 4), 10, Color("ffe07a"), true, 230)
	else: _txt("도면을 골라 펫을 직접 만들 수 있어요", sr.get_center() + Vector2(0, 4), 10, CREAM, true, 230)
	# 도면 모음
	var list := bp_pets()
	var lv := Rect2(b.x + 1, b.y + 176, 236, 166)
	rects["list"] = lv
	_clip = lv
	_plan_max = maxf(0.0, ceili(list.size() / 4.0) * 63.0 + 3.0 - lv.size.y)
	plan_scroll = clampf(plan_scroll, 0.0, _plan_max)
	for n in list.size():
		var p: String = list[n]
		var cr := Rect2(lv.position.x + 3 + (n % 4) * 57.0, lv.position.y + 2 + (n / 4) * 63.0 - plan_scroll, 54, 60)
		if cr.end.y < lv.position.y or cr.position.y > lv.end.y: continue
		var aff := can_craft(p)
		_cr(_u("plan"), cr, Rect2((1 if plan_sel == p else (2 if aff else 0)) * 54, 0, 54, 60))
		_portrait(p, Rect2(cr.position + Vector2(3, 3), Vector2(48, 40)), false, Color.WHITE if aff or plan_sel == p else Color(0.62, 0.74, 0.92, 0.75))
		_ctxt(GRADE_NAME[grade_of(p)], cr.position + Vector2(6, 14), 10, THEME[grade_of(p)][3], false, 30)
		if counts.get(p, 0) >= 1: _cr(_u("check"), Rect2(cr.position + Vector2(42, 4), Vector2(9, 9)), Rect2(0, 0, 9, 9))
		_ctxt(SHORT.get(p, NAME[p]), cr.position + Vector2(27, 53), 10, Color.WHITE, true, 60)
		var cost: Array = BP_COST[grade_of(p)]
		_crect(Rect2(cr.position + Vector2(5, 55), Vector2(44, 2)), Color(0, 0, 0, 0.6))
		_crect(Rect2(cr.position + Vector2(5, 55), Vector2(44.0 * clampf(float(frags) / float(cost[0]), 0.0, 1.0), 2)), Color("7cf0c0") if aff else Color("ffd84c"))
		rects["bp:" + p] = cr.intersection(lv)
	_scroll_bar(lv, plan_scroll, _plan_max)
	_clip = Rect2()
func _scroll_bar(lv: Rect2, at: float, most: float) -> void:
	if most <= 0.0: return
	var h := maxf(14.0, lv.size.y * lv.size.y / (lv.size.y + most))
	_crect(Rect2(lv.end.x - 4, lv.position.y, 3, lv.size.y), Color(0.20, 0.10, 0.05, 0.35))
	_crect(Rect2(lv.end.x - 4, lv.position.y + (lv.size.y - h) * at / most, 3, h), Color("e8a63c"))
## 너비에 맞춰 낱말 단위로 줄을 나눈다
func _wrapped(s: String, w: float, fs: int) -> Array:
	var out: Array = []
	var line := ""
	for word in s.split(" ", false):
		var tried := word if line == "" else line + " " + word
		if line != "" and _font.get_string_size(tried, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w: out.append(line);line = word
		else: line = tried
	if line != "": out.append(line)
	return out

var _used_cache := {}
## 가만히 선 펫의 몸이 차지하는 칸. head면 윗몸만 잰다
func _body(k: String, head := false) -> Rect2:
	var key := k + ("^" if head else "")
	if not _used_cache.has(key): var tex := _strip(k, "idle");var s := tex.get_height();_used_cache[key] = Rect2(tex.get_image().get_region(Rect2i(0, 0, s, int(_body(k).position.y + _body(k).size.y * 0.45) if head else s)).get_used_rect())
	return _used_cache[key]

static func bp_pets() -> Array:
	return PETS.filter(func(k): return BP_COST.has(grade_of(k)))

func _plans_press(p: Vector2) -> bool:
	for k in bp_pets():
		if rects.get("bp:" + k, Rect2()).has_point(p): plan_sel = k; plan_msg = ""; queue_redraw(); return true
	if plan_sel != "" and rects.get("buy", Rect2()).has_point(p): craft(plan_sel); queue_redraw(); return true
	return false

# ───────── 보관함 탭: 가진 펫 보기, 장착/빼기, 분해 ─────────
func get_leader() -> String:
	if equipped.has(leader): return leader
	return equipped[0] if equipped.size() > 0 else ""

func set_leader(k: String) -> bool:
	if counts.get(k, 0) < 1: return false
	if not equipped.has(k) and not equip(k): return false
	leader = k; box_msg = "%s 대표 지정!" % NAME[k]
	state_changed.emit()
	return true

func equip(k: String) -> bool:
	if counts.get(k, 0) < 1 or equipped.has(k): return false
	if equipped.size() >= 3: box_msg = "슬롯이 가득 찼어요. 먼저 빼 주세요"; return false
	equipped.append(k)
	if equipped.size() == 1: leader = k
	_reset_pets(); box_msg = "%s 장착!" % NAME[k]
	state_changed.emit()
	return true

func unequip(k: String) -> bool:
	if not equipped.has(k): return false
	var was := get_leader() == k
	equipped.erase(k)
	if was: leader = equipped[0] if equipped.size() > 0 else ""
	_reset_pets(); box_msg = "%s 뺐어요" % NAME[k]
	state_changed.emit()
	return true

# ───────── 보관함: 4열 소형 도감 카드 + 펫 상세 화면 ─────────
## 등급별 [카드 위색, 아래색, 테두리색, 반짝이색]. D 회색 · C 녹색 · B 파랑 · A 보라 · S 금 · SS 붉은색 · SSS 흑보라+금테
const THEME := [
	[Color("4b4f58"), Color("2b2e35"), Color("9aa0ab"), Color("d4d8e0")],
	[Color("2f6b45"), Color("173b27"), Color("5fcf86"), Color("b6ffcf")],
	[Color("2c5c9a"), Color("142f55"), Color("4aa3ff"), Color("b5dcff")],
	[Color("6a3aa8"), Color("361a5c"), Color("b886ff"), Color("e5ccff")],
	[Color("a07a1c"), Color("55400b"), Color("ffd24a"), Color("fff0a0")],
	[Color("a02c2c"), Color("501010"), Color("ff5a4a"), Color("ffb09a")],
	[Color("2a1244"), Color("0b0416"), Color("e8bf4a"), Color("ffe7a0")],
]
const BOX_COLS := 4
const BOX_CW := 54.0
const BOX_CH := 70.0
const BOX_GAP := 3.0
var detail := false            # 보관함에서 펫 상세 화면이 열려 있음(box_sel이 보고 있는 펫)

## 보관함 목록 순서: 가진 펫이 앞(높은 등급부터), 못 얻은 펫은 뒤(높은 등급부터)
func box_order() -> Array:
	var out: Array = PETS.duplicate()
	out.reverse()
	var have: Array = out.filter(func(k): return counts.get(k, 0) >= 1)
	var none: Array = out.filter(func(k): return counts.get(k, 0) < 1)
	return have + none

func _draw_box_tab(body: Rect2) -> void:
	if detail and box_sel != "":
		_draw_detail(body)
		return
	detail = false
	var b := body.position
	_box_head(b)
	var lv := Rect2(b.x + 1, b.y + 28, 236, 250)
	rects["list"] = lv
	_clip = lv
	draw_rect(lv, Color(0.17, 0.09, 0.05, 0.42))
	var order := box_order()
	var rows := ceili(order.size() / float(BOX_COLS))
	var pitch := BOX_CH + BOX_GAP
	_box_max = maxf(0.0, rows * pitch + 3.0 - lv.size.y)
	box_scroll = clampf(box_scroll, 0.0, _box_max)
	for n in order.size():
		var k: String = order[n]
		var cr := Rect2(lv.position.x + 3 + (n % BOX_COLS) * (BOX_CW + BOX_GAP), lv.position.y + 3 + (n / BOX_COLS) * pitch - box_scroll, BOX_CW, BOX_CH)
		if cr.end.y < lv.position.y or cr.position.y > lv.end.y: continue
		if box_sel == k: _crect(cr.grow(1), CREAM)
		_card_face(k, cr, counts.get(k, 0), true)
		rects["bx:" + k] = cr.intersection(lv)
	_scroll_bar(lv, box_scroll, _box_max)
	_clip = Rect2()
	_draw_bulk_panel(Rect2(b.x + 1, b.y + 281, 236, 61))
## 맨 위 띠: 도감을 얼마나 모았는지와 가진 조각
func _box_head(b: Vector2, x0 := 1.0) -> void:
	var r := Rect2(b.x + x0, b.y + 1, 237 - x0, 24)
	_nine("slate", r, 7.0)
	if box_msg != "":
		_txt(box_msg, r.get_center() + Vector2(0, 4), 10, Color("ffe07a"), true, r.size.x - 10)
		return
	_txt("도감 %d/%d" % [owned.size(), PETS.size()], r.position + Vector2(9, 16), 12 if x0 < 9.0 else 10, CREAM, false, 80)
	var left := r.position.x + (76 if x0 < 9.0 else 60)
	_gauge(Rect2(left, r.position.y + 6, r.end.x - 58 - left, 12), float(owned.size()) / PETS.size(), "fill_gold")
	draw_texture(_t("icon/frag16"), Vector2(r.end.x - 52, r.position.y + 4))
	_txt("%d" % frags, Vector2(r.end.x - 35, r.position.y + 16), 10, CREAM, false, 40)

## 펫 카드 한 장(54×70). 못 만난 펫은 회색 카드에 그림자와 ?로
func _card_face(k: String, cr: Rect2, have: int, marks: bool) -> void:
	var g := grade_of(k)
	var known := have >= 1
	_cr(_u("card"), cr, Rect2((g if known else 7) * 54, 0, 54, 70))
	if known: _card_fx(k, Rect2(cr.position + Vector2(4, 4), Vector2(46, 45)))
	_portrait(k, Rect2(cr.position + Vector2(4, 4), Vector2(46, 45)), known, Color.WHITE if known else Color(0.05, 0.04, 0.05, 0.92))
	if not known: _ctxt("?", cr.position + Vector2(27, 35), 16, Color("b8a898"), true, 30)
	if known and g >= 4:      # 높은 등급 카드에는 가끔 빛이 스친다
		var x := fposmod(_clock * 60.0 + cr.position.x * 0.9 + cr.position.y * 0.5, 260.0) - 20.0
		if x < 64.0:
			for i in 23: _crect(Rect2(cr.position.x + x - i, cr.position.y + 4 + i * 2, 6, 2).intersection(cr.grow(-4)), Color(1, 1, 1, 0.28))
	if known: _crect(Rect2(cr.position + Vector2(4, 5), Vector2(4 + 5 * GRADE_NAME[g].length(), 11)), Color(0.06, 0.03, 0.06, 0.62))
	_ctxt(GRADE_NAME[g], cr.position + Vector2(6, 15), 10, Color(0, 0, 0, 0.6) if known else Color(0, 0, 0, 0.4), false, 30)
	_ctxt(GRADE_NAME[g], cr.position + Vector2(6, 14), 10, THEME[g][3] if known else Color("9a8e84"), false, 30)
	if marks and equipped.has(k):
		_cr(_u("check"), Rect2(cr.position + Vector2(41, 5), Vector2(9, 9)), Rect2(0, 0, 9, 9))
		if get_leader() == k: _cr(_u("crown"), Rect2(cr.position + Vector2(21, 4), Vector2(11, 7)), Rect2(0, 0, 11, 7))
	if have >= 2:
		var t := "x%d" % have
		_crect(Rect2(cr.end.x - 7 - 5 * t.length(), cr.position.y + 40, 4 + 5 * t.length(), 10), Color(0.06, 0.03, 0.06, 0.80))
		_ctxt(t, Vector2(cr.end.x - 5 - 5 * t.length(), cr.position.y + 49), 10, Color("ffe08a"), false, 26)
	var nm: String = SHORT.get(k, NAME[k]) if known else "???"
	_ctxt(nm, cr.position + Vector2(27, 63), 10, Color("4a2c18") if known else Color("c0b4a8"), true, 60)

## 겹친 펫 정리: 위 줄에 범위와 자동 분해 스위치, 아래 줄에 한꺼번에 분해
func _draw_bulk_panel(dr: Rect2) -> void:
	var pv := bulk_preview()
	var armed := Time.get_ticks_msec() / 1000.0 - _bulk_arm < 3.0
	_nine("paper", dr, 8.0)
	var rg := Rect2(dr.position.x + 5, dr.position.y + 4, 112, 25)
	_btn("bx_range", rg, "범위 D~%s" % GRADE_NAME[bulk_grade] if bulk_grade > 0 else "범위 D만", "blue")
	var ra := Rect2(rg.end.x + 3, rg.position.y, 111, 25)
	rects["bx_auto"] = ra
	_txt("자동 분해", ra.position + Vector2(8, 17), 12, INK, false, 70)
	draw_texture_rect_region(_u("switch"), Rect2(ra.end.x - 32, ra.position.y + 6, 26, 14), Rect2(26 if auto_on else 0, 0, 26, 14))
	var lb := "분해할 겹친 펫이 없어요"
	if pv.x > 0: lb = ("한 번 더 누르면 분해해요! 조각 +%d" % pv.y) if armed else ("겹친 펫 %d마리 분해 → 조각 +%d" % [pv.x, pv.y])
	_btn("bx_bulk", Rect2(dr.position.x + 5, dr.position.y + 31, 226, 26), lb, "red" if armed else "teal", pv.x > 0)

# ── 상세 화면 ──
func _hash(i: int, salt: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(salt) * 78.233) * 43758.5453, 1.0)

## 큰 무대의 뒤: 등급마다 다른 풍경과 받침(뽑기에서 만난 그 풍경이다)
func _draw_hero_bg(hr: Rect2, k: String, have: int) -> void:
	if have < 1: draw_texture_rect(_u("hero_7"), hr, false);return
	var g := grade_of(k);var area := hr.grow(-3.0);var foot := Vector2(hr.get_center().x, hr.end.y - 16.0);var edge: Color = THEME[g][3]
	draw_rect(hr, Color("1d0e07"));draw_rect(hr.grow(-1), Color("c9963a"));draw_rect(hr.grow(-2), Color("3a2212"))
	Stage.back(self, area, k, _clock, 1.0, foot.y, 1.0, 0.12);Stage.air(self, area, k, _clock, 1.0, foot.y, true)
	Stage.glow(self, area, foot - Vector2(0, 46), 66.0 + 3.0 * sin(_clock * 1.8), Color(edge.lerp(Color.WHITE, 0.25), 0.42))
	var stone: Color = THEME[g][0].lerp(Color("6a5a50"), 0.35)      # 받침: 돌 두 단과 등급 빛깔의 윗면
	for q in [[62.0, 7.0, Color(0, 0, 0, 0.45), 4.0], [57.0, 5.0, stone.darkened(0.62), 4.0], [55.0, 3.0, stone.darkened(0.30), 4.0], [55.0, 1.0, stone, 4.0], [52.0, 0.0, stone.lightened(0.35), 4.0], [48.0, 0.0, THEME[g][2].darkened(0.28), 3.0], [38.0, 0.0, THEME[g][2].lerp(Color("fff6dc"), 0.18), 2.0]]: SlotRoom.oval(self, foot + Vector2(0, q[1]), q[0], q[2], q[3])
	if g >= 4: for i in 2: var u := fposmod(_clock * 0.5 + i * 0.5, 1.0);Stage.ring(self, area, foot, 40.0 + 58.0 * u, 1.0, Color(edge.lerp(Color.WHITE, 0.4), 0.9 * (1.0 - u)), 0.24)      # 받침에서 번져 나가는 빛
## 펫을 두르는 등급의 기운. 자르는 칸(_clip) 안에만 그린다
func _card_fx(k: String, r: Rect2) -> void:
	var g := grade_of(k);var t := _clock + r.position.x * 0.013 + r.position.y * 0.007;var ink: Color = THEME[g][3]
	if g < 2: return
	for i in [0, 0, 3, 4, 6, 8, 9][g]:
		var u := fposmod(t * (0.22 + 0.07 * (i % 3)) + _hash(i, g), 1.0);var p := (r.position + Vector2(4.0 + _hash(i, g + 3) * (r.size.x - 10.0) + sin(t * 1.7 + i) * 2.0, r.size.y - 4.0 - u * (r.size.y - 8.0))).round();var a := sin(u * PI)
		match g:
			2: _crect(Rect2(p, Vector2(2, 2)), Color(0.85, 1, 1, 0.75 * a))
			5: _crect(Rect2(p, Vector2(1 + i % 2, 1 + i % 2)), Color([Color("ffb04a"), Color("ff6a2a"), Color("ffe08a")][i % 3], a))
			_:
				if i % 2 == 0: _crect(Rect2(p, Vector2.ONE), Color(ink.lerp(Color.WHITE, 0.4), a))
				else: var n := roundf(2.4 * a);_crect(Rect2(p.x - n, p.y, n * 2.0 + 1.0, 1), Color(ink.lerp(Color.WHITE, 0.55), a));_crect(Rect2(p.x, p.y - n, 1, n * 2.0 + 1.0), Color(ink.lerp(Color.WHITE, 0.55), a))

func _arrow_btn(r: Rect2, left: bool, key: String) -> void:
	_btn(key, r, "", "gold")
	var t := _u("left")
	draw_texture_rect(t, Rect2((r.get_center() - Vector2(4, 8.0)).round(), Vector2(8.0 if left else -8.0, 14)), false)

func _draw_detail(body: Rect2) -> void:
	var k := box_sel
	var have: int = counts.get(k, 0)
	var g := grade_of(k)
	var b := body.position
	_btn("d_back", Rect2(b.x + 1, b.y, 54, 26), "뒤로", "blue")
	_box_head(b, 57.0)
	# 큰 무대에 선 펫
	var hr := Rect2(b.x, b.y + 28, 238, 152)
	_draw_hero_bg(hr, k, have)
	var used := _body(k);var s := _strip(k, "idle").get_height()
	var foot := hr.end.y - 16.0;foot += clampf(hr.position.y + 4.0 - (foot - (s - used.position.y) * 2.0), 0.0, (s - used.end.y) * 2.0)      # 떠 있는 펫은 머리가 잘리지 않게 내린다
	_clip = hr.grow(-2)
	_put(k, Vector2(hr.get_center().x - s, foot - s * 2.0).round(), 2.0, have >= 1, Color.WHITE if have >= 1 else Color(0.04, 0.03, 0.04, 0.93))
	_clip = Rect2()
	if have < 1: _shade_txt("?", hr.get_center() + Vector2(0, 10), 16, Color("c8bcb0"), true, 24)
	else: Stage.air(self, hr.grow(-3), k, _clock, 1.0, hr.end.y - 16.0, false)
	var gl: String = GRADE_NAME[g]
	_nine("night", Rect2(hr.position + Vector2(8, 8), Vector2(18 + 8 * gl.length(), 22)), 7.0)
	_txt(gl, hr.position + Vector2(17 + 4 * gl.length(), 23), 14, THEME[g][3], true, 40)
	if equipped.has(k):
		_nine("night", Rect2(hr.end.x - 76, hr.position.y + 7, 69, 30 if get_leader() == k else 17), 7.0)
		draw_texture(_u("check"), Vector2(hr.end.x - 19, hr.position.y + 10))
		_shade_txt("일하는 중", Vector2(hr.end.x - 68, hr.position.y + 19), 10, Color("b8fff0"), false, 60)
		if get_leader() == k:
			draw_texture(_u("crown"), Vector2(hr.end.x - 20, hr.position.y + 24))
			_shade_txt("대표", Vector2(hr.end.x - 45, hr.position.y + 32), 10, Color("ffe07a"), false, 30)
	_arrow_btn(Rect2(hr.position.x + 7, hr.get_center().y - 20, 24, 44), true, "d_prev")
	_arrow_btn(Rect2(hr.end.x - 31, hr.get_center().y - 20, 24, 44), false, "d_next")
	# 이름판
	var nr := Rect2(b.x + 1, b.y + 182, 236, 36)
	_nine("slate", nr, 7.0)
	_txt(NAME[k] if have >= 1 else "아직 만나지 못한 펫", Vector2(b.x + 119, nr.position.y + 17), 14, CREAM, true, 220)
	_txt("%d마리 · 일하면 시간당 진주 +%.2f" % [have, RATE[g]] if have >= 1 else "뽑기나 도면으로 만날 수 있어요", Vector2(b.x + 119, nr.position.y + 30), 10, Color("a8b4d8"), true, 226)
	# 대표 능력
	var er := Rect2(b.x + 1, b.y + 220, 236, 87)
	_nine("paper", er, 8.0)
	draw_texture(_u("crown"), er.position + Vector2(10, 10))
	_txt("대표 능력", er.position + Vector2(26, 18), 12, Color("a8641c"), false, 80)
	var y := er.position.y + 35
	if have >= 1:
		for ln in PetEffects.desc(k).split("  ", false):
			for one in _wrapped(ln, 214.0, 12): _txt(one, Vector2(er.position.x + 11, y), 12, INK, false, 220);y += 16
		_txt("대표로 정한 펫 한 마리의 능력만 살아나요", Vector2(er.position.x + 11, er.end.y - 10), 10, MUTED, false, 220)
	else:
		_txt("만나면 능력을 볼 수 있어요", Vector2(b.x + 119, er.position.y + 52), 12, MUTED, true, 220)
	# 아래 단추 셋
	var by := b.y + 310
	var eq := equipped.has(k)
	_btn("bx_equip", Rect2(b.x + 1, by, 77, 32), "쉬게 하기" if eq else "일 보내기", "blue" if eq else "teal", have >= 1)
	var is_l := get_leader() == k
	_btn("bx_leader", Rect2(b.x + 80, by, 77, 32), "대표예요" if is_l else "대표로", "gold", have >= 1 and not is_l)
	var ok := can_dismantle(k)
	_btn("bx_dis", Rect2(b.x + 159, by, 78, 32), "분해 +%d" % frag_of(k) if ok else "분해 못 해요", "red", ok, 12 if ok else 10, 5.0 if ok else 0.0)
	if ok: draw_texture(_t("icon/frag16"), Vector2(b.x + 162, by + 6))

func _detail_step(d: int) -> void:
	var order := box_order()
	var i := order.find(box_sel)
	if i < 0: return
	box_sel = order[posmod(i + d, order.size())]
	box_msg = ""
	queue_redraw()

func _box_press(p: Vector2) -> bool:
	if detail:
		if rects.get("d_back", Rect2()).has_point(p): detail = false; box_msg = ""; queue_redraw(); return true
		if rects.get("d_prev", Rect2()).grow(8).has_point(p): _detail_step(-1); return true
		if rects.get("d_next", Rect2()).grow(8).has_point(p): _detail_step(1); return true
		if box_sel != "" and rects.get("bx_equip", Rect2()).has_point(p):
			if equipped.has(box_sel): unequip(box_sel)
			else: equip(box_sel)
			queue_redraw(); return true
		if box_sel != "" and rects.get("bx_leader", Rect2()).has_point(p):
			set_leader(box_sel); queue_redraw(); return true
		if box_sel != "" and rects.get("bx_dis", Rect2()).has_point(p):
			if dismantle(box_sel): box_msg = plan_msg
			queue_redraw(); return true
		return false
	if rects.get("bx_range", Rect2()).has_point(p):
		bulk_grade = (bulk_grade + 1) % 4; _bulk_arm = -100.0; box_msg = ""; state_changed.emit(); queue_redraw(); return true
	if rects.get("bx_bulk", Rect2()).has_point(p):
		if bulk_preview().x <= 0: box_msg = "분해할 중복 펫이 없어요"
		elif Time.get_ticks_msec() / 1000.0 - _bulk_arm < 0.3: pass      # 한 번 누르려다 두 번 닿은 손은 확인으로 치지 않는다
		elif Time.get_ticks_msec() / 1000.0 - _bulk_arm < 3.0: dismantle_bulk(); _bulk_arm = -100.0
		else: _bulk_arm = Time.get_ticks_msec() / 1000.0
		queue_redraw(); return true
	if rects.get("bx_auto", Rect2()).has_point(p):
		auto_on = not auto_on; box_msg = "자동 분해 %s (D~%s 중복)" % ["켬" if auto_on else "끔", GRADE_NAME[bulk_grade]]; state_changed.emit(); queue_redraw(); return true
	for k in PETS:
		if rects.get("bx:" + k, Rect2()).has_point(p): box_sel = k; detail = true; box_msg = ""; queue_redraw(); return true
	return false
