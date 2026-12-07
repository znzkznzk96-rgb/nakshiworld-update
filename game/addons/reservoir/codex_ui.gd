extends RefCounted
# 도감 화면 그리기(물고기 박물관 / 병사 컬렉션 북). 기록·저장·연성 데이터는 personal_dex.gd 와 기존 모델을 그대로 읽기만 한다.
const INK := Color("382619")
const MUTED := Color("68533d")
const PARCH := Color("f6ead0")
const PARCH_EDGE := Color("c4aa7e")
const GOLD := Color("d9a82a")
const ROLE_TINT := {"attack": Color("f3dfd3"), "defense": Color("dce7ee"), "support": Color("dfebd7")}
const ROLE_ICON := {"attack": "attack", "defense": "defense", "support": "leaf"}

# 양피지 바탕: 단색 위에 은은한 점 무늬(고정 패턴이라 깜빡이지 않는다)
static func parchment(m, r: Rect2, base: Color = PARCH) -> void:
	m._ui_rect(r, base)
	var dot := base.darkened(0.06)
	var n: int = int(r.size.x / 6)
	for i in n:
		var x: float = r.position.x + 3 + i * 6
		var y: float = r.position.y + 3 + float((i * 7) % int(maxf(8.0, r.size.y - 6)))
		m._ui_rect(Rect2(x, y, 2, 1), dot)
		var y2: float = r.position.y + 3 + float((i * 13 + 5) % int(maxf(8.0, r.size.y - 6)))
		m._ui_rect(Rect2(x + 2, y2, 1, 2), dot)

static func frame(m, r: Rect2, edge: Color) -> void:
	m._ui_rect(r, edge)

static func studs(m, r: Rect2, col: Color) -> void:
	for p in [r.position + Vector2(2, 2), Vector2(r.end.x - 4, r.position.y + 2), Vector2(r.position.x + 2, r.end.y - 4), r.end - Vector2(4, 4)]:
		m._ui_rect(Rect2(p, Vector2(2, 2)), col)

static func fit_name(m, nm: String, size: int, width: float) -> Array:
	var fs: int = size
	if m._text_w(nm, fs) > width and fs > 8: fs -= 1
	if m._text_w(nm, fs) > width:
		var cut: String = nm
		while cut.length() > 1 and m._text_w(cut + "..", fs) > width: cut = cut.left(cut.length() - 1)
		nm = cut + ".."
	return [nm, fs]

# 미발견 어종: 어두운 실루엣. 균열·심해 어종은 rift_art 그림으로 같은 방식으로 그린다.
static func silhouette(m, sp: int, box: Rect2) -> bool:
	var dark := Color(0.2, 0.16, 0.12, 0.85)
	if m.rift_art.has_species(sp):
		var rs: Rect2 = m.rift_art.source_rect(sp, 0)
		var rsize: Vector2 = rs.size * minf(box.size.x / rs.size.x, box.size.y / rs.size.y)
		var rr := Rect2(box.get_center() - rsize / 2, rsize)
		var rt: Texture2D = m.rift_art.texture(sp)
		var rts: Vector2 = rt.get_size()
		var ruv := PackedVector2Array([Vector2(rs.end.x, rs.position.y) / rts, rs.position / rts, Vector2(rs.position.x, rs.end.y) / rts, rs.end / rts])
		m._ui_polygon(PackedVector2Array([rr.position, Vector2(rr.end.x, rr.position.y), rr.end, Vector2(rr.position.x, rr.end.y)]), PackedColorArray([dark, dark, dark, dark]), ruv, rt)
		return true
	var source := Rect2(m.fish_used[sp])
	var size: Vector2 = source.size * minf(box.size.x / source.size.x, box.size.y / source.size.y)
	var r := Rect2(box.get_center() - size / 2, size)
	if (sp < 40 or sp >= 60) and sp != 22: m._ui_texture_rect_region(m.fish_tex[sp], r, source, dark)
	else:
		var ts: Vector2 = m.fish_tex[sp].get_size()
		var uv := PackedVector2Array([Vector2(source.end.x, source.position.y) / ts, source.position / ts, Vector2(source.position.x, source.end.y) / ts, source.end / ts])
		m._ui_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([dark, dark, dark, dark]), uv, m.fish_tex[sp])
	return true

# --- 물고기 도감 ----------------------------------------------------------
static func fish_page(d, m, r: Rect2) -> void:
	var y: float = r.position.y + 81
	var ids: Array = d.area_ids()
	var count := 0
	for sp in ids:
		if not d.best(m, sp, "grade").is_empty() or not d.best(m, sp, "length").is_empty(): count += 1
	# 대형 배너: 픽셀랩 낚시터 배너 (224x80 원본 크기)
	var banner := Rect2(23, y, 224, 80)
	m._ui_rect(banner.grow(2), Color("5a3a1e"))
	var tex: Texture2D = d.codex_tex("banner%d" % d.region)
	if tex != null: m._ui_texture_rect(tex, banner)
	m._ui_rect(Rect2(banner.position.x, banner.end.y - 30, banner.size.x, 30), Color(0.08, 0.05, 0.03, 0.66))
	m._text(d.REGIONS[d.region], Vector2(banner.position.x + 8, banner.end.y - 15), 12, Color("fff4d4"), false, 150, true)
	var prog: String = "발견 %d / %d종" % [count, ids.size()] if not ids.is_empty() else "준비 중"
	m._text(prog, Vector2(banner.end.x - 8 - m._text_w(prog, 9), banner.end.y - 15), 9, Color("ffe9a8"), false, 90, true)
	var bar := Rect2(banner.position.x + 8, banner.end.y - 8, banner.size.x - 16, 4)
	m._ui_rect(bar, Color("2a1a10"))
	if not ids.is_empty(): m._ui_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * count / ids.size()), 4)), Color("2fb7a8"))
	y = banner.end.y + 8
	# 낚시터 썸네일 한 줄
	for area in 6:
		var t := Rect2(21 + roundf(area * 38.8), y, 34, 27)
		var on: bool = area == d.region
		m._ui_rect(t.grow(2 if on else 1), Color("e0a93c") if on else Color("5a3a1e"))
		var tt: Texture2D = d.codex_tex("spot%d" % area)
		if tt != null: m._ui_texture_rect(tt, t, false, Color.WHITE if on else Color(0.78, 0.78, 0.78, 1))
		d.rects.regions.append(t.grow(2))
	y += 36
	d.list_view = Rect2(21, y, 228, r.end.y - 12 - y)
	var cw := 72.0;var ch := 88.0;var gap := Vector2(6, 6)
	var pitch: float = ch + gap.y
	d.row_height = pitch
	d.rows_total = ids.size()
	var rows: int = ceili(ids.size() / 3.0)
	d.content_h = maxf(0, rows * pitch - gap.y)
	d.scroll = clampf(d.scroll, 0, d.maximum())
	var fc: int = m.ui_commands.size();var ft: int = m.text_items.size()
	for i in ids.size():
		var cell := Rect2(d.list_view.position + Vector2((i % 3) * (cw + gap.x), (i / 3) * pitch - roundf(d.scroll)), Vector2(cw, ch))
		var visible: Rect2 = cell.intersection(d.list_view)
		if not visible.has_area(): continue
		fish_card(d, m, cell, int(ids[i]))
		d.rects.fish.append([visible, int(ids[i])])
	d.visible_rows = (int(d.list_view.size.y / pitch) + 1) * 3
	var cmds: Array = m.ui_commands.slice(fc);var txts: Array = m.text_items.slice(ft)
	m.ui_commands.resize(fc);m.text_items.resize(ft)
	m.ui_commands.append(["clip_group", d.list_view, cmds, txts])
	if ids.is_empty(): m._text("물고기 도감 준비 중", d.list_view.get_center(), 12, MUTED, true, 210)
	scrollbar(d, m)

static func fish_card(d, m, cell: Rect2, sp: int) -> void:
	var known: bool = not d.best(m, sp, "grade").is_empty() or not d.best(m, sp, "length").is_empty()
	var grades: Array = m.fish_grades(sp)
	var complete: bool = known and grades.size() >= 5
	m._ui_rect(cell, GOLD if complete else PARCH_EDGE)
	parchment(m, cell.grow(-2 if complete else -1), Color("f9edc8") if complete else PARCH)
	if complete: studs(m, cell.grow(-2), Color("fff0b0"))
	m._text("No.%02d" % (sp % 20 + 1), cell.position + Vector2(6, 11), 7, Color("9a8a6a") if known else Color("b3a487"), false, 40)
	var box := Rect2(cell.position + Vector2(4, 14), Vector2(64, 36))
	if known: m._ui_fish(sp, box)
	else:
		silhouette(m, sp, box)
		m._text("?", box.get_center() + Vector2(0, 7), 18, Color("f6ead0"), true, 20, true)
	var nm: String = m.FISH_NAME[sp] if known else "???"
	var f: Array = fit_name(m, nm, 9, 66)
	m._text(f[0], cell.position + Vector2(cell.size.x / 2, 62), f[1], INK if known else MUTED, true, 68)
	for g in 5:
		d.grade_mark(m, Rect2(cell.position + Vector2(5 + g * 12.5, 69), Vector2(11, 12)), known and g in grades, g)

# --- 병사 도감 목록 -------------------------------------------------------
static func soldier_list(d, m, r: Rect2) -> void:
	var data = m.expedition.data
	var y: float = r.position.y + 81
	var ids: Array = []
	for id in data.catalog.soldiers.size():
		if d.role_filter == "all" or (data.is_discovered(id) and data.catalog.soldiers[id].role == d.role_filter): ids.append(id)
	ids.sort_custom(func(a, b): return int(data.is_discovered(a)) > int(data.is_discovered(b)) if data.is_discovered(a) != data.is_discovered(b) else a < b)
	m._text("제작 %d / %d종" % [data.discovered.size(), data.catalog.soldiers.size()], Vector2(24, y + 12), 10, INK, false, 120)
	var star_x: float = 249.0
	m._text("성급 ★%d" % d.soldier_star, Vector2(star_x - m._text_w("성급 ★%d" % d.soldier_star, 9), y + 12), 9, MUTED, false, 70)
	y += 19
	for i in 4:
		var b := Rect2(21 + i * 58, y, 54, 24)
		d.button(m, b, ["전체", "공격", "방어", "지원"][i], d.role_filter == ["all", "attack", "defense", "support"][i]);d.rects.filters.append(b)
	y += 29
	for i in 3:
		var b := Rect2(21 + i * 78, y, 72, 22)
		d.button(m, b, "★%d" % (i + 1), d.soldier_star == i + 1);d.rects.stars.append(b)
	y += 30
	d.list_view = Rect2(21, y, 228, r.end.y - 12 - y)
	var cw := 111.0;var ch := 128.0;var gap := Vector2(6, 6)
	var pitch: float = ch + gap.y
	d.row_height = pitch
	d.rows_total = ids.size()
	d.content_h = maxf(0, ceili(ids.size() / 2.0) * pitch - gap.y)
	d.scroll = clampf(d.scroll, 0, d.maximum())
	var fc: int = m.ui_commands.size();var ft: int = m.text_items.size()
	for i in ids.size():
		var cell := Rect2(d.list_view.position + Vector2((i % 2) * (cw + gap.x), (i / 2) * pitch - roundf(d.scroll)), Vector2(cw, ch))
		var visible: Rect2 = cell.intersection(d.list_view)
		if not visible.has_area(): continue
		soldier_card(d, m, cell, int(ids[i]))
		if data.is_discovered(int(ids[i])): d.rects.fish.append([visible, int(ids[i])])
	var cmds: Array = m.ui_commands.slice(fc);var txts: Array = m.text_items.slice(ft)
	m.ui_commands.resize(fc);m.text_items.resize(ft)
	m.ui_commands.append(["clip_group", d.list_view, cmds, txts])
	if ids.is_empty(): m._text("발견한 병사가 없어요", d.list_view.get_center(), 11, MUTED, true, 200)
	scrollbar(d, m)

static func soldier_card(d, m, cell: Rect2, id: int) -> void:
	var data = m.expedition.data
	var spec: Dictionary = data.catalog.soldiers[id]
	var known: bool = data.is_discovered(id)
	var role: String = spec.role
	var edge: Color = Color(m.expedition.ROLE_COLORS[role]).lerp(PARCH_EDGE, 0.55) if known else PARCH_EDGE
	m._ui_rect(cell, edge)
	parchment(m, cell.grow(-1), ROLE_TINT[role] if known else Color("efe6cf"))
	studs(m, cell.grow(-1), Color("d9b45a"))
	m._text("No.%02d" % (id + 1), cell.position + Vector2(7, 12), 7, Color("9a8a6a"), false, 40)
	if not known:
		m._text("?", cell.position + Vector2(cell.size.x / 2, 66), 28, Color("b3a487"), true, 40)
		m._text("미제작", cell.position + Vector2(cell.size.x / 2, 96), 10, MUTED, true, 90)
		m._text("아직 만나지 못했어요", cell.position + Vector2(cell.size.x / 2, 112), 8, Color("9a8a6a"), true, 100)
		return
	m._text("★%d" % d.soldier_star, Vector2(cell.end.x - 8 - m._text_w("★%d" % d.soldier_star, 9), cell.position.y + 12), 9, INK, false, 30)
	m.expedition.sprite(m, id, Rect2(cell.position + Vector2(7, 16), Vector2(97, 66)), 0, 1.0, d.soldier_star)
	var f: Array = fit_name(m, String(spec.name), 10, 100)
	m._text(f[0], cell.position + Vector2(cell.size.x / 2, 94), f[1], INK, true, 102)
	var badge := Rect2(cell.position + Vector2(7, 103), Vector2(30, 14))
	m._ui_rect(badge, Color(m.expedition.ROLE_COLORS[role]))
	m._text(m.expedition.ROLES[role], badge.get_center() + Vector2(0, 3), 8, Color("fff0d1"), true, 28)
	var skill: Dictionary = data.TIER_SKILLS.info(id, d.soldier_star)
	m._text(str(skill.name), cell.position + Vector2(42, 113), 8, Color("0b5f66"), false, 64)

static func scrollbar(d, m) -> void:
	var mx: float = d.maximum()
	if mx <= 0: return
	var v: Rect2 = d.list_view
	var track := Rect2(v.end.x + 3, v.position.y, 3, v.size.y)
	m._ui_rect(track, Color("d1bc91"))
	var thumb: float = maxf(14, track.size.y * v.size.y / (v.size.y + mx))
	m._ui_rect(Rect2(track.position + Vector2(0, (track.size.y - thumb) * d.scroll / mx), Vector2(3, thumb)), Color("8d6037"))

# --- 병사 상세(전시 페이지) -------------------------------------------------
static func soldier_detail(d, m, r: Rect2) -> void:
	d.back_button(m, r)
	d.draw_star_buttons(m, r.position.y + 46, true)
	var data = m.expedition.data
	if not data.is_discovered(d.selected): d.selected = -1; return
	var id: int = d.selected
	var spec: Dictionary = data.catalog.soldiers[id]
	var role: String = spec.role
	var rc := Color(m.expedition.ROLE_COLORS[role])
	var y: float = r.position.y + 75
	var extra: float = maxf(0, r.size.y - 416)
	# 전시 패널: 큰 캐릭터 + 바닥 그림자 받침, 오른쪽에 이름·분류
	var hero := Rect2(21, y, 228, 96 + extra * .34)
	m._ui_rect(hero, rc.lerp(PARCH_EDGE, .5))
	parchment(m, hero.grow(-1), ROLE_TINT[role])
	studs(m, hero.grow(-1), Color("d9b45a"))
	var base_y: float = hero.end.y - 12
	m._ui_rect(Rect2(hero.position.x + 12, base_y, 108, 5), Color("b79a68"))
	m._ui_rect(Rect2(hero.position.x + 16, base_y - 2, 100, 2), Color(0.25, 0.17, 0.08, .22))
	m.expedition.sprite(m, id, Rect2(hero.position.x + 4, hero.position.y + 6, 124, hero.size.y - 16), 0, 1.0, d.soldier_star)
	var nx: float = hero.position.x + 130
	var f: Array = fit_name(m, String(spec.name), 14, 94)
	if m._text_w(String(spec.name), 14) > 94:
		d.label_lines(m, String(spec.name), Vector2(nx, hero.position.y + 22), 94, 13, 2)
	else: m._text(f[0], Vector2(nx, hero.position.y + 24), f[1], INK, false, 96)
	var badge := Rect2(nx, hero.position.y + 36, 30, 14)
	m._ui_rect(badge, rc)
	m._text(m.expedition.ROLES[role], badge.get_center() + Vector2(0, 3), 8, Color("fff0d1"), true, 28)
	m._text("★%d" % d.soldier_star, Vector2(nx + 36, hero.position.y + 47), 10, INK, false, 30)
	d.label_lines(m, str(spec.description), Vector2(nx, hero.position.y + 64), 94, 8, 3, MUTED)
	m._text("No.%02d" % (id + 1), Vector2(hero.end.x - 8 - m._text_w("No.%02d" % (id + 1), 7), hero.end.y - 5), 7, Color("9a8a6a"), false, 40)
	y += hero.size.y + 6
	# 스킬
	var skill_h: float = 76 + extra * .26
	var skill: Dictionary = data.TIER_SKILLS.info(id, d.soldier_star)
	d.section(m, Rect2(21, y, 228, skill_h), "스킬")
	d.icon(m, "leaf" if role == "support" else role, Rect2(31, y + 33, 14, 14))
	var sf: Array = fit_name(m, str(skill.name), 12, 104)
	m._text(sf[0], Vector2(49, y + 45), sf[1], Color("0b5f66"), false, 106)
	var chip := Rect2(Vector2(216 - 38, y + 33), Vector2(40, 15))
	m._ui_rect(chip, Color("185760"))
	m._text("쿨 %d초" % int(skill.cd), chip.get_center() + Vector2(0, 3), 8, Color("fff0d1"), true, 38)
	d.label_lines(m, str(skill.description), Vector2(33, y + 61), 204, 9, 2 if skill_h < 84 else 3)
	y += skill_h + 6
	# 어혼 조합(가운데 정렬)
	var combo_h: float = 70 + extra * .2
	d.section(m, Rect2(21, y, 228, combo_h), "어혼 조합")
	var cy: float = y + 29
	var x0: float = 135.0 - 82.0
	for i in 2:
		var el: int = int(spec.elements[i]);var x: float = x0 + i * 44
		# 혼 그림은 32x32 원본 그대로(정확히 2배로 확대) 그려야 가는 꼬리·불꽃 픽셀이 끊기지 않는다
		m._ui_texture_rect(m.expedition.textures[m.expedition.EFILES[el]], Rect2(x - 3, cy - 3, 32, 32))
		m._text(data.ELEMENTS[el], Vector2(x + 13, cy + 37), 9, INK, true, 40)
	d.icon(m, "plus", Rect2(x0 + 29, cy + 7, 12, 12))
	d.icon(m, "right", Rect2(x0 + 88, cy + 6, 15, 15))
	m.expedition.sprite(m, id, Rect2(x0 + 108, cy - 2, 56, 28), 0, 1.0, d.soldier_star)
	var cf: Array = fit_name(m, String(spec.name), 8, 62)
	m._text(cf[0], Vector2(x0 + 136, cy + 36), cf[1], MUTED, true, 64)
	if combo_h >= 78: m._text("기본 제작 조합", Vector2(135, y + combo_h - 6), 8, Color("9a8a6a"), true, 120)
	y += combo_h + 6
	# 기본 능력치: 같은 크기 미니 패널 3개
	var stats: Dictionary = spec.stars[str(d.soldier_star)]
	d.section(m, Rect2(21, y, 228, 60 + extra * .12), "기본 능력치 · ★%d 기준" % d.soldier_star)
	for i in 3:
		var p := Rect2(27 + i * 74, y + 31, 70, 26 + extra * .1)
		m._ui_rect(p, Color("d7c394"));m._ui_rect(p.grow(-1), Color("f2e4bf"))
		var lab: String = ["체력", "공격", "방어"][i]
		var val: String = str(int(stats[["hp", "atk", "def"][i]]))
		# 아이콘+글자 묶음을 칸 가운데에 놓는다
		var tw: float = maxf(m._text_w(lab, 8), m._text_w(val, 11))
		var gx: float = p.position.x + roundf((p.size.x - (14 + 4 + tw)) / 2)
		var mid: float = p.position.y + p.size.y / 2
		d.icon(m, ["heart", "attack", "defense"][i], Rect2(gx, roundf(mid - 7), 14, 14))
		m._text(lab, Vector2(gx + 18, mid - 4), 8, MUTED, false, 40)
		m._text(val, Vector2(gx + 18, mid + 8), 11, INK, false, 46)
	m._text("합성 후에도 제작 기록은 남아요", Vector2(135, r.end.y - 14), 9, MUTED, true, 230)
