extends RefCounted
## 수족관 물고기의 헤엄. 종마다 성격이 다르고, 한 바퀴를 돌면 제자리로 와서 끝없이 이어진다.
## 수조를 가로질러 틀 뒤로 사라졌다가, 안 보이는 곳에서 돌아 다른 깊이로 다시 들어온다. 보이는 데서 돌아서는 일은 드물다.
## 마을 수족관과 홈 화면 위젯(migration/widget/export_swim.gd)이 같은 길을 쓴다. 마을 수족관의 몸짓은 fish_body.gd.
enum {SWIM, CRUISE, DART, HOVER, BOTTOM, JELLY, WAVE, ZIG}   # 보통 · 유유히 · 쏜살 · 갸웃 · 바닥 · 둥실 · 구불 · 촐랑
const VARIANTS := 8   # 같은 성격끼리도 길이 다르게
# 종 번호 순서대로(20마리씩 = 낚시터 하나)
const CATALOG = preload("res://addons/reservoir/regional_catalog.gd")
const BY_SPECIES := "707437320440262261067743734020017422214147223345303436024061272753772264322122223072000335061523161633370004323176112112"
const WAG := [5.0, 3.2, 8.0, 5.2, 4.5, 3.4, 6.0, 10.5]                                  # 꼬리 빠르기(초당 라디안)
const TURN := [1.1, 1.5, 0.8, 1.0, 1.2, 1.4, 1.2, 0.8]                                 # 몸을 돌리는 시간
const OUT := 0.53    # 수조 틀 뒤로 완전히 숨는 자리(양쪽 끝에서 바깥으로)
const BACK := 0.15   # 건너가다 말고 보이는 데서 돌아설 확률
const AMP := [0.08, 0.05, 0.08, 0.05, 0.015, 0.24, 0.12, 0.13]                           # 위아래로 노는 폭(수조 높이 비율)
const LANES := [[0.08, 0.92], [0.05, 0.88], [0.05, 0.85], [0.06, 0.9], [0.95, 1.0], [0.25, 0.75], [0.14, 0.84], [0.1, 0.9]]   # 주로 다니는 깊이
static var tracks: Dictionary = {}

static func style_of(sp: int) -> int:
	sp = CATALOG.base(sp)      # 침식 물고기는 원래 물고기처럼 헤엄친다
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
	var now := step_at(k, t)
	var s: Array = k.moves[now.i];var p: float = now.p;var e: float = now.e
	var bob := sin(TAU * k.bobs * now.u / k.period) * (0.12 if style != BOTTOM else 0.3)
	var glide := 0.0   # 돌아설 때 가던 쪽으로 조금 더 나갔다가 온다
	if s[5] != s[6]: glide = s[5] * 0.07 * sin(PI * p)
	return Vector3(lerpf(s[1], s[2], e) + glide, AMP[style] * (lerpf(s[3], s[4], e) + sin(TAU * s[8] * p) + bob), lerpf(s[5], s[6], p))

static func step_at(k: Dictionary, t: float) -> Dictionary:
	var u := fposmod(t + k.phase, k.period)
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
	var now := step_at(k, t);var s: Array = k.moves[now.i]
	return floorf((t + k.phase) / k.period) * k.run + k.runs[now.i] + absf(s[2] - s[1]) * now.e

## 보는 사람과의 거리. 0 멀리 ~ 1 가까이. 틀 뒤에 숨었을 때만 바뀐다
static func near(style: int, variant: int, t: float) -> float:
	var k := track(style, variant)
	return k.moves[step_at(k, t).i][9]

static func _build(style: int, variant: int) -> Dictionary:
	var r := RandomNumberGenerator.new();r.seed = 9000 + style * 131 + variant * 17
	var moves: Array = [];var home := -1.0 if (variant + style) % 2 == 0 else 1.0;var side := home
	var at := {"x": 0.0, "y": 0.0, "face": 1.0, "near": 0.5, "base": 0.0}   # base: 이번에 건너가는 높이
	var hold := func(sec: float) -> void: moves.append([sec, at.x, at.x, at.y, at.y, at.face, at.face, 0, 0, at.near])
	# 앞으로 lo~hi만큼. speed는 초당 수조 폭. 멀리 있으면 느려 보인다
	var go := func(lo: float, hi: float, speed: float, ease_kind: int, rise: float, waves: float = 0.0) -> void:
		var x: float = clampf(at.x + at.face * r.randf_range(lo, hi), -OUT, 1.0 + OUT);var y: float = at.base + r.randf_range(-rise, rise)
		moves.append([maxf(0.05, absf(x - at.x)) / speed * lerpf(1.25, 0.9, at.near), at.x, x, at.y, y, at.face, at.face, ease_kind, waves, at.near]);at.x = x;at.y = y
	var lap := 0
	while lap < 4 or side != home:
		at.x = -OUT if side < 0 else 1.0 + OUT;at.face = -side;at.near = r.randf()
		at.base = r.randf_range(-1.6, 1.6) * (0.3 if style == JELLY else 1.0);at.y = at.base
		hold.call(r.randf_range(0.3, 0.5))
		var back: bool = style in [SWIM, HOVER, BOTTOM, ZIG] and r.randf() < BACK;var cruise := r.randf_range(0.1, 0.135)
		while (at.x < 1.0 + OUT) if at.face > 0 else (at.x > -OUT):
			var pause := 0.0
			match style:
				SWIM: go.call(0.4, 0.9, r.randf_range(0.16, 0.28), 1, 0.8);pause = r.randf_range(0.3, 1.4)
				CRUISE: go.call(0.6, 1.0, cruise, 0, 0.8)
				DART: go.call(0.05, 0.11, r.randf_range(0.04, 0.07), 1, 0.15);go.call(0.5, 0.9, r.randf_range(0.55, 0.75), 2, 0.9)
				HOVER: go.call(0.1, 0.26, r.randf_range(0.17, 0.3), 2, 0.9);pause = r.randf_range(0.8, 2.2)
				BOTTOM: go.call(0.15, 0.45, r.randf_range(0.18, 0.3), 2, 1.0);pause = r.randf_range(0.9, 3.0)
				JELLY:
					for y in 3: go.call(0.1, 0.15, 0.12, 2, 0.0);at.y -= 0.45;moves[-1][4] = at.y
					if at.x > 0.0 and at.x < 1.0: go.call(0.1, 0.16, 0.045, 1, 0.0);at.y = at.base + 0.2;moves[-1][4] = at.y
				WAVE: go.call(3.0, 3.0, r.randf_range(0.16, 0.21), 0, 0.0, 5.0)
				ZIG: go.call(0.15, 0.45, r.randf_range(0.45, 0.75), 1, 1.0);pause = r.randf_range(0.3, 1.0) if r.randf() < 0.5 else 0.0
			if at.x < 0.0 or at.x > 1.0 or pause == 0.0: continue
			hold.call(pause)
			if back and at.x > 0.25 and at.x < 0.75:
				moves.append([TURN[style], at.x, at.x, at.y, at.y, at.face, -at.face, 0, 0, at.near]);at.face = -at.face;back = false
		side = signf(at.face);hold.call(0.25);lap += 1
	var starts := PackedFloat64Array();var total := 0.0;var runs := PackedFloat64Array();var run := 0.0
	for s in moves: starts.append(total);total += s[0];runs.append(run);run += absf(s[2] - s[1])
	return {"moves": moves, "starts": starts, "period": total, "runs": runs, "run": run, "bobs": roundf(total / 2.4), "phase": total * fposmod(variant * 0.618034 + style * 0.27, 1.0)}
