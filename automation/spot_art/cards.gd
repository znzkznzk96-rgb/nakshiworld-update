extends SceneTree
# 낚시터 고르기 카드 그림(208x240 도트)을 게임 화면에서 떠 온다
func _initialize():call_deferred("run")
func run():
	var out=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(out)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.content_scale_size=Vector2i(270,660);root.size=Vector2i(540,1320)
	var m=load('res://main.gd').new();m.development_preview=true;m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame;await process_frame
	m.set_process(false);m.title_screen.root.hide();m.title_open=false;m.title_screen.leaving=false;m.TUT.done=true;m.lesson_open=false;m.region_shop.unlocked=[0,1,2,3,4,5]
	m.self_modulate.a=0
	var pick=[[0,12.0,34,96],[1,12.0,58,100],[2,12.0,62,92],[3,18.2,40,92],[4,12.0,50,72],[5,0.0,44,72]]
	for p in pick:
		m.active_region=p[0];m._layout();m._switch_scene("fish");m.trans={};m.environment.show_scene(true);m.environment.set_hour(p[1])
		for i in 20:m._process(0.05);m.environment.set_hour(p[1])
		m.queue_redraw()
		for i in 4:await process_frame
		await RenderingServer.frame_post_draw
		var img=root.get_texture().get_image();img.save_png("%s/full_%d.png"%[out,p[0]])
	quit()
