extends RefCounted
# 실패 순간 낚시꾼+고양이 모션(픽셀랩 그림). 줄 끝은 프레임별 낚싯대 끝에 맞춘다.
const D = preload("res://addons/reservoir/angler_fail_data.gd")
const FRAME_MS = 80.0
const ORIGIN = Vector2(15, 199) # 정지 그림이 평소 낚시꾼과 겹치는 왼쪽 위(논리 좌표, PX=22 SURF=255 기준)
const VIOLENT = ["snap", "tear", "shake"]
static var _tex: Dictionary = {}
static func seq_name(kind: String) -> String:
	return "startle" if kind in VIOLENT else "slump"
static func length() -> float:
	return 17.0 * FRAME_MS / 1000.0
# 모션을 그리고 줄 끝(그리기 좌표)을 돌려준다. 재생 구간 밖이면 null.
static func draw(m, t: float, tint: Color) -> Variant:
	var name: String = seq_name(str(m.S.get("failKind", "")))
	var i: int = int(t * 1000.0 / FRAME_MS)
	if i < 0 or i >= 17: return null
	var key := "%s_%02d" % [name, i]
	if not _tex.has(key): _tex[key] = load("res://art/angler_fail/%s.png" % key)
	var tx: Texture2D = _tex[key]
	var o: Vector2 = ORIGIN + Vector2(m.PX - 22, m.SURF - 255)
	m.draw_texture_rect(tx, Rect2(o, tx.get_size() * 0.5), false, tint)
	var tp: Array = D.TIPS[name][i]
	return o + Vector2(tp[0], tp[1]) * 0.5
