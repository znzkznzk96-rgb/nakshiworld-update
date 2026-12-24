extends RefCounted
# 배경 그림은 조명 네 가지(새벽·낮·저녁·밤). plate는 효과들이 붙는 원래 그림 좌표계다.
const Times = preload("res://addons/reservoir/spot_time.gd")
const SOURCE:=Vector2(804,1956)
const DECK_Y:=889.0
const WATER_Y:=1117.0
const SAND_Y:=1950.0
var root:Node2D
var plate:Node2D
var land:Sprite2D
var sea_surface:ColorRect
var native_canvas:CanvasLayer
var game
var lights:Node2D
var dark:ColorRect
var lamp_mat:ShaderMaterial
var active:=false
var aim_now:=Vector2(176,330)
var map_rect:=Rect2()
func setup(m)->void:
	game=m
	root=Node2D.new();root.name="OfficeBackground";root.z_index=-20;root.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var native:bool=is_instance_valid(m.text_layer) and m.get_viewport() is SubViewport and m.text_layer.get_viewport()!=m.get_viewport()
	if native:
		native_canvas=CanvasLayer.new();native_canvas.name="OfficeNativeBackground";native_canvas.layer=-1
		m.text_layer.get_viewport().add_child(native_canvas);native_canvas.add_child(root)
		m.tree_exiting.connect(dispose,CONNECT_ONE_SHOT)
	else:m.add_child(root)
	land=Times.sprite(4,"land");root.add_child(land)
	plate=Node2D.new();root.add_child(plate)
	sea_surface=ColorRect.new();sea_surface.set_script(load("res://addons/reservoir/sea_surface.gd"));sea_surface.setup(Rect2(0,898,SOURCE.x,WATER_Y-898),0.7,Color(1.0,0.92,0.6));(sea_surface.material as ShaderMaterial).set_shader_parameter("reflect_amount",0.0);plate.add_child(sea_surface)
	var lamp:=ColorRect.new();lamp.name="LampGlow";lamp.mouse_filter=Control.MOUSE_FILTER_IGNORE;lamp.color=Color.WHITE;lamp.position=Vector2(390,680);lamp.size=Vector2(414,WATER_Y-680.0)
	var lm:=ShaderMaterial.new();lm.shader=load("res://addons/reservoir/office_lamp_glow.gdshader");lm.set_shader_parameter("rect_size",lamp.size);lm.set_shader_parameter("glow_map",load("res://art/bg/spots/4_glow.png"));lamp.material=lm;lamp_mat=lm;plate.add_child(lamp)
	var edge:=ColorRect.new();edge.name="WaterEdge";edge.mouse_filter=Control.MOUSE_FILTER_IGNORE;edge.color=Color.WHITE;edge.position=Vector2(0,WATER_Y);edge.size=Vector2(SOURCE.x,SOURCE.y-WATER_Y)
	var em:=ShaderMaterial.new();em.shader=load("res://addons/reservoir/office_water_edge.gdshader");edge.material=em;plate.add_child(edge)
	lights=load("res://addons/reservoir/office_lights.gd").new();plate.add_child(lights)
	dark=ColorRect.new();dark.name="OfficeDark";dark.mouse_filter=Control.MOUSE_FILTER_IGNORE;dark.color=Color.WHITE;dark.z_index=2;dark.hide()
	var dm:=ShaderMaterial.new();dm.shader=load("res://addons/reservoir/office_dark.gdshader");dark.material=dm;m.add_child(dark)
	root.hide()
# 물 경계를 다른 낚시터와 비슷한 높이(화면의 약 51%)로 맞추기 위해 배경을 키워 위로 올린다
const WATER_TARGET:=0.51
static func fit(view:Vector2)->Rect2:
	var scale:float=maxf(maxf(view.x/SOURCE.x,view.y/SOURCE.y),(view.y-view.y*WATER_TARGET)/(SOURCE.y-WATER_Y))
	var top:float=view.y*WATER_TARGET-WATER_Y*scale
	return Rect2(Vector2((view.x-SOURCE.x*scale)/2,top),SOURCE*scale)
func layout(m)->void:
	var view:Vector2=m.get_viewport_rect().size
	var scale:float=fit(view).size.x/SOURCE.x
	map_rect=fit(view)
	plate.position=map_rect.position;plate.scale=Vector2.ONE*scale;Times.place(land,map_rect,view);sea_surface.fit(land,4)
	dark.position=Vector2(-m.ox,0);dark.size=view
func update_atmosphere(h:float)->void:
	Times.apply(land,h);lamp_mat.set_shader_parameter("glow_color",Times.pick(h,[Color("e8f6e4"),Color(1.0,0.88,0.42),Color("ffb060"),Color("ffe08c")]))
func set_visible(value:bool)->void:
	active=value
	if is_instance_valid(dark):dark.visible=value
	if is_instance_valid(root):root.visible=value
func dispose()->void:
	if is_instance_valid(native_canvas):native_canvas.queue_free()

func update(dt:float)->void:
	if not active or game==null:return
	lights.update(dt)
	lamp_mat.set_shader_parameter("flick",lights.glow_level())
	var m=game
	var aim:=Vector2(m.LX,m.WATER+110.0)
	if m.S.get("phase","") in ["wait","hook","pre","fight"] and m.S.has("fx"):aim=Vector2(float(m.S.fx),float(m.S.get("fy",m.WATER+110.0)))
	var dm:=dark.material as ShaderMaterial
	dm.set_shader_parameter("water_y",float(m.WATER));dm.set_shader_parameter("view_size",dark.size)
	dm.set_shader_parameter("lamp",m.angler_scene.headlamp_world+Vector2(0,m.oy))
	aim_now=aim_now.lerp(aim,clampf(dt*6.0,0.0,1.0));dm.set_shader_parameter("aim",aim_now)
