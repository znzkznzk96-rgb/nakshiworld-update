extends RefCounted
# Selected plate is immutable; atmosphere and upward water are separate nodes.
var root: Node2D
var plate: Sprite2D
var layers: Dictionary = {}
var elapsed := 0.0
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
const FALL_TOP:=540.0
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
	plate = Sprite2D.new();plate.centered=false;plate.texture=load("res://art/bg/valley_new_781x2014.png")
	root.add_child(plate);layers.plate=plate
	var tone:=ShaderMaterial.new();tone.shader=load("res://addons/reservoir/valley_moon_tone.gdshader");plate.material=tone
	for kind in ["drifting_clouds"]:
		var layer := Node2D.new()
		layer.set_script(load("res://addons/reservoir/valley_layer.gd"));layer.kind=kind;layer.valley=self
		root.add_child(layer);layers[kind]=layer
	sea_surface=ColorRect.new();sea_surface.set_script(load("res://addons/reservoir/sea_surface.gd"));sea_surface.setup(Rect2(0,WATER_Y,SOURCE.x,260),0.55,Color(0.85,1.0,1.0),0.0);(sea_surface.material as ShaderMaterial).set_shader_parameter("band_amount",0.0);(sea_surface.material as ShaderMaterial).set_shader_parameter("glint_amount",0.0);(sea_surface.material as ShaderMaterial).set_shader_parameter("bottom_fade",0.5);(sea_surface.material as ShaderMaterial).set_shader_parameter("wobble_amount",2.4);(sea_surface.material as ShaderMaterial).set_shader_parameter("flow_speed",0.8);plate.add_child(sea_surface)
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
	for kind in layers:
		if kind != "plate": layers[kind].queue_redraw()
func update(dt: float) -> void:
	elapsed += dt
	if not is_instance_valid(root) or not root.visible: return
	for kind in layers:
		if kind != "plate": layers[kind].queue_redraw()
func update_atmosphere(night:float) -> void:
	plate.material.set_shader_parameter("night_strength",night)
	night_glow.set_strength(night);sea_surface.set_night(night)
	var tint:=Color.WHITE.lerp(Color(0.42,0.59,0.88),night)
	for kind in ["life"]:
		layers[kind].modulate=tint
	var cloud:Node2D=layers.drifting_clouds
	if cloud.material!=null:cloud.material.set_shader_parameter("atmosphere_tint",tint)
func set_visible(value: bool) -> void:
	if is_instance_valid(root): root.visible=value
func waterfall_y(time: float, index: int) -> float:
	var top: float=map_rect.position.y+map_rect.size.y*FALL_TOP/SOURCE.y
	var base: float=map_rect.position.y+map_rect.size.y*WATER_Y/SOURCE.y
	return base-fposmod(time*28.0+index*17.1,base-top)
func dispose() -> void:
	for kind in layers:
		if kind not in ["plate","underwater_light"] and is_instance_valid(layers[kind]): layers[kind].valley=null
	if is_instance_valid(native_canvas): native_canvas.queue_free()
	layers.clear()
