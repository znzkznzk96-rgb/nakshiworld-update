extends SceneTree
func _initialize() -> void: call_deferred("run")
func capture(m, dir: String, name: String) -> void:
	m.queue_redraw()
	await process_frame;await process_frame;await RenderingServer.frame_post_draw
	assert(not m.text_items.is_empty() and not m.ui_commands.is_empty(),"UI commands must be present in preview")
	root.get_texture().get_image().save_png(dir.path_join(name+".png"))
func run() -> void:
	var out: String=OS.get_cmdline_user_args()[0]
	root.content_scale_size=Vector2i(270,540)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.size=Vector2i(540,1080)
	var ui:=CanvasLayer.new();ui.layer=10;root.add_child(ui)
	var txt:=Node2D.new();txt.set_script(load("res://text_layer.gd"));ui.add_child(txt)
	var m=load("res://main.gd").new();m.text_layer=txt;m.SET.sfx=0;m.SET.music=0;m.title_open=false;root.add_child(m);await process_frame
	m.development_preview=true;m.set_process(false);m.title_open=false;m.lesson_open=false;m.tip_t=0;m.guide.opened=false;m.mailbox.opened=false;m.trans={}
	m._switch_scene("village");m.S={"phase":"idle"};m.ui_clock=10;m.gold=10000
	m.progression.restore({});m.V.open_shop(m,"museum")
	m.progression.bundle_values={"0:1":750,"1:1":1500,"0:2":1000,"1:2":4000}
	m.progression.extra_donations={"0:1":[1,1,1,0,0,0],"1:1":[1,1,1,0,0,0],"0:2":[1],"1:2":[1]}
	m.progression.extra_completed={"0:2":true,"1:2":true}
	for area in 2:
		m.V.bundle_preview.region=area
		for kind in 3:
			m.V.bundle_preview.tab=kind
			await capture(m,out,"museum_%d_%d"%[area,kind])
	m.V.bundle_preview.region=0;m.V.bundle_preview.tab=0;m.V.bundle_preview.pick.open=true;m.V.bundle_preview.pick.focus=0
	m.bag=[{"sp":1,"star":0,"grade":0,"len":24.0,"w":0.1,"price":13},{"sp":1,"star":0,"grade":2,"len":30.0,"w":0.2,"price":110}]
	await capture(m,out,"donation_choice")
	m.V.bundle_preview.pick.reset();m.V.open_shop(m,"work");m.V.tab="buyback";m.buyback.restore({})
	for i in 10: m.buyback.remember({"sp":i,"star":0 if i<8 else 1,"grade":i%5,"len":15.0+i,"w":0.1,"price":100+i*10})
	await capture(m,out,"buyback_top")
	m.buyback.scroll=m.buyback.max_scroll();await capture(m,out,"buyback_bottom")
	m.V.commerce.request(m.V,m,"buyback:%d"%int(m.buyback.entries[0].id));await capture(m,out,"buyback_confirm")
	m.V.commerce.pending={}
	m.V.open_shop(m,"work")
	m.bag=[]
	for i in 25: m.bag.append({"sp":1,"star":0,"grade":i%5,"len":15.0+i,"w":0.1,"price":100+i})
	for height in [480,540]:
		root.content_scale_size=Vector2i(270,height);root.size=Vector2i(540,height*2);await process_frame
		for market_tab in ["sell","clean"]:
			m.V._act(m,"tab:"+market_tab)
			await capture(m,out,"market_%s_%d_top"%[market_tab,height])
			m.V.market_list.scroll=m.V.market_list.maximum()
			await capture(m,out,"market_%s_%d_bottom"%[market_tab,height])
		m.V.shop="";m.guide.opened=true;m.guide.tab=0;m.guide.topic=0;m.guide.page=0
		await capture(m,out,"guide_wrapped_%d"%height)
		m.guide.opened=false;m.mailbox.opened=true;m.mailbox.detail=m.mailbox.letters[0].id;m.mailbox.detail_page=0
		await capture(m,out,"mail_wrapped_%d"%height)
		m.mailbox.opened=false;m.V.open_shop(m,"work")
	root.content_scale_size=Vector2i(270,540);root.size=Vector2i(540,1080);await process_frame
	m.V.commerce.pending={};m.V.open_shop(m,"museum");m.V.bundle_preview.region=1;m.V.bundle_preview.tab=0
	root.content_scale_size=Vector2i(270,480);root.size=Vector2i(540,960)
	await process_frame;await capture(m,out,"museum_short")
	root.content_scale_size=Vector2i(270,540);root.size=Vector2i(540,1080)
	await process_frame
	m.V.shop="";m.market_open=true;m.market_sell=false;m.inventory.tab="fish";m.inventory.displayed=false;m.inventory.selected=-1
	m.bag=[{"sp":7,"grade":0,"w":0.022,"len":12.0,"price":30},{"sp":7,"grade":0,"w":0.026,"len":13.5,"price":36},{"sp":7,"grade":1,"w":0.031,"len":14.0,"price":85},{"sp":0,"grade":0,"w":0.05,"len":12.0,"price":20},{"sp":0,"grade":1,"w":0.055,"len":13.0,"price":40},{"sp":5,"grade":1,"w":0.052,"len":10.0,"price":35},{"sp":1,"grade":2,"w":0.18,"len":25.0,"price":200}]
	m.inventory.sync(m);m.ui_clock+=1
	await capture(m,out,"bag_list_top")
	m.inventory.open_group(7,0);await capture(m,out,"bag_list_detail");m.inventory.selected=-1;m.inventory.selected_grade=-1
	for i in range(8,20):m.bag.append({"sp":i,"grade":i%5,"w":0.003,"len":20.0+i,"price":100+i})
	await capture(m,out,"bag_list_scroll_top")
	m.inventory.list_view.scroll=m.inventory.list_view.max_scroll();await capture(m,out,"bag_list_bottom")
	root.content_scale_size=Vector2i(270,480);root.size=Vector2i(540,960);await process_frame
	await capture(m,out,"bag_list_short")
	m.market_open=false;m.inventory.displayed=false
	m.hide();root.content_scale_size=Vector2i(270,540);root.size=Vector2i(540,1080)
	await process_frame
	m.bag=[{"sp":7,"grade":0,"w":0.022},{"sp":7,"grade":0,"w":0.026},{"sp":7,"grade":1,"w":0.031},{"sp":0,"grade":0,"w":0.05},{"sp":0,"grade":1,"w":0.055},{"sp":5,"grade":1,"w":0.052},{"sp":1,"grade":2,"w":0.18}]
	var concepts=preload("res://tests/previews/inventory_concepts.gd").new()
	for variant in ["A","B"]:
		concepts.draw(m,540,variant)
		txt.items=m.text_items;txt.commands=m.ui_commands;txt.position.x=m.ox;txt.queue_redraw()
		await capture(m,out,"bag_"+variant)
	print("BUNDLES_UI_PREVIEW complete")
	m.audio_feedback.dispose();m.queue_free();await process_frame;quit()
