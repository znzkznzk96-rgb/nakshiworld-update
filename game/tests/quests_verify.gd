extends SceneTree
# 도전 탭: 조건 판정, 한 번만 받기, 진주·주머니 지급, 저장 실패 되돌림, 렌더
var failures:Array=[]
func check(ok:bool,label:String)->void:
	if not ok:failures.append(label);push_error(label)
func _initialize()->void:call_deferred("run")
func run()->void:
	var out:String=OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size()>0 else ""
	if out!="":DirAccess.make_dir_recursive_absolute(out)
	root.content_scale_size=Vector2i(270,540);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.size=Vector2i(540,1080)
	var ui:=CanvasLayer.new();ui.layer=10;root.add_child(ui)
	var txt:=Node2D.new();txt.set_script(load("res://text_layer.gd"));ui.add_child(txt)
	var m=load("res://main.gd").new();m.text_layer=txt;m.development_preview=true;m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame
	m.set_process(false);m.title_open=false;m.lesson_open=false;m.tip_t=0;m.guide.opened=false;m.trans={};m.TUT.done=true;m.scene="village";m.S={"phase":"idle"};m.V.enter(m)
	var Q=m.quest_panel.quests
	var P=m.quest_panel
	Q.refresh(m)
	check(Q.daily.picks.size()>=1 and Q.daily.picks.size()<=3,"일일 과제가 뽑힘")
	check(Q.claimable_main(m)==0,"새 게임엔 받을 메인 없음")
	# 메인 판정
	m.catch_counts={"r0:s00":[3,1,0,0,0]};m.parts_owned=["float","hook"]
	check(Q.value(m,Q.quest("g1"))==1 and Q.value(m,Q.quest("g2"))==0,"레어만 낚음")
	check(Q.can_claim(m,Q.quest("p0_0")) and Q.can_claim(m,Q.quest("p0_1")) and not Q.can_claim(m,Q.quest("p0_2")),"파츠 판정")
	check(Q.visible(m,Q.quest("p0_0")) and not Q.visible(m,Q.quest("p1_0")) and Q.visible(m,Q.quest("s1")) and not Q.visible(m,Q.quest("s2")),"낚시터가 열려야 그 묶음이 보임")
	m.region_shop.unlocked=[0,1]
	check(Q.visible(m,Q.quest("p1_0")) and Q.visible(m,Q.quest("s2")),"계곡이 열리면 계곡 묶음과 다음 해금이 보임")
	m.DEX={"r0:s00":[0],"r0:s01":[0],"r0:s02":[0],"r0:s03":[0],"r0:s04":[0],"r1:s00":[0]}
	check(Q.value(m,Q.quest("x0_25"))==5 and Q.can_claim(m,Q.quest("x0_25")) and not Q.can_claim(m,Q.quest("x0_50")) and Q.value(m,Q.quest("x1_25"))==1,"낚시터별 도감 단계")
	m.catch_counts={"r1:s02":[0,0,1,0,0]}
	check(Q.value(m,Q.quest("y1_2"))==1 and Q.value(m,Q.quest("y0_2"))==0 and Q.value(m,Q.quest("g2"))==1,"낚시터별 첫 유니크")
	m.pet_hut={"c":{"d_chick":2,"b_sparrow":1},"p":4}
	check(Q.value(m,Q.quest("n10"))==4 and Q.value(m,Q.quest("k5"))==2,"펫 뽑기·종수 판정")
	m.pet_hut={"c":{"d_chick":9,"b_sparrow":3}}
	check(Q.value(m,Q.quest("n10"))==12,"기록 없는 기존 저장은 보유 수로 대신 센다")
	m.expedition.data.completed=[1,2,3,4,5]
	check(Q.can_claim(m,Q.quest("r5")) and not Q.can_claim(m,Q.quest("r10")) and not Q.visible(m,Q.quest("r15")),"탐험 방 돌파·2단계는 1단계 뒤에 보임")
	# 지급
	m.development_preview=false
	var pearl:int=m.pearl;var n:int=Q.claimable_main(m)
	check(n>=5,"받을 메인 여러 개")
	var g1:Dictionary=Q.quest("g2")
	check(Q.claim(m,"g2") and m.pearl==pearl+int(g1.pearl),"진주 지급")
	check(not Q.claim(m,"g2") and m.pearl==pearl+int(g1.pearl),"두 번 받을 수 없음")
	check(Q.claim_all(m)>=n-1 and Q.claimable_main(m)==0,"모두 받기")
	m.expedition.data.completed=[1,2,3,4,5,6,7,8,9,10];var pouch:int=m.expedition.data.pouches
	check(Q.claim(m,"r10") and m.expedition.data.pouches==pouch+1,"어혼 주머니 지급")
	m.expedition.data.completed=[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15];pearl=m.pearl;pouch=m.expedition.data.pouches
	m.development_preview=true
	check(not Q.claim(m,"r15") and m.pearl==pearl and m.expedition.data.pouches==pouch and not Q.is_claimed("r15"),"저장 실패 시 되돌림")
	m.development_preview=false
	# 일일: 지금 못 하는 과제는 안 나옴
	m.pearl=0;m.expedition.data.soldiers=[]
	Q.daily.d="";Q.refresh(m)
	for id in Q.daily.picks:check(not id.begins_with("pull") and not id.begins_with("run"),"진주 없고 병사 없으면 뽑기·탐험 일일 안 나옴")
	m.pearl=100
	m.DEX={};for r in 6:
		for i in 20:m.DEX["r%d:s%02d"%[r,i]]=[0]
	m.region_shop.unlocked=[0,1,2,3,4,5]
	for k in 12:
		Q.daily.d="";m.pearl=100;Q.refresh(m)
		for id in Q.daily.picks:check(not id.begins_with("dex"),"도감을 다 채웠으면 새 물고기 일일 안 나옴")
	# 일일 진행·보상
	m.catch_counts={};m.DEX={};Q.daily={"d":"","picks":[],"base":{},"claimed":[]}
	Q.daily={"d":Q.today(),"picks":["fish20","rare3","uni1"],"base":{"fish":0,"rare":0,"uni":0,"dex":0,"pull":0,"run":0},"claimed":[]}
	m.catch_counts={"r0:s00":[18,2,1,0,0]}
	var rows:Array=Q.daily_rows(m)
	check(Q.value(m,rows[0])==21 and Q.value(m,rows[1])==3 and Q.value(m,rows[2])==1,"일일 진행(기준 이후 증가분)")
	pearl=m.pearl
	check(Q.claim(m,"d:fish20") and Q.claim(m,"d:rare3") and m.pearl==pearl+2*Q.DAILY_REWARD,"일일 개당 보상")
	check(not Q.claim(m,"d:fish20"),"일일 두 번 받기 불가")
	check(Q.claim(m,"d:uni1") and m.pearl==pearl+3*Q.DAILY_REWARD+Q.DAILY_BONUS and Q.daily_bonus_ready(),"3개 다 받으면 보너스")
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	check(d.quests.claimed.has("g2") and d.quests.daily.claimed.size()==3 and d.quests.daily.d==Q.today(),"받은 기록이 저장됨")
	Q.restore(d.quests)
	check(Q.is_claimed("g2") and Q.daily.picks.size()==3,"저장에서 복원")
	Q.refresh(m);check(Q.daily.d==Q.today() and Q.daily.claimed.size()==3,"같은 날엔 다시 뽑지 않음")
	# 화면
	m.development_preview=true
	m.catch_counts={"r0:s00":[3,1,1,0,0]};m.expedition.data.completed=[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20]
	Q.daily={"d":Q.today(),"picks":["fish20","rare3","uni1"],"base":{"fish":0,"rare":0,"uni":0,"dex":0,"pull":0,"run":0},"claimed":["fish20"]}
	P.opened=true;P.tab=0;P.page=0
	if out!="":
		m.queue_redraw();await process_frame;await process_frame;await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("quests_daily.png"))
		P.tab=1;m.queue_redraw();await process_frame;await process_frame;await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("quests_main.png"))
		P.page=3;m.queue_redraw();await process_frame;await process_frame;await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("quests_main_p4.png"))
	m.queue_redraw();await process_frame;await process_frame
	check(P.rects.get("tabs",[]).size()==3,"탭 3개(일일·주간·메인)")
	# 퀘스트 창이 열려 있는 동안 끝난 탐험 결과 창이 위로 겹쳐 열리면 안 된다
	m.expedition.data.battle={"status":"win","round":1,"result_seen":false}
	m.expedition.opened="";P.opened=true
	m.expedition.update(m,0.1)
	check(m.expedition.opened=="" and P.opened,"퀘스트 창이 열려 있으면 탐험 결과가 겹쳐 열리지 않음")
	P.opened=false;m.expedition.update(m,0.1)
	check(m.expedition.opened!="","퀘스트 창을 닫으면 탐험 결과가 열림")
	print("QUESTS_VERIFY failures=",failures)
	m.audio_feedback.dispose();m.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
