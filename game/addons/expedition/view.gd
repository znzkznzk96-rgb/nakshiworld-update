extends RefCounted
var skill_feedback = preload("res://addons/expedition/skill_feedback.gd").new()
var stage = preload("res://addons/expedition/battle_stage.gd").new()
var data = preload("res://addons/expedition/model.gd").new()
var opened: String = ""
var tab: int = 0
var explore_tab: int = 0
var selected_round: int = 1
var stage_view: int = 0
const CHAPTER_NAMES := ["저수지","수영장","지하 주차장","보일러실","폐교 복도","옥상"]
var page: int = 0
var selected: Array = []
var pair: Array = [0,0]
var pair_slot: int = 0
var rects: Dictionary = {}
var textures: Dictionary = {}
var base_idle_bounds: Dictionary = {}
var tier2: Dictionary = {}
var tier3: Dictionary = {}
var awaken_tiers: Dictionary = {}   # 4=각성1, 5=각성2, 6=초월 그림(3성 시트와 같은 형식)
var drag_slot: int = -1
var drag_start: Vector2
var drag_pos: Vector2
var notice: String = ""
var start_notice_until := 0.0
var notice_title: String = "탐험을 시작할 수 없어요"
var choosing_slot: int = -1
var approved: Dictionary = {}
var result_notice: float = 0.0
var management = preload("res://addons/expedition/management_ui.gd").new()
var training_uid: int = -1
var effect_kind: String = ""
var effect_time: float = 0.0
var effect_uid: int = -1
var effect_pair: Array = [0,0]
var role_filter: String = "all"
var merge_only := false
var bulk_mode := false
var route_seen := -1
var route_anim_t := -1.0
var route_anim_round := 0
var bulk_picks: Array = []
var bulk_confirm := false
var roster_scroll := 0.0
var roster_viewport := Rect2()
var roster_max_scroll := 0.0
var roster_pointer := false
var roster_touch_id := -1
var roster_start := Vector2.ZERO
var roster_last := Vector2.ZERO
var roster_dragged := false
var roster_in_list := false
var roster_native_until := 0
var panel_bounds := Rect2()
var formation_ui = preload("res://addons/expedition/formation_ui.gd").new()
var formation_uid:int=-1
var formation_target:int=0
var formation_scroll := 0.0
var formation_viewport := Rect2()
var formation_max_scroll := 0.0
var formation_pointer := false
var formation_pointer_id := -1
var formation_start := Vector2.ZERO
var formation_last := Vector2.ZERO
var formation_dragged := false
var formation_in_list := false
var formation_native_until := 0
var training_rows: Array = []
var role_badges: Array = []
const RouteUI = preload("res://addons/expedition/route_ui.gd")
const CARD_REGIONS = [Rect2(817,242,239,111),Rect2(1086,242,245,111),Rect2(1086,365,245,120),Rect2(817,365,239,120),Rect2(817,495,239,113),Rect2(1086,495,245,113),Rect2(1086,619,245,121),Rect2(817,619,239,121),Rect2(817,750,239,122),Rect2(1086,750,245,122)]
const ROOM_REGIONS = [Rect2(257,285,180,54),Rect2(525,285,181,54),Rect2(528,366,143,60),Rect2(211,183,508,76),Rect2(255,454,140,59),Rect2(531,454,176,59),Rect2(530,540,140,56),Rect2(255,540,181,56),Rect2(257,628,180,56),Rect2(530,645,130,38)]
const EFILES = ["water","electric","poison","light","dark"]
const ECOLORS = [Color("5ab8ff"),Color("ffc83c"),Color("7ed957"),Color("fff2a8"),Color("a070e0")]
const ROLES = {"attack":"공격","defense":"방어","support":"지원"}
const ROOMS = ["젖은 현관","비어 있는 탈의실","반짝이는 세면대","꺼지지 않는 복도","거울 없는 세면실","잠긴 관리실","물소리 나는 계단","끝없는 여과실","돌아오는 복도","출구를 닮은 문","미끄러운 입구","텅 빈 샤워실","잠긴 펌프실","물 빠진 얕은 풀","깊은 다이빙 풀","녹슨 사다리 구역","타일 벽 회랑","끝없는 레인","배수구 통로","가라앉은 왕좌",
"깜빡이는 진입로","비어 있는 정산소","끊어진 차단기 라인","기둥 사이의 어둠","녹슨 카트 보관소","경적이 우는 B2","젖은 콘크리트 램프","멈춘 엘리베이터 홀","돌아오는 B1","지하 3층의 출구",
"따뜻한 입구","잠긴 밸브실","김 서린 복도","끓는 파이프 터널","압력계 방","붉은 경고등 통로","꺼지지 않는 불꽃","증기 기관실","식은 보일러 안","끓는 심장실",
"분필 가루 현관","닫힌 사물함 줄","불 꺼진 교실","끝없는 복도","종소리 나는 계단","빈 방송실","표본이 웃는 과학실","야간 당직실","멈춘 시계 복도","끝없는 교장실",
"녹슨 옥상 문","빨래 없는 빨랫줄","안테나 숲","물탱크 그림자","붉은 하늘 난간","번개 치는 철골","낡은 헬기장","끊어진 비상 계단","하늘 낮은 가장자리","옥상의 끝"]
const WALLS = ["24596e","347c74","225f79","956526","3d366f","395472","263d70","1d6a67","704530","2e2352"]

func setup(coop: bool=false) -> void:
	tier2=JSON.parse_string(FileAccess.get_file_as_string("res://art/expedition/tier2/manifest.json"))
	for id in tier2: textures[id+"_tier2"]=load("res://art/expedition/tier2/%s.png"%id)
	tier3=JSON.parse_string(FileAccess.get_file_as_string("res://art/expedition/tier3/manifest.json"))
	for id in tier3: textures[id+"_tier3"]=load("res://art/expedition/tier3/%s.png"%id)
	for t in [4,5,6]:
		awaken_tiers[t]=JSON.parse_string(FileAccess.get_file_as_string("res://art/expedition/tier%d/manifest.json"%t))
		for id in awaken_tiers[t]: textures[id+"_tier%d"%t]=load("res://art/expedition/tier%d/%s.png"%[t,id])
	management.bind(self)
	if coop: await Engine.get_main_loop().process_frame
	for i in data.CHAPTERS*10:
		var path: String="res://art/expedition/%s/room%02d.png"%["rooms" if i<10 else "rooms%d"%(i/10+1),i%10+1]
		if ResourceLoader.exists(path): textures["room%d"%i]=load(path)
	if coop: await Engine.get_main_loop().process_frame
	for kind in ["alchemy","soldier"]: textures["fx_"+kind]=load("res://art/effects/upgrade/%s.png"%kind)
	for role in ROLES: textures["role_"+role]=load("res://art/ui/roles/%s.png"%role)
	for u in data.catalog.soldiers:
		if coop and textures.size()%3==0: await Engine.get_main_loop().process_frame
		textures[u.id]=load("res://art/expedition/%s.png"%u.id)
		var image:Image=textures[u.id].get_image()
		base_idle_bounds[u.id]=image.get_region(Rect2i(0,0,int(u.frame_size[0]),int(u.frame_size[1]))).get_used_rect()
	if coop: await Engine.get_main_loop().process_frame
	for e in EFILES: textures[e]=load("res://art/expedition/%s.png"%e)
	for key in ["menu","screens","route"]: approved[key]=load("res://art/expedition/approved/%s-reference.jpg"%key)
	approved.route2=load("res://art/expedition/approved/route2-reference.png")
	for i in 6: approved["menu%d"%i]=atlas(approved.menu,Rect2([90,313,538,769,1005,1230][i],692,210,174))
	textures.explore=approved.menu3;textures.alchemy=approved.menu4
	stage.view=self

## 적 그림은 전투 화면에서 처음 쓸 때 불러온다(시작 때 260장을 한꺼번에 읽으면 폰에서 오래 걸린다)
func enemy_tex(key: String):
	if textures.has(key): return textures[key]
	var Body=preload("res://addons/expedition/opaque_body.gd")
	if key.ends_with("R"):
		var tag: int="STUVW".find(key.substr(0,1));var id: String=key.substr(1) if tag>=0 else key
		textures[key]=Body.prepare(load("res://art/expedition/%sboss%s.png"%["s%d_"%(tag+2) if tag>=0 else "",id]),(320 if id=="10R" else 224) if tag<0 else 128)
	else:
		var n: int=int(key);var ch: int=(n-1)/20+1;var i: int=n-(ch-1)*20
		var arr: Array=[]
		for j in 7: arr.append(Body.prepare(load("res://art/expedition/%snormal%02d_%d.png"%["s%d_"%ch if ch>1 else "",i,j]),128))
		textures[key]=arr
	return textures[key]

func open(m,screen: String) -> void:
	if screen=="explore" and m.scene!="village" and not data.battle.is_empty() and not data.active():
		m.show_toast("탐험 결과는 마을에서 확인해 주세요",Color("ffdc96"));return
	formation_uid=-1
	bulk_mode=false;bulk_picks=[];bulk_confirm=false
	start_notice_until=0.0
	opened=screen;effect_kind="";page=0;roster_scroll=0;roster_pointer=false;formation_scroll=0;formation_pointer=false;role_filter="all";selected=[];notice="";choosing_slot=-1;m.menu_open=false;m.holding=false
	selected_round=mini(data.unlocked,maxi(1,selected_round));stage_view=(selected_round-1)/10;fit_chapter(m)
	if screen=="explore" and not data.battle.is_empty() and not data.active(): explore_tab=0

func update(m,dt: float) -> void:
	if effect_kind!="":
		effect_time+=dt
		if effect_time>=(2.8 if effect_kind=="alchemy" else 2.0): effect_kind=""
	var was_active: bool=data.active()
	# 큰 전투 화면을 보는 동안에는 때리는 순간을 잠깐 늦춘다(전투와 무대가 함께 느려져 결과는 같다)
	var big: bool=opened=="explore" and explore_tab==0
	stage.ambient(dt)
	dt*=stage.tempo(dt) if big else 1.0
	if data.update(dt,Time.get_unix_time_from_system()): m._save_game()
	if big or strip_visible(m): stage.update(m,data,dt,big)
	elif stage.key!="": stage.reset()
	if was_active and not data.active():
		result_notice=6.0
		if big: m.audio_feedback.sound(m,"ex_win" if data.battle.status=="win" else "ex_break",-6.0,1.0 if data.battle.status=="win" else 0.75)
	result_notice=maxf(0,result_notice-dt)
	if not data.battle.is_empty() and not data.active() and not bool(data.battle.get("result_seen",false)):
		if m.scene=="village" and m.V.shop=="" and opened=="" and not m.menu_open and not m.mailbox.opened and not m.quest_panel.opened and not m.pass_panel.opened and not m.cash_shop.opened and m.ads.playing.is_empty() and not m.guide.opened and not m.personal_dex.opened and not m.settings_open and not m.market_open and m.trans.is_empty() and not m.helper.won(m):
			open(m,"explore");data.battle.result_seen=true;m._save_game()

# ── 틀: 연성소(brew)와 탐험 관문(expo)의 옷을 입은 판·칸·단추. 그림은 automation/shop_art/quarters.py가 만든다
const Art := preload("res://addons/reservoir/shop_restyle.gd")
const Quarters := preload("res://addons/expedition/quarters.gd")
const INK := Color("382619")
const CREAM := Color("fff0d1")
func place() -> String: return "expo" if opened=="explore" else "brew"
func panel(m,r: Rect2) -> void: Art.draw_art(m,"panel",r)
func card(m,r:Rect2) -> void: Art.draw_art(m,"card",r)
const TABS := ["tab:","explore_tab:","manage_filter:","role_filter:"]
func button(m,key: String,r: Rect2,label: String,enabled: bool=true) -> void:
	if key=="close":
		var close:=Rect2(r.position,Vector2(22,23))
		preload("res://addons/reservoir/close_control.gd").draw(m,close);rects[key]=close.grow(3);return
	var chosen:bool=(key.begins_with("manage_filter:") or key.begins_with("role_filter:")) and key.get_slice(":",1)==role_filter
	chosen=chosen or (key.begins_with("tab:") and int(key.get_slice(":",1))==tab) or (key.begins_with("explore_tab:") and int(key.get_slice(":",1))==explore_tab) or (key=="merge_filter" and merge_only)
	var flip:bool=key=="merge_filter" or TABS.any(func(t):return key.begins_with(t))
	Art.draw_art(m,"button" if chosen else ("card" if flip or not enabled else "teal"),r)
	m._text(label,r.get_center()+Vector2(0,4),10 if r.size.y>=22 else 9,CREAM if chosen or (enabled and not flip) else (Color("6b4a2a") if enabled else Color("9a8a74")),true,r.size.x-8)
	rects[key]=r

func fighter_star(f: Dictionary) -> int:
	# Existing in-progress saves have no star snapshot: resolve their stable unit UID.
	var owned: Dictionary=data.unit(int(f.get("uid",-1)))
	return look(owned) if not owned.is_empty() else int(f.get("star",1))

## 그림 단계: 3성 병사는 각성에 따라 3·4·5·6(3성·각성1·각성2·초월)
func look(u: Dictionary) -> int:
	var s: int=int(u.get("star",1))
	return s+int(u.get("awaken",0)) if s==3 else s

func tier_art(star: int) -> Dictionary:
	return tier3 if star==3 else (tier2 if star==2 else awaken_tiers.get(star,{}))

func frame_count(id: int,star: int=1) -> int:
	var spec: Dictionary=data.catalog.soldiers[id]
	var arts:Dictionary=tier_art(star)
	return int(arts[spec.id].frames) if star>=2 and arts.has(spec.id) else int(spec.frame_count)

func sprite_geometry(id: int,box: Rect2,frame: int=0,star: int=1,motion: bool=false) -> Dictionary:
	var spec: Dictionary=data.catalog.soldiers[id]
	var arts:Dictionary=tier_art(star)
	if star>=2 and arts.has(spec.id):
		var art: Dictionary=arts[spec.id]
		var bounds: Array=art.motion_bounds if motion else art.idle_bounds
		var size:=Vector2(float(bounds[2])-float(bounds[0]),float(bounds[3])-float(bounds[1]))
		var scale: float=minf(box.size.x/size.x,box.size.y/size.y)
		var drawn: Vector2=size*scale
		return {"texture":str(spec.id)+"_tier%d"%star,"rect":Rect2((box.get_center()-drawn/2).round(),drawn.round()),"region":Rect2((frame%int(art.frames))*int(art.size[0])+int(bounds[0]),int(bounds[1]),size.x,size.y)}
	var size:=Vector2(int(spec.frame_size[0]),int(spec.frame_size[1]))
	var drawn: Vector2=size*minf(box.size.x/size.x,box.size.y/size.y)
	return {"texture":spec.id,"rect":Rect2((box.get_center()-drawn/2).round(),drawn.round()),"region":Rect2(frame%int(spec.frame_count)*size.x,0,size.x,size.y)}

func sprite(m,id: int,box: Rect2,frame: int=0,alpha: float=1.0,star: int=1,motion: bool=false) -> void:
	var g: Dictionary=sprite_geometry(id,box,frame,star,motion)
	m._ui_texture_rect_region(textures[g.texture],g.rect,g.region,Color(1,1,1,alpha))

func battle_sprite_geometry(id:int,box:Rect2,frame:int,star:int)->Dictionary:
	var spec:Dictionary=data.catalog.soldiers[id]
	var idle:Rect2;var region:Rect2;var key:String=spec.id
	if star>=2:
		var art:Dictionary=tier_art(star)[spec.id]
		var i:Array=art.idle_bounds;var b:Array=art.motion_bounds
		idle=Rect2(i[0],i[1],i[2]-i[0],i[3]-i[1])
		region=Rect2(b[0],b[1],b[2]-b[0],b[3]-b[1]);key+="_tier%d"%star
	else:
		idle=Rect2(base_idle_bounds[spec.id]);region=Rect2(Vector2.ZERO,Vector2(spec.frame_size[0],spec.frame_size[1]))
	# Size the visible idle character, not its empty canvas or attack-effect envelope.
	var scale:float=box.size.y/maxf(idle.size.x,idle.size.y)
	# Tier2 weapon reach is not body size; raise its standing height within one lane.
	if star==2:scale=minf(box.size.y/idle.size.y,43.0/idle.size.x)
	var origin:=Vector2(box.get_center().x-idle.get_center().x*scale,box.end.y-idle.end.y*scale)
	var drawn:=Rect2((origin+region.position*scale).round(),(region.size*scale).round())
	var body:=Rect2(origin+idle.position*scale,idle.size*scale)
	var width:int=int(tier_art(star)[spec.id].size[0]) if star>=2 else int(spec.frame_size[0])
	region.position.x+=(frame%frame_count(id,star))*width
	return {"texture":key,"rect":drawn,"region":region,"body":body}

func atlas(texture: Texture2D,region: Rect2) -> AtlasTexture:
	var a=AtlasTexture.new();a.atlas=texture;a.region=region;return a

func primary(m,key: String,r: Rect2,label: String,enabled: bool=true) -> void:
	Art.draw_art(m,"button" if enabled else "card",r)
	m._text(label,r.get_center()+Vector2(0,5),13 if r.size.y>=30 else 11,CREAM if enabled else Color("9a8a74"),true,r.size.x-16,enabled)
	if enabled: m.desk.gleams.append(r)
	rects[key]=r

func room(m,r: Rect2,index: int) -> void:
	var progress: float=1.0 if not data.battle.is_empty() else 0.0
	if data.active() and data.battle.get("phase","")=="approach":
		var t: float=clampf(float(data.battle.phase_time)/4,0,1)
		progress=1-pow(1-t,2)
	var texture: Texture2D=textures.get("room%d"%index,textures["room0"])
	m._ui_texture_rect_region(texture,r,room_window(texture.get_size(),r.size,progress))

func room_window(source: Vector2,viewport: Vector2,progress: float) -> Rect2:
	# Uniform scaling only. Wide screens crop height; tall screens pan across width.
	var crop_h: float=minf(source.y,source.x/1.35*viewport.y/viewport.x)
	var crop_w: float=crop_h*viewport.x/viewport.y
	return Rect2(Vector2(roundf((source.x-crop_w)*clampf(progress,0,1)),source.y-crop_h),Vector2(crop_w,crop_h))



func skull(m,c: Vector2,king: bool=false) -> void:
	m._ui_rect(Rect2(c-Vector2(5,4),Vector2(10,7)),Color("efdfb6"))
	m._ui_rect(Rect2(c+Vector2(-3,3),Vector2(6,3)),Color("efdfb6"))
	for x in [-3,1]: m._ui_rect(Rect2(c+Vector2(x,-2),Vector2(2,3)),Color("302038"))
	if king:
		m._ui_rect(Rect2(c+Vector2(-6,-7),Vector2(12,3)),Color("eaaa31"))
		for x in [-6,-1,4]: m._ui_rect(Rect2(c+Vector2(x,-10),Vector2(2,4)),Color("ffd66f"))

func stage_name(round_no: int) -> String:
	var r: int=clampi(round_no,1,data.CHAPTERS*10)
	return "%d-%d"%[(r-1)/10+1,(r-1)%10+1]

func encounter_name() -> String:
	return "%d/3전투"%mini(3,int(data.battle.get("index",0))+1)

func strip_visible(m) -> bool: return m.scene=="village" and opened=="" and m.V.shop==""

func strip_label() -> String:
	if data.battle.is_empty(): return "탐험대를 편성해 보세요"
	return "%s · %s"%[stage_name(int(data.battle.round)),encounter_name()]

func draw_strip(m) -> void:
	var r: Rect2=Rect2(8,m.top_y+69,254,83)
	m._ui_style_box(m.hud_reference_style,r)
	var b: Dictionary=data.battle
	var index: int=(int(b.round)-1) if not b.is_empty() else selected_round-1
	room(m,Rect2(r.position+Vector2(4,20),Vector2(r.size.x-8,r.size.y-24)),index)
	m._ui_rect(Rect2(r.position+Vector2(4,4),Vector2(r.size.x-8,16)),Color("f7e7c5"))
	var label: String=strip_label()
	var status: String="" if b.is_empty() else ("%d%%"%int(b.get("progress",0)) if data.active() else ("돌파" if b.status=="win" else "귀환"))
	m._text(label,r.position+Vector2(8,15),9,Color("382619"),false,193)
	m._text(status,r.position+Vector2(231,15),8,Color("382619"),true,37)
	if data.active(): stage.draw(m,data,Rect2(r.position+Vector2(4,20),Vector2(r.size.x-8,r.size.y-24)))
	elif not b.is_empty(): m._text("눌러서 보상 받기" if b.status=="win" else "눌러서 결과 보기",r.position+Vector2(127,49),10,Color("fff0d1"),true,230,true)
	else: m._text("어혼을 모아 병사 3마리를 보내세요",r.position+Vector2(127,49),9,Color("fff0d1"),true,230,true)
	rects.strip=r

func rarity_label(u: Dictionary) -> String:
	return " · "+["레어","유니크","전설"][clampi(int(u.get("rarity",0)),0,2)] if int(u.star)==3 else ""

# 적 이름과 남은 체력(탐험 창). 보스는 붉은 판에 왕관·해골
func enemy_plate(m,r: Rect2) -> void:
	var b: Dictionary=data.battle
	var key: String=str(b.enemy.id) if b.enemy.id is String else str(int(b.enemy.id))
	var boss: bool=key.ends_with("R")
	m._ui_rect(r,Color("1c0f16") if boss else Color("20262b"))
	m._ui_rect(Rect2(r.position,Vector2(r.size.x,1)),Color("d9483b") if boss else Color("6f8a86"))
	var x: float=r.position.x+6
	if boss:
		skull(m,Vector2(x+6,r.position.y+(11 if key.ends_with("10R") else 9)),key.ends_with("10R"));x+=17
	m._text(RouteUI.enemy_name(self,key),Vector2(x,r.position.y+13),11,Color("ffd9a8") if boss else Color("fff0d1"),false,130)
	var hp: float=maxf(0,float(stage.foe.get("hp",b.enemy.hp)));var ghost: float=maxf(hp,float(stage.foe.get("trail",hp)))
	var num: String="%s / %s"%[short_num(int(hp)),short_num(int(b.enemy.max_hp))]
	m._text(num,Vector2(r.end.x-5-m._text_w(num,9),r.position.y+13),9,Color("fff0d1"))
	health_bar(m,Rect2(r.position.x+4,r.end.y-8,r.size.x-8,6),hp,float(b.enemy.max_hp),ghost,Color("e0473c") if boss else Color("df8a5a"))

## 병사 한 명의 체력과 기술. 무대에 선 순서대로 왼쪽이 맨 뒤다
func fighter_card(m,f: Dictionary,r: Rect2) -> void:
	var u: Dictionary=data.catalog.soldiers[int(f.id)];var q=stage.man(int(f.uid));var hp: float=q.hp if q!=null else float(f.hp);var dead: bool=int(f.hp)<=0
	var ink: Color=stage.INK[stage.ROW[int(f.id)]];var cue: Dictionary=skill_feedback.cue(data,f);var cast: float=float(cue.age) if cue.get("kind","")=="cast" else 9.0
	m._ui_rect(r,Color("1d1613"));m._ui_rect(r.grow(-1),Color("3a2a22") if not dead else Color("2a2422"))
	m._ui_rect(Rect2(r.position+Vector2(1,1),Vector2(r.size.x-2,13)),Color("4d3629") if not dead else Color("332c29"))
	m._ui_rect(Rect2(r.position+Vector2(1,1),Vector2(3,13)),ink if not dead else Color("6b625c"))
	var name_ink: Color=Color("fff0d1") if not dead else Color("9b918a");var room: float=r.size.x-10
	if m._text_w(u.name,8)<=room: m._text(u.name,r.position+Vector2(8,11),8,name_ink,false,room)
	else: m.text_items.append(preload("res://addons/reservoir/fit_text.gd").item(m.fonts[0],m.FONT_PX[0],m.FONT_SC[0],u.name,r.position.x+8+room*.5,r.position.y+11,room,name_ink))      # 이름이 길면 줄을 넘기지 않고 조금 줄인다
	var ratio: float=hp/maxf(1,float(f.max_hp))
	health_bar(m,Rect2(r.position+Vector2(4,18),Vector2(r.size.x-8,7)),hp,float(f.max_hp),hp,Color("e2574b") if ratio<.28 else (Color("f0b340") if ratio<.6 else Color("6fd36a")))
	if int(f.shield)>0: m._ui_rect(Rect2(r.position+Vector2(5,19),Vector2((r.size.x-10)*clampf(float(f.shield)/float(f.max_hp),0,1),2)),Color("8fdcff"))
	m._text("쓰러짐" if dead else "%d/%d"%[int(hp),int(f.max_hp)],Vector2(r.get_center().x,r.position.y+35),8,Color("fff0d1") if not dead else Color("c98a7a"),true,r.size.x-8)
	if not data.TIER_SKILLS.enabled(data): return
	var spec: Dictionary=data.TIER_SKILLS.info(int(f.id),int(f.star));var left: float=maxf(0,float(f.skill_ready)-float(data.battle.skill_time));var full: float=1.0 if dead else clampf(1.0-left/float(spec.cd),0,1);var box: Rect2=Rect2(r.position+Vector2(4,40),Vector2(22,22))
	m._ui_rect(box,ink if (full>=1.0 or not cue.is_empty()) and not dead else Color("16110f"))
	m._ui_texture_rect(skill_feedback.texture(int(f.id),int(f.star)),box.grow(-1))
	if dead: m._ui_rect(box,Color(.08,.06,.06,.7))
	elif full<1.0: m._ui_rect(Rect2(box.position+Vector2(1,1),Vector2(20,20*(1.0-full))),Color(.05,.04,.06,.66))
	if cast<.5 and not dead: m._ui_rect(box.grow(2.0*(1.0-cast/.5)),Color(ink.lerp(Color.WHITE,.5),.7*(1.0-cast/.5)))
	var lines: PackedStringArray=m._ui_wrap(str(spec.name),8,r.size.x-32,2).split("\n")
	for i in lines.size(): m._text(lines[i],r.position+Vector2(30,49+i*9),8,ink.lerp(Color.WHITE,.45) if not dead else Color("8c837c"),false,r.size.x-32)

func draw(m,h: float) -> void:
	if opened=="": return
	if opened=="explore" and explore_tab==0 and not data.battle.is_empty() and not data.active():
		draw_expedition_result(m,h);return
	var titles:={"explore":"탐험 관문","training":"병사 강화","merge_confirm":"병사 합성","management":"병사 관리"}
	var r:Rect2=m.desk.panel_for(m,h,place(),titles.get(opened,"연성소"),tall_for(m,h))
	panel_bounds=r;rects={"close":m.desk.close_rect}
	var y:float=r.position.y+49;var bottom:float=r.end.y-9
	Art.draw_art(m,"card",Rect2(r.end.x-82,r.position.y+13,46,23));m._text("연성소" if opened=="explore" else "탐험",Vector2(r.end.x-59,r.position.y+28),10,Color("6b4a2a"),true,44);rects["go_alchemy" if opened=="explore" else "go_explore"]=Rect2(r.end.x-82,r.position.y+13,46,23)
	m.desk.at_tab(m,opened+str(explore_tab if opened=="explore" else tab),explore_tab if opened=="explore" else tab)
	if effect_kind!="": draw_upgrade_effect(m,y,bottom)
	elif not data.pending.is_empty(): draw_pending(m,y,bottom)
	elif opened=="management": draw_alchemy(m,y,bottom);management.detail(m);management.lift(m)      # 창 뒤에는 보던 목록이 비친다
	elif bulk_confirm and opened=="alchemy" and tab==2: draw_alchemy(m,y,bottom);management.bulk_modal(m);management.lift(m)
	elif opened=="merge_confirm": draw_confirmation(m,y,bottom)
	elif opened=="explore": draw_explore(m,y,bottom)
	elif opened=="training": draw_training(m,y,bottom)
	else: draw_alchemy(m,y,bottom)
	m.desk.finish(m)
	draw_start_notice(m,h)

## 판의 높이: 위에 무대가 보이게 남기고, 작은 화면에서는 내용을 먼저 챙긴다
func tall_for(m,h: float) -> float:
	var room:float=h-m.top_y-81.0
	return maxf(room-92.0,minf(room-24.0,466.0 if opened=="explore" else 430.0))

func start_notice_rect(h: float) -> Rect2:
	return Rect2(16,roundf((h-74)/2.0),238,74)

func draw_start_notice(m,h: float) -> void:
	if opened!="explore" or notice=="" or m.ui_clock>=start_notice_until:return
	var r:=start_notice_rect(h)
	# Text is painted after surfaces: remove labels covered by the foreground notice.
	m.text_items=m.text_items.filter(func(item):return item[1].y<r.position.y-4 or item[1].y>r.end.y+14)
	m._ui_rect(Rect2(r.position+Vector2(-2,1),r.size+Vector2(4,4)),Color(0,0,0,0.42))
	m._ui_style_box(m.sb_chip,r)
	m._text(notice_title,Vector2(135,r.position.y+19),10,Color("9b4329"),true,214)
	var lines:PackedStringArray=m._ui_wrap(notice,11,214,2).split("\n")
	for i in lines.size():m._text(lines[i],Vector2(135,r.position.y+40+i*16),11,Color("513b29"),true,214)


func draw_explore(m,y: float,bottom: float) -> void:
	for i in 2:
		button(m,"explore_tab:%d"%i,Rect2(17+i*119,y,117,24),["탐사 노선","병사 배치"][i])
	y+=31
	if explore_tab==1:
		draw_formation(m,y,bottom);return
	if not data.battle.is_empty():
		var b: Dictionary=data.battle

		m._text("%s · %s"%[stage_name(int(b.round)),ROOMS[int(b.round)-1]],Vector2(135,y+12),11,Color("382619"),true,230)
		var tall: float=clampf(bottom-y-201,63,205)
		enemy_plate(m,Rect2(17,y+20,236,24))
		stage.draw(m,data,Rect2(17,y+45,236,tall))
		y+=tall+50
		for i in b.fighters.size(): fighter_card(m,b.fighters[i],Rect2(17+(2-i)*79.5,y,77,67))
		m._text("%d번째 적 / 3 · 클리어하면 %s 비늘"%[mini(3,int(b.index)+1),short_num(clear_gold(b))],Vector2(135,y+82),10,Color("382619"),true,230)
		if data.active():
			button(m,"minimize",Rect2(22,bottom-54,226,29),"마을에서 진행 보기")
			m._text("낚시 중에도 진행 · 앱을 닫으면 일시정지",Vector2(135,bottom-13),8,Color("6c553b"),true,230)
		else:
			m._text("탐험 성공!" if b.status=="win" else "병사들이 돌아왔어요",Vector2(135,y+230),12,Color("82502a"),true,230)
			button(m,"claim",Rect2(22,bottom-65,226,29),"보상 받고 편성으로")
		return
	RouteUI.draw(self,m,y,bottom)

func draw_roster(m,y: float,bottom: float) -> void:
	# A separate selection sheet keeps the approved three-slot layout uncluttered.
	m.text_items=m.text_items.filter(func(it): return it[1].y<y)
	panel(m,Rect2(11,y,248,bottom-y-4));rects={}
	m._text("%s 병사 선택"%["앞","중간","뒤"][choosing_slot],Vector2(118,y+19),12,Color("382619"),true,188)
	button(m,"roster_close",Rect2(102,y+237,100,23),"닫기")
	var total: int=maxi(1,ceili(data.soldiers.size()/4.0));page=clampi(page,0,total-1)
	for i in 4:
		var n: int=page*4+i
		if n>=data.soldiers.size(): break
		var u: Dictionary=data.soldiers[n];var spec: Dictionary=data.catalog.soldiers[int(u.id)]
		var r: Rect2=Rect2(18,y+34+i*49,234,45)
		m._ui_style_box(m.sb_btn,r);sprite(m,int(u.id),Rect2(r.position+Vector2(2,1),Vector2(43,40)),0,1.0,look(u))
		m._text(spec.name+" · "+ROLES[spec.role],r.position+Vector2(49,14),9,Color("382619"),false,177)
		m._text(management.skill_name(u),r.position+Vector2(49,29),8,Color("6c553b"),false,177)
		m._text("★".repeat(int(u.star))+rarity_label(u)+(" · 편성 중" if int(u.uid) in data.team else ""),r.position+Vector2(49,40),7,Color("96703b"),false,177)
		rects["unit:%d"%int(u.uid)]=r
	button(m,"prev",Rect2(18,y+237,35,23),"‹");button(m,"next",Rect2(217,y+237,35,23),"›")
	m._text("%d / %d"%[page+1,total],Vector2(75,y+253),9,Color("6c553b"),true,45)
	button(m,"remove_slot",Rect2(36,bottom-42,198,27),"이 편성 칸 비우기")
	if data.soldiers.is_empty(): m._text("연성에서 병사를 먼저 만들어 주세요",Vector2(135,y+112),10,Color("6c553b"),true,223)

func draw_alchemy(m,y: float,bottom: float) -> void:
	for i in 3:
		var r: Rect2=Rect2(17+i*79,y,77,25)
		button(m,"tab:%d"%i,r,["어혼 연성","병사 합성","병사 관리"][i])
	y+=31
	if tab==0:
		preload("res://addons/expedition/alchemy_ui.gd").draw(self,m,y,bottom)
		return
	management.grid(m,y,bottom)

func draw_pending(m,y: float,bottom: float) -> void:
	var p: Dictionary=data.pending
	if p.kind=="craft":
		var u: Dictionary=data.unit(int(p.uid))
		if u.is_empty(): return
		draw_alchemy(m,y,bottom);management.result(m,u);management.lift(m)
	elif p.kind=="merge":
		var born:Dictionary={"uid":-1,"id":int(p.id),"star":int(p.star),"level":0,"awaken":0};var rows:float=bottom-3*47;var high:float=clampf(rows-24-y,100.0,210.0);var top:float=maxf(y,(y+rows-24-high)*0.5)
		management.portrait(m,Rect2(17,top,236,high),born,"brew",false);var tag:=Rect2(37,top+8,196,21);Quarters.plate(m,tag);m._text("%d성 %s"%[p.star,data.catalog.soldiers[int(p.id)].name],tag.get_center()+Vector2(0,5),12,Color("ffe9a8"),true,190)
		if int(p.star)==3:var grade:=Rect2(105,top+33,60,14);Quarters.plate(m,grade,[Color("7ab8ff"),Color("c08aff"),Color("ffcf3e")][int(p.get("rarity",0))]);m._text(["레어","유니크","전설"][int(p.get("rarity",0))],grade.get_center()+Vector2(0,4),9,Color("fff0d1"),true,56)
		m._text("물려줄 능력을 하나 골라요",Vector2(135,rows-7),10,Color("4a3a68"),true,230)
		for i in 3:
			var iv: Array=p.ivs[i];var c:=Rect2(17,rows+i*47,236,43);Art.draw_art(m,"card",c);rects["inherit:%d"%i]=c
			m._text(["첫째 재료","둘째 재료","새로 타고난 힘"][i],c.position+Vector2(10,14),9,Color("5a2c8a"),false,120)
			for k in 3:symbol(m,["hp","attack","defense"][k],Rect2(c.position+Vector2(10+k*75,20),Vector2(15,15)));m._text("%s +%d%%"%[["체력","공격","방어"][k],iv[k]],c.position+Vector2(28+k*75,32),9,Color("382619"),false,56)

func input_event(m,e: InputEvent) -> bool:
	if (e is InputEventMouseButton or e is InputEventMouseMotion) and e.device==-1:
		if (opened=="explore" and explore_tab==1 and data.pending.is_empty()) or Time.get_ticks_msec()<formation_native_until: return true
	if opened=="": formation_pointer=false;roster_pointer=false;return false
	if opened=="alchemy" and tab in [1,2] and data.pending.is_empty() and effect_kind=="": return roster_input(m,e)
	if opened=="explore" and explore_tab==1 and data.pending.is_empty(): return formation_input(m,e)
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		var pos: Vector2=e.position-Vector2(m.ox,0)
		if e.pressed:
			drag_start=pos;drag_pos=pos;drag_slot=-1
			for i in 3:
				if not data.active() and rects.get("slot:%d"%i,Rect2()).has_point(pos) and i<data.team.size(): drag_slot=i
		else:
			if drag_slot>=0 and drag_start.distance_to(pos)>8:
				for i in data.team.size():
					if rects.get("slot:%d"%i,Rect2()).has_point(pos):
						var uid=data.team[drag_slot];data.team[drag_slot]=data.team[i];data.team[i]=uid;m._save_game();break
			elif opened=="explore" and explore_tab==0 and data.battle.is_empty() and absf(pos.x-drag_start.x)>40 and absf(pos.x-drag_start.x)>2.0*absf(pos.y-drag_start.y):
				turn_page(m,-1 if pos.x>drag_start.x else 1)
			else: press(m,pos)
			drag_slot=-1
	elif e is InputEventMouseMotion: drag_pos=e.position-Vector2(m.ox,0)
	return true

## 장 상태: open / soon(준비 중) / clear(이전 장 미돌파) / license(낚시터 자격증 필요). 이미 그 장을 플레이한 저장은 그대로 연다.
func chapter_state(m,c: int) -> String:
	if (c+1)*10>data.READY_ROUNDS: return "soon"
	if c==0: return "open"
	for r in data.completed:
		if int(r)>c*10 and int(r)<=c*10+10: return "open"
	if data.unlocked<=c*10: return "clear"
	return "open" if m.progression.licensed(c) else "license"

func chapter_notice(state: String,c: int) -> String:
	return {"soon":"아직 준비 중인 장이에요","clear":"이전 장 10방을 먼저 돌파하세요","license":"%d번 낚시터 자격증이 필요해요"%(c+1)}.get(state,"")

## 열 수 없는 장을 보고 있으면 열린 마지막 장으로 되돌린다
func fit_chapter(m) -> void:
	while stage_view>0 and chapter_state(m,stage_view)!="open": stage_view-=1
	selected_round=clampi(selected_round,stage_view*10+1,mini(data.unlocked,stage_view*10+10))

func turn_page(m,step: int) -> void:
	var n: int=clampi(stage_view+step,0,data.CHAPTERS-1)
	if n==stage_view: return
	# 잠긴 장도 미리 볼 수 있다. 방은 자물쇠로 보이고 출발은 막힌다
	stage_view=n;m.play("ui")
	if chapter_state(m,n)=="open": selected_round=mini(data.unlocked,clampi(selected_round,n*10+1,n*10+10))

func press(m,pos: Vector2) -> void:
	if formation_uid>=0 and opened=="explore" and explore_tab==1:
		formation_ui.press(self,m,pos);return
	var key: String=""
	# Small lock controls take priority over their containing row.
	for k in rects:
		if (str(k).begins_with("lock:") or str(k).begins_with("upgrade:") or str(k).begins_with("clear_slot:")) and rects[k].has_point(pos): key=k;break
	if key=="":
		for k in rects:
			if rects[k].has_point(pos): key=k;break
	notice="";start_notice_until=0.0
	if key=="close": effect_kind="";opened="";choosing_slot=-1;return
	if effect_kind!="":
		if key in ["roster","go_alchemy","go_explore"]: effect_kind=""
		else: return
	if key.begins_with("manage_filter:"):role_filter=key.get_slice(":",1);roster_scroll=0;return
	if key=="manage_back":opened="alchemy";tab=2;return
	if key=="merge_filter":merge_only=not merge_only;roster_scroll=0;return
	if key.begins_with("unpick:"):selected.erase(int(key.get_slice(":",1)));return
	if key=="manage_lock":
		var u:Dictionary=data.unit(management.uid)
		if not u.is_empty():
			var previous:bool=u.locked;u.locked=not previous
			if not m._save_game():u.locked=previous;m.show_toast("저장하지 못했어요",Color("ffdc96"))
		return
	if key=="salvage_open":
		if data.can_salvage(management.uid):management.confirm=true
		else:m.show_toast("잠금·출전·탐험 중인 병사는 분해할 수 없어요",Color("ffdc96"))
		return
	if key=="bulk_open":
		if data.active():m.show_toast("탐험 중에는 분해할 수 없어요",Color("ffdc96"))
		else:bulk_mode=true;bulk_picks=[]
		return
	if key=="bulk_exit":bulk_mode=false;bulk_picks=[];return
	if key=="bulk_review":
		if not bulk_picks.is_empty():bulk_confirm=true
		return
	if key=="bulk_back":bulk_confirm=false;return
	if key=="bulk_confirm":
		var before:Dictionary=data.serialize().duplicate(true);var old_gold:int=m.gold
		var reward:Dictionary=data.salvage_many(bulk_picks)
		if reward.is_empty():bulk_confirm=false;bulk_picks=bulk_picks.filter(func(u):return data.can_salvage(int(u)));m.show_toast("분해할 수 없는 병사가 있어요",Color("ffdc96"));return
		m.gold+=int(reward.gold)
		if not m._save_game():
			data.restore(before);m.gold=old_gold;m.show_toast("저장하지 못했어요. 다시 시도해 주세요",Color("ffdc96"));return
		bulk_confirm=false;bulk_mode=false;bulk_picks=[];roster_scroll=0
		m.show_toast("%d마리 분해 · 어혼 %d개 · %d비늘 반환"%[reward.count,reward.count,reward.gold],Color("ffdc96"));return
	if key=="salvage_cancel":management.confirm=false;return
	if key=="salvage_confirm":
		var before:Dictionary=data.serialize().duplicate(true);var old_gold:int=m.gold
		var reward:Dictionary=data.salvage(management.uid)
		if reward.is_empty():management.confirm=false;return
		m.gold+=int(reward.gold)
		if not m._save_game():
			data.restore(before);m.gold=old_gold;m.show_toast("저장하지 못했어요. 다시 시도해 주세요",Color("ffdc96"));return
		management.confirm=false;management.uid=-1;opened="alchemy";tab=2;selected=[]
		m.show_toast(data.ELEMENTS[reward.element]+" 어혼 1개 · 250비늘 반환",Color("ffdc96"));return
	if key=="pending_again":data.pending={};opened="alchemy";tab=0;m._save_game();return
	if key=="roster": opened="alchemy";tab=2;page=0;roster_scroll=0;return
	if key=="go_alchemy": open(m,"alchemy");return
	if key=="go_explore": open(m,"explore");return
	if key.begins_with("explore_tab:"): explore_tab=int(key.split(":")[1]);page=0;choosing_slot=-1;return
	if key.begins_with("role_filter:"): role_filter=key.split(":")[1];page=0;formation_scroll=0;return
	if key.begins_with("clear_slot:"):
		if data.active(): m.show_toast("탐험 중에는 편성을 바꿀 수 없어요",Color("ffdc96"));return
		var i: int=int(key.split(":")[1])
		if i>=0 and i<data.team.size(): data.team.remove_at(i);choosing_slot=-1;m._save_game()
		return
	if key.begins_with("formation_unit:"):
		if data.active(): m.show_toast("탐험 중에는 편성을 바꿀 수 없어요",Color("ffdc96"));return
		formation_uid=int(key.split(":")[1]);formation_target=mini(data.team.size(),2);return

	if key.begins_with("upgrade:"): training_uid=int(key.split(":")[1]);opened="training";return
	if key=="roster_close": choosing_slot=-1;return
	if key=="remove_slot":
		if choosing_slot<data.team.size(): data.team.remove_at(choosing_slot)
		choosing_slot=-1;m._save_game();return
	if key=="prev": page=maxi(0,page-1);return
	if key=="next": page+=1;return
	if key=="minimize": opened="";m.start_trans("village") if m.scene!="village" else m.play("ui");return
	if key=="stage_prev" or key=="stage_next":
		turn_page(m,-1 if key=="stage_prev" else 1)
	elif key.begins_with("round:"):
		var n: int=int(key.split(":")[1])
		var cs: String=chapter_state(m,(n-1)/10)
		if cs!="open":
			notice=chapter_notice(cs,(n-1)/10);notice_title="아직 열리지 않았어요"
			start_notice_until=m.ui_clock+2.5
		elif n<=data.unlocked: selected_round=n
		else:
			notice="이전 라운드를 먼저 완료하세요";notice_title="아직 열리지 않았어요"
			start_notice_until=m.ui_clock+2.5
	elif key=="route_team": explore_tab=1;choosing_slot=-1
	elif key.begins_with("slot:"):
		var i: int=int(key.split(":")[1])
		choosing_slot=i;page=0
	elif key.begins_with("unit:"):
		var uid: int=int(key.split(":")[1])
		if choosing_slot>=0:
			var previous: int=data.team.find(uid)
			if choosing_slot<data.team.size():
				if previous>=0: data.team[previous]=data.team[choosing_slot]
				data.team[choosing_slot]=uid
			elif previous<0 and data.team.size()<3: data.team.append(uid)
			choosing_slot=-1
		elif uid in data.team: data.team.erase(uid)
		elif data.team.size()<3: data.team.append(uid)
	elif key=="start":
		var cs: String=chapter_state(m,(selected_round-1)/10)
		if cs!="open":
			notice=chapter_notice(cs,(selected_round-1)/10);notice_title="탐험을 시작할 수 없어요";start_notice_until=m.ui_clock+3.0;return
		if data.start(selected_round,Time.get_unix_time_from_system()):
			m.quest_panel.quests.runs+=1
			opened="";m.start_trans("village") if m.scene!="village" else m.play("ui")
		else:
			notice="병사 3마리를 편성하고 회복을 기다리세요";notice_title="탐험을 시작할 수 없어요"
			start_notice_until=m.ui_clock+3.0
	elif key=="claim":
		var old: Dictionary=data.serialize().duplicate(true);var old_gold: int=m.gold;var old_pearl: int=m.pearl
		var reward: Dictionary=data.claim()
		if not reward.is_empty():
			m.gold+=int(reward.gold);m.pearl+=int(reward.pearls);notice=""
			if not m._save_game():
				data.restore(old);m.gold=old_gold;m.pearl=old_pearl;notice="저장하지 못했어요. 보상을 다시 받아 주세요."
			else:
				explore_tab=1;choosing_slot=-1;formation_scroll=0
				if old.battle.status!="win" and int(reward.gold)==0: notice="병사 배치를 바꿔 다시 도전해 보세요"
			if notice!="": m.show_toast(notice,Color("ffdc96"))
		return
	elif key.begins_with("tab:"): tab=int(key.split(":")[1]);notice="";m.toast_t=0.0;page=0;roster_scroll=0;roster_pointer=false;selected=[];bulk_mode=false;bulk_picks=[];bulk_confirm=false
	elif key.begins_with("element:"): pair[pair_slot]=int(key.split(":")[1]);pair_slot=1-pair_slot
	elif key.begins_with("pair:"): pair_slot=int(key.split(":")[1])
	elif key=="craft":
		var before: Dictionary=data.serialize().duplicate(true)
		if not data.craft(int(pair[0]),int(pair[1])): notice="어혼이 부족하거나 보관함이 가득해요"
		elif not m._save_game():
			data.restore(before);notice="저장하지 못했어요. 다시 시도해 주세요."
		else:
			effect_kind="alchemy";effect_time=0;effect_uid=int(data.pending.uid);effect_pair=pair.duplicate()
		if notice!="": m.show_toast(notice,Color("ffdc96"))
		return
	elif key.begins_with("select:") and tab==2 and bulk_mode:
		var uid:int=int(key.split(":")[1])
		if uid in bulk_picks:bulk_picks.erase(uid)
		elif data.can_salvage(uid):bulk_picks.append(uid)
		else:m.show_toast("출전·잠금 병사는 분해할 수 없어요",Color("ffdc96"))
		return
	elif key.begins_with("select:") and tab==2:
		management.uid=int(key.split(":")[1]);management.confirm=false;opened="management"
	elif key=="train":
		var before: Dictionary=data.serialize().duplicate(true);var old_gold: int=m.gold
		var cost: Dictionary=data.train(training_uid,m.gold)
		if cost.is_empty(): notice=train_lack(m)
		else:
			m.gold-=int(cost.gold)
			if not m._save_game():
				data.restore(before);m.gold=old_gold;notice="저장하지 못했어요. 다시 시도해 주세요."
			else:
				effect_kind="soldier";effect_time=0;effect_uid=training_uid
		if notice!="": m.show_toast(notice,Color("ffdc96"))
		return
	elif key=="awaken":
		var before: Dictionary=data.serialize().duplicate(true);var old_gold: int=m.gold;var old_pearl: int=m.pearl;var old_owner: int=m.owner_souls
		var cost: Dictionary=data.awaken(training_uid,m.gold,m.pearl,m.owner_souls)
		if cost.is_empty():
			var c: Dictionary=data.awaken_cost(training_uid)
			notice="탐험 중에는 각성할 수 없어요" if data.active() else (("진주 %d개 · 비늘 %d개%s가 필요해요"%[int(c.pearls),int(c.gold),(" · 주인의 혼 %d개"%int(c.owner) if int(c.owner)>0 else "")]) if not c.is_empty() else "더 이상 각성할 수 없어요")
		else:
			m.gold-=int(cost.gold);m.pearl-=int(cost.pearls);m.owner_souls-=int(cost.owner)
			if not m._save_game():
				data.restore(before);m.gold=old_gold;m.pearl=old_pearl;m.owner_souls=old_owner;notice="저장하지 못했어요. 다시 시도해 주세요."
			else:
				effect_kind="soldier";effect_time=0;effect_uid=training_uid
		if notice!="": m.show_toast(notice,Color("ffdc96"))
		return
	elif key=="training_back": opened="alchemy";tab=2
	elif key.begins_with("select:") and tab==1:
		var uid: int=int(key.split(":")[1])
		if uid in selected: selected.erase(uid)
		elif int(data.unit(uid).get("level",0))!=3: notice="+3까지 강화한 병사만 합성할 수 있어요"
		elif bool(data.unit(uid).locked): notice="잠금을 먼저 풀어 주세요"
		elif selected.size()<2: selected.append(uid)
	elif key.begins_with("lock:"):
		var u: Dictionary=data.unit(int(key.split(":")[1]));u.locked=not u.locked
	elif key=="merge_review" and selected.size()==2:
		var q: Dictionary=data.merge_cost(int(selected[0]),int(selected[1]))
		if not q.is_empty() and not data.active():
			opened="merge_confirm";notice="";return
	elif key=="merge_cancel": opened="alchemy"
	elif key=="merge_confirm":
		if selected.size()!=2:return
		var before:Dictionary=data.serialize().duplicate(true);var old_gold:int=m.gold
		var old_selected:Array=selected.duplicate();var rng_state:int=data.rng.state
		var q:Dictionary=data.begin_merge(int(selected[0]),int(selected[1]),m.gold)
		if q.is_empty():notice="어혼·비늘 부족 또는 잠금 병사예요"
		else:
			m.gold-=int(q.gold)
			if not m._save_game():
				data.restore(before);data.rng.state=rng_state;m.gold=old_gold;selected=old_selected;notice="저장하지 못했어요. 재료는 그대로예요."
			else:selected=[];opened="alchemy"
		if notice!="":m.show_toast(notice,Color("ffdc96"))
		return
	elif key.begins_with("inherit:"):
		var before:Dictionary=data.serialize().duplicate(true)
		if data.finish_merge(int(key.split(":")[1])) and not m._save_game():
			data.restore(before);m.show_toast("저장하지 못했어요. 계승을 다시 선택해 주세요",Color("ffdc96"))
		return
	elif key=="pending_done": data.pending={};opened="alchemy";tab=2;page=maxi(0,ceili(data.soldiers.size()/4.0)-1)
	if notice!="" and m.ui_clock>=start_notice_until: m.show_toast(notice,Color("ffdc96"))
	m._save_game()

func draw_confirmation(m,y: float,bottom: float) -> void:
	var q: Dictionary=data.merge_cost(int(selected[0]),int(selected[1]));var picks:Array=q.candidates;var cell:float=59.5
	var foot:float=bottom-76;var cards:float=foot-80;var stage_h:float=clampf(cards-(37.0 if int(q.star)==3 else 24.0)-y,84.0,190.0)
	management.altar(m,Rect2(17,y,236,stage_h),selected,q)
	m._text("이 중 하나가 같은 확률로 나와요",Vector2(135,y+stage_h+17),10,Color("4a3a68"),true,230)
	if int(q.star)==3:m._text("등급은 레어 75% · 유니크 20% · 전설 5%",Vector2(135,y+stage_h+30),9,Color("7a6a92"),true,230)
	for i in picks.size():
		var spec:Dictionary=data.catalog.soldiers[int(picks[i])];var r:=Rect2(135-picks.size()*cell*0.5+i*cell+1.5,cards,cell-3,72)
		Art.draw_art(m,"equipment",r);Quarters.stand(self,m,int(picks[i]),1,Vector2(r.get_center().x,r.end.y-15),42.0,false);m._ui_texture_rect(textures["role_"+str(spec.role)],Rect2(r.position+Vector2(3,3),Vector2(9,9)))
		var fi:int=m._font_idx(7);m.text_items.append(management.SoldierCard.FitText.item(m.fonts[fi],m.FONT_PX[fi],m.FONT_SC[fi],str(spec.name),r.get_center().x,r.end.y-5,r.size.x-5,Color("493421")))
	var affordable:bool=m.gold>=int(q.gold);var bill:Array=[]
	for i in 5:
		var need:int=int(q.souls[i]);if need<=0:continue
		affordable=affordable and int(data.souls[i])>=need;bill.append([textures[EFILES[i]],data.ELEMENTS[i]+" 어혼",need,int(data.souls[i])])
	if int(q.gold)>0:bill.append([m.icons["coin_s"],"비늘",int(q.gold),m.gold])
	draw_bill(m,Rect2(17,foot,236,34),bill)
	var reason:String="합성하기" if affordable else "재료가 부족해요"
	if data.active():affordable=false;reason="탐험 중에는 못 해요"
	elif data.unit(int(selected[0])).get("locked",false) or data.unit(int(selected[1])).get("locked",false):affordable=false;reason="잠금을 먼저 풀어 주세요"
	button(m,"merge_cancel",Rect2(17,bottom-34,66,34),"돌아가기")
	primary(m,"merge_confirm",Rect2(87,bottom-34,166,34),reason,affordable)

## 드는 재료 표: 그림, 필요한 만큼, 가진 만큼. 모자란 칸은 붉다
func draw_bill(m,r: Rect2,list: Array) -> void:
	var w:float=(r.size.x-(list.size()-1)*4.0)/list.size()
	for i in list.size():
		var c:=Rect2(r.position.x+i*(w+4),r.position.y,w,r.size.y);var short:bool=int(list[i][3])<int(list[i][2]);Art.draw_art(m,"equipment",c);if short:m._ui_rect(c.grow(-3),Color(0.86,0.24,0.18,0.16))
		var t:Texture2D=list[i][0];var z:float=minf(18.0/t.get_width(),18.0/t.get_height());var size:Vector2=t.get_size()*z;m._ui_texture_rect(t,Rect2((c.position+Vector2(14,c.size.y*0.5)-size*0.5).round(),size))
		m._text("%s %s"%[list[i][1],short_num(int(list[i][2]))],c.position+Vector2(27,14),9,Color("a8332a") if short else Color("382619"),false,w-29)
		m._text("%s 부족"%short_num(int(list[i][2])-int(list[i][3])) if short else "보유 "+short_num(int(list[i][3])),c.position+Vector2(27,26),8,Color("a8332a") if short else Color("7a6a52"),false,w-29)

func lock_icon(m,key: String,r: Rect2,locked: bool) -> void:
	var c: Vector2=r.position+Vector2(6,5)
	var ink: Color=Color("65451b") if locked else Color("545a5c")
	var fill: Color=Color("ffd65b") if locked else Color("a0aaad")
	var shift: float=0 if locked else 4
	m._ui_rect(Rect2(c+Vector2(2+shift,0),Vector2(9,10)),ink)
	m._ui_rect(Rect2(c+Vector2(4+shift,2),Vector2(5,8)),fill)
	m._ui_rect(Rect2(c+Vector2(5+shift,4),Vector2(3,7)),Color("eddbb6"))
	m._ui_rect(Rect2(c+Vector2(0,8),Vector2(14,11)),ink)
	m._ui_rect(Rect2(c+Vector2(1,9),Vector2(12,9)),fill)
	m._ui_rect(Rect2(c+Vector2(6,11),Vector2(2,4)),ink)
	rects[key]=r

# PixelLab role sprites are loaded once; the HP heart remains a separate stat glyph.
const SYMBOLS = {"hp":["011001100","111111110","111111110","111111110","011111100","001111000","000110000","000000000","000000000"]}
const ROLE_COLORS = {"attack":"b34b39","defense":"347bb0","support":"398253","hp":"c85359"}
func symbol(m,kind: String,box: Rect2) -> void:
	if ROLES.has(kind):
		m._ui_texture_rect(textures["role_"+kind],box)
		return
	var pattern: Array=SYMBOLS.hp
	var px: float=maxf(1,floorf(minf(box.size.x,box.size.y)/11))
	var start: Vector2=(box.get_center()-Vector2.ONE*9*px/2).round()
	for yy in 9:
		for xx in 9:
			if pattern[yy][xx]=="1":
				m._ui_rect(Rect2(start+Vector2(xx,yy)*px-Vector2.ONE*px,Vector2.ONE*3*px),Color("382619"))
	for yy in 9:
		for xx in 9:
			if pattern[yy][xx]=="1": m._ui_rect(Rect2(start+Vector2(xx,yy)*px,Vector2.ONE*px),Color(ROLE_COLORS[kind]))
## 강화가 안 될 때 무엇이 모자란지 알려 주는 문구(탐험 중 / 비늘 / 어혼)
func train_lack(m) -> String:
	if data.active(): return "탐험 중에는 강화할 수 없어요"
	var c: Dictionary=data.training_cost(training_uid)
	if c.is_empty(): return "더 이상 강화할 수 없어요"
	var parts: PackedStringArray=[]
	var soul_lack: int=int(c.souls)-int(data.souls[int(c.element)])
	if soul_lack>0: parts.append("%s 어혼 %d개"%[data.ELEMENTS[int(c.element)],soul_lack])
	var gold_lack: int=int(c.gold)-m.gold
	if gold_lack>0: parts.append("비늘 %d개"%gold_lack)
	return "%s가 부족해요"%" · ".join(parts) if not parts.is_empty() else "지금은 강화할 수 없어요"

func draw_training(m,y: float,bottom: float) -> void:
	var u: Dictionary=data.unit(training_uid)
	if u.is_empty(): return
	training_rows=[];role_badges=[]
	var st: Dictionary=data.stats(u);var cost: Dictionary=data.training_cost(training_uid)
	var acost: Dictionary=data.awaken_cost(training_uid) if cost.is_empty() else {};var done:bool=cost.is_empty() and acost.is_empty()
	var next: Dictionary=u.duplicate(true);next.level=mini(3,int(u.get("level",0))+1)
	if not acost.is_empty(): next.awaken=int(acost.next)
	var ns: Dictionary=data.stats(next)
	var foot:float=bottom-34;var bill_y:float=foot-42;var row_y:float=bill_y-3*31-3;var step_y:float=row_y-27
	management.portrait(m,Rect2(17,maxf(y,step_y-6-190),236,minf(step_y-6-y,190.0)),u,"brew",true)
	# 성장 단계: 지나온 자리는 금빛, 다음 자리는 숨 쉰다
	var names:Array=["+0","+1","+2","+3"]+(["각1","각2","초월"] if int(u.star)==3 else []);var here:int=int(u.get("level",0))+int(u.get("awaken",0));var gap:float=236.0/names.size()
	for i in names.size():
		var c:=Vector2(17+gap*(i+0.5),step_y+10);if i>0:m._ui_rect(Rect2(c.x-gap+15,c.y-2,gap-30,4),Color("2a1c3c"));m._ui_rect(Rect2(c.x-gap+15,c.y-1,gap-30,2),Color("ffc53a") if i<=here else Color("6a5a88"))
		var box:=Rect2(c-Vector2(14,9),Vector2(28,18));if i==here+1:m._ui_rect(box.grow(2),Color(1.0,0.84,0.36,0.35+0.35*sin(m.ui_clock*4.0)))
		Quarters.plate(m,box,Color("ffd23e") if i<=here else Color("8a78b0"),Color("7a4a10") if i==here else (Color("4a3010") if i<here else Color("2a1c3c")));m._text(names[i],box.get_center()+Vector2(0,3),8,Color("fff0c0") if i<=here else Color("c8bcf0"),true,28)
	var most:float=1.0;for key in ["hp","atk","def"]:most=maxf(most,float(ns[key]))
	for i in 3:
		var key: String=["hp","atk","def"][i];var r:=Rect2(17,row_y+i*31,236,28);var up:int=int(ns[key])-int(st[key]);Art.draw_art(m,"equipment",r);symbol(m,["hp","attack","defense"][i],Rect2(r.position+Vector2(7,5),Vector2(18,18)))
		m._text(["체력","공격","방어"][i],r.position+Vector2(31,13),9,Color("382619"),false,40)
		var text:String=str(st[key]) if done or up==0 else "%d → %d"%[st[key],ns[key]];m._text(text,Vector2(r.position.x+68,r.position.y+13),10,Color("382619"),false,110)
		if up>0:m._text("+%d"%up,Vector2(r.end.x-8-m._text_w("+%d"%up,11),r.position.y+14),11,Color("2f8a4a"),false,60)
		var bar:=Rect2(r.position.x+31,r.end.y-9,196,4);var full:float=float(st[key])/maxf(1.0,float(ns[key]));m._ui_rect(bar.grow(1),Color("2a1c14"));m._ui_rect(bar,Color("5a4a3a"));m._ui_rect(Rect2(bar.position,Vector2(bar.size.x*full,4)),[Color("d8503c"),Color("e0a030"),Color("4a90d8")][i]);if up>0:m._ui_rect(Rect2(bar.position.x+bar.size.x*full,bar.position.y,bar.size.x*(1.0-full),4),Color("7af0a0").lerp(Color("2f8a4a"),0.5+0.5*sin(m.ui_clock*4.0)))
		training_rows.append({"rect":r,"key":key,"current":st[key],"next":ns[key],"delta":up})
	button(m,"training_back",Rect2(17,foot,60,34),"목록")
	var go:=Rect2(81,foot,172,34)
	if not cost.is_empty():
		draw_bill(m,Rect2(17,bill_y,236,34),[[textures[EFILES[int(cost.element)]],data.ELEMENTS[int(cost.element)]+" 어혼",int(cost.souls),int(data.souls[int(cost.element)])],[m.icons["coin_s"],"비늘",int(cost.gold),m.gold]])
		primary(m,"train",go,"탐험 중에는 못 해요" if data.active() else "+%d 강화하기"%int(next.level),not data.active() and m.gold>=int(cost.gold) and int(data.souls[int(cost.element)])>=int(cost.souls))
	elif not acost.is_empty():
		var bill:Array=[[m.icons["pearl_s"],"진주",int(acost.pearls),m.pearl],[m.icons["coin_s"],"비늘",int(acost.gold),m.gold]];if int(acost.owner)>0:bill.append([textures[EFILES[4]],"주인의 혼",int(acost.owner),m.owner_souls])
		draw_bill(m,Rect2(17,bill_y,236,34),bill)
		primary(m,"awaken",go,"탐험 중에는 못 해요" if data.active() else ("초월 · 능력치 ×%s"%str(data.AWAKEN_MULT[3]) if int(acost.next)==3 else "각성 %d단계 · 능력치 ×%s"%[int(acost.next),str(data.AWAKEN_MULT[int(acost.next)])]),not data.active() and m.gold>=int(acost.gold) and m.pearl>=int(acost.pearls) and m.owner_souls>=int(acost.owner))
	else:
		m._text("이 병사는 끝까지 키웠어요" if int(u.star)==3 else "같은 별 +3 병사와 합성하면 별이 올라가요",Vector2(135,bill_y+21),10,Color("5a4a78"),true,232);button(m,"training_done",go,"강화 끝",false)

func draw_result_notice(_m) -> void:
	# Completion uses the same reserved strip as progress, never a second overlay.
	pass

func draw_formation(m,y:float,bottom:float)->void:
	formation_ui.draw(self,m,y,bottom)

func formation_begin(p: Vector2,id: int) -> void:
	formation_pointer=true;formation_pointer_id=id;formation_start=p;formation_last=p;formation_dragged=false
	formation_in_list=formation_uid<0 and formation_viewport.has_point(p);drag_slot=-1
	if formation_uid>=0:return
	for i in data.team.size():
		if rects.get("clear_slot:%d"%i,Rect2()).has_point(p): return
		if rects.get("slot:%d"%i,Rect2()).has_point(p): drag_slot=i
func formation_move(p: Vector2) -> void:
	if p.distance_to(formation_start)>5: formation_dragged=true
	if formation_dragged and formation_in_list: formation_scroll=clampf(formation_scroll+formation_last.y-p.y,0,formation_max_scroll)
	formation_last=p
func formation_release(m,p: Vector2) -> void:
	formation_pointer=false
	if formation_dragged:
		if not formation_in_list and drag_slot>=0 and not data.active():
			for i in data.team.size():
				if rects.get("slot:%d"%i,Rect2()).has_point(p):
					var uid=data.team[drag_slot];data.team[drag_slot]=data.team[i];data.team[i]=uid;m._save_game();break
	else: press(m,p)
	drag_slot=-1
func formation_input(m,e: InputEvent) -> bool:
	if e is InputEventScreenTouch:
		formation_native_until=Time.get_ticks_msec()+500
		var p: Vector2=e.position-Vector2(m.ox,0)
		if e.canceled: formation_pointer=false;drag_slot=-1;return true
		if e.pressed:
			if not formation_pointer: formation_begin(p,e.index)
		elif formation_pointer and formation_pointer_id==e.index: formation_release(m,p)
	elif e is InputEventScreenDrag:
		formation_native_until=Time.get_ticks_msec()+500
		if formation_pointer and formation_pointer_id==e.index: formation_move(e.position-Vector2(m.ox,0))
	elif e is InputEventMouseButton:
		var p: Vector2=e.position-Vector2(m.ox,0)
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and e.pressed and formation_viewport.has_point(p):
			formation_scroll=clampf(formation_scroll+(47 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -47),0,formation_max_scroll)
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed: formation_begin(p,-1)
			elif formation_pointer and formation_pointer_id==-1: formation_release(m,p)
	elif e is InputEventMouseMotion and formation_pointer and formation_pointer_id==-1: formation_move(e.position-Vector2(m.ox,0))
	return true

func roster_begin(p: Vector2,id: int) -> void:
	roster_pointer=true;roster_touch_id=id;roster_start=p;roster_last=p;roster_dragged=false;roster_in_list=roster_viewport.has_point(p)
func roster_move(p: Vector2) -> void:
	if p.distance_to(roster_start)>5: roster_dragged=true
	if roster_dragged and roster_in_list: roster_scroll=clampf(roster_scroll+roster_last.y-p.y,0,roster_max_scroll)
	roster_last=p
func roster_release(m,p: Vector2) -> void:
	roster_pointer=false
	if not roster_dragged: press(m,p)
func roster_input(m,e: InputEvent) -> bool:
	if e is InputEventMouseButton or e is InputEventMouseMotion:
		if e.device==-1 or Time.get_ticks_msec()<roster_native_until: return true
	if e is InputEventScreenTouch:
		roster_native_until=Time.get_ticks_msec()+500
		var p: Vector2=e.position-Vector2(m.ox,0)
		if e.canceled: roster_pointer=false;return true
		if e.pressed:
			if not roster_pointer: roster_begin(p,e.index)
		elif roster_pointer and roster_touch_id==e.index: roster_release(m,p)
	elif e is InputEventScreenDrag:
		roster_native_until=Time.get_ticks_msec()+500
		if roster_pointer and roster_touch_id==e.index: roster_move(e.position-Vector2(m.ox,0))
	elif e is InputEventMouseButton:
		var p: Vector2=e.position-Vector2(m.ox,0)
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and e.pressed and roster_viewport.has_point(p):
			roster_scroll=clampf(roster_scroll+(56 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -56),0,roster_max_scroll)
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed: roster_begin(p,-1)
			elif roster_pointer and roster_touch_id==-1: roster_release(m,p)
	elif e is InputEventMouseMotion and roster_pointer and roster_touch_id==-1: roster_move(e.position-Vector2(m.ox,0))
	return true

func health_bar(m,r: Rect2,hp: float,maximum: float,previous: float,color: Color) -> void:
	m._ui_rect(r,Color("33251e"))
	var inner: Rect2=r.grow(-1)
	m._ui_rect(inner,Color("563d34"))
	m._ui_rect(Rect2(inner.position,Vector2(inner.size.x*clampf(previous/maxf(1,maximum),0,1),inner.size.y)),Color("f5cd87"))
	m._ui_rect(Rect2(inner.position,Vector2(inner.size.x*clampf(hp/maxf(1,maximum),0,1),inner.size.y)),color)

func draw_upgrade_effect(m,y: float,bottom: float) -> void:
	var u: Dictionary=data.unit(effect_uid)
	if u.is_empty(): effect_kind="";return
	var brew:bool=effect_kind=="alchemy";var r:=Rect2(17,y,236,minf(bottom-y,400.0));Quarters.stage(m,"brew",r)
	var feet:=Vector2(135,r.end.y-r.size.y*0.30);var box:=Rect2(feet-Vector2(64,106),Vector2(128,128));var t:float=effect_time
	Quarters.circle(m,"gold" if t>0.7 else "brew",feet+Vector2(0,3),1.0,clampf(t*3.0,0.3,1.0),24.0 if t<1.4 else 9.0);Quarters.plinth(m,"brew",feet)
	var alpha: float=clampf((t-1.0)/0.4,0,1) if brew else 1.0;Quarters.glow(m,feet-Vector2(0,42),190.0,Color(1.0,0.85,0.5,0.55*clampf(t-0.5,0.0,1.0)))
	Quarters.stand(self,m,int(u.id),look(u),feet+Vector2(0,1),92.0,true,Color(1,1,1,alpha))
	if brew and t<0.77:
		var k: float=clampf(t/0.77,0,1);var ctr:Vector2=box.get_center()
		for i in 2:
			for j in 6:      # 어혼 둘이 꼬리를 끌며 한 점으로 감겨 든다
				var k2:float=maxf(0.0,k-j*0.04);var angle: float=PI*i+k2*k2*TAU*1.5;var at:Vector2=ctr+Vector2(cos(angle)*82.0,sin(angle)*46.0)*(1.0-k2*k2);if j>0:m._ui_rect(Rect2((at-Vector2.ONE*(4-j*0.5)).round(),Vector2.ONE*(8.0-j)),Color(ECOLORS[int(effect_pair[i])],0.5-j*0.08))
				else:Quarters.glow(m,at,58.0,Color(ECOLORS[int(effect_pair[i])],0.6));m._ui_texture_rect(textures[EFILES[int(effect_pair[i])]],Rect2((at-Vector2(18,18)).round(),Vector2(36,36)))
	elif brew: _alchemy_burst(m,box)
	else: m._ui_texture_rect_region(textures["fx_"+effect_kind],box,Rect2(mini(12,int(t/0.09))*128,0,128,128),Color(1,1,1,1-clampf((t-1.17)/0.35,0,1)))
	if t>0.75: Quarters.sparks(m,Rect2(r.position+Vector2(20,24),r.size-Vector2(40,60)),[Color("ffe08a"),Color("c8a8ff"),Color.WHITE],26)
	var label: String="어혼이 하나로 모이고 있어요" if brew else "병사의 힘이 깨어나요"
	if t>1.4: label="연성 완료!" if brew else ("강화 완료! +%d"%int(u.level) if int(u.get("awaken",0))==0 else ("초월 완료!" if int(u.awaken)==3 else "각성 %d단계 완료!"%int(u.awaken)))
	var tag:=Rect2(37,r.position.y+10,196,22);Quarters.plate(m,tag);m._text(label,tag.get_center()+Vector2(0,5),13,Color("ffe9a8"),true,190)
	if t>1.4: var name_tag:=Rect2(65,r.end.y-24,140,17);Quarters.plate(m,name_tag);m._text(data.catalog.soldiers[int(u.id)].name,name_tag.get_center()+Vector2(0,4),10,Color("fff0d1"),true,134)

func _disc(m,c: Vector2,r: float,col: Color) -> void:
	var rr: int=int(r)
	for dy in range(-rr,rr+1,2):
		var w: float=sqrt(maxf(0.0,r*r-dy*dy))
		m._ui_rect(Rect2((c+Vector2(-w,dy)).round(),Vector2(w*2,2)),col)

func _spark(m,p: Vector2,size: float,col: Color) -> void:
	var q: Vector2=p.round()
	m._ui_rect(Rect2(q-Vector2(size,.5),Vector2(size*2,1.5)),col)
	m._ui_rect(Rect2(q-Vector2(.5,size),Vector2(1.5,size*2)),col)
	m._ui_rect(Rect2(q-Vector2(1,1),Vector2(3,3)),Color(1,1,1,col.a))

# 연성 완료: 섬광 · 퍼지는 고리 · 별 고리 · 폭죽. 색은 실제로 고른 두 어혼 색.
func _alchemy_burst(m,box: Rect2) -> void:
	var c0: Color=ECOLORS[int(effect_pair[0])];var c1: Color=ECOLORS[int(effect_pair[1])];var mix: Color=c0.lerp(c1,.5)
	var ctr: Vector2=box.get_center()
	var t: float=effect_time-0.77
	if t<0:return
	# 어혼 그림이 겹쳐 커지며 터진다
	var t2: float=clampf(t/0.63,0,1)
	for k in 3:
		var grow: float=32+t2*(30+k*16);var fa: float=(1.0-t2)*(0.9-k*0.25)
		if fa<=0: continue
		for i in 2:
			m._ui_texture_rect(textures[EFILES[int(effect_pair[i])]],Rect2((ctr+Vector2((i*2-1)*(1.0-t2)*5,0)-Vector2(grow,grow)/2).round(),Vector2(grow,grow)),false,Color(1,1,1,fa*.8))
	# 섬광 원
	if t<1.0:
		var f: float=1.0-t
		_disc(m,ctr,16+t*70,Color(mix.r,mix.g,mix.b,f*.22))
		_disc(m,ctr,10+t*46,Color(mix.r,mix.g,mix.b,f*.32))
		_disc(m,ctr,6+t*20,Color(1,1,1,clampf(1.0-t/0.45,0,1)*.9))
	# 바닥을 따라 퍼지는 고리
	for j in 2:
		var k: float=t/0.8-j*0.35
		if k<=0 or k>=1: continue
		for i in 40:
			var a: float=i*TAU/40.0;m._ui_rect(Rect2((ctr+Vector2(cos(a)*(18+80*k),44+sin(a)*(7+26*k))).round(),Vector2(3,2)),Color((c0 if i%2==0 else c1).lightened(.3),1.0-k))
	# 별 고리
	if t>0.15 and t<1.9:
		for j in 8:
			var an: float=j*TAU/8.0-t*.8
			var tw: float=3.0+absf(sin(m.ui_clock*9+j))*3
			_spark(m,ctr+Vector2(cos(an),sin(an))*(44+t*10),tw,Color(1,.93,.62,clampf(1.0-(t-0.15)/1.75,0,1)))
	# 폭죽
	var bursts:Array=[[0.2,Vector2(-44,-40)],[0.45,Vector2(46,-34)],[0.7,Vector2(0,-56)],[0.95,Vector2(-38,22)],[1.15,Vector2(42,26)]]
	var pal:Array=[c0,c1,Color("ffffff"),Color("ffd35c")]
	for bi in bursts.size():
		var bt: float=t-float(bursts[bi][0])
		if bt<=0 or bt>1.0: continue
		var org: Vector2=ctr+bursts[bi][1]
		if bt<0.12: _disc(m,org,6+bt*60,Color(1,1,1,1.0-bt/0.12))
		for i in 16:
			var dir: Vector2=Vector2.from_angle(i*TAU/16.0+bi*.4)
			var sp: float=34+(i%3)*10
			var p: Vector2=org+dir*sp*bt+Vector2(0,46*bt*bt)
			var col: Color=pal[(i+bi)%4];col.a=clampf(1.0-bt,0,1)
			var sz: float=3.0 if bt<0.5 else 2.0
			m._ui_rect(Rect2(p.round(),Vector2(sz,sz)),col)
			var tail: Vector2=p-dir*5
			m._ui_rect(Rect2(tail.round(),Vector2(2,2)),Color(col.r,col.g,col.b,col.a*.5))
	# 올라가는 반짝임
	if t>0.4:
		for i in 14:
			var x: float=ctr.x-50+fmod(i*37.0,100.0)
			var up: float=fmod(t*40+i*13.0,70.0)
			_spark(m,Vector2(x,ctr.y+30-up),2.0,Color(1,.95,.7,clampf(1.0-up/70.0,0,1)*clampf(2.8-effect_time,0,1)))

# Role icon + damage only. No invented position/role labels.
## 큰 숫자는 만 단위로 줄여 보여준다
func short_num(n: int) -> String:
	if n<10000: return str(n)
	var t: float=n/10000.0
	return "%d만"%roundi(t) if t>=100.0 or absf(t-roundi(t))<.05 else "%.1f만"%t

func clear_gold(b: Dictionary) -> int:
	var r: int=int(b.round)
	if int(b.get("reward_revision",0))>=2: return data.FIRST_GOLD[r-1] if bool(b.first) else data.REPEAT_GOLD[r-1]
	return (26 if bool(b.first) else 2)*r

func result_copy() -> Dictionary:
	var b: Dictionary=data.battle
	var win: bool=b.status=="win"
	var round_no: int=int(b.round)
	var first: bool=bool(b.get("first",false))
	var cleared: int=clampi(int(b.get("cleared",b.get("index",0))),0,3)
	var reward: String="비늘 "+short_num(int(b.reward))      # 큰 보상도 한 줄에 들어가게 줄여 쓴다
	var pouches: int=int(b.get("pouch_reward",0))
	if int(b.get("pearl_reward",0))>0: reward+="    진주 %d"%int(b.pearl_reward)
	if pouches>0: reward+="    어혼 주머니 %d개"%pouches
	elif win and first and int(b.get("reward_revision",0))==0: reward+="    %s 어혼 1개"%data.ELEMENTS[(round_no-1)%5]
	return {
		"win":win,
		"heading":"탐험 성공" if win else "탐험 실패",
		"stage":"%s · %s"%[stage_name(round_no),ROOMS[round_no-1]],
		"message":("첫 돌파! 길이 열렸어요" if first and round_no<data.READY_ROUNDS else "모든 탐사 구역을 돌파했어요" if first else "무사히 탐험을 마쳤어요") if win else ("마지막 적에게 막혔어요" if cleared==2 else "탐험대가 돌아왔어요"),
		"record":reward if win else "처치한 적 %d / 3"%cleared,
		"note":("다음 탐사 구역 %s 개방"%stage_name(round_no+1) if first and round_no<data.READY_ROUNDS else "탐험대가 무사히 돌아왔어요") if win else ("획득 "+reward if int(b.reward)>0 else "병사를 강화하거나 편성을 바꿔 보세요")}

## 받은 것을 그림과 수로 한 줄에. 글로만 쓰면 줄이 넘어가 아래 글과 겹쳤다
func _reward_line(m,b: Dictionary,y: float) -> void:
	var list: Array=[[m.icons["coin_s"],short_num(int(b.reward))]]
	if int(b.get("pearl_reward",0))>0: list.append([m.icons["pearl_s"],str(int(b.pearl_reward))])
	if int(b.get("pouch_reward",0))>0: list.append([RouteUI.PouchIcon.icon(),"×%d"%int(b.pouch_reward)])
	var wide:=-14.0
	for q in list: wide+=17.0+m._text_w(q[1],12)+14.0
	var x:=roundf(135.0-wide*.5)
	for q in list:
		m._ui_texture_rect(q[0],Rect2(x,y-11,14,14));m._text(q[1],Vector2(x+17,y),12,Color("382619"));x+=17.0+m._text_w(q[1],12)+14.0
func draw_expedition_result(m,h: float) -> void:
	var c: Dictionary=result_copy();var b: Dictionary=data.battle
	var more: float=34.0 if second_kind(m,b)!="" else 0.0      # 광고 단추 한 줄만큼 창이 길어진다
	var y: float=maxf(m.top_y+76,(h-292-more)/2)
	rects={}
	m._ui_rect(Rect2(-m.ox,m.top_y+66,270+2*m.ox,h-m.top_y-66),Color(.04,.06,.07,.65))
	m.text_items=m.text_items.filter(func(it): return it[1].y<m.top_y+65)
	if m.desk.shop!="expo": m.desk.enter(m,"expo");m.desk.opened.erase("result")
	m.desk.used=true;m.desk.wear(m)      # 결과창도 관문의 옷을 입고 튀어나온다
	panel(m,Rect2(16,y,238,292+more))
	Art.draw_art(m,"header",Rect2(24,y+7,222,31));m._outline_text(c.heading,Vector2(135,y+28),Color("ffe9a8") if c.win else Color("ffc3a2"),Color("1a0e08"),1.2)
	m._text(c.stage,Vector2(135,y+53),10,Color("6c553b"),true,216)
	var hall:=Rect2(26,y+61,218,84);m._ui_rect(hall.grow(2),Color("1a0f0a"));m._ui_rect(hall.grow(1),Color("c79a4a") if c.win else Color("7a5a4a"));room(m,hall,int(b.round)-1);m._ui_rect(hall,Color(0.04,0.03,0.08,0.18 if c.win else 0.55))
	for i in b.fighters.size():
		var foot:=Vector2(66+i*69,hall.end.y-15);if c.win:Quarters.glow(m,foot-Vector2(0,24),84.0,Color(1.0,0.84,0.45,0.42))
		Quarters.plinth(m,"expo",foot,0.78);Quarters.stand(self,m,int(b.fighters[i].id),fighter_star(b.fighters[i]),foot+Vector2(0,1-(absf(sin(m.ui_clock*5.0+i))*4.0 if c.win else 0.0)),48.0,false,Color.WHITE if c.win else Color(0.58,0.56,0.66))
	if c.win:Quarters.sparks(m,hall.grow(-8),[Color("ffe08a"),Color("fff6d8"),Color("8ff0dc")],22)
	m._text(c.message,Vector2(135,y+160),11,Color("8c6421") if c.win else Color("8c4935"),true,216)
	Art.draw_art(m,"card",Rect2(26,y+170,218,56))
	m._text("획득 보상" if c.win else "탐험 기록",Vector2(135,y+185),9,Color("725636"),true,196)
	if c.win and int(b.get("reward_revision",0))>=1: _reward_line(m,b,y+203)
	else: m._text(c.record,Vector2(135,y+203),11,Color("382619"),true,200)
	m._text(c.note,Vector2(135,y+218),8,Color("725636"),true,202)
	if more>0.0:
		if c.win:m.ads.offer(m,"exwin",Rect2(32,y+238,206,28),"보상 2배로 받기","탐험 보상 2배",double_reward.bind(m))
		else:m.ads.offer(m,"exlose",Rect2(32,y+238,206,28),"힘 10% 올려 다시 도전","병사 힘 10% 올려 다시 도전",stronger.bind(m))
		y+=more
	primary(m,"claim",Rect2(30,y+239,210,30),"보상 받기" if c.win else "병사 배치")
	m._text("보상 수령 후 편성으로" if c.win else "병사는 사라지지 않아요",Vector2(135,y+282),8,Color("796044"),true,210)
	m.desk.bare(m,"result")

## 결과 카드에 놓을 광고: 깬 방을 다시 돌아 이겼으면 보상 2배, 졌으면 힘을 올려 다시 도전
func second_kind(m,b: Dictionary) -> String:
	if not m.ads.playing.is_empty(): return ""
	if b.get("status","")=="win": return "exwin" if not bool(b.get("first",false)) and not bool(b.get("doubled",false)) and int(b.reward)>0 and m.ads.can(m,"exwin") else ""
	return "exlose" if m.ads.can(m,"exlose") and data.team.size()==3 and not data.team.any(func(uid): return data.unit(int(uid)).is_empty()) else ""
func double_reward(m):
	var b: Dictionary=data.battle;var was:=[int(b.reward),int(b.get("pearl_reward",0))];b.reward=was[0]*2;b.pearl_reward=was[1]*2;b.doubled=true
	return func(): b.reward=was[0];b.pearl_reward=was[1];b.erase("doubled")
func stronger(m):
	var old: Dictionary=data.serialize().duplicate(true);var round_no: int=int(data.battle.round);var runs: int=m.quest_panel.quests.runs;data.claim();data.recovery_until=0.0;data.rest_until=0.0
	var undo:=func(): data.restore(old);m.quest_panel.quests.runs=runs
	if not data.start(round_no,Time.get_unix_time_from_system()): undo.call();return false
	for f in data.battle.fighters:
		for key in ["hp","max_hp","atk"]: f[key]=roundi(int(f[key])*1.1)
	m.quest_panel.quests.runs+=1;opened="";return undo
func skip_rest(_m):
	var was:=[data.recovery_until,data.rest_until];data.recovery_until=0.0;data.rest_until=0.0;return func(): data.recovery_until=was[0];data.rest_until=was[1]

func fishing_strip_visible(m) -> bool:
	return m.scene=="fish" and not data.battle.is_empty() and (data.active() or result_notice>0) and opened=="" and not m.title_open and not m.menu_open and not m.market_open and not m.settings_open and not m.personal_dex.opened and not m.guide.opened and not m.mailbox.opened and m.trans.is_empty()

func fishing_strip_rect(m) -> Rect2:
	return Rect2(8,m.top_y+(123 if m.owner_ui.visible(m) else 70),254,24)

func draw_fishing_strip(m) -> void:
	if not fishing_strip_visible(m): return
	var r: Rect2=fishing_strip_rect(m)
	m._ui_style_box(m.hud_reference_style,r)
	if not data.active():
		m._text("탐험 성공 · 마을에서 결과 확인" if data.battle.status=="win" else "탐험 실패 · 마을에서 결과 확인",r.get_center()+Vector2(0,3),8,Color("ffe3a0"),true,r.size.x-18)
		return
	var progress: float=clampf(float(data.battle.get("progress",0)),0,100)
	m._text("탐험 "+stage_name(int(data.battle.round)),r.position+Vector2(9,15),9,Color("ffe3a0"),false,65)
	m._ui_rect(Rect2(r.position+Vector2(79,10),Vector2(127,4)),Color("493a2b"))
	m._ui_rect(Rect2(r.position+Vector2(79,10),Vector2(floorf(127*progress/100),4)),Color("30baa8"))
	m._text("%d%%"%int(progress),r.position+Vector2(233,15),9,Color("85e3d5"),true,36)
