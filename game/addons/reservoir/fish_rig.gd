extends RefCounted
# 물고기의 뼈대(v2.35). 등뼈를 마디로 나눠 마디마다 각도를 준다. 그림을 늘이거나 줄이지 않으므로 몸이 실제로 휘고, 꼬리로 물을 차고, 머리부터 돌아선다.
#   고개가 먼저 움직이고 뒤쪽 마디는 늦게 따라온다(lag). 그 위에 말기(coil)·목(neck)·물결(wave)·꼬리 흔들기(flick)를 얹는다.
#   돌아설 때는 머리가 먼저 돌고 꼬리가 따라온다. 도는 마디는 고개를 숙이며 몸을 눕혀(BANK) 등이 보이므로, 몸이 납작하게 줄어들지 않고 휘어 돈다.
const N := 14
const ANCHOR := 6      # 자리를 재는 마디(0 코끝, N 꼬리 끝)
const MEMORY := 0.6
const TRAIL := 0.27      # 돌아설 때 꼬리가 머리보다 늦는 시간(초)
const DIP := 1.05
const BANK := 1.25
const THIN := 0.45      # 정면에서 본 몸의 두께
var head := 0.0      # 고개 각도. 숙이면 +
var yaw := PI      # 0 오른쪽, PI 왼쪽. 그 사이는 이쪽을 보며 도는 중
var coil := 0.0      # 둥글게 만 정도. +면 머리와 꼬리가 위로 올라간다
var coil_v := 0.0
var neck := 0.0      # 앞쪽 절반만 꺾는다. 숙이면 +
var neck_v := 0.0
var wave := 0.16
var flick := 0.4
var beat := 1.2
var reach := 0.9
var lag := 0.16
var shine := 0.0
var phase := 0.0
var clock := 0.0
var past: Array = []
var shape := {}      # 마지막으로 그린 모양. 잔상과 물살이 꼬리 자리를 여기서 읽는다
func reset(face := -1.0) -> void:
	head = 0.0;yaw = 0.0 if face > 0 else PI;coil = 0.0;coil_v = 0.0;neck = 0.0;neck_v = 0.0;wave = 0.16;flick = 0.4;beat = 1.2;shine = 0.0;past.clear();shape = {}
## 한 걸음. w = 가고 싶은 자세
func step(dt: float, w: Dictionary) -> void:
	clock += dt;head += (float(w.head) - head) * (1.0 - exp( - dt * float(w.rate)));var before := yaw
	yaw = move_toward(yaw, 0.0 if float(w.face) > 0 else PI, dt * float(w.turn))
	var left := dt
	while left > 0.0:
		var h := minf(left, 1.0 / 120);left -= h
		coil_v += ((float(w.coil) - coil) * float(w.snap) - coil_v * float(w.damp)) * h;coil += coil_v * h
		neck_v += ((float(w.neck) - neck) * float(w.snap) - neck_v * float(w.damp)) * h;neck += neck_v * h
	coil = clampf(coil, -3.4, 3.4);neck = clampf(neck, -1.5, 1.5)
	var ease := 1.0 - exp( - dt * 11.0)
	wave = lerpf(wave, w.wave, ease);flick = lerpf(flick, w.flick, ease);beat = lerpf(beat, w.beat, ease);reach = lerpf(reach, w.reach, ease);lag = lerpf(lag, w.lag, ease);phase += dt * TAU * beat
	shine = maxf(shine - dt * 3.0, clampf(absf(yaw - before) / maxf(dt, 0.001) / 14.0 + (flick * beat - 2.6) * 0.18, 0.0, 1.0))
	past.append(Vector3(clock, head, yaw))
	while past.size() > 2 and clock - past[1].x > MEMORY: past.pop_front()
func _then(delay: float) -> Vector2:
	var at := clock - delay
	for i in range(past.size() - 1, 0, -1):
		if past[i - 1].x <= at:
			var a: Vector3 = past[i - 1];var b: Vector3 = past[i];var k := clampf((at - a.x) / maxf(0.0001, b.x - a.x), 0.0, 1.0);return Vector2(lerpf(a.y, b.y, k), lerpf(a.z, b.z, k))
	return Vector2(past[0].y, past[0].z) if not past.is_empty() else Vector2(head, yaw)
## 마디 자리(pts), 몸을 가로지르는 방향에 몸 높이를 곱한 것(ups), 등이 그쪽으로 얼마나 서 있는지(back, 반대쪽이면 -), 밝기(lit)
func bones(center: Vector2, length: float, half: float) -> Dictionary:
	var pts: Array = [];var ups: Array = [];var back: Array = [];var lit: Array = [];var deep: Array = [];var roll: Array = [];var ds := length / N;var p := Vector2.ZERO;var z := 0.0;var last := Vector2.ZERO;var last_z := 0.0;var bend: Array = [];var turn: Array = [];var side := Vector2.UP
	for i in N + 1:
		var u := float(i) / N;var was := _then(u * lag);var tail := 0.08 + 0.92 * pow(u, 1.6);var ripple := phase - reach * TAU * u
		var facing := _then(u * TRAIL).y;var round := sin(clampf(facing, 0.0, PI));roll.append(round)
		bend.append(was.x + coil * lerpf( -0.34, 0.80, u) + neck * (1.0 - smoothstep(0.05, 0.60, u)) + wave * tail * sin(ripple) + DIP * round * clampf(was.x * 8.0 + 1.6, -1.0, 1.0));turn.append(facing + flick * tail * (1.0 - round) * sin(ripple + 0.9))
	var most := 0.80 * ds / maxf(1.0, half)      # 몸이 두꺼울수록 덜 꺾인다. 더 꺾으면 안쪽 그림이 겹쳐 얼굴이 뭉개진다
	for i in range(ANCHOR + 1, N + 1): bend[i] = bend[i - 1] + clampf(bend[i] - bend[i - 1], - most, most)
	for i in range(ANCHOR - 1, -1, -1): bend[i] = bend[i + 1] + clampf(bend[i] - bend[i + 1], - most, most)
	for i in N + 1:
		var a: float = bend[i];var y: float = turn[i]
		var dir := Vector2(cos(y) * cos(a), sin(a));var out := sin(y) * cos(a)
		if i > 0: p -= (dir + last) * 0.5 * ds;z -= (out + last_z) * 0.5 * ds
		last = dir;last_z = out;pts.append(p);deep.append(z)
		if dir.length() > 0.2: side = Vector2(dir.y, - dir.x).normalized()
		var lean: float = BANK * roll[i];ups.append(side);back.append((Vector2(cos(y) * sin(a), - cos(a)) * cos(lean) - Vector2(sin(y), 0.0) * sin(lean)).dot(side))
		var edge := absf(out);lit.append(1.0 - 0.34 * edge * edge + 0.75 * shine * exp( - pow((edge - 0.62) / 0.20, 2.0)))
	var root: Vector2 = pts[ANCHOR];var base: float = deep[ANCHOR]
	for i in N + 1:
		var near := clampf(1.0 + (deep[i] - base) / length * 0.36, 0.82, 1.24);pts[i] = center + (pts[i] - root) * near;ups[i] *= half * near * maxf(THIN, absf(back[i]))
	return {"pts": pts, "ups": ups, "back": back, "lit": lit, "front": deep[0] >= deep[N]}
## 보이는 몸길이의 비율. 1이면 옆모습 그대로다(검사용)
static func shown(b: Dictionary, length: float) -> float:
	var sum := 0.0;for i in N: sum += (b.pts[i + 1] as Vector2).distance_to(b.pts[i])
	return sum / length
## 그림을 마디마다 잘라 붙일 조각들. us = 마디마다의 그림 가로 자리. 몸이 뒤집히는 마디부터는 등이 반대쪽으로 간다
static func strips(b: Dictionary, us: Array, v0: float, v1: float) -> Array:
	var out: Array = []
	for i in N:
		var way := 1.0 if b.back[i] + b.back[i + 1] >= 0.0 else -1.0;var a: Vector2 = b.ups[i] * way;var c: Vector2 = b.ups[i + 1] * way
		out.append([PackedVector2Array([b.pts[i] + a, b.pts[i + 1] + c, b.pts[i + 1] - c, b.pts[i] - a]), PackedVector2Array([Vector2(us[i], v0), Vector2(us[i + 1], v0), Vector2(us[i + 1], v1), Vector2(us[i], v1)])])
	return out
## 한 번에 그릴 세모들. 멀리 있는 마디부터 칠한다
static func mesh(b: Dictionary, quads: Array, tint: Color, lift: float) -> Array:
	var points := PackedVector2Array();var uvs := PackedVector2Array();var colors := PackedColorArray();var order := PackedInt32Array()
	for i in quads.size():
		for p in quads[i][0]: points.append(p + Vector2(0, lift))
		uvs.append_array(quads[i][1]);var a: float = b.lit[i];var c: float = b.lit[i + 1]
		for l in [a, c, c, a]: colors.append(Color(tint.r * l, tint.g * l, tint.b * l, tint.a))
	for k in quads.size():
		var i: int = quads.size() - 1 - k if b.front else k;var n := i * 4;order.append_array(PackedInt32Array([n, n + 1, n + 2, n, n + 2, n + 3]))
	return [order, points, colors, uvs]
