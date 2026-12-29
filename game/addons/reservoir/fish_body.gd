extends RefCounted
## 마을 수족관 물고기의 몸짓. 길(fish_swim.gd)을 따라가는 동안 몸을 굽히고, 지느러미를 하늘거리고, 가끔 딴짓을 한다.
## 물고기는 몸을 좌우로 굽혀 헤엄치므로, 옆에서 보면 꼬리가 짧아졌다 길어진다. 돌아설 때는 머리가 먼저 돌고 몸이 따라온다.
## 몸이 옆을 벗어나면(돌아서기, 이쪽 쳐다보기, 웅크리기) 두께표로 볼록한 입체를 만들어 돌린다.
const SWIM = preload("res://addons/reservoir/fish_swim.gd")
const VOLUME = preload("res://addons/reservoir/fish_volume.gd")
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
enum {NONE, LOOK, SHIVER, PECK, LOOP, FLASH, COIL}                 # 딴짓: 이쪽 쳐다보기 · 부르르 · 콕콕 · 공중제비 · 옆구리 반짝 · 튀어 나가기 전 웅크리기
const ACT_TIME := [0.0, 1.8, 0.7, 1.3, 1.25, 0.8, 0.5]
const CUTS := 14   # 몸을 나누는 마디 수
static var acts: Dictionary = {}
static var tables: Dictionary = {}   # 몸짓 종류와 마디 수마다 [흔들리는 세기, 그 기울기, 마디 끝의 세기]
static var skins: Dictionary = {}    # 종마다 그림을 마디에 나눠 붙이는 자리
static var bulks: Dictionary = {}    # 종마다 입체 [두께, 가로 기울기, 세로 기울기, 그림 붙이는 자리]
static var volumes := PackedByteArray()
static var plain_index := PackedInt32Array()

## 원본 그림이 왼쪽을 보는 종. 오징어는 뾰족한 몸통이 앞으로 간다
static func faces_left(sp: int) -> bool: return (sp == 22 or sp >= 40) != (SWIM.CATALOG.base(sp) in [64, 93])

static func table(kind: int, cuts: int) -> Array:
	var key := kind * 100 + cuts
	if not tables.has(key):
		var mid := PackedFloat32Array();var slope := PackedFloat32Array();var edge := PackedFloat32Array();var e: float = REACH[kind]
		for j in cuts + 1:
			var far := maxf(0.0, 1.0 - (j + 0.5) / cuts)
			mid.append(0.15 + 0.85 * pow(far, e));slope.append(0.85 * e * pow(far, e - 1.0));edge.append(0.15 + 0.85 * pow(1.0 - j / float(cuts), e))
		tables[key] = [mid, slope, edge]
	return tables[key]

static func skin(m, sp: int, cuts: int, rows: int) -> PackedVector2Array:
	var tex: Texture2D = m.fish_tex[sp];var full: Vector2 = tex.get_size();var src: Rect2 = Rect2(m.fish_used[sp]);var out := PackedVector2Array();var back := faces_left(sp)
	for i in rows + 1:
		for j in cuts + 1: out.append((src.position + src.size * Vector2((cuts - j if back else j) / float(cuts), i / float(rows))) / full)
	return out

## 길의 토막마다 무슨 딴짓을 할지. 길과 따로 정해 두므로 딴짓이 바뀌어도 가는 길은 그대로다
static func plan(style: int, variant: int) -> Array:
	var key := style * 100 + variant
	if acts.has(key): return acts[key]
	var r := RandomNumberGenerator.new();r.seed = 500 + key
	var moves: Array = SWIM.track(style, variant).moves;var list: Array = []
	for i in moves.size():
		var s: Array = moves[i];var act := NONE
		var middle: float = (s[1] + s[2]) * 0.5
		if s[5] == s[6] and middle > 0.12 and middle < 0.88:
			if absf(s[2] - s[1]) < 0.001:   # 멈춰 있을 때
				act = (PECK if r.randf() < 0.6 else LOOK) if style == SWIM.BOTTOM else [LOOK, SHIVER, PECK, NONE][r.randi() % 4]
			elif style == SWIM.DART and s[7] == 1: act = COIL
			elif s[0] > 1.4 and r.randf() < 0.7: act = [LOOP, FLASH, FLASH, SHIVER, SHIVER][r.randi() % 5]
		list.append(act if s[0] >= ACT_TIME[act] else NONE)
	acts[key] = list
	return list

## t초의 몸 모양: 점(위 가장자리 한 줄, 가운데 한 줄, 아래 가장자리 한 줄. 몸 가운데가 0,0), 등뼈와 앞뒤 깊이, 옆면이 보이는 정도, 반짝임.
## size는 물고기 그림 크기, room은 헤엄치는 폭과 높이, above는 위쪽 여유(모두 같은 단위)
static func shape(sp: int, variant: int, t: float, size: Vector2, room: Vector2, above: float) -> Dictionary:
	var style: int = SWIM.style_of(sp);var kind := int(BY_SPECIES[SWIM.CATALOG.base(sp)]);var k: Dictionary = SWIM.track(style, variant)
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
	var ease := pow(sin(PI * g), 2.0);var way: float = s[5];var spin := 0.0;var shift := Vector2.ZERO
	match act:
		PECK: climb += 0.62 * ease * (0.55 + 0.45 * sin(TAU * 4.0 * g))
		LOOP:
			var up := 1.0 if above > size.x * 1.1 else -1.0;var angle := TAU * smoothstep(0.0, 1.0, g)
			spin = -s[5] * up * angle;shift = Vector2(s[5] * sin(angle), -up * (1.0 - cos(angle))) * size.x * 0.45
	var pulse := 1.0 + (0.17 * sin(beat) if kind == PULSE else 0.0)
	var folded: bool = turning or (act in [LOOK, COIL] and ease > 0.0);var cuts: int = VOLUME.NX if folded else CUTS
	var spine := PackedVector3Array();spine.resize(cuts + 1);var yaws := PackedFloat32Array();yaws.resize(cuts + 1)
	var at := Vector3.ZERO;var step := size.x * pulse / cuts;var w: float = RIPPLE[kind];var tab := table(kind, cuts)
	var mids: PackedFloat32Array = tab[0];var slopes: PackedFloat32Array = tab[1];var edges: PackedFloat32Array = tab[2];var facing := 0.0 if s[5] > 0 else PI
	for j in cuts + 1:
		spine[j] = at
		var c := (j + 0.5) / cuts;var wave := beat + w * c
		var yaw := facing + atan(bend * (mids[j] * w * cos(wave) - slopes[j] * sin(wave)))
		if turning: yaw += PI * way * smoothstep(0.0, 1.0, now.p * 1.35 - 0.35 * (1.0 - c))
		elif act == LOOK: yaw += 1.2 * ease * way * (0.45 + 0.55 * c)
		elif act == SHIVER: yaw += 0.5 * ease * sin(38.0 * t + 6.0 * c)
		elif act == COIL: yaw += 1.8 * ease * (c - 0.5) * way
		yaws[j] = yaw;at += Vector3(cos(yaw) * step, 0, sin(yaw) * step)
	var hub := spine[roundi(cuts * 0.55)];var points := PackedVector2Array();points.resize((cuts + 1) * 3);var fin: float = FIN[kind]
	var tall := size.y * 0.5 * (2.0 - pulse) * (1.0 - 0.45 * (ease if act == FLASH else 0.0));var fan := 0.16 * sin(beat * 2.0);var trail := size.x * minf(fin, 0.16) * 0.45
	for j in cuts + 1:
		var c := j / float(cuts);spine[j] -= hub;var z := spine[j].z
		var mid := Vector2(spine[j].x, (c - 0.55) * size.x * climb + z * 0.2 + bend * size.x * (0.75 if kind == SNAKE else 0.32) * edges[j] * sin(beat + w * c))
		var half := tall * (1.0 + z / size.x * 0.3)   # 앞으로 나온 마디는 조금 크게
		if c < 0.2: half *= 1.0 + fan * (1.0 - c * 5.0)   # 꼬리 지느러미가 폈다 접힌다
		var wave := beat + c * (1.5 if kind == WING else 5.0);var lift := sin(wave)
		var drag := cos(yaws[j]) * trail * (1.0 + 0.8 * sin(wave - 1.0))   # 지느러미 끝은 뒤로 끌린다
		points[j] = mid + Vector2(-drag, -half * (1.0 + fin * lift));points[j + cuts + 1] = mid
		points[j + cuts * 2 + 2] = mid + Vector2(-drag, half * (1.0 + fin * (-0.7 * lift if kind == WING else sin(wave + 2.1))))
	if spin != 0.0: points = Transform2D(spin, shift) * points
	return {"points": points, "spine": spine, "yaws": yaws, "cuts": cuts, "folded": folded, "round": minf(1.0, sin(PI * now.p) * 2.0) if turning else minf(1.0, ease * 2.0), "glint": ease if act == FLASH else 0.0}

static func draw(m, sp: int, variant: int, t: float, at: Vector2, size: Vector2, room: Vector2, above: float, tint: Color = Color.WHITE) -> void:
	var now := shape(sp, variant, t, size, room, above);var tex: Texture2D = m.fish_tex[sp]
	if now.folded: _solid(m, sp, now, at, size, tint);return
	if not skins.has(sp): skins[sp] = skin(m, sp, CUTS, 2)
	if plain_index.is_empty():
		for o in CUTS * 2 + 1: if o != CUTS: plain_index.append_array([o, o + 1, o + CUTS + 2, o, o + CUTS + 2, o + CUTS + 1])
	var colors := PackedColorArray();colors.resize((CUTS + 1) * 3);colors.fill(tint)
	m.ui_commands.append(["triangles", plain_index, Transform2D(0, at) * now.points, colors, skins[sp], tex])
	if now.glint > 0.3:
		var p: Vector2 = (at + now.points[CUTS + 1 + CUTS * 2 / 3]).round();var r: float = 1.0 + roundf(now.glint * 3.0)
		m._ui_rect(Rect2(p - Vector2(r, 0), Vector2(r * 2 + 1, 1)), Color(1, 1, 1, now.glint));m._ui_rect(Rect2(p - Vector2(0, r), Vector2(1, r * 2 + 1)), Color(1, 1, 1, now.glint))

static func bulk(m, sp: int) -> Array:
	if bulks.has(sp): return bulks[sp]
	var line: int = VOLUME.NX + 1;var count: int = line * (VOLUME.NY + 1)
	if volumes.is_empty(): volumes = Marshalls.base64_to_raw(VOLUME.DATA).decompress(count * VOLUME.SPECIES, FileAccess.COMPRESSION_DEFLATE)
	var thick := PackedFloat32Array();var across := PackedFloat32Array();var down := PackedFloat32Array();var src: Vector2 = Rect2(m.fish_used[sp]).size
	for q in count: thick.append(volumes[SWIM.CATALOG.base(sp) * count + q] / 800.0)
	for i in VOLUME.NY + 1:
		for j in line:
			across.append((thick[i * line + mini(j + 1, VOLUME.NX)] - thick[i * line + maxi(j - 1, 0)]) * VOLUME.NX * 0.5)
			down.append((thick[mini(i + 1, VOLUME.NY) * line + j] - thick[maxi(i - 1, 0) * line + j]) * VOLUME.NY * 0.5 * src.x / src.y)
	bulks[sp] = [thick, across, down, skin(m, sp, VOLUME.NX, VOLUME.NY)]
	return bulks[sp]

## 양 옆면을 두께만큼 부풀려 돌린다. 보는 쪽을 향한 면만, 먼 마디부터 그린다. 비스듬한 면은 어두워 둥글어 보인다
static func _solid(m, sp: int, now: Dictionary, at: Vector2, size: Vector2, tint: Color) -> void:
	var b := bulk(m, sp);var thick: PackedFloat32Array = b[0];var across: PackedFloat32Array = b[1];var down: PackedFloat32Array = b[2]
	var line: int = now.cuts + 1;var rows: int = VOLUME.NY;var flat: PackedVector2Array = now.points;var spine: PackedVector3Array = now.spine;var yaws: PackedFloat32Array = now.yaws
	var points := PackedVector2Array();var colors := PackedColorArray();var uvs := PackedVector2Array();var index := PackedInt32Array()
	for side: float in [1.0, -1.0]:
		uvs.append_array(b[3])
		for i in rows + 1:
			var v := i * 2.0 / rows
			for j in line:
				var q := i * line + j;var th := thick[q] * size.x * side;var co := cos(yaws[j]);var si := sin(yaws[j])
				var p := flat[j].lerp(flat[j + line], v) if v < 1.0 else flat[j + line].lerp(flat[j + line * 2], v - 1.0)
				points.append(at + p + Vector2(-si * th, co * th * 0.2 * now.round))
				var light: float = (0.4 * down[q] + 0.92 * (side * co - across[q] * si)) / sqrt(1.0 + across[q] * across[q] + down[q] * down[q])
				var shade: float = lerpf(1.0, 0.5 + 0.5 * clampf(light * 1.12, 0.0, 1.0), now.round)
				colors.append(Color(tint.r * shade, tint.g * shade, tint.b * shade))
	var order: Array = range(line - 1);order.sort_custom(func(a, c): return spine[a].z + spine[a + 1].z < spine[c].z + spine[c + 1].z)
	for j: int in order:
		for side in 2:
			for i in rows:
				var o: int = (side * (rows + 1) + i) * line + j
				if ((points[o + line + 1] - points[o]).cross(points[o + line] - points[o + 1]) > 0.0) == (side == 0): index.append_array([o, o + 1, o + line + 1, o, o + line + 1, o + line])
	m.ui_commands.append(["triangles", index, points, colors, uvs, m.fish_tex[sp]])
