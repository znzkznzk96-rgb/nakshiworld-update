extends RefCounted
# 6번 낚시터(우주 바다) 배경: 기본 그림 + 수면 + 물 경계 + 별. 구성은 office_environment(5번)를 따른다.
const Times = preload("res://addons/reservoir/spot_time.gd")
const SOURCE:=Vector2(802,1961)
const HORIZON_Y:=836.0
const DECK_Y:=905.0
const WATER_Y:=1118.0
const SAND_Y:=1950.0
var root:Node2D
var plate:Node2D
var back:Sprite2D
var land:Sprite2D
var sea_surface:ColorRect
var deep:Node2D
var sky:Node2D
var native_canvas:CanvasLayer
var active:=false
var mirrors:={}   # 물에 비친 그림
var shown:=-1
var map_rect:=Rect2()
func setup(m)->void:
	root=Node2D.new();root.name="SpaceBackground";root.z_index=-20;root.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var native:bool=is_instance_valid(m.text_layer) and m.get_viewport() is SubViewport and m.text_layer.get_viewport()!=m.get_viewport()
	if native:
		native_canvas=CanvasLayer.new();native_canvas.name="SpaceNativeBackground";native_canvas.layer=-1
		m.text_layer.get_viewport().add_child(native_canvas);native_canvas.add_child(root)
		m.tree_exiting.connect(dispose,CONNECT_ONE_SHOT)
	else:m.add_child(root)
	back=Times.sprite(5,"sky");root.add_child(back)
	sky=load("res://addons/reservoir/space_sky.gd").new();sky.setup(SOURCE,HORIZON_Y);root.add_child(sky)
	land=Times.sprite(5,"land");root.add_child(land)
	plate=Node2D.new();root.add_child(plate)
	sea_surface=ColorRect.new();sea_surface.set_script(load("res://addons/reservoir/sea_surface.gd"));sea_surface.setup(Rect2(0,HORIZON_Y,SOURCE.x,WATER_Y-HORIZON_Y),0.55,Color(0.78,0.7,1.0),0.0);plate.add_child(sea_surface)
	for spec in [["PlatformMirror","plat",Vector2(0,403)],["HorizonMirror","refl",Vector2(120,321)]]:   # 잔교와 수평선이 물에 일렁이며 비친다
		var mirror:=Sprite2D.new();mirror.name=spec[0];mirror.centered=false;mirror.flip_v=true;mirror.scale=Vector2.ONE*SOURCE.x/land.texture.get_width();mirror.position=(spec[2] as Vector2)*mirror.scale
		var mm:=ShaderMaterial.new();mm.shader=load("res://addons/reservoir/space_mirror.gdshader");mirror.material=mm;plate.add_child(mirror);mirrors[spec[1]]=mirror
	var edge:=ColorRect.new();edge.name="WaterEdge";edge.mouse_filter=Control.MOUSE_FILTER_IGNORE;edge.color=Color.WHITE;edge.position=Vector2(0,WATER_Y);edge.size=Vector2(SOURCE.x,SOURCE.y-WATER_Y)
	var em:=ShaderMaterial.new();em.shader=load("res://addons/reservoir/space_water_edge.gdshader");em.set_shader_parameter("edge_x",-100.0);edge.material=em;plate.add_child(edge)
	sea_surface.material.set_shader_parameter("reflect_scale",1.9);sea_surface.material.set_shader_parameter("reflect_amount",0.0) # 먼 물체가 어색하게 비치지 않게 반사는 끄고 물결만 남긴다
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
	Times.place(back,map_rect,view);Times.place(land,map_rect,view)
	sky.layout(map_rect.position,scale)
	deep.layout(map_rect.position,scale,map_rect.position.y+WATER_Y*scale,minf(map_rect.position.y+SAND_Y*scale,view.y-150.0),view.x)
func update_atmosphere(h:float)->void:
	Times.apply(back,h);Times.apply(land,h)
	var p:=Times.phase(h);var now:int=p.to if p.amount>0.5 else p.from
	if now==shown:return
	shown=now;sky.show_phase(now)
	for key in mirrors:mirrors[key].texture=load("res://art/bg/spots/5_%s_%d.png"%[key,now])
func set_visible(value:bool)->void:
	active=value
	if is_instance_valid(root):root.visible=value
func dispose()->void:
	if is_instance_valid(native_canvas):native_canvas.queue_free()
func update(dt:float)->void:
	if not active:return
	sky.update(dt);deep.update(dt)
