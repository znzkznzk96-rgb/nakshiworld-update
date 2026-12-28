extends "res://addons/reservoir/shop_stage.gd"
# 우편·가이드·퀘스트·가방·도감·설정 화면의 무대(2.41). 풍경·주인·윗장식·움직임은 마을 상점(shop_stage)과 같은 방법을 쓰고, 여기에는 이 화면들만의 것을 둔다.
# 쓰는 법: 화면은 그리기 시작할 때 panel_for로 판을 깔고 내용을 그린다. main._draw_overlays가 화면마다 finish를, 마지막에 sweep을 부른다.
const PV := preload("res://addons/reservoir/fx_pvfx_data.gd").DATA
const HIT := {"w": 80, "h": 80, "px": 40, "py": 40, "frames": 7, "t": 0.055}      # fight_fx의 가로로 이어진 그림
const RING := {"w": 144, "h": 96, "px": 72, "py": 48, "frames": 10, "t": 0.05}
const MUM := {"pass": ["gull1", -16.0], "cash": ["shop_slip", -11.0], "mail": ["gull1", -15.0], "guide": ["shop_slip", -12.0], "quest": ["shop_slip", -12.0], "bag": ["shop_slip", -11.0], "dex": ["shop_slip", -12.0], "set": ["water", -20.0], "brew": ["bubbles", -13.0], "expo": ["shop_slip", -12.0]}
var used := false
var tops: Array = []      # 목록보다 위에 그릴 것
var gleams: Array = []    # 가끔 윤기가 흐를 단추
var from_command := 0
var from_text := 0
var last_commands: Array = []
var last_texts: Array = []
var last_h := 0.0
var close_rect := Rect2()
var back_rect := Rect2()
var view: Texture2D       # 도감 액자 속 풍경
var view_old: Texture2D
var view_t := -10.0
var view_side := 1.0
var turn := 0.0           # 설정 톱니
var turn_v := 0.0
var needles := [0.0, 0.0]
var marks := [0.0, 0.0]
var lift := 0.0           # 배낭이 들썩이는 정도
var boom: Array = []      # 터지는 그림 {kind, p, t0, z}

# ── 판 깔기
func panel_for(m, h: float, name: String, title: String, want: float, ceiling := -1.0, back := false) -> Rect2:
	var r := fit(m, h, want, ceiling);var edge := top(m) - 4.0
	m.text_items = m.text_items.filter(func(it): return it[1].y < edge)
	from_command = m.ui_commands.size();from_text = m.text_items.size();used = true;gleams = [];last_h = h
	if not m.lesson_open: opened.erase("lesson")
	begin(m.V, m, h, r, name);Art.panel(m, r)
	var head := Rect2(r.position + Vector2(5, 5), Vector2(r.size.x - 10, 39));Art.header(m, head)
	var plate := Rect2(head.position, Vector2(39, 39));back_rect = Rect2()
	if back:
		var b := Rect2(plate.position + Vector2(6, 7), Vector2(27, 25));m._ui_style_box(m.sb_chip, b);chevron(m, b.get_center(), -1.0);back_rect = b.grow(6)
	else:
		m._ui_rect(plate, Color(0.02, 0.05, 0.08, 0.42));m._ui_rect(plate, Color(0.79, 0.6, 0.29, 0.9), false, 1.0)
		var hop := roundf(2.0 * maxf(0.0, sin((m.ui_clock - t0) * 9.0)) * exp(-(m.ui_clock - t0) * 1.6));m._ui_texture_rect(sheet("badge_" + name), Rect2(plate.position + Vector2(3, 3 - hop), Vector2(33, 33)))
	m._text(title, Vector2(head.get_center().x + (4.0 if not back else 0.0), head.position.y + 24), 14, Color("fff0d1"), true, head.size.x - 84)
	var c := Rect2(head.end.x - 28, head.position.y + 8, 22, 23);m._ui_texture(m.icons.close, c.position);close_rect = c.grow(6)
	body(m);return r
static func chevron(m, c: Vector2, side: float, ink := Color("4a2c18")) -> void:
	c = c.round()
	for i in 5: m._ui_rect(Rect2(c.x + side * (3 - absi(i - 2) * 1.0) - 1.0 - side * 1.0, c.y - 5 + i * 2, 3, 2), ink)

func enter(m, name: String) -> void:
	shop = name;t0 = m.ui_clock;tab = "";tab_t = -10.0;tab_from_order = 0;say = "";cheer_t = -10.0;bits = [];boom = [];tops = [];rng.seed = hash(name) + int(m.ui_clock * 10.0);talk(m, "hi")
	m.audio_feedback.sound(m, "shop_open", -12.0)
	if MUM.has(name): m.audio_feedback.sound(m, MUM[name][0], MUM[name][1], 1.05)
func react(m, kind: String) -> void:
	if shop == "": return
	cheer_t = m.ui_clock;talk(m, kind)
func wear(m) -> void:
	if shop == "" or not saved.is_empty(): return
	_dress(m);first_command = m.ui_commands.size();first_text = m.text_items.size()
func bare(m, name: String) -> void:      # 잘린 목록까지 함께 튀어나온다
	if saved.is_empty(): return
	_undress(m)
	if not opened.has(name): opened[name] = m.ui_clock;m.audio_feedback.sound(m, "shop_slip", -12.0, 0.88)
	var k := clampf((m.ui_clock - float(opened[name])) / 0.22, 0.0, 1.0);if k >= 1.0 or still: return
	var d := Vector2(0, roundf(16.0 * (1.0 - _pop(k))));var a := clampf(k * 2.4, 0.0, 1.0)
	for i in range(first_command, m.ui_commands.size()): var c: Array = m.ui_commands[i];shift(c, Vector2.ZERO if c[0] == "rect" and c[1].size.x >= 269.0 else d, a)
	for i in range(first_text, m.text_items.size()): var it: Array = m.text_items[i];it[1] += d;it[6] = Color(it[6], it[6].a * a)

# ── 다 그린 뒤
func finish(m) -> void:
	if saved.is_empty(): return
	_undress(m);_shine(m);_gleam(m)
	var a: float = m.ui_clock - t0;var b: float = m.ui_clock - tab_t
	if still: pass
	elif a < 0.62: _arrive(m, a)
	elif b < 0.34: _slide(m, b)
	_cloth(m);_booms(m)
	for g in tops: m.ui_commands.append(g)
	tops = [];last_commands = m.ui_commands.slice(from_command);last_texts = m.text_items.slice(from_text)
## 모든 화면을 그린 뒤 한 번: 방금 닫힌 화면이 있으면 마지막 모습이 내려가며 사라진다
func sweep(m, h: float) -> void:
	if used: used = false;return
	leave(m, h)
func leave(m, _h: float) -> void:
	if shop != "": left_t = m.ui_clock;shop = "";bits = [];boom = [];tops = [];m.audio_feedback.sound(m, "shop_close", -14.0)
	if last_commands.is_empty(): return
	var k: float = (m.ui_clock - left_t) / 0.2
	if k < 0.0 or k >= 1.0 or still or not m.trans.is_empty() or m.title_open or is_instance_valid(m.intro): last_commands = [];last_texts = [];return
	var down := Vector2(0, roundf(34.0 * k * k));var a := 1.0 - k
	for i in m.text_items.size(): var q: Array = m.text_items[i].duplicate();q[6] = Color(q[6], q[6].a * k * k);m.text_items[i] = q      # 글자는 늘 그림 위에 오므로, 뒤의 글자도 창이 걷히는 만큼만 보인다
	for c in last_commands: var q := copy(c);shift(q, down, a);m.ui_commands.append(q)
	for it in last_texts: var q: Array = it.duplicate();q[1] += down;q[6] = Color(q[6], q[6].a * a);m.text_items.append(q)
static func copy(c: Array) -> Array:
	if c[0] == "polygon": return [c[0], c[1].duplicate(), c[2].duplicate(), c[3], c[4]]      # 점과 색은 옮길 때 고치므로 따로 갖는다
	if c[0] != "clip_group": return c.duplicate()
	return ["clip_group", c[1], c[2].map(func(q): return copy(q)), c[3].map(func(q): return q.duplicate())]
## 그림 명령 하나를 옮기고 옅게 한다. 잘린 목록은 자리와 속을 함께 옮긴다
static func shift(c: Array, d: Vector2, a: float) -> void:
	if c[0] == "spin": c[2] += d;c[5] = Color(c[5], c[5].a * a);return
	if c[0] == "polygon": var ink: PackedColorArray = c[2];for i in ink.size(): ink[i] = Color(ink[i], ink[i].a * a);c[2] = ink
	if c[0] != "clip_group": _move(c, [d.y, a, d.x]);return
	c[1] = Rect2(c[1].position + d, c[1].size)
	for q in c[2]: shift(q, d, a)
	for it in c[3]: it[1] += d;it[6] = Color(it[6], it[6].a * a)
func _arrive(m, age: float) -> void:
	for i in range(body_command, m.ui_commands.size()):      # 목록은 줄마다 차례로 들어온다
		if m.ui_commands[i][0] != "clip_group": continue
		var g := copy(m.ui_commands[i]);m.ui_commands[i] = g;var base := _step(age, g[1].position.y);g[1] = Rect2(g[1].position + Vector2(0, base[0]), g[1].size)
		var cards: Array = [];for c in g[2]: if c[0] == "mark" and c[1].size.y < 170.0: cards.append(c[1])
		for c in g[2]: var y := _where(c);if y > -9000.0: var q := _step(age, _card_y(cards, y, c));shift(c, Vector2(0, q[0]), q[1])
		for it in g[3]: var q := _step(age, _card_y(cards, it[1].y - 4.0, ["text", it[1]]));it[1] += Vector2(0, q[0]);it[6] = Color(it[6], it[6].a * q[1])
	super._arrive(m, age)
func _slide(m, age: float) -> void:
	var side: float = 1.0 if tab_from >= 0 else -1.0;var k := clampf(age / 0.24, 0.0, 1.0)
	for i in range(body_command, m.ui_commands.size()):
		if m.ui_commands[i][0] != "clip_group": continue
		var g := copy(m.ui_commands[i]);m.ui_commands[i] = g;var area: Rect2 = g[1];shift(g, Vector2(roundf(side * 22.0 * (1.0 - _soft(k))), 0), clampf(k * 1.8, 0.0, 1.0));g[1] = area
	super._slide(m, age)
func _gleam(m) -> void:
	var k := fposmod(m.ui_clock - t0 - 1.6, 3.6) / 0.5;if k >= 1.0 or m.ui_clock - t0 < 1.6: return
	for r in gleams: glint(m, r, k)
static func glint(m, r: Rect2, k: float, tint := Color(1, 1, 0.9, 0.17)) -> void:
	if k <= 0.0 or k >= 1.0: return
	var inner := r.grow(-3.0);var x := inner.position.x - 14.0 + (inner.size.x + 28.0) * k
	for i in int(inner.size.y): var a := maxf(inner.position.x, roundf(x - i * 0.6));var b := minf(inner.end.x, roundf(x - i * 0.6) + 8.0);if b > a: m._ui_rect(Rect2(a, inner.position.y + i, b - a, 1), tint)
func _mark_paper(_m) -> void: pass

# ── 목록 위까지 덮는 그림: draw 안에서 그린 것이 맨 위로 간다
func above(m, draw: Callable) -> void:
	var a: Array = m.ui_commands;var b: Array = m.text_items;m.ui_commands = [];m.text_items = [];draw.call()
	if not m.ui_commands.is_empty() or not m.text_items.is_empty(): tops.append(["clip_group", Rect2(-m.ox, 0, m.VW + 2.0 * m.ox, last_h), m.ui_commands, m.text_items])
	m.ui_commands = a;m.text_items = b
func blast(m, p: Vector2, kind := "hit", z := 1.0) -> void: boom.append({"kind": kind, "p": p, "t0": m.ui_clock, "z": z})
func _booms(m) -> void:
	if boom.is_empty(): return
	above(m, func():
		for b in boom: burst(m, b.kind, b.p, m.ui_clock - float(b.t0), b.z))
	boom = boom.filter(func(b): return m.ui_clock - float(b.t0) < 1.4)
## 있던 효과 그림 한 장(PVFX Foundry CC0, 전투 효과). 끝났으면 거짓
static func burst(m, kind: String, p: Vector2, age: float, z := 1.0, tint := Color.WHITE) -> bool:
	if age < 0.0: return true
	var own: Dictionary = {"hit": HIT, "shock_gold": RING}.get(kind, {})
	if not tex.has("fx_" + kind): tex["fx_" + kind] = load(("res://art/fight_fx/%s.png" if not own.is_empty() else "res://art/fx_pvfx/%s.png") % kind)
	if not own.is_empty():
		var n := int(age / float(own.t));if n >= int(own.frames): return false
		m._ui_texture_rect_region(tex["fx_" + kind], Rect2((p - Vector2(own.px, own.py) * z).round(), Vector2(own.w, own.h) * z), Rect2(n * own.w, 0, own.w, own.h), tint);return true
	var d: Dictionary = PV[kind];var left := age * 1000.0
	for f in d.frames:
		if left < float(f[4]): m._ui_texture_rect_region(tex["fx_" + kind], Rect2((p - Vector2(d.px, d.py) * z).round(), Vector2(d.w, d.h) * z), Rect2(f[0], f[1], f[2], f[3]), tint);return true
		left -= float(f[4])
	return false
## 도장: 크게 떨어져 쾅 찍힌다. 그림은 art/shops/stamp_*.png(실제 크기의 4배)
func stamp(m, name: String, p: Vector2, age: float, lean := -0.2, size := 1.0) -> void:
	if age < 0.0: return
	var pic := sheet("stamp_" + name);var k := clampf(age / 0.13, 0.0, 1.0);var z := lerpf(2.3, 1.0, k * k) * (1.0 + 0.07 * sin(clampf((age - 0.13) / 0.16, 0.0, 1.0) * PI));var s := pic.get_size() / 4.0 * size * z
	m.ui_commands.append(["spin", pic, p.round(), lean, s, Color(1, 1, 1, clampf(k * 1.6, 0.0, 1.0))])
## 새 것 띠
func ribbon(m, p: Vector2, phase := 0.0) -> void:
	var pic := sheet("stamp_new");var s := pic.get_size() / 4.0;m._ui_texture_rect(pic, Rect2((p + Vector2(0, roundf(sin(m.ui_clock * 3.2 + phase)))).round(), s))
func dot(m, p: Vector2, n: int = 0) -> void:
	var txt := "" if n <= 0 else ("99+" if n > 99 else str(n));var w: float = 9.0 if n <= 0 else maxf(12.0, m._text_w(txt, 8) + 6.0);var hop := roundf(maxf(0.0, sin(m.ui_clock * 2.6)) * 1.4);var r := Rect2(p - Vector2(w * 0.5, 5.0 + hop), Vector2(w, 11 if n > 0 else 9))
	_pill(m, r.grow(1), Color("4a1410"));_pill(m, r, Color("d8402f"));m._ui_rect(Rect2(r.position + Vector2(2, 1), Vector2(r.size.x - 4, 1)), Color("ff9a80"))
	if txt != "": m._text(txt, Vector2(r.get_center().x, r.end.y - 2), 8, Color.WHITE, true, w)

# ── 풍경
func _scene(v, m, h: float, dt: float) -> void:
	var y0 := top(m);var wide: float = m.VW + 2.0 * m.ox;var x0: float = -m.ox;var cut := maxf(0.0, m.ox - 65.0);var w := wide - cut * 2.0;var at := x0 + cut;var src_x := 200.0 - 135.0 + at;var bh := band + 10.0;var fy := panel.end.y - 14.0
	m._ui_rect(Rect2(x0 - 1.0, y0, wide + 2.0, h - y0), SHADE[shop])
	if shop == "dex": _frame_view(m)
	elif shop == "set": _sea(m)
	m._ui_texture_rect_region(sheet("wall_" + shop), Rect2(at, y0, w, bh), Rect2(src_x, 150.0 - band - 10.0, w, bh));_wings(m, "wall_" + shop, at, w, y0, bh, Rect2(src_x, 150.0 - band - 10.0, w, bh))
	m._ui_rect(Rect2(x0, panel.position.y + 10.0, wide, 2), Color(0, 0, 0, 0.35))
	m._ui_texture_rect_region(sheet("floor_" + shop), Rect2(at, fy, w, h - fy), Rect2(src_x, 0, w, minf(h - fy, 190.0)));_wings(m, "floor_" + shop, at, w, fy, h - fy, Rect2(src_x, 0, w, minf(h - fy, 190.0)))
	if shop not in ["bag", "pass", "cash", "brew", "expo"]: _cat(m, h)
	if not roomy(): return
	if shop not in ["quest", "set", "pass", "brew", "expo"]: _lamps(m, y0)
	if shop == "set": _bridge(m, dt)
	_life(m, dt)
	match shop:
		"mail": _gull(m)
		"guide": _librarian(m)
		"bag": _pack(m)
		"quest": _keeper(v, m)
		"pass": _cargo(v, m)
		"cash": _counter(m)
		"brew": _cauldron(m)
		"expo": _gate(m)
## 창자리에 물건을 올린다. 그림의 아래가 판 뒤로 숨는다
func _behind(m, pic: Texture2D, r: Rect2, src: Rect2, tint := Color.WHITE) -> void:
	var tall := minf(r.size.y, ground() - r.position.y + 1.0);if tall <= 0.0: return
	m._ui_texture_rect_region(pic, Rect2(r.position.round(), Vector2(r.size.x, tall)), Rect2(src.position, Vector2(src.size.x, src.size.y * tall / r.size.y)), tint)

# ── 도감: 액자 속 낚시터
func show_view(m, pic: Texture2D, side: float) -> void:
	if pic == view: return
	view_old = view;view = pic;view_t = m.ui_clock if view_old != null else -10.0;view_side = side
func _frame_view(m) -> void:
	if view == null: return
	var p := spot(88.0, 40.0);var size := Vector2(224, 80);var hid := maxf(0.0, top(m) - p.y);if hid >= size.y: return
	var k := _soft(clampf((m.ui_clock - view_t) / 0.36, 0.0, 1.0));var go := roundf(size.x * k) if view_old != null else size.x
	for i in 2:      # 옛 풍경이 밀려나고 새 풍경이 들어온다
		var pic: Texture2D = view_old if i == 0 else view;if pic == null or (i == 0 and k >= 1.0): continue
		var x := (-go if i == 0 else size.x - go) * view_side;var a := maxf(0.0, x);var b := minf(size.x, x + size.x);if b <= a: continue
		var z := pic.get_size() / size;m._ui_texture_rect_region(pic, Rect2(p + Vector2(a, hid), Vector2(b - a, size.y - hid)), Rect2(Vector2(a - x, hid) * z, Vector2(b - a, size.y - hid) * z))
	m._ui_rect(Rect2(p + Vector2(0, hid), Vector2(size.x, 3)), Color(0, 0, 0, 0.35))

# ── 설정: 둥근 창 밖 바다, 계기 바늘, 톱니
func _sea(m) -> void:
	if not tex.has("backdrop"): tex["backdrop"] = load("res://art/town/backdrop.png")
	var pic: Texture2D = tex["backdrop"];var t: float = m.ui_clock;var bob := roundf(sin(t * 1.1) * 3.0)
	for c in [18.0, 104.0, 296.0, 382.0]:
		var p := spot(c - 24.0, 42.0);var hid := maxf(0.0, top(m) - p.y);if hid >= 48.0 or p.x > m.VW + m.ox or p.x < -m.ox - 48.0: continue
		var sx := fposmod(t * 5.0 + c * 0.8, pic.get_width() - 52.0);m._ui_texture_rect_region(pic, Rect2(p + Vector2(0, hid), Vector2(48, 48.0 - hid)), Rect2(sx, 148.0 + bob + hid, 48, 48.0 - hid))
		for i in 3: var q := p + Vector2(fposmod(i * 19.0 - t * 9.0, 44.0), 34.0 + i * 4.0 - bob * 0.5);if q.y > top(m): m._ui_rect(Rect2(q.round(), Vector2(6, 1)), Color(1, 1, 1, 0.42))
func _bridge(m, dt: float) -> void:
	turn_v = lerpf(turn_v, 0.0, minf(1.0, dt * 2.6));turn += (0.35 + turn_v) * dt
	var c := spot(200.0, 58.0);var f := int(fposmod(turn, 1.0) * 8.0) % 8;var s := 62.0;m._ui_texture_rect_region(sheet("gear"), Rect2((c - Vector2(s, s) * 0.5).round(), Vector2(s, s)), Rect2(f * 72, 0, 72, 72))
	for i in 2:
		var want := float(m.SET.sfx if i == 0 else m.SET.music);marks[i] = lerpf(marks[i], (want - needles[i]) * 90.0, minf(1.0, dt * 12.0)) * exp(-dt * 5.0);needles[i] += marks[i] * dt;needles[i] = lerpf(needles[i], want, minf(1.0, dt * 3.0))
		var o := spot([151.5, 247.5][i], 97.5);var an := PI * (1.11 - clampf(needles[i] + sin(m.ui_clock * 9.0 + i * 2.0) * 0.012, -0.03, 1.06) * 1.22);var d := Vector2(cos(an), -sin(an))
		for j in 8: m._ui_rect(Rect2((o + d * float(j)).round(), Vector2.ONE), Color("b8281e"))
		m._ui_rect(Rect2(o.round() - Vector2.ONE, Vector2(3, 3)), Color("2a160a"));m._ui_rect(Rect2(o.round() - Vector2.ONE, Vector2.ONE), Color("fbe6a0"))
func spin(v: float) -> void: turn_v = clampf(turn_v + v, -5.0, 5.0)

# ── 우편: 편지를 물고 와 말뚝에 앉는 갈매기
func _gull(m) -> void:
	var t: float = m.ui_clock - t0;var s := Vector2(40, 45);var foot := ground() + 7.0;var home := Vector2(26.0, foot - s.y * 1.0);var pic := sheet("gull");var frame := 0;var p := home;var joy: float = m.ui_clock - cheer_t
	if t < 0.75:      # 날아 들어온다
		var k := t / 0.75;frame = 12 - int(k * 8.99);p = home
		_behind(m, pic, Rect2(home, s), Rect2(520 - 40, 0, 40, 45))
		var fly := Vector2(roundf(lerpf(86.0, 0.0, _soft(k))), roundf(-34.0 * (1.0 - k)))
		if k < 0.86:
			var fr := sheet("gull_fly");var n := int(t * 16.0) % 8;var q := home + fly + Vector2(4, 4);m._ui_texture_rect_region(fr, Rect2(q.round(), Vector2(-30, 20)), Rect2(n * 30, 0, 30, 20));_letter(m, q + Vector2(-3, 11), 1.0)
			return
		frame = 5
	elif joy < 0.9: frame = [1, 4, 5, 6, 7, 8, 7, 6, 5, 4, 2, 0][clampi(int(joy / 0.9 * 12.0), 0, 11)];p.y -= roundf(3.0 * sin(clampf(joy / 0.9, 0.0, 1.0) * PI))
	else: frame = [0, 0, 1, 2, 2, 1, 0, 0, 3, 0][int(fposmod(m.ui_clock, 4.0) / 4.0 * 10.0) % 10]
	_behind(m, pic, Rect2(p, s), Rect2(frame * 40, 0, 40, 45));keeper_rect = Rect2(home, s);_bubble(m, Vector2(home.x + 40.0, maxf(top(m) + CLOTH_H + 6.0, home.y - 6.0)))
func _letter(m, p: Vector2, z: float) -> void:
	p = p.round();m._ui_rect(Rect2(p, Vector2(11, 8) * z), DARK);m._ui_rect(Rect2(p + Vector2.ONE, Vector2(9, 6) * z), Color("fff4d8"));m._ui_rect(Rect2(p + Vector2(5, 3), Vector2(2, 2)), Color("c8382f"))

# ── 가이드: 서재의 고양이
func _librarian(m, lift := 0.0) -> void:
	var t: float = m.ui_clock;var joy := t - cheer_t;var speaking := t > say_t and t - say_t < say.length() * 0.045
	var name := "cat_happy" if joy < 1.1 else ("cat_wow" if fposmod(t, 11.0) > 10.3 else "cat_idle");if not tex.has(name): tex[name] = load("res://art/tutorial/%s.png" % name)
	var up := _pop(clampf((t - t0 - 0.1) / 0.42, 0.0, 1.0));var breath := 1.0 if sin(t * 2.1) > 0.25 else 0.0;if speaking: breath = 1.0 if fposmod(t, 0.22) < 0.11 else 0.0
	var foot := ground() + 5.0 - lift;var p := Vector2(16, foot - 48.0 * up + breath - (absf(sin(joy * 11.0)) * 6.0 * clampf(1.0 - joy / 0.85, 0.0, 1.0) if joy < 0.85 else 0.0));_behind(m, tex[name], Rect2(p, Vector2(48, 48)), Rect2(0, 0, 48, 48))
	keeper_rect = Rect2(16, foot - 48.0, 48, 48);_bubble(m, Vector2(68, maxf(top(m) + CLOTH_H + 6.0, foot - 50.0)))

# ── 가방: 들썩이는 배낭과 옆에 앉은 고양이
func _pack(m) -> void:
	var t: float = m.ui_clock;var up := _pop(clampf((t - t0 - 0.06) / 0.40, 0.0, 1.0));var joy := t - cheer_t;var pic := sheet("pack");var s := pic.get_size();var foot := ground() + 6.0;var sq := 1.0 + 0.10 * sin(clampf((t - t0 - 0.34) / 0.24, 0.0, 1.0) * PI) + (0.09 * absf(sin(joy * 12.0)) * exp(-joy * 4.0) if joy < 1.2 else 0.0) + 0.012 * sin(t * 2.0)
	var w := roundf(s.x * (2.0 - sq));var tall := roundf(s.y * sq);var p := Vector2(20.0 + (s.x - w) * 0.5, foot - tall * up);m._ui_rect(Rect2(p.x + 2, ground() - 2, w - 4, 3), Color(0, 0, 0, 0.28));_behind(m, pic, Rect2(p, Vector2(w, tall)), Rect2(Vector2.ZERO, s))
	keeper_rect = Rect2(20, foot - s.y, s.x, s.y);var hop: float = t - cat_t;var frame := int(fposmod(t, 3.6) / 3.6 * 16.0) % 16
	if hop < 1.1: frame = 28 + clampi(int(hop / 1.1 * 12.0), 0, 11)
	elif fposmod(t, 9.0) > 8.0: frame = 16 + clampi(int((fposmod(t, 9.0) - 8.0) * 12.0), 0, 11)
	cat_rect = Rect2(92, ground() - 45.0, 48, 48);m._ui_rect(Rect2(103, ground() - 1.0, 28, 3), Color(0, 0, 0, 0.26));_behind(m, sheet("cat"), cat_rect, Rect2(frame % 8 * 64, frame / 8 * 64, 64, 64))

# ── 만선 패스: 칸을 채울수록 짐이 쌓이는 배와 뱃머리의 고양이
func _cargo(v, m) -> void:
	var t: float = m.ui_clock;var k: int = clampi(m.season.level() / 10, 0, 5);var foot := ground()
	for i in 10:      # 노을빛 물비늘
		var p := spot(66.0 + fposmod(i * 47.0 + t * (3.0 + i % 3), 268.0), 102.0 + (i * 11) % 34);m._ui_rect(Rect2(p.round(), Vector2(5 + i % 4, 1)), Color(1.0, 0.93, 0.76, 0.20 + 0.34 * (0.5 + 0.5 * sin(t * 2.0 + i * 1.9))))
	var joy := maxf(0.0, t - cheer_t);var way := roundf(60.0 * (1.0 - _soft(clampf((t - t0) / 1.6, 0.0, 1.0))));var b := Vector2(38.0 + way, foot - 116.0 + roundf(sin(t * 1.3) * 1.6 + 3.0 * maxf(0.0, sin(joy * 10.0)) * exp(-joy * 3.0)));var hid := maxf(0.0, top(m) + 4.0 - b.y)
	m._ui_texture_rect_region(sheet("boat_pass"), Rect2(b + Vector2(0, hid), Vector2(222, 112.0 - hid)), Rect2(222 * k, hid, 222, 112.0 - hid));m._ui_rect(Rect2(b.x + 8, foot - 8.0, 206, 2), Color(1.0, 0.93, 0.80, 0.34 + 0.15 * sin(t * 2.6)))
	var hop: float = t - maxf(cheer_t, cat_t);var frame := int(fposmod(t, 3.6) / 3.6 * 16.0) % 16
	if hop < 1.1: frame = 28 + clampi(int(hop / 1.1 * 12.0), 0, 11)
	elif fposmod(t, 9.0) > 8.0: frame = 16 + clampi(int((fposmod(t, 9.0) - 8.0) * 12.0), 0, 11)
	cat_rect = Rect2(b + Vector2(176, 61), Vector2(32, 32));m._ui_texture_rect_region(sheet("cat"), Rect2(cat_rect.position, Vector2(-32, 32)), Rect2(frame % 8 * 64, frame / 8 * 64, 64, 64))
	var q := sheet("floor_pass");m._ui_texture_rect_region(q, Rect2(-m.ox, foot - 7.0, 270.0 + 2.0 * m.ox, 18), Rect2(maxf(0.0, 65.0 - m.ox), 28, minf(400.0, 270.0 + 2.0 * m.ox), 18));m._ui_rect(Rect2(-m.ox, foot - 8.0, 270.0 + 2.0 * m.ox, 1), Color("3b1f10"));_keeper(v, m)
# ── 캐시 상점: 계산대 뒤의 고양이
func _counter(m) -> void:
	_librarian(m, 15.0);var foot := ground();var r := Rect2(-m.ox, foot - 13.0, 92.0 + m.ox, 16);m._ui_rect(r, Color("140a20"));m._ui_rect(Rect2(r.position + Vector2(0, 1), Vector2(r.size.x - 1, 4)), Color("a3653a"));m._ui_rect(Rect2(r.position + Vector2(0, 1), Vector2(r.size.x - 1, 1)), Color("e8b070"));m._ui_rect(Rect2(r.position + Vector2(0, 5), Vector2(r.size.x - 1, 11)), Color("6f3f20"))
	for i in int(r.size.x / 18.0) + 1: m._ui_rect(Rect2(r.position.x + i * 18.0, r.position.y + 6, 1, 10), Color("3b1f10"))
	m._ui_texture_rect(sheet("badge_cash"), Rect2(68, foot - 30.0, 20, 20))

# ── 연성소: 끓는 가마솥과 도는 문양. 탐험 관문: 소용돌이치는 문과 횃불. 데리고 있는 병사들이 앞에 나와 있다
func _troop(m, list: Array, x: float, gap: float) -> void:
	var e = m.expedition;var t: float = m.ui_clock;var joy := t - cheer_t
	for i in list.size():
		var u: Dictionary = list[i];var up := _pop(clampf((t - t0 - 0.10 - i * 0.08) / 0.40, 0.0, 1.0));var hop := absf(sin(joy * 9.0 + i)) * 7.0 * clampf(1.0 - joy / 0.9, 0.0, 1.0) if joy < 0.9 else 0.0;var foot := ground() + 1.0 - hop + 46.0 * (1.0 - up)
		m._ui_rect(Rect2(x + i * gap + 10.0, ground() - 2.0, 24, 3), Color(0, 0, 0, 0.35));preload("res://addons/expedition/quarters.gd").stand(e, m, int(u.id), e.look(u), Vector2(x + i * gap + 22.0, foot), 38.0, true, Color(1, 1, 1, clampf(up * 1.6, 0.0, 1.0)))
func _cauldron(m) -> void:
	var t: float = m.ui_clock;var glow := sheet("glow");var boil := 1.0 + 0.9 * clampf(1.0 - (t - cheer_t) / 1.2, 0.0, 1.0)
	for q in [[182.0, 96.0, Color("4ab4ff")], [218.0, 96.0, Color("b06cff")]]: var c := spot(q[0], q[1]);var s := 62.0 * boil * (1.0 + 0.06 * sin(t * 3.0 + q[0]));_soft_glow(m, glow, c, s, Color(q[2], 0.34 + 0.08 * sin(t * 4.0 + q[0])))
	for i in 24:      # 벽 문양을 따라 도는 빛
		var a := TAU * i / 24.0 + t * (0.22 if i % 2 else -0.16);var p := spot(200.0 + cos(a) * (37.0 if i % 2 else 24.0), 58.0 + sin(a) * (34.0 if i % 2 else 22.0));if p.y > top(m) + 4.0: m._ui_rect(Rect2(p.round(), Vector2(1, 1) if i % 3 else Vector2(2, 2)), Color(0.80, 0.74, 1.0, 0.35 + 0.45 * absf(sin(t * 1.7 + i))))
	for i in 18:      # 솥에서 피어오르는 거품과 불티
		var k := fposmod(t * (0.35 + 0.05 * (i % 5)) * boil + i * 0.377, 1.0);var side := 1.0 if i % 2 else -1.0;var p := spot(200.0 + side * (6.0 + (i * 7) % 22) + sin(t * 2.0 + i) * 4.0 * k, 104.0 - 66.0 * k);if p.y > top(m) + 6.0: m._ui_rect(Rect2(p.round(), Vector2.ONE * (2.0 if i % 3 == 0 else 1.0)), Color(Color("8fd4ff") if side < 0.0 else Color("d0a0ff"), sin(k * PI) * 0.95))
	_troop(m, m.expedition.data.soldiers.slice(-2), 8.0, 38.0)
func _gate(m) -> void:
	var t: float = m.ui_clock;var glow := sheet("glow");var c := spot(204.0, 88.0);_soft_glow(m, glow, c, 104.0 * (1.0 + 0.05 * sin(t * 2.0)), Color(0.35, 1.0, 0.86, 0.26 + 0.07 * sin(t * 2.6)))
	for i in 40:      # 문 안으로 빨려 드는 소용돌이
		var k := fposmod(t * (0.26 + 0.03 * (i % 4)) + i * 0.618, 1.0);var a := i * 2.4 + 5.0 * k;var p := c + Vector2(cos(a) * 17.0, sin(a) * 29.0) * (1.0 - k);if p.y > top(m) + 4.0: m._ui_rect(Rect2(p.round(), Vector2.ONE * (2.0 if i % 4 == 0 else 1.0)), Color(0.86, 1.0, 0.96, sin(k * PI) * 0.9))
	var f := spot(100.0, 71.0)      # 횃불
	if f.y > top(m) + 14.0:
		_soft_glow(m, glow, f - Vector2(0, 6), 70.0 + 5.0 * sin(t * 11.0), Color(1.0, 0.66, 0.28, 0.36 + 0.06 * sin(t * 13.0)))
		for layer in 3:
			for j in 11 - layer * 3: var w := (5.0 - layer * 1.4) * (1.0 - j / (11.0 - layer * 3.0)) + 0.6;var x := sin(t * 9.0 + j * 0.8) * j * 0.22;m._ui_rect(Rect2(roundf(f.x + x - w), f.y - j - 1.0, roundf(w * 2.0), 1), [Color("ff6a1e"), Color("ffb23a"), Color("fff2b0")][layer])
	_troop(m, m.expedition.data.team.map(func(u): return m.expedition.data.unit(int(u))).filter(func(u): return not u.is_empty()), 2.0, 34.0)
func _soft_glow(m, pic: Texture2D, c: Vector2, s: float, ink: Color) -> void:
	var r := Rect2((c - Vector2(s, s) * 0.5).round(), Vector2(s, s).round());var hid := maxf(0.0, top(m) - r.position.y);var low := minf(r.end.y, ground());if low - r.position.y - hid <= 0.0: return
	var z := pic.get_height() / r.size.y;m._ui_texture_rect_region(pic, Rect2(r.position.x, r.position.y + hid, r.size.x, low - r.position.y - hid), Rect2(0, hid * z, pic.get_width(), (low - r.position.y - hid) * z), ink)

# ── 떠다니는 것
func _life(m, dt: float) -> void:
	if shop in ["set", "brew", "expo"]: return
	if shop != "dex": super._life(m, dt);return
	var p := spot(88.0, 40.0);var kind: int = m.personal_dex.region if m.personal_dex != null else 0;var t: float = m.ui_clock      # 액자 속 낚시터마다 다른 움직임
	for i in 9:
		var a := fposmod(i * 0.618, 1.0);var b := fposmod(i * 0.377 + 0.2, 1.0);var q := Vector2.ZERO;var ink := Color.WHITE;var s := Vector2.ONE
		match kind:
			0: q = Vector2(fposmod(a * 224.0 + sin(t * 0.7 + i) * 9.0, 224.0), 26.0 + b * 40.0 + sin(t * 1.3 + i * 2.0) * 4.0);ink = Color(1.0, 0.95, 0.55, 0.35 + 0.55 * maxf(0.0, sin(t * 2.0 + i * 1.7)))
			1: q = Vector2(106.0 + a * 34.0, fposmod(b * 60.0 + t * (26.0 + i * 3.0), 62.0) + 4.0);ink = Color(0.9, 1.0, 1.0, 0.7);s = Vector2(1, 3)
			2: q = Vector2(fposmod(a * 224.0 - t * 6.0, 224.0), 20.0 + b * 56.0);ink = Color(1, 1, 1, 0.2 + 0.7 * maxf(0.0, sin(t * 2.4 + i * 2.1)));s = Vector2(3, 1)
			3: q = Vector2(fposmod(a * 224.0 + sin(t + i) * 6.0, 224.0), 74.0 - fposmod(b * 60.0 + t * (9.0 + i), 64.0));ink = Color(1.0, 0.45, 0.25, 0.75);s = Vector2.ONE * (2.0 if i % 3 == 0 else 1.0)
			4: q = Vector2(a * 224.0 + sin(t * 2.0 + i) * 2.0, 76.0 - fposmod(b * 70.0 + t * (10.0 + i % 4 * 3.0), 72.0));ink = Color(0.7, 1.0, 0.95, 0.65);s = Vector2.ONE * (2.0 if i % 2 == 0 else 1.0)
			_: q = Vector2(a * 224.0, 6.0 + b * 66.0);ink = Color(1, 1, 1, 0.15 + 0.8 * pow(maxf(0.0, sin(t * 1.6 + i * 2.3)), 3.0))
		q = (p + q).round();if q.y > top(m) + 4.0 and q.y < p.y + 78.0: m._ui_rect(Rect2(q, s), ink)
func _lamps(m, y0: float) -> void:
	if shop != "dex": super._lamps(m, y0);return
	var lamp := sheet("lamp");var glow := sheet("glow");var t: float = m.ui_clock
	for i in 2:
		var c := Vector2([4.0, 266.0][i], y0 + CLOTH_H + 26.0);m._ui_texture_rect(glow, Rect2((c + Vector2(-44, -38)).round(), Vector2(88, 88)), false, Color(GLOW[shop], 0.30 + 0.04 * sin(t * 7.0 + i * 3.0)));m._ui_texture(lamp, (c - lamp.get_size() * 0.5).round())

## 무대를 누르면 그곳의 친구가 답한다. 참이면 누른 것이 쓰였다
func press(m, pos: Vector2) -> bool:
	if shop == "set" and pos.y < panel.position.y and pos.y > top(m): spin(2.4);m.play("ui", -10.0);return true
	return super.press(m, pos)
