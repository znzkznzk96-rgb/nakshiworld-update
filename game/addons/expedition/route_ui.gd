extends RefCounted
# 탐사 노선도: 어두운 던전 지도 위에 실제 방 배경 카드를 지그재그로 잇는다.
const PouchIcon := preload("res://addons/reservoir/soul_pouch_shop.gd")
const GOLD := Color("f4bd4d")
const GOLD_LITE := Color("fff0b0")
const GOLD_DARK := Color("8a5a1c")
const TEAL := Color("2fd0c0")
const INK := Color("382619")
const CREAM := Color("fff0d1")
const BOSS_ROUNDS := [3, 5, 7]
const LAMP_ROOMS := [0, 3, 5, 8]
const DRIP_ROOMS := [2, 4, 6, 7]
const GAP := 7.0
const Q := preload("res://addons/expedition/quarters.gd")
const Art := preload("res://addons/reservoir/shop_restyle.gd")
static func enemy_name(v, key) -> String:
	for e in v.data.catalog.enemies:
		if str(e.id).trim_suffix(".0") == str(key).trim_suffix(".0"):   # 숫자 번호는 읽을 때 1.0이 된다
			return str(e.name)
	return "?"

const SKULL := ["..ooooooo..", ".obbbbbbbo.", "obbbbbbbbso", "obbbbbbbbso", "obeeebeeebo", "obeRebeRebo", "obeeebeeebo", "obbbbobbbso", ".obbbbbbso.", ".obtbtbtbo.", "..ooooooo.."]
const CROWN := ["g....g....g", "gg..ghg..gg", "ggggggggggg", "gaggrgbggag"]
const SKULL_COL := {"o": Color("20101a"), "b": Color("efdfb6"), "s": Color("bfae82"), "e": Color("1a0c1c"), "R": Color("ff4b3a"), "t": Color("fff4d6")}
const CROWN_COL := {"g": Color("f4bd4d"), "h": Color("fff0b0"), "a": Color("c8962b"), "r": Color("e24a3a"), "b": Color("4aa8ff")}

static func draw_pattern(m, pattern: Array, origin: Vector2, pal: Dictionary, dim: float) -> void:
	for yy in pattern.size():
		var row: String = pattern[yy]
		for xx in row.length():
			var k: String = row[xx]
			if pal.has(k):
				var c: Color = pal[k]
				m._ui_rect(Rect2(origin + Vector2(xx, yy), Vector2.ONE), Color(c.r * dim, c.g * dim, c.b * dim, 1.0))

static func skull_badge(m, r: Rect2, final: bool, locked: bool) -> void:
	var dim: float = 0.45 if locked else 1.0
	m._ui_rect(r, Color("2a0808") if not locked else Color("1a1214"))
	m._ui_rect(r, Color("c1352d") if not locked else Color("4a2a2a"), false, 1)
	var top: float = r.position.y + 2.0
	var cx: float = r.position.x + floorf((r.size.x - 11.0) / 2.0)
	if final:
		draw_pattern(m, CROWN, Vector2(cx, top), CROWN_COL, dim)
		top += 5.0
	draw_pattern(m, SKULL, Vector2(cx, top), SKULL_COL, dim)

static func pixel_check(m, r: Rect2, col: Color) -> void:
	m._ui_rect(r, GOLD)
	m._ui_rect(r, GOLD_DARK, false, 1)
	var o := r.position + Vector2(2, 2)
	for p in [Vector2(0, 4), Vector2(1, 5), Vector2(2, 6), Vector2(3, 5), Vector2(4, 4), Vector2(5, 3), Vector2(6, 2)]:
		m._ui_rect(Rect2(o + p * Vector2(1, 1), Vector2(2, 2)), col)

static func lock(m, c: Vector2) -> void:
	m._ui_rect(Rect2(c + Vector2(-4, -8), Vector2(8, 8)), Color("0a1517"))
	m._ui_rect(Rect2(c + Vector2(-3, -7), Vector2(6, 7)), Color("0a1517"))
	m._ui_rect(Rect2(c + Vector2(-3, -7), Vector2(6, 2)), Color("8b989b"))
	m._ui_rect(Rect2(c + Vector2(-3, -7), Vector2(2, 6)), Color("8b989b"))
	m._ui_rect(Rect2(c + Vector2(1, -7), Vector2(2, 6)), Color("8b989b"))
	m._ui_rect(Rect2(c + Vector2(-6, -3), Vector2(12, 9)), Color("0a1517"))
	m._ui_rect(Rect2(c + Vector2(-5, -2), Vector2(10, 7)), Color("a6b2b4"))
	m._ui_rect(Rect2(c + Vector2(-1, 0), Vector2(2, 3)), Color("39484b"))

static func passage(m, a: Rect2, b: Rect2, lit: float, t: float) -> void:
	var across: bool = absf(a.get_center().y - b.get_center().y) < 2.0;var back := across and a.position.x > b.position.x
	var r := Rect2(minf(a.end.x, b.end.x), a.get_center().y - 5, maxf(a.position.x, b.position.x) - minf(a.end.x, b.end.x), 10) if across else Rect2(a.get_center().x - 7, a.end.y, 14, b.position.y - a.end.y)
	m._ui_rect(r.grow_individual(0, 2, 0, 2) if across else r.grow_individual(2, 0, 2, 0), Color("060d0f"));m._ui_rect(r, Color("33474c"));m._ui_rect(Rect2(r.position, Vector2(r.size.x, 1) if across else Vector2(1, r.size.y)), Color("6d878c"));m._ui_rect(Rect2(r.position + (Vector2(0, r.size.y - 1) if across else Vector2(r.size.x - 1, 0)), Vector2(r.size.x, 1) if across else Vector2(1, r.size.y)), Color("18262a"))
	for i in 2: m._ui_rect(Rect2(r.position + (Vector2(floorf(r.size.x * (i + 1) / 3.0), 0) if across else Vector2(0, floorf(r.size.y * (i + 1) / 3.0))), Vector2(1, r.size.y) if across else Vector2(r.size.x, 1)), Color("1f3034"))
	if lit <= 0.0: return
	var long := r.size.x if across else r.size.y;var w := floorf(long * lit)      # 깬 길에는 불빛이 흐른다
	var line := Rect2(r.end.x - w if back else r.position.x, r.position.y + 3, w, 4) if across else Rect2(r.position.x + 5, r.position.y, 4, w);m._ui_rect(line.grow(1), Color("5a3a10"));m._ui_rect(line, GOLD);m._ui_rect(line.grow_individual(0, -1, 0, -2) if across else line.grow_individual(-1, 0, -2, 0), GOLD_LITE)
	var k := fposmod(t * 1.4 + a.position.y * 0.02, 1.0) * long;if k < w: m._ui_rect(Rect2(Vector2(r.end.x - k - 1 if back else r.position.x + k, r.position.y + 4) if across else Vector2(r.position.x + 6, r.position.y + k), Vector2(2, 2)), Color.WHITE)
## 그림 없이 테두리만 두른다
static func frame(m, name: String, r: Rect2, border: float, tint := Color.WHITE) -> void:
	var t: Texture2D = Art.skin(name);var s := t.get_size();var e := 24.0;var xs := [0.0, e, s.x - e, s.x];var ys := [0.0, e, s.y - e, s.y];var dx := [r.position.x, r.position.x + border, r.end.x - border, r.end.x];var dy := [r.position.y, r.position.y + border, r.end.y - border, r.end.y]
	for j in 3: for i in 3: if i != 1 or j != 1: m._ui_texture_rect_region(t, Rect2(dx[i], dy[j], dx[i + 1] - dx[i], dy[j + 1] - dy[j]), Rect2(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j]), tint)
static func card(v, m, r: Rect2, n: int, idx: int, t: float, flash: float) -> void:
	var data = v.data;var cleared: bool = n in data.completed;var locked: bool = n > data.unlocked or v.chapter_state(m, (n - 1) / 10) != "open";var selected: bool = n == v.selected_round
	var local: int = (n - 1) % 10 + 1;var final: bool = local == 10;var boss: bool = local in BOSS_ROUNDS or final;var tex: Texture2D = v.textures.get("room%d" % (n - 1), v.textures["room0"])
	if selected: for k in 3: m._ui_rect(r.grow(3 + k), Color(0.36, 1.0, 0.88, (0.34 - k * 0.10) * (0.65 + 0.35 * sin(t * 4.0))))
	m._ui_rect(r.grow(1), Color("050b0d"));m._ui_texture_rect_region(tex, r, v.room_window(tex.get_size(), r.size, 0.5), Color(0.26, 0.32, 0.38) if locked else Color.WHITE)
	if not locked:
		if (n - 1) % 10 in LAMP_ROOMS and (int(t * 9.0) + idx * 5) % 19 == 0: m._ui_rect(r, Color(1, 1, 0.8, 0.12))
		if (n - 1) % 10 in DRIP_ROOMS: m._ui_rect(Rect2(r.position.x + 24 + (idx * 37) % 60, r.position.y + 6 + floorf(fmod(t * 16.0 + idx * 9.0, maxf(8.0, r.size.y - 22))), 2, 3), Color("a9e1ff"))
		if boss and not cleared: m._ui_rect(r, Color(0.8, 0.1, 0.06, 0.10 + 0.08 * sin(t * 2.6)))
	var low := r.size.y < 27.0      # 작은 화면: 방 그림 위에 이름만
	var strip := Rect2(r.position.x, r.end.y - 14, r.size.x, 14);if low: m._ui_rect(r, Color(0.02, 0.05, 0.06, 0.45))
	else: for k in 3: m._ui_rect(strip.grow_individual(0, 5 - k * 2, 0, 0), Color(0.02, 0.05, 0.06, 0.30))
	var fi: int = m._font_idx(8 if low else 9);m.text_items.append(v.management.SoldierCard.FitText.item(m.fonts[fi], m.FONT_PX[fi], m.FONT_SC[fi], v.ROOMS[n - 1], r.get_center().x + (10 if low else 0), r.get_center().y + 4 if low else r.end.y - 4, r.size.x - 26, Color("8fa0a2") if locked else CREAM))
	# 테두리: 깬 방은 금빛, 갈 수 있는 방은 청록으로 숨 쉬고, 닫힌 방은 어둡다
	frame(m, "header" if boss and not locked else "teal", r.grow(3), 9.0 if boss and not locked else 5.0, Color(0.42, 0.46, 0.50) if locked else (Color(1.0, 0.92, 0.70) if cleared and not boss else Color.WHITE))
	if cleared: m._ui_rect(r, Color(1.0, 0.80, 0.34, 0.85), false, 1)
	elif not locked: m._ui_rect(r, Color("2fd0c0").lerp(Color.WHITE, 0.5 + 0.5 * sin(t * 3.0)), false, 1)
	var tag := Rect2(r.position + Vector2(-2, -3), Vector2(21, 14));Q.plate(m, tag, GOLD if cleared else (Color("d8503c") if low and boss else (Color("2fd0c0") if not locked else Color("4a585c"))));m._text("%02d" % local, tag.get_center() + Vector2(0, 4), 9, GOLD_LITE if cleared else (Color("c8f2ea") if not locked else Color("93a3a5")), true, 20)
	if boss and not low: skull_badge(m, Rect2(r.end.x - 17, r.position.y - 2, 18, 21 if final else 16), final, locked)
	if cleared and not low: pixel_check(m, Rect2(r.end.x - 11, r.end.y - 11, 12, 12), Color("5a3a1e"))
	if locked and not low: lock(m, r.get_center() + Vector2(0, -6))
	if flash > 0.0: m._ui_rect(r.grow(2), Color(1.0, 0.93, 0.5, 0.30 + 0.40 * flash));m._outline_text("해금!", r.get_center() + Vector2(0, 4), GOLD_LITE, Color("4a2808"), 1.0)
	if selected:
		var g := 4.0 + roundf(sin(t * 5.0));for q in [[r.position, 1, 1], [Vector2(r.end.x, r.position.y), -1, 1], [Vector2(r.position.x, r.end.y), 1, -1], [r.end, -1, -1]]: var c: Vector2 = q[0] - Vector2(q[1], q[2]) * g;m._ui_rect(Rect2(minf(c.x, c.x + 8.0 * q[1]), minf(c.y, c.y + 2.0 * q[2]), 8, 2), Color("b8fff2"));m._ui_rect(Rect2(minf(c.x, c.x + 2.0 * q[1]), minf(c.y, c.y + 8.0 * q[2]), 2, 8), Color("b8fff2"))
## 고른 방 앞에 선 대장
static func scout(v, m, r: Rect2, t: float) -> void:
	if v.data.team.is_empty() or r.size.y < 27.0: return
	var u: Dictionary = v.data.unit(int(v.data.team[0]));if u.is_empty(): return
	var foot := Vector2(clampf(r.get_center().x + 26.0, 40.0, 230.0), r.end.y - 12.0);m._ui_rect(Rect2(foot + Vector2(-9, -1), Vector2(18, 2)), Color(0, 0, 0, 0.5));Q.stand(v, m, int(u.id), v.look(u), foot - Vector2(0, absf(sin(t * 3.0)) * 2.0), 32.0)

static func slot(m, r: Rect2, icon: Texture2D, value: String, ink := INK) -> void:
	Art.draw_art(m, "equipment", r);var z := minf(15.0 / icon.get_width(), 15.0 / icon.get_height());var s := icon.get_size() * z;m._ui_texture_rect(icon, Rect2((r.position + Vector2(r.size.x * 0.5, 12.0) - s * 0.5).round(), s));m._text(value, Vector2(r.get_center().x, r.end.y - 5), 9, ink, true, r.size.x - 4)
## 작은 화면의 정보판: 이름과 보상 한 줄, 오른쪽에 출전 셋
static func brief(v, m, r: Rect2, locked: bool, first: bool) -> void:
	var data = v.data;var n: int = v.selected_round;m._text("%s  %s" % [v.stage_name(n), v.ROOMS[n - 1]], r.position + Vector2(9, 16), 10, INK, false, 140)
	var x: float = r.position.x + 9;for q in [[m.icons["coin_s"], data.FIRST_GOLD[n - 1] if first else data.REPEAT_GOLD[n - 1]], [m.icons["pearl_s"], data.FIRST_PEARLS[n - 1] if first else 0], [PouchIcon.icon(), data.FIRST_POUCHES[n - 1] if first else 0]]:
		if int(q[1]) > 0: var word: String = v.short_num(int(q[1]));m._ui_texture_rect(q[0], Rect2(x, r.position.y + 21, 12, 12));m._text(word, Vector2(x + 14, r.position.y + 31), 9, INK, false, 40);x += 20 + m._text_w(word, 9)
	for i in 3: var at := 2 - i;var u: Dictionary = data.unit(int(data.team[at])) if at < data.team.size() else {};if not u.is_empty(): Q.hero(v, m, u, Vector2(r.end.x - 76 + i * 28, r.position.y + 28), 23.0, false)
	m._text("앞 방을 먼저 돌파해요" if locked else "권장 " + data.growth_text(data.ADVICE[n - 1]), Vector2(r.end.x - 48, r.end.y - 5), 8, Color("a8332a") if locked or data.short_of(n) >= 2.0 else Color("2f7d4f"), true, 92);v.rects["route_team"] = Rect2(r.end.x - 92, r.position.y, 90, r.size.y)
static func info(v, m, r: Rect2) -> void:
	var data = v.data;var n: int = v.selected_round;var cleared: bool = n in data.completed;var locked: bool = n > data.unlocked or v.chapter_state(m, (n - 1) / 10) != "open";var first: bool = not cleared;var x: float = r.position.x + 9;var y: float = r.position.y
	Art.draw_art(m, "card", r);if r.size.y < 60.0: brief(v, m, r, locked, first);return
	m._text("%s  %s" % [v.stage_name(n), v.ROOMS[n - 1]], Vector2(x, y + 17), 11, INK, false, 134)
	var boss_name: String = "";for k in data.catalog.rounds[n - 1]: if str(k).ends_with("R"): boss_name = enemy_name(v, k)
	var chip := Rect2(x, y + 23, 54, 14);var tone: Color = Color("5a686a") if locked else (Color("a8741c") if cleared else Color("0f6a62"));Q.plate(m, chip, tone.lightened(0.35), tone);m._text("미개방" if locked else ("클리어" if cleared else "탐험 가능"), chip.get_center() + Vector2(0, 3), 8, CREAM, true, 54)
	m._text("%d연전" % data.catalog.rounds[n - 1].size() + (" · " + boss_name if boss_name != "" else ""), Vector2(x + 58, y + 34), 9, Color("a8332a") if boss_name != "" else Color("6c553b"), false, 80)
	var prizes: Array = [[m.icons["coin_s"], v.short_num(data.FIRST_GOLD[n - 1] if first else data.REPEAT_GOLD[n - 1])]]
	if first: prizes.append([PouchIcon.icon(), "×%d" % data.FIRST_POUCHES[n - 1]])
	elif data.BOSS_POUCH_CHANCE.has(n): prizes.append([PouchIcon.icon(), "%d%%" % roundi(float(data.BOSS_POUCH_CHANCE[n]) * 100.0)])
	if first and data.FIRST_PEARLS[n - 1] > 0: prizes.append([m.icons["pearl_s"], str(data.FIRST_PEARLS[n - 1])])
	for i in prizes.size(): slot(m, Rect2(x + i * 37, y + 41, 35, 34), prizes[i][0], prizes[i][1])
	var px: float = x + prizes.size() * 37 + 3;if px < x + 82: m._text("첫 돌파" if first else "반복", Vector2(px, y + 55), 8, Color("8a6a3a"), false, 40);m._text("보상", Vector2(px, y + 67), 8, Color("8a6a3a"), false, 40)
	# 출전 셋: 받침대에 나란히
	var tx: float = r.end.x - 92;for i in 3:
		var at := 2 - i;var foot := Vector2(tx + 14 + i * 29, y + 47);Q.plinth(m, "expo", foot, 0.36)
		if at < data.team.size():
			var u: Dictionary = data.unit(int(data.team[at]));if not u.is_empty(): Q.hero(v, m, u, foot + Vector2(0, 1), 32.0)
		else: m._text("+", foot + Vector2(0, -8), 12, Color("a8875a"), true, 20)
	v.rects["route_team"] = Rect2(tx, y + 4, 86, 56)
	if locked: m._text("앞 방을 먼저 돌파해요", Vector2(tx + 43, y + 71), 8, Color("a8332a"), true, 92)
	else: var lack: float = data.short_of(n);m._text("권장 " + data.growth_text(data.ADVICE[n - 1]), Vector2(tx + 43, y + 71), 8, Color("2f7d4f") if lack < 0.5 else (Color("a8671c") if lack < 2.0 else Color("a8332a")), true, 92)

static func draw(v, m, y: float, bottom: float) -> void:
	var data = v.data;var t: float = m.ui_clock;var base: int = v.stage_view * 10
	# 방금 해금된 노선이 있으면 통로를 점등하고 다음 방을 반짝인다
	if v.route_seen < 0: v.route_seen = data.unlocked
	elif data.unlocked > v.route_seen: v.route_anim_round = data.unlocked - 1;v.route_anim_t = t;v.route_seen = data.unlocked
	var anim: float = t - v.route_anim_t if v.route_anim_t >= 0.0 else 99.0
	if anim > 3.0: v.route_anim_t = -1.0
	var cs: String = v.chapter_state(m, v.stage_view);var now: float = Time.get_unix_time_from_system();var remaining: int = ceili(data.wait_left(v.selected_round, now))
	# 장 간판: 그 장의 방 그림 위에 이름
	var sign := Rect2(44, y, 182, 25);var art: Texture2D = v.textures.get("room%d" % (base + 9), v.textures["room0"]);m._ui_texture_rect_region(art, sign.grow(-2), v.room_window(art.get_size(), sign.size, 0.5), Color(0.62, 0.66, 0.70));frame(m, "header", sign, 8.0)
	m._outline_text("%d장  %s" % [v.stage_view + 1, v.CHAPTER_NAMES[v.stage_view]], sign.get_center() + Vector2(0, 5), CREAM, Color("140a06"), 0.75)
	v.button(m, "stage_prev", Rect2(17, y, 24, 25), "‹", v.stage_view > 0);v.button(m, "stage_next", Rect2(229, y, 24, 25), "›", v.stage_view < data.CHAPTERS - 1)
	var tight: bool = bottom - y < 300.0
	var done: int = data.completed.filter(func(q): return q > base and q <= base + 10).size();var bar := Rect2(18, y + 30, 234, 8);if not tight: m._ui_rect(bar, Color("1a0f0a"));m._ui_rect(bar.grow(-1), Color("3a2a1c"))
	if not tight: for i in 10:
		var cell := Rect2(bar.position.x + 1 + i * 23.2, bar.position.y + 1, 22.4, 6);var on: bool = base + i + 1 in data.completed;var tone := GOLD if on else Color("2fd0c0").lerp(Color("0f4a46"), 0.5 + 0.5 * sin(t * 3.0))
		if on or base + i + 1 == data.unlocked and cs == "open": m._ui_rect(cell, tone);m._ui_rect(Rect2(cell.position, Vector2(cell.size.x, 2)), tone.lightened(0.4))
	var map_y: float = y + (34.0 if tight else 47.0)
	var fresh: bool = data.unlocked not in data.completed and data.wait_left(data.unlocked, now) <= 0.0 and v.chapter_state(m, (data.unlocked - 1) / 10) == "open"
	if cs != "open": m._text(v.chapter_notice(cs, v.stage_view), Vector2(135, map_y + 2), 9, Color("a8332a"), true, 230);map_y += 10.0
	elif remaining > 0 and fresh: m._text("쉬는 동안에도 새 방은 바로 갈 수 있어요", Vector2(135, map_y + 2), 9, Color("2f7d4f"), true, 230);map_y += 10.0
	var info_r := Rect2(17, bottom - 82, 236, 43) if tight else Rect2(17, bottom - 119, 236, 80);var map_h: float = info_r.position.y - 9 - map_y;var pitch: float = clampf((map_h + 9.0) / 5.0, 22.0, 74.0);var map_r := Rect2(15, map_y - 5, 240, pitch * 5.0 + 1.0)
	var ground := Q.pic("cavern");m._ui_rect(map_r.grow(1), Color("1a0f0a"));m._ui_texture_rect_region(ground, map_r, Rect2(Vector2(2, 0), Vector2(240, minf(260.0, map_r.size.y))))
	var boxes: Array = [];for idx in 10: var row: int = idx / 2;var col: int = idx % 2 if row % 2 == 0 else 1 - idx % 2;boxes.append(Rect2(22 + col * 121, map_y + 1 + row * pitch, 105, pitch - (6.0 if tight else 10.0)))
	for idx in 9:
		var lit: float = 1.0 if base + idx + 1 in data.completed else 0.0
		if anim < 3.0 and v.route_anim_round == base + idx + 1: lit = clampf(anim / 0.8, 0.0, 1.0)
		passage(m, boxes[idx], boxes[idx + 1], lit, t)
	for pass_no in 2: for idx in 10:      # 고른 방은 맨 위에 그린다
		var n: int = base + idx + 1;if (n == v.selected_round) != (pass_no == 1): continue
		card(v, m, boxes[idx], n, idx, t, 0.5 + 0.5 * sin((anim - 0.8) * 10.0) if anim < 3.0 and v.route_anim_round + 1 == n and anim > 0.8 else 0.0);v.rects["round:%d" % n] = boxes[idx].grow(3)
		if pass_no == 1: scout(v, m, boxes[idx], t)
	for i in 14: var k := fposmod(t * 0.09 * (1.0 + 0.3 * (i % 3)) + i * 0.37, 1.0);m._ui_rect(Rect2(Vector2(map_r.position.x + 6 + fposmod(i * 53.0 + sin(t + i) * 8.0, map_r.size.x - 12), map_r.end.y - 4 - k * (map_r.size.y - 8)).round(), Vector2.ONE), Color(0.7, 1.0, 0.86, sin(k * PI) * 0.7))      # 떠도는 빛
	info(v, m, info_r)
	var skip: bool = remaining > 30 and data.team.size() == 3 and m.ads.offer(m, "rest", Rect2(143, bottom - 34, 110, 34), "바로 회복", "병사 휴식 건너뛰기", v.skip_rest.bind(m))
	v.primary(m, "start", Rect2(17, bottom - 34, 122 if skip else 236, 34), "회복 중 %d:%02d" % [remaining / 60, remaining % 60] if remaining > 0 else "탐험 보내기 · " + v.stage_name(v.selected_round), data.team.size() == 3 and remaining == 0)
