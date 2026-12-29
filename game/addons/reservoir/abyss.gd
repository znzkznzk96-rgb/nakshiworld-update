extends "res://addons/reservoir/erosion.gd"
# 5번 낚시터의 구역(v2.49): 심해 사무실 → 정전 구역 → 해구. 규칙은 erosion.gd와 같다.
#   정전 구역(160~179): 불이 모두 나가 랜턴 둘레만 보인다. 야광 물고기의 불빛이 다가오고, 빛깔이 별을 미리 알려 준다.
#   해구(180~199): 바닥이 무너져 내린 절벽. 거대 물고기는 겨룰 때만 큰 그림(b)을 쓰고 도감·수족관에서는 작은 그림(s)을 쓴다.
const TIMES := preload("res://addons/reservoir/spot_time.gd")
const LIGHT := [Color("62f5b4"), Color("62f5b4"), Color("ffd257"), Color("ff6ac0"), Color("9fd0ff")]      # 야광 불빛: ★2 초록, ★3 노랑, ★4 분홍
const LURCH := 1.15
var wall: Sprite2D      # 사무실 그림 위에 덮는 정전·해구 배경
var life: Node2D
var halo: Sprite2D      # 야광 물고기 둘레의 빛
var pics := {}
var lurched := -99.0    # 화면이 기운 때
var shown := 0
func _init() -> void:
	HOME = 4;NAMES = ["심해 사무실", "정전 구역", "해구"];FIRST = [80, 160, 180];NEED = [300.0, 450.0, 700.0];FORCE = [1.0, 1.12, 1.05];GATE = [97, 178];REWARD = [0, 80, 160]
	WORDS = {"gate": ["정전 구역이", "해구가"], "level": "탐사도", "best": "초거대!", "ink": Color("8fe0ff"), "title": "심해 사무실의 구역", "halt": "수압", "tabs": ["사무실", "정전", "해구"],
		"tint": [Color("8fd8c0"), Color("ff8ad0"), Color("7fb8ff")], "what": ["원래의 심해 사무실이에요", "★2부터 나와요 · 값 2배", "★3부터 나와요 · 값 3배"],
		"note": ["", "낚싯대 강화 +3 권장", "강화 +5 권장 · 로봇 멈춤"], "lock": ["", "산갈치가 문을 지켜요", "야광 상어가 문을 지켜요"]}
func inside(_m) -> bool: return false      # 화면 틀은 사무실 그대로다
func blackout(m) -> bool: return here(m) == 1
func trench(m) -> bool: return here(m) == 2
func pic(name: String) -> Texture2D:
	if not pics.has(name): pics[name] = load("res://art/deep/%s.png" % name)
	return pics[name]

# ── 배경
func setup(m) -> void:
	var o = m.environment.office
	wall = Sprite2D.new();wall.name = "AbyssWall";wall.centered = false;wall.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST;wall.material = ShaderMaterial.new();wall.material.shader = load("res://addons/reservoir/abyss_wall.gdshader");wall.hide()
	o.root.add_child(wall);o.root.move_child(wall, o.land.get_index() + 1)
	life = load("res://addons/reservoir/abyss_life.gd").new();life.name = "AbyssLife";life.game = m;life.home = self;life.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST;life.hide();o.root.add_child(life)
	var ramp := Gradient.new();ramp.offsets = PackedFloat32Array([0.0, 0.35, 1.0]);ramp.colors = PackedColorArray([Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.18), Color(1, 1, 1, 0)])
	var disc := GradientTexture2D.new();disc.gradient = ramp;disc.width = 128;disc.height = 128;disc.fill = GradientTexture2D.FILL_RADIAL;disc.fill_from = Vector2(0.5, 0.5);disc.fill_to = Vector2(1.0, 0.5)
	halo = Sprite2D.new();halo.name = "AbyssHalo";halo.texture = disc;halo.show_behind_parent = true;halo.material = CanvasItemMaterial.new();halo.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD;halo.hide();m.add_child(halo)
func layout(m) -> void:
	if not is_instance_valid(wall): return
	var o = m.environment.office;var z := here(m);shown = z
	for part in [o.lights, o.plate.get_node("LampGlow")]: part.visible = z == 0
	var e = m.environment      # 사무실의 소품·날씨·별난 손님은 원래 구역에만
	if e.shows.size() > 4:
		for part in [e.shows[4].back, e.shows[4].mid, e.shows[4].front, e.skies[4].back, e.skies[4].mid, e.skies[4].front, e.secrets[4].back, e.secrets[4].front]: part.visible = z == 0
	o.sea_surface.modulate = [Color.WHITE, Color(0.25, 0.35, 0.5, 0.6), Color(0.45, 0.62, 0.85, 0.8)][z];o.dark.z_index = 2 if z == 0 else -1;o.dark.material.set_shader_parameter("depth_dark", 0.40 if z == 2 else 0.74)
	wall.visible = z > 0;life.visible = z > 0
	if z == 0: halo.hide();return
	wall.texture = pic("dark" if z == 1 else "trench");wall.material.set_shader_parameter("lit", pic("lit") if z == 1 else null);wall.material.set_shader_parameter("lantern", z == 1);TIMES.place(wall, o.map_rect, m.get_viewport_rect().size);life.position = wall.position;life.scale = wall.scale
func update(m) -> void:
	if not is_instance_valid(wall): return
	_roll(m)
	if m.rift_art.huge >= 0 and str(m.S.get("phase", "")) not in ["wait", "hook", "pre", "fight", "catch", "fail"]: m.rift_art.huge = -1
	if shown == 0 or m.scene != "fish": halo.hide();return
	wall.material.set_shader_parameter("lamp", m.angler_scene.headlamp_world + Vector2(m.ox, m.oy));life.queue_redraw()
	var on: bool = shown == 1 and str(m.S.get("phase", "")) == "fight" and m.CATALOG.region(int(m.S.sp)) == 8 and m.S.has("fx");halo.visible = on
	if on:
		halo.position = (m.aura.get("c", Vector2(m.S.fx, m.S.fy)) if m.aura is Dictionary else Vector2(m.S.fx, m.S.fy)) + Vector2(0, m.oy);halo.scale = Vector2.ONE * (236.0 + 14.0 * sin(m.ui_clock * 2.0)) / 128.0;halo.modulate = Color(LIGHT[clampi(int(m.S.star), 0, 4)], 0.42)

# ── 거대 물고기가 물면 배가 쿵 기울고 화면이 흔들린다
func lurch(m) -> void: lurched = m.ui_clock;m.shake_t = maxf(m.shake_t, 0.5);m.buzz([260, 60, 220, 60, 320]);m.audio_feedback.sound(m, "thunder", -3.0, 0.62)
static func lean(t: float) -> float: return 0.0 if t < 0.0 or t > LURCH else 0.075 * sin(minf(1.0, t / 0.10) * PI * 0.5) * exp(-2.6 * t) * cos(t * 10.5) * (1.0 - smoothstep(LURCH - 0.25, LURCH, t))
var rolling := false
func _roll(m) -> void:
	var a := lean(m.ui_clock - lurched)
	if a == 0.0 and not rolling: return
	rolling = a != 0.0;var view: Vector2 = m.get_viewport_rect().size;var mid := Vector2(view.x * 0.5, m.WATER + m.oy);var turn := Transform2D(a, Vector2.ONE * (1.0 + absf(a) * 1.9), 0.0, mid + Vector2(0, 90.0 * absf(a))) * Transform2D(0.0, -mid) if rolling else Transform2D.IDENTITY
	var screen: Viewport = m.text_layer.get_viewport() if is_instance_valid(m.text_layer) else m.get_viewport();screen.canvas_transform = turn
	for sheet in [m.environment.office.native_canvas, m.lantern.sheet]: if is_instance_valid(sheet): sheet.transform = turn

# ── 입질: 정전 구역은 불빛만, 해구는 너무 커서 몸의 일부만 보인다. true면 원래 그림자를 그리지 않는다
func bite(m, at: Vector2, face: float, k: float, hold: float) -> bool:
	var sp := int(m.S.sp);var area: int = m.CATALOG.region(sp)
	if area == 8:
		var ink: Color = LIGHT[clampi(int(m.S.star), 0, 4)];var a := clampf(k * 1.6, 0.0, 1.0)
		for i in 9:      # 몸을 따라 늘어선 불빛
			var u := i / 8.0;var p := at - Vector2(face * (u - 0.35) * 30.0, sin(m.ui_clock * 3.0 - u * 4.0) * 3.0 * u - (4.0 if i % 3 == 1 else 0.0));var glow := a * (0.62 + 0.38 * sin(m.ui_clock * 5.0 + i * 1.3));var s := [3.0, 2.0, 2.0][i % 3] as float
			p = p.round();var r := s * 3.2
			for q in 3: m._ui_circle(p + Vector2(0, m.oy), r * (1.0 - q * 0.28), Color(ink, glow * 0.10))
			m._ui_rect(Rect2(p - Vector2(s, s) * 0.5 + Vector2(0, m.oy), Vector2(s, s)), Color(ink.lerp(Color.WHITE, 0.35), glow))
		return true
	if area != 9: return false
	m.rift_art.huge = sp
	var tex: Texture2D = m.rift_art.texture(sp);var src: Rect2 = m.rift_art.source_rect(sp, m.ui_clock);var ts := tex.get_size();var long := 380.0;var tall := long * src.size.y / src.size.x;var low: float = m.get_viewport_rect().size.y;var since: float = m.clock - float(m.S.biteAt)
	# 물기 전에는 화면을 가로질러 지나가고, 물 때는 아래에서 코끝이 올라온다
	var body := Vector2(lerpf(270.0 + long * 0.62, -long * 0.30, clampf((since + 3.4) / 3.4, 0.0, 1.0)), m.WATER + m.oy + 176.0 + sin(m.ui_clock * 0.9) * 5.0)
	if hold > 0.0: body = body.lerp(Vector2(at.x + long * 0.47, m.WATER + m.oy + 64.0 + tall * 0.36), smoothstep(0.0, 1.0, hold))
	var r := Rect2(body - Vector2(long, tall) * 0.5, Vector2(long, tall));var uv := func(p: Vector2) -> Vector2: return (src.position + (p - r.position) / r.size * src.size) / ts
	var cut := r.intersection(Rect2(-m.ox - 4.0, m.WATER + m.oy + 8.0, m.VW + 2.0 * m.ox + 8.0, low))
	if not cut.has_area(): return true
	var pts := PackedVector2Array([cut.position, Vector2(cut.end.x, cut.position.y), cut.end, Vector2(cut.position.x, cut.end.y)]);var uvs := PackedVector2Array();for p in pts: uvs.append(uv.call(p))
	for ink in [Color(0.02, 0.05, 0.11, 0.80), Color(0.55, 0.75, 0.95, 0.16)]: var cols := PackedColorArray();cols.resize(4);cols.fill(ink);m._ui_polygon(pts, cols, uvs, tex)
	return true
