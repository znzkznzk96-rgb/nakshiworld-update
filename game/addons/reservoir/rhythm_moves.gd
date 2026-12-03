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

func update(m) -> void:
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

func draw(m, center: Vector2) -> void:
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
		if age > 0.36: continue
		keep.append(f)
		if int(f.kind) == 3: continue
		var name: String = "burst_1" if age < 0.1 else ("burst_2" if age < 0.22 else "burst_4")
		var tx := image(name)
		var sc: float = 0.9 if int(f.kind) == 1 else 0.65
		blit(m, tx, Rect2(center - tx.get_size() * sc * 0.5, tx.get_size() * sc), false, Color(1, 1, 1, 1.0 - age / 0.5))
	flashes = keep
