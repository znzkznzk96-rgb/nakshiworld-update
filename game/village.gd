extends RefCounted
var pouch_last_open: Array=[]
var pouch_error: String=""
var clean_high := false   # 손질 탭: 유니크 이상도 포함

const MAP_W: = 1800
const MAP_H: = 480

# 건물 그림 안에서 흔들리는 물건 [x, y, w, h, 흔들림(라디안)]: 시장의 매달린 생선과 랜턴들. 위쪽 끝을 중심으로 흔들린다.
const SWAY: = {
	"market": [[21, 89, 9, 16, 0.10], [32, 89, 8, 16, 0.10], [41, 89, 8, 16, 0.10], [80, 89, 9, 16, 0.10], [88, 89, 8, 16, 0.10], [4, 87, 9, 17, 0.06], [115, 87, 9, 17, 0.06]],
	"tackle": [[5, 83, 9, 17, 0.06], [111, 76, 9, 17, 0.06]],
	"forge": [[28, 86, 9, 17, 0.06], [88, 86, 9, 17, 0.06]],
	"aquarium": [[65, 93, 9, 17, 0.06], [143, 93, 9, 17, 0.06], [6, 79, 15, 32, 0.05], [188, 79, 15, 32, 0.05]],
	"hall": [[5, 96, 9, 17, 0.06], [126, 96, 9, 17, 0.06], [66, 35, 9, 12, 0.14]],
	"museum": [[5, 71, 9, 17, 0.06], [114, 71, 9, 17, 0.06]],
	"pet": [[16, 78, 9, 17, 0.06]],
}
const BUILD: = [
	["여객 선착장", "harbor", Rect2(0, -113, 220, 142), Vector2(95, -122)], 
	["어시장", "work", Rect2(370, -128, 128, 128), Vector2(434, -140)], 
	["낚시 상점", "up", Rect2(550, -132, 124, 132), Vector2(612, -144)], 
	["대장간", "forge", Rect2(720, -140, 150, 140), Vector2(795, -152)], 
	["수족관", "aqua", Rect2(920, -148, 208, 148), Vector2(1024, -160)], 
	["마을 회관", "hall", Rect2(1190, -145, 140, 145), Vector2(1260, -157)], 
	["어류 박물관", "museum", Rect2(1410, -128, 128, 128), Vector2(1474, -140)], 
	["펫 오두막", "pet", Rect2(1585, -125, 140, 125), Vector2(1655, -137)]
]
const CHIEF_POS: = Vector2(1270, 14)
const CHIEF_TALK: = ["배가 주민들을 태워 오고 있다네.", "회관에서 어장을 관리해 보게!", "수족관에 물고기를 전시하면 수입이 늘지."]
const GREET: = {"up": "장비와 미끼를 챙겨요!", "bait": "오늘은 어떤 미끼를 쓸까요?", "aqua": "우리 물고기를 보러 와요!", "museum": "만난 물고기를 기록해요!", "work": "판매와 손질을 맡겨요!", "harbor": "더 큰 배로 손님을 맞아요!", "hall": "어장을 키워 더 오래 낚시해요!", "forge": "낚싯대를 고르고 강화해요!"}
const KEEPER: = {"up": "k_up", "bait": "k_bait", "aqua": "k_aqua", "museum": "k_museum", "work": "k_work", "harbor": "k_work", "hall": "chief", "forge": "k_up"}
const PARTS: = [["float", "찌", "★2 입질 해금", 660], ["hook", "바늘", "★3 입질 해금", 1320], ["line", "줄", "★4 입질 해금", 2376], ["reel", "릴", "모든 ★ · 주인 자격", 3960]]
const SOUL_STAR: = [1, 2, 4, 8, 20]
const SOUL_GRADE: = [1, 2, 4, 8, 16]
const FACILITIES = preload("res://addons/reservoir/facility_growth.gd")
const UPGRADE_COST = FACILITIES.BOAT_COST
const FORGE_COST: = [120, 360, 900, 2100, 4800]
const POND_CAP_COST = FACILITIES.CAP_COST
const POND_REGEN_COST = FACILITIES.REGEN_COST
const ROD_NAME: = ["대나무 낚싯대", "카본 낚싯대", "원투 낚싯대", "선상 낚싯대", "심해 낚싯대", "은하 낚싯대"]
const ROD_COST: = [0, 8000, 140000, 2800000, 18000000, 180000000]
var museum_region := 0
var bundle_preview = preload("res://addons/reservoir/bundle_preview.gd").new()
var market_list = preload("res://addons/reservoir/market_list.gd").new()
var commerce = preload("res://addons/reservoir/commerce.gd").new()
var enhancement = preload("res://addons/reservoir/enhancement.gd").new()
var art: = {}
var rods: = []
var tex: = {}
var people_frames: = []
var tool_icons: = {}
var shop_styles: = {}
var active_style: = {}
var sb_plaque: StyleBoxTexture
var res: = []
var locals: = []
var foreground: Node2D
const TIME = preload("res://addons/reservoir/village_time.gd")
var lights: Node2D
var shadow_skew: = 0.55
var shadow_alpha: = 0.34
var backdrop: Node2D
var mirror: ColorRect
var grade: ColorRect
var bird_layer: Node2D
var sway_images: Dictionary = {}
var base_xf: Transform2D = Transform2D.IDENTITY
var ground: = preload("res://addons/reservoir/town_ground.gd").new()
var life := preload("res://addons/reservoir/village_life.gd").new()
var birds := preload("res://addons/reservoir/village_birds.gd").new()
var pets := preload("res://addons/reservoir/village_pets.gd").new()
var visitors: = preload("res://addons/reservoir/visitors.gd").new()
var chief_say: = ""
var chief_t: = -10.0
var enter_t: = 0.0
var shop: = ""
var hut = null
var tab: = "sell"
var forge_tab: = "rods"
var rod_page: = 0
var pick_slot: = -1
var aqua_manage: = false
var aqua_page: = 0
var aqua_pick_page: = 0
var aqua_selected: = -1
var aqua_notice: = ""
var aquarium: = preload("res://addons/reservoir/aquarium_view.gd").new()
var stage := preload("res://addons/reservoir/shop_stage.gd").new()
var rects: = {}
var map_y: = 0.0
var camera_x: = 0.0
var zoom: = 1.0
var fingers: = {}
var pinching: = false
var pinch_distance: = 1.0
var pinch_zoom: = 1.0
var last_pinch: = -1000
var velocity: = 0.0
var pointer: = false
var dragging: = false
var down: = Vector2.ZERO
var last_pointer: = Vector2.ZERO
var ferry_clock: = 0.0
var arrival_clock: = 0.0
var arrival_count: = 0
var arrived: = false
var town_time: = 0.0

var coop:=false   # 시작 때만 true: 준비 작업을 여러 프레임에 나눠 한다
func setup() -> void :
	visitors.setup()
	if coop: await Engine.get_main_loop().process_frame
	enhancement.setup()
	if coop: await Engine.get_main_loop().process_frame
	for n in ["weight", "stock", "bridge", "smith", "smoke", "mountains", "forest", "water"]:
		art[n] = load("res://art/refresh52/%s.png" % ({"mountains": "ridge_native", "forest": "forest_native", "water": "water_native", "bridge": "bridge_joined"}.get(n, n)))
	art["terminal"] = load("res://art/refresh52/terminal_joined.png")
	art["water_near"] = load("res://art/refresh52/water_near.png")
	for n in ["cloud_wisp", "cloud_cumulus", "cloud_far"]: art[n] = load("res://art/atmosphere/%s.png" % n)
	if coop: await Engine.get_main_loop().process_frame
	for n in ["bamboo", "carbon", "surf", "boat", "deep", "galaxy"]:
		rods.append(load("res://art/refresh52/rod_%s.png" % n))
	for n in ["plaque", "chief", "res1", "res2", "k_up", "k_bait", "k_aqua", "k_museum", "k_work", "i_worm", "i_stringer", "i_bucket", "i_net", "i_ice"]:
		tex[n] = load("res://art/village/%s.png" % n)
	for n in ["market", "tackle", "forge", "aquarium", "hall", "museum", "dock", "bridge", "boat", "tree", "lamp", "hedge", "bench", "backdrop"]:
		tex[n] = load("res://art/town/%s.png" % n)
	tex["pet"] = load("res://art/town/pet_hut.png")
	if coop: await Engine.get_main_loop().process_frame
	for person in 6:
		var frames = []
		for frame in 4: frames.append(load("res://art/people/resident_%d_%d.png" % [person, frame]))
		people_frames.append(frames)
	if coop: await Engine.get_main_loop().process_frame
	var keeper_ids: = {"chief": 4, "k_up": 1, "k_bait": 0, "k_aqua": 3, "k_museum": 5, "k_work": 1, "res1": 0, "res2": 1}
	for n in keeper_ids: tex[n] = people_frames[keeper_ids[n]][1]
	for n in ["rod", "float", "hook", "line", "reel", "worm", "stringer", "bucket", "net", "ice", "hammer", "boat", "hall", "book", "coin"]:
		tool_icons[n] = load("res://art/tools_clean/%s_24.png" % n)
	if coop: await Engine.get_main_loop().process_frame
	for n in preload("res://addons/reservoir/equipment_art.gd").NAMES:
		tool_icons[n] = preload("res://addons/reservoir/equipment_art.gd").icon(n, 24)
	tool_icons.ice = tool_icons.ice1
	tool_icons.boat = load("res://art/tools_clean/boat_expand.png")
	tool_icons.coin = tool_icons.scale
	if coop: await Engine.get_main_loop().process_frame
	for k in GREET: shop_styles[k] = preload("res://addons/reservoir/shop_theme.gd").make(k)
	sb_plaque = StyleBoxTexture.new();sb_plaque.texture = tex.plaque
	sb_plaque.texture_margin_left = 10;sb_plaque.texture_margin_right = 10
	sb_plaque.texture_margin_top = 12;sb_plaque.texture_margin_bottom = 6

func capacity(m) -> int: return passengers(m)
func passengers(m) -> int: return FACILITIES.PASSENGERS[clampi(m.boat_lv,0,12)]
func interval(m) -> float: return float(FACILITIES.INTERVAL[clampi(m.boat_lv,0,12)])
func multiplier(m) -> float: return float(mini(capacity(m), passengers(m))) / 4.0 * 60.0 / interval(m)
func enter(m) -> void :
	enter_t = m.ui_clock;shop = "";stage.shop = "";pick_slot = -1;pointer = false;velocity = 0;fingers.clear();pinching = false
	if locals.is_empty():
		for i in 3:
			var local: Dictionary = visitors.create(m, i)
			local.state = 3;local.wait = randf_range(0.1, 2.0);local.x = [470.0, 820.0, 1360.0][i]
			local.local_min = maxf(350.0, local.x - 100.0);local.local_max = minf(1510.0, local.x + 100.0);local.local_dir = -1 if i == 1 else 1
			locals.append(local)
	clamp_camera(m)
	if res.is_empty(): ferry_clock = 0;arrived = false

func clamp_camera(m) -> void :
	camera_x = clampf(camera_x, 135.0 / zoom - 135.0, MAP_W - 135.0 - 135.0 / zoom)
func set_zoom(m, value: float, focus_x: float = 135.0) -> void :
	var world_focus: = camera_x + 135 + (focus_x - 135) / zoom
	zoom = clampf(value, 0.65, 1.6)
	camera_x = world_focus - 135 - (focus_x - 135) / zoom
	clamp_camera(m);velocity = 0
func screen_to_map(m, p: Vector2) -> Vector2:
	var o = map_origin(m, m.get_viewport_rect().size.y)
	var anchor: = Vector2(135, map_y)
	return (p - anchor) / zoom + anchor - o
func _visible(x: float, margin: float = 80.0) -> bool:
	return absf(x - camera_x - 135) < 135.0 / zoom + margin

func input_event(m, e: InputEvent) -> bool:
	if shop != "" or m.market_open or m.settings_open or m.lesson_open or m.title_open or not m.trans.is_empty(): return false
	if e is InputEventScreenTouch:
		if e.pressed: fingers[e.index] = e.position - Vector2(m.ox, 0)
		else: fingers.erase(e.index)
		if fingers.size() >= 2 and not m.menu_open:
			var values = fingers.values()
			pinch_distance = maxf(1, values[0].distance_to(values[1]));pinch_zoom = zoom
			pinching = true;pointer = false;dragging = true;velocity = 0
		if pinching:
			last_pinch = Time.get_ticks_msec()
			if fingers.is_empty(): pinching = false;m._save_game()
			return true
	if e is InputEventScreenDrag and fingers.has(e.index):
		fingers[e.index] = e.position - Vector2(m.ox, 0)
		if fingers.size() >= 2 and pinching:
			var values = fingers.values()
			set_zoom(m, pinch_zoom * values[0].distance_to(values[1]) / pinch_distance, (values[0].x + values[1].x) / 2)
			return true
	if e is InputEventMouseButton or e is InputEventMouseMotion:
		if pinching or Time.get_ticks_msec() - last_pinch < 200: return true
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		set_zoom(m, zoom + (0.1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -0.1), e.position.x - m.ox);return true
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = e.position - Vector2(m.ox, 0)
		if e.pressed:
			pointer = true;dragging = false;down = p;last_pointer = p;velocity = 0
		elif pointer:
			pointer = false
			if not dragging: m.press(p)
		return true
	if e is InputEventMouseMotion and pointer:
		var p: Vector2 = e.position - Vector2(m.ox, 0)
		if absf(p.x - down.x) > 5 and not m.menu_open: dragging = true
		if dragging:
			camera_x -= (p.x - last_pointer.x) / zoom;clamp_camera(m)
			velocity = - (p.x - last_pointer.x) * 18.0 / zoom
		last_pointer = p
		return true
	return false

func _walk_y(x: float) -> float:
	return ground.deck_y(x)

func process(m, dt: float) -> void :
	town_time += dt
	enhancement.process(m, dt)
	if not pointer and shop == "" and not m.menu_open:
		camera_x += velocity * dt;clamp_camera(m)
		velocity = move_toward(velocity, 0, 350 * dt)
	ferry_clock += dt
	if ferry_clock >= 7.0 and not arrived:
		arrived = true;arrival_count = mini(capacity(m), passengers(m));arrival_clock = town_time
		var free: = maxi(0, capacity(m) - res.size())
		for i in mini(arrival_count, free):
			var passenger:Dictionary = visitors.create(m,i)
			passenger.x=136.0+ground.BOARDING_OFFSET
			passenger.lane=0.0
			passenger.from_ferry=true
			res.append(passenger)
	if ferry_clock > interval(m): ferry_clock = 0;arrived = false
	var keep = []
	for r in res:
		var previous_state: int = r.state
		visitors.update(r, dt)
		if previous_state == 0 and r.state == 1 and m.aqua_rate() > 0.0:
			m.aqua_acc += m.aqua_rate() * interval(m) / 60.0 / maxf(1.0, float(arrival_count))
			var reward: int = int(m.aqua_acc)
			if reward > 0:
				r.reward = reward;r.reward_t = 2.2;m.gold += reward;m.aqua_acc -= reward;m._save_game()
		if r.state != 2 or r.x > 70: keep.append(r)
		else: visitors.remove(r)
	res = keep
	for local in locals: visitors.update(local, dt)

func map_origin(m, h: float) -> Vector2:
	map_y = roundf(clampf(h * 0.64, m.top_y + 230.0, h - m.bot_pad - 155.0))
	return Vector2( - roundf(camera_x), map_y)

func _sprite(m, n: String, p: Vector2, w: float = -1.0) -> void :
	var t: Texture2D = tex[n]
	if n == "chief": p.y += 1      # 그림 아래 한 칸이 비어 있다
	var sz: Vector2 = t.get_size() if w < 0 else t.get_size() * (w / t.get_width())
	var rect: = Rect2((p - Vector2(sz.x / 2, sz.y)).round(), sz.round())
	if n in ["market", "tackle", "forge", "aquarium", "hall", "museum", "pet", "tree", "bench"]:
		# 노을 그림자: 해가 오른쪽 뒤에 있어 그림자가 왼쪽 앞으로 눕는다
		m.draw_set_transform_matrix(base_xf * Transform2D(Vector2(1, 0), Vector2(shadow_skew, -0.16), p.round()))
		m.draw_texture_rect(t, Rect2(Vector2(-sz.x / 2, -sz.y), sz), false, Color(0.06, 0.03, 0.16, shadow_alpha))
		m.draw_set_transform_matrix(base_xf)
	if n == "chief":
		for delta in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]: m.draw_texture_rect(t, Rect2(rect.position + delta, rect.size), false, Color("080706"))
	if n in ["tree", "hedge"]:
		life.foliage(m, t, rect, town_time, p.x * 0.031)
	elif SWAY.has(n) and t.get_size() == rect.size:
		_sprite_sway(m, t, rect.position, n)
	else:
		m.draw_texture_rect(t, rect, false)

# 흔들리는 물건 자리는 비워 두고 건물을 그린 뒤, 그 조각만 위쪽 끝을 중심으로 살짝 흔들어 따로 그린다.
func _sprite_sway(m, t: Texture2D, pos: Vector2, n: String) -> void :
	var holes: Array = SWAY[n]
	var w: int = t.get_width()
	var h: int = t.get_height()
	var ys: Array = [0, h]
	for hl in holes:
		ys.append(hl[1]);ys.append(hl[1] + hl[3])
	ys.sort()
	for i in ys.size() - 1:
		var y0: int = ys[i]
		var y1: int = ys[i + 1]
		if y1 <= y0: continue
		var cov: Array = holes.filter(func(hl): return hl[1] <= y0 and hl[1] + hl[3] >= y1)
		cov.sort_custom(func(a, b): return a[0] < b[0])
		var xs: int = 0
		for hl in cov:
			if hl[0] > xs: m.draw_texture_rect_region(t, Rect2(pos + Vector2(xs, y0), Vector2(hl[0] - xs, y1 - y0)), Rect2(xs, y0, hl[0] - xs, y1 - y0))
			xs = hl[0] + hl[2]
		if xs < w: m.draw_texture_rect_region(t, Rect2(pos + Vector2(xs, y0), Vector2(w - xs, y1 - y0)), Rect2(xs, y0, w - xs, y1 - y0))
	if not sway_images.has(n): sway_images[n] = t.get_image()
	var img: Image = sway_images[n]
	for hl in holes:
		var wall: Color = img.get_pixel(maxi(hl[0] - 2, 0), hl[1] + hl[3] / 2)
		if wall.a < 0.9: wall = Color(0.2, 0.12, 0.07)
		m.draw_rect(Rect2(pos + Vector2(hl[0], hl[1]), Vector2(hl[2], hl[3])), wall)
		var angle: float = sin(town_time * 1.25 + hl[0] * 0.7) * hl[4]
		m.draw_set_transform_matrix(base_xf * Transform2D(angle, Vector2.ONE, 0.0, pos + Vector2(hl[0] + hl[2] / 2.0, hl[1])))
		m.draw_texture_rect_region(t, Rect2(-hl[2] / 2.0, 0, hl[2], hl[3]), Rect2(hl[0], hl[1], hl[2], hl[3]))
		m.draw_set_transform_matrix(base_xf)

func draw(m, h: float) -> void :
	var o = map_origin(m, h)
	var t: float = town_time
	if not is_instance_valid(foreground):
		foreground = Node2D.new();foreground.set_script(preload("res://addons/reservoir/village_foreground.gd"));foreground.z_index = 2;m.add_child(foreground)
	foreground.visible = m.scene == "village"
	foreground.position = Vector2(135, map_y) + (o - Vector2(135, map_y)) * zoom
	foreground.scale = Vector2.ONE * zoom
	foreground.queue_redraw()


	if not is_instance_valid(backdrop):
		backdrop = Node2D.new();backdrop.set_script(preload("res://addons/reservoir/village_backdrop.gd"));backdrop.v = self;m.add_child(backdrop)
	backdrop.visible = m.scene == "village"
	# 게임 시각에 따른 시간대 값(하늘·색보정·불빛)과 해 그림자 방향
	var hour: float = m.environment.hour()
	var st: Dictionary = TIME.at(hour)
	var sp: float = TIME.sun_p(hour)
	var sun_up: float = TIME.vis(sp)
	shadow_skew = - cos(clampf(sp, 0.0, 1.0) * PI) * 0.55
	shadow_alpha = lerpf(0.10, 0.34 * (0.45 + 0.55 * absf(cos(clampf(sp, 0.0, 1.0) * PI))), sun_up)
	backdrop.s = {"ox": m.ox, "vw": m.VW, "h": h, "o": o, "t": t, "cam": camera_x, "top": m.top_y + 165.0, "hour": hour, "st": st}
	backdrop.queue_redraw()
	if not is_instance_valid(bird_layer):
		bird_layer = Node2D.new();bird_layer.set_script(preload("res://addons/reservoir/village_bird_layer.gd"));bird_layer.v = self;bird_layer.z_index = 5;m.add_child(bird_layer)
	bird_layer.visible = m.scene == "village" and shop == ""
	var tc: Color = st.tint
	bird_layer.modulate = Color(tc.r, tc.g, tc.b, 1.0 - smoothstep(0.2, 0.7, st.star))
	bird_layer.s = {"vw": m.VW, "top": m.top_y + 165.0, "shore": o.y - 22, "t": t, "cam": camera_x, "water": o.y + 64.0, "ox": o.x, "base": base_xf}
	bird_layer.queue_redraw()
	if not is_instance_valid(mirror):
		mirror = ColorRect.new();mirror.mouse_filter = Control.MOUSE_FILTER_IGNORE;mirror.z_index = 4
		var mirror_mat := ShaderMaterial.new();mirror_mat.shader = preload("res://addons/reservoir/water_mirror.gdshader");mirror.material = mirror_mat
		m.add_child(mirror)
	mirror.visible = m.scene == "village" and shop == "" and absf(zoom - 1.0) < 0.01
	mirror.position = Vector2( - m.ox, roundf(o.y + 36));mirror.size = Vector2(m.VW + 2 * m.ox, 100)
	var screen: Vector2 = m.get_viewport_rect().size
	(mirror.material as ShaderMaterial).set_shader_parameter("shore_v", mirror.get_global_transform_with_canvas().origin.y / screen.y)
	(mirror.material as ShaderMaterial).set_shader_parameter("v_per_px", Vector2(1.0 / screen.x, 1.0 / screen.y))
	if not is_instance_valid(grade):
		grade = ColorRect.new();grade.mouse_filter = Control.MOUSE_FILTER_IGNORE;grade.z_index = 3
		var grade_mat := ShaderMaterial.new();grade_mat.shader = preload("res://addons/reservoir/village_grade.gdshader");grade.material = grade_mat
		m.add_child(grade)
	var grade_top: float = m.top_y + 157.0
	var grade_bottom: float = screen.y - m.bot_pad - 137.0
	grade.visible = m.scene == "village" and shop == "" and grade_bottom - grade_top > 120.0
	grade.position = Vector2( - m.ox, grade_top);grade.size = Vector2(m.VW + 2 * m.ox, maxf(0.0, grade_bottom - grade_top))
	(grade.material as ShaderMaterial).set_shader_parameter("v_per_px", Vector2(1.0 / screen.x, 1.0 / screen.y))
	(grade.material as ShaderMaterial).set_shader_parameter("tint", Vector3(tc.r, tc.g, tc.b))
	(grade.material as ShaderMaterial).set_shader_parameter("warm", st.warm)
	backdrop.s["tint_on"] = grade.visible;backdrop.s["grade_top"] = grade_top;backdrop.s["grade_bottom"] = grade_bottom
	if not is_instance_valid(lights):
		lights = Node2D.new();lights.set_script(preload("res://addons/reservoir/village_lights.gd"));lights.v = self;lights.z_index = 3;m.add_child(lights)
	lights.visible = grade.visible
	lights.position = Vector2(135, o.y) * (1.0 - zoom);lights.scale = Vector2.ONE * zoom
	lights.s = {"o": o, "st": st, "t": t}
	lights.queue_redraw()
	var world_text_start: int = m.text_items.size()
	var zoom_anchor: = Vector2(135, o.y)
	m.draw_set_transform(zoom_anchor * (1.0 - zoom), 0, Vector2(zoom, zoom))
	base_xf = Transform2D(0.0, Vector2(zoom, zoom), 0.0, zoom_anchor * (1.0 - zoom))


	for i in 3:
		var bx: float = fposmod(190.0 + i * 530.0 + t * 13.0, MAP_W + 40.0) - 20.0
		var by: float = 113.0 + i * 14.0 + sin(t * 1.4 + i) * 3.0
		m.draw_line(Vector2(bx - 4, by), Vector2(bx, by + 2), Color("344b50"), 1)
		m.draw_line(Vector2(bx, by + 2), Vector2(bx + 4, by), Color("344b50"), 1)

	ground.draw(m, self, o)
	life.shore_contact(m, self, o, t)
	m.draw_texture_rect_region(art.terminal, Rect2((o + Vector2(0,-113)).round(),Vector2(220,134)), Rect2(0,0,220,134))
	
	var ferry_art := preload("res://art/town/passenger_ferry.png")
	var berth_x: float = 136.0 + ground.BOARDING_OFFSET - 185.0
	var ferry_left := lerpf(-float(ferry_art.get_width())-8, berth_x, clampf(ferry_clock/6.0,0,1))
	if ferry_clock>15: ferry_left=berth_x-(ferry_clock-15)*24
	var ferry_top := ground.deck_y(berth_x) - 50.0 + roundf(sin(t * TAU / 4.8) * 1.0)
	var ferry_x := ferry_left + ferry_art.get_width()*0.5
	var keel_y := ferry_top + ferry_art.get_height()
	life.hull(m, o + Vector2(ferry_left, 0), ferry_art.get_width(), keel_y, t)
	ground.wet_texture(m, ferry_art, Rect2((o + Vector2(ferry_left, ferry_top)).round(), ferry_art.get_size()), Rect2(Vector2.ZERO, ferry_art.get_size()), 4)
	life.hull_water(m, o + Vector2(ferry_left, 0), ferry_art.get_width(), keel_y, t)
	for x in [370.0, 885.0, 1370.0, 1575.0]:
		if _visible(x, 65):
			m.draw_rect(Rect2(o + Vector2(x - 9, 1), Vector2(18, 3)), Color(0.1, 0.16, 0.12, 0.3))
			_sprite(m, "tree", o + Vector2(x, 3))
	for x in [515.0, 1155.0]:
		if _visible(x, 65): _sprite(m, "hedge", o + Vector2(x, 0))
	var arts: = ["market", "tackle", "forge", "aquarium", "hall", "museum", "pet"]
	for i in 7:
		var b = BUILD[i + 1]
		if not _visible(b[2].get_center().x, b[2].size.x / 2 + 30): continue
		var building_base: Vector2 = o + Vector2(b[2].get_center().x, 0)
		ground.building_contact(m, tex[arts[i]], building_base)
		_sprite(m, arts[i], building_base + Vector2(0, 3))
		life.building_life(m, arts[i], building_base, t)
		var c: Vector2 = o + b[3]
		var w: float = maxf(54, m._text_w(b[0], 10) + 16)
		if o.y + (c.y - o.y) * zoom > m.top_y + 157:
			m.draw_style_box(m.hud_reference_style, Rect2(c.x - w / 2, c.y - 10, w, 23))
			m._text(b[0], c + Vector2(0, 3), 10, Color("fff0d1"), true, w - 8)

		var chimney: Dictionary = {0: Vector2(24, -130), 1: Vector2(26, -128), 5: Vector2(-29, -119), 6: Vector2(16, -83)}
		if chimney.has(i):
			for n in 3:
				var cage: float = fposmod(t * 0.12 + n / 3.0 + i * 0.3, 1.0)
				var cpos: Vector2 = building_base + chimney[i] + Vector2(sin(t * 0.5 + n + i) * 4 + cage * 6, - cage * 22)
				m.draw_texture(art.smoke, cpos.round(), Color(0.85, 0.89, 0.88, (1 - cage) * 0.24))
		if i == 2:
			for n in 3:
				var age: float = fposmod(t * 0.14 + n / 3.0, 1.0)
				var pos: Vector2 = o + Vector2(b[2].get_center().x + sin(t * 0.4 + n) * 5, - b[2].size.y - 25 - age * 24)
				m.draw_texture(art.smoke, pos.round(), Color(0.85, 0.89, 0.88, (1 - age) * 0.28))
	for x in [695.0, 1355.0]:
		if _visible(x, 50): _sprite(m, "bench", o + Vector2(x, ground.STREET_FOOT_Y))
	for n in mini(m.pond_cap_lv,6):
		var x: float = 400 + n * 245
		if _visible(x, 35): _sprite(m, "hedge", o + Vector2(x, ground.STREET_FOOT_Y), 38)

	birds.draw_sparrows(m, o, t, base_xf)
	pets.draw_animals(m, o, t, base_xf, func(x): return _visible(x, 30))
	pets.draw_butterflies(m, o, t, base_xf, func(x): return _visible(x, 30))
	pets.draw_perch(m, o, t, base_xf, func(x): return _visible(x, 30))
	for r in res + locals:
		visitors.sync(self, m, r, o)
		if r.state != 1 and _visible(r.x, 24):
			var p: Vector2 = o + Vector2(r.x, visitor_y(r) + r.lane)
			m.draw_rect(Rect2(p + Vector2(-7, -1), Vector2(14, 2)), Color(0.1, 0.15, 0.1, 0.22))
		if r.reward_t > 0.0 and _visible(r.x, 36):
			var reward_pos: Vector2 = o + Vector2(r.x, _walk_y(r.x) - float(r.height) - 8)
			m._text("+%d 비늘" % r.reward, reward_pos, 9, Color("ffe07a"), true, 82, true)
	if _visible(CHIEF_POS.x, 24):
		_sprite(m, "chief", o + CHIEF_POS)
	life.foreground(m, self, o, t)

	if _visible(100, 120):
		var c: Vector2 = o + Vector2(95, -122)
		if o.y + (c.y - o.y) * zoom > m.top_y + 157:
			m.draw_style_box(m.hud_reference_style, Rect2(c.x - 46, c.y - 10, 92, 23))
			m._text("여객 선착장", c + Vector2(0, 3), 10, Color("fff0d1"), true)
	m.draw_set_transform_matrix(base_xf)
	for i in 36:
		var dx: float = o.x + fposmod(i * 113.7 + t * (1.6 + (i % 4) * 0.5), float(MAP_W))
		var dy: float = o.y - 150.0 + fposmod(i * 53.7 + sin(t * 0.3 + i) * 10.0 - t * (0.8 + (i % 3) * 0.3), 170.0)
		var da: float = (0.20 + 0.12 * sin(t * 0.9 + i * 1.7)) * smoothstep(o.y - 150.0, o.y - 120.0, dy) * (1.0 - smoothstep(o.y + 5.0, o.y + 20.0, dy))
		m.draw_circle(Vector2(roundf(dx), roundf(dy)), 3.0, Color(1.0, 0.85, 0.6, da * 0.35))
		m.draw_circle(Vector2(roundf(dx), roundf(dy)), 1.0, Color(1.0, 0.92, 0.75, da))
	m.draw_set_transform(Vector2.ZERO)
	for i in range(world_text_start, m.text_items.size()):
		m.text_items[i][1] = zoom_anchor + (m.text_items[i][1] - zoom_anchor) * zoom
		m.text_items[i][7] *= zoom

	# World labels share the top text layer; remove only labels hidden by a notice.
	var notice: Rect2=m.tip_rect()
	if notice.has_area():
		for i in range(m.text_items.size()-1,world_text_start-1,-1):
			var it: Array=m.text_items[i]
			var scale: float=it[7]
			var size: Vector2=it[0].get_string_size(it[2],HORIZONTAL_ALIGNMENT_LEFT,-1,it[5])*scale
			var left: float=it[1].x + ((it[4]*scale-size.x)/2.0 if it[3]==HORIZONTAL_ALIGNMENT_CENTER else 0.0)
			var bounds:=Rect2(Vector2(left,it[1].y-it[0].get_ascent(it[5])*scale),size)
			if bounds.intersects(notice): m.text_items.remove_at(i)

	if shop == "":
		rects.zoom=[]
		m.expedition.draw_strip(m)

func _bubble(m, c: Vector2, s: String) -> void :
	var w = minf(m._text_w(s, 9) * 1.15 + 24, 250.0)
	var x = clampf(c.x - w / 2, 4, m.VW - 4 - w)
	m.draw_style_box(m.sb_chip, Rect2(roundf(x), roundf(c.y - 22), roundf(w), 22))
	m._text(s, Vector2(x + w / 2, c.y - 7), 9, Color("382619"), true, w - 8)


func draw_bottom(m, h: float) -> void :
	if shop != "" or m._overlay_panel_open(): return
	var y: float = h - m.bot_pad - 99
	var br: = Rect2(52, y, 210, 34)
	rects.go = Rect2()
	m._draw_menu(y)
	var names: = ["처음", "중간", "끝"]
	var aims: = [0.0, MAP_W * 0.5 - 135.0 / zoom, float(MAP_W)]
	rects.nav = []
	for i in 3:
		var nr: = Rect2(8 + i * 85, y + 50, 79, 25)
		m._ui_style_box(m.sb_btn, nr)
		m._text(names[i], nr.position + Vector2(39, 17), 10, Color("382619"), true, 73)
		rects.nav.append([nr, aims[i]])
	m._text("좌우로 밀어 마을 둘러보기", Vector2(135, y - 9), 9, Color("fff0d1"), true, 248, true)
	var track: = Rect2(12, y - 4, 246, 2)
	m.draw_rect(track, Color("476363"))
	m.draw_rect(Rect2(track.position + Vector2(camera_x / MAP_W * 246, 0), Vector2(270.0 / MAP_W * 246, 2)), Color("e0c58a"))

func press(m, pos: Vector2) -> void :
	if shop != "" and m.inventory.pouch.opened: m.inventory.pouch.press(m,pos);return
	if shop != "": _shop_press(m, pos);return
	if rects.get("go", Rect2()).has_point(pos): m.start_trans("spots");return
	if m._menu_press(pos): return
	var zrects: Array = rects.get("zoom", [])
	for i in zrects.size():
		if zrects[i].has_point(pos):
			set_zoom(m, 1.0 if i == 1 else zoom + (-0.15 if i == 0 else 0.15));m._save_game();return
	for n in rects.get("nav", []):
		if n[0].has_point(pos): camera_x = n[1];clamp_camera(m);velocity = 0;return
	var lp: Vector2 = screen_to_map(m, pos)
	for b in BUILD:
		if b[2].has_point(lp) or Rect2(b[3] - Vector2(50, 12), Vector2(100, 25)).has_point(lp):
			open_shop(m, b[1]);return

var _badges: = {}
func _shop_badge(k: String) -> Texture2D:
	if not _badges.has(k):
		var img: = Image.new()
		img.load_png_from_buffer(Marshalls.base64_to_raw(FileAccess.get_file_as_string("res://art/rift/shop_%s.json" % k)))
		_badges[k] = ImageTexture.create_from_image(img)
	return _badges[k]

func open_shop(m, k: String) -> void :
	commerce.notice=""
	aqua_manage = false;aqua_page = 0;aqua_pick_page = 0;aqua_selected = -1;aqua_notice = ""
	bundle_preview.legacy_dex=false;bundle_preview.reset_ui()
	aquarium.reset()
	market_list.reset();clean_high=false
	shop = k;tab = "sell";forge_tab = "rods";rod_page = mini(m.rod_owned+1,5) if k=="forge" else m.rod_lv;pick_slot = -1;m.play("ui", -8.0)
	if k == "pet": _open_hut(m)

# 펫 오두막: 창(PetHutUI)은 마을 위에 얹고, 입력은 마을이 받아서 넘긴다
func _open_hut(m) -> void :
	if hut != null and is_instance_valid(hut): hut.queue_free()
	hut = preload("res://addons/reservoir/pet_hut/pet_hut_ui.gd").new()
	hut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hut.z_index = 60
	hut.restore(m.pet_hut, Time.get_unix_time_from_system())
	hut.pearl_total = m.pearl
	hut.state_changed.connect(func():
		m.pet_hut = hut.serialize();m.pearl = hut.pearl_total;m.apply_pet_effects();m._save_game())
	hut.closed.connect(func(): _close_hut(m))
	hut.noise.connect(func(n, db, pitch): m.audio_feedback.sound(m, n, db, pitch))
	hut.pearls_collected.connect(func(_n): m.audio_feedback.sound(m, "spend_coin_2", -7.0, 1.2))
	m.add_child(hut)

func _close_hut(m) -> void :
	shop = ""
	if hut != null and is_instance_valid(hut): hut.queue_free()
	hut = null
	m._save_game()

func _draw_hut(m, h: float) -> void :
	var top: float = m.top_y + 78
	m.text_items = m.text_items.filter( func(it): return it[1].y < top)
	if hut == null or not is_instance_valid(hut): return
	var r: Rect2 = stage.fit(m, h, hut.PH)
	if r.size.y < hut.PH: r = Rect2(8, minf(top + 6.0, h - hut.PH - 4.0), 254, hut.PH)      # 낮은 화면은 천막 없이 창만. 맨 아래 칸 단추가 잘리지 않게 위로 올린다
	stage.begin(self, m, h, r);stage.finish(m)
	hut.dim = r.position.y < top - 10.0      # 위쪽 표시줄 자리까지 써야 하는 낮은 화면은 표시줄을 걷고 뒤를 어둡게 한다
	if hut.dim: m.ui_commands = [];m.text_items = []
	var drop: float = roundf(26.0 * (1.0 - stage._pop(clampf((m.ui_clock - stage.t0) / 0.34, 0.0, 1.0))))      # 들어설 때 아래에서 올라온다
	hut.dim_margin = m.ox;hut.position.y = drop
	hut.size = Vector2(m.VW, h);hut.loud = float(m.SET.sfx)
	hut.panel_y = r.position.y
	hut.queue_redraw()
	for it in hut.texts():
		var one: Array = it.duplicate();one[1] += Vector2(0, drop);m.text_items.append(one)


func draw_shop(m, h: float) -> void :
	if shop == "": stage.leave(m, h);return
	if shop == "pet": _draw_hut(m, h);return
	if shop=="museum" and not bundle_preview.legacy_dex:
		bundle_preview.draw(m,h);return
	var top: float = m.top_y + 78
	m.text_items = m.text_items.filter( func(it): return it[1].y < top)

	if shop=="aqua":
		aquarium.draw_room(self,m,h)
		return
	var robot_shop: bool=shop=="forge" and forge_tab=="robot"
	var r: Rect2 = stage.fit(m, h, {"hall": 430.0, "forge": 460.0, "up": 460.0, "museum": 440.0}.get(shop, 380.0))
	stage.at_tab(m, forge_tab if shop=="forge" else tab, {"sell": 0, "bait": 1, "clean": 1, "pouches": 2, "buyback": 2, "gear_sell": 3, "rods": 0, "upgrade": 1, "robot": 2}.get(forge_tab if shop=="forge" else tab, 0))
	stage.begin(self, m, h, r)
	commerce.feedback_rect=Rect2(r.position+Vector2(9,-17),Vector2(r.size.x-18,18)) if stage.roomy() else Rect2(r.position+Vector2(47,14),Vector2(r.size.x-87,20))      # 거래 결과는 판 위로 쪽지처럼 올라온다. 낮은 화면에서는 가게 이름 자리에 잠깐 뜬다
	active_style = shop_styles[shop].duplicate()
	active_style.panel = stage.style("panel");active_style.card = stage.style("card");active_style.header = stage.style("button");active_style.ink = Color("382619")
	preload("res://addons/reservoir/shop_restyle.gd").panel(m,r)
	var header: = Rect2(r.position + Vector2(5, 5), Vector2(r.size.x - 10, 39))
	preload("res://addons/reservoir/shop_restyle.gd").header(m,header)
	var plate: = Rect2(header.position, Vector2(39, 39))
	m._ui_rect(plate, Color(0.02, 0.1, 0.12, 0.55))
	m._ui_rect(plate, Color(0.79, 0.6, 0.29, 0.9), false, 1.0)
	m._ui_texture(_shop_badge(shop), plate.position + Vector2(4, 4))
	var title: String = ""
	for b in BUILD:
		if b[1] == shop: title = b[0]
	if shop == "bait": title = "미끼 상점"
	m._text(title, Vector2(header.get_center().x, header.position.y + 23), 14, Color("fff0d1"), true, header.size.x - 82)
	var cr: = Rect2(header.end.x - 28, header.position.y + 7, 22, 23)
	if shop != "forge" or not enhancement.busy(): m._ui_texture(m.icons.close, cr.position)
	stage.body(m)
	rects = {"close": cr.grow(3), "panel": r, "rows": []}
	if shop=="museum":
		var back:=Rect2(82,r.position.y+46,106,24)
		m._ui_style_box(m.sb_btn,back);m._text("번들 보기",back.get_center()+Vector2(0,4),10,active_style.ink,true,92)
		rects.rows.append([back,"bundles"])
	elif not robot_shop and shop!="work" and shop!="up" and shop!="forge": m._text(GREET[shop], Vector2(135, r.position.y + 59), 9, active_style.ink, true, 232)
	var y: float = r.position.y + (50 if robot_shop or shop=="forge" else 78)
	match shop:
		"up":
			preload("res://addons/reservoir/fish_shop_ui.gd").draw(self,m,r);stage.finish(m);return
			for i in 4:
				var key: String = ["sell", "bait", "pouches", "gear_sell"][i]
				var tr := Rect2(r.position.x + 12 + i * 59, r.position.y + 69, 56, 24)
				m._ui_style_box(active_style.header if tab == key else m.sb_btn, tr)
				m._text(["장비", "미끼", "어혼", "팔기"][i], tr.get_center() + Vector2(0, 4), 9, Color("fff0d1") if tab == key else active_style.ink, true, 52)
				rects.rows.append([tr, "tab:" + key])
			y = r.position.y + 105
			if tab == "pouches": preload("res://addons/reservoir/soul_pouch_shop.gd").draw(self,m,r,y)
			elif tab == "bait": _draw_bait(m, r, y)
			elif tab == "gear_sell": m.equipment.draw_shop(self, m, r, y)
			else: _draw_up(m, r, y)
		"bait": _draw_bait(m, r, y)
		"aqua": _draw_aqua(m, r, y)
		"museum": _draw_museum(m, r, y)
		"work": _draw_work(m, r, y)
		"harbor": _draw_growth(m, r, y, true)
		"hall": _draw_hall(m, r, y)
		"forge": _draw_forge(m, r, y)
	stage.finish(m)


func _short(m, s: String, size: int, width: float) -> String:
	if m._text_w(s, size) <= width: return s
	while s.length() > 1 and m._text_w(s + "..", size) > width: s = s.left(s.length() - 1)
	return s + ".."

func _row(m, r: Rect2, y: float, icon: Texture2D, name: String, desc: String, btn: String, price: int, enabled: bool, act: String, reward_icon: Texture2D = null) -> void :
	var cell: = Rect2(r.position.x + 11, y, r.size.x - 22, 36)
	m._ui_style_box(active_style.card, cell)
	if icon:
		var fi: int = m.fish_tex.find(icon)
		var box: = Rect2(cell.position + Vector2(4, 3), Vector2(30, 30))
		if fi >= 0:
			var src: Rect2 = Rect2(m.fish_used[fi])
			var sz: Vector2 = src.size * minf(30 / src.size.x, 26 / src.size.y)
			m._ui_texture_rect_region(icon, Rect2(box.get_center() - sz / 2, sz), src)
		else:
			if icon == tool_icons.boat:
				var bh: float = 30.0 * icon.get_height() / icon.get_width()
				m._ui_texture_rect(icon, Rect2((cell.position + Vector2(3, 3 + (30.0 - bh) / 2.0)).round(), Vector2(30, bh).round()))
			elif icon in rods: m._ui_texture(icon, cell.position + Vector2(3, 2))
			else: m._ui_texture_rect(icon, box)
	m._text(_short(m, name, 12, 121), cell.position + Vector2(37, 15), 12, active_style.ink, false, 121)
	m._text(_short(m, desc, 10, 121), cell.position + Vector2(37, 29), 10, Color("675c4b"), false, 121)
	var button: = Rect2(cell.end.x - 67, y + 4, 62, 28)
	m._ui_style_box(active_style.header if enabled else active_style.card, button)
	var color: = Color("fff0d1") if enabled else Color("817767")
	if price > 0 or reward_icon:
		m._ui_texture_rect(reward_icon if reward_icon else m.icons.scale, Rect2(button.position + Vector2(4, 5), Vector2(18, 18)))
		m._text(btn if reward_icon else m.spots.price_text(price), button.position + Vector2(41, 18), 10, color, true, 38)
	else: m._text(_short(m, btn, 10, 58), button.position + Vector2(31, 18), 10, color, true, 58)
	if enabled or (price > 0 and not commerce.quote(self, m, act).is_empty()): rects.rows.append([button, act])


func _draw_up(m, r: Rect2, y: float) -> void :
	y = m.region_shop.draw_parts(m, self, r, y)
	y += 2
	m._text("보관통", Vector2(r.position.x + 18, y + 6), 9, Color("6a4a2a"))
	y += 12
	var nx: int = m.equipment.bag_progress + 1
	if nx < m.BAG_CAP.size():
		var ic: Texture2D = tool_icons[preload("res://addons/reservoir/equipment_art.gd").container_name(nx)]
		_row(m, r, y, ic, m.BAG_NAME[nx], "%s → %s" % [m._wtxt(m.bag_cap()), m._wtxt(m.BAG_CAP[nx])], "", m.BAG_PRICE[nx], m.gold >= m.BAG_PRICE[nx], "bag")
	else:
		_row(m, r, y, tool_icons.bag13, m.BAG_NAME[m.bag_lv], "지금은 이게 최고예요", "최고", 0, false, "")

func _draw_bait(m, r: Rect2, y: float) -> void :
	m.region_shop.draw_bait(m, self, r, y)

func _draw_aqua(m, r: Rect2, y: float) -> void :
	aquarium.draw(self, m, r, y)


func _draw_museum(m, r: Rect2, y: float) -> void :
	for area in 2:
		var b := Rect2(r.position.x+14+area*114,y-3,110,21)
		m._ui_style_box(m.sb_primary if area==museum_region else m.sb_btn,b)
		m._text("저수지" if area==0 else "거꾸로 폭포",b.get_center()+Vector2(0,3),9,Color("fff0d1") if area==museum_region else Color("513b29"),true,104)
		rects.rows.append([b,"museum_region:%d" % area])
	y += 23
	var got := 0;var grades := 0
	for local in 20:
		var seen: Array = m.fish_grades(museum_region*20+local)
		if not seen.is_empty(): got += 1
		grades += seen.size()
	m._text("어종 %d/20 · 등급 %d/100" % [got,grades],Vector2(135,y+6),10,Color("382619"),true)
	m._text("어종을 눌러 최대어 보기",Vector2(135,y+19),8,Color("68533d"),true,230)
	y += 27
	var pitch: float = minf(60,floorf((r.end.y-y-7)/5.0))
	for local in 20:
		var sp: int = museum_region*20+local
		var cell := Rect2(r.position.x+14+local%4*57,y+floori(local/4.0)*pitch,54,pitch-2)
		m._ui_style_box(m.sb_chip,cell)
		var seen: Array = m.fish_grades(sp)
		var known: bool = not seen.is_empty()
		var image := Rect2(cell.position+Vector2(5,3),Vector2(44,21))
		if known: m._ui_fish(sp,image)
		else:
			var used: Rect2i = m.fish_used[sp]
			var size: Vector2 = Vector2(used.size)*minf(44.0/used.size.x,21.0/used.size.y)
			m._ui_texture_rect_region(m.fish_silhouette(sp),Rect2(image.get_center()-size/2,size),Rect2(used),Color("3a4946"))
		m.inventory.label(m,m.FISH_NAME[sp] if known else "???",Vector2(cell.get_center().x,cell.position.y+33),42,8)
		for g in 5: m._ui_rect(Rect2(cell.position+Vector2(8+g*8,pitch-7),Vector2(6,3)),m._aura_col(g,m.ui_clock*1000,1) if g in seen else Color(0.3,0.25,0.2,0.25))
		if known: rects.rows.append([cell,"species:%d" % sp])

func _draw_work(m, r: Rect2, y: float) -> void :
	if tab!="buyback" or true: preload("res://addons/reservoir/market_ui.gd").draw(self,m,r);return
	var tabs = [["sell", "팔기"], ["clean", "손질"], ["buyback", "재구매"]]
	for i in 3:
		var tb = Rect2(r.position.x + 16 + i * 76, y, 72, 26)
		m.sb_btn.modulate_color = Color.WHITE if tab == tabs[i][0] else Color(0.7, 0.62, 0.55)
		m._ui_style_box(m.sb_btn, tb)
		m.sb_btn.modulate_color = Color.WHITE
		m._text(tabs[i][1], Vector2(tb.get_center().x, y + 17), 10, Color("513b29"), true, 70)
		rects.rows.append([tb, "tab:" + tabs[i][0]])
	y += 32
	if tab=="buyback": m.buyback.draw(self,m,r,y);return
	m._ui_texture_rect(tool_icons.scale if tab == "sell" else tool_icons.soul, Rect2(r.position.x + 16, y - 3, 16, 16), false)
	m._text(("보유 비늘 %d" % m.gold) if tab == "sell" else ("비늘조각 %d" % m.souls), Vector2(r.position.x + 35, y + 9), 9, Color("382619"))
	y += 16
	var items: Array = m.bag_items()
	market_list.draw(self,m,r,y,items)
	if items.is_empty(): return
	var total := 0
	for f in items: total += int(f.price)
	if tab == "sell":
		var b = Rect2(r.position.x + 30, r.end.y - 50, r.size.x - 60, 32)
		m._ui_style_box(m.sb_btn, b)
		m._text("모두 팔기  %d 비늘" % total, Vector2(b.get_center().x, b.position.y + 20), 11, Color("513b29"), true)
		rects.rows.append([b, "sellall"])

func soul_of(f: Dictionary) -> int:
	return SOUL_STAR[int(f.star)] * SOUL_GRADE[int(f.grade)]

func _draw_growth(m, r: Rect2, y: float, harbor: bool) -> void :
	var lv: int = m.boat_lv
	m._text("배 강화 %d / %d" % [lv,FACILITIES.max_level("boat")], Vector2(135, y + 8), 14, Color("382619"), true)
	y += 30
	m._text("한 번에 %d명 · %.0f초마다 입항" % [passengers(m), interval(m)], Vector2(135, y), 10, Color("382619"), true, 224)
	m._text("수족관 수익 배수 ×%.2f" % multiplier(m), Vector2(135, y + 40), 11, Color("376556"), true)
	y += 53
	if FACILITIES.unlocked(m,"boat"):
		var desc: String="다음 %d명 · %d초"%[FACILITIES.PASSENGERS[lv+1],FACILITIES.INTERVAL[lv+1]]
		_row(m,r,y,tool_icons.boat,"배 확장",desc,"",UPGRADE_COST[lv],m.gold>=UPGRADE_COST[lv],"boat")
	else: _row(m,r,y,null,"배 확장",FACILITIES.lock_label(m,"boat"),"잠김" if lv<FACILITIES.max_level("boat") else "완료",0,false,"")
	m._text("배가 커질수록 더 많은 손님이 방문해요.", Vector2(135, y + 62), 9, Color("6a4a2a"), true, 224)
	m._text("수족관 수익과 마을 방문객에 반영돼요.", Vector2(135, y + 80), 9, Color("6a4a2a"), true, 224)

func _draw_hall(m,r,y:float)->void:
	preload("res://addons/reservoir/shop_restyle.gd").hall(self,m,r,y)

func _draw_forge(m, r: Rect2, y: float) -> void :
	if enhancement.busy():
		enhancement.draw(self, m, r, y + 28);return
	for i in 3:
		var tr: Rect2 = Rect2(r.position.x + 14 + i * 75, y, 72, 25)
		var selected: bool = (i == 0 and forge_tab == "rods") or (i == 1 and forge_tab == "upgrade") or (i == 2 and forge_tab == "robot")
		preload("res://addons/reservoir/shop_restyle.gd").button(m,tr,["낚싯대", "강화", "포획 로봇"][i],selected,true)
		rects.rows.append([tr, "forgetab:" + ["rods", "upgrade", "robot"][i]])
	y += 31
	if forge_tab=="robot": m.capture_robot.draw_shop(m,r,y+3);return
	if forge_tab == "rods":
		preload("res://addons/reservoir/forge_layout.gd").new().draw_rods(self,m,r,y+3)
		return

	enhancement.draw(self, m, r, y)

func _shop_press(m, pos: Vector2) -> void :
	if shop == "pet":
		if hut != null and is_instance_valid(hut): hut.press(pos)
		return
	if shop=="museum" and not bundle_preview.legacy_dex:
		bundle_preview.press(m,pos);return
	if stage.press(m,pos): return
	m.play("ui")
	if enhancement.busy():
		for row in rects.get("rows", []):
			if row[0].has_point(pos): _act(m, row[1]);return
		return
	for row in rects.get("rows", []):
		if row[0].has_point(pos):
			if not commerce.request(self, m, row[1]): _act(m, row[1])
			return
	if rects.get("close", Rect2()).has_point(pos) or not rects.get("panel", Rect2()).has_point(pos):
		if pick_slot >= 0: pick_slot = -1
		elif shop == "aqua" and aqua_manage: aqua_manage = false
		else: shop = ""

func _act(m, a: String) -> void :
	if a.begins_with("rodselect:"): rod_page=clampi(int(a.get_slice(":",1)),0,5);return
	if a=="robot:manage": m.capture_robot.opened=true;return
	if m.capture_robot.action(m,a): return
	if a=="bundles": bundle_preview.legacy_dex=false;return
	if m.equipment.act(m, a): return
	if enhancement.act(self, m, a): return
	if aquarium.act(self, m, a): return
	if a in ["boat","pondcap","pondregen"]:
		if FACILITIES.purchase(m,a): m.play("catch");m.show_toast("시설 강화 완료!")
		else: m.show_toast("지역 해금·비늘·저장 상태를 확인해 주세요.")
		return
	# Common purchase/sale transaction. Nested equipment changes do not save separately.
	var before:Dictionary={}
	for field in ["gold","souls","owner_souls","bait","boat_lv","pond_cap_lv","pond_regen_lv","rod_lv","rod_owned","bag_lv","parts_owned","bag"]:
		var value=m.get(field);before[field]=value.duplicate(true) if value is Array or value is Dictionary else value
	var old_equipment:Dictionary=m.equipment.serialize().duplicate(true)
	var old_region:Dictionary=m.region_shop.serialize().duplicate(true)
	var old_buyback:Dictionary=m.buyback.serialize()
	var k = a.split(":")
	var n = int(k[1]) if k.size() > 1 else 0
	match k[0]:
		"pouch_open":
			var pi=m.inventory.pouch;pi.open(m);pouch_error=""
			if not pi.open_count(m,n): pouch_error=pi.error;pi.opened=false
			return
		"soul_pouch":
			var q: Dictionary=commerce.quote(self,m,a)
			if q.is_empty() or m.gold<int(q.price): return
			var before_gold: int=m.gold;var before_count: int=m.expedition.data.pouches
			pouch_error=""
			m.gold-=int(q.price);m.expedition.data.pouches+=int(q.target)
			if not m._save_game():
				m.gold=before_gold;m.expedition.data.pouches=before_count
				pouch_error="저장하지 못했어요. 구매가 취소됐어요."
			return
		"museum_region": museum_region=clampi(n,0,1);return
		"region": m.region_shop.region=clampi(n,0,5);return
		"baitmore":
			preload("res://addons/reservoir/fish_shop_ui.gd").others_open=(n==1);return
		"baitselect":
			if m.region_shop.bait_unlocked(n) and m.region_shop.bait_usable(m,n) and m.region_shop.stock(m,n)>0: m.region_shop.selected_bait=n;m._save_game()
			return
		"rpart":
			var q: Dictionary=commerce.quote(self,m,a)
			if q.is_empty() or m.gold<q.price: return
			var slot: int=int(k[2]);var key: String=m.region_shop.part_key(n,slot)
			m.gold-=int(q.price);m.parts_owned.append(key)
			if key not in m.equipment.unlocked_parts: m.equipment.unlocked_parts.append(key)
			m.equipment.equip(m,"part:"+key,true,false);m.play("catch")
		"bait":
			var q: Dictionary=commerce.quote(self,m,a)
			if q.is_empty() or m.gold<q.price: return
			var count: int=int(k[2]);m.gold-=int(q.price)
			if n==0: m.bait+=count
			else: m.region_shop.stocks[n]+=count
			if m.region_shop.bait_usable(m,n): m.region_shop.selected_bait=n
			m.play("ui")
		"species": m.inventory.open_species(n);return
		"open": open_shop(m, k[1]);return
		"rod":
			if n < 0 or n > m.rod_owned + 1 or n >= ROD_NAME.size() or n in m.equipment.rods or m.gold < ROD_COST[n]: return
			m.gold -= ROD_COST[n];m.equipment.rods.append(n);m.equipment.rod_equipped = true;m.rod_lv = n;m.rod_owned = maxi(m.rod_owned, n);m.play("catch");m.show_toast(ROD_NAME[n] + " 구매 완료!")
		"forgetab": forge_tab = k[1]
		"equip":
			m.equipment.equip(m, "rod:%d" % n, true,false)
		"part":
			var q: Dictionary = commerce.quote(self, m, a)
			if q.is_empty() or m.gold < q.price: return
			var p: Array = PARTS[n]
			m.gold -= p[3];m.parts_owned.append(p[0]);m.equipment.active_parts.append(p[0]);
			if p[0] not in m.equipment.unlocked_parts: m.equipment.unlocked_parts.append(p[0])
			m.show_toast("%s 장착!" % p[1], Color("ffd24a"));m.play("catch")
		"bag":
			var next: int = m.equipment.bag_progress + 1
			if next >= m.BAG_CAP.size() or m.gold < m.BAG_PRICE[next]: return
			m.gold -= m.BAG_PRICE[next];m.bag_lv = next;m.equipment.bag_progress = next;m.equipment.bags.append(next)
			m.show_toast(m.BAG_NAME[next] + "!", Color("ffd24a"));m.play("catch")
		"worm":
			if n not in [1, 10] or m.gold < n * m.region_shop.BAIT_PRICES[0]: return
			m.gold -= n * m.region_shop.BAIT_PRICES[0];m.bait += n;m.play("ui")
		"tab":
			tab = k[1];market_list.reset();clean_high=false
		"sell":
			var f: Dictionary = m.bag[n]
			var old_gold: int=m.gold
			m.buyback.remember(f);m.gold += int(f.price);m.bag.remove_at(n);commerce.report(m,"판매 완료 · +%d 비늘"%int(f.price),int(f.price));m.play("catch")
			preload("res://addons/reservoir/market_ui.gd").sold(self,m,a,old_gold,1)
		"sellall":
			var old_gold: int=m.gold;var count: int=m.bag_items().size()
			m.sell_all();preload("res://addons/reservoir/market_ui.gd").sold(self,m,a,old_gold,mini(5,count));return
		"cleanall": preload("res://addons/reservoir/market_ui.gd").ask_clean(self,m);return
		"cleanhigh":
			clean_high=not clean_high;return
		"cleanall_do":
			var gained:=0;var cleaned:=0;var owners:=0
			for i in range(m.bag.size()-1,-1,-1):
				var f: Dictionary=m.bag[i]
				if int(f.grade)>=preload("res://addons/reservoir/market_ui.gd").PROTECT_GRADE and not clean_high: continue
				gained+=PetEffects.boost_int(soul_of(f), m.pet_fx("scale"), randf());m.bag.remove_at(i);cleaned+=1
				if int(f.star)>=4: owners+=1
			if cleaned==0: return
			m.souls+=gained;m.owner_souls+=owners;m.show_toast("%d마리 손질 · 비늘조각 +%d"%[cleaned,gained]+(" · 주인의 혼 +%d"%owners if owners>0 else ""), Color("9fd8ff"));m.play("splash_s", -6.0)
		"clean":
			var f: Dictionary = m.bag[n]
			var soul_gain: int = PetEffects.boost_int(soul_of(f), m.pet_fx("scale"), randf());m.souls += soul_gain;var owner_gain: int = 1 if int(f.star) >= 4 else 0;m.owner_souls += owner_gain;m.bag.remove_at(n);m.show_toast("비늘조각 +%d" % soul_gain + (" · 주인의 혼 +1" if owner_gain > 0 else ""), Color("9fd8ff"));m.play("splash_s", -6.0)
	if not m._save_game():
		for field in before:m.set(field,before[field])
		m.equipment.restore(m,old_equipment);m.region_shop.restore(old_region);m.buyback.restore(old_buyback)
		commerce.report(m,"저장하지 못했어요. 거래가 취소됐어요.");m.show_toast(commerce.notice,Color("ffdc96"));stage.say="";stage.cheer_t=-10.0;return
	m.buzz(30)


func visitor_y(r: Dictionary) -> float:
	return lerpf(_walk_y(r.x), 14.0, smoothstep(310.0, 370.0, r.x))
