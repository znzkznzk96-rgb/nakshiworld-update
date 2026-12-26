## 펫 뽑기가 벌어지는 오두막 방: 벽과 마루, 줄에 매달린 간판, 옆에서 구경하는 펫들. 그림은 automation/pet_art/room.py
## 좌표 한 칸 = 그림의 도트 한 칸(폰 3픽셀). 원점은 상자 기계의 왼쪽 위, 기계 발은 y 397.
extends Node2D

const D := "res://art/pet_hut/room/"
const FOOT := Vector2(138, 397)            # 기계 발의 가운데
const ROOM_FOOT := Vector2(320, 760)       # 방 그림에서 그 발이 놓이는 곳
const LAMPS := [Vector2(-16, 6), Vector2(292, 6)]      # 등불
const HOOK := Vector2(138, -212)           # 간판 줄이 매달린 들보
## 구경하는 펫 셋의 자리와 보는 쪽
const SEATS := [[Vector2(-10, 446), 1], [Vector2(284, 448), -1], [Vector2(38, 430), 1]]
var view := Rect2(-42, -263, 360, 880)     # 화면에 보이는 범위
var text := "펫 뽑기"
var ink := Color("4a2810")
var fans: Array = []                       # {k, at, face, hop, ph}
var clock := 0.0
var dark := 0.0
var dark_to := 0.0
var swing := 0.0
var lift := false                          # 간판을 위로 걷는다
var _up := 0.0
var font: FontFile
var front: Node2D                          # 기계보다 앞에 서는 펫들

static var _tx := {}
static func art(n: String) -> Texture2D:   # 그리는 도중에 놓치지 않게 붙들어 둔다
	if not _tx.has(n): _tx[n] = load(D + n + ".png" if not n.begins_with("res://") else n)
	return _tx[n]

func _ready() -> void:
	front = Node2D.new();front.draw.connect(_draw_front)

func seat(keys: Array) -> void:
	fans = []
	for i in mini(3, keys.size()): fans.append({"k": keys[i], "at": SEATS[i][0], "face": SEATS[i][1], "hop": 0.0, "ph": i * 0.31})

## 구경하는 펫들이 power만큼 뛴다
func cheer(power: float) -> void:
	for f in fans: f.hop = maxf(f.hop, power)

func say(s: String, c := Color("4a2810")) -> void:
	text = s;ink = c;swing = 1.0

func _process(delta: float) -> void:
	clock += delta;dark = lerpf(dark, dark_to, minf(1.0, delta * 9.0));swing = maxf(0.0, swing - delta * 0.9)
	for f in fans: f.hop = maxf(0.0, f.hop - delta * 0.8)
	if lift: _up = minf(400.0, _up + delta * 1400.0)
	queue_redraw();front.queue_redraw()

func _draw() -> void:
	draw_rect(view.grow(200), Color("2a170c"))
	draw_texture(art("room"), FOOT - ROOM_FOOT)
	for i in 2:      # 등불이 흔들리며 벽을 비춘다
		var k := 0.16 + 0.03 * sin(clock * 7.0 + i * 2.0) + 0.02 * sin(clock * 17.0 + i)
		draw_texture_rect(art("halo"), Rect2(LAMPS[i] - Vector2(110, 110), Vector2(220, 220)), false, Color(1.0, 0.72, 0.34, k))
	if dark > 0.01: draw_rect(view.grow(200), Color(0.05, 0.03, 0.06, dark))
	# 간판: 줄 두 가닥에 매달려 흔들린다
	var dx := roundf(sin(clock * 9.0) * 5.0 * swing * swing);var at := Vector2(56 + dx, -62 - roundf(_up))
	for x in [22.0, 142.0]:
		for i in 38:      # 도트가 어긋나지 않게 네 칸씩 끊어 그린다
			var y := HOOK.y + i * 4.0;if y >= at.y: break
			var px := roundf(56.0 + x + dx * (i / 38.0));draw_rect(Rect2(px - 1, y, 3, 4), Color("1d0e07"));draw_rect(Rect2(px, y, 1, 4), Color("c9a468") if i % 2 else Color("8a6a3c"))
	draw_texture(art("sign"), at)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_set_transform(at + Vector2(82.0 - roundf(w), 34), 0.0, Vector2(2, 2));draw_string(font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink);draw_set_transform(Vector2.ZERO)

func _draw_front() -> void:
	for f in fans:
		var t: Texture2D = art("res://art/pet_hut/pets/%s_move.png" % f.k);var s := t.get_height();var up: float = absf(sin((clock + f.ph) * 9.0)) * 22.0 * f.hop
		var low := 2.0 if f.hop <= 0.0 and fposmod(clock * 0.7 + f.ph, 1.0) < 0.5 else 0.0      # 숨 쉬듯 한 칸 오르내린다
		oval(front, f.at, s * 0.62 * (1.0 - up / 70.0), Color(0.10, 0.04, 0.02, 0.45))
		front.draw_texture_rect_region(t, Rect2(f.at.x - s, f.at.y - s * 2.0 + under(t, s) * 2.0 - roundf(up) + low, s * 2.0 * f.face, s * 2.0 - low), Rect2((int(clock * 9.0) % 9 if f.hop > 0.0 else 0) * s, 0, s, s), Color(1, 1, 1).lerp(Color(0.42, 0.38, 0.46), dark))

static func oval(c: CanvasItem, at: Vector2, w: float, ink_: Color, tall := 3.0) -> void:
	for i in 5: var k := absf(i - 2.0) / 2.6;var x := roundf(w * sqrt(1.0 - k * k));c.draw_rect(Rect2(roundf(at.x) - x, roundf(at.y) + (i - 2) * tall - 1.0, x * 2.0, tall), ink_)

## 그림 칸 아래쪽의 빈 줄 수(발이 바닥에 닿게)
static var _empty := {}
static func under(t: Texture2D, cell: int) -> float:
	var key := t.resource_path
	if not _empty.has(key): _empty[key] = float(cell - t.get_image().get_region(Rect2i(0, 0, cell, cell)).get_used_rect().end.y)
	return _empty[key]
