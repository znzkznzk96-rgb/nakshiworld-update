extends Node2D
var done := false
# 비교용 새 그림 판 5컷(마지막): 커다란 달을 등지고 부두 끝에 선 연구원과 흰 고양이. 앞에서 물고기가 튀어 오른다 → 자막 "여기선… 어떻게 탈출해야 하지…?"
# → 카메라가 위로 올라가며(시차 이동) 달이 화면을 채우고 밝아짐 → "낚시월드" 로고 → 암전.
# 360x640 도트 화면을 3배(1080x1920)로 키워 그리고 위아래는 검은 영화 띠. 확대 없이 정수 픽셀 이동만 한다.
const W := 360
const H := 640
const CAP := "여기선… 어떻게 탈출해야 하지…?"
const CAP_T := 2.2
const TILT_T := 4.5
const LOGO_T := 5.0
const FADE_T := 6.3
const END := 7.0
const FG_Y := 400
const HZ := 452
const JUMP_T := 3.25       # 물고기가 튀어 오르는 때
var t := 0.0
var sv: SubViewport
var stage: Node2D
var font: FontFile
var played := {}
var bg: Sprite2D
var fg: Sprite2D
var far: Sprite2D
var wat: Sprite2D
var fish: Node2D
var halo: Sprite2D
var leap: Texture2D
var res: Sprite2D
var cat: Sprite2D
var logo: Sprite2D
var cap: Control
var fade: ColorRect
var res_tex := []
var cat_tex := []

func _ready() -> void:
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
	cap = Control.new(); cap.size = Vector2(1080, 2400); cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.draw.connect(_draw_caption); add_child(cap)
	stage = Node2D.new(); sv.add_child(stage)
	var black := ColorRect.new(); black.color = Color.BLACK; black.size = Vector2(W, H); stage.add_child(black)
	bg = _spr("res://art/intro2/cut5/img/sky.png", "res://art/intro2/cut5/glow.gdshader")
	far = _spr("res://art/intro2/cut5/img/far.png", "")
	var im := Image.create(1, 1, false, Image.FORMAT_RGBA8); im.fill(Color.WHITE)
	wat = Sprite2D.new(); wat.texture = ImageTexture.create_from_image(im); wat.centered = false; wat.scale = Vector2(360, 260); stage.add_child(wat)
	var wm := ShaderMaterial.new(); wm.shader = load("res://art/intro2/cut4/water.gdshader"); wat.material = wm
	wm.set_shader_parameter("back", load("res://art/intro2/cut5/img/back.png")); wm.set_shader_parameter("back_size", Vector2(360, HZ)); wm.set_shader_parameter("size", Vector2(360, 260)); wm.set_shader_parameter("hz", float(HZ)); wm.set_shader_parameter("moon", Vector3(180, 258, 168)); wm.set_shader_parameter("gain", 0.9)
	leap = load("res://art/intro2/cut5/img/leap.png")
	fish = Node2D.new(); fish.draw.connect(_draw_fish); stage.add_child(fish)
	for i in 8: res_tex.append(load("res://art/intro2/cut5/img/res_%d.png" % i)); cat_tex.append(load("res://art/intro2/cut5/img/cat_%d.png" % i))
	fg = _spr("res://art/intro2/cut5/img/pier.png", "")
	res = _spr("res://art/intro2/cut5/img/res_0.png", "res://art/intro2/cut5/sil.gdshader")
	cat = _spr("res://art/intro2/cut5/img/cat_0.png", "res://art/intro2/cut5/sil.gdshader")
	halo = Sprite2D.new(); halo.texture = load("res://art/intro2/cut4/img/halo.png"); halo.position = Vector2(137, 38)
	var hm := CanvasItemMaterial.new(); hm.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; halo.material = hm; fg.add_child(halo)
	logo = _spr("res://art/intro2/cut5/img/logo.png", ""); logo.modulate.a = 0.0
	fade = ColorRect.new(); fade.size = Vector2(W, H); fade.color = Color(0, 0, 0, 1); stage.add_child(fade)
	var w := _play("res://art/intro/cut5/snd/wind.ogg", -10.0)
	var a := _play("res://art/intro/cut5/snd/water.ogg", -24.0); a.stream.loop = true
	var nt := _play("res://art/intro/cut5/snd/night.ogg", -15.0); nt.stream.loop = true   # 귀뚜라미·개구리 밤 물가

func _spr(path: String, shader: String) -> Sprite2D:
	var s := Sprite2D.new(); s.texture = load(path); s.centered = false
	if shader != "":
		var m := ShaderMaterial.new(); m.shader = load(shader); s.material = m
	stage.add_child(s); return s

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
	# 카메라 틸트 업: 앞 부두와 인물이 아래로 빠지며 달이 화면을 채움(배경은 화면 크기 그대로)
	var k := clampf((t - TILT_T) / 1.6, 0, 1); k = k * k * (3.0 - 2.0 * k)
	# 앞의 부두는 많이, 물과 마을은 조금, 달은 아주 조금 내려가 깊이가 느껴진다
	var dy := roundf(150.0 * k); var my := roundf(58.0 * k); var sy := roundf(20.0 * k)
	bg.position = Vector2(0, -30 + sy); far.position = Vector2(0, 380 + my); wat.position = Vector2(0, HZ + my)
	fg.position = Vector2(0, FG_Y + dy)
	var fi := int(t * 6.0) % 8
	res.texture = res_tex[fi]; res.position = Vector2(146, FG_Y + 84 - 118 + dy)
	cat.texture = cat_tex[int(t * 5.0) % 8]; cat.position = Vector2(136, FG_Y + 88 - 61 + dy)
	(wat.material as ShaderMaterial).set_shader_parameter("tm", t)
	(bg.material as ShaderMaterial).set_shader_parameter("boost", clampf((t - TILT_T) / 1.2, 0, 1)); (bg.material as ShaderMaterial).set_shader_parameter("tm", t)
	fish.position = Vector2(0, my); fish.queue_redraw()
	halo.modulate.a = 0.86 + 0.10 * sin(t * 5.3) + 0.04 * sin(t * 17.0)
	if t >= JUMP_T + 0.78: _once("plop", "res://art/intro/cut2/snd/slosh2.ogg", -9.0, 1.25)
	if t >= JUMP_T: _once("plip", "res://art/intro/cut2/snd/slosh1.ogg", -14.0, 1.4)
	# 로고: 달 한가운데로 천천히 떠오름
	var la := clampf((t - LOGO_T) / 0.6, 0, 1)
	logo.modulate.a = la
	logo.position = Vector2(70, roundf(246.0 - 8.0 * la))
	if t >= LOGO_T: _once("chime", "res://art/intro/cut5/snd/chime.ogg", -6.0)
	var fa := 1.0 - clampf(t / 0.6, 0, 1)
	if t >= FADE_T: fa = clampf((t - FADE_T) / 0.6, 0, 1)
	fade.color = Color(0.03, 0.05, 0.12, fa) if t < 1.0 else Color(0, 0, 0, fa)   # 4컷 끝 남색에서 이어 받음
	cap.queue_redraw()
	if t >= END + 0.2: done = true

# 자막(검은 띠 안, 1080 기준 3배 글자). 2컷과 같은 방식
func _draw_caption() -> void:
	if t < CAP_T or t >= TILT_T + 0.6: return
	var n := mini(int((t - CAP_T) / 0.1) + 1, CAP.length())
	if not played.has("b%d" % n):
		played["b%d" % n] = true
		if CAP[n - 1] != " " and CAP[n - 1] != "…": _play("res://art/intro/cut5/snd/blip.ogg", -12.0)
	var full := font.get_string_size(CAP, HORIZONTAL_ALIGNMENT_LEFT, -1, 48)
	var a := 1.0 - clampf((t - TILT_T) / 0.6, 0, 1)
	cap.draw_string(font, Vector2(roundf((1080.0 - full.x) / 2.0), 2290.0), CAP.substr(0, n), HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color(1.0, 0.98, 0.88, a))

## 부두 옆에서 튀어 올랐다 떨어지는 물고기와 물결
func _draw_fish() -> void:
	var u := (t - JUMP_T) / 0.8
	var a := Vector2(268, 528); var b := Vector2(338, 536)
	for q in [[a, t - JUMP_T], [b, t - JUMP_T - 0.8]]:
		var s: float = q[1]
		if s < 0.0 or s > 1.6: continue
		for k in 3:
			var r := s * 34.0 - k * 9.0
			if r < 2.0: continue
			var n := int(r * 4.0)
			for i in n:
				var g := TAU * i / n; fish.draw_rect(Rect2(floorf(q[0].x + cos(g) * r), floorf(q[0].y + sin(g) * r * 0.30), 1, 1), Color(0.80, 0.91, 1.0, 0.75 * (1.0 - s / 1.6)))
		var rg := RandomNumberGenerator.new()
		for i in 18:
			rg.seed = 60 + i; var g := rg.randf_range(-PI * 0.9, -PI * 0.1); var v := rg.randf_range(34, 88)
			var p: Vector2 = q[0] + Vector2(cos(g) * v * s, sin(g) * v * s + 120.0 * s * s)
			if p.y < q[0].y: fish.draw_rect(Rect2(p.floor(), Vector2(1 + i % 2, 1 + i % 2)), Color(0.88, 0.96, 1.0, 1.0 - s))
	if u <= 0.0 or u >= 1.0: return
	var c := a.lerp(b, u) + Vector2(0, -86.0 * 4.0 * u * (1.0 - u)); var ang := atan2(86.0 * 4.0 * (2.0 * u - 1.0), 70.0 * 2.2)
	fish.draw_set_transform(c.floor(), ang, Vector2.ONE); fish.draw_texture(leap, Vector2(-20, -12)); fish.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
