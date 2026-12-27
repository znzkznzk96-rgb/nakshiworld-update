extends SceneTree
# 잡은 뒤 연출 모음 영상(소리 포함): -- <장면들 a:b:...> 장면 = 종,별,등급,크기배,기록,카드초,도장,고르기(k|r|-),시각,덤(0|1|2)
var m
var dt:=1.0/30
func _init() -> void: _go.call_deferred()
func _go() -> void:
	root.content_scale_size=Vector2i(270,540);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
	var app=load("res://tests/valley_native_root.gd").new();root.add_child(app);await app._start()
	m=app.box.get_child(0).get_child(0);m.top_y=28.0;m.development_preview=true;m.SET.vib=false;m.SET.sfx=1.0;m.SET.music=0;m.title_open=false;m.title_screen.root.hide();m.TUT.done=true;m.TUT.erase("tour");m.TUT.seen=m.BOOK_KEYS.duplicate();m.TUT.boss=true
	m._switch_scene("fish");m.gold=12480;m.pearl=36;m.set_process(false);m.bag_lv=3
	for p in root.find_children("*","AudioStreamPlayer",true,false):p.stop()
	print("필름 시작 ",Engine.get_frames_drawn())
	for one in OS.get_cmdline_user_args()[0].split(":"):
		var A:PackedStringArray=one.split(",");await _scene(A)
	print("필름 끝 ",Engine.get_frames_drawn());quit()
func _tick() -> void:m.ui_clock+=dt;m.clock+=dt;m.queue_redraw();await process_frame
func _scene(A:PackedStringArray) -> void:
	var sp:=int(A[0]);var st:=int(A[1]);var g:=int(A[2]);var lf:=float(A[3]);var rec:=A[4];m.active_region=sp/20;m._layout();m.bg_node.show();m.environment.show_scene(true);m.environment.set_hour(float(A[8]))
	var L:float=m.FISH_LEN[sp]*lf;m.bag=[];m.catch_counts[m.fish_key(sp)]=[11,1,0,0,0]
	m.S={"phase":"catch","ok":true,"sp":sp,"star":st,"grade":g,"lf":lf,"len":L,"weight":m.W_BASE[st]*pow(lf,3)*m.W_GRADE[g],"persona":["느긋함","끈질김","날쌤"][sp%3],"judge":"PERFECT","newRec":rec!="0","prevRec":L*(0.86 if rec=="1" else 1.1 if rec=="0" else 0.0),"rank":A[6] if A[6]!="-" else "","rankGold":m.fish_price(sp,st,g,lf)/20,"extras":[],"netEnd":2.68,"t":2.45,"beh":"swim","size":1}
	if A[9]=="1":m.S.extras=[["coin_s","신전의 축복 +300",Color.WHITE]]
	if A[9]=="2":m.S.extras=[["coin_s","보물상자 +1,200",Color.WHITE]];m.S.chest=true
	m.S.catchEnd=2.68+m.catch_show.MEASURE.span(m);m.catch_show.begin(m);m.catch_show.first=rec=="2";m.anim_name="net";m.anim_t=99.0
	var quick:=A[5].begins_with("!")      # !초 = 재는 화면을 건너뛰고 카드만
	if quick:m.S.t=m.S.catchEnd
	while m.S.t<m.S.catchEnd:m.S.t+=dt;await _tick()
	m.S.phase="result";m.result_t=0.0;m.set_anim("idle");var hold:=float(A[5].trim_prefix("!"))
	while m.result_t<hold:m.result_t+=dt;await _tick()
	if A[7]!="-":
		m.development_preview=false
		if A[7]=="k":m.keep_fish()
		else:m.release_fish()
		m.development_preview=true;m.tip_t=0.0
		for i in 42:await _tick()
	else:m.S={"phase":"idle"}
