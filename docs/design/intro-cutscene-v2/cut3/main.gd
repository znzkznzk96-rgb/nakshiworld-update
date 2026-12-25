extends Node2D
# 비교용 새 그림 판. 순서·시간·소리는 원래 3컷과 같고, 바닥이 실제로 조각나 떨어지고 물·소용돌이는 셰이더로 움직인다.
var done := false
# 컷신 3컷: 바닥이 깨져 수면이 되고(차원이 열림) → 소용돌이 속으로 → 낚시월드 저수지 위로 떨어져 첨벙, 암전.
# 360x640 도트 화면을 3배(1080x1920)로 키워 그리고 위아래는 검은 영화 띠. 확대 없이 정수 픽셀 이동만 한다.
const W := 360
const H := 640
const FALL_T := 0.80   # 발밑이 꺼져 떨어지기 시작하는 때
const GRAV := 7.0      # 눈에서 바닥까지를 1로 본 중력
const VP0 := Vector2(180, 400)      # 바로 아래(모든 것이 이 점에서 솟아오른다)
const LEVELS := [1.0, 3.6, 7.6, 12.6, 18.6]      # 뚫고 지나가는 층의 깊이(첫째는 서 있던 바닥)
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
var below: Sprite2D
var limb: Node2D
var leg_l: Sprite2D
var leg_r: Sprite2D
var drip := []
var vp := VP0
var jolt := 0.0
var passed := 0
var floor_n: Node2D
var floor_tex: Texture2D
var shards := []
var legs: Sprite2D
var veil: Sprite2D
var pond: SubViewport      # 물이 고인 바닥 그림. 깨진 조각들이 이 그림을 그대로 물고 떨어진다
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
var next_slosh := 0.2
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
	below = _shaded("fall"); a1.add_child(below)
	floor_n = Node2D.new(); floor_n.draw.connect(_draw_floor); a1.add_child(floor_n)
	floor_tex = load("res://art/intro2/cut2/img/floor.png")
	var data: Array = JSON.parse_string(FileAccess.get_file_as_string("res://art/intro2/cut3/img/shards.json"))
	for d in data:
		var pts := PackedVector2Array(); var c := Vector2.ZERO
		for p in d: pts.append(Vector2(p[0], p[1])); c += Vector2(p[0], p[1])
		c /= pts.size()
		var uv := PackedVector2Array(); var uw := PackedVector2Array(); var loc := PackedVector2Array()
		for p in pts: uv.append(Vector2(clampf(p.x / W, 0, 1), clampf(p.y / H, 0, 1))); uw.append((p + Vector2(12, 12)) / Vector2(384, 664)); loc.append(p - c)
		var far := c.distance_to(Vector2(182, 420))
		shards.append({"c": c, "p": loc, "uv": uv, "uw": uw, "t": FALL_T - 0.27 + far / 430.0 * 1.15 + rng.randf() * 0.28, "spin": rng.randf_range(-3.6, 3.6), "flip": rng.randf_range(1.5, 6.5), "ax": rng.randf() * PI, "z": 1.0})
	shards.sort_custom(func(x, y): return x.t > y.t)
	pond = SubViewport.new(); pond.size = Vector2i(384, 664); pond.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST; sv.add_child(pond)
	veil = Sprite2D.new(); veil.texture = floor_tex; veil.centered = false; veil.position = Vector2(12, 12); pond.add_child(veil)      # 2컷에서 이어지는 출렁이는 물
	var mv := ShaderMaterial.new(); mv.shader = load("res://art/intro2/cut2/pov.gdshader"); veil.material = mv
	for k in ["wave", "foam", "seep"]: mv.set_shader_parameter(k, load("res://art/intro2/cut2/img/%s.png" % k))
	legs = Sprite2D.new(); legs.texture = load("res://art/intro2/cut2/img/legs.png"); legs.centered = false
	var ml := ShaderMaterial.new(); ml.shader = load("res://art/intro2/cut2/legs.gdshader"); ml.set_shader_parameter("height", load("res://art/intro2/cut2/img/legs_h.png")); legs.material = ml; a1.add_child(legs)
	foam = Node2D.new(); foam.draw.connect(_draw_foam); a1.add_child(foam)
	for i in 170:      # 바닥에 고여 있다 함께 쏟아지는 물방울
		var r0 := rng.randf_range(12.0, 200.0); drip.append([VP0 + Vector2.from_angle(rng.randf() * TAU) * r0 * Vector2(1.0, 1.15), FALL_T - 0.26 + r0 / 200.0 * 0.50 + rng.randf() * 0.26, 0.7 + 3.6 * pow(rng.randf(), 2.0)])
	# 3장면: 소용돌이와 빨려 드는 타일 조각
	sb = Node2D.new(); stage.add_child(sb); vort = _shaded("vortex"); sb.add_child(vort)
	chips = Node2D.new(); chips.draw.connect(_draw_chips); sb.add_child(chips)
	# 허공에서 버둥거리는 두 다리(떨어지기 시작해서 소용돌이까지)
	limb = Node2D.new()
	leg_l = _limb("l", Vector2(-90, 320), Vector2(6, 690)); leg_r = _limb("r", Vector2(186, 320), Vector2(352, 705))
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
	stage.add_child(warp); stage.add_child(limb)      # 화면이 비틀려도 다리는 끊기지 않게 그 위에
	flash = ColorRect.new(); flash.size = Vector2(W, H); flash.color = Color(1, 1, 1, 0); stage.add_child(flash)
	fade = ColorRect.new(); fade.size = Vector2(W, H); fade.color = Color(0, 0, 0, 1); stage.add_child(fade)
	var h := _play("res://art/intro/cut3/snd/hum.ogg", -26.0, 1.0); h.stream.loop = true

func _shaded(name_: String) -> Sprite2D:
	var im := Image.create(1, 1, false, Image.FORMAT_RGBA8); im.fill(Color.WHITE)
	var s := Sprite2D.new(); s.texture = ImageTexture.create_from_image(im); s.centered = false; var g := 20.0 if name_ == "fall" else 4.0; s.scale = Vector2(W + g * 2, H + g * 2); s.offset = Vector2(-g / (W + g * 2), -g / (H + g * 2))
	var m := ShaderMaterial.new(); m.shader = load("res://art/intro2/cut3/%s.gdshader" % name_); s.material = m
	return s

func _limb(nm: String, org: Vector2, hip: Vector2) -> Sprite2D:
	var s := Sprite2D.new(); s.texture = load("res://art/intro2/cut3/img/leg_%s.png" % nm); s.centered = false; s.position = hip; s.offset = org - hip; limb.add_child(s); return s

func _fell() -> float: return 0.5 * GRAV * pow(maxf(0.0, t - FALL_T), 2.0)
func _roll() -> float: return 0.17 * pow(maxf(0.0, t - FALL_T), 1.6)
## tau에 떨어지기 시작한 것이 지금 눈에서 얼마나 아래에 있나(1=처음 바닥까지 거리)
func _below(tau: float) -> float: return 1.0 + 0.5 * GRAV * pow(maxf(0.0, t - tau), 2.0) - _fell()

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
	limb.visible = t >= FALL_T and t < T_C
	if limb.visible: _flail()
	jolt = maxf(0.0, jolt - get_process_delta_time() * 22.0); a1.visible = t < T_B; sb.visible = t >= T_B and t < T_C; sc.visible = t >= T_C
	var sh := 0
	var glitch := 0.0
	var amp := 0.0
	if t < T_B:
		var u := maxf(0.0, t - FALL_T)
		vp = VP0 + (Vector2(sin(t * 2.9) * 9.0, cos(t * 2.3) * 7.0) * smoothstep(0.2, 1.2, u)).round()
		_sh(below, "y", _fell()); _sh(below, "roll", _roll()); _sh(below, "vp", vp); _sh(below, "tm", t)
		var suck := clampf((t - 0.42) / (FALL_T + 0.22 - 0.42), 0.0, 1.0)      # 바닥이 깨지며 고여 있던 물이 구멍으로 빨려 든다
		_sh(veil, "tm", t); _sh(veil, "wt", 3.0 + t); _sh(veil, "drain", suck)
		if u > 1.0: pond.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_sh(legs, "level", 0.60 * (1.0 - pow(clampf((t - 0.46) / (FALL_T - 0.46), 0.0, 1.0), 2.0))); _sh(legs, "tm", t); legs.visible = t < FALL_T
		glitch = clampf((t - (T_B - 0.6)) / 0.6, 0, 1) * 0.2; amp = 1.0 if t > T_B - 0.5 else 0.0
		if t > 0.35 and t < FALL_T: sh = 1 + int((t - 0.35) * 7.0)
		elif t >= FALL_T: sh = 1
		# 한 층을 뚫고 지나갈 때마다 덜컥
		if t >= FALL_T and passed == 0: passed = 1; jolt = 9.0
		while passed >= 1 and passed <= LEVELS.size() and _fell() > LEVELS[passed - 1] - 0.12: passed += 1; jolt = maxf(jolt, 5.0)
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
	sh += int(jolt)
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
	for T in [T_B, T_C]:
		var pre := 0.5 if T == T_B else 0.3
		if t < T and t > T - pre: f = maxf(f, (t - (T - pre)) / pre)
		elif t >= T and t < T + 0.35: f = maxf(f, 1.0 - (t - T) / 0.35)
	if t >= T_SPLASH and t < T_SPLASH + 0.15: f = maxf(f, 0.6 * (1.0 - (t - T_SPLASH) / 0.15))
	var tint := Color(0.55, 0.9, 1.0)
	if t >= T_B - 0.6 and t < T_B + 0.4: tint = Color(0.7, 0.6, 1.0)
	if t >= T_C - 0.4: tint = Color(0.6, 0.8, 1.0)
	flash.color = Color(tint.r, tint.g, tint.b, f * 0.5)   # 흰 번쩍 대신 장면 빛 색으로 반만
	var fa := 1.0 - clampf(t / 0.4, 0, 1)
	if t > T_SPLASH + 0.2: fa = clampf((t - T_SPLASH - 0.2) / 0.6, 0, 1)
	fade.color = Color(0.02, 0.08, 0.18, fa) if t > 1.0 else Color(0, 0, 0, fa)   # 끝은 짙은 물빛 파랑으로

func _audio() -> void:
	if t >= 0.35: _once("crack", "res://art/intro/cut3/snd/crack.ogg", -6.0)
	if t >= FALL_T - 0.02: _once("drop", "res://art/intro/cut3/snd/rush.ogg", -3.0, 0.85)
	for i in LEVELS.size():      # 층을 스칠 때마다 휙
		var at := FALL_T + sqrt(2.0 * LEVELS[i] / GRAV)
		if t >= at - 0.10: _once("pass%d" % i, "res://art/intro/cut3/snd/sweep.ogg", -9.0 + i, 1.25 + 0.13 * i)
	if t >= T_B: _once("vortex", "res://art/intro/cut3/snd/vortex.ogg", -4.0)
	if t >= T_C: _once("rush", "res://art/intro/cut3/snd/rush.ogg", -4.0)
	if t >= T_SPLASH: _once("splash", "res://art/intro/cut3/snd/splash.ogg", 0.0)
	if t >= 0.2 and t < FALL_T and t >= next_slosh:
		next_slosh = t + rng.randf_range(0.16, 0.3)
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

## 버둥거리는 다리: 엉덩이를 축으로 엇갈려 흔들고, 무릎을 굽혔다 펴듯 길이도 조금 바뀐다
func _flail() -> void:
	var u := t - FALL_T; var e := smoothstep(0.0, 0.20, u); var w := 7.6
	leg_l.rotation = e * (0.105 * sin(u * w + 0.3) - 0.035); leg_r.rotation = e * (0.105 * sin(u * w + 2.6) + 0.035)
	leg_l.scale = Vector2.ONE * (1.0 + e * 0.055 * sin(u * w * 0.8 + 1.4)); leg_r.scale = Vector2.ONE * (1.0 + e * 0.055 * sin(u * w * 0.8 + 4.0))
	limb.position = Vector2(rng.randi_range(-1, 1), roundf(-26.0 * exp(-u * 5.5) * sin(minf(u * 11.0, PI))))
	var y := _fell(); var lit := Color(0.88, 0.97, 0.98)
	for i in range(1, LEVELS.size()):      # 지나는 층의 불빛을 받는다
		lit = lit.lerp([Color(1.12, 1.0, 0.72), Color(0.80, 1.04, 1.06), Color(0.86, 0.86, 0.90), Color(0.82, 0.72, 1.14)][i - 1], smoothstep(LEVELS[i] - 2.6, LEVELS[i] - 0.4, y))
	if t > T_B - 0.6: lit = lit.lerp(Color(1.16, 0.96, 0.86), smoothstep(T_B - 0.6, T_B + 0.2, t))
	limb.modulate = lit

## 깨진 타일 바닥: 발밑부터 꺼지고, 몸이 떨어지면서 남은 바닥은 눈앞으로 솟아올라 사방으로 스쳐 지나간다
func _draw_floor() -> void:
	if t >= T_B: return
	var roll := _roll(); var y := _fell(); var loose := []; var fixed := []; var zf := 1.0 - y - 0.04 * smoothstep(0.33, 0.40, t)
	for s in shards:
		if t < s.t: fixed.append(s)
		else: s.z = _below(s.t); loose.append(s)
	loose.sort_custom(func(a, b): return a.z > b.z)
	for s in loose:
		var z: float = s.z; if z < 0.15 or z > 9.0: continue
		var dt: float = t - s.t; var c: Vector2 = s.c; var at := vp + ((c - VP0) * (1.0 + 0.10 * dt)).rotated(-roll) / z
		var hid := false
		for i in range(1, LEVELS.size()):      # 아래층 바닥에 가려진 조각은 그리지 않는다
			var rel: float = LEVELS[i] - y
			if rel > 0.0 and rel < z and (at - vp).length() > 84.0 / rel: hid = true
		if hid: continue
		var fl := cos(dt * s.flip); var body := PackedVector2Array(); var side := PackedVector2Array(); var ax := Vector2.from_angle(s.ax); var an: float = s.spin * dt - roll; var th := Vector2(0, 1).rotated(an) * maxf(1.0, 5.0 / z) * sqrt(maxf(0.0, 1.0 - fl * fl)) + Vector2(0, maxf(1.0, 2.0 / z))
		for q in s.p:
			var m: Vector2 = ax * q.dot(ax) + ax.orthogonal() * q.dot(ax.orthogonal()) * (signf(fl) * maxf(0.16, absf(fl))); var o := at + m.rotated(an) / z; body.append(o); side.append(o + th)
		var f := clampf((z - 1.0) * 0.26, 0.0, 0.86); var fog := Color(0.05, 0.07, 0.20); var up := 0.80 + 0.30 * absf(fl)
		floor_n.draw_colored_polygon(side, Color(0.34, 0.34, 0.37).lerp(fog, f))
		if fl > 0.0:
			var k := smoothstep(0.12, 0.45, dt); var ink := (Color(0.80, 0.96, 1.0) * up).lerp(fog * 2.4, f)      # 떨어지며 얹혀 있던 물이 걷힌다
			if k > 0.0: floor_n.draw_polygon(body, [ink], s.uv, floor_tex)
			if k < 1.0: floor_n.draw_polygon(body, [Color(up, up, up, 1.0 - k).lerp(Color(fog.r * 2.4, fog.g * 2.4, fog.b * 2.4, 1.0 - k), f)], s.uw, pond.get_texture())
		else: floor_n.draw_colored_polygon(body, (Color(0.47, 0.45, 0.44) * up).lerp(fog, f))
	if zf < 0.13: return
	if t > FALL_T - 0.20:      # 남은 바닥의 두께(구멍 안쪽 단면)
		for s in fixed:
			if s.c.distance_to(VP0) > 300.0 and zf > 0.6: continue
			floor_n.draw_colored_polygon(_plane(s, zf + 0.12, roll), Color(0.30, 0.29, 0.31) if int(s.c.x + s.c.y) % 3 > 0 else Color(0.23, 0.22, 0.25))
	for s in fixed:
		var pl := _plane(s, zf, roll); floor_n.draw_polygon(pl, [Color.WHITE], s.uw, pond.get_texture())
		if t > 0.33 and s.t - t < 0.45: pl.append(pl[0]); floor_n.draw_polyline(pl, Color(0.55, 1.0, 1.0, 0.95) if s.t - t < 0.18 else Color(0.08, 0.20, 0.30, 0.9), 1.0)      # 떨어지기 직전, 금 사이로 빛이 샌다

func _plane(s: Dictionary, z: float, roll: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for q in s.p: o.append(vp + (s.c + q - VP0).rotated(-roll) / z)
	return o

func _move(p: PackedVector2Array, at: Vector2, ang: float, sc_: float) -> PackedVector2Array:
	var o := PackedVector2Array(); var ca := cos(ang) * sc_; var sa := sin(ang) * sc_
	for q in p: o.append(at + Vector2(q.x * ca - q.y * sa, q.x * sa + q.y * ca))
	return o

## 함께 떨어지는 물: 구멍 둘레에서 쏟아지는 물줄기, 허공에 떠 있는 물방울, 위로 스치는 바람줄
func _draw_foam() -> void:
	if t < 0.34 or t >= T_B: return
	var roll := _roll(); var y := _fell(); var r := RandomNumberGenerator.new()
	if t > FALL_T - 0.12 and t < FALL_T + 0.73:
		for i in 46:
			r.seed = 40 + i; var a := TAU * (i + r.randf() * 0.7) / 46.0; var dir := Vector2.from_angle(a - roll); var last := Vector2.INF; var w := r.randf_range(1.0, 3.4)
			for k in 12:
				var tau := t - k * 0.035 - r.randf() * 0.01; var rad := (tau - FALL_T + 0.18) * 380.0
				if rad < 34.0 or tau > FALL_T + 0.60: break
				var z := _below(tau); if z < 0.14: break
				var p := vp + dir * (rad + 5.0 * sin(k * 1.1 + i)) / z
				if last != Vector2.INF and (i * 7 + k) % 6 != 0: _streak(last, p, maxf(1.0, w / z * (1.0 - k * 0.05)), Color(0.93, 1.0, 1.0) if (i + k) % 3 > 0 else Color(0.50, 0.86, 0.94))
				last = p
	for d in drip:
		if t < d[1]: continue
		var z := _below(d[1]); if z < 0.17 or z > 7.0: continue
		var p: Vector2 = vp + (d[0] - VP0).rotated(-roll) / z; if p.x < -20 or p.x > 380 or p.y < -20 or p.y > 660: continue
		var s: float = minf(d[2] / z, 11.0); var wob := sin(t * 13.0 + d[1] * 40.0) * 0.18
		if s < 1.3: foam.draw_rect(Rect2(p.floor(), Vector2.ONE), Color(0.88, 1.0, 1.0)); continue
		var n := int(s * (1.0 + wob)) + 1
		for yy in range(-n, n + 1):
			var hw := int(s * (1.0 - wob) * sqrt(maxf(0.0, 1.0 - float(yy * yy) / float(n * n + 1))) + 0.3)
			if hw > 0: foam.draw_rect(Rect2(floorf(p.x) - hw, floorf(p.y) + yy, hw * 2, 1), Color(0.36, 0.74, 0.88) if yy > n / 2 else Color(0.66, 0.93, 0.98))
		foam.draw_rect(Rect2(floorf(p.x - s * 0.45), floorf(p.y - s * 0.55), maxf(1.0, s * 0.5), maxf(1.0, s * 0.35)), Color(1, 1, 1))
	var v := GRAV * maxf(0.0, t - FALL_T)
	if v > 1.0:
		for i in 74:
			r.seed = 900 + i; var a := r.randf() * TAU; var rho := r.randf_range(50.0, 260.0); var rel := fposmod(r.randf() * 5.0 - y, 5.0) + 0.16; var dir := Vector2.from_angle(a - roll)
			var p := vp + dir * rho / rel; if p.x < -30 or p.x > 390 or p.y < -30 or p.y > 670: continue
			var q := vp + dir * rho / (rel + v * 0.030); _streak(q, p, 1.0 if rel > 0.7 else 2.0, Color(0.86, 0.97, 1.0, clampf(1.3 - rel * 0.32, 0.12, 0.85)))

func _streak(a: Vector2, b: Vector2, w: float, col: Color) -> void: foam.draw_line(a, b, col, maxf(1.0, roundf(w)))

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
