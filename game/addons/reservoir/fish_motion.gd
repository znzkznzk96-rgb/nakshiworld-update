extends RefCounted
# 겨루는 물고기의 몸짓 연출(v2.35). 규칙은 moves.gd에 있고, 여기는 보이는 것만 다룬다.
#   몸: 뼈대(fish_rig.gd)에 몸짓마다 자세를 준다. 말았다가 꼬리를 채며 튀어 나가고, 가는 쪽으로 고개를 두고, 머리부터 돌아선다. 크기는 바꾸지 않는다.
#   물: 꼬리로 찬 물이 터지고(launch), 압력이 고리로 퍼지고(shock), 지나간 길에 물띠가 남는다. 그림은 automation/fight_fx/make.py가 만든다.
#   빛: 전조 동안 몸이 손짓 색으로 점점 빠르게 번쩍인다(떼기 산호, 감기 라임, 탭 파랑, 지켜보기 보라).
const CORAL := Color("ff716a")
const LIME := Color("cdff54")
const BLUE := Color("6ac4ff")
const VIOLET := Color("de9aff")
const HAND_COLOR := {"rel": CORAL, "hold": LIME, "pump": LIME, "tap": BLUE, "mash": BLUE, "left": BLUE, "right": BLUE, "look": VIOLET}
const FAST := ["run", "charge", "dive", "skim", "hop", "thrash", "jump"]
const SAND := [Color("e2cc98"), Color("b9b890"), Color("a6dcd6"), Color("c6baf4"), Color("a9b48a"), Color("c6c0fa")]
const RIG := preload("res://addons/reservoir/fish_rig.gd")
const PV := preload("res://addons/reservoir/fx_pvfx_data.gd").DATA
# 효과 그림 [가로, 세로, 기준점 x, y, 장수, 한 장 시간(초)]. 이름이 없으면 fx_pvfx의 것을 쓴다
const SHEETS := {"hit": [80, 80, 40, 40, 7, 0.038], "hit_blue": [80, 80, 40, 40, 7, 0.038], "launch": [128, 76, 112, 38, 12, 0.044], "launch_up": [76, 128, 38, 112, 12, 0.044], "launch_down": [76, 128, 38, 16, 12, 0.044], "shock": [144, 96, 72, 48, 10, 0.040], "shock_gold": [144, 96, 72, 48, 10, 0.040],
	"bow": [36, 56, 20, 28, 4, 0.05], "churn": [104, 76, 52, 38, 8, 0.05], "vortex_back": [128, 60, 64, 30, 8, 0.05], "vortex_front": [128, 60, 64, 30, 8, 0.05], "sand": [136, 68, 68, 60, 14, 0.055],
	"gather": [128, 96, 64, 48, 8, 0.05], "erupt": [160, 132, 80, 66, 11, 0.045], "spray": [84, 50, 70, 44, 6, 0.05], "swipe": [48, 56, 20, 28, 6, 0.036], "fizz": [44, 60, 22, 54, 10, 0.075], "dome": [80, 26, 40, 22, 6, 0.07]}
var rng := RandomNumberGenerator.new()      # 물방울 모양만 정한다. 물고기 뽑기의 난수와 섞이지 않는다
var rig := RIG.new()
var twin := RIG.new()      # 분신이 쓰는 몸. 진짜와 반대로 움직인다
var kick := Vector2.ZERO
var kick_v := Vector2.ZERO
var vel := Vector2.ZERO
var last_at := Vector2.INF
var fx: Array = []
var ghosts: Array = []
var trail: Array = []      # 꼬리가 지나간 길
var twang := 0.0      # 줄이 튕겨 떨리는 세기
var ghost_t := 0.0
var puff_t := 0.0
var was := ""
var phase := 0.0
var tick := 0.0
var beat := 0.0
var side := 1.0
var crest := 0.0      # 물고기 한가운데에서 몸의 꼭대기와 바닥까지. 게이지와 글이 몸을 가리지 않게 쓴다
var keel := 0.0
var size := 1.0      # 큰 물고기일수록 물도 크게 튄다
var tail_at := Vector2.ZERO
var tapped := 0      # 몸을 움찔한 연타 횟수
var pace := 1.0      # 느려진 화면에서도 터지는 그림은 제 빠르기로 넘긴다(fight_twist.gd)
static var art := {}
func reset() -> void:
	rig.reset();twin.reset();kick = Vector2.ZERO;kick_v = Vector2.ZERO;vel = Vector2.ZERO;last_at = Vector2.INF;fx.clear();ghosts.clear();trail.clear();twang = 0.0;was = "";beat = 0.0;tapped = 0;crest = 0.0;keel = 0.0

static func ready(s: Dictionary) -> float: return clampf(1.0 - float(s.get("bt", 0.0)) / maxf(0.01, float(s.get("warningDuration", 1.0))), 0.0, 1.0)
static func ease_in(k: float) -> float: return k * k * (3.0 - 2.0 * k)
static func _span(s: Dictionary) -> float: return clampf(1.0 - float(s.get("bt", 0.0)) / 0.9, 0.0, 1.0)
## 전조에 물고기가 띠는 색. 속임 돌진은 보라라서 눈썰미로 가릴 수 있다
static func signal_color(s: Dictionary) -> Color:
	var beh: String = s.get("beh", "")
	if beh == "feint": return VIOLET
	if beh in ["w_hop", "w_sand"]: return BLUE
	return HAND_COLOR.get(preload("res://addons/reservoir/moves.gd").want(s), CORAL)

## 몸을 한 걸음 진행한다. at은 물고기 한가운데(물 좌표), 돌려주는 값은 그리기에 얹을 것들
func step(m, dt: float, at: Vector2, face: float) -> Dictionary:
	var s: Dictionary = m.S;var beh: String = s.beh;tick += dt
	if last_at == Vector2.INF: last_at = at;rig.reset(face)
	if dt > 0.0: vel = vel.lerp((at - last_at) / dt, 1.0 - exp( - dt * 18.0));last_at = at
	if beh != was: _enter(m, beh, at, face);was = beh
	var k := ready(s);var e := ease_in(k);var big: float = m.move_visual();var speed := vel.length()
	var aim := atan2(vel.y, maxf(absf(vel.x), 30.0)) * smoothstep(12.0, 80.0, speed)      # 가는 쪽으로 고개를 둔다
	var w := {"head": aim * 0.8, "rate": 12.0, "face": face, "turn": 12.0, "coil": 0.0, "snap": 150.0, "damp": 15.0, "neck": 0.0, "wave": 0.22, "beat": 1.4, "reach": 0.85, "flick": 0.55, "lag": 0.15}
	var tk := Vector2.ZERO;var stiff := 220.0
	match beh:
		"swim": tk.y = sin(tick * 1.9) * 4.0 + sin(tick * 3.1) * 1.4;w.head += cos(tick * 1.9) * 0.12
		"rest": tk.y = sin(tick * 1.4) * 2.5 + 3.0;w.head = 0.16 + sin(tick * 1.7) * 0.10;w.coil = -0.55 + sin(tick * 2.2) * 0.12;w.wave = 0.10;w.beat = 0.7;w.flick = 0.35;w.snap = 60.0;w.damp = 9.0
		"tired": tk.y = 6.0 + sin(tick * 2.0) * 2.5;w.head = 0.62 + sin(tick * 2.4) * 0.22;w.coil = -0.95 + sin(tick * 3.1) * 0.20;w.wave = 0.12;w.beat = 0.6;w.snap = 50.0;w.damp = 8.0
		"tell":      # 달아날 쪽으로 돌아서서 몸을 활처럼 만다
			w.face = 1.0;w.head = -0.10 * e;w.coil = 2.15 * e + sin(tick * 62.0) * 0.10 * k * k;w.neck = -0.20 * e;w.wave = 0.05;w.flick = 0.10;w.snap = 170.0;w.damp = 20.0;tk = Vector2( - 15.0 * e * big, 4.0 * e)
		"run": w.head = aim * 1.05;w.wave = 0.62;w.beat = 5.4;w.reach = 0.80;w.flick = 1.05;w.lag = 0.10;w.snap = 420.0;w.damp = 17.0;w.turn = 13.0;w.rate = 18.0;stiff = 60.0      # 튀어 나간 만큼 뒤로 끌려오지 않게 천천히 풀린다
		"feint":      # 마는 시늉만 하다가 힘을 뺀다
			var p := sin(minf(1.0, _span(s) * 1.5) * PI);w.face = 1.0;w.coil = 1.5 * p;w.wave = 0.08;tk.x = -9.0 * p
		"turn":      # 돌아서서 고개를 숙이고 꼬리를 세운다
			var low := smoothstep(0.35, 0.95, k);w.head = 0.34 * low + sin(tick * 15.0) * 0.10 * low;w.coil = 1.25 * low;w.neck = 0.25 * low;w.wave = 0.10 + 0.20 * low;w.beat = 4.0;w.flick = 0.9;tk = Vector2(9.0 * e * big, -3.0 * e)
		"charge": w.head = aim;w.wave = 0.50;w.beat = 6.2;w.reach = 0.7;w.flick = 1.0;w.lag = 0.08;w.snap = 420.0;w.damp = 17.0;stiff = 60.0
		"nose":      # 꼬리를 치켜들며 고개를 물속으로 박는다
			w.head = 1.05 * e;w.coil = -0.75 * e;w.wave = 0.38;w.beat = 3.4;w.flick = 0.9;tk.y = -13.0 * e * big
		"dive": w.head = maxf(aim, 0.55 + 0.75 * smoothstep(0.0, 90.0, vel.y));w.wave = 0.58;w.beat = 5.6;w.flick = 1.0;w.lag = 0.11;w.snap = 380.0;w.damp = 17.0;w.rate = 14.0
		"rise": w.head = -1.05 * smoothstep(0.0, 0.7, k);w.wave = 0.50;w.beat = 4.8;w.flick = 1.0;w.coil = 0.45 * e
		"jump":      # 물 밖에서는 몸을 좌우로 크게 튕긴다
			var u := clampf(float(s.jumpT) / maxf(0.1, float(s.get("jumpDuration", 1.2))), 0.0, 1.0);w.head = aim * 1.05;w.coil = 1.75 * sin(tick * 17.0) * sin(PI * minf(1.0, u * 1.15));w.wave = 0.10;w.flick = 0.4;w.snap = 460.0;w.damp = 19.0;w.lag = 0.09;w.rate = 16.0
		"w_sulk": w.head = 0.42 * e;w.coil = -0.45 * e;w.wave = 0.30;w.beat = 2.6
		"sulk":      # 배를 깔고 버틴다. 감으면 머리만 들린다
			w.head = 0.06;w.neck = -0.95 + sin(tick * 58.0) * 0.07 if m.holding else -0.22 + sin(tick * 3.0) * 0.06;w.coil = -0.30;w.wave = 0.34 if m.holding else 0.12;w.beat = 5.0 if m.holding else 1.2;w.snap = 260.0;tk = (Vector2(-4.0, -1.0) if m.holding else Vector2.ZERO) - Vector2(0, 11.0 * float(s.get("pumps", 0)) / m.moves.pumps_needed(s))      # 감을 때마다 조금씩 바닥에서 떨어진다
		"w_circle": w.neck = sin(k * TAU * 1.5) * 0.55 * e;w.head = 0.20 * e;w.coil = sin(k * TAU * 1.5 + 1.0) * 0.8 * e
		"circle": w.head = clampf(aim, -0.9, 0.9);w.wave = 0.36;w.beat = 3.6;w.flick = 1.0;w.coil = 0.55 * signf(cos(float(s.circA)));w.snap = 110.0;w.turn = 10.0;w.lag = 0.18
		"w_thrash": w.wave = 0.20 + 0.30 * e;w.beat = 9.0;w.reach = 1.5;w.flick = 0.7;w.head = sin(tick * 31.0) * 0.10 * e
		"thrash":      # 활처럼 이쪽저쪽으로 몸을 꺾는다
			if m.moves.thrashing(s):
				var flip := signf(sin(tick * 19.0));w.coil = 2.5 * flip;w.neck = -0.55 * flip;w.head = 0.55 * flip;w.wave = 0.10;w.snap = 620.0;w.damp = 21.0;w.rate = 22.0;w.lag = 0.06;stiff = 420.0;tk = Vector2(sin(tick * 23.0) * 7.0, -flip * 7.0) * big
			else: w.coil = -0.35;w.wave = 0.16;w.head = 0.12
		"w_glitch": w.coil = 0.0;w.wave = 0.0;w.beat = 0.0;w.flick = 0.0;tk = Vector2(signf(sin(tick * 71.0)) * 3.0 * e, 0.0)      # 몸이 굳으며 옆으로 떨린다
		"glitch":
			w.coil = 0.0;w.wave = 0.0;w.beat = 0.0;w.flick = 0.0;w.head = 0.0
			if m.moves.glitching(s): stiff = 700.0;tk = Vector2(rng.randf_range(-11.0, 11.0), rng.randf_range(-3.0, 3.0)) if int(tick * 24.0) % 2 == 0 else Vector2.ZERO
		"w_skim": w.face = float(s.get("skimDir", 1));w.head = -0.38 * e;w.coil = 1.7 * e;w.wave = 0.14;tk.x = - float(s.get("skimDir", 1)) * 12.0 * e
		"skim": w.head = -0.14 + sin(tick * 27.0) * 0.07;w.wave = 0.60;w.beat = 7.5;w.flick = 1.0;w.lag = 0.08;tk.y = -5.0 - absf(sin(tick * 13.5)) * 4.0;w.snap = 380.0;w.damp = 18.0
		"w_clone": tk.x = sin(tick * 44.0) * 4.0 * e;w.wave = 0.30;w.beat = 5.0
		"clone":
			if s.get("cloneSub", "rest") == "run": w.wave = 0.60;w.beat = 5.2;w.flick = 1.0
			else: w.wave = 0.10;w.beat = 0.8;w.coil = -0.4
		"w_hop": tk.y = - absf(sin(k * PI * 3.0)) * 9.0;w.coil = 0.9 * absf(sin(k * PI * 3.0));w.wave = 0.4;w.beat = 4.0
		"hop": var p: float = m.moves.hop_step(s, float(s.hopT)).y;w.head = aim;w.coil = -1.5 * sin(p * PI);w.wave = 0.25;w.beat = 5.0;w.flick = 0.9;w.lag = 0.08;w.rate = 20.0;w.snap = 420.0;w.damp = 20.0
		"w_gather": w.coil = 1.9 * e;w.wave = 0.10;tk.x = 4.0 * e;w.snap = 90.0
		"gather":      # 몸을 초승달처럼 말고 떨다가 한 번에 편다
			var g: float = float(s.gaT) / m.moves.gather_end(s)
			if g < 1.0: w.coil = 2.55 + 0.35 * g + sin(tick * lerpf(30.0, 74.0, g)) * 0.16 * g;w.neck = 0.35;w.wave = 0.03;w.flick = 0.1;w.snap = 200.0;w.damp = 18.0;tk = Vector2(sin(tick * 47.0), cos(tick * 39.0)) * 2.4 * g * g
			else: w.wave = 0.60;w.beat = 5.5;w.flick = 1.0;w.snap = 460.0;w.damp = 15.0;stiff = 420.0;tk = Vector2(38.0 * big * (1.0 - clampf((g - 1.0) * 2.4, 0.0, 1.0)), 6.0)
		"w_tug": w.face = 1.0;w.head = 0.25 * e;w.neck = -0.50 * e;w.wave = 0.40;w.beat = 3.0;tk = Vector2(10.0 * e, 4.0 * e)
		"tug":      # 등을 돌리고 줄을 끌고 간다. 머리는 줄에 당겨 젖혀진다
			var gap: float = clampf((float(s.tension) - m.moves.tug_center(s)) / 30.0, -1.0, 1.0);var pump := sin(tick * 11.0)
			w.face = 1.0;w.head = 0.34 + 0.10 * pump;w.neck = -0.85 - 0.30 * gap;w.coil = 0.75 * pump;w.wave = 0.46;w.beat = 3.5;w.flick = 1.1;w.snap = 300.0;tk = Vector2(10.0 - gap * 17.0 * big + pump * 2.5, 4.0 + sin(tick * 9.0) * 1.5)
		"w_shake": w.neck = sin(k * PI * 5.0) * 0.85 * e;w.coil = - sin(k * PI * 5.0) * 0.7 * e;w.snap = 300.0
		"shake":      # 머리를 채찍처럼 휘두르고 꼬리는 반대로 버틴다
			stiff = 460.0;w.snap = 480.0;w.damp = 19.0
			if int(s.shI) >= 0:
				var u: float = clampf(float(s.shT) / m.moves.sway(s), 0.0, 1.0);var swing: float = sin(minf(1.0, u * 2.6) * PI * 0.5) * (1.0 - smoothstep(0.72, 1.0, u))
				if s.shDone: swing *= -0.5 if float(s.get("hitAt", -9.0)) > m.clock - 1.0 else 1.0
				tk = Vector2( - float(s.shSide) * 28.0 * swing, sin(tick * 18.0) * 2.0);w.neck = - float(s.shSide) * 1.25 * swing + sin(tick * 36.0) * 0.22 * swing;w.coil = float(s.shSide) * 1.35 * swing
		"w_sand": w.head = -0.30 * e;w.coil = -0.9 * e;w.wave = 0.55;w.beat = 3.6;w.flick = 1.2;tk.y = 4.0 * e
		"sand": w.wave = 0.42;w.beat = 3.0;w.flick = 1.1;w.head = 0.12
		"beat": w.wave = 0.30;w.beat = 2.6
		"storm": w.wave = 0.30;w.beat = 4.0;w.snap = 380.0;w.damp = 14.0
	if m.moves.is_warning(beh) and k > 0.55: tk += Vector2(sin(tick * 61.0), cos(tick * 53.0)) * (k - 0.55) * 2.8      # 터지기 직전의 떨림
	rig.step(dt, w)
	if beh == "clone":
		var calm: bool = s.get("cloneSub", "rest") == "run";w.wave = 0.10 if calm else 0.60;w.beat = 0.8 if calm else 5.2;w.flick = 0.4 if calm else 1.0;w.coil = -0.4 if calm else 0.0;twin.step(dt, w)
	var left := dt
	while left > 0.0:
		var h := minf(left, 1.0 / 60);left -= h;kick_v += ((tk - kick) * stiff * 0.8 - kick_v * 20.0) * h;kick += kick_v * h
	if rig.shape.has("up"):
		size = clampf(float(rig.shape.L) / 46.0, 0.75, 1.6)
		crest = move_toward(crest, rig.shape.up, dt * (150.0 if rig.shape.up > crest else 22.0)) if crest > 0.0 else float(rig.shape.up);keel = move_toward(keel, rig.shape.down, dt * (150.0 if rig.shape.down > keel else 22.0))
	twang = maxf(0.0, twang - dt * 2.6);phase = k
	_carry(m, dt, at + kick, k)
	return {"at": kick, "rig": rig, "tint": _tint(m, s, k)}

func _tint(m, s: Dictionary, k: float) -> Color:
	var beh: String = s.beh
	var c: Color = signal_color(s);var on := 0.0
	if m.moves.is_warning(beh): on = 1.0 if fposmod(k * (1.0 + k) * 2.6, 1.0) < 0.36 or k > 0.92 else 0.0      # 뒤로 갈수록 빨리 번쩍인다
	elif beh == "feint": on = 0.7 if fposmod(_span(s) * 3.0, 1.0) < 0.3 else 0.0
	elif beh == "gather" and float(s.gaT) < m.moves.gather_end(s): on = float(s.gaT) / m.moves.gather_end(s) * (0.6 + 0.4 * sin(tick * 24.0));c = Color("ffe08a")
	elif beh == "sand" and float(s.saT) >= float(s.saAt): on = 1.0;c = BLUE
	elif beh == "sand": return Color.WHITE.lerp(Color(sand_ink(m).darkened(0.35), 1.0), minf(1.0, float(s.saT) * 2.5))      # 모래 빛깔로 숨는다
	if on <= 0.0: return Color.WHITE
	return Color.WHITE.lerp(Color(0.95 + c.r * 1.05, 0.95 + c.g * 1.05, 0.95 + c.b * 1.05), on)

## 오류 몸짓: 떠난 자리에 청록·자홍 잔상을 남기고 새 자리에서 터진다
func blink(m, to: Vector2) -> void:
	if rig.shape.has("mesh"): _ghost(m, Color(0.25, 0.95, 1.0, 0.8), 0.42, Vector2(-26, 0));_ghost(m, Color(1.0, 0.25, 0.6, 0.8), 0.42, Vector2(26, 0))
	last_at = Vector2.INF;kick = Vector2.ZERO;kick_v = Vector2.ZERO;trail.clear();cast("shock", to, {"sc": 0.7});cast("hit", to, {"sc": 0.7, "front": true, "tint": Color(0.7, 1.0, 1.0)});m.shake_t = maxf(m.shake_t, 0.12);twang = 1.0
## 효과 하나를 튼다. opt: flip 좌우, sc 크기(칸), tint 색, front 물고기 앞, ride 물고기를 따라감, wait 늦게 시작
func cast(key: String, p: Vector2, opt := {}) -> void:
	if fx.size() > 26: return
	fx.append({"key": key, "p": p, "t": - float(opt.get("wait", 0.0)), "flip": opt.get("flip", false), "sc": float(opt.get("sc", 0.75)) * size, "tint": opt.get("tint", Color.WHITE), "front": opt.get("front", false), "ride": opt.get("ride", false)})
## 꼬리로 물을 찬 순간. dir = 물고기가 나가는 쪽
func burst(m, dir: Vector2, power := 1.0) -> void:
	var sc := 0.75 * power
	if absf(dir.x) > absf(dir.y): cast("launch", tail_at, {"flip": dir.x < 0, "sc": sc})
	else: cast("launch_up" if dir.y > 0 else "launch_down", tail_at, {"sc": sc})
	twang = 1.0;m.shake_t = maxf(m.shake_t, 0.08)
func _surface(m, x: float) -> Vector2: return Vector2(x, m.WATER)

## 상태가 바뀌는 순간의 한 방
func _enter(m, beh: String, at: Vector2, face: float) -> void:
	if was == "": return
	var big: float = m.move_visual();beat = 0.0
	match beh:
		"run": rig.coil_v = -52.0;kick_v = Vector2(270.0 * big, -30.0);burst(m, Vector2.RIGHT, 1.0);cast("shock", at, {"sc": 0.62});m.hitstop = maxf(m.hitstop, 0.035)
		"charge": rig.coil_v = -44.0;kick_v = Vector2(-250.0 * big, 0);burst(m, Vector2.LEFT, 1.0);cast("shock", at, {"sc": 0.62});m.hitstop = maxf(m.hitstop, 0.035)
		"dive": rig.coil_v = 34.0;kick_v = Vector2(0, 270.0 * big);burst(m, Vector2.DOWN, 1.0);cast("shock", at, {"sc": 0.55})
		"rise": cast("fizz", at, {})
		"jump": rig.coil_v = 26.0;cast("dive", _surface(m, at.x), {"sc": 1.25});cast("launch_down", _surface(m, at.x) + Vector2(0, 6), {"sc": 0.6});twang = 1.0;_shed(m, at, 16)
		"skim": rig.coil_v = -44.0;kick_v = Vector2(face * 200.0 * big, 0);cast("dive", _surface(m, at.x), {"sc": 1.0});burst(m, Vector2(face, 0), 0.8)
		"hop": cast("dive", _surface(m, at.x), {"sc": 0.9});twang = 0.7
		"thrash": rig.coil_v = 60.0;cast("shock", at, {"sc": 0.8});m.shake_t = maxf(m.shake_t, 0.1);twang = 1.0
		"sulk": cast("sand", Vector2(at.x - 8, m.bed_y()), {"tint": sand_ink(m), "front": true, "sc": 0.62});cast("sand", Vector2(at.x + 12, m.bed_y()), {"tint": sand_ink(m).darkened(0.10), "sc": 0.7, "flip": true, "wait": 0.05});m.shake_t = maxf(m.shake_t, 0.1)
		"sand": cast("sand", Vector2(at.x - 8, m.bed_y()), {"tint": sand_ink(m), "front": true, "sc": 0.9});cast("sand", Vector2(at.x + 16, m.bed_y()), {"tint": sand_ink(m).darkened(0.08), "front": true, "flip": true, "wait": 0.10, "sc": 0.9})
		"circle": cast("shock", at, {"sc": 0.5})
		"clone": cast("shock", at, {"sc": 0.8, "tint": Color(1.0, 0.72, 1.0)});cast("star", at, {"sc": 0.75, "front": true})
		"tug": rig.coil_v = -30.0;burst(m, Vector2.RIGHT, 0.7);twang = 1.0
		"rest": rig.coil_v = -9.0;if was in FAST: cast("fizz", at + Vector2(face * 12, -2), {"sc": 0.9})
		"tired": rig.coil_v = -26.0;kick_v = Vector2(0, 90.0);cast("shock_gold", at, {"sc": 0.9});cast("fizz", at, {"sc": 1.1, "front": true});cast("star", at + Vector2(0, -14), {"sc": 0.9, "front": true})

## 손을 맞춘 순간: 물고기가 이쪽으로 홱 끌려온다
func hit(m, tier: int) -> void:
	var c: Vector2 = m.S.get("lastF", {}).get("p", Vector2(135, m.WATER + 60));var jaw: Vector2 = m.fish_mouth if m.fish_mouth.distance_to(c) < 90.0 else c
	kick_v += Vector2(-110.0 - 60.0 * tier, -50.0);rig.neck_v -= 11.0 + 5.0 * tier;rig.coil_v += 14.0 + 8.0 * tier;twang = 1.0
	cast("hit" if tier > 0 else "hit_blue", jaw, {"front": true, "sc": [0.45, 0.55, 0.68][tier] / sqrt(size)});cast("shock_gold" if tier == 2 else "shock", c, {"sc": [0.42, 0.55, 0.72][tier] / sqrt(size)})
	if tier == 2: m.hitstop = maxf(m.hitstop, 0.06)
## 착수: 왕관처럼 솟는 물기둥과 물에 퍼지는 고리
func splash(m, x: float, power: float) -> void:
	cast("splash", _surface(m, x), {"sc": 1.05 * power});cast("ring", _surface(m, x), {"sc": 0.8 * power, "wait": 0.06});twang = 0.8
	for i in 3: m.ripples.append({"x": x, "t0": m.clock + i * 0.09, "w0": 5.0, "spd": 30.0 * power + 8.0 * i, "a": 0.75, "dur": 0.8})
static func sand_ink(m) -> Color: return SAND[clampi(int(m.active_region), 0, 5)]
## 몸에서 떨어지는 물방울
func _shed(m, at: Vector2, count: int) -> void:
	for i in count:
		if m.parts.size() > 130: return
		var life := rng.randf_range(0.45, 0.8);m.parts.append({"kind": "drop", "p": Vector2(at.x + rng.randf_range(-12, 12), minf(at.y + rng.randf_range(-6, 6), m.WATER - 1)), "v": Vector2(rng.randf_range(-60, 60), rng.randf_range(-70, 10)), "life": life, "max": life, "col": Color(0.88, 0.96, 1.0), "ph": 0.0, "sz": 1})

## 따라다니는 것들: 물띠, 잔상, 되풀이되는 효과
func _carry(m, dt: float, at: Vector2, k: float) -> void:
	var s: Dictionary = m.S;var beh: String = s.beh;var speed := vel.length()
	for f in fx: f.t += dt * pace
	fx = fx.filter(func(f): return f.t < _length(f.key))
	for g in ghosts: g.t += dt;g.off += g.v * dt
	ghosts = ghosts.filter(func(g): return g.t < g.life)
	tail_at = rig.shape.get("tail", at)
	var bursting: bool = beh == "gather" and float(s.gaT) > m.moves.gather_end(s);var wild: bool = beh == "thrash" and m.moves.thrashing(s);var torn: bool = beh == "glitch" and m.moves.glitching(s)
	for t in trail: t.t += dt
	trail = trail.filter(func(t): return t.t < 0.42)
	if speed > 55.0 or bursting or beh in ["charge", "run", "dive", "skim", "rise"]: trail.append({"p": tail_at, "t": 0.0, "w": clampf(speed / 120.0, 0.35, 1.25)})
	ghost_t -= dt;puff_t -= dt
	if (beh in ["run", "charge", "dive", "skim"] and speed > 70.0 or bursting or wild) and ghost_t <= 0.0 and rig.shape.has("mesh"): ghost_t = 0.055;_ghost(m, Color(0.42, 0.86, 1.0, 0.34), 0.24)
	if torn and ghost_t <= 0.0 and rig.shape.has("mesh"): ghost_t = 0.05;_ghost(m, Color(0.25, 0.95, 1.0, 0.55), 0.12, Vector2(rng.randf_range(-140, 140), 0));_ghost(m, Color(1.0, 0.25, 0.6, 0.55), 0.12, Vector2(rng.randf_range(-140, 140), 0))
	match beh:
		"tell": if puff_t <= 0.0 and k > 0.25: puff_t = 0.16;cast("fizz", tail_at, {"sc": 0.45})
		"feint": if beat == 0.0 and _span(s) > 0.42 and rig.shape.has("mesh"): beat = 1.0;_ghost(m, Color(0.90, 0.55, 1.0, 0.75), 0.46, Vector2(210, -10));_ghost(m, Color(0.90, 0.55, 1.0, 0.45), 0.40, Vector2(140, -6))      # 보라색 헛것만 튀어 나간다
		"run":
			if int(s.get("dartDir", 1)) != int(side): side = float(s.get("dartDir", 1));if beat > 0.0: burst(m, Vector2(side, 0), 0.62);cast("swipe", at, {"flip": side < 0, "sc": 0.8})
			beat = 1.0
			if puff_t <= 0.0: puff_t = 0.13;cast("fizz", tail_at, {"sc": 0.5})
		"charge", "dive": if puff_t <= 0.0: puff_t = 0.11;cast("fizz", tail_at, {"sc": 0.55})
		"turn": if puff_t <= 0.0 and k > 0.5: puff_t = 0.17;cast("fizz", m.fish_mouth, {"sc": 0.42, "front": true})
		"rise": if beat == 0.0 and k > 0.45: beat = 1.0;cast("dome", _surface(m, at.x), {"front": true, "sc": 0.9})
		"jump": if puff_t <= 0.0 and at.y < m.WATER - 6: puff_t = 0.05;_shed(m, at, 3)
		"hop":
			var n: float = m.moves.hop_step(s, float(s.hopT)).x
			if n > beat: beat = n;splash(m, at.x, 0.8);rig.coil_v += 16.0;m.shake_t = maxf(m.shake_t, 0.07)
		"skim": if puff_t <= 0.0: puff_t = 0.07;_shed(m, Vector2(at.x, m.WATER - 2), 3)
		"sulk":
			if int(s.get("pumps", 0)) > int(beat): beat = float(s.pumps);kick_v += Vector2(-60, -90);rig.neck_v -= 14.0;twang = 0.8;cast("sand", Vector2(at.x, m.bed_y()), {"tint": sand_ink(m), "front": true, "sc": 0.5});cast("shock", at, {"sc": 0.34})
			elif m.holding and puff_t <= 0.0: puff_t = 0.30;cast("sand", Vector2(tail_at.x, m.bed_y()), {"tint": sand_ink(m), "front": true, "sc": 0.4})
		"thrash":
			if wild:
				var flip := signf(sin(tick * 19.0))
				if flip != side: side = flip;twang = 1.0;cast("swipe", tail_at, {"flip": flip < 0, "sc": 0.75});if beat < 1.0: beat = 1.0
				if puff_t <= 0.0: puff_t = 0.10;_flakes(m, at, 2)
		"w_sand": if puff_t <= 0.0: puff_t = 0.22;cast("sand", Vector2(tail_at.x, m.bed_y()), {"tint": sand_ink(m), "sc": 0.4, "front": true})
		"sand": if puff_t <= 0.0 and float(s.saT) < float(s.saAt) - 0.1: puff_t = 0.24;cast("sand", Vector2(at.x + rng.randf_range(-20, 20) * size, m.bed_y()), {"tint": sand_ink(m).darkened(rng.randf() * 0.12), "front": true, "sc": 0.72, "flip": rng.randf() < 0.5})
		"gather": if bursting and beat == 0.0: beat = 1.0;rig.coil_v = -62.0;cast("erupt", at, {"sc": 0.85});cast("shock_gold", at, {"sc": 1.0});twang = 1.0
		"tug":
			if puff_t <= 0.0: puff_t = 0.29;cast("launch", tail_at, {"sc": 0.40});twang = maxf(twang, 0.7)
		"shake":
			if int(s.shI) != int(beat) - 1: beat = float(s.shI) + 1.0;twang = 1.0;cast("swipe", m.fish_mouth, {"flip": float(s.shSide) > 0, "sc": 1.0, "front": true})
		"rest": if puff_t <= 0.0: puff_t = 0.55;cast("fizz", m.fish_mouth, {"sc": 0.42, "front": true})
		"tired": if puff_t <= 0.0: puff_t = 0.35;cast("fizz", m.fish_mouth, {"sc": 0.6, "front": true})
		"storm": if int(s.get("stormCombo", 0)) != tapped: tapped = int(s.stormCombo);side = - side;rig.coil_v += 40.0 * side;rig.neck_v -= 12.0 * side;kick_v += Vector2(rng.randf_range(-110, 20), rng.randf_range(-70, 50));twang = 1.0;cast("swipe", at + Vector2(rng.randf_range(-10, 10), rng.randf_range(-6, 6)), {"flip": side < 0, "sc": 0.7, "front": true});if int(tick * 10.0) % 2 == 0: cast("shock", at, {"sc": 0.36})
## 튀어 나가는 비늘 조각
func _flakes(m, at: Vector2, count: int) -> void:
	for i in count:
		if m.parts.size() > 120: return
		var a := rng.randf() * TAU;var life := rng.randf_range(0.35, 0.6);m.parts.append({"kind": "burst", "p": at + Vector2(cos(a) * 14, sin(a) * 8), "v": Vector2(cos(a), sin(a)) * rng.randf_range(30, 80), "life": life, "max": life, "col": Color("fff6c8") if rng.randf() < 0.5 else Color("bfeaff"), "ph": 0.0, "sz": 2})
func _ghost(m, ink: Color, life: float, v := Vector2.ZERO) -> void:
	if ghosts.size() < 6: ghosts.append({"mesh": rig.shape.mesh, "tex": m.rift_art.silhouette(rig.shape.sp) if m.rift_art.has_species(rig.shape.sp) else m.fish_silhouette(rig.shape.sp), "ink": ink, "t": 0.0, "life": life, "v": v, "off": Vector2.ZERO})

static func _length(key: String) -> float: return SHEETS[key][4] * SHEETS[key][5] if SHEETS.has(key) else PV[key].frames.size() * float(PV[key].frames[0][4]) * 0.00072
static func _sheet(key: String) -> Texture2D:
	if not art.has(key): art[key] = load(("res://art/fight_fx/%s.png" if SHEETS.has(key) else "res://art/fx_pvfx/%s.png") % key)
	return art[key]
## 효과 그림 한 장. loop면 되풀이한다
func blit(m, key: String, p: Vector2, t: float, sc: float, tint := Color.WHITE, flip := false, loop := false) -> void:
	var size: Vector2;var pivot: Vector2;var from: Rect2
	if SHEETS.has(key):
		var d: Array = SHEETS[key];var i := int(t / float(d[5]));i = posmod(i, int(d[4])) if loop else clampi(i, 0, int(d[4]) - 1);size = Vector2(d[0], d[1]);pivot = Vector2(d[2], d[3]);from = Rect2(i * size.x, 0, size.x, size.y)
	else:
		var d: Dictionary = PV[key];var i := clampi(int(t / (float(d.frames[0][4]) * 0.00072)), 0, d.frames.size() - 1);size = Vector2(d.w, d.h);pivot = Vector2(d.px, d.py);from = Rect2(d.frames[i][0], d.frames[i][1], size.x, size.y)
	var corner := p - Vector2(size.x - pivot.x if flip else pivot.x, pivot.y) * sc + (Vector2.ZERO if m.ui_demo else Vector2(0, m.oy));corner = (corner * 4.0).round() / 4.0
	m._ui_texture_rect_region(_sheet(key), Rect2(corner, Vector2( - size.x if flip else size.x, size.y) * sc), from, tint)
func _play(m, front: bool, at: Vector2) -> void:
	for f in fx: if f.t >= 0.0 and f.front == front: blit(m, f.key, at if f.ride else f.p, f.t, f.sc, f.tint, f.flip)

## 물고기보다 뒤에 깔리는 것
func draw_behind(m, at: Vector2, face: float) -> void:
	var s: Dictionary = m.S;var beh: String = s.beh;var lift := Vector2.ZERO if m.ui_demo else Vector2(0, m.oy)
	_ribbon(m, lift)
	for g in ghosts:
		var a: float = 1.0 - g.t / g.life;var moved := PackedVector2Array();for p in g.mesh[1]: moved.append(p + g.off)
		var inks := PackedColorArray();inks.resize(moved.size());inks.fill(Color(g.ink, g.ink.a * a));m.ui_commands.append(["triangles", g.mesh[0], moved, inks, g.mesh[3], g.tex])
	if beh == "circle": blit(m, "vortex_back", _eye(m, at), tick, _swirl(m), Color(1, 1, 1, minf(1.0, float(s.get("orbit", 1.0)))), false, true)
	if beh == "thrash" and m.moves.thrashing(s): blit(m, "churn", at, tick, 0.80 * size, Color.WHITE, false, true)
	if beh == "gather" and float(s.gaT) < m.moves.gather_end(s): blit(m, "gather", at, tick, 0.80 * size, Color(1, 1, 1, 0.35 + 0.65 * float(s.gaT) / m.moves.gather_end(s)), false, true)
	if beh == "skim": blit(m, "spray", _surface(m, tail_at.x), tick, 0.95 * size, Color.WHITE, float(s.get("skimDir", 1)) < 0, true)
	_play(m, false, at)
## 물고기보다 앞에 오는 것
func draw_front(m, at: Vector2) -> void:
	var s: Dictionary = m.S;var beh: String = s.beh;var speed := vel.length()
	if beh == "glitch" and m.moves.glitching(s):      # 몸에서 떨어져 나온 타일 조각
		for i in 9:
			var q: float = rng.randf();var c: Color = [Color("dff6ee"), Color("8fd6d2"), Color("e6cc70"), Color("28f0ff"), Color("ff4096")][i % 5]
			m._fish_effect_rect(Rect2((at + Vector2(rng.randf_range(-34, 34), rng.randf_range(-18, 18)) * size).round(), Vector2(3 + 3 * int(q * 3.0), 3)), Color(c, 0.9))
	if beh == "circle": blit(m, "vortex_front", _eye(m, at), tick, _swirl(m), Color(1, 1, 1, minf(1.0, float(s.get("orbit", 1.0)))), false, true)
	if beh in ["run", "charge", "skim"] and speed > 95.0: blit(m, "bow", m.fish_mouth + Vector2(signf(vel.x) * 3.0, 0), tick, 0.72 * size, Color(1, 1, 1, clampf((speed - 95.0) / 90.0, 0.0, 0.95)), vel.x < 0, true)
	_play(m, true, at)
	if beh == "gather" and float(s.gaT) < m.moves.gather_end(s):      # 고리가 몸에 닿는 순간이 손을 뗄 때다
		var g: float = float(s.gaT) / m.moves.gather_end(s);var c: Color = LIME.lerp(Color("ffd166"), g) if g < 0.93 else CORAL
		var body: float = clampf(float(rig.shape.get("L", 40.0)) * 0.45, 17.0, 34.0);var r: float = lerpf(body + 42.0, body, g)
		m.rhythm.ring_spans(m, at, r, 5.0, Color(0.02, 0.06, 0.14, 0.45));m.rhythm.ring_spans(m, at, r, 2.0, Color(c, 0.55 + 0.45 * g));m.rhythm.ring_spans(m, at, body - 2.0, 1.0, Color(1, 1, 1, 0.75))
	if beh == "hop" and float(s.hopT) < m.moves.hop_beats(s)[-1]:      # 떨어질 자리의 과녁이 좁아진다
		var p: float = m.moves.hop_step(s, float(s.hopT)).y;var x: float = clampf(at.x + float(s.skimDir) * 25.0 * (1.0 - p), 36, 240);var far: float = lerpf(20.0, 4.0, p);var hot: Color = BLUE if p < 0.75 else Color.WHITE
		m._fish_effect_rect(Rect2(roundf(x - far) - 5, m.WATER - 1, 6, 2), hot);m._fish_effect_rect(Rect2(roundf(x + far), m.WATER - 1, 6, 2), hot);m._fish_effect_rect(Rect2(roundf(x) - 1, m.WATER - 2, 3, 3), Color(hot, 0.4 + 0.6 * p))
	if beh == "shake" and not s.shDone:      # 당길 쪽을 화면 끝에서 크게 알려 준다
		var way: float = float(s.shSide);var edge: float = 26.0 if way < 0 else m.VW - 26.0
		for j in 3:
			var x: float = edge + way * (j * 7.0 - 8.0 + 3.0 * sin(m.clock * 14.0));var c := Color(BLUE, 0.35 + 0.65 * (1.0 if int(m.clock * 9.0) % 3 == j else 0.35))
			for y in range(-10, 11): m._fish_effect_rect(Rect2(roundf(x - way * absf(y) * 0.6) - 1, at.y + y, 4, 1), c)
	if beh == "tug":      # 줄이 팽팽할 때 입가에서 튀는 물방울
		var good: bool = absf(float(s.tension) - m.moves.tug_center(s)) <= m.moves.tug_half(s)
		for i in 5:
			var u: float = fposmod(tick * 3.2 + i * 0.2, 1.0);var a: float = -2.4 + i * 0.42
			m._fish_effect_rect(Rect2((m.fish_mouth + Vector2(cos(a), sin(a)) * (4.0 + 15.0 * u)).round(), Vector2(2, 2) if u < 0.5 else Vector2.ONE), Color(LIME if good else CORAL, 1.0 - u))
	if beh == "sand" and float(s.saT) >= float(s.saAt): blit(m, "star", at + Vector2(0, -2), fposmod(float(s.saT) - float(s.saAt), 0.42), 1.0)
## 맴도는 소용돌이의 한가운데
func _eye(m, at: Vector2) -> Vector2: return m.S.get("eye", at)
func _swirl(m) -> float: return clampf(float(m.S.get("orbR", 34.0)) * 2.7 / 128.0, 0.6, 1.5)
## 꼬리가 지나간 길에 남는 물띠. 도트 칸(0.75)에 맞춰 끊어 찍는다
func _ribbon(m, lift: Vector2) -> void:
	for i in range(1, trail.size()):
		var a: Dictionary = trail[i - 1];var b: Dictionary = trail[i];var gap: float = a.p.distance_to(b.p)
		if gap > 60.0: continue
		var n := maxi(1, int(gap / 0.75))
		for j in n:
			var u := float(j) / n;var p: Vector2 = a.p.lerp(b.p, u);var life: float = 1.0 - lerpf(a.t, b.t, u) / 0.42;var x := snappedf(p.x, 0.75);var luck := fposmod(sin(floorf(x / 3.0) * 12.9 + b.w * 7.0) * 43758.5, 1.0)
			if luck > (life * 2.2 if p.y > m.WATER else life * 0.45): continue      # 오래된 띠는 군데군데 끊기고, 물 밖에서는 방울로 흩어진다
			var tall: float = maxf(0.75, snappedf(b.w * 5.0 * life * (1.15 - life * 0.75), 0.75));var y := snappedf(p.y, 0.75)
			m._ui_rect(Rect2(Vector2(x, y - tall) + lift, Vector2(0.75, 0.75)), Color(0.78, 0.96, 1.0, 0.75 * life));m._ui_rect(Rect2(Vector2(x, y + tall) + lift, Vector2(0.75, 0.75)), Color(0.45, 0.80, 1.0, 0.60 * life))
			if life > 0.35: m._ui_rect(Rect2(Vector2(x, y) + lift, Vector2(0.75, 0.75)), Color(1, 1, 1, 0.9 * life))
