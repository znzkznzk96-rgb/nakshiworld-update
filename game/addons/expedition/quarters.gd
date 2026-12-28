extends RefCounted
# 연성소와 탐험 관문 화면이 함께 쓰는 소품 붓: 무대, 마법진, 받침대, 어혼 병, 별, 이름표. 그림은 automation/shop_art/quarters_props.py가 만든다
static var tex := {}
static func pic(name: String) -> Texture2D:
	if not tex.has(name): tex[name] = load("res://art/shops/q_%s.png" % name)
	return tex[name]
## 무대: 네모 안을 그림의 가운데로 채운다(바닥이 보이게 아래쪽을 맞춘다)
static func stage(m, kind: String, r: Rect2) -> void:
	var t := pic("stage_" + kind);var s := t.get_size();var h := minf(r.size.y, s.y);var from := Rect2((s.x - r.size.x) * 0.5, s.y - h, r.size.x, h)
	m._ui_rect(r.grow(2), Color("1a0f0a"));m._ui_rect(r.grow(1), Color("c79a4a"));m._ui_texture_rect_region(t, r, from)
	for q in [r.position, Vector2(r.end.x - 4, r.position.y), Vector2(r.position.x, r.end.y - 4), r.end - Vector2(4, 4)]: m._ui_rect(Rect2(q, Vector2(4, 4)), Color("ffe08a"));m._ui_rect(Rect2(q + Vector2(1, 1), Vector2(2, 2)), Color("8a5a1c"))
static func circle(m, kind: String, c: Vector2, k := 1.0, a := 1.0, speed := 9.0) -> void:
	var t := pic("circle_" + kind);var s := Vector2(t.get_width() / 4.0, t.get_height() / 3.0);var i := int(m.ui_clock * speed) % 12;var size := s * k;m._ui_texture_rect_region(t, Rect2((c - size * 0.5).round(), size), Rect2(Vector2(i % 4, i / 4) * s, s), Color(1, 1, 1, a))
## 받침대. c = 발이 놓이는 자리
static func plinth(m, kind: String, c: Vector2, k := 1.0, tint := Color.WHITE) -> void:
	var t := pic("plinth_" + kind);var s := t.get_size() * k;m._ui_texture_rect(t, Rect2((c - Vector2(s.x * 0.5, 9.0 * k)).round(), s), false, tint)
static func glow(m, c: Vector2, s: float, ink: Color) -> void: m._ui_texture_rect(m.desk.sheet("glow"), Rect2((c - Vector2(s, s) * 0.5).round(), Vector2(s, s)), false, ink)
static func stars(m, c: Vector2, n: int, most := 0, gap := 9.0) -> void:
	var t := pic("star");var all := maxi(n, most)
	for i in all: m._ui_texture_rect_region(t, Rect2((c + Vector2((i - (all - 1) * 0.5) * gap - 4.5, -4.5)).round(), Vector2(9, 9)), Rect2(0 if i < n else 9, 0, 9, 9))
## 어두운 이름표. 글씨는 가운데
static func plate(m, r: Rect2, ink := Color("c79a4a"), fill := Color(0.06, 0.04, 0.09, 0.88)) -> void:
	r = Rect2(r.position.round(), r.size.round());m._ui_rect(Rect2(r.position + Vector2(1, 0), r.size - Vector2(2, 0)), Color("120a08"));m._ui_rect(Rect2(r.position + Vector2(0, 1), r.size - Vector2(0, 2)), Color("120a08"));m._ui_rect(r.grow(-1), ink);m._ui_rect(r.grow(-2), fill)
## 어혼 병: 속에서 어혼이 헤엄친다
static func jar(v, m, e: int, r: Rect2, amount: int, lit: bool) -> void:
	var t := pic("jar");var col: Color = v.ECOLORS[e];var clock: float = m.ui_clock;m._ui_texture_rect_region(t, r, Rect2(0, 0, 40, 46));var mid := r.position + Vector2(r.size.x * 0.5, r.size.y * 0.62)
	if amount > 0:
		glow(m, mid, r.size.x * (1.1 if lit else 0.9), Color(col, 0.50 if lit else 0.30))
		for i in 5: var k := fposmod(clock * (0.30 + 0.07 * i) + i * 0.37 + e * 0.2, 1.0);m._ui_rect(Rect2((mid + Vector2(sin(i * 2.4 + e) * r.size.x * 0.26, r.size.y * 0.26 * (1.0 - 2.0 * k))).round(), Vector2.ONE), Color(col.lightened(0.5), sin(k * PI) * 0.9))
	var s := r.size.x * 0.62;var bob := Vector2(sin(clock * 1.3 + e * 1.7) * 2.0, sin(clock * 2.1 + e) * 1.5);m._ui_texture_rect(v.textures[v.EFILES[e]], Rect2((mid + bob - Vector2(s, s) * 0.5).round(), Vector2(s, s)), false, Color.WHITE if amount > 0 else Color(0.35, 0.35, 0.45, 0.45))
	m._ui_texture_rect_region(t, r, Rect2(40, 0, 40, 46))
## 병사 그림을 발끝에 맞춰 놓는다. 선 모습의 크기를 기준으로 하므로 팔을 휘둘러도 커졌다 작아졌다 하지 않는다. [그림, 자리, 오려 낼 곳]
static func fit(v, id: int, star: int, feet: Vector2, size: float, frame: int, motion: bool) -> Array:
	var spec: Dictionary = v.data.catalog.soldiers[id];var arts: Dictionary = v.tier_art(star)
	if star >= 2 and arts.has(spec.id):
		var art: Dictionary = arts[spec.id];var b: Array = art.idle_bounds;var o: Array = art.motion_bounds if motion else b;var k := minf(size / (float(b[2]) - float(b[0])), size / (float(b[3]) - float(b[1])));var region := Rect2((frame % int(art.frames)) * int(art.size[0]) + float(o[0]), float(o[1]), float(o[2]) - float(o[0]), float(o[3]) - float(o[1]))
		return [v.textures[str(spec.id) + "_tier%d" % star], Rect2((feet + Vector2(float(o[0]) - (float(b[0]) + float(b[2])) * 0.5, float(o[1]) - float(b[3])) * k).round(), region.size * k), region]
	var w := int(spec.frame_size[0]);var h := int(spec.frame_size[1]);var b: Rect2i = v.base_idle_bounds[spec.id];var k := minf(size / b.size.x, size / b.size.y)
	return [v.textures[spec.id], Rect2((feet - Vector2(b.position.x + b.size.x * 0.5, b.end.y) * k).round(), Vector2(w, h) * k), Rect2(frame % int(spec.frame_count) * w, 0, w, h)]
static func stand(v, m, id: int, star: int, feet: Vector2, size: float, motion := true, tint := Color.WHITE) -> void:
	var q := fit(v, id, star, feet, size, int(m.ui_clock * 7) if motion else 0, motion);m._ui_texture_rect_region(q[0], q[1], q[2], tint)
## 받침대 위에 선 병사
static func hero(v, m, u: Dictionary, feet: Vector2, size: float, motion := true) -> void:
	m._ui_rect(Rect2(feet + Vector2(-size * 0.28, -2), Vector2(size * 0.56, 3)), Color(0, 0, 0, 0.35));stand(v, m, int(u.id), v.look(u), feet, size, motion)
## 능력치 한 칸: 그림, 이름, 값
static func stat(v, m, r: Rect2, kind: String, name: String, value: String, ink := Color("382619")) -> void:
	v.Art.draw_art(m, "equipment", r);v.symbol(m, kind, Rect2(r.position + Vector2(5, 6), Vector2(16, 16)));m._text(name, r.position + Vector2(25, 13), 8, Color("7a5a3a"), false, r.size.x - 28);m._text(value, r.position + Vector2(25, 26), 11, ink, false, r.size.x - 28)
## 기술 카드
static func skill(v, m, r: Rect2, u: Dictionary) -> void:
	var g = v.management;v.Art.draw_art(m, "card", r);var box := Rect2(r.position + Vector2(8, (r.size.y - 36) * 0.5), Vector2(36, 36));m._ui_rect(box, Color("120a08"));m._ui_rect(box.grow(-1), Color("c79a4a"));m._ui_rect(box.grow(-2), Color("1c1430"));g.skill(m, v.data.catalog.soldiers[int(u.id)].skill, box.grow(-2), int(u.star))
	m._text(g.skill_name(u), r.position + Vector2(51, 17), 11, Color("5a2c8a") if v.place() == "brew" else Color("0f5a54"), false, r.size.x - 58);var i := 0
	for line in m._ui_wrap(g.skill_description(u), 9, r.size.x - 60, 2).split("\n"): m._text(line, r.position + Vector2(51, 31 + i * 12), 9, Color("493421"), false, r.size.x - 56);i += 1
static func sparks(m, r: Rect2, inks: Array, n := 16) -> void:
	for i in n: var k := fposmod(m.ui_clock * (0.16 + 0.03 * (i % 4)) + i * 0.381, 1.0);var x := r.position.x + fposmod(i * 47.0, r.size.x);m._ui_rect(Rect2(Vector2(x + sin(m.ui_clock + i) * 3.0, r.end.y - k * r.size.y).round(), Vector2.ONE * (2.0 if i % 3 == 0 else 1.0)), Color(inks[i % inks.size()], sin(k * PI) * 0.85))
