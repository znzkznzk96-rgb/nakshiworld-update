extends SceneTree
# 몸짓 도감 목록과 카드를 폰 크기 두 가지로 그려 본다
func _initialize()->void:call_deferred("run")
func shot(m,path:String)->void:
	m.queue_redraw();await process_frame;await process_frame;await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(path)
func run()->void:
	var out:String=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(out)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.content_scale_size=Vector2i(270,540);root.size=Vector2i(540,1080)
	var app=load("res://tests/valley_native_root.gd").new();root.add_child(app);await app._start()
	var m=app.box.get_child(0).get_child(0);m.development_preview=true;m.SET.sfx=0;m.SET.music=0;m.set_process(false);m.title_open=false;m.TUT.done=true;m.TUT.seen=m.BOOK_KEYS.duplicate();m.trans={};m.S={"phase":"idle","sp":6};m.settings_open=true;m.set_view="book"
	for h in [540,660]:
		root.content_scale_size=Vector2i(270,h);root.size=Vector2i(540,h*2);await process_frame;app._fit();await shot(m,out.path_join("list_%d.png"%h))
		for key in ["tell","shake","tug"]:m.open_card(key,"book");m.ui_clock+=3.0;await shot(m,out.path_join("%s_%d.png"%[key,h]));m.close_card(true)
	m.audio_feedback.dispose();app.queue_free();await process_frame
	print("BODY_BOOK_TELEGRAPH_PREVIEW failures=[]");quit()
