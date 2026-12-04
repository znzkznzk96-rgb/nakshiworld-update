extends RefCounted
# Existing museum panel/art, now connected to specimen donations.
const SPOTS = preload("res://addons/reservoir/spot_selection.gd")
const CATALOG = preload("res://addons/reservoir/regional_catalog.gd")
const MUSEUM_TILE = preload("res://art/refresh53/tile_sea.png")
var region := 0
var tab := 0
var selected := -1
var page := 0
var rects := {}
var legacy_dex := false
var licenses := {}
var reward_open := false
var bulk_open := false
var bulk_plan: Array=[]
var bulk_page := 0
var just_claimed := false
var dialog_notice := ""
func button(m, key: String, label: String, r: Rect2, active: bool=false) -> void:
	m._ui_style_box(m.sb_primary if active else m.sb_btn,r)
	m._text(label,r.get_center()+Vector2(0,4),11,Color("fff0d1") if active else Color("382619"),true,r.size.x-8)
	rects[key]=r
func species_id(target: Dictionary) -> int:
	var key: String=target.get("species","")
	return int(key.get_slice(":",0).trim_prefix("r"))*20+int(key.get_slice(":",1).trim_prefix("s"))
func draw(m,h: float) -> void:
	m.text_items.clear();m.ui_commands.clear();rects.clear()
	m._ui_rect(Rect2(-m.ox,0,270+2*m.ox,h),Color("17383f"))
	var available: float=h-m.top_y-44
	var panel_height: float=minf(490.0,available-32.0)
	var r:=Rect2(8,m.top_y+floorf((available-panel_height)/2.0),254,panel_height)
	m._ui_style_box(m.sb_panel,r)
	var head:=Rect2(r.position+Vector2(5,5),Vector2(r.size.x-10,39))
	preload("res://addons/reservoir/shop_restyle.gd").header(m,head)
	m._text("어류 박물관",Vector2(head.get_center().x,head.position.y+23),14,Color("fff0d1"),true,head.size.x-82)
	var close:=Rect2(head.end.x-28,head.position.y+7,22,23);m._ui_texture(m.icons.close,close.position);rects.close=close.grow(3)
	var y: float=head.end.y
	var compact_rift:bool=region>=3 and h<540
	var map_height:float=40 if compact_rift else 56
	var thumb_height:float=26 if compact_rift else 38
	var map:=Rect2(17,y,236,map_height)
	m._ui_rect(Rect2(map.position+Vector2(0,2),map.size),Color("8b7650"));m._ui_rect(map,Color("275665"))
	for x in range(32,240,8): m._ui_rect(Rect2(x,y+28,3,2),Color("e9d9b3"))
	var start:=clampi(region-1,0,3)
	for j in 3:
		var n:=start+j
		var tile:=Rect2(25+j*79,y+(5 if compact_rift else 7),62,thumb_height)
		m._ui_rect(Rect2(tile.position+Vector2(2,3),tile.size),Color(0,0,0,0.3))
		m._ui_rect(tile.grow(2),Color("e5c671") if n==region else Color("587782"))
		var tex: Texture2D=MUSEUM_TILE if n==2 else m.spots.images[n];var ts:=tex.get_size()
		m._ui_texture_rect_region(tex,tile,Rect2(0,0,ts.x,ts.x*thumb_height/62.0),Color.WHITE if n==region else Color(0.55,0.62,0.63))
		m._text(str(n+1),Vector2(tile.position.x+7,tile.end.y-3),9,Color("fff0d1"),true,12,true)
		rects["region:%d"%n]=tile.grow(3)
		if n==region: m._ui_rect(Rect2(tile.position.x+18,tile.end.y+4,26,2),Color("e5c671"))
	y=map.end.y+6
	button(m,"prev","<",Rect2(17,y,30,24));button(m,"next",">",Rect2(223,y,30,24))
	m._text(SPOTS.NAMES[region],Vector2(135,y+15),12,Color("382619"),true,170)
	y+=30
	for i in 3: button(m,["main","sub","owner"][i],["필수 번들","서브 번들","주인 번들"][i],Rect2(17+i*80,y,76,26),tab==i)
	y+=36
	m._text(["다음 낚시터 라이선스","비늘과 비늘조각","낚시터 주인에게 도전"][tab],Vector2(22,y+4),11,Color("382619"),false,226)
	y+=12
	var bottom: float=r.end.y-9
	var grid_end: float=bottom-103
	var cell_h: float=floorf((grid_end-y-5)/2.0)
	var targets: Array=m.progression.bundle_targets(region,tab)
	var counts: Array=m.progression.bundle_counts(region,tab)
	var done: bool=m.progression.bundle_done(region,tab)
	var total:=0
	for count in counts: total+=int(count)
	for i in (1 if tab==2 else 6):
		var cell:=Rect2(19+(i%3)*79,y+floori(i/3.0)*(cell_h+5),74,cell_h)
		if tab==2:
			var owner_height: float=minf(150,grid_end-y-12)
			cell=Rect2(79,(y+grid_end-owner_height)/2,112,owner_height)
		m._ui_rect(Rect2(cell.position+Vector2(0,2),cell.size),Color("c6b68f"));m._ui_rect(cell,Color("f3e6c9"))
		if i<targets.size():
			var sp:=species_id(targets[i])
			var fish_height:float=maxf(12,cell.size.y-48) if region>=3 and tab!=2 else maxf(20,cell.size.y-38)
			m._ui_fish(sp,Rect2(cell.position+Vector2(5,5),Vector2(cell.size.x-10,fish_height)))
			m._text(m._ui_wrap(species_name(m,sp),10,cell.size.x-6,2),Vector2(cell.get_center().x,cell.end.y-(31 if region>=3 and tab!=2 else 26)),10,Color("382619"),true,cell.size.x-6)
			m._text("기증 완료" if int(counts[i])>0 else "★%d · 미기증"%(star(sp)+1),Vector2(cell.get_center().x,cell.end.y-6),9,Color("456a50") if int(counts[i])>0 else Color("68533d"),true,cell.size.x-6)
		else:
			m._text("?",cell.get_center(),16,Color("aa9d7f"),true,60)
			m._text("준비 중",Vector2(cell.get_center().x,cell.end.y-6),10,Color("68533d"),true,cell.size.x-6)
		rects["fish:%d"%i]=cell
	var reward:=Rect2(17,bottom-93,236,38)
	m._ui_rect(reward,Color("e7d8b6"))
	if tab==0:
		if not licenses.has(region): licenses[region]=load("res://art/rewards67/license_%d.png"%region)
		m._ui_texture_rect(licenses[region],Rect2(reward.position+Vector2(3,3),Vector2(48,32)),false)
		m._text("낚시 자격증 %d급"%(region+1),reward.position+Vector2(56,14),11,Color("382619"),false,175)
		m._text("다음 낚시터 구매 자격",reward.position+Vector2(56,29),8,Color("513b29"),false,175)
	else:
		m._ui_texture_rect(m.V.tool_icons.scale,Rect2(reward.position+Vector2(8,7),Vector2(24,24)),false)
		var caption: String="보상 준비 중"
		if region<5: caption="%s 비늘 · 비늘조각 %d개"%[_amount(reward_preview_amount(m,region,tab)),m.progression.SOUL_REWARD[region]] if tab==1 else "%s 비늘 · 진주 %d개"%[_amount(reward_preview_amount(m,region,tab)),m.progression.PEARL_REWARD[region]]
		m._text(caption,reward.position+Vector2(39,16),10,Color("382619"),false,192)
		m._text(("받은 보상" if m.progression.claimed(region,tab) else "받기 버튼으로 수령") if done else (("다음 해금비의 %d%% · 완료 후 수령"%(10 if tab==1 else 30)) if region in [1,2,3,4] or (region==0 and tab==2) else "완료 예상 · 미기증은 노멀·평균 기준" if region==0 else "보상 준비 중"),reward.position+Vector2(39,30),9,Color("513b29"),false,192)
	button(m,"register",("보상 확인" if m.progression.claimed(region,tab) else "보상 받기") if done else ("보유 물고기 기증" if not targets.is_empty() else "번들 준비 중"),Rect2(17,bottom-48,154,29),done)
	button(m,"dex","도감",Rect2(177,bottom-48,76,29))
	m._text("기증 %d / %d · 일괄 기증은 낮은 등급부터"%[total,targets.size()],Vector2(135,bottom-7),9,Color("68533d"),true,236)
	if selected>=0: detail(m,h,targets,counts)
	if bulk_open: bulk_dialog(m,h)
	if reward_open: reward_dialog(m,h)
func reward_dialog(m,h: float) -> void:
	m.text_items=m.text_items.filter(func(it): return it[1].y<m.top_y)
	m._ui_rect(Rect2(-m.ox,0,270+2*m.ox,h),Color(0.025,0.04,0.07,0.82))
	var r:=Rect2(24,roundf(h/2)-108,222,216)
	m._ui_style_box(m.sb_panel,r)
	m._text("보상을 받았어요!" if just_claimed else "번들 완료!",Vector2(135,r.position.y+29),16,Color("513b29"),true,200)
	m._text(SPOTS.NAMES[region]+" · "+["필수 번들","서브 번들","주인 번들"][tab],Vector2(135,r.position.y+54),11,Color("513b29"),true,202)
	var reward: String="낚시 자격증 %d급\n다음 낚시터 구매 자격"%(region+1)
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
func detail(m,h: float,targets: Array,counts: Array) -> void:
	m.text_items=m.text_items.filter(func(it): return it[1].y<m.top_y+20)
	m._ui_rect(Rect2(-m.ox,0,270+2*m.ox,h),Color(0.025,0.04,0.07,0.82))
	var r:=Rect2(18,roundf(h/2)-145,234,290)
	m._ui_style_box(m.sb_panel,r)
	if selected>=targets.size():
		m._text("조건 준비 중",Vector2(135,r.position.y+35),12,Color("513b29"),true,208)
	else:
		var sp:=species_id(targets[selected])
		m._text(species_name(m,sp),Vector2(135,r.position.y+27),13,Color("513b29"),true,208)
		m._text("기증 완료" if int(counts[selected])>0 else "등급 무관 · 선택한 물고기는 소모돼요",Vector2(135,r.position.y+48),9,Color("68533d"),true,214)
		var matches: Array=m.progression.matching_bag(m,region,tab,selected)
		page=clampi(page,0,maxi(0,ceili(matches.size()/3.0)-1))
		if matches.is_empty() and int(counts[selected])==0: m._text("가방에 해당 물고기가 없어요",Vector2(135,r.position.y+110),10,Color("68533d"),true,214)
		for row in 3:
			var at:=page*3+row
			if at>=matches.size(): break
			var index: int=int(matches[at]);var fish: Dictionary=m.bag[index]
			var yy: float=r.position.y+65+row*45
			m._ui_fish(sp,Rect2(28,yy,39,26))
			m._text("%s · %.1fcm"%[m.GRADE_N[int(fish.grade)],float(fish.len)],Vector2(70,yy+12),9,Color("513b29"),false,104)
			m._text("판매가 %d"%int(fish.price),Vector2(70,yy+27),9,Color("68533d"),false,104)
			button(m,"donate:%d"%index,"기증",Rect2(183,yy,54,31))
		if matches.size()>3:
			button(m,"page_prev","<",Rect2(65,r.end.y-79,30,24));button(m,"page_next",">",Rect2(175,r.end.y-79,30,24))
			m._text("%d / %d"%[page+1,ceili(matches.size()/3.0)],Vector2(135,r.end.y-63),9,Color("68533d"),true,65)
	button(m,"detail_close","닫기",Rect2(83,r.end.y-40,104,27))
func press(m,p: Vector2) -> void:
	m.play("ui")
	if reward_open:
		if rects.get("reward_close",Rect2()).has_point(p): reward_open=false;just_claimed=false;dialog_notice=""
		elif not m.progression.claimed(region,tab) and rects.get("claim",Rect2()).has_point(p):
			if m.progression.claim_reward(m,region,tab): just_claimed=true;dialog_notice=""
			else: dialog_notice="저장하지 못했어요. 다시 눌러 주세요"
		return
	if bulk_open:
		if rects.get("bulk_cancel",Rect2()).has_point(p): bulk_open=false;bulk_plan=[];return
		if rects.get("bulk_prev",Rect2()).has_point(p): bulk_page=maxi(0,bulk_page-1);return
		if rects.get("bulk_next",Rect2()).has_point(p): bulk_page+=1;return
		if not bulk_plan.is_empty() and rects.get("bulk_confirm",Rect2()).has_point(p):
			var donated: int=m.progression.donate_all(m,region,tab,bulk_plan)
			if donated>0:
				bulk_open=false;bulk_plan=[];reward_open=m.progression.bundle_done(region,tab)
				if not reward_open: m.show_toast("%d마리를 기증했어요"%donated)
			else: bulk_plan=m.progression.donation_plan(m,region,tab);dialog_notice="목록 또는 저장 확인 후 다시 눌러 주세요"
		return
	if selected>=0:
		if rects.get("detail_close",Rect2()).has_point(p): selected=-1;return
		if rects.get("page_prev",Rect2()).has_point(p): page=maxi(0,page-1);return
		if rects.get("page_next",Rect2()).has_point(p): page+=1;return
		for key in rects:
			if str(key).begins_with("donate:") and rects[key].has_point(p):
				if m.progression.donate_bundle(m,region,tab,int(str(key).get_slice(":",1)),selected): selected=-1;page=0;reward_open=m.progression.bundle_done(region,tab)
				return
		return
	if rects.get("dex",Rect2()).has_point(p): legacy_dex=true;return
	if rects.get("close",Rect2()).has_point(p): m.V.shop="";return
	if rects.get("prev",Rect2()).has_point(p): region=maxi(0,region-1);return
	if rects.get("next",Rect2()).has_point(p): region=mini(5,region+1);return
	for i in 3:
		if rects.get(["main","sub","owner"][i],Rect2()).has_point(p): tab=i;page=0;return
	for n in 6:
		if rects.get("region:%d"%n,Rect2()).has_point(p): region=n;return
		if rects.get("fish:%d"%n,Rect2()).has_point(p):
			if m.progression.bundle_done(region,tab): reward_open=true
			else: selected=n;page=0
			return
	if rects.get("register",Rect2()).has_point(p):
		if m.progression.bundle_done(region,tab): reward_open=true;return
		bulk_plan=m.progression.donation_plan(m,region,tab);bulk_page=0;bulk_open=true;dialog_notice=""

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
	if area<0 or area>4 or kind not in [1,2]: return 0
	var value: int=int(m.progression.bundle_values.get(m.progression.bundle_key(area,kind),0))
	return m.progression.reward_gold(area,kind,value)

# Already donated specimens retain their recorded sale values. Missing specimens
# use current normal/average values for presentation only; payout is unchanged.
func reward_preview_amount(m, area: int, kind: int) -> int:
	if area<0 or area>4 or kind not in [1,2]: return 0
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
