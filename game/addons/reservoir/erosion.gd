extends RefCounted
# 3번 낚시터의 침식 구역(v2.47). 백룸이 타일 바다를 먹어 들어온다: 타일 바다 → 침식 지대 → 오류 구역.
#   물고기 번호는 타일 바다 40~59, 침식 120~139, 오류 140~159다. 같은 자리의 20종이지만 이름·그림·값·도감이 따로다.
#   나오는 별은 침식이 ★2부터, 오류가 ★3부터다. 원래 별은 star0에 남기고 무게·진주·비늘조각은 그걸로 셈한다.
#   침식도: 그 구역에서 낚을 때마다 차고, 네 칸으로 나뉜 한 칸마다 새 물고기 5종이 섞여 나온다. 가득 차면 문지기가 온다.
const CATALOG = preload("res://addons/reservoir/regional_catalog.gd")
# 아래 여덟 가지만 바꾸면 다른 낚시터의 구역이 된다(5번 낚시터는 abyss.gd).
var HOME := 2
var NAMES := ["타일 바다", "침식 지대", "오류 구역"]
var FIRST := [40, 120, 140]
var NEED := [200.0, 300.0, 480.0]      # 게이지가 가득 차는 마릿수
var FORCE := [1.0, 1.18, 0.95]         # 물고기 힘. 오류는 모두 ★3 이상이라 별에서 이미 세진다
const ORDER := [0, 1, 2, 8, 14, 3, 4, 9, 10, 15, 5, 6, 11, 12, 16, 7, 13, 17, 18]      # 다섯 종씩 풀리는 차례. 주인(19)은 주인 게이지로 온다
var GATE := [57, 138]                  # 문지기: 유리타일돌돔, 침식 배수구 대왕장어
var REWARD := [0, 40, 80]              # 20종을 다 모으면 받는 진주
var WORDS := {"gate": ["침식 지대가", "오류 구역이"], "level": "침식도", "best": "오류! ★4", "ink": Color("8ff0dc"), "title": "타일 바다의 구역", "halt": "침식", "tabs": ["타일", "침식", "오류"],
	"tint": [Color("62c2e8"), Color("7fe0cc"), Color("e6cc70")], "what": ["원래의 타일 바다예요", "★2부터 나와요 · 값 1.5배", "★3부터 나와요 · 값 2배"],
	"note": ["", "낚싯대 강화 +3 권장", "강화 +5 권장 · 로봇 멈춤"], "lock": ["", "유리타일돌돔이 문을 지켜요", "침식 대왕장어가 문을 지켜요"]}
var opened := 0        # 열린 가장 깊은 구역
var zone := 0          # 지금 있는 구역
var visited := 0       # 들어가 본 가장 깊은 구역
var gauge := [0.0, 0.0, 0.0]
var step := [0, 0, 0]
var paid := [false, false, false]
var ui = preload("res://addons/reservoir/erosion_ui.gd").new()

func serialize() -> Dictionary: return {"opened": opened, "zone": zone, "visited": visited, "gauge": gauge.duplicate(), "step": step.duplicate(), "paid": paid.duplicate()}
## past: 이 저장이 생기기 전에 이미 4번 낚시터를 연 사람은 세 구역이 다 열린 채로 시작한다
func restore(d, past: bool) -> void:
	opened = 2 if past else 0;zone = 0;visited = 0;gauge = [0.0, 0.0, 0.0];step = [0, 0, 0];paid = [false, false, false]
	if not d is Dictionary or d.is_empty(): return
	opened = clampi(int(d.get("opened", 0)), 0, 2);zone = clampi(int(d.get("zone", 0)), 0, opened);visited = clampi(int(d.get("visited", 0)), 0, opened)
	for i in 3:
		gauge[i] = clampf(float(_at(d, "gauge", i, 0.0)), 0.0, NEED[i]);step[i] = clampi(int(_at(d, "step", i, 0)), 0, 3);paid[i] = bool(_at(d, "paid", i, false))
static func _at(d: Dictionary, key: String, i: int, other): var a = d.get(key, []);return a[i] if a is Array and i < a.size() else other

func at(m) -> bool: return m.active_region == HOME and not m.rooms.active
func here(m) -> int: return zone if at(m) else 0
func deep(m) -> bool: return here(m) == 2        # 마지막 구역. 포획 로봇이 멈춘다
func inside(m) -> bool: return deep(m)           # 백룸 수영장 방 안(화면 틀이 백룸으로 바뀐다)
func part(z: int) -> float: return clampf(gauge[z] / NEED[z], 0.0, 1.0)
func owner_sp(m) -> int: return FIRST[here(m)] + 19
## 지금 나올 수 있는 물고기(그 구역 번호). star는 원래 별
func pool(z: int, star: int) -> Array:
	var open: Array = range(19) if z == 0 or step[z] >= 3 else ORDER.slice(0, 5 * (step[z] + 1))
	return CATALOG.BY_STAR[star].filter(func(q): return q in open).map(func(q): return FIRST[z] + q)
## 뽑힌 별로 이 구역의 물고기를 고른다. 아직 풀리지 않은 별이면 한 단계 낮춘다
func cast(m, star: int) -> Dictionary:
	var z := here(m);var base := clampi(star, 0, 3);var list := pool(z, base)
	while list.is_empty() and base > 0: base -= 1;list = pool(z, base)
	return {"sp": list.pick_random(), "star": maxi(base, z), "star0": base}
func gate_ready(m) -> bool: return at(m) and zone == opened and zone < 2 and gauge[zone] >= NEED[zone]
func hook(m) -> void:
	var s: Dictionary = m.S;s.gate = true;s.sp = GATE[zone];s.star = 3;s.star0 = 3;s.grade = mini(int(s.grade), 3);s.erase("guest")
	s.lf = m.roll_lf(int(s.sp));s.size = 0 if s.lf < 0.9 else (1 if s.lf < 1.15 else (2 if s.lf < 1.35 else 3));m.holding = false;m.buzz([160, 80, 160]);m.audio_feedback.sound(m, "tension", -4)
	m.show_tip("", "문지기가 물었어요! 잡으면 %s 열려요" % WORDS.gate[zone])
## 잡았을 때 한 번. 저장은 부르는 쪽이 한다
func caught(m) -> void:
	if not at(m) or m.S.get("owner", false) or m.S.get("guest", false) or m.S.get("tutFish", false) or m.lab.active: return
	if m.S.get("gate", false):
		opened = mini(2, zone + 1);m.extra("star", "%s 문이 열렸어요!" % NAMES[opened], WORDS.ink);ui.opened_at = m.ui_clock;return
	gauge[zone] = minf(NEED[zone], gauge[zone] + 1.0);var now := mini(3, int(part(zone) * 4.0))
	if zone > 0 and now > step[zone]: step[zone] = now;m.extra("star", "%s %d단계 · 새 물고기 %d종" % [WORDS.level, now + 1, 5 if now < 3 else 4], WORDS.ink)
	reward(m)
func lost(m) -> void:
	if m.S.get("gate", false): gauge[zone] = NEED[zone] * 0.9
func found(m, z: int) -> int:
	var n := 0
	for q in 20: n += int(m.DEX.has(m.fish_key(FIRST[z] + q)))
	return n
func reward(m) -> void:
	for z in [1, 2]:
		if not paid[z] and found(m, z) >= 20: paid[z] = true;m.pearl += REWARD[z];m.extra("pearl_s", "%s 도감 완성 +%d" % [NAMES[z], REWARD[z]], Color("fff0f5"))
func go(m, z: int) -> void:
	if z == zone or z > opened: return
	zone = z;visited = maxi(visited, z);ui.shut();m._layout();m.start_trans("fish");m._save_game()

# ── 침식 지대의 배경: 타일 바다 위에 백룸 수영장 방이 네모 조각으로 비친다
var veil: Sprite2D
func setup(m) -> void:
	veil = Sprite2D.new();veil.name = "ErosionVeil";veil.centered = false;veil.texture = load("res://art/bg/rooms_pool.png");veil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := ShaderMaterial.new();mat.shader = load("res://addons/reservoir/erosion_veil.gdshader");veil.material = mat;veil.visible = false;m.environment.tile.root.add_child(veil)
func layout(m) -> void:
	if not is_instance_valid(veil): return
	var view: Vector2 = m.get_viewport_rect().size;var fit: Rect2 = m.environment.rooms.fit(view);veil.position = fit.position;veil.scale = Vector2.ONE * fit.size.x / m.environment.rooms.SOURCE.x
	veil.material.set_shader_parameter("spot", Vector4(fit.position.x, fit.position.y, veil.scale.x, view.x));veil.material.set_shader_parameter("water", float(m.WATER));veil.visible = here(m) == 1
func update(m) -> void:
	if is_instance_valid(veil) and veil.visible: veil.material.set_shader_parameter("clock", m.ui_clock);veil.material.set_shader_parameter("amount", part(1))
