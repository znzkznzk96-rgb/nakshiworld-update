extends SceneTree
var failures: Array=[]
func _initialize() -> void: call_deferred("run")
func capture(m,out: String,name: String) -> void:
	m.queue_redraw();await process_frame;await process_frame;await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name+".png"))
func run() -> void:
	var out: String=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(out)
	root.content_scale_size=Vector2i(270,540);root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.size=Vector2i(540,1080)
	var ui:=CanvasLayer.new();ui.layer=10;root.add_child(ui)
	var txt:=Node2D.new();txt.set_script(load("res://text_layer.gd"));ui.add_child(txt)
	var m=load("res://main.gd").new();m.text_layer=txt;m.development_preview=true;m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame
	m.development_preview=true;m.set_process(false);m.title_open=false;m.lesson_open=false;m.tip_t=0;m.guide.opened=false;m.mailbox.opened=false;m.trans={};m.TUT.done=true;m.scene="village";m.S={"phase":"idle"};m.V.enter(m)
	var v=m.expedition;var d=v.data;d.souls=[24,18,15,12,9];d.unlocked=20
	for i in 15: d.add_unit(i,2,[4,6,8])
	d.team=[4,1,7];v.selected_round=13
	root.content_scale_size=Vector2i(270,540);root.size=Vector2i(540,1080);await process_frame
	v.open(m,"explore");await capture(m,out,"route2")
	v.stage_view=0;await capture(m,out,"route1")
	var ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.device=0
	ev.pressed=true;ev.position=Vector2(200,300);v.input_event(m,ev);ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=false;ev.position=Vector2(60,310);v.input_event(m,ev)
	print("swipe left -> stage_view=",v.stage_view)
	await capture(m,out,"route_swiped")
	ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=true;ev.position=Vector2(60,300);v.input_event(m,ev);ev=InputEventMouseButton.new();ev.button_index=MOUSE_BUTTON_LEFT;ev.pressed=false;ev.position=Vector2(200,305);v.input_event(m,ev)
	print("swipe right -> stage_view=",v.stage_view)
	d.unlocked=5;v.turn_page(m,1);print("locked ->",v.stage_view);d.unlocked=20
	v.stage_view=1
	for r in [11,13,15,17,18,20]:
		d.battle={};d.recovery_until=0;d.start(r,Time.get_unix_time_from_system());d.battle.index=2 if r in [13,15,17,20] else 0;d.battle.cleared=d.battle.index;d.spawn_enemy();d.battle.phase="fight";d.battle.clock=.3
		v.open(m,"explore");await capture(m,out,"battle_%d"%r)
	d.battle.phase="fight";d.battle.clock=.7;await capture(m,out,"battle_20_attack")
	var uid=d.battle.fighters[0].uid
	d.battle.fx={"age":.55,"hit_uid":uid,"incoming":120,"front_hp_before":100};await capture(m,out,"boss_hit_player")
	d.battle.fx={"age":.2,"attacks":[],"outgoing":300};await capture(m,out,"boss_hit_by")
	m.audio_feedback.dispose();m.queue_free();await process_frame
	print("S2_PREVIEW ok");quit()
