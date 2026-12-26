extends RefCounted
# 펫 등급 무대(2.41): 뽑기에서 펫이 나오는 장면과 보관함의 큰 무대가 함께 쓴다.
# 풍경 그림은 automation/pet_art/scenes.py. 여기서는 그 위에 흐르는 것(잎, 물방울, 등불, 번개, 별…)을 그린다.
# 모든 그림은 때(t)만 알면 정해진다. 풍경 그림의 칸(320×300, 발밑 줄 280)을 자리로 쓰고 z배로 키운다.
const D := "res://art/pet_hut/scene/"
const SIZE := Vector2(320, 300)
const GROUND := 280.0
const KEYS := ["d", "c", "b", "a", "s", "ss", "sss"]
const INK := [Color("eef6d8"), Color("9af07a"), Color("7fe0ff"), Color("d59aff"), Color("ffd45a"), Color("ff6a3a"), Color("fff0b8")]
const BACK := [Color("2f78c8"), Color("2f78c8"), Color("06337c"), Color("24104c"), Color("0a1238"), Color("080204"), Color("060a24")]      # 풍경 밖을 채우는 빛깔
static var _tx := {}
static func pic(path: String) -> Texture2D:
	if not _tx.has(path): _tx[path] = load(path)
	return _tx[path]
static func grade(k: String) -> int: return KEYS.find(k.get_slice("_", 0))
static func scene(k: String) -> Texture2D: var g := grade(k);return pic(D + ("scene_%s.png" % k if g == 6 else "scene_%d.png" % g))
## 빛깔 하나로만 칠한 그림자 모습
static func shade(t: Texture2D) -> Texture2D:
	var key := "~" + t.resource_path
	if not _tx.has(key):
		var img := t.get_image();if img.is_compressed(): img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		for y in img.get_height(): for x in img.get_width(): img.set_pixel(x, y, Color(1, 1, 1, img.get_pixel(x, y).a))
		_tx[key] = ImageTexture.create_from_image(img)
	return _tx[key]

# ── 자리: 풍경 칸 → 화면
static func at(area: Rect2, z: float, ground: float, x: float, y: float) -> Vector2: return Vector2(area.get_center().x + (x - 160.0) * z, ground + (y - GROUND) * z)
static func box(c: CanvasItem, area: Rect2, r: Rect2, ink: Color) -> void:
	r = Rect2(r.position.round(), r.size).intersection(area);if r.size.x > 0.0 and r.size.y > 0.0: c.draw_rect(r, ink)
static func dot(c: CanvasItem, area: Rect2, z: float, ground: float, x: float, y: float, s: Vector2, ink: Color) -> void: box(c, area, Rect2(at(area, z, ground, x, y), s * z), ink)
static func spark(c: CanvasItem, area: Rect2, p: Vector2, n: float, z: float, ink: Color) -> void:
	if n < 0.5: return
	n = roundf(n);box(c, area, Rect2(p - Vector2(n * z, 0), Vector2(n * 2.0 + 1.0, 1) * z), ink);box(c, area, Rect2(p - Vector2(0, n * z), Vector2(1, n * 2.0 + 1.0) * z), ink);if n > 1.0: box(c, area, Rect2(p - Vector2(z, z), Vector2(3, 3) * z), ink)
static func glow(c: CanvasItem, area: Rect2, p: Vector2, r: float, ink: Color) -> void:
	var t := pic("res://art/pet_hut/room/halo.png");var b := Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0);var q := b.intersection(area);if not q.has_area(): return
	var k := t.get_size() / b.size;c.draw_texture_rect_region(t, q, Rect2((q.position - b.position) * k, q.size * k), ink)
static func rnd(i: int, salt: float) -> float: return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

## 풍경 한 장. veil만큼 어둡게 눌러 펫이 앞으로 나와 보이게 한다
static func back(c: CanvasItem, area: Rect2, k: String, t: float, z: float, ground: float, a := 1.0, veil := 0.16) -> void:
	var g := grade(k);var tex := scene(k);var from := at(area, z, ground, 0, 0);var src := Rect2((area.position - from) / z, area.size / z);var cut := src.intersection(Rect2(Vector2.ZERO, SIZE))
	c.draw_rect(area, Color(BACK[g], a))
	if cut.size.x > 0.0 and cut.size.y > 0.0:
		var dst := Rect2(from + cut.position * z, cut.size * z);c.draw_texture_rect_region(tex, dst, cut, Color(1, 1, 1, a))
		if g == 5: var f := flash(t);if f > 0.02: c.draw_texture_rect_region(pic(D + "scene_5_lit.png"), dst, cut, Color(1, 1, 1, f * a))
	if veil > 0.0: c.draw_rect(area, Color(0.03, 0.02, 0.08, veil * a))
## 폭풍 하늘이 번쩍이는 세기
static func flash(t: float) -> float:
	var n := floorf(t / 2.3);var u := t - n * 2.3 - rnd(int(n), 3.0) * 0.8;if u < 0.0: return 0.0
	return clampf(exp(-u * 7.0) * (0.75 + 0.25 * sin(u * 70.0)) + (0.6 * exp(-(u - 0.22) * 8.0) if u > 0.22 else 0.0), 0.0, 1.0)
## 톱니처럼 꺾이는 번개 한 줄기. seed_가 같으면 모양이 같다
static func bolt(c: CanvasItem, area: Rect2, from: Vector2, to: Vector2, z: float, seed_: int, ink: Color, a: float, wide := 1.0, forks := true) -> void:
	var n := maxi(4, int(absf(to.y - from.y) / (9.0 * z)));var p := from;var pts: Array = [from]
	for i in range(1, n + 1): var u := float(i) / n;var side := (rnd(i, seed_ * 0.37) - 0.5) * 26.0 * z * (1.0 - absf(u - 0.5) * 0.8);pts.append(from.lerp(to, u) + (Vector2(side, 0) if i < n else Vector2.ZERO))
	for layer in 3:
		var w: float = [7.0, 4.0, 2.0][layer] * z * 0.5 * wide;var col: Color = [Color(ink, 0.30 * a), Color(ink.lerp(Color.WHITE, 0.35), 0.8 * a), Color(1, 1, 0.96, a)][layer]
		for i in n:
			p = pts[i];var q: Vector2 = pts[i + 1];var steps := maxi(1, int(absf(q.y - p.y) / z));for s in steps: var m := p.lerp(q, float(s) / steps);box(c, area, Rect2(m.x - w, m.y, w * 2.0, z + absf(q.x - p.x) / steps * 0.35), col)
	if forks:
		for i in [int(n * 0.3), int(n * 0.55), int(n * 0.72)]: var b: Vector2 = pts[i];var s := 1.0 if rnd(i, seed_ + 1.0) > 0.5 else -1.0;bolt(c, area, b, b + Vector2(s * (26.0 + 30.0 * rnd(i, seed_ + 2.0)), 34.0 + 30.0 * rnd(i, seed_ + 5.0)) * z * 0.6, z, seed_ + i, ink, a * 0.7, 0.5, false)
## 터지는 불꽃 하나
static func firework(c: CanvasItem, area: Rect2, p: Vector2, age: float, z: float, ink: Color, seed_: int, power := 1.0) -> void:
	if age < 0.0 or age > 1.3: return
	var a := clampf((1.3 - age) * 1.8, 0.0, 1.0)
	if age < 0.16: glow(c, area, p, 60.0 * z * power * (0.4 + age * 4.0), Color(ink, 0.7 * (1.0 - age / 0.16)))
	for ring in 3:
		var n := 10 + ring * 5;var r := (1.0 - exp(-age * 4.2)) * (16.0 + ring * 13.0) * z * power
		for i in n:
			var d := Vector2.from_angle(TAU * (i + rnd(i, seed_ + ring) * 0.5) / n + ring * 0.3);var drop := 15.0 * age * age * z
			for tail in 3: var rr := r * (1.0 - tail * 0.09);box(c, area, Rect2(p + d * rr + Vector2(0, drop * (1.0 - tail * 0.1)), Vector2.ONE * z * (2.0 if tail == 0 and ring == 2 else 1.0)), Color((Color.WHITE if (i + ring) % 4 == 0 else ink.lerp(Color.WHITE, 0.25 * (2 - ring))), a * (1.0 - tail * 0.32)))
## 떠오르는 종이 등불
static func lantern(c: CanvasItem, area: Rect2, p: Vector2, z: float, a: float, seed_: int, t: float) -> void:
	var f := 0.75 + 0.25 * sin(t * 6.0 + seed_);glow(c, area, p + Vector2(0, 1) * z, 17.0 * z, Color(1.0, 0.62, 0.22, 0.55 * a * f));p = p.round()
	for q in [[-3, -5, 6, 1, "7a2c12"], [-4, -4, 8, 1, "e8782a"], [-4, -3, 8, 3, "ffb04a"], [-4, 0, 8, 2, "f08a30"], [-3, 2, 6, 1, "c85a1e"], [-1, -2, 2, 3, "fff0b0"], [-2, 3, 4, 1, "5a1e0c"], [0, 4, 1, 2, "ffcf70"]]: box(c, area, Rect2(p + Vector2(q[0], q[1]) * z, Vector2(q[2], q[3]) * z), Color(Color(q[4]), a))
## 수정 한 자루: 왼쪽은 밝고 오른쪽은 어둡다
static func crystal(c: CanvasItem, area: Rect2, foot: Vector2, w: float, tall: float, lean: float, z: float, a := 1.0, lit := 0.0) -> void:
	var rows := int(tall / z);if rows < 3: return
	for r in rows:      # 아래에서 위로 한 줄씩
		var u := float(r) / rows;var half := w * 0.5 * (1.0 if u < 0.66 else maxf(0.06, 1.0 - (u - 0.66) / 0.34)) * (0.72 + 0.28 * minf(1.0, u / 0.4));var x := roundf((foot.x + lean * u * tall) / z) * z;var y := foot.y - (r + 1) * z;var l := roundf(half / z) * z
		box(c, area, Rect2(x - l - z, y, l * 2.0 + z * 2.0, z), Color(0.16, 0.05, 0.30, a));box(c, area, Rect2(x - l, y, l * 0.7, z), Color("f3d8ff").lerp(Color.WHITE, lit) * Color(1, 1, 1, a));box(c, area, Rect2(x - l * 0.3, y, l * 0.75, z), Color("c07af4").lerp(Color.WHITE, lit * 0.8) * Color(1, 1, 1, a));box(c, area, Rect2(x + l * 0.45, y, l * 0.55 + z * 0.5, z), Color("7a3cc0").lerp(Color.WHITE, lit * 0.6) * Color(1, 1, 1, a))
		if u > 0.12 and u < 0.62: box(c, area, Rect2(x - l * 0.72, y, z, z), Color(1, 1, 1, 0.85 * a))
## 별똥별
static func meteor(c: CanvasItem, area: Rect2, p: Vector2, d: Vector2, n: int, z: float, ink: Color, a: float) -> void:
	for i in n: var u := float(i) / n;box(c, area, Rect2(p - d * i * z * 1.5, Vector2.ONE * z * (2.0 if u < 0.25 else 1.0)), Color(Color.WHITE.lerp(ink, minf(1.0, u * 1.6)), a * (1.0 - u) * (1.0 - u)))
static func feather(c: CanvasItem, area: Rect2, p: Vector2, z: float, side: float, a: float) -> void:
	for q in [[-4, -3, 3, 1, "fff6d8"], [-5, -2, 6, 1, "ffffff"], [-4, -1, 7, 1, "ffffff"], [-2, 0, 6, 1, "fffaf0"], [0, 1, 5, 1, "ffeec0"], [3, 2, 2, 1, "e8c890"], [5, 3, 2, 1, "b89a68"]]: box(c, area, Rect2(p + Vector2(q[0] if side > 0.0 else -q[0] - q[2], q[1]) * z, Vector2(q[2], q[3]) * z), Color(Color(q[4]), a))
## 바닥에 번지는 타원 고리
static func ring(c: CanvasItem, area: Rect2, p: Vector2, r: float, z: float, ink: Color, flat := 0.28) -> void:
	var n := clampi(int(r * 0.7 / z), 16, 72)
	for i in n: var d := Vector2.from_angle(TAU * i / n);box(c, area, Rect2(p + Vector2(d.x * r, d.y * r * flat) - Vector2(z, z), Vector2(3.0 if absf(d.y) > 0.5 else 2.0, 2.0) * z), ink)

# ── 풍경마다 흐르는 것. behind는 펫 뒤, 아니면 펫 앞
static func air(c: CanvasItem, area: Rect2, k: String, t: float, z: float, ground: float, behind: bool, a := 1.0) -> void:
	if a <= 0.0: return
	match (k if grade(k) == 6 else KEYS[grade(k)]):
		"d":      # 호숫가: 물비늘, 나비, 민들레 씨
			if behind: for i in 14: var s := sin(t * 2.2 + i * 1.7);if s > 0.0: dot(c, area, z, ground, 60 + rnd(i, 1.0) * 200, 206 + rnd(i, 2.0) * 60, Vector2(3 + i % 3, 1), Color(1, 1, 1, 0.75 * s * a))
			if behind: for i in 2: var p := at(area, z, ground, 160 + 74 * sin(t * 0.5 + i * 2.6), 196 + 26 * sin(t * 0.9 + i * 1.8));var open := 1.0 if sin(t * 16.0 + i) > 0.0 else 2.0;var w: Color = [Color("ffe07a"), Color("ffa8c8")][i];box(c, area, Rect2(p - Vector2(open, 1) * z, Vector2(open, 2) * z), Color(w, a));box(c, area, Rect2(p + Vector2(1, -1) * z, Vector2(open, 2) * z), Color(w, a));box(c, area, Rect2(p + Vector2(0, -1) * z, Vector2(1, 3) * z), Color(Color("4a2c18"), a))
			for i in 14:
				if (i % 3 == 0) == behind: continue
				var x := fposmod(rnd(i, 4.0) * 340 + t * (9 + i % 4 * 3), 340) - 10;var y := 170 + rnd(i, 5.0) * 105 + sin(t * 0.9 + i) * 7;for q in [[0, 0, 1, 1], [2, -1, 1, 1], [4, 0, 1, 1], [1, 1, 3, 1], [2, 2, 1, 3]]: dot(c, area, z, ground, x + q[0], y + q[1], Vector2(q[2], q[3]), Color(1, 1, 1 if q[3] == 1 else 0.8, (0.95 if q[3] == 1 else 0.6) * a))
		"c":      # 폭포 숲: 물안개, 떨어지는 잎, 이슬 반짝임
			if behind: for i in 16: var u := fposmod(t * (0.5 + 0.1 * (i % 3)) + rnd(i, 1.0), 1.0);dot(c, area, z, ground, 226 + rnd(i, 2.0) * 22, 118 + u * 150, Vector2(1, 4), Color(1, 1, 1, 0.55 * a));dot(c, area, z, ground, 205 + rnd(i, 3.0) * 60, 268 - u * 26, Vector2(3, 2), Color(1, 1, 1, 0.45 * (1.0 - u) * a))
			for i in 18:
				if (i % 3 == 0) == behind: continue
				var x := fposmod(rnd(i, 6.0) * 330 + sin(t * 1.1 + i) * 16 - t * 5.0, 330) - 5;var y := fposmod(rnd(i, 7.0) * 300 + t * (17 + i % 5 * 4), 300);var f := sin(t * 3.4 + i * 1.3);var leaf: Color = [Color("8ee04a"), Color("4fae3a"), Color("d8ec6a")][i % 3];dot(c, area, z, ground, x, y, Vector2(4, 1) if absf(f) < 0.4 else Vector2(3, 2), Color(leaf, a));dot(c, area, z, ground, x + 1, y, Vector2(2, 1), Color(leaf.lightened(0.45), a))
			if not behind: for i in 5: var s := sin(t * 1.8 + i * 2.2);spark(c, area, at(area, z, ground, 84 + i * 38, 196 + rnd(i, 9.0) * 70), 2.6 * s, z, Color(0.92, 1, 0.85, 0.9 * a))
		"b":      # 바닷속 신전: 나란한 물빛, 지나가는 고기 떼, 거품
			if behind:
				for i in 4:
					var x0 := 70.0 + i * 52 + sin(t * 0.4 + i) * 9;for y in 26: dot(c, area, z, ground, x0 - y * 3.2, y * 10, Vector2(16 + i * 3, 10), Color(0.6, 0.95, 1.0, 0.10 * (1.0 - y / 26.0) * a))
				for i in 9: var x := fposmod(t * 17.0 + i % 3 * 13 + i / 3 * 8, 380) - 30;var y := 176.0 + i / 3 * 8 + i % 3 * 3 + sin(t * 2.0 + i) * 2;dot(c, area, z, ground, x, y, Vector2(5, 2), Color(0.42, 0.82, 0.95, 0.6 * a));dot(c, area, z, ground, x - 2, y - 1 + (i + int(t * 6.0)) % 2, Vector2(2, 2), Color(0.42, 0.82, 0.95, 0.6 * a))
			for i in 22:
				if (i % 3 == 0) == behind: continue
				var u := fposmod(t * (0.12 + 0.05 * (i % 4)) + rnd(i, 2.0), 1.0);var p := at(area, z, ground, 66 + rnd(i, 3.0) * 190 + sin(t * 2.4 + i) * 3, 292 - u * 210);var s := 2.0 + i % 3;var ink := Color(0.86, 1, 1, 0.8 * minf(1.0, (1.0 - u) * 3.0) * a)
				if s < 3.0: box(c, area, Rect2(p, Vector2(2, 2) * z), ink)
				else: for e in [Rect2(1, 0, s - 1, 1), Rect2(1, s, s - 1, 1), Rect2(0, 1, 1, s - 1), Rect2(s, 1, 1, s - 1)]: box(c, area, Rect2(p + e.position * z, e.size * z), ink);
				if s >= 3.0: box(c, area, Rect2(p + Vector2(1, 1) * z, Vector2(1, 1) * z), Color(1, 1, 1, ink.a))
		"a":      # 수정 바다: 숨 쉬는 별, 떠오르는 보랏빛
			for i in 20:
				if (i % 2 == 0) == behind: spark(c, area, at(area, z, ground, 72 + rnd(i, 1.0) * 176, 120 + rnd(i, 2.0) * 150), 3.4 * pow(maxf(0.0, sin(t * 1.5 + i * 2.1)), 2.0), z, Color([Color("ffffff"), Color("f0c8ff"), Color("b8a0ff")][i % 3], 0.95 * a))
			for i in 18:
				if (i % 3 == 0) == behind: continue
				var u := fposmod(t * (0.13 + 0.04 * (i % 3)) + rnd(i, 5.0), 1.0);dot(c, area, z, ground, 70 + rnd(i, 6.0) * 180 + sin(t * 1.3 + i) * 4, 288 - u * 170, Vector2.ONE * (1 + i % 2), Color(0.88, 0.6, 1.0, 0.9 * sin(u * PI) * a))
		"s":      # 축제의 밤 궁전: 불꽃놀이, 떠오르는 등불, 금가루
			if behind:
				for i in 3: var n := floorf(t / 2.7 + i / 3.0);var u := (t / 2.7 + i / 3.0 - n) * 2.7;var s := int(n) * 3 + i;firework(c, area, at(area, z, ground, 88 + rnd(s, 1.0) * 144, 92 + rnd(s, 2.0) * 60), u - 0.2, z, [Color("ffd45a"), Color("ff7a8a"), Color("9ae0ff"), Color("ffb0f0")][s % 4], s, 0.8)
			for i in 9:
				if (i % 3 == 0) != behind: continue
				var u := fposmod(t * (0.045 + 0.012 * (i % 3)) + rnd(i, 3.0), 1.0);lantern(c, area, at(area, z, ground, (78 + fposmod(i * 47.0, 170) if behind else (80.0 if i % 2 else 206.0) + rnd(i, 5.0) * 36) + sin(t * 0.8 + i) * 6, 290 - u * 230), z * (1.0 if i % 3 else 0.75), minf(1.0, minf(u, 1.0 - u) * 8.0) * a, i, t)
			for i in 18: if (i % 2 == 0) == behind: var u := fposmod(t * 0.16 + rnd(i, 7.0), 1.0);dot(c, area, z, ground, 70 + rnd(i, 8.0) * 180 + sin(t * 1.4 + i) * 5, 110 + u * 172, Vector2(2, 1) if sin(t * 5.0 + i) > 0.0 else Vector2(1, 1), Color(1, 0.9, 0.5, 0.95 * sin(u * PI) * a))
		"ss":      # 붉은 폭풍: 먹구름의 번개, 날리는 불티
			if behind:
				var n := floorf(t / 2.3);var u := t - n * 2.3 - rnd(int(n), 3.0) * 0.8
				if u >= 0.0 and u < 0.34: var x := 84 + rnd(int(n), 5.0) * 152;bolt(c, area, at(area, z, ground, x + 10, 96), at(area, z, ground, x, 262), z, int(n) + 3, Color("ff8a4a"), a * (1.0 if u < 0.10 or (u > 0.18 and u < 0.26) else 0.35))
				for i in 12: var v := fposmod(t * (0.9 + 0.2 * (i % 3)) + rnd(i, 1.0), 1.0);dot(c, area, z, ground, 330 - v * 360, 60 + rnd(i, 2.0) * 180, Vector2(16 + i % 4 * 6, 1), Color(1.0, 0.72, 0.55, 0.16 * a))
			for i in 34:
				if (i % 3 == 0) == behind: continue
				var u := fposmod(t * (0.30 + 0.09 * (i % 4)) + rnd(i, 6.0), 1.0);dot(c, area, z, ground, 250 - rnd(i, 7.0) * 190 - u * 40 + sin(t * 3.0 + i) * 4, 292 - u * 200, Vector2.ONE * (2.0 if i % 4 == 0 else 1.0), Color([Color("ffb04a"), Color("ff6a2a"), Color("ffe08a")][i % 3], minf(1.0, (1.0 - u) * 1.8) * a))
		"sss_apostle":      # 별의 바다: 숨 쉬는 별, 별자리, 별똥별
			if behind:
				var stars := [Vector2(84, 128), Vector2(104, 100), Vector2(134, 112), Vector2(160, 84), Vector2(188, 108), Vector2(216, 96), Vector2(238, 126)];var run := fposmod(t, 9.0) / 3.0
				for i in 6:
					var on := clampf(run * 6.0 - i, 0.0, 1.0) * clampf((9.0 - fposmod(t, 9.0)) * 1.4, 0.0, 1.0);var p := at(area, z, ground, stars[i].x, stars[i].y);var q := p.lerp(at(area, z, ground, stars[i + 1].x, stars[i + 1].y), on);var m := int(p.distance_to(q) / (2.0 * z))
					for s in m: if s % 2 == 0: box(c, area, Rect2(p.lerp(q, float(s) / m), Vector2.ONE * z), Color(1, 0.95, 0.7, 0.8 * a))
				for i in 7: spark(c, area, at(area, z, ground, stars[i].x, stars[i].y), 2.0 + 1.4 * sin(t * 2.4 + i), z, Color(1, 0.96, 0.76, a))
				var n := floorf(t / 1.5);var u := (t - n * 1.5) / 0.62;if u < 1.0: meteor(c, area, at(area, z, ground, 250 - rnd(int(n), 1.0) * 70 - u * 130, 60 + rnd(int(n), 2.0) * 60 + u * 74), Vector2(-0.87, 0.5), 22, z, Color("9ab8ff"), a * sin(minf(1.0, u * 1.2) * PI))
			for i in 24: if (i % 3 == 0) != behind: spark(c, area, at(area, z, ground, 70 + rnd(i, 3.0) * 180, 90 + rnd(i, 4.0) * 190), 2.7 * pow(maxf(0.0, sin(t * 1.7 + i * 1.9)), 2.0), z, Color([Color.WHITE, Color("ffe9a0"), Color("b8c8ff")][i % 3], a))
		"sss_demon":      # 심연: 솟는 불길과 재
			if behind: glow(c, area, at(area, z, ground, 160, 138), (96.0 + 8.0 * sin(t * 1.7)) * z, Color(1.0, 0.25, 0.08, 0.5 * a))
			for i in 40:      # 바닥의 불혀. 뒤쪽은 높고 앞쪽은 낮다
				var x := 64.0 + i * 5;var n := 0.5 + 0.5 * sin(t * 7.0 + i * 1.9) * sin(t * 4.3 + i * 0.7);var edge := absf(x - 160.0) / 96.0;var tall := (10.0 + 34.0 * edge) * (0.45 + 0.55 * n) if behind else (3.0 + 15.0 * edge * edge) * (0.5 + 0.5 * n)
				for q in [[1.0, 5, "7a1008"], [0.74, 5, "e03010"], [0.48, 3, "ff8a20"], [0.24, 3, "ffe070"]]: dot(c, area, z, ground, x + (5 - q[1]) * 0.5, (284 if behind else 296) - tall * q[0], Vector2(q[1], tall * q[0]), Color(Color(q[2]), 0.92 * a))
			for i in 30:
				if (i % 3 == 0) == behind: continue
				var u := fposmod(t * (0.20 + 0.06 * (i % 4)) + rnd(i, 6.0), 1.0);dot(c, area, z, ground, 70 + rnd(i, 7.0) * 180 + sin(t * 2.2 + i) * 6, 290 - u * 210, Vector2.ONE * (2.0 if i % 5 == 0 else 1.0), Color([Color("ff9a3a"), Color("ff4a1a"), Color("8a7a78")][i % 3], minf(1.0, (1.0 - u) * 1.6) * a))
		"sss_lunar":      # 달밤: 흐르는 안개, 흩날리는 달빛 꽃잎
			if behind:
				glow(c, area, at(area, z, ground, 160, 150), (132.0 + 8.0 * sin(t * 1.1)) * z, Color(0.75, 0.88, 1.0, 0.55 * a))
				for i in 5: var x := fposmod(rnd(i, 1.0) * 460 + t * (6 + i * 2), 460) - 130;for j in 3: dot(c, area, z, ground, x + j * 9, 188 + i * 17 + j * 2, Vector2(110 - j * 24, 2), Color(0.9, 0.96, 1.0, (0.26 - j * 0.05) * a))
			for i in 30:
				if (i % 3 == 0) == behind: continue
				var x := 258 - fposmod(rnd(i, 2.0) * 210 + t * (8 + i % 4 * 3), 210);var y := 90 + fposmod(rnd(i, 3.0) * 200 + t * (13 + i % 3 * 5), 200);var f := sin(t * 3.0 + i * 1.7);dot(c, area, z, ground, x + sin(t * 1.2 + i) * 5, y, Vector2(3, 1) if f > 0.3 else (Vector2(2, 2) if f > -0.4 else Vector2(1, 2)), Color([Color("ffffff"), Color("cfe0ff"), Color("fff4c0")][i % 3], 0.95 * a))
		"sss_seraph":      # 열린 하늘: 곧은 빛, 겹겹의 빛테, 내려오는 깃털
			if behind:
				for i in 5: var w: float = [12.0, 22.0, 40.0, 22.0, 12.0][i];var x: float = [92.0, 122.0, 160.0, 198.0, 228.0][i];var k2 := 0.10 + 0.07 * sin(t * 1.3 + i * 1.5);for j in 3: box(c, area, Rect2(at(area, z, ground, x - w * 0.5 + j * w * 0.14, -20), Vector2(w * (1.0 - j * 0.28), 310) * z), Color(1, 0.98, 0.84, k2 * a))
				for i in 3: var u := fposmod(t * 0.22 + i / 3.0, 1.0);ring(c, area, at(area, z, ground, 160, 176 - u * 74), (46.0 + u * 34.0) * z, z, Color(1, 0.94, 0.66, 0.95 * sin(u * PI) * a), 0.24)
			for i in 16:
				if (i % 3 == 0) != behind: continue
				var u := fposmod(t * (0.10 + 0.02 * (i % 3)) + rnd(i, 1.0), 1.0);var sway := sin(t * 1.6 + i * 1.7);feather(c, area, at(area, z, ground, 74 + rnd(i, 2.0) * 172 + sway * 12, 80 + u * 215), z, sway, minf(1.0, minf(u, 1.0 - u) * 8.0) * a)
			for i in 14: if (i % 2 == 0) == behind: spark(c, area, at(area, z, ground, 76 + rnd(i, 5.0) * 168, 110 + rnd(i, 6.0) * 160), 2.8 * pow(maxf(0.0, sin(t * 1.6 + i * 2.3)), 2.0), z, Color(1, 0.98, 0.8, a))
