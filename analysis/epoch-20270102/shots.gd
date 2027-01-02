extends SceneTree
# 4번 낚시터 세 구역 화면 찍기. --script <이 파일> -- <나갈 폴더> <이름,이름…>. 그리기를 껐다 켜므로 --fixed-fps 60이 필요하다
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
		await fr(every);m.msg="";if m.S.get("phase","")=="fight":m.S.slack=0.0;m.S.tension=minf(45.0,m.S.tension);m.S.dist=clampf(m.S.dist,28.0,70.0)
		RenderingServer.render_loop_enabled=true;await RenderingServer.frame_post_draw;root.get_texture().get_image().save_jpg(out+"%s%03d.jpg"%[n,i],0.9);RenderingServer.render_loop_enabled=false
func zone(z:int)->void:
	m.epoch.opened=maxi(m.epoch.opened,z);m.epoch.zone=z;m.epoch.visited=m.epoch.opened;m.S={"phase":"idle"};m._layout();m._switch_scene("fish");m.trans={};m._layout();await fr(40)
func bite(sp:int,star:int,left:float)->void:
	m.S={"phase":"wait","star":star,"star0":star,"grade":0,"lf":1.0,"size":1,"sp":sp,"fakes":[],"bare":false,"bait_id":0,"owner":false,"owner_region":3,"biteAt":m.clock+left,"realUntil":m.clock+left+9,"fakeI":0,"biteBuzzed":false}
func hook()->void:
	m.S.phase="hook";m.S.pos=0.5;m.S.dir=1;m.S.pauseUntil=0.0;m.S.zc=0.5;m.S.barSp=0.0;m.S.hookStartedAt=m.clock;await fr(2);m.hook_tap();m.twist.plan=""
func fight(sp:int,star:int,owner:=false)->void:
	bite(sp,star,0.0);m.S.judge="GREAT";m.S.owner=owner;m.S.len=60.0;m.S.encounter_at=m.clock;m.start_fight();m.S.tut=false;m.twist.plan="";m.S.bt=99.0;m.S.dist=30.0;m.S.beh="swim"
func _go() -> void:
	var a:=OS.get_cmdline_user_args();if a.size()>0:out=a[0]
	if a.size()>1:want=a[1].split(",")
	seed(5);root.content_scale_size=Vector2i(270,660);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	var app=load("res://tests/valley_native_root.gd").new();root.add_child(app);await app._start()
	m=app.box.get_child(0).get_child(0);m.SET.vib=false;m.SET.sfx=0;m.SET.music=0;m.title_open=false;m.title_screen.root.hide();m.TUT.done=true;m.TUT.erase("tour");m.TUT.sky_seen=true;m.TUT.seen=m.BOOK_KEYS.duplicate();m.weather.fixed={"sky":0,"event":false};m.top_y=28;m.SET.fight_hints=9
	m.region_shop.unlocked=[0,1,2,3];m.rod_lv=3;m.rod_owned=3;m.active_region=3;m.gold=1234567;m.pearl=320;m.S={"phase":"idle"};m.environment.set_hour(11.0)
	var r=m.capture_robot;r.owned=true;r.enabled=true;r.speed=11;r.capacity=5
	for slot in 4:m.parts_owned.append(m.region_shop.part_key(3,slot))
	m.equipment.active_parts=[];for slot in 4:m.equipment.active_parts.append(m.region_shop.part_key(3,slot))
	m.epoch.gauge=[190.0,120.0,300.0]
	await zone(0);if on("z0"):await shot("z0")
	m.epoch.gauge=[250.0,170.0,300.0];m.epoch.step=[0,1,2];for q in 9:m.DEX[m.fish_key(200+q)]=[0]
	for q in 4:m.DEX[m.fish_key(220+q)]=[0]
	for z in [1,2]:
		var f:int=180+20*z;await zone(z);if on("z%d"%z):await shot("z%d"%z)
		if on("z%d_bite"%z):bite(f+18,3,1.3);await fr(3);m.S.biteAt=m.clock+0.9;await shot("z%d_bite"%z)
		if on("z%d_hook"%z):bite(f+14,2,-0.1);await hook();await fr(24);await shot("z%d_hook"%z)
		for q in [[18,3],[14,2],[4,1],[13,2],[9,1],[15,2]]:
			if on("z%d_f%d"%[z,q[0]]):fight(f+q[0],q[1]);await fr(50);await shot("z%d_f%d"%[z,q[0]])
		if on("z%d_card"%z):
			fight(f+14,2);await fr(5);m.S.dist=100.0;m.start_catch();var n:=0
			while m.S.phase!="result" and n<600:await fr(1);n+=1
			await fr(150);await shot("z%d_card"%z)
		if on("z%d_life"%z):m.S={"phase":"idle"};await film("z%d_life_"%z,120,2)
		if on("v%d"%z):bite(f+[0,17,18][z],3,2.4);await film("v%d_"%z,75,2);await hook();await film("v%db_"%z,130,2)
		if on("panel%d"%z):m.erosion.ui.opened=true;await fr(4);await shot("panel%d"%z);m.erosion.ui.shut()
		if on("dex%d"%z):m.personal_dex.open(m);await fr(10);await shot("dex%d"%z);m.personal_dex.selected=f+18;await fr(6);await shot("dex%d_b"%z);m.personal_dex.opened=false
		if on("own%d"%z) or on("own%d_film"%z):
			bite(f+19,4,0.0);m.S.judge="GREAT";m.S.owner=true;m.S.len=900.0;m.S.encounter_at=m.clock;m.S.phase="pre";m.S.t=0.0
			if on("own%d_film"%z):await film("own%d_"%z,170,2)
			else:
				await fr(48);await shot("own%d_a"%z);await fr(50);await shot("own%d_b"%z);var n:=0
				while m.S.phase!="fight" and n<400:await fr(1);n+=1
				m.S.bt=99.0;m.S.beh="swim";m.S.dist=45.0;await fr(60);await shot("own%d_c"%z)
	quit()
