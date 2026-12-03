extends SceneTree
func _initialize() -> void: call_deferred("run")
func capture(m,out: String,name: String) -> void:
	m.queue_redraw();await process_frame;await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))
func run() -> void:
	var out: String=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(out)
	root.content_scale_size=Vector2i(270,540);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.size=Vector2i(540,1080)
	var ui:=CanvasLayer.new();ui.layer=10;root.add_child(ui)
	var txt:=Node2D.new();txt.set_script(load("res://text_layer.gd"));ui.add_child(txt)
	var m=load("res://main.gd").new();m.text_layer=txt;m.SET.sfx=0;m.SET.music=0;m.development_preview=true;root.add_child(m);await process_frame;m.set_process(false)
	m.title_open=false;m.title_screen.leaving=false;m.title_screen.root.hide();m.TUT.done=true;m.scene="fish";m.active_region=3;m.environment.show_scene(true)
	m.TUT.seen=m.BOOK_KEYS.duplicate()
	m.settings_open=true;m.set_view="book"
	for key in ["beat","storm"]:
		for t in [0.3,1.6,2.4,3.0]:
			m.open_card(key,"book");m.lesson_clock=m.ui_clock-t-0.9;m.ui_clock+=0.0
			await capture(m,out,"card_%s_%d"%[key,int(t*10)])
	m.close_card(true);m.settings_open=true;m.set_view="book"
	await capture(m,out,"book")
	print("CARD_PREVIEW done");quit()
