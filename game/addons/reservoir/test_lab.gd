extends RefCounted
# 테스트 낚시터: 폰에서 낚시터·시간·물고기·낚시대·몸짓을 버튼으로 골라 바로 확인한다.
# 열려 있는 동안 저장하지 않고(development_preview), 닫으면 원래 상태로 되돌린다.
const CATALOG = preload("res://addons/reservoir/regional_catalog.gd")
const SETTINGS = preload("res://addons/reservoir/settings65.gd")
const MOVES: = [["tell", "질주"], ["turn", "돌진"], ["nose", "잠수"], ["rise", "점프"], ["sulk", "버티기"], ["circle", "맴돌기"], ["thrash", "몸부림"], ["skim", "수면"], ["clone", "분신"], ["beat", "박자"], ["storm", "폭풍"], ["spike", "충격"]]
const HOURS: = [["아침", 8.0], ["낮", 13.0], ["저녁", 18.5], ["밤", 23.0]]
const INK: = Color("382619")
const ROW: = 18.0

var active: = false
var folded: = false
var sp: = 0
var grade: = 0
var move_i: = 0
var loop_on: = false
var guard: = true
var acts: = []
var panel: = Rect2()
var snap: = {}

func open(m) -> void:
	snap = {"region": m.active_region, "rod": m.rod_lv, "enh": m.rod_enh.duplicate(), "tut": m.TUT.duplicate(true), "dev": m.development_preview, "stock": m.pond_stock}
	m.settings_open = false;m.set_view = "main";m.development_preview = true
	active = true;folded = false;loop_on = false
	sp = m.active_region * 20;grade = 0
	m.holding = false
	_enter_region(m, m.active_region)

func close(m) -> void:
	if not active: return
	active = false;loop_on = false
	m.active_region = snap.region;m.rod_lv = snap.rod;m.rod_enh = snap.enh
	m.TUT = snap.tut;m._save_tut();m.development_preview = snap.dev;m.pond_stock = snap.stock
	m.holding = false;m._layout();m._switch_scene("fish")

func _enter_region(m, i: int) -> void:
	m.active_region = i;sp = i * 20 + posmod(sp, 20)
	m._layout();m._switch_scene("fish");m.holding = false

func remove(m) -> void:
	m.S = {"phase": "idle"};m.parts.clear();m.holding = false;m.msg = "";m.set_anim("idle")

func summon(m) -> void:
	var star: int = CATALOG.star_of(sp)
	m.S = {"phase": "wait", "star": star, "grade": grade, "fakes": [], "bare": false, "bait_id": 0, "owner": false, "owner_region": m.active_region,
		"sp": sp, "lf": 1.0, "size": 1, "judge": "GREAT", "len": float(m.FISH_LEN[sp])}
	m.parts.clear();m.start_fight()
	m.S.dist = 72.0;m.S.fx = 150.0;m.S.fy = m.WATER + 30.0
	m.msg = ""
	if loop_on: force(m, MOVES[move_i][0])

# 고른 몸짓을 바로 시작한다 (전조가 있는 몸짓은 전조부터)
func force(m, beh: String) -> void:
	if m.S.get("phase", "") != "fight": return
	m.S.fakeTell = false;m.S.fakeRest = false;m.S.chain = false;m.S.spikeWarn = 0.0;m.S.spike = 0.0
	match beh:
		"tell": m.S.beh = "tell";m.S.bt = 0.7
		"turn": m.S.beh = "turn";m.S.bt = 0.45
		"nose": m.S.beh = "nose";m.S.bt = 0.6;m.S.diveDir = -1 if randf() < 0.5 else 1
		"rise": m.S.beh = "rise";m.S.bt = 0.6
		"sulk", "circle", "thrash", "skim": m._start_early_extra(beh)
		"clone":
			m.S.beh = "clone";m.S.bt = 2.4;m.S.cloneT = 0.0;m.S.cloneReal = randi() % 3
			m.S.cloneSub = "run";m.S.cloneSw = 0.7
		"beat": m.rhythm.start(m)
		"storm": m.rhythm.start_storm(m)
		"spike": m.S.beh = "swim";m.S.bt = 2.0;m.S.spikeWarn = m.fight_telegraph.SPIKE_WARNING
	m.S.warningDuration = m.S.bt
	m.holding = false

# 매 프레임: 장력·거리를 안전 범위에 가둬 몸짓만 계속 볼 수 있게 한다
func guard_fight(m) -> void:
	if not guard: return
	m.S.tension = minf(m.S.tension, 85.0);m.S.slack = minf(m.S.slack, 2.0);m.S.dist = clampf(m.S.dist, 15.0, 85.0)

func on_fail(m, text: String) -> void:
	m.show_toast("실패 · " + text, Color("ffb3a0"));remove(m)

func on_catch(m) -> void:
	m.show_toast("성공 · 기록 안 함", Color("b8f5a0"));remove(m)

func next_loop(m) -> bool:
	if not (active and loop_on and m.S.get("phase", "") == "fight"): return false
	force(m, MOVES[move_i][0]);return true

func _btn(m, r: Rect2, label: String, id: String, on: bool = false) -> void:
	SETTINGS.button(m, r, label)
	if on: m._ui_rect(r.grow(-2), Color(1.0, 0.86, 0.3, 0.38))
	acts.append([r, id])

func draw(m, h: float) -> void:
	if not active or m.settings_open: return
	acts.clear()
	var ph: float = 24.0 if folded else 8.0 + 8.0 * (ROW + 2.0)
	panel = Rect2(3, h - ph - 3, 264, ph)
	if folded:
		m._ui_rect(panel, Color(0.04, 0.06, 0.1, 0.8))
		_btn(m, Rect2(panel.position.x + 3, panel.position.y + 2, 80, 20), "▲ 테스트", "fold")
		_btn(m, Rect2(panel.end.x - 53, panel.position.y + 2, 50, 20), "나가기", "exit")
		return
	m._ui_rect(panel, Color(0.04, 0.06, 0.1, 0.62))
	var x0: float = panel.position.x + 4
	var y: float = panel.position.y + 4
	var bw: float = 25.0
	# 낚시터
	m._text("낚시터", Vector2(x0, y + 13), 9, Color.WHITE)
	for i in 5: _btn(m, Rect2(x0 + 44 + i * 28, y, bw, ROW), str(i + 1), "region%d" % i, m.active_region == i)
	y += ROW + 2
	# 시간
	m._text("시간", Vector2(x0, y + 13), 9, Color.WHITE)
	for i in HOURS.size(): _btn(m, Rect2(x0 + 44 + i * 52, y, 49, ROW), HOURS[i][0], "hour%d" % i)
	y += ROW + 2
	# 물고기
	m._text("물고기", Vector2(x0, y + 13), 9, Color.WHITE)
	_btn(m, Rect2(x0 + 44, y, 26, ROW), "◀", "sp-")
	m._text("%s  ★%d" % [m.FISH_NAME[sp], CATALOG.star_of(sp)], Vector2(x0 + 44 + 26 + 66, y + 13), 9, Color.WHITE, true, 124)
	_btn(m, Rect2(x0 + 44 + 26 + 132 + 2, y, 26, ROW), "▶", "sp+")
	y += ROW + 2
	# 등급 / 낚시대
	m._text("등급", Vector2(x0, y + 13), 9, Color.WHITE)
	for i in 5: _btn(m, Rect2(x0 + 44 + i * 28, y, bw, ROW), str(i), "grade%d" % i, grade == i)
	y += ROW + 2
	m._text("낚시대", Vector2(x0, y + 13), 9, Color.WHITE)
	_btn(m, Rect2(x0 + 44, y, 26, ROW), "◀", "rod-")
	m._text("Lv%d" % m.rod_lv, Vector2(x0 + 44 + 26 + 18, y + 13), 9, Color.WHITE, true, 34)
	_btn(m, Rect2(x0 + 44 + 26 + 36, y, 26, ROW), "▶", "rod+")
	m._text("강화", Vector2(x0 + 162, y + 13), 9, Color.WHITE)
	_btn(m, Rect2(x0 + 184, y, 22, ROW), "-", "enh-")
	m._text(str(m.forge_lv), Vector2(x0 + 214, y + 13), 9, Color.WHITE, true, 20)
	_btn(m, Rect2(x0 + 224, y, 22, ROW), "+", "enh+")
	y += ROW + 2
	# 몸짓
	m._text("몸짓", Vector2(x0, y + 13), 9, Color.WHITE)
	_btn(m, Rect2(x0 + 44, y, 26, ROW), "◀", "mv-")
	m._text(MOVES[move_i][1], Vector2(x0 + 44 + 26 + 30, y + 13), 9, Color.WHITE, true, 56)
	_btn(m, Rect2(x0 + 44 + 26 + 60, y, 26, ROW), "▶", "mv+")
	_btn(m, Rect2(x0 + 164, y, 40, ROW), "재생", "play")
	_btn(m, Rect2(x0 + 206, y, 42, ROW), "반복", "loop", loop_on)
	y += ROW + 2
	# 소환 / 없애기 / 보호
	_btn(m, Rect2(x0, y, 62, ROW), "소환", "summon")
	_btn(m, Rect2(x0 + 66, y, 62, ROW), "없애기", "remove")
	_btn(m, Rect2(x0 + 132, y, 116, ROW), "끊김 방지 " + ("켬" if guard else "끔"), "guard", guard)
	y += ROW + 2
	_btn(m, Rect2(x0, y, 80, ROW), "▼ 접기", "fold")
	_btn(m, Rect2(x0 + 168, y, 80, ROW), "나가기", "exit")

# 눌림을 처리했으면 true (낚시 조작으로 새어 나가지 않게 한다)
func press(m, pos: Vector2) -> bool:
	if not active: return false
	if m.settings_open or m.lesson_open or m.gear_rect.has_point(pos): return false
	for a in acts:
		if a[0].has_point(pos):
			_act(m, a[1]);m.play("ui", -8.0);return true
	if panel.has_point(pos): return true
	return m.S.get("phase", "") != "fight"

func _act(m, id: String) -> void:
	if id.begins_with("region"): _enter_region(m, int(id.substr(6)))
	elif id.begins_with("hour"): m.environment.set_hour(HOURS[int(id.substr(4))][1])
	elif id.begins_with("grade"):
		grade = int(id.substr(5))
		if m.S.get("phase", "") == "fight": m.S.grade = grade
	elif id == "sp-" or id == "sp+":
		var base: int = m.active_region * 20
		sp = base + posmod(sp - base + (1 if id == "sp+" else -1), 20)
	elif id == "rod-" or id == "rod+": m.rod_lv = posmod(m.rod_lv + (1 if id == "rod+" else -1), 6)
	elif id == "enh-": m.forge_lv = maxi(0, m.forge_lv - 1)
	elif id == "enh+": m.forge_lv = mini(m.ROD_MAX[m.rod_lv], m.forge_lv + 1)
	elif id == "mv-" or id == "mv+": move_i = posmod(move_i + (1 if id == "mv+" else -1), MOVES.size())
	elif id == "play":
		if m.S.get("phase", "") != "fight": summon(m)
		force(m, MOVES[move_i][0])
	elif id == "loop": loop_on = not loop_on
	elif id == "summon": summon(m)
	elif id == "remove": remove(m)
	elif id == "guard": guard = not guard
	elif id == "fold": folded = not folded
	elif id == "exit": close(m)
