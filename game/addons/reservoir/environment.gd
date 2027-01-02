extends RefCounted
# Static plate and independently animated layers; world clock/save format unchanged.
const DAY_LENGTH := 1200.0
const SOURCE := Vector2(803,1959)
const DECK_Y := 846.0
const WATER_Y := 998.0
const HORIZON_Y := 715.0
const SAND_Y := 1750.0
const Times = preload("res://addons/reservoir/spot_time.gd")
const LAYER_ORDER := {
	"moon_glow":-29,"clouds":-27,"birds":-25,"surface_water":-22,
	"post_ripples":-21,"underwater_light":-19,"fish":-17,
	"sand_fish":-16,"bubbles":-13,
	"chimney_smoke":-24,"village_lights":-12,"lamp_light":-11,"fireflies":-10
}
var valley = preload("res://addons/reservoir/valley_environment.gd").new()
var tile = preload("res://addons/reservoir/tile_environment.gd").new()
var rift = preload("res://addons/reservoir/rift_environment.gd").new()
var office = preload("res://addons/reservoir/office_environment.gd").new()
var space = preload("res://addons/reservoir/space_environment.gd").new()
var rooms = preload("res://addons/reservoir/backrooms_environment.gd").new()
const ROOMS := 6   # 백룸은 낚시터 번호 뒤의 7번째 배경
var secrets: Array = []   # 낚시터마다 가끔 나타나는 고래와 괴물(spot_secrets.gd)
var shows: Array = []     # 낚시터 여섯 곳에서 늘 움직이는 연출과 짧은 연출(spot_show.gd)
var skies: Array = []     # 낚시터마다 다른 비·바람과 이벤트(spot_weather.gd)
var active_region := 0
var scene_visible := true
var backplate: Sprite2D
var root: Node2D            # 저수지 배경 층 모음. 실제 앱에서는 게임 화면 바깥(휴대폰 해상도)에 그린다
var native_canvas: CanvasLayer
var elapsed := 0.0
var scenery_softness := 1.0
var day_seconds := 0.0
var bottom := 447.0
var extra := 0.0
var canvas_height := 585.0
var layer: Node2D
var front: Sprite2D
var weed: Sprite2D   # 흔들리는 물풀
var water_layers: Array[Node2D] = []
var sea_surface: ColorRect
var light_layer: Node2D
var moon: Sprite2D
var atmosphere_layers: Array[Node2D] = []
var layers: Dictionary = {}
var map_rect := Rect2()
var glow: GradientTexture2D
var clouds: Array[Texture2D] = []
var game: Node2D
var redraw_clock := 0.0

func setup(m) -> void:
	var coop: bool=m.cooperative_boot
	game=m;backplate=m.bg_node;root=Node2D.new();root.name="ReservoirLayers"
	if is_instance_valid(m.text_layer) and m.get_viewport() is SubViewport and m.text_layer.get_viewport()!=m.get_viewport():
		native_canvas=CanvasLayer.new();native_canvas.name="ReservoirNativeBackground";native_canvas.layer=-1;m.text_layer.get_viewport().add_child(native_canvas);native_canvas.add_child(root)
		m.tree_exiting.connect(func():if is_instance_valid(native_canvas):native_canvas.queue_free(),CONNECT_ONE_SHOT)
	else:m.add_child(root)
	backplate.reparent(root,false)
	backplate.z_index=-30;backplate.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	moon=Sprite2D.new();moon.name="ReservoirMoon";moon.z_index=-28
	moon.texture=load("res://art/bg/spots/moon.png")
	moon.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(moon)
	if coop: await m.get_tree().process_frame
	front=Times.sprite(0,"land");front.name="ReservoirTerrainOcclusion";front.z_index=-26;root.add_child(front)
	var gradient:=Gradient.new()
	gradient.offsets=PackedFloat32Array([0.0,0.25,0.6,1.0])
	gradient.colors=PackedColorArray([Color(1,1,1,0.6),Color(1,1,1,0.32),Color(1,1,1,0.07),Color(1,1,1,0)])
	glow=GradientTexture2D.new();glow.gradient=gradient;glow.width=128;glow.height=128
	glow.fill=GradientTexture2D.FILL_RADIAL;glow.fill_from=Vector2(0.5,0.5);glow.fill_to=Vector2(0.5,0)
	for i in 4:clouds.append(load("res://art/bg/spots/cloud_%d.png"%i))
	for kind in LAYER_ORDER:
		if coop: await m.get_tree().process_frame
		var node:=Node2D.new();node.name="Reservoir_"+kind
		node.set_script(load("res://addons/reservoir/reservoir_layer.gd"));node.environment=self;node.game=m;node.kind=kind
		node.z_index=LAYER_ORDER[kind];node.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
		if kind=="underwater_light":
			var rays:=ShaderMaterial.new();rays.shader=load("res://addons/reservoir/vertical_water_light.gdshader");node.material=rays
			rays.set_shader_parameter("source_pixels",Vector2(803,820))
			rays.set_shader_parameter("seed_offset",399.67199999999997)
		if kind=="clouds":node.material=cloud_material()
		root.add_child(node);layers[kind]=node
	weed=Times.plant(0,"weed",-4.0);weed.z_index=-14;root.add_child(weed)
	layer=layers.fish;light_layer=layers.underwater_light
	water_layers.assign([layers.surface_water,layers.post_ripples,layers.bubbles])
	atmosphere_layers.assign([layers.clouds,layers.birds,layers.fireflies])
	sea_surface=ColorRect.new();sea_surface.set_script(load("res://addons/reservoir/sea_surface.gd"));sea_surface.setup(Rect2(0,0,SOURCE.x,WATER_Y-HORIZON_Y),0.72,Color(1.0,0.96,0.82));sea_surface.z_index=-25;root.add_child(sea_surface)
	if coop: await m.get_tree().process_frame
	valley.setup(m)
	if coop: await m.get_tree().process_frame
	tile.setup(m)
	if coop: await m.get_tree().process_frame
	rift.setup(m)
	if coop: await m.get_tree().process_frame
	office.setup(m)
	space.setup(m)
	rooms.setup(m)
	_setup_secrets(m)

func _setup_secrets(m) -> void:
	# 낚시터마다 [이 층 바로 앞(하늘 연출), 이 층 바로 앞(물 위 연출)]. 물낯의 반짝임보다 앞에 둬야 고래가 물에 잠겨 보이지 않는다
	var spots: Array=[[null,front],[valley.sky,valley.land],[tile.sky,tile.sea_surface],[rift.back,rift.layers.scenery_reflection],[office.land,office.land],[space.sky,space.sea_surface],[null,null]]
	for i in spots.size():
		var one=load("res://addons/reservoir/spot_secrets.gd").new();secrets.append(one)
		if i==0:
			one.setup(m,0,root,root);one.back.z_index=-28;one.front.z_index=-20
		elif i==ROOMS:
			one.setup(m,i,rooms.plate,rooms.plate);one.back.scale=Vector2.ONE*4.0;one.front.scale=Vector2.ONE*4.0   # 백룸 그림은 한 칸이 4픽셀이다
		else:
			one.setup(m,i,spots[i][0].get_parent(),spots[i][1].get_parent())
			if i==4:one.add_over(m,3)
			one.back.get_parent().move_child(one.back,spots[i][0].get_index()+1)
			one.front.get_parent().move_child(one.front,spots[i][1].get_index()+1)

	# 연출: [하늘 그림, 땅 그림, 이 층 바로 앞(물 위 연출)]
	var stages: Array=[[null,null,null],[valley.clouds,valley.land,valley.land],[tile.clouds,tile.land,tile.sea_surface],[rift.back,rift.land,rift.layers.scenery_reflection],[office.land,office.land,office.plate.get_node("LampGlow")],[space.sky,space.land,space.sea_surface]]
	for i in stages.size():
		var one=load("res://addons/reservoir/spot_show.gd").new();shows.append(one)
		if i==0:
			one.stage(m,0,root,root,root);one.back.z_index=-28;one.mid.z_index=-26;one.front.z_index=-20
		else:
			one.stage(m,i,stages[i][0].get_parent(),stages[i][1].get_parent(),stages[i][2].get_parent())
			for q in [[one.front,2],[one.mid,1],[one.back,0]]:q[0].get_parent().move_child(q[0],stages[i][q[1]].get_index()+1)
		var sky=load("res://addons/reservoir/spot_weather.gd").new();skies.append(sky);sky.stage(m,i,one.back.get_parent(),one.mid.get_parent(),one.front.get_parent())
		for q in [[sky.back,one.back],[sky.mid,one.mid],[sky.front,one.front],[sky.shade,sky.front],[sky.glow,sky.shade]]:
			q[0].z_index=q[1].z_index;q[0].get_parent().move_child(q[0],q[1].get_index()+1)

# 낚시꾼과 게임 화면 사이. main.gd가 낚시꾼을 그린 바로 다음에 부른다
func draw_near(m) -> void:
	if scene_visible and active_region<skies.size():shows[active_region].near(m);skies[active_region].near(m)
## 고양이나 펫을 그리기 직전에 머리 뒤로 우산을 편다
func shelter(pen,at: Vector2,tone: Color) -> void:
	if scene_visible and active_region<skies.size():skies[active_region].umbrella(pen,at,tone)

func layout(m) -> void:
	active_region=ROOMS if m.rooms.active or m.erosion.inside(m) else m.active_region;m.tiles.layout(m);m.abyss.layout(m);m.epoch.layout(m);bottom=m.uw_bot;extra=m.oy;canvas_height=m.get_viewport_rect().size.y
	valley.layout(m);tile.layout(m);rift.layout(m);office.layout(m);space.layout(m);rooms.layout(m)
	if m.get_viewport() is SubViewport: m.get_viewport().transparent_bg=true
	var view: Vector2=m.get_viewport_rect().size
	# Uniform cover; never independent X/Y stretching.
	var scale: float=maxf(view.x/SOURCE.x,view.y/SOURCE.y)
	map_rect=Rect2((view-SOURCE*scale)*0.5,SOURCE*scale)
	Times.dress(backplate,0,"sky");Times.place(backplate,map_rect,view);Times.place(front,map_rect,view);Times.pin(weed,front,Vector2(0,754))
	if is_instance_valid(sea_surface): sea_surface.position=point(Vector2(0,HORIZON_Y));sea_surface.scale=Vector2.ONE*scale;sea_surface.fit(front,0)
	moon.position=point(Vector2(615,325)).round()+Vector2.ONE*0.5;moon.scale=front.scale
	var lands: Array=[front,valley.land,tile.land,rift.land,office.land,space.land]
	for i in lands.size():secrets[i].follow(lands[i]);shows[i].follow(lands[i]);skies[i].follow(lands[i])
	show_scene(scene_visible);update(0.0)

func point(source: Vector2) -> Vector2:
	return map_rect.position+source*map_rect.size/SOURCE

func source_rect(source: Rect2) -> Rect2:
	return Rect2(point(source.position),source.size*map_rect.size/SOURCE)

func night_strength() -> float:
	var h:=hour()
	if game!=null and game.abyss.here(game)>0: return 1.0
	if game!=null and game.epoch.here(game)>0: return [0.0,0.35,1.0][game.epoch.here(game)]
	if game!=null and active_region==4 and game.weather.show>0.0: return maxf(game.weather.show,_night(h))   # 정전이면 낮에도 랜턴이 켜진다
	return _night(h)
static func _night(h: float) -> float:
	return smoothstep(17.0,20.0,h) if h>=12.0 else 1.0-smoothstep(5.0,8.0,h)

func actor_tint() -> Color: return _actor_tint()*game.boss.light() if game.get("boss")!=null else _actor_tint()
func _actor_tint() -> Color:
	if active_region==ROOMS:return rooms.tint()   # 방 안이라 낮밤이 없다
	return _hour_tint()*(skies[active_region].ink() if not skies.is_empty() else Color.WHITE)
func _hour_tint() -> Color:
	if active_region==1:return Times.pick(hour(),[Color(0.92,0.82,0.90),Color.WHITE,Color(1.0,0.88,0.80),Color(0.62,0.74,0.95)])
	if active_region==2:return Times.pick(hour(),[Color(0.94,0.85,0.90),Color.WHITE,Color(1.0,0.88,0.80),Color(0.68,0.80,0.96)])
	# The nearby lantern illuminates the rig and cat, not only the plate behind them.
	return scenery_tint().lerp(Color(1.0,0.84,0.60),night_strength()*0.86)

func scenery_tint() -> Color:
	if game!=null and game.epoch.here(game)>0:return game.epoch.TINT[game.epoch.here(game)]
	return Times.pick(hour(),[Color(0.74,0.70,0.90),Color.WHITE,Color(1.0,0.80,0.72),Color(0.40,0.50,0.78)])

static func cloud_material() -> ShaderMaterial:
	var mat:=ShaderMaterial.new();mat.shader=load("res://addons/reservoir/spot_cloud.gdshader");return mat

func color_clouds(mat: ShaderMaterial,lit: Array,shade: Array) -> void:
	mat.set_shader_parameter("lit",Times.pick(hour(),lit));mat.set_shader_parameter("shade",Times.pick(hour(),shade))

func update(dt: float) -> void:
	game.tiles.update(game);game.abyss.update(game);game.epoch.update(game);valley.update(dt);rift.update(dt);office.update(dt);space.update(dt);rooms.update(dt);elapsed+=dt;day_seconds+=dt
	var h:float=hour()
	valley.update_atmosphere(night_strength(),h);tile.update(dt,h)
	for ss in [sea_surface,tile.sea_surface,rift.sea_surface]:
		if is_instance_valid(ss): ss.set_night(night_strength())
	tile.update_atmosphere(night_strength(),h)
	rift.update_atmosphere(h);office.update_atmosphere(h);space.update_atmosphere(h)
	if active_region in [1,2]:
		var ground=valley if active_region==1 else tile
		ground.night_glow.update_play(game,ground.map_rect)
	secrets[ROOMS].room=maxi(rooms.theme,0)
	var bare: bool=game.abyss.here(game)>0 or game.epoch.here(game)>0      # 4번과 5번의 구역은 제 연출(epoch_life.gd, abyss_life.gd)만 쓴다
	for i in secrets.size():secrets[i].update(dt,h,scene_visible and i==active_region and not bare)
	for i in shows.size():shows[i].update_show(dt,h,scene_visible and i==active_region and not bare,secrets[i].now!="");skies[i].update_sky(dt,h,scene_visible and i==active_region and not bare)
	valley.layers.underwater_light.update_light(elapsed,h)
	tile.light.update_light(elapsed,h)
	if not scene_visible or active_region!=0: return
	var night:=night_strength()
	moon.modulate=Times.pick(h,[Color(1.0,0.88,0.92,0.62),Color(0.86,0.94,1.0,0.44),Color(1.0,0.84,0.70,0.80),Color.WHITE])
	Times.apply(backplate,h);Times.apply(front,h);Times.apply(weed,h)
	color_clouds(layers.clouds.material,[Color("ffe0d4"),Color("ffffff"),Color("ffd08a"),Color("6f8fd0")],[Color("a37bb4"),Color("a4d2f8"),Color("a1487c"),Color("263f7e")])
	light_layer.material.set_shader_parameter("elapsed",elapsed)
	light_layer.material.set_shader_parameter("sun_shear",cos(clampf((h-6)/12,0,1)*PI)*.55*820.0/803.0)
	light_layer.material.set_shader_parameter("light_intensity",smoothstep(5.5,7.5,h)*(1-smoothstep(17,19,h)))
	# Environment motion30Hz, independent of gameplay RNG/physics.
	redraw_clock+=dt
	if dt>0.0 and redraw_clock<1.0/30.0: return
	redraw_clock=0.0
	for kind in layers: layers[kind].queue_redraw()

func show_scene(is_fishing: bool) -> void:
	rift.set_visible(is_fishing and active_region==3);office.set_visible(is_fishing and active_region==4);space.set_visible(is_fishing and active_region==5);rooms.set_visible(is_fishing and active_region==ROOMS)
	scene_visible=is_fishing;valley.set_visible(is_fishing and active_region==1);tile.set_visible(is_fishing and active_region==2)
	var show: bool=is_fishing and active_region==0
	if is_instance_valid(backplate):backplate.visible=show
	front.visible=show;moon.visible=show;weed.visible=show
	for kind in layers:layers[kind].visible=show
	if not secrets.is_empty():secrets[0].back.visible=show;secrets[0].front.visible=show
	if not shows.is_empty():
		for c in shows[0].canvases():c.visible=show
	if is_instance_valid(sea_surface): sea_surface.visible=show

func hour() -> float:
	return fposmod(8.0+day_seconds*24.0/DAY_LENGTH,24.0)

func clock_label() -> String:
	var h:=hour();var hh:=int(h)
	return "%d일째 %s %02d:%02d"%[1+int(day_seconds/DAY_LENGTH+8.0/24.0),"AM" if hh<12 else "PM",12 if hh%12==0 else hh%12,int((h-hh)*60.0)]

func set_hour(h: float) -> void:
	day_seconds=fposmod(h-8.0,24.0)/24.0*DAY_LENGTH;update(0.0)

func dispose() -> void:
	for one in secrets+shows+skies:one.dispose()
	secrets.clear();shows.clear();skies.clear()
	for kind in layers:
		layers[kind].environment=null;layers[kind].game=null
	layers.clear();game=null
