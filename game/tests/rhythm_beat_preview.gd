extends SceneTree
func _initialize():call_deferred("run")
func capture(path:String)->void:
	await process_frame;await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
func run():
	var out:String=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(out)
	root.content_scale_size=Vector2i(270,540);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.size=Vector2i(540,1080)
	var ui:=CanvasLayer.new();ui.layer=10;root.add_child(ui)
	var text:=Node2D.new();text.set_script(load("res://text_layer.gd"));ui.add_child(text)
	var m=load("res://main.gd").new();m.text_layer=text;m.SET.sfx=0;m.SET.music=0;m.development_preview=true;root.add_child(m);await process_frame;m.set_process(false)
	m.title_open=false;m.title_screen.leaving=false;m.title_screen.root.hide();m.TUT.done=true
	m.active_region=3;m._switch_scene("fish");m.environment.show_scene(true)
	m.start_wait();m.S.star=2;m.S.sp=60+22;m.S.grade=0;m.start_fight();m.S.tut=false;m.S.lesson="";m.S.dist=40.0;m.S.tension=35.0;m.S.chaos=0.0;m.S.progress_bonus_factor=1.0
	m.rhythm.start(m);m.ui_clock=10.0
	var R=m.rhythm;var dt:=1.0/60.0;var shots:=[0.45,0.85,1.0,1.7,2.0,2.6,3.0]
	var taken:=0;var tapped:=[false,false,false,false]
	for f in 400:
		var e:float=R.elapsed(m)
		for i in 4:
			if i!=2 and not tapped[i] and e>=R.target(m,i)+(0.0 if i<3 else 0.05):tapped[i]=true;R.on_press(m,true)
		if taken<shots.size() and e>=shots[taken]:
			print("shot e=",e," cur=",R.current(m)," J=",m.S.beatJ," beh=",m.S.beh);m.queue_redraw();await capture(out.path_join("beat-%02d.png"%taken));taken+=1
		m.clock+=dt;m.update_fight(dt);m.holding=true
		if m.S.beh!="beat":break
	m.audio_feedback.dispose();m.queue_free();await process_frame
	print("RHYTHM_BEAT_PREVIEW shots=",taken);quit()
