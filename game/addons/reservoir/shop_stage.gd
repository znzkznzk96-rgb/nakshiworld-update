extends RefCounted
# 마을 상점의 무대(2.38): 가게 안 풍경, 주인과 말풍선, 천막 술과 등불, 떠다니는 것들, 화면이 열리고 바뀌는 움직임.
# 무엇을 얼마에 파는지와 자리는 상점 코드가 정하고, 여기서는 둘레와 움직임만 맡는다. 그림은 automation/shop_art/*.py가 만든다.
const Art = preload("res://addons/reservoir/shop_restyle.gd")
const DARK := Color("2a160c")
const CREAM := Color("fff4d8")
const BAND := 118.0      # 풍경이 보이는 가장 큰 높이
const CLOTH_H := 24.0
# 주인: 그림, 서는 자리(왼쪽 아래)
const KEEPER := {"work": ["k_bait", 18.0], "up": ["k_up", 14.0], "forge": ["k_work", 12.0], "aqua": ["k_aqua", 24.0], "museum": ["k_museum", 14.0], "hall": ["keeper_chief", 14.0], "harbor": ["keeper_captain", 14.0], "pet": ["", 0.0], "quest": ["keeper_chief", 12.0], "pass": ["keeper_captain", 14.0], "cash": ["", 0.0]}
const GLOW := {"brew": Color("a48cff"), "expo": Color("5affdc"), "work": Color("ffb45e"), "up": Color("ffd98a"), "forge": Color("ff7a2e"), "aqua": Color("8ff4ff"), "hall": Color("ffe09a"), "museum": Color("ffcf7a"), "harbor": Color("ffe9b0"), "pet": Color("ffc98a"), "mail": Color("ffd98a"), "guide": Color("ffcf7a"), "quest": Color("fff0b0"), "bag": Color("ffdc9a"), "dex": Color("ffdf9a"), "set": Color("ffe9b0"), "pass": Color("ffd28a"), "cash": Color("ffc98a")}
const SHADE := {"brew": Color("120a24"), "expo": Color("0e161b"), "work": Color("1d0f08"), "up": Color("24140b"), "forge": Color("17131a"), "aqua": Color("0a2a33"), "hall": Color("211408"), "museum": Color("1c0b12"), "harbor": Color("1a3f63"), "pet": Color("2a170c"), "mail": Color("14202c"), "guide": Color("1a0c06"), "quest": Color("2c4a24"), "bag": Color("3a2412"), "dex": Color("10261c"), "set": Color("12222c"), "pass": Color("2a2448"), "cash": Color("160b22")}      # 판 옆으로 살짝 보이는 그늘
const LINES := {
	"work": {"hi": ["어서 와요! 오늘은 뭘 잡았어요?", "싱싱할 때 가져와야 제값이에요!", "저울은 벌써 준비해 뒀어요."], "clean": ["비늘조각은 대장간에서 써요.", "한 번 손질하면 되돌릴 수 없어요!"], "buyback": ["아쉬우면 다시 데려가도 돼요."], "sold": ["고마워요! 물이 참 좋네요.", "이런 건 언제든 환영이에요!", "또 와요, 기다릴게요!"], "buy": ["잘 생각했어요!"], "poor": ["비늘이 조금 모자라요."]},
	"up": {"hi": ["오늘은 입질이 좋겠구먼.", "장비가 반이라네, 허허.", "천천히 둘러보게나."], "bait": ["미끼는 넉넉히 챙기게.", "낚시터마다 잘 듣는 게 따로 있지."], "pouches": ["뭐가 들었는지는 열어 봐야 알지."], "gear_sell": ["안 쓰는 건 내가 사겠네."], "sold": ["좋은 값에 쳐줬네."], "buy": ["좋은 걸 골랐구먼!", "아껴 쓰게나.", "큰 놈 잡거든 보여 주게!"], "poor": ["비늘이 조금 모자라구먼."]},
	"forge": {"hi": ["어디, 낚싯대 좀 볼까?", "불은 늘 뜨겁게!", "마음에 드는 걸로 골라 봐."], "upgrade": ["숨을 고르고, 단번에!", "실패도 각오해야 강해진다고."], "robot": ["이 녀석, 제법 똑똑해."], "buy": ["좋아, 맡겨 둬!", "튼튼하게 만들어 줄게!"], "sold": ["좋아!"], "poor": ["비늘이 모자라. 더 낚아 와."]},
	"aqua": {"hi": ["안녕! 다들 잘 지내고 있어.", "오늘도 물이 참 맑아!", "물고기들이 반가워하네!"], "manage": ["누구를 데려다 놓을까?"], "buy": ["와, 넓어졌다!", "물고기들이 좋아하겠다!"], "sold": ["고마워!"], "poor": ["비늘이 조금 모자라."]},
	"hall": {"hi": ["어장은 우리 마을의 밥줄이라네.", "쉬는 동안에도 물고기는 자란다네.", "어장을 관리해 보게!"], "buy": ["마을이 한결 좋아졌구먼!", "고맙네, 다들 기뻐할 걸세."], "sold": ["고맙네."], "poor": ["비늘이 조금 모자라는구먼."]},
	"museum": {"hi": ["기록은 오래 남는 법이지요.", "어떤 물고기를 만나셨습니까?", "조심히 다뤄 주시지요."], "buy": ["귀한 자료군요!"], "sold": ["귀한 자료군요!"], "poor": ["아직은 이르군요."]},
	"harbor": {"hi": ["곧 배가 들어옵니다!", "오늘은 바람이 좋군요.", "더 큰 배면 손님도 늘지요."], "buy": ["출항 준비 완료!", "손님이 더 많이 오겠어요!"], "sold": ["고맙습니다!"], "poor": ["비늘이 조금 모자랍니다."]},
	"mail": {"hi": ["끼룩! 편지 왔어요.", "끼룩끼룩, 배달이요!", "바람 타고 왔지요."], "news": ["마을 소식도 챙겨 왔어요."], "gift": ["선물은 안 떨어뜨렸어요!"], "read": ["찬찬히 읽어 봐요."], "buy": ["끼룩! 잘 받았죠?", "또 배달 올게요!"], "none": ["오늘은 조용하네요."]},
	"guide": {"hi": ["뭐든 물어봐!", "어디가 궁금해?", "내가 다 적어 뒀어."], "topics": ["골라 봐, 짧게 알려 줄게."], "article": ["천천히 읽어 봐.", "그림이랑 같이 보면 쉬워."]},
	"quest": {"hi": ["오늘도 부탁하네!", "할 일이 많구먼, 허허.", "마을이 자네 덕을 보네."], "week": ["한 주 동안 천천히 하게."], "main": ["자네 모험이 다 적혀 있다네."], "buy": ["수고했네! 받아 가게.", "역시 믿음직하구먼!"], "chest": ["허허, 다 해냈구먼!"]},
	"pass": {"hi": ["오늘도 배에 실어 볼까요!", "낚은 만큼 실립니다.", "만선이 되는 날까지, 출항!"], "buy": ["잘 실었습니다!", "배가 묵직해졌군요!"], "full": ["만선입니다, 만선!"], "lock": ["금색 줄은 곧 열립니다."]},
	"cash": {"hi": ["구경은 공짜야!", "오늘의 상자는 챙겼어?", "천천히 둘러봐."], "buy": ["자, 선물이야!", "내일 또 와!"], "lock": ["조금만 기다려 줘. 곧 열릴 거야!"]},
}
# 들어설 때 종소리에 곁들이는 그 가게의 소리(이미 있는 소리를 작게)
const HUM := {"forge": ["hammer", -17.0], "aqua": ["bubbles", -15.0], "harbor": ["gull1", -17.0], "work": ["water", -20.0]}
var shop := ""
var still := false       # 검사에서 자리 잡은 뒤의 모습만 볼 때
var t0 := -10.0          # 가게에 들어온 때
var tab := ""
var tab_t := -10.0       # 칸을 바꾼 때
var tab_from := 0        # 미끄러져 들어올 쪽
var say := ""
var say_t := -10.0
var cheer_t := -10.0     # 기뻐하는 때
var left_t := -10.0      # 가게를 나온 때
var band := 0.0
var floor_y := 0.0
var clock := 0.0
var rng := RandomNumberGenerator.new()
var saved: Array = []
var first_command := 0
var first_text := 0
var body_command := 0    # 판과 머리판 다음, 내용이 시작하는 곳
var body_text := 0
var panel := Rect2()
var roof := -1.0         # 풍경이 시작하는 높이(음수면 재화 칸 바로 아래)
var bits: Array = []     # 떠다니는 것 {p, v, t, life, kind}
var bit_wait := 0.0
var opened := {}         # 떠 있는 창과 뜬 때
var keeper_rect := Rect2()
var cat_rect := Rect2()
var cat_t := -10.0
static var tex := {}
static var soft: Dictionary = {}
static func sheet(name: String) -> Texture2D:
	if not tex.has(name): tex[name] = load("res://art/shops/%s.png" % name)
	return tex[name]

## 이름만 가진 틀. 그릴 때 가게 옷을 입은 그림으로 바뀐다(main._ui_style_box)
static func style(name: String) -> StyleBoxTexture:
	if not soft.has(name): soft[name] = StyleBoxTexture.new();soft[name].set_meta("art", name)
	return soft[name]

# ── 자리 잡기: 위에는 재화 칸, 그 아래 풍경, 그 아래 판
func top(m) -> float: return roof if roof >= 0.0 else m.top_y + 71.0
func fit(m, h: float, want: float, ceiling := -1.0) -> Rect2:
	roof = ceiling;var room: float = h - top(m) - 10.0 - (62.0 if m.tour.active(m) else 0.0);var height := minf(want, room - CLOTH_H);var free := room - height
	var b: float = free if free < 96.0 else minf(BAND, 96.0 + (free - 96.0) * 0.5)
	return Rect2(8, roundf(top(m) + b), 254, height)
func roomy() -> bool: return band >= 58.0

# ── 들어서고 나오기
func enter(m, name: String) -> void:
	shop = name;t0 = m.ui_clock;tab = "";tab_t = -10.0;say = "";cheer_t = -10.0;bits = [];rng.seed = hash(name) + int(m.ui_clock * 10.0);talk(m, "hi")
	m.audio_feedback.sound(m, "shop_open", -11.0)
	if HUM.has(name): m.audio_feedback.sound(m, HUM[name][0], HUM[name][1], 0.95)
func talk(m, kind: String) -> void:
	var own: Dictionary = LINES.get(shop, {});if not own.has(kind): return
	var pick: Array = own[kind].filter(func(s): return s != say);say = (pick if not pick.is_empty() else own[kind])[rng.randi() % maxi(1, (pick if not pick.is_empty() else own[kind]).size())];say_t = m.ui_clock + (0.35 if kind == "hi" else 0.0)
## 사고팔거나 비늘이 모자랄 때 주인이 반응한다
func react(m, kind: String) -> void:
	if shop == "" or m.V.shop != shop: return
	if kind != "poor": cheer_t = m.ui_clock
	talk(m, kind)
func at_tab(m, name: String, order: int) -> void:
	if name == tab: return
	if tab != "": tab_t = m.ui_clock;tab_from = signi(order - tab_from_order);talk(m, name)
	tab = name;tab_from_order = order
var tab_from_order := 0

# ── 그리기 시작: 풍경을 깔고 틀 옷을 갈아입힌다
func begin(v, m, h: float, r: Rect2, place := "") -> void:
	if place == "": place = "up" if v.shop == "bait" else v.shop      # 예전 미끼 상점은 낚시점 옷을 입는다
	if shop != place: enter(m, place)
	var dt := clampf(m.ui_clock - clock, 0.0, 0.1);clock = m.ui_clock;panel = r;band = r.position.y - top(m);floor_y = r.end.y
	if v.commerce.pending.is_empty(): opened.erase("buy")
	if preload("res://addons/reservoir/market_ui.gd").pending_clean.is_empty(): opened.erase("clean")
	if not m.capture_robot.opened: opened.erase("robot")
	_dress(m)
	_scene(v, m, h, dt)
	first_command = m.ui_commands.size();first_text = m.text_items.size();body_command = first_command;body_text = first_text
## 판과 머리판을 다 그렸다. 여기서부터가 내용이다
func body(m) -> void:
	body_command = m.ui_commands.size();body_text = m.text_items.size()
## 넓게 빈 자리가 있으면 가게 문양을 종이 무늬처럼 옅게 깐다
func _mark_paper(m) -> void:
	if shop in ["aqua", "museum", "pet"]: return
	var spans: Array = []
	for i in range(body_command, m.ui_commands.size()):
		var c: Array = m.ui_commands[i];var r: Rect2 = c[1] if c[0] == "rect" else (c[2] if c[0] in ["texture", "region", "style"] else (c[1] if c[0] == "clip_group" else Rect2()));if r.size.y > 0.0: spans.append([r.position.y, r.end.y])
	for i in range(body_text, m.text_items.size()): spans.append([m.text_items[i][1].y - 10.0, m.text_items[i][1].y + 3.0])
	spans.append([panel.end.y - 8.0, panel.end.y]);spans.sort_custom(func(a, b): return a[0] < b[0]);var low := panel.position.y + 48.0;var from := 0.0;var gap := 0.0
	for q in spans:
		if q[0] - low > gap: gap = q[0] - low;from = low
		low = maxf(low, q[1])
	if gap < 84.0: return
	var pic: Texture2D = m.V._shop_badge(shop);var s := pic.get_size() * (3.0 if gap >= 116.0 else 2.0);m.ui_commands.insert(body_command, ["texture", pic, Rect2((Vector2(135, from + gap * 0.5) - s * 0.5).round(), s), false, Color(0.45, 0.30, 0.18, 0.10), false])
## 다 그린 뒤: 틀을 돌려놓고, 방금 열렸거나 칸을 바꿨으면 움직임을 입힌다
func finish(m) -> void:
	if saved.is_empty(): return
	_undress(m)
	_mark_paper(m);_shine(m);_gleam(m)
	var a: float = m.ui_clock - t0;var b: float = m.ui_clock - tab_t
	if still: pass
	elif a < 0.62: _arrive(m, a)
	elif b < 0.34: _slide(m, b)
	_cloth(m)

func _dress(m) -> void:
	Art.dress = shop;saved = [m.sb_btn, m.sb_panel, m.sb_primary, m.sb_chip, m.hud_reference_style];m.sb_btn = style("card");m.sb_panel = style("panel");m.sb_primary = style("button");m.sb_chip = style("card");m.hud_reference_style = style("header")
func _undress(m) -> void:
	m.sb_btn = saved[0];m.sb_panel = saved[1];m.sb_primary = saved[2];m.sb_chip = saved[3];m.hud_reference_style = saved[4];saved = [];Art.dress = ""

## 가게 안에서 뜨는 창(구매 확인, 모두 손질, 로봇 보관함)도 그 가게 옷을 입고 톡 튀어나온다. wear와 bare 사이에 그린다
func wear(m) -> void:
	if m.V.shop == "" or shop == "" or not saved.is_empty(): return
	_dress(m);first_command = m.ui_commands.size();first_text = m.text_items.size()
func bare(m, name: String) -> void:
	if saved.is_empty(): return
	_undress(m)
	if not opened.has(name): opened[name] = m.ui_clock;m.audio_feedback.sound(m, "shop_slip", -12.0, 0.88)
	var k := clampf((m.ui_clock - float(opened[name])) / 0.22, 0.0, 1.0);if k >= 1.0 or still: return
	var q := [roundf(16.0 * (1.0 - _pop(k))), clampf(k * 2.4, 0.0, 1.0)]
	for i in range(first_command, m.ui_commands.size()):
		var c: Array = m.ui_commands[i];_move(c, [0.0, q[1]] if c[0] == "rect" and c[1].size.x >= 269.0 else q)      # 뒤를 덮는 어둠은 자리를 지킨다
	for i in range(first_text, m.text_items.size()): var it: Array = m.text_items[i];it[1] += Vector2(0, q[0]);it[6] = Color(it[6], it[6].a * q[1])

# ── 풍경
## 그림(폭 400)보다 넓은 화면(펼친 폴드)에서는 그림 끝을 뒤집어 양옆을 잇는다
func _wings(m, name: String, at: float, w: float, y: float, tall: float, from: Rect2) -> void:
	var gap := minf(at + m.ox, 400.0);if gap > 0.0: for q in [[at - gap, 0.0], [at + w, 400.0 - gap]]: m._ui_texture_rect_region(sheet(name), Rect2(q[0], y, -gap, tall), Rect2(q[1], from.position.y, gap, from.size.y))
func _scene(v, m, h: float, dt: float) -> void:
	var y0 := top(m);var wide: float = m.VW + 2.0 * m.ox;var x0: float = -m.ox;var cut := maxf(0.0, m.ox - 65.0);var w := wide - cut * 2.0;var at := x0 + cut;var src_x := 200.0 - 135.0 + at
	var bh := band + 10.0;var fy := panel.end.y - 14.0
	if shop != "pet": m._ui_rect(Rect2(x0 - 1.0, y0, wide + 2.0, h - y0), SHADE[shop])
	else:      # 오두막 창은 이 그림보다 아래층에 그려지므로 창 자리는 비워 둔다
		for q in [Rect2(x0 - 1.0, y0, wide + 2.0, panel.position.y - y0), Rect2(x0 - 1.0, panel.position.y, 9.0 - x0, h - panel.position.y), Rect2(panel.end.x, panel.position.y, x0 + wide + 1.0 - panel.end.x, h - panel.position.y), Rect2(8, panel.end.y, 254, h - panel.end.y)]: m._ui_rect(q, SHADE[shop])
	if shop == "pet": bh -= 9.0;fy = panel.end.y
	m._ui_texture_rect_region(sheet("wall_" + shop), Rect2(at, y0, w, bh), Rect2(src_x, 150.0 - band - 10.0, w, bh));_wings(m, "wall_" + shop, at, w, y0, bh, Rect2(src_x, 150.0 - band - 10.0, w, bh))
	if shop != "pet": m._ui_rect(Rect2(x0, panel.position.y + 10.0, wide, 2), Color(0, 0, 0, 0.35))
	var fh := minf(h - fy, 190.0);m._ui_texture_rect_region(sheet("floor_" + shop), Rect2(at, fy, w, h - fy), Rect2(src_x, 0, w, fh));_wings(m, "floor_" + shop, at, w, fy, h - fy, Rect2(src_x, 0, w, fh))
	_cat(m, h)
	if shop == "harbor" and roomy(): _harbor(m)
	if not roomy(): return
	_lamps(m, y0)
	_life(m, dt)
	_keeper(v, m)
## 판 아래 바닥이 넉넉하면 낚시터의 고양이가 따라와 앉아 있다. 주인이 기뻐하면 같이 폴짝 뛴다
func _cat(m, h: float) -> void:
	cat_rect = Rect2();var room: float = h - panel.end.y
	if shop == "pet" or room < 50.0 or m.tour.active(m): return
	var t: float = m.ui_clock;var joy: float = t - maxf(cheer_t, cat_t);var frame := int(fposmod(t, 3.6) / 3.6 * 16.0) % 16;var air := 0.0      # 앉기 0~15, 두리번 16~27, 폴짝 28~39
	if joy < 1.1: frame = 28 + clampi(int(joy / 1.1 * 12.0), 0, 11);air = sin(clampf((joy - 0.2) / 0.65, 0.0, 1.0) * PI) if joy < 0.85 else 0.0
	elif fposmod(t, 9.0) > 8.0: frame = 16 + clampi(int((fposmod(t, 9.0) - 8.0) * 12.0), 0, 11)
	var foot := roundf(minf(panel.end.y + 58.0, h - 8.0));cat_rect = Rect2(22, foot - 46.0, 48, 48)
	m._ui_rect(Rect2(34.0 + air * 4.0, foot - 2.0, 27.0 - air * 8.0, 3), Color(0, 0, 0, 0.30));m._ui_texture_rect_region(sheet("cat"), cat_rect, Rect2(frame % 8 * 64, frame / 8 * 64, 64, 64))
func ground() -> float: return panel.position.y + 2.0
## 장면 그림의 자리(가로 0~400, 세로 0~150)를 화면 자리로
func spot(x: float, y: float) -> Vector2: return Vector2(x - 65.0, panel.position.y + 10.0 - 150.0 + y)
func _harbor(m) -> void:
	var t: float = m.ui_clock
	for i in 9:      # 물비늘
		var p := spot(66.0 + fposmod(i * 47.0 + t * (3.0 + i % 3), 268.0), 98.0 + (i * 11) % 36);m._ui_rect(Rect2(p.round(), Vector2(5 + i % 4, 1)), Color(1, 1, 1, 0.18 + 0.30 * (0.5 + 0.5 * sin(t * 2.0 + i * 1.9))))
	if not tex.has("ferry"): tex["ferry"] = load("res://art/town/passenger_ferry.png")
	var boat: Texture2D = tex["ferry"];var bob := roundf(sin(t * 1.3) * 1.6);var way: float = 46.0 * (1.0 - _soft(clampf((t - t0) / 1.8, 0.0, 1.0)));var b := spot(150.0, 48.0) + Vector2(roundf(way), bob)
	var hid := maxf(0.0, top(m) + 6.0 - b.y);m._ui_texture_rect_region(boat, Rect2(b + Vector2(0, hid), boat.get_size() - Vector2(0, hid)), Rect2(0, hid, boat.get_width(), boat.get_height() - hid))      # 낮은 화면에서는 굴뚝이 천막 위로 나오지 않게
	m._ui_rect(Rect2(b + Vector2(8, 67 - bob), Vector2(206, 2)), Color(0.85, 0.97, 1.0, 0.35 + 0.15 * sin(t * 2.6)))
	for i in 2:      # 갈매기
		var g := Vector2(fposmod(t * (11.0 + i * 5.0) + i * 150.0, 330.0) - 30.0, top(m) + 30.0 + i * 9.0 + sin(t * 1.4 + i) * 3.0).round();var flap := 1.0 if fposmod(t * 2.6 + i * 0.5, 1.0) < 0.5 else -1.0
		m._ui_rect(Rect2(g, Vector2(3, 1)), Color.WHITE);m._ui_rect(Rect2(g + Vector2(-3, -flap), Vector2(3, 1)), Color("eef6fb"));m._ui_rect(Rect2(g + Vector2(3, -flap), Vector2(3, 1)), Color("eef6fb"));m._ui_rect(Rect2(g + Vector2(3, 0), Vector2(1, 1)), Color("f2a33a"))
	var q := sheet("floor_harbor");m._ui_texture_rect_region(q, Rect2(0.0 - m.ox, ground() - 11.0, 270.0 + 2.0 * m.ox, 22), Rect2(maxf(0.0, 65.0 - m.ox), 28, minf(400.0, 270.0 + 2.0 * m.ox), 22));m._ui_rect(Rect2(-m.ox, ground() - 12.0, 270.0 + 2.0 * m.ox, 1), Color("3b1f10"))
static func _soft(k: float) -> float: return 1.0 - pow(1.0 - k, 3.0)

# ── 등불: 천장에서 늘어져 살랑이고, 빛이 일렁인다
func _lamps(m, y0: float) -> void:
	if shop in ["harbor", "aqua"]: return
	var lamp := sheet("lamp");var glow := sheet("glow");var t: float = m.ui_clock;var ink: Color = GLOW[shop]
	for i in 2:
		var x: float = [106.0, 250.0][i];var len_up: float = 14.0 + i * 5.0;var sway := sin(t * 1.15 + i * 2.1) * 0.07 + 0.35 * exp(-maxf(0.0, t - t0) * 2.2) * sin((t - t0) * 7.0 + i);var c := Vector2(x, y0 + CLOTH_H - 8.0) + Vector2(sin(sway), cos(sway)) * (len_up)
		var flick := 0.5 + 0.08 * sin(t * 7.0 + i * 3.0) + 0.05 * sin(t * 13.0 + i)
		m._ui_texture_rect(glow, Rect2((c + Vector2(-48, -40)).round(), Vector2(96, 96)), false, Color(ink, flick * 0.55))
		m.ui_commands.append(["rotated_texture", lamp, c.round(), -sway])
	if shop == "forge":      # 화덕의 불빛
		var f := spot(255.0, 120.0);var k := 0.42 + 0.12 * sin(t * 9.0) + 0.08 * sin(t * 17.0 + 1.0)
		m._ui_texture_rect(glow, Rect2((f + Vector2(-72, -66)).round(), Vector2(144, 120)), false, Color(Color("ff6a1e"), k))

# ── 떠다니는 것: 불티, 물방울, 먼지, 냉기
func _life(m, dt: float) -> void:
	bit_wait -= dt
	if bit_wait <= 0.0 and bits.size() < 16:
		bit_wait = {"forge": 0.13, "aqua": 0.22, "work": 0.40}.get(shop, 0.34)
		match shop:
			"forge": bits.append({"p": spot(rng.randf_range(246, 266), 122), "v": Vector2(rng.randf_range(-7, 7), rng.randf_range(-34, -20)), "t": 0.0, "life": rng.randf_range(1.2, 2.4), "kind": "ember"})
			"aqua": bits.append({"p": spot([244.0, 262.0, 288.0, 304.0][rng.randi() % 4] + rng.randf_range(-3, 3), 142), "v": Vector2(0, rng.randf_range(-20, -12)), "t": 0.0, "life": 2.1, "kind": "bubble"})
			"work": bits.append({"p": spot(rng.randf_range(222, 256), 118), "v": Vector2(rng.randf_range(-4, 4), rng.randf_range(-7, -4)), "t": 0.0, "life": 2.2, "kind": "mist"})
			"harbor": pass
			_: bits.append({"p": Vector2(rng.randf_range(60, 262), top(m) + rng.randf_range(24, band * 0.8)), "v": Vector2(rng.randf_range(-3, 3), rng.randf_range(-3, 2)), "t": 0.0, "life": rng.randf_range(2.4, 4.2), "kind": "mote"})
	for b in bits: b.t += dt;b.p += b.v * dt;if b.kind == "ember": b.v.x += sin(b.t * 6.0 + b.p.y) * 14.0 * dt
	bits = bits.filter(func(b): return b.t < b.life and b.p.y > top(m) + 8.0)
	for b in bits:
		var k: float = b.t / b.life;var a := clampf(k * 6.0, 0.0, 1.0) * clampf((1.0 - k) * 2.5, 0.0, 1.0);var p: Vector2 = b.p.round()
		match b.kind:
			"ember": m._ui_rect(Rect2(p, Vector2.ONE * (2.0 if k < 0.45 else 1.0)), Color(Color("fff0a0").lerp(Color("ff5a1c"), k), a))
			"bubble": m._ui_rect(Rect2(p, Vector2(3, 3)), Color(0.85, 1, 1, 0.35 * a));m._ui_rect(Rect2(p, Vector2(1, 1)), Color(1, 1, 1, 0.9 * a))
			"mist": m._ui_rect(Rect2(p - Vector2(4 + k * 5, 1), Vector2(8 + k * 10, 3)), Color(0.9, 0.97, 1.0, 0.16 * a));m._ui_rect(Rect2(p - Vector2(2 + k * 3, 3), Vector2(5 + k * 6, 2)), Color(1, 1, 1, 0.13 * a))
			_: m._ui_rect(Rect2(p, Vector2.ONE), Color(GLOW[shop].lerp(Color.WHITE, 0.5), 0.65 * a * (0.6 + 0.4 * sin(b.t * 3.0))))

# ── 주인과 말풍선
func _keeper(v, m) -> void:
	keeper_rect = Rect2();var who: Array = KEEPER[shop]
	if who[0] == "": _pets(v, m);return
	var t: float = m.ui_clock;var pic: Texture2D = _who(v, who[0]);var size := pic.get_size();var age := t - t0
	var up := _pop(clampf((age - 0.10) / 0.42, 0.0, 1.0));var joy: float = t - cheer_t;var hop := absf(sin(joy * 11.0)) * 6.0 * clampf(1.0 - joy / 0.85, 0.0, 1.0) if joy < 0.85 else 0.0;var speaking := t > say_t and t - say_t < say.length() * 0.045
	var breath := 1.0 if (sin(t * 2.1) > 0.25) else 0.0;if speaking: breath = 1.0 if fposmod(t, 0.22) < 0.11 else 0.0
	var foot := ground();var sink := maxf(0.0, size.y - (foot - top(m) - CLOTH_H + 3.0));var p := Vector2(who[1], foot - size.y * up + breath - hop + sink)      # 자리가 낮으면 판 뒤로 몸을 숨기고 얼굴만 내민다
	keeper_rect = Rect2(Vector2(p.x, foot - size.y + sink), size - Vector2(0, sink))
	m._ui_rect(Rect2(p.x + 4, foot - 3, size.x - 8, 3), Color(0, 0, 0, 0.25))
	m._ui_texture_rect_region(pic, Rect2(p.round(), Vector2(size.x, minf(size.y, foot - p.y + 1.0))), Rect2(0, 0, size.x, minf(size.y, foot - p.y + 1.0)))
	if joy < 0.9:
		for i in 6:
			var k := clampf((joy - i * 0.05) / 0.7, 0.0, 1.0);if k <= 0.0 or k >= 1.0: continue
			var q: Vector2 = Vector2(p.x + size.x * 0.5, foot - size.y - 2.0 + sink) + Vector2(cos(-PI * 0.5 + (i - 2.5) * 0.42), sin(-PI * 0.5 + (i - 2.5) * 0.42)) * (8.0 + 22.0 * _soft(k));_star(m, q, Color(Color("ffe27a"), 1.0 - k), 2.0 if k < 0.5 else 1.0)
	_bubble(m, Vector2(p.x + size.x + 6.0, maxf(top(m) + CLOTH_H + 6.0, foot - size.y + sink + 4.0)))
func _who(v, name: String) -> Texture2D:
	if name.begins_with("keeper_"): return sheet(name)
	if not tex.has(name): tex[name] = load("res://art/village/%s.png" % name)
	return tex[name]
static func _pop(k: float) -> float: return 0.0 if k <= 0.0 else (1.0 if k >= 1.0 else 1.0 + 2.2 * pow(k - 1.0, 3.0) + 1.2 * pow(k - 1.0, 2.0))
static func _star(m, p: Vector2, c: Color, s: float) -> void:
	p = p.round();m._ui_rect(Rect2(p - Vector2(s, 0), Vector2(s * 2 + 1, 1)), c);m._ui_rect(Rect2(p - Vector2(0, s), Vector2(1, s * 2 + 1)), c)
func _bubble(m, at: Vector2) -> void:
	var t: float = m.ui_clock - say_t;var hold := 2.6 + say.length() * 0.06
	if say == "" or t < 0.0 or t > hold or not opened.is_empty(): return      # 창이 떠 있으면 글씨가 가려지므로 말도 멈춘다
	var open := _pop(clampf(t / 0.18, 0.0, 1.0)) * clampf((hold - t) / 0.14, 0.0, 1.0);var full: String = m._ui_wrap(say, 9, minf(138.0, 258.0 - at.x), 2);var lines := full.split("\n");var w := 0.0
	for l in lines: w = maxf(w, m._text_w(l, 9))
	var box := Rect2(at, Vector2(w + 14.0, 9.0 + lines.size() * 12.0));var mid := Vector2(box.position.x, box.get_center().y);var r := Rect2((mid + (box.position - mid) * open).round(), (box.size * open).round())
	if r.size.x < 6: return
	_pill(m, r.grow(1), DARK);_pill(m, r, CREAM);m._ui_rect(Rect2(r.position + Vector2(2, r.size.y - 3), Vector2(r.size.x - 4, 2)), Color("e9d3a2"))
	for i in 4: m._ui_rect(Rect2(r.position.x - 1.0 - i, roundf(mid.y) - 3.0 + i, 1, 7 - i * 2 if i < 3 else 1), CREAM);m._ui_rect(Rect2(r.position.x - 1.0 - i, roundf(mid.y) - 4.0 + i, 1, 1), DARK);m._ui_rect(Rect2(r.position.x - 1.0 - i, roundf(mid.y) + 4.0 - i, 1, 1), DARK)
	if open < 0.98: return
	var left := int(t / 0.032)
	for i in lines.size():
		var part := lines[i].left(clampi(left, 0, lines[i].length()));left -= lines[i].length();if part != "": m._text(part, box.position + Vector2(7, 14 + i * 12), 9, Color("4a2c18"))
static func _pill(m, r: Rect2, c: Color) -> void:
	m._ui_rect(Rect2(r.position + Vector2(2, 0), r.size - Vector2(4, 0)), c);m._ui_rect(Rect2(r.position + Vector2(1, 1), r.size - Vector2(2, 2)), c);m._ui_rect(Rect2(r.position + Vector2(0, 2), r.size - Vector2(0, 4)), c)

## 거래 결과 쪽지: 판 뒤에서 쏙 올라왔다가 내려간다. 글씨를 얹어도 될 만큼 펴졌으면 참
func slip(m, r: Rect2, age: float) -> bool:
	var open := _pop(clampf(age / 0.18, 0.0, 1.0)) * clampf((1.5 - age) / 0.12, 0.0, 1.0);var tall := roundf(r.size.y * open);if tall < 4.0: return false
	var q := Rect2(r.position.x, r.end.y - tall, r.size.x, tall);_pill(m, q.grow_individual(1, 1, 1, 0), DARK);_pill(m, q, Color("fff0c4"));m._ui_rect(Rect2(q.position + Vector2(3, 1), Vector2(q.size.x - 6, 1)), Color("fffaf0"));m._ui_rect(Rect2(q.position.x, q.end.y - 2, q.size.x, 2), Color("e0b765"))
	return open > 0.95

# ── 펫 오두막에는 펫들이 돌아다닌다
func _pets(v, m) -> void:
	var hut = v.hut;if hut == null or not is_instance_valid(hut): return
	var names: Array = hut.equipped.duplicate();for k in hut.counts: if int(hut.counts[k]) > 0 and k not in names and names.size() < 3: names.append(k)
	for k in ["d_chick", "d_hedgehog", "d_rabbit"]: if names.size() < 2 and hut.PETS.has(k) and k not in names: names.append(k)
	var t: float = m.ui_clock - t0
	for i in names.size():
		var strip: Texture2D = hut._tiny(names[i], "move");var side := float(strip.get_height());var lap := 150.0;var way := fposmod(t * (15.0 + i * 5.0) + i * 97.0, lap * 2.0);var right := way < lap;var x := 34.0 + i * 16.0 + (way if right else lap * 2.0 - way)
		var r := Rect2(roundf(x), roundf(ground() - side - 1.0), side, side);var frame := int(t * 9.0 + i * 3) % 8;var wide: float = hut._body(names[i]).size.x * 0.75
		m._ui_rect(Rect2(r.get_center().x - wide * 0.4, ground() - 3, wide * 0.8, 2), Color(0, 0, 0, 0.22));m._ui_texture_rect_region(strip, r if right else Rect2(r.position, Vector2(-side, side)), Rect2(frame * side, 0, side, side))

# ── 천막 술: 물결치며, 들어설 때 위에서 툭 떨어진다
func _cloth(m) -> void:
	if band < 18.0: return
	var pic := sheet("cloth_" + shop);var t: float = m.ui_clock;var y: float = top(m) - 3.0;var roll := maxf(0.1, _pop(clampf((t - t0) / 0.42, 0.0, 1.0)));var n := ceili((270.0 + 2.0 * m.ox) / 16.0) + 2;var x0: float = -m.ox - fposmod(-m.ox, 32.0)
	for i in n:
		var dip := roundf(sin(t * 1.7 + i * 0.6) * 1.1 + 2.6 * exp(-maxf(0.0, t - t0 - 0.2) * 5.0) * sin((t - t0) * 16.0 + i * 0.9));var x := x0 + i * 16.0
		m._ui_texture_rect_region(pic, Rect2(x, y, 16, roundf((CLOTH_H + dip) * roll)), Rect2(16.0 * (i % int(pic.get_width() / 16.0)), 0, 16, 24))
	m._ui_rect(Rect2(-m.ox, y - 2.0, 270.0 + 2.0 * m.ox, 4), DARK);m._ui_rect(Rect2(-m.ox, y - 1.0, 270.0 + 2.0 * m.ox, 1), Color("a3653a"));m._ui_rect(Rect2(-m.ox, y, 270.0 + 2.0 * m.ox, 1), Color("6f3f20"))

# ── 머리판에 몇 초마다 빛이 스친다
func _shine(m) -> void:
	var head := Rect2(panel.position + Vector2(44, 6), Vector2(panel.size.x - 88, 37));var k := fposmod(m.ui_clock - t0 - 0.9, 5.5) / 0.7
	if k >= 1.0 or m.ui_clock - t0 < 0.9: return
	var x := head.position.x - 20.0 + (head.size.x + 40.0) * k
	for i in int(head.size.y): var px := roundf(x - i * 0.55);for w in [[0.0, 7.0, 0.10], [2.0, 3.0, 0.16]]: var a := maxf(head.position.x, px + w[0]);var b := minf(head.end.x, px + w[0] + w[1]);if b > a: m._ui_rect(Rect2(a, head.position.y + i, b - a, 1), Color(1, 0.95, 0.8, w[2]))

## 큰 단추에는 가끔 윤기가 흐른다
func _gleam(m) -> void:
	var k := fposmod(m.ui_clock - t0 - 2.2, 4.2) / 0.55;if k >= 1.0 or m.ui_clock - t0 < 2.2: return
	for row in m.V.rects.get("rows", []):
		var r: Rect2 = row[0];if r.size.x < 150.0 or r.size.y < 19.0 or r.size.y > 48.0 or str(row[1]).begins_with("tab") or str(row[1]) in ["cleanhigh", "baitmore:0", "baitmore:1"]: continue
		var inner := r.grow(-5.0);var x := inner.position.x - 14.0 + (inner.size.x + 28.0) * k
		for i in int(inner.size.y): var a := maxf(inner.position.x, roundf(x - i * 0.6));var b := minf(inner.end.x, roundf(x - i * 0.6) + 8.0);if b > a: m._ui_rect(Rect2(a, inner.position.y + i, b - a, 1), Color(1, 1, 0.9, 0.15))

# ── 움직임: 방금 그린 명령들의 자리와 짙기를 잠깐 바꾼다
func _arrive(m, age: float) -> void:
	var whole := _step(age, panel.position.y)      # 판은 한 덩어리로 올라오고, 내용은 위에서부터 차례로 따라온다
	var cards := _cards(m)
	for i in range(first_command, m.ui_commands.size()):
		var c: Array = m.ui_commands[i];if i < body_command or shop == "aqua": _move(c, whole);continue      # 수조는 조각이 벌어져 보이지 않게 통째로
		var y := _where(c);if y > -9000.0: _move(c, _step(age, _card_y(cards, y, c)))
	for i in range(first_text, m.text_items.size()):
		var it: Array = m.text_items[i];var q := whole if i < body_text or shop == "aqua" else _step(age, _card_y(cards, it[1].y - 4.0, ["text", it[1]]));it[1] += Vector2(0, q[0]);it[6] = Color(it[6], it[6].a * q[1])
func _cards(m) -> Array:
	var out: Array = []
	for i in range(body_command, m.ui_commands.size()): if m.ui_commands[i][0] == "mark" and m.ui_commands[i][1].size.y < 170.0: out.append(m.ui_commands[i][1])
	return out
## 한 칸 안의 틀 조각과 글자와 그림은 같이 움직인다: 그 칸 가운데 높이로 친다
static func _card_y(cards: Array, y: float, c: Array) -> float:
	var x: float = c[1].x if c[0] in ["text", "circle", "arc", "line"] else (c[1].get_center().x if c[0] == "rect" else (c[2].get_center().x if c[0] in ["texture", "region", "style"] else 135.0))
	for r in cards: if r.has_point(Vector2(x, y)): return r.get_center().y
	return y
func _step(age: float, y: float) -> Array:
	var k := clampf((age - clampf((y - panel.position.y) / 460.0, 0.0, 1.0) * 0.26) / 0.30, 0.0, 1.0);return [roundf(26.0 * (1.0 - _pop(k))), clampf(k * 2.2, 0.0, 1.0)]
## 칸을 바꾸면 그 아래 내용만 옆에서 미끄러져 들어온다
func _slide(m, age: float) -> void:
	var from := panel.position.y + 86.0;var side: float = 1.0 if tab_from >= 0 else -1.0;var cards := _cards(m)
	for i in range(body_command, m.ui_commands.size()):
		var c: Array = m.ui_commands[i];var y := _where(c);if y < from or c[0] == "clip_group": continue
		y = _card_y(cards, y, c)
		var k := clampf((age - (y - from) / 420.0 * 0.12) / 0.22, 0.0, 1.0);_move(c, [0.0, clampf(k * 1.8, 0.0, 1.0), roundf(side * 22.0 * (1.0 - _soft(k)))])
	for i in range(body_text, m.text_items.size()):
		var it: Array = m.text_items[i];if it[1].y < from: continue
		var k := clampf((age - (_card_y(cards, it[1].y - 4.0, ["text", it[1]]) - from) / 420.0 * 0.12) / 0.22, 0.0, 1.0);it[1] += Vector2(roundf(side * 22.0 * (1.0 - _soft(k))), 0);it[6] = Color(it[6], it[6].a * clampf(k * 1.8, 0.0, 1.0))
static func _where(c: Array) -> float:
	match c[0]:
		"rect": return c[1].get_center().y
		"texture", "region", "style": return c[2].get_center().y
		"circle", "arc", "line": return c[1].y
		"rotated_texture": return c[2].y
		"polygon": return c[1][0].y
		"triangles": return c[2][0].y if c[2].size() > 0 else -9999.0
	return -9999.0
static func _move(c: Array, q: Array) -> void:
	var d := Vector2(q[2] if q.size() > 2 else 0.0, q[0]);var a: float = q[1]
	match c[0]:
		"rect": c[1] = Rect2(c[1].position + d, c[1].size);c[2] = Color(c[2], c[2].a * a)
		"texture", "region": c[2] = Rect2(c[2].position + d, c[2].size);c[4] = Color(c[4], c[4].a * a)
		"style": c[2] = Rect2(c[2].position + d, c[2].size)
		"circle": c[1] += d;c[3] = Color(c[3], c[3].a * a)
		"line": c[1] += d;c[2] += d
		"rotated_texture", "arc": pass
		"polygon", "triangles":
			var at := 1 if c[0] == "polygon" else 2;var pts: PackedVector2Array = c[at];for i in pts.size(): pts[i] += d
			c[at] = pts

## 가게를 나온 직후 잠깐 어둠이 걷힌다
func leave(m, h: float) -> void:
	if shop != "": left_t = m.ui_clock;shop = "";bits = [];m.audio_feedback.sound(m, "shop_close", -13.0)
	var k: float = (m.ui_clock - left_t) / 0.22
	if k >= 0.0 and k < 1.0: m._ui_rect(Rect2(-m.ox, 0, m.VW + 2 * m.ox, h), Color(0.05, 0.02, 0.01, 0.62 * (1.0 - k)))
## 주인을 누르면 한마디 한다. 풍경을 눌러도 가게가 닫히지 않는다
func press(m, pos: Vector2) -> bool:
	if shop != "" and cat_rect.has_point(pos): cat_t = m.ui_clock;m.play("ui", -10.0);return true
	if shop == "" or pos.y >= panel.position.y or pos.y < top(m) - 6.0: return false
	if keeper_rect.grow(8).has_point(pos): talk(m, "hi");say_t = m.ui_clock;cheer_t = m.ui_clock;m.play("ui", -10.0)
	return true
