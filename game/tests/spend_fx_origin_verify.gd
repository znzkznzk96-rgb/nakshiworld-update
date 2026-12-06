extends SceneTree
func _initialize(): call_deferred("run")
func ev(p):
	var e=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.pressed=true;e.position=p;return e
func run():
	var m=load("res://main.gd").new();m.development_preview=true;m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame;m.set_process(false);m.title_open=false;m.TUT.done=true;m.scene="village";m.S={"phase":"idle"}
	m.gold=900000000;m.region_shop.unlocked=[0,1,2,3];m.progression.restore({"main_completed":[true,true,true,true],"certificates":[true,true,true,true]});m.pond_cap_lv=0;m.pond_regen_lv=0
	var v=m.V;var fails=[];m.spend_fx.update(m,0.0)
	for key in ["pondcap","pondregen"]:
		v.open_shop(m,"hall");m.text_items=[];m.ui_commands=[];v.draw_shop(m,660)
		var row=v.rects.rows.filter(func(r):return r[1]==key)[0][0]
		var tap=row.get_center();m.spend_fx.on_tap(m,ev(tap));var btn1=m.spend_fx.btn
		v.commerce.request(v,m,key)
		m.text_items=[];m.ui_commands=[];v.draw_shop(m,660)
		v.commerce.draw(v,m,660)
		var buy=v.commerce.rects.buy.get_center()
		m.spend_fx.on_tap(m,ev(buy))
		var before=m.gold;v.commerce.confirm(v,m)
		m.ui_clock+=0.1;m.spend_fx.update(m,0.1)
		var f=m.spend_fx.fx
		var ok=f.size()>0 and f[f.size()-1].rect==btn1 and m.gold<before
		print("HALLFX ",key," ok=",ok," fxrect=",f[f.size()-1].rect if f.size()>0 else null," row btn=",btn1)
		if not ok: fails.append(key)
	print("SPEND_FX_ORIGIN_VERIFY failures=",fails)
	quit()
