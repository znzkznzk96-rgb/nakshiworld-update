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
	for n in randi_range(2,4):
		var a:float=randf_range(0.25,PI-0.25)+(PI if randf()<0.2 else 0.0)
		sparks.append({"arc":true,"o":Vector2(randf_range(r.position.x+6.0,r.end.x-6.0),r.end.y-1.0),"a":a,"len":randf_range(12.0,30.0)*k,"seed":randi(),"life":randf_range(0.07,0.16),"max":0.16})
	for n in randi_range(2,4):
		sparks.append({"arc":false,"p":Vector2(randf_range(r.position.x+4.0,r.end.x-4.0),r.end.y),"v":Vector2(randf_range(-40.0,40.0)*k,randf_range(-10.0,50.0)),"life":randf_range(0.18,0.35),"max":0.35})
func update(dt:float)->void:
	t+=dt;next_burst-=dt
	if next_burst<=0.0:
		next_burst=randf_range(1.8,4.5);burst(randi()%LAMPS.size())
	for i in LAMPS.size():
		flick[i]=maxf(0.0,float(flick[i])-dt);flash[i]=maxf(0.0,float(flash[i])-dt*6.0)
		if flick[i]<=0.0 and randf()<dt*0.18:flick[i]=randf_range(0.12,0.4)
	for s in sparks:
		s.life-=dt
		if not s.arc:
			s.v.y+=500.0*dt;s.p+=s.v*dt
	sparks=sparks.filter(func(s):return s.life>0.0)
	queue_redraw()
func _draw()->void:
	for i in LAMPS.size():
		var r:Rect2=LAMPS[i]
		if dim(i)>0.5:draw_rect(r.grow(3.0),Color(0.30,0.23,0.03,0.72))
		if float(flash[i])>0.0:draw_rect(r,Color(1.0,0.98,0.88,0.22*float(flash[i])))
	for s in sparks:
		if s.arc:
			var pts:=PackedVector2Array();var d:=Vector2.from_angle(s.a);var nrm:=Vector2(-d.y,d.x)
			var step:int=int(t*30.0)
			for q in 5:
				var f:float=float(q)/4.0
				var jit:float=0.0 if q==0 else (posmod(sin(float(s.seed%97)+float(q)*12.9+float(step)*4.1)*437.58,1.0)-0.5)*9.0
				pts.append(s.o+d*s.len*f+nrm*jit)
			var k:float=clampf(s.life/0.08,0.0,1.0)
			draw_polyline(pts,Color(1.0,0.9,0.45,0.28*k),4.0,true)
			draw_polyline(pts,Color(1.0,0.99,0.88,0.95*k),1.6,true)
		else:
			var a:float=clampf(s.life/0.15,0.0,1.0)
			draw_circle(s.p,1.4,Color(1.0,0.85,0.45,a))
