extends Node2D
var done := false
# 비교용 새 그림 판 4컷: 눈을 뜨면 달밤의 호수(흐릿→선명) → 시선이 발밑까지 쭉 내려감 → 시계 "위치 불명" → 물가에 앉은 연구원 → 등불 켜진 마을 길을 걸어오는 고양이 → 낚싯대를 툭.
# 360x640 도트 화면을 3배(1080x1920)로 키워 그리고 위아래는 검은 영화 띠. 확대 없이 정수 픽셀 이동만 한다.
const W := 360
const H := 640
const T_TILT := 3.3
const T_ARM := 4.6
const T_TXT := 5.3
const T_FADE := 6.3
const T3 := 6.7
const T4 := 8.2        # 오솔길: 고양이만 걸어옴(연구원 없음)
const T5 := 9.9        # 다시 물가: 고양이가 들어와 낚싯대를 떨어뜨림
const CAT_IN := 10.0
const CAT_STOP := 11.55
const DROP := 11.65
const END := 13.2
const DIAL := Vector2(191, 162)
const ARM_POS := Vector2(0, 190)
const BLINK := [[0.0, 0.0], [0.3, 0.0], [0.75, 0.5], [1.0, 0.5], [1.15, 0.0], [1.4, 0.0], [1.9, 0.9], [2.1, 0.9], [2.25, 0.15], [2.45, 0.15], [2.9, 2.4]]
var t := 0.0
var rng := RandomNumberGenerator.new()
var sv: SubViewport
var stage: Node2D
var font: FontFile
var played := {}
var g1: Node2D
var far1: Sprite2D
var wat1: Sprite2D
var legs: Sprite2D
var ring: Node2D
var passing: Sprite2D
var ash: Sprite2D
var far2: Sprite2D
var wat2: Sprite2D
var street: Node2D
var strip: Sprite2D
var halos := []
var wat3: Sprite2D
var front: Sprite2D
var armg: Node2D
var hands: Node2D
var s3: Node2D
var res: Sprite2D
var bga: Node2D
var bgb: Node2D
var shadow: Node2D
var sky: Node2D
var sit: Texture2D
var sit2: Texture2D
var cat: Sprite2D
var stick: Sprite2D
var cat_tex := []
var stick_tex := []
var fx: Node2D
var fade: ColorRect
var snap: Sprite2D
var blur: ColorRect
var snap_t := -1.0
var next_slosh := 3.5
var stick_y := 0.0
var stick_vy := 0.0
var stick_state := 0   # 0 입에 물림, 1 떨어지는 중, 2 바닥

func _ready() -> void:
	rng.seed = 140
	font = load("res://font/neodgm.ttf").duplicate(true)
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	sv = SubViewport.new(); sv.size = Vector2i(W, H); sv.transparent_bg = false
	sv.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(sv)
	var view := Sprite2D.new(); view.texture = sv.get_texture(); view.centered = false
	view.scale = Vector2(3, 3); view.position = Vector2(0, 240); view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(view)
	stage = Node2D.new(); sv.add_child(stage)
	var black := ColorRect.new(); black.color = Color.BLACK; black.size = Vector2(W, H); stage.add_child(black)
	# 1인칭: 하늘·마을(0~300) 아래로 물이 발밑까지 이어진 긴 그림 한 장
	g1 = Node2D.new(); stage.add_child(g1)
	far1 = _spr(g1, "res://art/intro2/cut4/img/far_a.png", "", Vector2.ZERO)
	wat1 = _water(g1, Vector2(0, 300), Vector2(360, 700), 330.0)
	ring = Node2D.new(); ring.position = Vector2(0, TILT); ring.draw.connect(_draw_ring); g1.add_child(ring)
	legs = _spr(g1, "res://art/intro2/cut2/img/legs.png", "res://art/intro2/cut2/legs.gdshader", Vector2(0, TILT))
	(legs.material as ShaderMaterial).set_shader_parameter("height", load("res://art/intro2/cut2/img/legs_h.png")); (legs.material as ShaderMaterial).set_shader_parameter("level", 0.30)
	for q in [["tint", Vector3(0.74, 0.76, 0.94)], ["wet_mul", Vector3(0.42, 0.62, 0.92)], ["wet_add", Vector3(0.02, 0.06, 0.17)]]: (legs.material as ShaderMaterial).set_shader_parameter(q[0], q[1])
	passing = _spr(g1, "res://art/intro2/cut4/img/passing.png", "", Vector2.ZERO)
	armg = Node2D.new(); armg.visible = false; stage.add_child(armg)
	var arm := Sprite2D.new(); arm.texture = load("res://art/intro2/cut2/img/arm.png"); arm.centered = false; arm.position = ARM_POS; arm.modulate = Color(0.74, 0.80, 1.0)
	ash = Sprite2D.new(); ash.texture = arm.texture; ash.centered = false; ash.position = ARM_POS + Vector2(14, 30); ash.modulate = Color(0.0, 0.02, 0.08, 0.42); armg.add_child(ash); armg.add_child(arm)
	hands = Node2D.new(); hands.position = ARM_POS; hands.draw.connect(_draw_dial); armg.add_child(hands)
	# 물가에 앉은 연구원
	s3 = Node2D.new(); s3.visible = false; stage.add_child(s3)
	bga = Node2D.new(); s3.add_child(bga)
	far2 = _spr(bga, "res://art/intro2/cut4/img/far_a.png", "", Vector2.ZERO); wat2 = _water(bga, Vector2(0, 300), Vector2(360, 160), 9999.0)
	_spr(bga, "res://art/intro2/cut4/img/meadow.png", "", Vector2.ZERO); _halo(bga, Vector2(61, 476))
	# 마을 길(옆으로 흐른다)
	bgb = Node2D.new(); s3.add_child(bgb)
	_street()
	shadow = Node2D.new(); shadow.draw.connect(_draw_shadow); s3.add_child(shadow)
	sit = load("res://art/intro2/cut4/img/sit.png"); sit2 = load("res://art/intro2/cut4/img/sit2.png")
	res = Sprite2D.new(); res.texture = sit; res.centered = false; res.position = Vector2(92, 458); s3.add_child(res)
	for i in 9: cat_tex.append(load("res://art/intro2/cut4/img/cat_%d.png" % i)); stick_tex.append(load("res://art/intro2/cut4/img/stick_%d.png" % i))
	cat = Sprite2D.new(); cat.texture = cat_tex[0]; cat.centered = false; cat.flip_h = true; cat.visible = false; s3.add_child(cat)
	stick = Sprite2D.new(); stick.texture = stick_tex[0]; stick.centered = false; stick.flip_h = true; stick.visible = false; s3.add_child(stick)
	front = _spr(s3, "res://art/intro2/cut4/img/front.png", "", Vector2(0, 490))
	sky = Node2D.new(); sky.draw.connect(_draw_sky); stage.add_child(sky)
	fx = Node2D.new(); fx.draw.connect(_draw_fx); stage.add_child(fx)
	blur = ColorRect.new(); blur.size = Vector2(W, H); var bm := ShaderMaterial.new(); bm.shader = load("res://art/intro2/cut4/mosaic.gdshader"); blur.material = bm; stage.add_child(blur); stage.move_child(blur, fx.get_index())
	snap = Sprite2D.new(); snap.centered = false; snap.visible = false
	var dm := ShaderMaterial.new(); dm.shader = load("res://art/intro2/cut4/dither.gdshader"); snap.material = dm; stage.add_child(snap)
	fade = ColorRect.new(); fade.size = Vector2(W, H); fade.color = Color(0, 0, 0, 1); stage.add_child(fade)
	var a := _play("res://art/intro/cut4/snd/water.ogg", -17.0); a.stream.loop = true
	var nt := _play("res://art/intro/cut4/snd/night.ogg", -13.0); nt.stream.loop = true   # 귀뚜라미·개구리 밤 물가

const TILT := 360.0
const LAMPS := [29.0, 229.0, 317.0, 493.0]
const SMOKE := [Vector2(55, 333), Vector2(448, 330)]
func _water(par: Node, at: Vector2, sz: Vector2, shallow: float) -> Sprite2D:
	var im := Image.create(1, 1, false, Image.FORMAT_RGBA8); im.fill(Color.WHITE)
	var s := Sprite2D.new(); s.texture = ImageTexture.create_from_image(im); s.centered = false; s.scale = sz; s.position = at
	var m := ShaderMaterial.new(); m.shader = load("res://art/intro2/cut4/water.gdshader"); s.material = m
	m.set_shader_parameter("back", load("res://art/intro2/cut4/img/far_a.png")); m.set_shader_parameter("ground", load("res://art/intro2/cut4/img/bottom.png"))
	m.set_shader_parameter("size", sz); m.set_shader_parameter("shallow", shallow); par.add_child(s); return s

func _halo(par: Node, at: Vector2) -> void:
	var h := Sprite2D.new(); h.texture = load("res://art/intro2/cut4/img/halo.png"); h.position = at
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; h.material = m; par.add_child(h); halos.append(h)

func _street() -> void:
	_spr(bgb, "res://art/intro2/cut4/img/far_a.png", "", Vector2.ZERO); wat3 = _water(bgb, Vector2(0, 300), Vector2(360, 190), 9999.0)
	strip = _spr(bgb, "res://art/intro2/cut4/img/street.png", "", Vector2.ZERO)
	for x in LAMPS: _halo(strip, Vector2(x + 1, 448))

func _spr(par: Node, path: String, shader: String, pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new(); s.texture = load(path); s.centered = false; s.position = pos
	if shader != "":
		var m := ShaderMaterial.new(); m.shader = load(shader); s.material = m
	par.add_child(s); return s

func _play(path: String, db: float, pitch := 1.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new(); p.stream = load(path); p.volume_db = db; p.pitch_scale = pitch; add_child(p); p.play()
	p.finished.connect(p.queue_free)
	return p

func _once(key: String, path: String, db: float, pitch := 1.0) -> void:
	if played.has(key): return
	played[key] = true
	_play(path, db, pitch)

func _openness() -> float:
	for i in BLINK.size() - 1:
		var a: Array = BLINK[i]; var b: Array = BLINK[i + 1]
		if t >= a[0] and t < b[0]:
			var k: float = (t - a[0]) / (b[0] - a[0])
			return lerpf(a[1], b[1], k * k * (3.0 - 2.0 * k))
	return 2.4

func _process(delta: float) -> void:
	for T in [T4, T5]:   # 장면이 바뀌기 직전 화면을 찍어 두고 디더로 지움
		if t < T and t + delta >= T:
			snap.texture = ImageTexture.create_from_image(sv.get_texture().get_image()); snap_t = T
	t += delta
	snap.visible = snap_t > 0.0 and t - snap_t < 0.45
	if snap.visible: (snap.material as ShaderMaterial).set_shader_parameter("k", (t - snap_t) / 0.4)
	_scene(delta)
	_audio()
	fx.queue_redraw(); hands.queue_redraw(); sky.queue_redraw(); shadow.queue_redraw()
	for s in [wat1, wat2, wat3, legs]: (s.material as ShaderMaterial).set_shader_parameter("tm", t)
	ring.queue_redraw()
	for i in halos.size(): halos[i].modulate.a = 0.86 + 0.10 * sin(t * 5.3 + i * 2.1) + 0.04 * sin(t * 17.0 + i)
	if t >= END + 0.2: done = true

func _scene(delta: float) -> void:
	g1.visible = t < T3; armg.visible = t >= T_ARM and t < T3; s3.visible = t >= T3
	# 눈이 초점을 잡기 전에는 큰 도트로 뭉개져 보인다
	var blk := 1.0
	for q in [[2.5, 2.0], [2.35, 4.0], [1.9, 8.0], [1.2, 14.0]]:
		if t < q[0]: blk = q[1]
	blur.visible = blk > 1.0; (blur.material as ShaderMaterial).set_shader_parameter("block", blk)
	# 시선이 달에서 발밑까지 끊기지 않고 내려간다(정수 픽셀 이동)
	var kt := smoothstep(0.0, 1.0, clampf((t - T_TILT) / 1.25, 0, 1))
	g1.position = Vector2(0, -roundf(TILT * kt))
	# 팔이 쑥 들어옴
	var ka := clampf((t - T_ARM) / 0.5, 0, 1)
	armg.position = Vector2(roundf(330.0 * pow(1.0 - ka, 3.0)), 0)
	ash.visible = ka > 0.0
	# 3샷: 연구원 숨쉬기, 고양이
	bga.visible = t < T4 or t >= T5; bgb.visible = t >= T4 and t < T5
	res.visible = bga.visible; front.visible = bgb.visible
	var walk := 85.0 * (t - T4)      # 고양이가 왼쪽으로 걸으니 길은 오른쪽으로 흐른다
	strip.position.x = roundf(-178.0 + walk); front.position.x = roundf(-330.0 + walk * 1.7)
	res.modulate = Color(0.86, 0.90, 1.0)
	if t >= T3:
		res.texture = sit2 if t >= CAT_STOP - 0.4 else sit
		res.position = Vector2(92, 458 + (1 if fmod(t, 1.8) < 0.9 else 0))
		cat.visible = bgb.visible or t >= CAT_IN
		if bgb.visible:   # 오솔길을 가로질러 걸어옴
			var fr2 := int((t - T4) * 9.0) % 9
			cat.texture = cat_tex[fr2]; cat.position = Vector2(roundf(150.0 - 14.0 * (t - T4)), 474)
			var warm := 0.0
			for lx in LAMPS: warm = maxf(warm, 1.0 - absf(lx + strip.position.x - cat.position.x - 42.0) / 78.0)
			cat.modulate = Color(0.60, 0.68, 0.94).lerp(Color(1.0, 0.90, 0.76), clampf(warm * 1.4, 0, 1)); stick.modulate = cat.modulate
			stick.visible = true; stick.texture = stick_tex[fr2]; stick.position = cat.position
		var ct := t - CAT_IN
		if bga.visible: cat.modulate = Color(0.88, 0.92, 1.0); stick.modulate = cat.modulate
		if t >= CAT_IN:
			var walking := t < CAT_STOP
			var x := 372.0 - 85.0 * ct
			if not walking: x = 372.0 - 85.0 * (CAT_STOP - CAT_IN)
			var fr := int(ct * 9.0) % 9 if walking else 0
			var nod := 2 if (t >= DROP and t < DROP + 0.15) else 0
			cat.texture = cat_tex[fr]; cat.position = Vector2(roundf(x), 499 + nod)
			if stick_state == 0:
				stick.visible = true; stick.texture = stick_tex[fr]; stick.position = cat.position
				if t >= DROP: stick_state = 1; stick_y = cat.position.y; stick_vy = -60.0
			elif stick_state == 1:
				stick_vy += 900.0 * delta; stick_y += stick_vy * delta
				if stick_y >= 520.0:
					stick_y = 520.0
					if absf(stick_vy) > 80.0: stick_vy = -stick_vy * 0.3
					else: stick_state = 2
				stick.position = Vector2(cat.position.x, roundf(stick_y))
			else:
				stick.position = Vector2(cat.position.x, 520)
	var fa := 0.0
	if t < 0.2: fa = 1.0 - t / 0.2
	if t >= T3 - 0.2 and t < T3: fa = clampf((t - (T3 - 0.2)) / 0.2, 0, 1) * 0.9
	if t >= T3 and t < T3 + 0.2: fa = (1.0 - (t - T3) / 0.2) * 0.9
	if t >= END - 0.5: fa = clampf((t - (END - 0.5)) / 0.5, 0, 1)
	var navy := Color(0.03, 0.05, 0.12)
	fade.color = Color(0.02, 0.08, 0.18, fa) if t < 0.3 else Color(navy.r, navy.g, navy.b, fa)   # 검정 대신 어두운 색조

func _audio() -> void:
	for tt in [0.55, 1.65, 2.5]: if t >= tt: _once("h%f" % tt, "res://art/intro/cut4/snd/heart.ogg", -8.0)
	if t >= T_TILT and t < T_FADE and t >= next_slosh:
		next_slosh = t + rng.randf_range(0.45, 0.8)
		_play("res://art/intro/cut4/snd/slosh%d.ogg" % rng.randi_range(1, 4), -15.0, rng.randf_range(0.9, 1.15))
	if t >= T_TXT: _once("alert", "res://art/intro/cut4/snd/alert.ogg", -8.0)
	if t >= DROP: _once("drop", "res://art/intro/cut4/snd/drop.ogg", -4.0)

func _px(c: Vector2, col: Color) -> void:
	fx.draw_rect(Rect2(floorf(c.x), floorf(c.y), 1, 1), col)

func _draw_fx() -> void:
	# 눈꺼풀: 눈 모양으로 열렸다 닫힘
	if t < 2.95:
		var o := _openness()
		for x in W:
			var dx := absf(x + 0.5 - 180.0)
			var hh := o * 340.0 * maxf(0.0, 1.0 - pow(dx / (190.0 + 60.0 * o), 2.0))
			var yt := int(roundf(320.0 - hh)); var yb := int(roundf(320.0 + hh))
			if yt > 0: fx.draw_rect(Rect2(x, 0, 1, yt), Color.BLACK)
			if yb < H: fx.draw_rect(Rect2(x, yb, 1, H - yb), Color.BLACK)
	# 젖은 연구원에서 떨어지는 물방울
	if t >= T3 + 0.3 and t < END and (t < T4 or t >= T5):
		var r := RandomNumberGenerator.new()
		for i in 5:
			r.seed = 40 + i
			var ph := fmod(t * 1.1 + r.randf(), 1.0)
			var x := 118.0 + r.randf() * 70.0; var y0 := 498.0 + r.randf() * 30.0
			fx.draw_rect(Rect2(floorf(x), floorf(y0 + ph * ph * 60.0), 1, 2), Color(0.7, 0.9, 1.0, 1.0 - ph))

func _draw_dial() -> void:
	if t < T_TXT: return
	var c := DIAL
	var dark := Color(0.05, 0.06, 0.07)
	for y in range(-20, 21):
		var hw := int(sqrt(maxf(0.0, 400.0 - y * y)))
		hands.draw_rect(Rect2(c.x - hw, c.y + y, hw * 2, 1), dark)
	var blink_on := fmod(t - T_TXT, 0.7) < 0.5 or t - T_TXT < 0.2
	if blink_on:
		var col := Color(1.0, 0.55, 0.2)
		hands.draw_string(font, Vector2(c.x - 16, c.y - 4), "위치", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)
		hands.draw_string(font, Vector2(c.x - 16, c.y + 13), "불명", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)

## 굴뚝 연기와 반딧불이
func _draw_sky() -> void:
	if not s3.visible: return
	var r := RandomNumberGenerator.new()
	if bgb.visible:
		for c in SMOKE:
			for i in 9:
				var ph := fposmod(t * 0.22 + i / 9.0, 1.0); var p := Vector2(c.x + strip.position.x + sin(ph * 5.0 + i) * 3.0 + ph * 16.0, c.y - ph * 62.0)
				_blob(sky, p, int(2.0 + ph * 5.0), Color(0.52, 0.60, 0.86, 0.34 * (1.0 - ph)))
		return
	for i in 16:
		r.seed = 810 + i
		var c := Vector2(r.randf_range(14, 346), r.randf_range(452, 610))
		var p := (c + Vector2(sin(t * r.randf_range(0.4, 0.9) + i) * 13.0, cos(t * r.randf_range(0.5, 1.1) + i * 2.0) * 8.0)).floor()
		var a := clampf(sin(t * r.randf_range(1.6, 2.8) + i * 1.7) * 1.4, 0, 1)
		if a <= 0.05: continue
		sky.draw_rect(Rect2(p.x - 1, p.y, 3, 1), Color(0.55, 0.85, 0.30, a * 0.45)); sky.draw_rect(Rect2(p.x, p.y - 1, 1, 3), Color(0.55, 0.85, 0.30, a * 0.45)); sky.draw_rect(Rect2(p, Vector2.ONE), Color(0.95, 1.0, 0.62, a))

func _blob(cv: CanvasItem, p: Vector2, z: int, col: Color) -> void:
	for y in range(-z, z + 1):
		var hw := int(sqrt(float(z * z + z - y * y)))
		cv.draw_rect(Rect2(floorf(p.x) - hw, floorf(p.y) + y, hw * 2 + 1, 1), col)

## 발밑 그림자
func _draw_shadow() -> void:
	var dark := Color(0, 0.02, 0.06, 0.4)
	if res.visible:      # 젖은 몸에서 흐른 물로 어두워진 풀밭
		_oval(Vector2(160, 574), 52, 7, Color(0.02, 0.07, 0.14, 0.42)); _oval(Vector2(150, 577), 38, 6, Color(0.02, 0.07, 0.14, 0.34)); _oval(Vector2(163, 572), 42, 4, dark)
		for i in 7:
			var gx := 118 + i * 13 + (i * 7) % 5; var gy := 575 + (i * 5) % 6
			if fmod(t * 1.3 + i * 0.37, 1.0) < 0.55: shadow.draw_rect(Rect2(gx, gy, 3 + i % 3, 1), Color(0.55, 0.72, 0.98, 0.55))
	if cat.visible: _oval(cat.position + Vector2(44, 77), 25, 4, dark)

func _oval(c: Vector2, rx: int, ry: int, col: Color) -> void:
	for y in range(-ry, ry + 1):
		var hw := int(rx * sqrt(1.0 - float(y * y) / float(ry * ry + 1)))
		shadow.draw_rect(Rect2(c.x - hw, c.y + y, hw * 2, 1), col)

## 다리 둘레에 퍼지는 물결
func _draw_ring() -> void:
	for c in [Vector2(134, 458), Vector2(231, 474)]:
		for k in 4:
			var ph := fposmod(t * 0.42 + k / 4.0, 1.0); var r := 30.0 + ph * 58.0
			var col := Color(0.80, 0.92, 1.0, 0.95 * (1.0 - ph)); var n := int(r * 4.6)
			for q in n:
				var a := TAU * q / n
				if sin(a * 4.0 + k * 1.9 + t * 0.9) < -0.30: continue
				ring.draw_rect(Rect2(floorf(c.x + cos(a) * r), floorf(c.y + sin(a) * r * 0.66), 1, 1), col)
