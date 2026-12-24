extends Node2D
# Decorative only: no capture targets, collision, sonar, RNG, economy or save state.
var environment:RefCounted
var kind:=""
const CLEAR_CENTER:=Rect2(160,800,220,370)
func safe_position(p:Vector2)->Vector2:
	if CLEAR_CENTER.has_point(p):p.x=118 if p.x<270 else 422
	return p
func bubble_position(i:int,t:float)->Vector2:
	var x:float=(70 if i%2==0 else 466)+sin(i*2.17+t*.37)*18+(i%3)*8
	return Vector2(x,1238-fposmod(i*43.7+t*(6+i%5),555))
func _draw()->void:
	if environment==null:return
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*2)
	var t:float=environment.elapsed
	if kind=="fish":draw_schools(t)
	elif kind=="bubbles":
		for i in 28:
			environment.Times.bubble(self,bubble_position(i,t),i%4>1,environment.dot,Color(.84,.62,1,.40+.14*sin(t*.6+i)))
	elif kind=="motes":
		for i in 38:
			var p:=safe_position(Vector2(fposmod(i*163.1+sin(t*.13+i)*7,520)+10,690+fposmod(i*89.3-t*.8,530)))
			var a:float=.12+.11*sin(t*.8+i*2.7)
			draw_rect(Rect2(p.round(),Vector2.ONE*(1 if i%6 else 2)),Color(.75,.53,1,a))
	elif kind=="jellies":
		for i in 3:
			var p:=Vector2([95,447,125][i]+sin(t*.18+i)*9,[865,1018,1168][i]+sin(t*.4+i)*6)
			var wide:int=[4,5,3][i]+int(sin(t*1.2+i)>.55);var cells:=[];var rim:=[]
			for row in 4:   # 갓: 위가 좁은 도트 네 줄
				var half:int=wide-[3,1,0,0][row]
				for x in range(-half,half+1):(rim if row==3 or absi(x)==half else cells).append([x,row-3])
			for strand in 4:   # 물결 따라 휘는 다리
				for j in range(1,8+strand%2*3):cells.append([roundi((strand-1.5)*wide*.5+sin(t*.9+j*.5+strand)*j*.22),j])
			environment.Times.dots(self,p,environment.dot,cells,Color(.70,.48,.96,.34));environment.Times.dots(self,p,environment.dot,rim,Color(.92,.76,1,.50))
func draw_schools(t:float)->void:   # 멀리 지나가는 물고기 떼. 물고기 그림을 줄여 쓰면 군데군데 끊겨 보여 도트로 찍는다
	for school in 3:
		var origin:=Vector2([240,440,86][school]+sin(t*.055+school)*24,[740,916,1107][school]+sin(t*.13+school)*5)
		var way:int=1 if cos(t*.055+school)>0 else -1;var a:float=.56 if school==0 else .44
		for i in [10,7,6][school]:
			var p:=safe_position(origin+Vector2((i%5-2)*17,(i/5)*16+sin(i*2.8+t*.8)*4))
			var long:int=2+i%3;var flick:int=int(sin(t*5.0+i*1.9)>.4);var back:=[];var belly:=[]
			for x in range(-long,long+2):belly.append([x*way,0])
			for x in range(1-long,long):back.append([x*way,-1]);belly.append([x*way,1])
			for k in range(1,3 if school==0 else 2):back.append([-(long+k)*way,-k+flick]);belly.append([-(long+k)*way,k+flick-1 if flick and k==1 else k])
			environment.Times.dots(self,p,environment.dot,back,Color(.46,.62,1,a));environment.Times.dots(self,p,environment.dot,belly,Color(.90,.74,1,a))
