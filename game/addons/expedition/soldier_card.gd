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
const STRIP := Color("efdcae")
const NAME_INK := Color("5a3a1e")
const STAR_INK := Color("d9a21b")

static func draw(v, m, r: Rect2, u: Dictionary, picked: int = 0, dim: bool = false, show_deploy: bool = true) -> void:
	var spec: Dictionary = v.data.catalog.soldiers[int(u.id)]
	var s: int = clampi(int(u.star), 1, 3) - 1
	m._ui_rect(r, DARK)
	m._ui_rect(r.grow(-1), EDGE[s])
	m._ui_rect(r.grow(-2), BG[s])
	m._ui_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 4, 3)), TOP[s])
	if int(u.star) >= 3:
		m._ui_rect(r.grow(-3), Color("fff0b0"), false, 1)
	# 고정 영역: 윗줄(0~14) · 그림(14~40) · 하단 띠(40~64: 이름 줄, 별 줄). 이름 길이와 상관없이 위치가 같다.
	var strip := Rect2(r.position + Vector2(2, 40), Vector2(r.size.x - 4, 24))
	m._ui_rect(strip, STRIP)
	m._ui_rect(Rect2(strip.position, Vector2(strip.size.x, 1)), EDGE[s])
	v.sprite(m, int(u.id), Rect2(r.position + Vector2(5, 14), Vector2(r.size.x - 10, 25)), 0, 0.45 if dim else 1.0, v.look(u))
	m._ui_texture_rect(v.textures["role_" + str(spec.role)], Rect2(r.position + Vector2(3, 3), Vector2(11, 11)))
	m._text("+%d" % int(u.level) if int(u.get("awaken", 0)) == 0 else ("초월" if int(u.awaken) == 3 else "각%d" % int(u.awaken)), r.position + Vector2(r.size.x - 11, 12), 8 if int(u.get("awaken", 0)) < 3 else 6, DARK if int(u.get("awaken", 0)) == 0 else Color("a63d2a"), true, 24)
	if show_deploy and int(u.uid) in v.data.team:
		var bx := r.position + Vector2(r.size.x / 2.0 - 9, 3)
		m._ui_rect(Rect2(bx, Vector2(18, 9)), Color("39715c"))
		m._text("출전", bx + Vector2(9, 7.5), 6, Color("fff4d6"), true, 30)
	if bool(u.locked):
		v.lock_icon(m, "lock_status:%d" % int(u.uid), Rect2(r.position + Vector2(r.size.x - 17, 23), Vector2(14, 16)), true)
	var i: int = m._font_idx(6)
	m.text_items.append(FitText.item(m.fonts[i], m.FONT_PX[i], m.FONT_SC[i], str(spec.name), r.position.x + r.size.x / 2.0, r.position.y + 49, r.size.x - 6, NAME_INK))
	m._text("★".repeat(int(u.star)), r.position + Vector2(r.size.x / 2.0, 61), 6, STAR_INK, true, 52)
	if dim:
		m._ui_rect(r.grow(-2), Color(0.1, 0.08, 0.05, 0.35))
	if picked > 0:
		m._ui_rect(r.grow(-1), DARK, false, 3)
		m._ui_rect(r.grow(-2), GOLD, false, 2)
		var b := Rect2(r.end.x - 15, r.end.y - 15, 14, 14)
		m._ui_rect(b, DARK)
		m._ui_rect(b.grow(-1), GOLD)
		for p in [Vector2(3, 7), Vector2(4, 8), Vector2(5, 9), Vector2(6, 8), Vector2(7, 7), Vector2(8, 6), Vector2(9, 5), Vector2(10, 4)]:
			m._ui_rect(Rect2(b.position + p + Vector2(0, -1), Vector2(2, 2)), DARK)
