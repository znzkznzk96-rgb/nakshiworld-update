extends RefCounted
# 어혼 연성: 유리병에서 고른 어혼 둘이 무대 위로 떠올라 마법진 위의 병사로 이어진다. 아래는 어혼 병 다섯과 연성하기
const Q := preload("res://addons/expedition/quarters.gd")
const GOLD := Color("f4bd4d")
static func bez(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2: return a.lerp(b, t).lerp(b.lerp(c, t), t)
static func dot(m, p: Vector2, s: float, col: Color) -> void: m._ui_rect(Rect2(p.round() - Vector2(s, s) / 2.0, Vector2(s, s)), col)

static func draw(v, m, y: float, bottom: float) -> void:
	var d = v.data;var t: float = m.ui_clock;var a := int(v.pair[0]);var b := int(v.pair[1]);var c0: Color = v.ECOLORS[a];var c1: Color = v.ECOLORS[b];var mix := c0.lerp(c1, 0.5)
	var ok: bool = int(d.souls[a]) >= 1 and int(d.souls[b]) >= (2 if a == b else 1)
	var stage := Rect2(17, y, 236, bottom - y - 122.0);var low := stage.size.y < 180.0
	Q.stage(m, "brew", stage)
	var feet := Vector2(135, stage.end.y - (47.0 if low else 62.0));var S := clampf(stage.size.y * 0.22, 32.0, 50.0);var top := stage.position.y + 8.0 + S * 0.5
	var body := clampf(feet.y - stage.position.y - S * 0.34 - 6.0, 58.0, 132.0)
	Q.glow(m, feet - Vector2(0, body * 0.45), body * 1.7, Color(mix, 0.30 + 0.05 * sin(t * 2.0)))
	Q.circle(m, "brew", feet + Vector2(0, 2), 0.98 if not low else 0.80, 1.0 if ok else 0.55, 9.0 if ok else 4.0)
	# 고른 어혼 둘: 빛나는 고리 속에서 떠 있다
	var target := feet - Vector2(0, body * 0.62)
	for i in 2:
		var side := i * 2 - 1;var c := Vector2(135 + side * (stage.size.x * 0.5 - S * 0.5 - 22.0), top + sin(t * 1.7 + i * 2.0) * 2.0);var col: Color = v.ECOLORS[int(v.pair[i])];var on: bool = v.pair_slot == i
		var ctl := Vector2(c.x - side * 4.0, target.y + 6.0)
		for k in 26: dot(m, bez(c, ctl, target, k / 25.0), 1.0, Color(col, 0.30))
		for k in 9:
			var u := fposmod(k / 9.0 + t * 0.45, 1.0);var p := bez(c, ctl, target, u) + Vector2(0, sin(u * 12.0 + t * 5.0 + i * PI) * 3.0);dot(m, p, 3.0 if k % 3 == 0 else 2.0, Color(col.lerp(Color.WHITE, u * 0.6), sin(u * PI)))
		Q.glow(m, c, S * 1.9, Color(col, 0.55 if on else 0.34))
		for k in 32:
			var an := TAU * k / 32.0 + t * (0.5 if on else 0.2) * side;m._ui_rect(Rect2((c + Vector2(cos(an), sin(an)) * S * 0.52).round(), Vector2(2, 2) if k % 4 == 0 else Vector2.ONE), Color(GOLD if on else col.lightened(0.2), 1.0 if k % 4 == 0 or on else 0.6))
		var s := S * 0.78;m._ui_texture_rect(v.textures[v.EFILES[int(v.pair[i])]], Rect2((c - Vector2(s, s) * 0.5).round(), Vector2(s, s)))
		var tag := Rect2(c.x - 15, c.y + S * 0.5 + 1.0, 30, 12);Q.plate(m, tag, GOLD if on else Color("6a5c8a"));m._text(["첫째", "둘째"][i], tag.get_center() + Vector2(0, 3), 8, Color("ffe9a8") if on else Color("c8bfe0"), true, 28)
		v.rects["pair:%d" % i] = Rect2(c - Vector2(S, S) * 0.62, Vector2(S, S) * 1.24 + Vector2(0, 8))
	# 결과 병사
	var id: int = d.recipe(a, b);var spec: Dictionary = d.catalog.soldiers[id];var found: bool = d.is_discovered(id)
	if found: v.sprite(m, id, Rect2(feet - Vector2(body * 0.5, body - 2.0), Vector2(body, body)), int(t * 7), 1.0, 1, true)
	else:
		for k in 3: Q.glow(m, feet - Vector2(0, body * 0.45), body * (0.9 - k * 0.2), Color(mix, 0.30))
		m._outline_text("?", feet + Vector2(0, -body * 0.30), Color("f4f0ff"), Color("1a0f3a"), 3.0)
	v.rects["preview"] = Rect2(feet - Vector2(56, body), Vector2(112, body + 8))
	Q.sparks(m, Rect2(stage.position + Vector2(24, 24), stage.size - Vector2(48, 76)), [c0, c1, Color.WHITE, mix], 18)
	# 이름과 기술
	var nm: String = str(spec.name) if found else "아직 만들지 않은 병사";var plate := Rect2(24, stage.end.y - (42.0 if low else 50.0), 222, 38.0 if low else 45.0);Q.plate(m, plate)
	var role: String = v.ROLES[spec.role] if found else "";var w: float = m._text_w(nm, 11) + (14.0 + 5.0 + m._text_w(role, 9) if found else 0.0);var x := 135.0 - w * 0.5;var ty := plate.position.y + 14.0
	if found: m._ui_texture_rect(v.textures["role_" + str(spec.role)], Rect2(x, ty - 10, 12, 12));x += 15.0
	m._text(nm, Vector2(x, ty), 11, Color("fff0d1"), false, 160)
	if found: m._text(role, Vector2(x + m._text_w(nm, 11) + 5.0, ty), 9, Color(v.ROLE_COLORS[spec.role]).lightened(0.45), false, 40)
	var lines: PackedStringArray = (m._ui_wrap(str(d.TIER_SKILLS.info(id, 1).description), 8, 206, 2) if found else "연성하면 이름과 기술을 알 수 있어요").split("\n")
	for i in lines.size(): m._text(lines[i], Vector2(135, ty + (13.0 if lines.size() > 1 else 16.0) + i * 11.0), 8, Color("d8cff0"), true, 212)
	# 어혼 병 다섯
	var jy := stage.end.y + 9.0
	for i in 5:
		var r := Rect2(17 + i * 48.0, jy, 44, 60);var n: int = [a, b].count(i);var r2 := Rect2(r.position + Vector2(2, -2.0 if n > 0 else 0.0), Vector2(40, 46))
		Q.jar(v, m, i, r2, int(d.souls[i]), n > 0)
		if n > 0: m._ui_rect(Rect2(r2.position.x + 3, r2.end.y, 34, 2), GOLD)
		var tag := Rect2(r.position.x + 1, jy + 45, 42, 14);Q.plate(m, tag, GOLD if n > 0 else Color("5a4c78"));m._text(d.ELEMENTS[i], tag.position + Vector2(4, 10), 8, (v.ECOLORS[i] as Color).lightened(0.35), false, 24);m._text(str(d.souls[i]), Vector2(tag.end.x - 4 - m._text_w(str(d.souls[i]), 9), tag.position.y + 10), 9, Color("fff0d1") if int(d.souls[i]) > 0 else Color("ff8a78"))
		if n > 0: var chip := Rect2(r2.end.x - 15, r2.position.y - 2, 17, 12);Q.plate(m, chip, GOLD, Color("6a3a10"));m._text("×%d" % n, chip.get_center() + Vector2(0, 3), 8, Color("ffe9a8"), true, 17)
		v.rects["element:%d" % i] = r
	# 연성하기
	var cost: String = ("%s 어혼 2개" % d.ELEMENTS[a]) if a == b else ("%s 1개 + %s 1개" % [d.ELEMENTS[a], d.ELEMENTS[b]])
	v.primary(m, "craft", Rect2(17, bottom - 48, 236, 34), "연성하기", ok)
	var note: String = v.notice if v.notice != "" else (cost + "를 써요" if ok else "어혼이 부족해요 · " + cost)
	m._text(note, Vector2(135, bottom - 2), 9, Color("5a4a78") if ok and v.notice == "" else Color("a8332a"), true, 234)
