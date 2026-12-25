extends Node2D
# 비교용 새 그림 판. 순서·시간·소리·자막은 원래 2컷과 같고 그림과 빛·물만 새로 만들었다.
var done := false
# 컷신 2컷: 문이 끼익 열림 → 타일 방 입장·문 닫힘 → 형광등 → 시계 시점(바늘 폭주·팔 사라짐·물 차오름) → 마지막 불꽃.
# 360x640 도트 화면을 3배(1080x1920)로 키워 그리고 위아래는 검은 영화 띠. 확대 없이 정수 픽셀 이동만 한다.
const W := 360
const H := 640
const T1 := 3.4        # 1샷(복도) 끝
const T2 := 7.0        # 2샷(타일 방) 끝
const END := 15.0
const CAP := "이상현상인가?"
var t := 0.0
var hold := 0.0
var rng := RandomNumberGenerator.new()
var sv: SubViewport
var stage: Node2D
var font: FontFile
var hum: AudioStreamPlayer
var played := {}
var cap: Control
var fade: ColorRect
var flash: ColorRect

# 1샷
var s1: Node2D
var wide: Node2D
var bg1: Sprite2D
var res1: Sprite2D
var shadow1: Node2D
var mark1: Node2D
var tex_closed: Texture2D
var doors := []
var door: Sprite2D
var look := []
# 2샷
var s2: Node2D
var bg2: Sprite2D
var res2: Sprite2D
var mark2: Node2D
var slab: Node2D
var leaf: Texture2D
var long_sh: Sprite2D
var foot_sh: Node2D
var tilt := []
var walk := []
# 3샷
var s3: Node2D
var pov: Sprite2D
var armg: Node2D

var legs: Sprite2D
var ring: Node2D
var level := 0.0
var br_now := 1.0
var hands: Node2D
var fx: Node2D
var sec_ang := 0.0
var min_ang := 0.0
var hr_ang := 0.0
var last_tick := -1
var sparks := []
var spark_made := false
var next_water := 0.0
var dust: Node2D
var dust_a := 0.0

const EXCL := ["11", "11", "11", "11", "11", "11", "00", "11", "11"]
const QUES := ["01110", "10001", "00001", "00010", "00100", "00000", "00100"]
const DIAL := Vector2(192, 161)     # 팔 레이어 안에서의 시계판 중심
const Watch := preload("res://art/intro2/watch.gd")
var dt_now := 0.0
var flood := {}
var drops := []       # 튀는 물방울 [자리, 속도, 높이, 솟는 속도, 크기]
var pops := []        # 물방울이 떨어진 자리의 잔고리 [자리, 지난 시간]
var jolt := 0.0
var bursts := []      # 부츠 앞에서 치솟는 물 장막 [자리, 지난 시간, 세기]
var sec_d := 0.0
const ARM_POS := Vector2(0, 190)
# 물이 처음 스며 나오는 줄눈 위치(seep 지도에서 뽑음): 기포가 먼저 뽀글 올라옴
const SEEP := [Vector2(56, 70), Vector2(273, 208), Vector2(7, 355), Vector2(33, 33), Vector2(325, 356), Vector2(104, 109), Vector2(225, 605), Vector2(112, 152), Vector2(219, 370), Vector2(300, 109), Vector2(292, 441), Vector2(7, 70), Vector2(332, 205), Vector2(340, 245), Vector2(20, 383), Vector2(180, 486), Vector2(50, 109), Vector2(18, 109), Vector2(155, 385), Vector2(269, 134), Vector2(220, 322), Vector2(286, 386), Vector2(270, 417), Vector2(345, 484), Vector2(209, 196), Vector2(28, 318), Vector2(343, 418), Vector2(61, 11), Vector2(342, 286), Vector2(315, 49), Vector2(147, 355), Vector2(267, 245), Vector2(247, 196), Vector2(284, 70), Vector2(272, 165), Vector2(82, 151), Vector2(158, 114), Vector2(312, 246), Vector2(347, 321), Vector2(94, 69), Vector2(183, 356), Vector2(12, 7), Vector2(301, 196), Vector2(155, 326)]

func _ready() -> void:
	rng.seed = 138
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
	var back := ColorRect.new(); back.color = Color.BLACK; back.size = Vector2(W, H); sv.add_child(back)      # 화면이 흔들려도 바깥은 검게
	stage = Node2D.new(); sv.add_child(stage)
	var black := ColorRect.new(); black.color = Color.BLACK; black.size = Vector2(W, H); stage.add_child(black)
	_build_shot1(); _build_shot2(); _build_shot3()
	dust = Node2D.new(); dust.draw.connect(_draw_dust); stage.add_child(dust)
	flash = ColorRect.new(); flash.size = Vector2(W, H); flash.color = Color(1, 1, 1, 0); stage.add_child(flash)
	fade = ColorRect.new(); fade.size = Vector2(W, H); fade.color = Color(0, 0, 0, 1); stage.add_child(fade)
	hum = _player("res://art/intro/cut2/snd/hum.ogg", -60.0); hum.stream.loop = true; hum.play()

func _build_shot1() -> void:
	s1 = Node2D.new(); stage.add_child(s1)
	wide = Node2D.new(); wide.position = Vector2(-12, -26); s1.add_child(wide)
	tex_closed = load("res://art/intro2/cut2/img/corridor.png")
	for i in 6: doors.append(load("res://art/intro2/cut2/img/door_%d.png" % i))
	bg1 = Sprite2D.new(); bg1.texture = tex_closed; bg1.centered = false; wide.add_child(bg1)
	door = Sprite2D.new(); door.centered = false; door.position = Vector2(44, 150); wide.add_child(door)
	shadow1 = Node2D.new(); shadow1.draw.connect(_draw_shadow); wide.add_child(shadow1)
	for i in 9: look.append(load("res://art/intro2/cut2/img/look_%d.png" % i))
	res1 = Sprite2D.new(); res1.texture = look[0]; res1.centered = false; res1.position = Vector2(59, 339)
	res1.modulate = Color(0.86, 0.84, 0.78); wide.add_child(res1)
	mark1 = Node2D.new(); mark1.draw.connect(_draw_mark1); wide.add_child(mark1)

func _build_shot2() -> void:
	s2 = Node2D.new(); s2.position = Vector2(-12, -24); stage.add_child(s2)
	bg2 = Sprite2D.new(); bg2.texture = load("res://art/intro2/cut2/img/room.png"); bg2.centered = false
	var m := ShaderMaterial.new(); m.shader = load("res://art/intro2/cut2/room.gdshader"); bg2.material = m; s2.add_child(bg2)
	m.set_shader_parameter("lit", load("res://art/intro2/cut2/img/room_lit.png")); leaf = load("res://art/intro2/cut2/img/leaf.png")
	for i in 9:
		tilt.append(load("res://art/intro2/cut2/img/s_tilt_%d.png" % i)); walk.append(load("res://art/intro2/cut2/img/s_walk_%d.png" % i))
	slab = Node2D.new(); slab.draw.connect(_draw_slab); s2.add_child(slab)
	foot_sh = Node2D.new(); foot_sh.draw.connect(_draw_foot); s2.add_child(foot_sh)
	long_sh = Sprite2D.new(); long_sh.centered = false; long_sh.flip_v = true; long_sh.scale = Vector2(1.18, 0.62); long_sh.modulate = Color(0.0, 0.02, 0.03, 0.0); s2.add_child(long_sh)
	res2 = Sprite2D.new(); res2.texture = tilt[0]; res2.centered = false; s2.add_child(res2)
	mark2 = Node2D.new(); mark2.draw.connect(_draw_mark2); s2.add_child(mark2)

func _build_shot3() -> void:
	s3 = Node2D.new(); stage.add_child(s3)
	pov = Sprite2D.new(); pov.texture = load("res://art/intro2/cut2/img/floor.png"); pov.centered = false
	var m := ShaderMaterial.new(); m.shader = load("res://art/intro2/cut2/pov.gdshader")
	m.set_shader_parameter("seep", load("res://art/intro2/cut2/img/seep.png")); m.set_shader_parameter("wave", load("res://art/intro2/cut2/img/wave.png")); m.set_shader_parameter("foam", load("res://art/intro2/cut2/img/foam.png")); pov.material = m; s3.add_child(pov)
	flood = JSON.parse_string(FileAccess.get_file_as_string("res://art/intro2/cut2/img/flood.json"))
	ring = Node2D.new(); ring.draw.connect(_draw_ring); s3.add_child(ring)
	legs = Sprite2D.new(); legs.texture = load("res://art/intro2/cut2/img/legs.png"); legs.centered = false
	var ml := ShaderMaterial.new(); ml.shader = load("res://art/intro2/cut2/legs.gdshader"); ml.set_shader_parameter("height", load("res://art/intro2/cut2/img/legs_h.png")); legs.material = ml; s3.add_child(legs)
	armg = Node2D.new(); s3.add_child(armg)
	var arm := Sprite2D.new(); arm.texture = load("res://art/intro2/cut2/img/arm.png"); arm.centered = false; arm.position = ARM_POS
	var ash := Sprite2D.new(); ash.texture = arm.texture; ash.centered = false; ash.position = ARM_POS + Vector2(16, 34); ash.modulate = Color(0.0, 0.05, 0.07, 0.34); armg.add_child(ash); armg.add_child(arm)
	hands = Node2D.new(); hands.position = ARM_POS; hands.draw.connect(_draw_hands); armg.add_child(hands)
	fx = Node2D.new(); fx.draw.connect(_draw_fx); s3.add_child(fx)

func _player(path: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new(); p.stream = load(path); p.volume_db = db; add_child(p); return p

func _once(key: String, path: String, db: float, pitch := 1.0) -> void:
	if played.has(key): return
	played[key] = true
	_play(path, db, pitch)

func _play(path: String, db: float, pitch := 1.0) -> void:
	var p := _player(path, db); p.pitch_scale = pitch; p.play(); p.finished.connect(p.queue_free)

## 형광등 하나의 점등 곡선(1컷과 같음): 탕 켜짐 → 한 번 깜빡 → 안정
func _light(dt: float) -> float:
	if dt < 0.0: return 0.0
	if dt < 0.05: return 1.0
	if dt < 0.11: return 0.15
	if dt < 0.16: return 0.9
	if dt < 0.20: return 0.4
	return 1.0

func _process(delta: float) -> void:
	dt_now = delta
	# 불이 다 켜진 타일 방을 잠깐 더 보여 준다
	if t >= 6.84 and hold < 0.55: hold += delta
	else: t += delta
	s1.visible = t < T1
	s2.visible = t >= T1 and t < T2
	s3.visible = t >= T2
	stage.position = Vector2.ZERO
	if t < 0.2: stage.position = Vector2(0, -1 if int(t * 30.0) % 2 == 0 else 1)   # 컷이 바뀌는 순간 1도트 흔들림
	dust_a = 0.0
	if t < T1: _shot1()
	elif t < T2: _shot2()
	else: _shot3()
	_hum()
	cap.queue_redraw()
	dust.queue_redraw()
	if t > END: done = true

func _hum() -> void:
	var v := -16.0
	if t < 0.6: v = lerpf(-60.0, -16.0, t / 0.6)
	if t >= SPIN_END: v = lerpf(-16.0, -24.0, clampf((t - SPIN_END) / 1.0, 0, 1))   # 웅웅을 줄여 철썩 소리가 들리게
	if t >= 14.55: v = -80.0
	hum.volume_db = v
	var p := 1.0
	if t > 8.45: p = lerpf(1.0, 0.45, clampf((t - 8.45) / 3.0, 0, 1))
	hum.pitch_scale = p

# ───────── 1샷: 복도 ─────────
const DOOR_OPEN := 1.1
const ALERT := 1.15
const DOOR_T := [0.36, 0.56, 0.74, 0.92, 1.1, 1.16]

func _shot1() -> void:
	dust_a = 1.0
	if t >= 0.3: _once("creak", "res://art/intro/cut2/snd/creak.ogg", -3.0)
	var open := t >= DOOR_OPEN
	# 끼익 소리에 맞춰 문이 조금씩 열리다가 철컥 하고 활짝
	var di := -1
	for i in DOOR_T.size():
		if t >= DOOR_T[i]: di = i
	door.visible = di >= 0
	if di >= 0: door.texture = doors[di]
	if open: _once("open", "res://art/intro/cut2/snd/lamp_click.ogg", -4.0, 0.55)
	# 연구원: 숨 쉬듯 1픽셀 → 놀람(움찔·!) → 문 쪽(왼쪽)을 돌아봄
	var yoff := 1 if fmod(t, 2.4) < 1.2 else 0
	var tex: Texture2D = look[0]
	var flip := false
	if t >= ALERT:
		_once("alert", "res://art/intro/cut2/snd/alert.ogg", -6.0)
		if t < ALERT + 0.1: yoff = -3
		tex = look[1] if t < 1.45 else look[4]
		flip = true
	res1.texture = tex; res1.flip_h = flip
	res1.position = Vector2(59, 339 + yoff)
	shadow1.queue_redraw(); mark1.queue_redraw()
	# 페이드: 시작은 검은 화면에서 천천히 밝아짐, 끝에서 어두워짐
	var a := 0.0   # 1컷에서 검정 없이 바로 이어짐
	if t > T1 - 0.3: a = clampf((t - (T1 - 0.3)) / 0.3, 0, 1)
	fade.color = Color(0, 0, 0, a)

## 발밑 그림자(1컷과 같은 모양)
func _draw_shadow() -> void:
	var c := Vector2(193, 574)
	for layer in [[54.0, 8.0, 0.30], [38.0, 5.0, 0.30]]:
		var rx: float = layer[0]; var ry: float = layer[1]
		for dy in range(-int(ry), int(ry) + 1):
			var hw := roundf(rx * sqrt(1.0 - pow(dy / (ry + 0.5), 2)))
			shadow1.draw_rect(Rect2(c.x - hw, c.y + dy, hw * 2, 1), Color(0.06, 0.045, 0.02, layer[2]))

func _draw_glyph(canvas: CanvasItem, rows: Array, at: Vector2, sc: int, col: Color) -> void:
	for oy in [-1, 0, 1]:
		for ox in [-1, 0, 1]:
			if ox == 0 and oy == 0: continue
			_glyph_pass(canvas, rows, at + Vector2(ox, oy), sc, Color(0.05, 0.04, 0.03))
	_glyph_pass(canvas, rows, at, sc, col)

func _glyph_pass(canvas: CanvasItem, rows: Array, at: Vector2, sc: int, col: Color) -> void:
	for y in rows.size():
		var r: String = rows[y]
		for x in r.length():
			if r[x] == "1": canvas.draw_rect(Rect2(at + Vector2(x * sc, y * sc), Vector2(sc, sc)), col)

func _draw_mark1() -> void:
	if t < ALERT or t > 2.35: return
	var hop := -2 if int((t - ALERT) * 10.0) % 2 == 0 and t < ALERT + 0.5 else 0
	hop += _pop(t - ALERT)
	_draw_glyph(mark1, EXCL, Vector2(178, 334 + hop), 2, Color(1.0, 0.85, 0.15))

# ───────── 2샷: 타일 방 ─────────
const S2_GLOW := 3.55
const APPEAR := 3.8
const TILT_T := 3.85
const WALK_T := 4.95
const SLAM_T := 5.7
const LIGHT_T := [6.25, 6.40, 6.53]
const FEET_X := 203.0      # 문틀 안 발 위치(배경 좌표)
const FEET_Y0 := 392.0

func _shot2() -> void:
	var amb := 0.0
	var on := PackedFloat32Array()
	for i in LIGHT_T.size():
		on.append(_light(t - LIGHT_T[i])); amb = maxf(amb, on[i])
		if t >= LIGHT_T[i]: _once("L%d" % i, "res://art/intro/cut2/snd/light_on.ogg", -3.0 - i * 2.0, 1.0 + i * 0.06)
	var glow := clampf((t - S2_GLOW) / 0.3, 0, 1)
	if t >= SLAM_T + 0.08: glow = 0.0
	var mat := bg2.material as ShaderMaterial
	mat.set_shader_parameter("on", on); mat.set_shader_parameter("glow", glow)
	dust_a = clampf(amb, 0, 1)
	# 연구원
	var feet_y := FEET_Y0
	var tex: Texture2D = tilt[0]
	if t >= TILT_T and t < WALK_T:
		tex = tilt[clampi(int((t - TILT_T) / 0.11), 0, 8)]
	elif t >= WALK_T:
		var k := int((t - WALK_T) / 0.1)
		if k < 7:
			tex = walk[2 + k % 5]
			feet_y = FEET_Y0 + 2 * k
		else:
			tex = walk[8]
			feet_y = FEET_Y0 + 14
	res2.texture = tex
	res2.position = Vector2(FEET_X - 64, feet_y - 118)
	res2.visible = t >= APPEAR
	# 문 쪽 빛에 앞으로 길게 드리운 그림자
	long_sh.texture = tex; long_sh.visible = res2.visible; long_sh.modulate.a = 0.62 * glow * (1.0 - clampf(amb, 0, 1))
	long_sh.position = Vector2(FEET_X - 64 * 1.18, feet_y - 1 - 10 * 0.62); foot_sh.queue_redraw()
	res2.modulate = Color(0.13, 0.12, 0.10).lerp(Color(0.95, 0.95, 0.92), clampf(amb, 0, 1))
	if t >= TILT_T + 0.15: _once("hmm", "res://art/intro/cut2/snd/hmm.ogg", -6.0)
	if t >= SLAM_T + 0.08: _once("slam", "res://art/intro/cut2/snd/slam.ogg", -1.0)
	# 문 닫힘 직후 흔들림
	if t >= SLAM_T + 0.08 and t < SLAM_T + 0.4:
		var kk := int((t - SLAM_T - 0.08) / 0.033)
		var amp := 3 if kk < 4 else (2 if kk < 7 else 1)
		stage.position = Vector2(amp if kk % 2 == 0 else -amp, 0)
	slab.modulate = Color(0.1, 0.1, 0.1).lerp(Color(1, 1, 1), clampf(amb, 0, 1))
	slab.queue_redraw(); mark2.queue_redraw()
	var a := 1.0 - clampf((t - T1) / 0.25, 0, 1)
	if t > T2 - 0.12: a = clampf((t - (T2 - 0.12)) / 0.12, 0, 1)
	fade.color = Color(0, 0, 0, a)

## 문이 닫히는 판: 3단계로 쾅
func _draw_slab() -> void:
	if t < SLAM_T: return
	var k := int((t - SLAM_T) / 0.04)
	if k < 0: return
	var wd: int = [22, 43, 64][clampi(k, 0, 2)]
	var x0 := 160; var y0 := 276; var h := 117
	slab.draw_texture_rect(leaf, Rect2(x0, y0, wd, h), false)

func _draw_foot() -> void:
	if not res2.visible: return
	var y := roundf(res2.position.y + 118.0)
	for layer in [[25.0, 4.0, 0.22], [17.0, 2.0, 0.26]]:
		for dy in range(-int(layer[1]), int(layer[1]) + 1):
			var hw := roundf(layer[0] * sqrt(1.0 - pow(dy / (layer[1] + 0.5), 2)))
			foot_sh.draw_rect(Rect2(FEET_X - 11 - hw, y + dy, hw * 2, 1), Color(0.02, 0.07, 0.08, layer[2]))

## 팝인: 나타날 때 위로 톡 튀었다 내려앉음(정수 도트만, 크기 변화 없음)
func _pop(dt: float) -> int:
	if dt < 0.04: return -5
	if dt < 0.08: return -3
	if dt < 0.12: return 1
	return 0

func _draw_mark2() -> void:
	if t < 4.0 or t > 4.9: return
	var bob := (-1 if int(t * 8.0) % 2 == 0 else 0) + _pop(t - 4.0)
	_draw_glyph(mark2, QUES, Vector2(FEET_X + 8, 262 + bob), 2, Color(1.0, 0.85, 0.15))

# ───────── 3샷: 시계 시점 ─────────
const ARM_IN := 7.05
const TICK_END := 8.45
const SPIN_END := 10.0
const ARM_OUT := 0.55
const WATER_T := 10.75    # 줄눈에서 물이 솟기 시작
const SURGE_T := 11.45    # 물살이 밀려든다
const ZAP_T := 14.55

func _shot3() -> void:
	# 팔을 오른쪽 아래에서 들어 올리고, 보는 동안 숨 쉬듯 한 칸씩 흔들리다가 다시 내린다
	armg.position = Watch.rise(clampf((t - ARM_IN) / 0.6, 0, 1)) + Vector2(0, roundf(sin((t - ARM_IN) * 2.6) * 1.2) if t > ARM_IN + 0.6 else 0.0)
	if t >= SPIN_END: armg.position = (Vector2(250, 340) * pow(clampf((t - SPIN_END) / ARM_OUT, 0, 1), 2.0)).round()
	# 시계 바늘: 처음엔 TIK TIK, 점점 빨라지다 미친 듯이 돈다
	sec_d = 0.0
	if t < 7.7: sec_ang = 0.0
	elif t < TICK_END:
		var n := int((t - 7.7) / 0.45) + 1
		sec_ang = 6.0 * n
		if n != last_tick:
			last_tick = n; _play("res://art/intro/cut2/snd/tik.ogg", -8.0)
	else:
		var u := t - TICK_END
		var v := 160.0 + u * u * 900.0
		sec_d = v * dt_now; sec_ang += sec_d + (rng.randf_range(-9.0, 9.0) if t > 9.2 else 0.0)
		min_ang += sec_d * 0.22
		hr_ang += sec_d * 0.02
		var tk := int(sec_ang / 25.0)
		if tk != last_tick and t < 9.9: last_tick = tk; _play("res://art/intro/cut2/snd/tik.ogg", -10.0, rng.randf_range(0.9, 1.3))
	armg.visible = t < SPIN_END + ARM_OUT
	hands.queue_redraw()
	# 형광등 깜빡임(박자 어긋남): 불이 점점 불안해진다
	var br := 1.0
	if t > 8.5:
		var h := fposmod(sin(floorf(t * 10.0) * 12.9898) * 43758.5453, 1.0)
		var lim := 0.78 if t < WATER_T else (0.90 if t < 13.5 else 0.70)      # 물이 차는 동안은 물이 잘 보이게 덜 깜빡인다
		if h > lim and (t < SURGE_T - 0.1 or t > SURGE_T + 1.0): br = 0.42 if t < WATER_T else 0.58      # 물살이 덮치는 순간은 환하게
	br_now = br
	dust_a = br * (1.0 if t < ZAP_T else 0.0)
	var mat := pov.material as ShaderMaterial
	mat.set_shader_parameter("bright", br)
	mat.set_shader_parameter("tm", t)
	mat.set_shader_parameter("grow", 0.46 * pow(clampf((t - WATER_T) / (SURGE_T - WATER_T + 0.5), 0, 1), 1.4))
	mat.set_shader_parameter("wt", t - SURGE_T)
	# 다리에 닿는 물 높이: 차오르면서 물결 따라 오르내린다
	var ml := legs.material as ShaderMaterial
	var wl := t - SURGE_T; var fr := clampi(int(wl * 30.0 + 0.5), 0, 109); var lr := Vector2.ZERO
	if wl > 0.0:
		var base := 0.10 * smoothstep(0.40, 0.52, wl) + 0.50 * smoothstep(0.55, 2.9, wl)
		for i in 2:
			var key: String = ["l", "r"][i]; lr[i] = maxf(0.0, base + (flood[key][fr] - flood[key + "s"][fr]) * 0.22 * smoothstep(0.42, 0.7, wl))
	level = (lr.x + lr.y) * 0.5
	ml.set_shader_parameter("level", lr.x); ml.set_shader_parameter("level_r", lr.y); ml.set_shader_parameter("bright", br); ml.set_shader_parameter("tm", t)
	_splash(fr if wl > 0.0 else -1)
	armg.modulate = Color(br, br, br); ring.queue_redraw()
	# 물소리: 보글보글 → 쏴아 밀려와 철썩 → 출렁출렁
	if t >= WATER_T and t < ZAP_T and t >= next_water:
		var busy := clampf((t - WATER_T) / 3.0, 0.0, 1.0)
		next_water = t + rng.randf_range(0.24, 0.46) * lerpf(1.2, 0.55, busy)
		_play("res://art/intro/cut2/snd/slosh%d.ogg" % rng.randi_range(1, 4), lerpf(-12.0, -3.0, busy), rng.randf_range(0.85, 1.15))
	if t >= SURGE_T - 0.25: _once("surge", "res://art/intro/cut3/snd/sweep.ogg", -5.0, 0.8)
	if t >= SURGE_T + 0.40: _once("hit", "res://art/intro/cut3/snd/splash.ogg", -3.0, 0.92)
	if t >= SURGE_T + 1.20: _once("hit2", "res://art/intro/cut3/snd/splash.ogg", -8.0, 1.15)
	if t >= SURGE_T + 2.02: _once("hit3", "res://art/intro/cut3/snd/splash.ogg", -7.0, 0.8)
	# 화면 흔들림: 점점 커지고, 물살이 부딪히면 크게 덜컥한다(정수 픽셀)
	jolt = maxf(0.0, jolt - dt_now * 9.0)
	if t > 8.6 and t < ZAP_T:
		var amp := (1 if t < 12.0 else 2) + int(jolt)
		if int(t * 30.0) % 2 == 0 or jolt > 1.0: stage.position = Vector2(rng.randi_range(-amp, amp), rng.randi_range(-amp, amp))
	# 마지막: 형광등이 팍 불꽃 튀며 꺼짐
	if t >= ZAP_T:
		_once("zap", "res://art/intro/cut2/snd/zap.ogg", 0.0)
		if not spark_made:
			spark_made = true
			for i in 46:
				sparks.append([Vector2(180 + rng.randf_range(-14, 14), 4.0), Vector2(rng.randf_range(-90, 90), rng.randf_range(-40, 140)), rng.randf_range(0.25, 0.65)])
	fx.queue_redraw()
	var f := 0.0
	if t >= ZAP_T and t < ZAP_T + 0.05: f = 1.0
	elif t >= ZAP_T + 0.05 and t < ZAP_T + 0.12: f = 0.55
	flash.color = Color(1, 1, 1, f)
	var a := 1.0 - clampf((t - T2) / 0.12, 0, 1)
	if t >= ZAP_T + 0.18: a = 1.0
	fade.color = Color(0, 0, 0, a)

func _line(canvas: CanvasItem, a: Vector2, b: Vector2, th: int, col: Color) -> void:
	var x0 := int(roundf(a.x)); var y0 := int(roundf(a.y)); var x1 := int(roundf(b.x)); var y1 := int(roundf(b.y))
	var dx := absi(x1 - x0); var dy := -absi(y1 - y0); var sx := 1 if x0 < x1 else -1; var sy := 1 if y0 < y1 else -1
	var err := dx + dy
	while true:
		canvas.draw_rect(Rect2(x0, y0, th, th), col)
		if x0 == x1 and y0 == y1: break
		var e2 := 2 * err
		if e2 >= dy: err += dy; x0 += sx
		if e2 <= dx: err += dx; y0 += sy

## 줄눈에서 솟는 물줄기와, 물살이 부츠에 부딪힐 때마다 튀는 물방울
var done_hit := {}
func _splash(fr: int) -> void:
	if t >= WATER_T and t < SURGE_T + 0.35:
		var k := clampf((t - WATER_T) / 0.6, 0, 1)
		for i in SEEP.size():
			if i % 3 != 0 or fposmod(t * 1.7 + i * 0.37, 1.0) > 0.45: continue
			if rng.randf() < k * dt_now * 34.0:
				var a := rng.randf() * TAU; drops.append([SEEP[i], Vector2(cos(a), sin(a)) * rng.randf_range(4, 26), 0.0, rng.randf_range(90, 215) * (0.6 + 0.4 * k), rng.randf_range(0.6, 1.9)])
	for s in 2:
		var key: String = ["lhit", "rhit"][s]; var toe: Vector2 = [Vector2(110, 346), Vector2(248, 362)][s]
		for h in flood[key]:
			if fr < int(h[0]) or fr > int(h[0]) + 3 or done_hit.has(key + str(h[0])): continue
			done_hit[key + str(h[0])] = true; var pw: float = minf(1.0, float(h[1]) * 1.6 + 0.15); jolt = maxf(jolt, 5.0 * pw)
			bursts.append([toe, 0.0, pw])
			for i in int(84 * pw):
				var a := rng.randf_range(-PI * 1.08, PI * 0.08); var sp := rng.randf_range(20, 150) * (0.5 + 0.6 * pw)
				drops.append([toe + Vector2(cos(a) * 25.0, sin(a) * 19.0 + 10.0), Vector2(cos(a), sin(a) * 0.8) * sp, 1.0, rng.randf_range(80, 330) * (0.5 + 0.6 * pw), 0.7 + 3.1 * pow(rng.randf(), 2.2)])
	for d in drops:
		d[0] += d[1] * dt_now; d[2] += d[3] * dt_now; d[3] -= 620.0 * dt_now
		if d[2] <= 0.0 and d[3] < 0.0:
			if t > SURGE_T + 0.2: pops.append([d[0], 0.0])
			d[4] = 0.0
	drops = drops.filter(func(d): return d[4] > 0.0)
	for b in bursts: b[1] += dt_now
	bursts = bursts.filter(func(b): return b[1] < 0.42)
	for p in pops: p[1] += dt_now
	pops = pops.filter(func(p): return p[1] < 0.30)

func _draw_drops() -> void:
	var dim := 0.45 if br_now < 0.9 else 1.0
	for p in pops:
		var r := 1.5 + float(p[1]) * 22.0; var n := int(r * 5.0)
		for q in n: ring.draw_rect(Rect2((p[0] + Vector2(cos(TAU * q / n) * r, sin(TAU * q / n) * r * 0.7)).floor(), Vector2.ONE), Color(0.88, 1.0, 1.0, (0.8 - float(p[1]) * 2.4) * dim))
	for d in drops:
		var z: float = d[2]; var g: Vector2 = d[0]; ring.draw_rect(Rect2((g + Vector2(z * 0.10, z * 0.16)).floor(), Vector2(2, 1)), Color(0.0, 0.12, 0.17, 0.34))

func _draw_air() -> void:
	var c0 := Color(0.95, 1.0, 1.0) if br_now > 0.9 else Color(0.42, 0.50, 0.52); var c1 := Color(0.47, 0.82, 0.90) if br_now > 0.9 else Color(0.20, 0.36, 0.42)
	var c2 := Color(0.72, 0.94, 0.98) if br_now > 0.9 else Color(0.32, 0.45, 0.48)
	for b in bursts:      # 부츠 앞에서 왕관처럼 치솟았다가 찢어져 떨어지는 물
		var u: float = float(b[1]) / 0.42; var up := sin(PI * pow(u, 0.6)) * float(b[2]); var sd: float = b[0].x * 0.31 + float(b[2]) * 9.0; var n := 128; var top := []
		for i in n + 1:
			var a := lerpf(-PI * 1.05, PI * 0.05, float(i) / n); var ln := up * (9.0 + 20.0 * pow(absf(sin(a * 3.1 + sd)), 1.6) + 15.0 * pow(absf(sin(a * 6.7 + sd * 2.1)), 3.0)) * (1.0 - 0.35 * absf(cos(a)))
			top.append([Vector2(b[0].x + cos(a) * (22.0 + 17.0 * u), b[0].y + 13.0 + sin(a) * (16.0 + 13.0 * u)), Vector2(cos(a) * 0.55, -0.90), ln])
		for pass_ in 2:
			for i in n + 1:
				var e: Array = top[i]; var m := int(e[2]); var at: Vector2 = e[0]; var dir: Vector2 = e[1]
				if pass_ == 0:
					var z := at + dir * m; fx.draw_rect(Rect2(floorf(z.x) - 1, floorf(z.y) - 1, 3, 3), c1); continue
				for q in m:
					var f := float(q) / maxf(1.0, e[2])
					if u > 0.42 and f < (u - 0.42) * 1.6 + 0.12 * sin(i * 0.8): continue
					var p := at + dir * q; var hole := sin(i * 0.52 + sd) * sin(q * 0.55 - u * 9.0 + i * 0.11) > 0.62 - u * 0.5
					if hole and f < 0.8: continue
					fx.draw_rect(Rect2(p.floor(), Vector2(2, 1)), c0 if m - q < 4 or (i / 5 + q / 4) % 3 == 0 else c2)
	for d in drops:      # 높이 솟을수록 눈앞에 가까워 커진다
		var z: float = d[2]; var p: Vector2 = d[0] - Vector2(0, z * 0.85) + (d[0] - Vector2(180, 380)) * z * 0.0016; var r := float(d[4]) * (1.0 + z * 0.011); var v: Vector2 = Vector2(d[1].x, d[1].y - d[3] * 0.85) * 0.016
		if r < 1.2: fx.draw_rect(Rect2(p.floor(), Vector2.ONE), c0); fx.draw_rect(Rect2((p - v).floor(), Vector2.ONE), c1); continue
		var n := int(r)
		for y in range(-n - 1, n + 1):
			var hw := int(sqrt(maxf(0.0, (r + 0.4) * (r + 0.4) - (y + 0.5) * (y + 0.5))) + 0.35)
			if hw > 0: fx.draw_rect(Rect2(floorf(p.x) - hw, floorf(p.y) + y, hw * 2, 1), c1)
		fx.draw_rect(Rect2(floorf(p.x) - maxf(1.0, n * 0.7), floorf(p.y) - maxf(1.0, n * 0.8), maxf(1.0, n), maxf(1.0, n * 0.8)).abs(), c0)
		if v.length() > 3.0: fx.draw_rect(Rect2((p - v * 1.2).floor(), Vector2.ONE), c1)

func _draw_hands() -> void:
	Watch.analog(hands, DIAL, hr_ang + 300.0, min_ang + 40.0, sec_ang, sec_d * 0.22, sec_d)

## 다리가 수면을 뚫고 나온 자리에서 퍼지는 물결
const AXIS := [[Vector2(112, 418), Vector2(100, 458), Vector2(78, 508), Vector2(52, 572), Vector2(14, 690)], [Vector2(246, 428), Vector2(258, 466), Vector2(279, 512), Vector2(306, 575), Vector2(342, 690)]]
func _draw_ring() -> void:
	_draw_drops()
	if level <= 0.02: return
	for ax in AXIS:
		var total := 0.0
		for i in 4: total += ax[i].distance_to(ax[i + 1])
		var want := clampf((level - 0.165) / 0.835, 0.0, 1.0) * total
		var c: Vector2 = ax[0]
		for i in 4:
			var l: float = ax[i].distance_to(ax[i + 1])
			if want <= l: c = ax[i].lerp(ax[i + 1], want / l); break
			want -= l
		var r0 := 26.0 + 22.0 * level
		for k in 3:
			var ph := fposmod(t * 0.55 + k / 3.0, 1.0)
			var r := r0 + ph * 30.0
			var col := Color(0.78, 0.97, 0.96, 0.62 * (1.0 - ph) * minf(level * 8.0, 1.0) * (0.42 if br_now < 0.9 else 1.0))
			var n := int(r * 3.2)
			for q in n:
				var a := TAU * q / n
				if sin(a * 5.0 + k * 2.1 + t * 1.3) < -0.35: continue
				ring.draw_rect(Rect2(floorf(c.x + cos(a) * r), floorf(c.y + sin(a) * r * 0.80), 1, 1), col)

func _draw_fx() -> void:
	_draw_air()
	var dt := 1.0 / 30.0
	for s in sparks:
		s[1].y += 300.0 * dt
		s[0] += s[1] * dt
		s[2] -= dt
		if s[2] <= 0.0: continue
		var col := Color(1.0, 0.95, 0.7) if s[2] > 0.3 else Color(1.0, 0.6, 0.15)
		fx.draw_rect(Rect2(floorf(s[0].x), floorf(s[0].y), 2, 2), col)

# ───────── 자막(검은 띠 안, 1080 기준 3배 글자) ─────────
func _draw_caption() -> void:
	if t < 1.7 or t >= T1 - 0.05: return
	var n := mini(int((t - 1.7) / 0.09) + 1, CAP.length())
	if n > 0 and not played.has("b%d" % n):
		played["b%d" % n] = true
		_play("res://art/intro/cut2/snd/blip.ogg", -10.0)
	var s := CAP.substr(0, n)
	var full := font.get_string_size(CAP, HORIZONTAL_ALIGNMENT_LEFT, -1, 48)
	cap.draw_string(font, Vector2(roundf((1080.0 - full.x) / 2.0), 2290.0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 48, Color(1.0, 0.98, 0.88))

## 먼지 레이어: 형광등 빛 속을 천천히 떠도는 1도트 먼지(불 밝기만큼 보임)
func _draw_dust() -> void:
	if dust_a <= 0.01: return
	var r := RandomNumberGenerator.new()
	for i in 34:
		r.seed = 300 + i
		var x := fposmod(r.randf() * W + t * r.randf_range(-3.0, 3.0) + sin(t * 0.7 + i) * 4.0, W)
		var y := fposmod(r.randf() * H + t * r.randf_range(2.0, 6.0), H)
		var a := (0.35 + 0.35 * sin(t * r.randf_range(1.0, 2.5) + i)) * dust_a
		dust.draw_rect(Rect2(floorf(x), floorf(y), 1, 1), Color(1.0, 0.98, 0.85, a))
