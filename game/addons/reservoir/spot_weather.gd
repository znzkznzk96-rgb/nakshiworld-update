extends "res://addons/reservoir/spot_secrets.gd"
# 낚시터마다 다른 비·바람·폭풍우와 이벤트의 그림(v2.36). 세기와 시간표는 weather.gd가 정한다. 그림은 automation/spot_art/weather.py가 만든다.
const LINE := [335.25, 336.75, 329.5, 329.0, 431.1, 428.9]      # 물낯 단면의 높이
const SEA := [Rect2(134, 246, 136, 86), Rect2(158, 306, 126, 28), Rect2(150, 282, 120, 45), Rect2(128, 276, 142, 50), Rect2(140, 362, 170, 66), Rect2(112, 322, 180, 103)]      # 비와 물결이 앉는 물낯
const CEIL := [Vector2(166, 170), Vector2(222, 170), Vector2(276, 170)]      # 사무실 천장에서 새는 자리
var sky                  # weather.gd
var mid: Canvas          # 땅 그림 바로 앞(물낯보다 뒤)
var shade: Canvas        # 곱하기: 하늘과 땅이 어두워진다
var glow: Canvas         # 더하기: 번개·빛기둥·오로라
var clock := 0.0
var wet := 0.0          # 비에 젖은 정도. 비가 그친 뒤 무지개가 뜰 시간을 잰다
func stage(m, index: int, back_parent: Node, mid_parent: Node, front_parent: Node) -> void:
	setup(m, index, back_parent, front_parent);sky = m.weather;back.name = "WeatherBack";front.name = "WeatherFront";front.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	mid = _canvas(mid_parent, "WeatherMid", false);back.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	shade = _canvas(front_parent, "WeatherShade", true);glow = _canvas(front_parent, "WeatherGlow", true)
	for pair in [[shade, CanvasItemMaterial.BLEND_MODE_MUL], [glow, CanvasItemMaterial.BLEND_MODE_ADD]]:
		var mat := CanvasItemMaterial.new();mat.blend_mode = pair[1];pair[0].material = mat
func canvases() -> Array: return [back, mid, front, shade, glow]
func update_sky(dt: float, h: float, shown: bool) -> void:
	var busy_sky: bool = shown and (sky.rain > 0.0 or sky.wind > 0.0 or sky.show > 0.0)
	for c in canvases(): c.visible = busy_sky
	wet = minf(1.0, wet + dt * 0.1) if sky.rain > 0.5 else maxf(0.0, wet - dt / 28.0)
	if not busy_sky and wet <= 0.0: return
	if not busy_sky: back.visible = true
	hour = h;clock += dt;t = clock;calm = move_toward(calm, 0.0 if busy() else 1.0, dt * 1.6);_redraw()
func line() -> float: return LINE[spot]
func left() -> float: return front.get_global_transform().affine_inverse().origin.x      # 화면 왼쪽 끝
## 세기만큼만 켜지는 i번째 것
static func lit(i: int, count: int, power: float) -> float: return clampf(power * count - i, 0.0, 1.0)
static func ease_out(k: float) -> float: return 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)
func draw_on(c: Canvas) -> void:
	if sky == null: return
	if c == shade: _shade(c);return
	if c == back: _sky(c)
	if c == front:
		if sky.wind > 0.0: _wind(c, sky.wind)
		if sky.rain > 0.0: _rain(c, sky.rain)
	if c == glow and sky.bolt < 0.7: _lightning(c)
	if sky.show > 0.0: [_dam, _fall, _temple, _tear, _dark, _eclipse][spot].call(c, sky.show)
func _shade(c: Canvas) -> void: c.draw_rect(Rect2(-400, -400, 1200, 1700), Color(ink(), 1.0))
## 하늘과 땅에 곱하는 색. 낚시꾼도 같은 색으로 물든다
func ink() -> Color:
	var wet: Color = [Color(0.70, 0.78, 0.92), Color(0.74, 0.84, 0.94), Color(0.94, 0.90, 0.88), Color(0.78, 0.74, 0.92), Color(0.84, 0.86, 0.90), Color(0.80, 0.82, 0.96)][spot]
	var out := Color.WHITE.lerp(wet, sky.rain);if sky.rain > 0.0 and sky.wind > 0.0: out *= Color.WHITE.lerp(Color(0.80, 0.82, 0.88), minf(sky.rain, sky.wind))
	match spot:
		4: out *= Color.WHITE.lerp(Color(0.20, 0.24, 0.36), sky.show * _blink())
		5: out *= Color.WHITE.lerp(Color(0.46, 0.46, 0.74), smoothstep(0.45, 1.0, sky.show))
	return out
## 정전 때 몇 번 깜빡이다 꺼진다
func _blink() -> float: return 1.0 if sky.show >= 1.0 else (0.2 if fposmod(clock * 7.0, 1.0) < 0.45 else 1.0)

# ── 하늘: 비가 오면 구름 띠가 내려와 덮고, 바람이 불면 조각구름이 빠르게 지나간다
const BANK := [[Color("9fb0d4"), Color("7f90ba")], [Color("b4c4de"), Color("93a6c8")], [Color("ffffff"), Color("f0ecf2")], [Color("9a7fd0"), Color("7a5fb4")]]
func _sky(c: Canvas) -> void:
	if spot < 2 and wet > 0.0 and sky.rain < 0.5 and Times.weight(hour, 3) < 0.5: stamp(c, "rainbow", 0, [Vector2(44.0, 75.0), Vector2(92.0, 96.0)][spot], Color(1, 1, 1, clampf(minf(wet, 1.0 - wet) * 5.0, 0.0, 1.0) * (1.0 - sky.rain)))      # 비 갠 뒤 무지개
	if spot > 3: return
	var light := Times.pick(hour, [Color(0.86, 0.74, 0.80), Color.WHITE, Color(0.94, 0.72, 0.66), Color(0.36, 0.42, 0.66)]);var gale: float = sky.wind;var low := 1.0 - ease_out(sky.rain)
	if sky.rain > 0.0:
		for row in [[0, 4.0 + 13.0 * gale, 46.0, 0], [1, 7.0 + 26.0 * gale, 84.0, 1]] if spot != 2 else [[1, 4.0 + 13.0 * gale, 62.0, 0]]:
			var tex := sheet("bank_%d" % row[0]);var size := Vector2(tex.get_width(), tex.get_height()) * 0.75;var y: float = snappedf(row[2] - low * 110.0 + sin(clock * 0.21 + row[3]) * 1.5, 0.25)
			c.draw_texture_rect_region(tex, Rect2(-200, y, 700, size.y), Rect2(fposmod( - clock * row[1], size.x) / 0.75, 0, 700 / 0.75, tex.get_height()), Color((BANK[spot][row[3]] as Color) * light, minf(1.0, sky.rain * 1.6)))
	if gale > 0.0:
		for i in 6:
			var tex: Texture2D = game.environment.clouds[[0, 3, 2][i % 3]];var size := Vector2(tex.get_width(), tex.get_height()) * 0.75;var way := 330.0 + size.x * 2.0;var x := fposmod(clock * (26.0 + 16.0 * noise(i)) + noise(i * 2.0) * way, way) - 30.0 - size.x
			c.draw_texture_rect(tex, Rect2(Vector2(snappedf(x, 0.25), 96.0 + 104.0 * noise(i * 3.1)), size), false, Color(light * (Color(0.92, 0.95, 1.0) if spot != 3 else Color(0.80, 0.70, 1.0)), 0.78 * gale))
# ── 비
func _rain(c: Canvas, power: float) -> void:
	var y := line();var gale: float = sky.wind
	if spot == 4: _leak(c, power);return
	if spot in [3, 5]: _stars(c, power);return
	var ink: Color = foam() if spot != 2 else foam().lerp(Color("ffe9a8"), 0.7);var tex := sheet("rain");var up := -1.0 if spot == 1 else 1.0
	if spot == 2:      # 지붕 아래로는 들이치지 않는다
		for layer in [[125.0, 0.40, 31.0, 0.75], [190.0, 0.62, 0.0, 1.0], [270.0, 0.70, 57.0, 1.5]]:
			var slide := Vector2(fposmod(layer[2] - clock * layer[0] * 0.24, 400.0), - clock * layer[0]) / float(layer[3])
			c.draw_texture_rect_region(tex, Rect2(110, 0, 360, y), Rect2(slide / 0.75 * 0.75, Vector2(360, y) / (0.75 * layer[3])), Color(ink, layer[1] * power))
	for layer in [[120.0, 0.34, 31.0, 0.75], [185.0, 0.56, 0.0, 1.0], [270.0, 0.80, 57.0, 1.5]] if spot != 2 else []:
		var lean: float = (0.10 + 0.55 * gale) * layer[3] * up;var slide := Vector2(layer[2] - clock * layer[0] * 0.24, - clock * layer[0]) * Vector2(1.0, up)
		c.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2( - lean, 1), Vector2(lean * y * 0.5, 0)))
		c.draw_texture_rect_region(tex, Rect2(-200, 0, 700, y), Rect2(slide, Vector2(700, y) / (0.75 * layer[3])), Color(ink, layer[1] * power))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
	_rings(c, 64, power, ink);_plips(c, power, up)
	if spot == 2: stamp(c, "rainbow", 0, Vector2(92.0, 118.0), Color(1, 1, 1, 0.55 * power))
## 물낯에 떨어져 퍼지는 고리. 멀수록 작고 옅다
func _rings(c: Canvas, count: int, power: float, ink: Color) -> void:
	var area: Rect2 = SEA[spot];var bobber := bobber_x()
	for i in int(count * power):
		var beat := clock / (0.46 + 0.20 * noise(i)) + noise(i + 5.0);var k := floorf(beat);var deep := sqrt(noise(i * 1.7 + k * 0.61));var p := area.position + Vector2(noise(i * 3.1 + k), deep) * area.size;var life := beat - k
		if absf(p.x - bobber) > 22.0 or deep < 0.7: stamp(c, "ring", mini(int(life * 6.0), 2 + int(deep * 3.9)), p - Vector2(5.25, 4.5), Color(ink, (0.30 + 0.45 * deep) * (1.0 - life * 0.5)))
## 물낯 단면에서 튀는 방울과 물속으로 끌려 드는 거품 줄기
func _plips(c: Canvas, power: float, up: float) -> void:
	var y := line();var from := left()
	for i in int(30 * power):
		var beat := clock / (0.34 + 0.16 * noise(i + 70)) + noise(i + 81.0);var k := floorf(beat);var life := beat - k;var x := from + noise(i * 2.3 + k * 1.7) * 272.0
		stamp(c, "plip", int(life * 5.0), Vector2(x - 3.4, y - 5.6), Color(foam(), 0.9))
		if up > 0.0 and life < 0.8:
			for q in 4: speck(c, x + (noise(i + q) - 0.5) * 3.0, y + 2.0 + life * 13.0 * (0.4 + 0.2 * q), 1.0, 1.0, Color(0.85, 0.96, 1.0, 0.55 * (0.8 - life)))
func bobber_x() -> float: return (front.get_global_transform().affine_inverse() * Vector2(float(game.LX) + game.ox, 0.0)).x
func speck(c: Canvas, x: float, y: float, w: float, h: float, color: Color) -> void: c.draw_rect(Rect2(snappedf(x, 0.25), snappedf(y, 0.25), maxf(1.0, roundf(w)) * 0.75, maxf(1.0, roundf(h)) * 0.75), color)
## 사무실: 천장 세 군데에서 물이 새어 퍼붓는다
func _leak(c: Canvas, power: float) -> void:
	for head in CEIL.size():
		var from: Vector2 = CEIL[head];var on := lit(head, CEIL.size(), power * 1.4)
		if on <= 0.0: continue
		var foot := Vector2(from.x + sky.wind * 22.0, 384.0 + 12.0 * head);var tall := foot.y - from.y      # 굵은 물줄기. 환풍기 바람에 비스듬히 밀린다
		c.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2((foot.x - from.x) / tall, 1.0), Vector2(from.x - 3.75, from.y)));c.draw_texture_rect_region(sheet("stream"), Rect2(0, 0, 7.5, tall), Rect2((int(clock * 16.0) + head * 2) % 6 * 10, 0, 10, tall / 0.75), Color(foam(), on * 0.92));c.draw_set_transform_matrix(Transform2D.IDENTITY)
		for i in 9:
			var beat := clock * 2.6 + i / 9.0 + noise(i + head);var s := beat - floorf(beat);var vx := (noise(i * 2.0 + floorf(beat) + head) - 0.5) * 34.0;speck(c, foot.x + vx * s, foot.y - 13.0 * s * (1.0 - s) * 4.0 * (0.5 + noise(i)), 2.0, 2.0, Color(foam(), on))
		stamp(c, "ring", int(fposmod(clock * 9.0 + head * 2, 6.0)), foot - Vector2(5.25, 3.0), Color(foam(), on));stamp(c, "ring", int(fposmod(clock * 9.0 + 3 + head, 6.0)), foot - Vector2(9.0, 2.0), Color(foam(), on * 0.8))
		for i in 30:
			var beat := clock * (1.05 + 0.35 * noise(i + head * 9)) + noise(i * 1.9 + head);var s := (beat - floorf(beat)) * 1.25;var vx: float = (noise(i * 2.7 + head * 5) - 0.5) * 46.0 + sky.wind * 34.0;var p := from + Vector2(vx * s, 24.0 * s + 165.0 * s * s)
			if p.y < 372.0 + 50.0 * noise(i + 3): speck(c, p.x, p.y, 1.0, 2.0 + s * 3.0, Color(foam(), on * (0.55 + 0.4 * noise(i))))
		for i in 5: speck(c, from.x - 2.0 + i * 1.1, from.y - 1.0 + fposmod(clock * 26.0 + i * 7.0, 9.0), 1.0, 3.0, Color(foam(), on))
	_rings(c, 46, power, foam())
## 균열은 별 조각이, 우주는 별똥이 비처럼 내린다
func _stars(c: Canvas, power: float) -> void:
	var tex := sheet("streak");var y := line();var fall := 150.0 if spot == 3 else 215.0;var lean: float = 0.32 + 0.6 * sky.wind
	for i in int((74 if spot == 3 else 60) * power):
		var fast := 0.7 + 0.6 * noise(i);var beat := clock * fall * fast / (y + 40.0) + noise(i * 1.3);var k := floorf(beat);var at := Vector2(noise(i * 2.1 + k) * 420.0 - 30.0, -20.0 + (beat - k) * (y + 40.0));at.x -= at.y * lean * 0.6
		if at.y > y - 4.0: continue
		var hue: int = i % 3 if spot == 5 else [0, 2][i % 2];var big := i % 3 == 0;var glow_ink: Color = [Color("bfe6ff"), Color("ffe6b0"), Color("d8c8ff")][hue]
		c.draw_set_transform((at * 4.0).round() * 0.25, atan(lean * 0.6));c.draw_texture_rect_region(tex, Rect2(-1.875, -28.0, 3.75, 30.0), Rect2((hue + (0 if big else 3)) * 5, 0, 5, 40), Color(1, 1, 1, 0.55 + 0.45 * noise(i)));c.draw_set_transform(Vector2.ZERO)
		if spot == 3 and big: stamp(c, "shard", posmod(int(clock * 9.0) + i, 6) + (i % 2) * 6, at - Vector2(3.0, 3.75))
		elif big: c.draw_texture_rect(game.environment.glow, Rect2(at - Vector2(7, 7), Vector2(14, 14)), false, Color(glow_ink, 0.5))
	_rings(c, 40, power, Color("d8c2ff") if spot == 3 else Color("cfe6ff"));_plips(c, power * 0.7, 1.0)

# ── 바람
const DEBRIS := [["leaf", 6, 12, 0], ["leaf", 6, 18, 0], ["petal", 6, 12, 6], ["shard", 6, 12, 0], ["paper", 8, 8, 0], ["mote", 1, 12, 0]]      # [그림, 도는 장수, 장수, 첫 장]
## 낚시꾼 앞을 스치는 것(게임 화면 칸): 가까운 빗줄기와 가까운 잎
func near(m) -> void:
	if sky.rain > 0.25 and spot < 2:
		var tex := sheet("rain_near");var up := spot == 1;var fast := 250.0 * (-1.0 if up else 1.0);var off := Vector2(fposmod(-roundf(clock * 60.0), 96.0), fposmod(roundf(clock * fast), 96.0));var wide: float = m.get_viewport_rect().size.x
		for x in range(-1, int(ceilf(wide / 96.0))):
			for y in range(-1, 5):
				var at := Vector2(x, y) * 96.0 + off - Vector2(m.ox, m.oy);var tall := minf(96.0, float(m.WATER) - at.y)
				if tall > 0.0: m.draw_texture_rect_region(tex, Rect2(at, Vector2(96, tall)), Rect2(0, 0, 96, tall), Color(tint(), 0.85 * sky.rain))
	if sky.wind > 0.2 and spot != 5:
		var kind: Array = DEBRIS[spot];var tex := sheet(kind[0]);var cell := Vector2(tex.get_width() / float(FRAMES[kind[0]]), tex.get_height())
		for i in 9:
			var speed := 170.0 * (0.8 + 0.5 * noise(i + 60));var way := 380.0;var beat := clock * speed / way + noise(i * 2.7 + 5.0);var k := floorf(beat);var s := beat - k;var low := noise(i * 1.3 + k)
			var p := Vector2(-m.ox - 40.0 + s * way, lerpf(150.0, float(m.WATER) - 20.0, low) + sin(s * 11.0 + i) * 16.0);var turn := (int(clock * 13.0) + i) % int(kind[1]) + int(kind[1]) * (i % (int(kind[2]) / int(kind[1])))
			m.draw_texture_rect_region(tex, Rect2(p.round(), cell), Rect2(cell.x * turn, 0, cell.x, cell.y), Color(tint(), minf(1.0, sky.wind * 1.4)))
## 고양이(펫)가 쓰는 연잎 우산. 머리 뒤에서 펴지고 바람에 흔들리며 빗방울을 튕긴다. at = 머리 꼭대기 가운데
func umbrella(pen, at: Vector2, tone: Color) -> void:
	var open := ease_out((sky.rain - 0.25) / 0.5) if spot not in [2, 4] else 0.0
	if open <= 0.0: return
	var sway := roundf(sin(clock * 2.6) * 1.6 * sky.wind + sin(clock * 0.9) * 0.6);var size := Vector2(30.0, 22.0) * Vector2(0.35 + 0.65 * open, 1.0);var p := Vector2(at.x - size.x * 0.5 + sway, at.y - 13.0 + 8.0 * (1.0 - open))
	pen.draw_texture_rect(sheet("umbrella"), Rect2(p.round(), size), false, tone)
	for i in 7:
		var beat := clock / (0.40 + 0.2 * noise(i)) + noise(i + 30.0);var k := floorf(beat);var s := beat - k;var side := noise(i * 2.0 + k) * 2.0 - 1.0
		pen.draw_rect(Rect2((p + Vector2(size.x * 0.5 + side * (9.0 + 6.0 * s), 1.0 + absf(side) * 5.0 - 6.0 * s * (1.0 - s) * 2.0 + 5.0 * s * s)).round(), Vector2.ONE), Color(foam(), open * (1.0 - s)))
func _wind(c: Canvas, power: float) -> void:
	var y := line();var from := left();var area: Rect2 = SEA[spot]
	for i in int(24 * power):      # 흰 물결이 바람을 따라 밀려간다
		var beat := clock / (0.95 + 0.6 * noise(i + 20)) + noise(i + 33.0);var k := floorf(beat);var life := beat - k;var deep := noise(i * 1.9 + k)
		stamp(c, "crest", int(life * 6.0), area.position + Vector2(noise(i * 3.7 + k) * area.size.x + life * 16.0 - 8.0, deep * (area.size.y - 6.0)), Color(foam(), 0.35 + 0.5 * deep))
	for i in 5:      # 말리는 바람 줄기
		var span := 1.5 + 0.7 * noise(i + 60);var beat := clock / span + noise(i + 41.0);var k := floorf(beat);var life := beat - k;var top := 96.0 if spot < 4 else 176.0
		if life * span < 0.95: stamp(c, "gust", int(life * span / 0.95 * 12.0), Vector2(from - 30.0 + noise(i * 5.1 + k) * 210.0 + life * 40.0, lerpf(top, y - 62.0, noise(i * 2.9 + k * 1.3))), Color(foam(), 0.85 * power))
	var kind: Array = DEBRIS[spot];var fast := 105.0 if spot != 5 else 210.0
	for i in int((34 if spot != 4 else 20) * power):      # 날아가는 잎·꽃잎·조각·서류·빛 알갱이
		var speed := fast * (0.75 + 0.55 * noise(i));var way := 330.0;var beat := clock * speed / way + noise(i * 1.7);var k := floorf(beat);var s := beat - k;var low := noise(i * 2.3 + k)
		var p := Vector2(from - 30.0 + s * way, lerpf(92.0 if spot < 4 else 178.0, y - 16.0, low) + sin(s * 9.0 + i) * 15.0 * (1.0 - 0.5 * low) - sin(s * PI) * 18.0)
		if spot == 5:
			for q in 7: speck(c, p.x - q * 2.4, p.y + q * 0.35, 3.0, 1.0, Color([Color("9ff3ff"), Color("c7a6ff"), Color("8dffc9")][i % 3], 0.75 - q * 0.10))
			stamp(c, "mote", [1, 5, 9][i % 3], p - Vector2(3.4, 3.4))
		else: stamp(c, kind[0], (int(clock * (9.0 + 5.0 * noise(i))) + i) % int(kind[1]) + int(kind[1]) * (i % (int(kind[2]) / int(kind[1]))), p, tint())
## 세 겹 빛 장막. 한 겹을 한 번에 그린다
func _aurora(c: Canvas, power: float) -> void:
	var from := left() - 6.0
	for band in 3:
		var points := PackedVector2Array();var colors := PackedColorArray();var order := PackedInt32Array();var ink: Color = [Color("4dffc3"), Color("6fb4ff"), Color("c58bff")][band]
		for i in 38:
			var x := from + i * 7.5;var y := 178.0 + band * 26.0 + sin(x * 0.021 + clock * 0.5 + band * 2.0) * 13.0 + sin(x * 0.053 - clock * 0.8 + band) * 6.0;var tall := 40.0 + 20.0 * sin(x * 0.07 + clock * 1.1 + band * 3.0) + 12.0 * noise(i + band * 80);var lit_up := power * 0.26 * (0.55 + 0.45 * sin(i * 1.2 + clock * 1.7));var n := i * 3
			points.append_array(PackedVector2Array([Vector2(x, y - tall), Vector2(x, y), Vector2(x, y + 5.0)]));colors.append_array(PackedColorArray([Color(ink, 0.0), Color(ink, lit_up), Color(ink, 0.0)]))
			if i > 0: order.append_array(PackedInt32Array([n - 3, n - 2, n, n - 2, n + 1, n, n - 2, n - 1, n + 1, n - 1, n + 2, n + 1]))
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), order, points, colors)
func _lightning(c: Canvas) -> void:
	var b: float = sky.bolt;var hot := 1.0 if b < 0.07 or (b > 0.16 and b < 0.24) else maxf(0.0, 0.5 - b)
	c.draw_rect(Rect2(-400, -400, 1200, line() + 400.0), Color(0.55, 0.66, 0.95, 0.42 * hot))
	var n := int(sky.bolt_wait * 97.0);var x := left() + 60.0 + noise(n) * 150.0;var at := Vector2(x, 78.0 if spot < 4 else 168.0)
	if b < 0.42 and spot != 4: stamp(c, "bolt", (n % 3) * 3 + (0 if hot >= 1.0 else 1 if b < 0.3 else 2), at, Color(0.9, 0.95, 1.0, clampf((0.42 - b) * 4.0, 0.0, 1.0)))

# ── 이벤트
## 저수지: 수문이 모두 열려 물이 쏟아지고, 물마루가 앞으로 밀려온다
const GATES := [195.4, 208.0, 220.7, 233.3, 246.0, 258.6]
func _dam(c: Canvas, k: float) -> void:
	if c == glow:
		var blink := pow(maxf(0.0, sin(clock * 5.2)), 2.0);var lamp := Vector2(246.5, 172.0)
		for r in 3: c.draw_texture_rect(game.environment.glow, Rect2(lamp - Vector2.ONE * (14.0 + r * 16.0), Vector2.ONE * (28.0 + r * 32.0)), false, Color(1.0, 0.22, 0.14, 0.55 * blink * k / (r + 1)))
		return
	if c != front: return
	for i in GATES.size(): stamp(c, "flood", int(clock * 15.0) + i * 3, Vector2(GATES[i] - 16.5, 211.0), tint(), i % 2 == 1, 211.0 + 44.0 * ease_out(k))
	for wave in 7:      # 물마루: 멀리서 가늘게 일어 앞으로 올수록 굵어진다
		var s := fposmod(clock * 0.145 + wave / 7.0, 1.0);var deep := s * s;var y := lerpf(256.0, 331.0, deep);var spread := lerpf(34.0, 78.0, s)
		for i in 15:
			var u := (i - 7) / 7.0;var x := lerpf(228.0, 205.0, s) + u * spread;var p := Vector2(x, y + u * u * 6.0 * (1.0 - s) + sin(i * 1.7 + clock * 3.0) * 1.2)
			if p.x > 134.0 and noise(i + wave * 17) > 0.18: stamp(c, "crest", 2 + (int(clock * 7.0) + i) % 3, p, Color(foam(), k * minf(1.0, (1.0 - s) * 5.0) * (0.5 + 0.5 * s)))
	for i in 9: c.draw_texture_rect(game.environment.glow, Rect2(Vector2(178.0 + i * 11.0 + sin(clock * 0.8 + i) * 5.0, 228.0 + 6.0 * sin(clock * 0.6 + i * 2.0)), Vector2(46, 30)), false, Color(0.92, 0.98, 1.0, 0.20 * k))      # 물안개
	for i in int(40 * k * (0.35 + 0.65 * calm)):      # 물살을 타고 몰려가는 물고기 떼
		var way := fposmod(clock * (46.0 + 22.0 * noise(i)) + noise(i * 3.3) * 400.0, 400.0);var p := Vector2(320.0 - way, 356.0 + 128.0 * noise(i * 1.9) + sin(clock * 3.0 + i) * 3.0)
		stamp(c, "minnow", int(clock * 12.0 + i) % 4 + (i % 3) * 4, p, Color(0.62, 0.86, 1.0, 0.62), false)
	for i in int(26 * k):
		var way := fposmod(clock * 150.0 * (0.7 + noise(i)) + noise(i * 7.0) * 330.0, 330.0);speck(c, 290.0 - way, 342.0 + 170.0 * noise(i * 2.7), 14.0 + 16.0 * noise(i), 1.0, Color(0.86, 0.97, 1.0, 0.22))
## 계곡: 오르던 폭포가 뒤집혀 쏟아진다
func _fall(c: Canvas, k: float) -> void:
	if c == glow:
		stamp(c, "ray", 0, Vector2(188.0, 60.0), Color(0.7, 0.95, 1.0, 0.45 * k), false, 337.0);return
	if c != front: return
	var drop := ease_out(k);stamp(c, "column", int(clock * 18.0), Vector2(188.5, 180.0), tint(), false, 180.0 + 152.0 * drop)
	if k > 0.45:
		var full := smoothstep(0.45, 0.9, k)
		for i in 10: c.draw_texture_rect(game.environment.glow, Rect2(Vector2(146.0 + i * 11.0 + sin(clock * 0.9 + i) * 6.0, 296.0 + 7.0 * sin(clock * 0.7 + i * 1.6)), Vector2(56, 40)), false, Color(0.94, 0.99, 1.0, 0.22 * full))
		stamp(c, "crash", int(clock * 13.0), Vector2(154.75, 291.0), Color(tint(), full))
		stamp(c, "crash", int(clock * 13.0) + 4, Vector2(172.0, 298.0), Color(tint(), full), true, 337.0)
		for i in int(34 * full):      # 튀어 흩어지는 물방울
			var beat := clock * (0.75 + 0.4 * noise(i)) + noise(i * 1.3);var s := (beat - floorf(beat)) * 1.35;var vx := (noise(i * 2.9 + floorf(beat)) - 0.5) * 120.0;var p := Vector2(211.0 + vx * s, 322.0 - (70.0 + 50.0 * noise(i + 8)) * s + 95.0 * s * s)
			if p.y < 334.0: speck(c, p.x, p.y, 1.0 + (i % 2), 1.0 + (i % 2), Color(foam(), 0.9))
		_rings(c, 40, full, foam());stamp(c, "rainbow", 0, Vector2(92.0, 168.0), Color(1, 1, 1, 0.75 * full))
## 신전: 금빛 기둥이 내려와 물과 기둥을 물들인다
func _temple(c: Canvas, k: float) -> void:
	if c == glow:
		for i in 5:
			var sway := sin(clock * 0.32 + i * 1.9) * 7.0;var lean := 0.24;var x: float = [64.0, 108.0, 156.0, 204.0, 250.0][i] + sway;var beat := 0.75 + 0.25 * sin(clock * 1.1 + i * 2.3)
			c.draw_set_transform_matrix(Transform2D(Vector2([1.0, 0.7, 1.35, 0.8, 1.1][i], 0), Vector2( - lean, 1.45), Vector2(x + 40.0, 58.0)))
			c.draw_texture_rect(sheet("ray"), Rect2(-24, 0, 48, 187.5), false, Color(1.0, 0.80, 0.42, 0.95 * k * beat * lit(i, 5, k * 1.6)))
		c.draw_set_transform_matrix(Transform2D.IDENTITY);return
	if c != front: return
	for i in int(70 * k):      # 물에 내려앉은 금빛
		var beat := clock * (0.7 + 0.5 * noise(i)) + noise(i * 2.0);var j := floorf(beat);var s := beat - j;var p := Vector2(152.0 + noise(i * 1.3 + j) * 118.0, 284.0 + 43.0 * noise(i * 2.6 + j));speck(c, p.x, p.y, 2.0 + 5.0 * noise(i + j), 1.0, Color(1.0, 0.86, 0.45, 0.85 * sin(s * PI)))
	for i in int(38 * k):      # 빛을 타고 내려오는 꽃잎
		var fast := 0.055 + 0.04 * noise(i);var beat := clock * fast + noise(i * 1.7);var j := floorf(beat);var s := beat - j;var p := Vector2(noise(i * 2.2 + j) * 300.0 + sin(s * 11.0 + i) * 11.0 - s * 34.0, 70.0 + s * 256.0)
		stamp(c, "petal", (int(clock * (4.0 + 3.0 * noise(i))) + i) % 6 + (6 if i % 4 == 0 else 0), p, Color(1, 1, 1, minf(1.0, (1.0 - s) * 6.0)))
	for i in int(24 * k): stamp(c, "mote", [2, 1, 3][i % 3] + 8, Vector2(noise(i * 3.1) * 270.0 + sin(clock * 0.5 + i) * 6.0, 320.0 - fposmod(clock * (9.0 + 7.0 * noise(i)) + noise(i) * 240.0, 240.0)), Color(1, 1, 1, 0.5 + 0.5 * sin(clock * 3.0 + i)))
## 균열: 틈이 벌어져 다른 바다의 물고기가 쏟아진다
const MAW := [Vector2(66, 172), Vector2(96, 150), Vector2(128, 134), Vector2(160, 118), Vector2(192, 102)]
func _tear(c: Canvas, k: float) -> void:
	if c == glow:
		for i in MAW.size():
			var beat := 0.6 + 0.4 * sin(clock * 3.1 + i * 1.7);var r := (26.0 + 12.0 * beat) * k
			c.draw_texture_rect(game.environment.glow, Rect2(MAW[i] - Vector2(r * 1.5, r), Vector2(r * 3.0, r * 2.0)), false, Color(0.62, 0.28, 1.0, 0.75 * k * beat));c.draw_texture_rect(game.environment.glow, Rect2(MAW[i] - Vector2(r, r) * 0.45, Vector2(r, r) * 0.9), false, Color(0.55, 1.0, 1.0, 0.65 * k * beat))
		var n := floorf(clock / 0.9)
		if fposmod(clock, 0.9) < 0.22 and k > 0.6: stamp(c, "bolt", int(noise(n) * 2.99) * 3 + int(fposmod(clock, 0.9) / 0.08), MAW[int(noise(n + 4) * 4.99)] - Vector2(33.0, 2.0))
		return
	if c != front: return
	for i in int(11 * k + 0.5):      # 틈에서 튀어나온 물고기가 호를 그리며 바다로 떨어진다
		var span := 1.9 + 0.8 * noise(i);var beat := clock / span + noise(i * 1.7);var j := floorf(beat);var s := beat - j;var from: Vector2 = MAW[int(noise(i * 2.3 + j) * 4.99)];var to := Vector2(140.0 + noise(i * 3.9 + j) * 122.0, 292.0 + 28.0 * noise(i + j))
		var sp := int(noise(i * 5.3 + j) * 59.99);var fly := minf(1.0, s / 0.72);var p := from.lerp(to, fly) - Vector2(0, sin(fly * PI) * 46.0);var way := (to - from) + Vector2(0, - cos(fly * PI) * 46.0 * PI)
		if s < 0.72:
			var used: Rect2i = game.fish_used[sp];var wide := (15.0 + 9.0 * noise(i + j)) * smoothstep(0.0, 0.25, fly);var size := Vector2(wide, wide * used.size.y / used.size.x)
			for q in 4: speck(c, p.x - way.normalized().x * (5 + q * 5), p.y - way.normalized().y * (5 + q * 5), 2.0, 2.0, Color(0.80, 0.55, 1.0, 0.7 - q * 0.16))
			c.draw_set_transform(p, way.angle());c.draw_texture_rect_region(game.fish_tex[sp], Rect2( - size * 0.5, size), Rect2(used), Color(0.82, 0.70, 1.0));c.draw_set_transform(Vector2.ZERO)
		else: splash(c, to.x, to.y, (s - 0.72) * span, 0.34);stamp(c, "ring", int((s - 0.72) / 0.28 * 6.0), to - Vector2(5.25, 4.5), foam())
## 사무실: 불이 나가고 비상등만 돈다. 창밖과 물속의 것들이 빛난다
func _dark(c: Canvas, k: float) -> void:
	if c == glow:
		var on := k * _blink();var turn := clock * 2.1;var x := 165.0 + cos(turn) * 150.0;var face := 0.5 + 0.5 * sin(turn)
		c.draw_texture_rect(game.environment.glow, Rect2(Vector2(x - 95.0, 150.0), Vector2(190, 220)), false, Color(1.0, 0.13, 0.10, on * (0.22 + 0.42 * face)));c.draw_texture_rect(game.environment.glow, Rect2(Vector2(96, 222), Vector2(42, 30)), false, Color(0.2, 1.0, 0.5, 0.75 * on))
		for i in 3:      # 형광등에서 튀는 불꽃
			var beat := clock / (1.9 + noise(i)) + noise(i * 3.0);var j := floorf(beat);var s := (beat - j) * (1.9 + noise(i))
			if s < 0.75:
				var at := Vector2([76.0, 190.0, 262.0][int(noise(i + j) * 2.99)], 172.0);c.draw_texture_rect(game.environment.glow, Rect2(at - Vector2(20, 14), Vector2(40, 28)), false, Color(0.6, 0.85, 1.0, on * maxf(0.0, 0.9 - s * 4.0)))
				for q in 14: var v := Vector2((noise(q + j) - 0.5) * 80.0, -14.0 + 20.0 * noise(q + 7.0 + j));speck(c, at.x + v.x * s, at.y + v.y * s + 120.0 * s * s, 1.0, 1.0 + s * 3.0, Color(1.0, 0.85, 0.5, on * (1.0 - s / 0.75)))
		for i in 26:      # 창밖을 헤엄치는 빛
			var way := clock * (15.0 + 9.0 * noise(i)) + noise(i * 2.0) * 220.0;var p := Vector2(150.0 + fposmod(way, 176.0) - 8.0, 226.0 + 70.0 * noise(i * 3.7) + sin(clock * 1.4 + i) * 5.0)
			through_window(c, "minnow", int(clock * 9.0 + i) % 4 + (i % 3) * 4, p, Color([Color("56ffe0"), Color("7ab8ff"), Color("c99bff")][i % 3], on), false)
		for i in 60:      # 물속에서 켜지는 별들
			var p := Vector2(24.0 + noise(i * 1.9) * 262.0 + sin(clock * 0.4 + i) * 9.0, 448.0 + noise(i * 2.8) * 190.0 + cos(clock * 0.33 + i) * 7.0);var beat := maxf(0.0, sin(clock * (0.8 + noise(i)) + i * 2.0));var ink: Color = [Color("3dffd0"), Color("5aa8ff"), Color("b47cff")][i % 3]
			c.draw_texture_rect(game.environment.glow, Rect2(p - Vector2(7, 7), Vector2(14, 14)), false, Color(ink, on * beat * 0.7));speck(c, p.x, p.y, 1.0, 1.0, Color(ink.lightened(0.6), on * beat))
## 우주: 검은 달이 행성을 가리고 빛테가 타오른다
const PLANET := Vector2(196, 214)
func _eclipse(c: Canvas, k: float) -> void:
	var slide := ease_out(k / 0.7);var full := smoothstep(0.62, 1.0, k)
	if c == back:
		_aurora(c, 1.5 * full)
	elif c == glow:
		if full > 0.0: stamp(c, "corona", int(clock * 4.0), PLANET - Vector2(105, 105), Color(1, 1, 1, full * (0.75 + 0.15 * sin(clock * 2.3))))
		if full > 0.0:
			var r := 118.0 + 4.0 * sin(clock * 1.7);c.draw_texture_rect(game.environment.glow, Rect2(PLANET - Vector2(r, r) * 1.25, Vector2(r, r) * 2.5), false, Color(1.0, 0.72, 0.42, 0.30 * full))
		for i in 80:      # 낮에도 떠오르는 별
			var p := Vector2(noise(i * 1.7) * 300.0, 96.0 + noise(i * 2.9) * 190.0)
			if p.distance_to(PLANET) > 84.0: speck(c, p.x, p.y, 1.0, 1.0, Color(0.9, 0.95, 1.0, full * maxf(0.0, sin(clock * (1.0 + 2.0 * noise(i)) + i))))
	elif c == mid:
		var at := PLANET + Vector2(-210.0 * (1.0 - slide), 30.0 * (1.0 - slide)) - Vector2(78, 78)      # 행성 위로만 보이게, 행성 밖은 하늘색에 묻힌 옅은 그림자다
		c.draw_texture_rect(sheet("moon"), Rect2((at * 4.0).round() * 0.25, Vector2(156, 156)), false, Color(1, 1, 1, smoothstep(0.0, 0.25, k)))
		if full > 0.0: stamp(c, "corona", int(clock * 4.0), PLANET - Vector2(105, 105), Color(1, 1, 1, full))
		stamp(c, "dish", int(Times.phase(hour).to), Vector2(225.0, 268.5))
	elif c == front:
		for i in 3:
			var beat := clock / (1.3 + 0.7 * noise(i)) + noise(i * 2.0);var j := floorf(beat);var s := (beat - j) * (1.3 + 0.7 * noise(i))
			if s < 1.2: stamp(c, "meteor", 1 + (2 if i > 0 else 0), Vector2(120.0 + noise(i + j) * 200.0, 100.0 + noise(i * 3 + j) * 60.0) + Vector2(-0.894, 0.447) * 160.0 * s - Vector2(6.75, 40.5), Color(1, 1, 1, full * clampf(minf(s * 6.0, (1.2 - s) * 3.0), 0.0, 1.0)))
