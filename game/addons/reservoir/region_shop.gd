extends RefCounted
# Future ground content unlocks through this shared saved flag; no paid unlock of unfinished grounds.
const SPOTS = preload("res://addons/reservoir/spot_selection.gd")
const KEYS := ["float", "hook", "line", "reel"]
const TITLES := ["낡은", "폭포", "청자", "균열", "심해", "성운"]
# 미끼 15종: 0~2 공용, 3~14 낚시터 전용. 칸 번호 0~5는 예전 저장(지렁이·갯지렁이·새우·오징어·황금 루어·전설)과 같은 칸을 쓴다.
const BAIT_NAMES := ["지렁이","갯지렁이","새우","발광 오징어","차원 루어","심연의 눈","옥수수 떡밥","민물 가재","역류 유충","물방울 잠자리","타일 벌레","형광 젤리","균열 촉수","별빛 크릴","블랙홀 구슬"]
const BAIT_PRICES := [5,10,15,1400,1400,5500,8,40,20,85,75,330,350,5400,21600]      # 4번 0.7, 5번 0.65, 6번 0.6배: 2026-12-28에 물고기 값을 내린 만큼 같이 내렸다
# 쓸 수 있는 낚시터(-1은 어디서나). 구매는 그 낚시터를 해금해야 한다.
const BAIT_SPOT := [-1,-1,-1,4,3,4,0,0,1,1,2,2,3,5,5]
# 낚시터별 [일반, 수집] 미끼
const SPOT_BAITS := [[6,7],[8,9],[10,11],[12,4],[3,5],[13,14]]
const BAIT_ROLES := ["기본","대물","희귀","일반","수집","수집","일반","수집","일반","수집","일반","수집","일반","일반","수집"]
# 입질 대기 배수(작을수록 빠름). 빈 바늘은 BARE_WAIT.
const BARE_WAIT := 1.15
const BAIT_WAIT := [1.0,1.15,1.2,0.95,1.25,1.25,0.95,1.25,0.95,1.25,0.95,1.25,0.95,0.95,1.25]
# ★2 이상이 걸릴 가중치 배수
const BAIT_STAR := [1.15,1.05,1.0,1.4,1.0,1.0,1.4,1.0,1.4,1.0,1.4,1.0,1.4,1.4,1.0]
# 대물(길이 배율 1.15 이상) 가중치 배수
const BAIT_BIG := [1.0,1.5,1.0,1.35,1.4,1.4,1.2,1.4,1.25,1.4,1.3,1.4,1.3,1.35,1.4]
# 개체 등급 가중치 배수(등급 0~4). 곱한 뒤 정규화한다.
const BAIT_GRADE := [[1,1,1,1,1],[1,1,1,1,1],[1,1.4,1.48,1.56,1.64],[1,1,1,1,1],[1,1.5,2.5,4,4.5],[1,1.4,2.2,4.5,6],[1,1,1,1,1],[1,2.2,2.5,2.5,2.5],[1,1,1,1,1],[1,2.0,2.8,3,3],[1,1,1,1,1],[1,1.6,3.0,3.5,3.5],[1,1,1,1,1],[1,1,1,1,1],[1,1.4,2.2,4.5,6]]
const QUANTITIES := [1,5,10,50,100]
var unlocked: Array = [0]
var region := 0
var stocks: Array = [0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
var selected_bait := 0
var last_bait := -1
var icons := {}
var unlock_error := ""
func restore(data: Dictionary) -> void:
	unlocked=[0]
	for value in data.get("unlocked",[]):
		var n:=int(value)
		if n>0 and n<6 and n not in unlocked: unlocked.append(n)
	stocks=[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0]
	var saved: Array = data.get("stocks",[])
	for i in mini(BAIT_NAMES.size(),saved.size()): stocks[i]=maxi(0,int(saved[i]))
	selected_bait=clampi(int(data.get("selected_bait",0)),-1,BAIT_NAMES.size()-1)
	if selected_bait>=0 and not bait_unlocked(selected_bait): selected_bait=0
func serialize() -> Dictionary:
	return {"unlocked":unlocked,"stocks":stocks,"selected_bait":selected_bait}
func is_unlocked(n: int) -> bool: return n in unlocked
func unlock(m, n: int) -> bool:
	unlock_error=""
	if n<1 or n>5: return false
	if is_unlocked(n): return true
	if n not in m.progression.available_regions:
		unlock_error="낚시터 준비 중";return false
	if not is_unlocked(n-1):
		unlock_error="%s 해금 기록이 필요해요" % SPOTS.NAMES[n-1];return false
	if not m.progression.licensed(n):
		unlock_error="%s 메인 번들 자격증이 필요해요" % SPOTS.NAMES[n-1];return false
	var cost: int = int(SPOTS.PRICES[n])
	if m.gold < cost:
		unlock_error="%d비늘이 부족해요" % (cost - m.gold);return false
	m.gold -= cost;unlocked.append(n)
	if not m._save_game():
		m.gold += cost;unlocked.erase(n);unlock_error="저장하지 못했어요. 다시 시도해 주세요.";return false
	return true
func part_key(n: int, slot: int) -> String:
	return KEYS[slot] if n==0 else "r%d_%s" % [n,KEYS[slot]]
func part_region(key: String) -> int:
	return int(key.substr(1,1)) if key.begins_with("r") and key.contains("_") else 0
func slot_key(key: String) -> String:
	return key.get_slice("_",1) if key.begins_with("r") and key.contains("_") else key
# Equipment economics stay independent of entry-fee tuning.
const PART_PRICE_BASE: = [0, 3300, 52000, 1030000, 6700000, 66700000]
func price(m, n: int, slot: int) -> int:
	if n==0: return int(m.V.PARTS[slot][3])
	var original_price: int = maxi(10,roundi(PART_PRICE_BASE[n]*[0.05,0.10,0.18,0.30][slot]/10.0)*10)
	return roundi(original_price * 1.5) * 4
func icon(m, n: int, slot: int) -> Texture2D:
	if n==0: return m.V.tool_icons[KEYS[slot]]
	var key:=part_key(n,slot)
	if not icons.has(key): icons[key]=load("res://art/guide64/"+key+".png")
	return icons[key]
func has_active(m, kind: String, area: int = -1) -> bool:
	for key in m.equipment.active_parts:
		if slot_key(key)==kind and is_unlocked(part_region(key)) and (area < 0 or part_region(key)==area): return true
	return false
func part_data(m, key: String) -> Dictionary:
	var n:=part_region(key);var slot:=KEYS.find(slot_key(key))
	if n<0 or n>5 or slot<0 or key!=part_key(n,slot): return {}
	return {"key":"part:"+key,"name":TITLES[n]+" "+m.V.PARTS[slot][1],"icon":icon(m,n,slot),"price":price(m,n,slot)/2,"equipped":key in m.equipment.active_parts,"desc":"지역 %d · %s" % [n+1,["★2 입질 해금","★3 입질 해금","★4 입질 해금","주인 낚시 준비"][slot]]}
func bait_unlocked(i: int) -> bool: return i>=0 and i<BAIT_NAMES.size() and (BAIT_SPOT[i]<0 or is_unlocked(BAIT_SPOT[i]))
# 지금 낚시터에서 쓸 수 있는 미끼(공용 + 이 낚시터 전용)
func bait_usable(m, i: int) -> bool: return i>=0 and i<BAIT_NAMES.size() and (BAIT_SPOT[i]<0 or BAIT_SPOT[i]==m.active_region)
func usable_ids(m) -> Array:
	var out: Array=[0,1,2]
	if m.active_region>=0 and m.active_region<SPOT_BAITS.size(): out.append_array(SPOT_BAITS[m.active_region])
	return out
func stock(m, i: int) -> int: return 0 if i<0 or i>=BAIT_NAMES.size() else (m.bait if i==0 else int(stocks[i]))
# 쓸 미끼 번호를 돌려준다. 빈 바늘이면 -1(소모 없음).
func take_bait(m) -> int:
	var i:=selected_bait
	last_bait=-1
	if not bait_unlocked(i) or not bait_usable(m,i) or stock(m,i)<=0: return -1
	if i==0: m.bait-=1
	else: stocks[i]-=1
	if randf()<m.pet_fx("bait_save"):
		if i==0: m.bait+=1
		else: stocks[i]+=1
	last_bait=i
	return i
func wait_mult(i: int) -> float: return BARE_WAIT if i<0 else BAIT_WAIT[i]
func star_mult(i: int) -> float: return 1.0 if i<0 else BAIT_STAR[i]
func big_mult(i: int) -> float: return 1.0 if i<0 else BAIT_BIG[i]
func grade_mult(i: int, grade: int) -> float: return 1.0 if i<0 else float(BAIT_GRADE[i][grade])
func grade_chance(m, i: int) -> float:
	var area: int=BAIT_SPOT[i] if i>=0 and BAIT_SPOT[i]>=0 else m.active_region
	var base: Array=m.GRADE_P if area==0 else m.OTHER_REGION_GRADE_P
	var total:=0.0;var rare:=0.0
	for grade in 5:
		var weight: float=float(base[grade])*grade_mult(i,grade)
		total+=weight
		if grade>0: rare+=weight
	return rare/total*100.0
func bait_effect(i: int) -> String:
	match BAIT_ROLES[i]:
		"기본": return "빠른 입질"
		"대물": return "큰 개체 유인↑"
		"희귀": return "희귀 등급↑"
		"일반": return "고급 어종·대물↑"
	return "희귀 등급 크게↑"
func bait_description(m,i: int) -> String:
	if BAIT_ROLES[i]=="수집" or BAIT_ROLES[i]=="희귀": return "%d비늘 · 레어↑ %.0f%%"%[BAIT_PRICES[i],grade_chance(m,i)]
	return "%d비늘 · %s"%[BAIT_PRICES[i],bait_effect(i)]
func region_buttons(m, v, r: Rect2, y: float) -> void:
	for n in 6:
		var b:=Rect2(r.position.x+12+n*38,y,35,22)
		m._ui_style_box(m.sb_primary if n==region else m.sb_btn,b)
		m._text(str(n+1),b.get_center()+Vector2(0,3),7,Color("fff0d1") if n==region else Color("68533d"),true,33)
		if not is_unlocked(n):
			m._ui_rect(Rect2(b.end.x-10,b.position.y+9,5,5),Color("817767"))
			m._ui_rect(Rect2(b.end.x-9,b.position.y+6,3,4),Color("817767"))
			m._ui_rect(Rect2(b.end.x-8,b.position.y+7,1,2),Color("f4e7c7"))
		v.rects.rows.append([b,"region:%d" % n])
func draw_parts(m,v,r: Rect2,y: float) -> float:
	m._text("낚시터 파츠 · "+SPOTS.NAMES[region],Vector2(r.position.x+16,y+6),9,Color("6a4a2a"),false,230)
	region_buttons(m,v,r,y+12);y+=39
	for slot in 4:
		var key:=part_key(region,slot)
		var owned: bool=key in m.parts_owned
		var previous:=true
		for j in slot:
			if part_key(region,j) not in m.equipment.unlocked_parts: previous=false
		var available:=is_unlocked(region) and previous
		var cost:=price(m,region,slot)
		var label: String="잠김" if not is_unlocked(region) else ("장착됨" if key in m.equipment.active_parts else "보유 중") if owned else "이전 파츠" if not previous else ""
		v._row(m,r,y,icon(m,region,slot),TITLES[region]+" "+v.PARTS[slot][1],["★2 입질 해금","★3 입질 해금","★4 입질 해금","주인 낚시 준비"][slot],label, cost if available and not owned else 0,available and not owned and m.gold>=cost,"rpart:%d:%d" % [region,slot])
		v.rects["part:%d"%slot]=Rect2(r.position.x+11,y,r.size.x-22,36)   # 튜토리얼이 칸을 짚을 때 쓴다
		y+=38
	return y
func bait_icon(i: int) -> Texture2D:
	var key: String="bait_%d"%i
	if not icons.has(key): icons[key]=load("res://art/rewards67/"+key+".png")
	return icons[key]
func draw_bait(m,v,r: Rect2,y: float) -> void:
	m._text("사용 미끼: "+(BAIT_NAMES[selected_bait] if selected_bait>=0 else "빈 바늘"),Vector2(135,y+3),9,Color("6a4a2a"),true,230);y+=12
	for i in 6:
		var cell:=Rect2(r.position.x+12,y+i*34,230,32)
		v.rects["baitcell:%d"%i]=cell
		m._ui_style_box(v.active_style.card,cell)
		m._ui_texture_rect(bait_icon(i),Rect2(cell.position+Vector2(3,3),Vector2(26,26)),false)
		m._text(BAIT_NAMES[i]+(" [사용]" if selected_bait==i else "")+" · %d개" % stock(m,i),cell.position+Vector2(33,12),9,v.active_style.ink,false,116)
		m._text(bait_description(m,i) if bait_unlocked(i) else "%s 해금 시" % SPOTS.NAMES[maxi(0,BAIT_SPOT[i])],cell.position+Vector2(33,25),8,Color("675c4b"),false,116)
		var buy:=Rect2(cell.position+Vector2(151,3),Vector2(74,26))
		m._ui_style_box(m.sb_btn,buy)
		m._text("구매" if bait_unlocked(i) else "잠김",buy.get_center()+Vector2(0,4),9,v.active_style.ink,true,68)
		if bait_unlocked(i): v.rects.rows.append([buy,"bait:%d:1" % i])
		if bait_unlocked(i) and stock(m,i)>0: v.rects.rows.append([Rect2(cell.position,Vector2(148,32)),"baitselect:%d" % i])
	m._text("미끼 이름을 눌러 선택 · 소진 시 빈 바늘",Vector2(135,y+219),8,Color("675c4b"),true,232)
