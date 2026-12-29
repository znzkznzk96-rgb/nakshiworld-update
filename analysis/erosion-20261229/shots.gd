extends SceneTree
# 침식 구역 화면 찍기. 그리기를 껐다 켜므로 --fixed-fps 60이 필요하다. GPU 파티클을 쓰게 되면 이 스위치를 지운다
var m
var out:="/tmp/ez/e/"
func _init() -> void: _go.call_deferred()
func fr(n:=2)->void:
	for i in n:await process_frame
func shot(n:String)->void:
	RenderingServer.render_loop_enabled=true;await fr(3);await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(out+n+".png");RenderingServer.render_loop_enabled=false
func zone(z:int)->void:
	m.erosion.opened=maxi(m.erosion.opened,z);m.erosion.zone=z;m.erosion.visited=m.erosion.opened;m.S={"phase":"idle"};m._layout();m._switch_scene("fish");m.trans={};m._layout();await fr(40)
func fish(sp:int,star:int,z:int)->void:
	m.S={"phase":"wait","star":maxi(star,z),"star0":star,"grade":1,"lf":1.0,"size":1,"sp":sp,"judge":"GREAT","owner":false,"len":30.0,"biteAt":m.clock,"realUntil":m.clock+9};m.start_fight();m.S.tut=false;m.twist.plan="";m.S.bt=99.0;m.S.dist=30.0
func _go() -> void:
	var a:=OS.get_cmdline_user_args();if a.size()>0:out=a[0]
	seed(5);root.content_scale_size=Vector2i(270,660);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	var app=load("res://tests/valley_native_root.gd").new();root.add_child(app);await app._start()
	m=app.box.get_child(0).get_child(0);m.SET.vib=false;m.SET.sfx=0;m.SET.music=0;m.title_open=false;m.title_screen.root.hide();m.TUT.done=true;m.TUT.erase("tour");m.TUT.sky_seen=true;m.TUT.seen=m.BOOK_KEYS.duplicate();m.weather.fixed={"sky":0,"event":false};m.top_y=28;m.SET.fight_hints=9
	m.region_shop.unlocked=[0,1,2];m.rod_lv=2;m.rod_owned=2;m.active_region=2;m.gold=1234567;m.S={"phase":"idle"};m.environment.set_hour(11.0)
	var r=m.capture_robot;r.owned=true;r.enabled=true;r.speed=11;r.capacity=5
	for slot in 4:m.parts_owned.append(m.region_shop.part_key(2,slot))
	m.equipment.active_parts=[];for slot in 4:m.equipment.active_parts.append(m.region_shop.part_key(2,slot))
	await zone(0);m.erosion.gauge=[130.0,0.0,0.0];await shot("z0")
	m.erosion.gauge=[200.0,170.0,300.0];m.erosion.step=[0,2,2];for q in 9:m.DEX[m.fish_key(120+q)]=[0]
	for q in 4:m.DEX[m.fish_key(140+q)]=[0]
	await zone(1);m.erosion.visited=0;await shot("z1");m.erosion.visited=1
	fish(132,1,1);m.S.beh="swim";await fr(50);await shot("z1_fight")
	await zone(2);await shot("z2")
	fish(142,0,2);m.S.beh="swim";await fr(50);await shot("z2_fight")
	m.moves.act(m,"glitch");m.S.tier=2;m.S.bt=9.0;await fr(8);await shot("glitch_hold")
	var n:=0
	while not m.moves.glitching(m.S) and n<200:m.S.dist=30.0;m.S.tension=30.0;await fr(1);n+=1
	await fr(8);await shot("glitch_break");await fr(26);await shot("glitch_after")
	fish(158,3,2);m.erosion.ui.tear(m,"오류! ★4");await fr(8);await shot("tear")
	m.S={"phase":"idle"};r.opened=true;await fr(5);await shot("robot");r.opened=false
	m.erosion.ui.opened=true;await fr(5);await shot("panel");m.erosion.opened=0;m.erosion.zone=0;await fr(3);await shot("panel_locked");m.erosion.ui.shut();m.erosion.opened=2;m.erosion.zone=2
	m.personal_dex.open(m);await fr(40);await shot("dex")
	m.personal_dex.selected=140;await fr(30);await shot("dex_detail");m.personal_dex.opened=false
	fish(152,1,2);m.S.dist=100.0;m.start_catch();await fr(330);await shot("card")
	m.S={"phase":"idle"};m.erosion.zone=1;m.environment.set_hour(22.0);await zone(1);await shot("z1_night")
	for i in 3:m.aqua[i]={"sp":[132,151,124][i],"star":1,"star0":0,"grade":0,"len":30.0,"w":50.0,"price":900}
	m.bag=[];for sp in [120,125,132,140,145,152]:m.bag.append({"sp":sp,"star":2,"star0":0,"grade":0,"len":30.0,"w":50.0,"price":m.fish_price(sp,1,0,1.0),"shoulder":false})
	m._switch_scene("village");m.trans={};m.V.shop="market";await fr(30);await shot("market");m.V.shop="aqua";await fr(30);await shot("aqua")
	print("끝");quit()
