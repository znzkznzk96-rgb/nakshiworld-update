extends RefCounted
# 6번 낚시터(우주 바다) 배경: 기본 그림 + 발판(분리) + 물 비침 + 수면 + 물 경계 + 별. 구성은 office_environment(5번)를 따른다.
const SOURCE:=Vector2(802,1961)
const HORIZON_Y:=836.0
const DECK_Y:=905.0
const WATER_Y:=1118.0
const SAND_Y:=1950.0
const PLATFORM_POS:=Vector2(1,851)
var root:Node2D
var plate:Sprite2D
var sea_surface:ColorRect
var deep:Node2D
var sky:Node2D
var native_canvas:CanvasLayer
var active:=false
var map_rect:=Rect2()
func setup(m)->void:
	root=Node2D.new();root.name="SpaceBackground";root.z_index=-20;root.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var native:bool=is_instance_valid(m.text_layer) and m.get_viewport() is SubViewport and m.text_layer.get_viewport()!=m.get_viewport()
	if native:
		native_canvas=CanvasLayer.new();native_canvas.name="SpaceNativeBackground";native_canvas.layer=-1
		m.text_layer.get_viewport().add_child(native_canvas);native_canvas.add_child(root)
		m.tree_exiting.connect(dispose,CONNECT_ONE_SHOT)
	else:m.add_child(root)
	plate=Sprite2D.new();plate.centered=false;plate.texture=load("res://art/bg/space_base.png");root.add_child(plate)
	sky=load("res://addons/reservoir/space_sky.gd").new();sky.setup(SOURCE,HORIZON_Y);root.add_child(sky)
	sea_surface=ColorRect.new();sea_surface.set_script(load("res://addons/reservoir/sea_surface.gd"));sea_surface.setup(Rect2(0,HORIZON_Y,SOURCE.x,WATER_Y-HORIZON_Y),0.55,Color(0.78,0.7,1.0),0.0);plate.add_child(sea_surface)
	var platform:=Sprite2D.new();platform.name="Platform";platform.centered=false;platform.texture=load("res://art/bg/space_platform.png");platform.position=PLATFORM_POS;plate.add_child(platform)
	var mirror:=Sprite2D.new();mirror.name="PlatformMirror";mirror.centered=false;mirror.texture=platform.texture;mirror.flip_v=true
	mirror.position=PLATFORM_POS+Vector2(0,platform.texture.get_height()-26)
	var mm:=ShaderMaterial.new();mm.shader=load("res://addons/reservoir/space_mirror.gdshader");mirror.material=mm;plate.add_child(mirror)
	var rr:=Sprite2D.new();rr.name="RockMirror";rr.centered=false;rr.texture=load("res://art/bg/space_rock_refl.png");rr.position=Vector2(560,877)
	var rm:=ShaderMaterial.new();rm.shader=load("res://addons/reservoir/space_mirror.gdshader");rr.material=rm;plate.add_child(rr)
	var edge:=ColorRect.new();edge.name="WaterEdge";edge.mouse_filter=Control.MOUSE_FILTER_IGNORE;edge.color=Color.WHITE;edge.position=Vector2(0,WATER_Y);edge.size=Vector2(SOURCE.x,SOURCE.y-WATER_Y)
	var em:=ShaderMaterial.new();em.shader=load("res://addons/reservoir/space_water_edge.gdshader");em.set_shader_parameter("edge_x",-100.0);edge.material=em;plate.add_child(edge)
	sea_surface.material.set_shader_parameter("reflect_scale",1.9);sea_surface.material.set_shader_parameter("reflect_amount",0.0) # 행성 반사는 없앤다(먼 물체가 어색하게 비치지 않게). 발판 비침과 반짝임만 남김
	deep=load("res://addons/reservoir/space_deep.gd").new();deep.setup();root.add_child(deep)
	root.hide()
# 찌가 떨어지는 물 경계를 다른 낚시터와 같은 높이(화면의 약 51%)로 맞춘다(5번과 같은 방식)
const WATER_TARGET:=0.51
static func fit(view:Vector2)->Rect2:
	var scale:float=maxf(maxf(view.x/SOURCE.x,view.y/SOURCE.y),(view.y-view.y*WATER_TARGET)/(SOURCE.y-WATER_Y))
	var top:float=view.y*WATER_TARGET-WATER_Y*scale
	return Rect2(Vector2((view.x-SOURCE.x*scale)/2,top),SOURCE*scale)
func layout(m)->void:
	var view:Vector2=m.get_viewport_rect().size
	map_rect=fit(view)
	var scale:float=map_rect.size.x/SOURCE.x
	plate.position=map_rect.position;plate.scale=Vector2.ONE*scale
	sky.layout(map_rect.position,scale)
	deep.layout(map_rect.position,scale,map_rect.position.y+WATER_Y*scale,minf(map_rect.position.y+SAND_Y*scale,view.y-150.0),view.x)
func set_visible(value:bool)->void:
	active=value
	if is_instance_valid(root):root.visible=value
func dispose()->void:
	if is_instance_valid(native_canvas):native_canvas.queue_free()
func update(dt:float)->void:
	if not active:return
	sky.update(dt);deep.update(dt)
