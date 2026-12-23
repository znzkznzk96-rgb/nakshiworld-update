extends RefCounted
var skill_feedback = preload("res://addons/expedition/skill_feedback.gd").new()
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
var flow_layout := {}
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
"녹슨 옥상 문","빨래 없는 빨랫줄","안테나 숲","물탱크 그림자","붉은 하늘 난간","번개 치는 철골","낡은 헬기장","끊어진 비상 계단","하늘이 낮은 가장자리","옥상의 끝"]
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
	textures["bfx_spark"]=load("res://art/rhythm/fx/hit-spark.png");textures["bfx_crit"]=load("res://art/rhythm/fx/crit-hit.png");textures["bfx_splash"]=load("res://art/expedition/fx/splash.png")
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
	textures.bolt=load("res://art/expedition/bolt.png")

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
	if data.update(dt,Time.get_unix_time_from_system()): m._save_game()
	if was_active and not data.active(): result_notice=6.0
	result_notice=maxf(0,result_notice-dt)
	if not data.battle.is_empty() and not data.active() and not bool(data.battle.get("result_seen",false)):
		if m.scene=="village" and m.V.shop=="" and opened=="" and not m.menu_open and not m.mailbox.opened and not m.quest_panel.opened and not m.guide.opened and not m.personal_dex.opened and not m.settings_open and not m.market_open and m.trans.is_empty():
			open(m,"explore");data.battle.result_seen=true;m._save_game()

func panel(m,r: Rect2) -> void:
	m._ui_style_box(m.hud_reference_style,r)
	m._ui_rect(r.grow(-5),Color("f6e6c1"))

func card(m,r:Rect2) -> void:
	m._ui_style_box(m.sb_chip,r)
	m._ui_rect(r.grow(-4),Color("b4d3c8"))
	m._ui_rect(Rect2(r.position+Vector2(6,5),Vector2(r.size.x-12,2)),Color("d5e8d9"))
	m._ui_rect(Rect2(r.position+Vector2(6,r.size.y-7),Vector2(r.size.x-12,2)),Color("86b3a9"))

func button(m,key: String,r: Rect2,label: String,enabled: bool=true) -> void:
	if key=="close":
		var close:=Rect2(r.position,Vector2(22,23))
		preload("res://addons/reservoir/close_control.gd").draw(m,close);rects[key]=close.grow(3);return
	m._ui_style_box(m.sb_btn,r)
	var selected:bool=(key.begins_with("manage_filter:") or key.begins_with("role_filter:")) and key.get_slice(":",1)==role_filter
	selected=selected or (key.begins_with("tab:") and int(key.get_slice(":",1))==tab) or (key.begins_with("explore_tab:") and int(key.get_slice(":",1))==explore_tab)
	m._ui_rect(r.grow(-4),Color("397d78") if selected else (Color("17565d") if enabled else Color("64736e")))
	m._ui_rect(Rect2(r.position+Vector2(6,5),Vector2(r.size.x-12,2)),Color("82c7b9") if enabled else Color("89968d"))
	m._text(label,r.get_center()+Vector2(0,3),9,Color("fff4d6") if enabled else Color("e0dfcc"),true,r.size.x-8)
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

func battle_sprite(m,id:int,box:Rect2,frame:int,alpha:float,star:int,clip:Rect2=Rect2()) -> void:
	var g:Dictionary=battle_sprite_geometry(id,box,frame,star)
	var target:Rect2=g.rect;var source:Rect2=g.region
	if clip.has_area():
		var visible:Rect2=target.intersection(clip)
		if not visible.has_area():return
		var ratio:Vector2=source.size/target.size
		source=Rect2(source.position+(visible.position-target.position)*ratio,visible.size*ratio);target=visible
	m._ui_texture_rect_region(textures[g.texture],target,source,Color(1,1,1,alpha))

func battle_lane(r:Rect2,index:int,star:int)->Dictionary:
	var center:float=r.position.x+24+(2-index)*44
	var major:float=minf(42,r.size.y-23)/1.5*[1.0,1.25,1.5][clampi(star,1,3)-1]
	return {"center":center,"major":major,"hp":Rect2(center-12,r.end.y-7,24,4),"skill":Rect2(center+9,r.position.y+4,10,10)}

func atlas(texture: Texture2D,region: Rect2) -> AtlasTexture:
	var a=AtlasTexture.new();a.atlas=texture;a.region=region;return a

func primary(m,key: String,r: Rect2,label: String,enabled: bool=true) -> void:
	m._ui_style_box(m.sb_btn,r)
	m._ui_rect(r.grow(-4),Color("07515c") if enabled else Color("4c6261"))
	m._ui_rect(Rect2(r.position+Vector2(6,5),Vector2(r.size.x-12,2)),Color("16a4ab"))
	m._ui_rect(Rect2(r.position+Vector2(6,r.size.y-8),Vector2(r.size.x-12,3)),Color("07323b"))
	m._text(label,r.get_center()+Vector2(0,4),11,Color("fff0d1"),true,r.size.x-16,true)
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
	if not b.is_empty(): battle_art(m,Rect2(r.position+Vector2(4,20),Vector2(r.size.x-8,r.size.y-24)))
	else: m._text("어혼을 모아 병사 3마리를 보내세요",r.position+Vector2(127,49),9,Color("fff0d1"),true,230,true)
	rects.strip=r

func rarity_label(u: Dictionary) -> String:
	return " · "+["레어","유니크","전설"][clampi(int(u.get("rarity",0)),0,2)] if int(u.star)==3 else ""

func enemy_pose(b: Dictionary) -> Vector2i:
	var phase: String=str(b.get("phase","approach"));var t: float=float(b.get("clock",0))
	var boss: bool=str(b.enemy.id).ends_with("R")
	var fx: Dictionary=b.get("fx",{});var age: float=float(fx.get("age",99))
	if phase=="death":
		var d: float=float(b.phase_time)
		return Vector2i(mini(5,int(d/.2)),3) if boss else Vector2i(5 if d<.4 else 6,0)
	if phase=="fight":
		if bool(fx.get("enemy_hit",false)) and age<.36:
			return Vector2i(mini(5,int(age/.06)),2) if boss else Vector2i(4,0)
		if boss:
			return Vector2i(mini(5,int(t/1.1*6)),1) if t<1.1 else Vector2i(int((t-1.1)/.065)%6,0)
		return Vector2i(1 if t<.5 else (2 if t<.8 else (3 if t<1.25 else 0)),0)
	return Vector2i(int(float(b.get("phase_time",0))/.12)%6,0) if boss else Vector2i.ZERO

func fighter_effect(f: Dictionary,fx: Dictionary) -> Dictionary:
	var age: float=float(fx.get("age",99));var uid: int=int(f.get("uid",-2))
	var dying: bool=int(f.hp)<=0
	var alpha: float=1.0
	if dying:
		alpha=1.0-smoothstep(.08,.85,age) if uid==int(fx.get("death_uid",-1)) else 0.0
	var hit: bool=uid==int(fx.get("hit_uid",-1)) and age>=.38 and age<.68 and not dying
	return {"alpha":alpha,"x":-sin((age-.38)/.3*PI)*4 if hit else 0.0,"y":minf(1,age/.85)*7 if dying else 0.0,"hit":hit}

# big: 탐험 창의 큰 전투 화면(병사 1.3배, 적 1.7배). 마을·낚시터 위쪽 띠는 예전 크기 그대로 쓴다
func battle_art(m,r: Rect2,big: bool=false) -> void:
	var grow: float=1.7 if big else 1.0
	var b: Dictionary=data.battle
	var phase: String=str(b.get("phase","approach"));var t: float=float(b.get("clock",0))
	var fx: Dictionary=b.get("fx",{});var age: float=float(fx.get("age",99))
	var ground: float=r.end.y-(13 if big else 9)   # 체력 막대를 발밑(아래 7px)에 두기 위해 땅을 조금 올린다
	var room_h: float=r.size.y-7
	var front_uid: int=-1;var hit_at: Vector2=Vector2.ZERO
	for fighter in b.fighters:
		if int(fighter.hp)>0: front_uid=int(fighter.uid);break
	for i in b.fighters.size():
		var f: Dictionary=b.fighters[i];var effect: Dictionary=fighter_effect(f,fx)
		if float(effect.alpha)<=0: continue
		var u: Dictionary=data.catalog.soldiers[int(f.id)]
		var star: int=fighter_star(f)
		var count: int=frame_count(int(f.id),star)
		var frame: int=0
		if phase=="fight" and int(f.hp)>0: frame=mini(count-1,int(t/1.5*count))
		for event in fx.get("support",[]):
			if int(event.source)==int(f.get("uid",-1)) and age<.6: frame=mini(count-1,int(age/.6*count))
		var lane:Dictionary=battle_lane(r,i,star)
		var center:float=float(lane.center)+float(effect.x)
		var x:float=center-20
		if phase=="fight": x+=sin(clampf(t/1.1,0,1)*PI)*(27 if int(f.uid)==front_uid else 3)
		if phase=="approach": x-=8*(1-minf(1,float(b.phase_time)/4.0))
		var fh:float=lane.major*(1.3 if big else 1.0)
		if phase=="approach": effect.y+=sin(float(b.phase_time)*12+i)*1.5
		if int(fx.get("hit_uid",-1))==int(f.uid): hit_at=Vector2(x+20,ground-fh/2)
		battle_sprite(m,int(f.id),Rect2(x+20-fh/2,ground-fh+float(effect.y),fh,fh),frame,float(effect.alpha),star,r)
		if int(fx.get("hit_uid",-1))==int(f.uid) and age>=.38 and age<1.08:
			floating_value(m,Vector2(x+20,ground-fh+10),"-%d"%int(fx.get("incoming",0)),Color("ff706b"),age-.38)
			if int(fx.get("blocked",0))>0: floating_value(m,Vector2(x+20,ground-fh+21),"◇%d"%int(fx.blocked),Color("96dcfa"),age-.38)
		if int(f.shield)>0 and int(f.hp)>0: m._ui_arc(Vector2(x+25,ground-16),17,-1.5,1.5,9,Color("96dcfa"),1)
		for event in fx.get("support",[]):
			if int(event.target)!=int(f.get("uid",-1)) or age>=.75 or int(f.hp)<=0 or int(event.amount)<=0: continue
			floating_value(m,Vector2(x+20,ground-19),("보호 +%d" if event.kind=="ward" else "회복 +%d")%int(event.amount),Color("79f1b4") if event.kind!="ward" else Color("96dcfa"),age)
			var color: Color=Color("53e6bc") if event.kind!="ward" else Color("96dcfa")
			color.a=1.0-smoothstep(.35,.75,age)
			var c: Vector2=Vector2(x+22,ground-23-age*7).round()
			if event.kind=="ward": m._ui_arc(c,7+age*5,0,TAU,12,color,1)
			else:
				m._ui_rect(Rect2(c-Vector2(1,4),Vector2(2,8)),color)
				m._ui_rect(Rect2(c-Vector2(4,1),Vector2(8,2)),color)
		if star!=2 and u.id=="eel" and phase=="fight" and int(f.hp)>0 and t>0.55 and t<1.5:
			var p: float=(t-.55)/.95
			m._ui_texture_rect(textures.bolt,Rect2(lerpf(x+30,r.position.x+165,p),ground-22,13,5))
	var key: String=str(b.enemy.id) if b.enemy.id is String else str(int(b.enemy.id))
	var is_boss: bool=key.ends_with("R");var n: int=int(enemy_tex(key).get_height()/4) if is_boss else 128;var base_key: String=key.substr(1) if "STUVW".contains(key.substr(0,1)) else key
	var pose: Vector2i=enemy_pose(b);var alpha: float=1.0
	if phase=="death": alpha=1.0-smoothstep(1.3,2.2,float(b.phase_time))
	var display: float=minf(room_h*.94,63*grow) if base_key=="10R" else minf(room_h*.77,49*grow) if is_boss else minf(room_h*.95,76*grow)
	var enemy_x: float=r.position.x+minf(r.size.x-display-(0 if big else 10),145)
	if phase=="approach": enemy_x+= (r.end.x+2-enemy_x)*(1-smoothstep(0,3.8,float(b.phase_time)))
	elif phase=="fight" and age<.38: enemy_x-=sin(age/.38*PI)*9
	if is_boss and phase=="fight" and age>=.38 and age<.7: enemy_x+=sin(age*110)*1.6
	var source: Rect2=Rect2(pose.x*n if is_boss else 0,pose.y*n,n,n)
	var target: Rect2=Rect2(enemy_x,ground-display,display,display)
	var visible: Rect2=target.intersection(r)
	if visible.has_area():
		var clipped: Rect2=Rect2(source.position+(visible.position-target.position)/display*n,visible.size/display*n)
		m._ui_texture_rect_region(enemy_tex(key) if is_boss else enemy_tex(key)[pose.x],visible,clipped,Color(1,1,1,alpha))
	if is_boss and phase=="fight": boss_effects(m,fx,age,Vector2(enemy_x+display/2,ground-display*.5),ground-4,hit_at,grow,r)
	if phase!="approach" and int(b.enemy.hp)>0 and not big:
		health_bar(m,Rect2(enemy_x+display/2-18,r.end.y-7,36,4),float(b.enemy.hp),float(b.enemy.max_hp),float(fx.get("enemy_hp_before",b.enemy.hp)) if age<.8 else float(b.enemy.hp),Color("df665a"))
	if fx.has("attacks") or not b.get("skill_popups",[]).is_empty():
		for item in skill_feedback.damage_layout(data,r,enemy_x+display/2):
			var event:Dictionary=item.event
			damage_value(m,item.at,int(event.amount),str(event.role),float(item.age),event if item.skill else {})
		if int(fx.get("poison_damage",0))>0:
			floating_value(m,Vector2(enemy_x+display/2-20,ground-2),"독 -%d"%int(fx.poison_damage),Color("ff706b"),age-.18)
	elif age<.7 and fx.has("outgoing"):
		# Existing in-progress saves may only have the old aggregate event.
		floating_value(m,Vector2(enemy_x+display/2,r.position.y+20),"-%d"%int(fx.outgoing),Color("ff706b"),age)
	# Fixed per-soldier lanes stay readable while sprites lunge or large effects play.
	for i in b.fighters.size():
		var f:Dictionary=b.fighters[i];var lane:Dictionary=battle_lane(r,i,fighter_star(f))
		var hp:float=float(f.hp)
		if age<.38 and int(fx.get("hit_uid",-1))==int(f.uid):hp=float(fx.get("front_hp_before",hp))
		health_bar(m,lane.hp,hp,float(f.max_hp),float(fx.get("front_hp_before",hp)) if age<.8 and int(fx.get("hit_uid",-1))==int(f.uid) else hp,Color("74cc6a"))
		skill_feedback.draw_caster(m,data,f,lane.skill.get_center(),10,skill_feedback.cue(data,f))



# 보스 전용 연출: 공격 때 발밑 물보라 + 맞은 병사에게 치명 타격, 병사가 때릴 때 보스에게 타격 불꽃 (pixelfx, MIT)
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
	var hp: float=maxf(0,float(b.enemy.hp));var fx: Dictionary=b.get("fx",{})
	var num: String="%s / %s"%[short_num(int(hp)),short_num(int(b.enemy.max_hp))]
	m._text(num,Vector2(r.end.x-5-m._text_w(num,9),r.position.y+12),9,Color("fff0d1"))
	health_bar(m,Rect2(r.position.x+4,r.end.y-6,r.size.x-8,5),hp,float(b.enemy.max_hp),float(fx.get("enemy_hp_before",hp)) if float(fx.get("age",99))<.8 else hp,Color("e0473c") if boss else Color("df8a5a"))

func boss_entrance(m,r: Rect2,t: float) -> void:
	var a: float=smoothstep(1.2,1.6,t)*(1-smoothstep(3.3,3.8,t))
	if a<=0: return
	var c: Vector2=r.get_center()
	m._ui_rect(Rect2(r.position.x,c.y-15,r.size.x,30),Color(.09,.01,.03,.72*a))
	for side in [-15,14]: m._ui_rect(Rect2(r.position.x,c.y+side,r.size.x,1),Color(Color("ff5a48"),a))
	m._outline_text("보스 등장",Vector2(c.x,c.y+8),Color(Color("ff8a72"),a),Color(.12,.02,.04,a),1.35)

func fx_frame(m,key: String,center: Vector2,age: float,cols: int,fw: int,fh: int,frames: int,sc: float,clip: Rect2=Rect2()) -> void:
	var i: int=int(age*30.0)
	if age<0 or i>=frames: return
	var size: Vector2=Vector2(fw,fh)*sc
	var target: Rect2=Rect2(center-size*.5,size);var source: Rect2=Rect2(Vector2(i%cols,i/cols)*Vector2(fw,fh),Vector2(fw,fh))
	if clip.has_area():   # 전투 그림 밖으로 번지지 않게 자른다
		var seen: Rect2=target.intersection(clip)
		if not seen.has_area(): return
		source=Rect2(source.position+(seen.position-target.position)/sc,seen.size/sc);target=seen
	m._ui_texture_rect_region(textures[key],target,source,Color(1,1,1,1))

func boss_effects(m,fx: Dictionary,age: float,center: Vector2,feet: float,hit_at: Vector2,grow: float=1.0,clip: Rect2=Rect2()) -> void:
	if fx.has("hit_uid"):
		fx_frame(m,"bfx_splash",Vector2(center.x,feet-16*grow),age,7,176,100,76,.8*grow,clip)
		if hit_at!=Vector2.ZERO:
			fx_frame(m,"bfx_crit",hit_at,age-.38,5,216,136,28,.5*grow,clip)
			fx_frame(m,"bfx_spark",hit_at,age-.38,4,136,80,16,.55*grow,clip)
	elif fx.has("attacks") or fx.has("outgoing"):
		fx_frame(m,"bfx_spark",center,age,4,136,80,16,.7*grow,clip)

func TICK_LENGTH() -> float: return 1.5

func draw(m,h: float) -> void:
	if opened=="": return
	if opened=="explore" and explore_tab==0 and not data.battle.is_empty() and not data.active():
		draw_expedition_result(m,h);return
	# Hide underlying text as well as surfaces so world/shop labels cannot leak through.
	m.text_items=m.text_items.filter(func(it): return it[1].y<m.top_y+65)
	var y: float=m.top_y+69;var limit: float=h-m.bot_pad-44;var bottom: float=minf(limit,y+428)
	flow_layout={}
	if opened=="explore" and data.pending.is_empty() and (explore_tab==1 or data.battle.is_empty()): bottom=maxf(bottom,h-m.bot_pad-100)
	if opened in ["alchemy","training","merge_confirm"]:
		# 연성 계열 화면은 같은 크기로 두고, 아래 마을 버튼 줄 직전까지 내용을 키워 위쪽 쏠림을 없앤다
		var lay: Dictionary=craft_geometry(y+72,h-m.bot_pad-100)
		bottom=float(lay.craft_y)+46
		if opened=="alchemy" and tab==0 and data.pending.is_empty() and effect_kind=="": flow_layout=lay
	panel_bounds=Rect2(6,y,258,bottom-y)
	panel(m,panel_bounds);rects={}
	m._ui_style_box(m.hud_reference_style,Rect2(11,y+4,248,31))
	m._ui_texture_rect(textures.explore if opened=="explore" else textures.alchemy,Rect2(17,y+8,25,22))
	m._text("탐험" if opened=="explore" else "연성",Vector2(50,y+24),14,Color("fff0d1"),false,128)
	if opened=="explore": button(m,"go_alchemy",Rect2(185,y+9,44,20),"연성")
	else:
		button(m,"go_explore",Rect2(185,y+9,44,20),"탐험")
	button(m,"close",Rect2(233,y+8,22,23),"×")
	if effect_kind!="": draw_upgrade_effect(m,y+37,bottom);return
	if not data.pending.is_empty(): draw_pending(m,y+37,bottom);return
	if opened=="management": management.detail(m)
	elif bulk_confirm and opened=="alchemy" and tab==2: management.bulk_modal(m)
	elif opened=="merge_confirm": draw_confirmation(m,y+37,bottom)
	elif opened=="explore": draw_explore(m,y+37,bottom)
	elif opened=="training": draw_training(m,y+37,bottom)
	else: draw_alchemy(m,y+37,bottom)
	draw_start_notice(m,h)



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
		if explore_tab==i: management.select(m,Rect2(17+i*119,y,117,24))
	y+=31
	if explore_tab==1:
		draw_formation(m,y,bottom);return
	if not data.battle.is_empty():
		var b: Dictionary=data.battle

		m._text("%s · %s"%[stage_name(int(b.round)),ROOMS[int(b.round)-1]],Vector2(135,y+12),11,Color("382619"),true,230)
		var tall: float=clampf(bottom-65-(y+45)-108,63,150)   # 작은 화면에서는 아래 글이 들어갈 만큼만 키운다
		enemy_plate(m,Rect2(17,y+21,236,22))
		var r: Rect2=Rect2(17,y+45,236,tall);room(m,r,int(b.round)-1);battle_art(m,r,tall>=110)
		if b.phase=="approach" and str(b.enemy.id).ends_with("R"): boss_entrance(m,r,float(b.phase_time))
		y+=tall-63
		for i in b.fighters.size():
			var f: Dictionary=b.fighters[i]
			if data.TIER_SKILLS.enabled(data):
				management.skill(m,str(data.catalog.soldiers[int(f.id)].skill),Rect2(24,y+116+i*20,16,16),int(f.star))
				m._text("%s %d/%d"%[data.catalog.soldiers[int(f.id)].name,int(f.hp),int(f.max_hp)],Vector2(44,y+130+i*20),8,Color("382619"),false,156)
				var left:float=maxf(0,float(f.skill_ready)-float(b.skill_time))
				m._text("—" if int(f.hp)<=0 else ("준비" if left<=.01 else "%.1f초"%left),Vector2(226,y+130+i*20),8,Color("39715c"),true,42)
			else:
				m._text("%s  %d/%d"%[data.catalog.soldiers[int(f.id)].name,int(f.hp),int(f.max_hp)],Vector2(25,y+130+i*20),10,Color("382619"),false,220)
		m._text("자동 스킬 · 회복 30% / 보호막 35% 상한" if data.TIER_SKILLS.enabled(data) else ("지원 총량: 병사별 HP 35% · 적마다 회복" if int(b.get("utility_revision",0))>=1 else "기존 탐험 규칙 · 다음 출발부터 지원 개선"),Vector2(135,y+187),7,Color("6c553b"),true,220)
		m._text(("조우 %d/3 · 클리어하면 %s비늘"%[mini(3,int(b.index)+1),short_num(clear_gold(b))]) if int(b.get("reward_revision",0))>=1 else ("조우 %d/3 · 획득 %d비늘"%[mini(3,int(b.index)+1),int(b.reward)]),Vector2(135,y+203),10,Color("382619"),true,220)
		if data.active():
			button(m,"minimize",Rect2(22,bottom-65,226,29),"마을에서 진행 보기")
			m._text("낚시 중에도 진행 · 앱을 닫으면 일시정지",Vector2(135,bottom-24),8,Color("6c553b"),true,230)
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

func soul_row(m,y: float) -> void:
	for i in 5:
		var x: float=18+i*48
		m._ui_texture_rect(textures[EFILES[i]],Rect2(x,y,23,23))
		m._text(str(data.souls[i]),Vector2(x+29,y+17),9,Color("382619"),true,23)

func craft_geometry(y: float,bottom: float) -> Dictionary:
	var size: float=clampf((bottom-y-185)*.3,36,58)
	var zone_h: float=clampf(bottom-y-173-size,76,170)
	var zone_y: float=y+14+size+8
	var owned_y: float=zone_y+zone_h+53
	return {"size":size,"zone_h":zone_h,"zone_y":zone_y,"result_h":zone_h,"result_y":zone_y,"owned_y":owned_y,"craft_y":owned_y+52}

func draw_alchemy(m,y: float,bottom: float) -> void:
	for i in 3:
		var r: Rect2=Rect2(17+i*79,y,77,25)
		button(m,"tab:%d"%i,r,["어혼 연성","병사 합성","병사 관리"][i])
		if tab==i:management.select(m,r)
	y+=35
	if tab==0:
		preload("res://addons/expedition/alchemy_ui.gd").draw(self,m,y,bottom)
		return
	management.grid(m,y,bottom)

func draw_pending(m,y: float,bottom: float) -> void:
	var p: Dictionary=data.pending
	if p.kind=="craft":
		var u: Dictionary=data.unit(int(p.uid))
		if u.is_empty(): return
		management.result(m,u)
	elif p.kind=="merge":
		sprite(m,int(p.id),Rect2(94,y,82,69),0,1.0,look(p))
		m._text("새 %d성 %s"%[p.star,data.catalog.soldiers[int(p.id)].name],Vector2(135,y+87),11,Color("382619"),true,230)
		m._text("계승할 개체값 한 묶음을 고르세요",Vector2(135,y+112),10,Color("6c553b"),true,230)
		for i in 3:
			var iv: Array=p.ivs[i]
			button(m,"inherit:%d"%i,Rect2(20,y+130+i*46,230,38),"%s  체+%d%% 공+%d%% 방+%d%%"%[["재료 A","재료 B","새 개체"][i],iv[0],iv[1],iv[2]])
		m._text("종료해도 결과와 선택지는 그대로 보존돼요",Vector2(135,bottom-22),8,Color("6c553b"),true,232)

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
	var q: Dictionary=data.merge_cost(int(selected[0]),int(selected[1]))
	var compact:bool=bottom-y<340
	m._text("두 병사가 소모됩니다",Vector2(135,y+15),12,Color("9b4329"),true,230)
	for i in 2:
		var u:Dictionary=data.unit(int(selected[i]))
		sprite(m,int(u.id),Rect2(48+i*108,y+23,66,40 if compact else 61),0,1.0,look(u))
		m._text(data.catalog.soldiers[int(u.id)].name,Vector2(81+i*108,y+(78 if compact else 103)),9,Color("382619"),true,104)
	m._text("가능한 결과 · 각 동일 확률",Vector2(135,y+(99 if compact else 126)),9,Color("382619"),true,230)
	var names:PackedStringArray=[]
	for id in q.candidates:names.append(data.catalog.soldiers[int(id)].name)
	var result_lines:PackedStringArray=m._ui_wrap(" / ".join(names),8,226,2).split("\n")
	for i in result_lines.size():m._text(result_lines[i],Vector2(135,y+(113 if compact else 143)+i*12),8,Color("6c553b"),true,228)
	if int(q.star)==3:m._text("3성 · 레어75% / 유니크20% / 전설5%",Vector2(135,y+(139 if compact else 174)),7,Color("6c553b"),true,228)
	var lines:Array=[];var affordable:bool=m.gold>=int(q.gold)
	for i in 5:
		var need:int=int(q.souls[i]);var have:int=int(data.souls[i])
		if need<=0:continue
		var missing:int=maxi(0,need-have);affordable=affordable and missing==0
		lines.append(["%s 어혼  필요 %d · 보유 %d%s"%[data.ELEMENTS[i],need,have," · 부족 %d"%missing if missing>0 else " · 충족"],missing>0])
	var gold_missing:int=maxi(0,int(q.gold)-m.gold)
	lines.append(["비늘  필요 %d · 보유 %d%s"%[q.gold,m.gold," · 부족 %d"%gold_missing if gold_missing>0 else " · 충족"],gold_missing>0])
	var cost_y:float=bottom-86-lines.size()*17
	for i in lines.size():m._text(lines[i][0],Vector2(135,cost_y+i*17),9,Color("a04332") if lines[i][1] else Color("39715c"),true,228)
	var reason:String="재료가 부족해요" if not affordable else "재료가 준비됐어요"
	if data.active():affordable=false;reason="탐험 중에는 합성할 수 없어요"
	elif data.unit(int(selected[0])).get("locked",false) or data.unit(int(selected[1])).get("locked",false):affordable=false;reason="재료 병사의 잠금을 해제해 주세요"
	m._text(reason,Vector2(135,bottom-76),8,Color("a04332") if not affordable else Color("39715c"),true,230)
	button(m,"merge_cancel",Rect2(20,bottom-60,109,29),"돌아가기")
	button(m,"merge_confirm",Rect2(139,bottom-60,109,29),"소모하고 합성" if affordable else "재료 부족",affordable)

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
func role_badge(m,role: String,r: Rect2) -> void:
	m._ui_rect(r,Color(ROLE_COLORS[role],0.12))
	symbol(m,role,Rect2(r.position,Vector2(r.size.y,r.size.y)))
	m._text(ROLES[role],r.position+Vector2(r.size.y+2,r.size.y/2+3),8,Color(ROLE_COLORS[role]),false,r.size.x-r.size.y-3)
	role_badges.append({"role":role,"rect":r})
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
	var spec: Dictionary=data.catalog.soldiers[int(u.id)]
	var st: Dictionary=data.stats(u);var cost: Dictionary=data.training_cost(training_uid)
	var acost: Dictionary=data.awaken_cost(training_uid) if cost.is_empty() else {}
	var next: Dictionary=u.duplicate(true);next.level=mini(3,int(u.get("level",0))+1)
	if not acost.is_empty(): next.awaken=int(acost.next)
	var ns: Dictionary=data.stats(next)
	var spacious: bool=bottom-y>440
	var hero_h: float=76 if spacious else 55
	var hero:=Rect2(18,y+2,234,hero_h)
	m._ui_style_box(m.sb_chip,hero)
	sprite(m,int(u.id),Rect2(hero.position+Vector2(7,2),Vector2(62,hero_h-4)),int(m.ui_clock*7)%frame_count(int(u.id),look(u)),1.0,look(u),true)
	m._text(spec.name,hero.position+Vector2(76,18),11,Color("382619"),false,150)
	role_badge(m,str(spec.role),Rect2(hero.position+Vector2(76,25),Vector2(58,19)))
	m._text("★".repeat(int(u.star))+" +%d"%int(u.get("level",0))+((" 초월" if int(u.get("awaken",0))==3 else " 각%d"%int(u.get("awaken",0))) if int(u.get("awaken",0))>0 else ""),hero.position+Vector2(140,38),9,Color("8b611e"),false,88)
	var step_y: float=hero.end.y+6
	for i in 4:
		var r:=Rect2(27+i*59,step_y,39,23)
		m._ui_style_box(m.sb_chip,r)
		if i==int(next.level): m._ui_rect(r.grow(-3),Color("edd18c"))
		m._text("+%d"%i,r.get_center()+Vector2(0,3),10,Color("382619"),true,34)
		if i<3: m._text("→",Vector2(r.end.x+9,step_y+15),9,Color("96703b"),true,14)
	m._text("다음 강화" if not cost.is_empty() else (("초월 가능" if int(acost.next)==3 else "각성 가능") if not acost.is_empty() else "강화 완료"),Vector2(46+int(next.level)*59,step_y+34),8,Color("8b611e"),true,54)
	var row_y: float=step_y+40
	var pitch: float=56 if spacious else 39
	for i in 3:
		var key: String=["hp","atk","def"][i]
		var r:=Rect2(18,row_y+i*pitch,234,pitch-3)
		m._ui_style_box(m.sb_chip,r)
		symbol(m,["hp","attack","defense"][i],Rect2(r.position+Vector2(5,6),Vector2(23,23)))
		m._text(["체력","공격","방어"][i],r.position+Vector2(34,14),10,Color("382619"),false,48)
		m._text(["생존력 증가","주는 피해 증가","받는 피해 감소"][i],r.position+Vector2(34,29),8,Color("796044"),false,88)
		m._text("%d → %d"%[st[key],ns[key]],r.position+Vector2(126,15),9,Color("382619"),false,102)
		m._text("+%d"%(int(ns[key])-int(st[key])),r.position+Vector2(185,30),10,Color("347747"),false,44)
		training_rows.append({"rect":r,"key":key,"current":st[key],"next":ns[key],"delta":int(ns[key])-int(st[key])})
	var cost_y: float=row_y+3*pitch+2
	if not cost.is_empty():
		m._ui_texture_rect(textures[EFILES[int(cost.element)]],Rect2(27,cost_y,17,17))
		var lacking: bool=m.gold<int(cost.gold) or int(data.souls[int(cost.element)])<int(cost.souls)
		m._text("%s 어혼 %d개 · %d비늘"%[data.ELEMENTS[int(cost.element)],cost.souls,cost.gold],Vector2(149,cost_y+13),9,Color("b03a2e") if lacking else Color("513b29"),true,198)
		button(m,"train",Rect2(22,cost_y+23,226,30),"+%d 강화하기"%int(next.level),not data.active() and not lacking)
	elif not acost.is_empty():
		var alack: bool=m.gold<int(acost.gold) or m.pearl<int(acost.pearls) or m.owner_souls<int(acost.owner)
		m._text("진주 %d개 · %d비늘"%[int(acost.pearls),int(acost.gold)]+(" · 주인의 혼 %d/%d"%[m.owner_souls,int(acost.owner)] if int(acost.owner)>0 else ""),Vector2(135,cost_y+13),9,Color("b03a2e") if alack else Color("513b29"),true,198)
		button(m,"awaken",Rect2(22,cost_y+23,226,30),("초월 (능력치 ×%s)"%str(data.AWAKEN_MULT[3]) if int(acost.next)==3 else "각성 %d단계 (능력치 ×%s)"%[int(acost.next),str(data.AWAKEN_MULT[int(acost.next)])]),not data.active() and not alack)
	else: m._text("최대 초월 완료" if int(u.star)==3 else "최대 +3 강화 완료",Vector2(135,cost_y+15),12,Color("aa7620"),true,226)
	var info_y: float=cost_y+(60 if not (cost.is_empty() and acost.is_empty()) else 25)
	m._text("확정 성공 · 최대 +3",Vector2(135,info_y+8),9,Color("8b611e"),true,226)
	m._text("강화하면 세 능력치가 함께 상승합니다.",Vector2(135,info_y+23),8,Color("6c553b"),true,230)
	if spacious: m._text("초록색 +수치는 다음 강화의 증가량입니다.",Vector2(135,info_y+38),8,Color("6c553b"),true,230)
	button(m,"training_back",Rect2(22,minf(bottom-29,info_y+(48 if spacious else 33)),226,25),"병사 보관함으로")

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

func floating_value(m,at: Vector2,value: String,color: Color,age: float) -> void:
	if value=="-0" or age<0 or age>.75: return
	var pos: Vector2=(at-Vector2(0,age*8)).round()
	color.a=1-smoothstep(.48,.75,age)
	for offset in [Vector2(-1,0),Vector2(1,0),Vector2(0,-1),Vector2(0,1)]: m._text(value,pos+offset,9,Color(0.12,.09,.08,color.a),true,64)
	m._text(value,pos,9,color,true,64)

func draw_upgrade_effect(m,y: float,bottom: float) -> void:
	var u: Dictionary=data.unit(effect_uid)
	if u.is_empty(): effect_kind="";return
	var box:=Rect2(71,y+maxf(4,(bottom-y-190)/2),128,128)
	m._ui_style_box(m.sb_chip,box.grow(5))
	m._ui_rect(box,Color("092f38"))
	var alpha: float=clampf((effect_time-1.0)/0.4,0,1) if effect_kind=="alchemy" else 1.0
	sprite(m,int(u.id),Rect2(box.position+Vector2(22,37),Vector2(84,70)),int(m.ui_clock*7),alpha,look(u),true)
	var fi: int=mini(9,int(effect_time/0.11)) if effect_kind=="alchemy" else mini(12,int(effect_time/0.09))
	var fade: float=1-alpha if effect_kind=="alchemy" else 1-clampf((effect_time-1.17)/0.35,0,1)
	if effect_kind=="alchemy" and effect_time<0.77:
		# Selected elements remain exact; use the generated convergence pulse afterwards.
		var t: float=clampf(effect_time/0.77,0,1)
		for i in 2:
			var angle: float=PI*i+t*PI*1.5
			var center: Vector2=box.get_center()+Vector2(cos(angle),sin(angle))*(36*(1-t))
			m._ui_texture_rect(textures[EFILES[int(effect_pair[i])]],Rect2((center-Vector2(16,16)).round(),Vector2(32,32)))
	elif effect_kind=="alchemy":
		_alchemy_burst(m,box)
	else: m._ui_texture_rect_region(textures["fx_"+effect_kind],box,Rect2(fi*128,0,128,128),Color(1,1,1,fade))
	var label: String="어혼이 하나로 모이고 있어요" if effect_kind=="alchemy" else "병사의 힘이 깨어납니다"
	if effect_time>1.4: label="연성 완료!" if effect_kind=="alchemy" else "강화 완료! +%d"%int(u.level)
	m._text(label,Vector2(135,box.end.y+22),12,Color("855c26"),true,232)
	if effect_time>1.4: m._text(data.catalog.soldiers[int(u.id)].name,Vector2(135,box.end.y+42),10,Color("382619"),true,230)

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

# 연성 완료: 섬광 · 회전 빛줄기 · 별 고리 · 폭죽. 색은 실제로 고른 두 어혼 색.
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
	# 회전 빛줄기
	if t<1.4:
		for j in 12:
			var ang: float=j*TAU/12.0+t*1.6
			var col: Color=c0 if j%2==0 else c1
			for k in 7:
				var dist: float=12+k*8+t*26
				if dist>62: break
				m._ui_rect(Rect2((ctr+Vector2(cos(ang),sin(ang))*dist).round()-Vector2(1,1),Vector2(3,3) if k%2==0 else Vector2(2,2)),Color(col.r,col.g,col.b,clampf(1.0-t/1.4,0,1)*(1.0-k*.1)))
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
func damage_value(m,at: Vector2,amount: int,role: String,age: float,skill_event:Dictionary={}) -> void:
	if amount<=0 or age<0 or age>.75: return
	var color: Color=Color("fff0ca")
	color.a=1-smoothstep(.48,.75,age)
	var pos: Vector2=(at-Vector2(0,age*3)).round()
	if skill_event.is_empty():
		m._ui_texture_rect(textures["role_"+role],Rect2(pos+Vector2(-24,-8),Vector2(8,8)),false,Color(1,1,1,color.a))
	else:
		var accent:Color=skill_feedback.color_for(data,int(skill_event.skill_id))
		skill_feedback.badge(m,int(skill_event.skill_id),int(skill_event.skill_star),Rect2(pos+Vector2(-29,-10),Vector2(12,12)),accent,color.a)
	var value: String=str(amount)
	var stroke:Color=Color(.12,.09,.08,color.a) if skill_event.is_empty() else Color(skill_feedback.color_for(data,int(skill_event.skill_id)),color.a)
	for offset in [Vector2(-1,0),Vector2(1,0),Vector2(0,-1),Vector2(0,1)]: m._text(value,pos+offset,10 if not skill_event.is_empty() else 8,stroke,true,40 if not skill_event.is_empty() else 32)
	if not skill_event.is_empty():color=Color(1,.86,.36,color.a)
	m._text(value,pos,10 if not skill_event.is_empty() else 8,color,true,40 if not skill_event.is_empty() else 32)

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
	var reward: String="비늘 %d"%int(b.reward)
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

func draw_expedition_result(m,h: float) -> void:
	var c: Dictionary=result_copy();var b: Dictionary=data.battle
	var y: float=maxf(m.top_y+76,(h-292)/2)
	rects={}
	m._ui_rect(Rect2(0,m.top_y+66,270,h-m.top_y-66),Color(.04,.06,.07,.65))
	m.text_items=m.text_items.filter(func(it): return it[1].y<m.top_y+65)
	panel(m,Rect2(16,y,238,292))
	m._ui_style_box(m.hud_reference_style,Rect2(21,y+5,228,31))
	m._text(c.heading,Vector2(135,y+26),16,Color("ffe4a2") if c.win else Color("ffc3a2"),true,214)
	m._text(c.stage,Vector2(135,y+53),10,Color("6c553b"),true,216)
	room(m,Rect2(26,y+65,218,75),int(b.round)-1)
	for i in b.fighters.size(): sprite(m,int(b.fighters[i].id),Rect2(34+i*65,y+77,64,61),0,1.0 if c.win else .72,fighter_star(b.fighters[i]))
	m._text(c.message,Vector2(135,y+160),11,Color("8c6421") if c.win else Color("8c4935"),true,216)
	m._ui_rect(Rect2(31,y+171,208,54),Color("e8d4a8"))
	m._text("획득 보상" if c.win else "탐험 기록",Vector2(135,y+185),9,Color("725636"),true,196)
	m._text(c.record,Vector2(135,y+203),11,Color("382619"),true,200)
	m._text(c.note,Vector2(135,y+218),8,Color("725636"),true,202)
	primary(m,"claim",Rect2(30,y+239,210,30),"보상 받기" if c.win else "병사 배치")
	m._text("보상 수령 후 편성으로" if c.win else "병사는 사라지지 않아요",Vector2(135,y+282),8,Color("796044"),true,210)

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
