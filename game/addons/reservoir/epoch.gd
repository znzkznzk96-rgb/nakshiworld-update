extends "res://addons/reservoir/erosion.gd"
# 4번 낚시터의 구역(v2.51): 균열 해역 → 태고의 바다 → 멈춘 미래. 시간이 갈라져 같은 자리의 먼 옛날과 먼 뒷날이 비친다. 규칙은 erosion.gd와 같다.
#   태고의 바다(200~219): 등대 자리에는 살아 있는 화산이 있다. 물고기는 뼈만 남아 헤엄친다. 물면 화산이 터진다.
#   멈춘 미래(220~239): 물에 잠긴 도시. 비도 번개도 멈춰 있다가 이따금, 그리고 물 때마다 한 칸씩 흐른다. 물고기는 기계다.
const TIMES := preload("res://addons/reservoir/spot_time.gd")
const TINT := [Color.WHITE, Color(1.0, 0.80, 0.70), Color(0.56, 0.64, 0.94)]      # 낚시꾼과 배에 닿는 빛
const GLEAM := [Color.WHITE, Color(1.0, 0.56, 0.30), Color(0.38, 0.80, 1.0)]      # 물속 빛줄기와 물거품
const HOUR := [0.0, 18.4, 23.0]      # 배 그림을 고르는 시각
const TICK := 0.30      # 멈춘 시간이 한 칸 흐르는 데 걸리는 때
var wall: Sprite2D
var life: Node2D
var pics := {}
var shown := 0
var struck := -99.0      # 물었을 때. 화산이 터지거나 시간이 튄다
func _init() -> void:
	HOME = 3;NAMES = ["균열 해역", "태고의 바다", "멈춘 미래"];FIRST = [60, 200, 220];NEED = [200.0, 300.0, 500.0];FORCE = [1.0, 1.15, 1.0];GATE = [77, 218];REWARD = [0, 60, 120]
	WORDS = {"gate": ["태고의 바다가", "멈춘 미래가"], "level": "시간 균열", "best": "시간이 멈췄다! ★4", "ink": Color("ffc86a"), "title": "균열 해역의 구역", "halt": "시간 멈춤", "tabs": ["균열", "태고", "미래"],
		"tint": [Color("c0a4ff"), Color("ffb060"), Color("7fe4ff")], "what": ["원래의 균열 해역이에요", "★2부터 나와요 · 값 1.5배", "★3부터 나와요 · 값 2배"],
		"note": ["", "낚싯대 강화 +3 권장", "강화 +5 권장 · 로봇 멈춤"], "lock": ["", "차원창 청새치가 지켜요", "화석 상어가 지켜요"]}
func inside(_m) -> bool: return false      # 화면 틀은 균열 해역 그대로다
func pic(name: String) -> Texture2D:
	if not pics.has(name): pics[name] = load("res://art/era/%s.png" % name)
	return pics[name]
func tint(other: Color) -> Color: return other if shown == 0 else TINT[shown]

func setup(m) -> void:
	var o = m.environment.rift;o.epoch = self
	wall = Sprite2D.new();wall.name = "EpochWall";wall.centered = false;wall.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST;wall.material = ShaderMaterial.new();wall.material.shader = load("res://addons/reservoir/epoch_wall.gdshader");wall.hide()
	o.root.add_child(wall);o.root.move_child(wall, o.land.get_index() + 1)
	life = load("res://addons/reservoir/epoch_life.gd").new();life.name = "EpochLife";life.game = m;life.home = self;life.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST;life.hide();o.root.add_child(life);o.root.move_child(life, o.plate.get_index())
func layout(m) -> void:
	if not is_instance_valid(wall): return
	var o = m.environment.rift;var z := here(m);shown = z
	for part in [o.vein, o.weed, o.back, o.layers.scenery_reflection, o.layers.underwater_fish, o.layers.underwater_jellies, o.layers.rocks]: part.visible = z == 0
	for part in [o.layers.surface, o.layers.foam, o.layers.underwater_bubbles, o.layers.underwater_motes]: part.modulate = [Color.WHITE, Color(1.25, 0.86, 0.50), Color(0.66, 1.12, 1.20)][z]
	o.sea_surface.modulate = [Color.WHITE, Color(1.0, 0.72, 0.45, 0.8), Color(0.45, 0.70, 1.0, 0.8)][z]
	var e = m.environment      # 균열 해역의 손님·날씨·소품은 원래 구역에만
	if e.shows.size() > HOME:
		for part in e.shows[HOME].canvases(): part.visible = z == 0
		for part in [e.skies[HOME].back, e.skies[HOME].mid, e.skies[HOME].front, e.skies[HOME].shade, e.skies[HOME].glow, e.secrets[HOME].back, e.secrets[HOME].front]: part.visible = z == 0
	wall.visible = z > 0;life.visible = z > 0
	if z == 0: return
	wall.texture = pic("past" if z == 1 else "next");wall.material.set_shader_parameter("era", z);TIMES.place(wall, o.map_rect, m.get_viewport_rect().size);life.position = wall.position;life.scale = wall.scale
func update(m) -> void:
	if not is_instance_valid(wall) or shown == 0 or m.scene != "fish": return
	wall.material.set_shader_parameter("still", still(m.ui_clock - struck) if shown == 2 else 0.0);life.queue_redraw()
## 물었을 때 한 번
func strike(m) -> void:
	struck = m.ui_clock
	if shown == 1: m.shake_t = maxf(m.shake_t, 0.35);m.buzz([40, 50, 200]);m.audio_feedback.sound(m, "thunder", -8.0, 0.55)
	else: m.buzz([30, 120, 30]);m.audio_feedback.sound(m, "cs_crack", -9.0, 1.5)
## 물린 순간 멈춘 미래의 색이 빠졌다가 돌아온다
static func still(t: float) -> float: return 0.0 if t < 0.0 or t > 0.9 else minf(1.0, t / 0.05) * (1.0 - smoothstep(0.45, 0.9, t))
## 멈춘 시간. 7초에 한 번, 그리고 물 때마다 한 칸 흐른다
func pace(t: float) -> float:
	var n := floorf(t / 7.0);var q := n + smoothstep(0.0, 1.0, (t - n * 7.0) / TICK)
	return q + smoothstep(0.0, 1.0, (t - struck) / TICK) if t >= struck else q
func moving(t: float) -> float: var q := minf(fposmod(t, 7.0), t - struck if t >= struck else 99.0);return 1.0 - q / TICK if q < TICK else 0.0
