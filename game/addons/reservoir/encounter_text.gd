extends RefCounted
# Presentation only. Existing pre/fight timing and hook judgement are untouched.
const COLORS = [Color.WHITE,Color("9beaff"),Color("c4a0ff"),Color("ffd46d"),Color("ffa2db"),Color("ffb175")]
const TITLES = ["","레어 발견!","유니크 출현!","전설 출현!","신화 출현!","경고 · 주인 등장"]
const WARNINGS = ["","","특별한 기척","강력한 기척","심상치 않은 존재","거대한 기척이 다가온다"]
var debug := {}
func descriptor(grade: int,owner: bool=false) -> Dictionary:
	var level: int=5 if owner else clampi(grade,0,4)
	return {"level":level,"title":TITLES[level],"color":COLORS[level],"duration":3.0 if owner else 2.3 if level==4 else 1.8,"size":20 if level>=2 else 15,"sparkle":level,"warning":WARNINGS[level]}
func motion(age: float,index: int,level: int,duration: float) -> Dictionary:
	var enter: float=clampf((age-index*.025)/.20,0,1)
	var leave: float=smoothstep(duration-.3,duration,age)
	var shake: float=sin(age*34+index*.6)*maxf(0,1-age/.28)*maxi(0,level-2)*.7
	return {"alpha":enter*(1-leave),"offset":Vector2(shake,10*pow(1-enter,3)-8*leave+sin(age*5-index*.4)*maxi(0,level-1)*.35)}
func title(m,d: Dictionary,age: float,y: float) -> void:
	var value: String=d.title
	var total: float=m._text_w(value,d.size)
	var x: float=135-total*.5
	for i in value.length():
		var glyph: String=value.substr(i,1)
		var width: float=m._text_w(glyph,d.size)
		var step: Dictionary=motion(age,i,d.level,d.duration)
		var shimmer: float=pow(maxf(0,sin(age*4-i*.68)),6)*(.12+float(d.level)*.055)
		var color: Color=(d.color as Color).lerp(Color.WHITE,shimmer)
		color.a=step.alpha
		if d.level>=3:
			var halo: Color=Color(color,color.a*(.08+shimmer*.5))
			for offset in [Vector2(-1,0),Vector2(1,0),Vector2(0,-1),Vector2(0,1)]:
				m._text(glyph,Vector2(x,y)+step.offset+offset,d.size,halo,false,width+3,false)
		m._text(glyph,Vector2(x,y)+step.offset,d.size,color,false,width+3,true)
		x+=width
	debug={"title":value,"level":d.level,"age":age,"text_only":true,"bounds":Rect2(135-total*.5,y-22,total,30)}
## 출현 글자가 떠 있는 동안 그 아래 끝. 겨루기 글은 이보다 위로 올라가지 않는다
func floor_y(m) -> float:
	var d: Dictionary=descriptor(int(m.S.get("grade",0)));var age: float=m.clock-float(m.S.get("encounter_at",-9.0))
	return -INF if d.level==0 or age>=d.duration else m.top_y+[0,176,186,194,204][d.level]
func draw(m) -> void:
	if m.scene!="fish" or m.title_open or m.lesson_open or m.S.get("owner",false):return
	if m.S.phase not in ["pre","fight"] or m.S.get("judge","MISS")=="MISS":return
	var d: Dictionary=descriptor(int(m.S.get("grade",0)))
	var age: float=m.clock-float(m.S.get("encounter_at",m.clock- float(m.S.get("t",0))))
	if d.level==0 or age>=d.duration:return
	if m.S.phase=="fight" and m.S.has("tensionHud") and minf(m.S.tensionHud.y-3.0,m.fight_telegraph.icon_bounds.position.y if m.fight_telegraph.icon_bounds.size.x>0 else INF)+m.oy<floor_y(m):return   # 물고기가 튀어 올라 안내판이 닿으면 비켜 준다
	var y: float=clampf(m.top_y+166,m.top_y+135,m.get_viewport_rect().size.y-160)
	if d.level<2:title(m,d,age,y);return
	var show: float=smoothstep(0,.12,age)*(1-smoothstep(d.duration-.3,d.duration,age))
	band(m,d,age,y-7,show)
	big_title(m,d,age,y)
	m._text(d.warning,Vector2(135,y+[0,0,11,13,16][d.level]),11,Color(d.color.lerp(Color.WHITE,.45),smoothstep(.2,.4,age)*show),true,238,true)
# 유니크부터: 틀 없이 가로로 번지는 어둠을 깔아 어느 배경에서도 글씨가 읽히게 한다
const SCALE = [1.0,1.0,1.35,1.8,2.3]
func tone(d: Dictionary,age: float,i: int) -> Color:
	return Color.from_hsv(fposmod(age*.55+i*.11,1.0),.42,1.0) if d.level==4 else d.color
func band(m,d: Dictionary,age: float,cy: float,show: float) -> void:
	var left: float=-m.ox;var w: float=m.VW+m.ox*2
	if d.level==4:m._ui_rect(Rect2(left,0,w,m.get_viewport_rect().size.y),Color(.03,.01,.08,.5*show*(1-smoothstep(.7,1.3,age))))
	var half: float=[0,0,24,31,38][d.level]
	for i in 5:m._ui_rect(Rect2(left,cy-half+i*3,w,(half-i*3)*2),Color(.05,.03,.1,.17*show))
	if d.level<3:return
	# 전설·신화: 양옆에서 가운데로 모이는 빛줄
	var grow: float=1-pow(1-clampf(age/.3,0,1),3)
	for side in [-1,1]:
		var y: float=roundf(cy+side*(half-4))
		var len: float=w*grow
		m._ui_rect(Rect2(left if side<0 else left+w-len,y,len,1),Color(tone(d,age,0),.85*show))
		for i in 5 if d.level==3 else 9:
			var x: float=left+fposmod(i*61.0+side*age*(70+i*13),w)
			m._ui_rect(Rect2(roundf(x),y-1 if i%2 else y,3,1 if i%2 else 2),Color(tone(d,age,i+2).lerp(Color.WHITE,.5),show*grow))
func big_title(m,d: Dictionary,age: float,y: float) -> void:
	var font: Font=m.fonts[3];var sc: float=SCALE[d.level];var value: String=d.title
	var total: float=font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x*sc
	var x: float=135-total*.5
	for i in value.length():
		var glyph: String=value.substr(i,1)
		var width: float=font.get_string_size(glyph,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x*sc
		var step: Dictionary=motion(age,i,d.level,d.duration)
		# 글자가 크게 날아와 제자리에 박힌다
		var pop: float=1.0+.9*pow(1-clampf((age-i*.035)/.16,0,1),2)
		var at: Vector2=Vector2(x+width*.5*(1-pop),y+width*.18*(pop-1)-3)+step.offset
		var color: Color=tone(d,age,i);color.a=step.alpha
		var edge: Color=Color(.1,.03,.14,step.alpha)
		for o in [Vector2(-1,0),Vector2(1,0),Vector2(0,-1),Vector2(0,1),Vector2(1,2)]:
			m.text_items.append([font,at+o,glyph,HORIZONTAL_ALIGNMENT_LEFT,-1,16,edge,sc*pop])
		m.text_items.append([font,at,glyph,HORIZONTAL_ALIGNMENT_LEFT,-1,16,color.lerp(Color(1,1,1,color.a),.75*(1-clampf((age-.12-i*.035)/.3,0,1))),sc*pop])
		x+=width
	debug={"title":value,"level":d.level,"age":age,"text_only":false,"bounds":Rect2(135-total*.5,y-16*sc,total,22*sc)}
func draw_owner(m,name: String) -> void:
	var d: Dictionary=descriptor(0,true)
	var age: float=float(m.S.get("t",0))
	var y: float=m.top_y+165
	title(m,d,age,y)
	var a: float=smoothstep(.15,.4,age)*(1-smoothstep(2.7,3.0,age))
	m._text(name,Vector2(135,y+22),15,Color("fff0d1",a),true,236,true)
	m._text(d.warning,Vector2(135,y+40),10,Color("ffbd83",a*.9),true,236,true)
