extends RefCounted
# 설정(2.41): 배 조종실. 소리 막대를 움직이면 벽의 계기 바늘과 톱니가 따라 돌고, 진동은 고른 세기만큼 칸이 떨린다.
# 자주 쓰지 않는 시험용 칸은 '실험실' 안에 접어 두고, 라이선스 글은 밀어서 읽는다.
const R=preload("res://addons/reservoir/shop_restyle.gd")
const Stage=preload("res://addons/reservoir/desk_stage.gd")
const List=preload("res://addons/reservoir/desk_list.gd")
const PEARL:=preload("res://art/icons/pearl.png")
const INK:=Color("382619")
const MUTED:=Color("7a6248")
const CREAM:=Color("fff0d1")
const TEAL:=Color("0b5f66")
const RED:=Color("a8322a")
const PICTO:=["sfx","music","buzz","moves","film","text","lab","wipe","pond"]
static var vib_t:=-10.0      # 진동 세기를 고른 때
static var pops:Array=[]     # 받은 수가 떠오르는 글 {p,text,t0}
static var paper=List.new()  # 라이선스 글
static var lines:PackedStringArray=[]
static var last_t:=0.0

static func picto(m,name: String,tile: Rect2,lit:=true) -> void:
	m._ui_rect(tile,Color("0c1422"));m._ui_rect(tile.grow(-1),Color("2f4a6c"));m._ui_rect(tile.grow(-2),Color("1c2c44"));m._ui_rect(Rect2(tile.position+Vector2(2,2),Vector2(tile.size.x-4,1)),Color("46658c"))
	m._ui_texture_rect_region(m.desk.sheet("set_icons"),Rect2((tile.get_center()-Vector2(9,9)).round(),Vector2(18,18)),Rect2(PICTO.find(name)*36,0,36,36),Color.WHITE if lit else Color(0.6,0.62,0.66,0.8))
static func right_text(m,s: String,x: float,y: float,size: int,ink: Color) -> void: m._text(s,Vector2(x-m._text_w(s,size),y),size,ink,false,150)

## 소리 막대: 눈금 홈, 흐르는 빛, 잡은 손잡이
static func slider(m,x: float,cy: float,w: float,v: float,tint: Color,held: bool) -> Rect2:
	var t:float=m.ui_clock;var track:=Rect2(x,cy-5,w,10)
	for i in 11: m._ui_rect(Rect2(roundf(x+1+i*(w-3)/10.0),cy+7,1,3 if i%5==0 else 2),Color(INK,0.5 if i%5==0 else 0.28))
	m._ui_rect(track.grow(1),Color("c9963a"));m._ui_rect(track,Color("1a120c"));m._ui_rect(track.grow(-1),Color("33261a"))
	var fill:=roundf((w-2)*v);var at:=track.position+Vector2.ONE
	if fill>0.0:
		m._ui_rect(Rect2(at,Vector2(fill,8)),tint);m._ui_rect(Rect2(at,Vector2(fill,2)),tint.lightened(0.45));m._ui_rect(Rect2(at+Vector2(0,6),Vector2(fill,2)),tint.darkened(0.3))
		for i in 3:      # 흐르는 빛
			var a:=fposmod(t*34.0+i*61.0,w+20.0)-10.0;var b0:=clampf(a,0.0,fill);var b1:=clampf(a+7.0,0.0,fill);if b1>b0: m._ui_rect(Rect2(at+Vector2(roundf(b0),1),Vector2(roundf(b1-b0),5)),Color(1,1,1,0.28))
	var k:Texture2D=m.icons.knob;var c:=Vector2(x+w*v,cy);var s:=Vector2(26,26) if held else Vector2(22,22)
	if held: m._ui_texture_rect(m.desk.sheet("glow"),Rect2(c-Vector2(24,24),Vector2(48,48)),false,Color(tint.lightened(0.3),0.75))
	m._ui_texture_rect(k,Rect2((c-s/2.0+Vector2(0,-1 if held else 0)).round(),s),false)
	return Rect2(x-8,cy-14,w+16,28)
## 소리 크기만큼 뛰는 막대들
static func level(m,p: Vector2,v: float,tint: Color,seed_: float) -> void:
	for i in 12:
		var wob:=0.5+0.5*sin(m.ui_clock*(5.0+fmod(i*1.7+seed_,3.1))+i*2.3+seed_);var tall:=maxf(1.0,roundf(11.0*v*(0.25+0.75*wob)));m._ui_rect(Rect2(p.x+i*4,p.y-tall,3,tall),tint if v>0.0 else Color(INK,0.25))
		if v>0.0: m._ui_rect(Rect2(p.x+i*4,p.y-tall,3,1),tint.lightened(0.5))

static func draw(m) -> void:
	var h: float=m.get_viewport_rect().size.y;var dt:=clampf(m.ui_clock-last_t,0.0,0.05);last_t=m.ui_clock
	if m.reset_confirm: _confirm(m,h)
	elif m.set_view=="lab": _lab(m,h)
	elif m.set_view=="license": _license(m,h,dt)
	else: _main(m,h)
	if not pops.is_empty():
		m.desk.above(m,func():
			for q in pops: var k:float=(m.ui_clock-q.t0)/0.9;m._text(q.text,q.p-Vector2(0,roundf(26.0*(1.0-pow(1.0-clampf(k,0.0,1.0),3.0)))),13,Color(1,0.93,0.62,clampf((1.0-k)*2.4,0.0,1.0)),true,160,true))
		pops=pops.filter(func(q): return m.ui_clock-q.t0<0.9)
static func _main(m,h: float) -> void:
	var r:Rect2=m.desk.panel_for(m,h,"set","설정",419.0,0.0);m.desk.at_tab(m,"main",0)
	m.set_rects={"panel":r,"close":m.desk.close_rect};var x:=r.position.x+12.0;var y:=r.position.y+51.0
	var snd:=Rect2(x,y,230,94);R.draw_art(m,"card",snd)
	for i in 2:
		var v:=float(m.SET.sfx if i==0 else m.SET.music);var tint:Color=[Color("e0a43a"),Color("4fa0d8")][i];var q:=Vector2(x+9,y+8+i*42);var held:bool=m.slider_drag and m.slider_kind==["sfx","music"][i]
		picto(m,"sfx" if i==0 else "music",Rect2(q,Vector2(26,26)),v>0.0);m._text(["효과음","배경음"][i],q+Vector2(33,9),11,INK,false,60);level(m,q+Vector2(80,11),v,tint.darkened(0.12),i*1.9)
		right_text(m,"꺼짐" if v<=0.0 else "%d%%"%roundi(v*100),x+221,q.y+9,11,MUTED if v<=0.0 else INK)
		m.set_rects[["slider","music_slider"][i]]=slider(m,q.x+37,q.y+24,170,v,tint,held)
	y+=100
	var age:float=m.ui_clock-vib_t;var power:int=clampi(int(m.SET.vib_level),0,3);var dx:=roundf(sin(age*85.0)*power*exp(-age*7.0)*1.3) if age<0.7 else 0.0
	var vib:=Rect2(x+dx,y,230,66);R.draw_art(m,"card",vib);picto(m,"buzz",Rect2(vib.position+Vector2(9,8),Vector2(26,26)),power>0);m._text("진동",vib.position+Vector2(42,25),11,INK,false,40)
	var vibs:Array=[]
	for i in 4:
		var b:=Rect2(x+72+i*38+dx,y+8,36,27);var on:=power==i;R.draw_art(m,"button" if on else "card",b);m._text(["꺼짐","약","중","강"][i],b.get_center()+Vector2(0,4),10,CREAM if on else MUTED,true,34);vibs.append(b)
	m.set_rects.vibs=vibs
	var wave:=Rect2(vib.position+Vector2(9,41),Vector2(212,17));m._ui_rect(wave,Color("0c1422"));m._ui_rect(wave.grow(-1),Color("14253a"));m._ui_rect(Rect2(wave.position.x+1,wave.get_center().y,wave.size.x-2,1),Color(1,1,1,0.10))
	var amp:float=[0.0,2.0,4.0,6.0][power]*(1.0+0.35*exp(-age*3.0) if age<3.0 else 1.0)
	for i in 70:      # 고른 세기의 떨림 모양
		var env:=0.45+0.55*absf(sin(i*0.09+m.ui_clock*1.2));var yy:=roundf(sin(i*0.85-m.ui_clock*14.0)*amp*env);var ink:=Color("6fe0c0") if power>0 else Color("5c6c7c");m._ui_rect(Rect2(wave.position.x+1+i*3,wave.get_center().y+minf(0.0,yy),3,absf(yy)+1),ink)
	y+=72
	var seen:=0;for k in m.book.KEYS: if k in m.TUT.seen: seen+=1
	for row in [["tut","moves","몸짓 도감","%d / %d"%[seen,m.book.KEYS.size()],INK],["intro","film","첫 실행 영상","다시 보기",INK],["license","text","글꼴·소리 라이선스","",INK],["trial","lab","실험실","시험용 지급",INK],["reset","wipe","게임 데이터 초기화","",RED]]:
		var b:=Rect2(x,y,230,32);R.draw_art(m,"card",b);picto(m,row[1],Rect2(b.position+Vector2(7,4),Vector2(24,24)));m._text(row[2],b.position+Vector2(39,20),11,row[4],false,130);right_text(m,row[3],b.end.x-24,b.position.y+20,9,MUTED);m.desk.chevron(m,Vector2(b.end.x-14,b.get_center().y),1.0,row[4]);m.set_rects[row[0]]=b;y+=34
	m._text("낚시월드 v"+m._ver_name(),Vector2(135,y+11),9,MUTED,true,200)

# ── 실험실: 눌러서 바로 받는 시험용 지급과 테스트 낚시터
const GRANTS:=[
	{"label":"비늘 +100,000","what":"gold","n":100000},
	{"label":"진주 +100","what":"pearl","n":100},
	{"label":"비늘조각 +100","what":"souls","n":100},
	{"label":"어혼 5종 각 +100","what":"elements","n":100},
	{"label":"병사 15종 (3성 +3)","what":"soldiers","n":15},
	{"label":"탐험 6장까지 해금","what":"explore","n":60},
	{"label":"다이아 +1,000","what":"dia","n":1000},
	{"label":"다이아 장비 비우기","what":"dia_off","n":0},
]
## 만선 패스 시제품: 결제 없이 산 상태로 해 본다. 스토어판에서는 뺀다
const Pass=preload("res://addons/reservoir/cash/season_pass.gd")
static func _switch(m,b: Rect2,on: bool) -> void:
	m._ui_rect(b,Color("3a1c0a"));m._ui_rect(b.grow(-1),Color("4aa060") if on else Color("8a7a62"));m._ui_rect(Rect2(b.position+Vector2(1,1),Vector2(b.size.x-2,2)),Color("8fd89a") if on else Color("b0a084"))
	var k:=Rect2(b.position.x+(b.size.x-b.size.y if on else 0.0),b.position.y,b.size.y,b.size.y);m._ui_rect(k,Color("3a1c0a"));m._ui_rect(k.grow(-1),Color("fff0d1"));m._ui_rect(Rect2(k.position.x+1,k.end.y-3,k.size.x-2,2),Color("d8bd8c"))
static func _trial(m,x: float,y: float) -> void:
	var S=m.season;var on:bool=S.bought();var b:=Rect2(x,y,230,70 if on else 38);R.draw_art(m,"card",b);m._ui_texture_rect(preload("res://art/guide64/pass.png"),Rect2(b.position+Vector2(10,7),Vector2(24,24)))
	m._text("만선 패스 산 셈 치기",b.position+Vector2(42,17),11,INK,false,136);m._text("결제 없이 산 상태로 해 봐요",b.position+Vector2(42,30),9,MUTED,false,140);_switch(m,Rect2(b.end.x-45,y+11,34,16),on);m.set_rects.try_on=Rect2(b.end.x-60,y+2,58,34)
	if not on: return
	var full:bool=S.gold_level()>=Pass.TIERS;m._text("%d칸 · %s"%[S.gold_level(),Pass.RODS[S.stage()]],Vector2(x+11,y+55),10,TEAL,false,86);m.set_rects.try_up=Rect2(x+93,y+39,70,25);m.set_rects.try_again=Rect2(x+166,y+39,56,25)
	R.button(m,m.set_rects.try_up,"10칸 올리기" if not full else "다 자랐어요",not full);R.button(m,m.set_rects.try_again,"처음부터",false)
static func trial_press(m,key: String) -> void:
	if key!="try_on" and not m.season.bought() or key=="try_up" and m.season.gold_level()>=Pass.TIERS: return
	var was:Dictionary=m.season.serialize()
	match key:
		"try_on": m.season.try_on(not m.season.bought())
		"try_up": m.season.try_up()
		"try_again": m.season.try_again()
	if not m._save_game(): m.season.restore(was);m.show_toast("저장하지 못했어요. 다시 눌러 주세요");return
	m.audio_feedback.sound(m,"ui_gear" if key!="try_again" else "ui_page",-8.0);m.desk.spin(3.0);if key=="try_up": m.desk.blast(m,m.set_rects.try_up.get_center(),"star",0.9)
static func _lab(m,h: float) -> void:
	var r:Rect2=m.desk.panel_for(m,h,"set","실험실",434.0+(32.0 if m.season.bought() else 0.0),0.0,true);m.desk.at_tab(m,"lab",1)
	m.set_rects={"panel":r,"close":m.desk.close_rect,"back":m.desk.back_rect,"grants":[]};var x:=r.position.x+12.0;var y:=r.position.y+51.0
	var tip:=Rect2(x,y,230,42);R.draw_art(m,"card",tip);picto(m,"lab",Rect2(tip.position+Vector2(9,8),Vector2(26,26)));m._text("시험할 때 쓰는 칸이에요.",tip.position+Vector2(43,18),10,INK,false,180);m._text("누르면 바로 들어오고 저장돼요.",tip.position+Vector2(43,32),10,MUTED,false,180);y+=48
	var pitch:=clampf(floorf((r.end.y-12.0-y-36.0-44.0-(32.0 if m.season.bought() else 0.0)-4.0)/4.0),36.0,58.0)      # 짧은 폰에서는 칸을 낮춘다
	for i in GRANTS.size():
		var b:=Rect2(x+(i%2)*116,y+(i/2)*pitch,114,pitch-4.0);var g:Dictionary=GRANTS[i];R.draw_art(m,"card",b);var c:=b.position+Vector2(22,roundf(pitch*0.5)-2.0);var bob:=roundf(sin(m.ui_clock*2.2+i)*1.2);m._ui_rect(Rect2(c+Vector2(-14,16),Vector2(28,2)),Color(INK,0.16))
		match g.what:
			"gold": m._ui_texture_rect(m.icons.scale,Rect2(c-Vector2(12,12-bob),Vector2(24,24)))
			"pearl": m._ui_texture_rect(PEARL,Rect2(c-Vector2(12,12-bob),Vector2(24,24)))
			"souls": m._ui_texture_rect(m.V.tool_icons.soul,Rect2(c-Vector2(12,12-bob),Vector2(24,24)))
			"elements": m._ui_texture_rect(m.expedition.textures[m.expedition.EFILES[int(m.ui_clock*0.9)%5]],Rect2(c-Vector2(14,14-bob),Vector2(28,28)))
			"soldiers": preload("res://addons/reservoir/codex_ui.gd").stand(m,int(m.ui_clock*0.7)%15,c+Vector2(0,16),Vector2(30,34),1)
			"explore": m._ui_texture_rect(m.expedition.textures.get("gate",m.desk.sheet("badge_quest")),Rect2(c-Vector2(13,14-bob),Vector2(27,27)))
			"dia": m._ui_texture_rect(m.desk.sheet("gem"),Rect2(c-Vector2(12,12-bob),Vector2(24,24)))
			"dia_off": m._ui_texture_rect_region(m.desk.sheet("gear_dia"),Rect2(c-Vector2(15,15-bob),Vector2(30,30)),Rect2(40*(int(m.ui_clock*0.7)%5),0,40,40))
		var cut:int={"elements":5,"soldiers":6,"explore":5,"dia_off":6}.get(g.what,str(g.label).find(" +"));m._text(str(g.label).left(cut).strip_edges(),Vector2(b.position.x+42,c.y-2),11,INK,false,70);m._text(str(g.label).substr(cut).strip_edges(),Vector2(b.position.x+42,c.y+14),10,TEAL,false,70);m.set_rects.grants.append(b)
	y+=pitch*4.0+4.0;_trial(m,x,y);y+=44+(32 if m.season.bought() else 0)
	var lab:=Rect2(x,y,113,36);R.draw_art(m,"button",lab);picto(m,"pond",Rect2(lab.position+Vector2(7,6),Vector2(24,24)));m._text("시험 낚시터",lab.get_center()+Vector2(13,4),11,CREAM,true,80);m.set_rects.lab=lab
	var door:=Rect2(x+117,y,113,36);R.draw_art(m,"button",door);m._ui_texture_rect(preload("res://art/bg/rooms_lamp_on.png"),Rect2(door.position+Vector2(11,7),Vector2(18,22)));m._text("백룸 체험",door.get_center()+Vector2(13,4),11,CREAM,true,80);m.set_rects.door=door;m.desk.gleams.append(door)
static func grant(m,g: Dictionary) -> bool:
	if m.development_preview or m.resetting: return false
	var old_gold: int=m.gold;var old_pearl: int=m.pearl;var old_souls: int=m.souls;var old_el: Array=m.expedition.data.souls.duplicate();var old_exp: Dictionary=m.expedition.data.serialize().duplicate(true);var old_dia: Dictionary=m.dia.serialize()
	if g.what=="dia_off" and m.dia.has("ice") and m.bag_weight()>m.BAG_CAP[m.bag_lv]: m.show_toast("보관통을 먼저 비워 주세요");return false
	match g.what:
		"gold": m.gold+=int(g.n)
		"pearl": m.pearl+=int(g.n)
		"souls": m.souls+=int(g.n)
		"dia": m.dia.lab+=int(g.n)
		"dia_off": m.dia.undo_all()
		"elements":
			for i in 5: m.expedition.data.souls[i]+=int(g.n)
		"soldiers":
			for id in 15:
				var u: Dictionary=m.expedition.data.add_unit(id,3,[8,8,8]);u.level=3
		"explore":
			var d=m.expedition.data;d.unlocked=int(g.n)
			for c in range(1,6):
				if c*10+1 not in d.completed: d.completed.append(c*10+1)
	if m._save_game(): m.show_toast("다이아 장비를 모두 비웠어요" if g.what=="dia_off" else str(g.label)+" 받았어요",Color("91e8dc"));return true
	m.gold=old_gold;m.pearl=old_pearl;m.souls=old_souls;m.expedition.data.restore(old_exp);m.dia.restore(old_dia)
	m.show_toast("저장하지 못했어요. 다시 눌러 주세요");return false

# ── 라이선스 글
static func _license(m,h: float,dt: float) -> void:
	var r:Rect2=m.desk.panel_for(m,h,"set","글꼴·소리 라이선스",470.0,0.0,true);m.desk.at_tab(m,"license",1)
	m.set_rects={"panel":r,"close":m.desk.close_rect,"back":m.desk.back_rect}
	if lines.is_empty():
		for paragraph in (FileAccess.get_file_as_string("res://font/NEODGM_LICENSE.txt")+"\n\n"+FileAccess.get_file_as_string("res://sfx/refresh65/CREDITS.txt")+"\n"+FileAccess.get_file_as_string("res://sfx/village/CREDITS.txt")).split("\n"):
			var line:=""
			for word in paragraph.split(" ",false):
				var trial:=word if line=="" else line+" "+word
				if m._text_w(trial,9)>204 and line!="": lines.append(line);line=word
				else: line=trial
			lines.append(line)
	var sheet:=Rect2(r.position.x+12,r.position.y+51,230,r.end.y-13-r.position.y-51);R.draw_art(m,"card",sheet);var area:=sheet.grow_individual(-9,-9,-11,-9);paper.lay(area,lines.size()*13.0+6.0,dt)
	var fc:int=m.ui_commands.size();var ft:int=m.text_items.size()
	for i in lines.size():
		var y:=area.position.y+11+i*13.0-paper.offset();if y>area.position.y-4 and y<area.end.y+14: m._text(lines[i],Vector2(area.position.x+1,y),9,INK,false,208)
	var cmds:Array=m.ui_commands.slice(fc);var txts:Array=m.text_items.slice(ft);m.ui_commands.resize(fc);m.text_items.resize(ft);m.ui_commands.append(["clip_group",area,cmds,txts]);paper.bar(m)

# ── 초기화 확인: 안전한 쪽이 먼저 눈에 띈다
static func _confirm(m,h: float) -> void:
	var r:Rect2=m.desk.panel_for(m,h,"set","정말 초기화할까요?",274.0,0.0);m.desk.at_tab(m,"confirm",2)
	var no:=Rect2(r.end.x-132,r.end.y-51,120,38);var yes:=Rect2(r.position.x+12,r.end.y-51,106,38);m.set_rects={"panel":r,"close":m.desk.close_rect,"no":no,"yes":yes}
	var c:=Vector2(135,r.position.y+82);var beat:=1.0+0.05*maxf(0.0,sin(m.ui_clock*4.0));m._ui_texture_rect(m.desk.sheet("glow"),Rect2(c-Vector2(46,46),Vector2(92,92)),false,Color(0.95,0.25,0.15,0.42+0.2*sin(m.ui_clock*4.0)));var s:=(Vector2(45,45)*beat).round();m._ui_texture_rect_region(m.desk.sheet("set_icons"),Rect2((c-s/2.0).round(),s),Rect2(PICTO.find("wipe")*36,0,36,36))
	m._text("물고기, 재화, 장비, 도감과",Vector2(135,r.position.y+125),12,INK,true,220);m._text("모든 진행이 사라져요.",Vector2(135,r.position.y+142),12,INK,true,220)
	m._text("한 번 지우면 되돌릴 수 없어요.",Vector2(135,r.position.y+168),12,RED,true,220);m._text("소리와 진동 설정은 그대로 남아요.",Vector2(135,r.position.y+186),10,MUTED,true,220)
	R.draw_art(m,"card",yes);m._text("예, 지울게요",yes.get_center()+Vector2(0,4),11,RED,true,100);R.draw_art(m,"button",no);m._text("아니오",no.get_center()+Vector2(0,5),13,CREAM,true,110);m.desk.gleams.append(no)

# ── 누름
static func go(m,view: String,side:=1) -> void:
	m.set_view=view;m.desk.tab_from=side;m.audio_feedback.sound(m,"ui_page",-9.0);paper.reset()
static func press(m,pos: Vector2) -> void:
	if m.set_rects.is_empty(): return
	if m.reset_confirm:
		if m.set_rects.get("no",Rect2()).has_point(pos) or m.set_rects.close.has_point(pos) or not m.set_rects.panel.has_point(pos): m.play("ui");m.reset_confirm=false
		elif m.set_rects.get("yes",Rect2()).has_point(pos): m.reset_progress()
		return
	if m.set_rects.close.has_point(pos): m.play("ui");m.settings_open=false;m.set_view="main";m._save_set();return
	if m.set_rects.has("back") and m.set_rects.back.has_point(pos): go(m,"main",-1);return
	if m.desk.press(m,pos): return
	if not m.set_rects.panel.has_point(pos): m.settings_open=false;m.set_view="main";m._save_set();return
	if m.set_view=="lab":
		for i in m.set_rects.grants.size():
			if m.set_rects.grants[i].has_point(pos):
				var b:Rect2=m.set_rects.grants[i];if grant(m,GRANTS[i]): m.desk.blast(m,b.position+Vector2(22,26),"star",0.9);m.audio_feedback.sound(m,"ui_gear",-8.0);pops.append({"p":b.get_center()+Vector2(0,-6),"text":"비웠어요!" if GRANTS[i].what=="dia_off" else "받았어요!","t0":m.ui_clock});m.desk.spin(3.0)
				return
		for key in ["try_on","try_up","try_again"]:
			if m.set_rects.get(key,Rect2()).has_point(pos): trial_press(m,key);return
		if m.set_rects.lab.has_point(pos):
			if m.rooms.active: m.rooms.leave(m)
			m.audio_feedback.sound(m,"click",-14);m.lab.open(m)
		elif m.set_rects.door.has_point(pos): m.settings_open=false;m.set_view="main";m._save_set();m.rooms.try_out(m)
		return
	if m.set_view!="main": return
	for key in ["slider","music_slider"]:
		if m.set_rects[key].has_point(pos): m.slider_kind="sfx" if key=="slider" else "music";m.slider_drag=true;m._slider_set(pos.x);return
	for i in m.set_rects.vibs.size():
		if m.set_rects.vibs[i].has_point(pos):
			m.SET.vib_level=i;m.SET.vib=i>0;m._save_set();vib_t=m.ui_clock;m.play("ui");m.desk.spin(i*0.9)
			m.vib_queue.clear();m.vib_wait=0.0
			if m.SET.vib: m.buzz([70])
			else: Input.vibrate_handheld(0)
			return
	if m.set_rects.tut.has_point(pos): go(m,"book")
	elif m.set_rects.license.has_point(pos): go(m,"license")
	elif m.set_rects.trial.has_point(pos): go(m,"lab")
	elif m.set_rects.reset.has_point(pos): m.reset_confirm=true;m.audio_feedback.sound(m,"click",-10)
	elif m.set_rects.intro.has_point(pos): m.settings_open=false;m._save_set();m.start_intro()
## 막대가 움직였을 때: 5% 눈금을 넘을 때마다 딸깍, 벽의 톱니도 그만큼 돈다
static func slid(m,was: float) -> void:
	var now:=float(m.SET[m.slider_kind]);m.desk.spin((now-was)*22.0)
	if floori(now*20.0+0.001)!=floori(was*20.0+0.001) or (now<=0.0 and was>0.0): m.audio_feedback.sound(m,"ui_tick",-7.0,0.86+now*0.34)
static func input_event(m,e: InputEvent) -> void: paper.input(m,e,func(p): press(m,p))
