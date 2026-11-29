extends RefCounted
# 마을 새: 하늘을 나는 갈매기·까마귀·제비(배경)와 건물 주변을 무리 지어 날아다니는 참새(월드). 그림은 픽셀랩, 날갯짓은 위아래 눌림으로 표현.

const SKY: = [
	# [종류, 높이비율, 속도(음수=왼쪽), 크기, 날갯짓, 시작]
	["gull", 0.30, 22.0, 1.0, 2.2, 0.0],
	["crow", 0.12, 12.0, 1.0, 1.8, 0.7],
	["swallow", 0.54, 38.0, 1.0, 4.0, 0.2],
]
const FLOCKS: = [[4, 11.0], [6, 7.0], [3, 15.0]]  # [마리 수, 한 번 날아가는 데 걸리는 초 조절]
var tex: = {}
const FRAMES: = 8

func _t(n: String) -> Texture2D:
	if not tex.has(n):
		var img: = Image.new()
		img.load_png_from_buffer(Marshalls.base64_to_raw(FileAccess.get_file_as_string("res://art/rift/bird_" + n + ("" if n.ends_with("_land") or n.ends_with("_tilt") else "_sheet") + ".json")))
		tex[n] = ImageTexture.create_from_image(img)
	return tex[n]

# 새 한 마리: 날갯짓 8장을 차례로 돌린다. cycles는 초당 날갯짓 횟수.
func _bird(c, n: String, pos: Vector2, k: float, t: float, cycles: float, phase: float, dir: float) -> void:
	var tx: Texture2D = _t(n)
	var fw: float = tx.get_width() / float(FRAMES)
	var fh: float = tx.get_height()
	var f: int = int((t * cycles + phase) * FRAMES) % FRAMES
	c.draw_set_transform_matrix(Transform2D(0.0, Vector2(k * dir, k), 0.0, pos))
	c.draw_texture_rect_region(tx, Rect2(-fw / 2.0, -fh / 2.0, fw, fh), Rect2(f * fw, 0, fw, fh))

func draw_sky(c, vw: float, top: float, shore: float, t: float, cam: float) -> void:
	var span: float = vw + 400.0
	for i in SKY.size():
		var b: Array = SKY[i]
		var sp: float = b[2]
		# 마을 하늘에 묶여 있어서, 화면을 밀면 멀리 있는 것처럼 천천히 같이 밀려난다.
		var raw: float = b[5] * span + t * sp - cam * 0.6 + 120.0
		var x: float = fposmod(raw, span) - 120.0
		var y: float = top + (shore - 50.0 - top) * b[1] + sin(t * 0.7 + i * 2.0) * 6.0
		var dir: float = -1.0 if sp < 0 else 1.0
		_bird(c, b[0], Vector2(roundf(x), roundf(y)), b[3], t, b[4], i * 0.37, dir)
		# 한 번 지나갈 때마다 1마리 또는 2마리(두 번째는 조금 뒤에서 날아온다)
		if hash(Vector2i(i * 13 + 5, floori(raw / span))) % 2 == 0:
			_bird(c, b[0], Vector2(roundf(x - dir * 64.0), roundf(y + 14.0)), b[3] * 0.85, t, b[4], i * 0.37 + 0.5, dir)
	_far_flocks(c, vw, top, shore, t)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

# 멀리 하늘 뒤쪽을 느릿하게 지나가는 철새 무리: 어두운 실루엣 V자 대형.
# [마리 수, 높이 비율, 속도(음수=왼쪽), 크기, 시작 위치]
const FAR: = [[9, 0.22, 14.0, 0.42, 0.15], [6, 0.40, -10.0, 0.34, 0.65], [11, 0.12, 8.0, 0.30, 0.9]]

func _far_flocks(c, vw: float, top: float, shore: float, t: float) -> void:
	var tx: Texture2D = _t("swallow")
	var fw: float = tx.get_width() / float(FRAMES)
	var fh: float = tx.get_height()
	var span: float = vw + 400.0
	for i in FAR.size():
		var g: Array = FAR[i]
		var dir: float = -1.0 if g[2] < 0 else 1.0
		for j in g[0]:
			var row: int = (j + 1) / 2
			var side: float = 1.0 if j % 2 == 0 else -1.0
			var x: float = fposmod(g[4] * span + t * g[2], span) - 200.0 - dir * row * 16.0
			var y: float = top + (shore - 50.0 - top) * g[1] + row * side * 6.0 + sin(t * 0.5 + j) * 2.0
			var fr: int = int((t * 1.6 + j * 0.21) * FRAMES) % FRAMES
			c.draw_set_transform_matrix(Transform2D(0.0, Vector2(g[3] * dir, g[3]), 0.0, Vector2(roundf(x), roundf(y))))
			c.draw_texture_rect_region(tx, Rect2(-fw / 2.0, -fh / 2.0, fw, fh), Rect2(fr * fw, 0, fw, fh), Color(0.12, 0.1, 0.2, 0.6))

# 참새 무리: 건물 주변의 임의 지점을 차례로 날아다닌다. o는 마을 원점, base는 월드 변환.
# 참새 무리: 건물 주변을 날아다니다가(16초) 지붕이나 거리에 다 같이 내려앉아 쉬고(약 13초), 한꺼번에 날아올라 다시 돌아다닌다.
# 앉아 있는 동안 참새마다 제각각 갸웃거린다. 날기·내려앉기·갸웃은 픽셀랩 모션.
const PERCH_L: = 42.0
const ROOFS: = [
	[Vector2(993, -110), Vector2(1066, -110), Vector2(1078, -110)],
	[Vector2(1225, -93), Vector2(1286, -93), Vector2(1268, -139)],
	[Vector2(590, -110), Vector2(628, -110)],
	[Vector2(1633, -104), Vector2(1669, -104)],
	[Vector2(411, -110), Vector2(420, -110)],
	[Vector2(1495, -101), Vector2(1488, -101)],
]
const GROUNDS: = [430.0, 800.0, 1250.0, 1560.0]

func _perch_spot(f: int, j: int, n: int, cyc: int) -> Vector2:
	var z: int = hash(Vector2i(f * 53 + cyc * 7, 19)) % (ROOFS.size() + GROUNDS.size())
	if z < ROOFS.size():
		var sp: Array = ROOFS[z]
		return sp[j % sp.size()] + Vector2(float(j / sp.size()) * 7.0 - 3.0, 0.0)
	return Vector2(GROUNDS[z - ROOFS.size()] + (j - n / 2.0) * 10.0, 26.0 + (j % 2) * 5.0)

# 날아다닐 때의 위치(마을 원점 기준)와 방향
func _fly_pos(f: int, j: int, t: float) -> Array:
	var leg: float = 6.0 + f * 1.3
	var idx: int = int(t / leg)
	var a: Vector2 = _spot(f, idx)
	var b: Vector2 = _spot(f, idx + 1)
	var u: float = fposmod(t, leg) / leg
	u = u * u * (3.0 - 2.0 * u)
	var ph: float = f * 5.0 + j * 1.9
	var off: Vector2 = Vector2(sin(t * 0.9 + ph) * 16.0 + (j - FLOCKS[f][0] / 2.0) * 7.0, cos(t * 1.3 + ph * 1.3) * 9.0)
	return [a.lerp(b, u) + off, -1.0 if b.x < a.x else 1.0]

func _draw_fly(m, o: Vector2, base: Transform2D, p: Vector2, dir: float, f: int, t: float, ph: float) -> void:
	var tx: Texture2D = _t("sparrow" if f % 2 == 0 else "sparrow2")
	var fw: float = tx.get_width() / float(FRAMES)
	var fh: float = tx.get_height()
	var fr: int = int((t * 7.0 + ph) * FRAMES / 2.0) % FRAMES
	m.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(dir, 1.0), 0.0, (o + p).round()))
	m.draw_texture_rect_region(tx, Rect2(-fw / 2.0, -fh / 2.0, fw, fh), Rect2(fr * fw, 0, fw, fh))

func _draw_perched(m, o: Vector2, base: Transform2D, p: Vector2, dir: float, f: int, sheet: String, frames: int, fr: int) -> void:
	var tx: Texture2D = _t(("sparrow" if f % 2 == 0 else "sparrow2") + "_" + sheet)
	var fw: float = tx.get_width() / float(frames)
	var fh: float = tx.get_height()
	m.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(dir, 1.0), 0.0, (o + p).round()))
	m.draw_texture_rect_region(tx, Rect2(-fw / 2.0, -fh, fw, fh), Rect2(fr * fw, 0, fw, fh))

func draw_sparrows(m, o: Vector2, t: float, base: Transform2D) -> void:
	for f in FLOCKS.size():
		var n: int = FLOCKS[f][0]
		var t2: float = t + f * 11.0
		var cyc: int = int(t2 / PERCH_L)
		var u: float = fposmod(t2, PERCH_L)
		for j in n:
			var ph: float = f * 5.0 + j * 1.9
			var spot: Vector2 = _perch_spot(f, j, n, cyc)
			var hv: int = hash(Vector2i(f * 17 + j, cyc * 5 + 1))
			var face: float = 1.0 if hv % 2 == 0 else -1.0
			var up: float = spot.y - 9.0
			var fly_now: Array = _fly_pos(f, j, t)
			if u < 16.0:
				_draw_fly(m, o, base, fly_now[0], fly_now[1], f, t, ph)
			elif u < 19.0:
				var s: float = (u - 16.0) / 3.0
				s = s * s * (3.0 - 2.0 * s)
				var st: Array = _fly_pos(f, j, t - (u - 16.0))
				var tgt: Vector2 = Vector2(spot.x, up)
				_draw_fly(m, o, base, st[0].lerp(tgt, s), -1.0 if tgt.x < st[0].x else 1.0, f, t, ph)
			elif u < 20.0:
				_draw_perched(m, o, base, spot, face, f, "land", 11, mini(int((u - 19.0) * 11.0), 10))
			elif u < 32.0 + (j % 3) * 0.25:
				var period: float = 2.5 + float(hv % 30) / 10.0
				var tt: float = fposmod(t + j * 1.37 + f * 3.1, period)
				var fr: int = mini(int(tt / 0.9 * 8.0), 7) if tt < 0.9 else 0
				_draw_perched(m, o, base, spot, face, f, "tilt", 8, fr)
			elif u < 33.0 + (j % 3) * 0.25:
				var e: float = u - (32.0 + (j % 3) * 0.25)
				_draw_fly(m, o, base, Vector2(spot.x, up - e * 8.0), face, f, t, ph)
			elif u < 36.0:
				var e2: float = u - (33.0 + (j % 3) * 0.25)
				var s2: float = clampf(e2 / (3.0 - (j % 3) * 0.25), 0.0, 1.0)
				s2 = s2 * s2 * (3.0 - 2.0 * s2)
				var start: Vector2 = Vector2(spot.x, up - 8.0)
				_draw_fly(m, o, base, start.lerp(fly_now[0], s2), -1.0 if fly_now[0].x < start.x else 1.0, f, t, ph)
			else:
				_draw_fly(m, o, base, fly_now[0], fly_now[1], f, t, ph)
	m.draw_set_transform_matrix(base)

func _spot(flock: int, idx: int) -> Vector2:
	var h: int = hash(Vector2i(flock * 131 + 7, idx * 977 + 3))
	var rx: float = float(h % 1000) / 1000.0
	var ry: float = float((h / 1000) % 1000) / 1000.0
	return Vector2(380.0 + rx * 1300.0, -175.0 + ry * 150.0)
