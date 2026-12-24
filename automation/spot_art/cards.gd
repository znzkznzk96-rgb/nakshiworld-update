extends SceneTree
# 낚시터 고르기 카드에 쓸 게임 화면(1080x2640)을 떠 온다. 인자: 폴더
func _initialize():call_deferred("run")
func run():
	var out=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(out)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.content_scale_size=Vector2i(270,660);root.size=Vector2i(1080,2640)
	var m=load('res://main.gd').new();m.development_preview=true;m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame;await process_frame
	m.set_process(false);m.title_screen.root.hide();m.title_open=false;m.title_screen.leaving=false;m.TUT.done=true;m.lesson_open=false;m.region_shop.unlocked=[0,1,2,3,4,5]
	m.self_modulate.a=0
	var hours=[12.0,12.0,12.0,18.2,12.0,0.0]
	for i in 6:
		m.active_region=i;m._layout();m._switch_scene("fish");m.trans={};m.environment.show_scene(true);m.environment.set_hour(hours[i])
		for k in 20:m._process(0.05);m.environment.set_hour(hours[i])
		m.queue_redraw()
		for k in 4:await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/full_%d.png"%[out,i])
	quit()
