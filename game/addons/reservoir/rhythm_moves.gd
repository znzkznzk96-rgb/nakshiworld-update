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
const STORM_GAP := 0.4
var tex := {}
var flashes: Array = []   # {at: clock, kind: 1|2|3}

# 전조 아이콘처럼 UI 레이어에 그려 물고기 위로 보이게 한다 (오프셋 oy 보정)
func blit(m, t: Texture2D, r: Rect2, tile: bool, c: Color) -> void:
	m._ui_texture_rect(t, Rect2(r.position + Vector2(0, m.oy), r.size), false, c)

func image(name: String) -> Texture2D:
	if not tex.has(name): tex[name] = load(ART + name + ".png")
	return tex[name]

func elapsed(m) -> float: return TOTAL - float(m.S.get("bt", TOTAL))
func target(i: int) -> float: return LEAD + i * BEAT_SEC

func start(m) -> void:
	m.S.beh = "beat";m.S.bt = TOTAL;m.S.beatJ = [0, 0, 0, 0];m.S.beatBonus = false
	flashes.clear();m.buzz([30, 30, 30])

func start_storm(m) -> void:
	m.S.beh = "storm";m.S.bt = STORM_TOTAL;m.S.stormG = 0.0;m.S.stormCombo = 0;m.S.stormBest = 0
	m.S.stormLast = -9.0;m.S.stormClk = m.clock;m.S.stormDone = false
	flashes.clear();m.buzz([30, 30, 30])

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
	var e: float = STORM_TOTAL - float(m.S.get("bt", STORM_TOTAL))
	if e < STORM_LEAD: return
	if not m.S.stormDone:
		if m.clock - float(m.S.stormLast) > 0.25: m.S.stormG = maxf(0.0, float(m.S.stormG) - 0.35 * dt)
		if m.clock - float(m.S.stormLast) > STORM_GAP: m.S.stormCombo = 0
		if m.S.stormG >= 1.0:
			m.S.stormDone = true;m.S.bt = minf(float(m.S.bt), 0.5)
			m.S.dist = minf(100.0, m.S.dist + 8.0 * float(m.S.get("progress_bonus_factor", 1.0)));m.S.tension = maxf(0.0, m.S.tension - 15.0)
			m.show_toast("폭풍 연타! +8", Color("ffd166"), true);m.play("record", 0.8, 1.4);m.buzz([40, 30, 60])
		elif e > STORM_TOTAL - 0.12:
			m.S.stormDone = true;m.S.tension += 12.0;m.buzz([90])

func press_storm(m) -> bool:
	var e: float = STORM_TOTAL - float(m.S.get("bt", STORM_TOTAL))
	if e < STORM_LEAD - 0.15 or m.S.stormDone: return false
	var bonus: float = float(m.S.get("progress_bonus_factor", 1.0))
	m.S.stormCombo = (int(m.S.stormCombo) + 1) if m.clock - float(m.S.stormLast) <= STORM_GAP else 1
	m.S.stormBest = maxi(int(m.S.stormBest), int(m.S.stormCombo))
	m.S.stormLast = m.clock;m.S.stormG = minf(1.0, float(m.S.stormG) + 1.0 / STORM_TAPS)
	m.S.dist = minf(100.0, m.S.dist + 0.35 * bonus);m.S.tension = maxf(0.0, m.S.tension - 1.0)
	flashes.append({"at": m.clock, "kind": 1, "i": 0});m.play("record", 0.3, 0.9 + 0.03 * minf(20.0, float(m.S.stormCombo)))
	return true

func update(m) -> void:
	if str(m.S.get("beh", "")) == "storm": update_storm(m);return
	if str(m.S.get("beh", "")) != "beat": return
	var e: float = elapsed(m)
	var J: Array = m.S.beatJ
	for i in COUNT:
		if J[i] == 0 and e > target(i) + GOOD: judge(m, i, 3)
	if not m.S.get("beatBonus", false) and e > target(COUNT - 1) + GOOD:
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
	for i in COUNT:
		if m.S.beatJ[i] != 0: continue
		var d := absf(e - target(i))
		if d < best_d: best_d = d;best = i
	if best < 0 or best_d > GOOD: return false
	judge(m, best, 1 if best_d <= PERFECT else 2)
	return true

# 현재 보여줄 박자 번호 (아직 판정 전인 가장 앞 박자)
func current(m) -> int:
	for i in COUNT:
		if m.S.beatJ[i] == 0 and elapsed(m) <= target(i) + GOOD: return i
	return -1

func draw_number(m, n: int, center_x: float, y: float, sc: float) -> void:
	var sheet := image("combo-digits")
	var s: String = str(n);var w: float = 32.0 * sc * 0.62
	var x: float = center_x - w * s.length() * 0.5 - 3.0 * sc
	for ch in s:
		var d: int = int(ch)
		var src := Rect2(Vector2(d % 4, d / 4) * Vector2(32, 40), Vector2(32, 40))
		m._ui_texture_rect_region(sheet, Rect2(Vector2(x, y + m.oy), Vector2(32, 40) * sc), src);x += w

# pixelfx 시트 재생 (frames 고정 격자). age 초 경과 시 30fps
func draw_fx(m, name: String, center: Vector2, age: float, cols: int, fw: int, fh: int, frames: int, sc: float, alpha: float = 1.0) -> void:
	var i: int = int(age * 30.0)
	if i >= frames: return
	var sheet := image("fx/" + name)
	var src := Rect2(Vector2(i % cols, i / cols) * Vector2(fw, fh), Vector2(fw, fh))
	var size := Vector2(fw, fh) * sc
	m._ui_texture_rect_region(sheet, Rect2(center - size * 0.5 + Vector2(0, m.oy), size), src, Color(1, 1, 1, alpha))

var gauge_style := "A"
# 가벼운 슬림 게이지. A: 칸 막대(코드), B: 연속 막대 + 끝에 보석(에셋)
func draw_gauge(m, c: Vector2, g: float) -> void:
	var w := 96.0;var h := 9.0
	var r := Rect2((c - Vector2(w * 0.5, 0)).round(), Vector2(w, h))
	var o := Vector2(0, m.oy)
	var full: bool = g >= 1.0
	var hot: Color = Color("ffd166") if g > 0.75 else LIME
	m._ui_rect(Rect2(r.position - Vector2(1, 1) + o, r.size + Vector2(2, 2)), Color(0.02, 0.05, 0.12, 0.85))
	m._ui_rect(Rect2(r.position + o, r.size), Color(0.1, 0.2, 0.34, 0.9))
	if gauge_style == "A":
		var n := 20;var sw: float = (w - 2.0) / n
		var on: int = int(floor(g * n + 0.001))
		for k in on:
			var x: float = r.position.x + 1.0 + k * sw
			m._ui_rect(Rect2(Vector2(floorf(x), r.position.y + 1) + o, Vector2(ceilf(sw) - 1.0, h - 2.0)), hot)
			m._ui_rect(Rect2(Vector2(floorf(x), r.position.y + 1) + o, Vector2(ceilf(sw) - 1.0, 2.0)), Color(1, 1, 1, 0.55))
	else:
		var fw: float = floorf((w - 2.0) * g)
		if fw > 0.0:
			m._ui_rect(Rect2(r.position + Vector2(1, 1) + o, Vector2(fw, h - 2.0)), hot)
			m._ui_rect(Rect2(r.position + Vector2(1, 1) + o, Vector2(fw, 2.0)), Color(1, 1, 1, 0.5))
		var gem := image("gauge_cell")
		var gs := 18.0 + (3.0 if full else 0.0)
		blit(m, gem, Rect2(Vector2(r.position.x + 1.0 + fw - gs * 0.5, r.position.y + h * 0.5 - gs * 0.5), Vector2(gs, gs)), false, Color(1, 1, 1, 1))
	if full:
		m._ui_rect(Rect2(r.position - Vector2(1, 1) + o, r.size + Vector2(2, 2)), Color(1, 0.95, 0.6, 0.35 + 0.25 * sin(m.clock * 30.0)), false, 1.0)

func draw_storm(m, center: Vector2) -> void:
	var e: float = STORM_TOTAL - float(m.S.get("bt", STORM_TOTAL))
	var g: float = float(m.S.stormG)
	draw_gauge(m, center + Vector2(0, 52), g)
	if e < STORM_LEAD:
		var a: float = 0.4 + 0.6 * absf(sin(e * 10.0))
		blit(m, image("ring_target"), Rect2(center - Vector2(16, 16), Vector2(32, 32)), false, Color(1, 1, 1, a))
	var combo: int = int(m.S.stormCombo)
	if combo >= 2:
		var pop: float = 1.0 + 0.45 * maxf(0.0, 1.0 - (m.clock - float(m.S.stormLast)) / 0.12)
		draw_number(m, combo, 218.0, 128.0 - 6.0 * (pop - 1.0), 0.9 * pop)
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
		var p: float = clampf((e - (target(i) - BEAT_SEC)) / BEAT_SEC, 0.0, 1.0)
		var r: float = lerpf(58.0, 12.0, p)
		var ring := image("ring_outer")
		var s: float = r / 52.0
		var a: float = 0.25 + 0.75 * p
		blit(m, ring, Rect2(center - ring.get_size() * s * 0.5, ring.get_size() * s), false, Color(1, 1, 1, a))
		var tg := image("ring_target")
		var ts: float = 0.5
		blit(m, tg, Rect2(center - tg.get_size() * ts * 0.5, tg.get_size() * ts), false, Color(1, 1, 1, 0.9))
	# 박자 칸: 판정 결과를 보여준다
	var cell := image("gauge_cell")
	var base := center + Vector2(-34, 52)
	for k in COUNT:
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
