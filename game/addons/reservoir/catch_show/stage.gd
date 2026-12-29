extends Node2D
## 잡은 뒤 무대의 붓. 게임 화면 위, 글자와 단추 아래에 폰 해상도로 그린다. 한 칸 = 폰 3픽셀(가로 360칸), 배경 그림과 같은 도트 굵기다.
## 그림은 모두 automation/catch_art가 미리 그린 것이고, 여기서는 층마다 순서대로 놓기만 한다.
const RIG := preload("res://addons/reservoir/fish_rig.gd")
const BODY := preload("res://addons/reservoir/fish_body.gd")
const DOT := 0.75
enum {BACK, WET_BACK, GLASS, FISH, FRONT, WET, TOP}      # 뒤 · 뒤쪽 물 · 창과 유리 속 · 물고기 · 앞 · 앞쪽 물 · 맨 위
const DYES := ["0d3a86 1f6fdc 45b4fb 9fecff ffffff", "123a9c 2a72f0 58b8ff b4eaff ffffff", "2a1060 5c34c8 9468f4 cdb0ff ffffff", "7a3408 e07a14 ffb82e ffe99a ffffff", "145a78 2fb8b0 8af0d8 d8fff4 ffffff", "5a1030 c02c5c ff6c86 ffc0c8 ffffff", "0a1228 14264a 24406e 3c639a 6f9ccc", "4a5468 8492a8 b8c6d8 e4eef8 ffffff"]
static var cells := {}
static var bin := {}
var layers: Array = []
var lists: Array = [[], [], [], [], [], [], []]
var touched := -9
var glass: ShaderMaterial
var tall := 880.0      # 화면 높이(칸)
var edge := 0.0      # 넓은 화면에서 양옆으로 남는 칸

static func tex(name: String) -> Texture2D:
	if not bin.has(name):
		var path := "res://art/catch/%s.png" % name;bin[name] = load(path) if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE else ResourceLoader.load_threaded_get(path)
	return bin[name]
## 곧 쓸 그림을 겨루는 동안 뒤에서 미리 읽어 둔다
static func warm(names: Array) -> void:
	for name in names: if not bin.has(name): ResourceLoader.load_threaded_request("res://art/catch/%s.png" % name)
static func cell(name: String, i: int) -> Rect2:
	if cells.is_empty(): cells = JSON.parse_string(FileAccess.get_file_as_string("res://art/catch/cells.json"))
	var all: Array = cells[name];var c: Array = all[clampi(i, 0, all.size() - 1)]
	return Rect2(c[0], c[1], c[2], c[3])
static func count(name: String) -> int:
	cell(name, 0);return cells[name].size()

func _init() -> void:
	var wet := ShaderMaterial.new();wet.shader = preload("res://addons/reservoir/catch_show/water.gdshader")
	var ink := PackedColorArray()
	for row in DYES: for c in row.split(" "): ink.append(Color(c))
	wet.set_shader_parameter("ink", ink)
	glass = ShaderMaterial.new();glass.shader = preload("res://addons/reservoir/catch_show/clip.gdshader")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST;scale = Vector2(DOT, DOT)
	for i in lists.size():
		var n := Node2D.new();n.draw.connect(_paint.bind(i));n.material = wet if i in [WET_BACK, WET] else (glass if i == GLASS else null);add_child(n);layers.append(n)

func begin(m) -> void:
	if touched == Engine.get_process_frames(): return
	touched = Engine.get_process_frames();visible = true
	for l in lists: l.clear()
	position = Vector2(m.ox, 0) + m.quake if get_parent() != m else Vector2.ZERO
	tall = m.get_viewport_rect().size.y / DOT;edge = m.ox / DOT
	for n in layers: n.queue_redraw()
## 처음 그릴 때 그래픽 준비로 멈칫하지 않게, 겨루기를 시작할 때 보이지 않을 만큼 옅은 점을 층마다 한 번 그려 둔다
func prime(m) -> void:
	begin(m);var tiny := PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2(0, 1)]);var faint := PackedColorArray();faint.resize(3);faint.fill(Color(1, 1, 1, 0.004))
	for i in layers.size(): pic(i, "drops", 0, Vector2(5, 5), Color(0, 1, 1, 0.004));lists[i].append([2, [PackedInt32Array([0, 1, 2]), tiny, faint, tiny], tex("drops")])
func _process(_dt: float) -> void:
	if visible and Engine.get_process_frames() - touched > 1: visible = false

func _paint(i: int) -> void:
	var n: Node2D = layers[i]
	for c in lists[i]:
		match c[0]:
			0: n.draw_texture_rect_region(c[1], c[2], c[3], c[4])
			1: n.draw_rect(c[1], c[2])
			2: RenderingServer.canvas_item_add_triangle_array(n.get_canvas_item(), c[1][0], c[1][1], c[1][2], c[1][3], PackedInt32Array(), PackedFloat32Array(), c[2].get_rid())
			3: n.draw_set_transform(c[1], c[2], c[3])
			4: n.draw_set_transform(Vector2.ZERO)

# ── 놓기. 자리는 모두 칸 좌표
func box(layer: int, r: Rect2, ink: Color) -> void: lists[layer].append([1, r, ink])
func region(layer: int, t: Texture2D, dst: Rect2, src: Rect2, ink := Color.WHITE) -> void: lists[layer].append([0, t, dst, src, ink])
## 한 조각을 가운데 자리로 놓는다. zoom은 정수 배, flip은 좌우 뒤집기
func pic(layer: int, name: String, i: int, at: Vector2, ink := Color.WHITE, flip := false, zoom := 1.0) -> void:
	var c := cell(name, i);var s := c.size * zoom;var p := (at - s * 0.5).round()
	region(layer, tex(name), Rect2(p, s), Rect2(c.position, Vector2(-c.size.x, c.size.y)) if flip else c, ink)
## 바닥 가운데를 자리로 놓는다
func foot(layer: int, name: String, i: int, at: Vector2, ink := Color.WHITE, flip := false, zoom := 1.0) -> void: pic(layer, name, i, at - Vector2(0, cell(name, i).size.y * 0.5 * zoom), ink, flip, zoom)
## 돌리거나 눌러서 놓는다
func spun(layer: int, name: String, i: int, at: Vector2, turn: float, size := Vector2.ONE, ink := Color.WHITE) -> void:
	var c := cell(name, i);lists[layer].append([3, at, turn, size]);lists[layer].append([0, tex(name), Rect2(-c.size * 0.5, c.size), c, ink]);lists[layer].append([4])
## 지금까지 놓은 것을 통째로 d칸 내리고 맨 위 층을 앞 층에 합친다(물결이나 물기둥이 그 위를 덮게)
func sink(d: float, gloom := 1.0) -> void:
	lists[FRONT].append_array(lists[TOP]);lists[TOP].clear()
	if d == 0.0 and gloom == 1.0: return
	for l in lists:
		var spun_now := false
		for c in l:
			match c[0]:
				0: if not spun_now: c[2].position.y += d
				1:
					if c[1].size.x < 380.0: c[1].position.y += d
					else: c[2].a *= gloom      # 화면을 덮는 어둠은 제자리에서 걷힌다
				2: c[1][1] = Transform2D(0, Vector2(0, d)) * (c[1][1] as PackedVector2Array)
				3: c[1].y += d;spun_now = true
				4: spun_now = false
static func dye(row: int, a := 1.0) -> Color: return Color(row / 8.0, 1, 1, a)
## 한 번 흐르는 그림띠. t초에 보일 칸이 없으면 놓지 않는다
func play(layer: int, name: String, t: float, fps: float, at: Vector2, ink := Color.WHITE, flip := false, zoom := 1.0, on_foot := false) -> void:
	var i := floori(t * fps)
	if t < 0.0 or i >= count(name): return
	if on_foot: foot(layer, name, i, at, ink, flip, zoom)
	else: pic(layer, name, i, at, ink, flip, zoom)
func loop(layer: int, name: String, t: float, fps: float, at: Vector2, ink := Color.WHITE, flip := false, zoom := 1.0) -> void: pic(layer, name, posmod(floori(t * fps), count(name)), at, ink, flip, zoom)
## 방울 하나. r은 0(점)에서 4(큰 방울)
func drop(layer: int, r: int, at: Vector2, row := 0, a := 1.0) -> void: pic(layer, "drops", r, at, dye(row, a))

# ── 살아 움직이는 물고기. 자리는 등뼈의 6번 마디(코에서 43%), k는 그림 한 점이 차지하는 폰 픽셀 수
static func skin(m, sp: int, clock: float) -> Array:
	var big: bool = m.rift_art.has_species(sp)
	return [m.rift_art.texture(sp, false) if big else m.fish_tex[sp], m.rift_art.source_rect(sp, clock, false) if big else Rect2(m.fish_used[sp])]
static func size_of(m, sp: int) -> Vector2: return skin(m, sp, 0.0)[1].size
func mesh(m, sp: int, rig, at: Vector2, k: float, clock: float, ink := Color.WHITE) -> Array:
	var look := skin(m, sp, clock);var t: Texture2D = look[0];var src: Rect2 = look[1];var full := Vector2(t.get_size());var back := BODY.faces_left(sp);var us: Array = []
	for i in RIG.N + 1: us.append((src.position.x + src.size.x * (i if back else RIG.N - i) / RIG.N) / full.x)
	var b: Dictionary = rig.bones(at, src.size.x * k / 3.0, src.size.y * k / 6.0)
	return [RIG.mesh(b, RIG.strips(b, us, src.position.y / full.y, src.end.y / full.y), ink, 0.0), t, b]
func lay(layer: int, one: Array) -> void: lists[layer].append([2, one[0], one[1]])
## 같은 몸을 한 색으로, 조금 옮겨서(그림자, 잔상)
func shade(layer: int, one: Array, by: Vector2, ink: Color, squash := 1.0, floor_y := 0.0) -> void:
	var from: Array = one[0];var pts := PackedVector2Array();var cols := PackedColorArray();cols.resize(from[1].size());cols.fill(ink)
	for p in from[1]: pts.append(Vector2(p.x, floor_y + (p.y - floor_y) * squash) + by)
	lists[layer].append([2, [from[0], pts, cols, from[3]], one[1]])
## 몸을 훑고 지나가는 빛(at 0 코 ~ 1 꼬리)
static func gleam(one: Array, at: float, power: float, wide := 0.10) -> void:
	var cols: PackedColorArray = one[0][2]
	for i in cols.size():
		var u := (i / 4 + (1 if i % 4 in [1, 2] else 0)) / float(cols.size() / 4);var g := 1.0 + power * exp(-pow((u - at) / wide, 2.0));cols[i] = Color(cols[i].r * g, cols[i].g * g, cols[i].b * g, cols[i].a)
	one[0][2] = cols
