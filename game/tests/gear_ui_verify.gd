extends SceneTree
var failures: Array=[]
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func paint(m) -> void:
	m.text_items=[];m.ui_commands=[];m.ui_clock+=0.1;m.inventory.draw(m)
func tap(m,rect: Rect2) -> void:
	m.inventory.press(m,rect.get_center());paint(m)
func run() -> void:
	var m=load("res://main.gd").new();m.SET.sfx=0;m.SET.music=0;m.title_open=false;root.add_child(m);await process_frame;m.set_process(false)
	m.title_open=false;m.guide.opened=false;m.mailbox.opened=false;m.trans={};m.settings_open=false;m.equipment.pending_sale="";m.V.commerce.pending={};m.TUT.done=true
	m.bag_lv=3;m.equipment.rods=[0,1,2];m.equipment.bags=[0,1,2,3,5];m.rod_lv=1;m.rod_enh[1]=3;m.rod_owned=2;m.bag=[]
	m.region_shop.unlocked=[0,1,2]
	m.parts_owned=["float","hook","r1_float","r2_float","r1_line"];m.equipment.active_parts=["float","r1_line"]
	m.market_open=true;m.market_sell=false;m.inventory.tab="equipment";m.ui_clock=20;m.inventory.sync(m);m.ui_clock=21
	var g=m.equipment.gear
	paint(m)
	check(g.slot_rects.size()==6,"six real equipment slots shown")
	var ids: Array=g.slot_rects.map(func(s):return s.id)
	check("float" in ids and "hook" in ids and "line" in ids and "reel" in ids and "rod" in ids and "bag" in ids,"every existing slot present")
	check(m.inventory.rects.panel.size.x==250 and m.inventory.rects.panel.position.x==10,"same frame as other tabs")
	var snapshot: Dictionary=m.equipment.serialize().duplicate(true);var gold: int=m.gold
	# 찌 교체
	tap(m,g.slot_rects.filter(func(s):return s.id=="float")[0].rect)
	check(g.slot=="float" and g.cand_rects.size()==2,"slot detail lists same-kind owned items only")
	check(not g.swap_rect.has_area(),"no swap button before a choice")
	tap(m,g.cand_rects.filter(func(c):return c.key=="part:r1_float")[0].rect)
	check(g.swap_rect.has_area(),"choice shows compare + swap button")
	check(m.equipment.active_parts.has("float"),"choosing alone changes nothing")
	tap(m,g.swap_rect)
	check(m.equipment.active_parts.has("r1_float") and not m.equipment.active_parts.has("float") and m.equipment.active_parts.has("r1_line"),"swap replaces only that slot")
	# 탈착은 상세 화면에서만
	check(g.detach_rect.has_area(),"detach lives in detail view")
	tap(m,g.detach_rect)
	check(not m.equipment.active_parts.has("r1_float"),"detach removes part")
	# 도면으로 돌아가기와 안드로이드 뒤로가기
	tap(m,g.back_rect);check(g.slot=="","back returns to blueprint")
	tap(m,g.slot_rects.filter(func(s):return s.id=="rod")[0].rect)
	check(g.slot=="rod" and preload("res://addons/reservoir/back_navigation.gd").close_top(m) and g.slot=="" and m.market_open,"android back closes detail first")
	paint(m)
	# 낚싯대 비교 값
	tap(m,g.slot_rects.filter(func(s):return s.id=="rod")[0].rect)
	var rows: Array=g.compare_rows(m,g.equipped(m,m.equipment,"rod"),m.equipment.item(m,"rod:2"))
	check(rows[0].before=="+3" and rows[0].after=="+0" and rows[0].sign<0,"rod enhancement compared per owned rod")
	# 보관 장비: 용량 초과 시 막힘
	m.bag=[{"sp":1,"star":0,"grade":0,"w":2.5,"len":10,"price":1,"shoulder":false}]
	tap(m,g.back_rect);tap(m,g.slot_rects.filter(func(s):return s.id=="bag")[0].rect)
	tap(m,g.cand_rects.filter(func(c):return c.key=="bag:1")[0].rect);tap(m,g.swap_rect)
	check(m.bag_lv==3,"overweight bag swap blocked by existing rule")
	m.bag=[]
	tap(m,g.cand_rects.filter(func(c):return c.key=="bag:5")[0].rect);tap(m,g.swap_rect)
	check(m.bag_lv==5 and m.gold==gold,"bag swap works without cost")
	check(m.equipment.rods==snapshot.rods,"owned gear is never lost by view actions")
	print("GEAR_UI_VERIFY failures=",failures)
	m.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
