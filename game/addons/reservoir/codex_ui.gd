extends RefCounted
# 도감 화면 그리기(2.41): 낚시터 액자가 걸린 표본실. 기록·저장·연성 데이터는 personal_dex.gd 와 기존 모델을 그대로 읽기만 한다.
const Art := preload("res://addons/reservoir/shop_restyle.gd")
const Stage := preload("res://addons/reservoir/desk_stage.gd")
const INK := Color("382619")
const MUTED := Color("7a6248")
const CREAM := Color("fff4d8")
const PARCH := Color("f6ead0")
const PARCH_EDGE := Color("b89a68")
const GOLD := Color("d9a02c")
const GRADE_INK := [Color("6f7f8c"), Color("2a68a8"), Color("7a3ab4"), Color("a8641c"), Color("b3322a")]      # 밝은 종이 위의 등급 글씨
const ROLE_TINT := {"attack": [Color("8a3a34"), Color("c4705a")], "defense": [Color("2f5a80"), Color("6a9cc0")], "support": [Color("33694a"), Color("74ac7e")]}
# 낚시터마다 다른 물빛 [위, 아래]
const WATER := [[Color("8ad0c8"), Color("2f7f8a")], [Color("9adbe8"), Color("2b6f9c")], [Color("86dce0"), Color("1f7f96")], [Color("c86a5a"), Color("4a1f38")], [Color("3f8a9c"), Color("10304a")], [Color("7a70c8"), Color("1d1a48")]]
const SPOT := ["동네 저수지", "거꾸로 폭포 계곡", "타일 바다", "균열 해역", "심해 사무실", "우주 바다"]
static func gem(m, g: int, r: Rect2, on: bool) -> void:
	var pic: Texture2D = m.guide.textures.get("gem%d" % g, null)
	if pic == null: pic = load("res://art/ui/guide_ac/gem%d.png" % g);m.guide.textures["gem%d" % g] = pic
	m._ui_texture_rect(pic, r, false, Color.WHITE if on else Color(0.28, 0.22, 0.18, 0.30))
static func fit_name(m, nm: String, size: int, width: float) -> Array:
	var fs: int = size
	while m._text_w(nm, fs) > width and fs > 8: fs -= 1
	if m._text_w(nm, fs) > width:
		var cut: String = nm
		while cut.length() > 1 and m._text_w(cut + "..", fs) > width: cut = cut.left(cut.length() - 1)
		nm = cut + ".."
	return [nm, fs]
## 물속: 위에서 아래로 짙어지는 네 겹과 일렁이는 물결 그림자, 떠오르는 방울
static func water(m, r: Rect2, area: int, seed_ := 0, lit := true) -> void:
	var c: Array = WATER[clampi(area, 0, 5)];var n := 5
	for i in n: m._ui_rect(Rect2(r.position.x, r.position.y + roundf(r.size.y * i / n), r.size.x, roundf(r.size.y * (i + 1) / n) - roundf(r.size.y * i / n)), (c[0] as Color).lerp(c[1], i / float(n - 1)).darkened(0.0 if lit else (0.45 if area < 3 else 0.12)))
	if not lit: return
	var t: float = m.ui_clock
	for i in 2: var y := r.position.y + 3 + i * 5 + roundf(sin(t * 1.4 + i + seed_));var x := r.position.x + fposmod(seed_ * 17.0 + i * 31.0 + t * (5.0 + i * 3.0), maxf(1.0, r.size.x - 14.0));m._ui_rect(Rect2(roundf(x), y, 12, 1), Color(1, 1, 1, 0.30))
	for i in 2:
		var k := fposmod(t * 0.32 + seed_ * 0.137 + i * 0.5, 1.0);var p := Vector2(r.position.x + 5 + fposmod(seed_ * 23.0 + i * 37.0, maxf(1.0, r.size.x - 10.0)) + sin(t * 2.0 + i + seed_) * 1.5, r.end.y - 2 - k * (r.size.y - 5)).round();m._ui_rect(Rect2(p, Vector2(2, 2)), Color(1, 1, 1, 0.42 * (1.0 - k)))
# 미발견 어종: 어두운 실루엣. 균열·심해 어종은 rift_art 그림으로 같은 방식으로 그린다.
static func silhouette(m, sp: int, box: Rect2, dark := Color(0.05, 0.08, 0.12, 0.62)) -> void:
	var pic: Texture2D;var source: Rect2;var flip := false
	if m.rift_art.has_species(sp): source = m.rift_art.source_rect(sp, 0);pic = m.rift_art.texture(sp);flip = true
	else: source = Rect2(m.fish_used[sp]);pic = m.fish_tex[sp];flip = m.CATALOG.tile_art(sp) or sp == 22
	var size: Vector2 = source.size * minf(box.size.x / source.size.x, box.size.y / source.size.y);var r := Rect2(box.get_center() - size / 2, size)
	if not flip: m._ui_texture_rect_region(pic, r, source, dark);return
	var ts: Vector2 = pic.get_size();var uv := PackedVector2Array([Vector2(source.end.x, source.position.y) / ts, source.position / ts, Vector2(source.position.x, source.end.y) / ts, source.end / ts])
	m._ui_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), PackedColorArray([dark, dark, dark, dark]), uv, pic)
static func tabs(d, m, r: Rect2) -> void:
	for i in 2:
		var b := Rect2(r.position.x + 11 + i * 117, r.position.y + 50, 115, 27);var on: bool = d.category == ["fish", "soldier"][i];Art.draw_art(m, "button" if on else "card", b)
		if i == 0: m._ui_fish(0, Rect2(b.position + Vector2(20, 6), Vector2(26, 15)))
		else: m.expedition.symbol(m, "attack", Rect2(b.position + Vector2(29, 5), Vector2(17, 17)))
		m._text(["물고기", "병사"][i], b.position + Vector2(53, 18), 12, CREAM if on else Color("6e5c49"), false, 60);d.rects.categories.append(b)
static func gauge(m, r: Rect2, k: float) -> void:
	m._ui_rect(r, Color("2f1e12"));m._ui_rect(r.grow(-1), Color("6a4a2c"));var w := roundf((r.size.x - 2) * clampf(k, 0.0, 1.0));if w <= 0.0: return
	var ink := GOLD if k >= 1.0 else Color("2fae9c");m._ui_rect(Rect2(r.position + Vector2(1, 1), Vector2(w, r.size.y - 2)), ink);m._ui_rect(Rect2(r.position + Vector2(1, 1), Vector2(w, 1)), ink.lightened(0.5))
	var x := r.position.x - 6.0 + fposmod(m.ui_clock * 40.0, r.size.x + 90.0);var e := minf(r.position.x + 1 + w, x + 8.0);if e > maxf(r.position.x + 1, x): m._ui_rect(Rect2(maxf(r.position.x + 1, x), r.position.y + 1, e - maxf(r.position.x + 1, x), r.size.y - 2), Color(1, 1, 1, 0.4))

# --- 물고기 도감 ----------------------------------------------------------
static func fish_page(d, m, r: Rect2) -> void:
	tabs(d, m, r);var ids: Array = d.area_ids();var count := 0
	for sp in ids: if d.known(m, sp): count += 1
	var y: float = r.position.y + 83.0
	for area in 6:      # 낚시터 고르기
		var t := Rect2(r.position.x + 12 + roundf(area * 39.4), y, 34, 27);var on: bool = area == m.CATALOG.scenery(d.region * 20)
		if on: t.position.y -= 1.0;m._ui_rect(Rect2(t.position + Vector2(-2, t.size.y + 3), Vector2(t.size.x + 4, 2)), Color(0, 0, 0, 0.22))
		m._ui_rect(t.grow(2), Color("3a2412"));m._ui_rect(t.grow(1), Color("ffd76a") if on else Color("a07a48"));var pic: Texture2D = d.codex_tex("spot%d" % area)
		if pic != null: m._ui_texture_rect(pic, t, false, Color.WHITE if on else Color(0.66, 0.64, 0.62, 1))
		if d.fresh_in(m, area) > 0 and not on: m.desk.dot(m, Vector2(t.end.x, t.position.y))
		d.rects.regions.append(t.grow(2))
	y += 35.0;d.rects.zones = []
	var home: int = m.CATALOG.scenery(d.region * 20);var e = m.zones(home)
	if home == e.HOME and e.opened > 0:
		for z in 3:
			var chip := Rect2(r.position.x + 12 + z * 51, y - 1, 49, 17);var mine: int = e.FIRST[z] / 20;if z > e.opened: continue
			Art.draw_art(m, "button" if d.region == mine else "card", chip);m._text(e.WORDS.tabs[z], chip.get_center() + Vector2(0, 4), 10, CREAM if d.region == mine else Color("6e5c49"), true, 46);d.rects.zones.append([chip, mine])
			if d.region != mine and d.fresh_in(m, mine) > 0: m.desk.dot(m, Vector2(chip.end.x, chip.position.y))
	else: m._text(SPOT[mini(5, d.region)], Vector2(r.position.x + 12, y + 12), 12, INK, false, 140)
	var full: bool = not ids.is_empty() and count == ids.size()
	var prog: String = "%d / %d종" % [count, ids.size()] if not ids.is_empty() else "준비 중";m._text(prog, Vector2(r.end.x - 13 - m._text_w(prog, 11), y + 12), 11, Color("a8641c") if full else MUTED, false, 80)
	gauge(m, Rect2(r.position.x + 12, y + 17, 230, 7), float(count) / maxf(1.0, ids.size()));y += 30.0
	var area := Rect2(r.position.x + 12, y, 227, r.end.y - 11 - y);d.list_view = area;var cw := 72.0;var ch := 92.0;var gap := Vector2(5.5, 6);var pitch: float = ch + gap.y
	d.row_height = pitch;d.rows_total = ids.size();d.content_h = maxf(0, ceili(ids.size() / 3.0) * pitch - gap.y);d.glide_on(m)
	var fc: int = m.ui_commands.size();var ft: int = m.text_items.size()
	for i in ids.size():
		var cell := Rect2(area.position + Vector2(roundf((i % 3) * (cw + gap.x)), (i / 3) * pitch - roundf(d.scroll)), Vector2(cw, ch));var visible: Rect2 = cell.intersection(area);if not visible.has_area(): continue
		fish_card(d, m, cell, int(ids[i]));d.rects.fish.append([visible, int(ids[i])])
	d.visible_rows = (int(area.size.y / pitch) + 1) * 3
	var cmds: Array = m.ui_commands.slice(fc);var txts: Array = m.text_items.slice(ft);m.ui_commands.resize(fc);m.text_items.resize(ft);m.ui_commands.append(["clip_group", area.grow_individual(3, 3, 3, 3), cmds, txts])
	if ids.is_empty(): m._text("물고기 도감 준비 중", area.get_center(), 12, MUTED, true, 210)
	scrollbar(d, m)
	if full and m.desk.roomy(): m.desk.stamp(m, "full", m.desk.spot(296, 104), m.ui_clock - maxf(m.desk.t0 + 0.55, m.desk.view_t + 0.4), 0.18, 0.9)

## 표본 한 장: 그 낚시터 물빛의 창, 이름, 등급 보석 다섯
static func fish_card(d, m, cell: Rect2, sp: int) -> void:
	var known: bool = d.known(m, sp);var grades: Array = m.fish_grades(sp);var complete: bool = known and grades.size() >= 5;var held: bool = d.pointer and not d.drag and cell.has_point(d.last);var fresh: bool = d.fresh(m, sp)
	if held: cell.position.y += 1.0
	m._ui_rect(Rect2(cell.position + Vector2(1, 3), cell.size), Color(0.2, 0.12, 0.05, 0.22));m._ui_rect(cell, Color("8a5a1c") if complete else PARCH_EDGE);m._ui_rect(cell.grow(-1), Color("ffdf86") if complete else (Color("fffaea") if known else Color("e6d9ba")));m.ui_commands.append(["mark", cell])
	if complete: m._ui_rect(cell.grow(-3), Color("fff6da"))
	var win := Rect2(cell.position + Vector2(5, 5), Vector2(62, 45));m._ui_rect(win.grow(1), Color("5a3e24"));water(m, win, m.CATALOG.scenery(sp), sp, known)
	if known: var bob := roundf(sin(m.ui_clock * 1.7 + sp * 1.3) * 1.5);m._ui_fish(sp, Rect2(win.position + Vector2(4, 7 + bob), Vector2(54, 32)))
	else: silhouette(m, sp, Rect2(win.position + Vector2(4, 7), Vector2(54, 32)));m._text("?", win.get_center() + Vector2(0, 6), 16, Color(1, 1, 1, 0.72), true, 20, true)
	var no := "%02d" % (sp % 20 + 1);var np: Vector2 = win.position + Vector2(47 if fresh else 0, 0);m._ui_rect(Rect2(np, Vector2(15, 10)), Color(0.12, 0.08, 0.05, 0.55));m._text(no, np + Vector2(3, 8), 8, Color("ffe9b8") if known else Color("c8b898"), false, 20)
	var f: Array = fit_name(m, m.FISH_NAME[m.CATALOG.base(sp)] if known else "???", 10, 66);m._text(f[0], cell.position + Vector2(cell.size.x / 2, 65), f[1], INK if known else Color("a08c6c"), true, 70)
	for g in 5: gem(m, g, Rect2(cell.position + Vector2(8 + g * 11.7, 71), Vector2(9, 14)), known and g in grades)
	if complete:
		Stage.glint(m, cell, fposmod(m.ui_clock * 0.7 - cell.position.x * 0.004 - cell.position.y * 0.002, 3.4) / 0.5, Color(1, 1, 0.9, 0.5))
	if fresh: m.desk.ribbon(m, cell.position + Vector2(-2, -2), sp);Stage.burst(m, "star", win.get_center() + Vector2(sin(sp * 2.3) * 18.0, cos(sp * 1.7) * 10.0), fposmod(m.ui_clock + sp * 0.31, 2.2), 0.8)

# --- 병사 도감 목록 -------------------------------------------------------
static func soldier_list(d, m, r: Rect2) -> void:
	tabs(d, m, r);var data = m.expedition.data;var y: float = r.position.y + 83.0;var ids: Array = []
	for id in data.catalog.soldiers.size(): if d.role_filter == "all" or (data.is_discovered(id) and data.catalog.soldiers[id].role == d.role_filter): ids.append(id)
	ids.sort_custom(func(a, b): return int(data.is_discovered(a)) > int(data.is_discovered(b)) if data.is_discovered(a) != data.is_discovered(b) else a < b)
	for i in 4:
		var b := Rect2(r.position.x + 11 + i * 34.5, y, 33, 25);var on: bool = d.role_filter == ["all", "attack", "defense", "support"][i];Art.draw_art(m, "button" if on else "card", b);m._text(["전체", "공격", "방어", "지원"][i], b.get_center() + Vector2(0, 4), 10, CREAM if on else Color("6e5c49"), true, 30);d.rects.filters.append(b)
	for i in 3:
		var b := Rect2(r.position.x + 155 + i * 30, y, 29, 25);var on: bool = d.soldier_star == i + 1;Art.draw_art(m, "button" if on else "card", b);m._text("★%d" % (i + 1), b.get_center() + Vector2(0, 4), 10, Color("ffe08a") if on else Color("6e5c49"), true, 28);d.rects.stars.append(b)
	y += 31.0;var n: int = data.discovered.size();var all: int = data.catalog.soldiers.size();m._text("만난 병사", Vector2(r.position.x + 12, y + 12), 12, INK, false, 100);var prog := "%d / %d종" % [n, all];m._text(prog, Vector2(r.end.x - 13 - m._text_w(prog, 11), y + 12), 11, MUTED, false, 80);gauge(m, Rect2(r.position.x + 12, y + 17, 230, 7), float(n) / maxf(1.0, all));y += 30.0
	var area := Rect2(r.position.x + 12, y, 227, r.end.y - 11 - y);d.list_view = area;var cw := 111.0;var ch := 132.0;var gap := Vector2(5, 6);var pitch: float = ch + gap.y
	d.row_height = pitch;d.rows_total = ids.size();d.content_h = maxf(0, ceili(ids.size() / 2.0) * pitch - gap.y);d.glide_on(m)
	var fc: int = m.ui_commands.size();var ft: int = m.text_items.size()
	for i in ids.size():
		var cell := Rect2(area.position + Vector2((i % 2) * (cw + gap.x), (i / 2) * pitch - roundf(d.scroll)), Vector2(cw, ch));var visible: Rect2 = cell.intersection(area);if not visible.has_area(): continue
		soldier_card(d, m, cell, int(ids[i]));if data.is_discovered(int(ids[i])): d.rects.fish.append([visible, int(ids[i])])
	var cmds: Array = m.ui_commands.slice(fc);var txts: Array = m.text_items.slice(ft);m.ui_commands.resize(fc);m.text_items.resize(ft);m.ui_commands.append(["clip_group", area.grow_individual(3, 3, 3, 3), cmds, txts])
	if ids.is_empty(): m._text("아직 만난 병사가 없어요", area.get_center(), 12, MUTED, true, 200)
	scrollbar(d, m)
## 병사를 발끝에 맞춰 세운다
static func stand(m, id: int, foot: Vector2, room: Vector2, star: int) -> void:
	var e = m.expedition;var spec: Dictionary = e.data.catalog.soldiers[id];var arts: Dictionary = e.tier_art(star);var key: String = spec.id;var body: Rect2
	if star >= 2 and arts.has(key): var q: Array = arts[key].idle_bounds;body = Rect2(q[0], q[1], q[2] - q[0], q[3] - q[1]);key += "_tier%d" % star
	else: body = Rect2(e.base_idle_bounds[key])
	var s := (body.size * minf(room.x / body.size.x, room.y / body.size.y)).round();m._ui_texture_rect_region(e.textures[key], Rect2((foot - Vector2(s.x * 0.5, s.y)).round(), s), body)
## 병사가 서는 단: 역할 색 휘장과 둥근 받침
static func podium(m, r: Rect2, role: String, lit := true) -> void:
	var c: Array = ROLE_TINT[role] if lit else [Color("4a4038"), Color("7a6c5c")]
	for i in 5: m._ui_rect(Rect2(r.position.x, r.position.y + roundf(r.size.y * i / 5.0), r.size.x, ceilf(r.size.y / 5.0)), (c[0] as Color).lerp(c[1], i / 4.0))
	for i in int(r.size.x / 16.0) + 1: var x := r.position.x + i * 16.0;if x + 7 <= r.end.x: m._ui_rect(Rect2(x, r.position.y, 7, r.size.y), Color(0, 0, 0, 0.07))
	var w := r.size.x * 0.66;var y := r.end.y - 11.0;for q in [[w, 0.0, Color(0, 0, 0, 0.30), 7.0], [w - 6, -1.0, (c[1] as Color).lightened(0.35), 4.0], [w - 14, -2.0, (c[1] as Color).lightened(0.55), 2.0]]: m._ui_rect(Rect2(roundf(r.get_center().x - q[0] * 0.5), y + q[1], roundf(q[0]), q[3]), q[2])
static func soldier_card(d, m, cell: Rect2, id: int) -> void:
	var data = m.expedition.data;var spec: Dictionary = data.catalog.soldiers[id];var known: bool = data.is_discovered(id);var role: String = spec.role;var held: bool = d.pointer and not d.drag and cell.has_point(d.last)
	if held: cell.position.y += 1.0
	m._ui_rect(Rect2(cell.position + Vector2(1, 3), cell.size), Color(0.2, 0.12, 0.05, 0.22));m._ui_rect(cell, PARCH_EDGE);m._ui_rect(cell.grow(-1), Color("fffaea") if known else Color("e6d9ba"));m.ui_commands.append(["mark", cell])
	var win := Rect2(cell.position + Vector2(5, 5), Vector2(cell.size.x - 10, 84));m._ui_rect(win.grow(1), Color("5a3e24"));podium(m, win, role, known)
	m._ui_rect(Rect2(win.position, Vector2(16, 10)), Color(0.12, 0.08, 0.05, 0.45));m._text("%02d" % (id + 1), win.position + Vector2(3, 8), 8, Color("ffe9b8"), false, 20)
	if not known:
		m._text("?", win.get_center() + Vector2(0, 12), 28, Color(1, 1, 1, 0.55), true, 40);m._text("아직 만나지 못했어요", cell.position + Vector2(cell.size.x / 2, 110), 9, Color("9a8a6a"), true, 104);return
	m._text("★%d" % d.soldier_star, Vector2(win.end.x - 5 - m._text_w("★%d" % d.soldier_star, 10), win.position.y + 12), 10, Color("ffe08a"), false, 30, true)
	var bob := roundf(maxf(0.0, sin(m.ui_clock * 2.4 + id * 1.9)) * 1.6);stand(m, id, Vector2(win.get_center().x, win.end.y - 10 - bob), Vector2(90, 64), d.soldier_star)
	var f: Array = fit_name(m, String(spec.name), 11, 100);m._text(f[0], cell.position + Vector2(cell.size.x / 2, 104), f[1], INK, true, 104)
	var badge := Rect2(cell.position + Vector2(7, 111), Vector2(28, 14));m._ui_rect(badge, Color(m.expedition.ROLE_COLORS[role]).darkened(0.25));m._ui_rect(badge.grow(-1), Color(m.expedition.ROLE_COLORS[role]));m._text(m.expedition.ROLES[role], badge.get_center() + Vector2(0, 4), 9, Color("fff0d1"), true, 28)
	var skill: Dictionary = data.TIER_SKILLS.info(id, d.soldier_star);var sf: Array = fit_name(m, str(skill.name), 9, 66);m._text(sf[0], cell.position + Vector2(40, 121), sf[1], Color("0b5f66"), false, 68)
static func scrollbar(d, m) -> void:
	var mx: float = d.maximum();if mx <= 0: return
	var v: Rect2 = d.list_view;var track := Rect2(v.end.x + 3, v.position.y, 3, v.size.y);m._ui_rect(track, Color(0.48, 0.32, 0.2, 0.22));var tall: float = maxf(16, track.size.y * v.size.y / (v.size.y + mx));m._ui_rect(Rect2(track.position + Vector2(0, roundf((track.size.y - tall) * d.scroll / mx)), Vector2(3, tall)), Color("7a5236"))

# --- 물고기 상세: 물속에서 헤엄치는 모습과 세 가지 기록 -------------------------
static func fish_detail(d, m, r: Rect2) -> void:
	var sp: int = d.selected;var known: bool = d.known(m, sp);var star: int = d.CATALOG.star_of(sp) + 1
	var room := r.size.y - 50.0;var tall := clampf(room - 243.0, 84.0, 214.0);var tank := Rect2(r.position.x + 12, r.position.y + 51, 230, tall);tank_view(d, m, tank, sp, known)
	for side in 2:      # 옆 물고기로
		var b := Rect2(tank.position.x + 4 if side == 0 else tank.end.x - 26, tank.get_center().y - 14, 22, 28);var to: int = d.neighbor(m, -1 if side == 0 else 1);if to < 0: continue
		Stage._pill(m, b, Color(0.05, 0.08, 0.12, 0.45));m.desk.chevron(m, b.get_center(), -1.0 if side == 0 else 1.0, CREAM);d.rects["prev" if side == 0 else "next"] = b.grow(5)
	var y := tank.end.y + 5.0;var plate := Rect2(r.position.x + 12, y, 230, 42);Art.draw_art(m, "teal", plate)
	var f: Array = fit_name(m, m.FISH_NAME[sp] if known else "아직 만나지 못한 물고기", 14, 140);m._text(f[0], plate.position + Vector2(12, 19), f[1], CREAM, false, 150)
	var stars := "";for i in 5: stars += "★" if i < star else "☆"
	m._text(stars, plate.position + Vector2(12, 34), 10, Color("ffe08a"), false, 70);m._text(d.REGIONS[sp / 20] if sp < 120 else m.zones(m.CATALOG.scenery(sp)).NAMES[m.CATALOG.zone(sp)], plate.position + Vector2(17 + m._text_w(stars, 10), 34), 10, Color("cfeee4"), false, 110)
	var total := 0;for n in m.fish_counts(sp): total += int(n)
	m._text("잡은 수", Vector2(plate.end.x - 12 - m._text_w("잡은 수", 9), plate.position.y + 16), 9, Color("cfeee4"), false, 50);var tt := "%d마리" % total;m._text(tt, Vector2(plate.end.x - 12 - m._text_w(tt, 12), plate.position.y + 33), 12, CREAM, false, 80)
	y += 48.0;m._text("나의 최고 기록", Vector2(r.position.x + 13, y + 11), 11, INK, false, 120);var tip := "누르면 기록 사진";m._text(tip, Vector2(r.end.x - 13 - m._text_w(tip, 9), y + 11), 9, MUTED, false, 110);d.rects.record_header = Rect2(r.position.x + 12, y - 2, 230, 18);y += 17.0
	for i in 3:
		var rec: Dictionary = d.best(m, sp, d.TYPES[i]);var card := Rect2(r.position.x + 12 + i * 77, y, 76, 92);var has := not rec.is_empty();var held: bool = card.has_point(d.press_at) and m.ui_clock - d.press_t < 0.14;if held: card.position.y += 1.0
		Art.draw_art(m, "card", card, Color.WHITE if has else Color(0.9, 0.87, 0.82));var bob := roundf(maxf(0.0, sin(m.ui_clock * 2.0 - i * 0.8)) * 1.5) if has else 0.0
		m._ui_texture_rect(d.codex_tex(["medal", "ruler", "weight"][i]), Rect2(card.position + Vector2(25, 5 - bob), Vector2(26, 26)), false, Color.WHITE if has else Color(1, 1, 1, 0.4));m._text(["최고 등급", "최대 길이", "최대 무게"][i], card.position + Vector2(38, 43), 9, MUTED, true, 72)
		m._text(d.value(m, rec, d.TYPES[i]) if has else "없음", card.position + Vector2(38, 59), 13, Color("a8641c") if i == 0 and has else (Color("1f6f8f") if has else MUTED), true, 72)
		var note: String = d.specimen(m, rec, d.TYPES[i]) if has else "잡으면 남아요";if rec.get("legacy", false): note = "예전 기록"
		var parts: PackedStringArray = note.split(" · ");for j in mini(2, parts.size()): m._text(parts[j], card.position + Vector2(38, 73 + j * 12), 9, MUTED, true, 72)
		if has: Stage.glint(m, card, fposmod(m.ui_clock * 0.8 - i * 0.2, 4.0) / 0.45, Color(1, 1, 1, 0.4))
		d.rects.records.append([card, d.TYPES[i]])
	y += 98.0;var grades: Array = m.fish_grades(sp);var gb := Rect2(r.position.x + 12, y, 230, minf(66.0, r.end.y - 11 - y));Art.draw_art(m, "card", gb);var gt := "등급 수집 %d / 5" % grades.size();m._text(gt, gb.position + Vector2(11, 15), 10, INK, false, 120)
	if grades.size() >= 5: m._text("모두 모았어요!", Vector2(gb.end.x - 11 - m._text_w("모두 모았어요!", 9), gb.position.y + 15), 9, Color("a8641c"), false, 90)
	for i in 5:
		var on: bool = known and i in grades;var c := Vector2(gb.position.x + 27 + i * 44, gb.position.y + 34);var hop := roundf(maxf(0.0, sin(m.ui_clock * 2.2 - i * 0.6)) * 1.6) if on else 0.0
		gem(m, i, Rect2(c - Vector2(7, 11 + hop), Vector2(14, 21)), on);if gb.size.y > 58: m._text(m.GRADE_N[i], c + Vector2(0, 22), 9, GRADE_INK[i] if on else Color("a89878"), true, 42)
## 큰 어항: 물고기가 천천히 오가고, 물결 빛과 방울이 흐른다
static func tank_view(d, m, r: Rect2, sp: int, known: bool) -> void:
	m._ui_rect(r.grow(2), Color("2f1e12"));m._ui_rect(r.grow(1), Color("c9963a"));var c: Array = WATER[m.CATALOG.scenery(sp)];var t: float = m.ui_clock;var n := 9
	for i in n: m._ui_rect(Rect2(r.position.x, r.position.y + roundf(r.size.y * i / n), r.size.x, roundf(r.size.y * (i + 1) / n) - roundf(r.size.y * i / n)), (c[0] as Color).lerp(c[1], i / float(n - 1)))
	for i in 4:      # 나란히 기운 물빛
		var w := 14.0 + i * 5.0;var x0 := r.position.x + 24.0 + i * 52.0 + sin(t * 0.5 + i) * 7.0;for k in int(r.size.y * 0.72 / 3.0): var x := x0 - k * 1.4;var a := maxf(r.position.x, x);var b := minf(r.end.x, x + w);if b > a: m._ui_rect(Rect2(roundf(a), r.position.y + k * 3, roundf(b - a), 3), Color(1, 1, 1, 0.075 * (1.0 - k * 3.0 / (r.size.y * 0.72))))
	var bed := r.end.y - 10.0;var sand := (c[1] as Color).lightened(0.32).lerp(Color("d8c08a"), 0.45);for i in int(r.size.x / 5.0): var h := 7.0 + roundf(sin(i * 0.5) * 1.6 + sin(i * 0.19 + 1.0) * 2.0);m._ui_rect(Rect2(r.position.x + i * 5, r.end.y - h, 5, h), sand);m._ui_rect(Rect2(r.position.x + i * 5, r.end.y - h, 5, 1), sand.lightened(0.3))
	for i in 7:      # 물풀
		var x: float = [r.position.x + 10.0, r.position.x + 17.0, r.position.x + 25.0, r.end.x - 34.0, r.end.x - 25.0, r.end.x - 17.0, r.end.x - 9.0][i];var tall: int = [9, 13, 8, 10, 14, 11, 7][i];var g := Color("2f7a4a").lerp(c[1], 0.35)
		for k in tall: m._ui_rect(Rect2(roundf(x + sin(t * 1.3 + i + k * 0.35) * k * 0.22), bed + 2.0 - k * 2.6, 2, 3), g.lightened(0.02 * k))
	for i in 7: var k := fposmod(t * (0.14 + 0.02 * (i % 3)) + i * 0.29, 1.0);var p := Vector2(r.position.x + 14 + fposmod(i * 61.0, r.size.x - 28) + sin(t * 2.0 + i) * 2.0, r.end.y - 6 - k * (r.size.y - 12)).round();var s := 2.0 + i % 2;m._ui_rect(Rect2(p, Vector2(s, s)), Color(1, 1, 1, 0.30 * (1.0 - k)));m._ui_rect(Rect2(p, Vector2.ONE), Color(1, 1, 1, 0.7 * (1.0 - k)))
	var size := Vector2(minf(150.0, r.size.x * 0.66), r.size.y * 0.56);var mid := r.get_center() + Vector2(sin(t * 0.55) * 14.0, sin(t * 1.2) * 4.0 - 3.0)
	if known: m._ui_rect(Rect2(mid.x - size.x * 0.3, bed + 2.0, size.x * 0.6, 2), Color(0, 0, 0, 0.20));m._ui_fish(sp, Rect2((mid - size * 0.5).round(), size))
	else: silhouette(m, sp, Rect2((mid - size * 0.5).round(), size));m._text("?", mid + Vector2(0, 9), 24, Color(1, 1, 1, 0.8), true, 40, true)
	m._ui_rect(Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6, 1)), Color(1, 1, 1, 0.35));m._ui_rect(Rect2(r.position + Vector2(3, 5), Vector2(1, r.size.y - 14)), Color(1, 1, 1, 0.22))

# --- 병사 상세(전시 페이지) -------------------------------------------------
static func soldier_detail(d, m, r: Rect2) -> void:
	var data = m.expedition.data
	if not data.is_discovered(d.selected): d.selected = -1;return
	var id: int = d.selected;var spec: Dictionary = data.catalog.soldiers[id];var role: String = spec.role;var x0 := r.position.x + 12.0;var room := r.size.y - 50.0;var tall := clampf(room - 261.0, 84.0, 214.0)
	var hero := Rect2(x0, r.position.y + 51, 230, tall);m._ui_rect(hero.grow(2), Color("2f1e12"));m._ui_rect(hero.grow(1), Color("c9963a"));podium(m, hero, role)
	for i in 8: var k := fposmod(m.ui_clock * 0.16 + i * 0.31, 1.0);m._ui_rect(Rect2(Vector2(hero.position.x + 12 + fposmod(i * 47.0, hero.size.x - 24) + sin(m.ui_clock + i) * 3.0, hero.end.y - 8 - k * (hero.size.y - 14)).round(), Vector2.ONE * (1.0 + i % 2)), Color(1, 0.95, 0.75, 0.5 * sin(k * PI)))
	var bob := roundf(maxf(0.0, sin(m.ui_clock * 2.4)) * 2.0);stand(m, id, Vector2(hero.get_center().x - 4, hero.end.y - 10 - bob), Vector2(146, hero.size.y - 26), d.soldier_star)
	for i in 3:
		var b := Rect2(hero.end.x - 40, hero.position.y + 7 + i * 27, 34, 24);var on: bool = d.soldier_star == i + 1;Art.draw_art(m, "button" if on else "card", b);m._text("★%d" % (i + 1), b.get_center() + Vector2(0, 4), 11, Color("ffe08a") if on else Color("6e5c49"), true, 32);d.rects.stars.append(b)
	m._ui_rect(Rect2(hero.position, Vector2(18, 11)), Color(0.12, 0.08, 0.05, 0.45));m._text("%02d" % (id + 1), hero.position + Vector2(4, 9), 9, Color("ffe9b8"), false, 20)
	var y := hero.end.y + 5.0;var plate := Rect2(x0, y, 230, 42);Art.draw_art(m, "teal", plate);var f: Array = fit_name(m, String(spec.name), 14, 160);m._text(f[0], plate.position + Vector2(12, 19), f[1], CREAM, false, 170)
	var badge := Rect2(plate.end.x - 42, plate.position.y + 7, 31, 15);m._ui_rect(badge, Color(m.expedition.ROLE_COLORS[role]));m._text(m.expedition.ROLES[role], badge.get_center() + Vector2(0, 4), 9, Color("fff0d1"), true, 30)
	var desc: Array = fit_name(m, str(spec.description), 9, 208);m._text(desc[0], plate.position + Vector2(12, 34), desc[1], Color("cfeee4"), false, 210);y += 47.0
	var stats: Dictionary = spec.stars[str(d.soldier_star)];m._text("기본 능력치 · ★%d 기준" % d.soldier_star, Vector2(x0 + 1, y + 9), 9, MUTED, false, 180);y += 14.0      # 능력치 세 칸
	for i in 3:
		var p := Rect2(x0 + i * 77, y, 76, 38);Art.draw_art(m, "card", p);d.icon(m, ["heart", "attack", "defense"][i], Rect2(p.position + Vector2(8, 10), Vector2(18, 18)));m._text(["체력", "공격", "방어"][i], p.position + Vector2(31, 15), 9, MUTED, false, 40);m._text(str(int(stats[["hp", "atk", "def"][i]])), p.position + Vector2(31, 30), 13, INK, false, 44)
	y += 43.0;var skill: Dictionary = data.TIER_SKILLS.info(id, d.soldier_star);var sk := Rect2(x0, y, 230, 76);Art.draw_art(m, "card", sk);d.icon(m, "leaf" if role == "support" else role, Rect2(sk.position + Vector2(10, 9), Vector2(16, 16)))
	var sf: Array = fit_name(m, str(skill.name), 12, 130);m._text(sf[0], sk.position + Vector2(31, 21), sf[1], Color("0b5f66"), false, 140);var cd := "%d초마다" % int(skill.cd);var chip := Rect2(sk.end.x - 14 - m._text_w(cd, 9), sk.position.y + 9, m._text_w(cd, 9) + 6, 15);m._ui_rect(chip, Color("185760"));m._text(cd, chip.get_center() + Vector2(0, 4), 9, Color("fff0d1"), true, chip.size.x)
	d.label_lines(m, str(skill.description), sk.position + Vector2(12, 41), 208, 10, 3);y += 81.0
	var mix := Rect2(x0, y, 230, minf(66.0, r.end.y - 11 - y));Art.draw_art(m, "card", mix);m._text("어혼 조합", mix.position + Vector2(11, 15), 10, INK, false, 80);var cy := mix.position.y + (13.0 if mix.size.y > 62.0 else 8.0)
	for i in 2:
		var el: int = int(spec.elements[i]);var x := mix.position.x + 74 + i * 48;m._ui_texture_rect(m.expedition.textures[m.expedition.EFILES[el]], Rect2(x, cy + roundf(sin(m.ui_clock * 2.0 + i * 1.6) * 1.5), 32, 32));if mix.size.y > 56: m._text(data.ELEMENTS[el], Vector2(x + 16, cy + 44), 9, MUTED, true, 44)
	d.icon(m, "plus", Rect2(mix.position.x + 108, cy + 11, 12, 12));d.icon(m, "right", Rect2(mix.position.x + 160, cy + 9, 15, 15));m.expedition.sprite(m, id, Rect2(mix.position.x + 176, cy - 1, 46, 38), 0, 1.0, d.soldier_star)
