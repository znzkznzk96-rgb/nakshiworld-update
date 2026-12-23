extends RefCounted
## 수족관 물고기의 헤엄. 종마다 성격이 다르고, 한 바퀴를 돌면 제자리로 와서 끝없이 이어진다.
## 마을 수족관과 홈 화면 위젯(migration/widget/export_swim.gd)이 같은 움직임을 쓴다.
enum {SWIM, CRUISE, DART, HOVER, BOTTOM, JELLY, WAVE, ZIG}   # 보통 · 유유히 · 쏜살 · 갸웃 · 바닥 · 둥실 · 구불 · 촐랑
const VARIANTS := 8   # 같은 성격끼리도 길이 다르게
# 종 번호 순서대로(20마리씩 = 낚시터 하나)
const BY_SPECIES := "707437320440262261067743734020017422214147223345303436024061272753772264322122223072000335061523161633370004323176112112"
const WAG := [5.0, 3.2, 8.0, 5.2, 4.5, 3.4, 6.0, 10.5]                                  # 꼬리 빠르기(초당 라디안)
const TURN := [0.75, 1.3, 0.4, 0.65, 0.8, 1.1, 0.9, 0.44]                                # 몸을 돌리는 시간
const AMP := [0.08, 0.05, 0.08, 0.05, 0.015, 0.24, 0.12, 0.13]                           # 위아래로 노는 폭(수조 높이 비율)
const LANES := [[0.08, 0.92], [0.05, 0.88], [0.05, 0.85], [0.06, 0.9], [0.95, 1.0], [0.25, 0.75], [0.14, 0.84], [0.1, 0.9]]   # 주로 다니는 깊이
# 몸짓: 굽히는 크기(몸길이 비율), 몸에 들어가는 물결(라디안), 쉴 때 박자(초당 라디안), 보통 빠르기(초당 수조 폭)
const BEND := [0.11, 0.095, 0.11, 0.085, 0.1, 0.04, 0.14, 0.11]
const RIPPLE := [4.0, 3.5, 4.0, 4.0, 4.2, 2.0, 7.5, 4.2]
const REST := [2.4, 1.6, 2.4, 2.6, 1.8, 2.6, 2.6, 3.5]
const PACE := [0.17, 0.085, 0.6, 0.15, 0.2, 0.05, 0.14, 0.6]
const STRIDE := 26.0   # 나아간 만큼 꼬리를 친다(수조 폭 하나에 라디안)
const CUTS := 16       # 몸을 굽히는 마디 수
static var tracks: Dictionary = {}

static func style_of(sp: int) -> int:
	return int(BY_SPECIES[sp]) if sp >= 0 and sp < BY_SPECIES.length() else SWIM

## n번째로 넣은 물고기가 다닐 깊이(0 위 ~ 1 바닥)
static func lane(style: int, n: int) -> float:
	return lerpf(LANES[style][0], LANES[style][1], fposmod(0.5 + n * 0.5698403, 1.0))

static func track(style: int, variant: int) -> Dictionary:
	var key := style * 100 + variant
	if not tracks.has(key): tracks[key] = _build(style, variant)
	return tracks[key]

## t초의 자세: x(0 왼쪽 ~ 1 오른쪽), y(제 깊이에서 벗어난 만큼, 수조 높이 비율), z(몸 방향 1 오른쪽 ~ -1 왼쪽, 사이는 도는 중)
static func pose(style: int, variant: int, t: float) -> Vector3:
	var k := track(style, variant)
	var now := _now(k, t)
	var s: Array = k.moves[now.i];var p: float = now.p;var e: float = now.e
	var bob := sin(TAU * k.bobs * now.u / k.period) * (0.12 if style != BOTTOM else 0.3)
	var glide := 0.0   # 돌아설 때 가던 쪽으로 조금 더 나갔다가 온다
	if s[5] != s[6]: glide = s[5] * minf(0.045, 1.0 - s[1] if s[5] > 0 else s[1]) * sin(PI * p)
	return Vector3(lerpf(s[1], s[2], e) + glide, AMP[style] * (lerpf(s[3], s[4], e) + sin(TAU * s[8] * p) + bob), lerpf(s[5], s[6], p))

static func _now(k: Dictionary, t: float) -> Dictionary:
	var u := fposmod(t, k.period)
	var i: int = maxi(0, k.starts.bsearch(u, false) - 1)
	var s: Array = k.moves[i]
	var p := clampf((u - k.starts[i]) / s[0], 0.0, 1.0)
	var e := p
	match s[7]:
		1: e = lerpf(p, p * p * (3.0 - 2.0 * p), 0.7)     # 천천히 나서고 천천히 멈춘다
		2: e = 1.0 - pow(1.0 - p, 3.0)                    # 확 튀어 나갔다가 미끄러진다
	return {"u": u, "i": i, "p": p, "e": e}

## t초까지 옆으로 나아간 거리(수조 폭)
static func travel(k: Dictionary, t: float) -> float:
	var now := _now(k, t);var s: Array = k.moves[now.i]
	return floorf(t / k.period) * k.run + k.runs[now.i] + absf(s[2] - s[1]) * now.e

## t초의 등뼈: 꼬리에서 머리까지 CUTS+1개 점(x, y, 깊이 z는 +가 앞쪽). length는 몸길이, room은 헤엄치는 폭과 높이(같은 단위).
## 물고기는 몸을 좌우로 굽혀 헤엄치므로 옆에서 보면 꼬리가 짧아졌다 길어진다. 돌아설 때는 머리가 먼저 돌고 몸이 따라온다.
static func spine(style: int, variant: int, t: float, length: float, room: Vector2) -> PackedVector3Array:
	var k := track(style, variant);var now := _now(k, t);var s: Array = k.moves[now.i]
	var speed: float = (travel(k, t + 0.25) - travel(k, t - 0.25)) / 0.5 if t > 0.25 else 0.0
	var beat: float = REST[style] * t + STRIDE * travel(k, t)
	var bend: float = BEND[style] * (0.4 + 0.6 * minf(1.3, speed / PACE[style]))
	var a := pose(style, variant, t - 0.3);var b := pose(style, variant, t + 0.3)
	var climb := clampf((b.y - a.y) * room.y / maxf(absf(b.x - a.x) * room.x, length * 0.6), -0.32, 0.32)
	var pulse := 1.0 + (0.1 * sin(beat) if style == JELLY else 0.0)
	var way := 1.0 if now.i % 2 == 0 else -1.0   # 앞으로 돌거나 뒤로 돌거나
	var pts := PackedVector3Array();var sway := PackedFloat32Array();var at := Vector3.ZERO;var step := length * pulse / CUTS
	for j in CUTS + 1:
		pts.append(at);sway.append(bend * length * 0.2 * (0.12 + 0.88 * pow(1.0 - j / float(CUTS), 2.0)) * sin(beat + RIPPLE[style] * j / CUTS))
		var c := (j + 0.5) / CUTS
		var swing := 0.12 + 0.88 * (1.0 - c) * (1.0 - c)
		var lean := atan(bend * (swing * RIPPLE[style] * cos(beat + RIPPLE[style] * c) - 1.76 * (1.0 - c) * sin(beat + RIPPLE[style] * c)))
		var yaw := 0.0 if s[5] > 0 else PI
		if s[5] != s[6]: yaw += PI * way * smoothstep(0.0, 1.0, now.p * 1.6 - 0.6 * (1.0 - c))
		at += Vector3(cos(yaw + lean), 0, sin(yaw + lean)) * step
	var hub := pts[CUTS / 2 + 1]
	for j in CUTS + 1:
		var c := j / float(CUTS);var z := pts[j].z - hub.z
		pts[j] = Vector3(pts[j].x - hub.x, (c - 0.55) * length * climb + z * 0.3 + sway[j], z)
	return pts

static func _build(style: int, variant: int) -> Dictionary:
	var r := RandomNumberGenerator.new();r.seed = 9000 + style * 131 + variant * 17
	var moves: Array = []
	var home := Vector2(0.12 + 0.76 * fposmod(variant * 0.618034 + style * 0.27, 1.0), 0.0)
	var home_face := 1.0 if (variant + style) % 2 == 0 else -1.0
	var at := {"p": home, "face": home_face}
	var hold := func(sec: float) -> void: moves.append([sec, at.p.x, at.p.x, at.p.y, at.p.y, at.face, at.face, 0, 0])
	var go := func(to: Vector2, sec: float, ease_kind: int, waves: float = 0.0) -> void:
		var face: float = at.face if absf(to.x - at.p.x) < 0.001 else signf(to.x - at.p.x)
		if face != at.face: moves.append([TURN[style], at.p.x, at.p.x, at.p.y, at.p.y, at.face, face, 0, 0])
		moves.append([sec, at.p.x, to.x, at.p.y, to.y, face, face, ease_kind, waves]);at.p = to;at.face = face
	# 지금 자리에서 lo~hi만큼 떨어진 곳. 벽에 막히면 반대로 간다
	var aim := func(lo: float, hi: float, keep: float) -> float:
		var d: float = r.randf_range(lo, hi) * (at.face if r.randf() < keep else -at.face)
		if at.p.x + d < 0.0 or at.p.x + d > 1.0: d = -d
		return clampf(at.p.x + d, 0.0, 1.0)
	match style:
		SWIM:
			for i in 6:
				var x: float = aim.call(0.35, 0.8, 0.7)
				go.call(Vector2(x, r.randf_range(-1, 1)), absf(x - at.p.x) / r.randf_range(0.13, 0.22), 1);hold.call(r.randf_range(0.2, 1.3))
		CRUISE:
			for i in 2:
				for x in ([0.97, 0.03] if home_face > 0 else [0.03, 0.97]): go.call(Vector2(x, r.randf_range(-1, 1)), absf(x - at.p.x) / r.randf_range(0.075, 0.1), 1)
		DART:
			for i in 5:
				var near: float = clampf(at.p.x + at.face * r.randf_range(0.04, 0.09), 0.0, 1.0)
				go.call(Vector2(near, at.p.y + r.randf_range(-0.15, 0.15)), r.randf_range(1.2, 3.0), 1)
				var x: float = aim.call(0.5, 0.9, 0.5)
				go.call(Vector2(x, r.randf_range(-1, 1)), absf(x - at.p.x) * r.randf_range(1.3, 1.9), 2)
		HOVER:
			for i in 9:
				go.call(Vector2(aim.call(0.07, 0.24, 0.6), r.randf_range(-1, 1)), r.randf_range(0.6, 1.1), 2);hold.call(r.randf_range(0.8, 2.6))
		BOTTOM:
			for i in 7:
				var x: float = aim.call(0.12, 0.4, 0.65)
				go.call(Vector2(x, r.randf_range(-1, 1)), absf(x - at.p.x) / r.randf_range(0.16, 0.3), 2);hold.call(r.randf_range(1.0, 3.6))
		JELLY:
			for i in 3:
				var way: float = 1.0 if at.p.x < 0.35 else -1.0 if at.p.x > 0.65 else at.face
				for y in [0.35, -0.25, -0.75]: go.call(Vector2(at.p.x + way * r.randf_range(0.04, 0.08), y), r.randf_range(0.9, 1.3), 2)
				go.call(Vector2(at.p.x + way * r.randf_range(0.03, 0.07), 0.9), r.randf_range(3.2, 4.6), 1)
		WAVE:
			for i in 2:
				for x in ([0.95, 0.05] if home_face > 0 else [0.05, 0.95]): go.call(Vector2(x, 0.0), absf(x - at.p.x) / r.randf_range(0.12, 0.17), 0, maxf(1.0, roundf(absf(x - at.p.x) * 2.6)))
		ZIG:
			for i in 15:
				var x: float = aim.call(0.12, 0.42, 0.45)
				go.call(Vector2(x, r.randf_range(-1, 1)), absf(x - at.p.x) / r.randf_range(0.45, 0.75), 1)
				if r.randf() < 0.45: hold.call(r.randf_range(0.2, 1.1))
	var back: float = absf(home.x - at.p.x)
	go.call(home, maxf(0.6, back / (0.09 if style == CRUISE else 0.14 if style in [SWIM, WAVE, BOTTOM] else 0.06 if style == JELLY else 0.5)), 1)
	if at.face != home_face: moves.append([TURN[style], home.x, home.x, 0.0, 0.0, at.face, home_face, 0, 0])
	var starts := PackedFloat64Array();var total := 0.0;var runs := PackedFloat64Array();var run := 0.0
	for s in moves: starts.append(total);total += s[0];runs.append(run);run += absf(s[2] - s[1])
	return {"moves": moves, "starts": starts, "period": total, "runs": runs, "run": run, "bobs": roundf(total / 2.4)}
