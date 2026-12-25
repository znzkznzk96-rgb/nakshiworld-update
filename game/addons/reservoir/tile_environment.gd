extends RefCounted
# 시간대 그림 두 겹(하늘·땅) 위에 움직이는 풍경을 얹는다. plate는 효과들이 붙는 원래 그림 좌표계다.
const Times = preload("res://addons/reservoir/spot_time.gd")
const SOURCE := Vector2(801,1962)
const DECK_Y := 887.0
const WATER_Y := 977.0
const SAND_Y := 1790.0
var root: Node2D
var plate: Node2D
var sky: Sprite2D
var land: Sprite2D
var vine: Sprite2D   # 흔들리는 덩굴과 물풀
var weed: Sprite2D
var clouds: Node2D
var native := false
var native_canvas: CanvasLayer
var map_rect := Rect2()
var light:Node2D
var surface_water:Node2D
var sea_surface:ColorRect
var scenery:Node2D
var night_glow:Node2D
func setup(m) -> void:
 root=Node2D.new();root.name="TileSeaBackground";root.z_index=-20
 root.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
 native=is_instance_valid(m.text_layer) and m.get_viewport() is SubViewport and m.text_layer.get_viewport()!=m.get_viewport()
 if native:
  native_canvas=CanvasLayer.new();native_canvas.name="TileSeaNativeBackground";native_canvas.layer=-1
  m.text_layer.get_viewport().add_child(native_canvas);native_canvas.add_child(root)
  m.tree_exiting.connect(dispose,CONNECT_ONE_SHOT)
 else: m.add_child(root)
 sky=Times.sprite(2,"sky");root.add_child(sky)
 clouds=load("res://addons/reservoir/spot_clouds.gd").new();root.add_child(clouds)
 clouds.setup([[1,120,96,1.2],[2,214,134,-0.8],[0,40,160,1.7],[3,190,78,-0.6]],[Color("fff2e6"),Color("ffffff"),Color("ffe6a4"),Color("86c2d8")],[Color("b49ccc"),Color("a6e4ea"),Color("c05c8c"),Color("275a8c")])
 land=Times.sprite(2,"land");root.add_child(land)
 vine=Times.plant(2,"vine",3.0);root.add_child(vine)
 weed=Times.plant(2,"weed",-4.0);root.add_child(weed)
 plate=Node2D.new();root.add_child(plate)
 sea_surface=ColorRect.new();sea_surface.set_script(load("res://addons/reservoir/sea_surface.gd"));sea_surface.setup(Rect2(0,828,SOURCE.x,WATER_Y-828),0.6,Color(1.0,0.97,0.85));plate.add_child(sea_surface)
 light=load("res://addons/reservoir/vertical_water_light.gd").new();light.name="TileVerticalWaterLight"
 plate.add_child(light)
 surface_water=load("res://addons/reservoir/tile_surface_water.gd").new()
 plate.add_child(surface_water)
 scenery=load("res://addons/reservoir/tile_scenery.gd").new();scenery.name="TileScenery";plate.add_child(scenery)
 night_glow=load("res://addons/reservoir/regional_night_glow.gd").new()
 night_glow.profile=1;night_glow.source_size=SOURCE;plate.add_child(night_glow)
 root.hide()
func layout(m) -> void:
 var view: Vector2=m.get_viewport_rect().size
 var scale: float=maxf(view.x/SOURCE.x,view.y/SOURCE.y)
 map_rect=Rect2((view-SOURCE*scale)/2.0,SOURCE*scale)
 plate.position=map_rect.position;plate.scale=Vector2.ONE*scale
 Times.place(sky,map_rect,view);Times.place(land,map_rect,view);clouds.follow(land,2);sea_surface.fit(land,2)
 Times.pin(vine,land,Vector2(100,124));Times.pin(weed,land,Vector2(56,774));scenery.dot=land.scale.x/scale
func update(dt:float,hour:float)->void:
 if is_instance_valid(root) and root.visible:clouds.update(dt,hour)
func update_atmosphere(night:float,h:float)->void:
 for node in [sky,land,vine,weed]:Times.apply(node,h)
 night_glow.set_strength(night)
 var tint:=Times.pick(h,[Color(0.90,0.82,0.96),Color.WHITE,Color(1.0,0.84,0.78),Color(0.52,0.70,0.92)])
 scenery.modulate=tint
 for i in surface_water.layers.size():
  var base:=Color(.35,.85,.82) if i==0 else Color(.66,.98,.90)
  surface_water.layers[i].material.set_shader_parameter("water_tint",base*tint)
func set_visible(value: bool) -> void:
 if is_instance_valid(root): root.visible=value
func dispose() -> void:
 if is_instance_valid(native_canvas): native_canvas.queue_free()
