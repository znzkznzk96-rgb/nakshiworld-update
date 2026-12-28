extends RefCounted
# 물고기 몸짓의 규칙(v2.35). 모든 몸짓이 대기 → 전조 → 동작 → 빈틈 순서로 흐른다.
#   전조: 이름이 tell·turn·nose·rise 또는 w_로 시작하는 상태. 낚시터가 높아도 반응할 시간(FLOOR)은 꼭 남긴다.
#   대응: 전조 안에 손을 맞게 바꾸면 GREAT, 동작이 터지기 직전일수록 PERFECT·EXCELLENT. 판정이 쌓이면 기세가 오른다.
#   기세: 한 칸마다 감는 힘이 붙고, 가득 차면 다음 빈틈에 물고기가 지쳐(tired) 연타로 크게 끌어올릴 수 있다.
#   솜씨: 판정과 실수로 S·A·B·C를 매겨 잡았을 때 비늘을 얹어 준다.
#   단계: 같은 몸짓도 1·2·3단계가 있다. 낚시터가 뒤로 갈수록, 전설·신화와 주인일수록 높아진다(tier).
#         단계마다 시간·횟수·이어지는 몸짓(combo)이 달라지고, 그 값은 모두 m.S에 적어 화면과 도감이 같이 읽는다.
# 그리는 일은 fish_motion.gd와 fight_telegraph.gd가 맡는다. 이 파일은 화면을 그리지 않는다.
const WARN := {"run": "tell", "charge": "turn", "dive": "nose", "jump": "rise", "sulk": "w_sulk", "circle": "w_circle", "thrash": "w_thrash", "glitch": "w_glitch", "skim": "w_skim", "clone": "w_clone", "hop": "w_hop", "gather": "w_gather", "tug": "w_tug", "shake": "w_shake", "sand": "w_sand"}
const WARN_SECONDS := [1.05, 0.96, 0.88, 0.82, 0.78, 0.75]
const FLOOR := 0.68
const OPEN_SECONDS := [1.1, 1.0, 0.95, 0.9, 0.9, 0.9]      # 동작이 끝난 뒤 빈틈
# 처음 나오는 낚시터(0부터)와 그 낚시터에서 필요한 별. 낚시터마다 새 몸짓이 두세 가지씩 늘어난다(2026-12-26 사용자 지시)
const UNLOCK := {"run": [0, 0], "charge": [0, 0], "jump": [0, 0], "sulk": [0, 1], "hop": [0, 2], "dive": [1, 0], "shake": [1, 0], "circle": [1, 1], "thrash": [2, 0], "skim": [2, 0], "sand": [2, 1], "feint": [3, 0], "beat": [3, 0], "storm": [4, 0], "tug": [4, 0], "gather": [5, 0], "clone": [5, 0], "glitch": [9, 0]}
const PULL := {"swim": 1.0, "turn": 0.4, "w_gather": 0.6, "w_tug": 0.6, "w_circle": 0.6, "rest": 0.35, "tired": 0.1, "run": 2.2, "charge": 0.3, "dive": 2.0, "jump": 0.0, "sulk": 3.0, "skim": 2.4, "beat": 0.8, "storm": 0.8, "hop": 0.6, "gather": 0.8, "shake": 0.6, "sand": 0.5}
const SLACK := {"charge": 1.5, "run": 0.4, "dive": 0.4, "skim": 0.4, "shake": 0.5, "sand": 0.5, "hop": 0.5, "clone": 0.6, "jump": 0.3, "tell": 0.5, "nose": 0.5, "rise": 0.5, "w_skim": 0.5, "w_hop": 0.5, "w_shake": 0.5, "w_sand": 0.5}      # 줄을 놓고 있을 때 느슨해지는 빠르기. 물고기가 달아나는 동안에는 줄이 팽팽하다
const RELEASE := ["run", "dive", "jump", "skim"]      # 동작이 터지는 순간 줄을 놓고 있어야 하는 몸짓
const QUIET := ["rest", "tired", "run", "jump", "dive", "charge", "clone", "beat", "storm", "hop", "gather", "tug", "shake", "sand", "feint", "skim", "glitch"]      # 급당김이 끼어들지 않는 상태
const MAX := 6
const HOP := 0.80      # 연속 점프 한 번
const HOPS := 3
const GATHER := 1.9      # 기를 모으는 시간
const TUG := 3.0
const SWAY := 1.05      # 도리질 한 번
const SWAYS := 3
const GLINT := 0.75      # 모래 속에서 반짝이는 동안
const TIRED := 2.8
const MIX := 0.5      # 분신이 모였다 흩어지는 시간
const LANDING := 0.5
const REEL := [0.66, 0.78, 0.98, 0.98, 0.84, 0.84]      # 낚시터별 감는 속도. 몸짓이 이어지는 낚시터일수록 빈틈에 더 빨리 감겨 한 판 길이를 지킨다
const RANKS := {"S": 0.15, "A": 0.08, "B": 0.03, "C": 0.0}

static func is_warning(beh: String) -> bool: return beh.begins_with("w_") or beh in ["tell", "turn", "nose", "rise"]
## 상태 이름 → 몸짓 도감의 몸짓 이름. 대기 상태는 빈 글자
static func lesson_key(beh: String) -> String:
	for key in WARN: if WARN[key] == beh: return "tell" if key == "run" else key
	return "tell" if beh == "run" else ("" if beh in ["swim", "rest"] else beh)
static func hardness(m) -> float: return float(m.S.get("F", 0.0))
## 단계. 처음 나온 낚시터부터 1, 두 곳 뒤 2, 네 곳 뒤 3. 전설·신화와 주인은 한 단계 더
static func tier_of(key: String, region: int, grade: int, star: int) -> int:
	var age: int = region - int(UNLOCK.get(key, [0, 0])[0])
	return clampi(1 + int(age >= 2) + int(age >= 4) + int(grade >= 3 or star >= 4), 1, 3)
## 뒤 낚시터의 센 몸짓일수록 틀린 손에 장력이 빨리 오른다
func edge(m) -> float: return [1.0, 1.14, 1.2, 1.45, 1.9, 2.3][clampi(int(m.active_region), 0, 5)] + 0.15 * (int(m.S.get("tier", 1)) - 1)
static func hop_beats(s: Dictionary) -> Array: return s.get("hopAt", [HOP, HOP * 2, HOP * 3])
static func gather_end(s: Dictionary) -> float: return float(s.get("gaEnd", GATHER))
static func sway(s: Dictionary) -> float: return float(s.get("shSpan", SWAY))
static func sways(s: Dictionary) -> int: return int(s.get("shN", SWAYS))
static func glint(s: Dictionary) -> float: return float(s.get("saSpan", GLINT))
static func tug_span(s: Dictionary) -> float: return float(s.get("tugSpan", TUG))
static func pumps_needed(s: Dictionary) -> int: return int(s.get("pumpN", 6))
## 맴돌기·몸부림의 빠르기. 3단계는 빨라졌다 느려졌다 한다
static func pace(s: Dictionary, t: float) -> float: return [1.0, 1.28, 1.2 + 0.5 * sin(t * 2.4)][clampi(int(s.get("tier", 1)), 1, 3) - 1]
static func thrash_rate(s: Dictionary) -> float: return 5.2 + 1.6 * float(s.get("F", 0.0))
static func thrashing(s: Dictionary) -> bool: return sin(float(s.get("thT", 0.0)) * thrash_rate(s)) > 0.25
## 오류(침식·오류 구역에만): 뚝 멈췄다가 몸이 깨지며 다른 자리로 튄다. 한 번 도는 시간은 단계마다 짧아진다
const BREAK := 0.5
static func glitch_span(s: Dictionary) -> float: return [1.4, 1.25, 1.1][clampi(int(s.get("tier", 1)), 1, 3) - 1]
static func glitching(s: Dictionary) -> bool: return fposmod(float(s.get("glT", 0.0)), glitch_span(s)) >= glitch_span(s) - BREAK
static func near(s: Dictionary) -> bool: return sin(float(s.get("circA", 0.0))) > 0

## 지금 손이 해야 할 일: hold 감기, rel 떼기, pump 톡톡, tap 한 번, mash 연타, left·right 그쪽 누르기, look 지켜보기
static func want(s: Dictionary) -> String:
	if float(s.get("spikeWarn", 0.0)) > 0 or float(s.get("spike", 0.0)) > 0: return "rel"
	match str(s.get("beh", "")):
		"swim", "rest", "turn", "charge", "feint", "w_gather", "w_tug", "w_circle", "w_glitch": return "hold"
		"tired": return "mash"
		"storm": return "rel" if float(s.get("stormStop", 0.0)) > 0.0 else "mash"
		"beat": return "tap"
		"w_sulk", "sulk": return "pump"
		"circle": return "hold" if near(s) else "rel"
		"thrash": return "rel" if thrashing(s) else "hold"
		"glitch": return "rel" if glitching(s) else "hold"
		"w_clone", "clone", "w_shake", "w_beat": return "look"
		"hop": return "tap" if absf(hop_gap(s, float(s.get("hopT", 0.0)))) <= 0.2 else "rel"
		"gather": return "hold" if float(s.get("gaT", 0.0)) < gather_end(s) - 0.1 else "rel"
		"tug": return "hold" if float(s.get("tension", 0.0)) < tug_center(s) else "rel"
		"shake": return "left" if int(s.get("shSide", 1)) < 0 else "right"
		"sand": return "tap" if float(s.get("saT", 0.0)) >= float(s.get("saAt", 1.0)) else "rel"
	return "rel"
## 가장 가까운 착수까지 남은 시간(지났으면 음수)
static func hop_gap(s: Dictionary, t: float) -> float:
	var best := 99.0
	for at in hop_beats(s): if absf(at - t) < absf(best): best = at - t
	return best
## 연속 점프에서 지금까지 떨어진 횟수와, 이번 뜀의 진행(0~1)
static func hop_step(s: Dictionary, t: float) -> Vector2:
	var beats: Array = hop_beats(s);var from := 0.0
	for i in beats.size():
		if t < beats[i]: return Vector2(i, (t - from) / (beats[i] - from))
		from = beats[i]
	return Vector2(beats.size(), 0.0)
static func tug_center(s: Dictionary) -> float:
	var t: float = float(s.get("tugT", 0.0));var tier: int = int(s.get("tier", 1));var mid: float = float(s.get("tugC", 55.0))
	if tier >= 3:      # 세 번째 단계: 초록 칸이 왼쪽 오른쪽으로 훌쩍 옮겨 다닌다
		var step: float = fposmod(t / 1.2, 2.0);var way: float = smoothstep(0.0, 0.22, fposmod(step, 1.0))
		return 52.0 + (lerpf(-13.0, 13.0, way) if step < 1.0 else lerpf(13.0, -13.0, way))
	return mid + sin(t * (1.3 if tier < 2 else 2.1)) * (7.0 if tier < 2 else 12.0) * (0.6 + float(s.get("F", 0.0)))
static func tug_half(s: Dictionary) -> float: return 13.0 - 3.0 * float(s.get("F", 0.0))

func reset(m) -> void:
	m.S.merge({"move": "", "mo": 0, "hits": [0, 0, 0], "miss": 0, "hand": m.holding, "handT": 0.0, "grace": 0.0, "lastMove": "", "lastMove2": "", "openNext": false, "fair": 0.0, "fairAll": 0.0, "tier": 1, "combo": []}, true)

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
		if region > 0 and UNLOCK[can[i]][0] == region: out[can[i]] = 4.0      # 그 낚시터에서 처음 나오는 몸짓이 가장 자주 나온다
		elif i < favorite: out[can[i]] = 3.0
		elif region >= 2: out[can[i]] = 1.0
	return out

func choose(m) -> String:
	var book: Dictionary = vocabulary(clampi(int(m.active_region), 0, 5), int(m.S.sp), int(m.S.star));var total := 0.0
	for key in [m.S.get("lastMove2", ""), m.S.get("lastMove", "")]:      # 같은 몸짓이 연달아 나오지 않게
		if book.size() > 2: book.erase(key)
	if m.erosion.here(m) > 0 and "glitch" not in [m.S.get("lastMove2", ""), m.S.get("lastMove", "")]: book["glitch"] = 4.0 * m.erosion.here(m)      # 오류 구역에서 두 배 자주
	for key in book: total += book[key]
	var roll: float = randf() * total
	for key in book:
		roll -= book[key]
		if roll <= 0: return key
	return book.keys()[-1]

## 대기 → 다음 몸짓
func next(m) -> void:
	var s: Dictionary = m.S
	if s.beh in ["swim", "rest"] and not s.get("combo", []).is_empty(): begin(m, s.combo.pop_front(), true);return
	if s.beh not in ["swim", "rest"] or s.get("openNext", false):      # 몸짓과 몸짓 사이에는 늘 대기가 한 번 끼어든다
		s.openNext = false
		if randf() < 0.15: idle(m, "rest", randf_range(0.9, 1.4));s.fakeRest = randf() < 0.4 * float(s.chaos) and m.active_region >= 2
		else: idle(m, "swim", randf_range(0.5, 1.0) if m.active_region >= 2 else randf_range(0.7, 1.3))
		return
	begin(m, "run" if s.get("fakeRest", false) else choose(m))

func idle(m, beh: String, seconds: float) -> void: m.S.linked = false;m.S.beh = beh;m.S.bt = seconds;m.S.fakeRest = false

## 전조를 시작한다
func begin(m, key: String, linked := false) -> void:      # linked: 앞 몸짓에서 바로 이어진 것
	var s: Dictionary = m.S
	if not linked:
		s.tier = 1 if s.get("tutFish", false) or s.get("tut", false) else (int(s.labTier) if s.has("labTier") else tier_of(key, clampi(int(m.active_region), 0, 5), int(s.grade), int(s.star)))
		if key == "glitch" and not s.has("labTier") and m.erosion.inside(m): s.tier = mini(3, int(s.tier) + 1)
		s.combo = links(key, int(s.tier));_meet(m, key, int(s.tier))
	s.fakeRest = false;s.move = key;s.spikeWarn = 0.0;s.linked = linked
	if key != s.get("lastMove", ""): s.lastMove2 = s.get("lastMove", "")
	s.lastMove = key
	if key == "dive": s.diveDir = -1 if randf() < 0.5 else 1
	if key in ["skim", "hop"]: s.skimDir = (1 if float(s.fx) < 135.0 else -1) if not linked else -int(s.get("skimDir", 1))
	if not WARN.has(key): act(m, key);return
	s.beh = WARN[key];s.bt = warn_seconds(m) if not linked else FLOOR;s.warningDuration = s.bt
	m.buzz({"run": [25, 45, 25], "charge": [220], "dive": [35, 35, 90], "jump": [20, 30, 20, 30, 20]}.get(key, [30, 50, 30]))

## 이어지는 몸짓. 단계가 오르면 한 번으로 끝나지 않는다
static func links(key: String, tier: int) -> Array:
	if tier <= 1: return []
	match key:
		"run": return ["run"] if tier == 2 else ["run", "run"]
		"charge": return ["run"] if tier == 2 else ["run", "charge"]
		"dive": return ["jump"] if tier == 2 else ["dive", "jump"]
		"jump": return [] if tier == 2 else ["jump"]
		"skim": return ["skim"] if tier == 2 else ["skim", "skim"]
		"gather": return [] if tier == 2 else ["gather"]
		"feint": return ([["run"], ["run", "run"]] if tier == 2 else [["run", "feint", "run"], ["run", "run", "feint"]]).pick_random()
	return []
const NAMES := {"run": "돌진", "charge": "역돌진", "dive": "잠수", "jump": "점프", "sulk": "버티기", "circle": "맴돌기", "thrash": "몸부림", "glitch": "오류", "skim": "수면 질주", "shake": "도리질", "hop": "연속 점프", "sand": "모래 연막", "feint": "속임 돌진", "gather": "기 모으기", "tug": "힘겨루기", "clone": "분신", "beat": "박자 두드리기", "storm": "폭풍 연타"}
## 더 센 단계를 처음 만나면 한 번 알려 준다. 만난 단계는 도감에서 다시 볼 수 있다
func _meet(m, key: String, tier: int) -> void:
	if m.S.get("tut", false) or m.lab.active: return
	var known: Dictionary = m.TUT.get("tiers", {});var name: String = "tell" if key == "run" else key
	if int(known.get(name, 0)) >= tier: return
	known[name] = tier;m.TUT.tiers = known;m._save_tut()
	if tier > 1: m.show_toast("%s %d단계!" % [NAMES[key], tier], Color("ffd166") if tier == 2 else Color("ff8a6a"), true);m.buzz([30, 40, 30, 40, 120])

## 동작이 터진다
func act(m, key: String) -> void:
	var s: Dictionary = m.S;var g: int = int(s.grade);var force: float = m.move_intensity()
	var tier: int = int(s.get("tier", 1));s.beh = key;s.fair = 0.0;s.fairAll = 0.0
	match key:
		"run":
			s.bt = randf_range(0.9, 1.6) * (1 + 0.06 * g) * lerpf(1.0, force, 0.6) * (0.8 if tier > 1 else 1.0);m.buzz(m.vib_run())
		"charge": s.bt = randf_range(1.4, 1.9) * lerpf(1.0, force, 0.6);m.buzz(m.vib_run())
		"dive": s.bt = randf_range(1.0, 1.5) * (1 + 0.06 * g) * lerpf(1.0, force, 0.6);m.buzz([110, 40, 140])
		"jump": s.jumpDuration = 1.2 if tier < 2 else [0.9, 1.2, 1.55].pick_random();s.bt = s.jumpDuration;s.jumpUsed = false;s.jumpT = 0.0
		"sulk": s.pumpN = [6, 8, 8][tier - 1];s.bt = randf_range(2.6, 3.4) + [0.0, 0.7, 1.4][tier - 1];s.kickAt = randf_range(1.0, 1.4) if tier >= 3 else -1.0;s.holdT = 0.0;s.pumps = 0;m.buzz([200, 80, 200])
		"circle": s.bt = randf_range(2.6, 3.4) + 0.3 * (tier - 1);s.turnT = 0.0;s.circA = 0.0;m.buzz([40, 60, 40, 60, 40])
		"thrash": s.bt = randf_range(2.0, 2.8) + 0.3 * (tier - 1);s.turnT = 0.0;s.thT = 0.0;m.buzz([60, 30, 60, 30, 60])
		"glitch": s.glT = 0.0;s.bt = glitch_span(s) * (1 + tier) - 0.02;m.buzz([15, 15, 15, 15, 120])
		"skim": s.bt = randf_range(1.0, 1.4)
		"clone": s.mixAt = [[], [1.3], [1.1, 2.2]][tier - 1].duplicate();s.mixT = 9.0;s.bt = [2.6, 3.0, 3.6][tier - 1];s.cloneT = 0.0;s.cloneReal = randi() % 3;s.cloneSub = "run" if randf() < 0.5 else "rest";s.cloneSw = randf_range(0.7, 1.0);m.buzz([30, 30, 30, 30, 30])
		"hop":
			s.hopAt = hop_times(tier, true);s.bt = s.hopAt[-1] + 0.25;s.hopT = 0.0;s.hopJ = [];s.hopJ.resize(s.hopAt.size());s.hopJ.fill(0);m.buzz([40, 40, 40])
		"gather": s.gaEnd = GATHER if tier < 2 else randf_range(1.2, 2.4);s.bt = s.gaEnd + 0.75;s.gaT = 0.0;s.gaHeld = 0.0;s.gaDone = false;m.buzz([20, 60, 30, 60, 45, 60, 70])
		"tug": s.tugSpan = [3.0, 3.2, 3.6][tier - 1];s.bt = s.tugSpan;s.tugT = 0.0;s.tugIn = 0.0;s.tugC = randf_range(46.0, 60.0);m.buzz([120, 60, 120])
		"shake": s.shN = 2 + tier;s.shSpan = [1.05, 0.95, 0.86][tier - 1];s.bt = s.shSpan * s.shN;s.shI = -1;s.shT = s.shSpan;s.shHit = 0;s.shFast = 0.0;s.shDone = true
		"sand": s.saSpan = [0.75, 0.70, 0.65][tier - 1];s.saLeft = tier - 1;hide(m);m.buzz([60, 40, 100])
		"feint": s.bt = 0.9
		"beat": m.rhythm.start(m)
		"storm": m.rhythm.start_storm(m)
	if key in RELEASE or key == "charge": answer(m, "hold" if key == "charge" else "rel")

## 연속 점프가 물에 닿는 때. 2단계는 네 번, 3단계는 다섯 번이고 뜀마다 높이가 다르다
static func hop_times(tier: int, shuffled := false) -> Array:
	var gaps: Array = [[HOP, HOP, HOP], [0.68, 0.68, 0.68, 0.68], [0.6, 0.9, 0.55, 0.85, 0.6]][tier - 1].duplicate()
	if shuffled: gaps.shuffle()
	var at := 0.0;var out: Array = []
	for g in gaps: at += g;out.append(at)
	return out
## 모래 속에 숨는다. 단계만큼 되풀이한다
func hide(m) -> void:
	var s: Dictionary = m.S;s.saAt = randf_range(0.8, 1.5);s.saT = 0.0;s.saTap = 0;s.bt = s.saAt + glint(s)
	s.saX = [-34.0, 0.0, 34.0].filter(func(x): return x != s.get("saX", 99.0)).pick_random()

## 전조 동안 손을 맞게 바꿨는지 본다. 직전에 바꿀수록 높은 판정, 조금 늦은 손은 잠깐 봐준다
func answer(m, hand: String) -> void:
	var s: Dictionary = m.S;s.graceHand = hand
	if m.holding == (hand == "hold"):
		var since: float = float(s.get("handT", 9.0))
		if since <= float(s.get("warningDuration", 1.0)) + 0.1:
			m.move_judge(2 if since <= 0.2 else (1 if since <= 0.42 else 0), "react")
			if since > 0.42: m.judge_txt = "GREAT · 조금 빨랐어"      # 직전에 바꿀수록 높다는 것을 알려 준다
		elif hand == "hold": m.move_judge(0, "react")
	else: s.grace = 0.16 if hand == "rel" else 0.3

func grace(m, dt: float) -> void:
	var s: Dictionary = m.S
	if float(s.get("grace", 0.0)) <= 0: return
	s.grace = float(s.grace) - dt
	if m.holding == (s.graceHand == "hold"): s.grace = 0.0;m.move_judge(0, "react")
	elif s.grace <= 0:
		s.grace = 0.0;slip(m)
		if s.graceHand == "rel" and s.beh in ["run", "dive"]: s.tension += m.shock_amount(1.0 if s.beh == "run" else 0.6) * edge(m);m.buzz([80, 30, 220]);m.play("drag", 2.0, 0.6)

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
			if s.get("fakeTell", false): s.fakeTell = false;s.combo = [];idle(m, "swim", randf_range(0.6, 1.2));return
		"feint":
			if float(s.fair) > 0.6: m.move_judge(0, "react");m.judge_txt = "안 속았다!"
			if not s.combo.is_empty(): begin(m, s.combo.pop_front(), true)
			elif randf() < 0.55: begin(m, "run", true)
			else: idle(m, "swim", randf_range(0.6, 1.0))
			return
		"tired": s.mo = 0;idle(m, "swim", randf_range(0.8, 1.2));return
		"jump": s.landUntil = m.clock + LANDING;open(m, LANDING);return      # 착수 순간의 탭은 다른 몸짓과 겹치지 않는다
		"skim": if s.combo.is_empty(): s.skimEnd = m.clock + 0.4;s.skimUsed = m.holding
		"circle", "thrash", "clone", "glitch":
			var ratio: float = float(s.fair) / maxf(0.01, float(s.fairAll))
			if ratio > 0.68: m.move_judge(2 if ratio > 0.9 else (1 if ratio > 0.8 else 0), "react")
			elif ratio < 0.4: slip(m, "휘둘렸다!")
		"tug":
			var held: float = float(s.tugIn) / tug_span(s)
			if held > 0.4: m.move_judge(2 if held > 0.74 else (1 if held > 0.56 else 0), "resume" if held > 0.56 else "react")
			else: slip(m, "힘에서 밀렸다!");s.dist = maxf(0.0, float(s.dist) - 3.0)
			s.tension = minf(float(s.tension), 60.0)
		"hop":
			var hit := 0;for v in s.hopJ: if v in [1, 2, 3]: hit += 1
			if hit == s.hopJ.size(): m.move_judge(2 if s.hopJ.count(3) == hit else 1, "resume")
			elif hit == 0: slip(m, "놓쳤다!")
		"shake":
			if int(s.shHit) == sways(s): m.move_judge(2 if float(s.shFast) / sways(s) < 0.45 else 1, "resume")
			elif int(s.shHit) == 0: slip(m, "휘둘렸다!")
			else: m.move_judge(0, "react")
		"sand":
			if int(s.saTap) == 0: slip(m, "놓쳤다!")
			if int(s.get("saLeft", 0)) > 0: s.saLeft -= 1;hide(m);return
		"beat":
			var good := 0;for v in s.beatJ: if v in [1, 2]: good += 1
			if good == s.beatJ.size(): note(m, 2 if s.beatJ.count(1) == good else 1)
			elif good == 0: slip(m, "놓쳤다!")
		"storm": if s.stormDone and float(s.stormG) >= 1.0: note(m, 1)
	if is_warning(beh): act(m, s.move if WARN.get(s.move, "") == beh else _act_of(beh));return
	if not s.combo.is_empty(): begin(m, s.combo.pop_front(), true);return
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
		"circle": s.turnT = float(s.get("turnT", 0.0)) + dt;s.circA += dt * (1.9 + 0.8 * hardness(m)) * pace(s, s.turnT);pull = 0.5 if near(s) else 2.4;fair(m, dt)
		"thrash":
			var before: bool = thrashing(s);s.turnT = float(s.get("turnT", 0.0)) + dt;s.thT += dt * pace(s, s.turnT)
			if thrashing(s) and not before: m.buzz([50])
			pull = 3.0 if thrashing(s) else 0.4;fair(m, dt)
		"glitch":
			var broken: bool = glitching(s);s.glT = float(s.glT) + dt
			if glitching(s) and not broken: m.buzz([20, 20, 20, 20, 60]);m.audio_feedback.sound(m, "click", -9.0, 0.6)
			if broken and not glitching(s): jump_away(m)
			pull = 3.0 if glitching(s) else 0.4;fair(m, dt)
		"clone":
			s.cloneT += dt;s.cloneSw -= dt;s.mixT = float(s.get("mixT", 9.0)) + dt
			var mix: Array = s.get("mixAt", [])
			if not mix.is_empty() and float(s.cloneT) >= mix[0]: mix.pop_front();s.mixT = 0.0;m.buzz([40, 30, 40])      # 모였다 흩어지며 자리를 바꾼다
			if s.mixT >= MIX * 0.5 and s.mixT - dt < MIX * 0.5: s.cloneReal = (int(s.cloneReal) + 1 + randi() % 2) % 3
			if s.cloneSw <= 0: s.cloneSub = "rest" if s.cloneSub == "run" else "run";s.cloneSw = randf_range(0.7, 1.0)
			s.fairAll += dt
			if m.holding == (s.cloneSub == "rest") or s.mixT < MIX: s.fair += dt
		"feint": if m.holding: s.fair += dt
		"gather": pull = gather(m, dt)
		"tug": tug(m, dt)
		"hop": hop(m, dt)
		"shake": shake(m, dt)
		"sand": s.saT += dt
		"sulk":      # 3단계는 버티다가 한 번 발버둥 친다
			if float(s.get("kickAt", -1.0)) > 0.0:
				s.kickAt -= dt
				if s.kickAt <= 0.0: s.spikeWarn = 0.55
	return pull
## 깨진 물고기가 다른 자리에 나타난다. 얕은 곳이나 화면 끝에 붙지 않게 한다
func jump_away(m) -> void:
	var s: Dictionary = m.S;var from := Vector2(s.fx, s.fy);var to := from
	for i in 12:
		to = Vector2(randf_range(96.0, 226.0), randf_range(m.WATER + 62.0, maxf(m.WATER + 90.0, m.uw_bot - 34.0)))
		if to.distance_to(from) > 70.0: break
	s.fx = to.x;s.fy = to.y;s.dispY = to.y;s.dartX = 0.0;s.dartV = 0.0;m.motion.blink(m, to)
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
			var off: float = float(s.gaT) - gather_end(s);s.gaDone = true
			if absf(off) <= 0.14: m.move_judge(2, "resume")
			elif absf(off) <= 0.24: m.move_judge(1, "resume")
			elif off > -0.42: m.move_judge(0, "react")
		if not s.gaDone and float(s.gaT) > gather_end(s) + 0.26:
			s.gaDone = true
			if m.holding: s.tension += m.shock_amount(1.0);slip(m);m.play("drag", 2.0, 0.6)
	if was < gather_end(s) and float(s.gaT) >= gather_end(s): m.buzz([200]);m.shake_t = 0.18
	return 0.7 if s.gaT < gather_end(s) else 2.6

func tug(m, dt: float) -> void:
	var s: Dictionary = m.S;s.tugT += dt
	s.tension = clampf(float(s.tension) + (58.0 if m.holding else -58.0) * dt, 6.0, 94.0)
	if absf(float(s.tension) - tug_center(s)) <= tug_half(s): s.tugIn += dt;s.dist = minf(100.0, float(s.dist) + 8.0 * float(s.reelMul) * dt)
	s.slack = 0.0

func hop(m, dt: float) -> void:
	var s: Dictionary = m.S;s.hopT += dt
	for i in s.hopJ.size():
		if s.hopJ[i] == 0 and float(s.hopT) > hop_beats(s)[i] + 0.2: s.hopJ[i] = 4;s.tension += 6.0;m.buzz([70])

func shake(m, dt: float) -> void:
	var s: Dictionary = m.S;s.shT += dt
	if float(s.shT) < sway(s): return
	if not s.shDone: s.tension += 8.0;m.buzz([80])
	if int(s.shI) >= sways(s) - 1: return
	s.shI += 1;s.shT = 0.0;s.shDone = false;s.shSide = -1 if randf() < 0.5 else 1;m.buzz([35])

## 새로 누른 순간. pos는 화면 자리(도리질에서 왼쪽·오른쪽을 가른다)
func on_press(m, fresh: bool, pos: Vector2) -> void:
	if not fresh or str(m.S.get("phase", "")) != "fight" or not m.S.has("mo"): return
	var s: Dictionary = m.S
	match str(s.beh):
		"sulk":
			if float(s.get("handT", 0.0)) < 0.9 and m.clock - float(s.get("pumpAt", -9.0)) > 0.16:
				s.pumps = int(s.get("pumps", 0)) + 1
				if s.pumps >= pumps_needed(s): m.move_judge(1, "react");m.judge_txt = "쑥 뽑혔다!";m.shake_t = 0.15;open(m, OPEN_SECONDS[clampi(int(m.active_region), 0, 5)])
			s.pumpAt = m.clock
		"tired":
			if int(s.taps) < 14: s.taps += 1;push(m, 1.2);s.tapAt = m.clock;m.audio_feedback.sound(m, "record", -15.0, 0.9 + 0.05 * int(s.taps));m.buzz([20])
		"hop":
			var off: float = absf(hop_gap(s, float(s.hopT)));var i := 0
			for j in s.hopJ.size(): if absf(hop_beats(s)[j] - float(s.hopT)) <= off + 0.0001: i = j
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
