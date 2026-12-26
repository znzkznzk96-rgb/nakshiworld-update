## 펫 뽑기 기계: 오두막에 놓인 나무 보물 상자. 손잡이를 당기면 펫 카드가 돌고, 같은 펫 셋이 한 줄로 서면
## 뚜껑이 덜컹거리다 열리고, 화면이 상자로 바짝 다가서며 그 펫이 진주 더미에서 뛰어나온다.
## play(결과 3x3)만 부르면 끝까지 진행하고 finished 신호를 낸다.
## 확률과 결과는 오두막이 정하고, 여기는 보여 주기만 한다.
class_name SlotMachine
extends Node2D

signal finished(info: Dictionary)
## 효과음 자리: 이 이름에 소리를 연결한다. (lever, spin, reel_stop, win_0..win_6, jackpot, reveal)
signal sfx(name: String)

const Room := preload("res://addons/reservoir/pet_hut/slot_room.gd")
const A := "res://art/pet_hut/slot/"
const GRADES := ["D", "C", "B", "A", "S", "SS", "SSS"]
## 8개 줄(행3·열3·대각2). 각 칸은 [행, 열]
const LINES := [
	[[0,0],[0,1],[0,2]], [[1,0],[1,1],[1,2]], [[2,0],[2,1],[2,2]],
	[[0,0],[1,0],[2,0]], [[0,1],[1,1],[2,1]], [[0,2],[1,2],[2,2]],
	[[0,0],[1,1],[2,2]], [[0,2],[1,1],[2,0]],
]
## 좌표 한 칸 = 그림의 도트 한 칸(폰 3픽셀). 원점은 상자의 왼쪽 위다. 부르는 쪽에서 0.75배로 놓는다.
const ART := 0.75
const BOX := Vector2(276, 397)             # 상자 크기
const WINDOW := Vector2(48, 119)           # 릴 창의 왼쪽 위
const CELL := Vector2(62, 53)
const LEVER := Vector2(247, 156)
const LEVER_DOWN := [1, 2, 3, 4, 5, 6]
const LEVER_UP := [9, 10, 11, 12, 13, 14, 0]
const LAMPS := [57, 92, 128, 164, 200]     # 단추 램프 다섯의 왼쪽
const MOUTH := Vector2(138, 98)            # 뚜껑 밑, 펫이 뛰어나오는 곳
const IDLE := [[2, 4, 0], [6, 1, 5], [3, 0, 6]]      # 당기기 전에 서 있는 카드(등급)
## 등급별 펫과 이름, 등장 방식. 실제 뽑힌 펫 키는 reveal_pet에 넣는다.
const PETS := {
	0: ["d_chick", "d_frog", "d_mouse"], 1: ["c_mushroom", "c_puffbird", "c_slime"], 2: ["b_hamster", "b_hedgehog", "b_sparrow"],
	3: ["a_fennec", "a_otter", "a_owl"], 4: ["s_fairy", "s_tome", "s_wisp"], 5: ["ss_golem", "ss_knight", "ss_storm"],
	6: ["sss_apostle", "sss_demon", "sss_lunar", "sss_seraph"],
}
const PET_NAME := {
	"d_chick": "병아리", "d_frog": "개구리", "d_mouse": "생쥐", "c_mushroom": "버섯", "c_puffbird": "퍼프버드", "c_slime": "슬라임",
	"b_hamster": "햄스터", "b_hedgehog": "고슴도치", "b_sparrow": "참새", "a_fennec": "사막여우", "a_otter": "수달", "a_owl": "부엉이",
	"s_fairy": "요정", "s_tome": "마도서", "s_wisp": "촛불정령", "ss_golem": "골렘", "ss_knight": "기사",
	"ss_storm": "폭풍룡", "sss_apostle": "별의 사도", "sss_demon": "심연의 악마", "sss_lunar": "달의 여인", "sss_seraph": "세라핌",
}
## 등장 방식: drop 떨어져 튕김 / slam 쾅 내리꽂음(화면 흔들림) / hop 옆에서 점프 / rise 아래서 솟음 / float 위에서 천천히 / roll 옆에서 굴러옴
const PET_ENTRY := {
	"d_chick": "hop", "d_frog": "hop", "d_mouse": "roll", "c_mushroom": "drop", "c_puffbird": "float", "c_slime": "drop",
	"b_hamster": "hop", "b_hedgehog": "roll", "b_sparrow": "float", "a_fennec": "hop", "a_otter": "rise", "a_owl": "float",
	"s_fairy": "float", "s_tome": "rise", "s_wisp": "rise", "ss_golem": "slam", "ss_knight": "slam",
	"ss_storm": "roll", "sss_apostle": "rise", "sss_demon": "slam", "sss_lunar": "float", "sss_seraph": "float",
}
const INK := [Color("c9d2de"), Color("6fe39a"), Color("5ab4ff"), Color("c58aff"), Color("ffc94a"), Color("ff6a5a"), Color("ffe9a0")]
const SAY := [Color("4a5260"), Color("1f6a3a"), Color("1d4a96"), Color("5a3aa0"), Color("a05c08"), Color("a82820"), Color("14204a")]
## 뚜껑이 덜컹거릴 때마다 새어 나오는 빛의 색이 한 등급씩 오르며 기대하게 한다
const CLIMB := [[0], [0, 1], [0, 1, 2], [0, 1, 2, 3], [1, 2, 3, 4], [2, 3, 4, 5], [2, 3, 4, 6]]
var reveal_pet := ""
var reveal_note := ""       # 이름판에 붙는 한마디(새 펫, 중복 등)
var fans: Array = []        # 옆에서 구경할 펫들
var view := Rect2(-42, -263, 360, 880)      # 상자 좌표로 본 화면 전체
var busy := false
var reels: SlotReels
var room: Room
var cab: Node2D             # 상자와 릴: 들썩임을 한꺼번에
var chest: Control
var fx: Control
var top_fx: Control
var rv: Control
var tags: Control
var clock := 0.0
var _players: Array[AudioStreamPlayer] = []
static var _snd := {}
var _font: FontFile         # 오두막의 글꼴을 같이 쓴다
var _parts: Array = []      # 진주·별·색종이·불티
var _pops: Array = []       # 커지며 흐려지는 한 장
var _lights := "idle"       # 단추 램프가 노는 방식
var _lamp_hold := [false, false, false]
var _lamp_n := 0
var _lever := 0
var _col_flash := [0.0, 0.0, 0.0]
var _bump := 0.0            # 릴이 설 때 상자가 눌리는 힘
var _shake_t := 0.0
var _shake_amp := 0.0
var _rings: Array = []      # 퍼지는 점 고리 {p, r, c}
var _flash := 0.0
var _win: Array = []        # 당첨 줄 [칸 셋]
var _win_t := -1.0
var _tier := 0
var _grid: Array = []
var _bn_t := -1.0
var _can_skip := true
var _pending_top := -1
var _mode := ""
var _tease_next := false
var _lid := 0.0             # 뚜껑이 열린 정도(0 닫힘, 1 활짝)
var _lid_hop := 0.0         # 덜컹거릴 때 들리는 높이
var _leak := Color(1, 1, 1, 0)      # 뚜껑 밑으로 새는 빛
var _near := false          # 화면이 상자로 다가섰는지(두 배)
var _dim := 0.0             # 다가선 뒤 상자를 눌러 펫을 돋보이게
var _rv_t := -1.0
var _rv_grade := 0
var _rv_skip := false
var _rv_wait := false
var _rv_open := false       # 뚜껑이 열렸는지
var _rv_knock := -1
var _rv_pet := ""
const SPIN_T := 3.2         # 내려선 뒤 천천히 두 바퀴 도는 시간
static var _tx := {}
static func _tex(n: String) -> Texture2D: return _res(A + n + ".png")
static func _res(path: String) -> Texture2D:      # 그리는 도중에 놓치지 않게 붙들어 둔다
	if not _tx.has(path): _tx[path] = load(path)
	return _tx[path]

## 글자. 이 층은 게임의 글자 층보다 위에 있어 기계가 직접 그린다. 글꼴의 원래 크기(16)를 정수배로만 늘려야 도트가 또렷하다.
func _text(c: CanvasItem, at: Vector2, text: String, k: int, col: Color, edge := Color.TRANSPARENT) -> void:
	c.draw_set_transform((at - Vector2(_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * 0.5 * k, 0)).round(), 0.0, Vector2(k, k))
	if edge.a > 0.0:
		for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, 2)]: c.draw_string(_font, o, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(edge, edge.a * col.a))
	c.draw_string(_font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col);c.draw_set_transform(Vector2.ZERO)

func _ready() -> void:
	room = Room.new();room.font = _font;room.view = view;room.seat(fans);add_child(room)
	cab = Node2D.new();add_child(cab)
	chest = _layer(cab, 0, _draw_chest)
	reels = SlotReels.new();reels.cell_size = CELL;reels.idle = IDLE;reels.glass = Room.art("glass");reels.position = WINDOW;_deal(-1);cab.add_child(reels)
	fx = _layer(cab, 20, _draw_fx)
	room.front.z_index = 25;add_child(room.front)
	rv = _layer(self, 40, _draw_reveal);top_fx = _layer(self, 45, _draw_top);tags = _layer(self, 48, _draw_tags)
	if _snd.is_empty():
		var names := ["lever", "spin", "reel_stop", "jackpot", "reveal"]
		for i in 7: names.append("win_%d" % i)
		for n in names: _snd[n] = load(A + "sfx/" + n + ".wav")
	for i in 6:
		var pl := AudioStreamPlayer.new();add_child(pl);_players.append(pl)
	sfx.connect(func(n): _play(n))
	reels.reel_stopped.connect(_on_reel_stop)
	reels.tension.connect(_on_tension)
	reels.fake_stopped.connect(_on_fake_stopped)
	reels.fake_flip.connect(_on_fake_flip)
func _layer(parent: Node, z: int, draw_it: Callable) -> Control:
	var c := Control.new();c.size = BOX;c.z_index = z;c.mouse_filter = Control.MOUSE_FILTER_IGNORE;c.draw.connect(draw_it);parent.add_child(c);return c

## 릴에 돌릴 카드 일곱 장: 등급마다 펫 하나. 당첨 등급(top)에는 진짜로 나올 펫을 넣어, 셋이 서면 바로 그 펫이 나온다
func _deal(top: int) -> void:
	var order: Array = [];var cards: Array[Texture2D] = [];var blurs: Array[Texture2D] = []
	for g in 7: order.append_array(PETS[g])
	for g in 7:
		var k: String = reveal_pet if g == top and reveal_pet != "" else (PETS[g][0] if top < 0 else PETS[g][randi() % PETS[g].size()])
		for row in 2:
			var t := AtlasTexture.new();t.atlas = Room.art("tiles");t.region = Rect2(order.find(k) * 58, row * 49, 58, 49);(cards if row == 0 else blurs).append(t)
	reels.symbols = cards;reels.blurs = blurs

# ---------- 결과 만들기/판정 ----------

## 등급(0=D..6=SSS)으로 3x3 결과를 만든다. 줄 위치는 8곳 중 무작위, 나머지 칸은 더 높은 줄이 생기지 않게 채운다.
static func make_grid(grade: int, rng: RandomNumberGenerator, jackpot := false) -> Array:
	var g: Array = [[-1,-1,-1],[-1,-1,-1],[-1,-1,-1]]
	if jackpot:
		for r in 3:
			for c in 3: g[r][c] = grade
		return g
	var line: Array = LINES[rng.randi() % 8]
	for cell in line: g[cell[0]][cell[1]] = grade
	for tries in 300:
		var h := g.duplicate(true)
		for r in 3:
			for c in 3:
				if h[r][c] == -1: h[r][c] = rng.randi() % 7
		var info := evaluate(h)
		if info.top == grade and info.lines.size() == 1:
			return h
	# 안전망: 줄 밖 6칸을 서로 다른 다른 심볼로 채우면 추가 줄이 생길 수 없다
	var k := 1
	for r in 3:
		for c in 3:
			if g[r][c] == -1:
				g[r][c] = (grade + k) % 7; k += 1
	return g

## 줄 판정: 같은 심볼 3개가 한 줄이면 당첨. top=가장 높은 등급(없으면 -1)
static func evaluate(g: Array) -> Dictionary:
	var out := []
	var top := -1
	for line in LINES:
		var s: int = g[line[0][0]][line[0][1]]
		if s == g[line[1][0]][line[1][1]] and s == g[line[2][0]][line[2][1]]:
			out.append({"cells": line, "sym": s})
			top = maxi(top, s)
	var all_same := true
	for r in 3:
		for c in 3:
			if g[r][c] != g[0][0]: all_same = false
	return {"lines": out, "top": top, "jackpot": all_same}

# ---------- 진행 ----------

func play(grid: Array) -> void:
	if busy: return
	busy = true
	_grid = grid;_win = [];_win_t = -1.0
	var info := evaluate(grid)
	var top: int = info.top
	# 등급별로 멈추는 템포가 다르다(결과는 이미 정해져 있고, 아래는 보여 주는 방식만 바꾼다)
	_can_skip = top <= 2;_pending_top = top
	reels.runtime = [1.5, 1.7, 2.0, 2.4, 3.0, 3.4, 3.4][maxi(top, 0)]
	reels.speed = 8.0
	reels.reel_delay = [0.18, 0.22, 0.25, 0.25, 0.55, 0.55, 0.95][maxi(top, 0)]
	reels.last_mode = _pick_mode(top);_mode = reels.last_mode
	var fake_col: Array = []
	if _mode == "fake":
		for r in 3: fake_col.append((grid[r][2] + 1 + randi() % (reels.symbols.size() - 1)) % reels.symbols.size())
	_tease_next = (randf() < 0.75) if top >= 3 else (randf() < 0.1)      # 불빛 예고: 낮은 등급도 가끔 섞어 읽히지 않게 한다
	modulate.a = 0.0;create_tween().tween_property(self, "modulate:a", 1.0, 0.18)
	_lights = "prime";_lamp_n = 0
	await get_tree().create_timer(0.2).timeout
	for i in 5: _lamp_n = i + 1;await get_tree().create_timer(0.07).timeout
	sfx.emit("lever")
	for f in LEVER_DOWN: _lever = f;await get_tree().create_timer(0.04).timeout
	_deal(top)
	_bump = 1.0;sfx.emit("spin");_lamp_hold = [false, false, false];_lights = "chase";room.say("두근두근");room.cheer(0.35)
	reels.spin(grid, fake_col)
	_release_lever()
	await reels.spin_finished
	await _win_show(info)
	busy = false
	finished.emit(info)
func _release_lever() -> void:
	for f in LEVER_UP: _lever = f;await get_tree().create_timer(0.05).timeout

func skip() -> void:
	if reels.spinning and _can_skip: reels.skip()
	if _rv_t >= 0.0 and (_rv_grade <= 3 or _rv_t > _rv_start(_rv_grade) + 1.0): _rv_skip = true   # 자주 나오는 등급만 바로 넘긴다

## 마지막 릴 멈춤 방식. 같은 등급이어도 가끔 다르게 섞어서 패턴을 읽을 수 없게 한다.
func _pick_mode(top: int) -> String:
	match top:
		6: return "fake"
		5: return "over"
		4: return "tease" if randf() < 0.15 else "edge"
		3: return "tease" if randf() < 0.6 else "slight"
		2: return "slight"
	return "tease" if randf() < 0.12 else ""

func _play(n: String, pitch := 1.0) -> void:
	if not _snd.has(n): return
	for pl in _players:
		if not pl.playing: pl.pitch_scale = pitch;pl.stream = _snd[n];pl.play();return
	_players[0].pitch_scale = pitch;_players[0].stream = _snd[n];_players[0].play()
func _shake(amp: float, t := 0.35) -> void: _shake_amp = amp;_shake_t = t
func _wave(at: Vector2, c: Color) -> void: _rings.append({"p": at, "r": 8.0, "c": c})
func _column(c: int) -> Rect2: return Rect2(WINDOW + Vector2(c * CELL.x, 0), Vector2(CELL.x, CELL.y * 3.0))
func _cell(c: Array) -> Vector2: return WINDOW + Vector2((c[1] + 0.5) * CELL.x, (c[0] + 0.5) * CELL.y)

## 릴이 멈출 때마다: 그 줄이 번쩍하고 창틀에서 불티가 튀며 상자가 눌렸다 돌아온다
func _on_reel_stop(c: int) -> void:
	_play("reel_stop", 1.0 + 0.18 * c)
	_col_flash[c] = 1.0;_bump = maxf(_bump, 0.8 + 0.2 * c);_lamp_hold[c] = true;room.cheer(0.25 + 0.15 * c)
	var box := _column(c)
	for x in [box.position.x + 4.0, box.end.x - 4.0]:
		for i in 5: _spark(Vector2(x, box.end.y - 2.0), Vector2(randf_range(-55, 55), randf_range(-125, -55)), Color("ffd860") if i % 2 else Color("fff6d0"))
	if c == 1 and _tease_next: _lights = "tease";room.say("어...?", Color("a05c08"))
	if c == 2 and _pending_top >= 3:
		_pop("spark", box.get_center(), 1, 2, 0.3);_burst(box.get_center(), 6 + 3 * (_pending_top - 3), _pending_top);_shake(1.0 + 0.5 * (_pending_top - 3))
## 마지막 릴 직전 뜸: 방이 어두워지고 상자만 남는다
func _on_tension(mode: String) -> void:
	_lights = "tease"
	if {"over": 5, "edge": 4}.get(mode, 3) < 4: return
	room.dark_to = 0.62;_shake(1.6, 0.5);room.say("설마...!", Color("a82820"));_play("reel_stop", 0.7)
## 가짜 멈춤: 평범하게 선 것처럼 → 불이 꺼지고 정적 → 번쩍하며 진짜 결과가 내려온다
func _on_fake_stopped() -> void:
	_play("reel_stop", 0.8);_lights = "off";room.say("...", Color("6a5a4a"));room.dark_to = 0.80
func _on_fake_flip() -> void:
	var mid := WINDOW + CELL * 1.5
	_flash = 0.8;_pop("crack", mid, 1, 4, 0.6);_shake(3.5, 0.5);_wave(mid, Color("ffe9a0"));_play("win_5", 1.2);_lights = "tease";room.say("!!!", Color("a82820"));room.cheer(1.0)

## 당첨: 세 카드가 튀어나와 금빛 테를 두른다. 등급이 높을수록 폭발, 고리, 쏟아지는 보물이 차례로 더해진다
func _win_show(info: Dictionary) -> void:
	var top: int = info.top
	_tier = top
	if top < 0: return
	if top >= 5: _lights = "off";room.dark_to = 0.75;await get_tree().create_timer(0.35).timeout
	for l in info.lines: _win.append(l.cells)
	_win_t = 0.0;_lights = "win";sfx.emit("win_%d" % top)
	room.say(GRADES[top] + " 등급!", SAY[top]);room.dark_to = 0.35 if top >= 3 else 0.0;room.cheer([0.4, 0.5, 0.6, 0.8, 1.0, 1.2, 1.5][top])
	var mid := WINDOW + CELL * 1.5
	if top >= 3:
		_flash = 0.15 + 0.12 * (top - 3);_shake(1.0 + 0.8 * (top - 3), 0.4);_wave(mid, INK[top])
		for cells in _win: for c in cells: _burst(_cell(c), 4 + 2 * (top - 3), top, 0.8)
	var dur: float = [0.6, 0.7, 0.9, 1.1, 1.4, 1.8, 2.3][top]
	await get_tree().create_timer(dur * 0.5).timeout
	if top >= 5: _flash = 0.5;_wave(mid, Color.WHITE)
	await get_tree().create_timer(dur * 0.5).timeout
	if info.jackpot:
		sfx.emit("jackpot");room.say("잭팟!!!", Color("a82820"));_bn_t = 0.0;_wave(mid, Color("fff0a0"));_flash = 0.5;room.cheer(1.5)
		await get_tree().create_timer(2.0).timeout
		_bn_t = -1.0
	await _reveal(top)

# ---------- 효과 조각 ----------
func _spark(p: Vector2, v: Vector2, c: Color) -> void: _parts.append({"k": "dot", "p": p, "v": v, "g": 250.0, "life": randf_range(0.25, 0.5), "c": c})
func _pop(n: String, p: Vector2, s0: int, s1: int, dur: float) -> void: _pops.append({"n": n, "p": p, "a": s0, "b": s1, "d": dur, "t": 0.0})
## 별이 사방으로 튄다
func _burst(p: Vector2, n: int, g: int, power := 1.0) -> void:
	for i in n: _parts.append({"k": "star", "p": p, "v": Vector2.from_angle(i * TAU / n + randf() * 0.4) * randf_range(120, 330) * power, "g": 260.0, "life": randf_range(0.5, 1.1), "c": INK[g].lerp(Color.WHITE, randf() * 0.7), "z": 1 + (i % 4) / 3})
## 다가선 화면에서 상자 입이 놓이는 자리. 펫이 여기 선다
func _focus() -> Vector2: return Vector2(138, roundf(view.position.y + view.size.y * 0.57))
## 상자에서 솟구치는 진주와 별
func _fountain(n: int, g: int) -> void:
	for i in n: _parts.append({"k": "pearl" if i % 3 else "star", "p": _focus() + Vector2(randf_range(-150, 150), 0), "v": Vector2(randf_range(-120, 120), randf_range(-430, -170)), "g": 620.0, "life": 2.6, "c": INK[g].lerp(Color.WHITE, randf() * 0.6), "wait": randf() * (0.1 + n * 0.006), "z": 1 + randi() % 2})
func _confetti(n: int) -> void:
	for i in n: _parts.append({"k": "paper", "p": Vector2(randf_range(view.position.x, view.end.x), view.position.y + randf_range(-90, 20)), "v": Vector2(randf_range(-18, 18), randf_range(80, 160)), "g": 8.0, "life": randf_range(2.5, 5.0), "c": [Color("d8604c"), Color("f2dfb0"), Color("2a8f8a"), Color("e8b04a"), Color("7ab84c"), Color.WHITE][randi() % 6], "ph": randf() * 6.0})

func _process(delta: float) -> void:
	clock += delta
	for i in 3: _col_flash[i] = maxf(0.0, _col_flash[i] - delta * 5.0)
	_bump = maxf(0.0, _bump - delta * 4.0);_flash = maxf(0.0, _flash - delta * 2.0);_shake_t = maxf(0.0, _shake_t - delta);_lid_hop = maxf(0.0, _lid_hop - delta * 40.0)
	if _win_t >= 0.0: _win_t += delta
	if _bn_t >= 0.0: _bn_t += delta
	var sq := sin(_bump * PI) * 0.022;var sc := Vector2(1.0 + sq, 1.0 - sq);var foot := Room.FOOT;var off := (Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake_amp * minf(1.0, _shake_t * 5.0) * 1.4).round() if _shake_t > 0.0 else Vector2.ZERO
	_dim = move_toward(_dim, 1.0 if _near and _rv_t > _rv_start(_rv_grade) + _land() * 0.6 else 0.0, delta * 4.0)
	var z := 2.0 if _near else 1.0;var pin := _focus() - MOUTH * z if _near else foot - foot * sc
	cab.scale = sc * z if not _near else Vector2(z, z);cab.position = pin + off;room.scale = Vector2(z, z);room.position = (pin if _near else Vector2.ZERO) + off * 0.5;room.front.visible = not _near;reels.modulate = Color.WHITE.lerp(Color(0.52, 0.48, 0.54), _dim)
	for q in _rings: q.r += delta * 430.0
	_rings = _rings.filter(func(q): return q.r < 380.0)
	for q in _pops: q.t += delta
	_pops = _pops.filter(func(q): return q.t < q.d)
	for q in _parts:
		if q.get("wait", 0.0) > 0.0: q.wait -= delta;continue
		q.life -= delta;q.v.y += q.g * delta;q.p += q.v * delta
	_parts = _parts.filter(func(q): return q.life > 0.0)
	if _rv_t >= 0.0: _rv_t += delta;_step_reveal(delta)
	chest.queue_redraw();fx.queue_redraw();top_fx.queue_redraw();rv.queue_redraw();tags.queue_redraw()

# ---------- 상자 그리기 ----------
func _lamp_lit(i: int) -> bool:
	match _lights:
		"prime": return i < _lamp_n
		"chase": return _lamp_hold[[0, 0, 1, 2, 2][i]] or i == int(clock * 11.0) % 5
		"tease", "win": return int(clock * 12.0 + (i if _lights == "win" else 0)) % 2 == 0
		"off": return false
	return (i * 3 + int(clock * 1.6)) % 4 == 0
func _bit(c: CanvasItem, t: Texture2D, at: Vector2, w: float, h: float, f: int, ink := Color.WHITE, s := 1.0) -> void:
	c.draw_texture_rect_region(t, Rect2((at - Vector2(w, h) * s * 0.5).round(), Vector2(w, h) * s), Rect2(f * w, 0, w, h), ink)
func _draw_chest() -> void:
	var glow: Color = INK[_rv_grade].lerp(Color.WHITE, 0.25)
	if _near: chest.draw_texture(Room.art("shine"), Vector2(0, MOUTH.y - 250), Color(glow, 0.62 * _lid * (0.86 + 0.14 * sin(clock * 5.0))))      # 상자에서 곧게 올라오는 빛
	chest.draw_texture(_tex("lever_pull_%02d" % _lever), LEVER)
	if _lid > 0.0 or _lid_hop > 0.0:
		chest.draw_texture(Room.art("lid_in"), Vector2.ZERO)
		if _near: chest.draw_texture(Room.art("halo"), MOUTH - Vector2(110, 148), Color(glow, 0.80 * _lid))      # 어두운 펫도 또렷하게 뒤에서 비춘다
		chest.draw_texture(Room.art("heap"), Vector2(22, 74))
		if _leak.a > 0.0: chest.draw_rect(Rect2(18, 92, 240, 12), Color(_leak.lerp(Color.WHITE, 0.4), _leak.a * (1.0 - _lid)))      # 틈으로 새는 빛
	chest.draw_texture(Room.art("body"), Vector2.ZERO, reels.modulate)
	var lid := Room.art("lid")
	if _lid < 1.0: chest.draw_texture_rect(lid, Rect2(0, -roundf(_lid_hop), 276, maxf(2.0, roundf(122.0 * (1.0 - _lid)))), false)      # 앞면이 위로 말려 올라가며 납작해진다
	for i in 5: chest.draw_texture(_tex(("btn_on%d" if _lamp_lit(i) else "btn_off%d") % i), Vector2(LAMPS[i], 289))
## 창 안: 멈출 때의 번쩍임, 남은 릴의 금빛 테, 당첨 카드
func _draw_fx() -> void:
	for c in 3:
		if _col_flash[c] > 0.0: fx.draw_rect(_column(c).grow_individual(0, 0, -1, 0), Color(1, 0.97, 0.8, _col_flash[c] * 0.8))
	if _lights == "tease" and not _lamp_hold[2]: _frame(fx, _column(2).grow_individual(0, 0, -1, 0), Color("ffd040") if int(clock * 14.0) % 2 else Color("fff4b0"))
	if _win.is_empty() or _win_t < 0.0: return
	for r in 3: for c in 3:
		var hit := false
		for cells in _win: if [r, c] in cells: hit = true
		if not hit: fx.draw_rect(Rect2(WINDOW + Vector2(c, r) * CELL, CELL), Color(0.10, 0.05, 0.08, 0.62 * minf(1.0, _win_t * 5.0)))
	for cells in _win:
		for n in 3:
			var at: float = _win_t - 0.10 * n;if at < 0.0: continue
			var mid := _cell(cells[n]);var hop := roundf(12.0 * absf(sin(at * 9.0)) * exp(-at * 2.2));var box := Rect2((mid - Vector2(29, 24.5)).round() - Vector2(0, hop), Vector2(58, 49))
			fx.draw_rect(Rect2(mid - Vector2(29, 24), Vector2(58, 49)), Color(0.15, 0.07, 0.04, 0.55))
			fx.draw_texture_rect(reels.symbols[_grid[cells[n][0]][cells[n][1]]], box, false);_frame(fx, box.grow(1), Color("ffd040") if int(clock * 10.0 + n) % 2 else Color("fff8d0"))
			var tw := fposmod(at * 1.6 + n * 0.33, 1.0)      # 카드 귀퉁이에서 별이 반짝인다
			if tw < 0.5: _star(fx, box.position + [Vector2(4, 4), Vector2(53, 10), Vector2(8, 44)][(n + int(at * 1.6)) % 3], 1.0 + roundf(4.0 * sin(tw * TAU)), Color.WHITE)
func _frame(c: CanvasItem, b: Rect2, ink: Color) -> void:
	for q in [[b, Color("2a1409"), 4.0], [b.grow(-1), ink, 2.0]]:
		var r: Rect2 = q[0];var w: float = q[2]
		for e in [Rect2(r.position, Vector2(r.size.x, w)), Rect2(r.position.x, r.end.y - w, r.size.x, w), Rect2(r.position, Vector2(w, r.size.y)), Rect2(r.end.x - w, r.position.y, w, r.size.y)]: c.draw_rect(e, q[1])
func _star(c: CanvasItem, p: Vector2, n: float, ink: Color) -> void:
	p = p.round();c.draw_rect(Rect2(p.x - n, p.y, n * 2.0 + 1.0, 1), ink);c.draw_rect(Rect2(p.x, p.y - n, 1, n * 2.0 + 1.0), ink);if n > 2.0: c.draw_rect(Rect2(p - Vector2.ONE, Vector2(3, 3)), ink)
func _draw_top() -> void:
	for q in _rings:
		var fade: float = clampf(1.0 - q.r / 380.0, 0.0, 1.0)
		for i in 40: top_fx.draw_rect(Rect2((q.p + Vector2.from_angle(i * TAU / 40.0) * q.r).round() - Vector2(2, 2), Vector2(4, 4) if fade > 0.4 else Vector2(3, 3)), Color(q.c, fade))
	for q in _pops:
		var k: float = q.t / q.d;var t: Texture2D = _tex(q.n);var s: Vector2 = t.get_size() * roundf(lerpf(q.a, q.b, 1.0 - (1.0 - k) * (1.0 - k)));top_fx.draw_texture_rect(t, Rect2((q.p - s * 0.5).round(), s), false, Color(1, 1, 1, clampf(2.0 - 2.0 * k, 0.0, 1.0)))
	for q in _parts:
		if q.get("wait", 0.0) > 0.0: continue
		var a := clampf(q.life * 3.0, 0.0, 1.0)
		match q.k:
			"dot": top_fx.draw_rect(Rect2(q.p.round(), Vector2.ONE * (3.0 if q.life > 0.2 else 2.0)), Color(q.c, clampf(q.life * 5.0, 0.0, 1.0)))
			"paper":
				var turn_: float = absf(sin(clock * 5.0 + q.ph));top_fx.draw_rect(Rect2((q.p + Vector2(sin(clock * 2.0 + q.ph) * 9.0, 0)).round(), Vector2(5, maxf(1.0, roundf(4.0 * turn_)))), Color(q.c.darkened(0.35 * (1.0 - turn_)), clampf(q.life * 2.0, 0.0, 1.0)))
			"pearl": _bit(top_fx, _res("res://art/pet_hut/mine/pearl.png"), q.p, 13, 13, 1, Color(1, 1, 1, a), q.z)
			"star": _bit(top_fx, Room.art("star"), q.p, 13, 13, int(clock * 8.0 + q.p.x) % 2, Color(q.c, a), q.z)
	if _bn_t >= 0.0:
		var t: Texture2D = _tex("banner");var s := t.get_size() * (1.0 if _bn_t > 0.12 else 2.0);top_fx.draw_texture_rect(t, Rect2((Vector2(138, 198) - s * 0.5).round(), s), false)
	if _flash > 0.0: top_fx.draw_rect(view, Color(1, 0.98, 0.90, _flash))

# ---------- 뚜껑이 열리고 펫이 나온다 ----------
## 뚜껑이 열리는 때(초). 등급이 높을수록 오래 덜컹거린다
func _rv_start(top: int) -> float: return [0.30, 0.45, 0.70, 0.95, 1.25, 1.50, 1.90][top]
func _kind() -> String: return {"slam": "slam", "float": "float"}.get(PET_ENTRY[_rv_pet], "hop")
## 뛰어나와 내려서기까지
func _land() -> float: return {"slam": 0.85, "float": 1.0}.get(_kind(), 0.62)
func _reveal(top: int) -> void:
	_rv_grade = top;_rv_skip = false;_rv_open = false;_rv_knock = -1;_rv_pet = reveal_pet if reveal_pet != "" else PETS[top][randi() % PETS[top].size()];_rv_t = 0.0
	room.dark_to = 0.35 + 0.05 * top
	var dur: float = _rv_start(top) + _land() + SPIN_T + [0.8, 0.9, 1.0, 1.2, 1.5, 1.8, 2.2][top]
	while _rv_t < dur and not _rv_skip: await get_tree().process_frame
	# 정해진 연출이 끝나면 "눌러서 계속"을 띄우고, 누를 때까지 펫을 계속 보여 준다
	_rv_wait = not _rv_skip
	while not _rv_skip: await get_tree().process_frame
	_rv_wait = false;_rv_t = -1.0
func _step_reveal(delta: float) -> void:
	var g := _rv_grade;var t0 := _rv_t - _rv_start(g);var was := t0 - delta
	if t0 < 0.0:      # 덜컹, 덜컹: 틈으로 새는 빛의 색이 오른다
		var step := mini(CLIMB[g].size() - 1, int(_rv_t / _rv_start(g) * CLIMB[g].size()))
		if step > _rv_knock:
			_rv_knock = step;_lid_hop = 7.0 + 2.0 * step;_leak = Color(INK[CLIMB[g][step]], 0.95);_bump = 0.7;_play("reel_stop", 0.8 + 0.2 * step);room.cheer(0.3 + 0.15 * step)
			for i in 6: _spark(Vector2(randf_range(24, 252), 100), Vector2(randf_range(-60, 60), randf_range(-150, -60)), INK[CLIMB[g][step]].lerp(Color.WHITE, 0.4))
		return
	if not _rv_open:      # 벌컥. 번쩍하는 사이에 화면이 상자로 다가선다
		_rv_open = true;_near = true;_win = [];_win_t = -1.0;_lights = "win";room.lift = true;sfx.emit("reveal");_flash = [0.55, 0.6, 0.65, 0.7, 0.8, 0.85, 0.9][g];_shake(1.5 + 0.5 * g, 0.35);_wave(_focus(), INK[g].lerp(Color.WHITE, 0.4));_burst(_focus(), 6 + 4 * g, g, 1.4);_fountain([5, 8, 14, 22, 34, 48, 70][g], g)
	_lid = minf(1.0, _lid + delta / 0.16)
	var land := _land()
	if was < land and t0 >= land:
		_play("win_%d" % g, 1.0);_shake(1.0 + (3.0 if _kind() == "slam" else 0.0), 0.3);_confetti([0, 10, 22, 40, 60, 90, 130][g]);_fountain([3, 5, 8, 12, 18, 26, 36][g], g)
		_burst(_focus() - Vector2(0, 80), 4 + 4 * g, g, 1.2);if g >= 3: _wave(_focus() - Vector2(0, 80), INK[g].lerp(Color.WHITE, 0.4))
	if g >= 5 and t0 > land and int(t0 / 1.3) != int(was / 1.3): _fountain(12, g)
func _draw_reveal() -> void:
	if _rv_t < 0.0 or not _rv_open: return
	var g := _rv_grade;var t0 := _rv_t - _rv_start(g);var ground := _focus() + Vector2(0, 4)
	var land := _land();var t1 := t0 - land
	var spinning := t1 < SPIN_T;var strip: Texture2D = _res("res://art/pet_hut/pets/%s_spin.png" % _rv_pet) if spinning else _tex("rv_%s_%02d" % [_rv_pet, int(t0 * 10.0) % 9]);var cell := strip.get_height()
	var u := clampf(t0 / land, 0.0, 1.0);var z := clampi(2 + int(u * 3.6), 2, 5);var at := ground;var kind := _kind()      # 뛰어나올수록 커진다. 정수배로만 키워 도트를 지킨다
	if u < 1.0:
		match kind:
			"slam": at.y = lerpf(ground.y, view.position.y - 40.0, 1.0 - pow(1.0 - minf(1.0, u / 0.5), 2.0)) if u < 0.55 else lerpf(view.position.y - 40.0, ground.y, pow((u - 0.55) / 0.45, 2.0))
			"float": at.y = ground.y - roundf(26.0 * u + 60.0 * sin(u * PI))
			_: at.y = ground.y - sin(u * PI) * 170.0
	if t1 >= 0.0 and kind == "float": at.y -= 20.0 + roundf(6.0 * cos(t1 * 2.4))
	if t1 >= 0.0: Room.oval(rv, ground, cell * 1.6 + 8.0, Color(0.10, 0.04, 0.02, 0.45), 5.0)
	var squash := 0.16 * exp(-maxf(0.0, t1) * 11.0) * cos(t1 * 26.0) if t1 >= 0.0 and kind != "float" else 0.0;var size_ := Vector2(cell * z * (1.0 + squash), cell * z * (1.0 - squash));var low := Room.under(strip, cell) if spinning else _under(strip);var box := Rect2((at - Vector2(size_.x * 0.5, size_.y - low * z)).round(), size_.round())
	if spinning:
		var w := t1 / SPIN_T if t1 >= 0.0 else 0.0;var turn_ := 2.0 * (1.0 - (1.0 - w) * (1.0 - w)) if t1 >= 0.0 else u * 2.0      # 두 바퀴, 갈수록 느려져 정면에서 멈춘다
		rv.draw_texture_rect_region(strip, box, Rect2(int(fposmod(turn_, 1.0) * 16.0) % 16 * cell, 0, cell, cell))
	else:
		var au: Texture2D = _res("res://art/pet_hut/pets/%s_fx_rv.png" % _rv_pet);var af := au.get_height();rv.draw_texture_rect_region(au, Rect2((box.get_center() - Vector2(af, af) * z * 0.5).round(), Vector2(af, af) * z), Rect2(int(t0 * 10.0) % 9 * af, 0, af, af));rv.draw_texture_rect(strip, box, false)
## 등급 글자가 위에서 쾅, 이름판이 아래에서 쑥
func _draw_tags() -> void:
	if _rv_t < 0.0 or not _rv_open: return
	var g := _rv_grade;var t1 := _rv_t - _rv_start(g) - _land();var ground := _focus() + Vector2(0, 4)
	if t1 < 0.0: return
	var tk := clampf(t1 / 0.16, 0.0, 1.0);var title := Room.art("grade_%d" % g);var k := 3.0 if tk < 0.4 else (2.0 if tk < 1.0 else 1.0);var ts := title.get_size() * k
	tags.draw_texture_rect(title, Rect2((ground + Vector2(-ts.x * 0.5, -212.0 - ts.y + (roundf(sin(t1 * 2.4) * 2.0) if t1 > 0.5 else 0.0))).round(), ts), false, Color(1, 1, 1, tk))
	var pk := 1.0 - pow(1.0 - clampf((t1 - 0.15) / 0.24, 0.0, 1.0), 3.0)
	if pk > 0.0:
		var py := roundf(ground.y + 26.0 + 60.0 * (1.0 - pk));tags.draw_texture(Room.art("plate"), Vector2(14, py), Color(1, 1, 1, pk))
		var note := reveal_note != "";_text(tags, Vector2(138, py + (32 if note else 41)), PET_NAME[_rv_pet], 2, Color(SAY[g], pk))
		if note: _text(tags, Vector2(138, py + 50), reveal_note, 1, Color("8a3a1c") if reveal_note.begins_with("새") else Color("6a5038"))
	if _rv_wait: _text(tags, Vector2(138, ground.y + 112), "화면을 눌러 계속", 1, Color(1, 0.96, 0.86, 0.6 + 0.4 * sin(clock * 4.0)), Color("2a1409"))
static var _low := {}
static func _under(t: Texture2D) -> float:
	var key := t.resource_path
	if not _low.has(key): _low[key] = float(t.get_height() - t.get_image().get_used_rect().end.y)
	return _low[key]
