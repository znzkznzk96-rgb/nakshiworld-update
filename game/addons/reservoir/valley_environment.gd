extends RefCounted
# 배경은 시간대 그림 두 겹(하늘·땅)이고 plate는 효과들이 붙는 원래 그림 좌표계다.
const Times = preload("res://addons/reservoir/spot_time.gd")
var root: Node2D
var plate: Node2D
var sky: Sprite2D
var land: Sprite2D
var clouds: Node2D
var layers: Dictionary = {}
var elapsed := 0.0
var hour := 12.0
var map_rect := Rect2()
var native := false
var native_canvas: CanvasLayer
var night_glow:Node2D
var sea_surface:ColorRect
# 새 계곡 배경(781x2014): 플랫폼 윗면 785, 물선 885, 바닥 1830. 물선은 다른 낚시터처럼 화면의 약 51% 높이로 맞춘다
const SOURCE:=Vector2(781,2014)
const DECK_Y:=785.0
const WATER_Y:=885.0
const SAND_Y:=1830.0
const WATER_TARGET:=0.51
static func fit(view:Vector2)->Rect2:
	var scale:float=maxf(maxf(view.x/SOURCE.x,view.y*WATER_TARGET/WATER_Y),view.y*(1.0-WATER_TARGET)/(SOURCE.y-WATER_Y))
	return Rect2(Vector2((view.x-SOURCE.x*scale)/2,view.y*WATER_TARGET-WATER_Y*scale),SOURCE*scale)
func setup(m) -> void:
	root = Node2D.new();root.name = "ValleyLayers";root.z_index = -20
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Render scenery at output resolution, behind the transparent game viewport.
	# CanvasLayer order (not a negative z inside the UI canvas) prevents occlusion.
	native = is_instance_valid(m.text_layer) and m.get_viewport() is SubViewport and m.text_layer.get_viewport() != m.get_viewport()
	if native:
		native_canvas = CanvasLayer.new()
		native_canvas.name = "ValleyNativeBackground"
		native_canvas.layer = -1
		m.text_layer.get_viewport().add_child(native_canvas)
		native_canvas.add_child(root)
		m.tree_exiting.connect(dispose, CONNECT_ONE_SHOT)
	else:
		m.add_child(root)
	sky=Times.sprite(1,"sky");root.add_child(sky)
	clouds=load("res://addons/reservoir/spot_clouds.gd").new();root.add_child(clouds)
	clouds.setup([[1,150,86,0.7],[0,60,126,1.1],[2,236,150,0.9],[3,190,112,1.5],[3,20,74,0.5]],[Color("ffe9dc"),Color("ffffff"),Color("ffdc98"),Color("7ba4d8")],[Color("b08fbe"),Color("a8dcfa"),Color("b0507e"),Color("27488a")])
	land=Times.sprite(1,"land");root.add_child(land)
	plate = Node2D.new();root.add_child(plate);layers.plate=plate
	sea_surface=ColorRect.new();sea_surface.set_script(load("res://addons/reservoir/sea_surface.gd"));sea_surface.setup(Rect2(0,WATER_Y,SOURCE.x,260),0.55,Color(0.85,1.0,1.0));(sea_surface.material as ShaderMaterial).set_shader_parameter("reflect_scale",1.02);(sea_surface.material as ShaderMaterial).set_shader_parameter("band_amount",0.0);(sea_surface.material as ShaderMaterial).set_shader_parameter("glint_amount",0.0);(sea_surface.material as ShaderMaterial).set_shader_parameter("bottom_fade",0.5);(sea_surface.material as ShaderMaterial).set_shader_parameter("wobble_amount",2.4);(sea_surface.material as ShaderMaterial).set_shader_parameter("flow_speed",0.8);plate.add_child(sea_surface)
	var light=load("res://addons/reservoir/vertical_water_light.gd").new()
	light.name="ValleyVerticalWaterLight";light.shader_path="res://addons/reservoir/valley_water_light.gdshader"
	light.source_rect=Rect2(0,WATER_Y,SOURCE.x,SAND_Y-WATER_Y)
	plate.add_child(light);layers.underwater_light=light
	var life := Node2D.new()
	life.set_script(load("res://addons/reservoir/valley_life.gd"));life.valley=self
	root.add_child(life);layers.life=life
	night_glow=load("res://addons/reservoir/regional_night_glow.gd").new()
	night_glow.profile=0;night_glow.source_size=SOURCE;plate.add_child(night_glow)
	root.hide()
func layout(m) -> void:
	var view: Vector2 = m.get_viewport_rect().size
	map_rect=fit(view);var scale:float=map_rect.size.x/SOURCE.x
	plate.position=map_rect.position;plate.scale=Vector2.ONE*scale
	Times.place(sky,map_rect,view);Times.place(land,map_rect,view);clouds.follow(land,1);sea_surface.fit(land,1)
	for kind in layers:
		if kind != "plate": layers[kind].queue_redraw()
func update(dt: float) -> void:
	elapsed += dt
	if not is_instance_valid(root) or not root.visible: return
	clouds.update(dt,hour)
	for kind in layers:
		if kind != "plate": layers[kind].queue_redraw()
func update_atmosphere(night:float,h:float) -> void:
	hour=h;Times.apply(sky,h);Times.apply(land,h)
	night_glow.set_strength(night);sea_surface.set_night(night)
	layers.life.modulate=Times.pick(h,[Color(0.86,0.80,0.95),Color.WHITE,Color(1.0,0.84,0.76),Color(0.50,0.64,0.92)])
func set_visible(value: bool) -> void:
	if is_instance_valid(root): root.visible=value
func dispose() -> void:
	for kind in layers:
		if kind not in ["plate","underwater_light"] and is_instance_valid(layers[kind]): layers[kind].valley=null
	if is_instance_valid(native_canvas): native_canvas.queue_free()
	layers.clear()
