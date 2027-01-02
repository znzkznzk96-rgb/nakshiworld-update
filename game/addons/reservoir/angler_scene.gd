extends RefCounted
# Approved B rig, native draw transforms. Rendering only; no save or battle mutations.
const ROOT_PATH = "res://art/angler_b/"
const AFAIL = preload("res://addons/reservoir/angler_fail.gd")
const CAST = [[0,98,94,-43,0],[.22,101,72,-90,10],[.50,79,47,-160,1],[.59,79,47,-160,0],[.69,100,66,-80,-25],[.76,103,88,-35,-30],[.83,101,96,-31,13],[.91,97,94,-46,-6],[1,98,94,-43,0]]
const BODY = [[0,0],[.22,-3],[.5,-7],[.59,-7],[.76,8],[.84,5],[.93,-1],[1,0]]
const SKINS = [["54431c","b88a22","f5dc58","f0bb26","77502c"],["252c32","374f56","87b3b4","88504e","56343b"],["525d61","d3dfd8","fff8e4","c47456","864e3d"],["213c4a","426a7a","8fbcc3","d6a74e","71502e"],["112622","184e3e","349977","65c7a3","614826"],["2c2047","8056a9","dba7ec","7bd8cb","4b355e"]]
var rod_aura=preload("res://addons/reservoir/rod_aura.gd").new()
const GROWN=preload("res://addons/reservoir/cash/rod_look.gd")
var textures: Dictionary = {}
var cats: Dictionary = {"idle":[],"look":[],"hop":[]}
var root := Transform2D.IDENTITY
var upper := Transform2D.IDENTITY
var tint := Color.WHITE
const HEADLAMP_SOURCE:=Vector2(89,38) # Center of existing turquoise helmet lamp, unchanged 160px face PNG.
var headlamp_world:=Vector2.ZERO
var headlamp_transform:=Transform2D.IDENTITY
var tip := Vector2.ZERO
var crank := 0.0
var last_clock := -1.0
var lean := 0.0   # 몸 기울기(도). 음수면 뒤로 버틴다
var effort := 0.0   # 감고 있는 정도 0~1(부드럽게 변함)
var debug := {}
var light_parts:Array=[]

func setup() -> void:
	for n in ["lower","torso","upper","fore","hand","face-neutral","face-blink","face-focus","face-brace","face-cast","face-strain","face-surprise","face-joy","face-smile","face-sad"]:
		textures[n] = load_png_data(n)
	var atlas: Texture2D=load_png_data("cat-atlas")
	var n: int=0
	for kind in ["idle","look","hop"]:
		for i in (48 if kind=="idle" else 12):
			var frame:=AtlasTexture.new();frame.atlas=atlas;frame.region=Rect2((n%8)*256,floori(n/8.0)*256,256,256);frame.filter_clip=true;cats[kind].append(frame);n+=1

func load_png_data(n: String) -> Texture2D:
	var encoded: String=FileAccess.get_file_as_string(ROOT_PATH+n+".png.b64.txt")
	var image:=Image.new()
	var error: Error=image.load_png_from_buffer(Marshalls.base64_to_raw(encoded))
	assert(error==OK,"Approved PNG data: "+n)
	return ImageTexture.create_from_image(image)

## 낚시꾼·의자·고양이는 게임 캔버스가 아니라 따로 둔 묶음(actor)에 그린다. 묶음째 테두리를 둘러야 배경에 묻히지 않는다.
## 그리는 함수들은 그대로 m.draw_*()를 부르고, 값은 원래 게임(host)에서 읽는다.
class Pen:
	var host
	var rid: RID
	func _get(key: StringName): return host.get(key)
	func draw_set_transform(p: Vector2, r: float = 0.0, s: Vector2 = Vector2.ONE) -> void: RenderingServer.canvas_item_add_set_transform(rid, Transform2D(r, s, 0.0, p))
	func draw_set_transform_matrix(x: Transform2D) -> void: RenderingServer.canvas_item_add_set_transform(rid, x)
	func draw_texture(t: Texture2D, p: Vector2, c: Color = Color.WHITE) -> void: t.draw(rid, p, c)
	func draw_texture_rect(t: Texture2D, r: Rect2, tile: bool, c: Color = Color.WHITE) -> void: t.draw_rect(rid, r, tile, c)
	func draw_texture_rect_region(t: Texture2D, r: Rect2, from: Rect2, c: Color = Color.WHITE) -> void: t.draw_rect_region(rid, r, from, c)
	func draw_rect(r: Rect2, c: Color) -> void: RenderingServer.canvas_item_add_rect(rid, r, c)
	func draw_line(a: Vector2, b: Vector2, c: Color, w: float = -1.0, soft: bool = false) -> void: RenderingServer.canvas_item_add_line(rid, a, b, c, w, soft)
	func draw_circle(p: Vector2, r: float, c: Color) -> void: RenderingServer.canvas_item_add_circle(rid, p, r, c)
	func draw_polygon(p: PackedVector2Array, c: PackedColorArray, uv: PackedVector2Array = PackedVector2Array(), t: Texture2D = null) -> void: RenderingServer.canvas_item_add_polygon(rid, p, c, uv, t.get_rid() if t else RID())
var pen: Pen
var actor: CanvasGroup
var air: Sprite2D
var glow: Node2D      # 대표 펫의 오라. 묶음 뒤에 두어야 짙은 테두리가 둘리지 않는다
# 뒤 배경을 살짝 물리는 공기 빛깔과 바깥 테두리 빛깔: 저수지·계곡·타일 바다·균열·심해 사무실·우주·백룸
const AIR := [Color(.60,.80,.96,.46), Color(.80,.95,.93,.50), Color(.80,.96,.98,.46), Color(.80,.73,1,.46), Color(.12,.07,.04,.62), Color(.60,.70,1,.44), Color(.05,.07,.08,.55)]
const RIM := [Color(.90,.97,1,.62), Color(.95,1,.96,.62), Color(1,1,.95,.62), Color(.97,.92,1,.62), Color(1,.90,.66,.42), Color(.90,.95,1,.62), Color(.92,.98,.90,.40)]
func _stage(m) -> Pen:
	pen.host=m
	var k: int=6 if m.rooms.active or m.erosion.inside(m) else clampi(int(m.active_region),0,5);var dusk: Color=m.environment.scenery_tint() if k!=4 and k!=6 else Color.WHITE
	air.position=Vector2(m.PX+3,m.SURF-34+m.oy);air.modulate=Color(AIR[k])*Color(dusk.r,dusk.g,dusk.b,1.0)
	actor.material.set_shader_parameter("air",Color(RIM[k])*Color(dusk.r,dusk.g,dusk.b,1.0))
	return pen
## 매 그리기의 처음에 비운다. 매번 껐다 켜면 엔진이 뒤늦게 다시 비워 버리므로 장면이 바뀔 때만 끈다
func clear_stage(m) -> void:
	if not is_instance_valid(actor):
		air=Sprite2D.new();air.name="ActorAir";air.texture=load("res://art/ui/actor_air.png");air.z_index=-3;air.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;m.add_child(air)
		actor=CanvasGroup.new();actor.name="Actor";actor.z_index=-1;actor.fit_margin=8.0;actor.clear_margin=8.0
		actor.material=ShaderMaterial.new();actor.material.shader=load("res://addons/reservoir/actor_outline.gdshader")
		glow=Node2D.new();glow.z_index=-2;glow.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST;m.add_child(glow)
		var body:=Node2D.new();actor.add_child(body);m.add_child(actor);pen=Pen.new();pen.rid=body.get_canvas_item()
	RenderingServer.canvas_item_clear(pen.rid);RenderingServer.canvas_item_clear(glow.get_canvas_item());air.modulate.a=0.0
	glow.visible=m.scene=="fish";actor.visible=m.scene=="fish"      # 마을에서는 꺼 둔다: 켜져 있으면 마을 색을 입히는 셰이더가 읽을 화면을 가로채 지도가 검게 된다

func offset_xf(p: Vector2) -> Transform2D: return Transform2D(0,p)
func scale_xy(x: float,y: float) -> Transform2D: return Transform2D(Vector2(x,0),Vector2(0,y),Vector2.ZERO)
func sm(x: float) -> float:
	x=clampf(x,0,1);return x*x*(3-2*x)
func tex(m,n: String,xf: Transform2D) -> void:
	m.draw_set_transform_matrix(root*xf);m.draw_texture(textures[n],Vector2.ZERO,tint)
	light_parts.append({"texture":textures[n],"transform":root*xf})
func segment(m,n: String,sa: Vector2,sb: Vector2,a: Vector2,b: Vector2,xf: Transform2D) -> void:
	var d: Vector2=b-a
	tex(m,n,xf*offset_xf(a)*Transform2D(d.angle(),Vector2.ZERO)*scale_xy(d.length()/sa.distance_to(sb),1)*Transform2D(-(sb-sa).angle(),Vector2.ZERO)*offset_xf(-sa))
func solve(s: Vector2,g: Vector2,hand_angle: float,l1: float,l2: float) -> Dictionary:
	var w: Vector2=g-Vector2.from_angle(hand_angle)*6
	var d: Vector2=w-s
	var length: float=d.length()
	var safe: float=clampf(length,absf(l1-l2)+.001,l1+l2-.001)
	var a: float=d.angle()+acos(clampf((l1*l1+safe*safe-l2*l2)/(2*l1*safe),-1,1))
	return {"s":s,"e":s+Vector2.from_angle(a)*l1,"w":w,"g":g,"a":hand_angle,"error":absf(length-safe)}
func arm(m,p: Dictionary,xf: Transform2D) -> void:
	segment(m,"upper",Vector2(66,81),Vector2(75,92),p.s,p.e,xf)
	segment(m,"fore",Vector2(76,94),Vector2(92,94),p.e,p.w,xf)
	tex(m,"hand",xf*offset_xf(p.g)*Transform2D(p.a,Vector2.ZERO)*offset_xf(Vector2(-98,-94)))
## 만선 패스로 자라는 낚싯대를 들고 있으면 그 색을 쓴다
static func skin_of(m) -> Array: return GROWN.SKIN[m.season.look()] if m.season.look()>=0 else SKINS[5 if m.rooms.trial else clampi(m.rod_lv,0,5)]
func draw_rod(m,butt: Vector2,curve: PackedVector2Array,xf: Transform2D,skin: Array,tone: Color,far: bool) -> void:
	# 화면 칸에 맞춰 찍는다. 가는 선으로 그으면 각도에 따라 겉선이 군데군데 사라져 대가 끊겨 보인다. far=멀리서 볼 때는 한 줄
	var cells: Array[Vector2]=[];var path:=PackedVector2Array([butt]);path.append_array(curve)
	for j in path.size()*4-3:
		var i: int=j/4;var p: Vector2=(xf*path[i].lerp(path[mini(i+1,path.size()-1)],(j%4)/4.0)).floor()
		if cells.is_empty() or p!=cells[-1]:cells.append(p)
	for i in range(cells.size()-2,0,-1):   # ㄱ자로 꺾이는 칸을 덜어 매끈하게
		if (cells[i+1]-cells[i-1]).abs()==Vector2.ONE:cells.remove_at(i)
	var n: int=cells.size();var thick: int=0 if far else int(n*.9)
	m.draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in thick:m.draw_rect(Rect2(cells[i]-Vector2(1,0),Vector2(3,1)),Color(skin[0])*tone);m.draw_rect(Rect2(cells[i]-Vector2(0,1),Vector2(1,3)),Color(skin[0])*tone)
	for i in n:m.draw_rect(Rect2(cells[i],Vector2.ONE),Color(skin[2 if i<thick else 0 if far else 1])*tone)
	if not far:
		for j in 5:m.draw_rect(Rect2(cells[int((n-1)*(.18+j*.17))]-Vector2(1,0),Vector2(3,1)),Color(skin[3])*tone)
		if m.season.look()>=0:GROWN.grow(m,cells,m.season.look(),tone)
	m.draw_set_transform_matrix(xf)
func rod_point(origin: Vector2,angle: float,bend: float,s: float) -> Vector2:
	var p: Vector2=origin
	var remaining: float=clampf(s,0,1)
	for j in 40:
		if remaining<=.0000001: break
		var ds: float=minf(.025,remaining)
		var u: float=clampf((j*.025+ds*.5-.16)/.84,0,1)
		p+=Vector2.from_angle(deg_to_rad(angle+bend*u*u))*98*ds;remaining-=ds
	return p
func chair(m) -> void:
	var zoom: float=m.angler_zoom
	var pivot: Vector2=Vector2(m.PX,m.SURF+m.oy)
	m.draw_set_transform(pivot*(1.0-zoom)+Vector2(m.PX-50,m.SURF-285+m.oy)*zoom,0.0,Vector2(zoom,zoom))
	var rects: Array=[[135,551,5,17,"4c392c"],[136,552,2,15,"aa7a47"],[157,551,5,17,"4c392c"],[158,552,2,15,"aa7a47"],[138,560,21,3,"6c4b2f"],[139,560,19,1,"b58a50"],[131,548,35,5,"4b3527"],[132,547,33,3,"bc8f52"],[133,547,31,1,"d9b577"]]
	# Positions use approved 540px review coordinates, projected to the 270px game.
	for r in rects: m.draw_rect(Rect2(float(r[0])*.5,float(r[1])*.5,float(r[2])*.5,float(r[3])*.5),Color(r[4])*tint)
	m.draw_set_transform(Vector2(0,m.oy))
const HELPER_X:=41.0
func cat(m,kind: String,local: float) -> void:
	var action: String="idle"
	var frame: int=int(fposmod(m.cat_t,3.6)/3.6*48)%48
	var air: float=0.0
	if kind=="cast": action="look";frame=clampi(int(clampf((local-.85),0,1)*12),0,11)
	if kind=="success":
		action="hop";frame=clampi(int(clampf(local/1.1,0,1)*12),0,11)
		air=sin(clampf((local-.2)/.65,0,1)*PI) if local<.85 else 0.0
	var pkind: String=kind
	if kind=="startle":
		action="hop";frame=clampi(int(clampf(local/.9,0,1)*12),0,11);air=sin(clampf((local-.1)/.6,0,1)*PI) if local<.7 else 0.0;pkind="failure"
	elif kind=="slump":
		action="look";frame=clampi(int(clampf((local-.3)/1.0,0,1)*12),0,11);pkind="failure"
	var leader: String=PetEffects.leader(m.pet_hut)
	if leader!="":
		pet(m,leader,pkind,local)
		if not m.season.bought():return
	if m.season.bought() and m.helper.reeling and kind not in ["success","startle","slump"]:
		action="look";frame=int(m.cat_t*9.0)%12;air=.12*absf(sin(m.cat_t*9.0))
	elif m.season.bought() and m.ui_clock-m.helper.hop_t<1.0:
		var k: float=m.ui_clock-m.helper.hop_t;action="hop";frame=clampi(int(k*12),0,11);air=sin(clampf((k-.15)/.6,0,1)*PI)
	var image: Texture2D=cats[action][frame]
	# 만선 패스의 고양이 조수는 뒷자리를 펫에게 내주고 낚시꾼 앞, 물가에 앉는다
	var p: Vector2=Vector2(m.PX+HELPER_X if m.season.bought() else m.CATX-.5,m.SURF-36.0*247/256.0)
	var size: Vector2=Vector2(36,36)
	var zoom: float=m.angler_zoom
	m.draw_set_transform(Vector2(m.PX,m.SURF+m.oy)*(1.0-zoom)+Vector2(0,m.oy)*zoom,0.0,Vector2(zoom,zoom))
	var shadow_width: float=lerpf(17,10,air)
	m.draw_rect(Rect2(p.x+20-shadow_width*.5,m.SURF,shadow_width,1),Color(.11,.13,.1,lerpf(.25,.09,air)))
	m.environment.shelter(m,Vector2(p.x+22,p.y+4-air*7),tint)
	for off in [Vector2(-.4,0),Vector2(.4,0),Vector2(0,-.35),Vector2(0,.5)]:
		var c:=Color("674a35");c.a=.55 if off.y<0 else .88
		m.draw_texture_rect(image,Rect2(p+off,size),false,c*tint)
	m.draw_texture_rect(image,Rect2(p,size),false,tint)
	debug.cat_action=action;debug.cat_frame=frame;debug.cat_air=air
const AURA:={"a_fennec":Color("ffd27a"),"a_otter":Color("86dcff"),"a_owl":Color("b0b4ff"),"s_fairy":Color("58ee9c"),"s_tome":Color("c07cff"),"s_wisp":Color("ffa53a"),"ss_golem":Color("58ee9c"),"ss_knight":Color("a183ff"),"ss_storm":Color("5cecdc"),"sss_apostle":Color("8f7bff"),"sss_demon":Color("ff7a24"),"sss_lunar":Color("b9ccff"),"sss_seraph":Color("ffd35c")}
const AURA_POWER:={"a":.75,"s":1.0,"ss":1.2,"sss":1.5}
var pet_cache:={}
var pet_body:={}   # 가만히 선 펫이 차지하는 칸
# 낚시 화면 캔버스에서는 불러온 압축 텍스처가 흰 사각형으로 그려져, 이미지로 풀어 새 텍스처를 만든다
func pet_tex(k: String,kind: String) -> Texture2D:
	var key:=k+"_"+kind
	if not pet_cache.has(key):
		var path:="res://art/pet_hut/pets/small/%s.png"%key
		var src: Texture2D=load(path) if ResourceLoader.exists(path) else null
		pet_cache[key]=ImageTexture.create_from_image(src.get_image()) if src!=null else null
	return pet_cache[key]

# 대표 펫이 있으면 고양이 자리에 그린다. 가장 큰 펫도 낚시꾼보다 살짝 작다(사용자 2026-12-27 09:14). 앞이 넓은 펫은 낚시꾼을 덜 가리게 왼쪽으로 비켜 선다. 잡으면 재주를 한 번 부린다
func pet(m,k: String,kind: String,local: float) -> void:
	var act: String="trick" if kind=="success" and local<1.1 else "idle"
	var tex: Texture2D=pet_tex(k,act)
	if tex==null: return
	var h: int=tex.get_height()
	var frame: int=clampi(int(local/1.1*8),0,7) if act=="trick" else int(m.clock*8.0)%8
	var fly: float=3.0+sin(m.clock*3.0)*1.5 if k in ["s_fairy","ss_knight","ss_storm","sss_seraph"] else 0.0
	if not pet_body.has(k):pet_body[k]=pet_tex(k,"idle").get_image().get_region(Rect2i(0,0,h,h)).get_used_rect()
	var body: Rect2i=pet_body[k];var cx: float=m.CATX+18.0;cx-=clampf(body.end.x-h*.5-18.0,0.0,maxf(0.0,cx+m.ox-(h*.5-body.position.x)))
	var y: float=roundf(m.SURF-h-fly)
	var grade: String=k.get_slice("_",0)
	var col: Color=AURA.get(k,Color(1,1,1))
	m.draw_set_transform(Vector2(0,m.oy))
	# 바닥 그림자
	var wide: float=roundf(body.size.x*.3)
	m.draw_rect(Rect2(cx-wide,m.SURF,wide*2,1),Color(.11,.13,.1,.3))
	m.draw_rect(Rect2(cx-wide+2,m.SURF+1,wide*2-4,1),Color(.11,.13,.1,.15))
	# 밤에는 오라 색의 빛번짐을 한 겹 깐다(윤곽 오라·발광·파티클은 아래 오버레이)
	var night: float=m.environment.night_strength()
	var strength: float=AURA_POWER.get(grade,0.0)*night
	if strength>0.0:
		var pulse: float=.75+.25*sin(m.clock*2.4)
		for i in 3:
			RenderingServer.canvas_item_add_circle(glow.get_canvas_item(),Vector2(cx,m.SURF-body.size.y*.5+m.oy),body.size.y*(.95-i*.2),Color(col.r,col.g,col.b,strength*pulse*(.06+i*.05)))
	m.environment.shelter(m,Vector2(cx,y+body.position.y),tint)
	# 펫은 원본 방향(오른쪽 = 낚시꾼 쪽)을 본다
	m.draw_texture_rect_region(tex,Rect2(cx-h*.5,y,h,h),Rect2(frame*h,0,h,h),tint)
	# 펫별 오라(automation/pet_art/aura.py): 몸 칸보다 사방으로 넓은 칸이고, 몸 앞을 지나는 기운도 들어 있다
	var fx: Texture2D=pet_tex(k,"fx_"+act)
	if fx!=null:
		var fs: int=fx.get_height()
		var at:=Rect2(cx-fs*.5,y-(fs-h)*.5,fs,fs);var cut:=Rect2(frame*fs,0,fs,fs);var rid:=glow.get_canvas_item()
		RenderingServer.canvas_item_add_set_transform(rid,Transform2D(0,Vector2(0,m.oy)));fx.draw_rect_region(rid,at,cut)
		m.draw_texture_rect_region(fx,at,cut,Color(1,1,1,.7))   # 몸 앞을 지나는 기운. 0.72보다 옅으면 테두리가 둘리지 않는다

func draw(host) -> Vector2:
	if textures.is_empty(): setup()
	if not is_instance_valid(actor): clear_stage(host)
	var m: Pen=_stage(host)
	light_parts.clear()
	tint=m.environment.actor_tint()
	var phase: String=m.S.phase
	var local: float=float(m.S.get("t",0.0))
	var kind: String="idle"
	var tension: float=0.0
	var held: bool=false
	if phase=="cast": kind="cast";local=local/1.45*1.9
	elif phase=="fight": kind="fight";local=m.fclock;held=m.holding;tension=clampf(float(m.S.tension)/100,0,1)
	elif phase=="pre": kind="capture"
	elif phase=="catch":
		if local<float(m.S.netEnd):kind="capture";local=local/float(m.S.netEnd)*1.8
		else:kind="success";local-=float(m.S.netEnd)
	elif phase=="fail": kind="failure"
	elif phase=="result":kind="success" if m.S.get("ok",false) else "failure";local=m.result_t+1.2
	else:local=m.clock
	var dt: float=0.0 if last_clock<0 else clampf(m.clock-last_clock,0,.1)
	last_clock=m.clock
	if kind=="fight" and held:crank+=dt*11
	effort=lerpf(effort,1.0 if kind=="fight" and held else 0.0,1.0-exp(-dt*5.0))
	# 감을수록 천천히 뒤로 젖혀 버틴다. 눌렀다 뗄 때마다 몸이 앞뒤로 까딱이지 않게 느리게 따라간다
	lean=lerpf(lean,(-4.0-6.0*tension if held else -3.0) if kind=="fight" else 0.0,1.0-exp(-dt*(1.5 if kind=="fight" else 8.0)))
	var zoom: float=m.angler_zoom
	var pivot: Vector2=Vector2(m.PX,m.SURF+m.oy)
	root=Transform2D(Vector2(.5*zoom,0),Vector2(0,.5*zoom),pivot+(Vector2(m.PX-33,m.SURF-93+m.oy)-pivot)*zoom)
	var fseq:String=""
	if phase=="fail" and local<AFAIL.length():fseq=AFAIL.seq_name(str(m.S.get("failKind","")))
	host.rod2.scene(m,tint);chair(m)
	# Celebrate during the visible end of the lift, before the existing measurement overlay.
	if phase=="catch" and float(m.S.t)>=float(m.S.netEnd)-1.1 and float(m.S.t)<float(m.S.netEnd):
		cat(m,"success",float(m.S.t)-float(m.S.netEnd)+1.1)
	else:cat(m,fseq if fseq!="" else kind,local)
	if fseq!="":return AFAIL.draw(self,m,local,fseq,tint)
	var strength: float=.25 if kind=="cast" else (.8 if kind=="fight" else 1.0)
	var breath: float=(.5+.5*sin(m.clock*TAU/3.2))*strength
	var head_y: float=-.6*(.5+.5*sin(m.clock*TAU/3.2-.22))*strength
	var pull: float=tension if kind in ["fight","capture"] else 0.0
	var shift: float=-roundf(pull*2)
	var near:=Vector2(98-pull*4,94-pull*2)
	var angle: float=-43-pull*9
	var bend: float=0.0
	var body_angle: float=0.0
	var body_y: float=0.0
	if kind=="cast":
		var u: float=clampf(local/1.9,0,1);var i: int=0
		while i<CAST.size()-2 and u>float(CAST[i+1][0]):i+=1
		var a: Array=CAST[i];var b: Array=CAST[i+1];var v: float=sm((u-float(a[0]))/(float(b[0])-float(a[0])))
		near=Vector2(float(a[1]),float(a[2])).lerp(Vector2(float(b[1]),float(b[2])),v);angle=lerpf(a[3],b[3],v);bend=lerpf(a[4],b[4],v)
		i=0
		while i<BODY.size()-2 and u>float(BODY[i+1][0]):i+=1
		body_angle=lerpf(BODY[i][1],BODY[i+1][1],sm((u-float(BODY[i][0]))/(float(BODY[i+1][0])-float(BODY[i][0]))))
	elif kind=="fight":
		bend=lerpf(9,56,tension);angle-=5.0*effort
		body_angle=lean
	elif kind=="capture":angle-=sm(local/1.8)*10;near.y-=sm(local/1.8)*2;bend=5
	elif kind=="success":body_angle=-8*sin(PI*clampf(local/1.2,0,1))
	elif kind=="failure":body_angle=6*sm(local/.5)*(1-sm((local-1.05)/.65));body_y=1.1*sm(local/.5)*(1-sm((local-1.05)/.65))
	var direction: Vector2=Vector2.from_angle(deg_to_rad(angle))
	var far: Vector2=near+direction*12
	var reel_center: Vector2=near+Vector2(-2,5)
	var reel_hand: Vector2=reel_center+Vector2(cos(crank),sin(crank))*3.3
	var grip: Vector2=reel_hand if kind=="fight" and held else near+Vector2(0,4) if kind=="fight" else near
	var hand_angle: float=deg_to_rad(angle+43) if kind=="cast" else 0.0
	var front: Dictionary=solve(Vector2(66,80),grip,hand_angle,17,19)
	var rear: Dictionary=solve(Vector2(78,80),far,hand_angle,16,19)
	upper=offset_xf(Vector2(123,151+body_y))*Transform2D(deg_to_rad(body_angle),Vector2.ZERO)*offset_xf(Vector2(-123,-151))
	var arm_xf: Transform2D=upper*offset_xf(Vector2(48+shift,48-.8*breath))
	tex(m,"lower",offset_xf(Vector2(48,48)));arm(m,rear,arm_xf)
	tex(m,"torso",upper*offset_xf(Vector2(123+shift,148))*scale_xy(1+.006*breath,1+.035*breath)*offset_xf(Vector2(-75,-100)))
	var face: String="neutral"
	if kind=="cast":face="cast" if local/1.9>.34 and local/1.9<.79 else "focus"
	elif kind=="fight":face="strain" if tension>.77 else "focus" if held else "brace"
	elif kind=="success":face="joy" if local<.45 else "smile"
	elif kind=="failure":face="sad"
	elif kind=="capture":face="surprise"
	elif fposmod(local,3.4)>3.16:face="blink"
	var head_xf:Transform2D=upper*offset_xf(Vector2(48+shift,48+head_y))
	tex(m,"face-"+face,head_xf)
	headlamp_transform=root*head_xf
	headlamp_world=headlamp_transform*HEADLAMP_SOURCE-Vector2(0,m.oy)
	var rod_xf: Transform2D=root*arm_xf
	m.draw_set_transform_matrix(rod_xf)
	var skin: Array=skin_of(m)
	if m.equipment.rod_equipped:
		var curve:=PackedVector2Array()
		for j in 41:curve.append(rod_point(near,angle,bend,j/40.0))
		rod_aura.back(m,curve,rod_xf,m.forge_lv,m.clock,kind,held)
		draw_rod(m,near-direction*4,curve,rod_xf,skin,tint,root.x.x<.4)
		m.draw_line(near-direction*13,near-direction*2,Color(skin[4])*tint,4,false)
		if kind!="cast":m.draw_rect(Rect2(reel_center-Vector2(4,3),Vector2(8,7)),Color(skin[0])*tint);m.draw_line(reel_center,reel_hand,Color(skin[2])*tint,1,false)
		rod_aura.front(m,curve,m.forge_lv,m.clock)
	arm(m,front,arm_xf)
	tip=rod_xf*rod_point(near,angle,bend,1)
	m.draw_set_transform(Vector2(0,m.oy))
	debug.merge({"kind":kind,"expression":face,"front_error":front.error,"rear_error":rear.error,"tip":tip,"rod":m.rod_lv,"held":held,"aura_tier":rod_aura.tier(m.forge_lv) if m.equipment.rod_equipped else 0},true)
	return tip-Vector2(0,m.oy)
func landing_pose(elapsed: float,end: float,rod_tip: Vector2,water: float) -> Dictionary:
	var u: float=sm(elapsed/end)
	var mouth: Vector2=Vector2(104,water+9).lerp(rod_tip+Vector2(2,15),u)
	# Pendulum about the mouth; limited to 17 degrees so the head always stays up.
	var angle: float=-PI*.5+sin(elapsed*8.0)*(.12+.17*u)
	return {"mouth":mouth,"angle":angle}

func landing(m,t: float,rod_tip: Vector2) -> void:
	if float(m.S.t)>=float(m.S.netEnd):return
	var elapsed: float=float(m.S.t)
	var geometry: Dictionary=landing_pose(elapsed,float(m.S.netEnd),rod_tip,m.WATER)
	var lf: Dictionary=m.S.get("lastF",{})
	var scale: float=float(lf.get("scale",.65))
	var length: float=float(lf.get("body_length",m._fish_display_length(m.S.star,scale,false,m.S.sp)))
	var pose: Dictionary=m.pose_for("swim",m.S.star,0).duplicate()
	pose.tilt=geometry.angle;pose.amp=.023;pose.curl=0;pose.tailAmp=.8
	m._shadow_fish(geometry.mouth,m.S.star,m.S.grade,t,"hanging",false,scale,pose,elapsed*TAU*1.8,m.S.sp,1.0,1.0,length)
	m._line(rod_tip,m.fish_mouth,Color(1,1,1,.8))
	# Detached drops use the tail's earlier emission position plus gravity.
	for i in 7:
		var age: float=fposmod(elapsed+i*.097,.68)
		if age>elapsed:continue
		var past: Dictionary=landing_pose(elapsed-age,float(m.S.netEnd),rod_tip,m.WATER)
		var tail: Vector2=past.mouth-Vector2.from_angle(past.angle)*length
		var drop: Vector2=tail+Vector2(sin(i*2.1)*age*7,14*age+94*age*age)
		if drop.y>=m.WATER:continue
		var color:=Color(.72,.91,1,(1-age/.68)*.88)
		m.draw_line(drop-Vector2(0,1+age*3),drop,color,1,false)
	debug.landing_mouth=m.fish_mouth;debug.landing_tail=m.aura.pts[-1]
