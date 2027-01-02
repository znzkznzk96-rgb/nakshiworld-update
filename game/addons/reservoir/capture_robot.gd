extends RefCounted
const RATES := [12,15,18,22,26,30,34,38,43,48,54,61,69,78,90,104,121,140]
const COSTS := [120,250,600,1500,4500,10000,22500,50000,125000,300000,700000,2500000,6000000,14000000,90000000,180000000,375000000]
const GATES := [0,0,0,0,0,1,1,1,1,2,2,2,3,3,3,4,4,4]
const SPEED_FROM_OLD := [0,2,3,4,5,6,7,8,9,10,11,12,13]
const CAPS := [6,8,10,12,14,18,26,38,55]
const CAP_COST := [150,400,900,2000,15000,200000,4000000,120000000]
const CAP_GATES := [0,0,0,0,1,2,3,4]
# 정밀: 홀수 단계는 나오는 별·등급 상한이 오르고, 짝수 단계는 높은 별·등급이 나올 확률이 오른다.
const PREC_COST := [6000,20000,225000,750000,13500000,45000000]
const PREC_GATES := [1,1,2,2,3,3]
const BOOST := .35
# 대물 탐지기: 로봇이 낚는 물고기의 길이 배율(값은 배율의 제곱으로 오른다).
const DET_LF := [1.0,1.08,1.16,1.24,1.32,1.40]
const DET_COST := [25000,150000,1500000,10000000,150000000]
const DET_GATES := [1,2,3,3,4]
const ART = preload("res://art/ui/capture_robot_b/motions.png")
const SLEEP = preload("res://art/ui/capture_robot_b/sleep.png")
const CAPTURE = preload("res://art/ui/capture_robot_b/capture.png")
const SUCCESS = preload("res://art/ui/capture_robot_b/success.png")
const FULL = preload("res://art/ui/capture_robot_b/full.png")
const WATER_BACKDROP = preload("res://art/bg/reservoir_approved.png")
const WORKSHOP = preload("res://art/ui/capture_robot_b/workshop.png")
const LICENSE = preload("res://art/rewards67/license_0.png")
const PARTS = [preload("res://art/ui/capture_robot_b/speed.png"),preload("res://art/ui/capture_robot_b/storage.png"),preload("res://art/ui/capture_robot_b/precision.png")]
const GOT := 2.6      # 잡은 것을 알리는 시간(초)
var micro_icons = preload("res://addons/reservoir/robot_micro_icons.gd").new()
var icon_art = preload("res://addons/reservoir/robot_icon_art.gd").new()
var shop_tab := 0
var visual_time := 0.0
var visual_bounds := {}

var owned := false
var enabled := false
var speed := 0
var capacity := 0
var precision := 0
var detector := 0
var escrow := 0.0
var progress := 0.0
var job: Dictionary = {}
var fish: Array = []
var list_scroll:=0.0
var list_view:=Rect2()
var list_max:=0.0
var pointer:=-1
var drag_start:=Vector2.ZERO
var dragging:=false
var last_touch:=-1000
var opened := false
var button := Rect2()
var rects := {}
var flash := 0.0
var got: Dictionary = {}      # 방금 잡은 물고기. 저장하지 않는다
var got_n := 0
var since_save := 0.0
var notice := ""

func serialize() -> Dictionary:
	return {"owned":owned,"enabled":enabled,"speed":speed,"capacity":capacity,"precision":precision,"detector":detector,"rv":2,"escrow":escrow,"progress":progress,"job":job.duplicate(true),"fish":fish.duplicate(true)}
func valid_fish(f: Variant) -> bool:
	return f is Dictionary and int(f.get("sp",-1)) in range(240) and int(f.get("star",-1)) in range(4) and int(f.get("grade",-1)) in range(4) and is_finite(float(f.get("w",0))) and float(f.get("w",0))>0
func restore(d: Dictionary) -> void:
	owned=bool(d.get("owned",false));enabled=owned and bool(d.get("enabled",false))
	speed=clampi(int(d.get("speed",0)),0,RATES.size()-1);capacity=clampi(int(d.get("capacity",0)),0,CAPS.size()-1);precision=clampi(int(d.get("precision",0)),0,PREC_COST.size())
	detector=clampi(int(d.get("detector",0)),0,DET_COST.size())
	if int(d.get("rv",1))<2:
		# 옛 저장: 같은 효과가 되도록 단계 번호만 옮긴다.
		speed=SPEED_FROM_OLD[clampi(int(d.get("speed",0)),0,SPEED_FROM_OLD.size()-1)]
		precision=maxi(0,2*clampi(int(d.get("precision",0)),0,3)-1)
	escrow=clampf(float(d.get("escrow",0)),0,1);progress=maxf(0,float(d.get("progress",0)))
	if not is_finite(escrow): escrow=0
	if not is_finite(progress): progress=0
	job=d.get("job",{}).duplicate(true) if d.get("job",{}) is Dictionary else {}
	if not job.is_empty() and not valid_fish(job): job={};progress=0
	if not job.is_empty(): escrow=0
	fish=[]
	for f in d.get("fish",[]):
		if valid_fish(f): fish.append(f.duplicate(true))
	if not owned: enabled=false
func make_fish(m) -> Dictionary:
	var unlocked:=0
	for slot in ["float","hook","line"]:
		if m.region_shop.has_active(m,slot,m.active_region): unlocked+=1
		else: break
	var tier:=(precision+1)/2
	var boost: bool=precision>0 and precision%2==0
	var top:=mini(tier,unlocked)
	var base: Array=m.STAR_P if m.active_region==0 else m.OTHER_REGION_STAR_P
	var weights: Array=[]
	var ratio: float=maxf(.7,m.pond_stock/m.pond_max())
	for i in 5: weights.append(float(base[i])*pow(.04+.96*ratio,i)*(1.0+BOOST if boost and i>0 else 1.0) if i<=top else 0.0)
	var star: int=m.pick(weights)
	var grades: Array=(m.GRADE_P if m.active_region==0 else m.OTHER_REGION_GRADE_P).duplicate()
	for g in range(tier+1,5): grades[0]+=grades[g];grades[g]=0.0
	if boost:
		for g in range(1,tier+1):
			var extra: float=float(grades[g])*BOOST;grades[g]+=extra;grades[0]-=extra
	var grade: int=m.pick(grades)
	var list: Array=m.CATALOG.by_star(m.active_region,star)
	var sp: int=list[randi()%list.size()]
	var star0:=star
	if m.erosion.here(m)>0: var got: Dictionary=m.erosion.cast(m,star);sp=got.sp;star=got.star;star0=got.star0
	# Robot average-sized fish; preserve normal per-species valuation without forge bonus.
	var lf: float=DET_LF[detector]
	var price: int=roundi(m.fish_price(sp,star,grade,lf)/(1.0+.05*m.forge_lv))
	return {"sp":sp,"star":star,"grade":grade,"len":float(m.FISH_LEN[sp])*lf,"w":float(m.W_BASE[star0])*float(m.W_GRADE[grade])*lf*lf,"price":price,"shoulder":false,"robot":true}.merged({"star0":star0} if star0!=star else {})
func checkpoint(m,before: Dictionary,stock_before: float) -> bool:
	if m._save_game(): since_save=0;return true
	restore(before);m.pond_stock=stock_before;enabled=false
	notice="저장 실패 · 작동을 멈췄어요"
	return false
func update(m,dt: float) -> void:
	visual_time+=dt
	flash=maxf(0,flash-dt)
	if not owned or not enabled or fish.size()>=CAPS[capacity] or m.erosion.deep(m) or m.rooms.trial: return
	var before:=serialize();var stock_before: float=m.pond_stock
	since_save+=dt
	if job.is_empty():
		var take: float=minf(m.pond_stock,1.0-escrow)
		m.pond_stock-=take;escrow+=take
		if escrow<1.0-0.000001:
			if since_save>=15: checkpoint(m,before,stock_before)
			return
		escrow=0;progress=0;job=make_fish(m)
		if not checkpoint(m,before,stock_before): return
		before=serialize();stock_before=m.pond_stock
	progress+=dt
	if progress>=3600.0/RATES[speed]:
		var n: int=PetEffects.amp_count(m.pet_hut,randf()) if int(job.get("star",0))<4 else 1
		for k in mini(n,CAPS[capacity]-fish.size()): fish.append(job.duplicate(true))
		got=job;got_n=n;job={};progress=0;flash=GOT
		checkpoint(m,before,stock_before)
	elif since_save>=15: checkpoint(m,before,stock_before)
func prec_label(m,p: int) -> String:
	var tier:=(p+1)/2
	return "★%d %s%s"%[tier+1,m.GRADE_N[tier],"+" if p>0 and p%2==0 else ""]
func can_level(m,level: int) -> bool:
	return level in m.progression.available_regions and m.progression.licensed(level)
func transact(m,action: String) -> bool:
	var old:=serialize();var gold: int=m.gold;var bag: Array=m.bag.duplicate(true)
	var dex: Dictionary=m.DEX.duplicate(true);var counts: Dictionary=m.catch_counts.duplicate(true)
	match action:
		"buy":
			if owned or m.gold<1000: return false
			m.gold-=1000;owned=true;enabled=true
		"speed":
			if not owned or speed>=COSTS.size() or not can_level(m,GATES[speed+1]) or m.gold<COSTS[speed]: return false
			m.gold-=COSTS[speed];speed+=1
		"capacity":
			if not owned or capacity>=CAP_COST.size() or not can_level(m,CAP_GATES[capacity]) or m.gold<CAP_COST[capacity]: return false
			m.gold-=CAP_COST[capacity];capacity+=1
		"precision":
			if not owned or precision>=PREC_COST.size() or not can_level(m,PREC_GATES[precision]) or m.gold<PREC_COST[precision]: return false
			m.gold-=PREC_COST[precision];precision+=1
		"detector":
			if not owned or detector>=DET_COST.size() or not can_level(m,DET_GATES[detector]) or m.gold<DET_COST[detector]: return false
			m.gold-=DET_COST[detector];detector+=1
		"toggle":
			if not owned: return false
			enabled=not enabled
		"collect":
			var left: Array=[];var count:=0
			for f in fish:
				if m.bag_weight()+float(f.w)<=m.bag_cap()+0.00001:
					m.bag.append(f.duplicate(true));count+=1
					var key: String=m.fish_key(int(f.sp))
					var seen: Array=m.DEX.get(key,[])
					if int(f.grade) not in seen: seen.append(int(f.grade))
					m.DEX[key]=seen
					var caught: Array=m.catch_counts.get(key,[0,0,0,0,0])
					caught[int(f.grade)]+=1;m.catch_counts[key]=caught
				else: left.append(f)
			fish=left
			notice="%d마리 받았어요"%count if count>0 else "가방 공간이 부족해요"
		_ : return false
	if m._save_game(): return true
	restore(old);m.gold=gold;m.bag=bag;m.DEX=dex;m.catch_counts=counts;notice="저장 실패 · 다시 시도해 주세요";return false
func action(m,a: String) -> bool:
	if not a.begins_with("robot:"): return false
	var key:=a.get_slice(":",1)
	if key.begins_with("tab_"): shop_tab=clampi(int(key.trim_prefix("tab_")),0,3)
	else: transact(m,key)
	return true
func row(m,r: Rect2,label: String,key: String) -> void:
	m._ui_style_box(m.sb_btn,r);m._text(label,r.get_center()+Vector2(0,4),10,Color("493421"),true,r.size.x-12)
	rects[key]=r
func motion_frame(state: int) -> int:
	if state==0: return int(visual_time/0.19)%9
	if state==1: return int(visual_time/0.14)%9
	return clampi(int((GOT-flash)/0.18),0,8)
func draw_robot(m,r: Rect2,state: int=0) -> void:
	m._ui_texture_rect_region(ART,r,Rect2(motion_frame(state)*160,state*80,160,80))
func draw_shop(m,r: Rect2,y: float) -> void:
	rects={};visual_bounds={}
	var skin=preload("res://addons/reservoir/shop_restyle.gd")
	var x:=r.position.x+14
	var w:=r.size.x-28
	var available:=r.end.y-y-12
	var tight:=available<300.0
	var hero_h:=clampf(available-((229 if tight else 263) if owned else 160)-8,26,96)
	var hero:=Rect2(x,y,w,hero_h)
	if owned: draw_now(m,hero)
	else:
		# Reuse the approved lake artwork. Crop to the panel aspect, never tile/stretch.
		var source_w:=540.0
		var source_h:=source_w*hero.size.y/hero.size.x
		m._ui_texture_rect_region(WATER_BACKDROP,hero,Rect2(395,650-source_h*.45,source_w,source_h));m._ui_rect(hero,Color("2e1a0f"),false,1.0)
		var rs:=minf(hero_h*.82,56.0)
		draw_robot(m,Rect2(hero.get_center().x-rs,y+(hero_h-rs)/2,rs*2,rs),0)
	var full: bool=owned and fish.size()>=CAPS[capacity]
	visual_bounds.hero=hero
	y+=hero_h+5
	if not owned:
		m._text("접속 중 자동 포획",Vector2(x+w/2,y+20),12,Color("493421"),true)
		m._text("시간당 %d마리 · 보관 %d마리"%[RATES[0],CAPS[0]],Vector2(x+w/2,y+42),10,Color("68533d"),true,w)
		m._text("강화로 속도·보관·포획 등급 성장",Vector2(x+w/2,y+64),9,Color("68533d"),true,w)
		var buy:=Rect2(x,y+82,w,34)
		skin.draw_art(m,"button" if m.gold>=1000 else "card",buy)
		m._ui_texture_rect(m.icons.scale,Rect2(x+10,buy.position.y+8,16,18))
		m._text("1,000",Vector2(x+31,buy.position.y+21),11,Color("fff0d1") if m.gold>=1000 else Color("a34a40"))
		m._text("로봇 구매" if m.gold>=1000 else "비늘 부족",Vector2(x+w-48,buy.position.y+21),11,Color("fff0d1") if m.gold>=1000 else Color("6e5c49"),true,83)
		rects.buy=buy
	else:
		var names: Array=["속도","보관","정밀","탐지기"]
		var values: Array=["%d마리/h"%RATES[speed],"%d마리"%CAPS[capacity],prec_label(m,precision),"×%.2f"%DET_LF[detector]]
		# 핵심 성능 현황: 시간당 포획량 / 보관 진행
		var sh:=34.0 if tight else 40.0
		var sr:=Rect2(x,y,w,sh)
		skin.frame(m,sr,Color("fff0d1"),false,false)
		m._text("시간당 포획",Vector2(x+10,y+(11 if tight else 13)),8,Color("68533d"))
		m._text(str(RATES[speed]),Vector2(x+10,y+sh-8),16,Color("08646b"))
		m._text("마리/h",Vector2(x+14+m._text_w(str(RATES[speed]),16),y+sh-8),8,Color("68533d"))
		m._ui_rect(Rect2(x+w*.5,y+6,1,sh-12),Color("c6b59b"))
		m._text("보관",Vector2(x+w*.5+10,y+(11 if tight else 13)),8,Color("68533d"))
		var stock_ink:=Color("d9822b") if full else Color("493421")
		m._text("%d / %d"%[fish.size(),CAPS[capacity]],Vector2(x+w*.5+10,y+sh-12),13,stock_ink)
		var bar:=Rect2(x+w*.5+10,y+sh-8,w*.5-22,4)
		m._ui_rect(bar,Color("c6b59b"))
		m._ui_rect(Rect2(bar.position,Vector2(floorf(bar.size.x*clampf(float(fish.size())/CAPS[capacity],0,1)),4)),Color("e0902f") if full else Color("2fb7a8"))
		y+=sh+5
		for i in 4:
			var th:=58.0 if tight else 68.0
			var tr:=Rect2(roundf(x+i*(w+3)/4),y,floorf((w-9)/4),th)
			if i==shop_tab:
				skin.frame(m,tr,Color("07515b"),false,true)
				m._ui_rect(tr.grow(-1),Color("e7b950"),false,2.0)
			else: skin.frame(m,tr,Color("fff0d1"),false,false)
			var icon_box:=Rect2(tr.position+Vector2((tr.size.x-34)/2,4 if tight else 6),Vector2(34,26 if tight else 30))
			visual_bounds["tab_icon_%d"%i]=icon_art.draw(m,["speed","storage","precision","detector"][i],icon_box)
			visual_bounds["tab_%d"%i]=tr
			var ink:=Color("fff0d1") if i==shop_tab else Color("493421")
			m._text(names[i],tr.position+Vector2(tr.size.x/2,th-18),10,ink,true,tr.size.x-6)
			m._text(values[i],tr.position+Vector2(tr.size.x/2,th-7),8,ink,true,tr.size.x-6)
			rects["tab_%d"%i]=tr
		y+=(58.0 if tight else 68.0)+5
		var detail:=Rect2(x,y,w,102 if tight else 112)
		skin.frame(m,detail,Color("fff0d1"),false,false)
		m._text(["포획 속도 강화","보관 공간 강화","정밀 장치 강화","대물 탐지기 강화"][shop_tab],Vector2(x+w/2,y+16),11,Color("493421"),true,w-12)
		var maxed: bool=[speed>=COSTS.size(),capacity>=CAP_COST.size(),precision>=PREC_COST.size(),detector>=DET_COST.size()][shop_tab]
		var cost: int=0
		var gate:=0
		var allowed:=true
		var after: String="최대 단계"
		var gain: String=""
		var tier_now:=(precision+1)/2
		var tier_next:=(precision+2)/2
		if not maxed:
			match shop_tab:
				0: cost=COSTS[speed];gate=GATES[speed+1];allowed=can_level(m,gate);after="%d마리/h"%RATES[speed+1];gain="+%d마리/h"%(RATES[speed+1]-RATES[speed])
				1: cost=CAP_COST[capacity];gate=CAP_GATES[capacity];allowed=can_level(m,gate);after="%d마리"%CAPS[capacity+1];gain="+%d마리 더 보관"%(CAPS[capacity+1]-CAPS[capacity])
				2: cost=PREC_COST[precision];gate=PREC_GATES[precision];allowed=can_level(m,gate);after=prec_label(m,precision+1)
				3: cost=DET_COST[detector];gate=DET_GATES[detector];allowed=can_level(m,gate);after="크기 ×%.2f"%DET_LF[detector+1];gain="대물 크기 +%d%%"%roundi((DET_LF[detector+1]/DET_LF[detector]-1.0)*100.0)
		var cur_ink:=Color("493421")
		var next_ink:=Color("267c78")
		m._text("현재",Vector2(x+w*.25,y+31),8,Color("866449"),true)
		m._text("강화 후",Vector2(x+w*.75,y+31),8,Color("338a85"),true)
		if shop_tab==2:
			m._text(values[2],Vector2(x+w*.25,y+46),11,m.GRADE_C[tier_now],true,w*.43,true)
			if not maxed: m._text(after,Vector2(x+w*.75,y+46),11,m.GRADE_C[tier_next],true,w*.43,true)
			else: m._text(after,Vector2(x+w*.75,y+46),11,next_ink,true,w*.43)
		else:
			m._text(values[shop_tab],Vector2(x+w*.25,y+46),11,cur_ink,true,w*.43)
			m._text(after,Vector2(x+w*.75,y+46),11,next_ink,true,w*.43)
		m._text("→",Vector2(x+w*.5,y+45),11,Color("987145"),true)
		if gain!="": m._text(gain,Vector2(x+w*.75,y+58),8,Color("1f7a43"),true,w*.46)
		var lo:=-4.0 if tight else 0.0
		m._ui_texture_rect(LICENSE,Rect2(x+8,y+54+lo,24,18))
		var requirement: String="최대 단계입니다" if maxed else ("현재 강화 가능" if allowed else "라이선스 %d 필요"%gate)
		m._text(requirement,Vector2(x+38,y+67+lo),9,Color("68533d") if allowed else Color("a04d3e"),false,w-45)
		var afford: bool=m.gold>=cost
		var ready: bool=not maxed and allowed and afford
		var pay:=Rect2(x+7,y+77+(-10 if tight else 0),w-14,28 if tight else 30)
		skin.draw_art(m,"button" if ready else "card",pay)
		if not maxed:
			m._ui_texture_rect(m.icons.scale,Rect2(pay.position+Vector2(8,6),Vector2(14,17)))
			m._text(str(cost),pay.position+Vector2(27,20),11,Color("fff0d1") if ready else (Color("a34a40") if not afford else Color("6e5c49")),false,w*.45)
		var caption: String="강화 완료" if maxed else ("강화" if ready else ("잠김" if not allowed else "비늘 부족 %d"%(cost-m.gold)))
		m._text(caption,Vector2(pay.end.x-(52 if not maxed else pay.size.x/2),pay.position.y+20),11,Color("fff0d1") if ready else Color("6e5c49"),true,96)
		if ready: rects[["speed","capacity","precision","detector"][shop_tab]]=pay
		visual_bounds.detail=detail
		y+=(107 if tight else 117)
		var storage:=Rect2(x,y,w,28 if tight else 32)
		skin.frame(m,storage,Color("ffe2b0") if full else Color("fff0d1"),false,false)
		icon_art.draw(m,"full" if fish.size()>0 else "storage",Rect2(x+6,y+(3 if tight else 5),28,22))
		m._text("보관함 %d/%d"%[fish.size(),CAPS[capacity]],Vector2(x+40,y+(18 if tight else 20)),10,Color("c0661a") if full else Color("493421"),false,w-104)
		var mr:=Rect2(x+w-56,y+(3 if tight else 4),50,22 if tight else 24)
		skin.draw_art(m,"button",mr)
		m._text("확인",mr.get_center()+Vector2(0,4),10,Color("fff0d1"),true,mr.size.x-6)
		rects["manage"]=mr
		visual_bounds.storage=storage
	for key in rects: m.V.rects.rows.append([rects[key],"robot:"+key])
## 지금 하는 일: error 침식으로 멈춤, off 꺼짐, full 보관함 가득, got 방금 잡음, wait 어장이 비어 기다림, work 잡는 중
func state(m) -> String:
	if m.erosion.deep(m): return "error"
	if not enabled: return "off"
	if flash>0 and not got.is_empty(): return "got"
	if fish.size()>=CAPS[capacity]: return "full"
	return "wait" if job.is_empty() else "work"
func clock_text(sec: float) -> String: return "%d:%02d"%[int(ceilf(sec))/60,int(ceilf(sec))%60]
func left_sec(m) -> float:
	return maxf(0.0,3600.0/RATES[speed]-progress) if not job.is_empty() else (1.0-escrow)*3600.0/maxf(1.0,m.pond_recovery())
## 한눈에 읽는 글: [무엇을 하는지, 덧붙이는 말, 글자색]
func words(m) -> Array:
	match state(m):
		"error": return [m.erosion.WORDS.halt+"으로 인한 가동 불가","다른 구역에선 움직여요",Color("b3322a")]
		"off": return ["쉬는 중","켜면 물고기를 잡아요",Color("68533d")]
		"full": return ["보관함이 가득 찼어요","모두 받으면 다시 잡아요",Color("b4501c")]
		"got": return ["%s 잡았어요!"%m.FISH_NAME[int(got.sp)],"%s비늘짜리"%money(int(got.price))+(" ×%d"%got_n if got_n>1 else ""),Color("1f7a43")]
		"wait": return ["어장이 비어 기다려요","%s 뒤 다시 잡아요"%clock_text(left_sec(m)),Color("68533d")]
	return ["%s 잡는 중"%m.FISH_NAME[int(job.sp)],"%s 남음"%clock_text(left_sec(m)),Color("07515b")]
func surface_layout(m) -> Dictionary:
	var water: float=m.WATER+m.oy
	var t:=visual_time*TAU/3.2
	var bob:=sin(t)*1.5
	var follow:=sin(t-0.12)*1.5
	var center:=Vector2(237,water-2+bob)
	var say:=short(m);var w:=30.0
	for i in 2: w=maxf(w,m._text_w(say[i],[9,8][i]))
	if state(m)=="work": w=maxf(w,m._text_w(say[1],8)+27.0)      # 막대가 들어갈 자리
	w=minf(BUBBLE,ceilf(w)+(37.0 if not say[2].is_empty() else 13.0))
	return {"robot":Rect2(center-Vector2(27,17),Vector2(54,27)),"bubble":Rect2(267.0-w,water-55+follow,w,31),"water":water}
const BUBBLE := 122.0
## 낚시 화면의 말풍선: [물고기 이름이나 상태, 덧붙이는 말, 그릴 물고기]
func short(m) -> Array:
	match state(m):
		"error": return [m.erosion.WORDS.halt+"으로 인한","가동 불가",{}]
		"off": return ["로봇 쉬는 중","눌러서 켜기",{}]
		"full": return ["보관함 가득!","눌러서 받기",{}]
		"got": return [m.FISH_NAME[m.CATALOG.base(int(got.sp))],"잡았다!"+(" ×%d"%got_n if got_n>1 else ""),got]
		"wait": return ["어장이 비었어요",clock_text(left_sec(m))+" 기다림",{}]
	return [m.FISH_NAME[m.CATALOG.base(int(job.sp))],clock_text(left_sec(m)),job]
func draw_bubble(m,r: Rect2,tail: float) -> void:
	# 계단 모서리와 짧은 꼬리. 꼬리는 로봇 바로 위에 온다
	m._ui_rect(r,Color("593720"))
	m._ui_rect(r.grow(-1),Color("dfa654"))
	m._ui_rect(r.grow(-2),Color("fff1ce"))
	m._ui_rect(Rect2(tail-3,r.end.y,6,2),Color("593720"))
	m._ui_rect(Rect2(tail-2,r.end.y-1,4,2),Color("fff1ce"))
	m._ui_rect(Rect2(tail-1,r.end.y+1,2,1),Color("593720"))
func bar(m,r: Rect2,u: float,ink: Color) -> void:
	m._ui_rect(r,Color("593720"));m._ui_rect(r.grow(-1),Color("cbb78f"))
	m._ui_rect(Rect2(r.position+Vector2.ONE,Vector2(roundf((r.size.x-2)*clampf(u,0,1)),r.size.y-2)),ink)
static func money(n: int) -> String: return preload("res://addons/reservoir/market_ui.gd").num(n)
func done_part() -> float: return progress*RATES[speed]/3600.0
## 침식된 로봇: 꺼진 몸이 가로줄로 어긋나고 자홍·청록 잔상이 튄다
func draw_broken(m,r: Rect2) -> void:
	if m.abyss.at(m):      # 수압: 납작하게 눌린 채 불이 꺼져 있다
		var press:=roundf(r.size.y*.14);m._ui_texture_rect_region(ART,Rect2(r.position.x-3,r.position.y+press,r.size.x+6,r.size.y-press),Rect2(0,0,160,80),Color(.38,.46,.62));return
	if m.epoch.at(m):      # 시간 멈춤: 일하던 모습 그대로 굳어 있다
		m._ui_texture_rect_region(ART,r,Rect2(0,0,160,80),Color(.58,.74,.92));return
	var beat:=int(visual_time*7.0);var n:=8;var tall:=r.size.y/n
	for i in n:
		var push:=0.0
		if absf(sin(beat*12.9+i*78.2))>.82: push=roundf(sin(beat*3.7+i*5.1)*6.0)
		var part:=Rect2(r.position+Vector2(push,i*tall),Vector2(r.size.x,tall));var from:=Rect2(0,i*10,160,10)
		if push!=0.0:
			for q in [[-3.0,Color(1.0,.25,.6,.7)],[3.0,Color(.16,.94,1.0,.7)]]: m._ui_texture_rect_region(ART,Rect2(part.position+Vector2(q[0],0),part.size),from,q[1])
		m._ui_texture_rect_region(ART,part,from,Color(.62,.66,.72))
## 물속: 로봇이 내린 줄과 거기 걸린 물고기. 다 잡아 갈수록 로봇 쪽으로 올라온다
func draw_haul(m,robot: Rect2,water: float) -> void:
	var x:=237.0;var top:=robot.end.y-2.0
	if state(m)=="got":
		var u:=clampf((GOT-flash)/.55,0,1)
		if u>=1.0: return
		var at:=Vector2(x-26.0*sin(PI*u),lerpf(water+10,robot.position.y+8,u)-20.0*sin(PI*u));var k:=1.0-.45*u
		m._ui_fish(int(got.sp),Rect2(at-Vector2(17,11)*k,Vector2(34,22)*k))
		for i in 5: m._ui_rect(Rect2((Vector2(x+(i-2)*(4.0+22.0*u),water-26.0*sin(PI*minf(1.0,u*1.2))*(1.0-.2*absf(i-2)))).round(),Vector2(2,2)),Color(.85,.96,1.0,1.0-u))
		return
	if state(m)!="work": return
	var u:=done_part();var y:=lerpf(water+74,water+36,u*u*(3.0-2.0*u))+sin(visual_time*2.1)*1.5;var sway:=sin(visual_time*3.4)*2.0
	m._ui_line(Vector2(x,top),Vector2(x+roundf(sway*.4),y-9),Color("e8f6ff",.75),1)
	m._ui_fish(int(job.sp),Rect2(Vector2(x-15+roundf(sway),y-10),Vector2(30,20)))
	for i in 3:
		var b:=fposmod(visual_time*.6+i*.37,1.0);m._ui_rect(Rect2(Vector2(x-9+i*8+sin(b*9.0+i)*2.0,y-8-b*20.0).round(),Vector2(2,2)),Color(.8,.96,1.0,.7*(1.0-b)))
func draw_surface(m) -> void:
	button=Rect2()
	if not owned or m.scene!="fish" or m.market_open or m.settings_open or m.menu_open or m.S.has("t") and m.catch_show.covers(m): return
	var first_command:int=m.ui_commands.size()
	var first_text:int=m.text_items.size()
	var layout:=surface_layout(m)
	var robot: Rect2=layout.robot
	var bubble: Rect2=layout.bubble
	var water: float=layout.water
	bubble.position=bubble.position.round()
	button=robot.merge(bubble).grow(3)
	var st: String=state(m);var busy: bool=m.S.phase in ["hook","pre","fight","catch"]
	if not busy: draw_haul(m,robot,water)
	if st=="error": draw_broken(m,robot)
	else: draw_robot(m,robot,{"got":2,"work":1}.get(st,0))
	# Ripples belong to the fixed scene waterline, never to the bobbing sprite.
	m._ui_line(Vector2(215,water),Vector2(223,water),Color(.45,.8,.94,.65),1)
	m._ui_line(Vector2(251,water+1),Vector2(260,water+1),Color(.45,.8,.94,.55),1)
	draw_bubble(m,bubble,237.0)
	var say:=short(m);var x:=bubble.position.x+6;var y:=bubble.position.y;var ink: Color=words(m)[2]
	if not say[2].is_empty():
		m._ui_fish(int(say[2].sp),Rect2(x-1,y+5,24,20));x+=26
	var room:=bubble.end.x-x-4
	m._text(say[0],Vector2(x,y+13),9,Color("382619"),false,room)
	if st=="work":
		var w: float=m._text_w(say[1],8);bar(m,Rect2(x,y+18,maxf(14,room-w-5),6),done_part(),Color("2fb7a8"));m._text(say[1],Vector2(bubble.end.x-6-w,y+25),8,ink)
	else: m._text(say[1],Vector2(x,y+25),8,ink,false,room)
	# 로봇 아래 보관함 표시
	var n:="%d/%d"%[fish.size(),CAPS[capacity]];var nw: float=m._text_w(n,8)+8.0;var tag:=Rect2(roundf(237-nw/2),water+11,nw,12)
	m._ui_rect(tag,Color("593720"));m._ui_rect(tag.grow(-1),Color("b4501c") if st=="full" else Color("24505a"));m._text(n,Vector2(237,water+20),8,Color("fff1ce"),true)
	if busy:
		m._fade_ui(first_command,first_text,0.28)
		for i in range(first_command,m.ui_commands.size()):
			if m.ui_commands[i][0]=="line":m.ui_commands[i][3].a*=0.28
			elif m.ui_commands[i][0]=="polygon":
				for k in m.ui_commands[i][2].size():m.ui_commands[i][2][k].a*=0.28
		button=Rect2()
## 지금 하는 일을 보여 주는 칸(로봇 창과 대장간이 같이 쓴다)
func draw_now(m,r: Rect2) -> void:
	var source:=Vector2(540.0,540.0*r.size.y/r.size.x)
	m._ui_texture_rect_region(WATER_BACKDROP,r,Rect2(Vector2(395,650-source.y*.45),source));m._ui_rect(r,Color("2e1a0f"),false,1.0)
	var st: String=state(m);var rs:=minf(r.size.y*.62,30.0);var say:=words(m)
	var spot:=Rect2(r.position+Vector2(4,(r.size.y-rs)*.5),Vector2(rs*2,rs))
	if st=="error": draw_broken(m,spot)
	else: draw_robot(m,spot,{"got":2,"work":1}.get(st,0))
	var x:=r.position.x+rs*2+10;var card:=Rect2(x,r.position.y+4,r.end.x-x-4,r.size.y-8);m._ui_rect(card,Color(.05,.13,.18,.82))
	var f: Dictionary=got if st=="got" else job if st=="work" else {}
	var tx:=card.position.x+6;var mid:=card.get_center().y
	if not f.is_empty() and card.size.y>=30:
		m._ui_fish(int(f.sp),Rect2(tx-2,mid-13,34,26));tx+=36
	var room:=card.end.x-tx-4
	if card.size.y<30: m._text(say[0],Vector2(tx,mid+4),10,Color("fff1ce"),false,room);return
	var tall: bool=card.size.y>=44 and not f.is_empty()
	m._text(say[0],Vector2(tx,mid-(11 if tall else 3)),10,Color("ff8a7a") if st=="error" else Color("ffb55a") if st=="full" else Color("fff1ce"),false,room)
	if tall: m._text("★%d %s"%[int(f.star)+1,m.GRADE_N[int(f.grade)]],Vector2(tx,mid+3),9,m.GRADE_C[int(f.grade)],false,room)
	var by:=mid+(15 if tall else 11)
	if st=="work":
		var w: float=m._text_w(say[1],8);bar(m,Rect2(tx,by-7,maxf(14,room-w-5),7),done_part(),Color("2fb7a8"));m._text(say[1],Vector2(card.end.x-5-w,by),8,Color("bfe9e2"))
	else: m._text(say[1],Vector2(tx,by),8,Color("bfe9e2"),false,room)
func draw_panel(m,h: float) -> void:
	if not opened: return
	rects={};var panel_h:float=minf(430,h-130)
	var r:=Rect2(16,maxf(66,(h-panel_h)/2),238,panel_h)
	# Text is rendered after all UI surfaces: discard occluded lower-layer labels.
	var behind:Array=[]
	for item in m.text_items:
		if item[1].y>=r.position.y-4 and item[1].y<=r.end.y+16:continue
		var dimmed:Array=item.duplicate();var c:Color=dimmed[6];c.a*=0.35;dimmed[6]=c;behind.append(dimmed)
	m.text_items=behind;m.V.stage.wear(m)
	m._ui_rect(Rect2(0,0,270,h),Color(0,0,0,.65));m._ui_style_box(m.sb_panel,r)
	m._text("포획 로봇",r.position+Vector2(119,24),14,Color("493421"),true)
	draw_now(m,Rect2(r.position+Vector2(14,31),Vector2(210,56)))
	row(m,Rect2(r.position+Vector2(15,93),Vector2(98,28)),"끄기" if enabled else "켜기","toggle")
	row(m,Rect2(r.position+Vector2(125,93),Vector2(98,28)),"모두 받기","collect")
	var sum:=0
	for f in fish: sum+=int(f.price)
	var full: bool=fish.size()>=CAPS[capacity]
	m._text("보관함 %d/%d"%[fish.size(),CAPS[capacity]],r.position+Vector2(17,137),10,Color("b4501c") if full else Color("493421"))
	var worth: String="모두 %s비늘"%money(sum);m._text(worth,r.position+Vector2(223-m._text_w(worth,9),137),9,Color("68533d"))
	bar(m,Rect2(r.position+Vector2(15,141),Vector2(208,6)),float(fish.size())/CAPS[capacity],Color("e0902f") if full else Color("2fb7a8"))
	list_view=Rect2(r.position+Vector2(14,151),Vector2(210,r.size.y-214))
	var rows:int=maxi(1,floori(list_view.size.y/34.0))
	list_max=maxf(0,(fish.size()-rows)*34.0);list_scroll=clampf(list_scroll,0,list_max)
	m._ui_rect(list_view,Color("e0e8d5"))
	var first:int=floori(list_scroll/34.0)
	if fish.is_empty(): m._text("아직 보관한 물고기가 없어요",list_view.get_center()+Vector2(0,3),9,Color("493421"),true,196)
	for i in rows:
		var index:int=fish.size()-1-first-i      # 방금 잡은 것이 맨 위
		if index<0:break
		var f:Dictionary=fish[index]
		var rr:=Rect2(list_view.position+Vector2(2,i*34),Vector2(204,32))
		if i%2==1:m._ui_rect(rr,Color("d3dfc8"))
		m._ui_fish(int(f.sp),Rect2(rr.position+Vector2(3,3),Vector2(32,26)))
		var cost: String=money(int(f.price));var cw: float=m._text_w(cost,9)
		m._text(m.FISH_NAME[int(f.sp)],rr.position+Vector2(39,13),9,Color("382619"),false,150-cw)
		m._text("★%d %s"%[int(f.star)+1,m.GRADE_N[int(f.grade)]],rr.position+Vector2(39,27),8,Color("4e6558") if int(f.grade)==0 else Color([0,"1f62b4","7a35c4","a8650a","9a3a2a"][int(f.grade)]),false,100)
		m._text(cost,rr.position+Vector2(197-cw,20),9,Color("7a5a1e"))
	if list_max>0:
		var thumb:float=maxf(12,list_view.size.y*rows/maxi(1,fish.size()))
		m._ui_rect(Rect2(list_view.end.x-3,list_view.position.y+list_scroll/list_max*(list_view.size.y-thumb),2,thumb),Color("397d78"))
	m._text(notice if notice!="" else "시간당 %d마리 · 가득 차면 멈춰요"%RATES[speed],Vector2(135,r.end.y-49),8,Color("68533d"),true,210)
	row(m,Rect2(r.position+Vector2(15,r.size.y-42),Vector2(208,28)),"닫기","close")
	m.V.stage.bare(m,"robot")

func input_event(m,e:InputEvent) -> bool:
	if (e is InputEventMouseButton or e is InputEventMouseMotion) and e.device==-1 and Time.get_ticks_msec()-last_touch<500:return true
	if not opened: return false
	if e is InputEventMouseButton:
		if e.device==-1 and Time.get_ticks_msec()-last_touch<500:return true
		var pos:Vector2=e.position-Vector2(m.ox,0)
		if e.pressed and list_view.has_point(pos) and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			list_scroll=clampf(list_scroll+(34 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -34),0,list_max);return true
		if e.button_index==MOUSE_BUTTON_LEFT and e.pressed:press(m,pos)
		return true
	if e is InputEventScreenTouch:
		last_touch=Time.get_ticks_msec()
		if e.pressed:pointer=e.index;drag_start=e.position;dragging=false
		elif pointer==e.index:
			pointer=-1
			if not dragging and not e.canceled:press(m,e.position-Vector2(m.ox,0))
		return true
	if e is InputEventScreenDrag and pointer==e.index:
		last_touch=Time.get_ticks_msec();dragging=dragging or e.position.distance_to(drag_start)>5
		if dragging and list_view.has_point(drag_start-Vector2(m.ox,0)):list_scroll=clampf(list_scroll-e.relative.y,0,list_max)
		return true
	return true

func press(m,pos: Vector2) -> bool:
	if opened:
		for key in rects:
			if rects[key].has_point(pos):
				if key=="close": opened=false
				else: transact(m,key)
				return true
		return true
	if m.scene=="fish" and not button.size.is_zero_approx() and button.has_point(pos) and not m.market_open and not m.settings_open and m.S.phase not in ["fight","hook","catch"]:
		opened=true;m.holding=false;return true
	return false
