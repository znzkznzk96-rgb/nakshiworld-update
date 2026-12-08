extends SceneTree
var failures: Array=[]
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func texts(m) -> Array: return m.text_items.map(func(i): return i[2])
func paint(m,h: int) -> void:
	m.text_items=[];m.ui_commands=[];m.V.draw_shop(m,h)
func acts(v) -> Array: return v.rects.rows.map(func(r): return r[1])
func run() -> void:
	var m=load("res://main.gd").new();m.development_preview=true;m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame;m.set_process(false)
	m.title_open=false;m.scene="village";m.S={"phase":"idle"}
	var v=m.V;v.open_shop(m,"forge")
	m.equipment.rods=[0];m.rod_owned=0;m.rod_lv=0;m.equipment.rod_equipped=true;m.gold=39514;m.souls=40;m.forge_lv=2
	for h in [480,540,660]:
		v.forge_tab="rods";v._act(m,"rodselect:1");paint(m,h)
		check("구매 가능" in texts(m) and "구매하기" in texts(m),"rods: buy state "+str(h))
		check("rod:1" in acts(v),"rods: buy row "+str(h))
		v._act(m,"rodselect:4");paint(m,h)
		check("잠김" in texts(m) and "앞 낚싯대를 먼저 구매해요" in texts(m) and not "rod:4" in acts(v),"rods: locked "+str(h))
		v._act(m,"rodselect:0");paint(m,h)
		check("사용 중" in texts(m) and not "equip:0" in acts(v),"rods: current "+str(h))
		v.forge_tab="upgrade";m.forge_lv=2;paint(m,h)
		check("forge" in acts(v) and "강화하기" in texts(m),"upgrade: ready "+str(h))
		check(not ("고르고 강화해요" in " ".join(texts(m))),"upgrade: repeated guide removed")
		m.forge_lv=5;paint(m,h)
		check("MAX" in texts(m) and "최대 강화 완료" in texts(m) and not "forge" in acts(v) and not "forge_protect" in acts(v),"upgrade: max screen "+str(h))
		for row in v.rects.rows: check(v.rects.panel.encloses(row[0]),"upgrade rows inside panel "+str(h))
		m.forge_lv=2;v.forge_tab="robot";var rb=m.capture_robot;rb.owned=true;rb.enabled=true;rb.fish=[];paint(m,h)
		check("작동 중" in texts(m) and "시간당 포획" in texts(m),"robot: status and stats "+str(h))
		for i in 4: check(("robot:tab_%d"%i) in acts(v),"robot: part card %d"%i)
		for row in v.rects.rows: check(v.rects.panel.encloses(row[0]),"robot rows inside panel "+str(h))
	# 강화 연출 진입과 복귀: 기존 흐름 그대로, 중복 입력은 재료를 두 번 쓰지 않는다
	v.forge_tab="upgrade";m.forge_lv=1;m.gold=39514;m.souls=40;paint(m,660)
	var e=v.enhancement;var gold:int=m.gold;var souls:int=m.souls
	v._act(m,"forge")
	check(e.busy() and m.gold==gold-e.cost(1,0) and m.souls==souls-e.soul_cost(0,1),"forge: animation starts, materials spent once")
	var after_gold:int=m.gold
	v._act(m,"forge")
	check(m.gold==after_gold,"forge: no double spend while busy")
	e.elapsed=e.WORK_TIME;e.process(m,0.1);e.elapsed=e.REVEAL_TIME+0.1
	v._act(m,"forge_done")
	check(not e.busy(),"forge: returns to upgrade tab")
	paint(m,660);check("강화하기" in texts(m) or "최대 강화 완료" in texts(m),"forge: new UI redrawn after animation")
	print("FORGE_UI_VERIFY failures=",failures)
	quit(0 if failures.is_empty() else 1)
