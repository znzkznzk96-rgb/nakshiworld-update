extends RefCounted
const Art=preload("res://addons/reservoir/shop_restyle.gd")
const Stage=preload("res://addons/reservoir/desk_stage.gd")
const GLOW:=[Color("5fc8ff"),Color("ffe05a"),Color("7fe05a"),Color("fff0b8"),Color("a878f0")]      # 물 전기 독 빛 어둠
const Shop=preload("res://addons/reservoir/soul_pouch_shop.gd")
var opened: bool=false
var result: Array=[]
var started: float=0.0
var error: String=""
var rects: Dictionary={}
var animation: Texture2D
func open(_m) -> void:
	opened=true;result=[];error="";rects={}
func busy(m) -> bool:
	return not result.is_empty() and m.ui_clock-started<1.6
func open_count(m,count: int) -> bool:
	if not result.is_empty(): return false
	if not Shop.open(m.V,m,count): error=m.V.pouch_error;return false
	result=m.V.pouch_last_open.duplicate();started=m.ui_clock;error="";m.audio_feedback.sound(m,"ui_gear",-10.0,0.8)
	return true
func draw(m) -> void:
	var h: float=m.get_viewport_rect().size.y;var t: float=m.ui_clock
	var r:=Rect2(14,maxf(m.top_y+74,(h-352)/2),242,352);var age: float=t-started
	rects={};m.text_items.clear()
	m._ui_rect(Rect2(-m.ox,0,270+2*m.ox,h),Color(.025,.04,.07,.82));Art.panel(m,r);var head:=Rect2(r.position+Vector2(5,5),Vector2(232,30));Art.header(m,head);m._text("어혼 주머니",head.get_center()+Vector2(0,5),14,Color("fff0d1"),true,190)
	# 주머니가 떠 있는 밤빛 방: 다섯 빛깔이 둘레를 돈다
	var room:=Rect2(r.position+Vector2(13,43),Vector2(216,156));m._ui_rect(room.grow(2),Color("2f1e12"));m._ui_rect(room.grow(1),Color("c9963a"))
	for i in 8: m._ui_rect(Rect2(room.position.x,room.position.y+roundf(room.size.y*i/8.0),room.size.x,ceilf(room.size.y/8.0)),Color("2b2a58").lerp(Color("10182e"),i/7.0))
	for i in 22: var k:=0.5+0.5*sin(t*1.7+i*2.3);m._ui_rect(Rect2((room.position+Vector2(fposmod(i*67.3,210.0)+3,fposmod(i*43.7,118.0)+4)).round(),Vector2.ONE*(2.0 if i%7==0 else 1.0)),Color(0.85,0.92,1.0,0.12+0.5*k*k))
	var c:=room.get_center()+Vector2(0,4);var done:=not result.is_empty() and not busy(m);var glow: Texture2D=load("res://art/shops/glow.png")
	m._ui_rect(Rect2(c.x-44,room.end.y-17,88,4),Color(0,0,0,0.35));m._ui_rect(Rect2(c.x-34,room.end.y-18,68,3),Color("5a4a8a"));m._ui_rect(Rect2(c.x-26,room.end.y-19,52,2),Color("8a78c8"))
	if result.is_empty(): m._ui_texture_rect(glow,Rect2(c-Vector2(66,66),Vector2(132,132)),false,Color(0.55,0.9,1.0,0.42+0.1*sin(t*2.2)))
	if not done:
		for i in 5:      # 도는 빛알. 여는 동안에는 빨라지며 안으로 빨려 든다
			var pull:=clampf(age/0.9,0.0,1.0) if not result.is_empty() else 0.0;var a:=t*(0.7+pull*7.0)+i*TAU/5.0;var rad:=lerpf(74.0,14.0,pull*pull);var p:=c+Vector2(cos(a)*rad,sin(a)*rad*0.5-4.0);var ink: Color=GLOW[i]
			m._ui_texture_rect(glow,Rect2((p-Vector2(9,9)).round(),Vector2(18,18)),false,Color(ink,0.9));m._ui_rect(Rect2((p-Vector2.ONE).round(),Vector2(3,3)),ink.lightened(0.4))
	if not result.is_empty():
		if animation==null: animation=load("res://art/effects/pouch_open.png")
		var frame: int=mini(15,int(maxf(0,age)*10));var shake:=roundf(sin(age*60.0)*2.0) if age<0.55 else 0.0;var box:=Rect2(c+Vector2(-60+shake,-66),Vector2(120,120))
		if done: box=Rect2(c+Vector2(-40,-20),Vector2(80,80))
		m._ui_texture_rect(glow,Rect2(c-Vector2(80,80),Vector2(160,160)),false,Color(1.0,0.95,0.75,clampf(age/0.6,0.0,1.0)*(0.75 if not done else 0.4)))
		m._ui_texture_rect_region(animation,box,Rect2(frame*64,0,64,64),Color.WHITE)
		if age>0.5 and age<1.6: Stage.burst(m,"shock_gold",c,age-0.5,1.1);Stage.burst(m,"hit",c-Vector2(0,10),age-0.62,1.2)
	else: m._ui_texture_rect(Shop.icon(),Rect2(c+Vector2(-40,-44+roundf(sin(t*2.0)*3.0)),Vector2(80,80)))
	var y:=room.end.y
	if result.is_empty():
		m._text("보유 %d개"%m.expedition.data.pouches,Vector2(135,y+21),14,Color("382619"),true,210)
		m._text("주머니 하나에서 어혼이 하나 나와요",Vector2(135,y+38),10,Color("7a6248"),true,216)
		m._text(error if error!="" else "물, 전기, 독, 빛, 어둠이 똑같이 20%씩이에요",Vector2(135,y+52),9,Color("a34a40") if error!="" else Color("7a6248"),true,216)
		var has: bool=m.expedition.data.pouches>0;button(m,"one",Rect2(r.position.x+13,r.end.y-88,106,33),"1개 열기",has);button(m,"all",Rect2(r.end.x-119,r.end.y-88,106,33),"모두 열기",has,true)
		button(m,"close",Rect2(r.position.x+13,r.end.y-48,216,32),"닫기",true)
	elif busy(m):
		m._text("어혼이 깨어나는 중…",Vector2(135,y+42),13,Color("0b5f66"),true,210)
	else:
		var got: Array=[];var sum:=0
		for i in 5:
			if int(result[i])>0: got.append(i);sum+=int(result[i])
		m._text("어혼 %d개를 얻었어요!"%sum,Vector2(135,y+21),13,Color("0b5f66"),true,210)
		for n in got.size():      # 하나씩 튀어 올라 줄지어 선다
			var i: int=got[n];var since:=age-1.6-n*0.12;if since<0.0: continue
			var k: float=Stage._pop(clampf(since/0.26,0.0,1.0));var p:=Vector2(135.0+(n-(got.size()-1)*0.5)*42.0,room.position.y+44+roundf(sin(t*2.2+n)*2.0));var from:=c+Vector2(0,6);p=from.lerp(p,k);var s:=40.0*(0.4+0.6*k)
			m._ui_texture_rect(glow,Rect2((p-Vector2(26,26)).round(),Vector2(52,52)),false,Color(GLOW[i],0.75));m._ui_texture_rect(m.expedition.textures[m.expedition.EFILES[i]],Rect2((p-Vector2(s,s)*0.5).round(),Vector2(s,s)));Stage.burst(m,"star",p,since-0.08,0.7)
			if k>=0.9: m._text("+%d"%int(result[i]),p+Vector2(0,31),13,Color("fff0d1"),true,40,true)
			m._text(m.expedition.data.ELEMENTS[i],Vector2(135.0+(n-(got.size()-1)*0.5)*42.0,y+42),11,Color("7a6248"),true,42)
		button(m,"confirm",Rect2(70,r.end.y-48,130,34),"확인",true,true)
func button(m,key: String,r: Rect2,label: String,enabled: bool,strong:=false) -> void:
	Art.draw_art(m,"button" if strong and enabled else "card",r,Color.WHITE if enabled else Color(1,1,1,0.5))
	m._text(label,r.get_center()+Vector2(0,4),12,(Color("fff0d1") if strong else Color("382619")) if enabled else Color("9a8a68"),true,r.size.x-8)
	if enabled: rects[key]=r
func press(m,p: Vector2) -> void:
	if busy(m): return
	for key in rects:
		if not rects[key].has_point(p): continue
		if key in ["close","confirm"]: opened=false;result=[];rects={}
		elif key=="one": open_count(m,1)
		elif key=="all": open_count(m,0)
		return
