extends RefCounted
const Art=preload("res://addons/reservoir/shop_restyle.gd")
const Stage=preload("res://addons/reservoir/desk_stage.gd")
const Codex=preload("res://addons/reservoir/codex_ui.gd")
# View-only grouping. The original bag specimens and their individual values stay intact.
const PITCH := 54.0
const COLS := 3
const CARD := Vector2(72,92)
const GAP := Vector2(5.5,6)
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
const CARD_EDGE: = [Color("a39373"),Color("3f84c9"),Color("8a52cc"),Color("d9962a"),Color("e0709a")]
## 등급 테두리 빛깔. 신화는 분홍과 주황 사이를 흐른다
static func edge_of(m, grade: int) -> Color: return CARD_EDGE[grade] if grade<4 else Color.from_hsv(fposmod(0.965+0.075*sin(m.ui_clock*2.2),1.0),0.62,0.96)
const CARD_SEA: = [[Color("cddfe2"),Color("7f9ea8")],[Color("a9d6f4"),Color("3a78b8")],[Color("d8bcf6"),Color("6c42b0")],[Color("ffe6a6"),Color("bf8226")],[Color("ffcbe0"),Color("a8447a")]]
const SILHOUETTE: = ["...xxxx.....",".xxxxxxxx.x.","xxxxxxxxxxxx",".xxxxxxxx.x.","...xxxx....."]
func empty_slot(m, r: Rect2) -> void:
	m._ui_rect(r,Color("b89a68",0.42));m._ui_rect(r.grow(-1),Color("eadcb8",0.62));m._ui_rect(Rect2(r.position+Vector2(4,4),Vector2(64,50)),Color("b89a68",0.20))
	var o:=r.position+Vector2(24,24)
	for y in SILHOUETTE.size():
		for x in 12:
			if SILHOUETTE[y][x]=="x": m._ui_rect(Rect2(o+Vector2(x*2,y*2),Vector2(2,2)),Color("b89a68",0.45))
## 물고기 한 묶음: 등급 빛깔의 물속 창에서 헤엄친다. 등급이 높을수록 창 안이 화려하다
func card(m, r: Rect2, g: Dictionary) -> void:
	var grade: int=int(g.grade);var sp: int=int(g.sp);var t: float=m.ui_clock;var inv=m.inventory
	if inv.pointer and not inv.dragged and r.has_point(inv.last): r.position.y+=1.0
	var edge:=edge_of(m,grade)
	m._ui_rect(Rect2(r.position+Vector2(1,3),r.size),Color(0.2,0.12,0.05,0.22));m._ui_rect(r,edge.darkened(0.35));m._ui_rect(r.grow(-1),edge.lightened(0.25));m._ui_rect(r.grow(-2),Color("fffaea"));m.ui_commands.append(["mark",r])
	var win:=Rect2(r.position+Vector2(4,4),Vector2(64,50));var sea: Array=CARD_SEA[grade];m._ui_rect(win.grow(1),edge.darkened(0.45))
	for i in 5: m._ui_rect(Rect2(win.position+Vector2(0,i*10),Vector2(64,10)),(sea[0] as Color).lerp(sea[1],i/4.0))
	for i in 2: m._ui_rect(Rect2(win.position+Vector2(fposmod(sp*17.0+i*29.0+t*(5.0+i*3.0),52.0),4+i*5+roundf(sin(t*1.4+i+sp))).round(),Vector2(11,1)),Color(1,1,1,0.34))
	var c:=win.get_center()+Vector2(0,4)
	if grade>=3: var pulse:=0.55+0.25*sin(t*2.4+sp);m._ui_texture_rect(m.desk.sheet("glow"),Rect2(c-Vector2(32,29),Vector2(64,54)),false,Color(1.0,0.86,0.45,pulse) if grade==3 else Color.from_hsv(fposmod(t*0.18+sp*0.07,1.0),0.45,1.0,pulse+0.1))
	for i in [0,2,3,5,7][grade]:      # 떠오르는 빛알
		var k:=fposmod(t*(0.22+0.04*(i%3))+i*0.37+sp*0.13,1.0);var q:=Vector2(win.position.x+6+fposmod(i*23.0+sp*7.0,52.0)+sin(t*2.0+i)*2.0,win.end.y-4-k*42.0).round();m._ui_rect(Rect2(q,Vector2.ONE*(2.0 if i%2==0 else 1.0)),Color(1,1,0.86 if grade>2 else 1.0,0.75*sin(k*PI)))
	var box:=Rect2(r.position+Vector2(6,17+roundf(sin(t*1.7+sp*1.3+grade)*1.4)),Vector2(60,34))
	var actual: Rect2=m._ui_fish(sp,box)
	image_bounds.append({"row":r,"box":box,"image":actual})
	if grade>=2: Stage.glint(m,win.grow(3),fposmod(t*0.6-sp*0.17,[1,1,4.2,3.2,2.4][grade])/0.5,Color(1,1,1,0.34))
	if grade==4:
		for i in 2: var a:=fposmod(t*0.7+i*0.5,1.0);var q:=(win.position+Vector2(10+i*40,14+i*18)).round();var s:=roundf(3.0*sin(a*PI));m._ui_rect(Rect2(q.x-s,q.y,s*2+1,1),Color.WHITE);m._ui_rect(Rect2(q.x,q.y-s,1,s*2+1),Color.WHITE)
	var w:=ceilf((m._text_w(m.GRADE_N[grade],10)+8.0)/2.0)*2.0;var tag:=Rect2(r.position+Vector2(2,2),Vector2(w,14));m._ui_rect(tag,edge.darkened(0.2));m._ui_rect(Rect2(tag.position,Vector2(w-1,13)),Color("2a1a14").lerp(edge,0.12));badge(m,grade,tag)
	var f: Array=Codex.fit_name(m,m.FISH_NAME[sp],10,66);m._text(f[0],r.position+Vector2(36,67),f[1],Color("382619"),true,70)
	m._ui_rect(Rect2(r.position+Vector2(6,72),Vector2(60,1)),Color("b89a68",0.45))
	m._text("%d마리"%g.indices.size(),r.position+Vector2(6,84),9,Color("a8641c") if g.indices.size()>1 else Color("6e5c49"),false,34)
	var wt: String=m._wtxt(float(g.total));m._text(wt,r.position+Vector2(66-m._text_w(wt,9),84),9,Color("7c6448"),false,40)
## 보관통: 담긴 만큼 물이 차오른다. 거의 차면 주황, 넘치면 붉게 뛴다
func container(m,strip: Rect2) -> void:
	Art.draw_art(m,"card",strip);var ratio: float=m.bag_weight()/maxf(0.001,m.bag_cap());var hot:=ratio>=0.9
	var bag_icon=m.V.tool_icons.get(preload("res://addons/reservoir/equipment_art.gd").container_name(m.bag_lv));var hop:=roundf(maxf(0.0,sin(m.ui_clock*(6.0 if hot else 2.0)))*(2.0 if hot else 1.0))
	m._ui_rect(Rect2(strip.position+Vector2(10,36),Vector2(26,2)),Color(0.22,0.15,0.1,0.2))
	if bag_icon: m._ui_texture_rect(bag_icon,Rect2(strip.position+Vector2(7,6-hop),Vector2(32,32)))
	else: m._ui_texture_rect(m.desk.sheet("badge_bag"),Rect2(strip.position+Vector2(8,7-hop),Vector2(30,30)))
	m._text(m.BAG_NAME[m.bag_lv],strip.position+Vector2(45,17),11,Color("382619"),false,96)
	var wt:="%s / %s"%[m._wtxt(m.bag_weight()),m._wtxt(m.bag_cap())];m._text(wt,Vector2(strip.end.x-10-m._text_w(wt,10),strip.position.y+17),10,Color("b3322a") if ratio>=1.0 else Color("6e5c49"),false,110)
	var g:=Rect2(strip.position+Vector2(45,24),Vector2(strip.size.x-55,12));m._ui_rect(g.grow(1),Color("c9963a"));m._ui_rect(g,Color("1a120c"));m._ui_rect(g.grow(-1),Color("3a2c1e"));var fill:=roundf((g.size.x-2)*clampf(ratio,0.0,1.0))
	if fill>0.0:
		var ink: Color=Color("d8452f") if ratio>=1.0 else (Color("e08a3a") if hot else Color("35a7b0"));if hot: ink=ink.lightened(0.18*maxf(0.0,sin(m.ui_clock*6.0)))
		m._ui_rect(Rect2(g.position+Vector2.ONE,Vector2(fill,10)),ink.darkened(0.22))
		for i in int(ceilf(fill/3.0)): var x:=i*3.0;var up:=roundf(1.4+1.4*sin(x*0.16-m.ui_clock*3.4));m._ui_rect(Rect2(g.position+Vector2(1+x,1+up),Vector2(minf(3.0,fill-x),10-up)),ink);m._ui_rect(Rect2(g.position+Vector2(1+x,1+up),Vector2(minf(3.0,fill-x),1)),ink.lightened(0.55))
	for i in range(1,4): m._ui_rect(Rect2(roundf(g.position.x+g.size.x*i/4.0),g.position.y+1,1,3),Color(1,1,1,0.35))
func draw(m,r: Rect2) -> void:
	refresh_groups(m.bag);sort_groups();rows=[];image_bounds=[];badge_bounds=[];sort_rects=[]
	container(m,Rect2(r.position+Vector2(12,82),Vector2(230,44)))
	for i in 3:
		var sr:=Rect2(r.position+Vector2(12+i*55,131),Vector2(53,22));var on:=i==sort_mode
		Art.draw_art(m,"button" if on else "card",sr);m._text(SORTS[i],sr.get_center()+Vector2(0,4),10,Color("fff0d1") if on else Color("6e5c49"),true,50);sort_rects.append(sr)
	var cnt:="%d마리"%m.bag.size();m._text(cnt,Vector2(r.end.x-13-m._text_w(cnt,11),r.position.y+146),11,Color("382619"),false,60)
	viewport=Rect2(r.position+Vector2(12,159),Vector2(227,r.size.y-170))
	scroll=clampf(scroll,0,max_scroll())
	var first_command: int=m.ui_commands.size();var first_text: int=m.text_items.size()
	var pitch_y: float=CARD.y+GAP.y
	var total_cells: int=sorted_cache.size()+COLS*(ceili(viewport.size.y/pitch_y)+1)
	if sorted_cache.size()%COLS>0: total_cells+=COLS-sorted_cache.size()%COLS
	for i in total_cells:
		var cell:=Rect2(viewport.position+Vector2(roundf((i%COLS)*(CARD.x+GAP.x)),(i/COLS)*pitch_y-roundf(scroll)),CARD)
		var visible: Rect2=cell.intersection(viewport)
		if not visible.has_area(): continue
		if i<sorted_cache.size():
			card(m,cell,sorted_cache[i])
			rows.append({"rect":visible,"sp":int(sorted_cache[i].sp),"grade":int(sorted_cache[i].grade)})
		else: empty_slot(m,cell)
	if sorted_cache.is_empty():
		var c:=viewport.get_center();m._ui_rect(Rect2(c-Vector2(92,24),Vector2(184,48)),Color("fffaea",0.94));m._ui_rect(Rect2(c-Vector2(92,24),Vector2(184,48)),Color("b89a68"),false,1.0);m._text("보관통이 비었어요",c+Vector2(0,-3),12,Color("382619"),true,170);m._text("물고기를 낚으면 여기에 담겨요",c+Vector2(0,14),9,Color("7c6448"),true,176)
	var cmds: Array=m.ui_commands.slice(first_command);var txts: Array=m.text_items.slice(first_text)
	m.ui_commands.resize(first_command);m.text_items.resize(first_text)
	m.ui_commands.append(["clip_group",viewport.grow_individual(2,3,2,2),cmds,txts])
	scrollbar(m,viewport,scroll,max_scroll(),grid_height())
func press(m,p: Vector2) -> void:
	var inv=m.inventory
	for i in sort_rects.size():
		if sort_rects[i].has_point(p):
			if sort_mode!=i: m.audio_feedback.sound(m,"shop_slip",-12.0);m.desk.tab_t=m.ui_clock;m.desk.tab_from=signi(i-sort_mode)
			sort_mode=i;scroll=0;inv.glide.stop();pointer=false;return
	for row in rows:
		if row.rect.has_point(p): m.play("ui");inv.open_group(row.sp,row.grade);pointer=false;return
## 한 묶음 자세히: 물속 창에서 헤엄치는 모습과 한 마리씩의 기록
func draw_detail(m) -> void:
	var inv=m.inventory;var h: float=m.get_viewport_rect().size.y;var sp: int=inv.selected;var grade: int=inv.selected_grade
	m.text_items=m.text_items.filter(func(it):return it[1].y<m.top_y+40)
	m._ui_rect(Rect2(-m.ox,0,270+2*m.ox,h),Color(0.025,0.04,0.07,0.82))
	var tall:=minf(404.0,h-m.top_y-84.0);var r:=Rect2(14,roundf(maxf(m.top_y+74.0,(h-tall)/2.0)),242,tall);Art.panel(m,r);var head:=Rect2(r.position+Vector2(5,5),Vector2(232,30));Art.header(m,head)
	m._text(m.FISH_NAME[sp],head.get_center()+Vector2(0,5),14,Color("fff0d1"),true,190)
	var tank:=Rect2(r.position+Vector2(13,43),Vector2(216,96 if tall>380.0 else 74));Codex.tank_view(null,m,tank,sp,true)
	if grade>=1:
		for i in 4+grade*3: var k:=fposmod(m.ui_clock*(0.2+0.03*(i%4))+i*0.29,1.0);var q:=Vector2(tank.position.x+20+fposmod(i*37.0,176.0)+sin(m.ui_clock*1.6+i)*3.0,tank.end.y-6-k*(tank.size.y-14)).round();var ink: Color=m._aura_col(grade,m.ui_clock*1000+i*180,1);m._ui_rect(Rect2(q,Vector2.ONE*(2.0 if i%3 else 3.0)),Color(ink,0.85*sin(k*PI)))
	var w:=ceilf((m._text_w(m.GRADE_N[grade],10)+14.0)/2.0)*2.0;var edge:=edge_of(m,grade);var tag:=Rect2(tank.position+Vector2(4,4),Vector2(w,17));m._ui_rect(tag,edge);m._ui_rect(tag.grow(-1),Color("2a1a14").lerp(edge,0.12));badge(m,grade,tag)
	detail_indices=[]
	for i in m.bag.size():
		var f: Dictionary=m.bag[i]
		if int(f.sp)==sp and int(f.grade)==grade: detail_indices.append(i)
	var y:=tank.end.y+6.0;m._text("담아 둔 물고기",Vector2(r.position.x+14,y+11),11,Color("382619"),false,110);var n:="%d마리"%detail_indices.size();m._text(n,Vector2(r.end.x-14-m._text_w(n,11),y+11),11,Color("a8641c"),false,60)
	detail_viewport=Rect2(r.position.x+13,y+17,213,r.end.y-44-y-17-4)
	detail_scroll=clampf(detail_scroll,0,max_scroll(true));var best:=-1;var top:=-1.0;var fc: int=m.ui_commands.size();var ft: int=m.text_items.size()
	for i in detail_indices.size(): var l:=float(m.bag[int(detail_indices[i])].get("len",0));if l>top: top=l;best=i
	for i in detail_indices.size():
		var yy: float=detail_viewport.position.y+i*PITCH-roundf(detail_scroll)
		var row:=Rect2(detail_viewport.position.x,yy,213,50)
		if not row.intersects(detail_viewport): continue
		var f: Dictionary=m.bag[int(detail_indices[i])]
		Art.draw_art(m,"card",row);m._ui_rect(Rect2(row.position+Vector2(8,11),Vector2(26,26)),Color("0c1422"));m._ui_rect(Rect2(row.position+Vector2(9,12),Vector2(24,24)),Color("1f587a"));m._ui_fish(sp,Rect2(row.position+Vector2(10,17+roundf(sin(m.ui_clock*2.0+i))),Vector2(22,14)))
		m._text("%d번 · %.1fcm"%[i+1,float(f.get("len",0))],row.position+Vector2(42,21),11,Color("382619"),false,110)
		var wt: String=m._wtxt(float(f.w));m._text(wt,Vector2(row.end.x-11-m._text_w(wt,11),row.position.y+21),11,Color("1f6f8f"),false,60)
		m._ui_texture_rect(m.icons.scale,Rect2(row.position+Vector2(41,27),Vector2(14,14)));m._text("%s 비늘"%m.mailbox._comma(int(f.get("price",0))),row.position+Vector2(59,38),10,Color("7c6448"),false,110)
		if i==best and detail_indices.size()>1: m._text("가장 커요",Vector2(row.end.x-11-m._text_w("가장 커요",9),row.position.y+38),9,Color("a8641c"),false,60)
	var cmds: Array=m.ui_commands.slice(fc);var txts: Array=m.text_items.slice(ft);m.ui_commands.resize(fc);m.text_items.resize(ft);m.ui_commands.append(["clip_group",detail_viewport,cmds,txts])
	scrollbar(m,detail_viewport,detail_scroll,max_scroll(true),detail_indices.size()*PITCH)
	var stats:=Rect2(r.position.x+13,r.end.y-44,106,33);var close:=Rect2(r.end.x-119,r.end.y-44,106,33)
	Art.draw_art(m,"card",stats);Art.draw_art(m,"button",close);m._text("잡은 기록",stats.get_center()+Vector2(0,4),11,Color("382619"),true,94);m._text("닫기",close.get_center()+Vector2(0,4),12,Color("fff0d1"),true,91)
	detail_rects={"panel":r,"stats":stats,"close":close}
func detail_press(inv,p: Vector2) -> void:
	if detail_rects.get("stats",Rect2()).has_point(p): inv.selected_grade=-1;pointer=false;return
	if detail_rects.get("close",Rect2()).has_point(p) or not detail_rects.get("panel",Rect2()).has_point(p): inv.selected=-1;inv.selected_grade=-1;pointer=false
func move_scroll(delta: float, detail: bool) -> void:
	if detail: detail_scroll=clampf(detail_scroll+delta,0,max_scroll(true))
	else: scroll=clampf(scroll+delta,0,max_scroll())
func input_event(m,e: InputEvent) -> bool:
	return m.inventory.input_event(m,e)
