extends RefCounted
# Approved bundle and regional owner gauge rules. Reservoir and approved valley entry are available; rift and later regions stay disabled.
const CATALOG = preload("res://addons/reservoir/regional_catalog.gd")
var available_regions: Array = [0,1,2,3,4]
var main_targets: Dictionary = {}
var certificates: Array = [false,false,false,false,false,false]
var main_completed: Array = [false,false,false,false,false,false]
var owner_gauge: Array = [0.0,0.0,0.0,0.0,0.0,0.0]
var donations: Dictionary = {}
var reward_claimed: Dictionary = {}

func restore(data: Dictionary) -> void:
	certificates = [false,false,false,false,false,false]
	main_completed = [false,false,false,false,false,false]
	owner_gauge = [0.0,0.0,0.0,0.0,0.0,0.0]
	for i in 6:
		if i < data.get("certificates",[]).size(): certificates[i] = bool(data.certificates[i])
		if i < data.get("main_completed",[]).size(): main_completed[i] = bool(data.main_completed[i])
		if i < data.get("owner_gauge",[]).size(): owner_gauge[i] = clampf(float(data.owner_gauge[i]),0.0,100.0)
	donations = data.get("donations",{}).duplicate(true)
	extra_donations=data.get("extra_donations",{}).duplicate(true)
	bundle_values=data.get("bundle_values",{}).duplicate(true)
	extra_completed=data.get("extra_completed",{}).duplicate(true)
	reward_claimed=data.get("reward_claimed",{}).duplicate(true)
	# A saved receipt proves completion even if a legacy completion array is absent.
	for area in 6:
		for kind in 3:
			if not claimed(area,kind): continue
			if kind==0: main_completed[area]=true;certificates[area]=true
			else: extra_completed[bundle_key(area,kind)]=true
	# Old automatic payouts are marked paid only when their completion flag existed.
	# A completed main bundle without its certificate is recoverable via Receive.
	if not data.has("reward_claimed"):
		for area in 6:
			for kind in 3:
				if bundle_done(area,kind): reward_claimed[bundle_key(area,kind)]=bool(certificates[area]) if kind==0 else true
	for area in 6:
		for kind in 3:
			var targets:=bundle_targets(area,kind)
			var counts:=bundle_counts(area,kind)
			var complete:=not targets.is_empty()
			for i in targets.size():
				if int(counts[i])<int(targets[i].count): complete=false
			if complete and not bundle_done(area,kind):
				if kind==0: main_completed[area]=true
				else: extra_completed[bundle_key(area,kind)]=true
				reward_claimed[bundle_key(area,kind)]=bool(certificates[area]) if kind==0 else false
		if bool(main_completed[area]) and not bool(certificates[area]): reward_claimed[bundle_key(area,0)]=false
func serialize() -> Dictionary:
	return {"reward_claimed":reward_claimed,"certificates":certificates,"main_completed":main_completed,"owner_gauge":owner_gauge,"donations":donations,"extra_donations":extra_donations,"bundle_values":bundle_values,"extra_completed":extra_completed}
func licensed(area: int) -> bool:
	return area == 0 or (area > 0 and area < 6 and bool(certificates[area-1]) and bool(main_completed[area-1]))
func all_parts(m, area: int) -> bool:
	for kind in ["float","hook","line","reel"]:
		if not m.region_shop.has_active(m,kind,area): return false
	return true
func owner_ready(m, area: int) -> bool:
	return area >= 0 and area < 6 and not CATALOG.by_star(area,4).is_empty() and all_parts(m,area) and float(owner_gauge[area]) >= 100.0
func fishing_event(m, area: int, event: String, grade: int = 0) -> void:
	if area < 0 or area >= 6 or event != "catch" or not all_parts(m,area): return
	var gain: float = [1.0, 1.0, 2.0, 3.0, 5.0][clampi(grade,0,4)]
	owner_gauge[area] = clampf(float(owner_gauge[area]) + gain,0.0,100.0)
func settle_owner(area: int, caught: bool) -> void:
	if area >= 0 and area < 6: owner_gauge[area] = 0.0 if caught else 70.0
func try_complete(area: int) -> bool:
	var key := str(area)
	var targets: Array = main_targets.get(key,[])
	if area < 0 or area > 5 or targets.is_empty(): return false
	var delivered: Array = donations.get(key,[])
	if delivered.size() != targets.size(): return false
	for i in targets.size():
		if int(delivered[i]) < int(targets[i].get("count",0)) or int(targets[i].get("count",0)) <= 0: return false
	main_completed[area] = true
	return true
func donate(m, area: int, bag_index: int, target_index: int) -> bool:
	return donate_bundle(m,area,0,bag_index,target_index)


const MAIN_SPECIES = [[1,3,8,9,14,17],[21,24,28,31,34,37],[40,43,48,49,54,57],[60,63,68,69,74,77],[80,83,88,89,94,97],[100,103,108,109,114,117]]
const SUB_SPECIES = [[0,2,5,6,10,15],[20,23,25,22,32,36],[41,42,44,45,50,55],[61,62,64,65,70,75],[81,82,84,85,90,95],[101,102,104,105,110,115]]
const SOUL_REWARD = [15,30,50,50,50,50]
const PEARL_REWARD = [2,4,6,6,6,6]
const REWARD_FEE_CAP := 127350000   # 6번 해금비를 올려도 5·6번 번들 보상은 기존 금액 그대로
const SPOT_PRICES = preload("res://addons/reservoir/spot_selection.gd")

func reward_gold(area: int, kind: int, donated_value: int=0) -> int:
	if area < 0 or area > 5 or kind not in [1,2]: return 0
	if area == 0:
		return roundi(donated_value*1.2) if kind==1 else roundi(SPOT_PRICES.PRICES[1]*0.3)
	return roundi(mini(SPOT_PRICES.PRICES[mini(area+1,5)],REWARD_FEE_CAP)*(0.1 if kind==1 else 0.3))
var extra_donations: Dictionary = {}
var bundle_values: Dictionary = {}
var extra_completed: Dictionary = {}
func _init() -> void:
	for area in 6:
		var list: Array=[]
		for sp in MAIN_SPECIES[area]: list.append({"species":CATALOG.key(sp),"grade":0,"count":1})
		main_targets[str(area)]=list
func bundle_targets(area: int, kind: int) -> Array:
	if area<0 or area>5: return []
	if kind==0: return main_targets.get(str(area),[])
	var result: Array=[]
	var species: Array=SUB_SPECIES[area] if kind==1 else [area*20+19]
	if kind not in [1,2]: return []
	for sp in species: result.append({"species":CATALOG.key(sp),"grade":0,"count":1})
	return result
func bundle_key(area: int, kind: int) -> String: return "%d:%d"%[area,kind]
func bundle_counts(area: int, kind: int) -> Array:
	var result: Array=donations.get(str(area),[]).duplicate() if kind==0 else extra_donations.get(bundle_key(area,kind),[]).duplicate()
	while result.size()<bundle_targets(area,kind).size(): result.append(0)
	if bundle_done(area,kind):
		var targets:=bundle_targets(area,kind)
		for i in targets.size(): result[i]=maxi(int(result[i]),int(targets[i].count))
	return result
func bundle_done(area: int, kind: int) -> bool:
	if area<0 or area>5: return false
	return bool(main_completed[area]) if kind==0 else bool(extra_completed.get(bundle_key(area,kind),false))
func matching_bag(m, area: int, kind: int, target_index: int) -> Array:
	var targets: Array=bundle_targets(area,kind)
	if target_index<0 or target_index>=targets.size() or bundle_done(area,kind): return []
	var target: Dictionary=targets[target_index]
	if int(bundle_counts(area,kind)[target_index])>=int(target.count): return []
	var result: Array=[]
	for i in m.bag.size():
		var f: Dictionary=m.bag[i]
		if CATALOG.key(int(f.sp))==str(target.species) and int(f.grade)>=int(target.grade): result.append(i)
	return result
func claimed(area: int, kind: int) -> bool:
	return bool(reward_claimed.get(bundle_key(area,kind),false))
func _donate_one(m, area: int, kind: int, bag_index: int, target_index: int) -> bool:
	if bag_index not in matching_bag(m,area,kind,target_index): return false
	var key:=bundle_key(area,kind)
	var delivered:=bundle_counts(area,kind)
	var fish: Dictionary=m.bag[bag_index]
	delivered[target_index]=int(delivered[target_index])+1
	if kind==0: donations[str(area)]=delivered
	else: extra_donations[key]=delivered
	bundle_values[key]=int(bundle_values.get(key,0))+maxi(0,int(fish.get("price",0)))
	m.bag.remove_at(bag_index)
	var ready:=true
	var targets:=bundle_targets(area,kind)
	for i in targets.size():
		if int(delivered[i])<int(targets[i].count): ready=false
	if ready:
		if kind==0: main_completed[area]=true
		else: extra_completed[key]=true
	return true
func donate_bundle(m, area: int, kind: int, bag_index: int, target_index: int) -> bool:
	var old:=serialize().duplicate(true)
	var bag: Array=m.bag.duplicate(true)
	if not _donate_one(m,area,kind,bag_index,target_index): return false
	if m._save_game(): return true
	restore(old);m.bag=bag
	return false
func donation_plan(m, area: int, kind: int) -> Array:
	var plan: Array=[]
	var targets:=bundle_targets(area,kind)
	var counts:=bundle_counts(area,kind)
	for target in targets.size():
		var matches:=matching_bag(m,area,kind,target)
		matches.sort_custom(func(a,b):
			if int(m.bag[a].grade)!=int(m.bag[b].grade): return int(m.bag[a].grade)<int(m.bag[b].grade)
			return int(m.bag[a].get("price",0))<int(m.bag[b].get("price",0)))
		for i in mini(matches.size(),maxi(0,int(targets[target].count)-int(counts[target]))):
			plan.append({"target":target,"index":int(matches[i]),"fish":m.bag[matches[i]].duplicate(true)})
	return plan
func donate_all(m, area: int, kind: int, expected: Array=[]) -> int:
	var plan:=donation_plan(m,area,kind)
	if plan.is_empty() or (not expected.is_empty() and plan!=expected): return 0
	var old:=serialize().duplicate(true)
	var bag: Array=m.bag.duplicate(true)
	# Descending indices preserve the exact specimens shown in the confirmation.
	plan.sort_custom(func(a,b): return int(a.index)>int(b.index))
	for item in plan:
		if not _donate_one(m,area,kind,int(item.index),int(item.target)):
			restore(old);m.bag=bag;return 0
	if m._save_game(): return plan.size()
	restore(old);m.bag=bag
	return 0
# 선택 기증: picks=[{target,index,fish}]. 가방 번호가 바뀌었는지 fish 사본으로 다시 확인하고,
# 한 번에 저장한다(실패하면 전부 되돌림). 같은 칸 중복·같은 개체 중복은 허용하지 않는다.
func donate_selected(m, area: int, kind: int, picks: Array) -> int:
	if picks.is_empty(): return 0
	var seen_t: Dictionary={};var seen_i: Dictionary={}
	for p in picks:
		var t:=int(p.target);var i:=int(p.index)
		if seen_t.has(t) or seen_i.has(i): return 0
		if i<0 or i>=m.bag.size() or m.bag[i]!=p.get("fish",m.bag[i]): return 0
		if i not in matching_bag(m,area,kind,t): return 0
		seen_t[t]=true;seen_i[i]=true
	var old:=serialize().duplicate(true)
	var bag: Array=m.bag.duplicate(true)
	var order: Array=picks.duplicate()
	order.sort_custom(func(a,b): return int(a.index)>int(b.index))
	for p in order:
		if not _donate_one(m,area,kind,int(p.index),int(p.target)):
			restore(old);m.bag=bag;return 0
	if m._save_game(): return picks.size()
	restore(old);m.bag=bag
	return 0
func claim_reward(m, area: int, kind: int) -> bool:
	if not bundle_done(area,kind) or claimed(area,kind): return false
	var old:=serialize().duplicate(true)
	var gold: int=m.gold;var souls: int=m.souls;var pearl: int=m.pearl
	if kind==0: certificates[area]=true
	else:
		m.gold+=reward_gold(area,kind,int(bundle_values.get(bundle_key(area,kind),0)))
		if kind==1: m.souls+=SOUL_REWARD[area]
		else: m.pearl+=PEARL_REWARD[area]
	reward_claimed[bundle_key(area,kind)]=true
	if m._save_game(): return true
	restore(old);m.gold=gold;m.souls=souls;m.pearl=pearl
	return false

# A paid next-region unlock proves the preceding main license was already received.
# It says nothing about the current-region sub/owner bundles.
func recover_unlock_evidence(unlocked: Array) -> void:
	for next_area in unlocked:
		var previous:int=int(next_area)-1
		if previous<0 or previous>3: continue
		main_completed[previous]=true;certificates[previous]=true
		reward_claimed[bundle_key(previous,0)]=true
