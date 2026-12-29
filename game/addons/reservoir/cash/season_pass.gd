extends RefCounted
# 만선 패스의 규칙(2.45): 28일 시즌, 100점마다 한 칸, 50칸. 금색 줄·자라는 낚싯대·고양이 조수는 스토어판부터 열린다.
# 그 전에는 실험실의 시제품(trial)으로만 켜 볼 수 있다. 시제품으로 올린 칸은 따로 세어 진짜 점수와 공짜 줄은 건드리지 않는다.
const START := 1798383600      # 첫 시즌이 시작하는 날(2026-12-28 0시, 한국 시각)
const LONG := 28 * 86400
const TIERS := 50
const STEP := 100
const FISH_DAY := 100          # 물고기 점수는 하루 100점까지
const QUEST := 20
const QUEST_ALL := 40
const WEEKLY := 100
const WEEKLY_ALL := 100
const WEEK_CAP := 500          # 주간 퀘스트는 사람마다 시작한 날이 달라, 시즌 한 주에 500점까지만 센다
const AD := 30
const OVER := 200              # 50칸을 넘긴 뒤 이만큼마다 작은 상자
const OVER_PEARL := 5
const RODS := ["새싹", "덩굴", "꽃봉오리", "활짝 핀 꽃", "열매", "황금 나무"]      # 0·10·20·30·40·50칸
const JOBS := [["물고기 팔기", "병사 보내기", "★1 감기"], ["보상 챙기기"], ["★2도 감기"], ["미끼 사 오기"], ["수족관 돌보기"], []]      # 고양이가 그 칸부터 맡는 일
const KEYS := [["sell", "send", "reel"], ["care"], ["reel2"], ["bait"], ["aqua"], []]      # 그 일의 이름표(cat_helper.gd)
var season := -1
var points := 0
var claimed: Array = []        # 받은 공짜 칸
var boxes := 0                 # 받은 작은 상자
var fish_day := ""
var fish_n := 0
var week := -1
var week_n := 0
var trial := {}                # 시제품 {on: 산 셈 치기, plus: 올려 본 칸, c: 받은 금색 칸, look: 들고 있는 낚싯대 단계(-1이면 가장 자란 것), off: 고양이에게 맡기지 않은 일, day·did: 오늘 고양이가 대신한 일, again: 다시 보낼 방}. 스토어판에서는 읽지 않는다
var owed := {}                 # 지난 시즌에 받지 않고 둔 것 {진주·조각·미끼: 개수}. 다음에 켰을 때 한꺼번에 준다

static func now() -> float: return Time.get_unix_time_from_system()
static func index(at: float) -> int: return maxi(0, floori((at - START) / LONG))
static func remain(at: float) -> int: return maxi(0, START + (index(at) + 1) * LONG - int(at))
## 시즌이 바뀌었으면 비운다. 번호가 커질 때만 비우므로 폰 시계를 잠깐 뒤로 돌려도 지워지지 않는다
func roll(at := now()) -> void:
	var i := index(at);if i <= season: return
	if season >= 0:
		for n in range(1, level() + 1): if n not in claimed: var what := free_of(n);owed[what.kind] = int(owed.get(what.kind, 0)) + int(what.n)
		if boxes_ready() > 0: owed["pearl"] = int(owed.get("pearl", 0)) + boxes_ready() * OVER_PEARL
	season = i;points = 0;claimed = [];boxes = 0;fish_day = "";fish_n = 0;week = -1;week_n = 0
	if not trial.is_empty(): trial.plus = 0;trial.c = []
func level() -> int: return mini(TIERS, points / STEP)
func serialize() -> Dictionary: return {"i": season, "p": points, "c": claimed.duplicate(), "b": boxes, "fd": fish_day, "fn": fish_n, "w": week, "wn": week_n, "o": owed.duplicate(), "t": trial.duplicate(true)}
func restore(d) -> void:
	season = -1;points = 0;claimed = [];boxes = 0;fish_day = "";fish_n = 0;week = -1;week_n = 0;owed = {};trial = {}
	if d is Dictionary and d.has("i"):
		season = int(d.i);points = maxi(0, int(d.get("p", 0)));boxes = maxi(0, int(d.get("b", 0)));fish_day = str(d.get("fd", ""));fish_n = maxi(0, int(d.get("fn", 0)));week = int(d.get("w", -1));week_n = maxi(0, int(d.get("wn", 0)))
		var c = d.get("c", [])
		if c is Array: for n in c: if int(n) >= 1 and int(n) <= TIERS and int(n) not in claimed: claimed.append(int(n))
		var o = d.get("o", {})
		if o is Dictionary: for k in ["pearl", "frag", "bait"]: if int(o.get(k, 0)) > 0: owed[k] = int(o[k])
		var t = d.get("t", {})
		if t is Dictionary and not t.is_empty():
			trial = {"on": bool(t.get("on", false)), "plus": clampi(int(t.get("plus", 0)), 0, TIERS), "c": [], "look": clampi(int(t.get("look", -1)), -1, 5), "off": [], "day": str(t.get("day", "")), "did": {}, "again": int(t.get("again", 0))}
			if t.get("c", []) is Array: for n in t.c: if int(n) in range(1, TIERS + 1) and int(n) not in trial.c: trial.c.append(int(n))
			if t.get("off", []) is Array: for k in t.off: trial.off.append(str(k))
			if t.get("did", {}) is Dictionary: for k in t.did: trial.did[str(k)] = int(t.did[k])
	roll()

# ── 점수
func add(n: int) -> void: roll();points += maxi(0, n)
func on_catch() -> void:
	roll();var d := Time.get_date_string_from_system()
	if fish_day != d: fish_day = d;fish_n = 0
	if fish_n < FISH_DAY: fish_n += 1;points += 1
func on_daily(all: bool) -> void: add(QUEST + (QUEST_ALL if all else 0))
func on_weekly(all: bool) -> void:
	roll();var w := int((now() - START - season * LONG) / 604800.0)
	if week != w: week = w;week_n = 0
	var n := mini(WEEKLY + (WEEKLY_ALL if all else 0), WEEK_CAP - week_n);week_n += maxi(0, n);add(n)

# ── 칸마다 받는 것 {kind, n}
static func free_of(tier: int) -> Dictionary:
	match tier:
		1: return {"kind": "bait", "n": 10}
		10: return {"kind": "pearl", "n": 30}
		20: return {"kind": "frag", "n": 20}
		30: return {"kind": "pearl", "n": 50}
		40: return {"kind": "frag", "n": 30}
		50: return {"kind": "pearl", "n": 100}
	if tier % 5 == 0: return {"kind": "pearl", "n": 10}
	return {"kind": "pearl", "n": 2} if tier % 2 == 0 else {"kind": "bait", "n": 5}
static func gold_of(tier: int) -> Dictionary:
	match tier:
		0: return {"kind": "pet", "n": 1}
		1: return {"kind": "frag", "n": 100}
		10: return {"kind": "frag", "n": 50}
		20: return {"kind": "card", "n": 1}
		30: return {"kind": "frag", "n": 450}
		40: return {"kind": "view", "n": 1}
		50: return {"kind": "petup", "n": 1}
	if tier % 5 == 0: return {"kind": "frag", "n": 30}
	return {"kind": "frag", "n": 15} if tier % 2 == 0 else {"kind": "bait", "n": 10}
## 미끼는 열어 둔 가장 뒤 낚시터의 일반 미끼로 준다
static func bait_id(m) -> int:
	var far := 0
	for r in 6: if m.region_shop.is_unlocked(r): far = r
	return int(m.region_shop.SPOT_BAITS[far][0])
static func give(m, what: Dictionary) -> void:
	match str(what.kind):
		"pearl": m.pearl += int(what.n)
		"frag": m.pet_hut["f"] = int(m.pet_hut.get("f", 0)) + int(what.n)
		"bait": m.region_shop.stocks[bait_id(m)] += int(what.n)

# ── 금색 줄(시제품)
func bought() -> bool: return bool(trial.get("on", false))
func gold_level() -> int: return mini(TIERS, level() + int(trial.get("plus", 0))) if bought() else 0
## 자란 단계 0~5. 사지 않았으면 -1
func stage() -> int: return gold_level() / 10 if bought() else -1
## 들고 있는 모습. 고른 단계가 아직 안 자랐으면 가장 자란 것
func look() -> int: return mini(stage(), int(trial.look)) if bought() and int(trial.look) >= 0 else stage()
## 고양이가 이 일을 맡고 있는가
func duty(key: String) -> bool:
	if not bought() or key in trial.off: return false
	for i in KEYS.size(): if key in KEYS[i]: return stage() >= i
	return false
func switch(key: String) -> void:
	if key == "send": trial.again = 0
	if key in trial.off: trial.off.erase(key)
	else: trial.off.append(key)
## 그림이 아직 없는 것(시즌 펫·카드·수족관 배경)은 받을 수 없다
static func gold_ready_made(tier: int) -> bool: return str(gold_of(tier).kind) in ["pearl", "frag", "bait"]
func gold_open(tier: int) -> bool: return bought() and tier >= 1 and tier <= gold_level() and tier not in trial.c and gold_ready_made(tier)
func gold_waiting() -> Array: return range(1, gold_level() + 1).filter(gold_open)
func claim_gold(m, tiers: Array) -> Dictionary:
	var got := {"pearl": 0, "frag": 0, "bait": 0};var was := serialize();var hut: Dictionary = m.pet_hut.duplicate(true);var stocks: Array = m.region_shop.stocks.duplicate();var pearl: int = m.pearl
	for n in tiers: if gold_open(n): var what := gold_of(n);give(m, what);got[what.kind] += int(what.n);trial.c.append(n)
	if got.pearl + got.frag + got.bait == 0: return {}
	if m._save_game(): return got
	restore(was);m.pearl = pearl;m.pet_hut = hut;m.region_shop.stocks = stocks;return {"failed": true}
func try_on(on: bool) -> void:
	if trial.is_empty(): trial = {"on": on, "plus": 0, "c": [], "look": -1, "off": [], "day": "", "did": {}, "again": 0}
	else: trial.on = on;trial.again = 0
func try_up() -> void: trial.plus = clampi(((gold_level() / 10) + 1) * 10 - level(), 0, TIERS)
func try_again() -> void: trial.plus = 0;trial.c = [];trial.look = -1
## 고양이가 대신한 일을 센다. 날이 바뀌면 처음부터
func did(job: String) -> int: return int(trial.did.get(job, 0)) if trial.get("day", "") == Time.get_date_string_from_system() else 0
func note(job: String, n := 1) -> void:
	var d := Time.get_date_string_from_system();if trial.get("day", "") != d: trial.day = d;trial.did = {}
	trial.did[job] = int(trial.did.get(job, 0)) + n
func did_all() -> int:
	var n := 0;for row in KEYS: for k in row: n += did(k)
	return n
func open_tier(tier: int) -> bool: return tier <= level() and tier not in claimed
func ready() -> Array: roll();return range(1, level() + 1).filter(func(n): return n not in claimed)
func boxes_ready() -> int: return maxi(0, (points - TIERS * STEP) / OVER - boxes)
func waiting() -> int: return ready().size() + boxes_ready() + gold_waiting().size()
## 고른 칸들을 한꺼번에 받는다. 저장하지 못하면 모두 되돌린다
func claim(m, tiers: Array, with_boxes := false) -> Dictionary:
	var got := {"pearl": 0, "frag": 0, "bait": 0};var was := serialize();var pearl: int = m.pearl;var hut: Dictionary = m.pet_hut.duplicate(true);var stocks: Array = m.region_shop.stocks.duplicate()
	for n in tiers:
		if not open_tier(n): continue
		var what := free_of(n);give(m, what);got[what.kind] += int(what.n);claimed.append(n)
	if with_boxes: var b := boxes_ready();if b > 0: m.pearl += b * OVER_PEARL;got.pearl += b * OVER_PEARL;boxes += b
	if got.pearl + got.frag + got.bait == 0: return {}
	if m._save_game(): return got
	restore(was);m.pearl = pearl;m.pet_hut = hut;m.region_shop.stocks = stocks;return {"failed": true}
## 지난 시즌에 받지 않은 것을 준다. 저장하지 못하면 되돌리고 다음에 다시 준다
func settle(m) -> Dictionary:
	var got := owed;var pearl: int = m.pearl;var hut: Dictionary = m.pet_hut.duplicate(true);var stocks: Array = m.region_shop.stocks.duplicate();owed = {}
	for k in got: give(m, {"kind": k, "n": got[k]})
	if m._save_game(): return got
	owed = got;m.pearl = pearl;m.pet_hut = hut;m.region_shop.stocks = stocks;return {}
