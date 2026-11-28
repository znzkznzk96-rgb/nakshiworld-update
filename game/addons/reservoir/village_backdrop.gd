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
		draw_rect(Rect2(-ox, wy + (h - wy) * gi / 10.0, vw + 2 * ox, (h - wy) / 10.0 + 1), Color(0.02, 0.2, 0.36, 0.035 * gi))
	v.life.water_back(self, v, art.forest, shore, t)
	v.life.water_front(self, v, o, h, t)
	if shimmer != null:
		shimmer.position = Vector2(-ox, roundf(shore))
		shimmer.size = Vector2(vw + 2 * ox, maxf(0.0, h - roundf(shore)))
	for i in 3:
		var tx: Texture2D = art[["cloud_wisp", "cloud_cumulus", "cloud_far"][i]]
		var xx: float = fposmod(i * 173 + t * (1.2 + i * 0.45) - cam * 0.07, 550) - 180
		draw_texture(tx, Vector2(roundf(xx), roundf(70 + i * 49)), Color(1.0, 0.76, 0.7, 0.62 - i * 0.08))
