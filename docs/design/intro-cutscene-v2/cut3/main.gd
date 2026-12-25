extends Node2D
# 비교용 새 그림 판. 순서·시간·소리는 원래 3컷과 같고, 바닥이 실제로 조각나 떨어지고 물·소용돌이는 셰이더로 움직인다.
var done := false
# 컷신 3컷: 바닥이 깨져 수면이 되고(차원이 열림) → 소용돌이 속으로 → 낚시월드 저수지 위로 떨어져 첨벙, 암전.
# 360x640 도트 화면을 3배(1080x1920)로 키워 그리고 위아래는 검은 영화 띠. 확대 없이 정수 픽셀 이동만 한다.
const W := 360
const H := 640
const T_A2 := 1.9      # 부츠 가라앉는 수면
const T_B := 3.5       # 소용돌이
const T_C := 5.3       # 저수지 낙하
const T_SPLASH := 7.4
const END := 8.3
const CB := Vector2(180, 308)    # 소용돌이 중심
const CM := Vector2(184, 322)    # 저수지 달 반사 중심(첨벙 지점)
var t := 0.0
var rng := RandomNumberGenerator.new()
var sv: SubViewport
var stage: Node2D
var played := {}
var a1: Node2D          # 깨지는 바닥 + 빛나는 물 + 다리(1·2번째 장면이 같이 쓴다)
var abyss: Sprite2D
var floor_n: Node2D
var floor_tex: Texture2D
var shards := []
var legs: Sprite2D
var veil: Sprite2D
var foam: Node2D
var sb: Node2D
var vort: Sprite2D
var chips: Node2D
var sc: Sprite2D
var warp: ColorRect
var cloud: Sprite2D
var fall: Sprite2D
var falls := []
var fall_tex := []
var ghosts := []
var wsh: Node2D
var hist := []
var splash: Sprite2D
var splash_tex := []
const FALL_SZ := [112, 96, 82, 70, 58, 48, 40, 34]
var fx: Node2D
var flash: ColorRect
var fade: ColorRect
var next_slosh := 0.5
var ring_t := -1.0

func _ready() -> void:
	rng.seed = 139
	sv = SubViewport.new(); sv.size = Vector2i(W, H); sv.transparent_bg = false
	sv.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(sv)
	var view := Sprite2D.new(); view.texture = sv.get_texture(); view.centered = false
	view.scale = Vector2(3, 3); view.position = Vector2(0, 240); view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(view)
	stage = Node2D.new(); sv.add_child(stage)
	var black := ColorRect.new(); black.color = Color.BLACK; black.size = Vector2(W, H); stage.add_child(black)
	# 1·2장면
	a1 = Node2D.new(); stage.add_child(a1)
	abyss = _shaded("abyss"); a1.add_child(abyss)
	floor_n = Node2D.new(); floor_n.draw.connect(_draw_floor); a1.add_child(floor_n)
	floor_tex = load("res://art/intro2/cut2/img/floor.png")
	var data: Array = JSON.parse_string(FileAccess.get_file_as_string("res://art/intro2/cut3/img/shards.json"))
	for d in data:
		var pts := PackedVector2Array(); var c := Vector2.ZERO
		for p in d: pts.append(Vector2(p[0], p[1])); c += Vector2(p[0], p[1])
		c /= pts.size()
		var uv := PackedVector2Array(); var loc := PackedVector2Array()
		for p in pts: uv.append(Vector2(clampf(p.x / W, 0, 1), clampf(p.y / H, 0, 1))); loc.append(p - c)
		var far := c.distance_to(Vector2(182, 420))
		shards.append({"c": c, "p": loc, "uv": uv, "t": 0.36 + far / 430.0 * 1.15 + rng.randf() * 0.28, "spin": rng.randf_range(-2.4, 2.4), "v": rng.randf_range(0.8, 1.25)})
	shards.sort_custom(func(x, y): return x.t > y.t)
	veil = _shaded("veil"); a1.add_child(veil)
	legs = Sprite2D.new(); legs.texture = load("res://art/intro2/cut2/img/legs.png"); legs.centered = false
	var ml := ShaderMaterial.new(); ml.shader = load("res://art/intro2/cut2/legs.gdshader"); ml.set_shader_parameter("height", load("res://art/intro2/cut2/img/legs_h.png")); legs.material = ml; a1.add_child(legs)
	foam = Node2D.new(); foam.draw.connect(_draw_foam); a1.add_child(foam)
	# 3장면: 소용돌이와 빨려 드는 타일 조각
	sb = Node2D.new(); stage.add_child(sb); vort = _shaded("vortex"); sb.add_child(vort)
	chips = Node2D.new(); chips.draw.connect(_draw_chips); sb.add_child(chips)
	# 4장면: 하늘에서 본 저수지
	sc = Sprite2D.new(); sc.texture = load("res://art/intro2/cut3/img/lake.png"); sc.centered = false; stage.add_child(sc)
	var mk := ShaderMaterial.new(); mk.shader = load("res://art/intro2/cut3/lake.gdshader"); sc.material = mk
	# 차원이 뒤틀리는 줄무늬(화면 전체)
	warp = ColorRect.new(); warp.size = Vector2(W, H)
	var mw := ShaderMaterial.new(); mw.shader = load("res://art/intro2/cut3/warp.gdshader"); warp.material = mw
	for i in 8: falls.append(load("res://art/intro2/cut3/img/fa%d.png" % i))
	for p in 8:   # 멀어질수록 작아지도록 크기별 도트 그림을 미리 만든다(가장 가까운 점 방식, 보간 없음)
		var row := []
		for sz in FALL_SZ:
			var im: Image = (falls[p] as Texture2D).get_image(); im.resize(sz, sz, Image.INTERPOLATE_NEAREST)
			row.append(ImageTexture.create_from_image(im))
		fall_tex.append(row)
	wsh = Node2D.new(); wsh.draw.connect(_draw_wsh); stage.add_child(wsh)
	cloud = Sprite2D.new(); cloud.texture = load("res://art/intro2/cut3/img/clouds.png"); cloud.centered = false; stage.add_child(cloud)
	for g in 2:   # 잔상
		var gs := Sprite2D.new(); gs.centered = false; gs.visible = false; gs.modulate = Color(0.7, 0.85, 1.0, 0.28 - g * 0.12); stage.add_child(gs); ghosts.append(gs)
	fall = Sprite2D.new(); fall.texture = falls[0]; fall.centered = false; fall.visible = false; stage.add_child(fall)
	for i in 3: splash_tex.append(load("res://art/intro2/cut3/img/sp%d.png" % i))
	splash = Sprite2D.new(); splash.centered = false; splash.visible = false; stage.add_child(splash)
	fx = Node2D.new(); fx.draw.connect(_draw_fx); stage.add_child(fx)
	stage.add_child(warp)
	flash = ColorRect.new(); flash.size = Vector2(W, H); flash.color = Color(1, 1, 1, 0); stage.add_child(flash)
	fade = ColorRect.new(); fade.size = Vector2(W, H); fade.color = Color(0, 0, 0, 1); stage.add_child(fade)
	var h := _play("res://art/intro/cut3/snd/hum.ogg", -26.0, 1.0); h.stream.loop = true

func _shaded(name_: String) -> Sprite2D:
	var im := Image.create(1, 1, false, Image.FORMAT_RGBA8); im.fill(Color.WHITE)
	var s := Sprite2D.new(); s.texture = ImageTexture.create_from_image(im); s.centered = false; s.scale = Vector2(W + 8, H + 8); s.offset = Vector2(-4.0 / (W + 8), -4.0 / (H + 8))
	var m := ShaderMaterial.new(); m.shader = load("res://art/intro2/cut3/%s.gdshader" % name_); s.material = m
	return s

func _play(path: String, db: float, pitch := 1.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new(); p.stream = load(path); p.volume_db = db; p.pitch_scale = pitch; add_child(p); p.play()
	p.finished.connect(p.queue_free)
	return p

func _once(key: String, path: String, db: float, pitch := 1.0) -> void:
	if played.has(key): return
	played[key] = true
	_play(path, db, pitch)

func _process(delta: float) -> void:
	t += delta
	_scene()
	_audio()
	fx.queue_redraw(); wsh.queue_redraw()
	if t >= END + 0.2: done = true

func _sh(n: CanvasItem, key: String, v) -> void: (n.material as ShaderMaterial).set_shader_parameter(key, v)

func _scene() -> void:
	a1.visible = t < T_B; sb.visible = t >= T_B and t < T_C; sc.visible = t >= T_C
	var sh := 0
	var glitch := 0.0
	var amp := 0.0
	if t < T_B:
		# 처음엔 부츠 둘레만 빛나는 물, 뒤로 갈수록 깊고 어두운 차원
		_sh(abyss, "tm", t); _sh(abyss, "deep", smoothstep(T_A2 - 0.5, T_A2 + 0.5, t))
		var gone := smoothstep(0.34, 0.95, t)      # 바닥이 깨지며 고여 있던 물이 빠져나간다
		veil.visible = gone < 1.0; _sh(veil, "tm", t); _sh(veil, "fade", 1.0 - gone)
		var lv := 0.62 * (1.0 - smoothstep(0.36, 0.86, t)) + 0.32 * smoothstep(0.86, T_A2, t) + 0.52 * smoothstep(T_A2, T_B, t)
		_sh(legs, "level", lv); _sh(legs, "tm", t)
		legs.position.y = roundf(16.0 * smoothstep(T_A2, T_B, t))
		glitch = maxf(clampf((t - 1.4) / 0.5, 0, 1) * 0.16 * float(t < T_A2), clampf((t - (T_B - 0.7)) / 0.6, 0, 1) * 0.2)
		amp = 1.0 if t > 1.1 else 0.0
		if t > 0.35 and t < 0.65: sh = 3
		elif t > 1.1: sh = 1
	elif t < T_C:
		_sh(vort, "tm", t - T_B); chips.queue_redraw()
	else:
		_sh(sc, "tm", t); _sh(sc, "hit", t - T_SPLASH)
		sh = 0 if t < T_SPLASH else (3 if t < T_SPLASH + 0.25 else 0)
	cloud.visible = t >= T_C; cloud.position = Vector2(-40.0 - roundf((t - T_C) * 9.0), -40.0 + roundf((t - T_C) * 4.0))
	warp.visible = amp > 0.0 or glitch > 0.0
	_sh(warp, "amp", amp); _sh(warp, "glitch", glitch); _sh(warp, "tm", t); _sh(warp, "seed", floorf(t * 18.0))
	floor_n.queue_redraw(); foam.queue_redraw()
	var off := Vector2.ZERO
	if sh > 0: off = Vector2(rng.randi_range(-sh, sh), rng.randi_range(-sh, sh))
	for n in [a1, sb, sc]: n.position = off
	# 떨어지는 연구원
	fall.visible = t >= T_C + 0.1 and t < T_SPLASH
	if fall.visible:
		var k := clampf((t - (T_C + 0.1)) / (T_SPLASH - T_C - 0.1), 0, 1)
		var si := mini(int(pow(k, 0.8) * FALL_SZ.size()), FALL_SZ.size() - 1)
		var sz: int = FALL_SZ[si]
		fall.texture = fall_tex[int(t * 10.0) % 8][si]
		# 바로 위에서 내려다보는 시점: 거의 제자리에서 작아지며 반사된 달 쪽으로 빨려 듦
		fall.position = Vector2(CM.x - sz / 2, roundf(lerpf(CM.y - 110.0, CM.y, pow(k, 0.9)) - sz / 2))
		hist.push_front([fall.texture, fall.position])
		if hist.size() > 7: hist.pop_back()
	for g in 2:
		var gs: Sprite2D = ghosts[g]
		var idx := 3 + g * 3
		gs.visible = fall.visible and hist.size() > idx
		if gs.visible: gs.texture = hist[idx][0]; gs.position = hist[idx][1]
	# 물보라(그림 3장 순서대로)
	var st := t - T_SPLASH
	splash.visible = st >= 0.0 and st < 0.75
	if splash.visible:
		splash.texture = splash_tex[0 if st < 0.12 else (1 if st < 0.32 else 2)]
		splash.position = CM - Vector2(80, 80)
		splash.modulate.a = 1.0 if st < 0.4 else 1.0 - (st - 0.4) / 0.35
	# 흰빛: 장면 전환 직전 번쩍 올라갔다 사라짐
	var f := 0.0
	for T in [T_A2, T_B, T_C]:
		var pre := 0.5 if T == T_B else 0.3
		if t < T and t > T - pre: f = maxf(f, (t - (T - pre)) / pre)
		elif t >= T and t < T + 0.35: f = maxf(f, 1.0 - (t - T) / 0.35)
	if t >= T_SPLASH and t < T_SPLASH + 0.15: f = maxf(f, 0.6 * (1.0 - (t - T_SPLASH) / 0.15))
	var tint := Color(0.55, 0.9, 1.0)
	if t >= T_A2 - 0.6 and t < T_B + 0.4: tint = Color(0.7, 0.6, 1.0)
	if t >= T_C - 0.4: tint = Color(0.6, 0.8, 1.0)
	flash.color = Color(tint.r, tint.g, tint.b, f * 0.5)   # 흰 번쩍 대신 장면 빛 색으로 반만
	var fa := 1.0 - clampf(t / 0.4, 0, 1)
	if t > T_SPLASH + 0.2: fa = clampf((t - T_SPLASH - 0.2) / 0.6, 0, 1)
	fade.color = Color(0.02, 0.08, 0.18, fa) if t > 1.0 else Color(0, 0, 0, fa)   # 끝은 짙은 물빛 파랑으로

func _audio() -> void:
	if t >= 0.35: _once("crack", "res://art/intro/cut3/snd/crack.ogg", -6.0)
	if t >= T_A2 - 0.8: _once("sweep", "res://art/intro/cut3/snd/sweep.ogg", -4.0)
	if t >= T_B: _once("vortex", "res://art/intro/cut3/snd/vortex.ogg", -4.0)
	if t >= T_C: _once("rush", "res://art/intro/cut3/snd/rush.ogg", -4.0)
	if t >= T_SPLASH: _once("splash", "res://art/intro/cut3/snd/splash.ogg", 0.0)
	if t >= 0.6 and t < T_B and t >= next_slosh:
		next_slosh = t + rng.randf_range(0.28, 0.5)
		_play("res://art/intro/cut3/snd/slosh%d.ogg" % rng.randi_range(1, 4), -9.0, rng.randf_range(0.9, 1.15))

func _px(c: Vector2, col: Color) -> void:
	fx.draw_rect(Rect2(floorf(c.x), floorf(c.y), 1, 1), col)

func _line(a: Vector2, b: Vector2, col: Color) -> void:
	var x0 := int(a.x); var y0 := int(a.y); var x1 := int(b.x); var y1 := int(b.y)
	var dx := absi(x1 - x0); var dy := -absi(y1 - y0); var sx := 1 if x0 < x1 else -1; var sy := 1 if y0 < y1 else -1
	var e := dx + dy
	for i in 600:
		fx.draw_rect(Rect2(x0, y0, 1, 1), col)
		if x0 == x1 and y0 == y1: break
		var e2 := 2 * e
		if e2 >= dy: e += dy; x0 += sx
		if e2 <= dx: e += dx; y0 += sy

func _circle(c: Vector2, r: int, col: Color) -> void:
	var x := r; var y := 0; var d := 1 - r
	while x >= y:
		for p in [Vector2(x, y), Vector2(y, x), Vector2(-y, x), Vector2(-x, y), Vector2(-x, -y), Vector2(-y, -x), Vector2(y, -x), Vector2(x, -y)]:
			_px(c + p, col)
		y += 1
		if d < 0: d += 2 * y + 1
		else: x -= 1; d += 2 * (y - x) + 1

func _draw_fx() -> void:
	var r := RandomNumberGenerator.new()
	# 소용돌이: 중심으로 빨려 드는 빛줄기
	if t >= T_B and t < T_C:
		for i in 26:
			r.seed = 900 + i
			var ang := r.randf() * TAU + (t - T_B) * 0.3
			var ph := fmod((t - T_B) * r.randf_range(0.45, 0.8) + r.randf(), 1.0)
			var p := ph * ph
			var d0 := 26.0 + (1.0 - p) * 360.0; var d1 := d0 + 24.0 + (1.0 - p) * 90.0
			var dir := Vector2(cos(ang), sin(ang) * 1.5)
			var col := Color(0.92, 1.0, 1.0, 0.30 + 0.45 * (1.0 - p))
			_line(CB + dir * d0, CB + dir * d1, col)
			if i % 3 == 0: _line(CB + dir * d0 + Vector2(1, 0), CB + dir * d1 + Vector2(1, 0), col)
		for j in 3:
			var q := fmod((t - T_B) * 0.7 + j / 3.0, 1.0)
			_circle(CB, int(8.0 + q * 70.0), Color(1, 0.95, 0.8, 0.7 * (1.0 - q)))
	# 저수지 낙하: 바람줄
	if t >= T_C + 0.2 and t < T_SPLASH:
		var k := (t - T_C) / (T_SPLASH - T_C)
		for i in 6:
			r.seed = 1300 + i
			var x := r.randf_range(0, W); var sp := r.randf_range(600, 1100) * (0.5 + k)
			var y := fmod(r.randf() * 700.0 - t * sp + 1400.0, 700.0) - 30.0
			_line(Vector2(x, y), Vector2(x, y + 10 + 36 * k), Color(0.85, 0.95, 1.0, 0.15 + 0.2 * k))
	# 첨벙: 번지는 물결 고리와 튀는 물방울
	if t >= T_SPLASH:
		var s := t - T_SPLASH
		for j in 4:
			var rr := s * 120.0 - j * 14.0
			if rr > 2.0 and rr < 160.0: _circle(CM, int(rr), Color(0.8, 0.95, 1.0, clampf(1.0 - rr / 150.0, 0.0, 1.0)))
		for i in 24:
			r.seed = 1700 + i
			var ang := r.randf_range(-PI * 0.95, -PI * 0.05); var v := r.randf_range(70, 190)
			var p := CM + Vector2(cos(ang) * v * s, sin(ang) * v * s + 260.0 * s * s)
			if s < 0.9: fx.draw_rect(Rect2(floorf(p.x), floorf(p.y), 2, 2), Color(0.9, 1, 1, 1.0 - s))

func _draw_wsh() -> void:
	# 수면에 비친 그림자: 떨어질수록 진하고 커짐
	if t >= T_SPLASH and t < T_SPLASH + 0.75:      # 물보라 밑의 어두운 물
		var q := t - T_SPLASH; var rr := 30.0 + 62.0 * minf(q * 3.0, 1.0)
		for yy in range(-int(rr), int(rr) + 1): wsh.draw_rect(Rect2(CM.x - int(sqrt(maxf(rr * rr - yy * yy, 0.0))), CM.y + yy, 2 * int(sqrt(maxf(rr * rr - yy * yy, 0.0))), 1), Color(0.03, 0.08, 0.24, 0.62 * (1.0 - q / 0.75)))
	if t >= T_C + 0.1 and t < T_SPLASH:
		var kk := clampf((t - (T_C + 0.1)) / (T_SPLASH - T_C - 0.1), 0, 1)
		var rx := int(4 + 12 * kk); var ry := int(2 + 6 * kk)
		for yy in range(-ry, ry + 1):
			var hw := int(rx * sqrt(1.0 - float(yy * yy) / float(ry * ry + 1)))
			wsh.draw_rect(Rect2(CM.x - hw, CM.y + 6 + yy, hw * 2, 1), Color(0, 0.02, 0.08, 0.15 + 0.35 * kk))

## 깨진 타일 바닥: 부츠 둘레부터 조각이 툭 꺼져 아래로 떨어지며 작아지고 어두워진다
func _draw_floor() -> void:
	if t >= T_B: return
	var vp := Vector2(182, 430)
	for s in shards:
		var dt: float = t - s.t
		var c: Vector2 = s.c
		if dt < 0.0:
			floor_n.draw_polygon(_move(s.p, c, 0.0, 1.0), [Color(0.27, 0.64, 0.76).lerp(Color(0.72, 0.91, 0.95), smoothstep(0.34, 1.0, t))], s.uv, floor_tex)
			# 떨어지기 직전, 금 사이로 빛이 샌다
			if dt > -0.45 and t > 0.33:
				var pl := _move(s.p, c, 0.0, 1.0); pl.append(pl[0]); floor_n.draw_polyline(pl, Color(0.35, 0.95, 1.0, 0.95) if dt > -0.2 else Color(0.10, 0.28, 0.42, 0.9), 1.0)
			continue
		var k: float = dt * s.v
		var sc_ := 1.0 / (1.0 + 2.2 * k * k + 0.5 * k)
		if sc_ < 0.09 or k > 2.2: continue
		var at := vp + (c - vp) * lerpf(1.0, sc_, 0.85) + Vector2(0, 4.0 * minf(k * 6.0, 1.0))
		var body := _move(s.p, at, s.spin * k, sc_)
		var th := maxf(1.0, roundf(4.0 * sc_)); var side := PackedVector2Array()
		for q in body: side.append(q + Vector2(0, th))
		var f := clampf(k * 0.75, 0, 1)
		floor_n.draw_colored_polygon(side, Color(0.17, 0.33, 0.42).lerp(Color(0.10, 0.12, 0.38), f))
		floor_n.draw_polygon(body, [Color(0.55, 0.88, 0.96).lerp(Color(0.88, 1.0, 1.0), smoothstep(0.34, 0.9, t)).lerp(Color(0.20, 0.32, 0.72), f)], s.uv, floor_tex)

func _move(p: PackedVector2Array, at: Vector2, ang: float, sc_: float) -> PackedVector2Array:
	var o := PackedVector2Array(); var ca := cos(ang) * sc_; var sa := sin(ang) * sc_
	for q in p: o.append(at + Vector2(q.x * ca - q.y * sa, q.x * sa + q.y * ca))
	return o

## 다리가 잠기는 자리의 물거품과 올라오는 공기 방울
const AXIS := [[Vector2(149, 452), Vector2(136, 486), Vector2(114, 528), Vector2(88, 586), Vector2(48, 690)], [Vector2(216, 466), Vector2(229, 500), Vector2(251, 542), Vector2(277, 600), Vector2(317, 704)]]
func _draw_foam() -> void:
	if t < 0.9 or t >= T_B: return
	var lv: float = (legs.material as ShaderMaterial).get_shader_parameter("level")
	var r := RandomNumberGenerator.new()
	for s in 2:
		var ax: Array = AXIS[s]; var total := 0.0
		for i in 4: total += ax[i].distance_to(ax[i + 1])
		var want := clampf((lv - 0.165) / 0.835, 0, 1) * total; var c: Vector2 = ax[0]; var dir := Vector2.DOWN
		for i in 4:
			var l: float = ax[i].distance_to(ax[i + 1])
			dir = (ax[i + 1] - ax[i]) / l
			if want <= l: c = ax[i].lerp(ax[i + 1], want / l); break
			want -= l
		c += legs.position
		var rad := 30.0 + 20.0 * lv; var n := 46
		for pass_ in 2:      # 먼저 그늘, 그 위에 흰 거품
			for i in n:
				r.seed = 40 + i + s * 100
				var a := TAU * i / n + r.randf() * 0.3
				if Vector2(cos(a), sin(a)).dot(dir) > 0.30: continue      # 다리에 가린 앞쪽
				var ph := fposmod(t * r.randf_range(0.9, 1.7) + r.randf(), 1.0)
				var d := rad + r.randf_range(-2.0, 5.0) + ph * 10.0; var z := int(roundf(r.randf_range(2.5, 6.0) * sqrt(1.0 - ph) * minf((t - 0.9) * 2.0, 1.0)))
				if z <= 0: continue
				var p := c + Vector2(cos(a) * d, sin(a) * d * 0.80)
				if pass_ == 0: _dot(foam, p + Vector2(1, 2), z, Color(0.24, 0.45, 0.72))
				else: _dot(foam, p, z, Color(0.60, 0.88, 0.97) if ph > 0.5 else Color(0.90, 1.0, 1.0))
	if t >= T_A2 - 0.3:
		for i in 26:
			r.seed = 500 + i
			var ph := fmod(t * r.randf_range(0.5, 1.0) + r.randf(), 1.0); var b := Vector2(r.randf_range(20, 340) + sin(ph * 9.0 + i) * 3.0, r.randf_range(330, 640) - ph * 240.0)
			var z := 1 + (i % 3)
			if z == 3:
				for o in [Vector2(-1, -2), Vector2(0, -2), Vector2(1, -2), Vector2(-2, -1), Vector2(-2, 0), Vector2(-2, 1), Vector2(2, -1), Vector2(2, 0), Vector2(2, 1), Vector2(-1, 2), Vector2(0, 2), Vector2(1, 2)]: foam.draw_rect(Rect2(floorf(b.x) + o.x, floorf(b.y) + o.y, 1, 1), Color(0.75, 1, 1, 1.0 - ph))
				foam.draw_rect(Rect2(floorf(b.x) - 1, floorf(b.y) - 1, 1, 1), Color(1, 1, 1, 1.0 - ph))
			else: foam.draw_rect(Rect2(floorf(b.x), floorf(b.y), z, z), Color(0.80, 1, 1, 1.0 - ph))

func _dot(cv: CanvasItem, p: Vector2, z: int, col: Color) -> void:
	for y in range(-z, z + 1):
		var hw := int(sqrt(float(z * z + z - y * y)))
		cv.draw_rect(Rect2(floorf(p.x) - hw, floorf(p.y) + y, hw * 2 + 1, 1), col)

## 소용돌이에 휘말려 도는 타일 조각들. 바깥에서 크게, 안으로 갈수록 작아지며 빛에 녹는다
func _draw_chips() -> void:
	var r := RandomNumberGenerator.new(); var tt := t - T_B; var L := []
	for i in 84:
		r.seed = 2100 + i
		var ph := fposmod(tt * r.randf_range(0.20, 0.34) + r.randf(), 1.0)
		L.append([ph, i])
	L.sort_custom(func(x, y): return x[0] > y[0])
	for e in L:
		var i: int = e[1]; var ph: float = e[0]; r.seed = 4100 + i
		var s: Dictionary = shards[(i * 7) % shards.size()]
		var rad := 400.0 * pow(1.0 - ph, 1.7) + 6.0
		var ang := r.randf() * TAU + 2.15 * log(400.0 / rad) + tt * 0.9
		var at := CB + Vector2(cos(ang), sin(ang) * 1.12) * rad
		var sc_ := (0.22 + 0.95 * pow(1.0 - ph, 1.2)) * r.randf_range(0.65, 1.25)
		if sc_ * 18.0 < 2.5: continue
		var body := _move(s.p, at, r.randf() * TAU + tt * r.randf_range(-2.6, 2.6), sc_)
		var side := PackedVector2Array(); var th := maxf(1.0, roundf(5.0 * sc_))
		for q in body: side.append(q + Vector2(0, th))
		var f := clampf((ph - 0.45) / 0.5, 0, 1)
		chips.draw_colored_polygon(side, Color(0.20, 0.34, 0.52).lerp(Color(0.95, 0.75, 0.55), f))
		chips.draw_polygon(body, [Color(0.95, 1.0, 1.0).lerp(Color(1.25, 1.12, 0.85), f)], s.uv, floor_tex)
