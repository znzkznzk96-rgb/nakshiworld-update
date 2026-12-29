extends RefCounted
# 마을 거리를 돌아다니는 고양이 2마리·강아지 2마리와 물 위로 뛰어오르는 물고기. 그림은 픽셀랩, 걸음은 여덟 장면이다.

# [그림 이름, 쉬는 곳 x, 돌아다니는 폭, 거리 y, 한 바퀴 초, 한 걸음 바퀴에 나아가는 거리]
const ANIMALS: = [
	["cat1", 560.0, 260.0, 8.0, 17.0, 17.0],
	["cat2", 1330.0, 280.0, 21.0, 19.0, 17.0],
	["dog1", 930.0, 320.0, 15.0, 13.0, 22.0],
	["dog2", 1570.0, 130.0, 24.0, 15.0, 22.0],
]
const TROT: = 1.25      # 1초에 도는 걸음 바퀴. 멀리 갈 때는 시간 안에 닿도록 더 빨라진다
var tex: = {}

func _t(n: String) -> Texture2D:
	if not tex.has(n):
		var path: String = "res://art/rift/bird_gull_sheet.json" if n == "gullfly_sheet" else "res://art/rift/pet_" + n + ".json"
		var img: = Image.new()
		img.load_png_from_buffer(Marshalls.base64_to_raw(FileAccess.get_file_as_string(path)))
		tex[n] = ImageTexture.create_from_image(img)
	return tex[n]

func _spot(a: Array, idx: int, i: int) -> float:
	var h: int = hash(Vector2i(i * 71 + 5, idx * 389 + 11))
	return clampf(a[1] + (float(h % 1000) / 500.0 - 1.0) * a[2], 380.0, 1700.0)

func draw_animals(m, o: Vector2, t: float, base: Transform2D, visible_fn: Callable) -> void:
	for i in ANIMALS.size():
		var a: Array = ANIMALS[i]
		var leg: float = a[4]
		var idx: int = int(t / leg)
		var x0: float = _spot(a, idx, i)
		var x1: float = _spot(a, idx + 1, i)
		var gone: float = fposmod(t, leg)
		var way: float = maxf(absf(x1 - x0), 0.1)
		var time: float = minf(way / (a[5] * TROT), leg * 0.85)
		var walking: bool = gone < time
		var x: float = lerpf(x0, x1, minf(gone / time, 1.0))
		var dir: float = -1.0 if x1 < x0 else 1.0
		if not visible_fn.call(x): continue
		var frame: int = int(absf(x - x0) / a[5] * 8.0) % 8 if walking else 0      # 걸은 거리만큼만 발을 옮긴다
		var tx: Texture2D = _t(a[0] + "_walk")
		var fw: float = tx.get_width() / 8.0
		var fh: float = tx.get_height()
		var p: Vector2 = (o + Vector2(x, a[3])).round()
		m.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(dir, 1.0), 0.0, p))
		m.draw_texture_rect_region(tx, Rect2(-fw / 2.0, 1.0 - fh, fw, fh), Rect2(frame * fw, 0, fw, fh))      # 발밑 한 줄은 테두리
	m.draw_set_transform_matrix(base)

# 풀밭 위를 팔랑거리는 나비 3마리. 날갯짓 8장.
const BUTTERFLIES: = [[515.0, -26.0, 0.0], [1155.0, -30.0, 2.1], [800.0, -38.0, 4.2]]

func draw_butterflies(m, o: Vector2, t: float, base: Transform2D, visible_fn: Callable) -> void:
	var tx: Texture2D = _t("butterfly")
	var fw: float = tx.get_width() / 8.0
	var fh: float = tx.get_height()
	for b in BUTTERFLIES:
		var ph: float = b[2]
		var pos: Vector2 = Vector2(b[0] + sin(t * 0.45 + ph) * 46.0 + sin(t * 1.1 + ph) * 7.0, b[1] + sin(t * 0.8 + ph * 2.0) * 13.0 + sin(t * 3.0 + ph) * 3.0)
		if not visible_fn.call(pos.x): continue
		var dir: float = 1.0 if cos(t * 0.45 + ph) >= 0.0 else -1.0
		var fr: int = int(t * 11.0 + ph * 2.0) % 8
		m.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(dir, 1.0), 0.0, (o + pos).round()))
		m.draw_texture_rect_region(tx, Rect2(-fw / 2.0, -fh / 2.0, fw, fh), Rect2(fr * fw, 0, fw, fh))
	m.draw_set_transform_matrix(base)

# 선착장 쪽 말뚝에 앉아 있다가 날아가는 갈매기. 앉기·날아오르기는 픽셀랩 13장, 날아간 뒤에는 하늘 갈매기 날갯짓을 쓴다.
const PERCH_X: = 660.0
const PERCH_Y: = 24.0
const PERCH_CYCLE: = 24.0

func draw_perch(m, o: Vector2, t: float, base: Transform2D, visible_fn: Callable) -> void:
	if not visible_fn.call(PERCH_X): return
	var tx: Texture2D = _t("gullperch")
	var fw: float = tx.get_width() / 13.0
	var fh: float = tx.get_height()
	var u: float = fposmod(t, PERCH_CYCLE)
	var frame: int = 12
	var alpha: float = 1.0
	if u < 10.0:
		frame = 0
		if fposmod(t, 4.3) < 0.35: frame = 1 + int(t / 4.3) % 3
	elif u < 10.9:
		frame = 4 + mini(int((u - 10.0) / 0.9 * 6.0), 5)
	elif u > 22.5:
		frame = 0
		alpha = (u - 22.5) / 1.5
	var p: Vector2 = (o + Vector2(PERCH_X, PERCH_Y)).round()
	m.draw_set_transform_matrix(base * Transform2D(0.0, Vector2.ONE, 0.0, p))
	m.draw_texture_rect_region(tx, Rect2(-fw / 2.0, -fh, fw, fh), Rect2(frame * fw, 0, fw, fh), Color(1, 1, 1, alpha))
	if u >= 10.9 and u < 15.5:
		var v: float = (u - 10.9) / 4.6
		var gt: Texture2D = _t("gullfly_sheet")
		var gw: float = gt.get_width() / 8.0
		var gh: float = gt.get_height()
		var gp: Vector2 = Vector2(2.0 + v * 150.0, -fh + 6.0 - v * 90.0 - sin(v * 6.0) * 4.0)
		var gf: int = int(t * 12.0) % 8
		m.draw_set_transform_matrix(base * Transform2D(0.0, Vector2.ONE, 0.0, (p + gp).round()))
		m.draw_texture_rect_region(gt, Rect2(-gw / 2.0, -gh / 2.0, gw, gh), Rect2(gf * gw, 0, gw, gh), Color(1, 1, 1, 1.0 - maxf(0.0, v - 0.7) / 0.3))
	m.draw_set_transform_matrix(base)

# 물 위로 가끔 뛰어오르는 물고기(은빛 물고기, 비단잉어). 화면 좌표(c)에 그린다. wy는 물 표면 높이.
# 뛰어오르는 모습은 픽셀랩 연속 그림 9장, 떨어지면 물보라가 퍼진다.
func _sheet(n: String, frames: int) -> Array:
	var tx: Texture2D = _tex_json(n)
	return [tx, tx.get_width() / float(frames), tx.get_height()]

func _tex_json(n: String) -> Texture2D:
	if not tex.has(n):
		var img: = Image.new()
		img.load_png_from_buffer(Marshalls.base64_to_raw(FileAccess.get_file_as_string("res://art/rift/pet_" + n + ".json")))
		tex[n] = ImageTexture.create_from_image(img)
	return tex[n]

func draw_fish(c, vw: float, wy: float, t: float, ox: float, base: Transform2D) -> void:
	for slot in 4:
		var period: float = 5.5 + slot * 1.9
		var tt: float = t + slot * 3.1
		var cyc: int = int(tt / period)
		var s: float = fposmod(tt, period) / 1.2
		if s > 1.5: continue
		var h: int = hash(Vector2i(cyc * 17 + slot, 91))
		# 물 위 마을 자리에 묶여 있어서 화면을 밀면 같이 밀려난다.
		var x0: float = (base * Vector2(ox + 150.0 + float(h % 1000) / 1000.0 * 1500.0, 0.0)).x
		if x0 < -30.0 or x0 > vw + 30.0: continue
		var y: float = wy + float((h / 1000) % 1000) / 1000.0 * 44.0
		var sh: Array = _sheet("jump" + str(slot % 2 + 1), 9)
		var fw: float = sh[1]
		var fh: float = sh[2]
		if s < 1.0:
			var fr: int = mini(int(s * 9.0), 8)
			c.draw_set_transform_matrix(Transform2D.IDENTITY)
			c.draw_texture_rect_region(sh[0], Rect2(Vector2(roundf(x0 - fw / 2.0), roundf(y - fh)), Vector2(fw, fh)), Rect2(fr * fw, 0, fw, fh))
		else:
			# 떨어진 자리에 물보라: 커지면서 옅어진다
			var u: float = (s - 1.0) / 0.5
			var sp: Texture2D = _tex_json("splash")
			var k: float = 0.7 + 0.5 * u
			var sz: Vector2 = sp.get_size() * k
			c.draw_texture_rect(sp, Rect2(Vector2(roundf(x0 + 4.0 - sz.x / 2.0), roundf(y - sz.y + 2.0)), sz.round()), false, Color(1, 1, 1, 1.0 - u))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)
