extends RefCounted
# 겨루는 도중 아주 가끔 벌어지는 뜻밖의 일(v2.36). 낚시터 여섯 곳이 함께 쓰고, 한 판에 많아야 한 번이다. 튜토리얼·주인·백룸·연구실에는 없다.
#   벌어지는 동안 겨루기는 멈추고 화면이 다가가며 느려진다. 끝나면 숨 돌릴 틈을 주고 이어서 겨룬다.
#   꿀꺽: 큰 물고기가 물고 있던 작은 물고기를 삼키고 대신 걸린다. 쌍걸이: 한 마리가 더 물어 둘 다 잡는다. 보물상자: 줄에 걸린 상자를 잡고 나서 연다.
#   거대한 그림자: 고래가 지나가는 동안 물고기가 얼어붙는다. 냥펀치: 고양이가 물고기를 쳐서 띄워 준다. 각성: 등급이 한 칸 오른다. 황금 물고기: 비늘을 두 배로 준다.
const RIG := preload("res://addons/reservoir/fish_rig.gd")
const CHANCE := 0.15      # 한 판에 벌어질 확률. 그냥 지나갈 때마다 CLIMB씩 오르고, 벌어진 뒤 두 판은 쉰다
const CLIMB := 0.02
const WEIGHT := {"gulp": 30, "double": 14, "treasure": 14, "giant": 12, "paw": 12, "awaken": 9, "gold": 9}
const NAME := {"gulp": "꿀꺽!", "double": "쌍걸이!", "treasure": "보물상자!", "giant": "거대한 그림자", "paw": "냥펀치!", "awaken": "각성!", "gold": "황금 물고기!"}
const TELL := {"gulp": "더 큰 물고기가 대신 걸렸어요", "double": "한 마리가 더 물었어요. 잡으면 두 마리 값을 받아요", "treasure": "줄에 상자가 걸렸어요. 잡으면 열어 봐요", "giant": "물고기가 얼어붙었어요. 지금 감아요!", "paw": "고양이가 물고기를 쳐 올려 줬어요", "awaken": "등급이 한 칸 올랐어요", "gold": "잡으면 비늘을 두 배로 받아요"}
const INK := {"gulp": Color("ff6f5e"), "double": Color("8fe0ff"), "treasure": Color("ffd45a"), "giant": Color("a9c4ff"), "paw": Color("ffd9e6"), "awaken": Color("e3b2ff"), "gold": Color("ffdf6a")}
# 카메라 [실제 시간(초), 확대, 시간이 흐르는 빠르기]. 마지막 줄이 끝나는 때다
const SHOT := {
	"gulp": [[0.0, 1.0, 1.0], [0.40, 1.30, 0.50], [0.95, 1.60, 0.26], [1.28, 2.05, 0.10], [1.44, 2.20, 0.05], [1.90, 1.95, 0.22], [2.60, 1.35, 0.60], [3.20, 1.0, 1.0]],
	"double": [[0.0, 1.0, 1.0], [0.45, 1.45, 0.45], [0.80, 1.75, 0.18], [1.05, 1.80, 0.18], [1.50, 1.45, 0.60], [2.00, 1.0, 1.0]],
	"treasure": [[0.0, 1.0, 1.0], [0.55, 1.45, 0.50], [0.95, 1.75, 0.20], [1.35, 1.70, 0.25], [1.80, 1.35, 0.60], [2.30, 1.0, 1.0]],
	"giant": [[0.0, 1.0, 1.0], [0.60, 1.12, 0.55], [1.60, 1.22, 0.38], [2.50, 1.15, 0.45], [3.20, 1.0, 1.0]],
	"paw": [[0.0, 1.0, 1.0], [0.40, 1.35, 0.50], [0.62, 1.60, 0.16], [0.86, 1.60, 0.30], [1.02, 1.80, 0.14], [1.40, 1.45, 0.50], [1.90, 1.0, 1.0]],
	"awaken": [[0.0, 1.0, 1.0], [0.50, 1.55, 0.50], [1.25, 2.10, 0.30], [1.38, 2.20, 0.06], [1.80, 1.80, 0.30], [2.30, 1.30, 0.70], [2.70, 1.0, 1.0]],
	"gold": [[0.0, 1.0, 1.0], [0.50, 1.45, 0.50], [1.00, 1.80, 0.26], [1.50, 1.75, 0.30], [1.95, 1.30, 0.70], [2.40, 1.0, 1.0]]}
const COLS := 20
const HINGE := 6      # 턱이 갈라지는 마디
const WHALE := preload("res://art/bg/spots/fx_whale_swim.png")
const PAW := preload("res://art/fight_fx/paw_big.png")
const CHEST := preload("res://art/pet_hut/prop_chest.png")
var kind := ""      # 지금 벌어지는 일
var beat_ms := 0      # 마지막으로 진행한 때. 다른 창이 떠서 진행이 멈추면 느린 시간과 확대를 바로 푼다
var patience := 500      # 몇 ms까지 기다리나
var t := 0.0      # 벌어진 뒤 실제로 흐른 시간
var plan := ""
var due := 101.0
var chance := CHANCE
var rest := 3      # 처음 몇 판은 겨루기에 익숙해지게 둔다
var force := ""      # 시험·촬영용
var zoom := 1.0
var prey := Vector2.ZERO      # 벌어질 때 물고기가 있던 자리
var span := 40.0      # 그때 몸길이
var bag := {}
var chest := false
var golden := false
var mate := {}      # 쌍걸이로 함께 걸린 물고기 {sp, lf, grade, at, rig}
var rng := RandomNumberGenerator.new()
static func noise(n: float) -> float: return fposmod(sin(n * 127.1 + 11.7) * 43758.5453, 1.0)
static func ease_out(k: float) -> float: return 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)
func span_of(a: float, b: float) -> float: return clampf((t - a) / (b - a), 0.0, 1.0)

# ── 언제 벌어지는지
func fair(m) -> bool: return (preload("res://addons/reservoir/weather.gd").live or force != "") and not m.S.get("tut", false) and not m.S.get("tutFish", false) and not m.S.get("owner", false) and not m.rooms.active and not m.lab.active and not m.tour.active(m) and int(m.S.star) < 4
func roll(m) -> void:
	stop(m);plan = "";due = 101.0;chest = false;golden = false;mate = {}
	if not fair(m): return
	if force != "": plan = force;due = 24.0;return
	rest -= 1
	if rest > 0: return
	if randf() >= chance: chance += CLIMB;return
	var pool: Dictionary = WEIGHT.duplicate()
	if int(m.S.grade) > 1 or int(m.S.star) > 2: pool.erase("gulp")
	if int(m.S.grade) > 3: pool.erase("awaken")
	elif int(m.S.grade) == 3: pool.awaken = 3
	if m.S.get("guest", false): pool.erase("gulp")
	if PetEffects.leader(m.pet_hut) != "": pool.erase("paw")
	var total := 0.0
	for k in pool: total += pool[k]
	var r := randf() * total
	for k in pool:
		r -= pool[k]
		if r < 0.0: plan = k;break
	due = randf_range(24.0, 56.0)
## 몸짓과 급당김이 없는 잠깐 사이에만 끼어든다
func quiet(m) -> bool:
	var s: Dictionary = m.S
	return s.beh in ["swim", "rest"] and float(s.bt) > 0.3 and float(s.get("spikeWarn", 0.0)) <= 0.0 and float(s.spike) <= 0.0 and float(s.get("stunT", 0.0)) <= 0.0 and float(s.get("hypno", 0.0)) <= 0.0 and m.clock > float(s.landUntil) and m.clock > float(s.get("skimEnd", 0.0)) and m.reveal_t <= 0.0 and s.has("lastF") and s.lastF.p.y > m.WATER + 26.0 and not m.lesson_open
## 매 프레임. 벌어지는 중이면 true를 돌려주고 겨루기는 멈춘다
func tick(m, dt: float) -> bool:
	if kind == "":
		if plan == "" or float(m.S.dist) < due or float(m.S.dist) > 80.0 or not quiet(m): return false
		_start(m, plan)
	beat_ms = Time.get_ticks_msec();var was := t;t += minf(0.05, dt / maxf(Engine.time_scale, 0.01));_beats(m, was);_camera(m)
	if t >= float(SHOT[kind][-1][0]): _finish(m)
	return true
func _start(m, k: String) -> void:
	kind = k;beat_ms = Time.get_ticks_msec();t = 0.0;plan = "";due = 101.0;prey = m.S.lastF.p;span = float(m.S.lastF.body_length);bag = {};m.S.twist = k
	if force == "": chance = CHANCE;rest = 3
	m.msg = "";m.TUT.twists = m.TUT.get("twists", {});m.TUT.twists[k] = int(m.TUT.twists.get(k, 0)) + 1
	match k:
		"gulp":
			var jump := 2 if randf() < 0.2 else 1;var star := clampi(int(m.S.star) + jump, 1, 3);var list: Array = m.CATALOG.by_star(int(m.active_region), star);var sp: int = list.pick_random();var lf: float = maxf(m.roll_lf(sp), 0.95)
			bag = {"sp": sp, "star": star, "grade": mini(3, int(m.S.grade) + (2 if randf() < 0.15 else 1)), "lf": lf, "side": 1.0 if prey.x < 176.0 else -1.0}      # side: 덮치러 오는 쪽
			bag.size = m._fight_body_length(sp, lf, star);bag.big = clampf(maxf(bag.size * 1.25, span * 2.3), 90.0, 190.0);bag.eye = _eye(m, sp)
			m.audio_feedback.sound(m, "tw_whale", -16.0, 1.5)
		"double": bag = {"lf": m.roll_lf(int(m.S.sp)), "grade": mini(4, [0, 0, 1, 1, 2].pick_random()), "side": 1.0 if prey.x < 170.0 else -1.0};m.audio_feedback.sound(m, "tw_rush", -12.0, 1.4)
		"giant": m.audio_feedback.sound(m, "tw_whale", -6.0, 0.85)
		"awaken": m.audio_feedback.sound(m, "tw_awaken", -6.0, 1.0)
		"gold": m.audio_feedback.sound(m, "tw_golden", -8.0, 1.0)
	m.buzz([30, 60, 30])
func at_time(was: float, when: float) -> bool: return was < when and t >= when
## 정해진 때에 한 번씩
func _beats(m, was: float) -> void:
	match kind:
		"gulp":
			if at_time(was, 0.72): m.audio_feedback.sound(m, "tw_rush", -5.0, 1.0)
			if at_time(was, 1.36):
				m.audio_feedback.sound(m, "tw_chomp", -1.0, 1.0);m.buzz([180, 40, 120]);m.shake_t = 0.06;bag.eaten = true;m.motion.fx.clear();m.motion.trail.clear();m.motion.ghosts.clear();_swap(m)
				m.motion.size = 1.5;m.motion.cast("shock", prey, {"sc": 0.9, "front": true});m.motion.cast("hit", prey, {"sc": 1.0, "front": true})
			if at_time(was, 1.72): m.audio_feedback.sound(m, "tw_swallow", -3.0, 1.0)
			if at_time(was, 2.15): m.audio_feedback.sound(m, "record", -10.0, 1.0)
		"double":
			if at_time(was, 0.80):
				m.audio_feedback.sound(m, "hook", -5.0, 1.1);m.audio_feedback.sound(m, "tw_paw", -10.0, 1.2);m.buzz([80, 30, 80]);m.motion.cast("hit_blue", prey + Vector2(26.0 * bag.side, 16.0), {"sc": 0.9, "front": true})
				mate = {"sp": int(m.S.sp), "lf": bag.lf, "grade": bag.grade, "star": int(m.S.star), "at": prey + Vector2(34.0 * bag.side, 20.0), "rig": RIG.new()};mate.rig.reset(-bag.side)
		"treasure":
			if at_time(was, 0.95): chest = true;m.audio_feedback.sound(m, "tw_chest", -5.0, 1.0);m.buzz([60, 30, 60, 30, 90]);m.motion.cast("shock_gold", prey + Vector2(0, -30), {"sc": 0.8, "front": true})
		"giant":
			if at_time(was, 2.2): m.S.hypno = 3.4;m.buzz([200])
		"paw":
			for when in [0.62, 1.02]:
				if at_time(was, when): m.audio_feedback.sound(m, "tw_paw", -3.0, 0.95 + when * 0.15);m.buzz([90]);m.shake_t = 0.05;m.S.dist = minf(88.0, float(m.S.dist) + 9.0);m.motion.kick_v = Vector2(70.0, -300.0);m.motion.cast("hit", prey + Vector2(-4, -6), {"sc": 1.0, "front": true})
			if at_time(was, 1.10): m.S.stunT = 1.8
		"awaken":
			if at_time(was, 0.05): m.motion.cast("gather", prey, {"sc": 0.95, "front": true, "ride": true});m.motion.cast("gather", prey, {"sc": 1.2, "front": true, "ride": true, "wait": 0.06})
			if at_time(was, 1.30): m.S.grade = mini(4, int(m.S.grade) + 1);_retune(m);m.buzz([160, 40, 220]);m.shake_t = 0.08;m.motion.cast("shock_gold", prey, {"sc": 1.1, "front": true});m.motion.cast("hit", prey, {"sc": 1.2, "front": true});m.fish_grade_aura.power = 0.0
		"gold":
			if at_time(was, 1.0): golden = true;m.buzz([50, 40, 50, 40, 120]);m.motion.cast("shock_gold", prey, {"sc": 1.0, "front": true})
## 등급이나 물고기가 바뀐 뒤 힘과 빠르기를 다시 맞춘다
func _retune(m) -> void:
	var s: Dictionary = m.S;s.len = m.FISH_LEN[int(s.sp)] * float(s.lf);s.size = 0 if s.lf < 0.9 else (1 if s.lf < 1.15 else (2 if s.lf < 1.35 else 3));s.chaos = (s.star + s.grade) / 8.0;s.F = (s.grade + 0.5) / 4.8;m.FISHING_DIFFICULTY.configure(m)
func _swap(m) -> void:
	var s: Dictionary = m.S;s.sp = bag.sp;s.star = bag.star;s.grade = bag.grade;s.lf = bag.lf;_retune(m)
	if m.rift_art.has_species(int(s.sp)): m.rift_art.silhouette(int(s.sp))
func _finish(m) -> void:
	var k := kind;var s: Dictionary = m.S
	if k == "gulp":
		var c := _home();s.fx = clampf(c.x, 40.0, 245.0);s.fy = c.y;s.dispY = c.y;s.dartX = 0.0;s.dartV = 0.0;s.chargeX = 0.0;s.diveOff = 0.0;s.diveDX = 0.0;s.head = -bag.side;s.pose = {};m.motion.reset();m.motion.rig.reset(-bag.side);s.dist = clampf(float(s.dist) - 8.0, 12.0, 60.0);s.encounter_at = m.clock;m.reveal_t = 0.6;m.reveal_pending = true
	elif k == "awaken": s.encounter_at = m.clock
	stop(m);s.beh = "rest" if k in ["giant", "paw"] else "swim";s.bt = 1.5;s.tension = minf(float(s.tension), 38.0);s.slack = 0.0;s.spikeWarn = 0.0;s.spike = 0.0;s.fakeRest = false;m.show_toast(TELL[k], INK[k].lerp(Color.WHITE, 0.35))
## 화면과 시간을 원래대로. 장면이 바뀌거나 겨루기가 끊겨도 여기로 온다
func stop(m) -> void:
	kind = "";t = 0.0;bag = {};m.motion.pace = 1.0
	if Engine.time_scale != 1.0: Engine.time_scale = 1.0
	if zoom != 1.0: zoom = 1.0;_aim(m, 1.0, Vector2.ZERO)
func guard(m) -> void:
	if kind != "" and (Time.get_ticks_msec() - beat_ms > patience or str(m.S.get("phase", "")) != "fight" or m.scene != "fish" or m.settings_open or m.lesson_open or not m.trans.is_empty()):
		if kind == "gulp" and not bag.get("eaten", false): _swap(m)
		stop(m)

# ── 카메라
func _screen(m) -> Viewport: return m.text_layer.get_viewport() if is_instance_valid(m.text_layer) else null
var shift := Vector2.ZERO
func _aim(m, k: float, focus: Vector2) -> void:
	var root := _screen(m)
	if root == null: return
	if k <= 1.0: shift = Vector2.ZERO;root.global_canvas_transform = Transform2D.IDENTITY;return
	var view: Vector2 = m.get_viewport_rect().size;var f := focus + Vector2(m.ox, m.oy);var c := f.lerp(view * Vector2(0.5, 0.46), smoothstep(1.0, 1.7, k));shift = (c - f * k).clamp(view * (1.0 - k), Vector2.ZERO)
	root.global_canvas_transform = Transform2D(0.0, Vector2(k, k), 0.0, shift)
func _camera(m) -> void:
	var keys: Array = SHOT[kind];var i := 0
	while i < keys.size() - 2 and t > float(keys[i + 1][0]): i += 1
	var a: Array = keys[i];var b: Array = keys[i + 1];var u := smoothstep(0.0, 1.0, clampf((t - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0));zoom = lerpf(a[1], b[1], u);Engine.time_scale = lerpf(a[2], b[2], u);m.motion.pace = 0.62 / Engine.time_scale;_aim(m, zoom, focus_at(m))
func focus_at(m) -> Vector2:
	match kind:
		"gulp": return prey + Vector2(bag.side * lerpf(26.0, 8.0, span_of(0.4, 1.3)), 0.0) if t < 1.36 else prey.lerp(_home(), span_of(1.5, 2.6))
		"treasure": return prey + Vector2(0, -20)
		"paw": return prey + Vector2(-12, -14)
	return m.S.get("lastF", {}).get("p", prey) if kind == "awaken" else prey
## 확대된 화면에서도 제자리에 있는 네모(화면 좌표)
func _fixed(m, r: Rect2, c: Color) -> void: m._ui_rect(Rect2((r.position - shift) / zoom - Vector2(m.ox, 0), r.size / zoom), c)

# ── 그리기 (물 좌표. 글자 층은 oy만큼 아래에 있다)
func _tri(m, order: PackedInt32Array, points: PackedVector2Array, colors: PackedColorArray, uvs: PackedVector2Array, tex) -> void:
	for i in points.size(): points[i] += Vector2(0, m.oy)
	m.ui_commands.append(["triangles", order, points, colors, uvs, tex if tex != null else _blank()])
func _dot(m, p: Vector2, s: float, c: Color) -> void: m._ui_rect(Rect2(((p + Vector2(0, m.oy)) * 4.0).round() * 0.25 - Vector2(s, s) * 0.5, Vector2(s, s)), c)
static var white: ImageTexture
static func _blank() -> Texture2D:
	if white == null: var im := Image.create(2, 2, false, Image.FORMAT_RGBA8);im.fill(Color.WHITE);white = ImageTexture.create_from_image(im)
	return white
static var eyes := {}
## 그림에서 눈이 있을 자리: 코끝에서 조금 들어간 곳의 위쪽 3분의 1
func _eye(m, sp: int) -> float:
	if eyes.has(sp): return eyes[sp]
	var tex: Texture2D = m.rift_art.texture(sp) if m.rift_art.has_species(sp) else m.fish_tex[sp];var im := tex.get_image()
	if im.is_compressed(): im.decompress()
	var from: Rect2 = m.rift_art.source_rect(sp, 0.0) if m.rift_art.has_species(sp) else Rect2(m.fish_used[sp]);var u: float = lerpf(from.position.x, from.end.x, 0.15) / im.get_width() if m.rift_art.has_species(sp) else m._fish_texture_u(sp, 0.15);var x := clampi(int(u * im.get_width()), 0, im.get_width() - 1);var top := -1;var low := -1
	for y in range(int(from.position.y), int(from.end.y)):
		if im.get_pixel(x, y).a > 0.5:
			if top < 0: top = y
			low = y
	eyes[sp] = 0.4 if top < 0 else (lerpf(top, low, 0.34) - from.position.y) / from.size.y;return eyes[sp]
## 입을 벌리는 큰 물고기. nose 코끝, way 가는 쪽(±1), open 입 벌린 정도, bulge 삼킨 것이 지나가는 자리, reveal 코에서 꼬리로 드러난 정도
func maw(m, sp: int, nose: Vector2, long: float, way: float, open: float, roll: float, bulge: float, reveal: float, dark: Color) -> void:
	var tex: Texture2D;var from: Rect2;var us := [];var rift: bool = m.rift_art.has_species(sp)
	if rift: tex = m.rift_art.texture(sp);from = m.rift_art.source_rect(sp, t)
	else: tex = m.fish_tex[sp];from = Rect2(m.fish_used[sp])
	for i in COLS + 1: us.append((from.position.x + from.size.x * i / COLS) / tex.get_width() if rift else m._fish_texture_u(sp, float(i) / COLS))
	var tall := long * from.size.y / from.size.x;var mid := 0.54;var v0 := from.position.y / tex.get_height();var v1 := from.end.y / tex.get_height();var vm := lerpf(v0, v1, mid);var hinge := Vector2(-long * HINGE / COLS, 0.0);var place := Transform2D(roll * way, nose)
	var points := PackedVector2Array();var uvs := PackedVector2Array();var colors := PackedColorArray();var order := PackedInt32Array();var gum := [[], []]
	var put := func(p: Vector2, u: float, v: float, c: Color) -> void: points.append(place * Vector2(p.x * way, p.y));uvs.append(Vector2(u, v));colors.append(c)
	var ink := func(s: float) -> Color:
		var k := clampf((reveal - s) / 0.14, 0.0, 1.0);var edge := exp(-pow((reveal - s - 0.05) / 0.05, 2.0)) if reveal > 0.0 and reveal < 1.25 else 0.0;return dark.lerp(Color.WHITE, k) + Color(1.4, 1.3, 1.0, 0.0) * edge
	for part in 2:      # 위턱과 아래턱
		for i in HINGE + 1:
			var s := float(i) / COLS;var turn := (-0.40 if part == 0 else 0.62) * open * smoothstep(0.0, 1.0, minf(1.0, (HINGE - i) / (HINGE * 0.55)));var x := -long * s;var far := (Vector2(x, -tall * mid if part == 0 else tall * (1.0 - mid)) - hinge).rotated(turn) + hinge;var near := (Vector2(x, 0.0) - hinge).rotated(turn) + hinge;var n := points.size()
			put.call(far, us[i], v0 if part == 0 else v1, ink.call(s));put.call(near, us[i], vm, ink.call(s));gum[part].append(near)
			if i > 0: order.append_array(PackedInt32Array([n - 2, n - 1, n, n - 1, n + 1, n]))
	for i in range(HINGE, COLS + 1):      # 몸통과 꼬리
		var s := float(i) / COLS;var wag := sin(t * 15.0 - s * 5.2) * long * 0.055 * pow((s - 0.25) / 0.75, 1.5) if s > 0.25 else 0.0;var fat := 1.0 + 0.40 * exp(-pow((s - bulge) / 0.10, 2.0)) if bulge > 0.0 else 1.0;var x := -long * s;var n := points.size()
		put.call(Vector2(x, -tall * mid * fat + wag), us[i], v0, ink.call(s));put.call(Vector2(x, tall * (1.0 - mid) * fat + wag), us[i], v1, ink.call(s))
		if i > HINGE: order.append_array(PackedInt32Array([n - 2, n - 1, n, n - 1, n + 1, n]))
	if open > 0.02:      # 입속
		var hole := PackedVector2Array();var tint := PackedColorArray();var list := PackedInt32Array()
		for i in HINGE + 1:
			var deep := float(i) / HINGE
			for part in 2: hole.append(place * Vector2(gum[part][i].x * way, gum[part][i].y));tint.append(Color("a3233f").lerp(Color("14020a"), pow(deep, 0.6)))
			if i > 0: var n := i * 2;list.append_array(PackedInt32Array([n - 2, n - 1, n, n - 1, n + 1, n]))
		_tri(m, list, hole, tint, PackedVector2Array(), null)
	_tri(m, order, points, colors, uvs, tex)
	if open > 0.10:      # 이빨
		var fang := PackedVector2Array();var white := PackedColorArray();var list := PackedInt32Array()
		for part in 2:
			for k in 5:
				var u := 0.12 + k * 0.80;var a: Vector2 = gum[part][int(u)].lerp(gum[part][int(u) + 1], fposmod(u, 1.0));var b: Vector2 = gum[part][int(u + 0.55)].lerp(gum[part][mini(HINGE, int(u + 0.55) + 1)], fposmod(u + 0.55, 1.0));var tip := (a + b) * 0.5 + Vector2(-0.012, 0.050 if part == 0 else -0.044) * long * (1.0 - k * 0.12) * minf(1.0, open * 1.6)
				for q in [a, b, tip]: list.append(fang.size());fang.append(place * Vector2(q.x * way, q.y));white.append(Color("fff8e8") if q != tip else Color("ffffff"))
		_tri(m, list, fang, white, PackedVector2Array(), null)
	if reveal < 0.6 and bag.has("eye"):      # 어둠 속에서 번뜩이는 눈
		var e := place * Vector2((-0.15 * long) * way, (float(bag.eye) - mid) * tall - long * 0.02 * open);var hot := (1.0 - reveal / 0.6) * (0.7 + 0.3 * sin(t * 30.0))
		m._ui_texture_rect(m.environment.glow, Rect2(e + Vector2(0, m.oy) - Vector2(9, 9), Vector2(18, 18)), false, Color(1.0, 0.35, 0.2, hot));_dot(m, e, 2.0, Color(1.0, 0.9, 0.7, hot))
		for q in 5: _dot(m, e + Vector2(-way * (q + 1) * 1.8, -(q + 1) * 0.35), 1.0, Color(1.0, 0.5, 0.3, hot * (0.7 - q * 0.13)))
## 삼킨 물고기의 코끝이 지나는 길
func _nose() -> Vector2:
	var way: float = -bag.side;var long := _long();var goal := prey + Vector2(way * long * 0.17, 1.0);var k := span_of(0.55, 1.36);var after := ease_out(span_of(1.36, 2.3))
	return goal + Vector2(-way * 165.0, 54.0) * (1.0 - pow(k, 1.9)) + Vector2(way * 13.0, -5.0 * sin(after * PI)) * after
func _long() -> float: return lerpf(float(bag.big), float(bag.size), smoothstep(0.0, 1.0, span_of(2.2, 3.1)))
func _home() -> Vector2: return _nose() + Vector2(bag.side * _long() * 0.43, 0.0)
## 낚싯줄이 걸린 입. 삼킨 뒤에는 큰 물고기의 입이다
func eaten() -> bool: return kind == "gulp" and bag.get("eaten", false)
func mouth() -> Vector2: return _nose() + Vector2(bag.side * _long() * 0.05, 1.0)
## 물고기 뒤: 물을 어둡게 하고, 지나가는 고래와 비추는 빛
func behind(m) -> void:
	var view: Vector2 = m.get_viewport_rect().size;var last: float = SHOT[kind][-1][0];var dim := minf(span_of(0.0, 0.45), 1.0 - span_of(last - 0.6, last));_fixed(m, Rect2(Vector2(-12, -12), view + Vector2(24, 24)), Color(0.01, 0.03, 0.10, (0.52 if kind != "gold" else 0.34) * dim))
	match kind:
		"giant":
			var size := Vector2(235, 123) * 1.7;var x := 330.0 - 640.0 * span_of(0.15, 3.1);var frame := int(t * 5.0) % 10;var p := Vector2(x, m.WATER + 26.0 + sin(t * 1.3) * 5.0 + m.oy)
			for off in [[Vector2(5, 7), 0.30], [Vector2.ZERO, 0.90]]: m.ui_commands.append(["region", WHALE, Rect2(p + off[0], Vector2(-size.x, size.y)), Rect2(frame * 235, 0, 235, 123), Color(0.05, 0.10, 0.24, off[1] * dim), false])
			var eye := p + Vector2(235 - 176, [49, 48, 50, 57, 62, 66, 67, 64, 58, 52][frame]) * 1.7;m._ui_texture_rect(m.environment.glow, Rect2(eye - Vector2(15, 12), Vector2(30, 24)), false, Color(0.65, 0.88, 1.0, 0.85 * dim));m._ui_rect(Rect2(eye - Vector2(1.5, 1.0), Vector2(3, 2)), Color(1, 1, 1, dim))
			for i in 26: var s := fposmod(noise(i) + t * 0.42, 1.0);_dot(m, Vector2(x + 40.0 + noise(i + 7.0) * size.x + s * 30.0, m.WATER + 40.0 + noise(i + 3.0) * 170.0 - s * 44.0), 1.0 + float(i % 3), Color(0.70, 0.88, 1.0, 0.45 * (1.0 - s) * dim))
		"gold":
			var on := span_of(0.1, 0.7) * dim
			for q in 3:
				var half: float = [30.0, 19.0, 9.0][q] * (0.8 + 0.2 * sin(t * 6.0 + q));var top := Vector2(prey.x + 34.0, m.WATER + m.oy);var foot := prey + Vector2(0, 40.0 + m.oy)
				m.ui_commands.append(["triangles", PackedInt32Array([0, 1, 2, 0, 2, 3]), PackedVector2Array([top - Vector2(half * 0.4, 0), top + Vector2(half * 0.4, 0), foot + Vector2(half * 1.5, 0), foot - Vector2(half * 1.5, 0)]), PackedColorArray([Color(1, 0.90, 0.50, 0.42 * on), Color(1, 0.90, 0.50, 0.42 * on), Color(1, 0.85, 0.4, 0.0), Color(1, 0.85, 0.4, 0.0)]), PackedVector2Array(), _blank()])
			for i in 34: var s := fposmod(noise(i) + t * 0.5, 1.0);_dot(m, prey + Vector2((noise(i + 5.0) - 0.5) * 74.0, 46.0 - s * 96.0), 1.0 + float(i % 2), Color(1.0, 0.90, 0.5, on * sin(s * PI)))
## 물고기 앞
func front(m, at: Vector2) -> void:
	match kind:
		"gulp": _gulp(m)
		"double":
			if t < 0.80:      # 옆에서 한 마리가 달려든다
				var k := pow(span_of(0.12, 0.80), 1.6);var c := prey + Vector2(34.0 * bag.side, 20.0) + Vector2(150.0 * bag.side, 34.0) * (1.0 - k);maw(m, int(m.S.sp), c - Vector2(bag.side * span * 0.43, 0), span, -bag.side, smoothstep(0.55, 0.9, k) * 0.7, 0.16, 0.0, 2.0, Color.WHITE);_wake(m, c + Vector2(bag.side * span * 0.5, 0), bag.side, 1.0)
		"treasure":
			if t < 0.95: _box(m, _hang(m, at) + Vector2(16.0, 120.0) * pow(1.0 - span_of(0.10, 0.95), 1.6), 0.9 * (1.0 - span_of(0.1, 0.95)), 0.0)
		"paw": _paw(m)
		"awaken":
			var on := span_of(0.2, 1.3) if t < 1.38 else 1.0 - span_of(1.38, 1.8)
			for i in 30: var a := i * 0.618 * TAU;var s := fposmod(noise(i) + t * 1.5, 1.0);var r := (1.0 - s) * (34.0 + 46.0 * noise(i + 2.0)) if t < 1.30 else s * 90.0;_dot(m, at + Vector2(cos(a), sin(a) * 0.8) * r, 1.0 + float(i % 3), Color([Color("e3b2ff"), Color("ffe9a0"), Color.WHITE][i % 3], on * (s if t < 1.30 else 1.0 - s)))
	_lines(m);_bars(m);_shout(m)
func _gulp(m) -> void:
	var way: float = -bag.side;var k := span_of(0.55, 1.36);var nose := _nose();var long := _long()
	if t < 0.5: return
	var open := smoothstep(0.35, 0.92, k) if t < 1.33 else 1.0 - span_of(1.33, 1.385);var roll := -0.30 * (1.0 - k) * way * way if t < 1.36 else -0.10 * sin(span_of(1.36, 2.4) * PI)
	if t > 1.40: open = 0.10 * maxf(0.0, sin((t - 1.4) * 17.0)) * (1.0 - span_of(1.4, 2.1))
	if t < 1.36: _wake(m, nose + Vector2(bag.side * long * 0.9, 6.0), bag.side, 1.8)
	maw(m, int(bag.sp), nose, long, way, open, roll, lerpf(0.10, 0.52, ease_out(span_of(1.62, 2.25))) if t > 1.62 and t < 2.3 else 0.0, 1.3 * span_of(1.95, 2.45), Color(0.11, 0.17, 0.33, 1.0))
	if t > 1.36 and t < 2.2:      # 튀어 나온 비늘과 거품
		var s := t - 1.36
		for i in 44: var a := noise(i) * TAU;var v := 40.0 + 120.0 * noise(i + 9.0);var p := prey + Vector2(cos(a) * v, sin(a) * v * 0.75) * (1.0 - exp(-3.2 * s)) / 3.2 + Vector2(0, -26.0 * s * s if i % 2 else 34.0 * s * s);_dot(m, p, 1.0 + float(i % 4) * 0.75, Color(Color("dff4ff") if i % 2 else Color("ffd9a0"), clampf(1.5 - s * 2.0, 0.0, 1.0)))
	if t > 1.35 and t < 1.47: _fixed(m, Rect2(Vector2(-12, -12), m.get_viewport_rect().size + Vector2(24, 24)), Color(1, 1, 1, 0.85 * (1.0 - span_of(1.37, 1.47))))
## 몸 뒤로 갈라지는 물살
func _wake(m, p: Vector2, side: float, power: float) -> void:
	for i in 22: var s := fposmod(noise(i) + t * 2.4, 1.0);_dot(m, p + Vector2(side * s * 74.0, (noise(i + 4.0) - 0.5) * (14.0 + 34.0 * s) * power), 1.0 + float(i % 3) * 0.75, Color(0.80, 0.94, 1.0, 0.75 * (1.0 - s)))
func _paw(m) -> void:
	var k: float = PAW_SIZE;var size := Vector2(PAW.get_width(), PAW.get_height()) * k;var hit := prey + Vector2(-2, -span * 0.16 - 3.0);var away := Vector2(-150, -176);var pull := 1.0
	if t < 0.62: pull = 1.0 - pow(span_of(0.10, 0.62), 2.6)
	elif t < 0.86: pull = 0.30 * sin(span_of(0.62, 0.86) * PI * 0.5)
	elif t < 1.02: pull = 0.30 * (1.0 - pow(span_of(0.86, 1.02), 2.2))
	else: pull = pow(span_of(1.02, 1.62), 1.7)
	if pull >= 1.0: return
	var tip := hit + away * pull + Vector2(0, m.oy)      # 앞발 끝이 그림의 왼쪽 아래에 있어서 좌우를 뒤집으면 오른쪽 아래가 된다
	m.ui_commands.append(["region", PAW, Rect2(tip - Vector2(size.x * 0.915, size.y * 0.93), Vector2(-size.x, size.y)), Rect2(0, 0, PAW.get_width(), PAW.get_height()), Color.WHITE, false])
const PAW_SIZE := 0.75
## 화면 끝에서 모여드는 줄
func _lines(m) -> void:
	var on: float = {"gulp": minf(span_of(0.6, 1.0), 1.0 - span_of(1.42, 1.8)), "awaken": minf(span_of(0.8, 1.2), 1.0 - span_of(1.4, 1.8)), "double": minf(span_of(0.4, 0.7), 1.0 - span_of(0.9, 1.2)), "paw": minf(span_of(0.45, 0.6), 1.0 - span_of(1.05, 1.3))}.get(kind, 0.0)
	if on <= 0.0: return
	var points := PackedVector2Array();var colors := PackedColorArray();var order := PackedInt32Array();var step := floorf(t * 24.0);var c := focus_at(m)
	for i in 34:
		var a := (i + noise(i + step)) / 34.0 * TAU;var d := Vector2(cos(a), sin(a) * 1.25);var from := lerpf(66.0, 120.0, noise(i * 3.0 + step)) / maxf(1.0, zoom * 0.62);var n := points.size();var side := d.orthogonal() * (1.6 + 2.6 * noise(i + 2.0 + step))
		points.append_array(PackedVector2Array([c + d * from, c + d * 240.0 + side, c + d * 240.0 - side]));colors.append_array(PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.62 * on), Color(1, 1, 1, 0.62 * on)]));order.append_array(PackedInt32Array([n, n + 1, n + 2]))
	_tri(m, order, points, colors, PackedVector2Array(), null)
func _bars(m) -> void:
	var view: Vector2 = m.get_viewport_rect().size;var last: float = SHOT[kind][-1][0];var k := minf(ease_out(span_of(0.0, 0.35)), 1.0 - smoothstep(0.0, 1.0, span_of(last - 0.45, last)));var tall := roundf(58.0 * k)
	for r in [Rect2(-12, -12, view.x + 24.0, tall + 12.0), Rect2(-12, view.y - tall, view.x + 24.0, tall + 12.0)]: _fixed(m, r, Color("05060d"))
	_fixed(m, Rect2(0, tall, view.x, 1.0), Color(INK[kind], 0.7 * k));_fixed(m, Rect2(0, view.y - tall - 1.0, view.x, 1.0), Color(INK[kind], 0.7 * k))
## 가운데에 튀어나오는 큰 글자와 바뀐 물고기 이름
func _shout(m) -> void:
	var when: Array = {"gulp": [1.38, 2.05], "double": [0.82, 1.7], "treasure": [0.97, 2.0], "giant": [1.0, 2.7], "paw": [0.64, 1.6], "awaken": [1.36, 2.3], "gold": [1.0, 2.0]}[kind]
	var top := (Vector2(0, 150.0 if kind != "paw" else 170.0) - Vector2(0, shift.y)) / zoom;var x: float = (m.get_viewport_rect().size.x * 0.5 - shift.x) / zoom - m.ox
	if t >= when[0] and t < when[1]:
		var s: float = t - when[0];var size := (30.0 + 22.0 * maxf(0.0, 1.0 - s / 0.09)) / zoom;var wob := Vector2(sin(t * 70.0), cos(t * 61.0)) * maxf(0.0, 1.0 - s / 0.30) * 2.4;_word(m, NAME[kind], Vector2(x, top.y) + wob, size, INK[kind], clampf((float(when[1]) - t) / 0.18, 0.0, 1.0))
	if kind == "gulp" and t > 2.12 and t < 3.1:
		var on := clampf(minf((t - 2.12) / 0.16, (3.1 - t) / 0.2), 0.0, 1.0);var slide := (1.0 - ease_out((t - 2.12) / 0.3)) * 22.0;_word(m, m.FISH_NAME[int(bag.sp)], Vector2(x + slide, top.y), 22.0 / zoom, Color.WHITE, on);_word(m, "★%d  %s" % [int(bag.star) + 1, m.GRADE_N[int(bag.grade)]], Vector2(x - slide, top.y + 20.0 / zoom), 13.0 / zoom, m.GRADE_C[int(bag.grade)], on)
	if kind == "awaken" and t > 1.55 and t < 2.5: _word(m, m.GRADE_N[int(m.S.grade)], Vector2(x, top.y + 24.0 / zoom), 15.0 / zoom, m.GRADE_C[int(m.S.grade)], clampf(minf((t - 1.55) / 0.12, (2.5 - t) / 0.2), 0.0, 1.0))
func _word(m, text: String, p: Vector2, size: float, ink: Color, seen: float) -> void:
	var i: int = m.fonts.size() - 1;var px: int = m.FONT_PX[i];var k := size / px;var w := maxf(0.5, size * 0.085)      # 확대된 만큼 나눠 그려서 화면에서는 늘 같은 크기로 또렷하다
	for off in [Vector2(-w, 0), Vector2(w, 0), Vector2(0, -w), Vector2(0, w), Vector2(-w, -w) * 0.75, Vector2(w, -w) * 0.75, Vector2(-w, w) * 0.75, Vector2(w, w) * 0.75, Vector2(0, w * 1.9), Vector2.INF]:
		var on: bool = off != Vector2.INF;m.text_items.append([m.fonts[i], p + (off if on else Vector2.ZERO) - Vector2(300.0, 0.0), text, HORIZONTAL_ALIGNMENT_CENTER, 600.0 / k, px, Color(0.05, 0.04, 0.12, seen) if on else Color(ink, seen), k, 0.0, true])

# ── 끝난 뒤에도 남는 것: 줄에 매달린 상자, 함께 걸린 물고기, 금빛
func _hang(m, at: Vector2) -> Vector2:
	var top: Vector2 = m.fish_mouth;var rod: Vector2 = Vector2(top.x, m.WATER) if top.y > m.WATER + 40.0 else top;return top.lerp(rod, minf(0.8, 34.0 / maxf(1.0, top.distance_to(rod)))) + Vector2(0, 0.0 if at.y > m.WATER + 50.0 else 26.0)
func _box(m, p: Vector2, tilt: float, glow: float) -> void:
	p += Vector2(0, m.oy);m._ui_texture_rect(m.environment.glow, Rect2(p - Vector2(26, 22), Vector2(52, 44)), false, Color(1.0, 0.85, 0.4, 0.45 + 0.25 * sin(m.clock * 5.0) + glow));m.ui_commands.append(["region", CHEST, Rect2(((p - Vector2(12, 12) + Vector2(tilt * 6.0, 0)) * 4.0).round() * 0.25, Vector2(24, 24)), Rect2(int(m.clock * 7.0) % 9 * 32, 0, 32, 32), Color.WHITE, false])
func under(m, at: Vector2, face: float, dt: float) -> void:      # 진짜 물고기보다 먼저
	if mate.is_empty() or str(m.S.beh) == "clone": return
	var want := at + Vector2(-face * span * 0.42, 24.0 + sin(m.clock * 2.6) * 3.0);var was: Vector2 = mate.at;mate.at = was.lerp(want, 1.0 - exp(-dt * 5.5));var v: Vector2 = (mate.at - was) / maxf(dt, 0.001);var fast := smoothstep(16.0, 110.0, v.length())
	mate.rig.step(dt, {"head": atan2(v.y, maxf(absf(v.x), 40.0)) * 0.7 * fast, "rate": 10.0, "face": signf(v.x) if absf(v.x) > 26.0 else face, "turn": 9.0, "coil": 0.0, "snap": 150.0, "damp": 15.0, "neck": 0.0, "wave": lerpf(0.20, 0.52, fast), "beat": lerpf(1.5, 4.8, fast), "reach": 0.85, "flick": lerpf(0.5, 1.0, fast), "lag": 0.14})
	var keep_mouth: Vector2 = m.fish_mouth;var keep_aura: Dictionary = m.aura;var long: float = m._fight_body_length(int(mate.sp), float(mate.lf), int(mate.star)) * 0.92
	m._rigged_fish(mate.at, long, int(mate.sp), {"rig": mate.rig, "swim": m.clock + 0.4, "tint": Color(0.90, 0.95, 1.0)}, 0, m.clock * 1000.0, "swim", face);mate.mouth = m.fish_mouth;m.fish_mouth = keep_mouth;m.aura = keep_aura
func over(m, at: Vector2, long: float) -> void:
	if not mate.is_empty() and mate.has("mouth") and str(m.S.beh) != "clone": m._line(m.fish_mouth + Vector2(0, -12), mate.mouth, Color(1, 1, 1, 0.6), 3.0)
	if chest: _box(m, _hang(m, at), sin(m.clock * 2.2) * 0.5, 0.0)
	if golden and m.motion.rig.shape.has("mesh") and not eaten():      # 몸에 금빛을 입히고 빛 한 줄기가 훑고 지나간다
		var mesh: Array = m.motion.rig.shape.mesh;var sp := int(m.S.sp);var shade: Texture2D = m.rift_art.silhouette(sp) if m.rift_art.has_species(sp) else m.fish_silhouette(sp);var gild := PackedColorArray();var n: int = mesh[1].size();var beam := fposmod(m.clock * 0.55, 1.6)
		for i in n: var u := (i / 4 + (1 if i % 4 in [1, 2] else 0)) / float(n / 4);var hot := exp(-pow((u - beam) / 0.09, 2.0));gild.append(Color(1.0, 0.80 + 0.2 * hot, 0.22 + 0.7 * hot, 0.42 + 0.42 * hot))
		m.ui_commands.append(["triangles", mesh[0], mesh[1], gild, mesh[3], shade])
	if golden:
		for i in 9:
			var beat: float = m.clock * 1.3 + noise(i) * 3.0;var n := floorf(beat);var s: float = beat - n;var p := at + Vector2((noise(i * 1.3 + n) - 0.5) * long * 0.9, (noise(i * 2.1 + n) - 0.5) * long * 0.34);var arm := sin(s * PI) * 3.0
			for d in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]: _dot(m, p + d * arm, 1.0, Color(1.0, 0.95, 0.6, sin(s * PI)))
			_dot(m, p, 1.5, Color(1, 1, 1, sin(s * PI)))
func tint(m, c: Color) -> Color:
	if golden: return c * Color(1.25, 1.08, 0.66)
	if kind == "gold" and t > 0.7: return c.lerp(c * Color(1.25, 1.08, 0.66), span_of(0.7, 1.0))
	if kind == "awaken" and t > 0.5: var k := span_of(0.5, 1.3) if t < 1.38 else 1.0 - span_of(1.38, 1.9);return c.lerp(Color(2.4, 2.1, 2.6), k * (0.7 + 0.3 * sin(t * 40.0)))
	return c
## 잡은 순간의 덤. 물고기 값에 맞춰 주므로 뒤로 갈수록 커진다
func settle(m) -> void:
	var price: int = m.fish_price(int(m.S.sp), int(m.S.star), int(m.S.grade), float(m.S.lf));var num := func(v: int) -> String: return m.V.bundle_preview._amount(v)
	if golden: m.gold += price;m.extra("coin_s", "황금 물고기 +%s" % num.call(price), INK.gold)
	if chest:
		var r := randf()
		if r < 0.55: var v := maxi(20, roundi(price * 1.2));m.gold += v;m.extra("coin_s", "보물상자 +%s" % num.call(v), INK.treasure)
		elif r < 0.90: var v := 2 + int(m.active_region) / 2;m.pearl += v;m.extra("pearl_s", "보물상자 +%d" % v, INK.treasure)
		else: m.expedition.data.pouches += 1;m.extra("pouch", "보물상자 · 어혼 주머니 +1", INK.treasure)
		m.S.chest = true
	if not mate.is_empty():
		var w: float = m.W_BASE[int(mate.star)] * pow(float(mate.lf), 3) * m.W_GRADE[int(mate.grade)];var value: int = m.fish_price(int(mate.sp), int(mate.star), int(mate.grade), float(mate.lf))
		m.gold += value;m.extra("coin_s", "쌍걸이 한 마리 더 +%s" % num.call(value), INK.double);var row: Array = m.catch_counts.get(m.fish_key(int(mate.sp)), [0, 0, 0, 0, 0]);row[int(mate.grade)] += 1;m.catch_counts[m.fish_key(int(mate.sp))] = row
	chest = false;golden = false;mate = {}
## 잡은 화면 아래에 쌓이는 덤. 상자가 있으면 떨어져서 열린 다음 덤이 나온다. y = 놓을 자리의 위
func payoff(m, y: float) -> void:
	var list: Array = m.S.get("extras", [])
	if list.is_empty(): return
	var u: float = float(m.S.t) - float(m.S.netEnd) - 0.15;var wait := 0.0;var cx: float = m.VW * 0.5
	if m.S.get("chest", false):
		wait = 0.95;var drop := clampf(u / 0.32, 0.0, 1.0);var hop := absf(sin(clampf((u - 0.32) / 0.22, 0.0, 1.0) * PI)) * 5.0;var foot := y + 46.0 - (1.0 - drop * drop) * 90.0 - hop;var shake := sin(u * 70.0) * 1.5 if u > 0.60 and u < 0.90 else 0.0;var lid := ease_out((u - 0.92) / 0.25);var at := Vector2(roundf(cx + shake) - 24.0, foot - 48.0)
		if u > 0.0:
			if lid > 0.0:      # 벌어진 틈의 빛과 솟는 비늘
				for i in 14: var a := -PI * 0.5 + (i - 6.5) * 0.19 + sin(m.ui_clock * 0.9) * 0.08;var far := (34.0 + 22.0 * noise(i)) * lid;m.ui_commands.append(["triangles", PackedInt32Array([0, 1, 2]), PackedVector2Array([Vector2(cx, foot - 26.0), Vector2(cx, foot - 26.0) + Vector2.from_angle(a - 0.055) * far, Vector2(cx, foot - 26.0) + Vector2.from_angle(a + 0.055) * far]), PackedColorArray([Color(1, 0.92, 0.55, 0.85), Color(1, 0.85, 0.35, 0.0), Color(1, 0.85, 0.35, 0.0)]), PackedVector2Array(), _blank()])
				for i in 16: var s := u - 0.92 - noise(i) * 0.16;var v := Vector2((noise(i + 3.0) - 0.5) * 150.0, -120.0 - 70.0 * noise(i + 8.0));if s > 0.0 and s < 1.1: m._ui_texture(m.icons["coin_s"], (Vector2(cx - 6.0, foot - 34.0) + v * s + Vector2(0, 210.0 * s * s)).round(), Color(1, 1, 1, clampf((1.1 - s) * 4.0, 0.0, 1.0)))
			m._ui_texture_rect_region(CHEST, Rect2(at + Vector2(0, 21), Vector2(48, 27)), Rect2(0, 14, 32, 18))
			if lid > 0.0: m._ui_rect(Rect2(at + Vector2(6, 21.0 - 9.0 * lid), Vector2(36, 9.0 * lid + 2.0)), Color("2a1408"));m._ui_rect(Rect2(at + Vector2(9, 23.0 - 5.0 * lid), Vector2(30, 5.0 * lid)), Color("ffd45a"))
			m._ui_texture_rect_region(CHEST, Rect2(at + Vector2(0, -11.0 * lid), Vector2(48, 21)), Rect2(0, 0, 32, 14))
		if u > 0.92 and not m.S.get("chest_heard", false): m.S.chest_heard = true;m.audio_feedback.sound(m, "tw_chest", -5.0, 1.1);m.buzz([40, 30, 90])
		y += 52.0
	for i in list.size():
		var row: Array = list[i];var on := ease_out((u - wait - i * 0.16) / 0.25)
		if on <= 0.0: continue
		var wide: float = m._text_w(row[1], 11) + 38.0;var r := Rect2(roundf(cx - wide * 0.5 + (1.0 - on) * 30.0), y + i * 26.0, wide, 23.0);m._ui_style_box(m.hud_reference_style, r)
		var pic: Texture2D = m.V.art.get("pouch", m.icons["coin_s"]) if row[0] == "pouch" else m.icons[row[0]];var size := Vector2(15, 15) * Vector2(pic.get_size()) / maxf(pic.get_width(), pic.get_height());m._ui_texture_rect(pic, Rect2((r.position + Vector2(15, 11.5) - size * 0.5).round(), size));m._text(row[1], r.position + Vector2(28, 15), 11, row[2].lerp(Color.WHITE, 0.45))
