extends SceneTree
var failures: Array=[]
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func paint(m) -> void:
	m.text_items=[];m.ui_commands=[];m.V.draw_shop(m,600)
func run() -> void:
	var m=load("res://main.gd").new()
	m.SET.sfx=0;m.SET.music=0;m.title_open=false;root.add_child(m);await process_frame;m.set_process(false)
	m.title_open=false;m.guide.opened=false;m.mailbox.opened=false;m.trans={};m.settings_open=false;m.market_open=false;m.lesson_open=false
	m.scene="village";m.inventory.selected=-1;m.V.commerce.pending={}
	var MU=load("res://addons/reservoir/market_ui.gd")
	m.bag=[]
	for g in [0,1,2,3,0]: m.bag.append({"sp":1,"star":0,"grade":g,"w":0.01,"len":10.0,"price":100,"shoulder":false})
	m.V.open_shop(m,"work");m.V._act(m,"tab:clean");paint(m)
	var rows: Array=m.V.rects.rows.filter(func(r):return r[1]=="cleanall")
	check(rows.size()==1,"cleanall button exists")
	var souls:int=m.souls
	m.V._act(m,"cleanall")
	check(MU.pending_clean.n==3 and MU.pending_clean.kept==2,"confirm counts targets and protected")
	check(m.bag.size()==5 and m.souls==souls,"asking changes nothing")
	MU.draw_confirm(m,600);MU.press_confirm(m,MU.rects.cancel.get_center())
	check(MU.pending_clean.is_empty() and m.bag.size()==5,"cancel keeps fish")
	m.V._act(m,"cleanall");MU.draw_confirm(m,600);MU.press_confirm(m,MU.rects.yes.get_center())
	check(m.bag.size()==2 and m.bag.all(func(f):return int(f.grade)>=2),"only low grades cleaned")
	check(m.souls>=souls+3,"shards granted")
	# 유니크 이상 포함 스위치
	m.V._act(m,"cleanhigh");check(MU.include_high,"switch turns on")
	m.V._act(m,"cleanall");check(MU.pending_clean.n==2 and MU.pending_clean.high==2 and MU.pending_clean.kept==0,"include switch counts unique+ as targets")
	MU.draw_confirm(m,600);MU.press_confirm(m,MU.rects.cancel.get_center());check(m.bag.size()==2,"cancel keeps unique+")
	m.V._act(m,"tab:sell");check(not MU.include_high,"switch resets when tab changes");m.V._act(m,"tab:clean")
	m.V._act(m,"cleanhigh");m.V._act(m,"cleanall");MU.draw_confirm(m,600);MU.press_confirm(m,MU.rects.yes.get_center())
	check(m.bag.is_empty(),"unique+ cleaned when included")
	m.bag=[]
	for g in [0,1,2,3,0]: m.bag.append({"sp":1,"star":0,"grade":g,"w":0.01,"len":10.0,"price":100,"shoulder":false})
	m.V._act(m,"tab:sell");m.V._act(m,"tab:clean");m.V._act(m,"cleanall");MU.draw_confirm(m,600);MU.press_confirm(m,MU.rects.yes.get_center())
	m.V._act(m,"tab:sell");paint(m)
	var gold:int=m.gold
	m.V._act(m,"sell:0")
	check(m.gold==gold+100 and m.spend_fx.count.has("gold") and MU.flights.size()>=1,"sale starts count-up and flight")
	m.V._act(m,"sellall")
	check(m.bag.is_empty() and m.buyback.entries.size()==2,"sell all records buyback")
	for t in ["sell","bait","pouches","gear_sell"]:
		m.V.open_shop(m,"up");m.V._act(m,"tab:"+t);paint(m)
		check(m.V.rects.panel.size.y>0,"fish shop draws "+t)
	m.V._act(m,"tab:sell");paint(m)
	var acts: Array=m.V.rects.rows.map(func(r):return str(r[1]))
	check(acts.any(func(a):return a.begins_with("region:")) and acts.has("tab:pouches"),"region and tab rows")
	m.V._act(m,"tab:pouches");paint(m)
	acts=m.V.rects.rows.map(func(r):return str(r[1]))
	check(acts.has("soul_pouch:1") and acts.has("soul_pouch:5") and acts.has("soul_pouch:10"),"pouch buy rows")
	check(not acts.has("pouch_open:1"),"open disabled at zero")
	print("MARKET_CLEAN_VERIFY failures=",failures)
	m.audio_feedback.dispose();m.queue_free();await process_frame;quit()
