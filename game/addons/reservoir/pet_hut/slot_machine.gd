## 펫 뽑기 기계: 오두막에 놓인 나무 보물 상자. 손잡이를 당기면 펫 카드가 돌고, 같은 펫 셋이 한 줄로 서면
## 뚜껑이 덜컹거리다 열리고, 화면이 상자로 바짝 다가서며 등급마다 다른 풍경 속에서 그 펫이 나온다(풍경은 pet_stage.gd).
## play(결과 3x3)만 부르면 끝까지 진행하고 finished 신호를 낸다.
## 확률과 결과는 오두막이 정하고, 여기는 보여 주기만 한다.
class_name SlotMachine
extends Node2D

signal finished(info: Dictionary)
## 효과음 자리: 이 이름에 소리를 연결한다. (lever, spin, reel_stop, win_0..win_6, jackpot, reveal)
signal sfx(name: String)

const Room := preload("res://addons/reservoir/pet_hut/slot_room.gd")
const S := preload("res://addons/reservoir/pet_hut/pet_stage.gd")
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
## 등급별 펫과 이름. 실제 뽑힌 펫 키는 reveal_pet에 넣는다.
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
## 내려서지 않고 떠 있는 펫
const FLOAT := ["c_puffbird", "b_sparrow", "a_owl", "s_fairy", "sss_lunar", "sss_seraph"]
## 재주가 제자리에서 도는 것이라, 평소 몸짓만 보여 주는 펫
const STILL := ["b_hedgehog", "s_fairy"]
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
## 뚜껑이 열린 뒤 펫이 제 모습을 드러내기까지(초). 등급이 높을수록 앞 장면이 길다
const LAND := [0.62, 0.74, 0.95, 1.50, 1.90, 2.20, 3.00]
const HIT := 1.7            # SSS: 별이 상자에 부딪히는 때
## SS: 번개가 떨어지는 때와 자리
const BOLTS := [[0.30, -104.0], [0.80, 108.0], [1.25, -62.0], [1.30, 74.0], [1.85, 0.0]]
## A: 수정이 돋는 자리 [가로, 굵기, 높이, 기울기]. 마지막이 펫을 품은 것
const CRYSTALS := [[-124.0, 30.0, 104.0, -0.16], [122.0, 30.0, 112.0, 0.15], [-82.0, 38.0, 150.0, -0.09], [84.0, 36.0, 142.0, 0.10], [0.0, 104.0, 236.0, 0.0]]
var loud := 1.0             # 설정의 효과음 크기
var sky: Control            # 방과 상자 사이의 풍경
var _hop_t := -10.0         # 마지막으로 바닥을 디딘 때(뚜껑이 열린 뒤 초)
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
	sky = _layer(self, 0, _draw_sky);cab = Node2D.new();add_child(cab)
	chest = _layer(cab, 0, _draw_chest)
	reels = SlotReels.new();reels.cell_size = CELL;reels.idle = IDLE;reels.glass = Room.art("glass");reels.position = WINDOW;_deal(-1);cab.add_child(reels)
	fx = _layer(cab, 20, _draw_fx)
	room.front.z_index = 25;add_child(room.front)
	rv = _layer(self, 40, _draw_reveal);top_fx = _layer(self, 45, _draw_top);tags = _layer(self, 48, _draw_tags)
	if _snd.is_empty():
		var names := ["lever", "spin", "reel_stop", "jackpot", "reveal"]
		for i in 7: names.append("win_%d" % i)
		for n in names: _snd[n] = load(A + "sfx/" + n + ".wav")
		for n in ["hop", "leaf", "ting", "shatter", "rocket", "boom", "comet", "impact", "halo"]: _snd[n] = load(A + "sfx/" + n + ".ogg")
		for i in 3: _snd["thunder%d" % i] = load("res://sfx/title/thunder%d.ogg" % (i + 1))
		_snd["splash"] = load("res://sfx/splash_b.wav")
	for i in 10:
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
	if _rv_t >= 0.0 and (_rv_grade <= 3 or _rv_t > _rv_start(_rv_grade) + LAND[_rv_grade] + 0.2): _rv_skip = true   # 자주 나오는 등급만 바로 넘긴다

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
	if not _snd.has(n) or loud <= 0.01: return
	for pl in _players:
		if not pl.playing: pl.volume_db = linear_to_db(loud);pl.pitch_scale = pitch;pl.stream = _snd[n];pl.play();return
	_players[0].volume_db = linear_to_db(loud);_players[0].pitch_scale = pitch;_players[0].stream = _snd[n];_players[0].play()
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
	_flash = 0.8;_burst(mid, 26, 6, 1.3);_shake(3.5, 0.5);_wave(mid, Color("ffe9a0"));_play("win_5", 1.2);_lights = "tease";room.say("!!!", Color("a82820"));room.cheer(1.0)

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
		sfx.emit("jackpot");room.say("대박!!!", Color("a82820"));_wave(mid, Color("fff0a0"));_flash = 0.5;room.cheer(1.5)
		for r in 3: for c in 3: _burst(_cell([r, c]), 6, 6, 0.9)
		await get_tree().create_timer(1.6).timeout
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

func _process(delta: float) -> void:
	clock += delta
	for i in 3: _col_flash[i] = maxf(0.0, _col_flash[i] - delta * 5.0)
	_bump = maxf(0.0, _bump - delta * 4.0);_flash = maxf(0.0, _flash - delta * 2.0);_shake_t = maxf(0.0, _shake_t - delta);_lid_hop = maxf(0.0, _lid_hop - delta * 40.0)
	if _win_t >= 0.0: _win_t += delta
	var sq := sin(_bump * PI) * 0.022;var sc := Vector2(1.0 + sq, 1.0 - sq);var foot := Room.FOOT;var off := (Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake_amp * minf(1.0, _shake_t * 5.0) * 1.4).round() if _shake_t > 0.0 else Vector2.ZERO
	_dim = move_toward(_dim, 1.0 if _near and _rv_t > _rv_start(_rv_grade) + 0.2 else 0.0, delta * 4.0)
	var z := 2.0 if _near else 1.0;var pin := _focus() - MOUTH * z if _near else foot - foot * sc
	cab.scale = sc * z if not _near else Vector2(z, z);cab.position = pin + off;room.scale = Vector2(z, z);room.position = (pin if _near else Vector2.ZERO) + off * 0.5;room.front.visible = not _near;reels.modulate = Color.WHITE.lerp(Color(0.40, 0.36, 0.44), _dim)
	for q in _rings: q.r += delta * 430.0
	_rings = _rings.filter(func(q): return q.r < 380.0)
	for q in _pops: q.t += delta
	_pops = _pops.filter(func(q): return q.t < q.d)
	for q in _parts:
		if q.get("wait", 0.0) > 0.0: q.wait -= delta;continue
		q.life -= delta;q.v.y += q.g * delta;q.p += q.v * delta;if q.has("drag"): q.v *= exp(-q.drag * delta)
	_parts = _parts.filter(func(q): return q.life > 0.0)
	if _rv_t >= 0.0: _rv_t += delta;_step_reveal(delta)
	chest.queue_redraw();sky.queue_redraw();fx.queue_redraw();top_fx.queue_redraw();rv.queue_redraw();tags.queue_redraw()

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
	var open := _open();if _near: chest.draw_texture(Room.art("shine"), Vector2(0, MOUTH.y - 250), Color(glow, 0.62 * _lid * (1.0 - open) * (0.86 + 0.14 * sin(clock * 5.0))))      # 상자에서 곧게 올라오는 빛
	chest.draw_texture(_tex("lever_pull_%02d" % _lever), LEVER)
	if _lid > 0.0 or _lid_hop > 0.0:
		chest.draw_texture(Room.art("lid_in"), Vector2.ZERO, Color(1, 1, 1, 1.0 - open))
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
			"puff": var u: float = 1.0 - q.life / q.d;Room.oval(top_fx, q.p, q.r * (0.5 + u), Color(q.c, (1.0 - u) * 0.8), 3.0)
			"leaf": var f := sin(clock * 9.0 + q.ph);var s := Vector2(8, 2) if absf(f) < 0.35 else Vector2(6, 5);top_fx.draw_rect(Rect2((q.p + Vector2(sin(clock * 3.0 + q.ph) * 7.0, 0)).round(), s), Color(q.c, a));top_fx.draw_rect(Rect2((q.p + Vector2(sin(clock * 3.0 + q.ph) * 7.0 + 1, 0)).round(), Vector2(s.x * 0.5, 2)), Color(q.c.lightened(0.5), a))
			"drop": top_fx.draw_rect(Rect2(q.p.round(), Vector2(3, clampf(absf(q.v.y) * 0.03, 3.0, 11.0))), Color(q.c, a));top_fx.draw_rect(Rect2(q.p.round(), Vector2(3, 3)), Color(1, 1, 1, a))
			"shard":      # 뾰족한 수정 조각이 돌며 튄다
				var f := int(clock * 14.0 + q.ph) % 4;var n: float = q.z
				for step in 2: for i in 7:
					var w: float = [2.0, 4.0, 6.0, 7.0, 5.0, 3.0, 2.0][i] * n;var d := (i - 3) * 2.0 * n;var b := Rect2(q.p.x + d, q.p.y - w * 0.5, 2.0 * n, w) if f == 2 else Rect2(q.p.x - w * 0.5 + d * [0.0, 0.8, 0.0, -0.8][f], q.p.y + d, w, 2.0 * n);b = Rect2(b.position.round(), b.size.round())
					if step == 0: top_fx.draw_rect(b.grow(1), Color(0.18, 0.06, 0.32, a))
					else: top_fx.draw_rect(b, Color(q.c, a));top_fx.draw_rect(Rect2(b.position, Vector2(b.size.x * 0.4, b.size.y) if f != 2 else Vector2(b.size.x, b.size.y * 0.4)), Color(1, 0.96, 1, a))
			"stone": var s: float = 7.0 * q.z;top_fx.draw_rect(Rect2(q.p.round() - Vector2.ONE, Vector2(s + 2, s + 2)), Color(0.05, 0.01, 0.02, a));top_fx.draw_rect(Rect2(q.p.round(), Vector2(s, s)), Color(q.c, a));top_fx.draw_rect(Rect2(q.p.round(), Vector2(s, 2)), Color(q.c.lightened(0.45), a))
			"feather": S.feather(top_fx, view, q.p, 2.0, sin(clock * 2.0 + q.ph), a)
			"pearl": _bit(top_fx, _res("res://art/pet_hut/mine/pearl.png"), q.p, 13, 13, 1, Color(1, 1, 1, a), q.z)
			"star": _bit(top_fx, Room.art("star"), q.p, 13, 13, int(clock * 8.0 + q.p.x) % 2, Color(q.c, a), q.z)
	if _flash > 0.0: top_fx.draw_rect(view, Color(1, 0.98, 0.90, _flash))

# ---------- 뚜껑이 열리고 펫이 나온다 ----------
## 뚜껑이 열리는 때(초). 등급이 높을수록 오래 덜컹거린다
func _rv_start(top: int) -> float: return [0.30, 0.45, 0.70, 0.95, 1.25, 1.50, 1.90][top]
func _reveal(top: int) -> void:
	_rv_grade = top;_rv_skip = false;_rv_open = false;_rv_knock = -1;_hop_t = -10.0;_rv_pet = reveal_pet if reveal_pet != "" else PETS[top][randi() % PETS[top].size()];_rv_t = 0.0
	room.dark_to = 0.35 + 0.05 * top
	var dur: float = _rv_start(top) + LAND[top] + [1.3, 1.5, 1.7, 2.0, 2.4, 2.8, 3.4][top]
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
		_rv_open = true;_near = true;_win = [];_win_t = -1.0;_lights = "win";room.lift = true;sfx.emit("reveal");_flash = [0.55, 0.6, 0.65, 0.7, 0.8, 0.85, 0.9][g];_shake(1.5 + 0.5 * g, 0.35);_wave(_focus(), INK[g].lerp(Color.WHITE, 0.4));if g < 6: _burst(_focus(), 6 + 4 * g, g, 1.4);_fountain([5, 8, 14, 22, 30, 26][g], g)      # SSS는 고요하게 어두워진다
	_lid = minf(1.0, _lid + delta / 0.16)
	var hit := func(at: float) -> bool: return was < at and t0 >= at
	var land: float = LAND[g];var foot := _focus() + Vector2(0, 4)
	match g:
		0:
			for at in [[land, 1.0], [land + 0.34, 0.6], [land + 0.58, 0.35]]: if hit.call(at[0]): _hop_t = t0;_play("hop", 1.0 + 0.12 * (1.0 - at[1]));_puffs(foot, int(8 * at[1]) + 2, Color("fff6dc"));_petals(int(14 * at[1]), [Color("ffffff"), Color("ffd0e0"), Color("ffe98a")])
		1:
			for at in [[land, 1.0], [land + 0.38, 0.5], [land + 0.66, 0.25]]: if hit.call(at[0]): _hop_t = t0;_play("leaf" if at[1] == 1.0 else "hop", 1.0);_puffs(foot, int(8 * at[1]) + 2, Color("e6ffd0"));_petals(int(26 * at[1]), [Color("8ee04a"), Color("4fae3a"), Color("d8ec6a")])
		2:
			if hit.call(0.05): _play("splash", 0.8);_drops(foot, 26, 1.0)
			if hit.call(land): _hop_t = t0;_play("splash", 1.15);_drops(foot, 54, 1.35);_wave(foot - Vector2(0, 40), Color("aef4ff"));_shake(1.5, 0.25)
		3:
			for i in 5: if hit.call(0.15 + i * 0.16): _play("ting", [1.0, 1.122, 1.26, 1.498, 0.75][i]);_shake(0.8, 0.12);for j in 6: _spark(foot + Vector2(CRYSTALS[i][0] + randf_range(-14, 14), 0), Vector2(randf_range(-60, 60), randf_range(-190, -80)), Color("f0c8ff"))
			if hit.call(land - 0.28): _play("ting", 2.0);_flash = 0.25;_shake(1.2, 0.3)
			if hit.call(land): _play("shatter");_flash = 0.7;_shake(2.5, 0.35);_wave(foot - Vector2(0, 90), Color("e6b0ff"));_shards(foot - Vector2(0, 100), 34)
		4:
			for i in 3: if hit.call(0.12 + i * 0.36): _play("rocket", 1.0 + 0.1 * i)
			for i in 3: if hit.call(0.46 + i * 0.36): _play("boom", 1.1 - 0.12 * i);_flash = maxf(_flash, 0.16)
			if hit.call(1.10): _play("halo")
			if hit.call(land): _hop_t = t0;_flash = 0.75;_shake(2.5, 0.35);_wave(foot - Vector2(0, 90), Color("ffe08a"));_wave(foot, Color.WHITE);_burst(foot - Vector2(0, 90), 26, 4, 1.3);_petals(40, [Color("ffd45a"), Color("fff0b0"), Color("ffa84a")])
		5:
			for i in BOLTS.size(): if hit.call(BOLTS[i][0]): var last: bool = i == BOLTS.size() - 1;_play("thunder%d" % (i % 3), 1.0 if last else 1.25);_flash = 1.0 if last else 0.35;_shake(5.0 if last else 2.2, 0.6 if last else 0.25);_stones(foot + Vector2(BOLTS[i][1], 0), 14 if last else 6)
			if hit.call(land): _hop_t = t0;_play("impact", 1.3);_shake(4.0, 0.45);_wave(foot, Color("ff8a4a"));_wave(foot - Vector2(0, 80), Color("ffd0a0"));_stones(foot, 26);_burst(foot - Vector2(0, 90), 20, 5, 1.4)
		6:
			if hit.call(0.85): _play("comet")
			if hit.call(HIT): _play("impact");_flash = 1.0;_shake(6.0, 0.8);for c in [Color.WHITE, S.INK[6]]: _wave(foot, c)
			if hit.call(HIT + 0.12): _wave(foot - Vector2(0, 60), Color.WHITE)
			if hit.call(HIT + 0.35): _play("halo")
			if hit.call(land):
				_hop_t = t0;_flash = 0.85;_shake(3.5, 0.4);for i in 3: _wave(foot - Vector2(0, 40.0 + 50.0 * i), [Color.WHITE, Color("ffe9a0"), Color("cfe0ff")][i])
				_burst(foot - Vector2(0, 100), 44, 6, 1.6);match _rv_pet:
					"sss_demon": _stones(foot, 30)
					"sss_seraph": _petals(30, [Color.WHITE], "feather")
					_: _petals(46, [Color.WHITE, Color("cfe0ff"), Color("fff0b0")])
	if hit.call(land):
		_play("win_%d" % g, 1.0);_burst(foot - Vector2(0, 80), 4 + 3 * g, g, 1.1);_fountain([3, 5, 8, 12, 18, 26, 36][g], g)
	if g >= 4 and t0 > land and int(t0 / 1.6) != int(was / 1.6): _fountain(9, g)
func _puffs(p: Vector2, n: int, c: Color) -> void:
	for i in n: var s := -1.0 if i % 2 else 1.0;_parts.append({"k": "puff", "p": p + Vector2(s * randf_range(10, 46), randf_range(-4, 4)), "v": Vector2(s * randf_range(30, 120), randf_range(-34, -6)), "g": 0.0, "drag": 3.0, "life": 0.55, "d": 0.55, "r": randf_range(9, 17), "c": c})
func _petals(n: int, inks: Array, kind := "leaf") -> void:
	for i in n: _parts.append({"k": kind, "p": _focus() + Vector2(randf_range(-40, 40), -40), "v": Vector2(randf_range(-260, 260), randf_range(-430, -120)), "g": 150.0, "drag": 1.7, "life": randf_range(1.6, 3.0), "c": inks[i % inks.size()], "ph": randf() * 6.0})
func _drops(p: Vector2, n: int, power: float) -> void:
	for i in n: var s := -1.0 if i % 2 else 1.0;_parts.append({"k": "drop", "p": p + Vector2(s * randf_range(6, 66), 0), "v": Vector2(s * randf_range(30, 210), randf_range(-520, -190)) * power, "g": 900.0, "life": randf_range(0.7, 1.3), "c": [Color("8ae8ff"), Color("4ab4e8"), Color("c8f8ff")][i % 3]})
func _shards(p: Vector2, n: int) -> void:
	for i in n: _parts.append({"k": "shard", "p": p + Vector2(randf_range(-44, 44), randf_range(-100, 90)), "v": Vector2(randf_range(-300, 300), randf_range(-360, 60)), "g": 640.0, "life": randf_range(0.8, 1.5), "c": [Color("c07af4"), Color("8a4ad0"), Color("e0a8ff")][i % 3], "ph": randf() * 9.0, "z": 1 + i % 3})
func _stones(p: Vector2, n: int) -> void:
	for i in n: _parts.append({"k": "stone", "p": p + Vector2(randf_range(-24, 24), 0), "v": Vector2(randf_range(-240, 240), randf_range(-470, -130)), "g": 980.0, "life": randf_range(0.7, 1.3), "c": [Color("4a1a18"), Color("7a2a1c"), Color("2e1216")][i % 3], "z": 1 + i % 2})
	for i in n: _spark(p + Vector2(randf_range(-20, 20), 0), Vector2(randf_range(-230, 230), randf_range(-380, -100)), Color("ffb05a") if i % 2 else Color("ffe9a0"))

# ---------- 풍경과 펫 ----------
## 풍경이 열린 정도(0~1)
func _open() -> float:
	if _rv_t < 0.0 or not _rv_open: return 0.0
	var t0 := _rv_t - _rv_start(_rv_grade);return 1.0 if _rv_grade == 6 else _ease(clampf((t0 - 0.04) / 0.32, 0.0, 1.0))
static func _ease(k: float) -> float: return 1.0 - pow(1.0 - k, 3.0)
static func _back_out(k: float) -> float: var q := k - 1.0;return 1.0 + 2.7 * q * q * q + 1.7 * q * q
func _draw_sky() -> void:
	var open := _open();if open <= 0.0: return
	var t0 := _rv_t - _rv_start(_rv_grade);var g := _rv_grade;var ground := _focus().y + 4.0;var all := view.grow(24.0)
	if g == 6 and t0 < HIT: _cosmos(all, t0, ground);return
	var w := all.size.x * open;var area := Rect2(all.get_center().x - w * 0.5, all.position.y, w, all.size.y)      # 가운데가 갈라지며 양옆으로 열린다
	S.back(sky, area, _rv_pet, clock, 2.0, ground, 1.0, 0.12);S.air(sky, area, _rv_pet, clock, 2.0, ground, true, open)
	if open < 1.0: for s in [area.position.x, area.end.x - 6.0]: sky.draw_rect(Rect2(s, area.position.y, 6, area.size.y), Color(1, 1, 0.94, 1.0 - open * 0.6))
	S.glow(sky, area, Vector2(all.get_center().x, ground - 92.0), 170.0, Color(S.INK[g].lerp(Color.WHITE, 0.2), [0.30, 0.30, 0.34, 0.50, 0.55, 0.45, 0.60][g] * open))
	if g == 6: var veil := clampf(1.0 - (t0 - HIT - 0.25) / 1.0, 0.0, 1.0);if veil > 0.0: sky.draw_rect(all, Color(1, 0.99, 0.95, veil))      # 부딪힌 뒤의 하얀 빛이 걷히며 그 펫의 세상이 드러난다
## SSS의 앞 장면: 온통 어두워지고 별이 켜지더니, 별자리가 이어지고 별 하나가 떨어진다
func _cosmos(all: Rect2, t0: float, ground: float) -> void:
	var k := clampf(t0 / 0.35, 0.0, 1.0);sky.draw_rect(all, Color(0.015, 0.02, 0.07, k))
	for i in 90:
		var on := clampf((t0 - 0.12 - S.rnd(i, 1.0) * 0.7) * 5.0, 0.0, 1.0);var p := Vector2(all.position.x + S.rnd(i, 2.0) * all.size.x, all.position.y + S.rnd(i, 3.0) * (ground - all.position.y));var tw := 0.6 + 0.4 * sin(clock * 5.0 + i * 1.7)
		if i % 9 == 0: S.spark(sky, all, p, 3.0 * tw * on, 2.0, Color([Color.WHITE, Color("ffe9a0"), Color("b8c8ff")][i % 3], on))
		else: sky.draw_rect(Rect2(p.round(), Vector2.ONE * (2.0 if i % 3 else 4.0)), Color(0.86, 0.92, 1.0, on * tw))
	var c := Vector2(all.get_center().x, ground - 236.0);var pts: Array = []
	for i in 11: pts.append(c + Vector2.from_angle(-PI * 0.5 + TAU * (i % 10) / 10.0) * (118.0 if i % 2 == 0 else 50.0))      # 별 모양 별자리
	var run := clampf((t0 - 0.40) / 0.62, 0.0, 1.0) * 10.0
	for i in 10:
		var on := clampf(run - i, 0.0, 1.0);if on <= 0.0: break
		var q: Vector2 = pts[i].lerp(pts[i + 1], on);var n := int(pts[i].distance_to(q) / 6.0)
		for s in n: sky.draw_rect(Rect2(pts[i].lerp(q, float(s) / maxf(1.0, n)).round(), Vector2(3, 3)), Color(1, 0.95, 0.72, 0.85))
		S.spark(sky, all, pts[i], 4.0 + sin(clock * 7.0 + i), 2.0, Color(1, 0.98, 0.84))
## 그 순간의 펫: 자리, 크기, 덧칠
func _pose(t0: float) -> Dictionary:
	var g := _rv_grade;var land: float = LAND[g];var u := clampf(t0 / land, 0.0, 1.0);var t1 := t0 - land;var y := 0.0;var z := 5;var a := 1.0;var ink := Color(1, 1, 1, 0)
	match g:
		0:
			z = clampi(2 + int(u * 3.6), 2, 5);y = -sin(u * PI) * 170.0
			for h in [[0.0, 0.34, 30.0], [0.34, 0.58, 13.0]]: if t1 >= h[0] and t1 < h[1]: y = -sin((t1 - h[0]) / (h[1] - h[0]) * PI) * h[2]
		1:
			y = -(1.0 - u * u) * (_focus().y - view.position.y + 120.0)
			for h in [[0.0, 0.38, 56.0], [0.38, 0.66, 22.0]]: if t1 >= h[0] and t1 < h[1]: y = -sin((t1 - h[0]) / (h[1] - h[0]) * PI) * h[2]
		2: z = clampi(3 + int(u * 4.0), 3, 5);y = -_lift(t0)
		3: a = clampf((t0 - 0.62) / 0.5, 0.0, 1.0);ink = Color(Color("22064a"), 1.0) if t1 < 0.0 else Color(1, 1, 1, clampf(1.0 - t1 / 0.28, 0.0, 1.0))
		4: var v := clampf((t0 - 1.12) / 0.78, 0.0, 1.0);a = 1.0 if v > 0.0 else 0.0;y = -330.0 * (1.0 - _ease(v));ink = Color(Color("fff2b8"), 1.0) if t1 < 0.0 else Color(1, 0.98, 0.86, clampf(1.0 - t1 / 0.4, 0.0, 1.0))
		5: a = 1.0 if t0 >= 1.85 else 0.0;ink = Color(0.03, 0.0, 0.02, 1.0) if t1 < 0.0 else Color(1, 0.5, 0.25, clampf(1.0 - t1 / 0.35, 0.0, 1.0))
		6: var v := clampf((t0 - HIT - 0.15) / (land - HIT - 0.15), 0.0, 1.0);a = clampf(v * 3.0, 0.0, 1.0);y = -46.0 * (1.0 - v);ink = Color(Color({"sss_apostle": "2e2c72", "sss_demon": "2c0508", "sss_lunar": "34549c", "sss_seraph": "c08428"}[_rv_pet]), 1.0) if t1 < 0.0 else Color(1, 1, 1, clampf(1.0 - t1 / 0.5, 0.0, 1.0))
	if t1 >= 0.0 and FLOAT.has(_rv_pet) and g > 1: y -= (20.0 + roundf(6.0 * cos(t1 * 2.4))) * minf(1.0, t1 * 3.0)
	var since := t0 - _hop_t;return {"y": y, "z": z, "a": a, "ink": ink, "sq": 0.20 * exp(-since * 10.0) * cos(since * 24.0) if since < 0.8 else 0.0}
## 그 순간의 펫 그림 [그림, 자를 칸, 기운, 기운 칸]. 내려서며 재주를 한 번 부리고, 그 뒤로는 평소 몸짓 세 바퀴마다 다시 부린다
func _look(t: float) -> Array:
	var n := int(t * 10.0) % 36;var f := n % 9;var trick := n < 9 and not STILL.has(_rv_pet);var aura := _res("res://art/pet_hut/pets/%s_fx_%s.png" % [_rv_pet, "rv" if trick else "move"]);var a := aura.get_height()
	var strip := _tex("rv_%s_%02d" % [_rv_pet, f]) if trick else _res("res://art/pet_hut/pets/%s_move.png" % _rv_pet);var h := strip.get_height()
	return [strip, Rect2(0 if trick else f * h, 0, h, h), aura, Rect2(f * a, 0, a, a)]
## B: 펫을 떠받치는 물기둥의 높이
func _lift(t0: float) -> float: return 0.0 if t0 >= LAND[2] else (165.0 * _ease(t0 / 0.5) if t0 < 0.5 else 165.0 * (1.0 - pow((t0 - 0.5) / (LAND[2] - 0.5), 2.0)))
func _draw_reveal() -> void:
	if _rv_t < 0.0 or not _rv_open: return
	var g := _rv_grade;var t0 := _rv_t - _rv_start(g);var ground := _focus() + Vector2(0, 4);var t1: float = t0 - LAND[g];var all := view.grow(24.0)
	for i in 10: rv.draw_rect(Rect2(all.position.x, ground.y + 22.0 + i * 14.0, all.size.x, 14.0 if i < 9 else 900.0), Color(S.BACK[g].darkened(0.55), 0.075 * i * _dim))      # 아래 상자는 어둠에 잠기고 펫만 남는다
	_stage_back(g, t0, ground, all)
	var q := _pose(t0)
	if q.a > 0.0:
		var look := _look(maxf(0.0, t1 if g >= 3 else t0));var strip: Texture2D = look[0];var cut: Rect2 = look[1];var cell := cut.size.x;var z: float = q.z;var size_ := Vector2(cell * z * (1.0 + q.sq), cell * z * (1.0 - q.sq));var at := ground + Vector2(0, q.y);var box := Rect2((at - Vector2(size_.x * 0.5, size_.y - _under(_tex("rv_%s_00" % _rv_pet)) * z)).round(), size_.round())
		if g != 2 or t1 >= 0.0: Room.oval(rv, ground, (cell * 1.6 + 8.0) * clampf(1.0 + q.y / 260.0, 0.3, 1.0), Color(0.06, 0.02, 0.05, 0.5 * q.a), 5.0)
		if t1 < 0.0 and g >= 3:      # 그림자 모습을 두르는 빛 테
			for o in [Vector2(-5, 0), Vector2(5, 0), Vector2(0, -5), Vector2(0, 5)]: rv.draw_texture_rect_region(S.shade(strip), Rect2(box.position + o, box.size), cut, Color(S.INK[g].lerp(Color.WHITE, 0.4), 0.8 * q.a))
		rv.draw_texture_rect_region(strip, box, cut, Color(1, 1, 1, q.a))
		if q.ink.a > 0.0: rv.draw_texture_rect_region(S.shade(strip), box, cut, Color(q.ink, q.ink.a * q.a))
		if t1 >= 0.0: var af: float = look[3].size.x;rv.draw_texture_rect_region(look[2], Rect2((box.get_center() - Vector2(af, af) * z * 0.5).round(), Vector2(af, af) * z), look[3], Color(1, 1, 1, clampf(1.0 - q.ink.a * 1.6, 0.0, 1.0)))      # 앞을 지나는 기운이 몸을 가리도록 펫 다음에 그린다
	_stage_front(g, t0, ground, all)
	if g != 6 or t0 > HIT + 0.6: S.air(rv, Rect2(all.position, Vector2(all.size.x, ground.y + 20.0 - all.position.y)), _rv_pet, clock, 2.0, ground.y, false, _open() if g != 6 else clampf(t0 - HIT - 0.6, 0.0, 1.0))
## 펫 뒤에서 벌어지는 일
func _stage_back(g: int, t0: float, ground: Vector2, all: Rect2) -> void:
	match g:
		2:
			var up := _lift(t0)
			if up > 2.0:      # 솟는 물기둥
				var n := int(up / 4.0)
				for i in n: var u := float(i) / n;var w := roundf((62.0 - 18.0 * sin(u * PI)) + 4.0 * sin(i * 0.7 - clock * 16.0));var y := ground.y - i * 4.0;rv.draw_rect(Rect2(ground.x - w, y, w * 2.0, 4), Color("2f9fdc").lerp(Color("bff6ff"), u * u));rv.draw_rect(Rect2(ground.x - w, y, 6, 4), Color("e8fdff"));rv.draw_rect(Rect2(ground.x + w - 6, y, 6, 4), Color("e8fdff"));if i % 3 == 0: rv.draw_rect(Rect2(ground.x - w + 16 + fposmod(i * 23.0 + clock * 30.0, maxf(1.0, w * 2.0 - 44.0)), y, 12, 3), Color(1, 1, 1, 0.7))
				for i in 17: var a := PI * i / 16.0;rv.draw_rect(Rect2((ground + Vector2(cos(a) * 66.0, -up - 4.0 - 7.0 * absf(sin(i * 1.9 + clock * 11.0)))).round() - Vector2(5, 4), Vector2(11, 9)), Color(1, 1, 1, 0.95))
		3:
			for i in 4 if t0 >= LAND[3] else 5:
				var k := _back_out(clampf((t0 - 0.15 - i * 0.16) / 0.24, 0.0, 1.0));if t0 > 0.15 + i * 0.16: S.crystal(rv, all, ground + Vector2(CRYSTALS[i][0], 10), CRYSTALS[i][1], CRYSTALS[i][2] * k, CRYSTALS[i][3], 3.0, 1.0, clampf(1.0 - (t0 - 0.15 - i * 0.16) * 3.0, 0.0, 0.8) + (0.35 * maxf(0.0, sin(clock * 2.4 + i)) if t0 > LAND[3] else 0.0))
		4:
			for i in 3:      # 쏘아 올린 불꽃 셋
				var s: float = 0.12 + i * 0.36;var p := Vector2(ground.x + [-92.0, 96.0, 4.0][i], ground.y - [330.0, 370.0, 410.0][i]);var u := (t0 - s) / 0.34
				if u > 0.0 and u < 1.0: S.meteor(rv, all, Vector2(p.x, lerpf(ground.y, p.y, _ease(u))), Vector2(0, -1), 12, 3.0, Color("ffb050"), 1.0)
				S.firework(rv, all, p, t0 - s - 0.34, 2.0, [Color("ffd45a"), Color("ff7a8a"), Color("9ae0ff")][i], i + 1, 1.5)
			_beam(t0, 1.05, LAND[4] + 0.35, 92.0, ground, all, Color("ffdf8a"))
		5:
			for i in BOLTS.size():
				var u: float = t0 - BOLTS[i][0];var last := i == BOLTS.size() - 1;if u < 0.0 or u > (0.34 if last else 0.22): continue
				S.bolt(rv, all, Vector2(ground.x + BOLTS[i][1] + S.rnd(i, 4.0) * 70.0 - 35.0, all.position.y), ground + Vector2(BOLTS[i][1], 0), 2.0, i + 11, Color("ff7a3a"), 1.0 if fposmod(u, 0.12) < 0.08 else 0.45, 2.4 if last else 1.4)
			if t0 > LAND[5]:      # 갈라진 틈으로 붉은 빛이 샌다
				for i in 26: var side := -1.0 if i % 2 else 1.0;var d := 24.0 + (i / 2) * 12.0;var hot := 0.55 + 0.45 * sin(clock * 5.0 - d * 0.05);if d < (t0 - LAND[5]) * 700.0: rv.draw_rect(Rect2((ground + Vector2(side * d - 6, 2.0 + 5.0 * S.rnd(i, 8.0))).round(), Vector2(13, 4)), Color(0.10, 0.0, 0.0, 0.8));rv.draw_rect(Rect2((ground + Vector2(side * d - 5, 3.0 + 5.0 * S.rnd(i, 8.0))).round(), Vector2(11, 2)), Color(1.0, 0.45 + 0.4 * hot, 0.15, hot))
		6:
			if t0 < HIT: for i in 6: rv.draw_rect(Rect2(all.position.x, ground.y - 60.0 + i * 12.0, all.size.x, 12.0 if i < 5 else 900.0), Color(0.015, 0.02, 0.07, 0.17 * (i + 1) * clampf(t0 / 0.35, 0.0, 1.0)))      # 진주 더미도 어둠에 잠긴다
			var u := clampf((t0 - 0.85) / (HIT - 0.85), 0.0, 1.0)
			if u > 0.0 and u < 1.0:      # 떨어지는 별
				var from := Vector2(all.end.x + 30.0, all.position.y + 20.0);var p := from.lerp(ground - Vector2(0, 14), u * u);var d := (ground - from).normalized();S.glow(rv, all, p, 60.0 + 90.0 * u, Color(1, 0.9, 0.6, 0.9));S.meteor(rv, all, p, d, 60, 4.0, Color("ff9a3a"), 1.0);S.meteor(rv, all, p + Vector2(5, 5), d, 40, 3.0, Color("ffd45a"), 0.8);rv.draw_rect(Rect2(p.round() - Vector2(9, 9), Vector2(18, 18)), Color("fff6d0"));rv.draw_rect(Rect2(p.round() - Vector2(6, 6), Vector2(12, 12)), Color.WHITE)
			_beam(t0, HIT, LAND[6] + 0.45, 128.0, ground, all, Color("fff0c0"))
## 위에서 곧게 내리는 빛기둥
func _beam(t0: float, from: float, to: float, wide: float, ground: Vector2, all: Rect2, ink: Color) -> void:
	if t0 < from or t0 > to: return
	var k := _ease(clampf((t0 - from) / 0.28, 0.0, 1.0)) * clampf((to - t0) / 0.32, 0.0, 1.0)
	for i in 4: var w := roundf(wide * k * [1.0, 0.76, 0.5, 0.26][i] * (1.0 + 0.03 * sin(clock * 20.0 + i)));rv.draw_rect(Rect2(ground.x - w * 0.5, all.position.y, w, ground.y - all.position.y), Color(ink.lerp(Color.WHITE, i / 3.0), [0.30, 0.36, 0.46, 0.75][i] * k))
	for i in 10: var u := fposmod(clock * 1.4 + S.rnd(i, 2.0), 1.0);rv.draw_rect(Rect2(Vector2(ground.x + (S.rnd(i, 3.0) - 0.5) * wide * k, lerpf(ground.y, all.position.y, u)).round(), Vector2(3, 12)), Color(1, 1, 1, 0.8 * k * sin(u * PI)))
## 펫 앞에서 벌어지는 일
func _stage_front(g: int, t0: float, ground: Vector2, all: Rect2) -> void:
	if g == 3 and t0 > 0.79 and t0 < LAND[3]:      # 펫을 품은 수정의 앞면. 깨지기 직전에 금이 간다
		var k := _back_out(clampf((t0 - 0.79) / 0.24, 0.0, 1.0));S.crystal(rv, all, ground + Vector2(0, 10), CRYSTALS[4][1], CRYSTALS[4][2] * k, 0.0, 3.0, 0.24, 0.2)
		if t0 > LAND[3] - 0.28: for i in 5: S.bolt(rv, all, ground + Vector2(-6 + i * 4, -150), ground + Vector2((i - 2) * 26.0, -20.0 - 24.0 * (i % 2)), 2.0, i + 40, Color("ffffff"), 0.9, 0.5, false)
	elif g == 2 and t0 > LAND[2] and t0 < LAND[2] + 0.5: S.ring(rv, all, ground + Vector2(0, 6), 30.0 + (t0 - LAND[2]) * 260.0, 3.0, Color(0.85, 1, 1, 1.0 - (t0 - LAND[2]) * 2.0))
## 등급 글자가 한 자씩 위에서 쾅, 이름판이 아래에서 쑥
func _draw_tags() -> void:
	if _rv_t < 0.0 or not _rv_open: return
	var g := _rv_grade;var t1: float = _rv_t - _rv_start(g) - LAND[g];var ground := _focus() + Vector2(0, 4)
	if t1 < 0.0: return
	var title := Room.art("grade_%d" % g);var ts := title.get_size();var n: int = [1, 1, 1, 1, 1, 2, 3][g];var w := ts.x / n;var up := roundf(sin(t1 * 2.4) * 2.0) if t1 > 1.0 else 0.0;var at := (ground + Vector2(-ts.x * 0.5, -226.0 - (14.0 if g > 3 and FLOAT.has(_rv_pet) else 0.0) - ts.y + up)).round()
	for i in n:
		var u := clampf((t1 - 0.17 * i) / 0.15, 0.0, 1.0);if u <= 0.0: continue
		var k := 3.0 if u < 0.4 else (2.0 if u < 1.0 else 1.0);var c := at + Vector2((i + 0.5) * w, ts.y * 0.5);tags.draw_texture_rect_region(title, Rect2((c - Vector2(w, ts.y) * k * 0.5).round(), Vector2(w, ts.y) * k), Rect2(i * w, 0, w, ts.y), Color(1, 1, 1, u))
		if t1 - 0.17 * i > 0.15 and t1 - 0.17 * i < 0.27: tags.draw_texture_rect_region(S.shade(title), Rect2(at + Vector2(i * w, 0), Vector2(w, ts.y)), Rect2(i * w, 0, w, ts.y), Color(1, 1, 1, 0.8))
	var shine := fposmod(t1 - 0.9, 2.6) / 0.5      # 글자 위로 윤기가 흐른다
	if t1 > 0.9 and shine < 1.0:
		for row in 11: var x := (ts.x + 60.0) * shine - 20.0 - row * 4.0;var a := maxf(0.0, x);var b := minf(ts.x, x + 14.0);if b > a: tags.draw_texture_rect_region(S.shade(title), Rect2(at + Vector2(a, row * 8.0), Vector2(b - a, minf(8.0, ts.y - row * 8.0))), Rect2(a, row * 8.0, b - a, minf(8.0, ts.y - row * 8.0)), Color(1, 1, 1, 0.62))
	var pk := 1.0 - pow(1.0 - clampf((t1 - 0.15 - 0.12 * n) / 0.24, 0.0, 1.0), 3.0)
	if pk > 0.0:
		var py := roundf(ground.y + 26.0 + 60.0 * (1.0 - pk));tags.draw_texture(Room.art("plate"), Vector2(14, py), Color(1, 1, 1, pk))
		var note := reveal_note != "";var fresh := reveal_note.begins_with("새");_text(tags, Vector2(138, py + (32 if note else 41)), PET_NAME[_rv_pet], 2, Color(SAY[g], pk))
		if note: _text(tags, Vector2(138, py + 50), reveal_note, 1, Color("8a3a1c") if fresh else Color("6a5038"))
		if fresh and pk >= 1.0: var s := Vector2(69, 33) * (1.0 + 0.6 * exp(-(t1 - 0.5) * 9.0));tags.draw_texture_rect(S.pic("res://art/shops/stamp_new.png"), Rect2((Vector2(30, py - 4.0 + roundf(sin(clock * 4.0) * 2.0)) - s * 0.5).round(), s), false)
	if _rv_wait: _text(tags, Vector2(138, ground.y + 112), "화면을 눌러 계속", 1, Color(1, 0.96, 0.86, 0.6 + 0.4 * sin(clock * 4.0)), Color("2a1409"))
static var _low := {}
static func _under(t: Texture2D) -> float:
	var key := t.resource_path
	if not _low.has(key): _low[key] = float(t.get_height() - t.get_image().get_used_rect().end.y)
	return _low[key]
