extends RefCounted
# 마을 새: 하늘을 나는 갈매기·까마귀·제비(배경)와 건물 주변을 무리 지어 날아다니는 참새(월드). 그림은 픽셀랩, 날갯짓은 위아래 눌림으로 표현.

const SKY: = [
	# [종류, 높이비율, 속도(음수=왼쪽), 크기, 날갯짓, 시작]
	["gull", 0.30, 22.0, 1.0, 2.2, 0.0],
	["gull", 0.44, -17.0, 0.8, 1.9, 0.45],
	["crow", 0.12, 12.0, 1.0, 1.8, 0.7],
	["swallow", 0.54, 38.0, 1.0, 4.0, 0.2],
	["swallow", 0.62, -34.0, 0.85, 3.6, 0.85],
]
const FLOCKS: = [[4, 11.0], [6, 7.0], [3, 15.0]]  # [마리 수, 한 번 날아가는 데 걸리는 초 조절]
var tex: = {}
const FRAMES: = 8

func _t(n: String) -> Texture2D:
	if not tex.has(n):
		var img: = Image.new()
		img.load_png_from_buffer(Marshalls.base64_to_raw(FileAccess.get_file_as_string("res://art/rift/bird_" + n + "_sheet.json")))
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
	var span: float = vw + 160.0
	for i in SKY.size():
		var b: Array = SKY[i]
		var sp: float = b[2]
		var x: float = fposmod(b[5] * span + t * sp, span) - 80.0
		if sp < 0: x = span - 160.0 - x
		var y: float = top + (shore - 50.0 - top) * b[1] + sin(t * 0.7 + i * 2.0) * 6.0
		_bird(c, b[0], Vector2(roundf(x), roundf(y)), b[3], t, b[4], i * 0.37, -1.0 if sp < 0 else 1.0)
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
			var tx: Texture2D = _t("sparrow" if f % 2 == 0 else "sparrow2")
			var fw: float = tx.get_width() / float(FRAMES)
			var fh: float = tx.get_height()
			var fr: int = int((t * 7.0 + ph) * FRAMES / 2.0) % FRAMES
			m.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(dir, 1.0), 0.0, p.round()))
			m.draw_texture_rect_region(tx, Rect2(-fw / 2.0, -fh / 2.0, fw, fh), Rect2(fr * fw, 0, fw, fh))
	m.draw_set_transform_matrix(base)

func _spot(flock: int, idx: int) -> Vector2:
	var h: int = hash(Vector2i(flock * 131 + 7, idx * 977 + 3))
	var rx: float = float(h % 1000) / 1000.0
	var ry: float = float((h / 1000) % 1000) / 1000.0
	return Vector2(380.0 + rx * 1300.0, -175.0 + ry * 150.0)
