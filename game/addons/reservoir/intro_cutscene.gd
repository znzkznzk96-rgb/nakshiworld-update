extends CanvasLayer
# 게임용 사본: docs/design/intro-cutscene-v2/install_into_game.py 가 만든다. 직접 고치지 말고 시안을 고친 뒤 다시 돌린다.
# 첫 실행 컷신(5컷). 컷 그림·연출은 art/intro2/cutN/main.gd, 이 파일은 순서·화면 맞춤·소리·컷별 건너뛰기를 맡는다.
# 컷 하나는 1080x2400(가운데 1080x1920 그림, 위아래 검은 띠) 기준으로 그려지고, 화면에 맞게 통째로 줄여 가운데 둔다.
signal finished

const CUTS := ["res://art/intro2/cut1/main.gd", "res://art/intro2/cut2/main.gd", "res://art/intro2/cut3/main.gd", "res://art/intro2/cut4/main.gd", "res://art/intro2/cut5/main.gd"]
const SND := "res://art/intro2/cut%d/snd/mix.ogg"      # 컷마다 음악·효과음을 한 줄로 섞어 둔 소리(sound/에서 만든다)
const LEVEL := -2.5      # 소리 크기 맞춤(dB)
const SHADERS := ["cut1/corridor", "cut1/lamp", "cut2/legs", "cut2/pov", "cut2/room", "cut3/fall", "cut3/lake", "cut3/vortex", "cut3/warp", "cut4/arm", "cut4/dither", "cut4/mosaic", "cut4/water", "cut5/glow", "cut5/sil"]
const SIZE := Vector2(1080, 2400)
const SKIP_HIDE_LAST := 4.5   # 마지막 컷은 달이 밝아지면 건너뛰기 버튼을 숨긴다

var idx := -1
var cut: Node2D
var holder: Node2D
var bg: ColorRect
var input: Control
var font: FontFile
var skip_rect := Rect2()
var gain := 1.0      # 설정의 소리 크기. 만드는 쪽에서 넣어 준다
var fps := 0
var snd: AudioStreamPlayer
var run := -1.0      # 지금 컷이 시작된 뒤 흐른 시간(2컷은 t가 잠깐 멈추므로 따로 잰다). 음수면 아직 소리를 안 틀었다

func _ready() -> void:
	layer = 120; process_priority = 1      # 컷이 한 걸음 나아간 뒤에 소리를 맞춘다
	fps = Engine.max_fps; Engine.max_fps = 30      # 흔들림과 물살을 1초 30장에 맞춰 만들었다. 끝나면 되돌린다
	font = load("res://font/neodgm.ttf").duplicate(true)
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	font.oversampling = 1.0
	bg = ColorRect.new(); bg.color = Color.BLACK; bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(bg)
	holder = Node2D.new(); holder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; add_child(holder)
	input = Control.new(); input.mouse_filter = Control.MOUSE_FILTER_STOP   # 컷신 중 게임 입력을 막는다
	input.gui_input.connect(_on_input); input.draw.connect(_draw_skip); add_child(input)
	_fit(); _warm()
	for i in 2: await get_tree().process_frame
	_next()

## 처음 켠 폰은 그림 계산(셰이더)을 그 자리에서 준비하느라 장면 도중에 멈칫한다. 시작 전 검은 화면에서 한 번씩 미리 그리고, 끝날 때까지 들고 있는다
func _warm() -> void:
	var v := SubViewport.new(); v.size = Vector2i(16, 16); v.render_target_update_mode = SubViewport.UPDATE_ONCE; add_child(v)
	var im := Image.create(1, 1, false, Image.FORMAT_RGBA8); var tex := ImageTexture.create_from_image(im)
	for n in SHADERS:
		var s := Sprite2D.new(); s.texture = tex; s.material = ShaderMaterial.new(); s.material.shader = load("res://art/intro2/%s.gdshader" % n); v.add_child(s)

func _exit_tree() -> void: Engine.max_fps = fps

func _fit() -> void:
	var vs := get_viewport().get_visible_rect().size
	# 가로 폭에 맞추면 도트가 정수 배율이 된다(270폭 → 1080폭 폰에서 3배). 세로가 모자라면 빈 위쪽 띠부터 잘라낸다.
	var s := vs.x / SIZE.x
	var pos := ((vs - SIZE * s) / 2.0).floor()
	if SIZE.y * s > vs.y:
		pos.y = floorf(vs.y - SIZE.y * s)
		if (SIZE.y - 240.0) * s > vs.y:   # 그림까지 잘리는 아주 짧은 화면만 통째로 줄인다
			s = minf(vs.x / SIZE.x, vs.y / SIZE.y); pos = ((vs - SIZE * s) / 2.0).floor()
	holder.scale = Vector2(s, s)
	holder.position = pos
	bg.size = vs; input.size = vs
	var w := 62.0; var h := 18.0
	var area_end := holder.position + SIZE * s
	skip_rect = Rect2(area_end.x - w - 6.0, area_end.y - h - 8.0, w, h)

func _next(skip := false) -> void:
	if is_instance_valid(cut): cut.queue_free()
	if skip and is_instance_valid(snd):      # 건너뛰면 소리도 바로 잦아든다. 그냥 넘어갈 때는 울림이 다음 컷까지 남는다
		snd.reparent(get_tree().root); var tw := snd.create_tween(); tw.tween_property(snd, "volume_db", -60.0, 0.15); tw.tween_callback(snd.queue_free)
	run = -1.0
	idx += 1
	if idx >= CUTS.size():
		set_process(false); finished.emit(); queue_free(); return
	cut = Node2D.new(); cut.set_script(load(CUTS[idx])); holder.add_child(cut)

func _skip_visible() -> bool:
	if not is_instance_valid(cut): return false
	return idx < CUTS.size() - 1 or float(cut.get("t")) < SKIP_HIDE_LAST

func _process(dt: float) -> void:
	_fit()
	if run >= 0.0:
		run += dt
		if is_instance_valid(snd) and snd.playing and absf(snd.get_playback_position() - run) > 0.2: snd.seek(run)      # 앱을 내렸다 올려 어긋나면 그림에 다시 맞춘다
	elif is_instance_valid(cut) and cut.t > 0.0:      # 컷이 실제로 움직이기 시작한 때부터 그 시각에 맞춰 튼다
		run = cut.t; snd = AudioStreamPlayer.new(); snd.stream = load(SND % (idx + 1)); snd.volume_db = LEVEL + linear_to_db(maxf(gain, 0.0001)); add_child(snd); snd.finished.connect(snd.queue_free); snd.play(run)
	if is_instance_valid(cut) and cut.get("done"): _next()
	input.queue_redraw()

func _on_input(e: InputEvent) -> void:
	var pressed: bool = (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventScreenTouch and e.pressed)
	if pressed and _skip_visible() and skip_rect.grow(6).has_point(e.position): _next(true)
	input.accept_event()

func _draw_skip() -> void:
	if not _skip_visible(): return
	input.draw_string(font, Vector2(skip_rect.position.x, skip_rect.end.y - 5), "건너뛰기 >>", HORIZONTAL_ALIGNMENT_RIGHT, skip_rect.size.x, 12, Color(0.8, 0.8, 0.8, 0.85))
