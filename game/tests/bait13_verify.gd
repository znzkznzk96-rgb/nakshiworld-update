extends SceneTree
var failures: Array=[]
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func share(m,region: int,bait: int,n: int,min_grade: int=1) -> Array:
	m.active_region=region;m.region_shop.selected_bait=bait;seed(1300+region*13+bait)
	var rare:=0;var star2:=0;var wait:=0.0
	for i in n:
		m.region_shop.stocks[maxi(bait,0)]=999;m.bait=999;m.pond_stock=m.pond_max()
		var t0: float=m.clock;m.start_wait();wait+=m.S.biteAt-t0
		if m.S.grade>=min_grade: rare+=1
		if m.S.star>=1: star2+=1
	return [rare/float(n),star2/float(n),wait/n]
func run() -> void:
	var m=load("res://main.gd").new();m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame;m.set_process(false);m.development_preview=true;m.TUT.done=true
	var rs=m.region_shop
	check([rs.BAIT_NAMES,rs.BAIT_PRICES,rs.BAIT_SPOT,rs.BAIT_GRADE,rs.BAIT_ROLES,rs.BAIT_WAIT,rs.BAIT_STAR,rs.BAIT_BIG,rs.stocks].all(func(a):return a.size()==15),"15 baits data sized")
	for i in 15: check(rs.bait_icon(i).get_size()==(Vector2(48,48) if i<13 else Vector2(192,192)),"icon size %d"%i)
	for n in 6: check(rs.SPOT_BAITS[n].size()==2 and rs.BAIT_SPOT[rs.SPOT_BAITS[n][0]]==n and rs.BAIT_SPOT[rs.SPOT_BAITS[n][1]]==n,"two baits per spot %d"%n)
	# 옛 저장: 6칸이 같은 칸에 남는다
	rs.restore({"unlocked":[1,4],"stocks":[0,3,4,5,6,7],"selected_bait":5})
	check(rs.stocks.slice(0,6)==[0,3,4,5,6,7] and rs.stocks.size()==15 and rs.selected_bait==5,"old save keeps slots and selection")
	check(rs.BAIT_NAMES[3]=="발광 오징어" and rs.BAIT_NAMES[4]=="차원 루어" and rs.BAIT_NAMES[5]=="심연의 눈","old slots mapped to new names")
	rs.restore({"unlocked":[],"stocks":[],"selected_bait":9})
	check(rs.selected_bait==0,"locked regional selection falls back to worm")
	# 지역 전용
	rs.restore({"unlocked":[1],"stocks":[],"selected_bait":6})
	check(rs.bait_unlocked(8) and not rs.bait_unlocked(10) and rs.bait_unlocked(0),"purchase needs the spot unlocked")
	rs.stocks[6]=5;rs.stocks[8]=5;m.active_region=0;rs.selected_bait=8
	check(rs.take_bait(m)==-1 and rs.stocks[8]==5,"other-spot bait is not used or consumed")
	rs.selected_bait=6;check(rs.take_bait(m)==6 and rs.stocks[6]==4,"own-spot bait consumed")
	check(rs.usable_ids(m)==[0,1,2,6,7],"usable list = common + this spot")
	# 구매 가능 여부
	m.gold=100000;var c=m.V.commerce
	check(not c.quote(m.V,m,"bait:10:1").is_empty()==false,"locked spot bait cannot be quoted")
	check(c.quote(m.V,m,"bait:8:1").price==20,"unlocked spot bait quote")
	# 효과(통계)
	rs.restore({"unlocked":[1,2,3,4],"stocks":[],"selected_bait":-1})
	m.equipment.active_parts=["float","hook","line","reel"]
	var bare=share(m,0,-1,6000);var worm=share(m,0,0,6000);var corn=share(m,0,6,6000);var snail=share(m,0,7,6000)
	check(corn[1]>bare[1]*1.08,"일반 미끼는 ★2+ 확률↑ (%.3f→%.3f)"%[bare[1],corn[1]])
	check(snail[0]>bare[0]*1.4,"수집 미끼는 희귀 등급↑ (%.3f→%.3f)"%[bare[0],snail[0]])
	check(corn[0]<snail[0],"수집 미끼가 일반 미끼보다 희귀 등급에 강함")
	check(worm[2]<bare[2] and corn[2]<worm[2] and snail[2]>bare[2],"대기: 일반<지렁이<빈 바늘<수집 (%.2f/%.2f/%.2f/%.2f)"%[corn[2],worm[2],bare[2],snail[2]])
	check(bare[1]>0.40,"빈 바늘은 ★2+ 억제 없음 (%.3f)"%bare[1])
	var eye=share(m,4,5,6000,2);var eb=share(m,4,-1,6000,2)
	check(eye[0]>eb[0]*1.8,"심연의 눈은 유니크↑ (%.3f→%.3f)"%[eb[0],eye[0]])
	# 화면
	m.active_region=0;rs.restore({"unlocked":[1],"stocks":[0,2,2,0,0,0,3,3,0,0,0,0,0],"selected_bait":6})
	m.gold=500;m.scene="village";m.V.open_shop(m,"up");m.V.tab="bait"
	for open in [false,true]:
		var ui=preload("res://addons/reservoir/fish_shop_ui.gd");ui.others_open=open
		m.text_items=[];m.V.rects.rows=[];m.V.draw_shop(m,660)
		var acts: Array=[]
		for row in m.V.rects.rows: acts.append(row[1])
		if open: check("baitmore:0" in acts and "bait:8:1" in acts and "bait:9:1" in acts and not "bait:10:1" in acts and not "bait:6:1" in acts,"expanded list: other spots, locked spot has no buy row")
		else: check("baitmore:1" in acts and "bait:0:1" in acts and "bait:6:1" in acts and "bait:7:1" in acts and not "bait:8:1" in acts,"collapsed list = common + this spot")
	preload("res://addons/reservoir/fish_shop_ui.gd").others_open=false
	m.V._act(m,"baitmore:1");check(preload("res://addons/reservoir/fish_shop_ui.gd").others_open,"toggle opens");m.V._act(m,"baitmore:0")
	m.V._act(m,"baitselect:8");check(rs.selected_bait==6,"cannot select other-spot bait")
	rs.stocks[7]=0;m.V._act(m,"baitselect:7");check(rs.selected_bait==6,"cannot select empty bait")
	rs.stocks[7]=2;m.V._act(m,"baitselect:7");check(rs.selected_bait==7,"select own-spot bait")
	m.scene="fish";m.S={"phase":"idle"};m.bait_picker.opened=true;m.bait_picker.layout(500);m.text_items=[];m.bait_picker.draw_popup(m)
	check(m.bait_picker.select(m,8)==false and m.bait_picker.select(m,6)==true and rs.selected_bait==6,"picker allows only usable baits")
	m.audio_feedback.dispose();m.queue_free();await process_frame
	print("BAIT13_VERIFY failures=",failures);quit(0 if failures.is_empty() else 1)
