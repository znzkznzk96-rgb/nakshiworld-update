extends Control
# 뽑기 무대(2.40): 바닷빛과 빛살, 큰 조개, 바닥, 여닫는 막. 그림은 automation/pet_art/slot.py가 만든다(폰 3픽셀 도트라 0.75배).
const DIR := "res://art/pet_hut/slot2/"
const ART := 0.75
const CALM := Color(0.55, 0.82, 1.0, 0.42)
var foot := 506.0            # 기계 발이 놓이는 높이
var margin := 0.0            # 넓은 화면에서 양옆으로 더 덮을 폭
var clock := 0.0
var curtain := 1.0           # 1=닫힘, 0=열림
var curtain_to := 1.0
var pace := 3.0              # 막이 움직이는 빠르기(1초에 여닫는 횟수)
var ray := CALM
var ray_to := CALM
var turn := 0.0
var turn_speed := 0.5
var bubbles: Array = []
var show_time := false       # 기계가 물러나고 펫이 나오는 동안
var light: ColorRect
var front: Control           # 기계 앞에 드리우는 막
static var tex := {}
var bubble: Texture2D = load("res://art/pet_hut/mine/fx_bubble.png")
static func art(n: String) -> Texture2D:
	if not tex.has(n): tex[n] = load(DIR + n + ".png")
	return tex[n]
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	light = ColorRect.new();light.position = Vector2(-margin, 0);light.size = Vector2(size.x + margin * 2.0, size.y);light.show_behind_parent = true;light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new();mat.shader = load("res://addons/reservoir/pet_hut/slot_light.gdshader");mat.set_shader_parameter("area", light.size);mat.set_shader_parameter("center", Vector2(135.75 + margin, foot - 180.0));light.material = mat;add_child(light)
	front = Control.new();front.size = size;front.z_index = 55;front.mouse_filter = Control.MOUSE_FILTER_IGNORE;front.draw.connect(_draw_front)
	for i in 16: bubbles.append(Vector3(randf() * 270.0, randf() * size.y, randf()))
func _process(delta: float) -> void:
	clock += delta;curtain = move_toward(curtain, curtain_to, delta * pace);ray = ray.lerp(ray_to, minf(1.0, delta * 7.0));turn += delta * turn_speed
	var mat: ShaderMaterial = light.material;mat.set_shader_parameter("ray", ray);mat.set_shader_parameter("turn", turn)
	for i in bubbles.size():
		var b: Vector3 = bubbles[i];b.y -= delta * (16.0 + b.z * 22.0);if b.y < 40.0: b = Vector3(randf() * 270.0, foot - 10.0, randf())
		bubbles[i] = b
	queue_redraw();front.queue_redraw()
func mood(c: Color, speed: float) -> void: ray_to = c;turn_speed = speed
func curtains(to: float, seconds: float) -> void:
	curtain_to = to;pace = 1.0 / maxf(0.01, seconds)
## 가운데 그림을 놓고, 넓은 화면이면 양옆에 뒤집어 잇는다
func _wide(c: CanvasItem, t: Texture2D, y: float, ink := Color.WHITE) -> void:
	var s := t.get_size() * ART;var x := 135.75 - s.x * 0.5;c.draw_texture_rect(t, Rect2(Vector2(x, y), s), false, ink)
	if margin > s.x * 0.5 - 135.75:
		for q in [x - s.x, x + s.x]: c.draw_texture_rect(t, Rect2(q, y, -s.x, s.y), false, ink)
func _draw() -> void:
	var shell := art("shell");var s := shell.get_size() * ART;draw_texture_rect(shell, Rect2(Vector2(135.75, foot - (-22.0 if show_time else 150.0)) - Vector2(s.x * 0.5, s.y), s), false, Color.WHITE.lerp(Color(ray, 1.0), 0.45))
	for b in bubbles:
		var r := 3 if b.z > 0.75 else (2 if b.z > 0.4 else 1);draw_texture_rect_region(bubble, Rect2(Vector2(b.x + sin(clock * 1.5 + b.z * 9.0) * 4.0, b.y).snappedf(ART), Vector2(9, 9) * ART), Rect2(r * 9, 0, 9, 9), Color(1, 1, 1, 0.55))
	var floor_ := art("stage");var bottom := foot - 35.0 + floor_.get_height() * ART
	if bottom < size.y: draw_rect(Rect2(-margin, bottom - 1.0, size.x + margin * 2.0, size.y - bottom + 2.0), Color("2a1c54"))
	_wide(self, floor_, foot - 35.0, Color.WHITE.lerp(Color(ray, 1.0), 0.16))
func _draw_front() -> void:
	var d := art("drape");var h := maxf(d.get_height() * ART, size.y + 20.0);var k := curtain * curtain * (3.0 - 2.0 * curtain);var half := 135.75 + margin + 12.0;var w := lerpf(d.get_width() * ART, half, k);var x := lerpf(-margin - 62.0, -margin, k) + sin(clock * 0.9) * 1.2
	front.draw_texture_rect(d, Rect2(x, -10.0, w, h), false);front.draw_texture_rect(d, Rect2(271.5 - x - w, -10.0, -w, h), false);_wide(front, art("valance"), 0.0)
