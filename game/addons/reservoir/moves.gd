extends RefCounted
# 물고기 몸짓의 규칙(v2.35). 모든 몸짓이 대기 → 전조 → 동작 → 빈틈 순서로 흐른다.
#   전조: 이름이 tell·turn·nose·rise 또는 w_로 시작하는 상태. 낚시터가 높아도 반응할 시간(FLOOR)은 꼭 남긴다.
#   대응: 전조 안에 손을 맞게 바꾸면 GREAT, 동작이 터지기 직전일수록 PERFECT·EXCELLENT. 판정이 쌓이면 기세가 오른다.
#   기세: 한 칸마다 감는 힘이 붙고, 가득 차면 다음 빈틈에 물고기가 지쳐(tired) 연타로 크게 끌어올릴 수 있다.
#   솜씨: 판정과 실수로 S·A·B·C를 매겨 잡았을 때 비늘을 얹어 준다.
# 그리는 일은 fish_motion.gd와 fight_telegraph.gd가 맡는다. 이 파일은 화면을 그리지 않는다.
const WARN := {"run": "tell", "charge": "turn", "dive": "nose", "jump": "rise", "sulk": "w_sulk", "circle": "w_circle", "thrash": "w_thrash", "skim": "w_skim", "clone": "w_clone", "hop": "w_hop", "gather": "w_gather", "tug": "w_tug", "shake": "w_shake", "sand": "w_sand"}
const WARN_SECONDS := [1.05, 0.96, 0.88, 0.82, 0.78, 0.75]
const FLOOR := 0.68
const OPEN_SECONDS := [1.1, 1.0, 0.95, 0.9, 0.9, 0.9]      # 동작이 끝난 뒤 빈틈
# 처음 나오는 낚시터(0부터)와 그 낚시터에서 필요한 별. 등급은 세기만 바꾸고 종류는 바꾸지 않는다
const UNLOCK := {"run": [0, 0], "jump": [0, 0], "charge": [0, 0], "shake": [0, 1], "sulk": [0, 1], "circle": [0, 2], "hop": [0, 2], "dive": [1, 0], "thrash": [1, 1], "sand": [1, 1], "skim": [1, 2], "feint": [1, 3], "beat": [2, 0], "storm": [2, 0], "tug": [2, 0], "gather": [2, 1], "clone": [3, 2]}
const PULL := {"swim": 1.0, "rest": 0.35, "tired": 0.1, "run": 2.2, "charge": 0.3, "dive": 2.0, "jump": 0.0, "sulk": 3.0, "skim": 2.4, "beat": 0.8, "storm": 0.8, "hop": 0.6, "gather": 0.8, "shake": 0.6, "sand": 0.5}
const RELEASE := ["run", "dive", "jump", "skim"]      # 동작이 터지는 순간 줄을 놓고 있어야 하는 몸짓
const QUIET := ["rest", "tired", "run", "jump", "dive", "charge", "clone", "beat", "storm", "hop", "gather", "tug", "shake", "sand", "feint", "skim"]      # 급당김이 끼어들지 않는 상태
const MAX := 6
const HOP := 0.80      # 연속 점프 한 번
const HOPS := 3
const GATHER := 1.9      # 기를 모으는 시간
const TUG := 3.0
const SWAY := 1.05      # 도리질 한 번
const SWAYS := 3
const GLINT := 0.75      # 모래 속에서 반짝이는 동안
const TIRED := 2.8
const LANDING := 0.5
const REEL := 0.66      # 감는 속도. 판정 보상과 기세로 얻는 거리만큼 덜어 한 판 길이를 지킨다
const RANKS := {"S": 0.15, "A": 0.08, "B": 0.03, "C": 0.0}

static func is_warning(beh: String) -> bool: return beh.begins_with("w_") or beh in ["tell", "turn", "nose", "rise"]
## 상태 이름 → 몸짓 도감의 몸짓 이름. 대기 상태는 빈 글자
static func lesson_key(beh: String) -> String:
	for key in WARN: if WARN[key] == beh: return "tell" if key == "run" else key
	return "tell" if beh == "run" else ("" if beh in ["swim", "rest"] else beh)
static func hardness(m) -> float: return float(m.S.get("F", 0.0))
static func thrash_rate(s: Dictionary) -> float: return 5.2 + 1.6 * float(s.get("F", 0.0))
static func thrashing(s: Dictionary) -> bool: return sin(float(s.get("thT", 0.0)) * thrash_rate(s)) > 0.25
static func near(s: Dictionary) -> bool: return sin(float(s.get("circA", 0.0))) > 0

## 지금 손이 해야 할 일: hold 감기, rel 떼기, pump 톡톡, tap 한 번, mash 연타, left·right 그쪽 누르기, look 지켜보기
static func want(s: Dictionary) -> String:
	if float(s.get("spikeWarn", 0.0)) > 0 or float(s.get("spike", 0.0)) > 0: return "rel"
	match str(s.get("beh", "")):
		"swim", "rest", "turn", "charge", "feint", "w_gather", "w_tug", "w_circle": return "hold"
		"tired", "storm": return "mash"
		"beat": return "tap"
		"w_sulk", "sulk": return "pump"
		"circle": return "hold" if near(s) else "rel"
		"thrash": return "rel" if thrashing(s) else "hold"
		"w_clone", "clone", "w_shake", "w_beat": return "look"
		"hop": return "tap" if absf(hop_gap(float(s.get("hopT", 0.0)))) <= 0.2 else "rel"
		"gather": return "hold" if float(s.get("gaT", 0.0)) < GATHER - 0.1 else "rel"
		"tug": return "hold" if float(s.get("tension", 0.0)) < tug_center(s) else "rel"
		"shake": return "left" if int(s.get("shSide", 1)) < 0 else "right"
		"sand": return "tap" if float(s.get("saT", 0.0)) >= float(s.get("saAt", 1.0)) else "rel"
	return "rel"
## 가장 가까운 착수까지 남은 시간(지났으면 음수)
static func hop_gap(t: float) -> float: return clampf(roundf(t / HOP), 1, HOPS) * HOP - t
static func tug_center(s: Dictionary) -> float: return float(s.get("tugC", 55.0)) + sin(float(s.get("tugT", 0.0)) * 1.3) * 7.0 * (0.6 + float(s.get("F", 0.0)))
static func tug_half(s: Dictionary) -> float: return 13.0 - 3.0 * float(s.get("F", 0.0))

func reset(m) -> void:
	m.S.merge({"move": "", "mo": 0, "hits": [0, 0, 0], "miss": 0, "hand": m.holding, "handT": 0.0, "grace": 0.0, "lastMove": "", "lastMove2": "", "openNext": false, "fair": 0.0, "fairAll": 0.0}, true)

func warn_seconds(m) -> float:
	if m.S.get("tutFish", false): return 1.1
	return maxf(FLOOR, WARN_SECONDS[clampi(int(m.active_region), 0, 5)] - 0.02 * int(m.S.grade) - 0.01 * int(m.S.star))

## 이 물고기가 쓰는 몸짓과 자주 쓰는 정도. 종마다 정해져 있어 익힐 수 있다
func vocabulary(region: int, species: int, star: int) -> Dictionary:
	var can: Array = []
	for key in UNLOCK:
		if region > UNLOCK[key][0] or (region == UNLOCK[key][0] and star >= UNLOCK[key][1]): can.append(key)
	can.sort_custom(func(a, b): return hash("%d%s" % [species, a]) < hash("%d%s" % [species, b]))
	var favorite: int = mini(can.size(), 2 + star if region == 0 else (4 + star / 2 if region == 1 else 6 + star / 2))
	var out := {}
	for i in can.size():
		if i < favorite: out[can[i]] = 3.0
		elif region >= 2: out[can[i]] = 1.0
	return out

func choose(m) -> String:
	var book: Dictionary = vocabulary(clampi(int(m.active_region), 0, 5), int(m.S.sp), int(m.S.star));var total := 0.0
	for key in [m.S.get("lastMove2", ""), m.S.get("lastMove", "")]:      # 같은 몸짓이 연달아 나오지 않게
		if book.size() > 2: book.erase(key)
	for key in book: total += book[key]
	var roll: float = randf() * total
	for key in book:
		roll -= book[key]
		if roll <= 0: return key
	return book.keys()[-1]

## 대기 → 다음 몸짓
func next(m) -> void:
	var s: Dictionary = m.S
	if s.beh not in ["swim", "rest"] or s.get("openNext", false):      # 몸짓과 몸짓 사이에는 늘 대기가 한 번 끼어든다
		s.openNext = false
		if randf() < 0.15: idle(m, "rest", randf_range(0.9, 1.4));s.fakeRest = randf() < 0.4 * float(s.chaos) and m.active_region >= 2
		else: idle(m, "swim", randf_range(0.5, 1.0) if m.active_region >= 2 else randf_range(0.7, 1.3))
		return
	begin(m, "run" if s.get("fakeRest", false) else choose(m))

func idle(m, beh: String, seconds: float) -> void: m.S.beh = beh;m.S.bt = seconds;m.S.fakeRest = false

## 전조를 시작한다
func begin(m, key: String) -> void:
	var s: Dictionary = m.S
	s.fakeRest = false;s.move = key;s.spikeWarn = 0.0
	if key != s.get("lastMove", ""): s.lastMove2 = s.get("lastMove", "")
	s.lastMove = key
	if key == "dive": s.diveDir = -1 if randf() < 0.5 else 1
	if key in ["skim", "hop"]: s.skimDir = 1 if float(s.fx) < 135.0 else -1
	if not WARN.has(key): act(m, key);return
	s.beh = WARN[key];s.bt = warn_seconds(m);s.warningDuration = s.bt
	m.buzz({"run": [25, 45, 25], "charge": [220], "dive": [35, 35, 90], "jump": [20, 30, 20, 30, 20]}.get(key, [30, 50, 30]))

## 동작이 터진다
func act(m, key: String) -> void:
	var s: Dictionary = m.S;var g: int = int(s.grade);var force: float = m.move_intensity()
	s.beh = key;s.fair = 0.0;s.fairAll = 0.0
	match key:
		"run":
			s.bt = randf_range(0.9, 1.6) * (1 + 0.06 * g) * lerpf(1.0, force, 0.6);s.chain = m.active_region > 1 and int(s.get("runStreak", 0)) < 2 and randf() < 0.35 * float(s.chaos);m.buzz(m.vib_run())
		"charge": s.bt = randf_range(1.4, 1.9) * lerpf(1.0, force, 0.6);m.buzz(m.vib_run())
		"dive": s.bt = randf_range(1.0, 1.5) * (1 + 0.06 * g) * lerpf(1.0, force, 0.6);m.buzz([110, 40, 140])
		"jump": s.bt = 1.2;s.jumpDuration = 1.2;s.jumpUsed = false;s.jumpT = 0.0
		"sulk": s.bt = randf_range(2.6, 3.4);s.holdT = 0.0;s.pumps = 0;m.buzz([200, 80, 200])
		"circle": s.bt = randf_range(2.6, 3.4);s.circA = 0.0;m.buzz([40, 60, 40, 60, 40])
		"thrash": s.bt = randf_range(2.0, 2.8);s.thT = 0.0;m.buzz([60, 30, 60, 30, 60])
		"skim": s.bt = randf_range(1.0, 1.4)
		"clone": s.bt = 2.6;s.cloneT = 0.0;s.cloneReal = randi() % 3;s.cloneSub = "run" if randf() < 0.5 else "rest";s.cloneSw = randf_range(0.7, 1.0);m.buzz([30, 30, 30, 30, 30])
		"hop": s.bt = HOP * HOPS + 0.25;s.hopT = 0.0;s.hopJ = [0, 0, 0];m.buzz([40, 40, 40])
		"gather": s.bt = GATHER + 0.75;s.gaT = 0.0;s.gaHeld = 0.0;s.gaDone = false;m.buzz([20, 60, 30, 60, 45, 60, 70])
		"tug": s.bt = TUG;s.tugT = 0.0;s.tugIn = 0.0;s.tugC = randf_range(46.0, 60.0);m.buzz([120, 60, 120])
		"shake": s.bt = SWAY * SWAYS;s.shI = -1;s.shT = SWAY;s.shHit = 0;s.shFast = 0.0;s.shDone = true
		"sand": s.saAt = randf_range(0.8, 1.5);s.saT = 0.0;s.saTap = 0;s.saX = [-34.0, 0.0, 34.0][randi() % 3];s.bt = s.saAt + GLINT;m.buzz([60, 40, 100])
		"feint": s.bt = 0.9
		"beat": m.rhythm.start(m)
		"storm": m.rhythm.start_storm(m)
	if key in RELEASE or key == "charge": answer(m, "hold" if key == "charge" else "rel")

## 전조 동안 손을 맞게 바꿨는지 본다. 직전에 바꿀수록 높은 판정, 조금 늦은 손은 잠깐 봐준다
func answer(m, hand: String) -> void:
	var s: Dictionary = m.S;s.graceHand = hand
	if m.holding == (hand == "hold"):
		var since: float = float(s.get("handT", 9.0))
		if since <= float(s.get("warningDuration", 1.0)) + 0.1: m.move_judge(2 if since <= 0.2 else (1 if since <= 0.42 else 0), "react")
		elif hand == "hold": m.move_judge(0, "react")
	else: s.grace = 0.16 if hand == "rel" else 0.3

func grace(m, dt: float) -> void:
	var s: Dictionary = m.S
	if float(s.get("grace", 0.0)) <= 0: return
	s.grace = float(s.grace) - dt
	if m.holding == (s.graceHand == "hold"): s.grace = 0.0;m.move_judge(0, "react")
	elif s.grace <= 0:
		s.grace = 0.0;slip(m)
		if s.graceHand == "rel" and s.beh in ["run", "dive"]: s.tension += m.shock_amount(1.0 if s.beh == "run" else 0.6);m.buzz([80, 30, 220]);m.play("drag", 2.0, 0.6)

## 맞춘 판정 하나. 기세가 오르고, 가득 차면 다음 빈틈에 물고기가 지친다
func note(m, tier: int, again := false) -> void:      # again: 몸짓이 끝난 뒤 다시 감는 판정. 기세는 한 칸만
	var s: Dictionary = m.S
	if s.get("tut", false) or not s.has("mo"): return
	s.hits[tier] += 1;s.moAt = m.clock
	s.mo = mini(MAX, int(s.mo) + (2 if tier == 2 and not again else 1))
## 틀린 손. 기세가 두 칸 꺾인다
func slip(m, text := "늦었어!") -> void:
	var s: Dictionary = m.S
	if s.get("tut", false) or not s.has("mo"): return
	s.miss = int(s.miss) + 1;s.mo = maxi(0, int(s.mo) - 2);s.slipAt = m.clock
	m.judge_txt = text;m.judge_t = 0.8;m.judge_col = Color("ff8a7a");m.buzz([90])

## 상태가 끝났을 때
func finish(m) -> void:
	var s: Dictionary = m.S;var beh: String = s.beh
	if m.lab.next_loop(m, beh): return
	match beh:
		"swim", "rest": next(m);return
		"tell":
			if s.get("fakeTell", false): s.fakeTell = false;idle(m, "swim", randf_range(0.6, 1.2));return
		"feint":
			if float(s.fair) > 0.6: m.move_judge(0, "react");m.judge_txt = "안 속았다!"
			if randf() < 0.55: begin(m, "run")
			else: idle(m, "swim", randf_range(0.6, 1.0))
			return
		"tired": s.mo = 0;idle(m, "swim", randf_range(0.8, 1.2));return
		"run":
			if s.get("chain", false): s.chain = false;s.runStreak = int(s.get("runStreak", 0)) + 1;begin(m, "run");return
			s.runStreak = 0
		"jump": s.landUntil = m.clock + LANDING;open(m, LANDING);return      # 착수 순간의 탭은 다른 몸짓과 겹치지 않는다
		"skim": s.skimEnd = m.clock + 0.4;s.skimUsed = m.holding
		"circle", "thrash", "clone":
			var ratio: float = float(s.fair) / maxf(0.01, float(s.fairAll))
			if ratio > 0.68: m.move_judge(2 if ratio > 0.9 else (1 if ratio > 0.8 else 0), "react")
			elif ratio < 0.4: slip(m, "휘둘렸다!")
		"tug":
			var held: float = float(s.tugIn) / TUG
			if held > 0.4: m.move_judge(2 if held > 0.74 else (1 if held > 0.56 else 0), "resume" if held > 0.56 else "react")
			else: slip(m, "힘에서 밀렸다!");s.dist = maxf(0.0, float(s.dist) - 3.0)
			s.tension = minf(float(s.tension), 60.0)
		"hop":
			var hit := 0;for v in s.hopJ: if v in [1, 2, 3]: hit += 1
			if hit == HOPS: m.move_judge(2 if s.hopJ == [3, 3, 3] else 1, "resume")
			elif hit == 0: slip(m, "놓쳤다!")
		"shake":
			if int(s.shHit) == SWAYS: m.move_judge(2 if float(s.shFast) / SWAYS < 0.45 else 1, "resume")
			elif int(s.shHit) == 0: slip(m, "휘둘렸다!")
			else: m.move_judge(0, "react")
		"sand": if int(s.saTap) == 0: slip(m, "놓쳤다!")
		"beat":
			var good := 0;for v in s.beatJ: if v in [1, 2]: good += 1
			if good == 4: note(m, 2 if s.beatJ == [1, 1, 1, 1] else 1)
			elif good == 0: slip(m, "놓쳤다!")
		"storm": if s.stormDone and float(s.stormG) >= 1.0: note(m, 1)
	if is_warning(beh): act(m, s.move if WARN.get(s.move, "") == beh else _act_of(beh));return
	open(m, OPEN_SECONDS[clampi(int(m.active_region), 0, 5)])
static func _act_of(warning: String) -> String:
	for key in WARN: if WARN[key] == warning: return key
	return "run"

## 빈틈: 지금 감으면 크게 당긴다. 기세가 가득하면 물고기가 완전히 지친다
func open(m, seconds: float) -> void:
	var s: Dictionary = m.S
	if int(s.get("mo", 0)) >= MAX and not s.get("tut", false) and float(s.landUntil) <= m.clock:
		s.beh = "tired";s.bt = TIRED;s.taps = 0;m.buzz([60, 40, 60, 40, 200]);m.audio_feedback.sound(m, "record", -8.0, 0.8);m.shake_t = 0.2;return
	idle(m, "rest", seconds);s.openNext = true

## 매 프레임: 동작마다의 시계를 돌리고 물고기가 당기는 세기를 돌려준다
func update(m, dt: float) -> float:
	var s: Dictionary = m.S;var beh: String = s.beh
	if not s.has("mo"): reset(m)
	if m.holding != s.hand: s.hand = m.holding;s.handT = 0.0
	else: s.handT = float(s.handT) + dt
	grace(m, dt)
	s.holdT = float(s.get("holdT", 0.0)) + dt if m.holding else 0.0
	var pull: float = PULL.get(s.cloneSub if beh == "clone" else beh, 1.0)
	match beh:
		"circle": s.circA += dt * (1.9 + 0.8 * hardness(m));pull = 0.5 if near(s) else 2.4;fair(m, dt)
		"thrash":
			var before: bool = thrashing(s);s.thT += dt
			if thrashing(s) and not before: m.buzz([50])
			pull = 3.0 if thrashing(s) else 0.4;fair(m, dt)
		"clone":
			s.cloneT += dt;s.cloneSw -= dt
			if s.cloneSw <= 0: s.cloneSub = "rest" if s.cloneSub == "run" else "run";s.cloneSw = randf_range(0.7, 1.0)
			s.fairAll += dt
			if m.holding == (s.cloneSub == "rest"): s.fair += dt
		"feint": if m.holding: s.fair += dt
		"gather": pull = gather(m, dt)
		"tug": tug(m, dt)
		"hop": hop(m, dt)
		"shake": shake(m, dt)
		"sand": s.saT += dt
	return pull
func fair(m, dt: float) -> void:
	m.S.fairAll += dt
	if m.holding == (want(m.S) == "hold"): m.S.fair += dt

func bonus(m) -> float: return float(m.S.get("progress_bonus_factor", 1.0))
func push(m, amount: float) -> void: m.S.dist = clampf(float(m.S.dist) + amount * bonus(m), 0.0, 100.0)

func gather(m, dt: float) -> float:
	var s: Dictionary = m.S;var was: float = s.gaT;s.gaT += dt
	if not s.gaDone:
		if m.holding: s.gaHeld += dt
		elif float(s.gaHeld) > 0.25:      # 감고 있던 손을 뗀 순간
			var off: float = float(s.gaT) - GATHER;s.gaDone = true
			if absf(off) <= 0.14: m.move_judge(2, "resume")
			elif absf(off) <= 0.24: m.move_judge(1, "resume")
			elif off > -0.42: m.move_judge(0, "react")
		if not s.gaDone and float(s.gaT) > GATHER + 0.26:
			s.gaDone = true
			if m.holding: s.tension += m.shock_amount(1.0);slip(m);m.play("drag", 2.0, 0.6)
	if was < GATHER and float(s.gaT) >= GATHER: m.buzz([200]);m.shake_t = 0.18
	return 0.7 if s.gaT < GATHER else 2.6

func tug(m, dt: float) -> void:
	var s: Dictionary = m.S;s.tugT += dt
	s.tension = clampf(float(s.tension) + (58.0 if m.holding else -58.0) * dt, 6.0, 94.0)
	if absf(float(s.tension) - tug_center(s)) <= tug_half(s): s.tugIn += dt;s.dist = minf(100.0, float(s.dist) + 8.0 * float(s.reelMul) * dt)
	s.slack = 0.0

func hop(m, dt: float) -> void:
	var s: Dictionary = m.S;s.hopT += dt
	for i in HOPS:
		if s.hopJ[i] == 0 and float(s.hopT) > (i + 1) * HOP + 0.2: s.hopJ[i] = 4;s.tension += 6.0;m.buzz([70])

func shake(m, dt: float) -> void:
	var s: Dictionary = m.S;s.shT += dt
	if float(s.shT) < SWAY: return
	if not s.shDone: s.tension += 8.0;m.buzz([80])
	if int(s.shI) >= SWAYS - 1: return
	s.shI += 1;s.shT = 0.0;s.shDone = false;s.shSide = -1 if randf() < 0.5 else 1;m.buzz([35])

## 새로 누른 순간. pos는 화면 자리(도리질에서 왼쪽·오른쪽을 가른다)
func on_press(m, fresh: bool, pos: Vector2) -> void:
	if not fresh or str(m.S.get("phase", "")) != "fight" or not m.S.has("mo"): return
	var s: Dictionary = m.S
	match str(s.beh):
		"sulk":
			if float(s.get("handT", 0.0)) < 0.9 and m.clock - float(s.get("pumpAt", -9.0)) > 0.16:
				s.pumps = int(s.get("pumps", 0)) + 1
				if s.pumps >= 6: m.move_judge(1, "react");m.judge_txt = "쑥 뽑혔다!";m.shake_t = 0.15;open(m, OPEN_SECONDS[clampi(int(m.active_region), 0, 5)])
			s.pumpAt = m.clock
		"tired":
			if int(s.taps) < 14: s.taps += 1;push(m, 1.2);s.tapAt = m.clock;m.audio_feedback.sound(m, "record", -15.0, 0.9 + 0.05 * int(s.taps));m.buzz([20])
		"hop":
			var i: int = clampi(roundi(float(s.hopT) / HOP), 1, HOPS) - 1;var off: float = absf(hop_gap(float(s.hopT)))
			if off > 0.2 or s.hopJ[i] != 0: return
			s.hopJ[i] = 3 if off <= 0.09 else (2 if off <= 0.15 else 1);s.hitAt = m.clock;push(m, 1.5 + 0.5 * s.hopJ[i]);s.tension = maxf(0.0, float(s.tension) - 6.0)
			m.audio_feedback.sound(m, "record", -13.0, 0.95 + 0.15 * i);m.buzz([30])
		"shake":
			if s.shDone or int(s.shI) < 0: return
			s.shDone = true
			if (pos.x < m.VW * 0.5) == (int(s.shSide) < 0):
				s.shHit += 1;s.shFast += float(s.shT);s.hitAt = m.clock;push(m, 2.5);s.tension = maxf(0.0, float(s.tension) - 7.0);m.audio_feedback.sound(m, "record", -13.0, 0.95 + 0.12 * int(s.shHit));m.buzz([30])
			else: s.tension += 8.0;s.shWrong = m.clock;m.buzz([80])
		"sand":
			if int(s.saTap) != 0: return
			var late: float = float(s.saT) - float(s.saAt)
			if late < 0: s.tension += 4.0;s.shWrong = m.clock;m.buzz([60]);return      # 헛손질. 반짝일 때 다시 누를 수 있다
			s.saTap = 1;s.hitAt = m.clock;m.move_judge(2 if late < 0.3 else (1 if late < 0.48 else 0), "resume" if late < 0.48 else "react");s.bt = minf(float(s.bt), 0.12)

## 솜씨 등급. 판정이 두 번이 안 되면 매기지 않는다
func rank(m) -> String:
	var hits: Array = m.S.get("hits", [0, 0, 0]);var count: int = hits[0] + hits[1] + hits[2];var miss: int = int(m.S.get("miss", 0))
	if count + miss < 2: return ""
	var score: float = (hits[0] * 1.0 + hits[1] * 1.6 + hits[2] * 2.0) / (count + miss * 1.6)
	return "S" if score >= 1.65 and miss == 0 else ("A" if score >= 1.35 else ("B" if score >= 0.8 else "C"))
