## 펫 뽑기 기계(2.40에 새로 꾸밈): 막이 열리고 → 손잡이 → 릴 → 당첨 줄 → 막이 닫혔다 열리며 큰 진주 → 진주가 깨지고 펫이 나온다.
## play(결과 3x3)만 부르면 끝까지 진행하고 finished 신호를 낸다. 확률과 결과는 오두막이 정하고, 여기는 보여 주기만 한다.
class_name SlotMachine
extends Node2D

signal finished(info: Dictionary)
## 효과음 자리: 이 이름에 소리를 연결한다. (lever, spin, reel_stop, win_0..win_6, jackpot, reveal)
signal sfx(name: String)

const Stage := preload("res://addons/reservoir/pet_hut/slot_stage.gd")
const A := "res://art/pet_hut/slot/"
const GRADES := ["D", "C", "B", "A", "S", "SS", "SSS"]
## 8개 줄(행3·열3·대각2). 각 칸은 [행, 열]
const LINES := [
	[[0,0],[0,1],[0,2]], [[1,0],[1,1],[1,2]], [[2,0],[2,1],[2,2]],
	[[0,0],[1,0],[2,0]], [[0,1],[1,1],[2,1]], [[0,2],[1,2],[2,2]],
	[[0,0],[1,1],[2,2]], [[0,2],[1,1],[2,0]],
]
## 좌표 단위는 게임 화면 1칸(폰 4픽셀). 그림은 도트 하나가 폰 3픽셀이 되도록 0.75배로 그린다.
const ART := 0.75
const BODY_POS := Vector2(23.0, 25.0)      # 몸통이 보이는 자리의 왼쪽 위
const BODY_H := 332.0
const FOOT := 355.0                         # 발이 바닥에 닿는 높이
const WINDOW_POS := Vector2(66.75, 128.0)
const CELL := Vector2(46, 40)
const LEVER_POS := Vector2(228.0, 100.0)
const LAMP_X := [82.5, 108.75, 135.75, 162.75, 189.75]
const LAMP_Y := 266.0
const SIGN := Vector2(135.75, 100.0)       # 간판 글자의 가운데 밑줄
const TRAY := Vector2(135.75, 298.0)
## 전구 자리: 부채 끝 13, 간판 위 9, 창 양옆 7줄(automation/pet_art/slot.py가 찍어 준 값)
const BULBS := [Vector2(54.05, 79.07), Vector2(62.75, 64.51), Vector2(74.01, 51.83), Vector2(87.44, 41.47), Vector2(102.57, 33.8), Vector2(118.86, 29.09), Vector2(135.75, 27.5), Vector2(152.64, 29.09), Vector2(168.93, 33.8), Vector2(184.06, 41.47), Vector2(197.49, 51.83), Vector2(208.75, 64.51), Vector2(217.45, 79.07), Vector2(74, 71.5), Vector2(89.45, 71.5), Vector2(104.9, 71.5), Vector2(120.35, 71.5), Vector2(135.8, 71.5), Vector2(151.25, 71.5), Vector2(166.7, 71.5), Vector2(182.15, 71.5), Vector2(197.6, 71.5), Vector2(63, 134), Vector2(208.5, 134), Vector2(63, 152), Vector2(208.5, 152), Vector2(63, 170), Vector2(208.5, 170), Vector2(63, 188), Vector2(208.5, 188), Vector2(63, 206), Vector2(208.5, 206), Vector2(63, 224), Vector2(208.5, 224), Vector2(63, 242), Vector2(208.5, 242)]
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
const INK := [Color("c9d2de"), Color("6fe39a"), Color("5ab4ff"), Color("c58aff"), Color("ffc94a"), Color("ff6a5a"), Color("ff8ae0")]
## 진주가 금 갈 때마다 빛 색이 한 등급씩 오르며 기대하게 한다
const CLIMB := [[0], [0, 1], [0, 1, 2], [0, 1, 2, 3], [1, 2, 3, 4], [2, 3, 4, 5], [2, 3, 4, 6]]
var reveal_pet := ""
var reveal_note := ""       # 이름판 밑에 붙는 한마디(새 펫, 중복 등)
var stage: Stage            # 뒤 무대. 없으면(시험) 기계만 그린다
var screen := Rect2(0, 0, 270, 660)      # 기계 좌표로 본 화면 전체
var busy := false
var reels: SlotReels
var cab: Node2D             # 몸통, 릴, 전구를 묶은 것: 들썩임과 확대를 한꺼번에
var face: Control
var fx: Control
var veil: ColorRect
var top_fx: Control
var rv: Control
var clock := 0.0
var _players: Array[AudioStreamPlayer] = []
static var _snd := {}
var _font: FontFile         # 오두막의 글꼴을 같이 쓴다
var _parts: Array = []      # 진주·동전·색종이·조각
var _sprs: Array = []       # 여러 장짜리 폭발
var _pops: Array = []       # 커지며 흐려지는 한 장
var _lights := "idle"       # 전구가 노는 방식
var _lamp_hold := [false, false, false]
var _lamp_n := 0
var _lever := 0
var _sign := "펫 뽑기"
var _sign_ink := Color("ffe6a0")
var _col_flash := [0.0, 0.0, 0.0]
var _bump := 0.0            # 릴이 설 때 기계가 눌리는 힘
var _zoom := 0.0
var _zoom_to := 0.0
var _shake_t := 0.0
var _shake_amp := 0.0
var _dark := 0.0
var _dark_to := 0.0
var _hole := Rect2()
var _ring := -1.0
var _ring_at := Vector2.ZERO
var _ring_ink := Color("fff2b0")
var _flash := 0.0
var _win: Array = []        # 당첨 줄 [칸 셋]
var _win_t := -1.0
var _tier := 0
var _grid: Array = []
var _bn_t := -1.0
var _can_skip := true
var _pending_top := -1
var _mode := ""
var _rv_t := -1.0
var _rv_grade := 0
var _rv_skip := false
var _rv_wait := false
var _rv_open := false       # 진주가 깨졌는지
var _rv_crack := 0
var _rv_pet := ""
const SPIN_T := 4.0         # 나온 뒤 천천히 두 바퀴 도는 시간
static var _tx := {}
static func _tex(n: String) -> Texture2D: return _res(A + n + ".png")
static func _res(path: String) -> Texture2D:      # 그리는 도중에 놓치지 않게 붙들어 둔다
	if not _tx.has(path): _tx[path] = load(path)
	return _tx[path]

## 글자. 이 층은 게임의 글자 층보다 위에 있어 기계가 직접 그린다. 글꼴의 원래 크기(16)로 찍고 통째로 늘려야 도트가 또렷하다.
func _text(c: CanvasItem, at: Vector2, text: String, size_: int, col: Color, edge := Color(0.04, 0.03, 0.14)) -> void:
	var k := size_ / 16.0;c.draw_set_transform((at - Vector2(_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * 0.5 * k, 0)).snappedf(0.25), 0.0, Vector2(k, k))
	for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(0, 2)]: c.draw_string(_font, o, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(edge, col.a))
	c.draw_string(_font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col);c.draw_set_transform(Vector2.ZERO)

func _ready() -> void:
	cab = Node2D.new();add_child(cab)
	var body := Sprite2D.new();body.texture = Stage.art("body");body.centered = false;body.scale = Vector2(ART, ART);cab.add_child(body)
	reels = SlotReels.new()
	var syms: Array[Texture2D] = []
	for g in GRADES: syms.append(_tex("sym_" + g))
	reels.symbols = syms;reels.cell_size = CELL;reels.symbol_scale = ART;reels.position = WINDOW_POS;reels.idle = [[3, 4, 2], [6, 6, 6], [0, 5, 1]];cab.add_child(reels)      # 뽑기 칸의 작은 그림(gacha.png)과 같은 배치
	face = _layer(cab, 12, _draw_face);fx = _layer(cab, 20, _draw_fx)
	veil = ColorRect.new();veil.position = screen.position;veil.size = screen.size;veil.z_index = 25;veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new();mat.shader = load("res://addons/reservoir/pet_hut/slot_veil.gdshader");mat.set_shader_parameter("area", screen.size);veil.material = mat;add_child(veil)
	top_fx = _layer(self, 30, _draw_top);rv = _layer(self, 40, _draw_reveal)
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
	var c := Control.new();c.size = Vector2(270, 420);c.z_index = z;c.mouse_filter = Control.MOUSE_FILTER_IGNORE;c.draw.connect(draw_it);parent.add_child(c);return c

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
	var tease := (randf() < 0.75) if top >= 3 else (randf() < 0.1)      # 불빛 예고: 낮은 등급도 가끔 섞어 읽히지 않게 한다
	if stage != null: stage.curtains(0.0, 0.42)
	_lights = "prime";_lamp_n = 0
	for i in 5: _lamp_n = i + 1;await get_tree().create_timer(0.07).timeout
	await get_tree().create_timer(0.1).timeout
	sfx.emit("lever")
	for f in [1, 2, 3, 4, 5, 6]: _lever = f;await get_tree().create_timer(0.04).timeout
	_bump = 1.0;sfx.emit("spin");_lamp_hold = [false, false, false];_lights = "chase";_say("두근두근...", Color("bfe6ff"))
	if stage != null: stage.mood(Color(0.55, 0.82, 1.0, 0.50), 1.6)
	_tease_next = tease
	reels.spin(grid, fake_col)
	_release_lever()
	await reels.spin_finished
	await _win_show(info)
	busy = false
	finished.emit(info)
var _tease_next := false
func _release_lever() -> void:
	for f in [6, 5, 4, 3, 2, 1, 0, 1, 0]: _lever = f;await get_tree().create_timer(0.05).timeout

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
func _say(s: String, c: Color) -> void: _sign = s;_sign_ink = c
func _shake(amp: float, t := 0.35) -> void: _shake_amp = amp;_shake_t = t
func _wave(at: Vector2, c: Color) -> void: _ring = 4.0;_ring_at = at;_ring_ink = c
func _column(c: int) -> Rect2: return Rect2(WINDOW_POS + Vector2(c * CELL.x, 0), Vector2(CELL.x, CELL.y * 3.0))

## 릴이 멈출 때마다: 그 칸이 번쩍하고 양옆에서 불꽃이 튀며 기계가 눌렸다 돌아온다
func _on_reel_stop(c: int) -> void:
	_play("reel_stop", 1.0 + 0.18 * c)
	_col_flash[c] = 1.0;_bump = maxf(_bump, 0.8 + 0.2 * c);_lamp_hold[c] = true
	var box := _column(c)
	for x in [box.position.x + 3.0, box.end.x - 3.0]:
		for i in 5: _spark(Vector2(x, box.end.y - 2.0), Vector2(randf_range(-40, 40), randf_range(-95, -40)), Color("ffd860") if i % 2 else Color("fff6d0"))
	if c == 1 and _tease_next: _lights = "tease";_say("어...?", Color("ffd86a"))
	if c == 2 and _pending_top >= 3:
		_pop("spark", box.get_center(), 0.8, 2.4 + 0.6 * (_pending_top - 3), 0.45);_shake(1.0 + 0.5 * (_pending_top - 3))
## 마지막 릴 직전 뜸: 남은 칸만 밝히고 기계가 다가온다
func _on_tension(mode: String) -> void:
	_lights = "tease"
	if {"over": 5, "edge": 4}.get(mode, 3) < 4: return
	_hole = _column(2).grow(4.0);_dark_to = 0.72;_zoom_to = 1.0;_shake(1.6, 0.5);_say("설마...!", Color("ff9a7a"));_play("reel_stop", 0.7)
	if stage != null: stage.mood(Color(1.0, 0.55, 0.35, 0.75), 4.0)
## 가짜 멈춤: 평범하게 선 것처럼 → 불이 꺼지고 정적 → 번쩍하며 진짜 결과가 내려온다
func _on_fake_stopped() -> void:
	_play("reel_stop", 0.8);_lights = "off";_say("...", Color("8a94b8"));_dark_to = 0.80;_hole = _column(2).grow(2.0)
	if stage != null: stage.mood(Color(0.3, 0.4, 0.8, 0.12), 0.1)
func _on_fake_flip() -> void:
	var mid := WINDOW_POS + CELL * 1.5
	_flash = 0.9;_pop("crack", mid, 1.0, 3.4, 0.7);_shake(3.5, 0.5);_wave(mid, Color("ffb0f0"));_play("win_5", 1.2);_lights = "tease";_zoom_to = 1.0;_say("!!!", Color("ff9ae8"))
	if stage != null: stage.mood(Color(1.0, 0.62, 0.95, 0.9), 6.0)

## 당첨: 빛줄기가 줄을 훑고 칸이 튀어오른다. 등급이 높을수록 무대 빛, 고리, 폭발, 쏟아지는 동전이 차례로 더해진다
func _win_show(info: Dictionary) -> void:
	var top: int = info.top
	_tier = top;_zoom_to = 0.0
	if top < 0: return
	if top >= 5:
		_lights = "off";_dark_to = 0.8;_hole = Rect2(WINDOW_POS, CELL * 3.0);await get_tree().create_timer(0.35).timeout
	for l in info.lines: _win.append(l.cells)
	_win_t = 0.0;_lights = "win";sfx.emit("win_%d" % top)
	_say(["D 등급", "C 등급!", "B 등급!", "A 등급!!", "S 등급!!", "SS 등급!!!", "SSS 등급!!!"][top], INK[top].lerp(Color.WHITE, 0.35))
	_dark_to = 0.55 if top >= 3 else 0.0;_hole = Rect2(56, 72, 160, 184)      # 간판과 창은 환하게
	if stage != null: stage.mood(Color(INK[top], 0.45 + 0.08 * top), 1.5 + top * 0.8)
	var mid := WINDOW_POS + CELL * 1.5
	if top >= 3:
		_flash = 0.2 + 0.15 * (top - 3);_shake(1.0 + 0.8 * (top - 3), 0.4);_wave(mid, INK[top].lerp(Color.WHITE, 0.4))
		for cells in _win: for c in cells: _boom("rainbow" if top >= 5 else "burst", _cell(c), 0.75 if top < 6 else 1.125, 13.0, randf() * 0.15)
	_fountain([0, 2, 5, 12, 20, 34, 56][top], top)
	var dur: float = [0.6, 0.8, 1.1, 1.3, 1.8, 2.3, 3.2][top]
	await get_tree().create_timer(dur * 0.5).timeout
	if top >= 5: _flash = 0.7;_wave(mid, Color.WHITE);_fountain(30, top)
	await get_tree().create_timer(dur * 0.5).timeout
	if info.jackpot:
		sfx.emit("jackpot");_say("잭팟!!!", Color("fff0a0"));_fountain(60, 6);_bn_t = 0.0;_wave(mid, Color("fff0a0"));_flash = 0.6
		await get_tree().create_timer(2.0).timeout
		_bn_t = -1.0
	await _reveal(top)
	if stage != null: stage.mood(Stage.CALM, 0.5)
func _cell(c: Array) -> Vector2: return WINDOW_POS + Vector2((c[1] + 0.5) * CELL.x, (c[0] + 0.5) * CELL.y)

# ---------- 효과 조각 ----------
func _spark(p: Vector2, v: Vector2, c: Color) -> void: _parts.append({"k": "dot", "p": p, "v": v, "g": 190.0, "life": randf_range(0.25, 0.5), "c": c})
func _pop(n: String, p: Vector2, s0: float, s1: float, dur: float) -> void: _pops.append({"n": n, "p": p, "a": s0, "b": s1, "d": dur, "t": 0.0})
func _boom(n: String, p: Vector2, s: float, fps: float, delay := 0.0) -> void: _sprs.append({"n": n, "p": p, "s": s, "fps": fps, "t": -delay})
## 진주 나오는 곳에서 솟구치는 진주·동전·보석
func _fountain(n: int, top: int) -> void:
	for i in n:
		var kind: String = "pearl" if top < 4 or i % 3 == 0 else ("coin" if i % 3 == 1 else "gem")
		_parts.append({"k": kind, "p": TRAY + Vector2(randf_range(-26, 26), 0), "v": Vector2(randf_range(-95, 95), randf_range(-330, -170) * (0.75 + 0.05 * top)), "g": 430.0, "life": 2.4, "c": Color.WHITE, "ph": randi() % 9, "wait": randf() * (0.1 + n * 0.012)})
func _confetti(n: int) -> void:
	for i in n: _parts.append({"k": "paper", "p": Vector2(randf_range(0, 270), screen.position.y + randf_range(-60, 20)), "v": Vector2(randf_range(-14, 14), randf_range(60, 120)), "g": 6.0, "life": randf_range(2.5, 5.0), "c": [Color("ff7a8a"), Color("ffd860"), Color("7ae0ff"), Color("9af08a"), Color("d49aff"), Color.WHITE][randi() % 6], "ph": randf() * 6.0})

func _process(delta: float) -> void:
	clock += delta
	for i in 3: _col_flash[i] = maxf(0.0, _col_flash[i] - delta * 5.0)
	_bump = maxf(0.0, _bump - delta * 4.0);_zoom = lerpf(_zoom, _zoom_to, minf(1.0, delta * 6.0));_dark = lerpf(_dark, _dark_to, minf(1.0, delta * 9.0));_flash = maxf(0.0, _flash - delta * 2.0);_shake_t = maxf(0.0, _shake_t - delta)
	if _ring >= 0.0:
		_ring += delta * 330.0;if _ring > 280.0: _ring = -1.0
	if _win_t >= 0.0: _win_t += delta
	if _bn_t >= 0.0: _bn_t += delta
	var sq := sin(_bump * PI) * 0.022;var sc := Vector2(1.0 + sq + _zoom * 0.05, 1.0 - sq + _zoom * 0.05);var mid := Vector2(135.75, FOOT).lerp(WINDOW_POS + CELL * Vector2(2.0, 1.5), _zoom);var off := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake_amp * minf(1.0, _shake_t * 5.0) if _shake_t > 0.0 else Vector2.ZERO
	cab.scale = sc;cab.position = mid - mid * sc + off
	var mat: ShaderMaterial = veil.material;var o := -screen.position;mat.set_shader_parameter("dark", _dark);mat.set_shader_parameter("hole", Vector4(_hole.position.x + o.x, _hole.position.y + o.y, _hole.end.x + o.x, _hole.end.y + o.y));mat.set_shader_parameter("ring_at", Vector3(_ring_at.x + o.x, _ring_at.y + o.y, _ring));mat.set_shader_parameter("ring_ink", _ring_ink);veil.visible = _dark > 0.01 or _ring > 0.0
	for q in _sprs: q.t += delta
	_sprs = _sprs.filter(func(q): return q.t * q.fps < 9.0)
	for q in _pops: q.t += delta
	_pops = _pops.filter(func(q): return q.t < q.d)
	for q in _parts:
		if q.get("wait", 0.0) > 0.0: q.wait -= delta;continue
		q.life -= delta;q.v.y += q.g * delta;q.p += q.v * delta
		if q.k in ["pearl", "coin", "gem", "shard"] and q.p.y > FOOT + 34.0 and q.v.y > 0.0: q.v = Vector2(q.v.x * 0.5, -q.v.y * 0.38);q.p.y = FOOT + 34.0;q.life = minf(q.life, 0.8)
	_parts = _parts.filter(func(q): return q.life > 0.0)
	if _rv_t >= 0.0: _rv_t += delta;rv.queue_redraw()
	if cab.visible: face.queue_redraw();fx.queue_redraw()
	top_fx.queue_redraw()

# ---------- 기계 그리기 ----------
func _lit(i: int) -> bool:
	var s := int(clock * 9.0)
	match _lights:
		"prime": return i < _lamp_n * 8
		"chase": return (i - s) % 4 == 0 if i < 22 else (int((i - 22) / 2) - s) % 4 == 0
		"tease": return int(clock * 14.0) % 2 == 0
		"win": return (i + int(clock * 8.0)) % 2 == 0 if _tier < 4 else ((i + int(clock * 14.0)) % 3 != 0)
		"off": return false
	return (i * 7 + int(clock * 2.0)) % 5 == 0
func _lamp_lit(i: int) -> bool:
	match _lights:
		"prime": return i < _lamp_n
		"chase": return _lamp_hold[[0, 0, 1, 2, 2][i]] or i == int(clock * 11.0) % 5
		"tease", "win": return int(clock * 12.0 + (i if _lights == "win" else 0)) % 2 == 0
		"off": return false
	return (i * 3 + int(clock * 1.6)) % 4 == 0
func _bit(c: CanvasItem, t: Texture2D, at: Vector2, w: float, h: float, f: int, ink := Color.WHITE, s := ART) -> void:
	c.draw_texture_rect_region(t, Rect2(at - Vector2(w, h) * s * 0.5, Vector2(w, h) * s), Rect2(f * w, 0, w, h), ink)
func _draw_face() -> void:
	var bulb := Stage.art("bulb");var halo := Stage.art("halo")
	for i in BULBS.size():
		if not _lit(i): continue
		_bit(face, halo, BULBS[i], 29, 29, 0);_bit(face, bulb, BULBS[i], 12, 12, 1)
	var lamp := Stage.art("lamp")
	for i in 5: _bit(face, lamp, Vector2(LAMP_X[i], LAMP_Y), 32, 24, i + (5 if _lamp_lit(i) else 0))
	face.draw_texture_rect_region(Stage.art("lever"), Rect2(LEVER_POS, Vector2(64, 213) * ART), Rect2(_lever * 64, 0, 64, 213))
	for c in 3:
		if _col_flash[c] > 0.0: face.draw_rect(_column(c), Color(1, 0.97, 0.8, _col_flash[c] * 0.85))
	if _lights == "tease" and not _lamp_hold[2]:      # 남은 릴을 두르는 금빛 테
		var b := _column(2);var w := 2.25 if int(clock * 14.0) % 2 else 1.5
		for q in [Rect2(b.position, Vector2(b.size.x, w)), Rect2(b.position.x, b.end.y - w, b.size.x, w), Rect2(b.position, Vector2(w, b.size.y)), Rect2(b.end.x - w, b.position.y, w, b.size.y)]: face.draw_rect(q, Color("ffd040"))
	_text(face, SIGN, _sign, 16, _sign_ink if _lights != "win" or int(clock * 9.0) % 2 == 0 else _sign_ink.darkened(0.3), Color("0a1030"))
## 당첨 칸과, 줄을 훑는 빛
func _draw_fx() -> void:
	if _win.is_empty() or _win_t < 0.0: return
	var ink: Color = INK[_tier];var bright := ink.lerp(Color.WHITE, 0.6)
	if _tier >= 2:
		for r in 3: for c in 3:
			var hit := false
			for cells in _win: if [r, c] in cells: hit = true
			if not hit: fx.draw_rect(Rect2(WINDOW_POS + Vector2(c, r) * CELL, CELL), Color(0.10, 0.05, 0.12, 0.45 * minf(1.0, _win_t * 5.0)))
	for cells in _win:
		for n in 3:
			var at: float = _win_t - 0.08 * n;if at < 0.0: continue
			var c: Array = cells[n];var mid := _cell(c);var box := Rect2(mid - CELL * 0.5, CELL).grow(-1.5);var beat := 0.5 + 0.5 * sin(at * 9.0)
			fx.draw_rect(box, Color(ink.lerp(Color("fff6d8"), 0.55), 0.95))
			for k in 3: fx.draw_rect(box.grow(-ART * (k * 2)), Color([ink.darkened(0.45), bright, ink][k], 1.0), false, ART * 2.0)
			var up := 1.0 + 0.55 * exp(-at * 9.0) * cos(at * 22.0) + 0.10 * beat;var sym: int = _grid[c[0]][c[1]];var t: Texture2D = _tex("sym_" + GRADES[sym])
			if sym >= 4: t = _tex("shim_%s_%02d" % [GRADES[sym], int(clock * 10.0) % 9])
			var s := t.get_size() * ART * up;fx.draw_texture_rect(t, Rect2(mid - s * 0.5, s), false)
		var a := _cell(cells[0]);var b := _cell(cells[2]);var way := (b - a).normalized();a -= way * 24.0;b += way * 24.0
		var k := clampf(_win_t / 0.28, 0.0, 1.0);var fade := 1.0 if _win_t < 0.45 else maxf(0.0, 1.0 - (_win_t - 0.45) * 3.0)
		if fade > 0.0:
			var len_ := a.distance_to(b) * k;var steps := int(len_ / 2.25)
			for i in steps:
				var p := (a + way * (i * 2.25)).snappedf(ART);var w := 6.0 if i > steps - 5 else 3.75
				fx.draw_rect(Rect2(p - Vector2(w, w) * 0.5, Vector2(w, w)), Color(ink, fade));fx.draw_rect(Rect2(p - Vector2(w, w) * 0.25, Vector2(w, w) * 0.5), Color(1, 1, 1, fade))
func _draw_top() -> void:
	for q in _sprs:
		if q.t < 0.0: continue
		var t: Texture2D = _tex("%s_%02d" % [q.n, mini(int(q.t * q.fps), 8)]);var s: Vector2 = t.get_size() * float(q.s);top_fx.draw_texture_rect(t, Rect2(q.p - s * 0.5, s), false)
	for q in _pops:
		var k: float = q.t / q.d;var t: Texture2D = _tex(q.n);var s: Vector2 = t.get_size() * lerpf(q.a, q.b, 1.0 - (1.0 - k) * (1.0 - k)) * ART;top_fx.draw_texture_rect(t, Rect2(q.p - s * 0.5, s), false, Color(1, 1, 1, clampf(2.0 - 2.0 * k, 0.0, 1.0)))
	for q in _parts:
		if q.get("wait", 0.0) > 0.0: continue
		match q.k:
			"dot": top_fx.draw_rect(Rect2(q.p.snappedf(ART), Vector2.ONE * (2.25 if q.life > 0.2 else 1.5)), Color(q.c, clampf(q.life * 5.0, 0.0, 1.0)))
			"paper":
				var turn_: float = absf(sin(clock * 5.0 + q.ph));top_fx.draw_rect(Rect2((q.p + Vector2(sin(clock * 2.0 + q.ph) * 7.0, 0)).snappedf(ART), Vector2(3.75, maxf(0.75, 3.0 * turn_))), Color(q.c.darkened(0.35 * (1.0 - turn_)), clampf(q.life * 2.0, 0.0, 1.0)))
			"pearl": _bit(top_fx, _res("res://art/pet_hut/mine/pearl.png"), q.p, 13, 13, 1, Color(1, 1, 1, clampf(q.life * 3.0, 0.0, 1.0)))
			"shard": _bit(top_fx, Stage.art("shard"), q.p, 29, 29, q.ph, Color(1, 1, 1, clampf(q.life * 3.0, 0.0, 1.0)), 1.0)
			_: var t: Texture2D = _tex("%s_%02d" % [q.k, (int(q.ph) + int(clock * 14.0)) % 9]);top_fx.draw_texture_rect(t, Rect2(q.p - t.get_size() * ART * 0.5, t.get_size() * ART), false, Color(1, 1, 1, clampf(q.life * 3.0, 0.0, 1.0)))
	if _bn_t >= 0.0:
		var t: Texture2D = _tex("banner");var k := minf(1.0, _bn_t / 0.25);var s := t.get_size() * 1.2 * k * (1.0 + 0.3 * sin(k * PI));top_fx.draw_texture_rect(t, Rect2(Vector2(135.75, 190) - s * 0.5, s), false)
	if _flash > 0.0: top_fx.draw_rect(screen, Color(1, 1, 1, _flash))

# ---------- 진주가 깨지고 펫이 나온다 ----------
## 막이 다시 열린 뒤 진주가 깨지는 때(초)
func _rv_start(top: int) -> float: return [0.32, 0.36, 0.65, 0.95, 1.30, 1.60, 2.0][top]
## 펫이 서는 바닥 높이. 낮은 화면에서는 이름판과 안내까지 보이게 위로 올린다
var _low := FOOT
func _reveal(top: int) -> void:
	_low = minf(FOOT, screen.end.y - 122.0)
	_rv_grade = top;_rv_skip = false;_rv_open = false;_rv_crack = 0;_rv_pet = reveal_pet if reveal_pet != "" else PETS[top][randi() % PETS[top].size()]
	if stage != null:
		stage.curtains(1.0, 0.20);await get_tree().create_timer(0.24).timeout
		stage.curtains(0.0, 0.24)
	if stage != null: stage.foot -= FOOT - _low;stage.show_time = true      # 큰 조개가 무대 바로 뒤로 내려와 펫의 뒷배경이 된다
	cab.visible = false;_parts = [];_sprs = [];_win = [];_dark_to = 0.0;_dark = 0.0;_rv_t = 0.0;sfx.emit("reveal")
	if stage != null: stage.mood(Color(INK[CLIMB[top][0]], 0.5), 1.0)
	var dur: float = _rv_start(top) + 1.0 + SPIN_T + [1.0, 1.1, 1.2, 1.4, 1.7, 2.0, 2.4][top]
	while _rv_t < dur and not _rv_skip: await get_tree().process_frame
	# 정해진 연출이 끝나면 "눌러서 계속"을 띄우고, 누를 때까지 펫을 계속 보여 준다
	_rv_wait = not _rv_skip
	while not _rv_skip: await get_tree().process_frame
	_rv_wait = false
	_rv_t = -1.0
	rv.queue_redraw()
## 진주에서 뛰어나오는 모습. t=깨진 뒤 시간
static func _leap(kind: String, t: float) -> Vector2:
	match kind:
		"slam": return Vector2(0, -150.0 * sin(PI * pow(clampf(t / 0.42, 0.0, 1.0), 0.75)))      # 높이 뛰었다 쾅
		"float": return Vector2(sin(t * 2.2) * 3.0, -26.0 * (1.0 - pow(1.0 - clampf(t / 0.8, 0.0, 1.0), 3.0)) - 4.0 * sin(t * 2.6))
	return Vector2(0, -58.0 * sin(PI * clampf(t / 0.38, 0.0, 1.0)) - (18.0 * sin(PI * clampf((t - 0.38) / 0.22, 0.0, 1.0))))
func _land(kind: String) -> float: return {"slam": 0.42, "float": 9.0}.get(kind, 0.38)
func _burst_open() -> void:
	var g := _rv_grade;var mid := Vector2(135.75, _low - 34.0);_rv_open = true
	_flash = [0.25, 0.3, 0.45, 0.6, 0.8, 0.95, 1.0][g];_wave(mid, INK[g].lerp(Color.WHITE, 0.5));_shake_rv = 0.30 + 0.06 * g
	_boom("rainbow" if g >= 5 else "burst", mid, 1.0 if g < 4 else 2.0, 13.0);_play("win_%d" % g, 1.0)
	for i in 10 + g * 2: _parts.append({"k": "shard", "p": mid + Vector2(randf_range(-20, 20), randf_range(-24, 16)), "v": Vector2(randf_range(-150, 150), randf_range(-260, -60)), "g": 480.0, "life": 1.6, "c": Color.WHITE, "ph": i % 6})
	if g >= 1: _confetti([0, 10, 22, 40, 60, 90, 130][g])
	if stage != null: stage.mood(Color(INK[g], 0.62 + 0.06 * g), 1.0 + 0.6 * g)
var _shake_rv := 0.0
func _draw_reveal() -> void:
	if _rv_t < 0.0: return
	var g := _rv_grade;var t0 := _rv_t - _rv_start(g);var ground := Vector2(135.75, _low + 4.0);_shake_rv = maxf(0.0, _shake_rv - get_process_delta_time())
	rv.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake_rv * 9.0
	if t0 < 0.0:      # 큰 진주: 떨리다가 금이 가고, 금 갈 때마다 빛 색이 오른다
		var k := clampf(_rv_t / _rv_start(g), 0.0, 1.0);var step := mini(CLIMB[g].size() - 1, int(k * CLIMB[g].size()))
		if step > _rv_crack:
			_rv_crack = step;_shake_rv = 0.18;_play("reel_stop", 0.9 + 0.22 * step);_wave(ground - Vector2(0, 38), INK[CLIMB[g][step]])
			if stage != null: stage.mood(Color(INK[CLIMB[g][step]], 0.55 + 0.1 * step), 1.0 + step * 1.6)
		var jig := Vector2(sin(_rv_t * 47.0), 0) * (0.6 + 2.4 * k);var drop := -46.0 * (1.0 - pow(clampf(_rv_t / 0.22, 0.0, 1.0), 2.0));_oval(ground, 34.0, Color(0, 0, 0, 0.35))
		_bit(rv, Stage.art("capsule"), ground + Vector2(jig.x, drop - 34.0), 91, 91, clampi(3 - (CLIMB[g].size() - 1 - _rv_crack), 0, 3) if g >= 1 else int(k * 3.9));return
	if not _rv_open: _burst_open()
	var kind: String = {"slam": "slam", "float": "float"}.get(PET_ENTRY[_rv_pet], "hop");var was := t0 - get_process_delta_time();var land := _land(kind)
	if was < land and t0 >= land: _shake_rv = 0.5 if kind == "slam" else 0.12;_pop("dust", ground + Vector2(-20, -2), 0.6, 1.5, 0.35);_pop("dust", ground + Vector2(20, -2), 0.6, 1.5, 0.35)
	var spinning := t0 < SPIN_T;var strip: Texture2D = _res("res://art/pet_hut/pets/%s_spin.png" % _rv_pet) if spinning else _tex("rv_%s_%02d" % [_rv_pet, int(t0 * 10.0) % 9]);var cell := strip.get_height();var ps := 3.0;var off := _leap(kind, t0);var air := clampf(-off.y / 90.0, 0.0, 1.0)
	var light := Stage.art("glow");var ls := light.get_size() * ART * 1.5 * (0.6 + 0.4 * minf(1.0, t0 * 3.0) + 0.02 * sin(t0 * 4.0));rv.draw_texture_rect(light, Rect2(ground - Vector2(0, cell * ps * 0.42) - ls * 0.5, ls), false, Color(INK[g].lerp(Color.WHITE, 0.35), 0.85))      # 어두운 펫도 또렷하게 뒤에서 비춘다
	_oval(ground, (cell * ps * 0.34 + 6.0) * (1.0 - air * 0.4), Color(0, 0, 0, 0.38))
	var squash := 0.16 * exp(-maxf(0.0, t0 - land) * 11.0) * cos((t0 - land) * 26.0) if t0 >= land else 0.0;var size_ := Vector2(cell * ps * (1.0 + squash), cell * ps * (1.0 - squash));var box := Rect2(ground + off - Vector2(size_.x * 0.5, size_.y - _under(strip, cell, spinning) * ps), size_)
	if not spinning:
		var au: Texture2D = _res("res://art/pet_hut/pets/%s_fx_rv.png" % _rv_pet);var af := au.get_height();rv.draw_texture_rect_region(au, Rect2(box.get_center() - Vector2(af, af) * ps * 0.5, Vector2(af, af) * ps), Rect2(int(t0 * 10.0) % 9 * af, 0, af, af));rv.draw_texture_rect(strip, box, false)
	else:
		var u := t0 / SPIN_T;rv.draw_texture_rect_region(strip, box, Rect2(int(fposmod(2.0 * (1.0 - (1.0 - u) * (1.0 - u)), 1.0) * 16.0) % 16 * cell, 0, cell, cell))      # 두 바퀴, 갈수록 느려져 정면에서 멈춘다
	# 등급 글자가 위에서 쾅, 이름판이 아래에서 쑥
	var title := Stage.art("grade_%d" % g);var ty := _low - 178.0;var tk := clampf((t0 - 0.12) / 0.20, 0.0, 1.0)
	if tk > 0.0:
		if was < 0.32 and t0 >= 0.32: _shake_rv = maxf(_shake_rv, 0.10 + 0.05 * g);_pop("spark", Vector2(135.75, ty), 1.0, 2.5 + 0.4 * g, 0.4)
		var s := title.get_size() * ART * (2.0 if g >= 4 else 1.6) * lerpf(2.6, 1.0, tk * tk);rv.draw_texture_rect(title, Rect2(Vector2(135.75, ty + (sin(t0 * 2.4) * 2.0 if t0 > 0.5 else 0.0)) - s * 0.5, s), false, Color(1, 1, 1, tk))
	var pk := 1.0 - pow(1.0 - clampf((t0 - 0.30) / 0.28, 0.0, 1.0), 3.0)
	if pk > 0.0:
		var pl := Stage.art("plate");var py := _low + 24.0 + 46.0 * (1.0 - pk);rv.draw_texture_rect(pl, Rect2(Vector2(135.75 - pl.get_width() * ART * 0.5, py), pl.get_size() * ART), false, Color(1, 1, 1, pk))
		_text(rv, Vector2(135.75, py + 31.0), PET_NAME[_rv_pet], 16, Color(1, 1, 1, pk))
		if reveal_note != "" and t0 > 0.6: _oval(Vector2(135.75, py + 61.0), 62.0, Color(0.05, 0.03, 0.16, 0.55), 3.0);_text(rv, Vector2(135.75, py + 65.0), reveal_note, 12, Color("ffe27a") if reveal_note.begins_with("새") else Color("cfe0ff"))
	if _rv_wait: _text(rv, Vector2(135.75, _low + 112.0), "화면을 눌러 계속", 12, Color(1, 1, 1, 0.55 + 0.45 * sin(_rv_t * 4.0)))
func _oval(c: Vector2, w: float, ink: Color, tall := 2.25) -> void:
	for i in 5: var k := absf(i - 2.0) / 2.6;var x := w * sqrt(1.0 - k * k);rv.draw_rect(Rect2(c + Vector2(-x, (i - 2.5) * tall), Vector2(x * 2.0, tall)), ink)
## 그림 칸 아래쪽의 빈 줄 수(발이 바닥에 닿게)
static var _empty := {}
static func _under(t: Texture2D, cell: int, wide: bool) -> float:
	var key := t.resource_path
	if not _empty.has(key):
		var im := t.get_image();var used := (im.get_region(Rect2i(0, 0, cell, cell)) if wide else im).get_used_rect();_empty[key] = float(cell - used.end.y)
	return _empty[key]
