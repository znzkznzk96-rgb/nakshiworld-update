extends RefCounted
# 번들 기증창: 보유 물고기를 개체 단위로 골라 기증한다. (기증 처리는 regional_progress.donate_selected)
const TEAL_C := Color("2fb7a8")
const GOLD_C := Color("e5c671")
const INK := Color("382619")
const SUBINK := Color("68533d")
var open := false
var focus := -1            # 카드에서 열었을 때의 대상 칸(-1이면 전체 목록)
var sel: Dictionary = {}   # 대상 칸 -> 선택한 가방 번호
var exp: Dictionary = {}   # 대상 칸 -> 개체 목록 펼침 여부
var scroll := 0.0
var content_h := 0.0
var view := Rect2()
var rects := {}
var confirm_open := false
var confirm_picks: Array=[]
var busy := false
var notice := ""
var touch_id := -1
var pointer := false
var start := Vector2.ZERO
var last := Vector2.ZERO
var moved := false
var native_until := 0
const PROTECT_GRADE := 2   # 유니크 이상은 확인창에서 따로 강조
func reset() -> void:
	open=false;focus=-1;sel={};exp={};scroll=0.0;rects={};confirm_open=false;confirm_picks=[];busy=false;notice="";pointer=false;touch_id=-1
# 기증 가능한 칸 목록. rec = 기존 규칙(낮은 등급, 낮은 판매가)의 추천 개체
func entries(m, area: int, kind: int) -> Array:
	var result: Array=[]
	var targets: Array=m.progression.bundle_targets(area,kind)
	for t in targets.size():
		var matches: Array=m.progression.matching_bag(m,area,kind,t)
		if matches.is_empty(): continue
		matches.sort_custom(func(a,b):
			if int(m.bag[a].grade)!=int(m.bag[b].grade): return int(m.bag[a].grade)<int(m.bag[b].grade)
			return int(m.bag[a].get("price",0))<int(m.bag[b].get("price",0)))
		var key: String=str(targets[t].species)
		result.append({"target":t,"sp":int(key.get_slice(":",0).trim_prefix("r"))*20+int(key.get_slice(":",1).trim_prefix("s")),"matches":matches,"rec":int(matches[0])})
	return result
func visible_entries(m, u) -> Array:
	var list:=entries(m,u.region,u.tab)
	if focus>=0: list=list.filter(func(e): return int(e.target)==focus)
	return list
func selected_picks() -> Array:
	var picks: Array=[]
	for t in sel: picks.append({"target":int(t),"index":int(sel[t])})
	picks.sort_custom(func(a,b): return int(a.target)<int(b.target))
	return picks
func select_all(m, u) -> void:
	sel={}
	for e in visible_entries(m,u): sel[int(e.target)]=int(e.rec)
func clear() -> void: sel={}
func _frame(m, r: Rect2, c: Color, w: float=1.0) -> void:
	m._ui_rect(Rect2(r.position,Vector2(r.size.x,w)),c);m._ui_rect(Rect2(r.position.x,r.end.y-w,r.size.x,w),c)
	m._ui_rect(Rect2(r.position,Vector2(w,r.size.y)),c);m._ui_rect(Rect2(r.end.x-w,r.position.y,w,r.size.y),c)
func _box(m, r: Rect2, on: bool) -> void:
	m._ui_rect(r,Color("5d4a30"));m._ui_rect(r.grow(-1),Color("f8eed6") if not on else TEAL_C)
	if on:
		m._ui_rect(Rect2(r.position+Vector2(3,r.size.y*0.5),Vector2(2,2)),Color.WHITE)
		m._ui_rect(Rect2(r.position+Vector2(5,r.size.y*0.5+2),Vector2(2,2)),Color.WHITE)
		m._ui_rect(Rect2(r.position+Vector2(7,r.size.y*0.5-2),Vector2(2,4)),Color.WHITE)
		m._ui_rect(Rect2(r.position+Vector2(9,r.size.y*0.5-4),Vector2(2,3)),Color.WHITE)
func _radio(m, c: Vector2, on: bool) -> void:
	m._ui_circle(c,5,Color("5d4a30"));m._ui_circle(c,4,Color("f8eed6"))
	if on: m._ui_circle(c,2.5,TEAL_C)
func _clip_begin(m) -> Array: return [m.ui_commands.size(),m.text_items.size()]
func _clip_end(m, mark: Array, vr: Rect2) -> void:
	var cmds: Array=m.ui_commands.slice(mark[0]);var txts: Array=m.text_items.slice(mark[1])
	m.ui_commands.resize(mark[0]);m.text_items.resize(mark[1])
	m.ui_commands.append(["clip_group",vr,cmds,txts])
func total_value(m, u) -> int:
	var v:=0
	for p in selected_picks(): v+=maxi(0,int(m.bag[int(p.index)].get("price",0)))
	return v
func draw(m, h: float, u) -> void:
	m.text_items=m.text_items.filter(func(it): return it[1].y<m.top_y)
	m._ui_rect(Rect2(-m.ox,0,270+2*m.ox,h),Color(0.025,0.04,0.07,0.84))
	rects={}
	var ph: float=minf(540.0,h-m.top_y-30.0)
	var r:=Rect2(10,roundf((h-ph)/2.0),250,ph)
	m._ui_style_box(m.sb_panel,r)
	var list:=visible_entries(m,u)
	var all_entries:=entries(m,u.region,u.tab)
	var prog: Array=u.progress(m,u.region,u.tab)
	var n_sel: int=sel.size()
	# 머리: 낚시터 · 번들, 진행률, 기증 가능 수
	m._text("%s · %s"%[u.SPOTS.NAMES[u.region],u.KIND_NAMES[u.tab]],Vector2(135,r.position.y+26),12,Color("513b29"),true,222)
	var pb:=Rect2(r.position.x+16,r.position.y+36,r.size.x-32,5)
	m._ui_rect(pb,Color("c9b98f"))
	if prog[1]>0:
		m._ui_rect(Rect2(pb.position,Vector2(roundf(pb.size.x*prog[0]/prog[1]),5)),TEAL_C)
		m._ui_rect(Rect2(pb.position.x+roundf(pb.size.x*prog[0]/prog[1]),pb.position.y,roundf(pb.size.x*n_sel/prog[1]),5),Color("8fe6da"))
	var after: int=prog[0]+n_sel
	m._text("기증 %d/%d → %d/%d종"%[prog[0],prog[1],after,prog[1]],Vector2(r.position.x+16,r.position.y+56),9,SUBINK,false,112)
	var able:="가능 %d마리 · %d종"%[_count_fish(all_entries),all_entries.size()]
	m._text(able,Vector2(r.end.x-16-m._text_w(able,9),r.position.y+56),9,Color("1f6f6b"),false,100)
	var by: float=r.position.y+62
	if focus<0:
		u.button(m,"pick_all","전체 선택",Rect2(r.position.x+16,by,108,22))
		u.button(m,"pick_none","전체 선택 해제",Rect2(r.position.x+128,by,106,22))
		rects["pick_all"]=Rect2(r.position.x+16,by,108,22);rects["pick_none"]=Rect2(r.position.x+128,by,106,22)
	else:
		m._text("%s · 기증할 개체를 골라 주세요"%u.species_name(m,list[0].sp) if not list.is_empty() else "기증할 개체가 없어요",Vector2(135,by+15),10,INK,true,222)
	var foot_h:=96.0
	view=Rect2(r.position.x+10,by+27,r.size.x-20,r.end.y-foot_h-(by+27)-6)
	m._ui_rect(view,Color("e7d8b6"))
	var mark:=_clip_begin(m)
	var y:=view.position.y+4-scroll
	var rw: float=view.size.x-(8 if content_h>view.size.y else 0)
	var row_rects: Array=[]
	for e in list:
		var t:=int(e.target)
		var on: bool=sel.has(t)
		var row:=Rect2(view.position.x+3,y,rw-6,42)
		if row.intersects(view):
			m._ui_rect(row,Color("e2f1e6") if on else Color("f3e6c9"))
			_frame(m,row,TEAL_C if on else Color("c6b68f"),2.0 if on else 1.0)
			_box(m,Rect2(row.position.x+6,row.position.y+13,15,15),on)
			m._ui_fish(int(e.sp),Rect2(row.position.x+26,row.position.y+4,40,28))
			m._text(u.species_name(m,int(e.sp)),Vector2(row.position.x+72,row.position.y+16),10,INK,false,96)
			var f: Dictionary=m.bag[int(sel[t])] if on else m.bag[int(e.rec)]
			var gl: String="%s · %.1fcm"%[m.GRADE_N[int(f.grade)],float(f.len)]
			m._text(gl,Vector2(row.position.x+72,row.position.y+29),9,SUBINK,false,96)
			m._text("%d비늘"%int(f.get("price",0)),Vector2(row.position.x+72+m._text_w(gl,9)+6,row.position.y+29),8,Color("9a6f1c"),false,60)
			if on: m._text("선택됨",Vector2(row.end.x-8-m._text_w("선택됨",9),row.position.y+16),9,Color("1f6f6b"),false,40)
			if e.matches.size()>1:
				var ex:=Rect2(row.end.x-50,row.position.y+22,44,16)
				m._ui_rect(ex,Color("d8c9a4"));_frame(m,ex,Color("8e7a58"),1.0)
				m._text("%s %d마리"%["▲" if exp.get(t,false) else "▼",e.matches.size()],ex.get_center()+Vector2(0,3),8,INK,true,42)
				row_rects.append(["exp",t,ex.grow(2).intersection(view)])
			row_rects.append(["row",t,row.intersection(view)])
		y+=46
		if exp.get(t,false) or focus>=0:
			for idx in e.matches:
				var sub:=Rect2(view.position.x+12,y,rw-24,28)
				if sub.intersects(view):
					var chosen: bool=sel.get(t,-1)==int(idx)
					m._ui_rect(sub,Color("e2f1e6") if chosen else Color("efe1c3"))
					_frame(m,sub,TEAL_C if chosen else Color("d0c19b"),1.0)
					_radio(m,sub.position+Vector2(11,14),chosen)
					var g: Dictionary=m.bag[int(idx)]
					m._text("%s · %.1fcm"%[m.GRADE_N[int(g.grade)],float(g.len)],Vector2(sub.position.x+22,sub.position.y+12),9,INK,false,110)
					m._text("%d비늘"%int(g.get("price",0)),Vector2(sub.position.x+22,sub.position.y+23),8,Color("9a6f1c"),false,70)
					if int(idx)==int(e.rec): m._text("추천",Vector2(sub.end.x-8-m._text_w("추천",9),sub.position.y+17),9,Color("1f6f6b"),false,30)
					row_rects.append(["pick",[t,int(idx)],sub.intersection(view)])
				y+=31
		y+=2
	content_h=y+scroll-view.position.y+2
	_clip_end(m,mark,view)
	rects["rows"]=row_rects
	if list.is_empty(): m._text("지금 기증할 수 있는 물고기가 없어요",view.get_center(),10,SUBINK,true,200)
	# 하단 고정 영역
	var fy:=r.end.y-foot_h
	m._ui_rect(Rect2(r.position.x+10,fy,r.size.x-20,1),Color("c6b68f"))
	m._text("선택한 물고기 %d마리"%n_sel,Vector2(r.position.x+16,fy+17),11,INK,false,120)
	var dn:="번들 %d → %d / %d종"%[prog[0],after,prog[1]]
	m._text(dn,Vector2(r.end.x-16-m._text_w(dn,9),fy+16),9,Color("1f6f6b"),false,110)
	var note: String=notice if notice!="" else _reward_note(m,u)
	m._text(note,Vector2(135,fy+31),9,SUBINK,true,226)
	var bw:=r.size.x-32
	var go:=Rect2(r.position.x+16,fy+38,bw*0.62,28)
	var all_b:=Rect2(go.end.x+4,fy+38,bw-go.size.x-4,28)
	if n_sel>0:
		preload("res://addons/reservoir/shop_restyle.gd").draw_art(m,"button",go)
		m._text("선택한 %d마리 기증하기"%n_sel,go.get_center()+Vector2(0,4),11,Color("fff0d1"),true,go.size.x-8)
	else:
		m._ui_rect(go,Color("b9ad92"));_frame(m,go,Color("8e7a58"),1.0)
		m._text("선택한 물고기가 없어요",go.get_center()+Vector2(0,4),10,Color("6e6350"),true,go.size.x-8)
	rects["go"]=go
	u.button(m,"pick_bulk","전체 기증",all_b);rects["pick_bulk"]=all_b
	var cl:=Rect2(r.position.x+16,fy+70,bw,22)
	u.button(m,"pick_close","닫기",cl);rects["pick_close"]=cl
	if confirm_open: _confirm(m,h,u)
func _count_fish(list: Array) -> int:
	var n:=0
	for e in list: n+=e.matches.size()
	return n
# 선택에 따른 예상 보상 변화(실제 계산식 사용): 서브 번들 첫 낚시터만 기증 가치로 달라진다
func _reward_note(m, u) -> String:
	if u.region==0 and u.tab==1 and not sel.is_empty():
		var before:int=u.reward_preview_amount(m,0,1)
		var value:int=int(m.progression.bundle_values.get(m.progression.bundle_key(0,1),0))+total_value(m,u)
		var targets: Array=m.progression.bundle_targets(0,1);var counts: Array=m.progression.bundle_counts(0,1)
		for i in targets.size():
			var missing: int=maxi(0,int(targets[i].count)-int(counts[i]))
			if sel.has(i): missing-=1
			if missing>0:
				var sp: int=u.species_id(targets[i])
				value+=missing*m.fish_price(sp,u.star(sp),0,1.0)
		var after:int=m.progression.reward_gold(0,1,value)
		return "예상 보상 %s → %s 비늘"%[u._amount(before),u._amount(after)]
	if u.region<5: return "보상 금액은 선택해도 달라지지 않아요" if u.tab!=1 or u.region!=0 else "선택한 개체의 가치로 보상이 정해져요"
	return ""

func _confirm(m, h: float, u) -> void:
	m.text_items=m.text_items.filter(func(it): return it[1].y<m.top_y)
	m._ui_rect(Rect2(-m.ox,0,270+2*m.ox,h),Color(0.025,0.04,0.07,0.6))
	var n:=confirm_picks.size()
	var rh:=26.0
	var rr:=Rect2(24,roundf(h/2.0)-(n*rh+112)/2.0,222,n*rh+112)
	m._ui_style_box(m.sb_panel,rr)
	m._text("선택한 %d마리를 기증할까요?"%n,Vector2(135,rr.position.y+27),12,Color("513b29"),true,200)
	m._text("기증하면 물고기가 소모돼요",Vector2(135,rr.position.y+43),9,SUBINK,true,200)
	var has_rare:=false
	for i in n:
		var f: Dictionary=confirm_picks[i].fish
		var rare: bool=int(f.grade)>=PROTECT_GRADE
		if rare: has_rare=true
		var row:=Rect2(rr.position.x+14,rr.position.y+52+i*rh,rr.size.x-28,rh-2)
		m._ui_rect(row,Color("f6dcd0") if rare else Color("f3e6c9"))
		m._ui_fish(int(f.sp),Rect2(row.position.x+3,row.position.y+2,28,row.size.y-4))
		m._text(u.species_name(m,int(f.sp)),Vector2(row.position.x+36,row.position.y+10),9,INK,false,80)
		m._text("%s · %.1fcm"%[m.GRADE_N[int(f.grade)],float(f.len)],Vector2(row.position.x+36,row.position.y+21),8,Color("a23b2a") if rare else SUBINK,false,100)
		m._text("%d비늘"%int(f.get("price",0)),Vector2(row.end.x-4-m._text_w("%d비늘"%int(f.get("price",0)),8),row.position.y+16),8,Color("9a6f1c"),false,60)
	m._text("유니크 이상 물고기가 포함돼요" if has_rare else "",Vector2(135,rr.end.y-62),9,Color("a23b2a"),true,200)
	var ok:=Rect2(rr.position.x+14,rr.end.y-48,100,30);var no:=Rect2(rr.end.x-114,rr.end.y-48,100,30)
	preload("res://addons/reservoir/shop_restyle.gd").draw_art(m,"button",ok)
	m._text("기증하기",ok.get_center()+Vector2(0,4),11,Color("fff0d1"),true,92)
	u.button(m,"confirm_no","취소",no)
	rects["confirm_ok"]=ok;rects["confirm_no"]=no
# --- 입력 --------------------------------------------------------------
func _in_view(p: Vector2) -> bool: return view.has_point(p)
func max_scroll() -> float: return maxf(0.0,content_h-view.size.y)
func input_event(u, m, e: InputEvent) -> bool:
	if not open: return false
	if (e is InputEventMouseButton or e is InputEventMouseMotion) and Time.get_ticks_msec()<native_until: return true
	var off:=Vector2(m.ox,0)
	if e is InputEventScreenTouch:
		var p: Vector2=e.position-off
		if e.pressed and touch_id<0:
			touch_id=e.index;native_until=Time.get_ticks_msec()+350;_down(p)
		elif e.index==touch_id and not e.pressed:
			native_until=Time.get_ticks_msec()+350
			if e.canceled: pointer=false
			else: _up(u,m,p)
			touch_id=-1
		return true
	if e is InputEventScreenDrag:
		if e.index==touch_id: native_until=Time.get_ticks_msec()+350;_move(e.position-off)
		return true
	if e is InputEventMouseButton:
		var p: Vector2=e.position-off
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if _in_view(p): scroll=clampf(scroll+(40.0 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -40.0),0.0,max_scroll())
			return true
		if e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed: _down(p)
			else: _up(u,m,p)
		return true
	if e is InputEventMouseMotion: _move(e.position-off)
	return true
func _down(p: Vector2) -> void:
	pointer=true;start=p;last=p;moved=false
func _move(p: Vector2) -> void:
	if not pointer: return
	if not moved and p.distance_to(start)>6.0: moved=true
	if moved and not confirm_open and _in_view(start): scroll=clampf(scroll-(p.y-last.y),0.0,max_scroll())
	last=p
func _up(u, m, p: Vector2) -> void:
	if not pointer: return
	pointer=false
	if not moved: tap(u,m,p)
# 탭 처리(테스트와 실제 입력 모두 사용)
func tap(u, m, p: Vector2) -> void:
	m.play("ui")
	if confirm_open:
		if rects.get("confirm_ok",Rect2()).has_point(p): confirm_open=false;_donate(u,m,confirm_picks)
		elif rects.get("confirm_no",Rect2()).has_point(p): confirm_open=false;confirm_picks=[]
		return
	notice=""
	if rects.get("pick_close",Rect2()).has_point(p): reset();return
	if rects.get("pick_all",Rect2()).has_point(p) and focus<0: select_all(m,u);return
	if rects.get("pick_none",Rect2()).has_point(p) and focus<0: clear();return
	if rects.get("pick_bulk",Rect2()).has_point(p):
		u.bulk_plan=m.progression.donation_plan(m,u.region,u.tab);u.bulk_page=0;u.bulk_open=true;u.dialog_notice="";return
	if rects.get("go",Rect2()).has_point(p): _request(u,m);return
	if not _in_view(p): return
	for item in rects.get("rows",[]):
		if not item[2].has_point(p): continue
		var t: int=int(item[1]) if item[0]!="pick" else int(item[1][0])
		match item[0]:
			"exp": exp[t]=not exp.get(t,false)
			"pick":
				var idx: int=int(item[1][1])
				if sel.get(t,-1)==idx: sel.erase(t)
				else: sel[t]=idx
			"row":
				if sel.has(t): sel.erase(t)
				else:
					for e in entries(m,u.region,u.tab):
						if int(e.target)==t: sel[t]=int(e.rec)
		return
func _request(u, m) -> void:
	var picks: Array=[]
	for p in selected_picks():
		var i:=int(p.index)
		if i<0 or i>=m.bag.size(): continue
		picks.append({"target":int(p.target),"index":i,"fish":m.bag[i].duplicate(true)})
	if picks.is_empty(): return
	var rare:=false
	for p in picks:
		if int(p.fish.grade)>=PROTECT_GRADE: rare=true
	if picks.size()==1 and not rare: _donate(u,m,picks)
	else: confirm_picks=picks;confirm_open=true
func _donate(u, m, picks: Array) -> void:
	if busy or picks.is_empty(): return
	busy=true
	var before: int=u.progress(m,u.region,u.tab)[0]
	var n: int=m.progression.donate_selected(m,u.region,u.tab,picks)
	busy=false
	if n>0:
		var ts: Array=[]
		for p in picks: ts.append(int(p.target))
		reset();u.after_donate(m,ts,before)
	else:
		confirm_picks=[];sel={};notice="기증하지 못했어요. 목록을 확인해 주세요"
