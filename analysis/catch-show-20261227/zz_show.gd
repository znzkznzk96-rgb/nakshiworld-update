extends SceneTree
# 잡은 뒤 연출을 시간마다 찍는다: -- <폴더> <종> <별> <등급> <크기배> <기록> <단계 시각들...> (m1.0 = 재는 화면 1.0초, c0.5 = 카드 0.5초)
var m
func _init() -> void: _go.call_deferred()
func _go() -> void:
	var A:=OS.get_cmdline_user_args();var dir:=A[0]
	root.content_scale_size=Vector2i(270,540);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	var app=load("res://tests/valley_native_root.gd").new();root.add_child(app);await app._start()
	m=app.box.get_child(0).get_child(0);m.top_y=28.0;m.development_preview=true;m.SET.vib=false;m.SET.sfx=0;m.SET.music=0;m.title_open=false;m.title_screen.root.hide();m.TUT.done=true;m.TUT.erase("tour");m.TUT.seen=m.BOOK_KEYS.duplicate();m.TUT.boss=true
	var sp:=int(A[1]);var st:=int(A[2]);var g:=int(A[3]);var lf:=float(A[4]);var rec:=A[5]
	m._switch_scene("fish");m.active_region=sp/20;m._layout();m.bg_node.show();m.environment.show_scene(true);m.environment.set_hour(11.0)
	var L:float=m.FISH_LEN[sp]*lf;m.bag_lv=1
	m.S={"phase":"catch","ok":true,"sp":sp,"star":st,"grade":g,"lf":lf,"len":L,"weight":m.W_BASE[st]*pow(lf,3)*m.W_GRADE[g],"persona":"느긋함","judge":"PERFECT","newRec":rec!="0","prevRec":L*(0.82 if rec=="1" else 1.1 if rec=="0" else 0.0),"rank":["B","A","S"][mini(2,g)],"rankGold":int(OS.get_environment("GOLD")) if OS.get_environment("GOLD")!="" else 120,"extras":[],"netEnd":2.68,"catchEnd":99.0,"t":2.68,"beh":"swim","size":1}
	if rec=="5":m.S.extras=[["pouch","어혼 주머니 +1",Color.WHITE],["pearl_s","진주 +2",Color.WHITE],["coin_s","쌍걸이 한 마리 더 +1.2만",Color.WHITE],["coin_s","신전의 축복 +300",Color.WHITE],["soul","마도서 · 비늘조각 +1",Color.WHITE],["star","별의 사도 · 등급 UP!",Color.WHITE]]
	if rec=="2":m.S.extras=[["coin_s","황금 물고기 +5,400",Color("ffdf6a")],["pearl_s","균열을 넘어온 물고기 +2",Color("e0c0ff")]]
	if rec=="3":m.S.chest=true;m.S.guest=true;m.S.extras=[["coin_s","보물상자 +"+(OS.get_environment("BOX") if OS.get_environment("BOX")!="" else "1.2만"),Color("ffd45a")],["pearl_s","균열을 넘어온 물고기 +2",Color("e0c0ff")],["coin_s","신전의 축복 +300",Color("ffe08a")]]
	if rec=="4":
		m.rooms.active=true;m.active_region=5;m._layout();m.S.newRec=false;m.rooms.last_gain=18;m.rooms.gauge=64.0
	m.catch_counts[m.fish_key(sp)]=[11,1,0,0,0];m.catch_show.begin(m);m.catch_show.first=rec in ["2","3","5"]
	if OS.get_environment("FULL")=="1":
		m.equipment.active_parts=["float","hook","line","reel"];m.region_shop.unlocked=[0,1,2,3,4,5];m.progression.owner_gauge[sp/20]=62.0;m.expedition.data.battle={"round":3,"progress":44.0,"status":"running","party":[]};m.weather.live=true;m.tip_txt="보관통이 가득! 마을에 가서 팔거나 수족관에 넣어요";m.tip_t=9.0
		print("전설의 표시 ",m.owner_ui.visible(m)," ",m.expedition.fishing_strip_visible(m))
	var tour:=OS.get_environment("TOUR")=="1"
	if tour:m.TUT.tour=0;m.TUT.tour_v=2;m.TUT.erase("tour_caught");m.tour.force=true;m.S.tutFish=true;m.S.rank="";m.catch_counts.clear()
	var tapped:=false
	var want:Array=A.slice(6);var k:=0;var step:=1.0/60;var t:=0.0;var mode:="m";DirAccess.make_dir_recursive_absolute(dir)
	m.set_process(false)
	while k<want.size():
		var w:String=want[k];var at:=float(w.substr(1))
		if w[0] in ["k","r"] and w[0]!=mode:
			mode=w[0];t=0.0
			m.development_preview=false
			if mode=="k":m.keep_fish()
			else:m.release_fish()
		if w[0]!=mode:mode=w[0];t=0.0;m.S.phase="result" if mode=="c" else "catch";m.S.catchEnd=2.68+m.catch_show.MEASURE.span(m)
		t+=step;m.ui_clock+=step;m.clock+=step
		if mode=="m":m.S.t=2.68+t
		elif mode=="c":m.result_t=t
		if tour:
			m.tour.update(m,step)
			if mode=="c" and OS.get_environment("TAP")!="" and t>float(OS.get_environment("TAP")) and not tapped:tapped=true;print("표시 누름 ",m.tour.intercept(m,Vector2(196,m.ui_rects.rel.get_center().y))," ",m.result_t);t=m.result_t
		m.queue_redraw()
		if t+0.0001>=at:
			await process_frame;m.queue_redraw();await process_frame;m.queue_redraw();await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png("%s/%02d_%s.png"%[dir,k,w]);k+=1
		else:await process_frame
	quit()
