extends RefCounted
# 병사 공통 카드: 성급별 색, 역할 아이콘/글자색, 강화·잠금·출전·선택 표시를 한 곳에서 그린다.
const W := 56
const H := 66
const PITCH_X := 59
const PITCH_Y := 70
const BG := [Color("d3dccf"), Color("bdd3ee"), Color("ecd9a6")]
const EDGE := [Color("86998d"), Color("3f78c4"), Color("d09a22")]
const TOP := [Color("e9efe6"), Color("dcebfa"), Color("faeec6")]
const ROLE_INK := {"attack": Color("b3402f"), "defense": Color("2f5fa8"), "support": Color("2f8a4a")}
const GOLD := Color("f4bd4d")
const DARK := Color("68411d")

static func rect_at(x: float, y: float, i: int, scroll: float) -> Rect2:
	return Rect2(x + (i % 4) * PITCH_X, y + floori(i / 4.0) * PITCH_Y - roundf(scroll), W, H)

const FitText := preload("res://addons/reservoir/fit_text.gd")
const Q := preload("res://addons/expedition/quarters.gd")
const STRIP := Color("efdcae")
const NAME_INK := Color("5a3a1e")
const STAR_INK := Color("d9a21b")
# 별마다 다른 액자: [밝은 테, 테, 뒤 하늘 위, 뒤 하늘 아래, 이름판]
const FRAME := [[Color("b9c8b4"), Color("5f7a66"), Color("20362f"), Color("4d7362"), Color("223029")], [Color("a8d4ff"), Color("2f6ec0"), Color("12264e"), Color("3a74b8"), Color("142444")], [Color("fff0a8"), Color("d8921c"), Color("4a1a12"), Color("c8642a"), Color("3a180c")]]

static func draw(v, m, r: Rect2, u: Dictionary, picked: int = 0, dim: bool = false, show_deploy: bool = true) -> void:
	var spec: Dictionary = v.data.catalog.soldiers[int(u.id)];var s: int = clampi(int(u.star), 1, 3) - 1;var f: Array = FRAME[s];var up: int = int(u.get("awaken", 0));var t: float = m.ui_clock
	m._ui_rect(Rect2(r.position + Vector2(1, 0), r.size - Vector2(2, 0)), Color("120a08"));m._ui_rect(Rect2(r.position + Vector2(0, 1), r.size - Vector2(0, 2)), Color("120a08"))
	m._ui_rect(r.grow(-1), f[1]);m._ui_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 1)), f[0]);m._ui_rect(Rect2(r.position + Vector2(1, 1), Vector2(1, r.size.y - 2)), f[0])
	var face := Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6, 39))      # 초상: 위는 어둡고 발치로 갈수록 밝다
	for i in 6: m._ui_rect(Rect2(face.position + Vector2(0, i * 6.5), Vector2(face.size.x, 7)), (f[2] as Color).lerp(f[3], i / 5.0))
	Q.glow(m, face.get_center() + Vector2(0, 4), 46.0, Color(f[0], 0.30 + (0.10 * sin(t * 2.0 + r.position.x) if s == 2 else 0.0)))
	m._ui_rect(Rect2(face.position.x + 9, face.end.y - 5, face.size.x - 18, 3), Color(0, 0, 0, 0.32))
	Q.stand(v, m, int(u.id), v.look(u), Vector2(face.get_center().x, face.end.y - 3), 35.0, false, Color(1, 1, 1, 0.45 if dim else 1.0))
	if up > 0: for i in 4: var k := fposmod(t * 0.5 + i * 0.27, 1.0);m._ui_rect(Rect2((face.position + Vector2(5 + i * 12, 37.0 - 32.0 * k)).round(), Vector2.ONE), Color(1.0, 0.92, 0.6, sin(k * PI)))      # 각성한 병사는 불티가 오른다
	var strip := Rect2(r.position + Vector2(2, 43), Vector2(r.size.x - 4, 21));m._ui_rect(strip, f[4]);m._ui_rect(Rect2(strip.position, Vector2(strip.size.x, 1)), f[0])
	m._ui_rect(Rect2(r.position + Vector2(2, 2), Vector2(13, 13)), Color(0.05, 0.04, 0.06, 0.72));m._ui_texture_rect(v.textures["role_" + str(spec.role)], Rect2(r.position + Vector2(3, 3), Vector2(11, 11)))
	var rank := "+%d" % int(u.level) if up == 0 else ("초월" if up == 3 else "각%d" % up);var w: float = m._text_w(rank, 8) + 6.0;var chip := Rect2(r.end.x - 2 - w, r.position.y + 2, w, 12);m._ui_rect(chip, Color(0.05, 0.04, 0.06, 0.78));m._text(rank, chip.get_center() + Vector2(0, 3), 8, Color("ffe08a") if up == 0 else Color("ff9ae0"), true, w)
	if bool(u.locked):
		var c := r.position + Vector2(3, 17);m._ui_rect(Rect2(c, Vector2(11, 13)), Color(0.05, 0.04, 0.06, 0.72));m._ui_rect(Rect2(c + Vector2(3, 2), Vector2(5, 4)), Color("ffe08a"), false, 1);m._ui_rect(Rect2(c + Vector2(2, 5), Vector2(7, 6)), Color("e8b040"));m._ui_rect(Rect2(c + Vector2(5, 7), Vector2(1, 2)), Color("5a3410"));v.rects["lock_status:%d" % int(u.uid)] = Rect2(c, Vector2(11, 13))
	if show_deploy and int(u.uid) in v.data.team: var tag := Rect2(r.position + Vector2(r.size.x - 23, 31), Vector2(21, 11));m._ui_rect(tag, Color("0f3a34"));m._ui_rect(tag.grow(-1), Color("1f8a74"));m._text("출전", tag.get_center() + Vector2(0, 3), 7, Color("eafff4"), true, 21)
	var i: int = m._font_idx(6)
	m.text_items.append(FitText.item(m.fonts[i], m.FONT_PX[i], m.FONT_SC[i], str(spec.name), r.position.x + r.size.x / 2.0, r.position.y + 52, r.size.x - 6, Color("fff0d1") if not dim else Color("a89c88")))
	Q.stars(m, Vector2(r.get_center().x, r.position.y + 59), int(u.star), 3, 9.0)
	if dim: m._ui_rect(r.grow(-1), Color(0.05, 0.04, 0.08, 0.42))
	if picked > 0:
		m._ui_rect(r.grow(1), Color(1.0, 0.86, 0.36, 0.75 + 0.25 * sin(t * 5.0)), false, 2);var b := Rect2(r.end.x - 13, r.end.y - 13, 13, 13);m._ui_rect(b, Color("120a08"));m._ui_rect(b.grow(-1), GOLD)
		for p in [Vector2(3, 6), Vector2(4, 7), Vector2(5, 8), Vector2(6, 7), Vector2(7, 6), Vector2(8, 5), Vector2(9, 4)]: m._ui_rect(Rect2(b.position + p + Vector2(0, -1), Vector2(2, 2)), DARK)
