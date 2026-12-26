extends RefCounted
# 리듬 몸짓: 박자 두드리기 (사용자 확정 2026-12-04). 링이 줄어 중앙 목표에 닿을 때 탭한다.
# 판정은 S.beh=="beat" 동안만. 성공 시 거리 보너스·장력 감소, 놓치면 장력 상승. 시간은 S.bt 카운트다운(총 길이 TOTAL) 기준.
const COUNT := 4
const BEAT_SEC := 0.75
const LEAD := 0.9
const PERFECT := 0.09
const GOOD := 0.20
const TOTAL := LEAD + (COUNT - 1) * BEAT_SEC + 0.45
const ART := "res://art/rhythm/"
const LIME := Color("cdff54")
const GOLD := Color("ffd166")
# 폭풍 연타: 제한 시간 안에 연타해 게이지를 채운다. 연속 탭 사이가 STORM_GAP 이내면 콤보가 이어진다.
const STORM_LEAD := 0.7
const STORM_RUN := 2.6
const STORM_TOTAL := STORM_LEAD + STORM_RUN
const STORM_TAPS := 14.0
const STORM_GAP := 0.5
var tex := {}
var flashes: Array = []   # {at: clock, kind: 1|2|3}

# 전조 아이콘처럼 UI 레이어에 그려 물고기 위로 보이게 한다 (오프셋 oy 보정)
func blit(m, t: Texture2D, r: Rect2, tile: bool, c: Color) -> void:
	m._ui_texture_rect(t, Rect2(r.position + Vector2(0, _oy(m)), r.size), false, c)

func image(name: String) -> Texture2D:
	if not tex.has(name): tex[name] = load(ART + name + ".png")
	return tex[name]

# 단계별 박자. 2단계는 다섯 번을 빠르게, 3단계는 여섯 번을 엇박으로 두드린다
const GAPS := [[0.75, 0.75, 0.75], [0.6, 0.6, 0.6, 0.6], [0.72, 0.45, 0.45, 0.72, 0.45]]
# 단계별 연타. 2단계부터 중간에 빨갛게 "멈춰!"가 뜬다. 멈추는 자리는 채운 정도로 정해져 있다
const STOPS := [[], [0.5], [0.33, 0.7]]
const STOP_SEC := 0.8
func tier(m) -> int: return clampi(int(m.S.get("tier", 1)), 1, 3)
func total(m) -> float: return target(m, count(m) - 1) + 0.45
func count(m) -> int: return GAPS[tier(m) - 1].size() + 1
func elapsed(m) -> float: return total(m) - float(m.S.get("bt", total(m)))
func target(m, i: int) -> float:
	var at := LEAD
	for k in i: at += GAPS[tier(m) - 1][k]
	return at
func gap(m, i: int) -> float: return BEAT_SEC if i <= 0 else GAPS[tier(m) - 1][i - 1]
func storm_total(m) -> float: return STORM_TOTAL + (STOP_SEC + 0.25) * STOPS[tier(m) - 1].size()
func storm_elapsed(m) -> float: return storm_total(m) - float(m.S.get("bt", storm_total(m)))

func start(m) -> void:
	m.S.beh = "beat";m.S.bt = total(m);m.S.beatJ = [];m.S.beatJ.resize(count(m));m.S.beatJ.fill(0);m.S.beatBonus = false
	flashes.clear();m.buzz([30, 30, 30])

func start_storm(m) -> void:
	m.S.beh = "storm";m.S.bt = storm_total(m);m.S.stormStop = 0.0;m.S.stormStops = STOPS[tier(m) - 1].duplicate();m.S.stormG = 0.0;m.S.stormCombo = 0;m.S.stormBest = 0
	m.S.stormLast = -9.0;m.S.stormClk = m.clock;m.S.stormDone = false;m.S.stormDownAt = -9.0
	flashes.clear();numfx.clear();m.buzz([30, 30, 30])

func is_rhythm(m) -> bool: return str(m.S.get("beh", "")) in ["beat", "storm"]

func reset() -> void: flashes.clear()

# 0 대기, 1 완벽, 2 좋음, 3 놓침
func judge(m, i: int, kind: int) -> void:
	m.S.beatJ[i] = kind
	flashes.append({"at": m.clock, "kind": kind, "i": i})
	var bonus: float = float(m.S.get("progress_bonus_factor", 1.0))
	if kind == 1:
		m.S.dist = minf(100.0, m.S.dist + 4.0 * bonus);m.S.tension = maxf(0.0, m.S.tension - 10.0);m.play("record", 0.7, 1.3);m.buzz([25])
	elif kind == 2:
		m.S.dist = minf(100.0, m.S.dist + 2.0 * bonus);m.S.tension = maxf(0.0, m.S.tension - 5.0);m.play("record", 0.5, 1.0)
	else:
		m.S.tension += 10.0;m.buzz([90])

func update_storm(m) -> void:
	var dt: float = clampf(m.clock - float(m.S.stormClk), 0.0, 0.1);m.S.stormClk = m.clock
	var e: float = storm_total(m) - float(m.S.get("bt", storm_total(m)))
	if e < STORM_LEAD: return
	if not m.S.stormDone:
		if float(m.S.stormStop) > 0.0: m.S.stormStop = maxf(0.0, float(m.S.stormStop) - dt);m.S.stormLast = m.clock;return
		if m.clock - float(m.S.stormLast) > 0.25: m.S.stormG = maxf(0.0, float(m.S.stormG) - 0.35 * dt)
		if m.clock - float(m.S.stormLast) > STORM_GAP: m.S.stormCombo = 0
		if m.S.stormG >= 1.0:
			m.S.stormDone = true;m.S.bt = minf(float(m.S.bt), 0.5)
			m.S.dist = minf(100.0, m.S.dist + 8.0 * float(m.S.get("progress_bonus_factor", 1.0)));m.S.tension = maxf(0.0, m.S.tension - 15.0)
			m.S.stormDownAt = m.clock;m.shake_t = 0.2
			m.show_toast("폭풍 연타! +8", Color("ffd166"), true);m.play("record", 0.8, 1.4);m.buzz([40, 30, 60])
		elif e > storm_total(m) - 0.12:
			m.S.stormDone = true;m.S.tension += 8.0;m.buzz([90])

func press_storm(m) -> bool:
	var e: float = storm_total(m) - float(m.S.get("bt", storm_total(m)))
	if e < STORM_LEAD - 0.15 or m.S.stormDone: return false
	var bonus: float = float(m.S.get("progress_bonus_factor", 1.0))
	if float(m.S.stormStop) > 0.0:      # 멈추라는데 두드리면 줄이 팽팽해진다. 뜨자마자 눌린 손은 봐준다
		if float(m.S.stormStop) < STOP_SEC - 0.35: m.S.tension += 7.0;m.S.stormG = maxf(0.0, float(m.S.stormG) - 0.04);m.S.stormCombo = 0;m.buzz([90])
		return true
	m.S.stormCombo = (int(m.S.stormCombo) + 1) if m.clock - float(m.S.stormLast) <= STORM_GAP else 1
	m.S.stormBest = maxi(int(m.S.stormBest), int(m.S.stormCombo))
	var cb: int = int(m.S.stormCombo)
	if cb == 5 or cb == 10 or cb == 15:
		m.shake_t = 0.12;m.play("record", 0.8, 1.2 + 0.1 * (cb / 5));m.buzz([35])
	m.S.stormLast = m.clock;m.S.stormG = minf(1.0, float(m.S.stormG) + 1.0 / STORM_TAPS)
	if not m.S.stormStops.is_empty() and float(m.S.stormG) >= m.S.stormStops[0]: m.S.stormStops.pop_front();m.S.stormStop = STOP_SEC;m.buzz([160]);m.shake_t = 0.1
	m.S.dist = minf(100.0, m.S.dist + 0.35 * bonus);m.S.tension = maxf(0.0, m.S.tension - 1.0)
	flashes.append({"at": m.clock, "kind": 1, "i": 0});numfx.append({"at": m.clock, "big": int(m.S.stormCombo) % 5 == 0 and int(m.S.stormCombo) > 0});m.play("record", 0.3, 0.9 + 0.03 * minf(20.0, float(m.S.stormCombo)))
	return true

func update(m) -> void:
	if not is_rhythm(m): return
	if str(m.S.get("beh", "")) == "storm": update_storm(m);return
	if str(m.S.get("beh", "")) != "beat": return
	var e: float = elapsed(m)
	var J: Array = m.S.beatJ
	for i in J.size():
		if J[i] == 0 and e > target(m, i) + GOOD: judge(m, i, 3)
	if not m.S.get("beatBonus", false) and e > target(m, J.size() - 1) + GOOD:
		m.S.beatBonus = true
		var all_hit := true
		for v in J: if v == 0 or v == 3: all_hit = false
		if all_hit:
			m.S.dist = minf(100.0, m.S.dist + 8.0 * float(m.S.get("progress_bonus_factor", 1.0)))
			m.show_toast("박자 완성! +8", Color("fff0b0"), true)

func on_press(m, fresh: bool) -> bool:
	if fresh and str(m.S.get("beh", "")) == "storm": return press_storm(m)
	if not fresh or str(m.S.get("beh", "")) != "beat": return false
	var e: float = elapsed(m)
	var best := -1;var best_d := 99.0
	for i in m.S.beatJ.size():
		if m.S.beatJ[i] != 0: continue
		var d := absf(e - target(m, i))
		if d < best_d: best_d = d;best = i
	if best < 0 or best_d > GOOD: return false
	judge(m, best, 1 if best_d <= PERFECT else 2)
	return true

# 현재 보여줄 박자 번호 (아직 판정 전인 가장 앞 박자)
func current(m) -> int:
	for i in m.S.beatJ.size():
		if m.S.beatJ[i] == 0 and elapsed(m) <= target(m, i) + GOOD: return i
	return -1

const NUM_POS := Vector2(218.0, 128.0)
var numfx: Array = []
var demo_mode := false   # 도감 카드에서는 월드 오프셋(oy)을 쓰지 않는다
func _oy(m) -> float: return 0.0 if demo_mode else float(m.oy)

# 코드로 그리는 도트 링: 행마다 가로 막대로 채워 선명한 픽셀 원을 만든다
func ring_spans(m, c: Vector2, r: float, thick: float, col: Color, top_only: bool = false) -> void:
	var ro: float = r + thick * 0.5;var ri: float = maxf(0.0, r - thick * 0.5)
	var cx: float = roundf(c.x);var cy: float = roundf(c.y) + _oy(m)
	for dy in range(-int(ceil(ro)), int(ceil(ro)) + 1):
		if top_only and dy > 0: break
		var ox: float = sqrt(maxf(0.0, ro * ro - dy * dy))
		var ix: float = sqrt(maxf(0.0, ri * ri - dy * dy)) if absf(dy) < ri else -1.0
		if ro * ro - dy * dy < 0.0: continue
		if ix < 0.0:
			m._ui_rect(Rect2(Vector2(cx - roundf(ox), cy + dy), Vector2(roundf(ox) * 2.0 + 1.0, 1.0)), col)
		else:
			var w: float = roundf(ox) - roundf(ix)
			if w <= 0.0: w = 1.0
			m._ui_rect(Rect2(Vector2(cx - roundf(ox), cy + dy), Vector2(w, 1.0)), col)
			m._ui_rect(Rect2(Vector2(cx + roundf(ix) + 1.0, cy + dy), Vector2(w, 1.0)), col)

# 수축 링 (p: 0 시작 → 1 과녁 도달). 닿기 직전 금색으로 바뀐다
func draw_shrink_ring(m, c: Vector2, p: float) -> void:
	var r: float = lerpf(54.0, 13.0, p)
	var near: float = clampf((p - 0.8) / 0.2, 0.0, 1.0)
	var body: Color = LIME.lerp(GOLD, near)
	var a: float = 0.5 + 0.3 * p
	ring_spans(m, c, r, 7.0, Color(0.02, 0.06, 0.14, 0.5 * a))
	ring_spans(m, c, r, 4.0, Color(body, a))
	ring_spans(m, c, r - 0.5, 1.0, Color(1, 1, 1, 0.6 * a))

# 중앙 과녁: 얇은 금색 링 + 십자 눈금 + 점
func draw_target(m, c: Vector2) -> void:
	ring_spans(m, c, 11.0, 5.0, Color(0.02, 0.06, 0.14, 0.5))
	ring_spans(m, c, 11.0, 2.0, Color(GOLD, 0.85))
	var cx: float = roundf(c.x);var cy: float = roundf(c.y) + _oy(m)
	for d in [Vector2(0, -14), Vector2(0, 14), Vector2(-14, 0), Vector2(14, 0)]:
		m._ui_rect(Rect2(Vector2(cx, cy) + d - Vector2(1, 1), Vector2(3, 3)), Color(0.03, 0.08, 0.16, 0.8))
		m._ui_rect(Rect2(Vector2(cx, cy) + d, Vector2(1, 1)), GOLD)
	m._ui_rect(Rect2(Vector2(cx - 2, cy - 2), Vector2(5, 5)), Color(0.03, 0.08, 0.16, 0.8))
	m._ui_rect(Rect2(Vector2(cx - 1, cy - 1), Vector2(3, 3)), Color(1, 1, 1, 0.95))

func draw_number(m, n: int, center_x: float, y: float, sc: float) -> void:
	var sheet := image("combo-digits" + ("-white" if n < 5 else ("-gold" if n < 10 else ("-cyan" if n < 15 else ""))))
	var s: String = str(n);var w: float = 32.0 * sc * 0.62
	var x: float = center_x - w * s.length() * 0.5 - 3.0 * sc
	for ch in s:
		var d: int = int(ch)
		var src := Rect2(Vector2(d % 4, d / 4) * Vector2(32, 40), Vector2(32, 40))
		m._ui_texture_rect_region(sheet, Rect2(Vector2(x, y + _oy(m)), Vector2(32, 40) * sc), src);x += w

# pixelfx 시트 재생 (frames 고정 격자). age 초 경과 시 30fps
func draw_fx(m, name: String, center: Vector2, age: float, cols: int, fw: int, fh: int, frames: int, sc: float, alpha: float = 1.0) -> void:
	var i: int = int(age * 30.0)
	if i >= frames: return
	var sheet := image("fx/" + name)
	var src := Rect2(Vector2(i % cols, i / cols) * Vector2(fw, fh), Vector2(fw, fh))
	var size := Vector2(fw, fh) * sc
	m._ui_texture_rect_region(sheet, Rect2(center - size * 0.5 + Vector2(0, _oy(m)), size), src, Color(1, 1, 1, alpha))

# 물고기 둘레 보석 14개: 탭마다 하나씩 켜진다 (게이지 대신, 시선이 물고기에 머물게)
# 성공하면 장력 게이지 옆에 초록 화살표가 아래로 흘러내린다
func draw_down_arrows(m) -> void:
	var age: float = m.clock - float(m.S.get("stormDownAt", -9.0))
	if age < 0.0 or age > 0.7: return
	var hud: Vector2 = m.S.get("tensionHud", Vector2.INF)
	if hud == Vector2.INF: return
	for i in 3:
		var a: float = clampf(1.0 - age / 0.7, 0.0, 1.0)
		var y: float = hud.y - 6.0 + age * 26.0 + i * 5.0
		for dx in range(-2, 3):
			m._fish_effect_rect(Rect2(Vector2(hud.x + 48.0 + dx, y + absf(dx) * -1.0 + 2.0).round(), Vector2.ONE), Color(LIME, a))
	if age < 0.25: m._fish_effect_rect(Rect2((hud + Vector2(24, 3)).round() - Vector2(8, 0), Vector2(16, 1)), Color(1, 1, 1, 0.8 * (1.0 - age / 0.25)))

func draw_storm(m, center: Vector2) -> void:
	var e: float = storm_total(m) - float(m.S.get("bt", storm_total(m)))
	var g: float = float(m.S.stormG)
	draw_down_arrows(m)
	if e >= STORM_LEAD and not m.S.stormDone:
		var bob: float = roundf(sin(m.clock * 14.0))
		if float(m.S.get("stormStop", 0.0)) > 0.0: m._text("멈춰!", center + Vector2(0, -52.0 + _oy(m)), 13, Color("ff716a"), true, 80, true)
		else: m._text("연타!", center + Vector2(0, -52.0 + bob + _oy(m)), 13, LIME, true, 80, true)
	var combo: int = int(m.S.stormCombo)
	if combo >= 2:
		var pop: float = 1.0 + 0.45 * maxf(0.0, 1.0 - (m.clock - float(m.S.stormLast)) / 0.12)
		draw_number(m, combo, NUM_POS.x, NUM_POS.y - 6.0 * (pop - 1.0), 0.9 * pop)
	var nk: Array = []
	for f in numfx:
		var age: float = m.clock - float(f.at)
		if age > 0.95: continue
		nk.append(f)
		var nc: Vector2 = NUM_POS + Vector2(0, 18)
		if age < 0.27:
			var off := Vector2(sin(float(f.at) * 77.0), cos(float(f.at) * 41.0)) * 18.0
			draw_fx(m, "hit-spark", nc + off, age, 4, 136, 80, 16, 0.8)
			draw_fx(m, "hit-spark", nc - off, age, 4, 136, 80, 16, 0.7)
		if f.big: draw_fx(m, "crit-hit", nc, age, 5, 216, 136, 28, 0.75)
	numfx = nk
	var keep: Array = []
	for f in flashes:
		var age: float = m.clock - float(f.at)
		if age > 0.27: continue
		keep.append(f)
		var off := Vector2(sin(float(f.at) * 91.0), cos(float(f.at) * 53.0)) * 22.0
		draw_fx(m, "hit-spark", center + off, age, 4, 136, 80, 16, 0.9)
	flashes = keep

func draw(m, center: Vector2) -> void:
	if str(m.S.get("beh", "")) == "storm": draw_storm(m, center);return
	if str(m.S.get("beh", "")) != "beat": return
	var e: float = elapsed(m)
	var i: int = current(m)
	if i >= 0:
		var p: float = clampf((e - (target(m, i) - gap(m, i))) / gap(m, i), 0.0, 1.0)
		draw_shrink_ring(m, center, p)
		draw_target(m, center)
	# 박자 칸: 판정 결과를 보여준다
	var cell := image("gauge_cell")
	var base := center + Vector2(-11.0 * m.S.beatJ.size() + 3.0, 52)
	for k in m.S.beatJ.size():
		var v: int = m.S.beatJ[k]
		var col := Color(1, 1, 1, 0.22)
		if v == 1: col = Color(1, 1, 1, 1)
		elif v == 2: col = Color(0.8, 1, 0.6, 1)
		elif v == 3: col = Color(1.0, 0.45, 0.42, 0.9)
		blit(m, cell, Rect2(base + Vector2(k * 22, 0), Vector2(16, 16)), false, col)
	# 적중 이펙트
	var keep: Array = []
	for f in flashes:
		var age: float = m.clock - float(f.at)
		if age > 0.95: continue
		keep.append(f)
		if int(f.kind) == 3: continue
		if int(f.kind) == 1: draw_fx(m, "crit-hit", center, age, 5, 216, 136, 28, 0.6)
		else: draw_fx(m, "hit-spark", center, age, 4, 136, 80, 16, 0.9)
	flashes = keep

# 몸짓 도감 카드용 데모: 같은 그리기 함수를 쓰되 시간만 카드 프레임에서 가져온다
func draw_demo(m, beh: String, e: float, fish: Vector2, box: Vector2) -> void:
	demo_mode = true
	if beh == "beat":
		var i := 0
		while i < count(m) and e > target(m, i): i += 1
		if i < count(m):
			draw_shrink_ring(m, fish, clampf((e - (target(m, i) - gap(m, i))) / gap(m, i), 0.0, 1.0))
			draw_target(m, fish)
		if i > 0: draw_fx(m, "crit-hit", fish, e - target(m, i - 1), 5, 216, 136, 28, 0.5)
	else:
		var t: float = e - STORM_LEAD
		if t >= 0.0 and float(m.S.get("stormStop", 0.0)) <= 0.0:
			var n: int = int(t * 7.0) + 1
			var since: float = fposmod(t * 7.0, 1.0) / 7.0
			var pop: float = 1.0 + 0.45 * maxf(0.0, 1.0 - since / 0.12)
			draw_number(m, n, box.x + 136.0, box.y + 8.0, 0.7 * pop)
			draw_fx(m, "hit-spark", Vector2(box.x + 136.0, box.y + 24.0) + Vector2(sin(n * 91.0), cos(n * 53.0)) * 14.0, since, 4, 136, 80, 16, 0.7)
			draw_fx(m, "hit-spark", fish + Vector2(sin(n * 37.0), cos(n * 29.0)) * 12.0, since, 4, 136, 80, 16, 0.7)
			if n % 5 == 0: draw_fx(m, "crit-hit", Vector2(box.x + 136.0, box.y + 24.0), since, 5, 216, 136, 28, 0.5)
	demo_mode = false
