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
static var bg_cache: Dictionary = {}

static func bg_texture(w: int, h: int) -> ImageTexture:
	var key := "%dx%d" % [w, h]
	if bg_cache.has(key):
		return bg_cache[key]
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var row: int = y / 7
		for x in w:
			var off: int = 6 if row % 2 == 1 else 0
			var bx: int = (x + off) / 13
			var hsh: int = (bx * 73 + row * 151 + 17) % 5
			var c: Color = [Color("0f2f33"), Color("103236"), Color("0d2a2e"), Color("123639"), Color("0e2c30")][hsh]
			if y % 7 == 0 or (x + off) % 13 == 0:
				c = Color("0a1e21")
			elif (x * 31 + y * 17) % 53 == 0:
				c = c.lightened(0.12)
			elif (x * 13 + y * 29) % 61 == 0:
				c = c.darkened(0.2)
			if x % 20 == 0 or y % 20 == 0:
				c = c.lerp(Color("2a6f70"), 0.22)
			var edge: float = minf(minf(x, w - 1 - x), minf(y, h - 1 - y))
			if edge < 14.0:
				c = c.darkened(0.45 * (1.0 - edge / 14.0))
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	bg_cache[key] = tex
	return tex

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
	var r: Rect2
	var horizontal: bool = absf(a.get_center().y - b.get_center().y) < 2.0
	var flip: bool = false
	if horizontal:
		var x0: float = minf(a.end.x, b.end.x) if a.position.x < b.position.x else b.end.x
		var x1: float = b.position.x if a.position.x < b.position.x else a.position.x
		r = Rect2(x0, a.get_center().y - 4, x1 - x0, 8)
		flip = a.position.x > b.position.x
	else:
		r = Rect2(a.get_center().x - 4, a.end.y, 8, b.position.y - a.end.y)
	m._ui_rect(r.grow(1), Color("050e10"))
	m._ui_rect(r, Color("16363a"))
	var done: Rect2 = r
	if horizontal:
		var w: float = floorf(r.size.x * lit)
		done = Rect2(r.end.x - w if flip else r.position.x, r.position.y, w, r.size.y)
	else:
		done = Rect2(r.position, Vector2(r.size.x, floorf(r.size.y * lit)))
	if lit > 0.0 and done.has_area():
		m._ui_rect(done, Color("c8962b"))
		m._ui_rect(done.grow_individual(0, -1, 0, -1) if horizontal else done.grow_individual(-1, 0, -1, 0), GOLD)
		var mid: Rect2 = Rect2(done.position + (Vector2(0, 3) if horizontal else Vector2(3, 0)), Vector2(done.size.x, 2) if horizontal else Vector2(2, done.size.y))
		m._ui_rect(mid, GOLD_LITE)
	else:
		var tile: Rect2 = Rect2(r.position + (Vector2(0, 3) if horizontal else Vector2(3, 0)), Vector2(r.size.x, 2) if horizontal else Vector2(2, r.size.y))
		m._ui_rect(tile, Color("1d474b"))

static func card(v, m, r: Rect2, n: int, idx: int, t: float, flash: float) -> void:
	var data = v.data
	var cleared: bool = n in data.completed
	var locked: bool = n > data.unlocked or v.chapter_state(m, (n - 1) / 10) != "open"
	var selected: bool = n == v.selected_round
	var local: int = (n - 1) % 10 + 1
	var boss: bool = local in BOSS_ROUNDS
	var final: bool = local == 10
	var tex: Texture2D = v.textures.get("room%d" % (n - 1), v.textures["room0"])
	m._ui_texture_rect_region(tex, r, v.room_window(tex.get_size(), r.size, 0.5), Color(0.42, 0.5, 0.56) if locked else Color.WHITE)
	if not locked:
		var lamp: bool = (n - 1) % 10 in LAMP_ROOMS
		var drip: bool = (n - 1) % 10 in DRIP_ROOMS
		if lamp and (int(t * 9.0) + idx * 5) % 19 == 0:
			m._ui_rect(Rect2(r.position + Vector2(2, 13), Vector2(r.size.x - 4, r.size.y - 28)), Color(1, 1, 0.8, 0.12))
		if drip:
			var dx: float = r.position.x + 18 + float((idx * 37) % 70)
			var dy: float = r.position.y + 14 + fmod(t * 16.0 + idx * 9.0, maxf(8.0, r.size.y - 30))
			m._ui_rect(Rect2(Vector2(dx, floorf(dy)), Vector2(2, 3)), Color("a9e1ff"))
	var strip := Rect2(r.position.x + 2, r.end.y - 14, r.size.x - 4, 12)
	m._ui_rect(strip, Color(0.03, 0.07, 0.09, 0.82))
	m._text(v.ROOMS[n - 1], strip.get_center() + Vector2(-6 if cleared else 0, 3), 8, Color("a6b0b0") if locked else CREAM, true, strip.size.x - (16 if cleared else 8))
	var chip := Rect2(r.position + Vector2(2, 2), Vector2(19, 11))
	m._ui_rect(chip, Color(0.03, 0.07, 0.09, 0.82))
	m._text("%02d" % local, chip.get_center() + Vector2(0, 3), 8, GOLD if cleared else Color("c8f2ea"), true, 17)
	# 상태 테두리
	if cleared:
		m._ui_rect(r, GOLD, false, 2)
		pixel_check(m, Rect2(r.end.x - 15, r.end.y - 13, 11, 11), Color("5a3a1e"))
	elif not locked:
		var pulse: float = 0.5 + 0.5 * sin(t * 3.0 + idx)
		m._ui_rect(r, Color("17565d").lerp(TEAL, pulse), false, 2)
	else:
		m._ui_rect(r, Color("1b2c2f"), false, 1)
	if final:
		var aura: float = 0.5 + 0.5 * sin(t * 2.0)
		m._ui_rect(r.grow(3), Color(0.8, 0.12, 0.1, 0.12 + 0.16 * aura), false, 2)
		m._ui_rect(r, GOLD if not locked else Color("6b5a2c"), false, 3)
		for p in [r.position, r.position + Vector2(r.size.x - 5, 0), r.end - Vector2(5, 5), r.position + Vector2(0, r.size.y - 5)]:
			m._ui_rect(Rect2(p, Vector2(5, 5)), GOLD_LITE if not locked else Color("6b5a2c"))
	if boss or final:
		var badge := Rect2(r.end.x - 20, r.position.y + 2, 17, 19 if final else 15)
		skull_badge(m, badge, final, locked)
		if boss and not locked:
			for p in [r.position + Vector2(2, 15), r.end - Vector2(6, 17)]:
				pass
			if int(t * 3.0) % 2 == 0:
				m._ui_rect(Rect2(r.position + Vector2(23, 4), Vector2(4, 4)), Color("ff4b3a"))
	if locked:
		m._ui_rect(r.grow(-2), Color(0.04, 0.06, 0.09, 0.32))
		lock(m, r.get_center() + Vector2(0, -3))
	if selected:
		var p2: float = 0.5 + 0.5 * sin(t * 5.0)
		m._ui_rect(r.grow(3), Color(1.0, 0.95, 0.7, 0.6 + 0.4 * p2), false, 2)
		for q in [r.position - Vector2(3, 3), r.position + Vector2(r.size.x - 1, -3), r.end - Vector2(1, 1), r.position + Vector2(-3, r.size.y - 1)]:
			m._ui_rect(Rect2(q, Vector2(4, 4)), Color("a7fff0"))
	if flash > 0.0:
		m._ui_rect(r.grow(2), Color(1.0, 0.93, 0.5, 0.35 + 0.45 * flash), false, 3)
		m._text("해금!", r.get_center() + Vector2(0, 3), 10, GOLD_LITE, true, 60, true)

static func team_sprites(v, m, x: float, y: float) -> void:
	var data = v.data
	m._text("출전 %d/3" % data.team.size(), Vector2(x + 43, y + 8), 8, Color("6c553b"), true, 86)
	for i in 3:
		var slot: int = 2 - i
		var box := Rect2(x + i * 29, y + 12, 27, 27)
		m._ui_rect(box, Color("b99460"))
		m._ui_rect(box.grow(-1), Color("e6dcc0"))
		if slot < data.team.size():
			var u: Dictionary = data.unit(int(data.team[slot]))
			if not u.is_empty():
				v.sprite(m, int(u.id), box.grow(-2), 0, 1.0, v.look(u))
		else:
			m._text("+", box.get_center() + Vector2(0, 4), 10, Color("b99460"), true, 20)
	v.rects["route_team"] = Rect2(x, y, 86, 40)

static func info(v, m, r: Rect2) -> void:
	var data = v.data
	var n: int = v.selected_round
	var local: int = (n - 1) % 10 + 1
	var cleared: bool = n in data.completed
	var locked: bool = n > data.unlocked or v.chapter_state(m, (n - 1) / 10) != "open"
	m._ui_rect(r, Color("b99460"))
	m._ui_rect(r.grow(-1), Color("efe0b8"))
	var x: float = r.position.x + 5
	var y: float = r.position.y
	m._text("%s  %s" % [v.stage_name(n), v.ROOMS[n - 1]], Vector2(x, y + 13), 10, INK, false, 128)
	var label: String = "미개방" if locked else ("클리어" if cleared else "탐험 가능")
	var col: Color = Color("6b7a7c") if locked else (Color("b9801f") if cleared else Color("17565d"))
	m._ui_rect(Rect2(x, y + 19, 50, 12), col)
	m._text(label, Vector2(x + 25, y + 28), 8, CREAM, true, 48)
	var keys: Array = data.catalog.rounds[n - 1]
	var counts: Dictionary = {}
	var boss_name: String = ""
	for k in keys:
		var nm: String = enemy_name(v, k)
		if str(k).ends_with("R"):
			boss_name = nm
		counts[nm] = int(counts.get(nm, 0)) + 1
	var line: String = "%d연전" % keys.size()
	if boss_name != "":
		line += " · 보스전"
	m._text(line, Vector2(x + 55, y + 28), 8, Color("a44e3c") if boss_name != "" else Color("6c553b"), false, 80)
	var first: bool = not cleared
	var scales: int = data.FIRST_GOLD[n - 1] if first else data.REPEAT_GOLD[n - 1]
	m._text("첫 돌파 보상" if first else "반복 보상", Vector2(x, y + 44), 8, Color("6c553b"), false, 70)
	m._ui_texture_rect(m.icons["coin_s"], Rect2(x + 1, y + 49, 9, 11))
	m._text(v.short_num(scales), Vector2(x + 12, y + 59), 8, INK, false, 36)
	var pouch_text: String = ""
	if first:
		pouch_text = "×%d" % data.FIRST_POUCHES[n - 1]
	elif data.BOSS_POUCH_CHANCE.has(n):
		pouch_text = "%d%%" % roundi(float(data.BOSS_POUCH_CHANCE[n]) * 100.0)
	if pouch_text != "":
		m._ui_texture_rect(PouchIcon.icon(), Rect2(x + 50, y + 47, 13, 13))
		m._text(pouch_text, Vector2(x + 65, y + 59), 8, INK, false, 28)
	if first and data.FIRST_PEARLS[n - 1] > 0:
		m._ui_texture_rect(m.icons["pearl_s"], Rect2(x + 94, y + 49, 11, 11))
		m._text(str(data.FIRST_PEARLS[n - 1]), Vector2(x + 107, y + 59), 8, INK, false, 26)
	if locked:
		m._text("이전 방을 먼저 돌파하세요", Vector2(r.end.x - 47, y + 59), 8, Color("a44e3c"), true, 90)
	else:
		var lack: float = data.short_of(n)
		m._text("권장 " + data.growth_text(data.ADVICE[n - 1]), Vector2(r.end.x - 47, y + 59), 8, Color("2f7d4f") if lack < 0.5 else (Color("a8671c") if lack < 2.0 else Color("a44e3c")), true, 90)
	team_sprites(v, m, r.end.x - 92, y + 4)

static func draw(v, m, y: float, bottom: float) -> void:
	var data = v.data
	var t: float = m.ui_clock
	var base: int = v.stage_view * 10
	# 방금 해금된 노선이 있으면 통로를 점등하고 다음 방을 반짝인다
	if v.route_seen < 0:
		v.route_seen = data.unlocked
	elif data.unlocked > v.route_seen:
		v.route_anim_round = data.unlocked - 1
		v.route_anim_t = t
		v.route_seen = data.unlocked
	var anim: float = t - v.route_anim_t if v.route_anim_t >= 0.0 else 99.0
	if anim > 3.0:
		v.route_anim_t = -1.0
	var chapter: String = "%d장 · %s" % [v.stage_view + 1, v.CHAPTER_NAMES[v.stage_view]]
	var done: int = data.completed.filter(func(r): return r > base and r <= base + 10).size()
	v.button(m, "stage_prev", Rect2(17, y, 22, 18), "<", v.stage_view > 0)
	v.button(m, "stage_next", Rect2(231, y, 22, 18), ">", v.stage_view < data.CHAPTERS - 1)
	m._text(chapter + " 탐사 노선", Vector2(135, y + 13), 10, INK, true, 150)
	for i in 10:
		var sx: float = 21 + i * 23.0
		var c: Color = Color("3a2a18")
		if base + i + 1 in data.completed:
			c = GOLD
		elif base + i + 1 == data.unlocked:
			c = Color("17565d").lerp(TEAL, 0.5 + 0.5 * sin(t * 3.0))
		m._ui_rect(Rect2(sx, y + 21, 22, 7), Color("3a2a18"))
		m._ui_rect(Rect2(sx + 1, y + 22, 20, 5), c if c != Color("3a2a18") else Color("22160c"))
	var cs: String = v.chapter_state(m, v.stage_view)
	if cs != "open":
		m._text(v.chapter_notice(cs, v.stage_view), Vector2(135, y + 38), 8, Color("a8432f"), true, 200)
	else:
		m._text("%d / 10 돌파" % done, Vector2(135, y + 38), 8, Color("6c553b"), true, 100)
	var info_h: float = 68.0
	var info_r := Rect2(17, bottom - 38 - info_h, 236, info_h)
	var map_y: float = y + 44.0
	var map_h: float = info_r.position.y - 4 - map_y
	var tile_h: float = clampf((map_h + GAP) / 5.0, 24.0, 72.0)
	var map_r := Rect2(13, map_y - 3, 244, tile_h * 5.0 - GAP + 6)
	m._ui_texture_rect(bg_texture(int(map_r.size.x), int(map_r.size.y)), map_r)
	m._ui_rect(map_r, Color("050e10"), false, 1)
	var boxes: Array = []
	for idx in 10:
		var row: int = idx / 2
		var col: int = idx % 2 if row % 2 == 0 else 1 - idx % 2
		boxes.append(Rect2(18 + col * 123, map_y + row * tile_h, 112, tile_h - GAP))
	for idx in 9:
		var lit: float = 1.0 if base + idx + 1 in data.completed else 0.0
		if anim < 3.0 and v.route_anim_round == base + idx + 1:
			lit = clampf(anim / 0.8, 0.0, 1.0)
		passage(m, boxes[idx], boxes[idx + 1], lit, t)
	for idx in 10:
		var n: int = base + idx + 1
		var flash: float = 0.0
		if anim < 3.0 and v.route_anim_round + 1 == n and anim > 0.8:
			flash = 0.5 + 0.5 * sin((anim - 0.8) * 10.0)
		card(v, m, boxes[idx], n, idx, t, flash)
		v.rects["round:%d" % n] = boxes[idx]
	info(v, m, info_r)
	var now: float = Time.get_unix_time_from_system()
	var remaining: int = ceili(data.wait_left(v.selected_round, now))
	var fresh: bool = data.unlocked not in data.completed and data.wait_left(data.unlocked, now) <= 0.0 and v.chapter_state(m, (data.unlocked - 1) / 10) == "open"
	var skip: bool = remaining > 30 and data.team.size() == 3 and m.ads.offer(m, "rest", Rect2(142, bottom - 36, 110, 28), "바로 회복", "병사 휴식 건너뛰기", v.skip_rest.bind(m))
	v.primary(m, "start", Rect2(18, bottom - 35, 120 if skip else 234, 27), "회복 중 %d:%02d%s" % [remaining / 60, remaining % 60, " · 새 방은 바로 가요" if fresh and not skip else ""] if remaining > 0 else "탐험 보내기 · " + v.stage_name(v.selected_round), data.team.size() == 3 and remaining == 0)
	if skip and fresh and cs == "open": m._text("새 방은 바로 가요", Vector2(253 - m._text_w("새 방은 바로 가요", 8), y + 38), 8, Color("2f7d4f"), false, 90)      # 광고 단추에 밀려난 말은 노선 위에 남긴다
