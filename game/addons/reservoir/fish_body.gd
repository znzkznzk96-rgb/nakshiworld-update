extends RefCounted
## 마을 수족관 물고기의 몸짓. 길(fish_swim.gd)을 따라가는 동안 몸을 굽히고, 지느러미를 하늘거리고, 가끔 딴짓을 한다.
## 물고기는 몸을 좌우로 굽혀 헤엄치므로, 옆에서 보면 꼬리가 짧아졌다 길어진다. 돌아설 때는 머리가 먼저 돌고 몸이 따라온다.
const SWIM = preload("res://addons/reservoir/fish_swim.gd")
enum {PLAIN, ROCKET, SNAKE, VEIL, WADDLE, WING, PULSE, WIGGLE}   # 보통 · 꼬리만 세차게 · 온몸 물결 · 하늘하늘 · 뒤뚱 · 날갯짓 · 오므림 · 촐싹
# 종 번호 순서대로
const BY_SPECIES := "007240430200020220037700740011037410132301110406004342005020315064111323451311114000000046022614521273300002313202221101"
const BEND := [0.18, 0.2, 0.13, 0.21, 0.2, 0.06, 0.07, 0.2]       # 꼬리가 좌우로 나가는 폭(몸길이 비율)
const RIPPLE := [4.2, 3.4, 8.0, 4.6, 4.5, 3.0, 3.0, 4.6]           # 몸에 들어가는 물결(라디안)
const REACH := [2.0, 3.5, 1.0, 1.6, 4.0, 2.0, 1.0, 1.5]            # 클수록 꼬리 끝만 움직인다
const REST := [3.4, 3.8, 3.6, 2.8, 7.0, 3.2, 2.8, 6.0]             # 가만히 있을 때 박자(초당 라디안)
const STRIDE := [32.0, 40.0, 30.0, 24.0, 34.0, 18.0, 30.0, 34.0]   # 나아간 만큼 더 치는 박자(수조 폭 하나에 라디안)
const FIN := [0.07, 0.03, 0.05, 0.16, 0.1, 0.32, 0.05, 0.06]       # 등·배 지느러미가 하늘거리는 크기
const PACE := [0.2, 0.115, 0.6, 0.15, 0.2, 0.05, 0.19, 0.6]        # 길 성격마다 보통 빠르기(초당 수조 폭)
enum {NONE, LOOK, SHIVER, PECK, LOOP, FLASH, COIL}                 # 딴짓: 두리번 · 부르르 · 콕콕 · 공중제비 · 옆구리 반짝 · 튀어 나가기 전 웅크리기
const ACT_TIME := [0.0, 1.5, 0.7, 1.3, 1.25, 0.8, 0.5]
const CUTS := 14   # 몸을 나누는 마디 수
static var acts: Dictionary = {}
static var tables: Array = []        # 몸짓 종류마다 마디별 [흔들리는 세기, 그 기울기, 마디 끝의 세기]
static var skins: Dictionary = {}    # 종마다 그림을 마디에 나눠 붙이는 자리
static var plain_index := PackedInt32Array()

static func table(kind: int) -> Array:
	if tables.is_empty():
		for q in REACH.size():
			var mid := PackedFloat32Array();var slope := PackedFloat32Array();var edge := PackedFloat32Array();var e: float = REACH[q]
			for j in CUTS + 1:
				var far := 1.0 - (j + 0.5) / CUTS
				mid.append(0.15 + 0.85 * pow(maxf(far, 0.0), e));slope.append(0.85 * e * pow(maxf(far, 0.0), e - 1.0));edge.append(0.15 + 0.85 * pow(1.0 - j / float(CUTS), e))
			tables.append([mid, slope, edge])
	return tables[kind]

static func weave(order: Array) -> PackedInt32Array:
	var index := PackedInt32Array()
	for j: int in order:
		for row in 2:
			var o: int = row * (CUTS + 1) + j
			index.append_array([o, o + 1, o + CUTS + 2, o, o + CUTS + 2, o + CUTS + 1])
	return index

## 길의 토막마다 무슨 딴짓을 할지. 길과 따로 정해 두므로 딴짓이 바뀌어도 가는 길은 그대로다
static func plan(style: int, variant: int) -> Array:
	var key := style * 100 + variant
	if acts.has(key): return acts[key]
	var r := RandomNumberGenerator.new();r.seed = 500 + key
	var moves: Array = SWIM.track(style, variant).moves;var list: Array = []
	for i in moves.size():
		var s: Array = moves[i];var act := NONE
		if s[5] == s[6]:
			if absf(s[2] - s[1]) < 0.001:   # 멈춰 있을 때
				act = (PECK if r.randf() < 0.6 else LOOK) if style == SWIM.BOTTOM else [LOOK, SHIVER, PECK, NONE][r.randi() % 4]
			elif style == SWIM.DART and s[7] == 1 and i + 1 < moves.size(): act = COIL
			elif s[0] > 1.4 and r.randf() < 0.7: act = [LOOP, FLASH, FLASH, SHIVER, SHIVER][r.randi() % 5]
		list.append(act if s[0] >= ACT_TIME[act] else NONE)
	acts[key] = list
	return list

## t초의 몸 모양: 점(위 가장자리 한 줄, 가운데 한 줄, 아래 가장자리 한 줄. 몸 가운데가 0,0), 등뼈와 앞뒤 깊이, 옆면이 보이는 정도, 반짝임.
## size는 물고기 그림 크기, room은 헤엄치는 폭과 높이, above는 위쪽 여유(모두 같은 단위)
static func shape(sp: int, variant: int, t: float, size: Vector2, room: Vector2, above: float) -> Dictionary:
	var style: int = SWIM.style_of(sp);var kind := int(BY_SPECIES[sp]);var k: Dictionary = SWIM.track(style, variant)
	var now: Dictionary = SWIM.step_at(k, t);var s: Array = k.moves[now.i];var turning: bool = s[5] != s[6]
	var speed: float = (SWIM.travel(k, t + 0.25) - SWIM.travel(k, t - 0.25)) / 0.5 if t > 0.25 else 0.0
	var beat: float = REST[kind] * t + STRIDE[kind] * SWIM.travel(k, t) + sp
	var bend: float = BEND[kind] * (0.5 + 0.5 * minf(1.5, speed / PACE[style]))
	var a: Vector3 = SWIM.pose(style, variant, t - 0.3);var b: Vector3 = SWIM.pose(style, variant, t + 0.3)
	var climb := clampf((b.y - a.y) * room.y / maxf(absf(b.x - a.x) * room.x, size.x * 0.6), -0.32, 0.32)
	if kind == WADDLE: climb += 0.13 * sin(beat * 0.45)
	# 딴짓: g는 0에서 1까지 진행, ease는 0에서 올라갔다 0으로 돌아오는 세기
	var act: int = plan(style, variant)[now.i];var g := 0.0
	if act != NONE: g = clampf((now.p * s[0] - (s[0] - ACT_TIME[act]) * (1.0 if act == COIL else 0.5)) / ACT_TIME[act], 0.0, 1.0)
	var ease := pow(sin(PI * g), 2.0);var way := 1.0 if now.i % 2 == 0 else -1.0;var spin := 0.0;var shift := Vector2.ZERO
	match act:
		PECK: climb += 0.62 * ease * (0.55 + 0.45 * sin(TAU * 4.0 * g))
		LOOP:
			var up := 1.0 if above > size.x * 1.1 else -1.0;var angle := TAU * smoothstep(0.0, 1.0, g)
			spin = -s[5] * up * angle;shift = Vector2(s[5] * sin(angle), -up * (1.0 - cos(angle))) * size.x * 0.45
	var pulse := 1.0 + (0.17 * sin(beat) if kind == PULSE else 0.0)
	var spine := PackedVector3Array();spine.resize(CUTS + 1);var side := PackedFloat32Array();side.resize(CUTS + 1)
	var at := Vector3.ZERO;var step := size.x * pulse / CUTS;var w: float = RIPPLE[kind];var tab := table(kind)
	var mids: PackedFloat32Array = tab[0];var slopes: PackedFloat32Array = tab[1];var edges: PackedFloat32Array = tab[2];var facing := 0.0 if s[5] > 0 else PI
	for j in CUTS + 1:
		spine[j] = at
		var c := (j + 0.5) / CUTS;var wave := beat + w * c
		var yaw := facing + atan(bend * (mids[j] * w * cos(wave) - slopes[j] * sin(wave)))
		if turning: yaw += PI * way * smoothstep(0.0, 1.0, now.p * 1.6 - 0.6 * (1.0 - c))
		elif act == LOOK: yaw += sin(TAU * g) * sin(PI * g) * smoothstep(0.25, 1.0, c)
		elif act == SHIVER: yaw += 0.5 * ease * sin(38.0 * t + 6.0 * c)
		elif act == COIL: yaw += 2.2 * ease * (c - 0.5) * way
		var flat := cos(yaw);side[j] = flat
		at += Vector3(flat * step, 0, sin(yaw) * step)
	var hub := spine[CUTS / 2 + 1];var points := PackedVector2Array();points.resize((CUTS + 1) * 3);var fin: float = FIN[kind]
	var tall := size.y * 0.5 * (2.0 - pulse) * (1.0 - 0.45 * (ease if act == FLASH else 0.0));var fan := 0.16 * sin(beat * 2.0);var trail := size.x * minf(fin, 0.16) * 0.45
	for j in CUTS + 1:
		var c := j / float(CUTS);var z := spine[j].z - hub.z;var flat := side[j] if j == 0 else (side[j] + side[j - 1]) * 0.5
		var mid := Vector2(spine[j].x - hub.x, (c - 0.55) * size.x * climb + z * 0.3 + bend * size.x * (0.75 if kind == SNAKE else 0.32) * edges[j] * sin(beat + w * c))
		# 앞으로 나온 마디는 조금 크게, 앞뒤를 보고 선 마디는 낮게(접힌 자리가 종이처럼 각지지 않는다)
		var half := tall * (1.0 + z / size.x * 0.3) * (0.7 + 0.3 * smoothstep(0.0, 0.75, absf(flat)))
		if c < 0.2: half *= 1.0 + fan * (1.0 - c * 5.0)   # 꼬리 지느러미가 폈다 접힌다
		var wave := beat + c * (1.5 if kind == WING else 5.0);var lift := sin(wave)
		var drag := flat * trail * (1.0 + 0.8 * sin(wave - 1.0))   # 지느러미 끝은 뒤로 끌린다
		points[j] = mid + Vector2(-drag, -half * (1.0 + fin * lift));points[j + CUTS + 1] = mid
		points[j + CUTS * 2 + 2] = mid + Vector2(-drag, half * (1.0 + fin * (-0.7 * lift if kind == WING else sin(wave + 2.1))))
	if spin != 0.0: points = Transform2D(spin, shift) * points
	return {"points": points, "spine": spine, "side": side, "folded": turning or act in [LOOK, COIL], "glint": ease if act == FLASH else 0.0}

static func draw(m, sp: int, variant: int, t: float, at: Vector2, size: Vector2, room: Vector2, above: float) -> void:
	var now := shape(sp, variant, t, size, room, above);var tex: Texture2D = m.fish_tex[sp]
	if not skins.has(sp):
		var full: Vector2 = tex.get_size();var src: Rect2 = Rect2(m.fish_used[sp]);var skin := PackedVector2Array()
		var back: bool = (sp == 22 or sp >= 40) != (sp in [64, 93])   # 원본 그림이 왼쪽을 보는 종. 오징어는 뾰족한 몸통이 앞으로 간다
		for row in 3:
			for j in CUTS + 1: skin.append((src.position + src.size * Vector2((CUTS - j if back else j) / float(CUTS), row * 0.5)) / full)
		skins[sp] = skin
	if plain_index.is_empty(): plain_index = weave(range(CUTS))
	var index := plain_index;var colors := PackedColorArray();colors.resize((CUTS + 1) * 3);colors.fill(Color.WHITE)
	if now.folded:   # 접혀 겹칠 때는 먼 마디부터 그리고, 돌아간 옆면은 살짝 어둡게
		var spine: PackedVector3Array = now.spine;var order: Array = range(CUTS)
		order.sort_custom(func(a, b): return spine[a].z + spine[a + 1].z < spine[b].z + spine[b + 1].z);index = weave(order)
		for j in colors.size(): colors[j] = Color.WHITE.darkened(0.25 * (1.0 - absf(now.side[j % (CUTS + 1)])))
	m.ui_commands.append(["triangles", index, Transform2D(0, at) * now.points, colors, skins[sp], tex])
	if now.glint > 0.3:
		var p: Vector2 = (at + now.points[CUTS + 1 + CUTS * 2 / 3]).round();var r: float = 1.0 + roundf(now.glint * 3.0)
		m._ui_rect(Rect2(p - Vector2(r, 0), Vector2(r * 2 + 1, 1)), Color(1, 1, 1, now.glint));m._ui_rect(Rect2(p - Vector2(0, r), Vector2(1, r * 2 + 1)), Color(1, 1, 1, now.glint))
