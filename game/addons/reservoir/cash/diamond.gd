extends RefCounted
# 다이아와 다이아 장비(2.47). 장비는 한 번 사면 계속 쓰고, 아이스박스를 뺀 넷은 켜고 끌 수 있다.
# 실험실에서 받은 다이아(lab)는 따로 센다. 장비마다 '모은 다이아로 낸 만큼'을 적어 두어, 스토어판에서는 lab과 다 내지 않은 장비를 지우고 낸 만큼만 돌려주면 된다.
const GEAR := [
	["rod", "두 번째 낚싯대", 900, "방울이 울리면 눌러서 한 마리 더 건져요"],
	["bag", "가게 가방", 900, "낚시터에서 모든 가게를 바로 열어요"],
	["ice", "대형 아이스박스", 700, "보관통이 두 배로 커져요"],
	["sonar", "어군탐지기", 500, "★ 몇짜리인지, 새 물고기인지 채기 전에 떠요"],
	["reel", "전동릴", 500, "손을 떼고 있어도 줄이 감겨요. 누르면 멈춰요"]]
const DAILY := 5       # 일일 퀘스트를 다 깨면
const WEEKLY := 20     # 주간 퀘스트를 다 깨면
const ICE := 2.0
var n := 0             # 모은 다이아
var lab := 0           # 실험실에서 받은 다이아. 살 때 먼저 쓴다
var own := {}          # 산 장비 {이름표: 모은 다이아로 낸 만큼}
var off: Array = []    # 꺼 둔 장비

func total() -> int: return n + lab
func has(key: String) -> bool: return own.has(key)
func on(key: String) -> bool: return own.has(key) and key not in off
static func price(key: String) -> int:
	for g in GEAR: if g[0] == key: return g[2]
	return 0
func serialize() -> Dictionary: return {"n": n, "lab": lab, "own": own.duplicate(), "off": off.duplicate()}
func restore(d) -> void:
	n = 0;lab = 0;own = {};off = []
	if not d is Dictionary: return
	n = maxi(0, int(d.get("n", 0)));lab = maxi(0, int(d.get("lab", 0)));var o = d.get("own", {});var f = d.get("off", [])
	for g in GEAR:
		if o is Dictionary and o.has(g[0]): own[g[0]] = clampi(int(o[g[0]]), 0, g[2])
		if f is Array and g[0] in f and g[0] != "ice": off.append(g[0])
## 저장하지 못하면 되돌린다
func _keep(m, was: Dictionary) -> bool:
	if m._save_game(): return true
	restore(was);return false
func buy(m, key: String) -> bool:
	var cost := price(key);if cost <= 0 or has(key) or total() < cost: return false
	var was := serialize();var gift := mini(lab, cost);lab -= gift;n -= cost - gift;own[key] = cost - gift
	return _keep(m, was)
func switch(m, key: String) -> bool:
	if not has(key) or key == "ice": return false
	var was := serialize();if key in off: off.erase(key)
	else: off.append(key)
	return _keep(m, was)
## 실험실에서 처음으로 되돌리기: 모은 다이아로 낸 만큼은 돌려준다
func undo_all() -> void:
	for key in own: n += int(own[key])
	lab = 0;own = {};off = []
