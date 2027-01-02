extends RefCounted
# 시간대 그림 두 겹(하늘·바다)과 배. plate는 효과들이 붙는 원래 그림 좌표계다.
const Times = preload("res://addons/reservoir/spot_time.gd")
const SOURCE:=Vector2(1080,2640)
const DECK_Y:=1194.0
const WATER_Y:=1314.0
const SAND_Y:=2420.0
const BOB_AMPLITUDE:=1.5
const BOB_PERIOD:=4.2
var root:Node2D
var plate:Node2D
var sky:Sprite2D
var land:Sprite2D
var weed:Sprite2D   # 흔들리는 풀
var vein:Sprite2D   # 물속 벽 틈에서 숨 쉬듯 새는 빛
var dot:=1.5   # 배경 도트 한 칸의 크기(2배 확대 좌표로)
var boat:Sprite2D
var light:Node2D
var sea_surface:ColorRect
var native_canvas:CanvasLayer
var map_rect:=Rect2()
var elapsed:=0.0
var hour:=12.0
var back:Node2D   # 하늘과 섬 사이(별·구름·균열)
var redraw_clock:=0.0
var layers:Dictionary={}
var game:Node2D
var epoch   # 태고의 바다·멈춘 미래(epoch.gd)
func setup(m)->void:
	game=m
	root=Node2D.new();root.name="RiftBackground";root.z_index=-20;root.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	var native:bool=is_instance_valid(m.text_layer) and m.get_viewport() is SubViewport and m.text_layer.get_viewport()!=m.get_viewport()
	if native:
		native_canvas=CanvasLayer.new();native_canvas.name="RiftNativeBackground";native_canvas.layer=-1
		m.text_layer.get_viewport().add_child(native_canvas);native_canvas.add_child(root)
		m.tree_exiting.connect(dispose,CONNECT_ONE_SHOT)
	else:m.add_child(root)
	sky=Times.sprite(3,"sky");root.add_child(sky)
	back=Node2D.new();root.add_child(back)
	land=Times.sprite(3,"land");root.add_child(land)
	vein=Times.sprite(3,"vein");vein.name="RiftVeins";root.add_child(vein)
	weed=Times.plant(3,"weed",-4.0);root.add_child(weed)
	plate=Node2D.new();root.add_child(plate)
	sea_surface=ColorRect.new();sea_surface.set_script(load("res://addons/reservoir/sea_surface.gd"));sea_surface.setup(Rect2(0,1092,1080,WATER_Y-1092),0.46,Color(1.0,0.78,0.88));plate.add_child(sea_surface)
	add_scenery("sky",back)
	add_scenery("clouds",back)
	var tear=load("res://addons/reservoir/rift_tear.gd").new();tear.name="RiftOpenTears";tear.environment=self;back.add_child(tear);layers["open_tears"]=tear
	add_scenery("clouds_front",back)
	add_scenery("reflection",plate)
	for kind in ["fish","jellies","motes","bubbles"]:add_underwater(kind)
	for kind in ["rocks","surface"]:add_layer(kind)
	boat=Sprite2D.new();boat.name="RiftBoat";boat.centered=false;boat.scale=Vector2.ONE*3.0;plate.add_child(boat)   # 배경과 같은 도트 굵기
	Times.dress(boat,3,"boat")
	add_layer("foam")
	light=load("res://addons/reservoir/vertical_water_light.gd").new();light.source_rect=Rect2(0,WATER_Y,1080,1100);light.seed_offset=617.0;plate.add_child(light)
	root.hide()
func add_scenery(kind:String,parent:Node2D)->void:
	var n=load("res://addons/reservoir/rift_scenery.gd").new();n.name="Rift_scenery_"+kind;n.environment=self;n.kind=kind;parent.add_child(n);layers["scenery_"+kind]=n
func add_underwater(kind:String)->void:
	var n=load("res://addons/reservoir/rift_underwater.gd").new();n.name="Rift_underwater_"+kind;n.environment=self;n.kind=kind;plate.add_child(n);layers["underwater_"+kind]=n
func add_layer(kind:String)->void:
	var n=load("res://addons/reservoir/rift_layer.gd").new();n.name="Rift_"+kind;n.environment=self;n.kind=kind;plate.add_child(n);layers[kind]=n
func bob_offset()->float:return BOB_AMPLITUDE*sin(elapsed*TAU/BOB_PERIOD)
func layout(m)->void:
	var view:Vector2=m.get_viewport_rect().size
	var scale:float=maxf(view.x/SOURCE.x,view.y/SOURCE.y)
	map_rect=Rect2((view-SOURCE*scale)/2,SOURCE*scale)
	plate.position=map_rect.position;plate.scale=Vector2.ONE*scale;back.position=plate.position;back.scale=plate.scale
	Times.place(sky,map_rect,view);Times.place(land,map_rect,view);sea_surface.fit(land,3);Times.pin(weed,land,Vector2(0,742));Times.pin(vein,land,Vector2(0,598));dot=land.scale.x/scale/2.0
	update(0)
func update(dt:float)->void:
	if is_instance_valid(game):elapsed=game.clock
	if not is_instance_valid(boat):return
	var scale:float=maxf(.001,map_rect.size.x/SOURCE.x)
	boat.position=Vector2(-4,DECK_Y-306+bob_offset()/scale)
	if layers.has("open_tears"):layers["open_tears"].sync(elapsed)
	vein.modulate.a=.5+.5*sin(elapsed*.9)
	light.update_light(elapsed,12)
	if light.shader_material!=null:
		light.shader_material.set_shader_parameter("light_tint",epoch.GLEAM[epoch.shown] if epoch!=null and epoch.shown>0 else Times.pick(hour,[Color(.86,.72,1),Color(.80,.76,1),Color(1,.52,.62),Color(.60,.42,1)]))
		light.shader_material.set_shader_parameter("light_intensity",.40)
	redraw_clock+=dt
	if dt>0 and redraw_clock<1.0/30:return
	redraw_clock=0
	for n in layers.values():n.queue_redraw()
func update_atmosphere(h:float)->void:
	hour=h;Times.apply(sky,h);Times.apply(land,h);Times.apply(weed,h);Times.apply(vein,h);Times.apply(boat,h if epoch==null or epoch.shown==0 else epoch.HOUR[epoch.shown])
func tint()->Color:return Times.pick(hour,[Color(1.0,.92,.98),Color(1.12,1.10,1.12),Color(1.0,.78,.80),Color(.74,.72,1.0)])
func set_visible(value:bool)->void:
	if is_instance_valid(root):root.visible=value
func dispose()->void:
	for n in layers.values():n.environment=null
	game=null
	if is_instance_valid(native_canvas):native_canvas.queue_free()
