extends RefCounted
# 펫 오두막의 진주밭(2.40): 펫마다 제 조개 앞에 서서 캐고, 나온 진주를 이고 가 상자에 넣는다.
# 여기는 보이는 것만 다룬다. 진주가 쌓이는 계산은 오두막(pet_hut_ui.gd)이 한다. 그림은 automation/pet_art/*.py가 만든다.
const DIR := "res://art/pet_hut/mine/"
const SIZE := Vector2(238, 178)
const CHEST := Vector2(119, 126)
const MOUTH := Vector2(119, 108)      # 진주가 떨어지는 상자 안쪽
## 조개 자리, 펫이 보는 쪽, 진주를 던지는 자리
const SPOT := [[Vector2(28, 143), -1, Vector2(80, 134)], [Vector2(210, 143), 1, Vector2(158, 134)], [Vector2(149, 173), 1, Vector2(104, 151)]]
## 캐는 동작에서 조개에 닿는 장면과, 닿는 자리(몸 가운데에서 앞으로 몇 칸)
const DIG := {"d_chick": [3, 10], "d_frog": [4, 14], "d_mouse": [3, 10], "c_mushroom": [4, 12], "c_puffbird": [3, 10], "c_slime": [3, 12], "b_hamster": [2, 9], "b_hedgehog": [3, 10], "b_sparrow": [3, 12], "a_fennec": [3, 13], "a_otter": [4, 9], "a_owl": [5, -9], "s_fairy": [4, 10], "s_tome": [5, 14], "s_wisp": [5, 13], "ss_golem": [4, 14], "ss_knight": [4, 15], "ss_storm": [4, 17], "sss_apostle": [3, 15], "sss_demon": [5, 15], "sss_lunar": [4, 14], "sss_seraph": [4, 15]}
const BLOWS := 3              # 조개를 여는 데 두드리는 횟수
const FPS := 9.0
const KELP := [[0, Vector2(4, 107)], [1, Vector2(13, 105)], [0, Vector2(232, 107)], [1, Vector2(223, 105)], [2, Vector2(60, 104)], [2, Vector2(177, 104)]]
const KELP_FRONT := [[3, Vector2(14, 181)], [3, Vector2(233, 176)]]
var pets: Array = []
var clams: Array = []
var flying: Array = []       # 상자로 날아가는 진주
var leaving: Array = []      # 받을 때 날아가는 진주
var fx: Array = []
var bubbles: Array = []
var clock := 0.0
var bump := 0.0              # 상자가 들썩이는 힘
var count_pop := -10.0       # 보유 진주 숫자가 통통 튀는 때
var next_bubble := 0.0
var rng := RandomNumberGenerator.new()
static var tex := {}
static func art(n: String) -> Texture2D:
	if not tex.has(n): tex[n] = load(DIR + n + ".png")
	return tex[n]

func reset(hut) -> void:
	pets = [];clams = [];flying = []
	for i in 3:
		var k: String = hut.equipped[i] if i < hut.equipped.size() else ""
		clams.append({"g": hut.grade_of(k) if k != "" else -1, "open": 0.0, "aim": 0.0, "shake": 0.0, "pearl": k != "", "hold": 0.0})
		if k == "": continue
		var p := {"k": k, "i": i, "st": "dig", "t": -0.35 * i, "n": i % BLOWS, "face": 1, "pos": Vector2.ZERO, "to": Vector2.ZERO, "hit": false, "carry": false, "tall": _tall(hut, k)}
		p.pos = _stand(p);p.face = _side(p);pets.append(p)
func _tall(hut, k: String) -> float:
	var t: Texture2D = hut._strip(k, "move");var h := t.get_height();return float(h - hut._plan_used(k, t, h).position.y)
## 조개를 칠 때 서는 자리
func _stand(p: Dictionary) -> Vector2:
	var s: Array = SPOT[p.i];return s[0] + Vector2(-float(s[1]) * (absf(DIG[p.k][1]) + 9.0), 1)
## 그림을 뒤집을지: 부엉이는 뒤쪽 발로 캔다
func _side(p: Dictionary) -> int: return int(SPOT[p.i][1]) * (1 if DIG[p.k][1] >= 0 else -1)
func _hover(p: Dictionary) -> float: return (6.0 + sin(clock * 3.0 + p.i * 2.0) * 2.0) if p.k in PetHutUI.FLYERS else 0.0
func _head(p: Dictionary) -> Vector2: return p.pos - Vector2(0, p.tall + _hover(p) + 3.0)
func big(k: String) -> int: return 1 if PetHutUI.grade_of(k) >= 3 else 0

func step(dt: float) -> void:
	clock += dt;bump = maxf(0.0, bump - dt * 3.2)
	for p in pets: _live(p, dt)
	for c in clams:
		c.shake = maxf(0.0, c.shake - dt)
		if c.hold > 0.0:
			c.hold -= dt
			if c.hold <= 0.0: c.aim = 0.0
		c.open = move_toward(c.open, c.aim, dt * (14.0 if c.aim > c.open else 7.0))
		if c.open <= 0.0 and c.g >= 0: c.pearl = true      # 닫히면 새 진주를 품는다
	for q in flying:
		q.t += dt
		if q.t >= 0.5: bump = 1.0;_fx("hit", MOUTH + Vector2(0, -3), 0.045)
	flying = flying.filter(func(q): return q.t < 0.5)
	for q in leaving:
		q.t += dt
		if q.t >= q.life: count_pop = clock
	leaving = leaving.filter(func(q): return q.t < q.life)
	for f in fx: f.t += dt
	fx = fx.filter(func(f): return f.t < f.n * f.d)
	next_bubble -= dt
	if next_bubble <= 0.0:
		next_bubble = rng.randf_range(0.25, 0.8);var from: Vector2 = [Vector2(18, 70), Vector2(47, 84), Vector2(119, 96), Vector2(187, 100), Vector2(216, 80), Vector2(34, 80)][rng.randi() % 6];_bubble(from, rng.randi() % 3)
	for b in bubbles: b.p += Vector2(sin(b.p.y * 0.12 + b.s) * 6.0, -b.v) * dt
	bubbles = bubbles.filter(func(b): return b.p.y > 6.0)
func _bubble(at: Vector2, size: int) -> void:
	if bubbles.size() < 34: bubbles.append({"p": at, "k": size, "v": 15.0 + size * 5.0 + rng.randf() * 8.0, "s": rng.randf() * TAU})
func _fx(name: String, at: Vector2, d: float, flip := false) -> void:
	fx.append({"k": name, "p": at, "t": 0.0, "d": d, "n": {"hit": 4, "poof": 5, "shine": 8}[name], "flip": flip})

func _walk(p: Dictionary, to: Vector2, dt: float) -> bool:
	var d: Vector2 = to - p.pos
	if d.length() < 1.0: p.pos = to;return true
	if absf(d.x) > 1.0: p.face = 1 if d.x > 0 else -1
	p.pos += d.normalized() * minf(d.length(), (36.0 if p.k in PetHutUI.FLYERS else 30.0) * dt);return false
func _live(p: Dictionary, dt: float) -> void:
	var c: Dictionary = clams[p.i];var spot: Array = SPOT[p.i];p.t += dt
	match p.st:
		"go":
			if _walk(p, _stand(p), dt) and c.open <= 0.0: p.st = "dig";p.t = -0.25;p.n = 0;p.hit = false;p.face = _side(p)
		"dig":
			var last: bool = p.n >= BLOWS - 1
			if not p.hit and p.t * FPS >= float(DIG[p.k][0]):
				p.hit = true;c.shake = 0.28;var lip: Vector2 = spot[0] + Vector2(-float(spot[1]) * 10.0, -12.0)
				_fx("hit", lip, 0.05);_fx("poof", spot[0] + Vector2(-float(spot[1]) * 13.0, -4.0), 0.07);c.aim = [1.0, 2.0, 4.0][p.n];c.hold = 0.0
				if last:
					_fx("shine", spot[0] + Vector2(0, -20), 0.07)
					for i in 4: _bubble(spot[0] + Vector2(rng.randf_range(-12, 12), -20), i % 3)
			if p.t * FPS >= (9.0 if last else 7.0):
				if last: p.st = "take";p.t = 0.0
				else: p.t = -0.12;p.n += 1;p.hit = false
		"take":      # 진주가 튀어 올라 머리 위로
			c.pearl = false
			if p.t >= 0.55: p.st = "carry";p.t = 0.0;p.carry = true;c.hold = 0.35
		"carry":
			if _walk(p, spot[2], dt): p.st = "toss";p.t = 0.0;p.face = 1 if MOUTH.x > p.pos.x else -1
		"toss":
			if p.carry and p.t >= 0.22: p.carry = false;flying.append({"p": _head(p), "t": 0.0, "big": big(p.k)})
			if p.t >= 0.7: p.st = "go";p.t = 0.0
## 진주를 받으면 상자에서 진주가 쏟아져 보유 칸으로 날아간다
func collect(n: int, to: Vector2) -> void:
	bump = 1.6
	for i in mini(14, maxi(3, n)): leaving.append({"a": MOUTH + Vector2(rng.randf_range(-16, 16), rng.randf_range(-6, 2)), "b": to, "t": -0.035 * i, "life": 0.62, "side": rng.randf_range(-34, 34), "big": i % 2})

# ── 그리기. h=오두막 창, o=풍경의 왼쪽 위, fill=상자가 찬 정도(0~1)
func draw(h, o: Vector2, fill: float) -> void:
	h.draw_texture(art("bg"), o);var t := clock
	var sheet: Texture2D = load("res://art/bg/spots/fx_caustic.png") if not tex.has("caustic") else tex.caustic;tex["caustic"] = sheet      # 모래에 어른거리는 물빛
	var f := int(t * 5.0) % 8
	for i in 4: _cut(h, sheet, Rect2(o + Vector2(i * 64 - int(t * 3.0) % 64, 108), Vector2(64, 64)), Rect2(f * 64, 0, 64, 64), Rect2(o + Vector2(0, 108), Vector2(238, 70)), Color(1, 1, 0.9, 0.13))
	for i in 7: _fish(h, o, i, t)
	var glow := preload("res://addons/reservoir/shop_stage.gd").sheet("glow")
	for i in 2: h.draw_texture_rect(glow, Rect2(o + [Vector2(69, 49), Vector2(129, 49)][i], Vector2(40, 40)), false, Color(1, 0.80, 0.42, 0.30 + 0.06 * sin(t * 6.0 + i * 2.0) + 0.04 * sin(t * 13.0 + i)))
	for k in KELP: _sway(h, o, k, t, 3.0)
	var order: Array = [[CHEST.y, "chest", 0]]
	for i in clams.size(): order.append([SPOT[i][0].y, "clam", i])
	for i in pets.size(): order.append([pets[i].pos.y, "pet", i])
	order.sort_custom(func(a, b): return a[0] < b[0])
	for q in order:
		match q[1]:
			"chest": _chest(h, o, fill)
			"clam": _clam(h, o, q[2])
			"pet": _pet(h, o, pets[q[2]])
	for q in flying: var k: float = q.t / 0.5;_pearl(h, o + q.p.lerp(MOUTH, k) - Vector2(0, sin(k * PI) * 26.0), q.big)
	for e in fx: _show(h, o, e)
	h.draw_texture(art("front"), o)
	for k in KELP_FRONT: _sway(h, o, k, t, 4.0)
	for b in bubbles: h.draw_texture_rect_region(art("fx_bubble"), Rect2((o + b.p - Vector2(4, 4)).round(), Vector2(9, 9)), Rect2(b.k * 9, 0, 9, 9), Color(1, 1, 1, clampf((b.p.y - 6.0) / 14.0, 0.0, 1.0)))
func draw_over(h, o: Vector2) -> void:      # 받을 때 날아가는 진주는 맨 위에
	for q in leaving:
		if q.t < 0.0: continue
		var k: float = q.t / q.life;var e := k * k * (3.0 - 2.0 * k);_pearl(h, o + q.a.lerp(q.b, e) + Vector2(q.side * sin(k * PI), -sin(k * PI) * 20.0), q.big)
## 정해진 칸(box) 밖은 잘라 그린다
static func _cut(h, t: Texture2D, d: Rect2, s: Rect2, box: Rect2, c := Color.WHITE) -> void:
	var q := d.intersection(box);if q.size.x > 0.0 and q.size.y > 0.0: h.draw_texture_rect_region(t, q, Rect2(s.position + (q.position - d.position) * s.size / d.size, q.size * s.size / d.size), c)
func _fish(h, o: Vector2, i: int, t: float) -> void:
	if not tex.has("minnow"): tex["minnow"] = load("res://art/bg/spots/fx_minnow.png")
	var school := i < 4;var lap := 330.0;var v := 13.0 if school else 7.0 + i * 1.6;var x := fposmod(t * v + (i * 13.0 if school else i * 87.0), lap) - 40.0;var y: float = ([46.0, 40.0, 52.0, 45.0][i] if school else 22.0 + (i * 31) % 50) + sin(t * 1.3 + i * 1.7) * 3.0;var left := i % 2 == 1 and not school
	if left: x = SIZE.x - x
	var d := Rect2((o + Vector2(x, y)).round(), Vector2(14, 10)).intersection(Rect2(o, SIZE))
	if d.size.x < 14.0: return
	var s := Rect2((int(t * 9.0 + i) % 4 + (0 if school else (i % 3) * 4)) * 14, 0, 14, 10)
	if not left: d.size.x = -14.0      # 그림은 왼쪽을 본다(너비가 음수면 제자리에서 뒤집힌다)
	h.draw_texture_rect_region(tex.minnow, d, s, Color(0.80, 0.96, 1.0, 0.85))
func _sway(h, o: Vector2, k: Array, t: float, amp: float) -> void:
	var pic := art("kelp");var n := 24
	for i in n:
		var y := i * 3;var up := 1.0 - float(i) / n;var dx := roundf(sin(t * 1.3 + up * 2.6 + k[1].x) * amp * up)
		_cut(h, pic, Rect2(o + k[1] + Vector2(-14 + dx, -72 + y), Vector2(28, 3)), Rect2(int(k[0]) * 28, y, 28, 3), Rect2(o, SIZE))
func _shadow(h, p: Vector2, w: float) -> void:
	var c := Color(0.16, 0.10, 0.10, 0.30);h.draw_rect(Rect2(p.x - w * 0.5 + 2, p.y - 2, w - 4, 1), c);h.draw_rect(Rect2(p.x - w * 0.5, p.y - 1, w, 2), c);h.draw_rect(Rect2(p.x - w * 0.5 + 2, p.y + 1, w - 4, 1), c)
func _chest(h, o: Vector2, fill: float) -> void:
	var f := 0 if fill <= 0.0 else (5 if fill >= 0.97 else 1 + mini(3, int(fill * 4.0)));var k := sin(bump * PI * 2.0) * 0.06 * minf(1.0, bump);var s := Vector2(62.0 * (1.0 + k), 56.0 * (1.0 - k));var base := (o + CHEST).round()
	_shadow(h, base + Vector2(0, 1), 54);h.draw_texture_rect_region(art("chest"), Rect2((base + Vector2(-s.x * 0.5, -s.y * 49.0 / 56.0)).round(), s.round()), Rect2(f * 62, 0, 62, 56))
	if fill >= 0.97 or fill > 0.0:      # 진주가 이따금 반짝인다
		for i in (1 if fill < 0.5 else 2):
			var u := fposmod(clock * 0.7 + i * 0.53, 1.0);if u < 0.28: h.draw_texture_rect_region(art("fx_hit"), Rect2((base + Vector2([-14.0, 12.0, 2.0, -5.0, 17.0][int(clock * 0.7 + i * 0.53 + i * 2) % 5] - 9.0, -29.0 - f * 2.2 - 9.0)).round(), Vector2(19, 19)), Rect2(int(u / 0.07) * 19, 0, 19, 19))
func _clam(h, o: Vector2, i: int) -> void:
	var c: Dictionary = clams[i];var at: Vector2 = o + SPOT[i][0];var f := clampi(int(roundf(c.open)), 0, 4);var dx := roundf(sin(c.shake * 70.0) * 1.6 * minf(1.0, c.shake * 6.0));var breath := 1 if c.g >= 0 and c.shake <= 0.0 and c.open <= 0.0 and fposmod(clock * 0.45 + i * 0.37, 1.0) < 0.10 else 0
	_shadow(h, at + Vector2(0, 1), 36);h.draw_texture_rect_region(art("clam_%d" % maxi(0, c.g)), Rect2((at + Vector2(-22 + dx, -39)).round(), Vector2(44, 42)), Rect2(maxi(f, breath) * 44, 0, 44, 42), Color.WHITE if c.g >= 0 else Color(0.80, 0.86, 0.92))
	if c.pearl and f >= 2: _pearl(h, at + Vector2(dx, -19), 0 if c.g < 3 else 1)
func _pearl(h, at: Vector2, size: int) -> void: h.draw_texture_rect_region(art("pearl"), Rect2((at - Vector2(6, 6)).round(), Vector2(13, 13)), Rect2(size * 13, 0, 13, 13))
func _pet(h, o: Vector2, p: Dictionary) -> void:
	var digging: bool = p.st == "dig" and p.t >= 0.0;var walking: bool = p.st in ["go", "carry"];var kind := "dig" if digging else "move";var strip: Texture2D = h._strip(p.k, kind);var s := strip.get_height()
	var fr := clampi(int(p.t * FPS), 0, 8) if digging else (int(clock * 9.0) % 9 if walking else 0);var lift := _hover(p);var joy := absf(sin(p.t * 9.0)) * 4.0 if p.st == "take" else (2.0 if p.st == "toss" and p.t < 0.22 else 0.0);var at: Vector2 = (o + p.pos - Vector2(0, lift + joy)).round()
	_shadow(h, (o + p.pos).round(), 18.0 + s * 0.14)
	_flip(h, strip, at, s, fr, p.face, 0)
	var glow: Texture2D = h._strip(p.k, "fx_dig" if digging else ("fx_move" if walking else "fx_idle"));var g := glow.get_height();_flip(h, glow, at, g, fr if digging or walking else int(clock * 8.0) % 9, p.face, int((g - s) * 0.5))
	if p.carry: _pearl(h, o + _head(p) - Vector2(0, absf(sin(clock * 10.0)) * 1.6), big(p.k))
	elif p.st == "take":
		var k := clampf(p.t / 0.5, 0.0, 1.0);var a: Vector2 = SPOT[p.i][0] + Vector2(0, -19);_pearl(h, o + a.lerp(_head(p), k) - Vector2(0, sin(k * PI) * 22.0), big(p.k))
## 가운데 아래를 at에 맞춰 한 장면을 그린다. drop=몸 칸보다 넓은 그림이 아래로 넘치는 만큼
static func _flip(h, t: Texture2D, at: Vector2, s: int, f: int, face: int, drop: int) -> void:
	h.draw_texture_rect_region(t, Rect2(at.x - floorf(s * 0.5), at.y - s + drop, s if face > 0 else -s, s), Rect2(f * s, 0, s, s))
func _show(h, o: Vector2, e: Dictionary) -> void:
	var s: Vector2 = {"hit": Vector2(19, 19), "poof": Vector2(25, 15), "shine": Vector2(31, 31)}[e.k];var f := int(e.t / e.d) % (4 if e.k == "shine" else int(e.n));h.draw_texture_rect_region(art("fx_" + e.k), Rect2((o + e.p - s * 0.5).round(), s), Rect2(f * s.x, 0, s.x, s.y), Color(1, 1, 1, clampf((e.n * e.d - e.t) * 6.0, 0.0, 1.0) if e.k == "shine" else 1.0))
