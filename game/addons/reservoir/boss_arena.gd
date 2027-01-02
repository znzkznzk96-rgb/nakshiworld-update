extends Node2D
# 주인전 싸움터에 서는 것들. back이면 산과 건물 뒤(하늘), 아니면 색을 바꾼 배경 바로 앞에 그린다. 물고기·글씨·게이지는 이보다 앞이다.
# 좌표는 화면 왼쪽 위에서 잰 칸(270칸 화면). 보기만 하는 연출이라 난수는 자리마다 정해진 noise()만 쓴다
const FX := {"bank_0": 1, "bank_1": 1, "rain_near": 1, "rain": 1, "giant_2": 5, "petal": 12, "caustic": 8, "whale_swim": 10, "eye": 6, "tentacle": 10, "shard": 12, "mote": 12, "paper": 8, "figure_1": 1, "drop": 4, "gust": 12, "ray": 1}
const CATCH := {"hole": 8, "halo_big": 1, "wave": 8}
const OWN := ["spout_water", "spout_volt", "swirl_storm", "swirl_hex", "swirl_blood", "spray_water", "spray_volt", "seal", "bolt", "moon", "shock", "gaze", "coil_"]      # automation/boss_art/make.py가 만든 그림. 열두 장이 네 장씩 세 줄
var show_ref
var back := false
static var sheets := {}
static func noise(n: float) -> float: return fposmod(sin(n * 127.1 + 11.7) * 43758.5453, 1.0)
static func sheet(key: String) -> Texture2D:
	if not sheets.has(key): sheets[key] = load(("res://art/catch/%s.png" if CATCH.has(key) else "res://art/boss/%s.png" if own(key) else "res://art/bg/spots/fx_%s.png") % key)
	return sheets[key]
static func own(key: String) -> bool: return not FX.has(key) and not CATCH.has(key)
## [장수, 한 줄에 놓인 장수]
static func grid(key: String) -> Vector2i:
	if not own(key): var n: int = CATCH[key] if CATCH.has(key) else FX[key];return Vector2i(n, n)
	return Vector2i(5, 5) if key == "bolt" else Vector2i(1, 1) if key == "moon" else Vector2i(12, 4)
static func cell_of(key: String, index: int) -> Rect2:
	var tex := sheet(key);var n := grid(key);var i := posmod(index, n.x);var size := Vector2(tex.get_width() / float(n.y), tex.get_height() / ceilf(float(n.x) / n.y));return Rect2(Vector2(i % n.y, i / n.y) * size, size)
## 가운데가 at인 그림 한 장. k = 도트 배율(1이면 배경과 같은 굵기)
func pic(key: String, index: int, at: Vector2, ink := Color.WHITE, k := 1.0, mirror := false, foot := false) -> void:
	var from := cell_of(key, index);var s := from.size * 0.75 * k
	var p := ((at - Vector2(s.x * 0.5, s.y if foot else s.y * 0.5)) * 4.0).round() * 0.25
	draw_texture_rect_region(sheet(key), Rect2(p.x, p.y, -s.x if mirror else s.x, s.y), from, ink)
func box(r: Rect2, ink: Color) -> void: draw_rect(Rect2((r.position * 4.0).round() * 0.25, r.size), ink)
func bit(p: Vector2, w: float, ink: Color) -> void: draw_rect(Rect2((p * 4.0).round() * 0.25, Vector2(w, w)), ink)
func _draw() -> void:
	if show_ref != null: show_ref.paint(self)

# ── 낚시터마다 다른 싸움터. a = 드러난 정도, r = 분노(0~2), t = 흐른 시간, w = 물낯 높이, v = 화면 크기
func scenery(which: int, a: float, r: float, t: float, w: float, v: Vector2) -> void:
	match which:
		0: _tempest(a, r, t, w, v)
		1: _crimson(a, r, t, w, v)
		2: _temple(a, r, t, w, v)
		3: _rift(a, r, t, w, v)
		4: _abyss(a, r, t, w, v)
		5: _void(a, r, t, w, v)
		6: _erosion(a, r, t, w, v)
		7: _error(a, r, t, w, v)
		8: _rooms(a, r, t, w, v)
		9: _blackout(a, r, t, w, v)
		10: _trench(a, r, t, w, v)
		11: _primal(a, r, t, w, v)
		12: _halted(a, r, t, w, v)
func _clouds(y: float, speed: float, t: float, v: Vector2, ink: Color, k := 1.0) -> void:
	for row in 2:
		var tex := sheet("bank_%d" % row);var wide := tex.get_width() * 0.75 * k;var x := -fposmod(t * speed * (1.0 + row * 0.6) + row * 130.0, wide)
		while x < v.x: box(Rect2(x, y + row * 26.0 - 90.0, wide, 91.0), Color(ink.darkened(0.25), ink.a));draw_texture_rect(tex, Rect2(roundf(x * 4.0) * 0.25, y + row * 26.0 + tex.get_height() * 0.75 * k, wide, -tex.get_height() * 0.75 * k), false, ink);x += wide
func _rain(a: float, t: float, w: float, v: Vector2, slant: float, fall: float, ink: Color, thick := 1) -> void:
	for layer in thick + 1:
		var tex := sheet("rain_near" if layer else "rain");var s := 72.0;var oy := fposmod(t * fall * (1.0 + layer * 0.4), s);var ox := -fposmod(t * slant * (1.0 + layer * 0.4), s);var y := -s + oy
		while y < w:
			var x := ox - s;while x < v.x + s: var h := minf(s, w - y);draw_texture_rect_region(tex, Rect2(x, y, s, h), Rect2(0, 0, 96, h / 0.75), Color(ink, ink.a * a));x += s
			y += s
func _bolts(a: float, t: float, w: float, v: Vector2, every: float, ink: Color, seed: float) -> void:
	var beat := t / every + seed;var k := floorf(beat);var s := (beat - k) * every
	if s < 0.30 and fmod(s, 0.10) < 0.072: pic("bolt", int(noise(k + seed) * 4.99), Vector2(v.x * (0.42 + 0.52 * noise(k * 1.7 + seed)), w - 6.0 - 30.0 * noise(k)), Color(ink, a), 1.0 + 0.25 * noise(k * 5.0), noise(k * 3.1) > 0.5, true)

## 큰 파도가 두 겹으로 일렁인다. 물낯 위로 솟은 부분만 그린다
func _waves(a: float, t: float, w: float, v: Vector2, deep: Color, crest: Color, high: float) -> void:
	for row in 2:
		var y := w - 13.0 - high * (1.0 - row * 0.45) + sin(t * (1.9 + row) + row * 2.0) * 3.0;var x := -fposmod(t * (34.0 + row * 46.0) + row * 90.0, 270.0);var from := cell_of("wave", int(t * 11.0) + row * 4);var tall := minf(66.0, w + 1.0 - y)
		while x < v.x and tall > 0.0: draw_texture_rect_region(sheet("wave"), Rect2(roundf(x * 4.0) * 0.25, y, 270.0, tall), Rect2(from.position, Vector2(from.size.x, tall / 0.75)), Color(deep.lerp(crest, row * 0.55), a * (0.75 + 0.2 * row)));x += 270.0

## 저수지: 먹구름이 내려앉고 용오름이 호수를 하늘로 끌어 올린다
func _tempest(a: float, r: float, t: float, w: float, v: Vector2) -> void:
	if back: _clouds(74.0, 11.0, t, v, Color(0.50, 0.56, 0.70, a));return
	_clouds(34.0, 19.0, t, v, Color(0.17, 0.22, 0.36, a))
	var f := int(t * 13.0);var sway := sin(t * 0.5) * 7.0;var main := Vector2(v.x - 84.0 + sway, w - 14.0);var rise := 1.0 - pow(1.0 - a, 3.0)
	pic("swirl_storm", int(t * 7.0), Vector2(main.x - 6.0, 92.0), Color(1, 1, 1, a), 1.06 + 0.06 * r)
	for one in [[Vector2(v.x - 16.0 - sway, w - 32.0), 0.52, 0.80], [Vector2(v.x - 156.0 + sway * 0.6, w - 38.0), 0.46, clampf(r, 0.0, 1.0) * 0.85]]:      # 멀리서 따라오는 작은 회오리
		if one[2] > 0.0: var k: float = one[1];pic("spout_water", f + 5, one[0], Color(0.62, 0.72, 0.86, a * one[2]), k * 1.12, true, true);pic("spray_water", f + 3, one[0] + Vector2(0, 5), Color(0.72, 0.82, 0.92, a * one[2]), k, false, true)
	var k := (0.94 + 0.10 * r) * rise;pic("spout_water", f, main, Color(1, 1, 1, a), k, false, true);pic("spray_water", f, main + Vector2(0, 8.0), Color(1, 1, 1, a), 0.95 + 0.12 * r, false, true)
	_waves(a, t, w, v, Color("16406c"), Color("5a9cc8"), 15.0 + 5.0 * r)
	_rain(a, t, w, v, 170.0, 330.0, Color(0.72, 0.88, 1.0, 0.62))
	_bolts(a, t, w, v, 3.4 - r * 0.8, Color.WHITE, 0.3)
	for i in 40:      # 소용돌이가 물속까지 빨아올린다
		var q := fposmod(t * (0.24 + 0.2 * noise(i)) + noise(i * 3.0), 1.0);var side := 46.0 * (1.0 - q) + 9.0;bit(Vector2(main.x + sin(t * 3.0 + i * 1.3 + q * 9.0) * side, lerpf(v.y - 120.0, w + 6.0, q)), 1.5 if i % 3 else 2.25, Color(0.72, 0.95, 1.0, a * 0.7 * sin(q * PI)))

## 계곡: 붉은 달이 뜨고 폭포가 핏빛으로 거슬러 오른다. 안개 속에서 큰 얼굴이 내려다본다
func _crimson(a: float, r: float, t: float, w: float, v: Vector2) -> void:
	if back:
		box(Rect2(0, 0, v.x, w), Color(0.05, 0.0, 0.03, a * 0.80));var c := Vector2(143.0, 112.0 + (1.0 - a) * 60.0);pic("swirl_blood", int(t * 5.0), c + Vector2(0, 14.0), Color(1, 1, 1, a * 0.85), 1.0 + 0.1 * r);pic("moon", 0, c, Color(1.6, 1.4, 1.25, a), 0.98 + 0.08 * r);return
	if r > 0.0: pic("giant_2", int(clampf(2.0 + sin(t * 0.8) * 2.0, 0.0, 4.0)), Vector2(214.0 + sin(t * 0.5) * 3.0, w - 74.0), Color(1.55, 0.98, 0.90, a * (0.66 + 0.14 * r)), 1.9 + 0.35 * r)
	for i in 40 + int(r) * 14:      # 꽃잎과 불티가 거꾸로 떠오른다
		var q := fposmod(t * (0.07 + 0.10 * noise(i)) + noise(i * 2.3), 1.0);var p := Vector2(v.x * noise(i * 1.7) + sin(t * 1.4 + i) * 12.0, lerpf(v.y + 8.0, 60.0, q));var on := a * clampf(minf(q * 8.0, (1.0 - q) * 5.0), 0.0, 1.0)
		if i % 3 == 0: pic("petal", 4 + int(t * 6.0 + i) % 4, p, Color(1.0, 0.42, 0.40, on))
		else: bit(p, 1.5 if i % 2 else 2.25, Color([Color("ff5a3c"), Color("ffb070"), Color("c8203a")][i % 3], on * 0.9))
	for i in 5: box(Rect2(-20.0, w - 12.0 + i * 5.0 + sin(t + i) * 2.0, v.x + 40.0, 3.0), Color(0.75, 0.10, 0.16, a * (0.24 - i * 0.04)))

## 타일 바다: 바다가 하늘까지 차올라 신전이 통째로 잠긴다
func _temple(a: float, r: float, t: float, w: float, v: Vector2) -> void:
	if back: return
	box(Rect2(0, 0, v.x, w), Color(0.02, 0.20, 0.28, a * 0.42))
	pic("whale_swim", int(t * 5.0), Vector2(v.x + 130.0 - fposmod(t * 15.0, v.x + 330.0), 150.0 + sin(t * 0.5) * 9.0), Color(0.02, 0.10, 0.16, a * 0.80), 1.5, true)
	var tex := sheet("caustic");var f := int(t * 7.0)
	for gx in int(v.x / 96.0) + 1: for gy in int((w + 40.0) / 96.0) + 1: draw_texture_rect_region(tex, Rect2(gx * 96.0, gy * 96.0 - 30.0, 96.0, 96.0), Rect2(64.0 * posmod(f + gx + gy, 8), 0, 64, 64), Color(0.55, 1.0, 0.92, a * (0.13 + 0.04 * r)))
	pic("seal", int(t * 6.0), Vector2(v.x * 0.5, v.y - 118.0), Color(1, 1, 1, a * (0.34 + 0.24 * r)), 0.92)      # 물속에서 도는 모자이크 문양
	for i in 3: pic("ray", 0, Vector2(52.0 + i * 86.0 + sin(t * 0.3 + i) * 7.0, 150.0), Color(0.62, 1.0, 0.92, a * (0.30 + 0.10 * sin(t * 0.9 + i * 2.0))), 2.0)
	for i in 46:
		var q := fposmod(t * (0.09 + 0.12 * noise(i)) + noise(i * 1.9), 1.0);var s := 2.0 + 4.0 * noise(i * 4.1);var p := Vector2(v.x * noise(i * 2.7) + sin(t * 2.2 + i) * 4.0, lerpf(v.y, 20.0, q));var ink := Color(0.78, 1.0, 0.96, a * 0.62 * sin(q * PI))
		if s < 3.2: bit(p, 1.5, ink)
		else: for e in [Rect2(1, 0, s - 2, 0.75), Rect2(1, s - 0.75, s - 2, 0.75), Rect2(0, 1, 0.75, s - 2), Rect2(s - 0.75, 1, 0.75, s - 2)]: box(Rect2(p + e.position, e.size), ink)
	for i in 9 + int(r) * 7: var q := fposmod(t * 0.13 * (0.6 + noise(i)) + noise(i * 5.0), 1.0);pic("shard", int(t * 6.0 + i) % 4, Vector2(v.x * noise(i * 3.7) + sin(t + i) * 8.0, lerpf(v.y, w + 10.0, q)), Color(0.5, 1.0, 0.9, a * sin(q * PI)), 1.0)

## 균열 해역: 하늘의 틈에서 눈이 열리고 번개와 촉수가 배를 둘러싼다
func _rift(a: float, r: float, t: float, w: float, v: Vector2) -> void:
	if back:
		_clouds(66.0, 26.0, t, v, Color(0.42, 0.28, 0.52, a * 0.92))
		pic("swirl_hex", int(t * 7.0), Vector2(140.0, 158.0), Color(1, 1, 1, a), 1.02 + 0.10 * r)
		var lid := clampf(a * 6.0 - 1.0, 0.0, 5.0) if fposmod(t, 5.2) > 0.22 else 1.0;pic("eye", int(lid), Vector2(140.0 + sin(t * 0.7) * 5.0, 158.0), Color(1, 1, 1, a), 1.35 + 0.22 * r);return
	var f := int(t * 13.0)
	for one in [[Vector2(v.x - 22.0 + sin(t * 0.6) * 6.0, w - 22.0), 0.80, 1.0], [Vector2(v.x - 118.0, w - 34.0), 0.50, clampf(r - 1.0, 0.0, 1.0)]]:
		if one[2] > 0.0: pic("spout_volt", f, one[0], Color(1, 1, 1, a * one[2]), one[1], false, true);pic("spray_volt", f, one[0] + Vector2(0, 6), Color(1, 1, 1, a * one[2]), one[1], false, true)
	if r > 0.0: for i in 2 + int(r) * 2: pic("tentacle", int(t * 7.0 + i * 3), Vector2([150.0, 246.0, 200.0, 268.0, 122.0, 226.0][i], w + 6.0 - 4.0 * sin(t * 1.3 + i)), Color(0.86, 0.72, 1.0, a), [1.15, 1.5, 0.9, 1.0, 0.8, 1.2][i] * (0.9 + 0.12 * r), i % 2 == 0, true)
	_waves(a, t, w, v, Color("3a1a64"), Color("a070d8"), 20.0 + 6.0 * r)
	_rain(a, t, w, v, 420.0, 250.0, Color(0.95, 0.76, 1.0, 0.70))
	_bolts(a, t, w, v, 1.9 - r * 0.35, Color("ffc8ff"), 0.1);_bolts(a, t, w, v, 2.7 - r * 0.5, Color("b8a0ff"), 0.6)
	for i in 24: var q := fposmod(t * (0.7 + noise(i)) + noise(i * 2.0), 1.0);box(Rect2(lerpf(v.x + 30.0, -60.0, q), w + 24.0 + noise(i * 1.3) * (v.y - w - 130.0), 16.0 + 22.0 * noise(i * 4.0), 0.75), Color(0.86, 0.66, 1.0, a * 0.55 * sin(q * PI)))

## 심해 사무실: 정전. 붉게 물든 서류와 불빛 알갱이만 떠다닌다(어둠 속의 눈은 boss_show.gd가 그린다)
func _abyss(a: float, r: float, t: float, w: float, v: Vector2) -> void:
	if back: return
	for i in 9: pic("paper", int(t * 3.0 + i), Vector2(v.x * noise(i * 2.1) + sin(t * 0.7 + i) * 14.0, w - 22.0 - fposmod(t * 9.0 + 170.0 * noise(i), 170.0)), Color(0.72, 0.30, 0.26, a * 0.8), 0.8)
	for i in 34: var q := fposmod(t * 0.05 * (0.5 + noise(i)) + noise(i * 1.7), 1.0);pic("mote", 8 + int(t * 5.0 + i) % 4, Vector2(v.x * noise(i * 4.3) + sin(t * 0.8 + i) * 9.0, lerpf(v.y, w, q)), Color(0.75, 1.0, 0.45, a * 0.7 * sin(q * PI)), 0.8)

## 우주 바다: 블랙홀이 행성과 바다를 함께 삼킨다
func _void(a: float, r: float, t: float, w: float, v: Vector2) -> void:
	if back: return
	var hub: Vector2 = show_ref.hub;var f := int(t * 13.0);var k := (w - hub.y) / 252.0 * 1.17;pic("spout_water", f, Vector2(hub.x + 2.0, w - 4.0), Color(0.92, 0.66, 1.0, a * 0.92), k, false, true);pic("spray_water", f, Vector2(hub.x + 2.0, w + 2.0), Color(0.90, 0.74, 1.0, a), 0.62, false, true);_waves(a, t, w, v, Color("2a1650"), Color("8a68c8"), 9.0 + 5.0 * r);pic("hole", int(t * 14.0), hub, Color(1, 1, 1, a), (1.45 + 0.28 * r) * (0.3 + 0.7 * a))
	for i in 90 + int(r) * 30:      # 별과 돌과 바닷물이 소용돌이치며 끌려간다
		var q := fposmod(t * (0.16 + 0.16 * noise(i)) * (1.0 + 0.3 * r) + noise(i * 1.3), 1.0);var sea := i % 3 == 0;var from := Vector2(v.x * noise(i * 2.9), w - 2.0) if sea else hub + Vector2(cos(noise(i) * TAU), sin(noise(i) * TAU)) * (170.0 + 60.0 * noise(i * 7.0))
		var d := from - hub;var p := hub + d.rotated(2.6 * q * q) * (1.0 - q);var ink: Color = Color("8fd0ff") if sea else [Color("ffd9a0"), Color("ff9a5a"), Color("c88cff")][i % 3]
		if p.y < w and p.distance_to(hub) > 24.0: bit(p, 2.25 if i % 7 == 0 else 1.5 if i % 2 else 0.75, Color(ink, a * minf(1.0, q * 5.0)))
	for i in 6 + int(r) * 3: var q := fposmod(t * 0.09 * (0.7 + noise(i * 2.0)) + noise(i * 3.0), 1.0);var d := Vector2(150.0 - 300.0 * noise(i), 190.0).rotated(1.7 * q);pic("shard", 8 + i % 4, hub + d * (1.0 - q), Color(0.80, 0.66, 1.0, a * minf(1.0, q * 4.0)), 2.2 * (1.0 - 0.7 * q))

## 침식 지대: 풍경이 조각조각 떨어져 나간다
func _erosion(a: float, r: float, t: float, w: float, v: Vector2) -> void:
	if back: return
	for i in 30 + int(r) * 16:
		var q := fposmod(t * (0.06 + 0.09 * noise(i)) + noise(i * 1.7), 1.0);var s := [6.0, 9.0, 13.5, 18.0][i % 4] as float;var p := (Vector2(v.x * noise(i * 2.3), lerpf(v.y, 50.0, q)) / 1.5).floor() * 1.5;var on := a * clampf(minf(q * 6.0, (1.0 - q) * 4.0), 0.0, 1.0)
		if p.x < 118.0 and p.y > w - 110.0 and p.y < w + 4.0: continue      # 낚시꾼 자리
		box(Rect2(p, Vector2(s, s)), Color([Color("06242c"), Color("bdf3ec"), Color("2c8f96")][i % 3], on * [0.92, 0.55, 0.75][i % 3]));box(Rect2(p, Vector2(s, 0.75)), Color(0.80, 1.0, 0.96, on));box(Rect2(p, Vector2(0.75, s)), Color(0.80, 1.0, 0.96, on * 0.7))

## 오류 구역: 오류 창이 끝없이 뜬다
const WORDS := ["오류", "응답 없음", "주인을 찾을 수 없음", "저장되지 않음", "출구 없음", "다시 시도", "0으로 나눔"]
func _error(a: float, r: float, t: float, w: float, v: Vector2) -> void:
	if back: return
	for i in 5 + int(r) * 4:
		var life := 2.6 + 1.6 * noise(i);var beat := t / life + noise(i * 1.3);var k := floorf(beat);var u := beat - k;var s := Vector2(74.0 + 26.0 * noise(i + k), 34.0);var p := Vector2((v.x - 60.0) * noise(i * 2.9 + k * 1.1) - 6.0, 96.0 + (v.y - 260.0) * noise(i * 4.7 + k * 2.3)).round()
		if u > 0.92 or p.x < 112.0 and p.y > w - 150.0 and p.y < w + 6.0: continue
		var pop := minf(1.0, u * life / 0.10);s.y *= pop;var on := a * (0.93 if fmod(u * 40.0, 7.0) > 0.4 else 0.4)
		for g in 3 if i % 3 == 0 else 1: _window(p + Vector2(g, g) * 5.0, s, WORDS[int(noise(i * 1.9 + k) * 6.99)], on, pop >= 1.0)
func _window(p: Vector2, s: Vector2, word: String, a: float, full: bool) -> void:
	box(Rect2(p + Vector2(2, 2), s), Color(0, 0, 0, a * 0.5));box(Rect2(p, s), Color(0.05, 0.05, 0.09, a));box(Rect2(p + Vector2.ONE, s - Vector2(2, 2)), Color(0.78, 0.80, 0.84, a));box(Rect2(p + Vector2.ONE, Vector2(s.x - 2.0, minf(9.0, s.y - 2.0))), Color(0.80, 0.10, 0.36, a))
	if not full: return
	box(Rect2(p.x + s.x - 9.0, p.y + 2.5, 6.0, 6.0), Color(0.92, 0.92, 0.95, a));box(Rect2(p.x + s.x * 0.5 - 13.0, p.y + s.y - 9.5, 26.0, 7.0), Color(0.58, 0.60, 0.66, a))
	var font: Font = show_ref.game.fonts[0];draw_set_transform(p + Vector2(s.x * 0.5, 21.0), 0.0, Vector2.ONE * 0.25);var wide := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x;draw_string(font, Vector2(-wide * 0.5, 0), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(0.08, 0.08, 0.12, a));draw_set_transform(Vector2.ZERO)

## 정전 구역: 주인의 숨결마다 빛 고리가 번지고, 온 물에 불빛이 떠오른다
func _blackout(a: float, r: float, t: float, w: float, v: Vector2) -> void:
	if back: return
	var inks := [Color("62f5b4"), Color("7fe4ff"), Color("ffd257"), Color("ff6ac0")]
	for i in 46 + int(r) * 26:
		var q := fposmod(t * 0.06 * (0.5 + noise(i)) * (1.0 + 0.5 * r) + noise(i * 1.7), 1.0);var p := Vector2(v.x * noise(i * 4.3) + sin(t * 0.8 + i) * 9.0, lerpf(v.y, w + 4.0, q));var ink: Color = inks[i % 4];var s: float = [0.75, 1.5, 2.25][i % 3];var on := a * sin(q * PI) * (0.55 + 0.45 * sin(t * 3.0 + i * 1.9))
		bit(p - Vector2(s, s), s * 3.0, Color(ink, on * 0.20));bit(p, s, Color(ink, on))
	var hub: Vector2 = show_ref.fish_at(show_ref.game);var n := 44
	for i in 3 + int(r):      # 물결처럼 번지는 빛 고리
		var q := fposmod(t * 0.42 + i / float(3 + int(r)), 1.0)
		for j in n: var g := TAU * j / n;var p := hub + Vector2(cos(g) * 190.0, sin(g) * 150.0) * q;if p.y > w + 3.0: bit(p, 1.5, Color(0.55, 1.0, 0.88, a * 0.55 * (1.0 - q)))

## 해구: 절벽이 떨리며 돌이 쏟아지고, 벽 곳곳이 눈을 뜬다
func _trench(a: float, r: float, t: float, w: float, v: Vector2) -> void:
	if back: return
	for i in 26 + int(r) * 16:
		var q := fposmod(t * (0.16 + 0.14 * noise(i)) * (1.0 + 0.35 * r) + noise(i * 1.3), 1.0);var side := i % 2 == 0;var s: float = [1.5, 3.0, 4.5, 6.75][i % 4];var p := Vector2((40.0 if side else v.x - 40.0) + (noise(i * 2.9) - 0.5) * 74.0 + (18.0 if side else -18.0) * q, lerpf(w - 10.0, v.y + 10.0, q * q))
		box(Rect2(p, Vector2(s, s)), Color(Color("1c4a56").lerp(Color("4c8a92"), noise(i * 5.0)), a * 0.95));box(Rect2(p, Vector2(s, 0.75)), Color(0.65, 0.95, 0.95, a * 0.6))
	for i in 5 + int(r) * 3:
		var beat := t / (3.0 + 2.0 * noise(i)) + noise(i * 2.0);var k := floorf(beat);var u := beat - k;var open := clampf(minf(u * 7.0, (0.85 - u) * 7.0), 0.0, 1.0);if open <= 0.0: continue
		var at := Vector2(18.0 + 34.0 * noise(i * 3.3 + k) if i % 2 else v.x - 18.0 - 34.0 * noise(i * 3.3 + k), lerpf(w + 40.0, v.y - 90.0, noise(i * 5.9 + k)));draw_texture_rect_region(EYES, Rect2(((at - Vector2(30.0, 17.0)) * 4.0).round() * 0.25, Vector2(60.0, 33.0)), show_ref.eye_cell(open, Vector2(80, 44)), Color(1, 1, 1, a))
const EYES := preload("res://art/deep/eye_s.png")

## 백룸: 불이 깜빡일 때마다 누군가 가까워진다
func _rooms(a: float, r: float, t: float, w: float, v: Vector2) -> void:
	if back: return
	var near := fposmod(floorf(t / 2.4), 4.0)
	for i in 1 + int(r) * 2: var x: float = [186.0, 142.0, 240.0, 212.0, 164.0][i];pic("figure_1", 0, Vector2(x + (near - 1.5) * 4.0, w - 58.0 + (near + i % 3) * 13.0), Color(1, 1, 1, a), 0.9 + 0.32 * near + 0.2 * (i % 2), i % 2 == 1, true)

## 태고의 바다: 불덩이가 쏟아지고 화산이 뿜는다. 물속에서는 거대한 갈비뼈가 양쪽에서 조여 든다
func _primal(a: float, r: float, t: float, w: float, v: Vector2) -> void:
	if back: return
	var epoch = show_ref.game.epoch;var at: Vector2 = epoch.life.position + epoch.life.CRATER * epoch.life.scale.x
	for i in 40 + int(r) * 18:      # 용암 분수
		var q := fposmod(t * (0.55 + 0.25 * noise(i)) + noise(i * 1.7), 1.0) * 1.9;var n := noise(i * 2.3) - 0.5;var p := at + Vector2(n * 110.0 * q, -(118.0 + 60.0 * noise(i * 3.1) + 22.0 * r) * q + 96.0 * q * q);if p.y > w - 54.0: continue
		var s: float = [1.5, 2.25, 3.0][i % 3];bit(p, s, Color(1.0, 0.80 - 0.18 * q, 0.34 - 0.10 * q, a * clampf(1.9 - q, 0.0, 1.0)))
	for i in 5 + int(r) * 3:      # 떨어지는 불덩이
		var beat := t / (1.7 + 1.3 * noise(i)) + noise(i * 2.9);var k := floorf(beat);var q := (beat - k) * 1.5;if q > 1.25: continue
		var hit := Vector2(v.x * noise(i * 5.3 + k * 1.9), w - 6.0);var p := hit + Vector2(150.0, -330.0) * (1.0 - minf(q, 1.0))
		if q < 1.0:
			for j in 15: bit(p + Vector2(150.0, -330.0) * 0.016 * j + Vector2(noise(j + k) - 0.5, noise(j * 2.0 + k) - 0.5) * j * 0.8, maxf(0.75, 5.25 - j * 0.34), Color(1.0, 0.94 - 0.055 * j, 0.62 - 0.045 * j, a * (1.0 - j / 15.0)))
		else:
			var u := (q - 1.0) / 0.25;for j in 16: var g := PI + PI * (j + 0.5) / 16.0;bit(hit + Vector2(cos(g) * 30.0, sin(g) * 34.0) * u, 2.25, Color(1.0, 0.80, 0.42, a * (1.0 - u)))
			for j in 20: bit(hit + Vector2((j - 9.5) * 3.4 * u, 0), 1.5, Color(1.0, 0.92, 0.70, a * (1.0 - u)))
	for i in 46 + int(r) * 24:      # 물속에서 피어오르는 불씨
		var q := fposmod(t * 0.10 * (0.5 + noise(i)) * (1.0 + 0.4 * r) + noise(i * 1.7), 1.0);var p := Vector2(v.x * noise(i * 4.3) + sin(t * 1.1 + i) * 8.0, lerpf(v.y, w + 5.0, q));bit(p, [0.75, 1.5, 2.25][i % 3], Color(1.0, 0.70 - 0.25 * q, 0.28, a * sin(q * PI)))
	var squeeze := 9.0 * sin(t * 1.3) + 11.0 * r
	for i in 3:      # 조여 드는 갈비뼈
		var y0 := w + 84.0 + i * 98.0
		for side in [0, 1]:
			for j in 34:
				var u := j / 33.0;var x := -10.0 + (62.0 + squeeze * (0.6 + 0.4 * sin(t * 0.9 + i))) * sin(u * PI * 0.60);var p := Vector2(x if side == 0 else v.x - x, y0 + 54.0 - 104.0 * u + 24.0 * u * u);var s := lerpf(8.25, 2.25, pow(u, 1.2))
				box(Rect2(p - Vector2(s, s) * 0.5 - Vector2(0.75, 0.75), Vector2(s + 1.5, s + 1.5)), Color(0.10, 0.03, 0.05, a))
			for j in 34:
				var u := j / 33.0;var x := -10.0 + (62.0 + squeeze * (0.6 + 0.4 * sin(t * 0.9 + i))) * sin(u * PI * 0.60);var p := Vector2(x if side == 0 else v.x - x, y0 + 54.0 - 104.0 * u + 24.0 * u * u);var s := lerpf(8.25, 2.25, pow(u, 1.2))
				box(Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s)), Color(Color("7c5238").lerp(Color("c89a6c"), 0.35 + 0.4 * u), a));box(Rect2(p - Vector2(s, s) * 0.5, Vector2(s, s * 0.42)), Color(Color("f4dcb0"), a * 0.92))

## 멈춘 미래: 주인 둘레로 커다란 시계가 돌다 멈추기를 되풀이하고, 비와 번개도 그 박자에 묶인다
func _halted(a: float, r: float, t: float, w: float, v: Vector2) -> void:
	if back: return
	var rate := 0.9 + 0.5 * r;var n := floorf(t * rate);var q := clampf(fposmod(t * rate, 1.0) / 0.32, 0.0, 1.0);var step := n + q * q * (3.0 - 2.0 * q);var go := 1.0 - absf(q * 2.0 - 1.0) if q < 1.0 else 0.0
	var hub: Vector2 = show_ref.fish_at(show_ref.game);var long := 118.0;var cy := Color(0.50, 0.93, 1.0);var pk := Color(1.0, 0.46, 0.78)
	for i in 60:      # 눈금
		var g := TAU * i / 60.0;var big := i % 5 == 0
		for j in (7 if big else 3): var p := hub + Vector2(sin(g), -cos(g)) * (long - j * 1.6);if p.y > w + 3.0: bit(p, 2.25 if big else 1.5, Color(cy if big else cy.darkened(0.25), a * (0.80 if big else 0.5)))
	for ring: float in [long + 6.0, long * 0.62]:
		for i in 150: var g := TAU * i / 150.0;var p := hub + Vector2(sin(g), -cos(g)) * ring;if p.y > w + 3.0 and i % 15 != int(fposmod(step, 15.0)): bit(p, 0.75, Color(cy, a * 0.55))
	for h in [[TAU / 12.0, 0.92, 1.5, pk], [TAU / 60.0 * 3.0, 0.58, 2.25, Color(0.92, 1.0, 1.0)]]:      # 바늘. 거꾸로 돈다
		var g: float = -step * h[0] - 0.5;for j in int(long * h[1] / 1.5): var p := hub + Vector2(sin(g), -cos(g)) * j * 1.5;if p.y > w + 3.0: bit(p, h[2], Color(h[3], a * 0.72))
	for i in 90 + int(r) * 40:      # 박자마다 한 칸씩 떨어지는 비
		var fall := 46.0 + 30.0 * noise(i * 1.3);var y := fposmod(noise(i * 2.9) * (w + 30.0) + step * fall, w + 30.0) - 20.0;var x := fposmod(noise(i * 4.7) * (v.x + 30.0) - step * fall * 0.2, v.x + 30.0) - 15.0;var tall := 3.0 + 15.0 * go;if y > w - 3.0: continue
		box(Rect2(x, y - tall, 0.75, tall), Color(0.66, 0.90, 1.0, a * 0.55));if go == 0.0: bit(Vector2(x, y), 1.5, Color(0.92, 1.0, 1.0, a * 0.8))
	for i in 2 + int(r): pic("bolt", int(n * 1.7 + i * 2.0) % 5, Vector2(v.x * (0.20 + 0.60 * noise(n + i * 3.1)), w * 0.36), Color(0.72, 0.94, 1.0, a * (0.34 + 0.66 * go)), 1.0, noise(n * 2.0 + i) > 0.5)
	for i in 30 + int(r) * 16:      # 부서진 시간 조각
		var k := step * 0.045 * (0.6 + noise(i)) + noise(i * 1.7);var u := k - floorf(k);var p := Vector2(v.x * noise(i * 4.3), lerpf(v.y, w + 5.0, u));var s: float = [1.5, 2.25, 3.0][i % 3];box(Rect2(p, Vector2(s, s)), Color((cy if i % 2 else pk), a * 0.8 * sin(u * PI)));box(Rect2(p, Vector2(s, 0.75)), Color(1, 1, 1, a * 0.7 * sin(u * PI)))
