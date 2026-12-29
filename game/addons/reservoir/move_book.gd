extends RefCounted
# 몸짓 도감(v2.35). 실제 저수지 장면을 떠 온 무대에서 몸짓을 처음부터 끝까지 보여 주고, 손을 언제 누르고 떼는지 띠로 같이 보여 준다.
# 물고기의 움직임·번쩍임·물살은 겨루기와 같은 fish_motion.gd, 안내판은 fight_telegraph.gd가 그린다. 겨루는 중의 값은 건드리지 않는다.
const MOVES := preload("res://addons/reservoir/moves.gd")
const MOTION := preload("res://addons/reservoir/fish_motion.gd")
const CUES := preload("res://addons/reservoir/fight_telegraph.gd")
const RHYTHM := preload("res://addons/reservoir/rhythm_moves.gd")
const Art := preload("res://addons/reservoir/shop_restyle.gd")
const INK := Color("382619")
const SOFT := Color("7a6146")
const PAPER := Color("f7ecd2")
const EDGE := Color("5b3a22")
const STAGE := Vector2(218, 186)
const SEA := 111.0      # 무대 안의 수면 높이
const TIP := Vector2(76, 4)      # 낚싯대 끝
const TIER_INK := [Color("5f9a1e"), Color("d98a12"), Color("d8452f")]
const SPEED := 0.62      # 배우기 쉽게 느리게 돌린다
const KEYS := ["swim", "rest", "spike", "tired", "tell", "charge", "dive", "jump", "sulk", "circle", "thrash", "skim", "shake", "hop", "sand", "glitch", "feint", "gather", "tug", "clone", "beat", "storm"]
# t 이름, sign 전조, act 손, gain 보상, anim 순서와 시간
const DATA := {
	"swim": {"t": "헤엄", "sign": "꼬리를 살랑이며 제자리에 떠 있어요.", "act": "꾹 눌러 감아요. 장력이 빨개지기 전에 잠깐 놓아요.", "gain": "거리가 꾸준히 줄어요.", "anim": [["swim", 3.0]]},
	"rest": {"t": "빈틈", "sign": "동작이 끝나면 몸을 늘어뜨리고 라임 고리가 떠요.", "act": "고리가 뜨자마자 새로 눌러 감아요.", "gain": "빨리 누를수록 높은 판정. 물고기가 잠깐 멍해져요.", "anim": [["run", 0.6], ["rest", 1.6]]},
	"spike": {"t": "급당김", "sign": "번개 표시가 차오르며 몸이 떨려요.", "act": "번개가 다 차기 전에 손을 떼요.", "gain": "장력이 튀는 것을 막아요.", "anim": [["swim", 0.7], ["spike_warn", 0.7], ["spike", 0.35], ["rest", 0.8]]},
	"tired": {"t": "기진맥진", "sign": "게이지 아래 기세 여섯 칸이 가득 차면 다음 빈틈에 물고기가 지쳐요.", "act": "마구 두드려요!", "gain": "두드릴 때마다 물고기가 크게 끌려와요.", "anim": [["rest", 0.5], ["tired", 2.8]]},
	"tell": {"t": "돌진", "sign": "몸을 움츠려 뒤로 당기며 붉게 번쩍여요.", "act": "튀어 나가기 직전에 손을 떼고 버텨요.", "gain": "직전에 뗄수록 PERFECT, EXCELLENT.", "anim": [["swim", 0.6], ["tell", 0.9], ["run", 1.2], ["rest", 0.9]]},
	"charge": {"t": "역돌진", "sign": "돌아서서 나를 보며 라임색으로 번쩍여요.", "act": "줄이 느슨해지지 않게 꾹 감아요.", "gain": "거리가 한꺼번에 줄어요.", "anim": [["swim", 0.6], ["turn", 0.9], ["charge", 1.4], ["rest", 0.8]]},
	"dive": {"t": "잠수", "sign": "머리를 숙이고 꼬리를 치켜들어요.", "act": "손을 떼요. 너무 오래 놓으면 거리를 잃어요.", "gain": "직전에 뗄수록 높은 판정.", "anim": [["swim", 0.6], ["nose", 0.9], ["dive", 1.2], ["rest", 0.9]]},
	"jump": {"t": "점프", "sign": "머리를 들고 수면으로 솟구쳐요.", "act": "공중에서는 손을 떼고, 물에 떨어지는 순간 탭!", "gain": "착수 탭이 빠를수록 크게 끌려와요.", "anim": [["swim", 0.5], ["rise", 0.9], ["jump", 1.2], ["land", 0.5], ["rest", 0.6]]},
	"sulk": {"t": "버티기", "sign": "몸을 납작하게 깔고 바닥에 붙어요.", "act": "짧게 톡톡 감아요. 길게 누르면 장력만 올라요.", "gain": "다 감으면 쑥 뽑혀 나와요.", "anim": [["swim", 0.5], ["w_sulk", 0.9], ["sulk", 2.6], ["rest", 0.8]]},
	"circle": {"t": "맴돌기", "sign": "몸을 기울이며 도는 시늉을 해요.", "act": "나에게 다가올 때 감고, 멀어질 때 떼요.", "gain": "박자를 잘 맞추면 끝날 때 판정이 나와요.", "anim": [["swim", 0.4], ["w_circle", 0.9], ["circle", 3.3], ["rest", 0.8]]},
	"thrash": {"t": "몸부림", "sign": "온몸을 부르르 떨어요.", "act": "크게 뒤집을 때 떼고, 잦아들면 감아요.", "gain": "박자를 잘 맞추면 끝날 때 판정이 나와요.", "anim": [["swim", 0.4], ["w_thrash", 0.9], ["thrash", 2.4], ["rest", 0.8]]},
	"skim": {"t": "수면 질주", "sign": "수면 바로 밑으로 올라와 몸을 당겨요.", "act": "물보라가 이는 동안 떼고, 멈추는 순간 감아요.", "gain": "멈춘 순간에 감으면 보너스.", "anim": [["swim", 0.4], ["w_skim", 0.9], ["skim", 1.3], ["rest", 1.0]]},
	"shake": {"t": "도리질", "sign": "머리를 좌우로 흔들어 바늘을 털려 해요.", "act": "화살표가 뜬 쪽 화면을 눌러 반대로 당겨요. 세 번!", "gain": "모두 맞추면 물고기가 멍해져요.", "anim": [["swim", 0.4], ["w_shake", 0.9], ["shake", 3.15], ["rest", 0.8]]},
	"hop": {"t": "연속 점프", "sign": "수면 밑에서 통통 튀며 준비해요.", "act": "떼고 있다가 물에 닿을 때마다 탭! 세 번 튀어요.", "gain": "모두 맞추면 물고기가 멍해져요.", "anim": [["swim", 0.4], ["w_hop", 0.9], ["hop", 2.5], ["rest", 0.8]]},
	"sand": {"t": "모래 연막", "sign": "꼬리로 바닥을 쓸며 가라앉아요.", "act": "모래 속에서 반짝일 때까지 기다렸다가 탭!", "gain": "빨리 찾아낼수록 높은 판정.", "anim": [["swim", 0.4], ["w_sand", 0.9], ["sand", 1.75], ["rest", 0.9]]},
	"glitch": {"t": "오류", "sign": "몸이 뚝 굳어요. 3번 낚시터의 침식된 구역에만 있어요.", "act": "멈춘 동안 감고, 몸이 깨지며 튈 때 떼요.", "gain": "박자를 잘 맞추면 끝날 때 판정이 나와요.", "anim": [["swim", 0.4], ["w_glitch", 0.9], ["glitch", 2.8], ["rest", 0.8]]},
	"feint": {"t": "속임 돌진", "sign": "움츠리지만 붉은색이 아니라 보라색이에요.", "act": "속지 말고 계속 감아요. 바로 뒤에 진짜가 올 수 있어요.", "gain": "끝까지 감으면 기세가 올라요.", "anim": [["swim", 0.6], ["feint", 0.9], ["tell", 0.8], ["run", 1.0], ["rest", 0.6]]},
	"gather": {"t": "기 모으기", "sign": "웅크린 몸으로 물방울이 빨려 들어요.", "act": "꾹 감고 있다가 고리가 몸에 닿는 순간 떼요.", "gain": "딱 맞으면 힘이 헛나가 멍해져요.", "anim": [["swim", 0.4], ["w_gather", 0.9], ["gather", 2.65], ["rest", 0.8]]},
	"tug": {"t": "힘겨루기", "sign": "머리를 돌려 줄을 팽팽하게 당겨요.", "act": "누르고 떼며 장력을 초록 칸 안에 붙들어요.", "gain": "초록 칸에 있는 동안 거리가 줄어요.", "anim": [["swim", 0.4], ["w_tug", 0.9], ["tug", 3.0], ["rest", 0.8]]},
	"clone": {"t": "분신", "sign": "몸이 흐려지며 셋으로 갈라져요.", "act": "낚싯줄이 이어진 물고기만 보고 감고 떼요.", "gain": "진짜를 잘 따라가면 판정이 나와요.", "anim": [["swim", 0.4], ["w_clone", 0.9], ["clone", 3.0], ["rest", 0.6]]},
	"beat": {"t": "박자 두드리기", "sign": "파란 표시가 뜨면 박자가 시작돼요.", "act": "줄어드는 고리가 과녁에 닿을 때 탭! 네 번이에요.", "gain": "맞출 때마다 장력이 내려가고, 다 맞추면 보너스.", "anim": [["swim", 0.4], ["beat", 3.6], ["rest", 0.5]]},
	"storm": {"t": "폭풍 연타", "sign": "번쩍이는 별 표시가 떠요.", "act": "2.6초 안에 열네 번 두드려요.", "gain": "성공하면 크게 끌려오고 장력이 내려가요.", "anim": [["swim", 0.4], ["storm", 3.3], ["rest", 0.5]]},
}
# 2·3단계의 손. 1단계는 DATA의 설명을 쓴다
const TIERS := {
	"tell": ["두 번 이어서 튀어 나가요. 두 번 다 직전에 떼요.", "세 번 이어서 튀어 나가요. 사이사이 짧게 감아요."],
	"charge": ["바로 뒤에 돌진이 이어져요. 꾹 감다가 떼요.", "돌진 뒤에 또 돌아서요. 감고, 떼고, 다시 감아요."],
	"dive": ["올라오며 점프해요. 떼고 있다가 떨어질 때 탭!", "두 번 잠수한 뒤 점프해요. 끝까지 보고 탭!"],
	"jump": ["뜨는 높이가 매번 달라요. 떨어질 때를 눈으로 봐요.", "높이가 다른 점프를 두 번 이어 뛰어요."],
	"sulk": ["더 세게 버텨요. 여덟 번 감아야 뽑혀요.", "여덟 번 감는 사이에 발버둥 쳐요. 번개가 뜨면 떼요."],
	"circle": ["더 빨리 돌아요. 다가올 때 감고 멀어질 때 떼요.", "빨라졌다 느려졌다 해요. 박자 말고 몸을 봐요."],
	"thrash": ["더 잦게 뒤집어요. 뒤집을 때 떼요.", "박자가 들쭉날쭉해요. 글자를 보고 따라가요."],
	"glitch": ["한 번 더 깨지고 사이가 짧아져요. 글자를 봐요.", "네 번 깨져요. 튀는 동안에는 꼭 떼요."],
	"skim": ["끝에서 돌아 한 번 더 달려요. 두 번 다 떼요.", "세 번 달려요. 마지막에 멈출 때 감아요."],
	"shake": ["네 번으로 늘고 더 빨라요.", "다섯 번이고 아주 빨라요."],
	"hop": ["네 번 튀고 더 빨라요.", "다섯 번 튀는데 높이가 다 달라요. 과녁을 보고 탭!"],
	"sand": ["두 번 숨어요. 두 번 다 찾아서 탭!", "세 번 숨고 더 짧게 반짝여요."],
	"feint": ["속임수 뒤에 진짜 돌진이 꼭 와요.", "속임수와 진짜가 섞여서 이어져요. 색을 봐요."],
	"gather": ["모으는 시간이 매번 달라요. 고리만 봐요.", "두 번 이어서 모아요. 길이가 서로 달라요."],
	"tug": ["초록 칸이 더 크게 움직여요.", "초록 칸이 양쪽으로 훌쩍 옮겨 다녀요."],
	"clone": ["한 번 모였다가 자리를 바꿔요. 줄을 놓치지 마요.", "두 번 자리를 바꿔요. 줄이 이어진 쪽만 봐요."],
	"beat": ["다섯 번을 더 빠르게 두드려요.", "여섯 번이 엇박이에요. 고리를 보고 탭!"],
	"storm": ["가운데쯤 '멈춰!'가 떠요. 멈췄다가 다시 두드려요.", "'멈춰!'가 두 번 떠요. 두드리다 멈추고, 또 두드려요."],
}
var tier := 1
var tabs := {}
var motion := MOTION.new()
var key := ""
var last := 0.0
var strip: PackedByteArray = []
var parts: Array = []
var ripples: Array = []
var aura: Dictionary = {}
var tension := 40.0
var scene_art: Texture2D

## 단계마다 보여 줄 순서. 겨루기의 이어지는 몸짓(moves.links)과 같은 차례다
static func anim(k: String, n: int = 1) -> Array:
	if n <= 1: return DATA[k].anim
	match k:
		"tell":
			var out: Array = [["swim", 0.5]]
			for i in n: out.append_array([["tell", 0.75], ["run", 0.9]])
			return out + [["rest", 0.9]]
		"charge": return [["swim", 0.5], ["turn", 0.8], ["charge", 1.2], ["tell", 0.75], ["run", 0.9]] + ([["turn", 0.75], ["charge", 1.1]] if n > 2 else []) + [["rest", 0.8]]
		"dive": return [["swim", 0.5], ["nose", 0.8], ["dive", 1.0]] + ([["nose", 0.75], ["dive", 1.0]] if n > 2 else []) + [["rise", 0.75], ["jump", 1.2], ["land", 0.5], ["rest", 0.6]]
		"jump": return [["swim", 0.4], ["rise", 0.8], ["jump", 1.55], ["land", 0.5]] + ([["swim", 0.6]] if n < 3 else []) + [["rise", 0.75], ["jump", 0.9], ["land", 0.5], ["rest", 0.6]]
		"sulk": return [["swim", 0.4], ["w_sulk", 0.8], ["sulk", 3.4], ["rest", 0.8]] if n < 3 else [["swim", 0.4], ["w_sulk", 0.8], ["sulk", 1.3], ["spike_warn", 0.55], ["spike", 0.3], ["sulk", 2.1], ["rest", 0.8]]
		"skim":
			var out: Array = [["swim", 0.4]]
			for i in n: out.append_array([["w_skim", 0.75], ["skim", 1.1]])
			return out + [["rest", 0.9]]
		"shake": return [["swim", 0.4], ["w_shake", 0.8], ["shake", [0.95 * 4, 0.86 * 5][n - 2]], ["rest", 0.8]]
		"hop": return [["swim", 0.4], ["w_hop", 0.8], ["hop", MOVES.hop_times(n)[-1] + 0.25], ["rest", 0.8]]
		"sand":
			var out: Array = [["swim", 0.4], ["w_sand", 0.8]]
			for i in n: out.append(["sand", 1.6])
			return out + [["rest", 0.8]]
		"feint": return [["swim", 0.5], ["feint", 0.9], ["tell", 0.75], ["run", 0.9]] + ([["feint", 0.9], ["tell", 0.75], ["run", 0.9]] if n > 2 else []) + [["rest", 0.7]]
		"gather": return [["swim", 0.4], ["w_gather", 0.8], ["gather", 2.05]] + ([["rest", 0.8], ["swim", 0.3]] if n < 3 else []) + [["w_gather", 0.75], ["gather", 3.05], ["rest", 0.7]]
		"beat": return [["swim", 0.4], ["beat", [3.75, 4.14][n - 2]], ["rest", 0.5]]
		"storm": return [["swim", 0.4], ["storm", [4.35, 5.4][n - 2]], ["rest", 0.5]]
		"glitch": return [["swim", 0.4], ["w_glitch", 0.8], ["glitch", [1.25 * 3, 1.1 * 4][n - 2]], ["rest", 0.8]]
		"clone": return [["swim", 0.4], ["w_clone", 0.8], ["clone", [3.0, 3.6][n - 2]], ["rest", 0.6]]
	return DATA[k].anim
static func length(k: String, n: int = 1) -> float:
	var total := 0.0
	for step in anim(k, n): total += step[1]
	return total
## 도감 시계의 한 순간. beh 상태, k 그 상태의 진행(0~1), at 상태가 시작된 뒤 지난 시간
static func frame(k: String, elapsed: float, n: int = 1) -> Dictionary:
	var t: float = fposmod(elapsed, length(k, n));var list: Array = anim(k, n)
	for i in list.size():
		if t < list[i][1] or i == list.size() - 1: return {"beh": list[i][0], "k": clampf(t / list[i][1], 0.0, 1.0), "at": t, "span": list[i][1], "index": i, "tier": n, "loop": floori(elapsed / length(k, n))}
		t -= list[i][1]
	return {}
## 그 순간의 물고기 상태를 겨루기와 같은 이름으로 만든다
static func state(f: Dictionary) -> Dictionary:
	var beh: String = f.beh;var t: float = f.at;var n: int = f.get("tier", 1);var spin: float = [t, t * 1.28, t * 1.2 + 0.5 * (1.0 - cos(t * 2.4)) / 2.4][n - 1];var sway: float = [1.05, 0.95, 0.86][n - 1]
	var s := {"tier": n, "hopAt": MOVES.hop_times(n), "gaEnd": f.span - 0.75, "shSpan": sway, "shN": 2 + n, "saSpan": 0.6, "tugSpan": f.span, "pumpN": 6 if n < 2 else 8, "jumpDuration": f.span, "mixT": 9.0, "stormStop": 0.0, "phase": "fight", "beh": beh, "bt": f.span - t, "warningDuration": f.span, "F": 0.2, "grade": 0, "star": 2, "tension": 45.0, "spike": 0.0, "spikeWarn": 0.0, "holdT": fposmod(t, 0.6), "circA": spin * 2.05, "thT": spin, "cloneT": t, "cloneReal": 1, "cloneSub": "run" if fposmod(t, 2.0) < 1.0 else "rest",
		"glT": t, "hopT": t, "gaT": t, "tugT": t, "tugC": 55.0, "shI": int(t / sway), "shT": fposmod(t, sway), "shSide": [-1, 1, -1, -1, 1][mini(4, int(t / sway))], "saT": t, "saAt": 1.0, "saX": [26.0, -26.0, 4.0][f.get("index", 0) % 3], "skimDir": 1, "pumps": mini(6 if n < 2 else 8, int(t / 0.42) + 1 + (3 if n > 2 and f.get("index", 0) > 3 else 0)), "landUntil": 0.0, "jumpUsed": false, "jumpT": t, "stormDone": false, "stormG": clampf((t - 0.7) / 2.4, 0.0, 1.0), "mo": 6 if beh == "tired" else 2, "tutFish": true}
	s.shDone = s.shT > 0.42;s.hitAt = -9.0
	if beh == "clone":
		for at in [[], [1.3], [1.1, 2.2]][n - 1]:
			if t >= at: s.mixT = t - at
			if t >= at + MOVES.MIX * 0.5: s.cloneReal = (int(s.cloneReal) + 1) % 3
	if beh == "storm" and stopping(n, t): s.stormStop = 0.4
	match beh:
		"land": s.beh = "rest";s.landUntil = 1.0 if t < 0.12 else 0.0;s.jumpUsed = t >= 0.12
		"spike_warn": s.beh = "swim";s.spikeWarn = CUES.SPIKE_WARNING * (1.0 - f.k)
		"spike": s.beh = "swim";s.spike = 0.2
	return s
## 폭풍 연타에서 멈춰야 하는 때
static func stopping(n: int, t: float) -> bool:
	for at in [[], [2.0], [1.6, 3.3]][n - 1]: if t >= at and t < at + 0.8: return true
	return false
## 그 순간 손가락이 눌려 있는지
static func pressed(f: Dictionary) -> bool:
	var s: Dictionary = state(f);var t: float = f.at
	match f.beh:
		"land": return t > 0.08
		"rest": return t > 0.12
		"tug": return MOVES.tug_center(s) > 48.0 + 8.0 * sin(t * 9.0)
		"clone": return s.cloneSub == "rest"
		"hop": return absf(MOVES.hop_gap(s, t)) < 0.08
		"shake": return s.shT > 0.34 and s.shT < 0.5
		"sand": return t > 1.2 and t < 1.36
		"beat":
			var at := 0.9
			for gap in [0.0] + RHYTHM.GAPS[int(s.tier) - 1]:
				at += gap
				if absf(t - at) < 0.08: return true
			return false
		"w_shake", "w_clone": return false
		"tell", "nose", "rise", "w_skim", "w_thrash": return f.k < 0.72      # 터지기 직전까지 감다가 뗀다
	match MOVES.want(s):
		"hold": return true
		"pump": return f.beh == "sulk" and fposmod(t, 0.42) < 0.2
		"mash": return (f.beh != "storm" or t > 0.7) and fposmod(t, 0.2) < 0.1
	return false

func open(k: String) -> void:
	key = k;last = 0.0;motion.reset();parts = [];ripples = [];aura = {};tension = 40.0;strip.resize(200)
	for i in 200: strip[i] = 1 if pressed(frame(k, length(k, tier) * i / 200.0, tier)) else 0
## 단계 칸을 눌렀으면 그 단계를 보여 준다
func press(m, pos: Vector2) -> bool:
	for n in tabs:
		if tabs[n].has_point(pos):
			if n != tier: tier = n;key = "";m.lesson_clock = m.ui_clock - 0.3;m.audio_feedback.sound(m, "click", -10.0, 1.0 + 0.1 * n)
			return true
	return false

## 무대 안에서 물고기가 있을 자리와 보는 쪽
func place(s: Dictionary, f: Dictionary) -> Array:
	var p := Vector2(132, SEA + 32);var face := -1.0;var k: float = f.k;var t: float = f.at
	match f.beh:
		"run": p.x += 46.0 * (1.0 - pow(1.0 - k, 2.4));face = 1.0
		"charge": p.x -= 34.0 * (1.0 - pow(1.0 - k, 2.0))
		"turn": face = 1.0 if k < 0.5 else -1.0
		"dive": p += Vector2(20.0 * k, 26.0 * (1.0 - pow(1.0 - k, 2.2)));face = 1.0
		"rise": p.y = lerpf(p.y, SEA + 14, k * k)
		"jump": p.y = SEA + 6 - sin(k * PI) * 52.0
		"land": p.y = lerpf(SEA + 8, SEA + 24, k)
		"w_sulk", "w_sand": p.y += 24.0 * k
		"sulk": p.y += 30.0
		"circle": p += Vector2(cos(s.circA) * 34.0, sin(s.circA) * 13.0);face = -1.0 if sin(s.circA) >= 0 else 1.0
		"w_skim", "w_hop": p = p.lerp(Vector2(88, SEA + 14), smoothstep(0.0, 1.0, k)) if f.index < 2 else Vector2(174 if f.index % 4 == 3 else 88, SEA + 14)
		"skim": p = Vector2(88.0 + 86.0 * (k if f.index % 4 == 2 else 1.0 - k), SEA + 8);face = 1.0 if f.index % 4 == 2 else -1.0
		"hop":
			var u: float = clampf(t / s.hopAt[-1], 0.0, 1.0)
			p = Vector2(88.0 + 84.0 * u, SEA + 7 - sin(MOVES.hop_step(s, t).y * PI) * 34.0);face = 1.0
		"glitch": p += [Vector2.ZERO, Vector2(34, 16), Vector2(-26, 24), Vector2(20, -6), Vector2(-34, 8)][mini(4, int(t / MOVES.glitch_span(s)))] + (Vector2(sin(t * 90.0) * 5.0, 0) if MOVES.glitching(s) else Vector2.ZERO)
		"clone": p += Vector2(38.0, 15.0) * (int(s.cloneReal) - 1) * minf(1.0, t / 0.3) * absf(clampf(float(s.mixT) / (MOVES.MIX * 0.5) - 1.0, -1.0, 1.0))
		"sand": p += Vector2(s.saX * smoothstep(0.75, 1.0, t), 30.0)
		"rest": if key == "rest": p.x += 0.0
	return [p, face]

func draw(m, elapsed_real: float) -> void:
	var elapsed: float = elapsed_real * SPEED
	if key != m.lesson_key: open(m.lesson_key)
	var span: float = length(key, tier)
	var dt: float = clampf(elapsed - last, 0.0, 0.05);last = elapsed
	var data: Dictionary = DATA[key];var h: float = m.get_viewport_rect().size.y;var f: Dictionary = frame(key, elapsed, tier);var hand: bool = pressed(f)
	var card := Rect2(14, roundf(h * 0.47 - 214), 242, 428);var mine: bool = m.lesson_after == "book"
	m._ui_rect(Rect2( - m.ox, 0, m.VW + 2 * m.ox, h), Color(0.03, 0.05, 0.10, 0.72))
	m.text_items = m.text_items.filter(func(it): return it[1].y < card.position.y - 4 or it[1].y > card.end.y + 14)
	var pop: float = clampf(elapsed_real / 0.2, 0.0, 1.0)
	if pop < 1.0 and m.lesson_after != "book": _panel(m, Rect2(card.get_center() - card.size * (0.4 + 0.6 * pop) * 0.5, card.size * (0.4 + 0.6 * pop)));return
	_panel(m, card)
	var stage := Rect2(card.position + Vector2(12, 34), STAGE)
	if mine: Art.header(m, Rect2(card.position + Vector2(5, 5), Vector2(card.size.x - 10, 26)))
	var c1: int = m.ui_commands.size();var t1: int = m.text_items.size();_stage(m, stage, f, dt, hand)
	if mine: var cut: Array = [m.ui_commands.slice(c1), m.text_items.slice(t1)];m.ui_commands.resize(c1);m.text_items.resize(t1);m.ui_commands.append(["clip_group", stage, cut[0], cut[1]])
	# 무대 밖으로 나간 그림을 종이로 덮는다
	else: for r in [Rect2(card.position + Vector2(3, 3), Vector2(236, 31)), Rect2(card.position.x + 3, stage.position.y, 9, STAGE.y), Rect2(stage.end.x, stage.position.y, 9, STAGE.y), Rect2(card.position.x + 3, stage.end.y, 236, card.end.y - stage.end.y - 3)]: m._ui_rect(r, PAPER)
	m._ui_rect(stage.grow(1), EDGE, false, 1);m._ui_rect(stage.grow(2), Color("c9a468"), false, 1)
	var new: bool = not mine
	tabs = {}
	if new or not TIERS.has(key): m._text(data.t if tier < 2 else "%s %d단계" % [data.t, tier], Vector2(135, card.position.y + 23), 16, INK if new else Color("fff0d1"), true, 200, true)
	else:
		m._text(data.t, Vector2(card.position.x + 14, card.position.y + 23), 16, Color("fff0d1"), false, 130, true)
		var top: int = maxi(1, int(m.TUT.get("tiers", {}).get(key, 1)))
		for n in [1, 2, 3]:
			var b := Rect2(card.end.x - 92 + (n - 1) * 27, card.position.y + 8, 25, 18);var c: Color = TIER_INK[n - 1]
			m._ui_rect(b, EDGE if n <= top else Color("b9a684"));m._ui_rect(b.grow(-1), c if n == tier else (Color("fff6df") if n <= top else Color("e6d6b3")))
			m._text(str(n) if n <= top else "?", b.get_center() + Vector2(0, 4), 12, (Color.WHITE if n == tier else INK) if n <= top else Color("9c8a68"), true, 24)
			if n <= top: tabs[n] = b.grow(3)
	if new: _tag(m, Vector2(card.position.x + 12, card.position.y + 9), "새 몸짓", Color("e2604f"))
	# 손: 눌렀을 때 버튼이 들어가고 빛난다
	var y: float = stage.end.y + 10;var c := Vector2(card.position.x + 31, y + 17)
	m._ui_circle(c + Vector2(0, 2), 15, Color("a7793f"));m._ui_circle(c + Vector2(0, 2 if hand else -1), 14, Color("cdff54") if hand else Color("f2dcae"));m._ui_circle(c + Vector2(0, 2 if hand else -1), 11, Color("9fdc36") if hand else Color("e3c58c"))
	m._text("누름" if hand else "뗌", c + Vector2(0, 6 if hand else 3), 10, Color("24400a") if hand else SOFT, true, 28, true)
	# 시간 띠: 밝은 곳이 누르는 때
	var bar := Rect2(card.position.x + 54, y + 13, 176, 12);var at: float = fposmod(elapsed, span) / span;var x := 0.0
	m._ui_rect(bar.grow(1), EDGE);m._ui_rect(bar, Color("3b4654"))
	var i := 0
	while i < 200:      # 이어진 누름은 한 칸으로 그린다
		if strip[i] == 1:
			var j := i
			while j < 200 and strip[j] == 1: j += 1
			var on: bool = at * 200.0 >= i and at * 200.0 < j
			m._ui_rect(Rect2(bar.position.x + bar.size.x * i / 200.0, bar.position.y, maxf(2.0, bar.size.x * (j - i) / 200.0), bar.size.y), Color("d8ff70") if on else Color("8fc93a"));i = j
		i += 1
	for step in anim(key, tier):      # 전조·동작·빈틈의 이름표
		var w: float = bar.size.x * step[1] / span;var name: String = _part(step[0])
		if x > 0.0: m._ui_rect(Rect2(bar.position.x + x, bar.position.y - 2, 1, 16), Color(1, 1, 1, 0.8))
		if name != "" and w > 22: m._text(name, Vector2(bar.position.x + x + w * 0.5, bar.position.y - 5), 10, Color("d0452f") if name == "전조" else SOFT, true, 60)
		x += w
	m._ui_rect(Rect2(roundf(bar.position.x + bar.size.x * at) - 1, bar.position.y - 3, 3, 18), EDGE);m._ui_rect(Rect2(roundf(bar.position.x + bar.size.x * at), bar.position.y - 2, 1, 16), Color.WHITE)
	y += 48
	for row in [["전조", data.sign, Color("e2604f")], ["손", data.act if tier < 2 or not TIERS.has(key) else TIERS[key][tier - 2], Color("5f9a1e")], ["보상", data.gain, Color("c98a12")]]:
		_tag(m, Vector2(card.position.x + 12, y - 10), row[0], row[2])
		var text: String = m._ui_wrap(row[1], 12, 188, 2);m._text(text, Vector2(card.position.x + 44, y + 1), 12, INK, false, 192)
		y += 40.0 if text.contains("\n") else 28.0
	if m.dia.on("reel") and key not in m.power.TAP_CARDS: m._text("전동릴은 반대예요. 떼면 감기고 누르면 멈춰요", Vector2(135, card.end.y - 25), 10, Color("b8421c"), true, 232)
	m._text("탭하면 계속" if new else ("탭하면 목록으로" if tabs.size() < 2 else "숫자는 단계 · 다른 곳을 탭하면 목록으로"), Vector2(135, card.end.y - 12), 10, SOFT, true)
static func _part(beh: String) -> String:
	if beh in ["swim", "spike", "land"]: return ""
	if beh == "spike_warn" or MOVES.is_warning(beh): return "전조"
	return "빈틈" if beh == "rest" else "동작"

func _panel(m, r: Rect2) -> void:
	if m.lesson_after == "book": Art.panel(m, r);return
	r = Rect2(r.position.round(), r.size.round())
	m._ui_rect(Rect2(r.position + Vector2(3, 4), r.size), Color(0, 0, 0, 0.4));m._ui_rect(r, EDGE);m._ui_rect(r.grow(-1), Color("d9a95c"));m._ui_rect(r.grow(-3), PAPER)
	for p in [r.position, Vector2(r.end.x - 7, r.position.y), Vector2(r.position.x, r.end.y - 7), r.end - Vector2(7, 7)]: m._ui_rect(Rect2(p, Vector2(7, 7)), EDGE);m._ui_rect(Rect2(p + Vector2(2, 2), Vector2(3, 3)), Color("ffd977"))
func _tag(m, p: Vector2, text: String, c: Color) -> void:
	var w: float = maxf(28.0, ceilf(m._text_w(text, 10)) + 8);m._ui_rect(Rect2(p, Vector2(w, 15)), c);m._ui_rect(Rect2(p + Vector2(0, 14), Vector2(w, 1)), c.darkened(0.3));m._text(text, p + Vector2(w * 0.5, 11), 10, Color.WHITE, true, w)

## 무대. 겨루기 값들을 잠깐 바꿔 끼우고 같은 연출 코드를 돌린 뒤 그대로 되돌린다
func _stage(m, box: Rect2, f: Dictionary, dt: float, hand: bool) -> void:
	if scene_art == null: scene_art = load("res://art/ui/moves/stage.png")
	m._ui_texture_rect(scene_art, box, false, Color.WHITE)
	var s: Dictionary = state(f);tension = clampf(tension + (22.0 if hand else -48.0) * dt * (2.0 if f.beh in ["sulk", "tug"] else 1.0), 12.0, 82.0);s.tension = tension if f.beh != "tug" else MOVES.tug_center(s) + sin(f.at * 9.0) * 8.0
	var keep := {};for name in ["S", "parts", "ripples", "clock", "holding", "shake_t", "hitstop", "aura", "WATER", "active_region", "fish_mouth", "oy", "top_y", "uw_bot"]: keep[name] = m.get(name)
	m.ui_demo = true;m.S = s;m.parts = parts;m.ripples = ripples;m.clock = last;m.holding = hand;m.aura = aura;m.WATER = box.position.y + SEA;m.active_region = 0;m.oy = 0.0;m.top_y = -200.0;m.uw_bot = box.end.y
	var sp: int = int(keep.S.get("sp", 3));if sp < 0 or sp >= m.fish_used.size(): sp = 3
	var used: Rect2i = m.fish_used[sp];var long: float = minf(46.0, 26.0 * used.size.x / maxf(1.0, used.size.y))
	var spot: Array = place(s, f);var at: Vector2 = box.position + spot[0];var face: float = spot[1]
	aura.L = long
	var body: Dictionary = motion.step(m, dt, at, face);var p: Vector2 = at + body.at * 0.8
	var pose := {"rig": body.rig, "swim": last * 1.3, "tint": body.tint}
	motion.draw_behind(m, p, face)
	if f.beh == "clone":
		var wide: float = minf(1.0, f.at / 0.3) * absf(clampf(float(s.mixT) / (MOVES.MIX * 0.5) - 1.0, -1.0, 1.0))
		for side in [-1, 0, 1]: if side != int(s.cloneReal) - 1: m._shadow_fish(p + Vector2(38.0, 15.0) * (side - int(s.cloneReal) + 1) * wide, 0, 0, last * 1000.0, "", false, 2.0, {"rig": motion.twin, "swim": last * 1.3 + side, "shift": side * 1.7}, 0.0, sp, -1.0, 1.0, long)
	m._shadow_fish(p, 0, 0, last * 1000.0, s.cloneSub if s.beh == "clone" else s.beh, s.spike > 0, 2.0, pose, 0.0, sp, face, 1.0, long)
	var mouth: Vector2 = m.fish_mouth;_line(m, box.position + TIP, mouth, m.tension_line_color(s.tension), 14.0 if s.beh == "charge" and not hand else 0.0)
	motion.draw_front(m, p);_drops(m, dt, box)
	if f.beh in ["beat", "storm"]: m.rhythm.draw_demo(m, f.beh, f.at, p, box.position + Vector2(30, 0))
	s.tensionHud = Vector2(clampf(p.x - 22.0, box.position.x + 3, box.end.x - 48), clampf(p.y - 30.0, box.position.y + 26, box.end.y - 40));_gauge(m, s)
	var cue = m.lesson_telegraph;cue.duration = f.span;cue.reel_used = f.beh != "rest" or f.at > 0.12;cue.reel_until = last + CUES.PERFECT_WINDOW - f.at
	if s.landUntil > 0: s.landUntil = last + 0.5 - f.at
	cue.flash_until = last + 0.42 - f.at if f.beh in ["rest", "land"] and f.at > 0.12 else -1.0
	cue.draw(m, p, long)
	aura = m.aura;parts = m.parts;ripples = m.ripples
	for name in keep: m.set(name, keep[name])
	m.ui_demo = false
func _line(m, a: Vector2, b: Vector2, c: Color, sag: float) -> void:
	var n: int = int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	for i in range(0, n, 2):
		var u: float = float(i) / n;m._ui_rect(Rect2((a.lerp(b, u) + Vector2(0, sin(u * PI) * sag)).round(), Vector2(1, 2)), c)
func _drops(m, dt: float, box: Rect2) -> void:
	for q in m.parts:
		q.life -= dt;q.p += q.v * dt
		if q.kind == "drop": q.v.y += 220.0 * dt
		if box.has_point(q.p) and (q.kind == "drop") == (q.p.y < m.WATER): m._ui_rect(Rect2(q.p.round(), Vector2(1, 2) if q.kind == "drop" else Vector2.ONE * (2 if q.sz >= 3 else 1)), Color(q.col, clampf(q.life / q.max, 0, 1) * 0.85))
	m.parts = m.parts.filter(func(q): return q.life > 0)
func _gauge(m, s: Dictionary) -> void:
	var p: Vector2 = s.tensionHud.round();var v: float = clampf(s.tension / 100.0, 0, 1)
	m._ui_rect(Rect2(p, Vector2(44, 8)).grow(1), Color("101c1e"));m._ui_rect(Rect2(p, Vector2(44, 8)), Color("d9cca6"));m._ui_rect(Rect2(p + Vector2.ONE, Vector2(42, 6)), Color("263c39"));m._ui_rect(Rect2(p + Vector2.ONE, Vector2(roundf(42 * v), 6)), m.tension_line_color(s.tension) if v >= 0.4 else Color("8ed274"))
	if s.beh in ["tug", "w_tug"]:
		var mid: float = MOVES.tug_center(s);var half: float = MOVES.tug_half(s);m._ui_rect(Rect2(p.x + 1 + 42 * (mid - half) / 100.0, p.y - 2, 42 * half * 2 / 100.0, 12), Color(0.55, 1.0, 0.45, 0.5));m._ui_rect(Rect2(p.x + 42 * v, p.y - 3, 2, 14), Color.WHITE)

## 목록. 만난 몸짓은 작은 창 안에서 물고기가 그 몸짓을 되풀이해 보여 준다
func draw_list(m) -> void:
	var h: float = m.get_viewport_rect().size.y;var r: Rect2 = m.desk.panel_for(m, h, "set", "몸짓 도감", 476.0, 0.0, true);m.desk.at_tab(m, "book", 1);var t: float = m.ui_clock
	var seen := 0;for k in KEYS: if k in m.TUT.seen: seen += 1
	var x := r.position.x + 12.0;var y := r.position.y + 51.0;m._text("만난 몸짓", Vector2(x + 1, y + 11), 11, INK, false, 80);var n := "%d / %d" % [seen, KEYS.size()];m._text(n, Vector2(x + 229 - m._text_w(n, 11), y + 11), 11, Color("a8641c") if seen == KEYS.size() else SOFT, false, 60)
	preload("res://addons/reservoir/codex_ui.gd").gauge(m, Rect2(x, y + 16, 230, 6), float(seen) / KEYS.size());y += 27.0
	var rects := {};var sp: int = 3;var pic: Texture2D = m.fish_tex[sp];var used := Rect2(m.fish_used[sp]);var long := 25.0;var size := Vector2(long, roundf(long * used.size.y / used.size.x))
	var pitch := minf(53.0, floorf((r.end.y - 18.0 - y - 50.0) / 7.0))      # 여덟 줄이 목록 안에 다 들어가게
	for i in KEYS.size():
		var k: String = KEYS[i];var b := Rect2(x + (i % 3) * 78, y + (i / 3) * pitch, 74, 50);var known: bool = k in m.TUT.seen
		m._ui_rect(Rect2(b.position + Vector2(1, 2), b.size), Color(0.2, 0.12, 0.05, 0.22));m._ui_rect(b, Color("8a5a2c") if known else Color("b9a684"));m._ui_rect(b.grow(-1), Color("fffaea") if known else Color("e6d6b3"));m.ui_commands.append(["mark", b])
		var win := Rect2(b.position + Vector2(3, 3), Vector2(68, 30));var sea: Array = [Color("a9dbe6"), Color("4f9fbc"), Color("2f7596"), Color("1f587a"), Color("17405e")] if known else [Color("cdbb95"), Color("c4b189"), Color("c4b189"), Color("bba77e"), Color("bba77e")]
		for j in 5: m._ui_rect(Rect2(win.position + Vector2(0, j * 6), Vector2(68, 6)), sea[j])
		m._text(DATA[k].t if known else "???", Vector2(b.get_center().x, b.end.y - 6), 10, INK if known else Color("9c8a68"), true, 72)
		if not known: m._text("?", win.get_center() + Vector2(0, 5), 14, Color("9c8a68"), true);continue
		m._ui_rect(Rect2(win.position + Vector2(0, 6), Vector2(68, 1)), Color(1, 1, 1, 0.55));for j in 2: m._ui_rect(Rect2(win.position + Vector2(fposmod(j * 34.0 + t * 6.0 + i * 11.0, 60.0), 8 + j * 3).round(), Vector2(7, 1)), Color(1, 1, 1, 0.22))
		var f: Dictionary = frame(k, t * SPEED + i * 0.37);var s: Dictionary = state(f);var spot: Array = place(s, f);var p: Vector2 = win.position + Vector2(clampf(37.0 + (spot[0].x - 132.0) * 0.36, 14.0, 54.0), clampf(18.0 + (spot[0].y - SEA - 32.0) * 0.32, 3.0, 24.0));var act: String = _part(f.beh)
		if act == "전조": p.x += roundf(sin(t * 46.0 + i)) * 0.8
		elif act == "동작": for j in 3: m._ui_rect(Rect2((p + Vector2(-spot[1] * (15.0 + j * 4.0) - spot[1] * fposmod(t * 30.0, 4.0), j * 3 - 3)).round(), Vector2(4, 1)), Color(1, 1, 1, 0.5))
		var half := size * 0.5;m._ui_texture_rect_region(pic, Rect2((p - half).round(), Vector2(size.x * spot[1], size.y)), used, Color(1.0, 0.75, 0.7) if act == "전조" else Color.WHITE)
		var cue: Dictionary = _sign(k);var chip := Rect2(win.position + Vector2(1, 1), Vector2(14, 14));m._ui_rect(chip, Color(0.05, 0.1, 0.16, 0.72));m.ui_demo = true
		for q in m.lesson_telegraph.mask(cue.shape): m._ui_rect(Rect2(chip.get_center().round() + Vector2(q) - Vector2(6, 6), Vector2.ONE), cue.color)
		m.ui_demo = false
		if TIERS.has(k):      # 만나 본 단계
			var top: int = maxi(1, int(m.TUT.get("tiers", {}).get(k, 1)))
			for j in 3: m._ui_rect(Rect2(win.end.x - 16 + j * 5, win.position.y + 2, 4, 4), Color(0.05, 0.1, 0.16, 0.72));if j < top: m._ui_rect(Rect2(win.end.x - 15 + j * 5, win.position.y + 3, 2, 2), TIER_INK[j].lightened(0.2))
		rects[k] = b
	m._text("만난 몸짓을 누르면 다시 배울 수 있어요", Vector2(135, r.end.y - 11), 10, SOFT, true)
	m.set_rects = {"close": m.desk.close_rect, "back": m.desk.back_rect, "panel": r, "book": rects}
func press_list(m, pos: Vector2) -> void:
	for k in m.set_rects.book: if m.set_rects.book[k].has_point(pos): m.audio_feedback.sound(m, "ui_page", -9.0);m.open_card(k, "book");return
	m.SETTINGS.press(m, pos)
func _sign(k: String) -> Dictionary:
	var shape: String = {"swim": "ring", "rest": "ring", "spike": "bolt", "tired": "burst", "tell": "right", "charge": "left", "dive": "down", "jump": "up", "sulk": "clamp", "circle": "cycle", "thrash": "zigzag", "glitch": "disc", "skim": "wave", "shake": "zigzag", "hop": "wave", "sand": "disc", "feint": "right", "gather": "burst", "tug": "clamp", "clone": "clones", "beat": "disc", "storm": "burst"}[k]
	for step in DATA[k].anim:
		if _part(step[0]) == "전조" or step[0] in ["feint", "beat", "storm", "tired"]: return {"shape": shape, "color": MOTION.signal_color(state({"beh": step[0], "k": 0.5, "at": 0.1, "span": step[1]}))}
	return {"shape": shape, "color": MOTION.LIME}
