extends RefCounted
# Permanent personal best specimens, independent of inventory and museum donations.
const CATALOG = preload("res://addons/reservoir/regional_catalog.gd")
const TYPES := ["grade","length","weight"]
const INK := Color("382619")
const MUTED := Color("68533d")
var records: Dictionary = {}
var opened := false
var region := 0
var category := "fish"
var row_height := 52.0
const REGIONS := ["동네 저수지","거꾸로 폭포 계곡","타일 바다","균열 해역","심해 사무실","우주 바다"]
const SKILLS := {"pierce":"관통 공격","guard":"단단한 방어","poison":"독 공격","heal":"치유","regen":"지속 회복","shield":"보호막","splash":"광역 공격","stun":"기절","slow":"감속","execute":"마무리 공격","drain":"흡수","buff":"아군 강화","bolt":"번개 공격","counter":"반격","curse":"저주","flurry":"연속 공격","mend":"아군 치유","reflect":"피해 반사","thorns":"가시 반격","ward":"아군 보호","weaken":"적 약화"}
var selected := -1
var trophy := 0
var rects: Dictionary = {}
var touch_time := -1000
var scroll := 0.0
var role_filter := "all"
var soldier_star := 1
var list_view := Rect2()
var rows_total := 0
var visible_rows := 0
var pointer := false
var drag := false
var origin := Vector2.ZERO
var last := Vector2.ZERO
var touch_id := -1
var down_id := -1
var photo=preload("res://addons/reservoir/record_photo.gd").new()
var record_icons := {}
var content_h := 0.0
const CodexUI = preload("res://addons/reservoir/codex_ui.gd")
var glide = preload("res://addons/reservoir/glide.gd").new()
var seen = null   # 도감에서 본 물고기 이름표. 저장에 없으면(예전 저장) 지금까지 만난 것을 모두 본 것으로 친다
var looked := {}  # 이번에 펼쳐 놓고 본 새 물고기. 도감을 덮을 때 seen으로 옮긴다
var last_t := 0.0
var press_at := Vector2(-999,-999)
var press_t := -10.0
func codex_tex(kind: String) -> Texture2D:
	if not record_icons.has(kind):
		var path: String="res://art/ui/codex/%s.png"%kind
		if ResourceLoader.exists(path):record_icons[kind]=load(path)
	return record_icons.get(kind)
func restore(data: Dictionary) -> void:
	records = {}
	var source = data.get("records",{})
	if not source is Dictionary: return
	for sp in CATALOG.NAMES.size():
		var key: String=CATALOG.key(sp)
		var entry=source.get(key,{})
		if not entry is Dictionary: continue
		var clean := {}
		for kind in TYPES:
			var f=entry.get(kind,{})
			if not f is Dictionary or not f.has_all(["grade","len","w"]): continue
			var length: float=float(f.len);var weight: float=float(f.w);var grade: int=int(f.grade)
			if not is_finite(length) or not is_finite(weight) or length<=0 or weight<=0 or grade<0 or grade>4: continue
			clean[kind]={"grade":grade,"len":length,"w":weight,"date":str(f.get("date",""))}
		if not clean.is_empty(): records[key]=clean
	seen=records.keys() if not data.get("seen") is Array else data.seen.filter(func(k): return k is String)
	looked={}
func serialize() -> Dictionary: return {"version":1,"records":records.duplicate(true)}.merged({} if seen==null else {"seen":seen.duplicate()})
func known(m,sp: int) -> bool: return not best(m,sp,"grade").is_empty() or not best(m,sp,"length").is_empty()
## 도감에서 아직 보지 않은 새 물고기
func fresh(m,sp: int) -> bool: return seen!=null and records.has(CATALOG.key(sp)) and CATALOG.key(sp) not in seen and known(m,sp)
func fresh_in(m,area: int) -> int:
	var n:=0
	for sp in range(area*20,mini(area*20+20,CATALOG.NAMES.size())): if fresh(m,sp): n+=1
	return n
func shut(m) -> void:
	opened=false;cancel_pointer();glide.stop()
	var add: Array=looked.keys().filter(func(k): return k not in seen) if seen!=null else []
	looked={}
	if not add.is_empty(): seen.append_array(add);m._save_game()
## 옆 물고기(만난 것만)
func neighbor(m,side: int) -> int:
	var ids: Array=area_ids().filter(func(sp): return known(m,sp));var at: int=ids.find(selected)+side
	return int(ids[at]) if selected in ids and at>=0 and at<ids.size() else -1
func glide_on(m) -> void:
	if not pointer: scroll+=glide.step(clampf(m.ui_clock-last_t,0.0,0.1))
	scroll=clampf(scroll,0,maximum())
func observe(sp: int, grade: int, length: float, weight: float, date: String) -> void:
	if sp<0 or sp>=CATALOG.NAMES.size() or grade<0 or grade>4 or not is_finite(length) or not is_finite(weight) or length<=0 or weight<=0: return
	var key: String=CATALOG.key(sp)
	var row: Dictionary=records.get(key,{})
	var fish := {"grade":grade,"len":length,"w":weight,"date":date}
	for kind in TYPES:
		var old: Dictionary=row.get(kind,{})
		var better: bool=old.is_empty()
		if not better:
			match kind:
				"grade": better=grade>int(old.grade) or (grade==int(old.grade) and length>float(old.len))
				"length": better=length>float(old.len)
				"weight": better=weight>float(old.w)
		if better: row[kind]=fish.duplicate()
	records[key]=row
func best(m, sp: int, kind: String) -> Dictionary:
	var row: Dictionary=records.get(CATALOG.key(sp),{})
	var f: Dictionary=row.get(kind,{}).duplicate()
	# Legacy grades/lengths remain authoritative; missing specimen details stay unknown.
	if kind=="grade":
		var highest: int=-1
		for value in m.fish_grades(sp): highest=maxi(highest,int(value))
		if highest>int(f.get("grade",-1)): return {"grade":highest,"legacy":true}
	elif kind=="length":
		var old: float=m.fish_record_cm(sp)
		if old>float(f.get("len",0)): return {"len":old,"legacy":true}
	return f
func open(m) -> void:
	photo.close()
	opened=true;region=clampi(m.active_region,0,5) if m.erosion.here(m)==0 else int(m.erosion.FIRST[m.erosion.here(m)])/20;category="fish";selected=-1;trophy=0;scroll=0;role_filter="all";soldier_star=1;cancel_pointer();glide.stop();looked={};rects={};list_view=Rect2()      # 여는 손가락이 지난번 자리에 남은 칸을 누르지 않게
	if seen==null: seen=records.keys()
	m.menu_open=false;m.holding=false
func value(m, f: Dictionary, kind: String) -> String:
	if f.is_empty(): return "기록 없음"
	if kind=="grade": return m.GRADE_N[int(f.grade)]
	if kind=="length": return "%.1fcm"%float(f.len)
	return m._wtxt(float(f.w))
func details(m, f: Dictionary) -> String:
	if f.is_empty(): return "새로 잡으면 기록이 남아요"
	if f.get("legacy",false): return "이전 기록 · 개체 상세 없음"
	return "%s · %.1fcm · %s"%[m.GRADE_N[int(f.grade)],float(f.len),m._wtxt(float(f.w))]
func maximum() -> float: return maxf(0,content_h-list_view.size.y)
func cancel_pointer() -> void:
	pointer=false;drag=false;touch_id=-1;down_id=-1
func icon(m,kind: String,box: Rect2) -> void:
	if kind=="soul4":
		if not record_icons.has(kind):record_icons[kind]=load("res://art/ui/codex/soul4.png")
		m._ui_texture_rect(record_icons[kind],box,false,Color(.52,.44,.65,1));return
	if kind=="left":
		record_icon(m,"right",Rect2(box.end.x,box.position.y,-box.size.x,box.size.y));return
	if kind in ["attack","defense"]:m.expedition.symbol(m,kind,box);return
	record_icon(m,kind,box)
func label_lines(m,text: String,pos: Vector2,width: float,size: int=10,lines: int=2,color: Color=INK) -> void:
	var parts: Array[String]=preload("res://addons/reservoir/text_layout.gd").wrap(m,text,size,width)
	for i in mini(parts.size(),lines):m._text(parts[i],pos+Vector2(0,i*(size+3)),size,color,false,width)
func soldier_mode() -> bool:return category=="soldier"
func area_ids() -> Array:
	var ids: Array=[]
	for sp in CATALOG.NAMES.size():
		if CATALOG.region(sp)==region:ids.append(sp)
	return ids
func draw(m,h: float) -> void:
	if not opened:return
	m.text_items=[];m.ui_commands=[]
	if photo.opened:photo.draw(m,h);return
	var detail: bool=selected>=0;m.desk.show_view(m,_view(m),m.desk.view_side)
	var r: Rect2=m.desk.panel_for(m,h,"dex","도감" if not detail else ("병사 자세히" if soldier_mode() else "물고기 자세히"),524.0,0.0,detail);m.desk.at_tab(m,category,int(soldier_mode()))
	rects={"close":m.desk.close_rect,"panel":r,"regions":[],"categories":[],"fish":[],"tabs":[],"filters":[],"stars":[],"region_labels":[],"back":m.desk.back_rect,"records":[],"record_header":Rect2()}
	list_view=Rect2()
	if detail:
		if soldier_mode():CodexUI.soldier_detail(self,m,r)
		else:CodexUI.fish_detail(self,m,r)
	elif soldier_mode():CodexUI.soldier_list(self,m,r)
	else:
		CodexUI.fish_page(self,m,r)
		for sp in area_ids(): if fresh(m,sp): looked[CATALOG.key(sp)]=1
	last_t=m.ui_clock
## 액자 속 풍경: 물고기는 그 낚시터, 병사는 탐험 방
func _view(m) -> Texture2D:
	if not soldier_mode(): return codex_tex("banner%d"%(CATALOG.scenery(region*20)))
	var key:="room_view%d"%soldier_star
	if not record_icons.has(key):
		var pic: Texture2D=m.expedition.textures.get("room%d"%[2,13,24][soldier_star-1],null);if pic==null: return codex_tex("banner0")
		var img: Image=pic.get_image();if img.is_compressed(): img.decompress()
		var w: int=img.get_width();var tall: int=mini(img.get_height(),roundi(w*80.0/224.0));img=img.get_region(Rect2i(0,(img.get_height()-tall)/2,w,tall));img.resize(224,80,Image.INTERPOLATE_NEAREST);record_icons[key]=ImageTexture.create_from_image(img)
	return record_icons[key]
func record_icon(m,kind: String,box: Rect2) -> void:
	if not record_icons.has(kind):
		var path: String="res://art/ui/codex/%s.png"%kind
		if ResourceLoader.exists(path):record_icons[kind]=load(path)
	if record_icons.has(kind):
		# Region landscapes use the complete original image, without the old matte crop.
		m._ui_texture_rect(record_icons[kind],box,false)
func specimen(m,f: Dictionary,kind: String) -> String:
	if f.is_empty():return "아직 기록이 없어요"
	if f.get("legacy",false):return "길이·무게 기록 없음" if kind=="grade" else "등급·무게 기록 없음"
	match kind:
		"grade":return "%.1fcm · %s"%[float(f.len),m._wtxt(float(f.w))]
		"length":return "%s · %s"%[m.GRADE_N[int(f.grade)],m._wtxt(float(f.w))]
	return "%s · %.1fcm"%[m.GRADE_N[int(f.grade)],float(f.len)]
func hit_id(p: Vector2) -> int:
	for row in rects.get("fish",[]):
		if row[0].has_point(p):return int(row[1])
	return -1
func press(m,p: Vector2) -> void:
	if photo.opened:photo.press(m,p);return
	if rects.get("close",Rect2()).has_point(p):m.play("ui");shut(m);return
	if m.desk.press(m,p):cancel_pointer();return
	if selected>=0 and not soldier_mode():
		for key in ["prev","next"]:
			if rects.get(key,Rect2()).has_point(p):
				var to:=neighbor(m,-1 if key=="prev" else 1);if to>=0: selected=to;m.audio_feedback.sound(m,"ui_page",-9.0);m.desk.tab_t=m.ui_clock;m.desk.tab_from=-1 if key=="prev" else 1
				return
		for entry in rects.get("records",[]):
			if entry[0].has_point(p):press_at=p;press_t=m.ui_clock;m.play("ui");photo.open(m,selected,entry[1]);return
		if rects.get("record_header",Rect2()).has_point(p):
			for record_kind in TYPES:
				if photo.open(m,selected,record_kind):return
	for i in rects.get("categories",[]).size():
		if rects.categories[i].has_point(p):m.play("ui");m.desk.view_side=1.0 if i==1 else -1.0;category=["fish","soldier"][i];selected=-1;scroll=0;glide.stop();role_filter="all";soldier_star=1;cancel_pointer();return
	for i in rects.get("stars",[]).size():
		if rects.stars[i].has_point(p):m.play("ui");m.desk.view_side=1.0 if i+1>soldier_star else -1.0;soldier_star=i+1;cancel_pointer();return
	for row in rects.get("zones",[]):
		if row[0].has_point(p):
			if int(row[1])!=region: m.audio_feedback.sound(m,"ui_page",-8.0);region=int(row[1]);selected=-1;scroll=0;glide.stop()
			cancel_pointer();return
	for i in rects.get("regions",[]).size():
		if rects.regions[i].has_point(p):
			if i!=region: m.audio_feedback.sound(m,"ui_page",-8.0);m.desk.view_side=1.0 if i>region else -1.0;m.desk.tab_from=1 if i>region else -1;m.desk.tab_t=m.ui_clock
			region=i;selected=-1;scroll=0;glide.stop();cancel_pointer();return
	for i in rects.get("filters",[]).size():
		if rects.filters[i].has_point(p):m.play("ui");role_filter=["all","attack","defense","support"][i];scroll=0;glide.stop();cancel_pointer();return
	if rects.get("back",Rect2()).has_point(p):m.play("ui");selected=-1;cancel_pointer();return
	var id:=hit_id(p)
	if id>=0:selected=id;trophy=0;cancel_pointer();m.audio_feedback.sound(m,"ui_page",-9.0);m.desk.tab_t=m.ui_clock;m.desk.tab_from=1
func begin(p: Vector2) -> void:
	pointer=true;drag=glide.v!=0.0;glide.stop();origin=p;last=p;down_id=hit_id(p)
func move(p: Vector2) -> void:
	if p.distance_to(origin)>5:drag=true
	if drag:scroll=clampf(scroll+last.y-p.y,0,maximum());glide.feed(last.y-p.y)
	last=p
func finish(m,p: Vector2) -> void:
	if drag:glide.release()
	elif down_id==hit_id(p):press(m,p)
	cancel_pointer()
func input_event(m,e: InputEvent) -> bool:
	if not opened:return false
	if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
		if photo.opened:photo.close()
		elif selected>=0:selected=-1
		else:shut(m)
		cancel_pointer();return true
	if (e is InputEventMouseButton or e is InputEventMouseMotion) and (e.device==-1 or Time.get_ticks_msec()-touch_time<350):return true
	if e is InputEventScreenTouch:
		var p: Vector2=e.position-Vector2(m.ox,0);touch_time=Time.get_ticks_msec()
		if e.pressed and touch_id<0:
			if list_view.has_point(p):touch_id=e.index;begin(p)
			else:press(m,p)
		elif e.index==touch_id:
			if e.canceled:cancel_pointer()
			elif not e.pressed:finish(m,p)
	elif e is InputEventScreenDrag and e.index==touch_id:touch_time=Time.get_ticks_msec();move(e.position-Vector2(m.ox,0))
	elif e is InputEventMouseButton:
		var p: Vector2=e.position-Vector2(m.ox,0)
		if e.pressed and list_view.has_point(p) and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:scroll=clampf(scroll+(row_height if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -row_height),0,maximum())
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:
				if list_view.has_point(p):begin(p)
				else:press(m,p)
			elif pointer:finish(m,p)
	elif e is InputEventMouseMotion and pointer:move(e.position-Vector2(m.ox,0))
	return true
