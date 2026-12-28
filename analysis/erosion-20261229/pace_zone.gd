extends SceneTree
# args: seed out days read_dt mode(0 똑똑/1 정석) budget_share buy_pouch(0/1) exped(0/1)
class Q extends "res://addons/reservoir/quests.gd":
	var day:=1
	func today()->String:return "d%d"%day
	func _week_index()->int:return int((day-1)/7)
	func _anchor()->int:return 1
class Sim extends "res://main.gd":
	var owner_wins:=0
	var skill_gold:=0
	var rec_mul:=1.0
	var forced:="-"
	func twist_quick()->void:
		if not tw or twist.plan=="":return
		if not S.has("lastF"):S.lastF={"p":Vector2(150,WATER+80),"scale":1.0,"body_length":40.0,"face":-1.0}
		var k:String=twist.plan;twist_n[k]=int(twist_n.get(k,0))+1;twist._start(self,k);twist.t=99.0;twist._beats(self,-1.0);twist._finish(self)
	var fp:=[1.0,1.0,1.0,1.0,1.0,1.0]
	var aq:=1.0
	var recl:=[]
	func pond_recovery()->float:return float(recl[clampi(pond_regen_lv,0,12)]) if not recl.is_empty() else super()*rec_mul
	var ow:=[1.0,1.0,1.0,1.0,1.0,1.0]
	var zn:=0;var steps:=[];var zstep:=0;const BYS=[[0,1,2,3,4,5,6,7],[8,9,10,11,12,13],[14,15,16],[17,18],[19]];const STEP=[0,1,2,8,14,3,4,9,10,15,5,6,11,12,16,7,13,17,18];var ZD:={};var zcells:=0;const ZM=[[],[2.1, 1.9286, 1.8333, 1.8, 2.0, 2.0, 1.8, 1.7727, 1.6, 1.5625, 1.5179, 1.4444, 1.5625, 1.4844, 1.3455, 1.3, 1.2667, 1.1667, 1.12, 1.5],[3.2, 2.9286, 2.7778, 2.65, 3.0833, 3.0833, 2.65, 2.5909, 2.2, 2.0833, 2.0, 1.875, 2.0833, 1.9375, 1.6636, 1.5846, 1.52, 1.3333, 1.2533, 2.0]]
	func start_wait()->void:
		super()
		if zn>0 and int(S.sp)/20==2:
			if not steps.is_empty():
				var o:=[]
				while o.is_empty():
					for q in BYS[int(S.star)]:
						if STEP.find(q)>=0 and STEP.find(q)<5*(zstep+1)-int(zstep==3):o.append(q)
					if o.is_empty():S.star=int(S.star)-1
				S.sp=40+int(o.pick_random())
			S.star0=S.star;S.star=maxi(int(S.star),zn)
	func fish_price(sp:int,st:int,grade:int,lf:float)->int:return int(round(super(sp,st,grade,lf)*(ZM[zn][sp%20] if zn>0 and sp/20==2 else 1.0)*float(ow[int(sp/20)] if sp%20==19 else fp[int(sp/20)])))
	func aqua_rate()->float:return super()*aq
	var tw:=true
	var owner_tries:=0
	var pouch_fish:=0
	func _save_game()->bool:return true
	func play(_n:String,_v:=0.0,_p:=1.0)->void:pass
	func buzz(_p)->void:pass
	func first_lesson(k:String)->void:_seen(k)
	func show_toast(_t:String,_c:=Color.WHITE,_a:=false)->void:pass
	func fail(_t:String,_k:="")->void:
		S.lostAt=S.get("beh","");S.lostWhy=_k
		if S.get("owner",false):owner_tries+=1
		_settle_owner(false);S.phase="fail";pet_missed=true
	var twist_gold:=0
	var twist_n:={}
	func twist_now()->void:      # 연출은 건너뛰고 결과만
		if not tw or twist.plan=="" or float(S.dist)<twist.due or float(S.dist)>80.0 or S.beh not in ["swim","rest"] or float(S.bt)<0.3:return
		if not S.has("lastF"):S.lastF={"p":Vector2(150,WATER+80),"scale":1.0,"body_length":40.0,"face":-1.0}
		var k:String=twist.plan;twist_n[k]=int(twist_n.get(k,0))+1;twist._start(self,k);twist.t=99.0;twist._beats(self,-1.0);twist._finish(self)
	var ext:=0.0
	func sky(at:float)->void:
		weather.spot=active_region;weather.sky=weather.sky_at(active_region,at);var e:float=weather.event_in(active_region,at);weather.event=e<=0.0 or at<ext or tool!=null and tool.stime<float(tool.P.get("bell",0))*60.0
		if weather.event and tool!=null and maxf(ext-at,75.0+e if e<=0.0 else 0.0)<=45.0 and tool.ad("event"):ext=at+maxf(ext-at,75.0+e if e<=0.0 else 0.0)+75.0
	var tool=null
	func start_catch()->void:
		if S.get("owner",false):owner_tries+=1;owner_wins+=1
		else:
			if int(S.star)<4 and int(S.grade)<4 and randf()<pet_fx("upgrade"):S.grade=int(S.grade)+1
		_settle_owner(true)
		var name:String=fish_key(int(S.sp));var counts:Array=catch_counts.get(name,[0,0,0,0,0]);counts[int(S.grade)]+=1;catch_counts[name]=counts
		var seen:Array=DEX.get(name,[])
		if not S.grade in seen:seen.append(S.grade)
		if zn>0 and int(S.sp)/20==2:
			var zk:="z%d:%d"%[zn,int(S.sp)%20];var za:Array=ZD.get(zk,[])
			if not S.grade in za:za.append(S.grade);zcells+=1
			ZD[zk]=za
		else:DEX[name]=seen
		S.weight=W_BASE[int(S.get("star0",S.star))]*pow(S.lf,3)*W_GRADE[S.grade]
		if expedition.data.on_capture(int(S.sp)):pouch_fish+=1
		var rk:String=forced if forced!="-" else moves.rank(self);forced="-";S.rk=rk;S.extras=[]
		if weather.live:
			var g0:int=gold;var p0:int=pearl;twist.settle(self)
			if S.get("guest",false):pearl+=2
			if weather.scale_bonus()>0.0 and not S.get("owner",false):gold+=roundi(fish_price(int(S.sp),int(S.star),int(S.grade),float(S.lf))*weather.scale_bonus())
			twist_gold+=gold-g0
		if rk!="" and not S.get("owner",false):var b:int=roundi(fish_price(int(S.sp),int(S.star),int(S.grade),float(S.lf))*float(moves.RANKS[rk]));gold+=b;skill_gold+=b
		S.phase="caught"
var m;var D;var qs;var read_dt:=0.3;var elapsed:=0.0;var stime:=0.0;var day:=1;var bank:=0.0
var inc:={"fish":0,"aqua":0,"robot":0,"exp":0,"bundle":0};var out_g:={"fac":0,"pouch":0,"train":0,"awaken":0,"unlock":0}
var pearl_in:={"quest":0,"exp":0,"pet":0,"bundle":0};var pearl_out:={"awaken":0,"pet":0}
var xr:=[1.0,1.0,1.0,1.0,1.0,1.0];var xf:=[1.0,1.0,1.0,1.0,1.0,1.0];var region_inc:={};var own_inc:=0;var exp_rep:=0;var own_n:=0;var budget:=0.0;var share:=0.25;var buyp:=true;var exped:=true;var mode:=0
var targets:=[];var pipe;var busy:=-1.0;var run_res:={};var failed_sig:="";var cache:={};var region:=0;var done_marks:={};var fd
var lag:=0.0;var maxr:=4;var gapx:=1.0;var attempts:=0;var caught:=0;var bought_pouch:=0;var spent_forge:=0;var pets:={};var pulls:=0;var pity:=0;var pet_bank:=0.0;var exp_runs:=0;var exp_loss:=0;var exp_idle:=0.0
const PN=["d","c","b","a","s","ss","sss"]
var ad_n:={};var ferry_left:=0.0
func ad(k:String)->bool:
	if not P.get("ads",false):return false
	if P.has("own"):      # 게임에 적힌 횟수 대신 이 횟수로 재 본다
		if int(m.ads.used.get(k,0))>=int(P.own.get(k,0)) or m.ads.total()>=int(P.get("cap",99)):return false
	elif m.ads.left(k)<=0:return false
	if P.has("spots") and k not in P.spots or m.ads.total()>=int(P.get("cap",99)):return false
	if P.has("lim") and P.lim.has(k) and int(m.ads.used.get(k,0))>=int(P.lim[k]):return false
	m.ads.used[k]=int(m.ads.used.get(k,0))+1;lag+=8.0;ad_n[k]=int(ad_n.get(k,0))+1;return true
func new_day()->void:
	m.ads.used={};m.season.fish_n=0
	if day%7==1:m.season.week_n=0
	ferry_left=0.0
	for i in 2:
		if ad("ferry"):ferry_left+=600.0
	if ad("pull"):m.pearl+=10;pearl_out.pet-=10;pull()
	if ad("mine"):
		var h:=0.0
		for n in m.pet_hut.get("e",[]):h+=PetHutUI.RATE[gr(n)]*2.0
		m.pearl+=floori(h);pearl_in.pet+=floori(h)
	for i in 2:
		if ad("pass"):m.season.add(30)
func pass_claim()->void:
	if not P.get("pass",false):return
	var p0:int=m.pearl;m.season.claim(m,m.season.ready(),true);pearl_in["pass"]=int(pearl_in.get("pass",0))+m.pearl-p0
func mark(k:String)->void:
	if done_marks.has(k):return
	done_marks[k]=[day,snappedf(elapsed/3600,0.01)]
	fd.store_line(JSON.stringify({"mark":k,"h":elapsed/3600,"day":day,"gold":m.gold}));fd.flush()
func _initialize():call_deferred("run")
func advance(sec:float):
	var left=sec
	while left>0:
		var dt=minf(left,1.0)
		m.pond_stock=minf(m.pond_max(),m.pond_stock+m.pond_recovery()*dt/3600.0)
		if m.zn<2:m.capture_robot.update(m,dt)
		bank+=m.aqua_rate()*dt/60.0*(2.0 if ferry_left>0.0 else 1.0);ferry_left-=dt;var g:=int(bank);m.gold+=g;inc.aqua+=g;bank-=g
		left-=dt
	elapsed+=sec;stime+=sec
	if exped:expedition_step(sec)
func clean_ok(f)->bool:
	var rod:int=m.rod_lv;var goal:int=ceili(m.V.enhancement.LIMIT[rod]/2.0)
	return m.forge_lv<goal and m.souls<m.V.enhancement.soul_cost(rod,m.forge_lv)*3 and int(f.star)<=1 and int(f.grade)<=2
func team_ready()->bool:
	if not exped:return false
	var n:=0
	for u in D.soldiers:if int(u.star)==3 and int(u.level)==3 and int(u.id) in targets:n+=1
	return n>=3
func owner_need()->int:
	if P.get("hold",false) and region<3:return 0
	var n:=0
	for u in D.soldiers:if int(u.star)==3 and int(u.level)==3 and int(u.id) in targets and int(u.awaken)<3:n+=3
	return n-m.owner_souls
func process_bag(src:String):
	for j in range(m.bag.size()-1,-1,-1):
		var sp=int(m.bag[j].sp);var r:=int(sp/20)
		for k in 3:
			if m.progression.bundle_done(r,k):continue
			var list=m.progression.MAIN_SPECIES[r] if k==0 else (m.progression.SUB_SPECIES[r] if k==1 else [r*20+19])
			var idx=list.find(sp)
			if idx>=0 and (not P.has("give") or randf()<float(P.give)) and m.progression.donate_bundle(m,r,k,j,idx):
				if m.progression.bundle_done(r,k):
					var g0:int=m.gold;var p0:int=m.pearl;m.progression.claim_reward(m,r,k);inc.bundle+=m.gold-g0;pearl_in.bundle+=m.pearl-p0;mark("번들%d-%d"%[r+1,k])
				break
	for j in range(m.bag.size()-1,-1,-1):
		var f=m.bag[j]
		if int(f.sp)%20==19:
			mark("주인%d"%(int(f.sp)/20+1))
			if team_ready() and owner_need()>0:m.owner_souls+=1;m.souls+=20;m.bag.remove_at(j);continue
		var pos=m.aqua.find(null)
		if pos<0:
			pos=0
			for k in m.aqua.size():if m.aqua[k].price<m.aqua[pos].price:pos=k
		if int(f.sp)%20==19:
			for k in m.aqua.size():if m.aqua[k]!=null and m.aqua[k].sp==f.sp:pos=k
		if m.aqua[pos]!=null and m.aqua[pos].price>=f.price:
			if clean_ok(f):m.souls+=m.V.soul_of(f);m.bag.remove_at(j)
			continue
		if m.aqua[pos]!=null:m.V.aquarium.act(m.V,m,"take:%d"%pos)
		if m.aqua[pos]==null:m.V.aquarium.act(m.V,m,"put:%d"%j)
	for f in m.bag:
		if int(f.sp)%20==19:own_inc+=int(f.price);own_n+=1
	var g1:int=m.gold;m.sell_all();inc[src]+=m.gold-g1
	budget+=(m.gold-g1)*share;sold+=m.gold-g1
func collect():
	while not m.capture_robot.fish.is_empty():
		var b=m.capture_robot.fish.size();m.capture_robot.transact(m,"collect");process_bag("robot")
		if b==m.capture_robot.fish.size():break
func buy(a:String):
	var b=int(m.gold)
	if a.begins_with("robot:"):m.capture_robot.transact(m,a.get_slice(":",1))
	elif a in ["pondcap","pondregen","aexpand","boat"]:m.FACILITIES.purchase(m,a)
	else:m.V._act(m,a)
	if m.gold<b:out_g.fac+=b-m.gold
func grow():
	if m.bait<5 and m.gold>=50:buy("bait:0:10")
	if not m.capture_robot.owned:buy("robot:buy")
	var lastc:Array=[]
	for it in 20:
		var ch:Array=[]
		for a in ["pondregen","pondcap","aexpand","boat"]:
			if m.FACILITIES.unlocked(m,a):ch.append([m.FACILITIES.cost(m,a),a])
		var r=m.capture_robot
		if r.owned:
			if r.speed<r.COSTS.size() and r.can_level(m,r.GATES[r.speed+1]) and (P.get("all",false) or r.RATES[r.speed+1]<=m.pond_recovery()*0.5):ch.append([r.COSTS[r.speed],"robot:speed"])
			if r.precision<r.PREC_COST.size() and m.progression.licensed(r.PREC_GATES[r.precision]):ch.append([r.PREC_COST[r.precision],"robot:precision"])
			if r.capacity<r.CAP_COST.size() and r.can_level(m,r.CAP_GATES[r.capacity]):ch.append([r.CAP_COST[r.capacity],"robot:capacity"])
			if r.detector<r.DET_COST.size() and m.progression.licensed(r.DET_GATES[r.detector]):ch.append([r.DET_COST[r.detector],"robot:detector"])
		if m.bag_lv<m.BAG_PRICE.size()-1 and (P.get("all",false) or m.bag_lv<region*3+1):ch.append([m.BAG_PRICE[m.bag_lv+1],"bag"])
		if region<maxr:
			var lim=m.spots.PRICES[region+1]*(1.0 if P.get("all",false) else 0.2)
			ch=ch.filter(func(c):return c[0]<=lim)
		for slot in 4:
			if m.region_shop.part_key(region,slot) not in m.parts_owned:ch.append([m.region_shop.price(m,region,slot),"rpart:%d:%d"%[region,slot]]);break
		if m.rod_lv<region:ch.append([m.V.ROD_COST[m.rod_lv+1],"rod:%d"%(m.rod_lv+1)])
		ch.sort_custom(func(a,b):return a[0]<b[0])
		lastc=ch
		if ch.is_empty() or m.gold<ch[0][0]+50:break
		var b=m.gold;buy(ch[0][1])
		if b==m.gold:break
	if region==maxr and lastc.is_empty():mark("시설·장비 전부 최대")
	if m.bait<10 and m.gold>=500:buy("bait:0:100")
	var E=m.V.enhancement
	for i in 5:
		if m.forge_lv>=(E.LIMIT[m.rod_lv] if P.get("all",false) else ceili(E.LIMIT[m.rod_lv]/2.0)) or m.rod_lv<region:break
		if m.gold<E.cost(m.forge_lv,m.rod_lv)*2 or not E.start(m):break
		E.phase="";m.forge_pending={}
	if region==maxr and m.rod_lv==maxr:mark("마지막 낚싯대")
	if region==maxr and m.rod_lv==maxr and m.forge_lv>=10:mark("마지막 낚싯대 +10")
# ── 탐험 ──
func sig(top:Array)->String:return str(top.map(func(u):return [u.id,u.star,u.level,u.awaken]))
func roster()->Array:
	var a:Array=D.soldiers.duplicate();var pw=func(u):return [0,1.0,1.7,2.6][int(u.star)]*D.TRAINING[int(u.level)]*D.AWAKEN_MULT[int(u.awaken)]
	a.sort_custom(func(x,y):return pw.call(x)>pw.call(y))
	if P.has("only"):      # 좋아하는 역할만 쓰는 손님. 셋이 모이기 전에는 아무나
		var b:Array=a.filter(func(u):return str(D.catalog.soldiers[int(u.id)].role) in P.only)
		return (b if b.size()>=3 else a).slice(0,8)
	if mode==0:return a.slice(0,8)
	var c:={"defense":0,"attack":0,"support":0};var r:Array=[]
	for u in a:
		var ro=str(D.catalog.soldiers[int(u.id)].role)
		if c[ro]<3:c[ro]+=1;r.append(u)
	return r
func ask(r:int,top:Array)->Dictionary:
	var pa:float=m.pet_fx("atk");var pb:float=m.pet_fx("boss")
	var k:="%d|%s|%s"%[r,sig(top),pa]
	if cache.has(k):return cache[k]
	var l:="%d %d %f %f %d"%[r,mode,pa,pb,top.size()]
	for u in top:l+=" %d %d %d %d %d %d %d %d"%[u.id,u.star,u.level,u.awaken,u.rarity,u.iv[0],u.iv[1],u.iv[2]]
	pipe.store_line(l);pipe.flush()
	var a=pipe.get_line().split(" ");var res={"w":int(a[0]),"t":float(a[1]),"ok":int(a[2])>=0}
	cache[k]=res;return res
func expedition_step(sec:float):
	if cool>0:
		cool-=sec
		if cool>0:return
	if busy>0:
		busy-=sec
		if busy>0:return
		cool=((0.0 if ad("rest") else float(P.get("rest",30.0))) if run_res.w and int(run_res.r)>20 and int(run_res.r) in D.completed else 30.0)+randf_range(15,75)*gapx;exp_paid+=1
		if run_res.w:
			var r:int=run_res.r;var first:bool=r not in D.completed
			var ch:int=(r-1)/10;var g:int=roundi(D.FIRST_GOLD[r-1]*float(xf[ch])) if first else roundi(D.REPEAT_GOLD[r-1]*float(xr[ch]));var p:int=D.FIRST_PEARLS[r-1] if first else D.REPEAT_PEARLS[r-1]
			
			if not first and ad("exwin"):g*=2;p*=2
			m.gold+=g;inc.exp+=g;exp_rep+=0 if first else g;budget+=g*0.5;m.pearl+=p;pearl_in.exp+=p
			if first:
				D.completed.append(r);D.pouches+=D.FIRST_POUCHES[r-1];D.unlocked=mini(60,maxi(D.unlocked,r+1))
				if r%5==0:mark("탐험 %d-%d"%[(r-1)/10+1,(r-1)%10+1])
			elif randf()<float(D.BOSS_POUCH_CHANCE.get(r,0.0)):D.pouches+=1
		else:exp_loss+=1
		return
	grow_soldiers()
	if D.soldiers.size()<3:exp_idle+=sec;return
	var top:=roster();var s:=sig(top);var nx:int=D.unlocked
	var pick:={}
	if nx not in D.completed and gate_open(nx):
		var a:=ask(nx,top)
		if not a.ok:exp_idle+=sec;return
		if a.w:pick={"r":nx,"w":1,"t":a.t}
		elif failed_sig!=s:failed_sig=s;pick={"r":nx,"w":0,"t":a.t}
	if pick.is_empty():
		if D.completed.is_empty():exp_idle+=sec;return
		var best:=-1.0
		var hi:int=D.completed.max()
		for r in D.completed:
			if hi>20 and r<21:continue
			if hi>30 and r%10 not in [1,2,3,5,0]:continue
			var a:=ask(r,top)
			if not a.w:continue
			var v:float=(((0.0 if P.get("farm","")=="gold" else D.REPEAT_PEARLS[r-1]*1e9)+D.REPEAT_GOLD[r-1]*float(xr[(r-1)/10])))/(a.t+45)
			if v>best:best=v;pick={"r":r,"w":1,"t":a.t}
		if pick.is_empty():return
	run_res=pick;busy=pick.t;lag+=15.0;exp_runs+=1;qs.runs+=1
func gate_open(n:int)->bool:
	var c:int=(n-1)/10
	for x in D.completed:if x>c*10 and x<=c*10+10:return true
	return m.progression.licensed(c)
func pay(c:int,k:String):m.gold-=c;budget-=c;out_g[k]+=c
func can(c:int)->bool:return m.gold>=c and budget>=c
func buy_souls(el:int):
	if D.pouches>0:
		D.open_pouches(D.pouches);return
	if buyp and can(5000):pay(5000,"pouch");D.pouches+=10;bought_pouch+=10;D.open_pouches(10)
func train(u)->bool:
	var c:Dictionary=D.training_cost(u.uid)
	if c.is_empty():return false
	if D.souls[c.element]<c.souls:
		buy_souls(c.element);return false
	if not can(c.gold):return false
	if D.train(u.uid,m.gold).is_empty():return false
	pay(c.gold,"train");return true
func need(id:int,star:int,prot:Array)->bool:
	if star==1:
		var e:Array=D.catalog.soldiers[id].elements
		if D.craft(int(e[0]),int(e[1])):D.pending={};return true
		buy_souls(0)
		if D.craft(int(e[0]),int(e[1])):D.pending={};return true
		return false
	var mats:Array=D.soldiers.filter(func(u):return int(u.star)==star-1 and u.uid not in prot)
	var best:=0.0;var pa;var pb
	for i in mats.size():for j in range(i+1,mats.size()):
		var c:Array=[]
		for x in D.catalog.soldiers[int(mats[i].id)].elements:for y in D.catalog.soldiers[int(mats[j].id)].elements:
			var q:int=D.recipe(int(x),int(y))
			if q not in c:c.append(q)
		if id in c and 1.0/c.size()+0.001*(mats[i].level+mats[j].level)>best:best=1.0/c.size()+0.001*(mats[i].level+mats[j].level);pa=mats[i];pb=mats[j]
	if best==0.0:return need(id,star-1,prot)
	if int(pa.level)<3:return train(pa)
	if int(pb.level)<3:return train(pb)
	var q:Dictionary=D.merge_cost(pa.uid,pb.uid)
	if m.gold<int(q.gold):return false
	if D.begin_merge(pa.uid,pb.uid,m.gold).is_empty():
		buy_souls(0);return false
	pay(int(q.gold),"train");var bi:=0
	for i in 3:if D.pending.ivs[i].reduce(func(a,b):return a+b)>D.pending.ivs[bi].reduce(func(a,b):return a+b):bi=i
	D.finish_merge(bi);D.pending={};return true
func grow_soldiers():
	if D.pouches>0:D.open_pouches(D.pouches)
	for it in 30:
		# 슬롯별 최고 병사
		var slot:Array=[];var used:Array=[]
		for id in targets:
			var b=null
			for u in D.soldiers:
				if int(u.id)==id and u.uid not in used and (b==null or [u.star,u.level]>[b.star,b.level] if b==null else int(u.star)*10+int(u.level)>int(b.star)*10+int(b.level)):b=u
			slot.append(b)
			if b!=null:used.append(b.uid)
		var lo:=0;var lv:=999
		for i in targets.size():
			var x:int=-1 if slot[i]==null else int(slot[i].star)*10+int(slot[i].level)
			if x<lv:lv=x;lo=i
		if lv==33:
					mark("3성+3 세 명");awaken_step(slot);return
		var ok:=false
		if slot[lo]==null:ok=need(targets[lo],1,used)
		elif int(slot[lo].level)<3:ok=train(slot[lo])
		else:
			var prot:Array=used.duplicate()
			ok=need(targets[lo],int(slot[lo].star)+1,prot.filter(func(x):return x!=slot[lo].uid))
		if not ok:return
	
func awaken_step(slot:Array):
	if P.get("hold",false) and region<3:return
	slot.sort_custom(func(a,b):return a.awaken<b.awaken)
	for u in slot:
		var c:Dictionary=D.awaken_cost(u.uid)
		if c.is_empty():continue
		if m.pearl>=c.pearls and m.gold>=c.gold and m.owner_souls>=c.owner and not D.awaken(u.uid,m.gold,m.pearl,m.owner_souls).is_empty():
			pay(c.gold,"awaken");m.pearl-=c.pearls;pearl_out.awaken+=c.pearls;m.owner_souls-=c.owner
			for a in [1,2,3]:if slot.all(func(v):return int(v.awaken)>=a):mark(["","각성1 세 명","각성2 세 명","초월 세 명"][a])
		return
# ── 진주·펫 ──
func pearls():
	var p0:int=m.pearl;qs.claim_all(m);pearl_in.quest+=m.pearl-p0
	var aw_left:=0
	for u in D.soldiers:if team_ready() and int(u.id) in targets and int(u.star)==3 and int(u.level)==3:aw_left+=3-int(u.awaken)
	# 30회까지는 뽑기 먼저, 이후 각성 준비가 되면 각성 먼저, 다 끝나면 다시 뽑기
	while m.pearl>=10 and (pulls<30 or (aw_left==0 and not team_ready()) or (team_ready() and aw_left==0) or not exped or P.get("all",false) and m.pearl>=400):pull()
func pull():
	m.pearl-=10;pearl_out.pet+=10;pulls+=1;pity+=1
	var x:=randf()*100;var g:=0
	for i in 7:
		x-=[69.9,13.0,8.0,5.0,3.0,0.8,0.3][i]
		if x<=0:g=i;break
	if pity>=100 and g<5:g=5
	if g>=5:pity=0;mark("첫 SS 이상 펫")
	if g>=4:mark("첫 S 이상 펫")
	var names:Array=PetHutUI.PETS.filter(func(n):return n.begins_with(PN[g]+"_"));var n:String=names.pick_random();pets[n]=int(pets.get(n,0))+1
	var own:Array=pets.keys();own.sort_custom(func(a,b):return gr(a)>gr(b));own=own.slice(0,3)
	var ld:String=own[0]
	if P.has("pet0") and gr(ld)<=4 and pets.has(str(P.pet0[0])):ld=str(P.pet0[0])      # 산 펫을 대표로 세운다(더 높은 등급이 나오기 전까지)
	m.pet_hut={"c":pets,"e":own,"l":ld,"p":pulls}
func gr(n:String)->int:return PN.find(n.get_slice("_",0))
func gift():
	if not P.has("pet0"):return
	for n in P.pet0:pets[str(n)]=1
	m.pet_hut={"c":pets,"e":P.pet0.duplicate().slice(0,3),"l":str(P.pet0[0]),"p":0}
func pet_day(h:float):
	for n in m.pet_hut.get("e",[]):pet_bank+=PetHutUI.RATE[gr(n)]*h
	var k:=int(pet_bank);pet_bank-=k;m.pearl+=k;pearl_in.pet+=k
var last:={}
func day_log():
	var a:=[0,0,0]
	for u in D.soldiers:if int(u.star)==3:a[0]+=1
	fd.store_line(JSON.stringify({"day":day,"h":elapsed/3600,"region":region+1,"gold":m.gold,"inc":inc.duplicate(),"out":out_g.duplicate(),"pin":pearl_in.duplicate(),"pout":pearl_out.duplicate(),"pearl":m.pearl,"caught":caught,"attempts":attempts,"owner":[m.owner_wins,m.owner_tries],"pouch":[m.pouch_fish,bought_pouch],"exp":[D.completed.size(),exp_runs,exp_loss,exp_idle],"s3":a[0],"team":roster().slice(0,3).map(func(u):return [u.id,u.star,u.level,u.awaken]),"dex":m.DEX.size(),"tl":tl,"pond":[m.pond_max(),m.pond_recovery()],"aqua":m.aqua_rate(),"rod":[m.rod_lv,m.forge_lv],"pulls":pulls,"lv":[m.aqua_lv,m.pond_regen_lv,m.pond_cap_lv,m.boat_lv,m.capture_robot.speed]}));fd.flush()

var P:Dictionary;var worth:=0.0;var stars:=[0,0,0,0,0];var grades:=[0,0,0,0,0];var known:={};var ev:=[];var fails:=0;var streak:=0;var worst:=0;var worst_at:="";var t_wait:=0.0;var t_fight:=0.0;var t_menu:=0.0;var dry:=0.0;var dry_max:=0.0;var dry_at:=0.0;var last_ev:=0.0;var lost_beh:={};var met:={};var ranks:={};var empty:=0.0;var species:=0;var first:={};var sess_quit:=0;var hand_miss:=0;var acts:=0;var region_t:={}
var tl:={};var ups:=0;var gold_low:=0.0
var r2n:=0;var r2w:=0.0;var skips:=0;var away_g:=0;var cool:=0.0;var exp_paid:=0;var sold:=0;var nov:={};var trips:=0;var wasted:=0.0
## 마을에 들르는 때: 사람은 보관통이 찼을 때만 간다. 한 번에 trip초
func finished()->bool:
	for k in ["시설·장비 전부 최대","마지막 낚싯대 +10","도감 전부","주인6"]+(["탐험 6-10","초월 세 명"] if exped else []):
		if not done_marks.has(k):return false
	mark("할 게 없음");return true
## 5분 묶음 기록. [자리, 날, 던짐, 낚음, 놓침, 새 종, 새 등급칸, 장비·시설 산 것, 새 방, 다시 돈 탐험, 탐험 짐, 새 병사·승급, 훈련, 각성, 새 펫, ★4, 전설 이상, 주인 도전, 주인 낚음, 뜻밖의 순간, 날씨 이벤트 중 던짐, 빈 어장 초, 잡은 횟수 합, 새 순간 종류, 비늘, 번들]
var BK:=[];var cur:=[];var bi:=-1;var pv:=[];var nth:={};var tk:={};var bestu:={}
func vec()->Array:
	var g:=0
	for k in m.DEX:g+=m.DEX[k].size()
	var rb=m.capture_robot;var up:int=m.aqua_lv+m.boat_lv+m.pond_cap_lv+m.pond_regen_lv+m.bag_lv+m.parts_owned.size()+int(rb.owned)+rb.speed+rb.precision+rb.capacity+rb.detector
	for u in D.soldiers:bestu[int(u.id)*10+int(u.star)]=1
	var tr:=0;var aw:=0
	for u in D.soldiers:tr+=int(u.level);aw+=int(u.awaken)
	var tw_n:=0
	for k in m.twist_n:tw_n+=int(m.twist_n[k])
	var bd:=0
	for a in 6:for b in 3:bd+=int(m.progression.bundle_done(a,b))
	return [attempts,caught,fails,m.DEX.size()+m.ZD.size(),g+m.zcells,up,D.completed.size(),exp_paid,exp_loss,bestu.size(),tr,aw,pets.size(),stars[3],grades[3]+grades[4],m.owner_tries,m.owner_wins,tw_n,m.twist_n.size(),bd,m.rod_lv,m.forge_lv]
func rec(empty0:float)->void:
	var b:=int(elapsed/300.0);var v:=vec()
	if pv.is_empty():pv=v.map(func(_x):return 0)
	if b!=bi:
		if not cur.is_empty():BK.append(cur)
		bi=b;cur=[region+1,day,snappedf(elapsed/60.0,.1)];cur.resize(3+v.size()+4)
		for i in range(3,cur.size()):cur[i]=0
	for i in v.size():cur[3+i]+=maxi(0,int(v[i])-int(pv[i])) if i!=10 else absi(int(v[i])-int(pv[i]))
	pv=v;var z:=3+v.size();cur[z]+=int(m.weather.event) if m.weather.live else 0;cur[z+1]+=int(empty-empty0);cur[z+3]=m.gold
	if m.S.get("phase","")=="caught" or str(m.S.get("rk",""))!="":pass
func visit()->bool:
	if not P.has("trip2"):return true
	if m.bag_weight()<m.bag_cap()*.9 and randf()>.02:return false
	trips+=1;lag+=float(P.trip2);return true
func town()->void:
	process_bag("fish");collect()
	if randf()<float(P.get("mind",1.0)):waste();grow();pearls()
	sold=0
## 아깝게 쓰는 비늘(비싼 미끼, 급한 강화, 쓰지 않을 주머니): 이번에 판 값의 일부
func waste()->void:
	if not P.has("waste"):return
	var w:int=mini(m.gold,int(sold*float(P.waste)*randf()*2.0));m.gold-=w;wasted+=w
func has(k:String)->bool:return k in P.get("dia",[])
var zopen:=0;var zmax:=[0,0,0];var zg:=0.0;var ztime:=[0.0,0.0,0.0];var zcat:=[0,0,0];var zgold:=[0.0,0.0,0.0];var zday:={};var ztry:=0
func zone()->void:
	m.zn=0
	if not P.has("zg") or region!=2:return
	var low:=0
	for q in range(40,57):low+=int(m.DEX.has(m.fish_key(q)))
	m.zn=zopen if low>=15 or not P.get("collector",false) else 0
	if P.has("st") and m.zn>0:m.steps=P.st;m.zstep=0 if m.zn>zopen else clampi(maxi(int(zg/float(P.st[m.zn-1])),zmax[m.zn]),0,3);zmax[m.zn]=m.zstep
func gate_try()->void:
	if not P.has("zg") or region!=2 or zopen>=2 or m.zn!=zopen or m.S.get("owner",false):return
	if zg>=float(P.zg[zopen]):ztry+=1;m.S.gate=true;m.S.sp=57+zopen;m.S.star=3;m.S.star0=3
## 두 번째 낚싯대: 게임 코드로 물고기를 만들고 건진다. 울리면 다음 판에 누른다
func bell(sec:float)->void:
	if not has("rod"):return
	var r=m.rod2
	if not r.fish.is_empty():
		if m.bag_weight()+float(r.fish.w)>m.bag_cap():process_bag("fish")
		var price:float=float(r.fish.price)
		if r.take(m):r2n+=1;r2w+=price;r.left=float(P.get("every",75.0))*randf_range(.8,1.2)
	r.left-=sec
	if r.left>0.0 or not r.fish.is_empty() or m.pond_stock<1.0:return
	var f:Dictionary=r.make(m)
	if f.is_empty():r.left=10.0
	else:r.fish=f;m.pond_stock-=1.0
## 어군탐지기를 보고 이미 아는 ★1은 채지 않고 보낸다
func let_go()->bool:
	if not has("sonar") or int(m.S.star)>0 or m.finder.fresh(m) or m.finder.big_one(m):return false
	return m.pond_stock>=float(P.get("spare",3.0))
func note(k:String)->void:      # 새로운 일이 생긴 순간
	var gap:float=elapsed-last_ev
	if gap>dry_max:dry_max=gap;dry_at=last_ev
	last_ev=elapsed
	if not first.has(k):first[k]=snappedf(elapsed/60.0,.1)
	if m.DEX.size()>=115 and range(100,120).all(func(q):return m.DEX.has(m.fish_key(q))):mark("도감 전부")
	ev.append([snappedf(elapsed/60.0,.1),k]);nov[str(day)]=int(nov.get(str(day),0))+1
func hand(see:Dictionary,t:float,rng:RandomNumberGenerator,st:Dictionary)->void:
	var beh:String=str(see.get("cloneSub","rest")) if see.beh=="clone" else str(see.beh);var now:String=m.S.beh
	if now!=st.was:
		st.was=now;st.done=-1
		if m.moves.is_warning(now) or now in ["beat","storm","feint","tired"]:
			var k:String=m.moves.lesson_key(now);var n:int=known.get(k,0);known[k]=n+1;met[k]=int(met.get(k,0))+1;acts+=1
			st.wrong=rng.randf()<P.miss+(0.55 if not P.cards else 0.28)*exp(-n/2.5)      # 처음 보는 몸짓은 자주 틀리고, 볼수록 익힌다
			st.aim=[rng.randfn(P.lag*.12,P.lag*.3),rng.randfn(P.lag*.12,P.lag*.3),rng.randfn(P.lag*.12,P.lag*.3)]
	var h:String=m.moves.want(see);var want:bool=h=="hold";var tap:=false;var lag2:float=P.lag
	if h=="look" and beh in ["run","rest"]:want=beh=="rest"
	if h=="pump":want=fmod(t,.55)<.25
	if h=="mash" and fmod(t,maxf(.12,P.lag*.42))<1.0/30:tap=true
	if st.wrong and h in ["hold","rel"]:want=not want
	if now=="shake" and not m.S.shDone and int(m.S.shI)!=st.done and float(m.S.shT)>lag2+.14:
		st.done=int(m.S.shI);m.moves.on_press(m,true,Vector2(60 if (int(m.S.shSide)<0)!=(st.wrong and rng.randf()<.6) else 210,400))
	if now=="sand" and st.done<0 and float(m.S.saT)>float(m.S.saAt)+lag2+(.3 if st.wrong else 0.0):st.done=1;m.moves.on_press(m,true,Vector2(135,400))
	if now=="hop":
		var i:int=int(float(m.S.hopT)/m.moves.HOP)
		if i<3 and st.done<i and fmod(float(m.S.hopT),m.moves.HOP)>m.moves.HOP+st.aim[i]-(.25 if st.wrong else 0.0):st.done=i;m.moves.on_press(m,true,Vector2(135,400))
	if now=="gather":want=float(m.S.gaT)<m.moves.GATHER+st.aim[0]+(.35 if st.wrong else 0.0)
	if now=="beat":
		want=false;tap=false;var i:int=m.rhythm.current(m)
		if i>=0 and i!=st.done and m.rhythm.elapsed(m)>=m.rhythm.target(m,i)+rng.randfn(0,P.lag*.28):tap=true;st.done=i
	if P.get("late",false) and now in ["tell","nose","rise","w_skim","w_thrash","turn"] and m.S.beh==now:want=(float(m.S.bt)<.1+absf(st.aim[0]))==(now=="turn")
	if P.has("soft"):m.S.slackMul=float(P.soft) if now=="charge" else 1.0
	if float(see.tension)>80:st.held=false
	elif float(see.tension)<42:st.held=true
	if not st.held and not beh in ["turn","charge","tug","gather"]:want=false
	if float(see.slack)>2.6 and float(see.tension)<65 and beh!="jump":want=true
	var press:bool=tap or (want and not m.holding);m.holding=want or tap
	if press:
		if not now in ["shake","sand","hop"]:m.moves.on_press(m,true,Vector2(135,400))
		m.fight_telegraph.on_press(m,true);m.rhythm.on_press(m,true)
	if m.S.landUntil>0 and m.clock<=m.S.landUntil and not m.S.jumpUsed and m.clock>=m.S.landUntil-.5+P.lag*rng.randf_range(.6,1.4):
		m.S.jumpUsed=true;if rng.randf()>P.miss:m.move_judge(m.move_judge_tier((m.S.landUntil-m.clock)/.5),"landing")
	if tap:m.holding=false
var LIB:={};var LOG:={}
func fkey()->String:return "%s|%d|%d|%d"%[["","z1","z2"][m.zn] if m.zn>0 and int(m.S.sp)/20==2 else str(region),int(m.S.star),int(m.S.get("owner",false)),(10 if m.rod_lv>=region else 0)+int(m.forge_lv/3)]
func quick(key:String,rng:RandomNumberGenerator)->float:
	var c:String=key.get_slice("|",0)+"|"+key.get_slice("|",1)+"|"+key.get_slice("|",2);var l:Array=LIB.get(c,[])
	if l.size()<6:l=LIB.get(c,l)
	if l.size()<3:l=LIB["*|"+key.get_slice("|",2)]
	var e:Array=l[rng.randi()%l.size()];m.clock+=float(e[1]);m.fclock=m.clock
	if int(e[0])==1:
		m.twist_quick()
		m.forced=str(e[2]);m.start_catch()
	else:m.S.lostAt="빠른";m.fail("fast")
	return float(e[1])
func snap()->Array:return [m.DEX.size()+m.ZD.size(),region,m.rod_lv,m.forge_lv,m.bag_lv,m.parts_owned.size(),D.soldiers.size(),D.completed.size(),pets.size(),m.capture_robot.owned,D.soldiers.reduce(func(a,u):return a+int(u.awaken),0)]
func run():
	var A=OS.get_cmdline_user_args();P=JSON.parse_string(FileAccess.get_file_as_string(A[0]));var days:=int(P.days);read_dt=P.lag;mode=0 if P.has("only") else 1;share=float(P.get("share",.25));buyp=P.get("pouch",true);exped=P.get("exped",false);maxr=5
	targets=P.get("targets",[11,0,7]).map(func(x):return int(x))
	if exped:pipe=OS.execute_with_pipe("/tmp/es/srvn",[str(int(P.get("rev",3)))]).stdio
	load("res://addons/reservoir/weather.gd").live=bool(P.get("sky",true));m=Sim.new();m.SET.sfx=0;m.SET.music=0;m.SET.vib=false;root.add_child(m);await process_frame;m.set_process(false)
	if P.has("awp"):load("res://addons/expedition/model.gd").set("AWAKEN_PEARLS",P.awp.map(func(v):return int(v)));load("res://addons/expedition/model.gd").set("AWAKEN_GOLD",P.awg.map(func(v):return int(v)))
	if P.has("fc"):
		var FG=load("res://addons/reservoir/facility_growth.gd");var pr:Dictionary=FG.PRICES
		for k in ["aexpand","pondcap","pondregen"]:for i in 12:pr[k][i]=int(pr[k][i]*float(P.fc[i]))
	if P.has("say"):print("값 ",load("res://addons/expedition/model.gd").AWAKEN_PEARLS,load("res://addons/reservoir/facility_growth.gd").PRICES.aexpand)
	m.title_open=false;m.lesson_open=false;m.trans={};m.scene="fish";m.TUT.done=true;m.gold=100;m.pearl=10;gift();m.rec_mul=float(P.get("rec",1.0));m.fp=P.get("fp",m.fp);m.ow=P.get("ow",m.ow);m.aq=float(P.get("aq",1.0));m.recl=P.get("recl",[]);m.tw=bool(P.get("tw",true));xr=P.get("xr",xr);xf=P.get("xf",xf);m.progression.available_regions=range(maxr+1);m.SET.fight_hints=9
	for k in P.get("dia",[]):m.dia.own[k]=0
	qs=Q.new();m.quest_panel.quests=qs;D=m.expedition.data;seed(int(P.seed));D.rng.seed=int(P.seed);var rng:=RandomNumberGenerator.new();rng.seed=int(P.seed)
	if P.has("start"):      # 하던 사람
		region=int(P.start);m.active_region=region;m.rod_lv=region;m.forge_lv=8;m.gold=int(P.get("gold",3e6))
		for r in range(1,region+1):if not m.region_shop.is_unlocked(r):m.region_shop.unlocked.append(r)
		for r in region+1:for slot in 4:m.parts_owned.append(m.region_shop.part_key(r,slot))
		m.equipment.active_parts=[];for slot in 4:m.equipment.active_parts.append(m.region_shop.part_key(region,slot))
		for r in region:
			m.progression.main_completed[r]=true;m.progression.certificates[r]=true
			for k in 3:
				m.progression.reward_claimed[m.progression.bundle_key(r,k)]=true
				if k>0:m.progression.extra_completed[m.progression.bundle_key(r,k)]=true
			for q in 18:m.DEX[m.fish_key(r*20+q)]=[0]
		for k in ["run","jump","charge","sulk","circle","dive","thrash","skim","beat","storm","clone"]:known["tell" if k=="run" else k]=30
	if P.has("fast"):
		var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(P.fast));var rz:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(str(P.fast).replace("/tmp/pads/hand_","/tmp/ez/z_")))
		for k in rz:
			for u in ["z1_1.18","z2_0.95"]:
				if k.begins_with(u+"|"):raw[k.replace(u,u.left(2))]=rz[k]
		for k in raw:
			LIB[k]=raw[k];var c:String=k.get_slice("|",0)+"|"+k.get_slice("|",1)+"|"+k.get_slice("|",2);var a:String="*|"+k.get_slice("|",2)
			for g in [c,a]:
				if not LIB.has(g):LIB[g]=[]
				LIB[g].append_array(raw[k])
	fd=FileAccess.open("user://ps.log",FileAccess.WRITE);qs.refresh(m)
	var SS:Array=P.sess;var si:=0;var limit:float=float(SS[0][1])*60;m.tool=self;day=int(SS[0][0]);qs.day=day;new_day();var lines:=[]
	while day<=days:
		var play:=true
		var before:=snap();var e0:=empty
		if visit():town()
		if play and m.pond_stock<1.0 and ad("pond"):m.ads.fill(m)
		if play and m.pond_stock<1.0:
			var w:float=(1.0-m.pond_stock)*3600.0/m.pond_recovery()+0.001;empty+=w;m.capture_robot.enabled=false;advance(w);m.capture_robot.enabled=m.capture_robot.owned
		if play:
			if m.weather.live:m.sky(1.8e9+int(P.seed)*777.0+day*86400.0+stime)
			zone();var e00:float=elapsed;var c00:int=caught;var w00:float=worth;var gt:=false;var ow0:=false;var start=m.clock;m.start_cast();m.start_wait();var w0:float=m.S.biteAt-m.clock;m.clock=m.S.biteAt+P.lag*.7;t_wait+=w0+1.5;var go_on:bool=not let_go()
			if go_on:m.press(Vector2(160,300))
			else:skips+=1;m.clock=m.S.realUntil;m.fail("","bait");m.S.lostAt="보냄"
			if m.S.phase=="hook":
				m.S.pos=0.5+rng.randfn(0,P.lag*.16);m.hook_tap();gate_try();gt=m.S.get("gate",false);ow0=m.S.get("owner",false);m.start_fight();m.S.tut=false
				var t:=0.0;var past:=[];var see:Dictionary={};var st:={"was":"","done":-1,"wrong":false,"held":true,"aim":[0.0,0.0,0.0]}
				var fk:=fkey()
				if not LIB.is_empty():t=quick(fk,rng)
				while m.S.phase=="fight" and t<180:
					var c:Dictionary=m.S.duplicate();c.at=t;past.append(c)
					while past.size()>1 and float(past[1].at)<=t-P.lag:see=past.pop_front()
					if see.is_empty():see=past[0]
					hand(see,t,rng,st);m.clock+=1.0/30;m.fclock=m.clock;t+=1.0/30;m.update_fight(1.0/30);if m.S.phase=="fight":m.twist_now()
				t_fight+=t
				if P.has("lib"):
					if not LOG.has(fk):LOG[fk]=[]
					LOG[fk].append([1 if m.S.phase=="caught" else 0,snappedf(t,.1),str(m.S.get("rk",""))])
				if m.S.phase=="fight":m.fail("timeout")
				if m.S.phase=="fail" and int(m.S.star)>=2 and m.S.has("fresh") and ad("retry"):
					m.ads.again(m);m.start_fight();m.S.tut=false;t_fight+=quick(fkey(),rng)
					if m.S.phase=="fight":m.fail("timeout")
			elif go_on:m.S.phase="fail";m.S.lostAt="챔질"
			if m.S.phase=="caught":
				if P.get("pass",false):m.season.on_catch()
				if m.S.get("chest",false) and ad("chest"):m.ads.chest(m)
				caught+=1;streak=0;nth[int(m.S.sp)]=int(nth.get(int(m.S.sp),0))+1;if not cur.is_empty():cur[cur.size()-2]+=nth[int(m.S.sp)]
				worth+=m.fish_price(m.S.sp,m.S.star,m.S.grade,m.S.lf);stars[int(m.S.star)]+=1;grades[int(m.S.grade)]+=1;ranks[m.S.rk]=int(ranks.get(m.S.rk,0))+1;m.keep_fish()
			else:
				if go_on:fails+=1;streak+=1
				var k:String=str(m.S.get("lostAt","챔질"));lost_beh[k]=int(lost_beh.get(k,0))+1
				if streak>worst:worst=streak;worst_at="낚시터%d %d분"%[region+1,int(elapsed/60)]
			if gt:
				if caught>c00:zopen+=1;zg=0.0;zday[str(zopen+1)]=[day,snappedf(elapsed/3600,.2),caught];note("새 구역")
				else:zg*=.9
			elif caught>c00 and region==2:zg+=1.0
			if region==2 and caught>c00:
				zcat[m.zn]+=1
				if not ow0:zgold[m.zn]+=worth-w00
			attempts+=1
			var menu:float=6.0+float(P.get("slow",4.0))-float(P.get("trip",0.0)) if go_on else 3.0;t_menu+=menu;var spent:float=m.clock-start+menu;advance(spent+lag);lag=0.0;ztime[m.zn]+=(elapsed-e00) if region==2 else 0.0;m.clock+=menu;bell(spent)
		for mark_m in [10,30,60,180]:
			if elapsed>=mark_m*60 and not tl.has(str(mark_m)):tl[str(mark_m)]={"낚음":caught,"놓침":fails,"빈어장분":snappedf(empty/60,.1),"비늘":m.gold,"도감":m.DEX.size(),"새로움":ev.size()}
		var after:=snap()
		for i in after.size():
			if after[i]!=before[i]:note(["새 물고기","새 낚시터","새 낚싯대","낚싯대 강화","가방","장비 파츠","새 병사","탐험 방","펫","포획 로봇","각성"][i])
		if not P.get("stay",false) and region<maxr and m.progression.licensed(region+1) and m.gold>=m.spots.PRICES[region+1] and (not P.get("collector",false) or m.DEX.size()>=(region+1)*18):
			var pr:int=m.spots.PRICES[region+1]
			if m.region_shop.unlock(m,region+1):region+=1;m.active_region=region;out_g.unlock+=pr;note("새 낚시터");region_inc[str(region+1)]=[snappedf(elapsed/3600,.01),day,inc.duplicate(),m.twist_gold,m.skill_gold,out_g.duplicate(),own_inc,own_n,m.owner_souls,caught,exp_rep];region_t[str(region+1)]="%d일차 %.1f시간"%[day,elapsed/3600]
		rec(e0)
		var angry:bool=streak>=int(P.get("patience",99))
		if stime>=limit or angry:
			if angry:sess_quit+=1;streak=0
			if randf()<float(P.get("tidy",1.0)):town()
			rec(empty)
			var gap:float=float(SS[si][2]);si+=1;stime=0;cool=randf_range(15,75)*gapx*.5 if cool<=gap*3600 else cool-gap*3600
			var g:=int(m.aqua_rate()*minf(gap,m.AQUARIUM_OFFLINE_HOURS)*60);m.gold+=g;inc.aqua+=g;away_g+=g
			m.pond_stock=minf(m.pond_max(),m.pond_stock+m.pond_recovery()*minf(gap,8.0));pet_day(minf(gap,12.0))
			if day%5==0 and (lines.is_empty() or lines[-1][0]!=day):lines.append([day,snappedf(elapsed/3600,.1),region+1,m.DEX.size(),D.completed.size(),m.gold,m.rod_lv,m.forge_lv,D.soldiers.filter(func(u):return int(u.awaken)>=3).size(),pets.size(),m.pearl])
			if finished():break
			if si>=SS.size():break
			var nd:=int(SS[si][0])
			if nd!=day:pass_claim();day=nd;qs.day=day;new_day();qs.refresh(m)
			limit=float(SS[si][1])*60
	note("끝")
	var kinds:={};for e in ev:kinds[e[1]]=int(kinds.get(e[1],0))+1
	if P.has("lib"):FileAccess.open(P.lib,FileAccess.WRITE).store_string(JSON.stringify(LOG))
	print("손님 ",JSON.stringify({"zday":zday,"zcat":zcat,"zgold":zgold,"ztime":ztime,"ZD":m.ZD.size(),"ztry":ztry,"BK":BK,"nth":nth,"lines":lines,"paid":exp_paid,"nov":nov,"away":away_g,"trips":trips,"wasted":wasted,"species":m.DEX.size(),"r2":[r2n,r2w,caught,worth,skips,m.dia.n],"ri":region_inc,"day":day,"광고":ad_n,"패스":[m.season.points,m.season.claimed.size()],"exp_rep":exp_rep,"own":[own_inc,own_n,m.owner_wins,m.owner_tries],"tg":m.twist_gold,"out":out_g,"표지":done_marks,"진주벌이":pearl_in,"탐험횟수":exp_runs,"탐험패배":exp_loss,"worth":roundi(worth),"stars":stars,"grades":grades,"name":P.name,"hours":snappedf(elapsed/3600,.1),"attempts":attempts,"caught":caught,"win":snappedf(100.0*caught/maxi(1,attempts),.1),"worst":[worst,worst_at],"quit":sess_quit,"region":region+1,"region_t":region_t,"dex":m.DEX.size(),"gold":m.gold,"inc":inc,"skill":m.skill_gold,"twist":m.twist_n,"덤비늘":m.twist_gold,"wait":snappedf(100*t_wait/maxf(1,elapsed),.1),"fight":snappedf(100*t_fight/maxf(1,elapsed),.1),"menu":snappedf(100*t_menu/maxf(1,elapsed),.1),"empty_min":snappedf(empty/60,.1),"dry":[snappedf(dry_max/60,.1),snappedf(dry_at/60,.1)],"ev":kinds,"ev30":ev.filter(func(e):return e[0]<=30).size(),"first":first,"lost":lost_beh,"met":met,"ranks":ranks,"moves":snappedf(float(acts)/maxi(1,attempts),.1),"soldiers":D.soldiers.size(),"rooms":D.completed.size(),"pulls":pulls,"tl":tl,"pond":[m.pond_max(),m.pond_recovery()],"aqua":m.aqua_rate(),"rod":[m.rod_lv,m.forge_lv]}))
	quit(0)
