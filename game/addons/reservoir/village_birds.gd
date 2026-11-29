extends RefCounted
# 마을 새: 하늘을 나는 갈매기·까마귀·제비(배경)와 건물 주변을 무리 지어 날아다니는 참새(월드). 그림은 픽셀랩, 날갯짓은 위아래 눌림으로 표현.

const SKY: = [
	# [종류, 높이비율, 속도(음수=왼쪽), 크기, 날갯짓, 시작]
	["gull_sky", 0.30, 22.0, 1.0, 5.0, 0.0],
	["gull_sky", 0.44, -17.0, 0.8, 4.2, 0.45],
	["crow_sky", 0.12, 12.0, 1.0, 3.0, 0.7],
	["swallow_sky", 0.54, 38.0, 1.0, 9.0, 0.2],
	["swallow_sky", 0.62, -34.0, 0.85, 8.0, 0.85],
]
const FLOCKS: = [[4, 11.0], [6, 7.0], [3, 15.0]]  # [마리 수, 한 번 날아가는 데 걸리는 초 조절]
var tex: = {}

func _t(n: String) -> Texture2D:
	if not tex.has(n):
		var img: = Image.new()
		img.load_png_from_buffer(Marshalls.base64_to_raw(FileAccess.get_file_as_string("res://art/rift/bird_" + n + ".json")))
		tex[n] = ImageTexture.create_from_image(img)
	return tex[n]

# 새 한 마리: 발 위치 기준으로 놓고, 날갯짓에 따라 위아래로 눌렸다 펴진다.
func _bird(c, n: String, pos: Vector2, k: float, flap: float, dir: float, tilt: float = 0.0) -> void:
	var tx: Texture2D = _t(n)
	var sz: Vector2 = tx.get_size()
	var sy: float = 1.0 - 0.3 * (0.5 + 0.5 * sin(flap))
	c.draw_set_transform_matrix(Transform2D(tilt, Vector2(k * dir, k * sy), 0.0, pos))
	c.draw_texture(tx, Vector2(-sz.x / 2.0, -sz.y / 2.0))

func draw_sky(c, vw: float, top: float, shore: float, t: float, cam: float) -> void:
	var span: float = vw + 160.0
	for i in SKY.size():
		var b: Array = SKY[i]
		var sp: float = b[2]
		var x: float = fposmod(b[5] * span + t * sp - cam * 0.1, span) - 80.0
		if sp < 0: x = span - 160.0 - x
		var y: float = top + (shore - 50.0 - top) * b[1] + sin(t * 0.7 + i * 2.0) * 6.0
		_bird(c, b[0], Vector2(roundf(x), roundf(y)), b[3], t * b[4] + i * 1.7, -1.0 if sp < 0 else 1.0)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

# 참새 무리: 건물 주변의 임의 지점을 차례로 날아다닌다. o는 마을 원점, base는 월드 변환.
func draw_sparrows(m, o: Vector2, t: float, base: Transform2D) -> void:
	for f in FLOCKS.size():
		var leg: float = 6.0 + f * 1.3
		var idx: int = int(t / leg)
		var a: Vector2 = _spot(f, idx)
		var b: Vector2 = _spot(f, idx + 1)
		var u: float = fposmod(t, leg) / leg
		u = u * u * (3.0 - 2.0 * u)
		var center: Vector2 = a.lerp(b, u)
		var dir: float = -1.0 if b.x < a.x else 1.0
		for j in FLOCKS[f][0]:
			var ph: float = f * 5.0 + j * 1.9
			var off: Vector2 = Vector2(sin(t * 0.9 + ph) * 16.0 + (j - FLOCKS[f][0] / 2.0) * 7.0, cos(t * 1.3 + ph * 1.3) * 9.0)
			var p: Vector2 = o + center + off
			var tx: Texture2D = _t("sparrow")
			var sz: Vector2 = tx.get_size()
			var sy: float = 1.0 - 0.3 * (0.5 + 0.5 * sin(t * 22.0 + ph))
			m.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(0.45 * dir, 0.45 * sy), 0.0, p.round()))
			m.draw_texture(tx, Vector2(-sz.x / 2.0, -sz.y / 2.0))
	m.draw_set_transform_matrix(base)

func _spot(flock: int, idx: int) -> Vector2:
	var h: int = hash(Vector2i(flock * 131 + 7, idx * 977 + 3))
	var rx: float = float(h % 1000) / 1000.0
	var ry: float = float((h / 1000) % 1000) / 1000.0
	return Vector2(380.0 + rx * 1300.0, -175.0 + ry * 150.0)
