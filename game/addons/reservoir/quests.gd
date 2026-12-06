extends RefCounted
# 한 번만 받는 도전 과제. 진행 기록을 따로 연결하지 않고, 이미 저장된 상태를 읽어서 달성 여부를 정한다.
# 받은 과제 id만 저장한다(save.json "quests"). 보상은 진주 위주.
# kind: grade(등급 포획) · dex(도감 종수) · part(파츠 보유) · spot(낚시터 해금) · pulls(펫 뽑기 누적)
#       pets(펫 종수) · round(탐험 방 돌파) · soldiers(병사 수) · aqua(수족관 전시)
const LIST := [
	{"id": "g1", "title": "첫 레어 낚기", "kind": "grade", "arg": 1, "goal": 1, "pearl": 10},
	{"id": "g2", "title": "첫 유니크 낚기", "kind": "grade", "arg": 2, "goal": 1, "pearl": 20},
	{"id": "g3", "title": "첫 전설 낚기", "kind": "grade", "arg": 3, "goal": 1, "pearl": 30},
	{"id": "g4", "title": "첫 신화 낚기", "kind": "grade", "arg": 4, "goal": 1, "pearl": 50},
	{"id": "p_float", "title": "찌 장만하기", "kind": "part", "arg": "float", "goal": 1, "pearl": 5},
	{"id": "p_hook", "title": "바늘 장만하기", "kind": "part", "arg": "hook", "goal": 1, "pearl": 10},
	{"id": "p_line", "title": "줄 장만하기", "kind": "part", "arg": "line", "goal": 1, "pearl": 10},
	{"id": "p_reel", "title": "릴 장만하기", "kind": "part", "arg": "reel", "goal": 1, "pearl": 15},
	{"id": "s1", "title": "계곡 낚시터 열기", "kind": "spot", "arg": 1, "goal": 1, "pearl": 30},
	{"id": "d10", "title": "도감 10종 채우기", "kind": "dex", "goal": 10, "pearl": 10},
	{"id": "d30", "title": "도감 30종 채우기", "kind": "dex", "goal": 30, "pearl": 20},
	{"id": "d60", "title": "도감 60종 채우기", "kind": "dex", "goal": 60, "pearl": 30},
	{"id": "u1", "title": "첫 병사 연성", "kind": "soldiers", "goal": 1, "pearl": 10},
	{"id": "r1", "title": "탐험 1방 돌파", "kind": "round", "arg": 1, "goal": 1, "pearl": 10},
	{"id": "r5", "title": "탐험 5방 돌파", "kind": "round", "arg": 5, "goal": 1, "pearl": 20},
	{"id": "r10", "title": "탐험 1단계 돌파", "kind": "round", "arg": 10, "goal": 1, "pearl": 50, "pouch": 1},
	{"id": "r15", "title": "탐험 15방 돌파", "kind": "round", "arg": 15, "goal": 1, "pearl": 50, "pouch": 1},
	{"id": "r20", "title": "탐험 2단계 돌파", "kind": "round", "arg": 20, "goal": 1, "pearl": 100, "pouch": 3},
	{"id": "a1", "title": "수족관에 물고기 전시", "kind": "aqua", "goal": 1, "pearl": 10},
	{"id": "n1", "title": "첫 펫 뽑기", "kind": "pulls", "goal": 1, "pearl": 10},
	{"id": "n10", "title": "펫 10회 뽑기", "kind": "pulls", "goal": 10, "pearl": 30},
	{"id": "n30", "title": "펫 30회 뽑기", "kind": "pulls", "goal": 30, "pearl": 50},
	{"id": "k5", "title": "펫 5종 모으기", "kind": "pets", "goal": 5, "pearl": 20},
	{"id": "k10", "title": "펫 10종 모으기", "kind": "pets", "goal": 10, "pearl": 40},
]
var claimed: Array = []

func quest(id: String) -> Dictionary:
	for q in LIST:
		if q.id == id: return q
	return {}

## 지금 달성 수치(목표를 넘어도 그대로 센다)
func value(m, q: Dictionary) -> int:
	match str(q.kind):
		"grade":
			for counts in m.catch_counts.values():
				if counts is Array and int(q.arg) < counts.size() and int(counts[int(q.arg)]) > 0: return 1
			return 0
		"dex": return m.DEX.size()
		"part": return 1 if str(q.arg) in m.parts_owned else 0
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

func done(m, q: Dictionary) -> bool: return value(m, q) >= int(q.goal)
func is_claimed(id: String) -> bool: return id in claimed
func can_claim(m, q: Dictionary) -> bool: return not is_claimed(q.id) and done(m, q)

func claimable(m) -> int:
	var n := 0
	for q in LIST:
		if can_claim(m, q): n += 1
	return n

## 받을 수 있는 것 → 진행 중 → 받은 것 순서
func ordered(m) -> Array:
	var ready: Array = [];var going: Array = [];var got: Array = []
	for q in LIST:
		if is_claimed(q.id): got.append(q)
		elif done(m, q): ready.append(q)
		else: going.append(q)
	return ready + going + got

func reward_text(q: Dictionary) -> String:
	return "진주 +%d" % int(q.pearl) + (" · 주머니 +%d" % int(q.pouch) if int(q.get("pouch", 0)) > 0 else "")

## 저장에 실패하면 되돌린다
func claim(m, id: String) -> bool:
	var q := quest(id)
	if q.is_empty() or not can_claim(m, q): return false
	var pearl_before: int = m.pearl;var pouch_before: int = m.expedition.data.pouches
	claimed.append(id)
	m.pearl += int(q.pearl)
	m.expedition.data.pouches += int(q.get("pouch", 0))
	if m._save_game(): return true
	claimed.erase(id);m.pearl = pearl_before;m.expedition.data.pouches = pouch_before
	return false

func claim_all(m) -> int:
	var n := 0
	for q in LIST:
		if can_claim(m, q) and claim(m, q.id): n += 1
	return n
