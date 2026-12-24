extends Node2D
# All geometry uses the half-size 540x1320 production grid, displayed at exact 2x.
var environment:RefCounted
var kind:=""
const LIT:=[Color("ffdede"),Color("f4ecff"),Color("ffa67c"),Color("a266e6")]
const SHADE:=[Color("54488e"),Color("6a58cc"),Color("561664"),Color("1c1250")]
var banks:Array[Texture2D]=[]
func _ready()->void:
	if kind!="clouds" and kind!="clouds_front":return
	for i in 4:banks.append(load("res://art/bg/spots/3_bank_%d.png"%i))
	var mat:=ShaderMaterial.new();mat.shader=load("res://addons/reservoir/spot_cloud.gdshader");material=mat
func _draw()->void:
	if environment==null:return
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE*2)
	var t:float=environment.elapsed
	if kind=="sky":
		for i in 66:
			var p:=Vector2(fposmod(i*137.7,536),fposmod(i*79.3,470))
			var a:float=(.24+.20*sin(t*.6+i))*clampf((490-p.y)/200,0,1)
			draw_rect(Rect2(p,Vector2.ONE*(2 if i%11==0 else 1)),Color(.72,.55,1,a))
	elif kind=="clouds" or kind=="clouds_front":
		material.set_shader_parameter("lit",environment.Times.pick(environment.hour,LIT));material.set_shader_parameter("shade",environment.Times.pick(environment.hour,SHADE))
		# Separate cloud banks drift slowly without wrapping visibly within the shot.
		var positions:Array=[Vector2(-120,74),Vector2(155,203),Vector2(322,320),Vector2(-142,356)]
		for i in ([0,1] if kind=="clouds" else [2,3]):
			var p:Vector2=(positions[i]+Vector2(sin(t*.028+i*1.7)*22,sin(t*.05+i)*2)).round()
			draw_texture_rect(banks[i],Rect2(p,banks[i].get_size()*2.0),false,Color(1,1,1,[.96,.94,.90,.80][i]))
	elif kind=="reflection":
		# Distant sunset and its broken perspective reflection stop at the waterline.
		var glint:Color=environment.Times.pick(environment.hour,[Color(1,.80,.72),Color(1,.96,1),Color(1,.66,.36),Color(.80,.42,1)])
		var ripple:Color=environment.Times.pick(environment.hour,[Color(1,.76,.88),Color(.90,.84,1),Color(1,.44,.62),Color(.62,.36,1)])
		for r in range(18,1,-2):draw_circle(Vector2(320,546),r,Color(glint,.015))
		for i in 62:
			var y:float=548+i*1.7
			var width:float=8+i*.82
			var x:float=320+sin(i*1.83+t*.8)*(3+i*.11)
			var a:float=(.13+.12*sin(i*2.7+t))*clampf(1.0-i/72.0,0,1)
			draw_line(Vector2(x-width,y),Vector2(x+width,y),Color(glint,a),1 if i%3 else 2,false)
		for band in 9:
			var y:float=550+band*11.0
			var points:=PackedVector2Array()
			for x in range(-4,549,4):points.append(Vector2(x,y+roundf(sin(x*.028+t*.7+band*.8)*(2+band*.45)+sin(x*.069-t*.5+band)*1.2)))
			draw_polyline(points,Color(ripple,.13+band*.009),1,false)
	elif kind=="cliffs":
		# Edge-only fissures leave the central fight space clear.
		var paths:Array=[PackedVector2Array([Vector2(0,1158),Vector2(14,1164),Vector2(28,1155),Vector2(42,1160)]),PackedVector2Array([Vector2(0,1214),Vector2(18,1220),Vector2(36,1210),Vector2(54,1216)]),PackedVector2Array([Vector2(526,1088),Vector2(534,1094),Vector2(540,1090)]),PackedVector2Array([Vector2(508,1134),Vector2(520,1141),Vector2(530,1135),Vector2(540,1140)]),PackedVector2Array([Vector2(508,1198),Vector2(522,1205),Vector2(532,1198),Vector2(540,1202)])]
		for i in paths.size():crack(paths[i],t,i+3,.65)
func crack(points:PackedVector2Array,t:float,index:int,width:float)->void:
	var strength:float=.65+.12*sin(t*.55+index*1.9)+.06*sin(t*1.1+index)
	draw_polyline(points,Color(.57,.12,.96,.08*strength),width*14,false)
	draw_polyline(points,Color(.80,.23,1,.20*strength),width*6,false)
	draw_polyline(points,Color(.95,.35,1,.75*strength),width*2.4,false)
	draw_polyline(points,Color(.20,.81,1,.95*strength),width*1.15,false)
	draw_polyline(points,Color(.74,.98,1,.90*strength),maxf(.7,width*.42),false)
