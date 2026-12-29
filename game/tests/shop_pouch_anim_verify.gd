extends SceneTree
var failures: Array=[]
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var m=load("res://main.gd").new()
	m.SET.sfx=0;m.SET.music=0;m.title_open=false;root.add_child(m);await process_frame;m.set_process(false)
	m.title_open=false;m.guide.opened=false;m.mailbox.opened=false;m.trans={};m.settings_open=false;m.market_open=false;m.lesson_open=false
	m.development_preview=false;m.scene="village";m.V.commerce.pending={}
	m.V.open_shop(m,"work");m.V._act(m,"tab:pouches")
	m.expedition.data.pouches=3
	var pi=m.inventory.pouch
	m.V._act(m,"pouch_open:1")
	check(pi.opened and not pi.result.is_empty(),"shop open starts the animation dialog")
	check(m.expedition.data.pouches==2,"one pouch consumed")
	m.ui_clock=0.5
	m.press(Vector2(5,5))
	check(pi.opened and m.expedition.data.pouches==2,"taps ignored while animating")
	m.ui_clock=pi.started+pi.length+0.1
	m.text_items=[];m.ui_commands=[];m.V.draw_shop(m,600);pi.draw(m)
	check(pi.rects.has("confirm"),"confirm button after animation")
	m.press(pi.rects.confirm.get_center())
	check(not pi.opened,"confirm closes dialog")
	m.V._act(m,"pouch_open:0")
	check(pi.opened and m.expedition.data.pouches==0,"open all consumes the rest")
	pi.opened=false;pi.result=[]
	m.V._act(m,"pouch_open:1")
	check(not pi.opened,"no pouches: no dialog")
	print("SHOP_POUCH_ANIM_VERIFY failures=",failures)
	quit(0 if failures.is_empty() else 1)
