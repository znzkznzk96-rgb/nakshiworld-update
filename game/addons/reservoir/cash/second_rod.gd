extends RefCounted
# 두 번째 낚싯대(다이아 장비, 2.47): 물가 끝 받침대에 세워 둔 한 대. 낚시터에 있는 동안만 기다리고, 물면 방울이 울린다. 누르면 건진다.
# 만나 본 물고기 가운데 ★2·유니크까지만 문다. 미끼·파츠·펫 덕은 보지 않고 어장 물고기를 한 마리 쓴다. 주인과 처음 보는 물고기는 손에 든 낚싯대에만 온다.
const EVERY := 75.0        # 건진 뒤 다음 방울까지(초). 하루 3시간 손님의 진도를 재서 정했다
const TOP_STAR := 1
const TOP_GRADE := 2
const HUSH := 0.3          # 건진 손가락이 이어서 던지거나 챔질하지 않게
# 낚시터마다 [받침대 x, 받침대 바닥, 대 끝 x, 대 끝, 찌 x]. 높이는 앉은 자리(SURF)에서 잰다
const SEAT := [[125, 0, 142, -23, 144], [131, 0, 147, -22, 149], [138, 12, 153, -10, 159], [112, -4, 133, -27, 136], [106, 0, 120, -20, 132], [103, 0, 118, -23, 123]]
const INK := Color("1c1016")
var fish := {}             # 매달려 있는 물고기
var left := EVERY          # 다음 방울까지
var rang := -99.0          # 울리기 시작한 때와 마지막으로 소리 낸 때(화면 시계)
var chimed := -99.0
var rings := 0              # 한 마리에 세 번까지만 소리 낸다. 보관통이 차서 오래 매달아 둘 수도 있다
var took := -99.0          # 건진 때와 건진 물고기(날아가는 모습)
var got := {}
var from := Vector2.ZERO

func serialize() -> Dictionary: return {"fish": fish.duplicate(true), "left": left}
func restore(d) -> void:
	fish = {};left = EVERY
	if not d is Dictionary: return
	left = clampf(float(d.get("left", EVERY)), 0.0, EVERY * 1.3);var f = d.get("fish", {})
	if f is Dictionary and int(f.get("sp", -1)) in range(200) and int(f.get("star", -1)) in range(TOP_STAR + 1) and int(f.get("grade", -1)) in range(TOP_GRADE + 1) and float(f.get("w", 0)) > 0.0: fish = f.duplicate(true)
func shown(m) -> bool: return m.dia.on("rod") and m.scene == "fish" and not m.rooms.active and not m.erosion.inside(m) and not m.lab.active and m.TUT.get("done", false) and not m.tour.active(m)
static func known(m, sp: int) -> bool: return m.DEX.has(m.fish_key(sp)) or m.catch_counts.get(m.fish_key(sp), []).any(func(n): return int(n) > 0)
func make(m) -> Dictionary:
	var r: int = m.active_region;var stars: Array = (m.STAR_P if r == 0 else m.OTHER_REGION_STAR_P).duplicate();var grades: Array = (m.GRADE_P if r == 0 else m.OTHER_REGION_GRADE_P).duplicate();var pools: Array = []
	for i in 5:
		pools.append([] if i > TOP_STAR else m.CATALOG.by_star(r, i).filter(func(sp): return known(m, sp)));if pools[i].is_empty(): stars[i] = 0.0
		if i > TOP_GRADE: grades[0] += grades[i];grades[i] = 0.0
	if stars.max() <= 0.0: return {}
	var star: int = m.pick(stars);var grade: int = m.pick(grades);var sp: int = pools[star].pick_random();var lf: float = m.roll_lf(sp)
	return {"sp": sp, "star": star, "grade": grade, "len": float(m.FISH_LEN[sp]) * lf, "w": float(m.W_BASE[star]) * pow(lf, 3) * float(m.W_GRADE[grade]), "price": m.fish_price(sp, star, grade, lf), "shoulder": false}
## 낚시터에서 매 순간. 창이 떠 있는 동안에는 불리지 않는다
func update(m, dt: float) -> void:
	if not shown(m): return
	if not fish.is_empty():
		if rings < 3 and m.ui_clock - chimed > 9.0 and m.S.get("phase", "") in ["idle", "wait"]: _chime(m, -13.0)
		return
	left -= dt;if left > 0.0 or m.pond_stock < 1.0: return
	fish = make(m);if fish.is_empty(): left = 10.0;return
	m.pond_stock -= 1.0
	if not m._save_game(): m.pond_stock += 1.0;fish = {};left = 30.0;return
	rang = m.ui_clock;rings = 0;_chime(m, -8.0);m.buzz([20, 40, 20])
func _chime(m, db: float) -> void: chimed = m.ui_clock;rings += 1;m.audio_feedback.sound(m, "dia_bell", db, randf_range(0.97, 1.05))
## 건진다. 자리가 없으면 그대로 매달려 있다
func take(m) -> bool:
	if fish.is_empty(): return false
	if m.bag_weight() + float(fish.w) > m.bag_cap() + 0.00001: m.show_tip("", "보관통에 자리가 없어요. 비우면 건질 수 있어요");m.play("ui");return false
	var bag: Array = m.bag.duplicate(true);var dex: Dictionary = m.DEX.duplicate(true);var counts: Dictionary = m.catch_counts.duplicate(true);var f := fish;var key: String = m.fish_key(int(f.sp))
	m.bag.append(f.duplicate(true));var seen: Array = m.DEX.get(key, []).duplicate();if int(f.grade) not in seen: seen.append(int(f.grade))
	m.DEX[key] = seen;var n: Array = m.catch_counts.get(key, [0, 0, 0, 0, 0]).duplicate();n[int(f.grade)] += 1;m.catch_counts[key] = n;fish = {};left = EVERY * randf_range(0.8, 1.2)
	if not m._save_game(): m.bag = bag;m.DEX = dex;m.catch_counts = counts;fish = f;m.show_toast("저장하지 못했어요. 다시 눌러 주세요", Color("ffdc96"));return false
	got = f;took = m.ui_clock;from = Vector2(SEAT[m.active_region][4], m.WATER + m.oy);m.play("splash_s", -4.0);m.audio_feedback.sound(m, "ct_pop", -9.0, 1.1);m.buzz([30, 30, 60]);return true
## 방울·대·찌를 다 덮는 넉넉한 자리
func area(m) -> Rect2:
	var s: Array = SEAT[m.active_region];return Rect2(float(s[0]) - 26.0, m.SURF + m.oy + float(s[3]) - 28.0, 92.0, m.WATER - m.SURF - float(s[3]) + 46.0)
## 눌렀을 때. 입질이 시작된 뒤의 누름은 모두 챔질이다
func press(m, p: Vector2) -> bool:
	if not shown(m) or not (m.S.get("phase", "") == "idle" or m.S.get("phase", "") == "wait" and m.clock < float(m.S.biteAt)): return false
	if m.ui_clock - took < HUSH: return true
	if fish.is_empty() or not area(m).has_point(p): return false
	take(m);return true

# ── 그리기: 받침대와 대는 낚시꾼 묶음에(고양이 뒤), 줄과 찌는 물 위에
func _wag(m) -> float: return 0.0 if fish.is_empty() else (0.5 + 0.5 * sin((m.ui_clock - rang) * 21.0)) * (1.0 if fposmod(m.ui_clock - rang, 1.5) < 0.8 else 0.25)
func tip(m) -> Vector2: var s: Array = SEAT[m.active_region];return Vector2(s[2], m.SURF + float(s[3]) + roundf(_wag(m) * 3.0 + (2.0 if not fish.is_empty() else 0.0)))
func scene(m, tint: Color) -> void:
	if not shown(m.host): return
	var z: float = m.angler_zoom;m.draw_set_transform(Vector2(m.PX, m.SURF + m.oy) * (1.0 - z) + Vector2(0, m.oy) * z, 0.0, Vector2(z, z))
	var s: Array = SEAT[m.active_region];var x := float(s[0]);var y: float = m.SURF + float(s[1]);var end := tip(m.host);var fork := y - 11.0
	# 갈래 받침대
	m.draw_rect(Rect2(x - 2, fork - 1, 5, y - fork + 1), INK * tint);m.draw_rect(Rect2(x - 1, fork, 3, y - fork), Color("a3653a") * tint);m.draw_rect(Rect2(x - 1, fork, 1, y - fork), Color("d29a5c") * tint);m.draw_rect(Rect2(x + 1, fork, 1, y - fork), Color("6e4022") * tint)
	for q in [[-3, -3], [-4, -5], [3, -3], [4, -5]]: m.draw_rect(Rect2(x + q[0] - 1, fork + q[1] - 1, 3, 4), INK * tint)
	for q in [[-2, -2, "a3653a"], [-3, -3, "d29a5c"], [-4, -5, "d29a5c"], [2, -2, "8a522c"], [3, -3, "8a522c"], [4, -5, "a3653a"]]: m.draw_rect(Rect2(x + q[0], fork + q[1], 1, 2), Color(q[2]) * tint)
	# 대: 손잡이에서 받침대를 지나 끝으로. 물면 끝이 휘청인다
	var rest := Vector2(x, fork - 4.0);var butt := rest + (rest - Vector2(end.x, m.SURF + float(s[3]))) * 0.8;butt.y = minf(butt.y, y - 2.0);var cells: Array[Vector2] = []
	for i in 61:
		var u := i / 60.0;var p := butt.lerp(rest, u / 0.44) if u < 0.44 else rest.lerp(end, (u - 0.44) / 0.56) + Vector2(0, -2.0 * sin(PI * (u - 0.44) / 0.56));p = p.round()
		if cells.is_empty() or p != cells[-1]: cells.append(p)
	for i in range(cells.size() - 2, 0, -1): if (cells[i + 1] - cells[i - 1]).abs() == Vector2.ONE: cells.remove_at(i)
	var n := cells.size()
	for i in n: var fat := 2 if i < n * 0.86 else 1;m.draw_rect(Rect2(cells[i] - Vector2(1, 0), Vector2(3, fat)), INK * tint);m.draw_rect(Rect2(cells[i] - Vector2(0, 1), Vector2(1, fat + 2)), INK * tint)
	for i in n:      # 위는 밝고 아래는 그늘진 두 줄. 끝은 한 줄로 가늘어진다
		var tone: Array = ["c08850", "7a4c2c"] if i < n * 0.32 else ["ff7a62", "b8322e"] if i % 9 < 2 else ["f4faff", "8fb0d0"]
		m.draw_rect(Rect2(cells[i], Vector2.ONE), Color(tone[0]) * tint);if i < n * 0.86: m.draw_rect(Rect2(cells[i] + Vector2(0, 1), Vector2.ONE), Color(tone[1]) * tint)
	# 방울
	var b: Vector2 = cells[clampi(n - 7, 0, n - 1)];var k := 0 if fish.is_empty() else 1 + int(fposmod((m.ui_clock - rang) * 9.0, 2.0)) if _wag(m.host) > 0.12 or fposmod(m.ui_clock, 0.3) < 0.15 else 0
	m.draw_texture_rect_region(m.host.desk.sheet("bell"), Rect2(b + Vector2(-6, 1), Vector2(13, 8)), Rect2(13 * k, 0, 13, 8), tint)
	m.draw_set_transform(Vector2(0, m.oy))
func line(m) -> void:
	if not shown(m): return
	var z: float = m.angler_zoom;var pivot := Vector2(m.PX, m.SURF);var a := pivot + (tip(m) + Vector2(0, 1) - pivot) * z;var s: Array = SEAT[m.active_region];var x := float(s[4]);var on := not fish.is_empty();var dip := (1.0 + 2.0 * _wag(m)) if on else sin(m.clock * 1.9) * 0.6;var y: float = roundf(m.WATER + dip)
	m._line(a, Vector2(x, y - 5.0), Color(1, 1, 1, 0.62))
	if on: m._ripple(x, 6.0 + fposmod((m.ui_clock - rang) * 9.0, 12.0), 0.5 * (1.0 - fposmod((m.ui_clock - rang) * 9.0, 12.0) / 12.0));var w := 20.0;var pic: Texture2D = m.fish_tex[int(fish.sp)];var h := w * pic.get_height() / pic.get_width();m.draw_texture_rect(pic, Rect2((Vector2(x - w * 0.5 + sin(m.ui_clock * 7.0) * 2.0, m.WATER + 10.0 + dip - h * 0.5)).round(), Vector2(w, h)), false, Color(0.10, 0.16, 0.26, 0.62))
	for q in [[-2, -5, 5, 8, INK], [-1, -6, 3, 1, INK], [-1, -4, 3, 3, Color("ffb02e")], [-1, -4, 1, 2, Color("ffe08a")], [-1, -1, 3, 3, Color("fff6df")]]:
		var r := Rect2(x + q[0], y + q[1], q[2], q[3]);var above := r.intersection(Rect2(0, 0, 270, m.WATER));if above.has_area(): m.draw_rect(above, q[4])
		var under := r.intersection(Rect2(0, m.WATER, 270, 99));if under.has_area(): m.draw_rect(under, Color(q[4]) * Color(0.28, 0.4, 0.55, 0.8))
## 말풍선과, 건진 물고기가 보관통으로 날아가는 모습
func draw_ui(m) -> void:
	var age: float = m.ui_clock - took
	if age < 1.5 and not got.is_empty():
		var u := clampf(age / 0.75, 0.0, 1.0);var to := Vector2(24, m.top_y + 52);var p := from.lerp(to, u * u * (3.0 - 2.0 * u)) + Vector2(0, -54.0 * sin(PI * minf(1.0, u * 1.15)) * (1.0 - u * 0.5));var pic: Texture2D = m.fish_tex[int(got.sp)];var w := lerpf(38.0, 16.0, u * u);var h := w * pic.get_height() / pic.get_width()
		if u < 1.0:
			m._ui_texture_rect(pic, Rect2(p - Vector2(w, h) * 0.5, Vector2(w, h)))
			for i in 6: var d := age - 0.02 * i;if d > 0.0 and d < 0.5: m._ui_rect(Rect2((from + Vector2((i - 2.5) * 34.0 * d, -92.0 * d + 210.0 * d * d)).round(), Vector2(2, 2)), Color(0.85, 0.96, 1.0, 1.0 - d * 2.0))
		var words := "%s ★%d" % [m.FISH_NAME[int(got.sp)], int(got.star) + 1];m._text(words, Vector2(clampf(from.x, m._text_w(words, 12) * 0.5 + 6.0, 264.0 - m._text_w(words, 12) * 0.5), roundf(from.y - 16.0 - 12.0 * minf(1.0, age * 2.5))), 12, Color(m.GRADE_C[int(got.grade)] if int(got.grade) > 0 else Color("fff0d1"), clampf((1.5 - age) * 3.0, 0.0, 1.0)), true, 200, true)
	if fish.is_empty() or not shown(m) or m.menu_open or m.S.get("phase", "") not in ["idle", "wait"] or m.S.get("phase", "") == "wait" and m.clock >= float(m.S.biteAt): return
	var words := "딸랑딸랑!";var s: Array = SEAT[m.active_region];var t: float = m.ui_clock - rang;var pop := 1.0 - pow(1.0 - clampf(t / 0.16, 0.0, 1.0), 3.0);var w: float = m._text_w(words, 10) + 14.0      # 오른쪽 로봇의 말풍선(218칸부터)에는 닿지 않게
	var r := Rect2(roundf(minf(float(s[2]) + 6.0, (m.capture_robot.surface_layout(m).bubble.position.x - 4.0 if m.capture_robot.owned else 264.0) - w) + sin(t * 21.0) * _wag(m)), roundf(m.SURF + m.oy + minf(-13.0, float(s[3])) - 17.0 + 4.0 * (1.0 - pop)), w, 18);m._ui_rect(r, Color("593720"));m._ui_rect(r.grow(-1), Color("dfa654"));m._ui_rect(r.grow(-2), Color("fff1ce"))
	m._ui_rect(Rect2(r.position.x + 5, r.end.y, 6, 2), Color("593720"));m._ui_rect(Rect2(r.position.x + 6, r.end.y - 1, 4, 2), Color("fff1ce"));m._ui_rect(Rect2(r.position.x + 7, r.end.y + 1, 2, 1), Color("593720"));m._text(words, r.position + Vector2(7, 13), 10, Color("4a2c18"), false, w)
