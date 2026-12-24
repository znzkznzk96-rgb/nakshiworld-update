extends RefCounted
# 백룸 배경(물에 잠긴 지하 주차장): 기본 그림 + 닫힌 문(게이지가 찰수록 걷혀 밝아진다) + 기둥의 층 번호 + 수면. 구성은 space_environment(6번)를 따른다.
const SOURCE:=Vector2(804,1960)
const DECK_Y:=872.0
const WATER_Y:=1118.0
const SAND_Y:=1950.0
const DOOR_POS:=Vector2(432,560)
const SIGN_RECT:=Rect2(306,526,88,60)
var root:Node2D
var plate:Sprite2D
var shut:Sprite2D
var sign_label:Label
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
	plate=Sprite2D.new();plate.centered=false;plate.texture=load("res://art/bg/rooms_base.png");root.add_child(plate)
	shut=Sprite2D.new();shut.name="DoorShut";shut.centered=false;shut.texture=load("res://art/bg/rooms_door_shut.png");shut.position=DOOR_POS;plate.add_child(shut)
	sign_label=Label.new();sign_label.name="FloorSign";sign_label.position=SIGN_RECT.position;sign_label.size=SIGN_RECT.size
	sign_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;sign_label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	sign_label.add_theme_font_override("font",m.fonts[0]);sign_label.add_theme_color_override("font_color",Color("eef7e4"));plate.add_child(sign_label)
	var edge:=ColorRect.new();edge.name="WaterEdge";edge.mouse_filter=Control.MOUSE_FILTER_IGNORE;edge.color=Color.WHITE;edge.position=Vector2(0,WATER_Y);edge.size=Vector2(SOURCE.x,SOURCE.y-WATER_Y)
	var em:=ShaderMaterial.new();em.shader=load("res://addons/reservoir/office_water_edge.gdshader");em.set_shader_parameter("edge_x",-100.0);em.set_shader_parameter("cell",4.0);edge.material=em;plate.add_child(edge)
	root.hide()
# 찌가 떨어지는 물 경계를 다른 낚시터와 같은 높이(화면의 약 51%)로 맞춘다
const WATER_TARGET:=0.51
static func fit(view:Vector2)->Rect2:
	var scale:float=maxf(maxf(view.x/SOURCE.x,view.y/SOURCE.y),(view.y-view.y*WATER_TARGET)/(SOURCE.y-WATER_Y))
	return Rect2(Vector2((view.x-SOURCE.x*scale)/2,view.y*WATER_TARGET-WATER_Y*scale),SOURCE*scale)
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
	var view:Dictionary=game.rooms.shown()
	glow=lerpf(glow,float(view.gauge)/100.0,1.0-exp(-dt*4.0))
	shut.modulate.a=1.0-roundf(glow*8.0)/8.0   # 여덟 단계로 끊어 밝아진다
	var text:="%d층"%int(view.floor)
	if sign_label.text!=text:
		sign_label.text=text;sign_label.add_theme_font_size_override("font_size",48 if text.length()<3 else 32)
