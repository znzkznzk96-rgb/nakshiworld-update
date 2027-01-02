extends RefCounted
# 백룸 낚시(후반 콘텐츠): 층과 불, 문 게이지, 층 주인과 안전지대, 비늘로 올리는 능력치. 규칙은 "백룸 낚시 기획서"를 따른다.
# 낚시 자체는 6번 낚시터 규칙(active_region=5)을 그대로 쓰고, 나오는 물고기·힘·보상만 여기서 바꾼다.
const CATALOG = preload("res://addons/reservoir/regional_catalog.gd")
const GATE_SPECIES := 119                       # 우주 바다 주인을 잡아 본 적이 있어야 노란 문이 보인다
const LIGHTS := 3
const STAR_W := [0.25, 0.35, 0.28, 0.12, 0.0]
const GRADE_W := [0.8653, 0.0661, 0.0628, 0.0042, 0.0016]
const POINTS := [12.0, 18.0, 30.0, 50.0]       # 별마다 차는 문 게이지
const GRADE_MUL := [1.0, 1.3, 1.7, 2.2, 3.0]
const STEP := 1.05                              # 한 층마다 물고기가 5%, 힘·줄 한 단계마다 5%
const STATS := ["pull", "line", "hook", "luck"]
const PRICE := {"pull": [150000000.0, 1.07], "line": [150000000.0, 1.07], "hook": [200000000.0, 1.10], "luck": [200000000.0, 1.08]}
const LIMIT := {"hook": 20, "luck": 30}         # 힘과 줄은 끝이 없다
var ui = preload("res://addons/reservoir/backrooms_ui.gd").new()
var active := false          # 지금 백룸 안에 있는지(저장하지 않는다)
var opened := false          # 준비 창
var notice := ""
var floor_now := 1
var safe := 0                # 마지막 안전지대 층
var best := 0                # 문을 연 가장 깊은 층
var lights := LIGHTS
var gauge := 0.0
var stats := {"pull": 0, "line": 0, "hook": 0, "luck": 0}
var home_region := 0
var held := {}               # 결과를 보여 주는 동안 화면에 남겨 둘 값
var next := ""               # 결과를 넘긴 뒤 할 일: "down"(다음 층) 또는 "end"(불이 다 꺼짐)
var last_gain := 0
var trial := false           # 실험실 체험: 은하 낚싯대 +10을 빌려 1층부터. 기록은 남기지 않는다
var kept := {}               # 체험하는 동안 맡아 둔 진짜 기록

func serialize() -> Dictionary:
	if trial: return kept.duplicate(true)
	return {"floor": floor_now, "safe": safe, "best": best, "lights": lights, "gauge": gauge, "stats": stats.duplicate()}
func restore(d: Dictionary) -> void:
	floor_now = maxi(1, int(d.get("floor", 1)));safe = maxi(0, int(d.get("safe", 0)));best = maxi(0, int(d.get("best", 0)))
	lights = clampi(int(d.get("lights", LIGHTS)), 1, LIGHTS);gauge = clampf(float(d.get("gauge", 0.0)), 0.0, 100.0)
	var saved: Dictionary = d.get("stats", {})
	for k in STATS: stats[k] = clampi(int(saved.get(k, 0)), 0, int(LIMIT.get(k, 9999)))
func unlocked(m) -> bool: return not m.fish_grades(GATE_SPECIES).is_empty()
func saved_region(m) -> int: return home_region if active else m.active_region
# 화면에 보일 층·게이지·불
func shown() -> Dictionary: return {"floor": floor_now, "gauge": gauge, "lights": lights} if held.is_empty() else held

func price(k: String) -> int: return roundi(float(PRICE[k][0]) * pow(float(PRICE[k][1]), int(stats[k])) / 1000000.0) * 1000000
func maxed(k: String) -> bool: return LIMIT.has(k) and int(stats[k]) >= int(LIMIT[k])
func buy(m, k: String) -> bool:
	var cost := price(k)
	if maxed(k) or m.gold < cost: return false
	m.gold -= cost;stats[k] += 1
	if m._save_game(): return true
	m.gold += cost;stats[k] -= 1;notice = "저장하지 못했어요. 다시 눌러 주세요"
	return false

func open(m) -> void: opened = true;m.holding = false;m.menu_open = false
func close() -> void: opened = false;notice = ""
func enter(m) -> void:
	close();home_region = m.active_region;active = true;held = {};next = ""
	m.active_region = 5;m._layout();m.start_trans("fish")
func leave(m) -> void:
	active = false;opened = false;held = {};next = "";m.active_region = home_region;m._layout()
	if trial: trial = false;restore(kept);kept = {}
func try_out(m) -> void:
	if active: leave(m)
	kept = serialize();trial = true;restore({});m.S = {"phase": "idle"};enter(m)
	if m.trans.is_empty(): m.trans = {"t": m.TR_CLOSE, "to": "fish", "done": false};m.holding = false   # 낚시터에서 누르면 바로 덮고 넘어간다
	m.trans.tip = "은하 낚싯대 +10을 빌려 드려요"

# ── 물고기 ──
func boss_floor() -> bool: return floor_now % 5 == 0
func boss_ready() -> bool: return boss_floor() and gauge >= 100.0
func boss_sp() -> int: return ((floor_now / 5 - 1) % 6) * 20 + 19
func fish_region() -> int: return (floor_now - 1) / 5 if floor_now <= 30 else randi() % 6
func pick_grade(m) -> int:
	var g: int = m.pick(GRADE_W)
	return g + 1 if g < 4 and randf() < 0.01 * int(stats.luck) else g
func hook_mul() -> float: return 1.0 + 0.03 * int(stats.hook) if active else 1.0
# 싸움 계수: 기준은 6번 낚시터 물고기와 은하 낚싯대. 층은 물고기를, 능력치는 감기(힘)와 버티기(줄)를 키운다
func configure(m, difficulty) -> void:
	var sp: int = int(m.S.sp)
	var species: float = pow(maxf(0.5, float(m.FISH_LEN[sp]) / float(m.FISH_LEN[sp / 20 * 20])), 0.04)
	var rank: float = difficulty.STAR_FACTOR[clampi(int(m.S.star), 0, 4)] + 0.04 * int(m.S.grade)
	var region: float = difficulty.REGION_RESISTANCE[5]
	var resistance: float = region * species * pow(float(m.S.lf), 0.45) * rank
	var deep: float = pow(STEP, floor_now - 1)
	var pull: float = resistance * deep / pow(STEP, int(stats.pull))
	var hold: float = deep / pow(STEP, int(stats.line))
	var power: float = difficulty.rod_power(5 if trial else m.rod_lv)
	var forge: int = 10 if trial else m.forge_lv
	var enh: float = 1.0 + 0.06 * forge
	m.S.reelMul = power * enh / pull
	var gap: float = maxf(1.0, resistance / region * difficulty.rod_power(5) / (power * (1.0 + difficulty.GAP_ENH * forge)) * hold)
	m.S.tensionMul = pow(region * hold, 0.32) / (pow(power, 0.9) * enh) * pow(gap, difficulty.GAP_STRENGTH[5]) * (1.0 - m.pet_fx("tension"))
	m.S.slackMul = pow(gap, difficulty.GAP_STRENGTH[5])
	m.S.progress_loss_factor = pow(pull, -0.75);m.S.progress_bonus_factor = minf(1.5, m.S.reelMul)

# ── 결과 ── 저장되는 값은 바로 다음 상태로 바꾸고, 화면은 held로 방금 상태를 보여 준다
func settle(m, caught: bool) -> void:
	held = shown().duplicate();next = "";last_gain = 0
	if caught:
		if m.S.get("owner", false): safe = floor_now;lights = LIGHTS;_open_door()
		else:
			last_gain = roundi(POINTS[clampi(int(m.S.star), 0, 3)] * GRADE_MUL[int(m.S.grade)])
			gauge = minf(100.0, gauge + last_gain);held.gauge = gauge
			if gauge >= 100.0 and not boss_floor(): _open_door()
	elif str(m.S.get("phase", "")) == "fight":   # 챔질을 놓친 것은 불을 끄지 않는다
		lights -= 1;held.lights = lights
		if lights <= 0: next = "end";floor_now = safe + 1;gauge = 0.0;lights = LIGHTS
func _open_door() -> void: next = "down";best = maxi(best, floor_now);floor_now += 1;gauge = 0.0
# 결과 카드를 넘기거나 놓친 화면이 끝났을 때
func proceed(m) -> void:
	if next == "down": m.trans = {"t": 0.0, "to": "fish", "done": false, "tip": "안전지대! 불이 모두 켜졌어요" if (floor_now - 1) % 5 == 0 else "아래로 내려갈수록 물고기가 세져요"};m.holding = false;m.play("ui", -5.0);return
	if next == "end": open(m);notice = "불이 모두 꺼졌어요. %s" % ("%d층 안전지대 아래부터 다시 내려가요" % safe if safe > 0 else "1층부터 다시 내려가요")
	elif boss_ready() and float(held.get("gauge", 0.0)) >= 100.0: m.show_tip("", "문 앞에 층 주인이 있어요. 잡으면 문이 열려요")
	held = {};next = ""
func arrive() -> void: held = {};next = ""
