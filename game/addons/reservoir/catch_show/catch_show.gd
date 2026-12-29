extends RefCounted
## 잡은 뒤 연출의 지휘자. main.gd가 재는 동안(phase catch)과 결과(phase result)에 매 프레임 부른다. 수치·보상·저장은 건드리지 않는다.
const STAGE := preload("res://addons/reservoir/catch_show/stage.gd")
const MEASURE := preload("res://addons/reservoir/catch_show/measure.gd")
const CARD := preload("res://addons/reservoir/catch_show/card.gd")
const AFTER := preload("res://addons/reservoir/catch_show/after.gd")
const ART := preload("res://addons/reservoir/shop_restyle.gd")
var stage: Node2D
var rig := STAGE.RIG.new()
var twin := STAGE.RIG.new()      # 돋보기 속의 물고기
var swim := STAGE.RIG.new()      # 카드 속의 물고기
var heard := {}
var dt := 0.0
var first := false      # 도감에 처음 오르는 물고기
var swimmer: Array = []
var swim_at := Vector2.ZERO
var stars := {}      # 종마다 별자리로 이을 윤곽
var past := {}      # 고른 뒤의 짧은 장면
var gone := false      # 카드에서 물고기가 이미 나갔다
var mute := false      # 지난 화면을 이어 그리는 동안. 이미 낸 소리를 또 내지 않는다
var last := -1.0

func ready(m) -> void:
	if is_instance_valid(stage): return
	stage = STAGE.new();var host: Node = m.get_tree().get_first_node_in_group("hires_layer");(host if host != null else m).add_child(stage)
const ALWAYS := ["land", "drops", "pop", "ripple", "twinkle", "dust", "tape", "reel", "clasp", "blade", "digit", "float", "dial", "tag", "name", "grade", "star", "seal", "wave", "wave_in", "bucket"]
const BY_GRADE := [[], ["lap"], ["grow"], ["column", "plume"], ["lap", "aurora"]]
const BY_OWNER := [["fall", "mist", "cloud", "bolt"], ["fall"], ["shard"], ["cloud", "bolt"], ["halo", "halo_big"], ["hole"]]
func warm(m) -> void:
	var g := int(m.S.grade);var sp := int(m.S.sp);STAGE.warm(ALWAYS + BY_GRADE[g] + ["board_%d" % g, "card_%d" % g, CARD.view(m)] + (BY_OWNER[m.CATALOG.scenery(sp)] if sp % 20 == 19 else []))
	ready(m);stage.prime(m)
	if g == 4 or m.CATALOG.base(sp) == 59: outline(m, sp)      # 별자리와 유리 조각이 따라갈 윤곽
## 한 번만 울리는 때. t가 0을 넘는 순간 참이다
func cue(key: String, t: float) -> bool:
	if mute or t < 0.0 or heard.has(key): return false
	heard[key] = true;return t < 0.4
func snd(m, name: String, db := -4.0, pitch := 1.0) -> void: m.audio_feedback.sound(m, "cs_" + name, db, pitch)
## 재는 판이나 결과 카드가 떠 있는지
func covers(m) -> bool: return (m.S.phase == "catch" and float(m.S.t) >= float(m.S.get("netEnd", INF))) or (m.S.phase == "result" and m.S.get("ok", false))
## 위 표시줄과 아래 단추 사이(칸)
func area(m) -> Rect2:
	var top: float = (m.top_y + 74.0) / STAGE.DOT;var low: float = (m.get_viewport_rect().size.y - 108.0 - m.bot_pad + (36.0 if m.S.phase == "catch" else 0.0)) / STAGE.DOT
	return Rect2(0, top, 360, low - top)
## 받은 것의 그림
func icon(m, key: String) -> Texture2D:
	match key:
		"pouch": return STAGE.tex("pouch_s")
		"soul": return m.V.tool_icons.get("soul", m.icons["scale"])
		"star": return STAGE.tex("star_s")
	return m.icons[key]
## 카드에 놓을 줄들. 줄마다 [그림, 글, 왼쪽에서 떨어진 자리]를 담고, 짧은 것은 한 줄에 나란히 놓는다
func rows(m) -> Array:
	var all: Array = ([["m_book", "도감 첫 발견!"]] if first else []) + m.S.get("extras", []);var room := 150.0 if m.S.get("rank", "") != "" and not m.S.get("tutFish", false) else 205.0;var out: Array = [];var x := 0.0
	for one in all:
		var wide: float = 17.0 + minf(m._text_w(one[1], 10), room - 17.0) + 6.0
		if out.is_empty() or x + wide > room + 6.0: out.append([]);x = 0.0
		out[-1].append([one[0], one[1], x]);x += wide
	return out
func begin(m) -> void: heard = {};past = {};swimmer = [];last = -1.0;rig.reset(-1.0);twin.reset(-1.0)
func _open(m, t: float) -> void:
	ready(m);stage.begin(m);dt = clampf(t - last, 0.0, 0.05) if last >= 0.0 else 0.016;last = t

func draw_measure(m) -> void:
	if m.S.t < m.S.netEnd: return
	_open(m, m.S.t);MEASURE.draw(m, self, stage, m.S.t - m.S.netEnd)
func draw_card(m) -> void:
	if not heard.has("card"): heard = {"card": true};last = -1.0;swim.reset(1.0)
	_open(m, m.result_t);var D: float = STAGE.DOT
	if m.result_t < 0.20 and m.S.has("catchEnd"):      # 물결이 덮칠 때까지 재던 판이 그대로 있다. 글씨는 물결보다 위에 그려지므로 먼저 거둔다
		var words: int = m.text_items.size();var marks: int = m.ui_commands.size();mute = true;MEASURE.draw(m, self, stage, m.S.catchEnd - m.S.netEnd + m.result_t);mute = false;m.text_items.resize(words);m.ui_commands.resize(marks)
		stage.sink(roundf(stage.tall * pow(m.result_t / 0.20, 2.0)) if CARD.intro(m) > 0.0 else 0.0)
	CARD.draw(m, self, stage, m.result_t)
	var spot := CARD.place(self, m);var high: float = 404.0 - spot[1] - spot[2];m.result_rect = Rect2(13, (spot[0] + 16.0) * D, 244, (high - 28.0) * D)
	if m.result_t < CARD.intro(m) + 0.28: m.ui_rects.erase("keep");m.ui_rects.erase("rel");return
	if m.menu_open: m.ui_rects.erase("keep");m.ui_rects.erase("rel");return      # 펼친 메뉴와 자리가 겹치므로 메뉴를 닫을 때까지 비켜 준다
	if m.rooms.active: m.rooms.ui.draw_result(m, m.rooms, m.result_rect);return
	_choices(m, (spot[0] + high + (4.0 if m.S.newRec else -4.0)) * D)
## 보관통에 얼마나 차는지, 그리고 넣기와 놓아주기
func _choices(m, y: float) -> void:
	var S: Dictionary = m.S;var cap: float = m.bag_cap();var now: float = m.bag_weight();var after := now + float(S.weight);var over: bool = float(S.weight) > cap - now
	var r := Rect2(15, y, 240, 21);m._ui_style_box(m.hud_reference_style, r)
	m._text("보관통", Vector2(24, y + 14), 10, Color("fff0d1"));var bar := Rect2(62, y + 7, 104, 7);m._ui_rect(bar.grow(1), Color("120d09"));m._ui_rect(bar, Color("3a2c20"))
	var a := clampf(now / cap, 0.0, 1.0);var b := clampf(after / cap, 0.0, 1.0);var ink: Color = m._wcol(a);m._ui_rect(Rect2(bar.position, Vector2(roundf(104.0 * a), 7)), ink);m._ui_rect(Rect2(bar.position, Vector2(roundf(104.0 * a), 1)), ink.lightened(0.3))
	m._ui_rect(Rect2(bar.position + Vector2(roundf(104.0 * a), 0), Vector2(maxf(2.0, roundf(104.0 * (b - a))), 7)), Color(Color("e0503c") if over else Color("b8f5a8"), 0.6 + 0.4 * sin(m.ui_clock * 7.0)))
	m._text("%s / %s" % [m._wtxt(after), m._wtxt(cap)], Vector2(248 - m._text_w("%s / %s" % [m._wtxt(after), m._wtxt(cap)], 10), y + 14), 10, Color("ff9d86") if over else Color("fff0d1"))
	y += 25.0;m.ui_rects.keep = Rect2(15, y, 118, 34);m.ui_rects.rel = Rect2(137, y, 118, 34)
	ART.draw_art(m, "button", m.ui_rects.keep);ART.draw_art(m, "card", m.ui_rects.rel)
	m._text("어깨에 메기" if over else "보관통에 넣기", m.ui_rects.keep.get_center() + Vector2(0, 5), 12, Color("fff0d1"), true, 104);m._text("놓아주기", m.ui_rects.rel.get_center() + Vector2(0, 5), 12, Color("4a3422"), true, 104)

## 넣기·메기·놓아주기를 고른 순간. 카드가 내려가고 물고기가 제 갈 길로 간다
func after(m, kind: String) -> void:
	if m.S.get("phase", "") != "result" or swimmer.is_empty(): return
	past = {"kind": kind, "S": m.S, "since": m.ui_clock, "card": m.result_t, "at": swim_at, "k": CARD.fit(STAGE.size_of(m, int(m.S.sp)), CARD.grand(m, m.tier_of(m.S.lf))), "face": 1.0 if swim.yaw < PI * 0.5 else -1.0};heard = {"card": true};last = -1.0
func draw_after(m) -> void:
	if past.is_empty(): return
	var t: float = m.ui_clock - float(past.since)
	if t > float(AFTER.LONG[past.kind]) or m.scene != "fish" or m.S.phase in ["catch", "result"]: past = {};return
	_open(m, t)
	if t < 0.30:      # 카드는 글씨 없이 아래로 떨어진다
		var now: Dictionary = m.S;var words: int = m.text_items.size();var marks: int = m.ui_commands.size();m.S = past.S;gone = true;mute = true;CARD.draw(m, self, stage, float(past.card) + t);gone = false;mute = false;m.S = now;m.text_items.resize(words);m.ui_commands.resize(marks);stage.sink(roundf(stage.tall * 1.1 * pow(t / 0.30, 2.0)), 1.0 - t / 0.30)
	AFTER.draw(m, self, stage, past, t)

## 별자리로 이을 물고기 윤곽(그림 칸을 0~1로)
func outline(m, sp: int) -> PackedVector2Array:
	if stars.has(sp): return stars[sp]
	var look: Array = STAGE.skin(m, sp, 0.0);var img: Image = look[0].get_image();var src: Rect2 = look[1];var back: bool = STAGE.BODY.faces_left(sp);var up: Array = [];var down: Array = []
	if img.is_compressed(): img.decompress()
	for i in 8:
		var u := (i + 0.35) / 7.7;var x := int(src.position.x + src.size.x * ((1.0 - u) if back else u));var a := -1;var b := -1
		for y in int(src.size.y):
			if img.get_pixel(clampi(x, 0, img.get_width() - 1), int(src.position.y) + y).a > 0.5:
				if a < 0: a = y
				b = y
		if a >= 0: up.append(Vector2(u, a / src.size.y));down.push_front(Vector2(u, b / src.size.y))
	stars[sp] = PackedVector2Array(up + down);return stars[sp]
