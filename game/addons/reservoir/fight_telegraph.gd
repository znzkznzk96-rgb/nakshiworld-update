extends RefCounted
# Presentation-only cues except the explicitly approved 0.35 fight-second spike warning.
const CORAL := Color("ff716a")
const LIME := Color("cdff54")
const VIOLET := Color("de9aff")
const BLUE := Color("6ac4ff")
const BORDER := Color("101522")
const EMPTY := Color("29303d")
const SIZE := 13
const SPIKE_WARNING := 0.55
const PERFECT_WINDOW := 0.25
const SUCCESS_FLASH_DURATION := 0.30
const MOVES := preload("res://addons/reservoir/moves.gd")
const MOTION := preload("res://addons/reservoir/fish_motion.gd")
const WARN_SHAPE := {"w_sulk":"clamp","w_circle":"cycle","w_thrash":"zigzag","w_glitch":"disc","w_skim":"wave","w_clone":"clones","w_hop":"wave","w_gather":"burst","w_tug":"clamp","w_shake":"zigzag","w_sand":"disc"}
# 지금 손이 할 일을 큰 글자로 알려 준다. 전조 때는 곧 할 일, 동작 때는 지금 할 일
const WORDS := {"tell":"떼!","run":"떼고 버텨!","turn":"꾹 감아!","charge":"꾹 감아!","nose":"떼!","dive":"떼고 버텨!","rise":"떼!","jump":"떨어지면 탭!","w_sulk":"톡톡 감아!","w_circle":"다가오면 감아!","w_thrash":"떼!","w_glitch":"멈추면 감아!","w_skim":"떼!","skim":"떼고 버텨!","w_clone":"줄을 봐!","clone":"줄을 봐!","beat":"박자에 탭!","storm":"연타!","w_hop":"떨어질 때 탭!","hop":"떨어질 때 탭!","w_gather":"꾹 감아!","w_tug":"초록 칸에!","tug":"초록 칸에!","w_shake":"화살표 쪽 탭!","w_sand":"반짝일 때 탭!","feint":"속임수! 감아!","tired":"연타로 당겨!"}
const WARNINGS := {"tell":"right","turn":"left","nose":"down","rise":"up"}
var behavior := ""
var duration := 1.0
var started := 0.0
var previous_reel := false
var reel_until := -1.0
var reel_used := true
var cancel_until := -1.0
var flash_until := -1.0
var success_count := 0
var icon_bounds := Rect2()
var mask_cache := {}

func reset() -> void:
	behavior="";duration=1;started=0;previous_reel=false;reel_until=-1;reel_used=true;cancel_until=-1;flash_until=-1;icon_bounds=Rect2()

func can_reel(m) -> bool: return preload("res://addons/reservoir/moves.gd").want(m.S)=="hold" or (str(m.S.get("beh",""))=="sulk" and float(m.S.get("holdT",0))<0.45)

func note_behavior(m) -> void:
	var next: String=str(m.S.get("beh",""))
	if next==behavior: return
	var old: String=behavior
	behavior=next;duration=maxf(0.001,float(m.S.get("bt",1)));started=m.clock
	if old=="tell" and next=="swim": cancel_until=m.clock+0.12
	# A chained warning never opens a misleading reeling ring.
	if next in ["swim","rest"] and old not in ["","swim","rest","charge"]:
		reel_until=m.clock+PERFECT_WINDOW;reel_used=false
	if next=="charge": reel_until=-1;reel_used=true
	previous_reel=can_reel(m)

func observe(m) -> void:
	note_behavior(m)
	var now: bool=can_reel(m)
	if now and not previous_reel and str(m.S.get("beh","")) not in ["charge","tug"]:      # 줄다리기는 손을 계속 바꾸는 몸짓이라 바꿀 때마다 판정을 주지 않는다
		reel_until=m.clock+PERFECT_WINDOW;reel_used=false
	previous_reel=now

func ring(m) -> Dictionary:
	if not can_reel(m) or str(m.S.get("beh","")) in ["charge","tug"]: return {}
	if float(m.S.get("landUntil",0))>0 and m.clock<=float(m.S.landUntil) and not bool(m.S.get("jumpUsed",false)):
		return {"until":float(m.S.landUntil),"length":0.5,"kind":"landing"}
	if float(m.S.get("skimEnd",0))>0 and m.clock<=float(m.S.skimEnd) and not bool(m.S.get("skimUsed",false)):
		return {"until":float(m.S.skimEnd),"length":0.4,"kind":"skim"}
	if not reel_used and m.clock<=reel_until: return {"until":reel_until,"length":PERFECT_WINDOW,"kind":"resume"}
	return {}

func on_press(m, fresh: bool) -> bool:
	if not fresh or str(m.S.get("phase",""))!="fight": return false
	var window: Dictionary=ring(m)
	if window.is_empty() or reel_used and flash_until>=m.clock: return false
	if m.power.on(m) and m.power.finger and window.kind!="landing": return false   # 전동릴에서 누르는 것은 멈추는 것이다
	# Landing/skim retain their existing reward windows; this adds no new reward.
	if window.kind=="resume": m.move_judge(m.move_judge_tier((float(window.until)-m.clock)/float(window.length)),"resume")
	reel_used=true;reel_until=-1;flash_until=m.clock+SUCCESS_FLASH_DURATION;success_count+=1
	m.audio_feedback.sound(m,"record",-19.0,1.3)
	return true

func sample(m) -> Dictionary:
	if str(m.S.get("phase",""))!="fight": return {}
	var b: String=str(m.S.get("beh",""))
	var bt: float=float(m.S.get("bt",0))
	if float(m.S.get("spikeWarn",0))>0:
		return cue("bolt",CORAL,1.0-float(m.S.spikeWarn)/SPIKE_WARNING,"down")
	if float(m.S.get("spike",0))>0: return {}
	if b=="beat" or b=="storm":
		# 리듬 몸짓 전조: 파랑. 시작 직후 준비 구간에서만 뜨고, 본 동작에서는 링/숫자가 이어받는다.
		var lead:float=0.9 if b=="beat" else 0.7
		var el:float=float(m.rhythm.elapsed(m)) if b=="beat" else float(m.rhythm.storm_elapsed(m))
		if b=="beat": return cue("disc",BLUE,el/lead,"center") if el<lead else {}
		# 폭풍 연타: 박자(원)와 다른 번쩍 모양. 준비는 파랑, 연타 구간은 연두로 계속 떠 있고 탭마다 차오른다
		if el<lead: return cue("burst",BLUE,el/lead,"center")
		return {} if bool(m.S.get("stormDone",false)) else cue("burst",CORAL if float(m.S.get("stormStop",0.0))>0 else LIME,float(m.S.get("stormG",0.0)),"center")
	if WARN_SHAPE.has(b): return cue(WARN_SHAPE[b],MOTION.signal_color(m.S),1.0-bt/maxf(duration,0.001),"center" if b in ["w_gather","w_sand"] else ("radial" if b=="w_circle" else "right"))
	match b:
		"hop": return cue("ring",BLUE,MOVES.hop_step(m.S,float(m.S.get("hopT",0))).y,"radial")
		"gather":
			var g: float=float(m.S.get("gaT",0))/MOVES.gather_end(m.S)
			return cue("burst",LIME if g<0.95 else CORAL,g,"center") if g<1.15 else {}
		"tug": return cue("clamp",LIME if absf(float(m.S.get("tension",0))-MOVES.tug_center(m.S))<=MOVES.tug_half(m.S) else CORAL,float(m.S.get("tugT",0))/MOVES.tug_span(m.S),"right")
		"shake": return {} if bool(m.S.get("shDone",true)) else cue("left" if int(m.S.get("shSide",1))<0 else "right",BLUE,float(m.S.get("shT",0))/MOVES.sway(m.S),"right")
		"sand": return cue("disc",BLUE,1.0-bt/MOVES.glint(m.S),"center") if float(m.S.get("saT",0))>=float(m.S.get("saAt",1)) else {}
		"feint": return cue("right",VIOLET,MOTION._span(m.S),"right")
		"tired": return cue("burst",BLUE,1.0-bt/MOVES.TIRED,"center")
	if WARNINGS.has(b):
		return cue(WARNINGS[b],LIME if b=="turn" else CORAL,1.0-bt/maxf(duration,0.001),WARNINGS[b])
	if b=="clone":
		# One group mark, never a mark over just the real fish.
		return cue("clones",VIOLET,float(m.S.get("cloneT",0))/0.3,"right") if float(m.S.get("cloneT",0))<0.3 else {}
	if m.clock<cancel_until: return cue("cancel",Color("bec9d5"),1.0-(cancel_until-m.clock)/0.12,"right")
	if b=="sulk": return cue("clamp",LIME if can_reel(m) else CORAL,clampf(float(m.S.get("holdT",0))/0.45,0,1),"down")
	if b=="circle": return cue("cycle",LIME if can_reel(m) else CORAL,fposmod(float(m.S.get("circA",0)),PI)/PI,"radial")
	if b=="thrash":
		var a: float=float(m.S.get("thT",0))*(9.0+4.0*float(m.S.get("F",0)))
		return cue("zigzag",LIME if can_reel(m) else CORAL,(sin(a)+1.0)*0.5,"right")
	if b=="glitch": return cue("zigzag" if MOVES.glitching(m.S) else "disc",LIME if can_reel(m) else CORAL,fposmod(float(m.S.get("glT",0)),MOVES.glitch_span(m.S))/MOVES.glitch_span(m.S),"right")
	if b=="skim": return cue("wave",CORAL,1.0-bt/maxf(duration,0.001),"right")
	var window: Dictionary=ring(m)
	if not window.is_empty(): return cue("ring",LIME,1.0-(float(window.until)-m.clock)/float(window.length),"radial")
	return {}

func word(m) -> String: return m.power.say(m,_word(m))
func _word(m) -> String:
	if str(m.S.get("phase",""))!="fight": return ""
	var b: String=str(m.S.get("beh",""))
	if float(m.S.get("spikeWarn",0))>0 or float(m.S.get("spike",0))>0: return "잠깐 떼!"
	if float(m.S.get("landUntil",0))>m.clock and not bool(m.S.get("jumpUsed",true)): return "지금 탭!"
	if b=="swim" and m.S.get("tut",false): return "꾹 감아!"
	match b:
		"rest": return "지금 감아!"
		"sulk": return "톡톡! %d/%d"%[mini(MOVES.pumps_needed(m.S),int(m.S.get("pumps",0))),MOVES.pumps_needed(m.S)]
		"circle": return "감아!" if MOVES.near(m.S) else "떼!"
		"thrash": return "떼!" if MOVES.thrashing(m.S) else "감아!"
		"glitch": return "떼!" if MOVES.glitching(m.S) else "감아!"
		"storm":
			if float(m.S.get("stormStop",0.0))>0: return "멈춰!"
			if sample(m).is_empty(): return ""
		"beat": if sample(m).is_empty(): return ""
		"hop": if absf(MOVES.hop_gap(m.S,float(m.S.get("hopT",0))))<=0.2: return "탭!"
		"gather": return "" if float(m.S.gaT)>MOVES.gather_end(m.S)+0.3 else ("떼!!" if float(m.S.gaT)>=MOVES.gather_end(m.S)-0.12 else "꾹 감다가…")
		"shake": return "" if bool(m.S.get("shDone",true)) else ("왼쪽 탭!" if int(m.S.shSide)<0 else "오른쪽 탭!")
		"sand": return "지금 탭!" if float(m.S.saT)>=float(m.S.saAt) else "기다려…"
	return WORDS.get(b,"")

func cue(shape: String, color: Color, progress: float, direction: String) -> Dictionary:
	return {"shape":shape,"color":color,"progress":clampf(progress,0,1),"direction":direction}

func contains(shape: String, x: int, y: int) -> bool:
	var p:=Vector2(x,y)
	var center:=Vector2(6,6)
	match shape:
		"left": return contains("right",12-x,y)
		"up": return contains("right",12-y,x)
		"down": return contains("right",y,12-x)
		"right": return (x>=1 and x<=6 and y>=4 and y<=8) or (x>=6 and x<=11 and absi(y-6)<=11-x)
		"wave": return (y<9 and contains("right",x,y+2)) or (y>=10 and y<=11 and x>=1 and x<=11 and (x+y)%4<2)
		"bolt": return Geometry2D.is_point_in_polygon(p,PackedVector2Array([Vector2(5,0),Vector2(10,0),Vector2(7,5),Vector2(11,5),Vector2(3,12),Vector2(5,7),Vector2(1,7)]))
		"ring": return p.distance_to(center)>=3.5 and p.distance_to(center)<=5.7
		"cycle": return (p.distance_to(center)>=3.6 and p.distance_to(center)<=5.6 and not (y in [5,6,7])) or (x>=9 and y>=4 and y<=7 and x+y<=16) or (x<=3 and y>=5 and y<=8 and x+y>=8)
		"disc": return p.distance_to(center)<=5.8
		"burst": return (x==6 and absi(y-6)<=6) or (y==6 and absi(x-6)<=6) or (absi(x-6)==absi(y-6) and absi(x-6)<=4) or (absi(x-6)<=1 and absi(y-6)<=1)
		"clamp": return x>=1 and x<=11 and (y in [2,3,9,10] or (y in [4,8] and x%3!=0))
		"zigzag":
			for i in 3:
				var a:=Vector2(i*4,7);var b:=Vector2(i*4+2,3);var c:=Vector2(i*4+4,7)
				if Geometry2D.get_closest_point_to_segment(p,a,b).distance_to(p)<=1.4 or Geometry2D.get_closest_point_to_segment(p,b,c).distance_to(p)<=1.4: return true
		"clones":
			for i in 3:
				var yy:int=y-i*4
				var xx:int=x-(2 if i==1 else 0)
				if yy in [0,2] and (xx>=3 and xx<=7 or xx==10): return true
				if yy==1 and xx>=2 and xx<=10: return true
	return false

func mask(shape: String) -> Array:
	if mask_cache.has(shape): return mask_cache[shape]
	var points:Array=[]
	for y in SIZE:
		for x in SIZE:
			if contains(shape,x,y): points.append(Vector2i(x,y))
	mask_cache[shape]=points
	return points

func filled(p: Vector2i, progress: float, direction: String) -> bool:
	if progress<=0: return false
	if progress>=1: return true
	match direction:
		"left": return float(12-p.x)/12.0<=progress
		"up": return float(12-p.y)/12.0<=progress
		"down": return float(p.y)/12.0<=progress
		"center":
			# 가장자리 한 바퀴는 동시에 채워서 모서리 픽셀이 하나씩 남지 않게 한다
			var dc:float=Vector2(p).distance_to(Vector2(6,6))
			return (5.9 if dc>=5.1 else dc)/5.9<=progress*1.12
		"radial": return fposmod(atan2(p.y-6,p.x-6)+PI*0.5,TAU)/TAU<=progress
	return float(p.x)/12.0<=progress

func paint(m, data: Dictionary, origin: Vector2) -> void:
	if data.is_empty(): return
	var shape: String=data.shape
	if shape=="cancel":
		for p in [Vector2(1,1),Vector2(10,2),Vector2(2,10),Vector2(10,10)]:
			m._fish_effect_rect(Rect2(origin+p,Vector2.ONE),Color(data.color,1.0-float(data.progress)))
		return
	var points:Array=mask(shape)
	var color: Color=data.color
	for p in points:
		var pos:=Vector2(p)
		if shape=="clamp": pos.y+=roundf(float(data.progress)*2)*(1 if pos.y<6 else -1)
		m._fish_effect_rect(Rect2(origin+pos-Vector2.ONE,Vector2(3,3)),BORDER)
	for p in points:
		var at:=Vector2i(p)
		var edge: bool=not contains(shape,at.x-1,at.y) or not contains(shape,at.x+1,at.y) or not contains(shape,at.x,at.y-1) or not contains(shape,at.x,at.y+1)
		var active:bool=filled(at,float(data.progress),data.direction)
		var ink:Color=color
		if shape=="cycle":
			ink=LIME if at.y<6 else CORAL
			active=(at.y<6 if color==LIME else at.y>=6) and filled(at,float(data.progress),"right")
		var c:Color=ink if active else ink.darkened(0.76)
		if edge:
			var outer:bool=shape not in ["ring","cycle"] or Vector2(at).distance_to(Vector2(6,6))>=5.0
			if active:c=ink.lerp(Color.WHITE,0.35)
			elif outer:c=ink.lerp(Color.WHITE,0.12).darkened(0.15)
		var pos:=Vector2(at)
		if shape=="clamp": pos.y+=roundf(float(data.progress)*2)*(1 if pos.y<6 else -1)
		m._fish_effect_rect(Rect2(origin+pos,Vector2.ONE),c)

func layout(m, center: Vector2, body_length: float, group: bool=false, hud_override: Vector2=Vector2.INF) -> Dictionary:
	var data: Dictionary=sample(m)
	var hud:Vector2=m.S.get("tensionHud",m._tension_anchor(center,m._fight_fish_scale(float(m.S.get("lf",1))),body_length))
	if hud_override!=Vector2.INF:hud=hud_override
	# 안내판(그림+글자)은 게이지 바로 위에 붙인다. 화면 위쪽이라 자리가 없으면 옆으로 비켜 앉는다
	var say:String=word(m)
	var h:=hud.round()
	var width:float=(15.0 if not data.is_empty() else 0.0)+(ceilf(m._text_w(say,12))+8.0 if say!="" else 0.0)
	var badge:bool=int(m.S.get("grade",0))>0
	var badge_left:bool=h.x>=16
	var strip:float=5.0 if say!="" and has_strip(m) else 0.0      # 글자 위 얇은 줄: 몸짓 단계와 손을 바꿀 때
	if strip>0: width=maxf(width,44.0)
	var place:=Vector2(h.x+22.0-width*0.5,h.y-21.0-strip)
	if place.y<m.top_y+66-m.oy:
		place=Vector2(h.x+47.0+(15.0 if badge and not badge_left else 0.0),h.y-3.0)
		if place.x+width>m.VW-2:place.x=h.x-width-3.0-(15.0 if badge and badge_left else 0.0)
	place.x=clampf(place.x,2.0,maxf(2.0,m.VW-width-2.0));place=place.round()
	var hud_rect:=Rect2(hud,Vector2(44,8)).grow(2)
	return {"data":data,"word":say,"strip":strip,"anchor":place+Vector2(1,1+strip),"bounds":Rect2(place,Vector2(width,15+strip)) if width>0 else Rect2(),"hud":hud_rect}

## 단계 줄이 붙는 때: 몸짓을 하는 동안과 그 전조. 헤엄·빈틈·연습 때는 없다
static func has_strip(m) -> bool:
	var key:String=MOVES.lesson_key(str(m.S.get("beh","")))
	return not m.S.get("tut",false) and float(m.S.get("spikeWarn",0))<=0 and float(m.S.get("spike",0))<=0 and MOVES.UNLOCK.has("run" if key=="tell" else key)
## 점 세 개는 단계. 손을 바꾸는 전조에는 흰 칸이 흘러가 금색 끝에 닿을 때가 가장 높은 판정이다
func draw_strip(m, r: Rect2) -> void:
	var tier:int=int(m.S.get("tier",1));var ink:Color=[Color("b9f27c"),Color("ffc24a"),Color("ff6a55")][clampi(tier,1,3)-1]
	for i in 3: m._ui_rect(Rect2(r.position+Vector2(i*4,0),Vector2(3,3)),ink if i<tier else Color("3a4356"))
	if str(m.S.beh) not in ["tell","turn","nose","rise","w_skim"]: return
	var bar:=Rect2(r.position+Vector2(14,0),Vector2(r.size.x-14,3));var span:float=maxf(0.01,float(m.S.get("warningDuration",1.0)))
	var gold:float=roundf(bar.size.x*minf(1.0,0.2/span));var pale:float=roundf(bar.size.x*minf(1.0,0.42/span))
	m._ui_rect(bar,Color("3a4356"));m._ui_rect(Rect2(bar.end.x-pale,bar.position.y,pale,3),Color("8d7a45"));m._ui_rect(Rect2(bar.end.x-gold,bar.position.y,gold,3),Color("ffd24a"))
	m._ui_rect(Rect2(roundf(bar.position.x+(bar.size.x-2)*clampf(1.0-float(m.S.bt)/span,0,1)),bar.position.y-1,2,5),Color.WHITE)

func draw(m, center: Vector2, body_length: float, group: bool=false) -> void:
	m.drawing_telegraph=true
	icon_bounds=Rect2()
	var geometry:Dictionary=layout(m,center,body_length,group)
	var data:Dictionary=geometry.data
	var anchor:Vector2=geometry.anchor

	icon_bounds=geometry.bounds
	if geometry.word!="":
		var ink:Color=data.get("color",MOTION.signal_color(m.S));var plate:Rect2=geometry.bounds;var shift:=Vector2(0,m.oy)
		var hurry:bool=float(data.get("progress",0.0))>0.72 and fposmod(m.clock*9.0,1.0)<0.5      # 터지기 직전에는 판이 깜빡인다
		m._ui_rect(Rect2(plate.position+shift+Vector2(-1,-1),plate.size+Vector2(2,2)),ink if not hurry else Color.WHITE)
		m._ui_rect(Rect2(plate.position+shift,plate.size),BORDER)
		m._text(geometry.word,Vector2(plate.end.x-ceilf(m._text_w(geometry.word,12))*0.5-4.0,plate.position.y+12.0+geometry.strip+m.oy),12,Color.WHITE if hurry else ink.lerp(Color.WHITE,0.35),true,120)
		if geometry.strip>0: draw_strip(m,Rect2(plate.position+shift+Vector2(2,1),Vector2(plate.size.x-4,4)))
	if not data.is_empty():
		paint(m,data,anchor)
	if flash_until>m.clock:
		draw_success(m,m.fish_mouth,1.0-(flash_until-m.clock)/SUCCESS_FLASH_DURATION,false)
	m.drawing_telegraph=false

# One deterministic pixel renderer shared by play and encyclopedia. No RNG or state writes.
func success_pixels(progress:float) -> Array:
	var t:float=clampf(progress,0,1)
	var pixels:Array=[]
	if t>=1:return pixels
	var fade:float=1.0-t
	var white:Color=Color(1,1,1,fade)
	var lime:Color=Color(LIME,fade*0.85)
	# A sharp star first, then a broken expanding diamond and six short sparks.
	if t<0.55:
		var arm:int=3 if t<0.25 else 2
		pixels.append([Rect2(-arm,0,arm*2+1,1),white])
		pixels.append([Rect2(0,-arm,1,arm*2+1),white])
		pixels.append([Rect2(-1,-1,3,3),Color("f5ffd5")*Color(1,1,1,fade)])
	var radius:int=4+int(t*6)
	for side in 4:
		for step in radius:
			if t>0.55 and step%3==1:continue
			var point:Vector2=Vector2(step,-radius+step).rotated(side*PI/2).round()
			pixels.append([Rect2(point,Vector2.ONE),Color(0.9,1,0.94,fade*0.75)])
	for i in 6:
		var direction:Vector2=Vector2.from_angle(-PI/2+i*TAU/6)
		var point:Vector2=(direction*(5+t*7)).round()
		pixels.append([Rect2(point,Vector2.ONE),lime if i%2==0 else white])
		if t<0.5:pixels.append([Rect2(point-direction.round(),Vector2.ONE),white])
	return pixels

func draw_success(m,mouth:Vector2,progress:float,lesson:bool) -> void:
	for pixel in success_pixels(progress):
		var rect:Rect2=pixel[0];rect.position+=mouth.round()
		if lesson:m._ui_rect(rect,pixel[1])
		else:m._fish_effect_rect(rect,pixel[1])
