extends RefCounted
# 백룸 배경: 5층마다 다른 방의 기본 그림 + 닫힌 문(게이지가 찰수록 걷혀 밝아진다) + 기둥의 층 번호 + 수면. 구성은 space_environment(6번)를 따른다.
const SOURCE:=Vector2(804,1960)
const DECK_Y:=872.0
const WATER_Y:=1118.0
const SAND_Y:=1950.0
const DOOR_POS:=Vector2(432,560)
# 5층마다 바뀌는 방(31층부터 처음으로 돌아간다): 그림, 층 번호 자리, 물속 색, 낚시꾼에게 비치는 빛
const PILLAR:=Rect2(306,526,88,60)
const BOARD:=Rect2(304,516,96,72)
const THEMES:=[
	["base",PILLAR,Color(0.01,0.09,0.13),Color(0.90,1.0,0.98)],
	["pool",BOARD,Color(0.02,0.20,0.26),Color(1.0,1.0,1.0)],
	["store",BOARD,Color(0.02,0.08,0.07),Color(1.0,0.90,0.76)],
	["hotel",BOARD,Color(0.10,0.07,0.03),Color(1.0,0.88,0.76)],
	["boiler",BOARD,Color(0.05,0.05,0.07),Color(1.0,0.84,0.72)],
	["server",BOARD,Color(0.01,0.05,0.12),Color(0.76,0.90,1.0)],
]
var root:Node2D
var plate:Sprite2D
var shut:Sprite2D
var sign_label:Label
var blink:Sprite2D          # 서버실 불빛과 보일러 불의 깜빡임
var edge_mat:ShaderMaterial
var theme:=-1
var time:=0.0
var native_canvas:CanvasLayer
var game
var active:=false
var glow:=0.0
func setup(m)->void:
	game=m
	root=Node2D.new();root.name="BackroomsBackground";root.z_index=-20;root.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var native:bool=is_instance_valid(m.text_layer) and m.get_viewport() is SubViewport and m.text_layer.get_viewport()!=m.get_viewport()
	if native:
		native_canvas=CanvasLayer.new();native_canvas.name="BackroomsNativeBackground";native_canvas.layer=-1
		m.text_layer.get_viewport().add_child(native_canvas);native_canvas.add_child(root)
		m.tree_exiting.connect(dispose,CONNECT_ONE_SHOT)
	else:m.add_child(root)
	plate=Sprite2D.new();plate.centered=false;root.add_child(plate)
	shut=Sprite2D.new();shut.name="DoorShut";shut.centered=false;shut.position=DOOR_POS;plate.add_child(shut)
	blink=Sprite2D.new();blink.name="Blink";blink.centered=false;blink.hframes=2;plate.add_child(blink)
	sign_label=Label.new();sign_label.name="FloorSign"
	sign_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;sign_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	sign_label.add_theme_font_override("font",m.fonts[0]);sign_label.add_theme_color_override("font_color",Color("eef7e4"));plate.add_child(sign_label)
	var edge:=ColorRect.new();edge.name="WaterEdge";edge.mouse_filter=Control.MOUSE_FILTER_IGNORE;edge.color=Color.WHITE;edge.position=Vector2(0,WATER_Y);edge.size=Vector2(SOURCE.x,SOURCE.y-WATER_Y)
	var em:=ShaderMaterial.new();em.shader=load("res://addons/reservoir/office_water_edge.gdshader");em.set_shader_parameter("edge_x",-100.0);em.set_shader_parameter("cell",4.0);edge.material=em;edge_mat=em;plate.add_child(edge)
	set_theme(0)
	root.hide()
# 찌가 떨어지는 물 경계를 다른 낚시터와 같은 높이(화면의 약 51%)로 맞춘다
const WATER_TARGET:=0.51
static func fit(view:Vector2)->Rect2:
	var scale:float=maxf(maxf(view.x/SOURCE.x,view.y/SOURCE.y),(view.y-view.y*WATER_TARGET)/(SOURCE.y-WATER_Y))
	return Rect2(Vector2((view.x-SOURCE.x*scale)/2,view.y*WATER_TARGET-WATER_Y*scale),SOURCE*scale)
static func theme_of(floor_no:int)->int:return ((floor_no-1)/5)%THEMES.size()
func set_theme(index:int)->void:
	if theme==index:return
	theme=index;var t:Array=THEMES[index];var path:String="res://art/bg/rooms_"+t[0]
	plate.texture=load(path+".png");shut.texture=load("res://art/bg/rooms_door_shut.png" if index==0 else path+"_shut.png")
	blink.texture=load(path+"_blink.png") if ResourceLoader.exists(path+"_blink.png") else null
	sign_label.position=t[1].position;sign_label.size=t[1].size
	edge_mat.set_shader_parameter("deep",t[2])
func tint()->Color:return THEMES[maxi(theme,0)][3]
func layout(m)->void:
	var map_rect:=fit(m.get_viewport_rect().size)
	plate.position=map_rect.position;plate.scale=Vector2.ONE*map_rect.size.x/SOURCE.x
func set_visible(value:bool)->void:
	active=value
	if is_instance_valid(root):root.visible=value
func dispose()->void:
	if is_instance_valid(native_canvas):native_canvas.queue_free()
func update(dt:float)->void:
	if not active or game==null:return
	var broken:bool=not game.rooms.active      # 3번 낚시터의 오류 구역: 수영장 방을 같이 쓴다
	var view:Dictionary=game.rooms.shown() if not broken else {"floor":7,"gauge":game.erosion.part(2)*100.0}
	set_theme(theme_of(int(view.floor)));time+=dt
	blink.frame=int(time/0.55)%2
	glow=lerpf(glow,float(view.gauge)/100.0,1.0-exp(-dt*4.0))
	shut.modulate.a=1.0-roundf(glow*8.0)/8.0   # 여덟 단계로 끊어 밝아진다
	var text:="%d층"%int(view.floor) if not broken else ("오류" if fposmod(time,5.0)>0.35 else "?!")
	if sign_label.text!=text:
		sign_label.text=text;sign_label.add_theme_font_size_override("font_size",38 if broken else 48 if text.length()<3 else 32)
