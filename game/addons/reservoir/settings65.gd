extends RefCounted
static func button(m,r: Rect2,label: String) -> void:
	m._ui_style_box(m.sb_btn,r);m._text(label,r.get_center()+Vector2(0,4),10,Color("382619"),true,r.size.x-8)
const R=preload("res://addons/reservoir/shop_restyle.gd")
const INK:=Color("382619")
const CREAM:=Color("fff0d1")
const TEAL:=Color("08646b")
static func slider(m,x: float,cy: float,w: float,v: float) -> Rect2:
	var track:=Rect2(x,cy-4,w,8)
	m._ui_rect(track,Color("2b2418"));m._ui_rect(track,Color("69492f"),false,1.0)
	m._ui_rect(Rect2(track.position+Vector2(1,1),Vector2(maxf(0.0,(w-2)*v),6)),Color("8ead72"))
	var k: Texture2D=m.icons.knob
	m._ui_texture(k,(Vector2(x+w*v,cy)-k.get_size()/2.0).round())
	return Rect2(x-8,cy-14,w+16,28)
static func draw(m) -> void:
	var h: float=m.get_viewport_rect().size.y
	var H:=214.0 if m.reset_confirm else 480.0
	var r:=Rect2(8,maxf(8.0,roundf((h-H)/2.0)),254,H)
	m._ui_rect(Rect2(-m.ox,0,m.VW+2*m.ox,h),Color(0.04,0.06,0.1,0.84))
	R.panel(m,r)
	var head:=Rect2(r.position+Vector2(5,5),Vector2(r.size.x-10,39))
	R.header(m,head)
	m._text("정말 초기화하시겠습니까?" if m.reset_confirm else "설정",head.get_center()+Vector2(0,5),14,CREAM,true,170)
	m.set_rects={"panel":r,"close":Rect2(head.end.x-31,head.position.y+7,25,25)}
	if m.reset_confirm:
		m._text("보유 물고기·재화·장비·도감과\n모든 진행도가 삭제됩니다.\n삭제 후에는 복구할 수 없습니다.\n음량·진동 설정은 유지됩니다.",Vector2(135,r.position.y+78),11,Color("803b32"),true,210)
		var no:=Rect2(r.position.x+22,r.end.y-60,100,35);var yes:=Rect2(r.end.x-122,r.end.y-60,100,35)
		R.button(m,no,"아니오",false);R.button(m,yes,"예 · 초기화",true)
		m.set_rects.no=no;m.set_rects.yes=yes;return
	m._ui_texture(m.icons.close,m.set_rects.close.position)
	var x:=r.position.x+13;var w:=r.size.x-26
	var y:=head.end.y+9
	# 소리 카드: 효과음·배경음 막대를 같은 칸에 맞춘다
	var snd:=Rect2(x,y,w,88);R.frame(m,snd,Color("fff0d1"))
	m._text("소리",Vector2(x+10,y+18),10,TEAL,false,60)
	var names:=["효과음","배경음"];var vals:=[m.SET.sfx,m.SET.music]
	for i in 2:
		var cy:=y+42+i*28.0
		m._text(names[i],Vector2(x+10,cy+4),11,INK,false,48)
		var hit:=slider(m,x+64,cy,w-64-46,float(vals[i]))
		m._text("%d%%"%roundi(float(vals[i])*100),Vector2(x+w-24,cy+4),10,INK,true,40)
		m.set_rects["slider" if i==0 else "music_slider"]=hit
	y+=snd.size.y+8
	# 진동 카드: 네 단계를 한눈에 고른다
	var vib:=Rect2(x,y,w,62);R.frame(m,vib,Color("fff0d1"))
	m._text("진동",Vector2(x+10,y+18),10,TEAL,false,60)
	var bw:=(w-20-9)/4.0;var vibs:Array=[]
	for i in 4:
		var b:=Rect2(x+10+i*(bw+3),y+27,bw,26)
		R.button(m,b,["꺼짐","약","중","강"][i],int(m.SET.vib_level)==i);vibs.append(b)
	m.set_rects.vibs=vibs
	y+=vib.size.y+8
	var book:=Rect2(x,y,w,28);R.button(m,book,"몸짓 도감 · 소리와 진동 체험");m.set_rects.tut=book
	y+=34
	var intro:=Rect2(x,y,w,26);button(m,intro,"첫 실행 영상 다시 보기");m.set_rects.intro=intro
	y+=32
	var half:=(w-6)/2.0
	m._text("실험용 지급 (저장됨)",Vector2(x+4,y+8),9,TEAL,false,w)
	y+=14
	var grants:=[]
	for i in GRANTS.size():
		var gb:=Rect2(x+(i%2)*(half+6),y+(i/2)*30.0,half,24);button(m,gb,GRANTS[i].label);grants.append(gb)
	m.set_rects.grants=grants
	y+=92
	var license:=Rect2(x,y,half,24);button(m,license,"글꼴·라이선스");m.set_rects.license=license
	var lab:=Rect2(x+half+6,y,half,24);button(m,lab,"테스트 낚시터");m.set_rects.lab=lab
	y+=34
	var reset:=Rect2(x+30,y,w-60,24);button(m,reset,"게임 데이터 초기화");m.set_rects.reset=reset
	m._text("버전 v"+m._ver_name(),Vector2(135,r.end.y-14),9,Color("5a3e28"),true)
# 실험용 지급: 눌러서 바로 받는다 (설정에서 몇 번이든)
const GRANTS:=[
	{"label":"비늘 +100,000","what":"gold","n":100000},
	{"label":"진주 +100","what":"pearl","n":100},
	{"label":"강화 혼 +100","what":"souls","n":100},
	{"label":"어혼 5종 각 +100","what":"elements","n":100},
	{"label":"병사 15종 (3성 +3)","what":"soldiers","n":15},
	{"label":"탐험 6장까지 해금","what":"explore","n":60},
]
static func grant(m,g: Dictionary) -> void:
	if m.development_preview or m.resetting: return
	var old_gold: int=m.gold;var old_pearl: int=m.pearl;var old_souls: int=m.souls;var old_el: Array=m.expedition.data.souls.duplicate();var old_exp: Dictionary=m.expedition.data.serialize().duplicate(true)
	match g.what:
		"gold": m.gold+=int(g.n)
		"pearl": m.pearl+=int(g.n)
		"souls": m.souls+=int(g.n)
		"elements":
			for i in 5: m.expedition.data.souls[i]+=int(g.n)
		"soldiers":
			for id in 15:
				var u: Dictionary=m.expedition.data.add_unit(id,3,[8,8,8]);u.level=3
		"explore":
			var d=m.expedition.data;d.unlocked=int(g.n)
			for c in range(1,6):
				if c*10+1 not in d.completed: d.completed.append(c*10+1)
	if m._save_game(): m.show_toast(str(g.label)+" 받았어요",Color("91e8dc"))
	else:
		m.gold=old_gold;m.pearl=old_pearl;m.souls=old_souls;m.expedition.data.restore(old_exp)
		m.show_toast("저장하지 못했어요. 다시 눌러 주세요")
static func press(m,pos: Vector2) -> void:
	if m.set_rects.is_empty(): return
	if m.reset_confirm:
		if m.set_rects.get("no",Rect2()).has_point(pos) or not m.set_rects.panel.has_point(pos): m.reset_confirm=false
		elif m.set_rects.get("yes",Rect2()).has_point(pos): m.reset_progress()
		return
	if m.set_rects.close.has_point(pos) or not m.set_rects.panel.has_point(pos): m.settings_open=false;m._save_set();return
	if m.set_rects.slider.has_point(pos): m.slider_kind="sfx";m.slider_drag=true;m._slider_set(pos.x);return
	if m.set_rects.music_slider.has_point(pos): m.slider_kind="music";m.slider_drag=true;m._slider_set(pos.x);return
	for i in m.set_rects.vibs.size():
		if m.set_rects.vibs[i].has_point(pos):
			m.SET.vib_level=i;m.SET.vib=i>0;m._save_set()
			m.vib_queue.clear();m.vib_wait=0.0
			if m.SET.vib: m.buzz([70])
			else: Input.vibrate_handheld(0)
			return
	m.audio_feedback.sound(m,"click",-14)
	for i in m.set_rects.grants.size():
		if m.set_rects.grants[i].has_point(pos): grant(m,GRANTS[i]);return
	if m.set_rects.tut.has_point(pos): m.set_view="book"
	elif m.set_rects.reset.has_point(pos): m.reset_confirm=true
	elif m.set_rects.lab.has_point(pos): m.lab.open(m)
	elif m.set_rects.license.has_point(pos): m.set_view="license";m.font_license_page=0
	elif m.set_rects.intro.has_point(pos): m.settings_open=false;m._save_set();m.start_intro()
