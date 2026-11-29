extends RefCounted
# 마을 거리를 돌아다니는 고양이 2마리·강아지 2마리와 물 위로 뛰어오르는 물고기. 그림은 픽셀랩, 걸음은 두 장면을 번갈아 그린다.

# [그림 이름, 쉬는 곳 x, 돌아다니는 폭, 거리 y, 한 바퀴 초]
const ANIMALS: = [
	["cat1", 560.0, 260.0, 8.0, 17.0],
	["cat2", 1330.0, 280.0, 21.0, 19.0],
	["dog1", 930.0, 320.0, 15.0, 13.0],
	["dog2", 1570.0, 130.0, 24.0, 15.0],
]
var tex: = {}

func _t(n: String) -> Texture2D:
	if not tex.has(n):
		var img: = Image.new()
		img.load_png_from_buffer(Marshalls.base64_to_raw(FileAccess.get_file_as_string("res://art/rift/pet_" + n + ".json")))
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
		var u: float = fposmod(t, leg) / leg
		var walking: bool = u < 0.55
		var x: float = lerpf(x0, x1, minf(u / 0.55, 1.0))
		var dir: float = -1.0 if x1 < x0 else 1.0
		if not visible_fn.call(x): continue
		var frame: int = int(t * 5.0 + i) % 2 if walking else 0
		var tx: Texture2D = _t(a[0] + "_" + str(frame))
		var sz: Vector2 = tx.get_size()
		var bob: float = -absf(sin(t * 10.0 + i)) if walking else 0.0
		var p: Vector2 = (o + Vector2(x, a[3] + bob)).round()
		m.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(dir, 1.0), 0.0, p))
		m.draw_texture(tx, Vector2(-sz.x / 2.0, -sz.y))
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

func draw_fish(c, vw: float, wy: float, t: float) -> void:
	for slot in 2:
		var period: float = 6.5 + slot * 2.3
		var tt: float = t + slot * 3.1
		var cyc: int = int(tt / period)
		var s: float = fposmod(tt, period) / 1.2
		if s > 1.5: continue
		var h: int = hash(Vector2i(cyc * 17 + slot, 91))
		var x0: float = 40.0 + float(h % 1000) / 1000.0 * (vw - 110.0)
		var y: float = wy + float((h / 1000) % 1000) / 1000.0 * 44.0
		var sh: Array = _sheet("jump" + str(slot + 1), 9)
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
