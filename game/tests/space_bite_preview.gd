extends SceneTree
func _initialize():call_deferred("run")
func capture(path:String)->void:
	await process_frame;await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
func run():
	var out:String=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(out)
	root.content_scale_size=Vector2i(270,660);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.size=Vector2i(540,1320)
	var ui:=CanvasLayer.new();ui.layer=10;root.add_child(ui)
	var text:=Node2D.new();text.set_script(load("res://text_layer.gd"));ui.add_child(text)
	var m=load("res://main.gd").new();m.text_layer=text;m.SET.sfx=0;m.SET.music=0;m.development_preview=true;root.add_child(m);await process_frame;m.set_process(false)
	m.title_open=false;m.title_screen.leaving=false;m.title_screen.root.hide();m.TUT.done=true
	m.active_region=4;m._layout();m.environment.show_scene(true);m.start_wait();m.S.star=3;m.S.size=3;m.S.sp=117;m.S.fakes=[];m.clock=10.0;m.S.biteAt=10.0;m.S.realUntil=19.0
	var z=[1.0,0.8,0.62,0.55];var b=[1.0,1.8,2.9,3.4]
	for i in 4:
		m.angler_zoom=z[i];m.bite_big=b[i];m.clock=10.0+i*0.06;m.queue_redraw();await capture(out.path_join("bite-%d.png"%i))
	# logic: _process drives zoom toward the target only in region 5 for star>=3 inside the bite window
	m.set_process(true);m.active_region=5;m.angler_zoom=1.0;m.bite_big=1.0;m.clock=10.0;m.S.phase="wait"
	for i in 12:m._process(0.05);m.clock=10.0+i*0.05
	var shrunk=m.angler_zoom;var big=m.bite_big
	m.S.phase="idle";m.clock=11.0
	for i in 40:m._process(0.05)
	print("SPACE_BITE zoom_in_window=",snappedf(shrunk,0.01)," big=",snappedf(big,0.01)," after_fight=",m.angler_zoom," ",m.bite_big)
	m.S.star=2;m.S.phase="wait";m.clock=10.5;for i in 20:m._process(0.05)
	print("SPACE_BITE star3_unchanged=",m.angler_zoom)
	quit(0)
