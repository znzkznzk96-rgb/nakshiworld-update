extends RefCounted
# Existing museum panel/art, now connected to specimen donations.
const SPOTS = preload("res://addons/reservoir/spot_selection.gd")
const CATALOG = preload("res://addons/reservoir/regional_catalog.gd")
const MUSEUM_TILE = preload("res://art/refresh53/tile_sea.png")
var region := 0
var tab := 0
var anim: Dictionary={}
var complete_t := -10.0
var reward_at := -1.0
var rects := {}
var licenses := {}
var reward_open := false
var bulk_open := false
var bulk_plan: Array=[]
var bulk_page := 0
var just_claimed := false
var reward_fx: Dictionary={}
var dialog_notice := ""
var pick = preload("res://addons/reservoir/bundle_pick.gd").new()
func button(m, key: String, label: String, r: Rect2, active: bool=false) -> void:
	m._ui_style_box(m.sb_primary if active else m.sb_btn,r)
	m._text(label,r.get_center()+Vector2(0,4),11,Color("fff0d1") if active else Color("382619"),true,r.size.x-8)
	rects[key]=r
func species_id(target: Dictionary) -> int:
	var key: String=target.get("species","")
	return int(key.get_slice(":",0).trim_prefix("r"))*20+int(key.get_slice(":",1).trim_prefix("s"))
const TEAL_C := Color("2fb7a8")
const GOLD_C := Color("e5c671")
const INK := Color("382619")
const SUBINK := Color("68533d")
const KIND_NAMES := ["필수 번들","서브 번들","주인 번들"]
const KIND_GOALS := ["다음 낚시터 라이선스 획득","비늘과 비늘조각 보상","낚시터 주인 전시"]
var icon_cache := {}
func _icon(name: String) -> Texture2D:
	if not icon_cache.has(name): icon_cache[name]=load("res://art/ui/codex/%s.png"%name)
	return icon_cache[name]
func _frame(m, r: Rect2, c: Color, w: float=1.0) -> void:
	m._ui_rect(Rect2(r.position,Vector2(r.size.x,w)),c);m._ui_rect(Rect2(r.position.x,r.end.y-w,r.size.x,w),c)
	m._ui_rect(Rect2(r.position,Vector2(w,r.size.y)),c);m._ui_rect(Rect2(r.end.x-w,r.position.y,w,r.size.y),c)
func _lock(m, p: Vector2, c: Color) -> void:
	m._ui_rect(Rect2(p+Vector2(1,0),Vector2(6,1)),c);m._ui_rect(Rect2(p+Vector2(1,1),Vector2(1,3)),c);m._ui_rect(Rect2(p+Vector2(6,1),Vector2(1,3)),c)
	m._ui_rect(Rect2(p+Vector2(0,4),Vector2(8,6)),c);m._ui_rect(Rect2(p+Vector2(3,6),Vector2(2,2)),Color("3b2a1a"))
# 번들 진행: [기증한 종 수, 전체 종 수]
func progress(m, area: int, kind: int) -> Array:
	var targets: Array=m.progression.bundle_targets(area,kind)
	var counts: Array=m.progression.bundle_counts(area,kind)
	var n:=0
	for i in targets.size(): n+=mini(int(counts[i]),int(targets[i].count))
	return [n,targets.size()]
# 카드 상태: done(기증 완료) / ready(기증 가능) / aqua(수족관 전시 중) / grade(등급 부족) / none(미보유)
func fish_state(m, area: int, kind: int, i: int) -> String:
	var targets: Array=m.progression.bundle_targets(area,kind)
	if i>=targets.size(): return "none"
	if int(m.progression.bundle_counts(area,kind)[i])>=int(targets[i].count): return "done"
	if not m.progression.matching_bag(m,area,kind,i).is_empty(): return "ready"
	var key: String=str(targets[i].species)
	for f in m.bag:
		if CATALOG.key(CATALOG.base(int(f.sp)))==key: return "grade"
	for f in m.aqua:
		if f!=null and CATALOG.key(CATALOG.base(int(f.sp)))==key: return "aqua"
	return "none"
func state_label(state: String, grade_need: int=0) -> String:
	match state:
		"done": return "기증 완료"
		"ready": return "기증 가능"
		"aqua": return "수족관 전시"
		"grade": return "등급 부족"
	return "미보유"
func ready_species(m, area: int, kind: int) -> int:
	var n:=0
	for i in m.progression.bundle_targets(area,kind).size():
		if fish_state(m,area,kind,i)=="ready": n+=1
	return n
func reset_ui() -> void:
	reward_open=false;bulk_open=false;bulk_plan=[];just_claimed=false;anim={};complete_t=-10.0;reward_at=-1.0;pick.reset()
# 기증 직후: 카드 채우기 연출(약 0.5초), 번들 완성이면 금빛 연출(약 1.3초) 뒤 보상창
func after_donate(m, targets: Array, before: int) -> void:
	anim={"area":region,"kind":tab,"targets":targets,"t0":m.ui_clock,"old":before}
	if m.progression.bundle_done(region,tab):
		complete_t=m.ui_clock;reward_at=m.ui_clock+1.3
	else: m.show_toast("%d마리를 기증했어요"%targets.size())
func _anim_p(m, i: int) -> float:
	if anim.is_empty() or int(anim.area)!=region or int(anim.kind)!=tab or i not in anim.targets: return 1.0
	return clampf((m.ui_clock-float(anim.t0))/0.5,0.0,1.0)
func draw(m,h: float) -> void:
	m.text_items.clear();m.ui_commands.clear();rects.clear()
	var stage=m.V.stage
	var r: Rect2=stage.fit(m,h,520.0,m.top_y+3.0)
	var panel_height: float=r.size.y
	stage.begin(m.V,m,h,r,"museum")
	preload("res://addons/reservoir/shop_restyle.gd").panel(m,r)
	var head:=Rect2(r.position+Vector2(5,5),Vector2(r.size.x-10,39))
	preload("res://addons/reservoir/shop_restyle.gd").header(m,head)
	m._text("어류 박물관",Vector2(head.get_center().x,head.position.y+23),14,Color("fff0d1"),true,head.size.x-82)
	var close:=Rect2(head.end.x-28,head.position.y+7,22,23);m._ui_texture(m.icons.close,close.position);rects.close=close.grow(3)
	stage.body(m)
	var compact: bool=panel_height<500.0
	var y: float=head.end.y+4
	y=_banner(m,y,compact)+4
	y=_dots(m,y)+4
	y=_tabs(m,y)+5
	var targets: Array=m.progression.bundle_targets(region,tab)
	var done: bool=m.progression.bundle_done(region,tab)
	var prog:=progress(m,region,tab)
	# 목적 + 진행 바
	m._text("마지막 낚시터 완주 증표" if region==5 and tab==0 else KIND_GOALS[tab],Vector2(22,y+9),10,INK,false,150)
	var pt: String="%d / %d종"%[prog[0],prog[1]] if prog[1]>0 else "준비 중"
	m._text(pt,Vector2(248-m._text_w(pt,10),y+9),10,Color("1f6f6b"),false,80)
	var bar:=Rect2(19,y+13,232,3)
	m._ui_rect(bar,Color("c9b98f"))
	var shown: float=float(prog[0])
	if not anim.is_empty() and int(anim.area)==region and int(anim.kind)==tab: shown=lerpf(float(anim.old),float(prog[0]),clampf((m.ui_clock-float(anim.t0))/0.4,0.0,1.0))
	if prog[1]>0: m._ui_rect(Rect2(bar.position,Vector2(roundf(bar.size.x*shown/prog[1]),3)),GOLD_C if done else TEAL_C)
	y+=20
	var bottom: float=r.end.y-9
	var reward_h: float=58.0
	var buttons_y: float=bottom-46
	var reward:=Rect2(17,buttons_y-6-reward_h,236,reward_h)
	var grid_h: float=reward.position.y-6-y
	if tab==2: _exhibit(m,Rect2(17,y,236,grid_h),targets,done)
	else: _grid(m,y,grid_h,targets,done)
	_reward(m,reward,done)
	_buttons(m,buttons_y,bottom,targets,done)
	if complete_t>-5.0 and m.ui_clock-complete_t<1.3: _complete_fx(m,r,Rect2(17,y,236,grid_h))
	if reward_at>0 and m.ui_clock>=reward_at: reward_at=-1.0;reward_open=true
	stage.finish(m)
	if pick.open: pick.draw(m,h,self)
	if bulk_open: bulk_dialog(m,h)
	if reward_open: reward_dialog(m,h)
func _complete_fx(m, r: Rect2, grid: Rect2) -> void:
	var t: float=m.ui_clock-complete_t
	var a: float=clampf(1.0-t/1.3,0.0,1.0)
	var pulse: float=0.6+0.4*sin(t*14.0)
	_frame(m,r.grow(-1),Color(1.0,0.84,0.3,0.55+0.45*pulse),3.0)
	m._ui_rect(grid,Color(1.0,0.9,0.5,0.18*a))
	m._ui_rect(Rect2(grid.get_center().x-70,grid.get_center().y-22,140,30),Color(0.08,0.05,0.03,0.78*minf(1.0,a*2.0)))
	_frame(m,Rect2(grid.get_center().x-70,grid.get_center().y-22,140,30),Color(1.0,0.84,0.3,minf(1.0,a*2.0)),1.0)
	m._text("번들 완성!",Vector2(grid.get_center().x,grid.get_center().y),20,Color(1.0,0.9,0.45,minf(1.0,a*2.0)),true,200,true)
func _banner(m, y: float, compact: bool) -> float:
	var bh: float=54.0 if compact else 80.0
	var banner:=Rect2(23,y,224,bh)
	m._ui_rect(banner.grow(2),Color("5a3a1e"))
	var tex: Texture2D=_banner_tex(region)
	if tex!=null:
		if compact: m._ui_texture_rect_region(tex,banner,Rect2(0,(80-bh)*0.5,224,bh))
		else: m._ui_texture_rect(tex,banner)
	var strip:=Rect2(banner.position.x,banner.end.y-22,banner.size.x,22)
	m._ui_rect(strip,Color(0.06,0.04,0.03,0.70))
	m._text(SPOTS.NAMES[region],Vector2(banner.get_center().x,strip.position.y+15),12,Color("fff4d4"),true,150,true)
	for side in 2:
		var b:=Rect2(strip.position.x+(5 if side==0 else strip.size.x-23),strip.position.y+3,18,16)
		var off: bool=(region<=0) if side==0 else (region>=5)
		m._ui_rect(b,Color(0.95,0.88,0.7,0.25 if off else 0.9))
		m._ui_rect(b.grow(-1),Color("3b2a1a") if not off else Color("5a4a3a"))
		m._text("<" if side==0 else ">",b.get_center()+Vector2(0,4),11,Color("fff0d1") if not off else Color("8a7a66"),true,14)
		rects["prev" if side==0 else "next"]=b.grow(4)
	if region>0 and not m.region_shop.is_unlocked(region):
		var chip:=Rect2(banner.end.x-58,banner.position.y+4,54,14)
		m._ui_rect(chip,Color(0.06,0.04,0.03,0.75))
		_lock(m,chip.position+Vector2(4,2),Color("e5c671"))
		m._text("미해금",Vector2(chip.position.x+15,chip.position.y+11),9,Color("fff0d1"),false,38)
	return banner.end.y+2
func _banner_tex(n: int) -> Texture2D:
	return _icon("banner%d"%n)
func _dots(m, y: float) -> float:
	var step:=26.0;var x0:=135.0-step*2.5
	for n in 6:
		var c:=Rect2(x0+n*step+3,y,20,12)
		var all_done:=true
		for k in 3:
			if m.progression.bundle_targets(n,k).is_empty() or not m.progression.bundle_done(n,k): all_done=false
		var cur: bool=n==region
		m._ui_rect(c,GOLD_C if cur else (Color("b8933f") if all_done else Color("8e8266")))
		m._ui_rect(c.grow(-1),Color("f3e6c9") if cur else Color("c9b98f"))
		m._text(str(n+1),c.get_center()+Vector2(0,3),9,INK if cur else SUBINK,true,16)
		rects["region:%d"%n]=c.grow(3)
	return y+12
func _tabs(m, y: float) -> float:
	for i in 3:
		var b:=Rect2(17+i*80,y,76,32)
		var active: bool=tab==i
		m._ui_style_box(m.sb_primary if active else m.sb_btn,b)
		var p:=progress(m,region,i)
		var d: bool=p[1]>0 and m.progression.bundle_done(region,i)
		m._text(KIND_NAMES[i],Vector2(b.get_center().x-(5 if d else 0),b.position.y+14),11,Color("fff0d1") if active else INK,true,b.size.x-(26 if d else 14))
		var tb:=Rect2(b.position.x+8,b.end.y-9,b.size.x-16,3)
		m._ui_rect(tb,Color(0,0,0,0.35))
		if p[1]>0: m._ui_rect(Rect2(tb.position,Vector2(roundf(tb.size.x*p[0]/p[1]),3)),GOLD_C if d else TEAL_C)
		if d: m._ui_texture_rect(_icon("check"),Rect2(b.end.x-19,b.position.y+4,12,12))
		rects[["main","sub","owner"][i]]=b
	return y+32
func _grid(m, y: float, grid_h: float, targets: Array, done: bool) -> void:
	var cell_h: float=floorf((grid_h-5)/2.0)
	for i in 6:
		var cell:=Rect2(19+(i%3)*79,y+floori(i/3.0)*(cell_h+5),74,cell_h)
		rects["fish:%d"%i]=cell
		if i>=targets.size():
			m._ui_rect(Rect2(cell.position+Vector2(0,2),cell.size),Color("c6b68f"));m._ui_rect(cell,Color("e4dabf"))
			m._text("?",cell.get_center(),16,Color("aa9d7f"),true,60)
			m._text("준비 중",Vector2(cell.get_center().x,cell.end.y-6),10,SUBINK,true,cell.size.x-6)
			continue
		var sp:=species_id(targets[i])
		var st: String=fish_state(m,region,tab,i)
		_card(m,cell,sp,st,star(sp)+1,_anim_p(m,i))
func _card(m, cell: Rect2, sp: int, st: String, need_star: int, pop: float=0.0) -> void:
	var cx: float=cell.get_center().x
	m._ui_rect(Rect2(cell.position+Vector2(0,2),cell.size),Color("c6b68f"))
	m._ui_rect(cell,Color("e6efd6") if st=="ready" else (Color("f3e6c9") if st=="done" else Color("e4dabf")))
	var small: bool=cell.size.y<62.0   # 낮은 화면: 입질 별은 카드 모서리로 옮겨 글자·물고기가 겹치지 않게 한다
	var nm: String=species_name(m,sp)
	var lines: PackedStringArray=m._ui_wrap(nm,10,cell.size.x-6,2).split("\n")   # 긴 이름은 두 줄로, 잘리지 않게
	if lines.size()>1 and lines[1].length()==1: lines=PackedStringArray([nm.left(nm.length()/2),nm.substr(nm.length()/2)])   # 한 글자만 떨어지지 않게
	var extra: float=9.0 if lines.size()>1 else 0.0
	var fish_h: float=maxf(12,cell.size.y-(32 if small else 40)-extra-(8 if sp>=60 else 0))   # 리프트 물고기는 지느러미가 길어 칸을 줄임
	m._ui_fish(sp,Rect2(cell.position+Vector2(4,4),Vector2(cell.size.x-8,fish_h)))
	var ny: float=cell.end.y-(17 if small else 27)-extra
	for k in lines.size(): m._text(lines[k],Vector2(cx,ny+k*9.0),10,INK,true,cell.size.x-6)
	if small: m._text("★%d"%need_star,cell.position+Vector2(4,13),9,Color("9a6f1c"),false,24,true)
	else: m._text("입질 ★%d"%need_star,Vector2(cx,cell.end.y-17),9,Color("9a6f1c"),true,cell.size.x-6)
	var chip:=Rect2(cell.position.x+5,cell.end.y-14,cell.size.x-10,11)
	var col: Color=Color("c9b98f");var tc: Color=SUBINK
	match st:
		"done": col=Color("e6c76b");tc=Color("5a4310")
		"ready": col=Color("2fb7a8");tc=Color("ffffff")
		"aqua","grade": col=Color("d9a05b");tc=Color("4a2d10")
	m._ui_rect(chip,col)
	m._text(state_label(st),Vector2(cx,chip.position.y+9),9,tc,true,chip.size.x-2)
	if st=="ready":
		_frame(m,cell,TEAL_C,2.0);m._ui_texture_rect(_icon("plus"),Rect2(cell.end.x-15,cell.position.y+3,12,12))
	elif st=="done":
		_frame(m,cell,GOLD_C,1.0)
		var cs: float=12.0+(10.0*sin(pop*PI) if pop<1.0 else 0.0)
		m._ui_texture_rect(_icon("check"),Rect2(cell.end.x-3-cs,cell.position.y+3,cs,cs))
		if pop<1.0: m._ui_rect(cell,Color(1.0,0.88,0.4,0.5*(1.0-pop)))
func _exhibit(m, ex: Rect2, targets: Array, done: bool) -> void:
	rects["fish:0"]=ex
	var st: String=fish_state(m,region,2,0) if not targets.is_empty() else "none"
	var gold:=Color("ffd770") if done else Color("e5c671")
	m._ui_rect(ex.grow(3),Color("6e5224"));_frame(m,ex.grow(3),gold,1.0)
	m._ui_rect(ex.grow(1),Color("0b1f2a"))
	var bands:=[Color("1c5b70"),Color("17506a"),Color("124258"),Color("0e3347"),Color("0b2a3c")]
	for b in 5: m._ui_rect(Rect2(ex.position.x,ex.position.y+floorf(ex.size.y*b/5.0),ex.size.x,ceilf(ex.size.y/5.0)),bands[b])
	var top:=Vector2(ex.get_center().x,ex.position.y)
	for k in [-72.0,-34.0,8.0,46.0]:
		var c1:=Color(1,1,0.82,0.11);var c0:=Color(1,1,0.82,0.0)
		m._ui_polygon(PackedVector2Array([top+Vector2(k-4,0),top+Vector2(k+9,0),top+Vector2(k*2.1+16,ex.size.y*0.72),top+Vector2(k*2.1-16,ex.size.y*0.72)]),PackedColorArray([c1,c1,c0,c0]))
	_frame(m,ex.grow(-4),Color(0.9,0.78,0.42,0.5),1.0)
	for cx in [ex.position.x+4,ex.end.x-8]:
		for cy in [ex.position.y+4,ex.end.y-8]: m._ui_rect(Rect2(cx,cy,4,4),gold)
	m._text(SPOTS.NAMES[region]+"의 주인",Vector2(ex.get_center().x,ex.position.y+19),10,Color("e5c671"),true,ex.size.x-70,true)
	if targets.is_empty():
		m._text("준비 중",ex.get_center(),14,Color("9fc7c9"),true,180);return
	var sp:=species_id(targets[0])
	var chip_y: float=ex.end.y-22
	var plate:=Rect2(ex.get_center().x-64,chip_y-24,128,20)
	var fc:=Vector2(ex.get_center().x,(ex.position.y+26+plate.position.y-20)/2.0)
	for k in [[66.0,0.09],[50.0,0.09],[34.0,0.12]]: m._ui_circle(fc,k[0],Color(0.6,0.95,0.9,k[1]))
	var fh: float=clampf(plate.position.y-20-(ex.position.y+26),36,88)   # 낮은 화면에서 제목·별과 겹치지 않게
	m._ui_fish(sp,Rect2(fc-Vector2(84,fh/2),Vector2(168,fh)))
	m._ui_rect(Rect2(fc.x-50,fc.y+fh/2+2,100,3),Color("6e5224"));m._ui_rect(Rect2(fc.x-50,fc.y+fh/2+2,100,1),gold)
	m._text("★★★★★",Vector2(ex.get_center().x,plate.position.y-4),15,Color("ffd770"),true,150,true)
	m._ui_rect(plate,Color("0a1c28"));_frame(m,plate,gold,1.0)
	m._text(species_name(m,sp),Vector2(plate.get_center().x,plate.position.y+15),12,Color("fff0d1"),true,plate.size.x-8,true)
	var chip:=Rect2(ex.get_center().x-36,chip_y,72,13)
	var col: Color=Color("e6c76b") if st=="done" else (Color("2fb7a8") if st=="ready" else (Color("d9a05b") if st in ["aqua","grade"] else Color("5d7885")))
	m._ui_rect(chip,col)
	m._text(state_label(st),Vector2(chip.get_center().x,chip.position.y+10),10,Color("2b1c08") if st in ["done","aqua","grade"] else Color("ffffff"),true,68)
	if st=="done":
		_frame(m,ex.grow(3),Color("ffd770"),2.0)
		m._ui_texture_rect(_icon("medal"),Rect2(ex.end.x-38,ex.position.y+8,28,28))
func _reward(m, rw: Rect2, done: bool) -> void:
	m._ui_rect(rw,Color("e7d8b6"))
	var claimed: bool=m.progression.claimed(region,tab)
	if tab==0:
		if not licenses.has(region): licenses[region]=load("res://art/rewards67/license_%d.png"%region)
		m._ui_texture_rect(licenses[region],Rect2(rw.position+Vector2(4,6),Vector2(60,40)),false)
		m._text("번들 완성 보상",Vector2(rw.position.x+70,rw.position.y+13),9,SUBINK,false,120)
		m._text("낚시 자격증 %d급"%(region+1),Vector2(rw.position.x+70,rw.position.y+29),12,INK,false,130)
		m._text("다음 낚시터 구매 자격" if region<5 else "마지막 낚시터 완주 증표",Vector2(rw.position.x+70,rw.position.y+44),9,Color("513b29"),false,162)
		if done: _frame(m,rw,GOLD_C,2.0);m._ui_texture_rect(_icon("medal"),Rect2(rw.end.x-30,rw.position.y+4,24,24))
		else: _lock(m,Vector2(rw.end.x-16,rw.position.y+6),Color("8e7a58"))
		return
	var title: String="완성 보상" if done else "예상 완성 보상"
	m._text(title,Vector2(rw.position.x+8,rw.position.y+11),9,SUBINK,false,120)
	var note: String="보상 준비 중"
	if region<6:
		if done: note="받은 보상" if claimed else "받기 버튼으로 수령"
		elif region==0 and tab==1: note="완료 예상 · 미기증은 노멀·평균 기준"
		elif region==5: note="완료 후 수령"
		else: note="다음 해금비의 %d%% · 완료 후 수령"%(10 if tab==1 else 30)
	m._text(note,Vector2(rw.get_center().x,rw.end.y-5),9,SUBINK,true,rw.size.x-12)
	var mid: float=rw.position.y+30
	var amt:=_amount(reward_preview_amount(m,region,tab))
	var second: int=m.progression.SOUL_REWARD[region] if tab==1 else m.progression.PEARL_REWARD[region]
	var half: float=rw.size.x/2.0
	m._ui_texture_rect(m.V.tool_icons.scale,Rect2(rw.position.x+12,mid-11,22,22),false)
	m._text(amt,Vector2(rw.position.x+40,mid-1),13,INK,false,half-46)
	m._text("비늘",Vector2(rw.position.x+40,mid+10),8,SUBINK,false,60)
	m._ui_rect(Rect2(rw.position.x+half,rw.position.y+19,1,24),Color("c9b98f"))
	if tab==1: m._ui_texture_rect(m.V.tool_icons.soul,Rect2(rw.position.x+half+12,mid-11,22,22),false)
	else: m._ui_texture_rect(m.icons.pearl_s,Rect2(rw.position.x+half+13,mid-10,20,20),false)
	m._text("%d개"%second,Vector2(rw.position.x+half+40,mid-1),13,INK,false,half-46)
	m._text("비늘조각" if tab==1 else "진주",Vector2(rw.position.x+half+40,mid+10),8,SUBINK,false,60)
	if done: _frame(m,rw,GOLD_C,2.0)
func _buttons(m, by: float, bottom: float, targets: Array, done: bool) -> void:
	var n:=ready_species(m,region,tab)
	var label: String
	if done: label="보상 확인" if m.progression.claimed(region,tab) else "보상 받기"
	elif targets.is_empty(): label="번들 준비 중"
	else: label="보유 물고기 기증" + (" · %d종"%n if n>0 else "")
	var main_b:=Rect2(17,by,154,29)
	if (n>0 or (done and not m.progression.claimed(region,tab))):
		preload("res://addons/reservoir/shop_restyle.gd").draw_art(m,"button",main_b)
		m._text(label,main_b.get_center()+Vector2(0,4),11,Color("fff0d1"),true,main_b.size.x-8)
		rects["register"]=main_b
	else:
		button(m,"register",label,main_b,false)
	var dex_b:=Rect2(177,by,76,29)
	button(m,"dex","     도감",dex_b)
	m._ui_texture_rect(m.icons.m_book,Rect2(dex_b.position.x+8,dex_b.position.y+6,16,16),false)
	var hint: String="번들 완료 · 보상을 받아 주세요" if (done and not m.progression.claimed(region,tab)) else ("카드를 눌러 원하는 개체를 기증해요" if not targets.is_empty() else "이 낚시터 번들은 준비 중이에요")
	m._text(hint,Vector2(135,bottom-7),9,SUBINK,true,236)
func reward_dialog(m,h: float) -> void:
	m.text_items=m.text_items.filter(func(it): return it[1].y<m.top_y)
	m._ui_rect(Rect2(-m.ox,0,270+2*m.ox,h),Color(0.025,0.04,0.07,0.82))
	var r:=Rect2(24,roundf(h/2)-108,222,216)
	m._ui_style_box(m.sb_panel,r)
	m._text("보상을 받았어요!" if just_claimed else "번들 완료!",Vector2(135,r.position.y+29),16,Color("513b29"),true,200)
	m._text(SPOTS.NAMES[region]+" · "+["필수 번들","서브 번들","주인 번들"][tab],Vector2(135,r.position.y+54),11,Color("513b29"),true,202)
	var reward: String="낚시 자격증 %d급\n%s"%[region+1,"다음 낚시터 구매 자격" if region<5 else "마지막 낚시터 완주 증표"]
	if tab==1: reward="%s 비늘\n비늘조각 %d개"%[_amount(reward_amount(m,region,tab)),m.progression.SOUL_REWARD[region]]
	elif tab==2: reward="%s 비늘\n진주 %d개"%[_amount(reward_amount(m,region,tab)),m.progression.PEARL_REWARD[region]]
	m._text(reward,Vector2(135,r.position.y+88),12,Color("513b29"),true,200)
	var received: bool=m.progression.claimed(region,tab)
	m._text(dialog_notice if dialog_notice!="" else ("수령 완료 · 저장됐어요" if received else "받기를 누르면 보상이 지급돼요"),Vector2(135,r.position.y+139),9,Color("68533d"),true,200)
	if not received: button(m,"claim","받기",Rect2(40,r.end.y-51,91,30),true)
	button(m,"reward_close","닫기" if received else "나중에",Rect2(139 if not received else 88,r.end.y-51,91,30))
func star(sp: int) -> int:
	for i in 5:
		if sp%20 in CATALOG.BY_STAR[i]: return i
	return 0
func press(m,p: Vector2) -> void:
	m.play("ui")
	if reward_open:
		if rects.get("reward_close",Rect2()).has_point(p): reward_open=false;just_claimed=false;dialog_notice="";reward_fx={}
		elif not m.progression.claimed(region,tab) and rects.get("claim",Rect2()).has_point(p):
			var g0: int=m.gold;var p0: int=m.pearl
			if m.progression.claim_reward(m,region,tab):
				just_claimed=true;dialog_notice=""
				var rc: Rect2=rects.get("claim",Rect2())
				m.spend_fx.gain(m,"gold",m.gold-g0,g0,m.gold,rc)
				m.spend_fx.gain(m,"pearl",m.pearl-p0,p0,m.pearl,rc)
			else: dialog_notice="저장하지 못했어요. 다시 눌러 주세요"
		return
	if bulk_open:
		if rects.get("bulk_cancel",Rect2()).has_point(p): bulk_open=false;bulk_plan=[];return
		if rects.get("bulk_prev",Rect2()).has_point(p): bulk_page=maxi(0,bulk_page-1);return
		if rects.get("bulk_next",Rect2()).has_point(p): bulk_page+=1;return
		if not bulk_plan.is_empty() and rects.get("bulk_confirm",Rect2()).has_point(p):
			var before: int=progress(m,region,tab)[0]
			var ts: Array=[]
			for it in bulk_plan: ts.append(int(it.target))
			var donated: int=m.progression.donate_all(m,region,tab,bulk_plan)
			if donated>0:
				bulk_open=false;bulk_plan=[];pick.reset();after_donate(m,ts,before)
			else: bulk_plan=m.progression.donation_plan(m,region,tab);dialog_notice="목록 또는 저장 확인 후 다시 눌러 주세요"
		return
	if pick.open: pick.tap(self,m,p);return
	if rects.get("dex",Rect2()).has_point(p): m.personal_dex.open(m);m.personal_dex.region=region;return      # 박물관에서 보던 낚시터 쪽을 편다
	if rects.get("close",Rect2()).has_point(p): m.V.shop="";return
	if rects.get("prev",Rect2()).has_point(p): region=maxi(0,region-1);return
	if rects.get("next",Rect2()).has_point(p): region=mini(5,region+1);return
	for i in 3:
		if rects.get(["main","sub","owner"][i],Rect2()).has_point(p): tab=i;return
	for n in 6:
		if rects.get("region:%d"%n,Rect2()).has_point(p): region=n;return
	for n in 6:
		if rects.get("fish:%d"%n,Rect2()).has_point(p):
			_card_tap(m,n);return
	if rects.get("register",Rect2()).has_point(p):
		if m.progression.bundle_done(region,tab): reward_open=true;return
		if m.progression.bundle_targets(region,tab).is_empty(): return
		pick.reset();pick.open=true
func _card_tap(m, n: int) -> void:
	if m.progression.bundle_done(region,tab): reward_open=true;return
	if n>=m.progression.bundle_targets(region,tab).size(): m.show_toast("이 물고기는 준비 중이에요");return
	match fish_state(m,region,tab,n):
		"ready":
			pick.reset();pick.open=true;pick.focus=n;pick.exp={n:true}
		"done": m.show_toast("이미 기증한 물고기예요")
		"aqua": m.show_toast("수족관에서 빼면 기증할 수 있어요")
		"grade": m.show_toast("기증 조건에 맞는 개체가 없어요")
		_: m.show_toast("가방에 이 물고기가 없어요")

func bulk_dialog(m,h: float) -> void:
	m.text_items=m.text_items.filter(func(it): return it[1].y<m.top_y)
	m._ui_rect(Rect2(-m.ox,0,270+2*m.ox,h),Color(0.025,0.04,0.07,0.82))
	var r:=Rect2(18,roundf(h/2)-170,234,340)
	m._ui_style_box(m.sb_panel,r)
	m._text("보유 물고기 기증",Vector2(135,r.position.y+27),14,Color("513b29"),true,212)
	m._text("기증할 물고기 %d마리 · 제출하면 소모돼요"%bulk_plan.size(),Vector2(135,r.position.y+48),9,Color("68533d"),true,212)
	var pages:=maxi(1,ceili(bulk_plan.size()/4.0))
	bulk_page=clampi(bulk_page,0,pages-1)
	for row in 4:
		var at:=bulk_page*4+row
		if at>=bulk_plan.size(): break
		var f: Dictionary=bulk_plan[at].fish
		var yy: float=r.position.y+65+row*43
		m._ui_fish(int(f.sp),Rect2(29,yy,40,31))
		m._text(species_name(m,int(f.sp)),Vector2(76,yy+12),10,Color("513b29"),false,160)
		m._text("%s · %.1fcm · %s비늘"%[m.GRADE_N[int(f.grade)],float(f.len),_amount(int(f.get("price",0)))],Vector2(76,yy+28),9,Color("68533d"),false,160)
	if bulk_plan.is_empty(): m._text("지금 기증할 수 있는 물고기가 없어요",Vector2(135,r.position.y+122),10,Color("68533d"),true,210)
	if pages>1:
		button(m,"bulk_prev","<",Rect2(48,r.end.y-102,30,23));button(m,"bulk_next",">",Rect2(192,r.end.y-102,30,23))
		m._text("%d / %d"%[bulk_page+1,pages],Vector2(135,r.end.y-86),9,Color("68533d"),true,80)
	m._text(dialog_notice if dialog_notice!="" else "같은 어종은 낮은 등급·판매가부터 선택",Vector2(135,r.end.y-65),9,Color("68533d"),true,218)
	if not bulk_plan.is_empty(): button(m,"bulk_confirm","전체 기증하기",Rect2(29,r.end.y-48,133,30),true)
	button(m,"bulk_cancel","닫기",Rect2(170,r.end.y-48,71,30))

func _amount(value: int) -> String:
	var raw:=str(value);var result:=""
	for i in raw.length():
		if i>0 and (raw.length()-i)%3==0: result+="," 
		result+=raw[i]
	return result

func reward_amount(m, area: int, kind: int) -> int:
	if area<0 or area>5 or kind not in [1,2]: return 0
	var value: int=int(m.progression.bundle_values.get(m.progression.bundle_key(area,kind),0))
	return m.progression.reward_gold(area,kind,value)

# Already donated specimens retain their recorded sale values. Missing specimens
# use current normal/average values for presentation only; payout is unchanged.
func reward_preview_amount(m, area: int, kind: int) -> int:
	if area<0 or area>5 or kind not in [1,2]: return 0
	if area>0 or kind==2 or m.progression.bundle_done(area,kind): return reward_amount(m,area,kind)
	var value: int=int(m.progression.bundle_values.get(m.progression.bundle_key(area,kind),0))
	var targets: Array=m.progression.bundle_targets(area,kind)
	var counts: Array=m.progression.bundle_counts(area,kind)
	for i in targets.size():
		var missing: int=maxi(0,int(targets[i].count)-int(counts[i]))
		var sp: int=species_id(targets[i])
		value+=missing*m.fish_price(sp,star(sp),0,1.0)
	return m.progression.reward_gold(area,kind,value)

func species_name(m,sp:int)->String:
	return str(m.rift_art.entry(sp).name) if m.rift_art.has_species(sp) else str(m.FISH_NAME[sp])
