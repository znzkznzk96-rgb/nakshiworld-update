extends RefCounted
# 만선 패스의 규칙(2.45): 28일 시즌, 100점마다 한 칸, 50칸. 지금은 공짜 줄만 받을 수 있고, 금색 줄·자라는 낚싯대·고양이 조수는 스토어판부터 열린다.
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
var season := -1
var points := 0
var claimed: Array = []        # 받은 공짜 칸
var boxes := 0                 # 받은 작은 상자
var fish_day := ""
var fish_n := 0
var week := -1
var week_n := 0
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
func level() -> int: return mini(TIERS, points / STEP)
func serialize() -> Dictionary: return {"i": season, "p": points, "c": claimed.duplicate(), "b": boxes, "fd": fish_day, "fn": fish_n, "w": week, "wn": week_n, "o": owed.duplicate()}
func restore(d) -> void:
	season = -1;points = 0;claimed = [];boxes = 0;fish_day = "";fish_n = 0;week = -1;week_n = 0;owed = {}
	if d is Dictionary and d.has("i"):
		season = int(d.i);points = maxi(0, int(d.get("p", 0)));boxes = maxi(0, int(d.get("b", 0)));fish_day = str(d.get("fd", ""));fish_n = maxi(0, int(d.get("fn", 0)));week = int(d.get("w", -1));week_n = maxi(0, int(d.get("wn", 0)))
		var c = d.get("c", [])
		if c is Array: for n in c: if int(n) >= 1 and int(n) <= TIERS and int(n) not in claimed: claimed.append(int(n))
		var o = d.get("o", {})
		if o is Dictionary: for k in ["pearl", "frag", "bait"]: if int(o.get(k, 0)) > 0: owed[k] = int(o[k])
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
func open_tier(tier: int) -> bool: return tier <= level() and tier not in claimed
func ready() -> Array: roll();return range(1, level() + 1).filter(func(n): return n not in claimed)
func boxes_ready() -> int: return maxi(0, (points - TIERS * STEP) / OVER - boxes)
func waiting() -> int: return ready().size() + boxes_ready()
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
