extends Node2D
## 마을 뒤 배경(하늘·산·물·구름)을 건물·배보다 뒤에 그리는 층. 물 부분에는 도트 반짝임 셰이더를 얹는다.
## 부모(main) 그리기보다 먼저 그려져서, 땅·건물·배·UI가 이 위를 그대로 덮는다.
## 색은 게임 시각(village_time.gd)에 따라 새벽·아침·낮·노을·밤으로 이어서 바뀌고, 해와 달은 떠서 지나가 진다.
const TIME = preload("res://addons/reservoir/village_time.gd")
var v                      # village
var s := {}                # 매 프레임 village.draw가 넘겨 주는 값: ox, vw, h, o, t, cam, top, hour, st, tint_on, grade_top, grade_bottom
var shimmer: ColorRect
var strips: Array = []     # 색보정 영역 밖(위·아래)의 배경에도 같은 시간대 색을 곱하는 띠
var stars: Array = []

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
	for i in 2:
		var strip := ColorRect.new()
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cm := CanvasItemMaterial.new()
		cm.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
		strip.material = cm
		add_child(strip)
		strips.append(strip)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 230: stars.append(Vector3(rng.randf(), rng.randf(), rng.randf()))

var _ridge := {}
func _ridge_tex(n: String) -> Texture2D:
	if not _ridge.has(n):
		var img := Image.new()
		img.load_png_from_buffer(Marshalls.base64_to_raw(FileAccess.get_file_as_string("res://art/rift/%s.json" % n)))
		_ridge[n] = ImageTexture.create_from_image(img)
	return _ridge[n]

func _sky(k: float, st: Dictionary, tint: Color) -> Color:
	k = clampf(k, 0.0, 1.0)
	return _comp(st.top.lerp(st.mid, smoothstep(0.0, 0.62, k)).lerp(st.hor, smoothstep(0.55, 1.0, k)), tint)

# 화면 전체에 시간대 색(tint)이 한 번 더 곱해지므로, 하늘·천체는 미리 나눠 두어 보이는 색이 표에 적은 색 그대로 되게 한다.
func _comp(c: Color, tint: Color, a: float = -1.0) -> Color:
	return Color(minf(c.r / tint.r, 1.0), minf(c.g / tint.g, 1.0), minf(c.b / tint.b, 1.0), c.a if a < 0.0 else a)

func _draw() -> void:
	if v == null or s.is_empty(): return
	var ox: float = s.ox;var vw: float = s.vw;var h: float = s.h;var o: Vector2 = s.o;var t: float = s.t;var cam: float = s.cam
	var st: Dictionary = s.st
	var tint: Color = st.tint if s.get("tint_on", false) else Color.WHITE
	var top: float = s.top
	var art: Dictionary = v.art
	var shore: float = o.y - 22
	# 색보정 영역 밖 띠: 배경도 영역 안과 똑같이 어두워지게 한다.
	var gt: float = s.get("grade_top", 0.0);var gb: float = s.get("grade_bottom", h)
	strips[0].visible = tint != Color.WHITE;strips[1].visible = strips[0].visible
	strips[0].color = tint;strips[1].color = tint
	strips[0].position = Vector2(-ox, -200);strips[0].size = Vector2(vw + 2 * ox, gt + 200)
	strips[1].position = Vector2(-ox, gb);strips[1].size = Vector2(vw + 2 * ox, maxf(0.0, h + 400.0 - gb))
	draw_rect(Rect2(-ox, 0, vw + 2 * ox, h), _comp(st.mid, tint))
	# 하늘: 위는 짙게, 가운데는 중간색, 수평선 쪽은 밝게. 띠 사이를 꼭짓점 색으로 이어 경계 없이 부드럽게 만든다.
	var sky_h: float = 24 * 18.0
	for band in 24:
		var y0: float = band * 18.0
		var c0: Color = _sky(y0 / sky_h, st, tint)
		var c1: Color = _sky((y0 + 19.0) / sky_h, st, tint)
		draw_polygon(PackedVector2Array([Vector2(-ox, y0), Vector2(vw + ox, y0), Vector2(vw + ox, y0 + 19.0), Vector2(-ox, y0 + 19.0)]), PackedColorArray([c0, c0, c1, c1]))
	# 별: 밤에만 나오고 반짝인다. 작은 별 가운데 일부는 크고 색이 있으며, 가끔 별똥별이 지나간다
	if st.star > 0.01:
		var tones: Array = [Color(1.0, 1.0, 0.95), Color(0.8, 0.9, 1.0), Color(1.0, 0.92, 0.7)]
		for i in stars.size():
			var sd: Vector3 = stars[i]
			var sx: float = roundf(sd.x * (vw + 2 * ox) - ox - cam * 0.02)
			var sy: float = roundf(top - 10 + sd.y * (shore - top - 45))
			var tw: float = 0.6 + 0.4 * sin(t * (1.1 + sd.z * 1.5) + i * 2.1)
			var sa: float = minf(1.0, st.star * tw * (0.6 + 0.6 * sd.z))
			var sc := _comp(tones[i % 3], tint, sa)
			draw_rect(Rect2(sx, sy, 1, 1), sc)
			if sd.z > 0.72:
				var arm := Color(sc.r, sc.g, sc.b, sa * 0.6)
				draw_rect(Rect2(sx - 1, sy, 3, 1), arm)
				draw_rect(Rect2(sx, sy - 1, 1, 3), arm)
				draw_rect(Rect2(sx, sy, 1, 1), _comp(Color.WHITE, tint, sa))
			if sd.z > 0.93:
				var big := Color(sc.r, sc.g, sc.b, sa * 0.35)
				draw_rect(Rect2(sx - 2, sy, 5, 1), big)
				draw_rect(Rect2(sx, sy - 2, 1, 5), big)
				draw_circle(Vector2(sx + 0.5, sy + 0.5), 4.0, Color(sc.r, sc.g, sc.b, sa * 0.12))
		# 별똥별: 약 11초마다 한 번, 위쪽 하늘을 비스듬히 가른다
		var cyc: float = fposmod(t, 11.0) / 1.1
		if cyc < 1.0 and st.star > 0.8:
			var n: float = floorf(t / 11.0)
			var from := Vector2(vw * (0.25 + 0.5 * fposmod(n * 0.37, 1.0)) - ox * 0.3, top + 8 + 30.0 * fposmod(n * 0.61, 1.0))
			var head: Vector2 = from + Vector2(-1.0, 0.55) * 70.0 * cyc
			for k in 8:
				var tp: Vector2 = head + Vector2(1.0, -0.55) * k * 3.0
				draw_rect(Rect2(roundf(tp.x), roundf(tp.y), 2 if k < 2 else 1, 1), _comp(Color(1.0, 1.0, 0.92), tint, (1.0 - k / 8.0) * sin(cyc * PI)))
	# 해: 왼쪽 산 뒤에서 떠서 호를 그리며 지나 오른쪽 산 뒤로 진다
	var sp: float = TIME.sun_p(s.hour)
	var sun_vis: float = TIME.vis(sp)
	var sun := TIME.body_pos(clampf(sp, 0.0, 1.0), vw, cam, shore, top, 0.82)
	var low: float = 1.0 - sin(clampf(sp, 0.0, 1.0) * PI)  # 수평선에 가까울수록 1
	if sun_vis > 0.01:
		var sun_col := Color(1.0, 0.9, 0.45).lerp(Color(1.0, 0.72, 0.32), low)
		for r in range(70, 10, -4):
			draw_circle(sun, r, _comp(sun_col, tint, (0.016 + 0.01 * low) * sun_vis))
		draw_circle(sun, 12, _comp(sun_col, tint, 0.45 * sun_vis))
		draw_circle(sun, 9, _comp(sun_col, tint, sun_vis))
		draw_circle(sun, 6, _comp(Color(1.0, 0.97, 0.78), tint, sun_vis))
	# 달: 해가 지면 떠서 밤새 지나 새벽에 진다
	var mp: float = TIME.moon_p(s.hour)
	var moon_vis: float = TIME.vis(mp)
	var moon := TIME.body_pos(clampf(mp, 0.0, 1.0), vw, cam, shore, top, 0.9)
	if moon_vis > 0.01:
		for r in range(46, 10, -3):
			draw_circle(moon, r, _comp(Color(0.7, 0.8, 1.0), tint, 0.016 * moon_vis))
		draw_circle(moon, 10, _comp(Color(0.96, 0.95, 0.84), tint, moon_vis))
		for cr in [Vector3(-3, -2, 2), Vector3(3, 3, 1.6), Vector3(2, -4, 1.2)]:
			draw_circle(moon + Vector2(cr.x, cr.y), cr.z, _comp(Color(0.78, 0.78, 0.7), tint, 0.8 * moon_vis))
	# 먼 산(옅은 안개색)과 가까운 산(소나무 능선) 두 겹. 아래는 물가 안개에 스며들어 경계가 보이지 않는다.
	var far: Texture2D = _ridge_tex("ridge_far")
	var near: Texture2D = _ridge_tex("ridge_near")
	draw_texture(far, Vector2(roundf(-cam * 0.1 - 60), roundf(shore - far.get_height() + 2)), st.far)
	draw_texture(near, Vector2(roundf(-cam * 0.18 - 100), roundf(shore - near.get_height() + 3)), st.near)
	draw_rect(Rect2(-ox, shore, vw + 2 * ox, h - shore), st.sea)
	var hz: Color = Color(st.haze.r, st.haze.g, st.haze.b, 0.0)
	var hm: Color = st.haze
	draw_polygon(PackedVector2Array([Vector2(-ox, shore - 16), Vector2(vw + ox, shore - 16), Vector2(vw + ox, shore + 3), Vector2(-ox, shore + 3)]), PackedColorArray([hz, hz, hm, hm]))
	var drift: float = sin(t * 0.36) * 1.7
	v.life.water_texture(self, art.water, Vector2(roundf(-cam * 0.22 - 90 + drift), roundf(shore)), Color(0.85, 0.95, 0.98, 1), t, false)
	for row in ceili((h - shore - 110) / 46.0) + 1:
		var near_drift: float = sin(t * (0.42 + row * 0.02) + row) * 1.4
		v.life.water_texture(self, art.water_near, Vector2(roundf(-cam * 0.22 - 90 + near_drift), roundf(shore) + 110 + row * 46), Color(0.7, 0.9, 0.96, 0.48), t, true, row * 0.6)
	# 깊이 색: 물가는 그대로 두고 아래로 갈수록 짙은 청록을 얇게 덮는다.
	var wy: float = roundf(shore)
	for gi in 10:
		draw_rect(Rect2(-ox, wy + (h - wy) * gi / 10.0, vw + 2 * ox, (h - wy) / 10.0 + 1), Color(0.16, 0.1, 0.34, 0.04 * gi))
	# 물에 비친 하늘빛: 물가는 그 시간대의 따뜻한/차가운 빛, 아래로 갈수록 사라진다
	var warm_h: float = h - wy
	var wash: Color = st.wash
	var wash0 := Color(wash.r * 0.6, wash.g * 0.6, wash.b * 0.9, 0.0)
	draw_polygon(PackedVector2Array([Vector2(-ox, wy), Vector2(vw + ox, wy), Vector2(vw + ox, wy + warm_h * 0.75), Vector2(-ox, wy + warm_h * 0.75)]),
		PackedColorArray([wash, wash, wash0, wash0]))
	# 빛길: 해(낮엔 옅게, 뜨고 질 때 진하게) 또는 달(은빛) 아래로 넓어지는 띠
	var path_x: float = sun.x
	var path_col := Color(1.0, 0.8, 0.52)
	var path_a: float = 0.42 * (0.3 + 0.7 * low) * sun_vis
	if moon_vis > sun_vis:
		path_x = moon.x;path_col = Color(0.78, 0.86, 1.0);path_a = 0.26 * moon_vis
	if path_a > 0.005:
		var rows: int = 18
		for r in rows:
			var ry: float = wy + warm_h * 0.8 * r / rows
			var rh: float = warm_h * 0.8 / rows + 1.0
			var rw: float = 22.0 + r * 9.0
			var ra: float = path_a * (1.0 - float(r) / rows)
			var edge := Color(path_col.r, path_col.g * 0.9, path_col.b * 0.9, 0.0)
			var mid := Color(path_col.r, path_col.g, path_col.b, ra)
			draw_polygon(PackedVector2Array([Vector2(path_x - rw, ry), Vector2(path_x, ry), Vector2(path_x, ry + rh), Vector2(path_x - rw, ry + rh)]), PackedColorArray([edge, mid, mid, edge]))
			draw_polygon(PackedVector2Array([Vector2(path_x, ry), Vector2(path_x + rw, ry), Vector2(path_x + rw, ry + rh), Vector2(path_x, ry + rh)]), PackedColorArray([mid, edge, edge, mid]))
		for k in 9:
			var ky: float = wy + 6 + k * 15.0
			var kw: float = 12.0 + k * 6.5 + sin(t * 0.8 + k * 1.9) * 3.0
			var kx: float = path_x + sin(t * 0.5 + k * 2.3) * (2.0 + k * 0.8)
			draw_rect(Rect2(roundf(kx - kw), ky, kw * 2, 2), Color(path_col.r, path_col.g * 1.04, minf(path_col.b * 1.1, 1.0), 0.8 * path_a * (1.0 - k / 10.0)))
	v.life.water_back(self, v, art.forest, shore, t)
	v.life.water_front(self, v, o, h, t)
	if shimmer != null:
		shimmer.position = Vector2(-ox, roundf(shore))
		shimmer.size = Vector2(vw + 2 * ox, maxf(0.0, h - roundf(shore)))
	# 원경 실루엣: 먼 섬과 천천히 지나가는 돛단배(낮엔 청회색, 노을엔 보랏빛)
	var day_k: float = 1.0 - st.warm
	var isle: Color = Color(0.36, 0.26, 0.48, 0.75).lerp(Color(0.34, 0.46, 0.54, 0.7), day_k)
	draw_colored_polygon(PackedVector2Array([Vector2(-60 - roundf(cam * 0.05), shore), Vector2(-30 - roundf(cam * 0.05), shore - 7), Vector2(10 - roundf(cam * 0.05), shore - 5), Vector2(40 - roundf(cam * 0.05), shore)]), isle)
	for b in 2:
		var bx: float = fposmod(b * 260 + t * (1.4 + b * 0.5) - cam * 0.08, vw + 120) - 60
		var by: float = shore - 1
		var sil: Color = Color(0.30, 0.2, 0.4, 0.85).lerp(Color(0.28, 0.4, 0.48, 0.85), day_k)
		draw_colored_polygon(PackedVector2Array([Vector2(bx - 5, by), Vector2(bx + 5, by), Vector2(bx + 3, by + 2), Vector2(bx - 3, by + 2)]), sil)
		draw_colored_polygon(PackedVector2Array([Vector2(bx, by - 9), Vector2(bx + 4, by - 1), Vector2(bx, by - 1)]), sil)
		draw_colored_polygon(PackedVector2Array([Vector2(bx - 1, by - 7), Vector2(bx - 4, by - 1), Vector2(bx - 1, by - 1)]), sil)
	for i in 3:
		var tx: Texture2D = art[["cloud_wisp", "cloud_cumulus", "cloud_far"][i]]
		var xx: float = fposmod(i * 173 + t * (1.2 + i * 0.45) - cam * 0.07, 550) - 180
		var cc: Color = st.cloud
		draw_texture(tx, Vector2(roundf(xx), roundf(70 + i * 49)), Color(cc.r, cc.g, cc.b, cc.a - i * 0.08))
