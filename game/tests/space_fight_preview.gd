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
	m.active_region=4;m._layout();m.environment.show_scene(true)
	m.active_region=5;m.S={"sp":117,"star":3,"grade":0,"lf":1.0,"judge":"GREAT","tutFish":false};m.clock=0;m.start_fight();m.S.tut=false;m.S.lesson="";m.holding=true
	for i in 30:
		m.holding=false;m.clock=i*0.05;m.update_fight(0.05)
	print("FIGHT_PHASE ",m.S.phase," t=",m.S.fightT)
	m.queue_redraw();await capture(out.path_join("fight.png"));quit(0)
