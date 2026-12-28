extends SceneTree
# 소개 영상 찍기: 30장/초로 한 장씩 저장한다(--fixed-fps 30)
var m
var n:=0
func _init() -> void: _go.call_deferred()
func fr(k:=2)->void:
	RenderingServer.render_loop_enabled=false
	for i in k:await process_frame
	RenderingServer.render_loop_enabled=true
func cut(sec:float,each=null)->void:
	for i in int(sec*30):
		if each!=null:each.call(i)
		await RenderingServer.frame_post_draw;root.get_texture().get_image().save_jpg("/tmp/ez/film/%05d.jpg"%n,.93);n+=1
		await process_frame
func zone(z:int)->void:
	m.erosion.opened=2;m.erosion.zone=z;m.erosion.visited=2;m.S={"phase":"idle"};m._layout();m._switch_scene("fish");m.trans={};m._layout();await fr(50)
func fish(sp:int,star:int,z:int)->void:
	m.S={"phase":"wait","star":maxi(star,z),"star0":star,"grade":0,"lf":1.0,"size":1,"sp":sp,"judge":"GREAT","owner":false,"len":30.0,"biteAt":m.clock,"realUntil":m.clock+9};m.start_fight();m.S.tut=false;m.twist.plan="";m.S.dist=35.0
func calm(_i)->void:
	m.S.dist=clampf(float(m.S.get("dist",35.0)),30.0,70.0);m.S.tension=clampf(float(m.S.get("tension",30.0)),20.0,55.0);m.S.slack=0.0;m.holding=m.moves.want(m.S)=="hold"
func _go() -> void:
	seed(9);root.content_scale_size=Vector2i(270,660);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	var app=load("res://tests/valley_native_root.gd").new();root.add_child(app);await app._start()
	m=app.box.get_child(0).get_child(0);m.SET.vib=false;m.SET.sfx=0;m.SET.music=0;m.title_open=false;m.title_screen.root.hide();m.TUT.done=true;m.TUT.erase("tour");m.TUT.sky_seen=true;m.TUT.seen=m.BOOK_KEYS.duplicate();m.TUT.tiers={"glitch":3};m.weather.fixed={"sky":0,"event":false};m.top_y=28;m.SET.fight_hints=9;m.SET.reel_hints=9
	m.region_shop.unlocked=[0,1,2];m.rod_lv=2;m.rod_owned=2;m.active_region=2;m.gold=1234567;m.environment.set_hour(11.0)
	var r=m.capture_robot;r.owned=true;r.enabled=true;r.speed=11;r.capacity=5;r.precision=4
	m.erosion.gauge=[200.0,200.0,300.0];m.erosion.step=[0,2,2]
	await zone(0);r.job=r.make_fish(m);r.job.sp=54;r.job.star=2;r.progress=3600.0/r.RATES[r.speed]-3.0;await cut(5.0)
	await zone(1);r.job=r.make_fish(m);r.job.sp=132;r.progress=36.0;await cut(3.0)
	fish(134,2,1);await cut(2.5,calm)
	await zone(2);await cut(2.5)
	fish(142,0,2);m.S.beh="swim";m.S.bt=0.6;await cut(0.4,calm);m.moves.begin(m,"glitch");m.S.tier=2;await cut(5.0,calm)
	m.S={"phase":"idle"};await fr(5);fish(158,3,2);m.erosion.ui.tear(m,"오류! ★4");await cut(2.5,calm)
	print("끝 ",n);quit()
