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
	var Q=m.mailbox.quests
	check(Q.claimable(m)==0,"새 게임엔 받을 과제 없음")
	m.catch_counts={"a":[3,1,0,0,0]};m.parts_owned=["float","hook"]
	check(Q.value(m,Q.quest("g1"))==1 and Q.value(m,Q.quest("g2"))==0,"레어만 낚음")
	check(Q.can_claim(m,Q.quest("p_float")) and Q.can_claim(m,Q.quest("p_hook")) and not Q.can_claim(m,Q.quest("p_line")),"파츠 판정")
	m.pet_hut={"c":{"d_chick":2,"b_sparrow":1},"p":4}
	check(Q.value(m,Q.quest("n10"))==4 and Q.value(m,Q.quest("k5"))==2,"펫 뽑기·종수 판정")
	m.pet_hut={"c":{"d_chick":9,"b_sparrow":3}}
	check(Q.value(m,Q.quest("n10"))==12,"기록 없는 기존 저장은 보유 수로 대신 센다")
	m.expedition.data.completed=[1,2,3,4,5]
	check(Q.can_claim(m,Q.quest("r5")) and not Q.can_claim(m,Q.quest("r10")),"탐험 방 돌파 판정")
	# 저장 켜고 지급
	m.development_preview=false
	var pearl:int=m.pearl;var n:int=Q.claimable(m)
	check(n>=5,"받을 과제 여러 개")
	check(Q.claim(m,"g1") and m.pearl==pearl+10,"진주 지급")
	check(not Q.claim(m,"g1") and m.pearl==pearl+10,"두 번 받을 수 없음")
	var all:int=Q.claim_all(m)
	check(all==n-1 and Q.claimable(m)==0,"모두 받기")
	m.expedition.data.completed=[1,2,3,4,5,6,7,8,9,10];var pouch:int=m.expedition.data.pouches
	check(Q.claim(m,"r10") and m.expedition.data.pouches==pouch+1,"어혼 주머니 지급")
	# 저장 실패 → 되돌림
	m.expedition.data.completed=[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15];pearl=m.pearl;pouch=m.expedition.data.pouches
	m.development_preview=true
	check(not Q.claim(m,"r15") and m.pearl==pearl and m.expedition.data.pouches==pouch and not Q.is_claimed("r15"),"저장 실패 시 되돌림")
	m.development_preview=false
	# 저장 후 다시 읽으면 받은 목록 유지
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("user://save.json"))
	check(d.get("quests",[]).has("g1") and d.get("quests",[]).has("r10"),"받은 과제가 저장됨")
	# 화면
	m.development_preview=true
	m.catch_counts={"a":[3,1,1,0,0]};m.expedition.data.completed=[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20]
	m.mailbox.opened=true;m.mailbox.tab=2;m.mailbox.quest_page=0
	if out!="":
		m.queue_redraw();await process_frame;await process_frame;await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("quests_p1.png"))
		m.mailbox.quest_page=5;m.queue_redraw();await process_frame;await process_frame;await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("quests_last.png"))
	check(m.mailbox.rects.get("tabs",[]).size()==3,"탭 3개")
	print("QUESTS_VERIFY failures=",failures)
	m.audio_feedback.dispose();m.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
