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
	m.title_open=false;m.title_screen.leaving=false;m.title_screen.root.hide();m.TUT.done=true;m.lesson_open=false;m.TUT.done=true
	m.active_region=4;m._layout();m.environment.show_scene(true)
	m.rod_lv=5;m.forge_lv=20
	var kinds=[["snap",117,3,[0.05,0.2,0.4,0.7]],["tear",119,4,[0.05,0.2,0.4,0.8]],["shake",113,2,[0.15,0.35,0.6,0.9]],["unhook",108,1,[0.2,0.5,0.8,1.0]],["early",100,0,[0.1,0.25,0.4]],["bait",100,0,[0.15,0.3,0.5,0.65]]]
	for k in kinds:
		var kind:String=k[0]
		if kind in ["early","bait"]:
			m.start_wait();m.S.sp=k[1];m.S.star=k[2];m.clock=10.0
			m.queue_redraw();await capture(out.path_join("tmp.png"))
		else:
			m.S={"sp":k[1],"star":k[2],"grade":0,"lf":1.0,"judge":"GREAT","tutFish":false};m.clock=0;m.start_fight();m.S.tut=false;m.S.lesson="";m.holding=true
			for i in 6:
				m.holding=true;m.clock=i*0.05;m.update_fight(0.05)
			m.S.dist=45.0
			print("after updates phase=",m.S.phase)
			m.queue_redraw();await capture(out.path_join("tmp.png"))
		m.fail("테스트",kind);m.lesson_open=false
		var j:=0
		for t in k[3]:
			m.S.t=t;m.lesson_open=false;m.queue_redraw();await capture(out.path_join("%s-%d.png"%[kind,j]));j+=1
	print("FAIL_PREVIEW done");quit(0)
