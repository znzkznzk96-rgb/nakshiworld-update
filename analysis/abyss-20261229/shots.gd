extends SceneTree
# 5번 낚시터 세 구역 화면 찍기. --script <이 파일> -- <나갈 폴더> <이름,이름…>. 그리기를 껐다 켜므로 --fixed-fps 60이 필요하다
var m
var out:="/tmp/ez/ab/"
var want:PackedStringArray=[]
func _init() -> void: _go.call_deferred()
func fr(n:=2)->void:
	for i in n:await process_frame
func on(n:String)->bool:return want.is_empty() or n in want
func shot(n:String)->void:
	RenderingServer.render_loop_enabled=true;await fr(3);await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(out+n+".png");RenderingServer.render_loop_enabled=false
func film(n:String,count:int,every:=3)->void:
	for i in count:
		await fr(every);m.msg="";if m.S.get("phase","")=="fight":m.S.slack=0.0;m.S.tension=minf(45.0,m.S.tension);m.S.dist=maxf(28.0,m.S.dist)
		RenderingServer.render_loop_enabled=true;await RenderingServer.frame_post_draw;root.get_texture().get_image().save_jpg(out+"%s%03d.jpg"%[n,i],0.9);RenderingServer.render_loop_enabled=false
func zone(z:int)->void:
	m.abyss.opened=maxi(m.abyss.opened,z);m.abyss.zone=z;m.abyss.visited=m.abyss.opened;m.S={"phase":"idle"};m._layout();m._switch_scene("fish");m.trans={};m._layout();await fr(40)
func bite(sp:int,star:int,left:float)->void:
	m.S={"phase":"wait","star":star,"star0":star,"grade":0,"lf":1.0,"size":1,"sp":sp,"fakes":[],"bare":false,"bait_id":0,"owner":false,"owner_region":4,"biteAt":m.clock+left,"realUntil":m.clock+left+9,"fakeI":0,"biteBuzzed":false}
func fight(sp:int,star:int,owner:=false)->void:
	bite(sp,star,0.0);m.S.judge="GREAT";m.S.owner=owner;m.S.len=60.0;m.S.encounter_at=m.clock;if sp>=180:m.rift_art.huge=sp
	m.start_fight();m.S.tut=false;m.twist.plan="";m.S.bt=99.0;m.S.dist=30.0;m.S.beh="swim"
func _go() -> void:
	var a:=OS.get_cmdline_user_args();if a.size()>0:out=a[0]
	if a.size()>1:want=a[1].split(",")
	seed(5);root.content_scale_size=Vector2i(270,660);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	var app=load("res://tests/valley_native_root.gd").new();root.add_child(app);await app._start()
	m=app.box.get_child(0).get_child(0);m.SET.vib=false;m.SET.sfx=0;m.SET.music=0;m.title_open=false;m.title_screen.root.hide();m.TUT.done=true;m.TUT.erase("tour");m.TUT.sky_seen=true;m.TUT.seen=m.BOOK_KEYS.duplicate();m.weather.fixed={"sky":0,"event":false};m.top_y=28;m.SET.fight_hints=9
	m.region_shop.unlocked=[0,1,2,3,4];m.rod_lv=4;m.rod_owned=4;m.active_region=4;m.gold=1234567;m.pearl=320;m.S={"phase":"idle"};m.environment.set_hour(11.0)
	var r=m.capture_robot;r.owned=true;r.enabled=true;r.speed=11;r.capacity=5
	for slot in 4:m.parts_owned.append(m.region_shop.part_key(4,slot))
	m.equipment.active_parts=[];for slot in 4:m.equipment.active_parts.append(m.region_shop.part_key(4,slot))
	m.abyss.gauge=[190.0,120.0,300.0]
	await zone(0);if on("z0"):await shot("z0")
	m.abyss.gauge=[300.0,170.0,300.0];m.abyss.step=[0,1,1];for q in 9:m.DEX[m.fish_key(160+q)]=[0]
	for q in 4:m.DEX[m.fish_key(180+q)]=[0]
	await zone(1);if on("z1"):await shot("z1")
	if on("z1_bite"):bite(174,2,1.3);await fr(3);m.S.biteAt=m.clock+0.9;await shot("z1_bite")
	if on("z1_fight"):fight(176,2);await fr(50);await shot("z1_fight")
	if on("z1_fight2"):fight(168,1);await fr(50);await shot("z1_fight2")
	if on("f1"):bite(178,3,2.4);await film("f1_",60)
	if on("v1"):bite(176,2,2.4);await film("v1_",75,2);m.S.phase="hook";m.S.pos=0.5;m.S.dir=1;m.S.pauseUntil=0.0;m.S.zc=0.5;m.S.barSp=0.0;m.S.hookStartedAt=m.clock;await fr(2);m.hook_tap();m.twist.plan="";await film("v1b_",130,2)
	await zone(2);if on("z2"):await shot("z2")
	if on("z2_pass"):bite(198,3,1.7);await fr(3);await shot("z2_pass")
	if on("z2_bite"):bite(198,3,-0.4);m.S.phase="hook";m.S.pos=0.3;m.S.dir=1;m.S.pauseUntil=0.0;m.S.zc=0.5;m.S.barSp=0.0;m.S.hookStartedAt=m.clock;await fr(6);await shot("z2_bite")
	if on("z2_lurch"):bite(198,3,-0.4);m.S.phase="hook";m.S.pos=0.5;m.S.dir=1;m.S.pauseUntil=0.0;m.S.zc=0.5;m.S.barSp=0.0;m.S.hookStartedAt=m.clock;await fr(3);m.hook_tap();await fr(6);await shot("z2_lurch")
	if on("z2_fight"):fight(198,3);await fr(50);await shot("z2_fight")
	if on("z2_fight2"):fight(195,2);await fr(50);await shot("z2_fight2")
	if on("z2_fight3"):fight(180,2);await fr(50);await shot("z2_fight3")
	if on("v2"):bite(198,3,3.4);await film("v2_",105,2);m.S.phase="hook";m.S.pos=0.5;m.S.dir=1;m.S.pauseUntil=0.0;m.S.zc=0.5;m.S.barSp=0.0;m.S.hookStartedAt=m.clock;await fr(2);m.hook_tap();m.twist.plan="";await film("v2b_",160,2)
	if on("f2"):fight(195,2);m.S.bt=0.0;await film("f2_",90)
	for w in [[1,179,"own1"],[2,199,"own2"]]:
		if not on(w[2]) and not on(w[2]+"_film"):continue
		await zone(w[0]);bite(w[1],4,0.0);m.S.judge="GREAT";m.S.owner=true;m.S.owner_region=4;m.S.len=900.0;m.S.encounter_at=m.clock;if w[1]>=180:m.rift_art.huge=w[1]
		m.S.phase="pre";m.S.t=0.0
		if on(w[2]+"_film"):await film(w[2]+"_",150,2)
		else:
			await fr(48);await shot(w[2]+"_a");await fr(60);await shot(w[2]+"_b");var n:=0
			while m.S.phase!="fight" and n<400:await fr(1);n+=1
			m.S.bt=99.0;m.S.beh="swim";m.S.dist=45.0;await fr(60);await shot(w[2]+"_c")
	await zone(2)
	if on("robot"):r.opened=true;await fr(5);await shot("robot");r.opened=false
	if on("panel"):m.abyss.ui.opened=true;await fr(5);await shot("panel");m.abyss.opened=0;m.abyss.zone=0;m._layout();await fr(3);await shot("panel_locked");m.abyss.ui.shut();m.abyss.opened=2;await zone(2)
	if on("dex"):m.personal_dex.open(m);await fr(40);await shot("dex");m.personal_dex.selected=183;await fr(30);await shot("dex_detail");m.personal_dex.opened=false
	if on("card"):fight(198,3);m.S.dist=100.0;m.start_catch();await fr(560);await shot("card")
	if on("card1"):await zone(1);fight(176,2);m.S.dist=100.0;m.start_catch();await fr(560);await shot("card1")
	if on("aqua"):
		for i in 3:m.aqua[i]={"sp":[176,198,168][i],"star":1,"star0":0,"grade":0,"len":30.0,"w":50.0,"price":900}
		m.bag=[];for sp in [160,165,172,180,185,192]:m.bag.append({"sp":sp,"star":2,"star0":0,"grade":0,"len":30.0,"w":50.0,"price":m.fish_price(sp,1,0,1.0),"shoulder":false})
		m._switch_scene("village");m.trans={};m.market_open=true;await fr(60);await shot("market");m.market_open=false;m.V.shop="";m.V.open_shop(m,"aqua");await fr(60);await shot("aqua")
	if on("guide"):
		m.guide.opened=true;m.guide.tab=2;m.guide.change_screen("topics");await fr(50);await shot("guide");m.guide.topic=5;m.guide.change_screen("article");await fr(50);await shot("guide2");m.guide.scroll=m.guide.maximum();await fr(20);await shot("guide3")
	print("끝");quit()
