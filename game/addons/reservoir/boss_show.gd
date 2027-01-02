extends RefCounted
# 주인전 연출의 지휘자. 등장(3초) → 싸움터로 바뀐 맵과 주인 체력바 → 힘이 1/3 깎일 때마다 분노 → 걷힘.
# 보기만 하는 연출이라 난이도·확률·시간·저장은 건드리지 않는다. 난수도 쓰지 않고 S에는 아무것도 적지 않는다.
const ARENA := preload("res://addons/reservoir/boss_arena.gd")
const ROOMS := 8
const BURST := 1.42      # 등장을 시작한 뒤 싸움터가 터져 나오는 때
const STEPS := [34.0, 67.0]      # 분노가 시작되는 끌어온 거리(되돌아가도 분노는 풀리지 않는다)
const PLACE := ["동네 저수지", "거꾸로 폭포 계곡", "타일 바다", "균열 해역", "심해", "우주 바다", "침식 지대", "오류 구역", "백룸", "정전 구역", "해구", "태고의 바다", "멈춘 미래"]
const LINE := ["용오름이 호수를 집어삼킨다", "붉은 달 아래 폭포가 피로 물든다", "바다가 차올라 신전을 삼킨다", "하늘이 갈라지고 눈이 열린다", "모든 불이 꺼졌다", "별과 바다가 함께 빨려 든다", "풍경이 조각나 떨어진다", "이 구역은 응답하지 않습니다", "불이 꺼질 때마다 가까워진다", "어둠이 통째로 눈을 뜬다", "벽인 줄 알았던 것이 깨어난다", "흩어진 뼈가 다시 모인다", "멈췄던 시계가 거꾸로 돈다"]
const FURY := [["용이 깨어난다", "호수가 하늘로 솟는다"], ["안개 속에서 무언가 본다", "폭포가 거꾸로 울부짖는다"], ["모자이크가 깨어난다", "신전이 무너진다"], ["촉수가 배를 감싼다", "번개가 바다를 찢는다"], ["눈들이 떠오른다", "어둠이 숨을 쉰다"], ["중력이 뒤틀린다", "블랙홀이 커진다"], ["조각이 쏟아진다", "세계가 무너진다"], ["오류가 번진다", "복구할 수 없습니다"], ["한 명이 아니다", "모두 이쪽을 본다"], ["빛이 번져 나간다", "어둠이 타오른다"], ["절벽이 무너진다", "바다가 짓누른다"], ["화산이 포효한다", "하늘이 불타 떨어진다"], ["시간이 끊겨 흐른다", "모든 것이 멈춘다"]]
# [공기 어두움·중간·밝음, 물 어두움·중간·밝음, 테두리(주인의 색), 낚시꾼에게 닿는 빛, 물들이는 세기]
const TONE := [
	["0a1222", "3c5478", "c4dcf0", "04101e", "145078", "7ad8ff", "7ce4ff", "9cb6da", 0.80],
	["16040a", "8c1626", "ff8468", "120308", "7a1226", "ff7a54", "ff6a4a", "ff9c86", 0.88],
	["03161c", "14646c", "9cf4dc", "021016", "0c5660", "7cf0d8", "7cf8e0", "a8dcd8", 0.74],
	["0c0418", "58287c", "ffaee8", "080314", "4a1c78", "ea8cff", "ff8cf0", "c89cf0", 0.76],
	["050806", "3a3f2c", "e8d8a0", "010403", "1c3c30", "c8f08c", "d8ff8c", "a8604c", 0.62],
	["08030e", "5c2a58", "ffc890", "050210", "38206c", "d89cff", "ffb070", "e0a8c0", 0.72],
	["021014", "2a7c80", "d8fff4", "021216", "186068", "a4f4e8", "c8fff6", "94d8d4", 0.86],
	["120818", "7c3c70", "ffe67c", "0a0616", "58306c", "ff70b8", "ff4fa8", "e8b0d0", 0.60],
	["0a0804", "6c5a20", "ffeaa0", "060503", "3c3818", "d8c468", "ffd860", "c8b070", 0.70],
	["03050c", "123a50", "9affea", "01030a", "0c3048", "7cffd8", "8cffe0", "8fb8d8", 0.60],
	["02090e", "1c4c58", "b8f0e8", "01060c", "0c3a4c", "6cd0d8", "ffc05a", "88b4c0", 0.66],
	["12040a", "8c2c14", "ffc858", "0e0408", "64200f", "ff9a3c", "ff9a34", "ffa878", 0.72],
	["04081c", "3c2c86", "ff9ad8", "03061a", "1c3c8c", "7ff0ff", "74ecff", "9cb4f4", 0.62]]
const COIL := ["water", "blood", "glass", "volt", "lamp", "plasma", "tile", "glitch", "gloom", "lamp", "gloom", "plasma", "volt"]      # 몸을 감는 것
const CRY := [["thunder", 0.80], ["cs_pillar", 0.78], ["cs_glass", 0.72], ["thunder", 1.0], ["cs_lamp", 0.72], ["cs_hole", 0.80], ["cs_crack", 0.72], ["cs_crack", 1.25], ["cs_lamp", 0.78], ["cs_lamp", 0.62], ["thunder", 0.55], ["thunder", 0.66], ["cs_crack", 0.90]]
var game
var layer: Node      # 배경 바로 위에 얹는 판
var glass: ColorRect
var stand: Node2D
var behind: Node2D
var which := -1
var mark := -1.0      # 지금 연출하는 겨루기(S.encounter_at)
var on := false
var clock := 0.0
var age := 0.0      # 싸움터가 터져 나온 뒤
var gone := 9.0      # 싸움이 끝난 뒤
var center := Vector2(135, 400)
var hub := Vector2(185, 130)
var rage := 0
var heat := 0.0      # rage를 부드럽게 좇는다
var burst := 9.0      # 분노가 시작된 뒤
var peak := 0.0
var lag := 1.0      # 체력바의 흰 꼬리
var last_hp := 1.0
var hurt := 9.0
var jolt := 0.0
var heard := {}
var debug := {}
static func noise(n: float) -> float: return ARENA.noise(n)
static func out(k: float) -> float: return 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)

# ── 언제, 어디
static func arena_of(m) -> int: return ROOMS if m.rooms.active else (ZONE[int(m.active_region)][m.erosion.here(m)] if m.erosion.here(m) > 0 else clampi(int(m.active_region), 0, 5))
const ZONE := {2: [2, 6, 7], 3: [3, 11, 12], 4: [4, 9, 10]}      # 낚시터의 구역마다 다른 싸움터
static func is_boss(m) -> bool: return m.scene == "fish" and not m.title_open and m.S.get("owner", false) and str(m.S.get("judge", "GREAT")) != "MISS"
## 등장하거나 겨루는 동안. 체력바가 가방·보관통 자리를 쓴다
func fighting(m) -> bool: return is_boss(m) and m.S.phase in ["pre", "fight"]
## 떠올리는 짧은 동안까지 체력바를 남긴다
func holds(m) -> bool: return fighting(m) or (is_boss(m) and m.S.phase == "catch" and float(m.S.t) < float(m.S.get("netEnd", 0.0)))
func intro(m) -> bool: return fighting(m) and m.S.phase == "pre"
func region(m) -> int: return clampi(m.CATALOG.scenery(int(m.S.sp)), 0, 5)
func ink(m) -> Color: return Color(TONE[which][6]) if which >= 0 else Color.WHITE
## 주인은 다른 물고기보다 크게 보인다(보이는 길이만)
func grow_of(m) -> float: return 1.0 if not fighting(m) else [1.18, 1.50, 1.18, 1.0, 1.0, 1.0][region(m)]
## 큰 그림으로 그리는 종(4~6번)은 도트에 맞춘 길이에서 다시 키운다
func grow_art(m) -> float: return 1.0 if not fighting(m) else [1.0, 1.0, 1.0, 1.5, 1.2, 1.2][region(m)]
func cover() -> float: return clampf(age / 0.7, 0.0, 1.0) * (1.0 - clampf(gone / 0.7, 0.0, 1.0)) if which >= 0 else 0.0
func light() -> Color:      # 낚시꾼과 고양이에게 닿는 빛
	return Color.WHITE.lerp(Color(TONE[which][7]), cover() * (0.85 if which != 4 else 1.0)) if which >= 0 else Color.WHITE
func quake() -> Vector2:
	if jolt <= 0.0: return Vector2.ZERO
	return (Vector2(sin(clock * 91.0), cos(clock * 77.0)) * 3.0 * minf(1.0, jolt * 2.2)).round()

func _build(m) -> void:
	if is_instance_valid(glass): return
	game = m
	var native: bool = is_instance_valid(m.text_layer) and m.get_viewport() is SubViewport and m.text_layer.get_viewport() != m.get_viewport()
	if native:
		layer = CanvasLayer.new();layer.layer = -1;m.text_layer.get_viewport().add_child(layer);m.tree_exiting.connect(func(): if is_instance_valid(layer): layer.queue_free(), CONNECT_ONE_SHOT)
	else:
		layer = Node2D.new();layer.z_index = -9;m.add_child(layer)
	layer.name = "BossStage"
	glass = ColorRect.new();glass.name = "BossGlass";glass.mouse_filter = Control.MOUSE_FILTER_IGNORE;glass.material = ShaderMaterial.new();glass.material.shader = load("res://addons/reservoir/boss_stage.gdshader");layer.add_child(glass)
	stand = ARENA.new();stand.name = "BossArena";stand.show_ref = self;stand.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST;layer.add_child(stand)
	behind = ARENA.new();behind.name = "BossSky";behind.show_ref = self;behind.back = true;behind.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST;behind.hide()
func _start(m) -> void:
	_build(m);which = arena_of(m);mark = float(m.S.get("encounter_at", 0.0));on = true;age = 0.0 if m.S.phase == "pre" else 0.7;gone = 0.0;rage = 0;heat = 0.0;burst = 9.0;peak = 0.0;lag = 1.0;last_hp = 1.0;hurt = 9.0;heard = {}
	center = Vector2(150.0, m.WATER + m.oy + 120.0);var t: Array = TONE[which];var mat: ShaderMaterial = glass.material;mat.set_shader_parameter("mode", which);mat.set_shader_parameter("wash", t[8])
	for i in 7:
		var c := Color(t[i]);mat.set_shader_parameter(["air_a", "air_b", "air_c", "sea_a", "sea_b", "sea_c", "rim"][i], Vector3(c.r, c.g, c.b))
	if behind.get_parent() != null: behind.get_parent().remove_child(behind)
	if which < 6: m.environment.shows[which].back.add_child(behind)
	else: layer.add_child(behind)
	behind.visible = which < 6
func stop() -> void:
	which = -1;on = false;mark = -1.0;gone = 9.0;jolt = 0.0
	if is_instance_valid(glass): glass.hide();stand.hide();behind.hide()
func dispose() -> void:
	if is_instance_valid(behind) and behind.get_parent() == null: behind.free()
func _cue(m, key: String, when: bool, sound: String, db: float, pitch: float, buzz := []) -> void:
	if not when or heard.has(key): return
	heard[key] = true
	if sound != "": m.audio_feedback.sound(m, sound, db, pitch)
	if not buzz.is_empty(): m.buzz(buzz)

func update(m, dt: float) -> void:
	clock += dt;jolt = maxf(0.0, jolt - dt)
	if fighting(m):
		if which < 0 or not on or not is_equal_approx(mark, float(m.S.get("encounter_at", 0.0))): _start(m)
	elif which < 0: return
	elif m.scene != "fish" or m.title_open or m.S.phase in ["result", "idle", "cast", "wait", "hook"] and gone > 0.5: stop();return
	else:
		if on: on = false;gone = 0.0;center = m.S.get("lastF", {}).get("p", Vector2(150, m.WATER + 120.0)) + Vector2(m.ox, m.oy)
		gone += dt;lag = maxf(0.0, lag - dt * 1.2)
		if gone > 1.1: stop();return
	burst += dt;hurt += dt;heat = move_toward(heat, float(rage), dt * 1.6)
	if on:
		if m.S.phase == "pre":
			var t: float = m.S.t
			if t >= BURST: age += dt
			_cue(m, "low", t >= 0.05, "tension", -4.0, 0.72, [40, 60, 40]);_cue(m, "pass", t >= 0.45, "cs_wash", -7.0, 0.70);_cue(m, "roar", t >= BURST, CRY[which][0], -1.0, CRY[which][1], [220, 50, 320]);_cue(m, "name", t >= BURST + 0.30, "cs_stamp", -3.0, 0.8, [90])
			if t >= BURST and age < 0.05: jolt = 0.75
		else:
			age += dt;peak = maxf(peak, float(m.S.get("dist", 0.0)))
			var hp := health(m);if hp < last_hp - 0.012: hurt = 0.0
			last_hp = hp;lag = maxf(hp, lag - dt * (0.10 if hurt < 0.35 else 0.45))
			if rage < 2 and peak >= STEPS[rage]: rage += 1;burst = 0.0;jolt = 0.5;m.audio_feedback.sound(m, CRY[which][0], -4.0, CRY[which][1] + 0.12 * rage);m.buzz([120, 40, 160])
	_push(m)
func health(m) -> float: return clampf(1.0 - float(m.S.get("dist", 0.0)) / 100.0, 0.0, 1.0) if m.S.phase == "fight" else (1.0 if m.S.phase == "pre" else 0.0)
func fish_at(m) -> Vector2:      # 화면 왼쪽 위에서 잰 주인 자리
	return m.S.get("lastF", {}).get("p", center - Vector2(m.ox, m.oy)) + Vector2(m.ox, m.oy) if m.S.phase == "fight" else center
func _push(m) -> void:
	var view: Vector2 = m.get_viewport_rect().size;var w: float = m.WATER + m.oy;hub = Vector2(view.x * 0.69, w * 0.40)
	if not (layer is CanvasLayer): layer.position = Vector2(-m.ox, 0.0)
	glass.size = view;var mat: ShaderMaterial = glass.material;var pre: float = float(m.S.t) if intro(m) else BURST
	mat.set_shader_parameter("size", view);mat.set_shader_parameter("water", w);mat.set_shader_parameter("center", center);mat.set_shader_parameter("time", clock);mat.set_shader_parameter("rage", heat);mat.set_shader_parameter("boss", fish_at(m));mat.set_shader_parameter("hub", hub)
	mat.set_shader_parameter("grow", -60.0 if age <= 0.0 else 760.0 * pow(age / 0.62, 1.5));mat.set_shader_parameter("heal", -60.0 if on else 760.0 * pow(gone / 0.9, 1.6))
	mat.set_shader_parameter("dark", smoothstep(0.0, 0.5, pre) if on else 0.0)
	var bright := 0.0;var tint := Color(TONE[which][6]).lerp(Color.WHITE, 0.55)
	if on and age > 0.0 and age < 0.22: bright = 0.75 * (1.0 - age / 0.22)
	if burst < 0.20: bright = maxf(bright, 0.42 * (1.0 - burst / 0.20))
	if which in [0, 3] and age > 1.0 and on:      # 번개가 치는 순간 온 하늘이 밝아진다
		for q in ([[3.4 - heat * 0.8, 0.3]] if which == 0 else [[1.9 - heat * 0.35, 0.1]]):
			var s := fposmod(clock / q[0] + q[1], 1.0) * float(q[0]);if s < 0.16: bright = maxf(bright, 0.20 * (1.0 - s / 0.16))
	mat.set_shader_parameter("flash", Color(tint, bright))
	mat.set_shader_parameter("lamp", 1.0 if which != 8 else (0.34 if noise(floorf(clock * 4.0)) < 0.14 + 0.07 * heat or fposmod(clock, 2.4) < 0.16 else 0.92))
	glass.show();stand.show();stand.queue_redraw()
	if which < 6:
		behind.show();var host: Node2D = behind.get_parent();behind.transform = host.global_transform.affine_inverse();behind.queue_redraw()

# ── 배경에 그리기(boss_arena.gd가 부른다)
func paint(c) -> void:
	if which < 0: return
	var view: Vector2 = game.get_viewport_rect().size;var w: float = game.WATER + game.oy;var a := clampf((age - 0.12) / 0.45, 0.0, 1.0) * (1.0 - clampf(gone / 0.45, 0.0, 1.0) if not on else 1.0)
	if a > 0.0: c.scenery(which, a, heat, clock, w, view)
## 등장: 거대한 그림자가 지나갔다가 정면으로 솟는다. 주인 자신의 그림을 쓴다
func entrance(m) -> void:
	if which < 0 or not intro(m): return
	var t: float = m.S.t;var view: Vector2 = m.get_viewport_rect().size;var w: float = m.WATER + m.oy
	var sp := int(game.S.sp);var rim := Color(TONE[which][6])
	if which == 9 and t < BURST + 0.3: _eyes(m, clampf((t - 0.15) / 0.5, 0.0, 1.0))      # 정전 구역: 어둠 속에서 눈부터 켜진다
	if which == 10 and t < BURST + 0.2: _wall_eye(m, t)
	elif t > 0.30 and t < BURST + 0.05 and which != 9:
		var u := clampf((t - 0.30) / (BURST - 0.30), 0.0, 1.0);if which == 12: u = (floorf(u * 6.0) + smoothstep(0.55, 1.0, fposmod(u * 6.0, 1.0))) / 6.0      # 멈춘 미래: 끊겨서 다가온다
		var at := Vector2(lerpf(view.x - m.ox + 190.0, -210.0 - m.ox, u), w + 142.0 - 26.0 * sin(u * PI))
		_body(m, sp, at, 350.0, t, Color(0.05, 0.07, 0.12, 0.90) if which != 4 else Color(0.16, 0.20, 0.10, 0.95), Vector2(w + 3.0, view.y), 0.09);_body(m, sp, at + Vector2(0, -1.5), 350.0, t, Color(rim, 0.16 if which != 4 else 0.30), Vector2(w + 3.0, view.y), 0.09)
	if t >= BURST:
		var q := t - BURST;var rise := out(q / 0.34);var stay := smoothstep(0.95, 1.55, q);var to := Vector2(230.0, w + 200.0)
		var at := Vector2(146.0, lerpf(view.y + 60.0, w + 128.0, rise)).lerp(to, stay) + Vector2(sin(q * 71.0), cos(q * 63.0)) * 3.0 * maxf(0.0, 1.0 - q / 0.7)
		var long: float = lerpf(236.0, game._fight_body_length(sp, float(game.S.lf), 4) * [1.18, 1.50, 1.18, 0.93, 1.2, 1.2][region(game)], stay)
		aura(m, at, long, 1.0)
		if q < 0.60: _shock(m, at, q / 0.60, 1.45)
		_coil(m, at, long, "back", 1.0)
		if which == 12 and q < 1.0: for i in [4, 3, 2, 1]: _body(m, sp, at + Vector2(-34.0 * i, 8.0 * i) * (1.0 - smoothstep(0.35, 1.0, q)), long, t - i * 0.12, Color(0.45, 0.90, 1.0, 0.16 * (1.0 - q)), Vector2(-INF, INF), 0.05)      # 지나온 시간의 잔상
		_body(m, sp, at, long, t, Color.WHITE, Vector2(-INF, INF), 0.05, 150.0 * pow(1.0 - clampf(q / 0.62, 0.0, 1.0), 2.0) if which == 11 else 0.0);_coil(m, at, long, "front", 1.0)
func _body(m, sp: int, at: Vector2, long: float, t: float, ink: Color, clip: Vector2, wave: float, apart := 0.0) -> void:      # apart: 태고의 주인은 흩어진 뼈가 모여 몸이 된다
	var tex: Texture2D;var from: Rect2;var big: bool = game.rift_art.has_species(sp);var n := 18
	if big: tex = game.rift_art.texture(sp);from = game.rift_art.source_rect(sp, t)
	else: tex = game.fish_tex[sp];from = Rect2(game.fish_used[sp])
	var tall := long * from.size.y / from.size.x
	for i in n:
		var u0 := float(i) / n;var u1 := float(i + 1) / n;var a0: float;var a1: float
		if big: a0 = from.position.x + from.size.x * u0;a1 = from.position.x + from.size.x * u1
		else: a0 = game._fish_texture_u(sp, u0) * tex.get_width();a1 = game._fish_texture_u(sp, u1) * tex.get_width()
		var lift := sin(t * 5.0 - u0 * 4.2) * long * wave * pow(u0, 1.3);var r := Rect2(at.x - long * 0.5 + long * u0, at.y - tall * 0.5 + lift, long / n + 0.26, tall);var s := Rect2(minf(a0, a1), from.position.y, absf(a1 - a0), from.size.y)
		if apart > 0.5: r.position += Vector2(noise(i * 2.7) - 0.5, noise(i * 4.9) - 0.5) * 2.0 * apart
		if r.position.y < clip.x: var cut := clip.x - r.position.y;if cut >= tall: continue
		if r.position.y < clip.x: var cut := clip.x - r.position.y;s.position.y += from.size.y * cut / tall;s.size.y *= 1.0 - cut / tall;r.position.y = clip.x;r.size.y = tall - cut
		if a1 < a0: r = Rect2(r.position + Vector2(0, 0), Vector2(-r.size.x, r.size.y))
		m._ui_texture_rect_region(tex, r, s, ink)

## 해구: 절벽인 줄 알았던 곳이 갈라지며 눈을 뜬다. 눈 한 짝이 화면 폭만 하다
func _wall_eye(m, t: float) -> void:
	var on := clampf((t - 0.25) / 0.55, 0.0, 1.0);var at := Vector2(138.0, m.WATER + m.oy + 128.0) + Vector2(sin(t * 47.0), cos(t * 39.0)) * 1.5 * (1.0 - on);var left := 1.0 - clampf((t - BURST) / 0.2, 0.0, 1.0)
	for i in 14: var n := noise(i * 2.3);var q := fposmod(t * (0.7 + 0.5 * n) + n, 1.0);m._ui_rect(Rect2((at + Vector2((noise(i) - 0.5) * 250.0, -50.0 + q * 210.0)).round(), Vector2.ONE * (1.0 + i % 3)), Color(0.55, 0.72, 0.72, 0.7 * (1.0 - q) * left))      # 벽에서 떨어지는 돌
	m._ui_texture_rect_region(EYE, Rect2((at - Vector2(160, 90)).round(), Vector2(320, 176)), eye_cell(1.0 if on >= 1.0 else on * 0.99, Vector2(320, 176)), Color(1, 1, 1, left))
const EYE := preload("res://art/deep/eye.png")
static func eye_cell(open: float, size: Vector2) -> Rect2: var i := clampi(int(open * 5.99), 0, 5);return Rect2(Vector2(i % 2, i / 2) * size, size)

# ── 겨루는 물고기 둘레(물고기보다 뒤)
func aura(m, at: Vector2, long: float, a: float) -> void:
	var rim := Color(TONE[which][6]);var beat := 0.5 + 0.5 * sin(clock * (3.0 + heat * 1.6));var r := long * (0.62 + 0.05 * beat + 0.05 * heat)
	var glow := Vector2(r * 1.25, r);m._ui_texture_rect(ARENA.sheet("halo_big"), Rect2(at - glow, glow * 2.0), false, Color(rim, a * (0.36 + 0.10 * heat + 0.08 * beat)))
	for i in 18 + int(heat * 9.0):
		var q := fposmod(clock * (0.45 + 0.4 * noise(i)) + noise(i * 1.7), 1.0);var side := -1.0 if i % 2 else 1.0;var spin := noise(i * 3.1) * TAU + clock * (1.6 + 0.6 * heat) * side
		var p := at + Vector2(cos(spin) * long * (0.40 + 0.26 * q), sin(spin) * long * (0.20 + 0.20 * q) - 14.0 * q);var s: float = [0.75, 1.5, 2.25][i % 3];m._ui_rect(Rect2((p * 4.0).round() * 0.25, Vector2(s, s)), Color(rim.lerp(Color.WHITE, 0.45 if i % 3 == 0 else 0.0), a * sin(q * PI)))
## _draw_fight가 물고기를 그리기 직전에 부른다. at은 게임 화면 칸
func under(m, at: Vector2, long: float) -> void:
	if which < 0 or not fighting(m): return
	var p := at + Vector2(0, m.oy)
	if which in [4, 8, 9]: _eyes(m, clampf((age - 0.3) / 0.5, 0.0, 1.0))
	var a := clampf(age / 0.4, 0.0, 1.0);aura(m, p, long, a);_coil(m, p, long, "back", a)
	if burst < 0.62: _shock(m, p, burst / 0.62, 1.0)      # 분노: 물결 고리가 터진다
func _shock(m, p: Vector2, u: float, k: float) -> void:
	var from: Rect2 = ARENA.cell_of("shock", clampi(int(u * 12.0), 0, 11));var size := from.size * 0.75 * k;m._ui_texture_rect_region(ARENA.sheet("shock"), Rect2(((p - size * 0.5) * 4.0).round() * 0.25, size), from, Color(ink(m).lerp(Color.WHITE, 0.25), 1.0))
## 물줄기·유리 조각·번개가 몸 앞뒤로 감긴다. 평소에는 비쳐 보이고 분노할수록 짙어진다
func _coil(m, p: Vector2, long: float, side: String, a: float) -> void:
	var key: String = "coil_%s_%s" % [COIL[which], side];var from: Rect2 = ARENA.cell_of(key, int(clock * (13.0 + 3.0 * heat)));var size := from.size * 0.75 * long * 1.42 / 247.5;var strong := maxf(0.0, 1.0 - burst / 0.9)
	m._ui_texture_rect_region(ARENA.sheet(key), Rect2(((p - size * 0.5) * 4.0).round() * 0.25, size), from, Color(1, 1, 1, a * minf(1.0, (0.80 if side == "back" else 0.52) + 0.14 * heat + strong)))
## 물고기를 그린 바로 다음
func over(m, at: Vector2, long: float) -> void:
	if which >= 0 and fighting(m): _coil(m, at + Vector2(0, m.oy), long, "front", clampf(age / 0.4, 0.0, 1.0))
## 심해와 백룸: 어둠 속에서 눈들이 하나둘 뜬다. 어두운 물을 덮는 그늘보다 앞에 있어야 보인다
func _eyes(m, a: float) -> void:
	var low: float = m.get_viewport_rect().size.y
	for i in 5 + int(heat) * 5:
		var beat := clock / (3.4 + 2.0 * noise(i)) + noise(i * 2.0);var k := floorf(beat);var u := beat - k;var open := clampf(minf(u * 9.0, (0.86 - u) * 9.0), 0.0, 1.0)
		if open <= 0.0: continue
		var from: Rect2 = ARENA.cell_of("gaze", int(open * 11.0));var size: Vector2 = from.size * [0.5, 0.75, 0.75, 1.0][int(noise(i * 7.0) * 3.99)];var at := Vector2(lerpf(4.0, 266.0 - size.x, noise(i * 3.3 + k * 1.7)), lerpf(m.WATER + m.oy + 40.0, low - 80.0, noise(i * 5.9 + k)))
		m._ui_texture_rect_region(ARENA.sheet("gaze"), Rect2(at.round(), size), from, Color(1, 1, 1, a * 0.95) if which == 4 else Color(0.55, 1.0, 0.88, a * 0.95) if which == 9 else Color(1.0, 0.72, 0.42, a * 0.95))

# ── 화면 틀과 글씨
## 분노 글이 떠 있는 동안 그 아래 끝. 겨루기 글은 이보다 위로 올라가지 않는다
func floor_y(m) -> float: return -INF if not fighting(m) else m.top_y + (96.0 if burst < 1.5 else 56.0)
func draw_hud(m) -> void:
	var view: Vector2 = m.get_viewport_rect().size;var t: float = m.S.t if intro(m) else 9.0;var left: float = -m.ox;var wide: float = view.x
	var bars := 1.0 if intro(m) else 1.0 - smoothstep(0.0, 0.5, age - (3.0 - BURST));var tall := roundf(30.0 * out(t / 0.35) * bars)      # 등장하는 동안 위아래가 좁아진다
	if tall > 0.0: m._ui_rect(Rect2(left, 0, wide, m.top_y - 6.0 + tall), Color("06070c"));m._ui_rect(Rect2(left, view.y - 40.0 - tall, wide, 40.0 + tall), Color("06070c"));m._ui_rect(Rect2(left, m.top_y - 6.0 + tall, wide, 1), Color(ink(m), 0.8));m._ui_rect(Rect2(left, view.y - 41.0 - tall, wide, 1), Color(ink(m), 0.8))
	if intro(m): _title(m, t, view);return
	_bar(m, clampf((age - (3.0 - BURST)) / 0.35, 0.0, 1.0) if age < 3.0 else 1.0)
	if burst < 1.5 and rage > 0 and m.S.phase == "fight": _fury(m)
	if m.S.phase == "catch": _word(m, "제압!", Vector2(135, m.top_y + 86.0), 2.0 + 1.6 * pow(1.0 - clampf(gone / 0.16, 0.0, 1.0), 2.0), Color("fff3c8"), clampf((0.9 - gone) / 0.2, 0.0, 1.0))
func _bar(m, k: float) -> void:
	var who := region(m);var hp := health(m);var shake := Vector2(sin(clock * 80.0), 0.0).round() * 2.0 if hurt < 0.18 or burst < 0.4 else Vector2.ZERO
	var at := Vector2(7, m.top_y - 4.0 - 60.0 * (1.0 - out(k))) + shake;var ui = m.owner_ui;ui.load_frames();ui.draw_frame(m, who, 100.0 * hp, at)
	var inner: Rect2 = ui.track_bounds.grow(-1);var tone := ink(m);var full := roundf(inner.size.x * hp)
	m._ui_rect(inner, Color("1c0d14"));m._ui_rect(Rect2(inner.position, Vector2(roundf(inner.size.x * lag), inner.size.y)), Color("fff2d8"))
	if full > 0.0:
		var hot := tone.lerp(Color("ff3a34"), 0.46 * heat);m._ui_rect(Rect2(inner.position, Vector2(full, inner.size.y)), hot);m._ui_rect(Rect2(inner.position, Vector2(full, 1)), hot.lightened(0.45));m._ui_rect(Rect2(inner.position + Vector2(0, inner.size.y - 1.0), Vector2(full, 1)), hot.darkened(0.35))
		if rage > 0: var x := fposmod(clock * 90.0, inner.size.x + 60.0) - 20.0;var a0 := clampf(x, 0.0, full);var a1 := clampf(x + 12.0, 0.0, full);m._ui_rect(Rect2(inner.position + Vector2(a0, 0), Vector2(a1 - a0, inner.size.y)), Color(1, 1, 1, 0.45))
	for s in STEPS: m._ui_rect(Rect2(inner.position.x + roundf(inner.size.x * (1.0 - s / 100.0)), inner.position.y - 1.0, 1, inner.size.y + 2.0), Color("fff0d1") if peak < s else Color("ff5a48"))
	debug = {"hp": hp, "bar": ui.bounds, "arena": which, "rage": rage}
func _title(m, t: float, view: Vector2) -> void:
	var y: float = m.top_y + 118.0;var warn := clampf(t / 0.2, 0.0, 1.0) * (1.0 - clampf((t - BURST + 0.1) / 0.1, 0.0, 1.0))
	if warn > 0.0:      # 경고 띠가 엇갈려 흐른다
		var glow := 0.55 + 0.45 * absf(sin(t * 7.0));m._ui_rect(Rect2(-m.ox, y - 25.0, view.x, 40), Color(0.10, 0.0, 0.02, 0.72 * warn))
		for side in 2:
			var by := y - 27.0 if side == 0 else y + 13.0;var x := -fposmod(clock * 46.0 * (1.0 if side == 0 else -1.0), 16.0) - 16.0;m._ui_rect(Rect2(-m.ox, by, view.x, 5), Color(0.08, 0.0, 0.01, warn))
			while x < view.x + 16.0: m._ui_polygon(PackedVector2Array([Vector2(x - m.ox + 4, by), Vector2(x - m.ox + 12, by), Vector2(x - m.ox + 8, by + 5), Vector2(x - m.ox, by + 5)]), PackedColorArray([Color(1.0, 0.27, 0.20, warn * glow), Color(1.0, 0.27, 0.20, warn * glow), Color(1.0, 0.27, 0.20, warn * glow), Color(1.0, 0.27, 0.20, warn * glow)]));x += 16.0
		_word(m, "주인 출현", Vector2(135, y + 3.0), 1.5, Color("ff5a44").lerp(Color.WHITE, 0.4 * glow), warn);m.encounter.debug = {"title": "경고 · 주인 등장", "level": 5, "age": t, "text_only": false, "bounds": Rect2(60, y - 25.0, 150, 40)}
	var q := t - BURST - 0.24;var a := clampf(q / 0.06, 0.0, 1.0) * (1.0 - clampf((t - 2.76) / 0.2, 0.0, 1.0))
	if a <= 0.0: return
	var name: String = m.FISH_NAME[int(m.S.sp)];var font: Font = m.fonts[3];var fit := minf(2.7, 238.0 / maxf(1.0, font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x));var pop := 1.0 + 1.5 * pow(1.0 - clampf(q / 0.16, 0.0, 1.0), 2.0);var tone := ink(m)
	for i in 5: m._ui_rect(Rect2(-m.ox, y - 50.0 + i * 4.0, view.x, 102.0 - i * 8.0), Color(0.02, 0.02, 0.05, 0.20 * a))
	var arm := roundf(118.0 * out(q / 0.30));for side in [-1.0, 1.0]: m._ui_rect(Rect2(135.0 - arm, y + side * 27.0, arm * 2.0, 1), Color(tone, a));m._ui_rect(Rect2(135.0 + side * arm - 2.0, y - 28.0, 4, 3), Color(tone, a));m._ui_rect(Rect2(135.0 + side * arm - 2.0, y + 26.0, 4, 3), Color(tone, a))
	var home: String = "백룸 %d층의 주인" % int(m.rooms.floor_now) if which == ROOMS else PLACE[which] + "의 주인"
	m._text(home, Vector2(135.0 - 20.0 * (1.0 - out(q / 0.2)), y - 34.0), 11, Color(tone.lerp(Color.WHITE, 0.35), a), true, 236, true);_word(m, name, Vector2(135, y + 11.0), fit * pop, Color.WHITE.lerp(tone, clampf((q - 0.1) / 0.5, 0.0, 0.25)), a, tone.darkened(0.72))
	m._text(LINE[which], Vector2(135, y + 41.0), 10, Color("fff0d1", a * clampf((q - 0.22) / 0.2, 0.0, 1.0)), true, 236, true)
func _fury(m) -> void:
	var a := clampf(burst / 0.06, 0.0, 1.0) * (1.0 - clampf((burst - 1.25) / 0.25, 0.0, 1.0));var pop := 1.0 + 1.2 * pow(1.0 - clampf(burst / 0.14, 0.0, 1.0), 2.0);var y: float = m.top_y + 74.0
	for i in 3: m._ui_rect(Rect2(-m.ox, y - 20.0 + i * 3.0, m.get_viewport_rect().size.x, 40.0 - i * 6.0), Color(0.16, 0.0, 0.02, 0.22 * a))
	_word(m, "분노" if rage == 1 else "폭주", Vector2(135, y + 1.0), 1.7 * pop, Color("ff6a4c") if rage == 1 else Color("ff3a5a"), a);m._text(FURY[which][rage - 1], Vector2(135, y + 16.0), 10, Color("ffe2c8", a), true, 236, true)
func _word(m, value: String, at: Vector2, k: float, tint: Color, a: float, edge := Color("16040a")) -> void:
	if a <= 0.0: return
	var font: Font = m.fonts[3];var x := at.x - font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x * k * 0.5
	for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(1, 2), Vector2(-1, 2)]: m.text_items.append([font, Vector2(x, at.y) + o, value, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(edge, a), k])
	m.text_items.append([font, Vector2(x, at.y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(tint, a), k])
