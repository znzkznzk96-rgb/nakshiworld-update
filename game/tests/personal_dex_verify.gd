extends SceneTree
var failures: Array=[]
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var m=load("res://main.gd").new();m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame;m.set_process(false);m.title_open=false;m.TUT.done=true
	var d=m.personal_dex;d.restore({});m.DEX={m.fish_key(1):[0,4]};m.REC={m.fish_key(1):45.0}
	check(d.best(m,1,"grade")=={"grade":4,"legacy":true},"legacy highest grade preserved without fabricated specimen")
	check(d.best(m,1,"length")=={"len":45.0,"legacy":true} and d.best(m,1,"weight").is_empty(),"legacy length retained and weight unknown")
	d.observe(1,3,35,0.4,"2026-10-23");d.observe(1,1,47,0.8,"2026-10-24");d.observe(1,2,40,1.0,"2026-10-25")
	check(d.best(m,1,"grade").get("legacy",false),"new lower grade cannot replace old highest")
	check(d.best(m,1,"length").grade==1 and d.best(m,1,"weight").grade==2,"separate best specimens")
	d.observe(1,4,36,0.7,"2026-10-26")
	check(not d.best(m,1,"grade").has("legacy") and d.best(m,1,"grade").date=="2026-10-26","equal legacy grade acquires known new specimen")
	d.observe(5,1,13,0.03,"2026-10-26");d.observe(20,2,15,0.05,"2026-10-26")
	check(d.records.has(m.fish_key(5)) and d.records.has(m.fish_key(20)),"same species name in separate regions stays separate")
	var saved: Dictionary=d.serialize();m._save_game();d.restore({});m._load_game()
	check(d.serialize()==saved,"new records survive save round trip")
	m.bag=[];m.aqua=[null,null,null];m._save_game();m._load_game()
	check(d.serialize()==saved,"records independent of held and displayed fish")
	m.development_preview=true;m.bait=10;m.start_wait();m.S.sp=2;m.S.star=0;m.S.grade=1;m.S.lf=1.0;m.S.len=5.0;m.start_catch()
	var count: Array=m.fish_counts(2).duplicate();var once: Dictionary=d.serialize();m.start_catch()
	check(m.fish_counts(2)==count and d.serialize()==once,"duplicate completion does not duplicate record")
	d.open(m);d.draw(m,480);check(d.rows_total==20 and d.rects.fish.size()<20,"20 species in scrollable list on short screen")
	d.press(m,d.rects.fish[1][0].get_center());d.draw(m,480)
	check(d.selected==1 and d.rects.tabs.is_empty(),"species opens simultaneous record cards")
	check(m.text_items.any(func(it):return str(it[2])=="최대 무게"),"weight record visible without switching")
	d.press(m,d.rects.back.get_center());check(d.selected==-1,"return to collection")
	m.scene="fish";m.S={"phase":"idle"};m.clock=10;m._process(.03);check(m.clock==10,"dex modal pauses fishing")
	d.press(m,d.rects.close.get_center());check(not d.opened,"close works")
	# 낚시터 메뉴에서 도감을 고른 손가락이(가짜 마우스 다음에 손가락 사건이 온다) 방금 열린 도감의 칸까지 누르지 않는다
	d.open(m);d.draw(m,660);var under: Vector2=d.rects.fish[1][0].get_center();d.shut(m);m.menu_open=true
	var items: Array=[];for i in 6:items.append(Rect2(under-Vector2(20,20),Vector2(40,40)) if i==2 else Rect2(-90,-90,1,1))
	m.ui_rects["m_items"]=items
	for on in [true,false]:
		var mouse:=InputEventMouseButton.new();mouse.device=-1;mouse.button_index=MOUSE_BUTTON_LEFT;mouse.pressed=on;mouse.position=under+Vector2(m.ox,0);m._unhandled_input(mouse)
		var finger:=InputEventScreenTouch.new();finger.pressed=on;finger.position=mouse.position;m._unhandled_input(finger)
	check(d.opened and d.selected<0 and not m.menu_finger,"the finger that opens the dex does not pick a fish");d.shut(m)
	d.restore({"records":{"r0_s01":{"weight":{"grade":3,"len":10,"w":-1}}}});check(d.records.is_empty(),"invalid saved specimen ignored")
	m.audio_feedback.dispose();m.queue_free();await process_frame
	print("PERSONAL_DEX_VERIFY failures=",failures);quit(0 if failures.is_empty() else 1)
