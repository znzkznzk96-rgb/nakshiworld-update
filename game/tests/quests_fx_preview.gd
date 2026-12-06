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
	var Q=m.quest_panel.quests;var P=m.quest_panel
	m.development_preview=false;m.pearl=40
	m.catch_counts={"r0:s00":[3,1,1,0,0]}
	Q.daily={"d":Q.today(),"picks":["fish20","rare3","uni1"],"base":{"fish":0,"rare":0,"uni":0,"dex":0,"pull":0,"run":0},"claimed":[]}
	m.catch_counts={"r0:s00":[30,5,2,0,0]}
	P.opened=true;P.tab=0
	for i in 3:await process_frame
	m.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
	var first:Rect2=P.rects.claims[0][0]
	m.spend_fx.on_tap(m,InputEventMouseButton.new())
	P.press(m,first.get_center())
	var old:int=m.pearl
	print("FX pearl ",old," fx=",m.spend_fx.fx.size()," shown=",m.spend_fx.shown(m,"pearl",m.pearl))
	for k in 3:
		m.ui_clock+=0.18;m.queue_redraw();await process_frame;await process_frame;await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("fx%d.png"%k))
		print("shown ",m.spend_fx.shown(m,"pearl",m.pearl))
	m.audio_feedback.dispose();m.queue_free();await process_frame;quit(0)
