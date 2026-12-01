extends Node2D
## 5번 낚시터 천장 형광등: 깜박임과 전기 스파크. 배경(plate) 원본 좌표 위에 그린다.
const LAMPS:=[Rect2(569,272,130,23),Rect2(600,378,80,13),Rect2(619,457,54,8),Rect2(625,498,42,6)]
var t:=0.0
var next_burst:=1.5
var flick:=[0.0,0.0,0.0,0.0]
var flash:=[0.0,0.0,0.0,0.0]
var sparks:Array=[]
func _init()->void:name="OfficeLights"
func dim(i:int)->float:
	if float(flick[i])<=0.0:return 0.0
	return 1.0 if posmod(sin(floor(t*26.0)+float(i)*5.1)*437.58,1.0)>0.42 else 0.0
func glow_level()->float:return 1.0-0.55*dim(1)
func burst(i:int)->void:
	var r:Rect2=LAMPS[i];flick[i]=randf_range(0.3,0.55);flash[i]=1.0
	var k:float=maxf(0.6,r.size.x/90.0)
	for n in randi_range(8,13):
		sparks.append({"p":Vector2(randf_range(r.position.x+4.0,r.end.x-4.0),r.end.y-2.0),"v":Vector2(randf_range(-170.0,170.0)*k,randf_range(-90.0,260.0)),"life":randf_range(0.3,0.7),"max":0.7})
func update(dt:float)->void:
	t+=dt;next_burst-=dt
	if next_burst<=0.0:
		next_burst=randf_range(1.8,4.5);burst(randi()%LAMPS.size())
	for i in LAMPS.size():
		flick[i]=maxf(0.0,float(flick[i])-dt);flash[i]=maxf(0.0,float(flash[i])-dt*6.0)
		if flick[i]<=0.0 and randf()<dt*0.18:flick[i]=randf_range(0.12,0.4)
	for s in sparks:
		s.v.y+=1500.0*dt;s.p+=s.v*dt;s.life-=dt
	sparks=sparks.filter(func(s):return s.life>0.0)
	queue_redraw()
func _draw()->void:
	for i in LAMPS.size():
		var r:Rect2=LAMPS[i]
		if dim(i)>0.5:draw_rect(r.grow(3.0),Color(0.30,0.23,0.03,0.72))
		if float(flash[i])>0.0:draw_rect(r.grow(6.0*float(flash[i])),Color(1.0,0.97,0.78,0.5*float(flash[i])))
	for s in sparks:
		var a:float=clampf(s.life/0.35,0.0,1.0)
		var col:Color=Color(1.0,0.96,0.7,a) if s.life>0.25 else Color(1.0,0.72,0.28,a)
		draw_line(s.p,s.p-s.v*0.025,Color(col.r,col.g,col.b,col.a*0.6),3.0)
		draw_rect(Rect2(s.p-Vector2(2,2),Vector2(5,5)),col)
