extends RefCounted
const SOURCE:=Vector2(804,1956)
const DECK_Y:=889.0
const WATER_Y:=1117.0
const SAND_Y:=1950.0
var root:Node2D
var plate:Sprite2D
var sea_surface:ColorRect
var native_canvas:CanvasLayer
var map_rect:=Rect2()
func setup(m)->void:
	root=Node2D.new();root.name="OfficeBackground";root.z_index=-20;root.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var native:bool=is_instance_valid(m.text_layer) and m.get_viewport() is SubViewport and m.text_layer.get_viewport()!=m.get_viewport()
	if native:
		native_canvas=CanvasLayer.new();native_canvas.name="OfficeNativeBackground";native_canvas.layer=-1
		m.text_layer.get_viewport().add_child(native_canvas);native_canvas.add_child(root)
		m.tree_exiting.connect(dispose,CONNECT_ONE_SHOT)
	else:m.add_child(root)
	plate=Sprite2D.new();plate.centered=false;plate.texture=load("res://art/bg/office_abyss_base.png");root.add_child(plate)
	sea_surface=ColorRect.new();sea_surface.set_script(load("res://addons/reservoir/sea_surface.gd"));sea_surface.setup(Rect2(390,900,414,217),0.7,Color(1.0,0.92,0.6),0.5);(sea_surface.material as ShaderMaterial).set_shader_parameter("reflect_amount",0.0);plate.add_child(sea_surface)
	var lamp:=ColorRect.new();lamp.name="LampGlow";lamp.mouse_filter=Control.MOUSE_FILTER_IGNORE;lamp.color=Color.WHITE;lamp.position=Vector2(390,680);lamp.size=Vector2(414,WATER_Y-680.0)
	var lm:=ShaderMaterial.new();lm.shader=load("res://addons/reservoir/office_lamp_glow.gdshader");lm.set_shader_parameter("rect_size",lamp.size);lm.set_shader_parameter("glow_map",load("res://art/bg/office_lamp_glow_map.png"));lamp.material=lm;plate.add_child(lamp)
	var edge:=ColorRect.new();edge.name="WaterEdge";edge.mouse_filter=Control.MOUSE_FILTER_IGNORE;edge.color=Color.WHITE;edge.position=Vector2(0,WATER_Y);edge.size=Vector2(SOURCE.x,SOURCE.y-WATER_Y)
	var em:=ShaderMaterial.new();em.shader=load("res://addons/reservoir/office_water_edge.gdshader");edge.material=em;plate.add_child(edge)
	root.hide()
func layout(m)->void:
	var view:Vector2=m.get_viewport_rect().size
	var scale:float=maxf(view.x/SOURCE.x,view.y/SOURCE.y)
	map_rect=Rect2((view-SOURCE*scale)/2,SOURCE*scale)
	plate.position=map_rect.position;plate.scale=Vector2.ONE*scale
func set_visible(value:bool)->void:
	if is_instance_valid(root):root.visible=value
func dispose()->void:
	if is_instance_valid(native_canvas):native_canvas.queue_free()
