extends RefCounted
# 폭풍 타이틀(v2.34). 켜기 화면(root.gd)이 APK에 든 옛 title_screen.gd를 먼저 읽어 붙들고 있어서, 그 파일을 고쳐도 폰에서는 바뀌지 않는다. 그래서 새 이름으로 둔다.
# elapsed가 0보다 작을 때는 컷신 다음의 이음 장면: 잔잔한 달밤에 먹구름이 몰려와 0초부터 폭풍 타이틀이 된다. 그림·그물·소리 만드는 법은 docs/design/title-storm

const SOURCE_RECTS: = {"boat": Rect2(215, 140, 1364, 654), "wave": Rect2(0, 241, 2172, 329), "logo": Rect2(62, 68, 1664, 779), "guardian": Rect2(12, 7, 928, 1651)}
const CYCLE: = 4.6
const STRIKES: = [0.40, 0.75, 1.20]
const POWER: = [0.22, 0.32, 1.0]
const PRELUDE: = 4.6      # 이음 장면 길이
const FAR_FLASH: = -1.5   # 이음 장면에서 멀리 번쩍하는 때
const LOOP: = 27.6        # 물속 이야기 한 바퀴(번개 여섯 번): 얼굴이 떠오름 → 멀리 온몸 → 배 밑을 지나감 → 잠잠
const LAYER_NAMES: = ["plate", "moon", "clouds_far", "clouds_near", "sea_light", "school_far", "weed_back", "guardian", "reef", "school_near", "line", "depth_light", "bubbles_far", "waves_far", "boat", "waves_near", "bubbles_near", "rain_far", "rain_near", "lightning", "veil", "logo"]
var root: Node2D
var layers: = {}
var textures: = {}
var guardian: MeshInstance2D
var light: Sprite2D
var bones: PackedVector2Array = []
var pose: Array = []
var logo: Sprite2D
var boat: Sprite2D
var elapsed: = 0.0
var leaving: = false
var again: = false
var quiet: = -6.0      # 타이틀 소리를 낮추는 만큼(dB). 컷신에서 이어질 때는 컷신 크기에서 시작해 천천히 여기까지 내려온다
var rects: = {}
var last_flash: = {}
var wave_region: = Rect2()
func setup(m) -> void :
	var coop: bool=m.get("cooperative_boot")==true   # 시작 화면용 가짜 부모에는 없다
	for name in ["plate", "guardian", "boat", "logo", "wave"]: textures[name] = load("res://art/title55/%s.png" % name)
	for name in ["moon", "reef", "weed_l", "weed_r", "minnow"]: textures[name] = load("res://art/title_sea/%s.png" % name)
	if coop: await m.get_tree().process_frame
	wave_region = SOURCE_RECTS.wave
	textures["storm_cloud"] = load("res://art/atmosphere/cloud_cumulus.png")
	textures["storm_wisp"] = load("res://art/atmosphere/cloud_wisp.png")
	root = Node2D.new();root.name = "LayeredTitle";root.z_index = 100;root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST;m.add_child(root)
	for name in LAYER_NAMES:
		var layer: Node2D
		if name == "guardian":
			guardian = MeshInstance2D.new();guardian.mesh = load("res://art/title_sea/giant.res");guardian.texture = textures.guardian;guardian.material = _material("giant")
			bones = guardian.mesh.get_meta("bones");guardian.material.set_shader_parameter("rest", bones);pose.resize(bones.size());layer = guardian
		elif name == "sea_light":
			var dot: = Image.create(1, 1, false, Image.FORMAT_RGBA8);dot.fill(Color.WHITE)
			light = Sprite2D.new();light.texture = ImageTexture.create_from_image(dot);light.centered = false;light.material = _material("sea_light");layer = light
		elif name in ["boat", "logo"]:
			var sprite: = Sprite2D.new();sprite.texture = textures[name]
			sprite.region_enabled = true;sprite.region_rect = SOURCE_RECTS[name]
			layer = sprite
			if name == "boat": boat = sprite
			else: logo = sprite
		else:
			layer = Node2D.new();layer.draw.connect(paint.bind(name, layer, m))
		layer.name = name
		if name in ["waves_far", "waves_near"]: layer.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		root.add_child(layer);layers[name] = layer
	root.visible = m.title_open or leaving
	update(m, 0)
func _material(name: String) -> ShaderMaterial:
	var it: = ShaderMaterial.new();it.shader = load("res://art/title_sea/%s.gdshader" % name);return it
func dispose() -> void :
	for name in layers:
		var node: Node2D = layers[name]
		for link in node.draw.get_connections(): node.draw.disconnect(link.callable)
## 컷신이 끝난 다음: 검은 화면에서 달밤으로 밝아지며 시작한다
func arrive(m) -> void :
	elapsed = -PRELUDE;again = not m.title_open;m.title_open = true;quiet = 0.0;m.queue_redraw()
func storm(time: float) -> float: return smoothstep(-2.9, -0.4, time)
func rainy(time: float) -> float: return smoothstep(-1.7, 0.5, time)
func flash_at(time: float) -> Dictionary:
	var phase: float = fposmod(time, CYCLE)
	var result: Dictionary = {"pulse": 0.0, "glow": 0.0, "reveal": 0.0, "front": 0.0, "age": 100.0, "event": -1, "cycle": floori(time / CYCLE)}
	if time < 0.0:      # 이음 장면: 구름 뒤에서 멀리 한 번 번쩍인다
		var since: float = time - FAR_FLASH
		if since >= 0.0: result.glow = .34 * exp(-since / .16) + (.26 * exp(-(since - .22) / .2) if since > .22 else 0.0);result.age = since
		return result
	for i in 3:
		var age: float = phase - STRIKES[i]
		if age < 0 or age > 2.2: continue
		var pulse: float = POWER[i] * exp( - age / (0.075 if i < 2 else 0.14))
		var glow: float = POWER[i] * exp( - age / (0.21 if i < 2 else 0.5))
		var reveal: float = POWER[i] * (1 - exp( - age * 35)) * exp( - age / (0.28 if i < 2 else 0.85))
		if pulse > result.pulse: result.pulse = pulse;result.event = i
		if glow > result.glow: result.glow = glow
		if reveal > result.reveal: result.reveal = reveal;result.front = clampf((age - 0.015) / 0.52, 0, 1)
		result.age = minf(result.age, age)
	return result
func wave_y(x: float, time: float, near: bool = false) -> float:
	var speed: float = 2.55 if near else 1.9
	return (sin(x * 0.043 + time * speed) * (11.5 if near else 9.5) + sin(x * 0.091 - time * 3.35) * 3.6) * lerpf(.16, 1.0, storm(time))
func wave_slope(x: float, time: float) -> float:
	return (wave_y(x + 2, time, true) - wave_y(x - 2, time, true)) / 4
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
func update(m, dt: float) -> void :
	elapsed += dt
	if not is_instance_valid(root): return
	root.visible = m.title_open or leaving
	if not root.visible: return
	var h: float = m.get_viewport_rect().size.y; var water: float = h * 0.36
	last_flash = flash_at(elapsed)
	if elapsed > 6.0: quiet = move_toward(quiet, -6.0, dt * .33)
	_swim(water)
	light.position = Vector2(0, water);light.scale = Vector2(270, h - water)
	for part in [["span", h - water], ["time", elapsed], ["calm", 1.0 - storm(elapsed)], ["flash", last_flash.glow], ["lamp", boat.position.x - 27.0]]: light.material.set_shader_parameter(part[0], part[1])
	boat.scale = Vector2.ONE * (76.0 / boat.region_rect.size.x)
	var bx: float = 135 + sin(elapsed * 0.8) * 4.0
	boat.position = Vector2(bx, water + 6 + wave_y(bx, elapsed, true) - boat.region_rect.size.y * boat.scale.y * 0.38)
	boat.rotation = clampf(atan(wave_slope(bx, elapsed)), - 0.24, 0.24)
	boat.modulate = Color.WHITE.lerp(Color(1.2, 1.25, 1.35), last_flash.glow)
	var land: = logo_pose(elapsed)
	logo.scale = Vector2.ONE * (234.0 / logo.region_rect.size.x) * land.x
	logo.position = Vector2(135, maxf(m.top_y + 66, h * 0.155))
	logo.rotation = land.y
	logo.modulate = Color(1, 1, 1, smoothstep(0, 0.4, elapsed))
	for name in layers: layers[name].queue_redraw()
## 물속 거대한 물고기. 뼈 17개를 머리부터 차례로 이어 몸을 굽이치게 하고, 그물(giant.gdshader)이 따라간다
func _swim(water: float) -> void :
	var t: float = elapsed if elapsed < 0 else fposmod(elapsed, LOOP)
	var head: = Vector2(136, water + 87);var size: = .3556;var turn: = 0.0;var flip: = 1.0;var see: = 0.0;var eye: = 0.0;var wave: = .10
	if t < 7.6:      # 얼굴이 배 밑까지 떠오른다. 다음 번개에는 더 가까이 와 있다
		var up: float = 1.0 - pow(1.0 - clampf((t + 1.6) / 3.2, 0, 1), 3);var near: float = smoothstep(3.0, 5.6, t);var sink: float = smoothstep(5.9, 7.6, t)
		head += Vector2(sin(t * .55) * 3.0 - near * 6.0, (1.0 - up) * 120.0 + sin(t * .8) * 2.5 - near * 14.0 + sink * 70.0)
		size = lerpf(.30, .3556, up) + near * .035 - sink * .05;turn = sin(t * .5 + .6) * .035
		see = .16 * smoothstep(-.6, 1.2, t) * (1.0 - sink);eye = smoothstep(-1.4, -.5, t) * (1.0 - sink)
	elif t < 13.0:      # 멀리서 온몸이 지나간다
		var u: float = (t - 7.6) / 5.4
		head = Vector2(lerpf(120, 205, u), water + lerpf(150, 60, u));size = .205;flip = -1.0;turn = lerpf(-.10, .16, u);wave = .17
		see = .13 * smoothstep(0, .2, u) * (1.0 - smoothstep(.8, 1.0, u));eye = .8 * smoothstep(0, .2, u) * (1.0 - smoothstep(.78, .98, u))
	elif t < 24.4:      # 배 바로 밑을 오른쪽에서 왼쪽으로 천천히 지나간다
		var u: float = t - 13.0
		head = Vector2(345 - u * 82.0, water + 136 + sin(u * .5) * 10.0);size = .36;turn = -PI * .5 + .10 + sin(u * .45) * .06;wave = .15
		see = .17;eye = 1.0
	var bob: = 0.0;var at: = Vector2.ZERO
	for i in bones.size():
		var s: float = float(i) / (bones.size() - 1)
		var r: float = turn + wave * (.15 + .85 * s) * sin(TAU * (1.05 * s - elapsed * .24)) * (1.0 if t < 7.6 else 1.35)
		if i > 0: at += (bones[i] - bones[i - 1]).rotated((r + bob) * .5)
		bob = r;pose[i] = Vector4(at.x, at.y, cos(r), sin(r))
	guardian.position = head;guardian.scale = Vector2(size * flip, size);guardian.visible = see > .003 or eye > .003
	if t > 3.2 and t < 3.36: eye *= .1      # 눈을 한 번 깜빡인다
	for part in [["pose", pose], ["flash", last_flash.reveal], ["front", last_flash.front], ["time", elapsed], ["see", see], ["eye", eye * (.80 + .20 * sin(elapsed * 2.1))], ["water", water], ["rough", lerpf(.16, 1.0, storm(elapsed))], ["left", root.global_position.x]]: guardian.material.set_shader_parameter(part[0], part[1])
func press(m, p: Vector2) -> void :
	if elapsed < 0: elapsed = 0.0;m.audio_feedback.title_gain = 0.0;return      # 이음 장면은 눌러서 건너뛴다. 소리는 새 자리에서 다시 부풀어 오른다
	if not button_enabled(elapsed): return
	if rects.get("start", Rect2()).grow(4).has_point(p):
		m.title_open = false;m.holding = false;m.play("ui", -6)
		leaving = m.scene != "village" and not again;again = false      # 설정에서 다시 봤으면 있던 자리로 돌아간다
		if leaving: m.start_trans("village")
		else: root.hide()
func _rain(n: Node2D, h: float, near: bool) -> void :
	var count: int = 52 if near else 82
	var water: float = h * 0.36
	for i in count:
		var depth: float = 0.65 + fposmod(i * 0.618, 1) * 0.35
		var yy: float = fposmod(i * 31.7 + elapsed * (108 if near else 66) * depth, water + 23) - 15
		var xx: float = fposmod(i * 47.3 - elapsed * (39 if near else 24), 304) - 18
		if fposmod(i * .618, 1.0) >= rainy(elapsed): continue
		var len: float = (9 if near else 5) * depth
		var col: = Color(0.63, 0.79, 0.88, (0.26 if near else 0.14) + float(last_flash.glow) * 0.1)
		n.draw_line(Vector2(roundf(xx), roundf(yy)), Vector2(roundf(xx - 2), roundf(yy + len)), col, 1)

	for i in roundi(14 * rainy(elapsed)):
		var age: float = fposmod(elapsed * 1.9 + i * 0.31, 1)
		var x: float = fposmod(i * 53.2 + 17, 270)
		var y: float = water + wave_y(x, elapsed, near) + i % 3 * 3
		n.draw_line(Vector2(x - age * 4, y), Vector2(x + age * 4, y), Color(0.65, 0.83, 0.9, (1 - age) * 0.18), 1)
func _waves(n: Node2D, h: float, near: bool) -> void :
	var water: float = h * 0.36 + (6 if near else -6)
	var tx: Texture2D = textures.wave
	var size: Vector2 = tx.get_size()
	var shift: float = elapsed * (19 if near else -10)
	var v0: float = wave_region.position.y / size.y
	var v1: float = wave_region.end.y / size.y
	var tint: = Color(0.88, 0.97, 1, 1) if near else Color(0.37, 0.65, 0.78, 1)
	tint = tint.lerp(Color(1.2, 1.3, 1.4), float(last_flash.glow) * 0.45)
	var colors: = PackedColorArray([tint, tint, tint, tint])
	for x in range(-12, 285, 3):
		var y0: float = roundf(water + wave_y(x, elapsed, near))
		var y1: float = roundf(water + wave_y(x + 3, elapsed, near))
		var height: float = 22 if near else 25
		var points: = PackedVector2Array([Vector2(x, y0), Vector2(x + 3, y1), Vector2(x + 3, y1 + height), Vector2(x, y0 + height)])
		var u0: float = (x + shift) / 320.0; var u1: float = (x + 3 + shift) / 320.0
		n.draw_polygon(points, colors, PackedVector2Array([Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)]), tx)
func _clouds(n: Node2D, h: float, near: bool) -> void :
	var tint: = Color(0.12, 0.17, 0.29, 0.94) if near else Color(0.19, 0.25, 0.38, 0.85)
	tint = tint.lerp(Color(0.64, 0.74, 0.9, 0.95), float(last_flash.glow) * (0.48 if near else 0.68))
	var texture: Texture2D = textures.storm_cloud if near else textures.storm_wisp
	for i in 7:
		var x: float = fposmod(i * 93.0 + elapsed * (3.5 if near else 1.4), 490) - 180
		var y: float = -9 + i % 4 * minf(28, h * 0.04) + (14 if near else 0)
		x += (1.0 - smoothstep(-3.3 + i * .12, -.5 + i * .06, elapsed)) * (300.0 if x + 90 > 135 else -300.0)
		n.draw_texture(texture, Vector2(roundf(x), roundf(y)), tint)
func _bubbles(n: Node2D, h: float, near: bool) -> void :
	var water: float = h * 0.36 + 27
	var area: float = h - water - 18
	for i in (13 if near else 22):
		var y: float = water + fposmod(i * 31.4 - elapsed * (10 if near else 5.2), area)
		var x: float = fposmod(i * 69.4 + sin(elapsed * 0.8 + i) * 3, 258) + 6
		var radius: float = (1.5 if near else 0.8) + i % 3 * 0.3
		var alpha: float = (0.19 if near else 0.09) + float(last_flash.glow) * 0.08
		n.draw_arc(Vector2(roundf(x), roundf(y)), radius, 0, TAU, 8, Color(0.4, 0.78, 0.88, alpha), 1)
		if near: n.draw_rect(Rect2(roundf(x) - 1, roundf(y) - radius, 1, 1), Color(0.75, 0.94, 1, alpha))
# 번개: 위에서 아래로 내려오며 갈라지는 줄기. 같은 번개(주기·순서)는 항상 같은 모양이 나오도록 hash로 만든다.
func _bolt_path(seed_v: int, from: Vector2, to: Vector2, jitter: float) -> PackedVector2Array:
	var pts: = PackedVector2Array([from])
	var steps: int = maxi(4, int(from.distance_to(to) / 7.0))
	for k in range(1, steps + 1):
		var u: float = float(k) / steps
		var r: float = float(hash(Vector2i(seed_v, k)) % 2001) / 1000.0 - 1.0
		var pt: Vector2 = from.lerp(to, u) + Vector2(r * jitter * sin(u * PI + 0.35), 0)
		pts.append(Vector2(roundf(pt.x), roundf(pt.y)))
	return pts
func _bolt_draw(n: Node2D, pts: PackedVector2Array, a: float, w: int) -> void :
	for k in 6:
		n.draw_polyline(pts, Color(0.35, 0.62, 1, a * 0.06), w + 26 - k * 4.0)
	n.draw_polyline(pts, Color(0.30, 0.60, 1, a * 0.22), w + 4)
	n.draw_polyline(pts, Color(0.62, 0.82, 1, a * 0.7), w + 1)
	n.draw_polyline(pts, Color(1, 1, 1, a), w)
func _lightning(n: Node2D, h: float) -> void :
	var pulse: float = last_flash.pulse
	var index: int = maxi(0, int(last_flash.event)); var cycle: int = last_flash.cycle
	var age: float = last_flash.age
	var a: float = pulse
	if age > 0.1 and age < 0.2 and last_flash.event >= 0: a = maxf(a, POWER[index] * 0.55 * (1.0 - absf(age - 0.15) / 0.05))
	var ghost: float = 0.0
	if last_flash.event >= 0 and age > 0.18 and age < 0.9: ghost = clampf(POWER[index] * 1.1, 0.35, 1.0) * pow(1.0 - (age - 0.18) / 0.72, 1.5)
	if a < 0.035 and ghost < 0.02: return
	var sv: int = cycle * 31 + index * 7
	var top: Vector2 = Vector2(roundf(150 + fposmod(cycle * 41 + index * 23, 90)), 0)
	var bottom_y: float = h * (0.30 if index == 2 else 0.20)
	var trunk: = _bolt_path(sv, top, Vector2(top.x + float(hash(Vector2i(sv, 99)) % 41) - 20.0, bottom_y), 14.0)
	if a >= 0.035:
		_bolt_draw(n, trunk, a, 2 if index == 2 else 1)
	elif ghost > 0.0:
		for k in 4:
			n.draw_polyline(trunk, Color(0.35, 0.55, 1, ghost * 0.06), 16 - k * 4)
		n.draw_polyline(trunk, Color(0.8, 0.9, 1, ghost), 1)
	var count: int = 5 if index == 2 else 2
	for b in count:
		var at: int = int(trunk.size() * (0.32 + 0.6 * float(b) / count))
		at = clampi(at, 1, trunk.size() - 2)
		var o: Vector2 = trunk[at]
		var side: float = 1.0 if hash(Vector2i(sv, 200 + b)) % 2 == 0 else -1.0
		var len: float = (bottom_y - o.y) * (0.45 + float(hash(Vector2i(sv, 300 + b)) % 40) / 100.0)
		var branch: = _bolt_path(sv * 5 + b, o, o + Vector2(side * (14.0 + len * 0.35), len), 8.0)
		if a >= 0.035: _bolt_draw(n, branch, a * 0.85, 1)
		elif ghost > 0.0: n.draw_polyline(branch, Color(0.7, 0.82, 1, ghost * 0.7), 1)
		if index == 2 and branch.size() > 3 and b % 2 == 0:
			var o2: Vector2 = branch[branch.size() / 2]
			var twig: = _bolt_path(sv * 11 + b, o2, o2 + Vector2(-side * 10.0, len * 0.4), 5.0)
			n.draw_polyline(twig, Color(0.75, 0.88, 1, maxf(a * 0.6, ghost * 0.5)), 1)
	n.draw_rect(Rect2(0, 0, 270, h * 0.36), Color(0.65, 0.8, 1, pulse * 0.095))
const STARS: = [[21, 32, 1], [44, 71, 0], [15, 118, 0], [62, 24, 0], [247, 41, 1], [226, 78, 0], [258, 108, 0], [205, 22, 0], [31, 150, 0], [239, 141, 0], [52, 128, 0], [219, 124, 1], [10, 62, 0], [263, 70, 0], [88, 15, 0], [180, 12, 0]]
## 컷신과 같은 달. 먹구름에 가려진다
func _moon(n: Node2D, water: float) -> void :
	var a: float = 1.0 - smoothstep(-2.3, -.7, elapsed)
	if elapsed >= 0 or a <= 0: return
	for s in STARS:
		var on: float = a * (.55 + .45 * sin(elapsed * 2.3 + s[0]));n.draw_rect(Rect2(s[0], s[1], 1, 1), Color(.86, .91, 1, on))
		if s[2] == 1:
			for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]: n.draw_rect(Rect2(Vector2(s[0], s[1]) + d, Vector2.ONE), Color(.56, .69, .94, on * .5))
	n.draw_texture(textures.moon, Vector2(-3, roundf(minf(100, water * .5)) - 138), Color(1, 1, 1, a))
## 작은 물고기 떼. [언제부터, 언제까지, 마릿수, 그림 줄, 시작 자리, 끝 자리, 퍼진 너비, 밝기]
const SCHOOLS: = [[-4.6, 1.15, 15, 0, Vector2(-30, 150), Vector2(112, 128), Vector2(34, 17), .62], [7.4, 14.6, 11, 1, Vector2(300, 120), Vector2(-60, 175), Vector2(44, 24), .5], [9.0, 22.0, 6, 2, Vector2(-40, 292), Vector2(320, 262), Vector2(46, 14), .34], [19.4, 27.6, 13, 0, Vector2(310, 205), Vector2(-50, 118), Vector2(38, 20), .55], [2.6, 9.4, 7, 1, Vector2(-50, 262), Vector2(310, 226), Vector2(40, 18), .4]]
func _school(n: Node2D, water: float, near: bool) -> void :
	var t: float = elapsed if elapsed < 0 else fposmod(elapsed, LOOP)
	for k in SCHOOLS.size():
		var g: Array = SCHOOLS[k]
		if (g[7] > .5) != near: continue
		var w: float = t - LOOP if k == 0 and t > LOOP + g[0] else t
		var out: float = maxf(0.0, w - g[1]) if k == 0 else 0.0      # 첫 떼는 거대한 물고기가 드러나는 순간 흩어진다
		if w < g[0] or (w > g[1] and (k != 0 or out > 1.6)): continue
		var u: float = clampf((w - g[0]) / (g[1] - g[0]), 0, 1)
		var center: Vector2 = g[4].lerp(g[5], u) + Vector2(0, water + sin(w * .9 + k) * 7.0)
		var way: float = signf(g[5].x - g[4].x)
		for i in g[2]:
			var a: float = i * 2.39996;var far: float = sqrt((i + .5) / g[2])
			var off: = Vector2(cos(a), sin(a)) * far
			var at: Vector2 = center + off * g[6] + Vector2(sin(w * 1.7 + i * 1.3) * 3.0, sin(w * 2.3 + i * 2.1) * 2.0)
			var flee: = 0.0
			if out > 0.0: at += off.normalized() * (170.0 * out + 60.0 * out * out);flee = 1.0
			var face: float = way if flee == 0.0 else (1.0 if off.x > 0 else -1.0)
			var beat: int = int(fposmod(elapsed * (5.0 + flee * 9.0) + i * .37, 1.0) * 4.0)
			var shine: float = g[7] * (.75 + .25 * sin(elapsed * 1.3 + i * 1.9)) + last_flash.glow * .9 + (1.0 - storm(elapsed)) * .22
			var c: = Color(shine, shine, shine, clampf(1.0 - out / 1.6, 0, 1))
			n.draw_set_transform(at.round(), 0, Vector2(face, 1))
			n.draw_texture_rect_region(textures.minnow, Rect2(-9, -5, 18, 10), Rect2(beat * 18, g[3] * 10, 18, 10), c)
	n.draw_set_transform(Vector2.ZERO)
## 물풀은 도트 줄마다 조금씩 밀어 흔든다
func _weeds(n: Node2D, h: float) -> void :
	var c: float = .62 + last_flash.glow * 1.1 + (1.0 - storm(elapsed)) * .25
	for side in 2:
		var tx: Texture2D = textures.weed_l if side == 0 else textures.weed_r;var w: = tx.get_width();var x0: float = 0 if side == 0 else 270 - w
		for y in range(0, 250, 2):
			var up: float = 1.0 - y / 250.0
			n.draw_texture_rect_region(tx, Rect2(x0 + roundf(sin(elapsed * (.8 + .5 * storm(elapsed)) + y * .028 + side * 2.0) * 9.0 * pow(up, 1.4)), h - 250 + y, w, 2), Rect2(0, y, w, 2), Color(c, c, c))
func _reef(n: Node2D, h: float) -> void :
	var c: float = .66 + last_flash.glow * 1.0 + (1.0 - storm(elapsed)) * .2
	n.draw_texture(textures.reef, Vector2(0, h - 220), Color(c, c, c))
	var on: float = .5 + .12 * sin(elapsed * 3.1) - (.4 if fposmod(elapsed, 5.3) < .09 or fposmod(elapsed + .2, 5.3) < .05 else 0.0)      # 노란 문틈의 형광등 불빛
	for i in 3: n.draw_circle(Vector2(33, h - 141), 6 + i * 6, Color(1, .82, .36, on * .10))
## 낚싯대 끝에서 깊은 물속까지 내린 줄과 작은 미끼
func _line(n: Node2D, water: float) -> void :
	var tip: Vector2 = boat.position + (Vector2(677, -300) * boat.scale.x).rotated(boat.rotation)
	var bait: = Vector2(tip.x + 5 + sin(elapsed * .9) * 5.0, water + 58 + sin(elapsed * 1.1) * 3.0);var last: = tip
	for i in range(1, 13):
		var u: = i / 12.0;var p: = tip.lerp(bait, u) + Vector2(sin(u * PI) * (4.0 + sin(elapsed * 1.3) * 2.0), 0)
		n.draw_line(last.round(), p.round(), Color(.80, .90, .95, .55 if p.y < water else .30), 1);last = p
	bait = bait.round()
	for i in 3: n.draw_circle(bait + Vector2(.5, 2), 4 + i * 4, Color(1, .74, .34, .085))
	n.draw_rect(Rect2(bait + Vector2(-1, 0), Vector2(3, 2)), Color(1, .36, .26));n.draw_rect(Rect2(bait + Vector2(-1, 2), Vector2(3, 2)), Color(1, .95, .82));n.draw_rect(Rect2(bait + Vector2(0, 4), Vector2(1, 2)), Color(.72, .82, .88))
func paint(kind: String, n: Node2D, m) -> void :
	var h: float = m.get_viewport_rect().size.y; var water: float = h * 0.36
	match kind:
		"plate":
			n.draw_rect(Rect2( - m.ox, 0, 270 + m.ox * 2, h), Color("020914"))
			var tx: Texture2D = textures.plate; var size: Vector2 = tx.get_size(); var split: float = roundf(size.y * 0.275)
			var night: = Color(1, 1, 1).lerp(Color(1.0, 1.16, 1.42), 1.0 - storm(elapsed))      # 달밤일 때는 더 푸르고 밝다
			n.draw_texture_rect_region(tx, Rect2(0, 0, 270, water), Rect2(0, 0, size.x, split), night)
			n.draw_texture_rect_region(tx, Rect2(0, water, 270, h - water), Rect2(0, split, size.x, size.y - split), night)
		"moon": _moon(n, water)
		"school_far": _school(n, water, false)
		"school_near": _school(n, water, true)
		"weed_back": _weeds(n, h)
		"reef": _reef(n, h)
		"line": _line(n, water)
		"veil":
			if elapsed < 0: n.draw_rect(Rect2( - m.ox, 0, 270 + m.ox * 2, h), Color(0, 0, 0, 1.0 - smoothstep( - PRELUDE, - PRELUDE + .9, elapsed)))
		"clouds_far": _clouds(n, h, false)
		"clouds_near": _clouds(n, h, true)
		"waves_far": _waves(n, h, false)
		"waves_near": _waves(n, h, true)
		"rain_far": _rain(n, h, false)
		"rain_near": _rain(n, h, true)
		"bubbles_far": _bubbles(n, h, false)
		"bubbles_near": _bubbles(n, h, true)
		"lightning": _lightning(n, h)
		"depth_light":
			var glow: float = last_flash.glow
			if glow > 0.004:
				for i in 17:
					var x: float = 173 + sin(i * 3 + elapsed * 4) * 8
					var y: float = water + i * 2
					n.draw_rect(Rect2(x, y, 32 - i, 1), Color(0.7, 0.92, 1, glow * (1 - i / 17.0) * 0.48))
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
