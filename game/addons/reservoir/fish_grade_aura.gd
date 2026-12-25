extends RefCounted
# 물고기 등급 오라(v2.35). 몸 윤곽을 따라 일렁이는 도트 불꽃(fish_aura_flame.gdshader) 위에 등급마다 다른 조각을 얹는다.
#   레어 물결과 물방울 · 유니크 결정 조각과 번개 · 전설 황금 불길과 불티 · 신화 오로라 자락과 도는 별
# 불꽃은 물고기를 지금 몸짓 그대로 찍은 그림자(shadow)에서 피어나므로 꼬리를 치면 같이 휜다. 글자 층 뒤, 물고기 몸 뒤에 놓인다.
const FLOOR_ALPHA=0.04
const FEATHER=12.0
const DOT:=0.75      # 불꽃 도트 한 칸(폰 3픽셀)
const ROOM:=Vector2i(336,240)      # 그림자를 찍는 자리(칸)
const TILE_COUNT:=5
const TILE:=11
var shadow:SubViewport
var caster:Node2D
var room:SubViewport
var burner:Sprite2D
var flame:Sprite2D
var surface:Node2D
var atlas:Texture2D
var points=PackedVector2Array()
var uvs=PackedVector2Array()
var colors=PackedColorArray()
var indices=PackedInt32Array()
var last_samples:Array=[]
var masking_enabled=true
var cue_strength=0.0
var cue_rect=Rect2()
var last_visual_clock=-1.0
var last_seen:=-9.0
var drawn:=0      # 이번 화면에서 그림자를 찍은 물고기 수. 분신은 셋을 한 그림자에 모아 똑같이 타오르게 한다(진짜만 빛나면 답이 보인다)
var corner:=Vector2.ZERO
var idle:=9      # 오라 없이 지나간 화면 수. 몇 장 비었으면 다음에 다시 확 피어오른다
var power:=1.0
var surge:=0.0
class AuraSurface extends Node2D:
	var packet:Array=[]
	func _draw():
		if not packet.is_empty():RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),packet[0],packet[1],packet[2],packet[3],PackedInt32Array(),PackedFloat32Array(),packet[4].get_rid())
func begin_frame():
	idle+=1;drawn=0
	if is_instance_valid(surface):surface.packet=[];surface.hide();surface.queue_redraw()
	if is_instance_valid(flame):flame.hide()
func _surface(m)->Node2D:
	if is_instance_valid(surface):return surface
	surface=AuraSurface.new();surface.name="FishAuraSurface";surface.show_behind_parent=true
	var shader=Shader.new()
	shader.code="""shader_type canvas_item;
uniform vec4 cue_rect;
uniform vec4 hud_rect;
uniform float cue_strength=0.0;
uniform float enabled=1.0;
varying vec2 local_position;
varying vec4 aura_ink;
void vertex(){local_position=VERTEX;aura_ink=COLOR;}
float attenuation(vec4 r){vec2 d=max(max(r.xy-local_position,vec2(0.0)),local_position-r.xy-r.zw);return mix(0.04,1.0,smoothstep(2.0,12.0,length(d)));}
void fragment(){vec4 ink=texture(TEXTURE,UV)*aura_ink;float a=min(mix(1.0,attenuation(cue_rect),cue_strength),attenuation(hud_rect));COLOR=vec4(ink.rgb,ink.a*mix(1.0,a,enabled));}
"""
	var ink=ShaderMaterial.new();ink.shader=shader;surface.material=ink
	m.text_layer.add_child(surface)
	return surface

static func mask_alpha(p:Vector2,regions:Array)->float:
	var factor=1.0
	for region in regions:
		var r:Rect2=region
		if r.size.x<=0:continue
		var dx=maxf(maxf(r.position.x-p.x,0),p.x-r.end.x)
		var dy=maxf(maxf(r.position.y-p.y,0),p.y-r.end.y)
		factor=minf(factor,lerpf(FLOOR_ALPHA,1.0,smoothstep(2.0,FEATHER,Vector2(dx,dy).length())))
	return factor

# 도트 조각: 물방울, 결정, 불티, 네 갈래 별, 작은 별가루
func _atlas()->Texture2D:
	if atlas!=null:return atlas
	var tiles:=[
		["...33333...","..3.....3..",".3..44...3.","3..44.....3","3..4......3","3.........3","3........23","3.......2.3",".3.....2.3.","..3.....3..","...33333..."],
		[".....4.....","....343....","....343....","...34432...","...34432...","..3443221..","..3443221..","...34321...","...34321...","....321....",".....1....."],
		[".....3.....",".....3.....","....343....","....343....","...34443...","..3344433..","..3444443..","..2344432..","...23332...","....222....","..........."],
		[".....3.....",".....3.....",".....4.....","....343....","...34443...","33444444433","...34443...","....343....",".....4.....",".....3.....",".....3....."],
		["...........","...........","...........",".....2.....","....242....","...24442...","....242....",".....2.....","...........","...........","..........."]]
	var image:=Image.create(TILE*TILE_COUNT,TILE,false,Image.FORMAT_RGBA8)
	var ink:=[Color.TRANSPARENT,Color(.42,.42,.52,.85),Color(.66,.66,.74,.95),Color(.90,.90,.95),Color.WHITE]
	for tile in tiles.size():
		for y in TILE:
			for x in TILE:
				var tone:String=tiles[tile][y][x]
				if tone!=".":image.set_pixel(tile*TILE+x,y,ink[int(tone)])
	atlas=ImageTexture.create_from_image(image)
	return atlas
## 조각 하나. 크기는 칸 배수로 맞춰 도트가 뭉개지지 않게 한다
func _emit(at:Vector2,scale:float,tint:Color,kind:int)->void:
	last_samples.append(at)
	if tint.a<=.02:return
	var size:=Vector2.ONE*TILE*DOT*maxf(.5,snappedf(scale,.5));var p:=((at-size*.5)/DOT).round()*DOT;var n:=points.size()
	points.append_array(PackedVector2Array([p,p+Vector2(size.x,0),p+size,p+Vector2(0,size.y)]))
	colors.append_array(PackedColorArray([tint,tint,tint,tint]))
	var a:=float(kind)/TILE_COUNT;var b:=float(kind+1)/TILE_COUNT
	uvs.append_array(PackedVector2Array([Vector2(a,0),Vector2(b,0),Vector2(b,1),Vector2(a,1)]))
	indices.append_array(PackedInt32Array([n,n+1,n+2,n,n+2,n+3]))
func _luck(a:int,b:int)->float:return fposmod(sin(a*127.1+b*311.7)*43758.5453,1.0)
## 몸의 위(또는 아래) 가장자리. u=0 머리, 1 꼬리
func _edge(quads:Array,u:float,upper:bool)->Vector2:
	var strip:=clampi(floori(u*quads.size()),0,quads.size()-1);var v:PackedVector2Array=quads[strip][0];var f:=clampf(u*quads.size()-strip,0,1)
	var a:=v[0].lerp(v[1],f);var b:=v[3].lerp(v[2],f)
	return (a if (a.y<b.y)==upper else b).lerp((a+b)*.5,.22)
func _pieces(grade:int,quads:Array,head:Vector2,tail:Vector2,flow:Vector2,length:float,half:float,t:float)->void:
	var mid:=(head+tail)*.5;var forward:=(head-tail).normalized();var big:=clampf(length/70.0,.75,1.6)
	match grade:
		1:      # 물방울이 뒤로 흘러가며 커졌다 터진다
			for k in 9:
				var age:=fposmod(t*(.42+.18*_luck(k,1))+_luck(k,2),1.0);var at:=_edge(quads,.15+.8*_luck(k,3),k%3!=0)+flow*age*(20.0+16.0*_luck(k,4))*big+Vector2(sin(t*3.0+k*2.0)*2.0,0)
				_emit(at,(.5 if _luck(k,5)<.55 else 1.0)*(1.0 if age<.92 else 1.5),Color(Color("8ff2ff"),smoothstep(0,.12,age)*(1.0-smoothstep(.86,1.0,age))),0)
		2:      # 결정 조각이 몸 둘레를 돌고, 이따금 조각 사이로 번개가 튄다
			var spots:Array=[]
			for k in 6:
				var a:=t*(.85+.12*(k%2))+k*TAU/6.0;var ring:=Vector2(cos(a)*(length*.62+4.0),sin(a)*(half+11.0*big))
				var at:=mid+ring.rotated(forward.angle() if forward.x>=0 else forward.angle()+PI);spots.append(at)
				_emit(at,1.0 if sin(a)>-.3 else .5,Color(Color("e58cff") if k%2==0 else Color("a86cff"),.62+.38*sin(a)),1)
			var turn:=int(t*3.2);var hot:=fposmod(t*3.2,1.0)
			if hot<.42:_spark(spots[turn%6],spots[(turn*2+1)%6],turn,Color("f6d2ff"),1.0-hot/.42)
		3:      # 불티가 굽이쳐 오르고, 몸 위로 금빛 반짝임이 머리에서 꼬리로 훑는다
			for k in 14:
				var age:=fposmod(t*(.55+.30*_luck(k,1))+_luck(k,2),1.0);var at:=_edge(quads,.05+.95*_luck(k,3),k%4!=0)+flow*age*(30.0+26.0*_luck(k,4))*big+Vector2(sin(t*4.0+k*1.7+age*6.0)*(2.0+4.0*age),0)
				_emit(at,1.0 if age<.35 and k%2==0 else .5,Color(Color("fff0a0").lerp(Color("ff7a1c"),age),smoothstep(0,.08,age)*(1.0-age*age)),2)
			var sweep:=fposmod(t*.42,1.0)
			if sweep<.6:_emit(_edge(quads,sweep/.6,true),1.0+.5*sin(PI*sweep/.6),Color(Color("fffbe0"),sin(PI*sweep/.6)),3)
		4:      # 별 다섯이 몸 앞뒤로 돌고, 지나온 자리에 별가루가 남는다
			for k in 5:
				var a:=t*1.5+k*TAU/5.0;var tint:=Color.from_hsv(fposmod(k*.2+t*.10,1.0),.42,1.0)
				for j in 5:
					var w:=a-j*.17;var at:=mid+Vector2(cos(w)*(length*.60+9.0),sin(w)*(half*.7+12.0*big)+sin(w*2.0+t)*3.0)
					_emit(at,(1.5 if sin(w)>0 else 1.0) if j==0 else .5,Color(tint,(1.0 if j==0 else .75-j*.15)*(.55+.45*(sin(w)*.5+.5))),3 if j==0 else 4)
			for k in 10:
				var age:=fposmod(t*(.35+.2*_luck(k,1))+_luck(k,2),1.0);var at:=_edge(quads,_luck(k,3),true)+flow*age*42.0*big+Vector2(sin(t*2.0+k)*5.0,0)
				_emit(at,.5,Color(Color.from_hsv(fposmod(_luck(k,4)+t*.1,1.0),.35,1.0),sin(PI*age)),4)
## 꺾인 도트 번개
func _spark(a:Vector2,b:Vector2,seed:int,tint:Color,alpha:float)->void:
	var steps:=maxi(4,int(a.distance_to(b)/5.0));var normal:=(b-a).normalized().orthogonal()
	for i in steps+1:
		var u:=float(i)/steps;_emit(a.lerp(b,u)+normal*(_luck(seed,i)-.5)*11.0*sin(PI*u),.5,Color(tint,alpha),4)

func queue(m,quads:Array,texture:Texture2D,grade:int,t:float)->void:
	var group:bool=str(m.S.get("beh",""))=="clone" and not m.aura_cue_context.is_empty()
	points.clear();uvs.clear();colors.clear();indices.clear();last_samples.clear()
	if grade<=0 or quads.is_empty() or m.ui_demo:return
	var context:Dictionary=m.aura_cue_context;var hud:=Rect2(-999,-999,0,0)
	if str(m.S.get("phase",""))=="fight" and not context.is_empty():
		var layout:Dictionary=m.fight_telegraph.layout(m,context.center,float(m.aura.L),bool(context.group),context.hud)
		var step:=clampf(float(m.clock)-last_visual_clock,0.0,0.05) if last_visual_clock>=0 else 0.0
		last_visual_clock=float(m.clock)
		if layout.bounds.size.x>0:cue_rect=layout.bounds.grow(2);cue_strength=1.0
		else:cue_strength=maxf(0.0,cue_strength-step/0.16)
		hud=layout.hud
	else:cue_strength=0.0
	var seconds:=t*0.001;var first:PackedVector2Array=quads[0][0];var last:PackedVector2Array=quads[-1][0]
	var head:=(first[0]+first[3])*.5;var tail:=(last[1]+last[2])*.5;var forward:=(head-tail).normalized();var length:=maxf(12.0,head.distance_to(tail));var half:=0.0
	var box:=Rect2(head,Vector2.ZERO)
	for q in quads:
		half=maxf(half,maxf(q[0][0].distance_to(q[0][3]),q[0][1].distance_to(q[0][2]))*.5)
		for p in q[0]:box=box.expand(p)
	# 처음 드러날 때 확 피어오르고, 돌진·몸부림칠 때 더 거세진다
	if idle>4:power=0.0
	idle=0
	var dt:=clampf(seconds-last_seen,0.0,.05);last_seen=seconds;power=move_toward(power,1.0,dt*2.4)
	surge=lerpf(surge,1.0 if str(m.aura.get("behavior",m.S.get("beh",""))) in ["run","charge","turn","thrash"] else 0.0,1.0-exp(-dt*6.0))
	var flow:=(Vector2(0,-1.0)-forward*(.55+.55*surge)).normalized()
	if not group:_pieces(grade,quads,head,tail,flow,length,half,seconds)
	if not is_instance_valid(m.text_layer):return
	var lift:=Vector2(0,m.oy);var blast:=power*(1.0+.35*sin(PI*power))
	_stage(m)
	# 그림자: 지금 몸짓의 물고기를 도트 칸에 맞춰 찍는다
	var rid:=caster.get_canvas_item()
	if drawn==0 or not group:
		RenderingServer.canvas_item_clear(rid);corner=(((context.center if group else box.get_center())+flow*9.0)/DOT-Vector2(ROOM)*.5).round()
	drawn+=1
	for q in quads:
		var pts:=PackedVector2Array()
		for p in q[0]:pts.append(p/DOT-corner)
		RenderingServer.canvas_item_add_triangle_array(rid,PackedInt32Array([0,1,2,0,2,3]),pts,PackedColorArray([Color.WHITE]),q[1],PackedInt32Array(),PackedFloat32Array(),texture.get_rid())
	shadow.render_target_update_mode=SubViewport.UPDATE_ONCE;room.render_target_update_mode=SubViewport.UPDATE_ONCE
	flame.position=corner*DOT+lift
	var local:=func(r:Rect2)->Vector4:var p:=(r.position+lift-flame.position)/DOT;return Vector4(p.x,p.y,r.size.x/DOT,r.size.y/DOT)
	var mat:ShaderMaterial=burner.material
	for part in [["grade",grade],["time",seconds],["flow",flow],["surge",surge],["power",minf(1.25,blast)],["body",Vector2(length,half)/DOT],["cue_rect",local.call(cue_rect)],["hud_rect",local.call(hud)],["cue_strength",cue_strength if masking_enabled else 0.0]]:mat.set_shader_parameter(part[0],part[1])
	flame.show()
	if indices.is_empty():return
	var target:=_surface(m);var moved:=points.duplicate()
	for i in moved.size():moved[i]+=lift
	target.packet=[indices.duplicate(),moved,colors.duplicate(),uvs.duplicate(),_atlas()]
	var ink:ShaderMaterial=target.material;var cue:=Rect2(cue_rect.position+lift,cue_rect.size)
	ink.set_shader_parameter("cue_rect",Vector4(cue.position.x,cue.position.y,cue.size.x,cue.size.y));ink.set_shader_parameter("hud_rect",Vector4(hud.position.x,hud.position.y+lift.y,hud.size.x,hud.size.y))
	ink.set_shader_parameter("cue_strength",cue_strength);ink.set_shader_parameter("enabled",1.0 if masking_enabled else 0.0)
	target.show();target.queue_redraw()
func _stage(m)->void:
	if is_instance_valid(flame):return
	room=_room();shadow=_room();caster=Node2D.new();shadow.add_child(caster);room.add_child(shadow)      # 안쪽 방(그림자)이 바깥 방(불꽃)보다 먼저 그려진다
	burner=Sprite2D.new();burner.texture=shadow.get_texture();burner.centered=false;burner.material=ShaderMaterial.new();burner.material.shader=load("res://addons/reservoir/fish_aura_flame.gdshader");burner.material.set_shader_parameter("mask",shadow.get_texture());room.add_child(burner)
	flame=Sprite2D.new();flame.name="FishAuraFlame";flame.texture=room.get_texture();flame.centered=false;flame.scale=Vector2.ONE*DOT;flame.show_behind_parent=true;flame.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	m.text_layer.add_child(room);m.text_layer.add_child(flame)
func _room()->SubViewport:
	var v:=SubViewport.new();v.size=ROOM;v.transparent_bg=true;v.disable_3d=true;v.canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST;v.render_target_update_mode=SubViewport.UPDATE_DISABLED
	return v
