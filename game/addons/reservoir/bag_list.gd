extends RefCounted
# View-only grouping. The original bag specimens and their individual values stay intact.
const PITCH := 54.0
const COLS := 3
const CARD := Vector2(72,84)
const GAP := Vector2(7,6)
const SORTS := ["등급순","무게순","획득순"]
var sort_mode := 0
var sort_rects: Array=[]
var sorted_cache: Array=[]
var sorted_key := ""
var scroll := 0.0
var detail_scroll := 0.0
var viewport := Rect2()
var detail_viewport := Rect2()
var rows: Array=[]
var detail_indices: Array=[]
var groups_cache: Array=[]
var grouped_hash: int = 0
var grouped_valid := false
var regroup_count := 0
var image_bounds: Array=[]
var badge_bounds: Array=[]
var pointer := false
var dragged := false
var touch_index := -1
var last_touch := -1000
var start := Vector2.ZERO
var last := Vector2.ZERO
var detail_rects := {}
static func groups(items: Array) -> Array:
	var result: Array=[];var lookup: Dictionary={}
	for i in items.size():
		var f: Dictionary=items[i]
		var key: String="%d:%d"%[int(f.sp),int(f.grade)]
		if not lookup.has(key):
			lookup[key]=result.size();result.append({"sp":int(f.sp),"grade":int(f.grade),"indices":[],"min_weight":float(f.w),"max_weight":float(f.w),"total":0.0,"last":i})
		var g: Dictionary=result[int(lookup[key])]
		g.indices.append(i);g.total+=float(f.w);g.last=i;g.min_weight=minf(g.min_weight,float(f.w));g.max_weight=maxf(g.max_weight,float(f.w))
	return result
func reset() -> void:
	scroll=0;detail_scroll=0;pointer=false;dragged=false;touch_index=-1
	grouped_valid=false
func refresh_groups(items: Array) -> void:
	var fingerprint: int=items.hash()
	if grouped_valid and fingerprint==grouped_hash: return
	groups_cache=groups(items);grouped_hash=fingerprint;grouped_valid=true;regroup_count+=1
func weight(m,g: Dictionary) -> String:
	return m._wtxt(g.min_weight) if is_equal_approx(g.min_weight,g.max_weight) else "%s~%s"%[m._wtxt(g.min_weight),m._wtxt(g.max_weight)]
const GRADE_TEXT: = [Color("9aa5a9"), Color("4fa3ff"), Color("b06cff"), Color("ffb340"), Color("ff6fa8")]
func badge(m, grade: int, r: Rect2, left: bool = false) -> void:
	var font: Font=m.fonts[0]
	var baseline: float=roundf(r.get_center().y+(font.get_ascent(10)-font.get_descent(10))/2.0)
	var text: String=m.GRADE_N[grade]
	var w: float=m._text_w(text,10)
	var x: float=r.position.x if left else roundf(r.get_center().x-w/2.0)
	var cx: float=x
	for i in text.length():
		var ch: String=text[i]
		var col: Color=GRADE_TEXT[grade]
		var dy: float=0.0
		if grade>=2:
			var wave: float=pow(maxf(0.0,sin(m.ui_clock*3.0-i*0.9)),6.0)
			if grade==2: col=col.lerp(Color.WHITE,wave*0.5)
			elif grade==3: col=col.lerp(Color("fff2b0"),wave*0.85)
			else:
				col=col.lerp(Color.from_hsv(fmod(m.ui_clock*0.25+i*0.14,1.0),0.5,1.0),0.7).lerp(Color.WHITE,wave*0.5)
				dy=roundf(sin(m.ui_clock*4.0+i*1.3))
		var p:=Vector2(cx,baseline+dy)
		for o in [Vector2(-1,0),Vector2(1,0),Vector2(0,1),Vector2(0,-1)]: m._text(ch,p+o,10,Color("2a1a10"),false,16)
		m._text(ch,p,10,col,false,16)
		cx+=m._text_w(ch,10)
	if grade==4 and fmod(m.ui_clock,1.6)<0.35:
		var sx: float=x+roundf(w*fmod(m.ui_clock,1.6)/0.35)
		m._ui_rect(Rect2(sx,baseline-11,2,2),Color.WHITE)
	badge_bounds.append({"rect":r,"text_center":Vector2(x+w/2.0,baseline),"grade":grade,"left":left})
func grid_height() -> float:
	return maxf(0,ceilf(sorted_cache.size()/float(COLS))*(CARD.y+GAP.y)-GAP.y)
func max_scroll(detail: bool=false) -> float:
	return maxf(0,detail_indices.size()*PITCH-detail_viewport.size.y) if detail else maxf(0,grid_height()-viewport.size.y)
func scrollbar(m, area: Rect2, offset: float, maximum: float, content: float) -> void:
	if maximum<=0: return
	var size: float=maxf(20,area.size.y*area.size.y/content)
	m._ui_rect(Rect2(area.end.x+2,area.position.y,2,area.size.y),Color("d3c39e"))
	m._ui_rect(Rect2(area.end.x+2,area.position.y+offset/maximum*(area.size.y-size),2,size),Color("9d7c4c"))
func sort_groups() -> void:
	var key:="%d:%d:%d"%[sort_mode,regroup_count,groups_cache.size()]
	if key==sorted_key: return
	sorted_key=key;sorted_cache=groups_cache.duplicate()
	match sort_mode:
		0: sorted_cache.sort_custom(func(a,b):return int(a.grade)>int(b.grade) if a.grade!=b.grade else int(a.sp)<int(b.sp))
		1: sorted_cache.sort_custom(func(a,b):return float(a.total)>float(b.total))
		_: sorted_cache.sort_custom(func(a,b):return int(a.last)>int(b.last))
const CARD_BG: = [Color("e6dcc0"),Color("dde8ea"),Color("e6dcee"),Color("f0e3bb"),Color("f0dde6")]
const CARD_EDGE: = [Color("a39373"),Color("3f84c9"),Color("8a52cc"),Color("d9962a"),Color("e0709a")]
const SILHOUETTE: = ["...xxxx.....",".xxxxxxxx.x.","xxxxxxxxxxxx",".xxxxxxxx.x.","...xxxx....."]
func empty_slot(m, r: Rect2) -> void:
	m._ui_rect(r,Color("c9b88f",0.5))
	m._ui_rect(r.grow(-1),Color("e3d8b8",0.55))
	var o:=r.get_center()-Vector2(12,5)
	for y in SILHOUETTE.size():
		for x in 12:
			if SILHOUETTE[y][x]=="x": m._ui_rect(Rect2(o+Vector2(x*2,y*2),Vector2(2,2)),Color("c9b88f",0.5))
func card(m, r: Rect2, g: Dictionary) -> void:
	var grade: int=int(g.grade)
	var edge: Color=CARD_EDGE[grade] if grade<4 else m._aura_col(4,m.ui_clock*1000,1)
	m._ui_rect(r,edge)
	m._ui_rect(r.grow(-2),CARD_BG[grade])
	m._ui_rect(Rect2(r.position+Vector2(2,2),Vector2(r.size.x-4,15)),edge.lerp(CARD_BG[grade],0.72))
	badge(m,grade,Rect2(r.position+Vector2(4,3),Vector2(r.size.x-8,13)))
	var box:=Rect2(r.position+Vector2(6,19),Vector2(60,34))
	var actual: Rect2=m._ui_fish(int(g.sp),box)
	image_bounds.append({"row":r,"box":box,"image":actual})
	var nm: String=m.FISH_NAME[int(g.sp)]
	var fs:int=9 if m._text_w(nm,9)<=66 else 8
	if m._text_w(nm,fs)>66:
		var cut: String=nm
		while cut.length()>1 and m._text_w(cut+"..",fs)>66: cut=cut.left(cut.length()-1)
		nm=cut+".."
	m._text(nm,r.position+Vector2(r.size.x/2,62),fs,Color("382619"),true,68)
	m._text("%d마리"%g.indices.size(),r.position+Vector2(6,77),8,Color("513b29"),false,32)
	var wt: String=m._wtxt(float(g.total))
	m._text(wt,r.position+Vector2(r.size.x-6-m._text_w(wt,8),77),8,Color("7c6448"),false,38)
func draw(m) -> void:
	var inv=m.inventory
	var h: float=m.get_viewport_rect().size.y
	var height: float=minf(444,h-88)
	var r:=Rect2(10,floorf((h-height)/2),250,height)
	m.text_items=m.text_items.filter(func(it):return it[1].y<r.position.y-7)
	m._ui_rect(Rect2(-m.ox,0,270+2*m.ox,h),Color(0.04,0.06,0.1,0.78))
	var k: float=1.0
	var ease: float=1-pow(1-k,3)
	var scale:=Vector2(lerpf(0.88,1,ease),lerpf(0.06,1,ease))
	var first: int=m.text_items.size();var anchor:=r.get_center()
	m.ui_commands.append(["transform",anchor-anchor*scale,scale])
	m._ui_style_box(m.sb_panel,r)
	preload("res://addons/reservoir/ui_theme.gd").title(m,r,"가방")
	var close:=Rect2(r.end.x-36,r.position.y+11,22,23)
	m._ui_texture(m.icons.close,close.position)
	inv.rects={"panel":r,"close":close.grow(4),"cells":[]};inv.tab_rects.clear()
	for i in 3:
		var key: String=["fish","inventory","equipment"][i]
		var tr:=Rect2(r.position+Vector2(10+i*78,45),Vector2(74,25))
		m._ui_style_box(m.sb_btn if i==0 else m.sb_chip,tr)
		if i==0: m._ui_rect(tr.grow(-3),Color("3f9c8f"))
		m._text(["물고기","인벤토리","장비"][i],tr.get_center()+Vector2(0,4),10,Color("fff6dc") if i==0 else Color("513b29"),true,70)
		inv.tab_rects[key]=tr
	refresh_groups(m.bag);sort_groups();rows=[];image_bounds=[];badge_bounds=[];sort_rects=[]
	var strip:=Rect2(r.position+Vector2(10,77),Vector2(230,40))
	m._ui_style_box(m.sb_chip,strip)
	var bag_icon=m.V.tool_icons.get(preload("res://addons/reservoir/equipment_art.gd").container_name(m.bag_lv))
	if bag_icon: m._ui_texture_rect(bag_icon,Rect2(strip.position+Vector2(6,6),Vector2(28,28)))
	var gx: float=strip.position.x+(40 if bag_icon else 10)
	m._text(m.BAG_NAME[m.bag_lv],Vector2(gx,strip.position.y+16),10,Color("382619"),false,100)
	var wtext:="%s / %s"%[m._wtxt(m.bag_weight()),m._wtxt(m.bag_cap())]
	m._text(wtext,Vector2(strip.end.x-8-m._text_w(wtext,9),strip.position.y+16),9,Color("513b29"),false,100)
	var gauge:=Rect2(gx,strip.position.y+23,strip.end.x-8-gx,9)
	var ratio: float=clampf(m.bag_weight()/maxf(0.001,m.bag_cap()),0,1)
	m._ui_rect(gauge,Color("3a2a18"));m._ui_rect(gauge.grow(-1),Color("6f5a3c"))
	if ratio>0: m._ui_rect(Rect2(gauge.position+Vector2(1,1),Vector2(roundf((gauge.size.x-2)*ratio),gauge.size.y-2)),Color("d9783a") if ratio>=0.9 else Color("3f9c8f"))
	for i in 3:
		var sr:=Rect2(r.position+Vector2(10+i*60,122),Vector2(56,20))
		m._ui_style_box(m.sb_btn if i==sort_mode else m.sb_chip,sr)
		if i==sort_mode: m._ui_rect(sr.grow(-3),Color("3f9c8f"))
		m._text(SORTS[i],sr.get_center()+Vector2(0,4),9,Color("fff6dc") if i==sort_mode else Color("513b29"),true,52)
		sort_rects.append(sr)
	var cnt:="%d마리"%m.bag.size()
	m._text(cnt,Vector2(r.end.x-10-m._text_w(cnt,9),r.position.y+136),9,Color("7c6448"),false,60)
	viewport=Rect2(r.position+Vector2(10,148),Vector2(230,r.size.y-158))
	scroll=clampf(scroll,0,max_scroll())
	var first_command: int=m.ui_commands.size();var first_text: int=m.text_items.size()
	var pitch_y: float=CARD.y+GAP.y
	var total_cells: int=sorted_cache.size()+COLS*(ceili(viewport.size.y/pitch_y)+1)
	for i in total_cells:
		var cell:=Rect2(viewport.position+Vector2((i%COLS)*(CARD.x+GAP.x),(i/COLS)*pitch_y-roundf(scroll)),CARD)
		var visible: Rect2=cell.intersection(viewport)
		if not visible.has_area(): continue
		if i<sorted_cache.size():
			card(m,cell,sorted_cache[i])
			rows.append({"rect":visible,"sp":int(sorted_cache[i].sp),"grade":int(sorted_cache[i].grade)})
		else: empty_slot(m,cell)
	if sorted_cache.is_empty(): m._text("보관통이 비었어요",viewport.get_center(),11,Color("7c6448"),true,150)
	var cmds: Array=m.ui_commands.slice(first_command);var txts: Array=m.text_items.slice(first_text)
	m.ui_commands.resize(first_command);m.text_items.resize(first_text)
	m.ui_commands.append(["clip_group",viewport,cmds,txts])
	scrollbar(m,viewport,scroll,max_scroll(),grid_height())
	inv._finish(m,first,anchor,scale,k)
func press(m,p: Vector2) -> void:
	var inv=m.inventory
	if inv.rects.get("close",Rect2()).has_point(p) or not inv.rects.get("panel",Rect2()).has_point(p):
		m.market_open=false;inv.displayed=false;pointer=false;return
	for key in inv.tab_rects:
		if inv.tab_rects[key].has_point(p): inv.tab=key;m.equipment.page=0;pointer=false;return
	for i in sort_rects.size():
		if sort_rects[i].has_point(p): sort_mode=i;scroll=0;pointer=false;return
	for row in rows:
		if row.rect.has_point(p): inv.open_group(row.sp,row.grade);pointer=false;return
func draw_detail(m) -> void:
	var inv=m.inventory;var h: float=m.get_viewport_rect().size.y
	m.text_items=m.text_items.filter(func(it):return it[1].y<m.top_y+40)
	m._ui_rect(Rect2(-m.ox,0,270+2*m.ox,h),Color(0.025,0.04,0.07,0.82))
	var r:=Rect2(18,roundf(h/2)-170,234,340)
	m._ui_style_box(m.sb_panel,r)
	m._text(m.FISH_NAME[inv.selected],Vector2(135,r.position.y+27),13,Color("382619"),true,210)
	badge(m,inv.selected_grade,Rect2(106,r.position.y+39,58,20))
	m._ui_fish(inv.selected,Rect2(85,r.position.y+61,100,42))
	detail_indices=[]
	for i in m.bag.size():
		var f: Dictionary=m.bag[i]
		if int(f.sp)==inv.selected and int(f.grade)==inv.selected_grade: detail_indices.append(i)
	m._text("보유 %d마리"%detail_indices.size(),Vector2(135,r.position.y+117),10,Color("513b29"),true,210)
	detail_viewport=Rect2(29,r.position.y+129,210,150)
	detail_scroll=clampf(detail_scroll,0,max_scroll(true))
	for i in detail_indices.size():
		var yy: float=detail_viewport.position.y+i*PITCH-roundf(detail_scroll)
		var row:=Rect2(detail_viewport.position.x,yy,210,49)
		if row.position.y<detail_viewport.position.y or row.end.y>detail_viewport.end.y: continue
		var f: Dictionary=m.bag[int(detail_indices[i])]
		m._ui_style_box(m.sb_chip,row)
		m._text("%d번 · %.1fcm"%[i+1,float(f.get("len",0))],row.position+Vector2(8,18),10,Color("513b29"),false,122)
		m._text(m._wtxt(float(f.w)),row.position+Vector2(172,18),10,Color("513b29"),true,58)
		m._text("판매가 %d 비늘"%int(f.get("price",0)),row.position+Vector2(8,37),9,Color("7c6448"),false,192)
	scrollbar(m,detail_viewport,detail_scroll,max_scroll(true),detail_indices.size()*PITCH)
	var stats:=Rect2(31,r.end.y-43,102,27);var close:=Rect2(139,r.end.y-43,99,27)
	for button in [stats,close]: m._ui_style_box(m.sb_btn,button)
	m._text("도감 통계",stats.get_center()+Vector2(0,4),10,Color("513b29"),true,94)
	m._text("닫기",close.get_center()+Vector2(0,4),11,Color("513b29"),true,91)
	detail_rects={"panel":r,"stats":stats,"close":close}
func detail_press(inv,p: Vector2) -> void:
	if detail_rects.get("stats",Rect2()).has_point(p): inv.selected_grade=-1;pointer=false;return
	if detail_rects.get("close",Rect2()).has_point(p) or not detail_rects.get("panel",Rect2()).has_point(p): inv.selected=-1;inv.selected_grade=-1;pointer=false
func move_scroll(delta: float, detail: bool) -> void:
	if detail: detail_scroll=clampf(detail_scroll+delta,0,max_scroll(true))
	else: scroll=clampf(scroll+delta,0,max_scroll())
func input_event(m,e: InputEvent) -> bool:
	return m.inventory.input_event(m,e)
