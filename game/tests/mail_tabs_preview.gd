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
	var m=load("res://main.gd").new();m.text_layer=txt;m.development_preview=true;m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame
	m.development_preview=true;m.set_process(false);m.title_open=false;m.lesson_open=false;m.tip_t=0;m.guide.opened=false;m.trans={};m.TUT.done=true;m.scene="village";m.S={"phase":"idle"};m.V.enter(m)
	m.mailbox.tour_mail=true;m.mailbox.opened=true
	await capture(m,out,"mail_default")
	m.mailbox.tab=1;await capture(m,out,"mail_update")
	var r=m.mailbox.rects.tabs
	print("tabs ",r.size()," rewards=",m.mailbox.tab_letters(0).size()," updates=",m.mailbox.tab_letters(1).size())
	m.mailbox.opened=false;m.settings_open=true;m.set_view="main";await capture(m,out,"settings")
	m.development_preview=false
	var before:int=m.gold;var bp:int=m.pearl;var bs:int=m.souls;var be:int=m.expedition.data.souls[0]
	for g in preload("res://addons/reservoir/settings65.gd").GRANTS: preload("res://addons/reservoir/settings65.gd").grant(m,g)
	print("grant gold +",m.gold-before," pearl +",m.pearl-bp," souls +",m.souls-bs," el +",m.expedition.data.souls[0]-be)
	m.audio_feedback.dispose();m.queue_free();await process_frame;quit()
