extends RefCounted
# One save transaction owns inventory, pending alchemy, battle and unclaimed rewards.
const ELEMENTS = ["물", "전기", "독", "빛", "어둠"]
const TIER_SKILLS = preload("res://addons/expedition/tier_skills.gd")
const TICK = 1.5
const POWER = 0.2
const BALANCE_REVISION = 3
const ENEMY_ATTACK_SCALE = [3.0,3.5,3.2,5.0,2.5,4.5,1.5,3.5,3.5,1.0,3.0,3.5,3.2,5.0,2.5,4.5,1.5,3.5,3.5,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0,1.0]
# 리비전 2부터: 1성 스킬 추가 후 쉬워진 탐험을 후반 라운드 위주로 상향(진행 중 전투는 기존 수치 유지)
const ENEMY_ATTACK_BOOST = [1.0,1.0,1.0,1.0,1.05,1.05,1.1,1.1,1.2,1.4,1.0,1.0,1.62,1.56,1.58,1.3,1.68,1.27,1.33,1.12,4.9,4.44,2.32,2.42,2.3,2.5,1.99,2.33,2.28,1.99,6.48,5.58,2.75,3.23,3.24,3.47,3.34,3.85,3.64,2.96,20.51,15.02,9.32,11.25,9.2,9.03,8.45,9.16,9.06,6.44,24.49,20.36,11.68,13.01,11.15,11.75,8.89,8.39,8.36,6.3]
const ENEMY_HP_BOOST = [1.0,1.0,1.0,1.0,1.05,1.1,1.15,1.2,1.3,1.8,1.0,1.0,1.62,1.56,1.58,1.36,1.76,1.52,1.76,5.02,46.15,40.54,8.31,22.43,7.32,28.75,6.09,22.56,21.43,5.17,61.01,50.99,9.84,29.98,10.33,39.86,10.21,37.25,34.24,7.68,193.2,137.24,33.39,104.4,29.33,103.97,25.83,88.6,85.23,16.72,230.72,186.07,41.81,120.77,35.53,135.27,27.19,81.17,78.72,16.35]
# 리비전 3부터: 적 체력·공격력은 도감 수치 × 방별 배율 하나로 정한다. 권장 성장(ADVICE)에서 조합 455가지가 고루 해볼 만하게 맞췄다
const FOE_HP = [1.09,1.28,1.12,1.18,0.735,0.966,0.66,1.19,1.09,0.749,2.86,2.47,1.72,1.73,1.77,2,1.04,2.05,1.75,0.93,4.44,3.7,1,4.12,1.57,4.9,1.58,3.81,3.62,1.22,12.2,9.96,2.69,6.11,2.23,6.22,1.97,4.83,4.18,1.67,14.2,11.9,3.75,7.84,2.77,8.2,2.38,5.95,5.27,2.02,18.2,15.1,4.25,9.52,3.28,9.45,2.8,6.88,5.79,1.89]
const FOE_ATK = [14.8,10.4,4.17,6.42,3.8,5.79,2.36,3.51,3.73,1.72,10.2,7.17,3.4,4.5,3.4,5.65,2.61,4.38,4.86,2.38,10.6,9.52,3.31,5.98,3.61,6.21,3.9,5.77,7.12,3.52,14.3,12.9,4.89,9.12,5.5,7.92,5.05,7.39,7.34,5.3,15.5,14,7.32,11.7,7.23,9.91,6.68,9.86,9.44,6.57,21.2,18.2,9.47,15,9.02,13,8.41,13,13.3,6.75]
const ADVICE = [0,0,0,0,0,0,1,1,2,4,4,4,4,4,5,5,5,6,7,8,8,8,8,9,9,10,10,10,11,11,11,11,11,12,12,12,12,12,12,13,12,12,13,13,13,13,13,13,13,14,13,13,14,14,14,14,14,14,14,14]   # 방마다 권장 성장 단계
const FORM_TAKE = [0.93,0.93,0.87,0.77]   # 방패 없는 팀이 받는 피해(공격 병사 0·1·2·3명)
const FORM_ATK = [1.4,1.05,2.3]   # 방패 둘(+지원)·방패 둘(+공격)·방패 셋의 공격력
const START_SHIELD_RATIO = 0.044
const POUCH_DROP_CHANCE = 0.25
const POUCH_PRICE = 500
const FIRST_GOLD = [200,300,500,800,1200,1800,2500,3500,4500,6000,4200,6300,10500,16800,25200,37800,52500,73500,94500,126000,14000,21000,35000,56000,84000,126000,175000,245000,315000,420000,56000,84000,140000,224000,336000,504000,700000,980000,1260000,1680000,190000,285000,475000,760000,1140000,1710000,2375000,3325000,4275000,5700000,1100000,1700000,2800000,4600000,6800000,10500000,14000000,20000000,25500000,34000000]
const CHAPTERS := 6   # 장 수(장당 10방)
const READY_ROUNDS := 60   # 방 데이터·그림이 준비된 방 수(준비되는 대로 올림)
const REPEAT_GOLD = [10,15,25,35,50,65,85,110,140,180,200,300,500,700,1000,1300,1700,2200,2800,3600,400,600,1000,1600,2400,3600,5000,7000,9000,12000,1600,2400,4000,6400,9600,14400,20000,28000,36000,48000,5430,8140,13570,21710,32570,48860,67860,95000,122140,162860,16290,24430,40710,65140,97710,146570,203570,285000,366430,488570]
const REST := 300.0   # 3장부터 이미 깬 방을 다시 돌고 나면 쉬는 시간. 5~10분 걸리던 판이 1~2분으로 짧아져서(2.37) 이게 없으면 시간당 보상이 몇 배가 된다. 1·2장은 원래 짧아서 쉬지 않는다
const REST_FROM := 21
const FIRST_POUCHES = [1,1,2,1,3,1,4,1,1,5,2,2,3,2,4,2,5,2,2,6,3,3,4,3,5,3,6,3,3,7,4,4,5,4,6,4,7,4,4,8,5,5,6,5,7,5,8,5,5,9,6,6,7,6,8,6,9,6,6,10]
# 3장부터 첫 클리어 때만 진주를 준다 (반복 클리어 없음)
const REPEAT_PEARLS = [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,2,2,2,2,2,2,2,2,2,2,4,4,4,4,4,4,4,4,4,4,6,6,6,6,6,6,6,6,6,6,8,8,8,8,8,8,8,8,8,8]
const FIRST_PEARLS = [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,3,3,10,3,15,3,20,3,3,40,4,4,15,4,22,4,30,4,4,60,6,6,20,6,30,6,40,6,6,80,9,9,30,9,45,9,60,9,9,120]
const BOSS_POUCH_CHANCE = {3:0.05,5:0.08,7:0.12,10:0.20,13:0.05,15:0.08,17:0.12,20:0.20,23:0.05,25:0.08,27:0.12,30:0.20,33:0.05,35:0.08,37:0.12,40:0.20,43:0.05,45:0.08,47:0.12,50:0.20,53:0.05,55:0.08,57:0.12,60:0.20}
var pouches: int = 0
const TRAINING = [0.70,0.80,0.90,1.0]
const AWAKEN_MULT = [1.0,1.25,1.5,2.0]   # 각성 단계별 능력치 배수(3성 +3 이후)
const AWAKEN_PEARLS = [150,500,1500]   # 2026-12-28: 탐험을 하는 손님은 3번 낚시터에서 벌써 셋 다 초월해 버려서 마지막 낚시터까지 이어지게 올렸다
const AWAKEN_GOLD = [300000,1500000,3000000]
const AWAKEN_OWNER = [0,0,3]   # 초월에는 주인의 혼이 필요
const CHAPTER_ENEMY_SCALE = [1.0,1.0,1.0,1.0,0.7,0.9]   # 5·6장 적 능력치 보정(각성2·초월 기준)
const TRAINING_GOLD = [[100,200,400],[2000,4000,8000],[32000,64000,128000]]
var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://addons/expedition/catalog.json"))
var souls: Array = [0,0,0,0,0]
var soldiers: Array = []
var discovered: Array = []
var team: Array = []
var next_uid: int = 1
var unlocked: int = 1
var completed: Array = []
var pending: Dictionary = {}
var battle: Dictionary = {}
var recovery_until: float = 0
var rest_until: float = 0   # 3장부터 이미 깬 방은 이때까지 다시 돌 수 없다
var rng = RandomNumberGenerator.new()
var support_power := 1.6   # 지원 병사 스킬(회복·보호막·버프) 위력 배율, 리비전 2부터
var defense_power := 1.10   # 방어 병사 체력·방어력 배율, 전투 시작 시 적용
var role_power := true
var pet_boss := 0.0   # 보스전 추가 공격력
var pet_cut := 0   # 용병이 처음 받는 일반 공격 피해 감소
var pet_atk := 0.0   # 대표 펫의 용병 공격력 보너스(예: 0.15 = +15%)

func _init() -> void:
	rng.randomize()

func serialize() -> Dictionary:
	return {"pouches":pouches,"v":3,"discovered":discovered.duplicate(),"souls":souls.duplicate(),"soldiers":soldiers.duplicate(true),"team":team.duplicate(),"next_uid":next_uid,"unlocked":unlocked,"completed":completed.duplicate(),"pending":pending.duplicate(true),"battle":battle.duplicate(true),"recovery_until":recovery_until,"rest_until":rest_until}

func restore(d: Dictionary) -> void:
	pouches=maxi(0,int(d.get("pouches",0)))
	souls=[0,0,0,0,0];soldiers=[];discovered=[];team=[];completed=[];pending={};battle={};next_uid=1;unlocked=1;recovery_until=0;rest_until=0
	var history=d.get("discovered",[])
	if history is Array:
		for id in history:
			if (id is int or id is float) and float(id)==int(id) and int(id) in range(15): discover(int(id))
	var stored: Array=d.get("souls",[])
	for i in mini(5,stored.size()): souls[i]=maxi(0,int(stored[i]))
	for u in d.get("soldiers",[]):
		if not u is Dictionary or int(u.get("id",-1)) not in range(15): continue
		var uid: int=int(u.get("uid",0))
		if uid<1 or not unit(uid).is_empty(): continue
		var iv: Array=u.get("iv",[0,0,0]);iv.resize(3)
		for i in 3: iv[i]=clampi(int(iv[i]),0,8)
		soldiers.append({"uid":uid,"id":int(u.id),"star":clampi(int(u.get("star",1)),1,3),"iv":iv,"rarity":clampi(int(u.get("rarity",0)),0,2),"level":clampi(int(u.get("level",0)),0,3),"awaken":clampi(int(u.get("awaken",0)),0,3) if int(u.get("star",1))==3 and int(u.get("level",0))==3 else 0,"locked":bool(u.get("locked",false))})
		discover(int(u.id))
		next_uid=maxi(next_uid,uid+1)
	next_uid=maxi(next_uid,int(d.get("next_uid",1)))
	for uid in d.get("team",[]):
		if team.size()<3 and not int(uid) in team and not unit(int(uid)).is_empty(): team.append(int(uid))
	unlocked=clampi(int(d.get("unlocked",1)),1,READY_ROUNDS)
	for r in d.get("completed",[]):
		if int(r) in range(1,READY_ROUNDS+1) and not int(r) in completed: completed.append(int(r))
	pending=d.get("pending",{}).duplicate(true)
	battle=d.get("battle",{}).duplicate(true)
	recovery_until=maxf(0,float(d.get("recovery_until",0)));rest_until=maxf(0,float(d.get("rest_until",0)))

func unit(uid: int) -> Dictionary:
	for u in soldiers:
		if int(u.uid)==uid: return u
	return {}

func discover(id: int) -> void:
	if id in range(15) and id not in discovered: discovered.append(id)

func is_discovered(id: int) -> bool:
	return id in discovered

func add_unit(id: int, star: int=1, iv: Array=[]) -> Dictionary:
	var u: Dictionary={"uid":next_uid,"id":id,"star":star,"iv":roll_iv() if iv.is_empty() else iv.map(func(n):return int(n)),"rarity":0,"level":0,"awaken":0,"locked":false}
	next_uid+=1;soldiers.append(u);discover(id)
	return u

func roll_iv() -> Array:
	return [rng.randi_range(0,8),rng.randi_range(0,8),rng.randi_range(0,8)]

func on_capture(_sp: int) -> bool:
	if rng.randf()>=POUCH_DROP_CHANCE: return false
	pouches+=1
	return true

func open_pouches(count: int) -> Array:
	if count<1 or count>pouches: return []
	var result: Array=[0,0,0,0,0]
	for i in count: result[rng.randi_range(0,4)]+=1
	pouches-=count
	for i in 5: souls[i]+=int(result[i])
	return result

func recipe(a: int,b: int) -> int:
	for i in catalog.soldiers.size():
		var e: Array=catalog.soldiers[i].elements
		if (int(e[0])==a and int(e[1])==b) or (int(e[0])==b and int(e[1])==a): return i
	return -1

func active() -> bool:
	return not battle.is_empty() and battle.get("status","")=="running"

func craft(a: int,b: int) -> bool:
	if not pending.is_empty() or soldiers.size()>=60 or a not in range(5) or b not in range(5): return false
	if int(souls[a])<1 or int(souls[b])<(2 if a==b else 1): return false
	souls[a]-=1;souls[b]-=1
	var u: Dictionary=add_unit(recipe(a,b))
	pending={"kind":"craft","uid":u.uid}
	return true

func merge_cost(a: int,b: int) -> Dictionary:
	var ua: Dictionary=unit(a);var ub: Dictionary=unit(b)
	if a==b or ua.is_empty() or ub.is_empty(): return {}
	if int(ua.star)!=int(ub.star) or int(ua.star)>=3: return {}
	if int(ua.get("level",0))!=3 or int(ub.get("level",0))!=3: return {}
	var es: Array=catalog.soldiers[int(ua.id)].elements.duplicate()
	es.append_array(catalog.soldiers[int(ub.id)].elements)
	var costs: Array=[0,0,0,0,0]
	# One matching soul per material at 1star; two per material at 2star.
	costs[int(es[0])]+=int(ua.star);costs[int(es[2])]+=int(ua.star)
	var candidates: Array=[]
	for x in catalog.soldiers[int(ua.id)].elements:
		for y in catalog.soldiers[int(ub.id)].elements:
			var id: int=recipe(int(x),int(y))
			if id not in candidates: candidates.append(id)
	return {"souls":costs,"gold":200 if int(ua.star)==2 else 0,"candidates":candidates,"star":int(ua.star)+1}

func begin_merge(a: int,b: int,gold: int) -> Dictionary:
	var q: Dictionary=merge_cost(a,b)
	if active() or not pending.is_empty() or q.is_empty(): return {}
	if unit(a).get("locked",false) or unit(b).get("locked",false): return {}
	if gold<int(q.gold): return {}
	for i in 5:
		if int(souls[i])<int(q.souls[i]): return {}
	var ivs: Array=[unit(a).iv.duplicate(),unit(b).iv.duplicate(),roll_iv()]
	var id: int=int(q.candidates[rng.randi_range(0,q.candidates.size()-1)])
	for i in 5: souls[i]-=int(q.souls[i])
	var positions: Array=[]
	for uid in [a,b]:
		if uid in team: positions.append(team.find(uid))
	soldiers=soldiers.filter(func(u): return int(u.uid)!=a and int(u.uid)!=b)
	team=team.filter(func(uid): return int(uid)!=a and int(uid)!=b)
	var rarity: int=0
	if int(q.star)==3:
		var roll: float=rng.randf();rarity=2 if roll<0.05 else (1 if roll<0.25 else 0)
	pending={"kind":"merge","id":id,"star":q.star,"ivs":ivs,"rarity":rarity,"team_position":positions.min() if not positions.is_empty() else -1}
	return q

func finish_merge(option: int) -> bool:
	if pending.get("kind","")!="merge" or option not in range(3): return false
	var u: Dictionary=add_unit(int(pending.id),int(pending.star),pending.ivs[option])
	u.rarity=int(pending.rarity)
	if int(pending.team_position)>=0 and team.size()<3: team.insert(mini(int(pending.team_position),team.size()),int(u.uid))
	pending={"kind":"craft","uid":u.uid}
	return true

func training_cost(uid: int) -> Dictionary:
	var u: Dictionary=unit(uid)
	if u.is_empty() or int(u.get("level",0))>=3: return {}
	var level: int=int(u.get("level",0))
	return {"gold":int(TRAINING_GOLD[int(u.star)-1][level]),"element":int(catalog.soldiers[int(u.id)].elements[0]),"souls":level+1}

func train(uid: int,gold: int) -> Dictionary:
	var cost: Dictionary=training_cost(uid)
	if cost.is_empty() or active() or not pending.is_empty(): return {}
	if gold<int(cost.gold) or int(souls[int(cost.element)])<int(cost.souls): return {}
	souls[int(cost.element)]-=int(cost.souls)
	unit(uid).level=int(unit(uid).get("level",0))+1
	return cost

func awaken_cost(uid: int) -> Dictionary:
	var u: Dictionary=unit(uid)
	if u.is_empty() or int(u.star)!=3 or int(u.get("level",0))!=3 or int(u.get("awaken",0))>=3: return {}
	var a: int=int(u.get("awaken",0))
	return {"pearls":AWAKEN_PEARLS[a],"gold":AWAKEN_GOLD[a],"owner":AWAKEN_OWNER[a],"next":a+1}

func awaken(uid: int,gold: int,pearls: int,owner_souls: int=0) -> Dictionary:
	var cost: Dictionary=awaken_cost(uid)
	if cost.is_empty() or active() or not pending.is_empty(): return {}
	if gold<int(cost.gold) or pearls<int(cost.pearls) or owner_souls<int(cost.owner): return {}
	unit(uid).awaken=int(cost.next)
	return cost

func stats(u: Dictionary) -> Dictionary:
	var v: Dictionary=catalog.soldiers[int(u.id)].stars[str(int(u.star))]
	var bonus: float=[1.0,1.04,1.08][int(u.get("rarity",0))] if int(u.star)==3 else 1.0
	bonus*=TRAINING[clampi(int(u.get("level",0)),0,3)]*AWAKEN_MULT[clampi(int(u.get("awaken",0)),0,3)]
	return {"hp":roundi(float(v.hp)*(1+int(u.iv[0])/100.0)*bonus),"atk":roundi(float(v.atk)*(1+int(u.iv[1])/100.0)*bonus),"def":roundi(float(v.def)*(1+int(u.iv[2])/100.0)*bonus)}

## 팀 대형: 방패가 한 명이면 기본. 없으면 덜 맞고, 둘 이상이면 더 세게 때린다. take=받는 피해, atk=공격력
func formation(uids: Array=team) -> Dictionary:
	var guards:=0;var hitters:=0
	for uid in uids:
		var u: Dictionary=unit(int(uid))
		if u.is_empty(): return {}
		var role: String=str(catalog.soldiers[int(u.id)].role)
		guards+=int(role=="defense");hitters+=int(role=="attack")
	if uids.size()!=3: return {}
	if guards==1: return {"name":"기본 대형","take":1.0,"atk":1.0}
	if guards==0: return {"name":["치유 대형","유격 대형","돌격 대형","총공격 대형"][hitters],"take":FORM_TAKE[hitters],"atk":1.0}
	return {"name":"성벽 대형" if guards==3 else "밀집 대형","take":1.0,"atk":FORM_ATK[2] if guards==3 else FORM_ATK[hitters]}

func form_text(form: Dictionary) -> String:
	if form.is_empty(): return ""
	if float(form.take)<1.0: return "%s · 받는 피해 -%d%%"%[form.name,roundi((1.0-float(form.take))*100)]
	if float(form.atk)>1.0: return "%s · 공격력 +%d%%"%[form.name,roundi((float(form.atk)-1.0)*100)]
	return str(form.name)

## 성장 단계: 1성 +0이 0, 3성 +3이 11, 각성 1·2단계와 초월이 12·13·14
func growth(u: Dictionary) -> int:
	return (int(u.star)-1)*4+int(u.get("level",0))+int(u.get("awaken",0))
func growth_text(g: int) -> String:
	return "%d성 +%d"%[g/4+1,g%4] if g<12 else ["각성 1단계","각성 2단계","초월"][g-12]
## 팀이 권장 성장에서 몇 단계 모자라는지(0 이하면 충분)
func short_of(round_no: int) -> float:
	var sum:=0
	for uid in team: sum+=growth(unit(int(uid)))
	return float(ADVICE[round_no-1])-(sum/3.0 if team.size()==3 else -3.0)

## 이 방으로 떠나기까지 남은 시간(초). 새 방과 1·2장은 다시 돌고 온 뒤에도 30초면 떠난다
func wait_left(round_no: int,now: float) -> float:
	return maxf(0.0,(maxf(recovery_until,rest_until) if round_no>=REST_FROM and round_no in completed else recovery_until)-now)

func start(round_no: int,now: float) -> bool:
	if not battle.is_empty() or not pending.is_empty() or wait_left(round_no,now)>0.0 or team.size()!=3 or round_no<1 or round_no>unlocked: return false
	var fighters: Array=[];var form: Dictionary=formation()
	for uid in team:
		var u: Dictionary=unit(int(uid))
		if u.is_empty(): return false
		var st: Dictionary=stats(u)
		var role_mult: float=defense_power if role_power and str(catalog.soldiers[int(u.id)].role)=="defense" else 1.0
		fighters.append({"id":u.id,"uid":u.uid,"star":u.star,"hp":roundi(st.hp*role_mult),"max_hp":roundi(st.hp*role_mult),"atk":roundi(float(st.atk)*(1.0+pet_atk)*float(form.atk)),"def":roundi(st.def*role_mult),"shield":0,"hits":0})
	battle={"tier_skill_revision":1,"utility_revision":1,"utility_tick":0,"rescue_ready":0,"ward_ready":0,"reward_revision":2,"pouch_reward":0,"repeat_pouch_roll":rng.randf(),"balance_revision":BALANCE_REVISION,"take":form.take,"status":"running","round":round_no,"index":0,"fighters":fighters,"ticks":0,"clock":0.0,"phase":"approach","phase_time":0.0,"reward":0,"cleared":0,"first":round_no not in completed,"last_damage":0,"progress":0.0,"result_seen":false}
	spawn_enemy()
	return true

func spawn_enemy() -> void:
	var revised: bool=int(battle.get("balance_revision",0))>=1
	var key=catalog.rounds[int(battle.round)-1][int(battle.index)]
	for e in catalog.enemies:
		if str(e.id)==str(key):
			battle.enemy=e.duplicate(true);battle.enemy.max_hp=int(e.hp);battle.enemy.poison=0
			if int(battle.get("balance_revision",0))>=3:
				battle.enemy.atk=roundi(float(e.atk)*FOE_ATK[int(battle.round)-1]);battle.enemy.hp=roundi(float(e.hp)*FOE_HP[int(battle.round)-1]);battle.enemy.max_hp=int(battle.enemy.hp);break
			if revised: battle.enemy.atk=roundi(float(e.atk)*ENEMY_ATTACK_SCALE[int(battle.round)-1])
			if int(battle.get("balance_revision",0))>=2:
				battle.enemy.atk=roundi(float(battle.enemy.atk)*ENEMY_ATTACK_BOOST[int(battle.round)-1]*CHAPTER_ENEMY_SCALE[(int(battle.round)-1)/10])
				battle.enemy.hp=roundi(float(e.hp)*ENEMY_HP_BOOST[int(battle.round)-1]*CHAPTER_ENEMY_SCALE[(int(battle.round)-1)/10]);battle.enemy.max_hp=int(battle.enemy.hp)
			break
	for f in battle.fighters:
		if int(f.hp)>0 and skill(f)=="shield": f.shield=roundi(int(f.max_hp)*(START_SHIELD_RATIO if revised else 0.22))
	if int(battle.get("utility_revision",0))>=1:
		for f in battle.fighters: f.support_budget=roundi(int(f.max_hp)*0.35)
	battle.fx={};battle.ticks=0;battle.clock=0.0;battle.phase="approach";battle.phase_time=0.0
	if TIER_SKILLS.enabled(self): TIER_SKILLS.init_encounter(self)

func skill(f: Dictionary) -> String:
	if TIER_SKILLS.enabled(self) and int(f.get("star",1))>=1:return ""
	return str(catalog.soldiers[int(f.id)].skill)

func damage(atk: float,defense: float) -> int:
	return maxi(1,roundi(atk*POWER*100.0/(100.0+maxf(0,defense))))

func hurt(f: Dictionary,amount: int) -> void:
	var blocked: int=mini(int(f.shield),amount);f.shield-=blocked;f.hp=maxi(0,int(f.hp)-amount+blocked)

func tick() -> void:
	if TIER_SKILLS.enabled(self):
		TIER_SKILLS.advance(self,TICK);return
	if int(battle.get("utility_revision",0))>=1: tick_utility()
	else: tick_legacy()

func tick_legacy() -> void:
	var living: Array=battle.fighters.filter(func(f): return int(f.hp)>0)
	if living.is_empty(): finish(false);return
	battle.ticks+=1
	var enemy: Dictionary=battle.enemy
	var front: Dictionary=living[0]
	var enemy_def: float=float(enemy.defense)
	var enemy_atk: float=float(enemy.atk)
	for f in living:
		if skill(f)=="curse": enemy_def*=0.7
		if skill(f)=="weaken": enemy_atk*=0.8
	# Debuffs do not multiply with duplicate soldiers.
	enemy_def=maxf(enemy_def,float(enemy.defense)*0.7);enemy_atk=maxf(enemy_atk,float(enemy.atk)*0.8)
	battle.fx={"front_hp_before":int(front.hp),"enemy_hp_before":int(enemy.hp),"age":0.0,"hit_uid":int(front.uid),"death_uid":-1,"support":[],"enemy_hit":true}
	var attack: int=roundi(int(enemy.poison)*POWER)
	var heals: Array=[]
	battle.fx.attacks=[]
	battle.fx.poison_damage=attack
	for f in living:
		var sk: String=skill(f)
		if int(battle.ticks)%3==0 and sk in ["regen","heal","ward"]:
			heals.append([sk,int(f.atk),int(f.uid)]);continue
		var power: float=float(f.atk)
		if int(battle.ticks)%3==0 and sk=="bolt": power*=1.75
		if int(battle.ticks)%3==0 and sk=="flurry": power*=1.5
		var dealt: int=damage(power,enemy_def*0.5 if sk=="pierce" else enemy_def)
		attack+=dealt
		battle.fx.attacks.append({"source":int(f.uid),"role":str(catalog.soldiers[int(f.id)].role),"amount":dealt})
		if sk=="drain": f.hp=mini(int(f.max_hp),int(f.hp)+roundi(power*0.18*POWER))
		if sk=="poison": enemy.poison=mini(18,int(enemy.poison)+maxi(1,roundi(power*0.08)))
	var incoming: int=damage(enemy_atk,float(front.def))
	battle.fx.blocked=mini(int(front.shield),incoming)
	battle.fx.incoming=mini(int(front.hp),incoming-int(battle.fx.blocked))
	hurt(front,incoming);front.hits+=1
	if skill(front)=="thorns": enemy.poison=mini(18,int(enemy.poison)+3)
	var retaliation: int=0
	if skill(front)=="reflect": retaliation+=roundi(incoming*0.25)
	if skill(front)=="counter" and int(front.hits)%3==0: retaliation+=damage(float(front.atk)*1.5,enemy_def)
	attack+=retaliation
	for event in battle.fx.attacks:
		if int(event.source)==int(front.uid): event.amount+=retaliation
	if skill(front)=="mend" and int(front.hp)>0: front.hp=mini(int(front.max_hp),int(front.hp)+roundi(incoming*0.15))
	for heal in heals:
		var survivors: Array=battle.fighters.filter(func(f): return int(f.hp)>0)
		if survivors.is_empty(): break
		var target: Dictionary=survivors[0]
		if heal[0]=="heal":
			for f in survivors:
				if float(f.hp)/float(f.max_hp)<float(target.hp)/float(target.max_hp): target=f
		var old_hp: int=int(target.hp);var old_shield: int=int(target.shield)
		if heal[0]=="ward": target.shield=mini(roundi(int(target.max_hp)*0.25),int(target.shield)+roundi(int(heal[1])*POWER))
		else: target.hp=mini(int(target.max_hp),int(target.hp)+roundi(int(heal[1])*POWER*(1.0 if heal[0]=="heal" else 0.85)))
		battle.fx.support.append({"source":int(heal[2]),"target":int(target.uid),"kind":str(heal[0]),"amount":int(target.shield)-old_shield if heal[0]=="ward" else int(target.hp)-old_hp})
	if int(front.hp)<=0: battle.fx.death_uid=int(front.uid)
	battle.fx.outgoing=mini(int(enemy.hp),attack)
	enemy.hp=maxi(0,int(enemy.hp)-attack);battle.last_damage=attack
	if battle.fighters.all(func(f): return int(f.hp)<=0):
		battle.phase="defeat";battle.phase_time=0.0
	elif int(enemy.hp)<=0:
		battle.phase="death";battle.phase_time=0.0;battle.cleared+=1;battle.reward+=int(battle.round)*2
	elif int(battle.ticks)>=600:
		battle.phase="defeat";battle.phase_time=0.0

func update(dt: float,now: float) -> bool:
	if not active(): return false
	if battle.has("fx"): battle.fx.age=float(battle.fx.get("age",0))+dt
	battle.phase_time+=dt
	var previous_progress: int=int(battle.get("progress",0))
	var target: float=(float(battle.index)+(1.0-float(battle.enemy.hp)/maxf(1,float(battle.enemy.max_hp))))/3.0*100.0
	battle.progress=move_toward(float(battle.get("progress",0)),minf(99,target),dt*6.0)
	if battle.phase=="approach":
		if float(battle.phase_time)>=4.0: battle.phase="fight";battle.phase_time=0.0
	elif battle.phase=="fight":
		if TIER_SKILLS.enabled(self):
			var before_second:int=floori(float(battle.skill_time))
			var before_ticks:int=int(battle.ticks)
			TIER_SKILLS.advance(self,dt)
			return battle.phase!="fight" or int(battle.ticks)!=before_ticks or floori(float(battle.skill_time))!=before_second
		battle.clock+=dt
		if float(battle.clock)>=TICK:
			battle.clock-=TICK;tick();return true
	elif battle.phase=="death":
		if float(battle.phase_time)>=2.3 and (int(battle.index)<2 or previous_progress>=99):
			battle.index+=1
			if int(battle.index)>=3: finish(true,now)
			else: spawn_enemy()
			return true
	elif battle.phase=="defeat":
		if float(battle.phase_time)>=1.0: finish(false,now);return true
	return false

func finish(win: bool,now: float=0) -> void:
	if not active(): return
	battle.status="win" if win else "loss"
	battle.result_seen=false
	if int(battle.get("reward_revision",0))>=1:
		if int(battle.get("reward_revision",0))>=2:
			battle.reward=(FIRST_GOLD[int(battle.round)-1] if bool(battle.first) else REPEAT_GOLD[int(battle.round)-1]) if win else 0
		else:
			battle.reward=(26*int(battle.round) if bool(battle.first) else 2*int(battle.round)) if win else 0
		battle.pouch_reward=0;battle.pearl_reward=0
		if win and bool(battle.first) and int(battle.get("reward_revision",0))>=2: battle.pearl_reward=FIRST_PEARLS[int(battle.round)-1]
		if win and bool(battle.first): battle.pouch_reward=FIRST_POUCHES[int(battle.round)-1]
		elif win and float(battle.get("repeat_pouch_roll",1.0))<float(BOSS_POUCH_CHANCE.get(int(battle.round),0.0)): battle.pouch_reward=1
		if win and not bool(battle.first) and int(battle.get("reward_revision",0))>=2: battle.pearl_reward=REPEAT_PEARLS[int(battle.round)-1]
	if win: battle.progress=100.0
	if win:
		unlocked=mini(READY_ROUNDS,maxi(unlocked,int(battle.round)+1))
		if int(battle.round) not in completed:
			completed.append(int(battle.round))
			if int(battle.get("reward_revision",0))==0: battle.reward+=20*int(battle.round)
	recovery_until=(Time.get_unix_time_from_system() if now==0 else now)+30.0
	if win and int(battle.round)>=REST_FROM and not bool(battle.get("first",true)): rest_until=recovery_until-30.0+REST

func claim() -> Dictionary:
	if battle.is_empty() or active(): return {}
	var reward: Dictionary={"gold":int(battle.reward),"soul":-1,"pouches":int(battle.get("pouch_reward",0)),"pearls":int(battle.get("pearl_reward",0))}
	pouches+=int(reward.pouches)
	if battle.status=="win" and bool(battle.first) and int(battle.get("reward_revision",0))==0:
		reward.soul=(int(battle.round)-1)%5;souls[int(reward.soul)]+=1
	battle={}
	return reward

const UTILITY_PROFILE = {"regen":0.035,"rescue":0.15,"ward":0.075,"cd":5,"threshold":0.35,"expose":0.15}
# Timers live inside battle and therefore share its existing atomic save transaction.
func utility_source(kind: String) -> Dictionary:
	var best: Dictionary={}
	var growth: float=-1.0
	for f in battle.fighters:
		if int(f.hp)<=0 or skill(f)!=kind: continue
		var value: float=float(f.max_hp)/float(catalog.soldiers[int(f.id)].stars["1"].hp)
		if value>growth: best=f;growth=value
	return best
func utility_hurt(f: Dictionary,amount: int) -> void:
	var living: Array=battle.fighters.filter(func(v):return int(v.hp)>0)
	# Team-shared cooldowns and non-stacking effects prevent duplicate utility spam.
	if battle.utility_tick>=battle.ward_ready and (amount>=int(f.max_hp)*.08 or int(f.hp)<=int(f.max_hp)*.5):
		for ally in living:
			if int(ally.uid)!=int(utility_source("ward").get("uid",-1)):continue
			var before: int=int(f.shield)
			f.shield=mini(roundi(int(f.max_hp)*.25),int(f.shield)+mini(int(f.get("support_budget",0)),roundi(utility_base(f,ally)*float(UTILITY_PROFILE.ward))))
			f.support_budget=maxi(0,int(f.get("support_budget",0))-(int(f.shield)-before))
			battle.fx.support.append({"source":int(ally.uid),"target":int(f.uid),"kind":"ward","amount":int(f.shield)-before});battle.ward_ready=battle.utility_tick+3
			break
	var projected: int=int(f.hp)-maxi(0,amount-int(f.shield))
	if battle.utility_tick>=battle.rescue_ready and projected<=int(f.max_hp)*float(UTILITY_PROFILE.threshold):
		for ally in living:
			if int(ally.uid)!=int(utility_source("heal").get("uid",-1)):continue
			var before: int=int(f.hp)
			f.hp=mini(int(f.max_hp),int(f.hp)+mini(int(f.get("support_budget",0)),roundi(utility_base(f,ally)*float(UTILITY_PROFILE.rescue))))
			f.support_budget=maxi(0,int(f.get("support_budget",0))-(int(f.hp)-before))
			battle.fx.support.append({"source":int(ally.uid),"target":int(f.uid),"kind":"heal","amount":int(f.hp)-before});battle.rescue_ready=battle.utility_tick+int(UTILITY_PROFILE.cd)
			break
	battle.fx.front_hp_before=int(f.hp)
	battle.fx.blocked=mini(int(f.shield),amount)
	battle.fx.incoming=mini(int(f.hp),amount-int(battle.fx.blocked))
	var blocked: int=mini(int(f.shield),amount);f.shield-=blocked;f.hp=maxi(0,int(f.hp)-amount+blocked)
func tick_utility() -> void:
	var living: Array=battle.fighters.filter(func(f): return int(f.hp)>0)
	if living.is_empty(): finish(false);return
	battle.ticks+=1
	battle.utility_tick=int(battle.get("utility_tick",0))+1
	var enemy: Dictionary=battle.enemy
	var front: Dictionary=living[0]
	var enemy_def: float=TIER_SKILLS.enemy_stat(self,"defense") if TIER_SKILLS.enabled(self) else float(enemy.defense)
	var enemy_atk: float=TIER_SKILLS.enemy_stat(self,"atk") if TIER_SKILLS.enabled(self) else float(enemy.atk)
	for f in living:
		if skill(f)=="curse": pass # replaced with team exposure
		if skill(f)=="weaken": enemy_atk*=0.8
	# Debuffs do not multiply with duplicate soldiers.
	enemy_def=maxf(enemy_def,float(enemy.defense)*0.7);enemy_atk=maxf(enemy_atk,float(enemy.atk)*(0.7 if TIER_SKILLS.enabled(self) else 0.8))
	battle.fx={"front_hp_before":int(front.hp),"enemy_hp_before":int(enemy.hp),"age":0.0,"hit_uid":int(front.uid),"death_uid":-1,"support":[],"enemy_hit":true}
	var attack: int=roundi(int(enemy.poison)*POWER)
	var heals: Array=[]
	battle.fx.attacks=[]
	battle.fx.poison_damage=attack
	for f in living:
		var sk: String=skill(f)
		if int(battle.utility_tick)%2==0 and sk=="regen" and int(f.uid)==int(utility_source("regen").get("uid",-1)):
			heals.append([sk,int(f.atk),int(f.uid)])
		var power: float=float(f.atk)
		if int(battle.ticks)%3==0 and sk=="bolt": power*=1.75
		if int(battle.ticks)%3==0 and sk=="flurry": power*=1.5
		var dealt: int=damage(power,enemy_def*0.5 if sk=="pierce" else enemy_def)
		if living.any(func(v):return skill(v)=="curse"): dealt=roundi(dealt*(1.0+float(UTILITY_PROFILE.expose)))
		if TIER_SKILLS.enabled(self):dealt+=TIER_SKILLS.normal_bonus(self,f)
		if pet_boss>0.0 and str(enemy.id).ends_with("R"): dealt=roundi(dealt*(1.0+pet_boss))
		attack+=dealt
		battle.fx.attacks.append({"source":int(f.uid),"role":str(catalog.soldiers[int(f.id)].role),"amount":dealt})
		if sk=="drain": f.hp=mini(int(f.max_hp),int(f.hp)+roundi(power*0.18*POWER))
		if sk=="poison": enemy.poison=mini(18,int(enemy.poison)+maxi(1,roundi(power*0.08)))
	var enemy_due:bool=not TIER_SKILLS.enabled(self)
	if TIER_SKILLS.enabled(self):
		enemy_due=false # Timed engine schedules enemy independently.
		if enemy_due:battle.enemy_ready=float(battle.get("enemy_ready",TICK))+TICK
	var incoming: int=damage(enemy_atk,float(front.def)) if enemy_due else 0
	if TIER_SKILLS.enabled(self) and enemy_due:incoming=TIER_SKILLS.before_hurt(self,front,incoming)
	battle.fx.blocked=mini(int(front.shield),incoming)
	battle.fx.incoming=mini(int(front.hp),incoming-int(battle.fx.blocked))
	if enemy_due:
		utility_hurt(front,incoming);front.hits+=1
	if enemy_due and skill(front)=="thorns": enemy.poison=mini(18,int(enemy.poison)+3)
	var retaliation: int=0
	if skill(front)=="reflect": retaliation+=roundi(incoming*0.25)
	if enemy_due and skill(front)=="counter" and int(front.hits)%3==0: retaliation+=damage(float(front.atk)*1.5,enemy_def)
	attack+=retaliation
	for event in battle.fx.attacks:
		if int(event.source)==int(front.uid): event.amount+=retaliation
	if skill(front)=="mend" and int(front.hp)>0: front.hp=mini(int(front.max_hp),int(front.hp)+roundi(incoming*0.15))
	for heal in heals:
		var survivors: Array=battle.fighters.filter(func(f): return int(f.hp)>0)
		if survivors.is_empty(): break
		var target: Dictionary=survivors[0]
		if heal[0]=="heal":
			for f in survivors:
				if float(f.hp)/float(f.max_hp)<float(target.hp)/float(target.max_hp): target=f
		var old_hp: int=int(target.hp);var old_shield: int=int(target.shield)
		if heal[0]=="ward": target.shield=mini(roundi(int(target.max_hp)*0.25),int(target.shield)+roundi(int(heal[1])*POWER))
		else: target.hp=mini(int(target.max_hp),int(target.hp)+mini(int(target.get("support_budget",0)),roundi(utility_base(target,battle.fighters.filter(func(v):return int(v.uid)==int(heal[2]))[0])*float(UTILITY_PROFILE.regen))))
		target.support_budget=maxi(0,int(target.get("support_budget",0))-(int(target.hp)-old_hp))
		battle.fx.support.append({"source":int(heal[2]),"target":int(target.uid),"kind":str(heal[0]),"amount":int(target.shield)-old_shield if heal[0]=="ward" else int(target.hp)-old_hp})
	if int(front.hp)<=0: battle.fx.death_uid=int(front.uid)
	battle.fx.outgoing=mini(int(enemy.hp),attack)
	enemy.hp=maxi(0,int(enemy.hp)-attack);battle.last_damage=attack
	if battle.fighters.all(func(f): return int(f.hp)<=0):
		battle.phase="defeat";battle.phase_time=0.0
	elif int(enemy.hp)<=0:
		battle.phase="death";battle.phase_time=0.0;battle.cleared+=1;battle.reward+=int(battle.round)*2
	elif int(battle.ticks)>=600:
		battle.phase="defeat";battle.phase_time=0.0
func utility_base(target: Dictionary,source: Dictionary) -> float:
	var target_growth: float=float(target.max_hp)/float(catalog.soldiers[int(target.id)].stars["1"].hp)
	var source_growth: float=float(source.max_hp)/float(catalog.soldiers[int(source.id)].stars["1"].hp)
	return float(target.max_hp)*minf(1.0,source_growth/target_growth)

# Native element matches	the soldier's established training element, not a player choice.
func native_element(uid:int)->int:
	var u:Dictionary=unit(uid)
	return int(catalog.soldiers[int(u.id)].elements[0]) if not u.is_empty() else -1
func can_salvage(uid:int)->bool:
	var u:Dictionary=unit(uid)
	return not u.is_empty() and not bool(u.get("locked",false)) and uid not in team and not active() and pending.is_empty()
func salvage_many(uids:Array)->Dictionary:
	if uids.is_empty() or not uids.all(func(uid):return can_salvage(int(uid))):return {}
	var counts:Array=[0,0,0,0,0]
	for uid in uids:counts[native_element(int(uid))]+=1
	for uid in uids:salvage(int(uid))
	return {"counts":counts,"gold":250*uids.size(),"count":uids.size()}
func salvage(uid:int)->Dictionary:
	if not can_salvage(uid):return {}
	var element:int=native_element(uid)
	soldiers=soldiers.filter(func(u):return int(u.uid)!=uid)
	souls[element]+=1
	return {"element":element,"souls":1,"gold":250}
