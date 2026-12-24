extends Node2D
var environment:RefCounted
var kind:=""
var rocks:Array[Texture2D]=[]
func _draw()->void:
	if environment==null:return
	var t:float=environment.elapsed
	if kind=="rocks":
		if rocks.is_empty():
			for i in 4:rocks.append(load("res://art/bg/spots/3_rock_%d.png"%i))
		for i in 4:
			var center:=Vector2([150,770,560,430][i],[770,800,940,830][i]+sin(t*.75+i)*9)
			var size:Vector2=rocks[i].get_size()*4.0
			draw_texture_rect(rocks[i],Rect2(((center-size/2)/2.0).round()*2.0,size),false,environment.tint())
	elif kind=="surface":
		var line:Color=environment.Times.pick(environment.hour,[Color(1,.82,.92),Color(.90,.86,1),Color(1,.62,.52),Color(.66,.44,1)])
		for band in 6:
			var pts:=PackedVector2Array()
			for x in range(0,1097,16):pts.append(Vector2(x,environment.WATER_Y+band*9+roundf(sin(x*.018+t*1.8+band)*3+cos(x*.031-t*.9)*2)))
			draw_polyline(pts,Color(line,.44 if band==0 else .12),2,false)
	elif kind=="foam":
		var x:float=environment.map_rect.size.x/environment.SOURCE.x
		var b:float=environment.bob_offset()/maxf(.001,x)
		for i in 10:
			var p:=Vector2(i*40,environment.WATER_Y+sin(t*2+i*.8)*3)
			draw_line(p,p+Vector2(19+sin(t+i)*6,0),Color(.88,.74,1,.34),2,false)
		# Light is attached to the boat, with the same displacement as its deck.
		var lamp:=Vector2(140,environment.DECK_Y-306+112+b)
		for r in [35.0,22.0,11.0]:draw_circle(lamp,r,Color(1,.65,.30,.025),false,-1,false)
