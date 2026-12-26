# 켜기 화면(root.gd)만 쓰는 타이틀 사본. addons/reservoir/title_storm.gd와 글자까지 같아야 한다(updater_verify가 확인한다).
# 켜기 화면이 읽은 파일은 업데이트를 적용한 뒤에도 옛것이 남으므로, 게임이 쓰는 파일과 이름을 나눠 둔다.
extends RefCounted
# 폭풍 타이틀(v2.34). 켜기 화면(root.gd)이 APK에 든 옛 title_screen.gd를 먼저 읽어 붙들고 있어서, 그 파일을 고쳐도 폰에서는 바뀌지 않는다. 그래서 새 이름으로 둔다.
# 가로 360칸짜리 도트 화면(view)에 그려 글자 층 바로 아래에 깐다. 거대한 물고기는 배 밑 한자리에 있고 번개가 칠 때만 보인다.
# elapsed가 0보다 작을 때는 컷신 다음의 이음 장면: 잔잔한 달밤에 먹구름이 몰려와 0초부터 폭풍이 된다. 그림·소리 만드는 법은 docs/design/title-storm

const W: = 360
const CYCLE: = 4.6
const STRIKES: = [0.40, 0.75, 1.20]
const POWER: = [0.22, 0.32, 1.0]
const PRELUDE: = 4.6      # 이음 장면 길이
const CALM: = -3.7      # 먹구름이 오기 직전의 달밤
const FAR_FLASH: = -1.5   # 이음 장면에서 멀리 번쩍하는 때
const TIPS: = [167, 174, 145, 110]      # 큰 번개 네 가지가 그림에서 끝나는 가로 자리(바다에 꽂히는 곳)
var root: Node2D
var view: SubViewport     # 도트 화면
var screen: Sprite2D
var logo: Sprite2D
var boat: Sprite2D
var parts: = {}
var elapsed: = 0.0      # 이야기가 흐르는 시각: 번개·먹구름·물고기
var drift: = 0.0      # 물결·비·등불은 elapsed+drift(flow)로 움직인다. 켜기 화면에서 이야기만 멈춰 세우고 물결은 계속 흐르게 한다
var flow: = 0.0
var hold: = false      # 달밤에 머문다(켜기 화면)
var hurry: = false      # 켜기 화면에서 이어진 타이틀: 먹구름이 빨리 몰려오고 로고는 이미 떠 있다
var leaving: = false
var again: = false
var quiet: = -6.0      # 타이틀 소리를 낮추는 만큼(dB). 컷신에서 이어질 때는 컷신 크기에서 시작해 천천히 여기까지 내려온다
var rects: = {}
var last_flash: = {}
var water: = 317.0      # 물낯 높이(칸)
var tall: = 880.0
var drawn: = 0
var dot: ImageTexture
func setup(m) -> void :
	var coop: bool=m.get("cooperative_boot")==true
	last_flash = flash_at(0.0)
	var over: bool = is_instance_valid(m.text_layer);var home: Node = m.text_layer.get_parent() if over else m
	root = Node2D.new();root.name = "StormTitle";root.z_index = 0 if over else 100;root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view = SubViewport.new();view.disable_3d = true;view.size = Vector2i(W, 880);view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST;root.add_child(view)
	screen = Sprite2D.new();screen.centered = false;screen.region_enabled = true;screen.scale = Vector2.ONE * (270.0 / W);screen.texture = view.get_texture();root.add_child(screen)
	var one: = Image.create(1, 1, false, Image.FORMAT_RGBA8);one.fill(Color.WHITE);dot = ImageTexture.create_from_image(one)
	_add("sky", dot, "sky");_add("moon", _art("moon"));_cloud("cloud1", 176)
	for i in [0, 1, 3]: _bolt(i)
	_cloud("cloud2", 130);_relit("far");_bolt(2);_paint("hit")      # 큰 번개는 산 앞 바다에 꽂힌다
	if coop: await m.get_tree().process_frame
	_add("abyss", dot, "abyss");_add("giant", _art("giant"), "giant");_paint("life");_relit("weed2");_relit("wall");_relit("weed1");_paint("deep")
	if coop: await m.get_tree().process_frame
	_add("sea_back", dot, "sea");boat = _add("boat", _art("boat"));boat.centered = true;_add("sea_front", dot, "sea");_paint("line");_add("glow", _art("glow")).visible = false;_add("rain", dot, "rain");_paint("veil")
	for part in [["far", 150.0, .30], ["cloud1", 130.0, .22], ["cloud2", 150.0, .16], ["wall", 400.0, .75], ["weed1", 400.0, .75], ["weed2", 400.0, .75]]: _tune(part[0], {"reach": part[1], "base": part[2]})
	_tune("sea_back", {"first": 0, "last": 2});_tune("sea_front", {"first": 3, "last": 3})
	logo = Sprite2D.new();logo.texture = _art("logo");logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR;root.add_child(logo)
	root.draw.connect(func(): root.draw_rect(Rect2(-m.ox, 0, 270 + m.ox * 2, tall * 270.0 / W), Color("02060c")))      # 화면이 넓을 때 양옆
	home.add_child(root)
	if over: home.move_child(root, m.text_layer.get_index())
	root.visibility_changed.connect(func(): if not root.visible: view.render_target_update_mode = SubViewport.UPDATE_DISABLED)
	root.visible = m.title_open or leaving
	update(m, 0)
func _art(name: String) -> Texture2D: return load("res://art/title_sea/%s.png" % name)
func _add(name: String, texture: Texture2D, shader: = "") -> Sprite2D:
	var it: = Sprite2D.new();it.name = name;it.texture = texture;it.centered = false
	if shader != "": it.material = ShaderMaterial.new();it.material.shader = load("res://art/title_sea/%s.gdshader" % shader)
	view.add_child(it);parts[name] = it;return it
func _relit(name: String) -> void : _add(name, _art(name + "_d"), "relit");_tune(name, {"lit": _art(name + "_l")})
func _cloud(name: String, high: int) -> void : _relit(name);parts[name].region_enabled = true;parts[name].region_rect = Rect2(0, 0, W, high);parts[name].texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
func _bolt(i: int) -> void :
	var it: Sprite2D = _add("bolt%d" % i, _art("bolt"), "bolt");it.region_enabled = true;it.region_rect = Rect2(0, 0, 300, 310)
func _paint(name: String) -> void :
	var it: = Node2D.new();it.name = name;it.draw.connect(paint.bind(name, it));view.add_child(it);parts[name] = it
func _tune(name: String, values: Dictionary) -> void :
	for key in values: parts[name].material.set_shader_parameter(key, values[key])
func dispose() -> void :
	if is_instance_valid(root): root.queue_free()
## 컷신이 끝난 다음: 검은 화면에서 달밤으로 밝아지며 시작한다
func arrive(m) -> void :
	elapsed = -PRELUDE;again = not m.title_open;m.title_open = true;quiet = 0.0;drawn = 0;hurry = false;update(m, 0);m.queue_redraw()
func storm(time: float) -> float: return smoothstep(-2.9, -0.4, time)
func rainy(time: float) -> float: return smoothstep(-1.7, 0.5, time)
## 번개의 세기. pulse 번쩍임, glow 남는 빛, reveal 물고기가 보이는 정도, shade 그림자만 보이는 순간, eye 눈빛
func flash_at(time: float) -> Dictionary:
	var phase: float = fposmod(time, CYCLE)
	var result: Dictionary = {"pulse": 0.0, "glow": 0.0, "reveal": 0.0, "front": 0.0, "shade": 0.0, "eye": 0.0, "age": 100.0, "event": -1, "cycle": floori(time / CYCLE)}
	if time < 0.0:      # 이음 장면: 구름 뒤에서 멀리 한 번 번쩍이고, 캄캄한 물속에서 눈이 뜨인다
		var since: float = time - FAR_FLASH
		if since >= 0.0: result.glow = .34 * exp(-since / .16) + (.26 * exp(-(since - .22) / .2) if since > .22 else 0.0);result.age = since
		result.eye = smoothstep(-1.2, -.5, time) * (.85 + .15 * sin(time * 9.0));return result
	for i in 3:
		var age: float = phase - STRIKES[i]
		if age < 0 or age > 2.4: continue
		var big: bool = i == 2
		result.pulse = maxf(result.pulse, POWER[i] * exp( - age / (.14 if big else .075)))
		result.glow = maxf(result.glow, POWER[i] * exp( - age / (.42 if big else .20)))
		result.event = i;result.age = age
		if big:
			result.shade = 1.0 if age < .05 else 0.0
			result.reveal = 0.0 if age < .05 else (.55 if age > .13 and age < .165 else 1.0) * (1.0 if age < .5 else pow(clampf(1.0 - (age - .5) / 1.15, 0, 1), 1.3))
			result.front = clampf((age - .03) / .22, 0, 1);result.eye = (1.0 - smoothstep(1.55, 1.95, age)) * (0.0 if age < .05 else 1.0)
		else: result.reveal = POWER[i] * 1.5 * exp( - age / .13);result.front = 1.0
	if time < STRIKES[0]: result.eye = 1.0 - smoothstep(0.0, .3, time)
	return result
## 물마루가 뾰족한 물결. sea.gdshader의 lift와 같은 식이라 배가 물결을 그대로 탄다
func _peak(a: float) -> float: return 1.0 - 2.0 * pow(absf(sin(PI * pow(fposmod(a / TAU, 1.0), 1.45))), .80)
func wave_y(x: float, _time: float) -> float:
	var time: float = flow;var a: float = (x + time * 32.0) * TAU / 150.0 + 2.1 * 3.0;var g: float = 1.0 + .34 * sin(x * .012 + time * .31 + 5.1)
	return 7.0 - 14.0 * lerpf(.16, 1.0, storm(elapsed)) * g * (.66 * _peak(a) + .22 * _peak(a * 1.83 + time * .8 + 1.7) + .12 * sin(a * 4.7 - time * 2.1))
func logo_pose(time: float) -> Vector2:
	var intro: float = clampf(time / 1.2, 0, 1)
	var scale: float = 1.0 + 0.72 * pow(1 - intro, 3)
	var angle: = 0.0
	if time > 1.25:
		var cycle: float = fposmod(time - 1.25, 5.0)
		if cycle < 1.6: angle = sin(cycle * 9) * 0.025 * sin(cycle / 1.6 * PI)
	return Vector2(scale, angle)
func button_enabled(time:float)->bool:return time>=STRIKES[2]
func button_alpha(time: float) -> float:
	return 1.0 if button_enabled(time) else .42*smoothstep(.20,.65,time)
func _luck(a: int, b: int) -> float: return float(hash(Vector2i(a, b)) % 997) / 997.0
func bolt_x(cycle: int, i: int) -> float: return roundf([60.0, 80.0, 118.0, 50.0][i] + _luck(cycle, i) * [240.0, 200.0, 134.0, 260.0][i])
## 큰 번개가 바다에 꽂히는 자리
func hit_x(cycle: int) -> float:
	var tip: int = TIPS[int(_luck(cycle, 32) * 4)];return bolt_x(cycle, 2) - 150 + (300 - tip if _luck(cycle, 22) > .5 else tip)
func update(m, dt: float) -> void :
	var lead = m.get_tree().root.get_meta("boot_title") if m.is_inside_tree() and m.get_tree().root.has_meta("boot_title") else null
	if lead != null and lead != self: elapsed = lead.elapsed;drift = lead.drift;hurry = true      # 켜기 화면이 겹쳐 사라질 때까지 같은 순간을 그린다
	else:
		var step: float = 0.0 if hold and elapsed >= CALM else (3.4 if hurry and elapsed < 0.0 and elapsed >= CALM else 1.0)
		elapsed += dt * step;drift += dt * (1.0 - step)
	flow = elapsed + drift
	if not is_instance_valid(root): return
	root.visible = m.title_open or leaving
	if not root.visible: return
	drawn += 1;view.render_target_update_mode = SubViewport.UPDATE_DISABLED if drawn > 4 and is_instance_valid(m.get("intro")) else SubViewport.UPDATE_ALWAYS      # 컷신이 덮고 있는 동안은 그리지 않는다
	if root.get_parent() != m:
		root.position.x = m.ox;var box = m.get_viewport().get_parent();root.modulate.a = box.modulate.a if box is CanvasItem else 1.0
	var h: float = m.get_viewport_rect().size.y
	tall = ceilf(h * W / 270.0);water = roundf(tall * .36)
	if view.size.y != int(tall): view.size = Vector2i(W, int(tall))
	last_flash = flash_at(elapsed)
	if elapsed > 6.0: quiet = move_toward(quiet, -6.0, dt * .33)
	var f: = last_flash;var calm: float = 1.0 - storm(elapsed);var deep: float = maxf(f.glow, f.reveal * .5);var bx: = Vector2(bolt_x(f.cycle, maxi(0, f.event)) if elapsed >= 0 else 70.0, 30)
	var rough: float = lerpf(.16, 1.0, 1.0 - calm);var x: float = roundf(180 + sin(flow * .8) * 5.0)
	boat.position = Vector2(x, roundf(water + wave_y(x, elapsed) - 15));boat.rotation = snappedf(clampf(atan((wave_y(x + 26, elapsed) - wave_y(x - 26, elapsed)) / 52.0) * .9, -.24, .24), .03)
	boat.modulate = Color(.80, .84, .96).lerp(Color(1.25, 1.3, 1.4), f.glow).lerp(Color(.92, .98, 1.15), calm * .6)
	var lamp: float = x - 41.0
	parts.sky.scale = Vector2(W, water + 12);_tune("sky", {"size": parts.sky.scale, "calm": calm, "flash": f.glow, "bolt": bx, "time": flow})
	parts.moon.visible = elapsed < -.5;parts.moon.position = Vector2(4, roundf(water * .43) - 176);parts.moon.modulate.a = 1.0 - smoothstep(-2.4, -.9, elapsed)
	for k in 2:      # 먹구름은 위에서 밀려 내려와 하늘을 덮는다
		var name: String = "cloud%d" % (k + 1);var down: float = 1.0 - pow(1.0 - clampf((elapsed + 3.7 - k * .5) / 2.9, 0, 1), 3.0)
		parts[name].position.y = roundf(lerpf(-190.0, 0.0, down));_tune(name, {"shift": flow * [5.0, 10.0][k], "flash": f.glow * [1.0, .8][k] + f.pulse * .35, "bolt": bx, "calm": calm * .8, "origin": parts[name].position})
	for i in 4:
		var bolt: Sprite2D = parts["bolt%d" % i];var age: float = fposmod(elapsed, CYCLE) - (STRIKES[i] if i < 3 else STRIKES[2] + .13)
		if drawn <= 4: age = 9.0      # 첫 번개에서 멈칫하지 않게 셰이더를 미리 한 번 그려 둔다(이때는 아무것도 안 보인다)
		bolt.visible = (elapsed >= 0 and age >= 0 and age < 1.0) or drawn <= 4
		if not bolt.visible: continue
		var c: int = f.cycle;bolt.flip_h = _luck(c, 20 + i) > .5;bolt.scale.y = maxf(1.0, (water - 6.0) / 303.0) if i == 2 else 1.0;bolt.position = Vector2(bolt_x(c, i) - 150, roundf(water - 6.0 - 303.0 * bolt.scale.y) if i == 2 else water - 300.0);_tune(bolt.name, {"cell": float(int(_luck(c, 30 + i) * 4) if i == 2 else 4 + int(_luck(c, 30 + i) * 2)), "age": age, "power": [.55, .7, 1.0, .8][i]})
	parts.far.position.y = water - 224;_tune("far", {"flash": f.glow, "bolt": bx, "calm": calm, "origin": parts.far.position})
	var low: float = tall - water
	parts.abyss.position.y = water;parts.abyss.scale = Vector2(W, low);_tune("abyss", {"span": low, "time": flow, "flash": deep, "calm": calm, "bolt": bx.x, "lamp": lamp, "glim": lamp_light()})
	parts.giant.position.y = water + 16;_tune("giant", {"time": elapsed, "flash": f.reveal, "front": f.front, "shade": f.shade, "eye": f.eye, "sink": low - 160.0 - m.bot_pad * W / 270.0})
	parts.wall.position.y = minf(water, tall - 660) if low > 660 else water
	parts.weed1.position = Vector2(6, water + 238);parts.weed2.position = Vector2(286, water + 184)
	for name in ["wall", "weed1", "weed2"]: _tune(name, {"flash": maxf(f.glow, f.reveal * .8), "bolt": Vector2(180, water), "calm": calm * .7, "origin": parts[name].position})
	for name in ["sea_back", "sea_front"]: parts[name].position.y = water - 80;parts[name].scale = Vector2(W, 160);_tune(name, {"time": flow, "rough": rough, "flash": f.glow, "bolt": hit_x(f.cycle) if f.event == 2 else bx.x, "calm": calm, "lamp": lamp, "glim": lamp_light()})
	parts.rain.scale = Vector2(W, water + 14);_tune("rain", {"size": parts.rain.scale, "time": flow, "amount": rainy(elapsed), "flash": f.glow, "lamp": lamp, "lamp_y": boat.position.y - 12})
	var kick: float = maxf(0.0, 1.0 - f.age / .38) if f.event == 2 else 0.0      # 큰 번개에 화면이 흔들린다
	screen.region_rect = Rect2(-roundf(sin(f.age * 95.0) * 2.4 * kick), -roundf(cos(f.age * 71.0) * 1.8 * kick), W, tall)      # 화면째 밀면 가장자리가 빈다. 읽는 자리만 옮기면 끝 칸이 이어져 보인다
	var land: = Vector2(1, 0) if hurry and elapsed < 1.2 else logo_pose(elapsed)
	logo.scale = Vector2.ONE * (.25 * land.x);logo.position = Vector2(135, maxf(m.top_y + 66, h * 0.155));logo.rotation = land.y
	logo.modulate = Color(1, 1, 1, smoothstep(-PRELUDE, CALM, elapsed) if hurry else smoothstep(0, 0.4, elapsed))
	root.queue_redraw()
	for name in ["hit", "life", "deep", "line", "veil"]: parts[name].queue_redraw()
func press(m, p: Vector2) -> void :
	if elapsed < 0: elapsed = 0.0;m.audio_feedback.title_gain = 0.0;return      # 이음 장면은 눌러서 건너뛴다. 소리는 새 자리에서 다시 부풀어 오른다
	if not button_enabled(elapsed): return
	if rects.get("start", Rect2()).grow(4).has_point(p):
		m.title_open = false;m.holding = false;m.play("ui", -6)
		var to: String = m.tour.home(m) if m.get("tour") != null else "village"      # 처음 온 사람은 컷신에서 이어 바로 호숫가로
		leaving = not again;again = false      # 설정에서 다시 봤으면 있던 자리로 돌아간다
		if leaving: m.start_trans(to)
		else: root.hide()
## 번개가 바다에 꽂힌 자리의 빛과 솟구치는 물방울
func _hit(n: Node2D) -> void :
	if last_flash.event != 2 or last_flash.age > .9: return
	var t: float = last_flash.age;var at: = Vector2(hit_x(last_flash.cycle), water - 20);var halo: Texture2D = parts.glow.texture
	n.draw_texture_rect(halo, Rect2(at - Vector2(96, 30), Vector2(192, 60)), false, Color(.42, .72, 1, minf(1.0, last_flash.glow * 1.3)));n.draw_texture_rect(halo, Rect2(at - Vector2(34, 17), Vector2(68, 34)), false, Color(.94, 1, 1, minf(1.0, last_flash.glow * 1.6)))
	for i in 26:
		var p: Vector2 = at + Vector2((_luck(i, 11) - .5) * 92.0 * t, 6.0 - (46.0 + _luck(i, 12) * 88.0) * t + 165.0 * t * t)
		if p.y < water - 10: n.draw_rect(Rect2(p.round(), Vector2.ONE * (2 if _luck(i, 13) > .72 else 1)), Color(.82, .95, 1, (1.0 - t / .9) * .9))
## 어둠 속을 떠다니는 빛나는 실. 불빛이 머리에서 꼬리로 흐르고, 번개가 치면 꺼졌다가 천천히 돌아온다
func _life(n: Node2D) -> void :
	if elapsed < 0: return
	var phase: float = fposmod(elapsed, CYCLE);var on: float = smoothstep(2.3, 3.6, phase) if phase > STRIKES[0] else 1.0
	if on <= .01 or elapsed < 2.0: return
	var from: = Vector2(390.0 - fposmod(elapsed * 9.0 + 190.0, 540.0), water + (tall - water) * .67 + sin(elapsed * .37) * 10.0)
	for i in 48:
		var u: float = i * .1;var p: Vector2 = from + Vector2(i * 2.7, sin(u * 1.7 - elapsed * 1.2) * (1.5 + u * 2.4));var glow: float = .24 + .76 * pow(maxf(0.0, sin(elapsed * 2.6 - i * .33)), 3.0);var tone: Color = Color("6ff4e4").lerp(Color("8a6bff"), i / 47.0)
		n.draw_rect(Rect2(p.round(), Vector2.ONE * (2 if i % 6 == 0 else 1)), Color(tone, on * glow * .85))
		if i % 6 == 0: n.draw_texture_rect(parts.glow.texture, Rect2(p.round() - Vector2(9, 9), Vector2(20, 20)), false, Color(tone, on * glow * .36))
## 캄캄한 물속의 눈들. 하나둘 뜨고 이쪽을 보다가, 번개가 치기 직전에 한꺼번에 사라진다. 그리고 번개 치기 전에 올라오는 거품
const EYES: = [["##.......", "####.....", "#+++##...", ".#+oo+##.", "..#+++##.", "....###.."], [".####.", "#++o+#", "#++o+#", ".####."], ["##...", "#++#.", ".#o+#", "..##."]]
const EYE_TONES: = [[Color("2c6a5c"), Color("a8f0c4")], [Color("6a5a1e"), Color("f4e27a")], [Color("6e1f22"), Color("ff7a5e")]]
func _eyes(n: Node2D, at: Vector2, kind: int, tone: Array, open: float, a: float) -> void :
	var art: Array = EYES[kind];var w: int = art[0].length();var r: float = [16, 12, 10][kind]
	var high: int = art.size();var gap: int = [5, 7, 4][kind]
	for side in 2:
		n.draw_texture_rect(parts.glow.texture, Rect2(at + Vector2((gap + w * .5) * (1 if side == 1 else -1) - r, high * .5 - r), Vector2(r, r) * 2), false, Color(tone[1], a * open * .26))
		for y in high:
			if absf(y - high * .55) > high * .5 * open + .5: continue      # 눈꺼풀
			for x in w:
				var c: String = art[y][x]
				if c == ".": continue
				var lid: bool = open < .3;var col: Color = tone[0] if c == "#" or lid else (Color("04080c") if c == "o" else tone[1])
				n.draw_rect(Rect2(at + Vector2(x - w - gap if side == 0 else w - 1 - x + gap, y), Vector2.ONE), Color(col, a))
func _deep(n: Node2D) -> void :
	var phase: float = fposmod(elapsed, CYCLE);var c: int = floori(elapsed / CYCLE);var room: float = tall - water
	if elapsed > 2.5:
		var turn: int = c if phase > 2.0 else c - 1;var p: float = phase if phase > 2.0 else phase + CYCLE
		for i in 4:
			var from: float = 2.75 + i * .34 + _luck(turn, 40 + i) * .2;var to: float = 4.72 + _luck(turn, 45 + i) * .12
			if p < from or p > to or _luck(turn, 36 + i) < .22: continue
			var wink: float = from + .6 + _luck(turn, 48 + i) * .5;var open: float = minf(minf((p - from) / .16, (to - p) / .07), 1.0 if absf(p - wink) > .07 else .1)
			var kind: int = [0, 1, 2, 1][i] if _luck(turn, 60 + i) > .35 else 2;var tone: Array = EYE_TONES[int(_luck(turn, 80 + i) * 3)]
			var at: = Vector2(roundf([92.0, 262.0, 170.0, 214.0][i] + (_luck(turn, 50 + i) - .5) * 44.0), roundf(water + room * [.44, .34, .27, .55][i] + (_luck(turn, 70 + i) - .5) * 40.0))
			_eyes(n, at, kind, tone, clampf(open, 0, 1), [.95, .8, .62, .8][i])
	for i in 16:
		var t: float = phase - 3.0 - i * .075;if t < 0: t += CYCLE
		if t > 1.9 or elapsed < 2.0: continue
		var y: float = water + 122 - t * (62.0 + _luck(i, 5) * 34.0);var x: float = 176 + sin(t * 5.0 + i * 1.7) * 4.0 + (_luck(i, 6) - .5) * 22.0;var r: int = int(_luck(i, 7) * 3)
		if y < water + 26: continue
		var tone: = Color(.45, .82, .86, .20 + .22 * _luck(i, 8) + last_flash.glow * .5);var p: = Vector2(roundf(x), roundf(y))
		if r == 0: n.draw_rect(Rect2(p, Vector2.ONE), tone)
		else:
			for d in [Vector2(0, -r), Vector2(0, r), Vector2(-r, 0), Vector2(r, 0)]: n.draw_rect(Rect2(p + d - (Vector2(r - 1, 0) if d.x == 0 else Vector2(0, r - 1)), Vector2(2 * r - 1, 1) if d.x == 0 else Vector2(1, 2 * r - 1)), tone)
## 배의 등불. 번개가 치기 직전에는 꺼질 듯 깜빡인다
func lamp_light() -> float:
	var near: float = smoothstep(3.9, 4.5, fposmod(elapsed, CYCLE)) if elapsed > 0 else 0.0
	return (.90 + .10 * sin(flow * 9.0) * sin(flow * 5.3)) * (1.0 - near * (.62 if _luck(int(elapsed * 14.0), 3) < .45 else .15))
## 낚싯대 끝에서 캄캄한 물속으로 내린 줄과 작은 미끼, 배의 등불
func _line(n: Node2D) -> void :
	var halo: Texture2D = parts.glow.texture;var lamp: Vector2 = (boat.position + Vector2(-39.5, -8).rotated(boat.rotation)).round()
	n.draw_texture(halo, lamp - Vector2(48, 48), Color(1, .60, .20, .56 * lamp_light()))
	var tip: Vector2 = boat.position + Vector2(50, -23).rotated(boat.rotation);var bait: = Vector2(tip.x + 5 + sin(flow * .9) * 6.0, water + 76 + sin(flow * 1.1) * 4.0);var last: = tip.round()
	for i in range(1, 19):
		var u: = i / 18.0;var p: = (tip.lerp(bait, u) + Vector2(sin(u * PI) * (5.0 + sin(flow * 1.3) * 3.0), 0)).round();n.draw_line(last + Vector2(.5, .5), p + Vector2(.5, .5), Color(.80, .90, .95, .6 if p.y < water + 8 else .32), 1);last = p
	bait = bait.round();n.draw_texture_rect(halo, Rect2(bait - Vector2(31, 30), Vector2(64, 64)), false, Color(1, .70, .32, .42))
	n.draw_rect(Rect2(bait + Vector2(-1, 0), Vector2(3, 2)), Color(1, .36, .26));n.draw_rect(Rect2(bait + Vector2(-1, 2), Vector2(3, 2)), Color(1, .95, .82));n.draw_rect(Rect2(bait + Vector2(0, 4), Vector2(1, 2)), Color(.72, .82, .88))
func paint(kind: String, n: Node2D) -> void :
	match kind:
		"hit": _hit(n)
		"life": _life(n)
		"deep": _deep(n)
		"line": _line(n)
		"veil":
			if elapsed < 0: n.draw_rect(Rect2(-4, -4, W + 8, tall + 8), Color(0, 0, 0, 1.0 - smoothstep( - PRELUDE, - PRELUDE + .9, elapsed)))
func draw_ui(m, h: float) -> void :
	var alpha: float = button_alpha(elapsed)
	var button: = Rect2(49, h - m.bot_pad - 107, 172, 34)
	rects.start = button
	if alpha > 0:
		var style: StyleBoxTexture = m.sb_primary.duplicate()
		style.modulate_color = Color(1, 1, 1, alpha)
		m._ui_style_box(style, button)
		var begin: int = m.text_items.size()
		m._text("게임 시작", button.get_center() + Vector2(0, 5), 14, Color(1, 0.96, 0.84, alpha), true, 150, true)
		m._text("화면 속 작은 배에서, 거대한 모험으로", Vector2(135, button.end.y + 20), 9, Color(0.72, 0.84, 0.85, alpha * 0.8), true, 244)
		var blur: float = (1 - alpha) * 1.8
		if blur > 0.05:
			var source: Array = m.text_items.slice(begin)
			for item in source:
				for offset in [Vector2( - blur, 0), Vector2(blur, 0)]:
					var copy: Array = item.duplicate();copy[1] += offset;copy[6].a *= 0.15;m.text_items.append(copy)
	if elapsed >= 0: m._text("v" + m._ver_name(), Vector2(135, h - m.bot_pad - 40), 8, Color(0.56, 0.7, 0.74, 0.7), true, 200)
