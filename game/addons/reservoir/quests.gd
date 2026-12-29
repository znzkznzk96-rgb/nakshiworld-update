extends RefCounted
# 퀘스트: 메인(한 번씩 받는 과제, 새 낚시터·탐험 단계가 열리면 새 묶음이 보인다)과 일일(날마다 3개).
# 진행 기록을 따로 연결하지 않고 저장된 상태를 읽어서 달성 여부를 정한다.
# 일일은 하루 시작 때 지금 수치를 기준으로 저장해 두고, 이후 늘어난 만큼을 센다.
const CATALOG = preload("res://addons/reservoir/regional_catalog.gd")
const SPOTS = preload("res://addons/reservoir/spot_selection.gd")
const FISH_PER_SPOT := 20
const MULT := [1.0, 1.5, 2.0, 2.5, 3.0, 4.0]
const OPEN_PEARL := [0, 30, 40, 50, 60, 80]
const SHORT := ["저수지", "계곡", "타일 바다", "균열 해역", "심해 사무실", "우주 바다"]
const PART_NAMES := ["찌", "바늘", "줄", "릴"]
const PART_PEARL := [5, 10, 10, 15]
const DEX_STEPS := [[25, 10], [50, 15], [75, 20], [100, 25]]
const GRADE_NAMES := ["노멀", "레어", "유니크", "전설", "신화"]
const DAILY_REWARD := 3
const DAILY_BONUS := 6
const MAIN_SCALE := 0.5   # 메인 진주는 아래 표 값의 절반
const DAILY_COUNT := 3
const WEEKLY_REWARD := 10
const WEEKLY_BONUS := 25
const WEEKLY_COUNT := 4
# 주간 후보(시작한 순간부터 7일마다 새로 뽑는다). group이 같은 것은 한꺼번에 뽑히지 않는다.
const WEEKLY_POOL := [
	{"id": "wfish100", "title": "물고기 100마리 낚기", "group": "fish", "metric": "fish", "goal": 100},
	{"id": "wfish200", "title": "물고기 200마리 낚기", "group": "fish", "metric": "fish", "goal": 200},
	{"id": "wrare20", "title": "레어 이상 20마리", "group": "rare", "metric": "rare", "goal": 20},
	{"id": "wrare40", "title": "레어 이상 40마리", "group": "rare", "metric": "rare", "goal": 40},
	{"id": "wuni3", "title": "유니크 이상 3마리", "group": "uni", "metric": "uni", "goal": 3},
	{"id": "wuni5", "title": "유니크 이상 5마리", "group": "uni", "metric": "uni", "goal": 5},
	{"id": "wdex5", "title": "새 물고기 5종 등록", "group": "dex", "metric": "dex", "goal": 5, "need": "dex5"},
	{"id": "wdex10", "title": "새 물고기 10종 등록", "group": "dex", "metric": "dex", "goal": 10, "need": "dex10"},
	{"id": "wpull5", "title": "펫 5회 뽑기", "group": "pull", "metric": "pull", "goal": 5, "need": "pull5"},
	{"id": "wpull10", "title": "펫 10회 뽑기", "group": "pull", "metric": "pull", "goal": 10, "need": "pull10"},
	{"id": "wrun7", "title": "탐험 7번 출발하기", "group": "run", "metric": "run", "goal": 7, "need": "run"},
	{"id": "wrun14", "title": "탐험 14번 출발하기", "group": "run", "metric": "run", "goal": 14, "need": "run"},
]
# 일일 후보. group이 같은 것은 한꺼번에 뽑히지 않는다. need: 지금 할 수 있는 사람에게만 나온다.
const DAILY_POOL := [
	{"id": "fish20", "title": "물고기 20마리 낚기", "group": "fish", "metric": "fish", "goal": 20},
	{"id": "fish50", "title": "물고기 50마리 낚기", "group": "fish", "metric": "fish", "goal": 50},
	{"id": "rare3", "title": "레어 이상 3마리", "group": "grade", "metric": "rare", "goal": 3},
	{"id": "rare8", "title": "레어 이상 8마리", "group": "grade", "metric": "rare", "goal": 8},
	{"id": "uni1", "title": "유니크 이상 1마리", "group": "grade", "metric": "uni", "goal": 1},
	{"id": "dex1", "title": "새 물고기 1종 등록", "group": "dex", "metric": "dex", "goal": 1, "need": "dex"},
	{"id": "dex3", "title": "새 물고기 3종 등록", "group": "dex", "metric": "dex", "goal": 3, "need": "dex3"},
	{"id": "pull1", "title": "펫 1회 뽑기", "group": "pull", "metric": "pull", "goal": 1, "need": "pull1"},
	{"id": "pull3", "title": "펫 3회 뽑기", "group": "pull", "metric": "pull", "goal": 3, "need": "pull3"},
	{"id": "run1", "title": "탐험 1번 출발하기", "group": "run", "metric": "run", "goal": 1, "need": "run"},
	{"id": "run3", "title": "탐험 3번 출발하기", "group": "run", "metric": "run", "goal": 3, "need": "run"},
]
var main_list: Array = []
var claimed: Array = []
var runs := 0
var daily := {"d": "", "picks": [], "base": {}, "claimed": []}
var weekly := {"w": "", "picks": [], "base": {}, "claimed": []}
var week_anchor := 0   # 주간 시작 기준 시각(unix 초)

func _init() -> void:
	main_list = _build_main()

func _round(v: float) -> int: return int(roundf(v / 5.0)) * 5
func _spot_size(r: int) -> int: return clampi(CATALOG.NAMES.size() - r * FISH_PER_SPOT, 0, FISH_PER_SPOT)

func _build_main() -> Array:
	var list: Array = []
	for g in range(1, 5):
		list.append({"id": "g%d" % g, "title": "첫 %s 낚기" % GRADE_NAMES[g], "kind": "grade", "arg": g, "goal": 1, "pearl": [0, 10, 20, 30, 50][g], "spot": -1})
	list.append({"id": "u1", "title": "첫 병사 연성", "kind": "soldiers", "goal": 1, "pearl": 10, "spot": -1})
	list.append({"id": "a1", "title": "수족관에 물고기 전시", "kind": "aqua", "goal": 1, "pearl": 10, "spot": -1})
	for pair in [["n1", 1, 10], ["n10", 10, 30], ["n30", 30, 50], ["n100", 100, 100]]:
		list.append({"id": pair[0], "title": "펫 %d회 뽑기" % pair[1] if pair[1] > 1 else "첫 펫 뽑기", "kind": "pulls", "goal": pair[1], "pearl": pair[2], "spot": -1})
	for pair in [["k5", 5, 20], ["k10", 10, 40], ["k20", 20, 80]]:
		list.append({"id": pair[0], "title": "펫 %d종 모으기" % pair[1], "kind": "pets", "goal": pair[1], "pearl": pair[2], "spot": -1})
	for rd in [[1, 10, 0], [5, 20, 0], [10, 50, 1], [15, 50, 1], [20, 100, 3]]:
		var title := "탐험 %d방 돌파" % rd[0]
		if rd[0] == 10: title = "탐험 1단계 돌파"
		elif rd[0] == 20: title = "탐험 2단계 돌파"
		list.append({"id": "r%d" % rd[0], "title": title, "kind": "round", "arg": rd[0], "goal": 1, "pearl": rd[1], "pouch": rd[2], "spot": -1, "stage": 2 if rd[0] > 10 else 1})
	for r in 6:
		var nm: String = SHORT[r]
		var mult: float = MULT[r]
		if r > 0: list.append({"id": "s%d" % r, "title": "%s 열기" % SPOTS.NAMES[r], "kind": "spot", "arg": r, "goal": 1, "pearl": OPEN_PEARL[r], "spot": r, "show_before": true})
		for slot in 4:
			list.append({"id": "p%d_%d" % [r, slot], "title": "%s %s 장만" % [nm, PART_NAMES[slot]], "kind": "part", "arg": r, "slot": slot, "goal": 1, "pearl": _round(PART_PEARL[slot] * mult), "spot": r})
		var total := _spot_size(r)
		for step in DEX_STEPS:
			list.append({"id": "x%d_%d" % [r, step[0]], "title": "%s 도감 %d%%" % [nm, step[0]], "kind": "spot_dex", "arg": r, "goal": maxi(1, ceili(total * step[0] / 100.0)), "pearl": _round(step[1] * mult), "spot": r})
		for g in [2, 3]:
			list.append({"id": "y%d_%d" % [r, g], "title": "%s 첫 %s" % [nm, GRADE_NAMES[g]], "kind": "spot_grade", "arg": r, "grade": g, "goal": 1, "pearl": _round([0, 0, 20, 30][g] * mult), "spot": r})
	for q in list: q.pearl = maxi(1, roundi(int(q.pearl) * MAIN_SCALE))
	# 낚시터별 추가분(보상은 기존보다 적게): 낚시 횟수 · 레어 도감
	for r in 6:
		var mult: float = MULT[r]
		var nm: String = SHORT[r]
		for step in [[100, 3], [300, 5], [1000, 8]]:
			list.append({"id": "f%d_%d" % [r, step[0]], "title": "%s 물고기 %d마리" % [nm, step[0]], "kind": "spot_fish", "arg": r, "goal": step[0], "pearl": maxi(2, roundi(step[1] * mult)), "spot": r})
		var total := _spot_size(r)
		if total > 0:
			for step in [[50, 4], [100, 8]]:
				list.append({"id": "z%d_%d" % [r, step[0]], "title": "%s 레어 도감 %d%%" % [nm, step[0]], "kind": "spot_rare", "arg": r, "goal": maxi(1, ceili(total * step[0] / 100.0)), "pearl": maxi(2, roundi(step[1] * mult)), "spot": r})
	return list

# ── 오늘 날짜·일일 ─────────────────────────────────────────────
func today() -> String: return Time.get_date_string_from_system()

func _counts_sum(m, from_grade: int) -> int:
	var n := 0
	for counts in m.catch_counts.values():
		if counts is Array:
			for g in range(from_grade, mini(5, counts.size())): n += int(counts[g])
	return n

func metric(m, name: String) -> int:
	match name:
		"fish": return _counts_sum(m, 0)
		"rare": return _counts_sum(m, 1)
		"uni": return _counts_sum(m, 2)
		"dex": return m.DEX.size()
		"pull": return int(m.pet_hut.get("p", 0))
		"run": return runs
	return 0

func _eligible(m, p: Dictionary) -> bool:
	match str(p.get("need", "")):
		"dex", "dex3", "dex5", "dex10":
			var total := 0
			for r in 6:
				if r == 0 or m.region_shop.is_unlocked(r): total += _spot_size(r)
			return total - m.DEX.size() >= int(p.goal)
		"pull1": return m.pearl >= 10
		"pull3": return m.pearl >= 30
		"pull5": return m.pearl >= 50
		"pull10": return m.pearl >= 100
		"run": return m.expedition.data.soldiers.size() >= 3
	return true

## 날짜가 바뀌었으면 오늘 과제를 새로 뽑는다(지금 할 수 있는 것만)
func refresh(m) -> void:
	_refresh_weekly(m)
	if daily.d == today(): return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(today() + str(m.DEX.size()))
	var pool: Array = DAILY_POOL.filter(func(p): return _eligible(m, p))
	var picks: Array = [];var groups: Array = []
	while picks.size() < DAILY_COUNT and not pool.is_empty():
		var p: Dictionary = pool[rng.randi() % pool.size()]
		picks.append(p.id);groups.append(p.group)
		pool = pool.filter(func(x): return x.group not in groups)
	var base := {}
	for k in ["fish", "rare", "uni", "dex", "pull", "run"]: base[k] = metric(m, k)
	daily = {"d": today(), "picks": picks, "base": base, "claimed": []}

## 하나를 다른 과제로 바꿀 때 올 수 있는 것들(지금 할 수 있고, 나머지 둘과 갈래가 다른 것)
func spare(m, id: String) -> Array:
	var used: Array = daily.picks.filter(func(p): return p != id).map(func(p): return daily_quest(p).group)
	return DAILY_POOL.filter(func(p): return p.id != id and p.group not in used and _eligible(m, p))
func swap(m, id: String):
	var at: int = daily.picks.find(id);var pool := spare(m, id);if at < 0 or pool.is_empty(): return false
	var was: Dictionary = daily.duplicate(true);var next: Dictionary = pool.pick_random();daily.picks[at] = next.id;daily.base[next.metric] = metric(m, next.metric);return func(): daily = was

## 주간은 처음 시작한 순간부터 7일씩 센다. 그 순간(unix 초)을 한 번 기록해 둔다.
const WEEK_SECONDS := 604800

func _anchor() -> int:
	if week_anchor <= 0: week_anchor = int(Time.get_unix_time_from_system())
	return week_anchor

func _week_index() -> int:
	return maxi(0, int(floor((Time.get_unix_time_from_system() - _anchor()) / float(WEEK_SECONDS))))

## 이번 주 묶음의 이름(몇 번째 주)
func week_key() -> String: return str(_week_index())

## 이번 주가 끝나기까지 남은 초
func weekly_remain() -> int:
	return maxi(0, _anchor() + (_week_index() + 1) * WEEK_SECONDS - int(Time.get_unix_time_from_system()))

func _refresh_weekly(m) -> void:
	if weekly.w == week_key(): return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(week_key() + str(week_anchor) + str(m.DEX.size()))
	var pool: Array = WEEKLY_POOL.filter(func(p): return _eligible(m, p))
	var picks: Array = [];var groups: Array = []
	while picks.size() < WEEKLY_COUNT and not pool.is_empty():
		var p: Dictionary = pool[rng.randi() % pool.size()]
		picks.append(p.id);groups.append(p.group)
		pool = pool.filter(func(x): return x.group not in groups)
	var base := {}
	for k in ["fish", "rare", "uni", "dex", "pull", "run"]: base[k] = metric(m, k)
	weekly = {"w": week_key(), "picks": picks, "base": base, "claimed": []}

func weekly_quest(id: String) -> Dictionary:
	for p in WEEKLY_POOL:
		if p.id == id: return p
	return {}

func weekly_rows(m) -> Array:
	refresh(m)
	var rows: Array = []
	for id in weekly.picks:
		var p: Dictionary = weekly_quest(id).duplicate()
		p.id = "w:" + id;p.pearl = WEEKLY_REWARD;p.weekly = true
		rows.append(p)
	return rows

func weekly_bonus_ready() -> bool:
	return not weekly.picks.is_empty() and weekly.claimed.size() >= weekly.picks.size()

func weekly_total() -> int:
	return 0 if weekly.picks.is_empty() else weekly.picks.size() * WEEKLY_REWARD + WEEKLY_BONUS

func weekly_earned() -> int:
	return weekly.claimed.size() * WEEKLY_REWARD + (WEEKLY_BONUS if weekly_bonus_ready() else 0)

func weekly_done_count(m) -> int:
	var n := 0
	for q in weekly_rows(m):
		if done(m, q): n += 1
	return n

func daily_quest(id: String) -> Dictionary:
	for p in DAILY_POOL:
		if p.id == id: return p
	return {}

func daily_rows(m) -> Array:
	refresh(m)
	var rows: Array = []
	for id in daily.picks:
		var p: Dictionary = daily_quest(id).duplicate()
		p.id = "d:" + id;p.pearl = DAILY_REWARD;p.daily = true
		rows.append(p)
	return rows

func daily_bonus_ready() -> bool:
	return not daily.picks.is_empty() and daily.claimed.size() >= daily.picks.size()

# ── 공통 판정 ─────────────────────────────────────────────────
func quest(id: String) -> Dictionary:
	if id.begins_with("d:"):
		var p := daily_quest(id.substr(2))
		if p.is_empty(): return {}
		p = p.duplicate();p.id = id;p.pearl = DAILY_REWARD;p.daily = true
		return p
	if id.begins_with("w:"):
		var w := weekly_quest(id.substr(2))
		if w.is_empty(): return {}
		w = w.duplicate();w.id = id;w.pearl = WEEKLY_REWARD;w.weekly = true
		return w
	for q in main_list:
		if q.id == id: return q
	return {}

func _spot_unlocked(m, r: int) -> bool: return r == 0 or m.region_shop.is_unlocked(r)

func visible(m, q: Dictionary) -> bool:
	if q.get("daily", false) or q.get("weekly", false): return true
	var r := int(q.get("spot", -1))
	if r >= 0:
		if q.get("show_before", false): return _spot_unlocked(m, r - 1)
		if not _spot_unlocked(m, r): return false
	if int(q.get("stage", 1)) >= 2 and not (10 in m.expedition.data.completed): return false
	return true

func value(m, q: Dictionary) -> int:
	if q.get("daily", false):
		return maxi(0, metric(m, str(q.metric)) - int(daily.base.get(str(q.metric), 0)))
	if q.get("weekly", false):
		return maxi(0, metric(m, str(q.metric)) - int(weekly.base.get(str(q.metric), 0)))
	match str(q.kind):
		"grade":
			return 1 if _counts_sum_grade(m, int(q.arg), "") > 0 else 0
		"spot_grade":
			return 1 if _counts_sum_grade(m, int(q.grade), "r%d:" % int(q.arg)) > 0 else 0
		"spot_dex":
			var n := 0
			for sp in range(int(q.arg) * FISH_PER_SPOT, int(q.arg) * FISH_PER_SPOT + _spot_size(int(q.arg))):
				if m.DEX.has(CATALOG.key(sp)): n += 1
			return n
		"spot_fish": return _spot_catches(m, int(q.arg))
		"spot_rare": return _spot_rare_species(m, int(q.arg))
		"part": return 1 if m.region_shop.part_key(int(q.arg), int(q.slot)) in m.parts_owned else 0
		"spot": return 1 if m.region_shop.is_unlocked(int(q.arg)) else 0
		"pulls":
			var owned := 0
			for k in m.pet_hut.get("c", {}): owned += int(m.pet_hut.c[k])
			return maxi(int(m.pet_hut.get("p", 0)), owned)
		"pets":
			var kinds := 0
			for k in m.pet_hut.get("c", {}):
				if int(m.pet_hut.c[k]) > 0: kinds += 1
			return kinds
		"round": return 1 if int(q.arg) in m.expedition.data.completed else 0
		"soldiers": return m.expedition.data.soldiers.size()
		"aqua":
			for f in m.aqua:
				if f != null: return 1
			return 0
	return 0

func _spot_catches(m, r: int) -> int:
	var n := 0
	for k in m.catch_counts:
		var counts = m.catch_counts[k]
		if str(k).begins_with("r%d:" % r) and counts is Array:
			for g in mini(5, counts.size()): n += int(counts[g])
	return n

## 레어 이상으로 한 번이라도 낚은 종 수
func _spot_rare_species(m, r: int) -> int:
	var n := 0
	for k in m.catch_counts:
		var counts = m.catch_counts[k]
		if not (str(k).begins_with("r%d:" % r) and counts is Array): continue
		for g in range(1, mini(5, counts.size())):
			if int(counts[g]) > 0:
				n += 1;break
	return n

func _counts_sum_grade(m, grade: int, prefix: String) -> int:
	var n := 0
	for k in m.catch_counts:
		var counts = m.catch_counts[k]
		if str(k).begins_with(prefix) and counts is Array and grade < counts.size(): n += int(counts[grade])
	return n

func done(m, q: Dictionary) -> bool: return value(m, q) >= int(q.goal)
func is_claimed(id: String) -> bool:
	if id.begins_with("w:"): return id.substr(2) in weekly.claimed
	return (id.substr(2) in daily.claimed) if id.begins_with("d:") else id in claimed
func can_claim(m, q: Dictionary) -> bool: return not is_claimed(q.id) and done(m, q)

func claimable_daily(m) -> int:
	var n := 0
	for q in daily_rows(m):
		if can_claim(m, q): n += 1
	return n

func claimable_main(m) -> int:
	var n := 0
	for q in main_list:
		if visible(m, q) and can_claim(m, q): n += 1
	return n

func claimable_weekly(m) -> int:
	var n := 0
	for q in weekly_rows(m):
		if can_claim(m, q): n += 1
	return n

func claimable(m) -> int: return claimable_daily(m) + claimable_weekly(m) + claimable_main(m)

## 받을 수 있는 것 → 진행 중 → 받은 것 순서
func main_ordered(m) -> Array:
	var ready: Array = [];var going: Array = [];var got: Array = []
	for q in main_list:
		if not visible(m, q): continue
		if is_claimed(q.id): got.append(q)
		elif done(m, q): ready.append(q)
		else: going.append(q)
	return ready + going + got

func reward_text(q: Dictionary) -> String:
	return "진주 +%d" % int(q.pearl) + (" · 주머니 +%d" % int(q.pouch) if int(q.get("pouch", 0)) > 0 else "")

## 저장에 실패하면 되돌린다. 일일 3개를 모두 받으면 보너스도 함께 준다.
func claim(m, id: String) -> bool:
	var q := quest(id)
	if q.is_empty() or not can_claim(m, q): return false
	var pearl_before: int = m.pearl;var pouch_before: int = m.expedition.data.pouches
	var daily_before: Dictionary = daily.duplicate(true)
	var weekly_before: Dictionary = weekly.duplicate(true)
	var season_before: Dictionary = m.season.serialize();var dia_before: Dictionary = m.dia.serialize()
	m.pearl += int(q.pearl)
	m.expedition.data.pouches += int(q.get("pouch", 0))
	if q.get("daily", false):
		daily.claimed.append(id.substr(2))
		if daily_bonus_ready(): m.pearl += DAILY_BONUS;m.dia.n += m.dia.DAILY
		m.season.on_daily(daily_bonus_ready())
	elif q.get("weekly", false):
		weekly.claimed.append(id.substr(2))
		if weekly_bonus_ready(): m.pearl += WEEKLY_BONUS;m.dia.n += m.dia.WEEKLY
		m.season.on_weekly(weekly_bonus_ready())
	else: claimed.append(id)
	if m._save_game(): return true
	m.pearl = pearl_before;m.expedition.data.pouches = pouch_before;daily = daily_before;weekly = weekly_before;m.season.restore(season_before);m.dia.restore(dia_before)
	claimed.erase(id)
	return false

func claim_all(m) -> int:
	var n := 0
	for q in daily_rows(m) + weekly_rows(m) + main_list:
		if visible(m, q) and can_claim(m, q) and claim(m, q.id): n += 1
	return n

## ── 화면용 집계(보상·조건은 바꾸지 않고 읽기만 한다) ──
const CATEGORY_NAMES := ["전체", "낚시", "성장", "탐험", "수집"]

## 메인 과제를 화면 분류로: 1 낚시 · 2 성장 · 3 탐험 · 4 수집
func category(q: Dictionary) -> int:
	match str(q.get("kind", "")):
		"grade", "spot_grade", "spot_fish": return 1
		"part", "spot", "soldiers", "aqua": return 2
		"round": return 3
		"pulls", "pets", "spot_dex", "spot_rare": return 4
	return 0

func daily_total() -> int:
	return 0 if daily.picks.is_empty() else daily.picks.size() * DAILY_REWARD + DAILY_BONUS

func daily_earned() -> int:
	return daily.claimed.size() * DAILY_REWARD + (DAILY_BONUS if daily_bonus_ready() else 0)

func daily_done_count(m) -> int:
	var n := 0
	for q in daily_rows(m):
		if done(m, q): n += 1
	return n

## 목록의 받을 수 있는 보상을 합산한다. 일일을 모두 받으면 따라오는 보너스도 센다.
func preview(m, list: Array) -> Dictionary:
	var n := 0;var pearl := 0;var pouch := 0;var d := 0;var w := 0
	for q in list:
		if not can_claim(m, q): continue
		n += 1;pearl += int(q.pearl);pouch += int(q.get("pouch", 0))
		if q.get("daily", false): d += 1
		elif q.get("weekly", false): w += 1
	var bonus := 0;var dia := 0
	if d > 0 and not daily_bonus_ready() and daily.claimed.size() + d >= daily.picks.size(): bonus += DAILY_BONUS;dia += m.dia.DAILY
	if w > 0 and not weekly_bonus_ready() and weekly.claimed.size() + w >= weekly.picks.size(): bonus += WEEKLY_BONUS;dia += m.dia.WEEKLY
	return {"n": n, "pearl": pearl + bonus, "pouch": pouch, "bonus": bonus, "dia": dia}

func main_stats(m) -> Dictionary:
	var got := 0
	for q in main_list:
		if is_claimed(q.id) or done(m, q): got += 1
	return {"done": got, "total": main_list.size(), "ready": claimable_main(m)}

func serialize() -> Dictionary: return {"claimed": claimed, "daily": daily, "weekly": weekly, "week_anchor": week_anchor, "runs": runs}

func restore(d) -> void:
	claimed = [];daily = {"d": "", "picks": [], "base": {}, "claimed": []};weekly = {"w": "", "picks": [], "base": {}, "claimed": []};week_anchor = 0;runs = 0
	if not d is Dictionary: return
	claimed = (d.get("claimed", []) as Array).map(func(x): return str(x))
	runs = maxi(0, int(d.get("runs", 0)))
	week_anchor = maxi(0, int(d.get("week_anchor", 0)))
	var dd = d.get("daily", {})
	if dd is Dictionary and str(dd.get("d", "")) != "":
		daily = {"d": str(dd.d), "picks": (dd.get("picks", []) as Array).map(func(x): return str(x)), "base": dd.get("base", {}), "claimed": (dd.get("claimed", []) as Array).map(func(x): return str(x))}
	var ww = d.get("weekly", {})
	if ww is Dictionary and str(ww.get("w", "")) != "":
		weekly = {"w": str(ww.w), "picks": (ww.get("picks", []) as Array).map(func(x): return str(x)), "base": ww.get("base", {}), "claimed": (ww.get("claimed", []) as Array).map(func(x): return str(x))}
