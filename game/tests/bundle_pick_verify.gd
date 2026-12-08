extends SceneTree
var failures: Array=[]
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func fish(sp: int, grade: int=0, price: int=100, ln: float=20.0) -> Dictionary:
	return {"sp":sp,"star":0,"grade":grade,"len":ln,"w":0.01,"price":price,"shoulder":false}
func row_rect(pk, kind: String, key) -> Rect2:
	for it in pk.rects.get("rows",[]):
		if it[0]==kind and it[1]==key: return it[2]
	return Rect2()
func run() -> void:
	var m=load("res://main.gd").new();m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame
	m.set_process(false);m.title_open=false;m.lesson_open=false;m.scene="village";m.S={"phase":"idle"};m.trans={}
	var p=m.progression;p.restore({});m.gold=0;m.souls=0;m.pearl=0
	var v=m.V;v.open_shop(m,"museum");var ui=v.bundle_preview;var pk=ui.pick;ui.region=1;ui.tab=0
	m.region_shop.unlocked=[1]
	# 구성: 21 x3(노멀13·유니크110·전설400), 24 x1, 28 x1, 31은 수족관 전시, 37 없음
	m.bag=[fish(21,0,13,24.0),fish(21,2,110,30.0),fish(21,3,400,36.0),fish(24,1,50),fish(28,0,40),fish(5,0,10)]
	m.aqua=[{"sp":31,"grade":0,"len":20.0,"w":0.1,"price":30}]
	check(ui.fish_state(m,1,0,0)=="ready" and ui.fish_state(m,1,0,3)=="aqua" and ui.fish_state(m,1,0,5)=="none","card states ready/aqua/none")
	var es: Array=pk.entries(m,1,0)
	check(es.size()==3 and int(es[0].rec)==0,"entries list holdable species, recommended = lowest grade")
	ui.draw(m,660)
	check(ui.rects.has("fish:0") and ui.rects.has("register") and ui.rects.has("dex"),"layout rects present")
	# 카드 터치 → 해당 어종 개체 목록
	ui.press(m,ui.rects["fish:0"].get_center())
	check(pk.open and pk.focus==0,"card tap opens individual list")
	ui.draw(m,660)
	var r1: Rect2=row_rect(pk,"pick",[0,1])
	check(r1.size.x>0,"individual rows exist")
	ui.press(m,r1.get_center());check(pk.sel.get(0,-1)==1,"tap chooses that exact specimen")
	ui.draw(m,660);ui.press(m,pk.rects.go.get_center())
	check(pk.confirm_open and m.bag.size()==6,"unique+ single donation needs confirmation")
	ui.draw(m,660);ui.press(m,pk.rects.confirm_no.get_center())
	check(not pk.confirm_open and m.bag.size()==6 and pk.open,"cancel keeps all fish")
	# 노멀 개체 1마리는 확인 없이 기증
	ui.draw(m,660);ui.press(m,row_rect(pk,"pick",[0,1]).get_center());check(not pk.sel.has(0),"second tap clears choice")
	ui.draw(m,660);ui.press(m,row_rect(pk,"pick",[0,0]).get_center());ui.draw(m,660);ui.press(m,pk.rects.go.get_center())
	check(not pk.open and m.bag.size()==5 and int(p.bundle_counts(1,0)[0])==1,"normal single donates directly")
	check(m.bag.count(fish(21,0,13,24.0))==0 and m.bag.has(fish(21,2,110,30.0)),"only the chosen specimen consumed")
	check(not ui.anim.is_empty() and ui.fish_state(m,1,0,0)=="done","donated card shows done and animation starts")
	# 선택 기증: 전체 선택은 선택만 바꾸고 소모하지 않는다
	ui.draw(m,660);ui.press(m,ui.rects.register.get_center());ui.draw(m,660)
	check(pk.open and pk.focus==-1,"register opens donation window")
	ui.press(m,pk.rects.pick_all.get_center())
	check(pk.sel.size()==2 and m.bag.size()==5,"select all only marks, nothing consumed")
	ui.draw(m,660);ui.press(m,row_rect(pk,"row",1).get_center());check(pk.sel.size()==1,"row toggle deselects one species")
	ui.draw(m,660);ui.press(m,pk.rects.pick_none.get_center());check(pk.sel.is_empty(),"clear selection")
	ui.draw(m,660);ui.press(m,pk.rects.go.get_center());check(not pk.confirm_open and m.bag.size()==5,"go disabled without selection")
	ui.press(m,pk.rects.pick_all.get_center());ui.draw(m,660);ui.press(m,pk.rects.go.get_center())
	check(pk.confirm_open and pk.confirm_picks.size()==2,"multi donation requires confirmation")
	ui.draw(m,660);ui.press(m,pk.rects.confirm_ok.get_center())
	check(not pk.open and m.bag.size()==3 and int(p.bundle_counts(1,0)[1])==1 and int(p.bundle_counts(1,0)[2])==1,"confirmed donation consumes exactly selected")
	check(m.bag.has(fish(21,2,110,30.0)) and m.bag.has(fish(21,3,400,36.0)) and m.bag.has(fish(5,0,10)),"unselected and unrelated fish remain")
	# API 안전: 같은 칸 중복, 오래된 개체, 이미 기증한 칸
	var before: Array=m.bag.duplicate(true);var st: Dictionary=p.serialize().duplicate(true)
	check(p.donate_selected(m,1,0,[{"target":3,"index":0,"fish":m.bag[0]},{"target":3,"index":1,"fish":m.bag[1]}])==0,"two fish for one slot rejected")
	check(p.donate_selected(m,1,0,[{"target":0,"index":0,"fish":m.bag[0]}])==0,"already donated slot rejected")
	check(p.donate_selected(m,1,0,[{"target":0,"index":9,"fish":{}}])==0,"bad index rejected")
	check(m.bag==before and p.serialize()==st,"rejections change nothing")
	m.development_preview=true
	m.bag=[fish(31,0,20),fish(34,0,20),fish(37,0,20)]
	check(p.donate_selected(m,1,0,[{"target":3,"index":0,"fish":m.bag[0]}])==0 and m.bag.size()==3 and int(p.bundle_counts(1,0)[3])==0,"failed save rolls back")
	m.development_preview=false
	# 번들 완성: 연출 뒤 보상창
	m.aqua=[]
	pk.reset();pk.open=true;ui.draw(m,660);ui.press(m,pk.rects.pick_all.get_center());ui.draw(m,660);ui.press(m,pk.rects.go.get_center());ui.draw(m,660);ui.press(m,pk.rects.confirm_ok.get_center())
	check(p.bundle_done(1,0) and ui.complete_t>-5.0 and not ui.reward_open,"completion starts celebration before reward")
	ui.draw(m,660);m.ui_clock+=2.0;ui.draw(m,660)
	check(ui.reward_open,"reward dialog opens after celebration")
	ui.draw(m,660);ui.press(m,ui.rects.claim.get_center())
	check(p.claimed(1,0) and p.certificates[1],"license received once")
	var g: int=m.gold;ui.draw(m,660);ui.press(m,ui.rects.claim.get_center() if ui.rects.has("claim") else Vector2.ZERO)
	check(m.gold==g,"no duplicate reward")
	# 스크롤: 개체가 많을 때 드래그는 목록을 움직이고 선택하지 않는다
	p.restore({});ui.reward_open=false;ui.reset_ui();ui.region=1;ui.tab=0
	m.bag=[]
	for i in 12: m.bag.append(fish(21,i%2,50+i,20.0+i))
	for i in 5: m.bag.append(fish([24,28,31,34,37][i],0,30))
	pk.reset();pk.open=true;pk.exp={0:true};ui.draw(m,540)
	check(pk.max_scroll()>0,"long list can scroll")
	var c: Vector2=pk.view.get_center()+Vector2(m.ox,0)
	var d=InputEventScreenTouch.new();d.index=0;d.pressed=true;d.position=c
	check(pk.input_event(ui,m,d),"window consumes touch");
	var mv=InputEventScreenDrag.new();mv.index=0;mv.position=c+Vector2(0,-30);pk.input_event(ui,m,mv)
	var up=InputEventScreenTouch.new();up.index=0;up.pressed=false;up.position=c+Vector2(0,-30);pk.input_event(ui,m,up)
	check(pk.scroll>0 and pk.sel.is_empty(),"drag scrolls without selecting")
	pk.scroll=0.0;ui.draw(m,540)
	var tr: Rect2=row_rect(pk,"pick",[0,2]);var t2=InputEventScreenTouch.new();t2.index=0;t2.pressed=true;t2.position=tr.get_center()+Vector2(m.ox,0);pk.input_event(ui,m,t2)
	var t3=InputEventScreenTouch.new();t3.index=0;t3.pressed=false;t3.position=tr.get_center()+Vector2(m.ox,0);pk.input_event(ui,m,t3)
	check(pk.sel.get(0,-1)==2,"touch tap selects specimen")
	# 서브 번들(첫 낚시터) 예상 보상 표시
	pk.reset();ui.region=0;ui.tab=1;m.bag=[fish(0,0,100),fish(2,0,100)]
	pk.open=true;pk.select_all(m,ui);ui.draw(m,660)
	check(m.text_items.any(func(it):return "→" in str(it[2]) and "비늘" in str(it[2])),"reward change shown for first sub bundle")
	print("BUNDLE_PICK_VERIFY failures=",failures)
	m.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
