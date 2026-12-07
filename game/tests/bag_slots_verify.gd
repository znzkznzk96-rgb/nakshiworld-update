extends SceneTree
var failures: Array=[]
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func paint(m) -> void:
	m.text_items=[];m.ui_commands=[];m.inventory.draw(m)
func run() -> void:
	var m=load("res://main.gd").new();m.SET.sfx=0;m.SET.music=0;m.title_open=false;root.add_child(m);await process_frame;m.set_process(false)
	m.title_open=false;m.guide.opened=false;m.mailbox.opened=false;m.trans={};m.settings_open=false;m.equipment.pending_sale="";m.V.commerce.pending={};m.TUT.done=true
	m.SET.erase("bag_seen")
	m.bag_lv=3;m.bait=5;m.protection_tickets=2;m.expedition.data.pouches=3;m.region_shop.stocks[1]=12
	m.equipment.rods=[0,1,2];m.equipment.bags=[0,1,2,3];m.rod_lv=0
	m.market_open=true;m.market_sell=false;m.inventory.tab="inventory";m.ui_clock=20;m.inventory.sync(m);m.ui_clock=21
	var s=m.equipment.slots
	paint(m)
	check(s.slot_rects.size()==8,"all owned unequipped items get a slot")
	check(m.SET.has("bag_seen"),"existing items start as seen")
	check(not m.text_items.any(func(it):return str(it[2])=="NEW"),"no NEW on first open")
	var panel: Rect2=m.inventory.rects.panel
	check(panel.position.x==10 and panel.size.x==250,"same popup frame as fish tab")
	m.region_shop.stocks[2]=4;paint(m)
	check(m.text_items.any(func(it):return str(it[2])=="NEW") or m.ui_commands.any(func(c):return c[0]=="clip_group" and c[3].any(func(it):return str(it[2])=="NEW")),"new item shows NEW")
	var key: String=s.slot_rects.back().key
	m.inventory.press(m,s.slot_rects.back().rect.get_center());paint(m)
	check(s.selected==key and key in m.SET.bag_seen,"tap selects and clears NEW")
	m.inventory.press(m,s.filter_rects[1].get_center());paint(m)
	check(s.filter==1 and s.slot_rects.size()==5,"consumable filter includes baits, pouch and tickets")
	m.inventory.press(m,s.filter_rects[3].get_center());paint(m)
	check(s.slot_rects.is_empty(),"empty category is safe")
	m.inventory.press(m,s.filter_rects[2].get_center());paint(m)
	var rod_slot=s.slot_rects[0]
	m.inventory.press(m,rod_slot.rect.get_center());paint(m)
	check(s.action_name=="on:"+rod_slot.key,"equip button maps to existing equip action")
	var before_gold: int=m.gold
	m.inventory.press(m,s.action_rect.get_center());paint(m)
	check(m.rod_lv==int(rod_slot.key.get_slice(":",1)) and m.gold==before_gold,"equip uses existing logic")
	m.inventory.press(m,s.filter_rects[0].get_center());s.selected="pouch";paint(m)
	check(s.action_name=="pouch","pouch shows open button")
	print("BAG_SLOTS_VERIFY failures=",failures)
	m.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
