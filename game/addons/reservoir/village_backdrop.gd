extends Node2D
## 마을 뒤 배경(하늘·산·물·구름)을 건물·배보다 뒤에 그리는 층. 물 부분에는 도트 반짝임 셰이더를 얹는다.
## 부모(main) 그리기보다 먼저 그려져서, 땅·건물·배·UI가 이 위를 그대로 덮는다.
var v                      # village
var s := {}                # 매 프레임 village.draw가 넘겨 주는 값: ox, vw, h, o, t, cam
var shimmer: ColorRect

func _init() -> void:
	show_behind_parent = true

func _ready() -> void:
	shimmer = ColorRect.new()
	shimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shimmer.color = Color.WHITE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://addons/reservoir/water_reflect.gdshader")
	shimmer.material = mat
	add_child(shimmer)

func _sky(k: float) -> Color:
	k = clampf(k, 0.0, 1.0)
	return Color("2f3f86").lerp(Color("c9739a"), smoothstep(0.0, 0.62, k)).lerp(Color("ffb870"), smoothstep(0.55, 1.0, k))

func _draw() -> void:
	if v == null or s.is_empty(): return
	var ox: float = s.ox;var vw: float = s.vw;var h: float = s.h;var o: Vector2 = s.o;var t: float = s.t;var cam: float = s.cam
	var art: Dictionary = v.art
	draw_rect(Rect2(-ox, 0, vw + 2 * ox, h), Color("7eb9cb"))
	# 노을 하늘: 위는 짙은 남보라, 가운데는 분홍, 수평선 쪽은 주황. 띠 사이를 꼭짓점 색으로 이어 경계 없이 부드럽게 만든다.
	var sky_h: float = 24 * 18.0
	for band in 24:
		var y0: float = band * 18.0
		var c0: Color = _sky(y0 / sky_h)
		var c1: Color = _sky((y0 + 19.0) / sky_h)
		draw_polygon(PackedVector2Array([Vector2(-ox, y0), Vector2(vw + ox, y0), Vector2(vw + ox, y0 + 19.0), Vector2(-ox, y0 + 19.0)]), PackedColorArray([c0, c0, c1, c1]))
	var shore: float = o.y - 22
	# 수평선의 해와 빛번짐(산 뒤)
	var sun := Vector2(roundf(vw * 0.72 - cam * 0.03), shore - 34)
	for r in range(70, 6, -8):
		draw_circle(sun, r, Color(1.0, 0.82, 0.5, 0.045))
	draw_circle(sun, 9, Color(1.0, 0.95, 0.75, 0.9))
	draw_texture(art.mountains, Vector2(roundf(-cam * 0.18 - 100), roundf(shore - 80)), Color(0.74, 0.62, 0.78, 1))
	draw_rect(Rect2(-ox, shore, vw + 2 * ox, h - shore), Color("228fac"))
	var drift: float = sin(t * 0.36) * 1.7
	v.life.water_texture(self, art.water, Vector2(roundf(-cam * 0.22 - 90 + drift), roundf(shore)), Color(0.85, 0.95, 0.98, 1), t, false)
	for row in ceili((h - shore - 110) / 46.0) + 1:
		var near_drift: float = sin(t * (0.42 + row * 0.02) + row) * 1.4
		v.life.water_texture(self, art.water_near, Vector2(roundf(-cam * 0.22 - 90 + near_drift), roundf(shore) + 110 + row * 46), Color(0.7, 0.9, 0.96, 0.48), t, true, row * 0.6)
	# 깊이 색: 물가는 그대로 두고 아래로 갈수록 짙은 청록을 얇게 덮는다.
	var wy: float = roundf(shore)
	for gi in 10:
		draw_rect(Rect2(-ox, wy + (h - wy) * gi / 10.0, vw + 2 * ox, (h - wy) / 10.0 + 1), Color(0.16, 0.1, 0.34, 0.04 * gi))
	# 물에 노을빛: 물가는 따뜻한 분홍·주황, 아래로 갈수록 보랏빛으로 사라진다
	var warm_h: float = h - wy
	draw_polygon(PackedVector2Array([Vector2(-ox, wy), Vector2(vw + ox, wy), Vector2(vw + ox, wy + warm_h * 0.75), Vector2(-ox, wy + warm_h * 0.75)]),
		PackedColorArray([Color(1.0, 0.52, 0.38, 0.56), Color(1.0, 0.52, 0.38, 0.56), Color(0.6, 0.3, 0.6, 0.0), Color(0.6, 0.3, 0.6, 0.0)]))
	# 해 빛길: 해 아래로 넓어지는 부드러운 금빛 띠(선이 아니라 번짐)
	var sx: float = roundf(vw * 0.72 - cam * 0.03)
	var rows: int = 18
	for r in rows:
		var ry: float = wy + warm_h * 0.8 * r / rows
		var rh: float = warm_h * 0.8 / rows + 1.0
		var rw: float = 22.0 + r * 9.0
		var ra: float = 0.42 * (1.0 - float(r) / rows)
		var edge := Color(1.0, 0.7, 0.45, 0.0)
		var mid := Color(1.0, 0.8, 0.52, ra)
		draw_polygon(PackedVector2Array([Vector2(sx - rw, ry), Vector2(sx, ry), Vector2(sx, ry + rh), Vector2(sx - rw, ry + rh)]), PackedColorArray([edge, mid, mid, edge]))
		draw_polygon(PackedVector2Array([Vector2(sx, ry), Vector2(sx + rw, ry), Vector2(sx + rw, ry + rh), Vector2(sx, ry + rh)]), PackedColorArray([mid, edge, edge, mid]))
	for k in 9:
		var ky: float = wy + 6 + k * 15.0
		var kw: float = 12.0 + k * 6.5 + sin(t * 0.8 + k * 1.9) * 3.0
		var kx: float = sx + sin(t * 0.5 + k * 2.3) * (2.0 + k * 0.8)
		draw_rect(Rect2(roundf(kx - kw), ky, kw * 2, 2), Color(1.0, 0.85, 0.58, 0.34 * (1.0 - k / 10.0)))
	v.life.water_back(self, v, art.forest, shore, t)
	v.life.water_front(self, v, o, h, t)
	if shimmer != null:
		shimmer.position = Vector2(-ox, roundf(shore))
		shimmer.size = Vector2(vw + 2 * ox, maxf(0.0, h - roundf(shore)))
	# 원경 실루엣: 먼 섬과 천천히 지나가는 돛단배(노을에 묻힌 보랏빛)
	draw_colored_polygon(PackedVector2Array([Vector2(-60 - roundf(cam * 0.05), shore), Vector2(-30 - roundf(cam * 0.05), shore - 7), Vector2(10 - roundf(cam * 0.05), shore - 5), Vector2(40 - roundf(cam * 0.05), shore)]), Color(0.36, 0.26, 0.48, 0.75))
	for b in 2:
		var bx: float = fposmod(b * 260 + t * (1.4 + b * 0.5) - cam * 0.08, vw + 120) - 60
		var by: float = shore - 1
		var sil := Color(0.30, 0.2, 0.4, 0.85)
		draw_colored_polygon(PackedVector2Array([Vector2(bx - 5, by), Vector2(bx + 5, by), Vector2(bx + 3, by + 2), Vector2(bx - 3, by + 2)]), sil)
		draw_colored_polygon(PackedVector2Array([Vector2(bx, by - 9), Vector2(bx + 4, by - 1), Vector2(bx, by - 1)]), sil)
		draw_colored_polygon(PackedVector2Array([Vector2(bx - 1, by - 7), Vector2(bx - 4, by - 1), Vector2(bx - 1, by - 1)]), sil)
	for i in 3:
		var tx: Texture2D = art[["cloud_wisp", "cloud_cumulus", "cloud_far"][i]]
		var xx: float = fposmod(i * 173 + t * (1.2 + i * 0.45) - cam * 0.07, 550) - 180
		draw_texture(tx, Vector2(roundf(xx), roundf(70 + i * 49)), Color(1.0, 0.76, 0.7, 0.62 - i * 0.08))
	_birds(vw, shore, t, cam)

# 하늘을 나는 새 5마리: [높이비율, 속도, 크기, 날갯짓 빠르기, 색, 시작 위치]. 갈매기 둘, 까마귀, 제비 둘.
const BIRDS: = [
	[0.30, 22.0, 1.0, 5.0, Color(1.0, 0.93, 0.9, 0.95), 0.0],
	[0.42, 17.0, 0.8, 4.2, Color(1.0, 0.9, 0.88, 0.9), 0.45],
	[0.22, 12.0, 1.3, 2.6, Color(0.17, 0.1, 0.24, 0.92), 0.7],
	[0.52, 38.0, 0.55, 9.0, Color(0.2, 0.1, 0.26, 0.85), 0.2],
	[0.58, 34.0, 0.5, 8.0, Color(0.24, 0.12, 0.28, 0.8), 0.85],
]

func _birds(vw: float, shore: float, t: float, cam: float) -> void:
	var span: float = vw + 160.0
	for i in BIRDS.size():
		var b: Array = BIRDS[i]
		var x: float = fposmod(b[5] * span + t * b[1] - cam * 0.1, span) - 80.0
		var y: float = 90.0 + (shore - 150.0) * b[0] + sin(t * 0.7 + i * 2.0) * 6.0
		var f: float = sin(t * b[3] + i * 1.7)
		var k: float = b[2]
		var p := Vector2(roundf(x), roundf(y))
		var lift: float = f * 5.0 * k
		var c: Color = b[4]
		# 몸통과 양 날개 (오른쪽으로 날아감)
		draw_line(p + Vector2(-3, 0) * k, p + Vector2(4, 0) * k, c, maxf(1.0, roundf(2.0 * k)))
		draw_line(p + Vector2(-1, 0) * k, p + Vector2(-6, -3 - lift).round() * k * 1.0, c, maxf(1.0, roundf(1.6 * k)))
		draw_line(p + Vector2(-6, -3 - lift).round() * k, p + Vector2(-10, 1 - lift * 1.4).round() * k, c, maxf(1.0, roundf(1.6 * k)))
		draw_line(p + Vector2(0, 0), p + Vector2(5, -3 - lift).round() * k, c, maxf(1.0, roundf(1.6 * k)))
		draw_line(p + Vector2(5, -3 - lift).round() * k, p + Vector2(9, 1 - lift * 1.4).round() * k, c, maxf(1.0, roundf(1.6 * k)))
