extends SceneTree
# 퀘스트 창 개편: 집계·합산 미리보기·분류·정렬·스크롤·수령(보상은 그대로)
var failures:Array=[]
func check(ok:bool,label:String)->void:
	if not ok:failures.append(label);push_error(label)
func _initialize()->void:call_deferred("run")
func draw(m)->void:
	m.ui_commands=[];m.text_items=[];m.ui_clock+=0.2;m.quest_panel.draw(m,600.0)
func run()->void:
	root.content_scale_size=Vector2i(270,600);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.size=Vector2i(540,1200)
	var ui:=CanvasLayer.new();ui.layer=10;root.add_child(ui)
	var txt:=Node2D.new();txt.set_script(load("res://text_layer.gd"));ui.add_child(txt)
	var m=load("res://main.gd").new();m.text_layer=txt;m.development_preview=true;m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame
	m.set_process(false);m.title_open=false;m.lesson_open=false;m.tip_t=0;m.guide.opened=false;m.trans={};m.TUT.done=true;m.scene="village";m.S={"phase":"idle"};m.V.enter(m)
	var Q=m.quest_panel.quests;var P=m.quest_panel
	m.development_preview=false;m.catch_counts={}
	Q.daily={"d":Q.today(),"picks":["fish20","rare3","uni1"],"base":{"fish":0,"rare":0,"uni":0,"dex":0,"pull":0,"run":0},"claimed":[]}
	check(Q.daily_total()==3*Q.DAILY_REWARD+Q.DAILY_BONUS and Q.daily_total()==15,"하루 총 진주는 데이터로 계산(15)")
	check(Q.daily_earned()==0 and Q.daily_done_count(m)==0,"처음엔 0")
	# 분류: 모든 메인 과제가 한 분류에 들어간다
	var cats:=[0,0,0,0,0]
	for q in Q.main_list:cats[Q.category(q)]+=1
	check(cats[0]==0 and cats[1]>0 and cats[2]>0 and cats[3]>0 and cats[4]>0,"메인 과제가 낚시·성장·탐험·수집으로 나뉨")
	var st:Dictionary=Q.main_stats(m)
	check(int(st.total)==Q.main_list.size(),"전체 수는 실제 과제 수")
	# 일일 수령: 합산 미리보기와 실제 지급이 같다
	m.catch_counts={"r0:s00":[30,5,2,0,0]}
	var pv:Dictionary=Q.preview(m,Q.daily_rows(m))
	check(int(pv.n)==3 and int(pv.pearl)==15 and int(pv.bonus)==6,"일일 3개 완료 시 미리보기 +15(보너스 포함)")
	P.opened=true;P.tab=0;await draw(m);await draw(m)
	check(P.rects.claims.size()==3 and P.rects.has("all"),"받기 칸 3개와 모두 수령")
	var pearl:int=m.pearl
	P.press(m,P.rects.claims[0][0].get_center())
	check(m.pearl==pearl+3 and Q.daily_earned()==3,"한 개 받으면 +3")
	pv=Q.preview(m,Q.daily_rows(m))
	check(int(pv.pearl)==12,"나머지 미리보기 +12")
	await draw(m)
	P.press(m,P.rects.all.get_center())
	check(m.pearl==pearl+15 and Q.daily_bonus_ready() and Q.daily_earned()==15,"모두 수령 후 총 +15, 보너스는 한 번")
	check(m.spend_fx.fx.size()>=1,"진주 날아가는 연출 시작")
	await draw(m)
	P.press(m,P.rects.all.get_center())
	check(m.pearl==pearl+15,"다시 받을 수 없음")
	# 메인: 정렬(받을 수 있는 것 → 진행 중 높은 순 → 나머지), 필터, 접기
	P.tab=2;m.pet_hut={"c":{"d_chick":2},"p":50};m.parts_owned=["float"]
	var e:Dictionary=P._main_entries(m)
	var rows:Array=e.rows
	var seen_going:=false;var ok_order:=true;var last_frac:=2.0
	for q in rows:
		var rdy:bool=Q.done(m,q)
		if rdy and seen_going:ok_order=false
		if not rdy:
			seen_going=true
			var f:float=float(mini(Q.value(m,q),int(q.goal)))/float(q.goal)
			if f>0.0:
				if f>last_frac+0.0001:ok_order=false
				last_frac=f
			else:last_frac=-1.0
	check(ok_order and rows.size()>3,"정렬: 받을 수 있는 것 → 진행률 높은 순 → 0%")
	P.filter=4;e=P._main_entries(m)
	var only4:=true
	for q in e.rows+e.got:if Q.category(q)!=4:only4=false
	check(only4 and not e.rows.is_empty(),"수집 필터")
	P.filter=0
	# 스크롤: 끌면 움직이고, 수령·갱신에도 위치가 유지된다
	P.list.y=0.0;await draw(m);await draw(m)
	check(P.list.content>P.list.area.size.y,"목록이 보이는 칸보다 길다")
	var s:=Vector2(P.list.area.get_center().x,P.list.area.get_center().y)
	var tapped:=[];var tap:=func(p):tapped.append(p)
	P.list._begin(s,tap);P.list._drag(s+Vector2(0,-3));P.list._drag(s+Vector2(0,-40));P.list._end(s+Vector2(0,-40),tap,false);P.list.glide.stop()
	check(P.list.y>20.0 and not P.list.down and tapped.is_empty(),"끌어서 스크롤")
	var keep:float=P.list.y;var claimable:int=Q.claimable_main(m)
	await draw(m);await draw(m)
	check(is_equal_approx(P.list.y,keep),"다시 그려도 스크롤 유지")
	if not P.rects.claims.is_empty():
		var id:String=P.rects.claims[0][1];var before:int=m.pearl;var want:int=int(Q.quest(id).pearl)
		P.press(m,P.rects.claims[0][0].get_center())
		check(m.pearl==before+want and Q.is_claimed(id) and is_equal_approx(P.list.y,keep),"메인 개별 수령: 보상 그대로, 스크롤 유지")
	pv=Q.preview(m,P._main_entries(m).rows)
	var before2:int=m.pearl
	await draw(m)
	P.press(m,P.rects.all.get_center())
	check(m.pearl==before2+int(pv.pearl) and int(pv.bonus)==0,"메인 모두 수령 합산이 실제와 같다")
	P.show_done=false;P.list.y=99999.0;await draw(m);await draw(m)
	check(P.rects.has("done_toggle"),"받은 기록 접기 줄")
	P.press(m,P.rects.done_toggle.get_center())
	check(P.show_done,"받은 기록 펼침")
	# 실제 입력 이벤트(터치 끌기)
	P.tab=2;P.list.y=0.0;P.show_done=false;await draw(m);await draw(m)
	var c:Vector2=P.list.area.get_center()+Vector2(m.ox,0)
	var t1:=InputEventScreenTouch.new();t1.index=0;t1.pressed=true;t1.position=c
	var d1:=InputEventScreenDrag.new();d1.index=0;d1.position=c+Vector2(0,-30);d1.relative=Vector2(0,-30)
	var t2:=InputEventScreenTouch.new();t2.index=0;t2.pressed=false;t2.position=c+Vector2(0,-30)
	P.input_event(m,t1);P.input_event(m,d1);P.input_event(m,t2);P.list.glide.stop();check(P.list.y>10.0,"터치로 끌어 스크롤")
	check(P.opened,"끌기만으로는 창이 닫히거나 수령되지 않음")
	# 탭 이동 시 스크롤 처음으로
	P.list.y=50.0;P.press(m,P.rects.tabs[0].get_center())
	check(P.tab==0 and P.list.y==0.0,"탭 바꾸면 스크롤 처음")
	# 주간 퀘스트
	m.pearl=500
	Q.weekly={"w":"","picks":[],"base":{},"claimed":[]};Q.refresh(m)
	check(Q.weekly.picks.size()==Q.WEEKLY_COUNT and Q.weekly_total()==4*Q.WEEKLY_REWARD+Q.WEEKLY_BONUS and Q.weekly_total()==65,"주간 4개, 하루가 아니라 한 주 최대 65")
	var groups:=[]
	for id in Q.weekly.picks:groups.append(Q.weekly_quest(id).group)
	var uniq:=true
	for g in groups:if groups.count(g)>1:uniq=false
	check(uniq,"같은 종류는 한꺼번에 안 뽑힘")
	var now:int=int(Time.get_unix_time_from_system())
	check(Q.week_anchor>0 and Q.weekly_remain()>6*86400 and Q.weekly_remain()<=7*86400,"주간은 시작한 순간부터 7일")
	Q.week_anchor=now-3*86400
	check(Q.week_key()=="0" and Q.weekly_remain()>3*86400+86000 and Q.weekly_remain()<=4*86400,"3일 지나면 남은 4일")
	Q.week_anchor=now-8*86400
	check(Q.week_key()=="1" and Q.weekly_remain()>5*86400+86000 and Q.weekly_remain()<=6*86400,"8일 지나면 둘째 주")
	Q.week_anchor=now-3*86400;Q.weekly={"w":"","picks":[],"base":{},"claimed":[]};Q.refresh(m)
	var keep_picks:Array=Q.weekly.picks.duplicate()
	Q.refresh(m)
	check(Q.weekly.picks==keep_picks and Q.weekly.w=="0","같은 주엔 다시 뽑지 않음")
	Q.week_anchor=now-8*86400;Q.refresh(m)
	check(Q.weekly.w=="1" and Q.weekly.claimed.is_empty(),"7일이 지나면 새로 뽑고 초기화")
	var ser:Dictionary=Q.serialize();var Q2=load("res://addons/reservoir/quests.gd").new();Q2.restore(ser.duplicate(true))
	check(Q2.weekly.w==Q.weekly.w and Q2.weekly.picks==Q.weekly.picks and Q2.week_anchor==Q.week_anchor,"주간 저장·불러오기(시작 시각 포함)")
	Q.weekly.base={"fish":0,"rare":0,"uni":0,"dex":0,"pull":0,"run":0}
	m.catch_counts={"r0:s00":[5000,500,100,0,0]};m.DEX={};for i in 200:m.DEX["k%d"%i]=[0]
	m.expedition.data.soldiers=[1,2,3];Q.runs=100;m.pet_hut={"c":{},"p":500}
	var wrows:Array=Q.weekly_rows(m)
	var wpv:Dictionary=Q.preview(m,wrows)
	check(int(wpv.n)>=1,"주간 수령 가능 집계")
	var before3:int=m.pearl;var nready:=0
	for q in wrows:if Q.can_claim(m,q):nready+=1
	if nready==wrows.size():
		P.tab=1;P.opened=true;await draw(m);await draw(m)
		P.press(m,P.rects.all.get_center())
		check(m.pearl==before3+Q.weekly_total() and Q.weekly_bonus_ready() and Q.weekly_earned()==Q.weekly_total(),"주간 모두 수령 +65 (보너스 포함), 한 번만")
		await draw(m);P.press(m,P.rects.all.get_center())
		check(m.pearl==before3+Q.weekly_total(),"주간 두 번 받을 수 없음")
	# 낚시터별 새 메인 퀘스트
	m.region_shop.unlocked=[0,1,2,3,4,5]
	m.catch_counts={"r0:s00":[80,20,5,0,0],"r0:s01":[0,3,0,0,0],"r1:s00":[400,0,0,0,0]}
	check(Q.value(m,Q.quest("f0_100"))==108 and Q.can_claim(m,Q.quest("f0_100")) and not Q.can_claim(m,Q.quest("f0_300")),"낚시터별 낚시 횟수")
	check(Q.value(m,Q.quest("f1_300"))==400 and Q.value(m,Q.quest("f0_300"))==108,"낚시터마다 따로 센다")
	check(Q.value(m,Q.quest("z0_50"))==2,"레어 이상 종 수")
	var newq:=0
	for q in Q.main_list:if q.kind in ["spot_fish","spot_rare"]:
		newq+=1
		check(int(q.pearl)>=2 and Q.category(q)>0 and Q.visible(m,q),"새 메인: 보상 있고 분류됨 "+q.id)
	check(newq>=18,"낚시터별 새 메인 퀘스트 추가됨 (%d)"%newq)
	m.region_shop.unlocked=[0]
	check(not Q.visible(m,Q.quest("f1_100")) and Q.visible(m,Q.quest("f0_100")),"열리지 않은 낚시터의 새 퀘스트는 숨김")
	print("QUEST_PANEL_VERIFY failures=",failures)
	quit(1 if failures.size()>0 else 0)
