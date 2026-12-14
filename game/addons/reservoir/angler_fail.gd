extends RefCounted
# 실패 순간 낚시꾼 모션(픽셀랩 그림). 의자·고양이·낚싯대는 기존 그림/코드를 그대로 쓴다.
const D = preload("res://addons/reservoir/angler_fail_data.gd")
const FRAME_MS = 80.0
const VIOLENT = ["snap", "tear", "shake"]
static var _tex: Dictionary = {}
static func seq_name(kind: String) -> String:
	return "startle" if kind in VIOLENT else "slump"
static func length() -> float:
	return 17.0 * FRAME_MS / 1000.0
# 모션과 낚싯대를 그리고 줄 끝(그리기 좌표)을 돌려준다. a=angler_scene
static func draw(a, m, t: float, seq: String, tint: Color) -> Vector2:
	var i: int = clampi(int(t * 1000.0 / FRAME_MS), 0, 16)
	var key := "%s_%02d" % [seq, i]
	if not _tex.has(key): _tex[key] = load("res://art/angler_fail/%s.png" % key)
	var tx: Texture2D = _tex[key]
	var o: Vector2 = D.ORIGIN + Vector2(m.PX - 22, m.SURF - 255)
	m.draw_texture_rect(tx, Rect2(o, tx.get_size() * 0.5), false, tint)
	var g: Array = D.GRIP[seq][i]
	var near := Vector2(float(g[0]) + 4.0, float(g[1]) - 1.0)
	var angle: float = D.ANG[seq][i]
	var bend: float = D.BEND[seq][i]
	var direction := Vector2.from_angle(deg_to_rad(angle))
	var rod_xf := Transform2D(Vector2(.5, 0), Vector2(0, .5), o + Vector2(0, m.oy))
	if m.equipment.rod_equipped:
		m.draw_set_transform_matrix(rod_xf)
		var skin: Array = a.SKINS[clampi(m.rod_lv, 0, 5)]
		var curve := PackedVector2Array()
		for j in 41: curve.append(a.rod_point(near, angle, bend, j / 40.0))
		a.rod_aura.back(m, curve, rod_xf, m.forge_lv, m.clock, "failure", false)
		for style in [[skin[0], 3.6], [skin[1], 2.0], [skin[2], .8]]:
			var pts := PackedVector2Array([near - direction * 12])
			for j in 41: pts.append(a.rod_point(near, angle, bend, j / 40.0))
			m.draw_polyline(pts, Color(style[0]) * tint, float(style[1]), false)
		for j in 5:
			m.draw_circle(a.rod_point(near, angle, bend, .18 + j * .17), 1.8, Color(skin[3]) * tint)
		m.draw_line(near - direction * 13, near - direction * 2, Color(skin[4]) * tint, 4, false)
		a.rod_aura.front(m, curve, m.forge_lv, m.clock)
		m.draw_set_transform(Vector2(0, m.oy))
	return rod_xf * a.rod_point(near, angle, bend, 1.0) - Vector2(0, m.oy)
