extends RefCounted
# 낚시터 날씨와 이벤트(v2.36). 규칙과 시간표만 있고, 그림은 spot_weather.gd가 그린다.
#   날씨: 다섯 분마다 낚시터별로 바뀐다. 비는 입질이 조금 느린 대신 높은 등급이, 강풍은 겨루기가 조금 힘든 대신 높은 별이 더 온다. 폭풍우는 둘 다.
#   이벤트: 낚시터마다 하나씩 있고 열두 분마다 75초 동안 벌어진다. 낚시터끼리 두 분씩 어긋나 차례로 돌아온다.
#   시간표는 실제 시각과 낚시터 번호로만 정해져서 저장할 것이 없고, 낚시터를 고르는 화면에서 미리 볼 수 있다.
const CLEAR := 0
const RAIN := 1
const GALE := 2
const STORM := 3
const BLOCK := 300.0
const DECK := [0, 0, 0, 0, 1, 1, 1, 2, 2, 3]      # 열 번(오십 분)마다 섞는 패. 어느 날씨도 오래 빠지지 않는다
const TURN := 720.0
const GAP := 120.0
const SHOW := 75.0
const SKY := [
	["맑음", "소나기", "강한 산바람", "폭풍우"], ["맑음", "거꾸로 내리는 비", "골짜기 돌풍", "뒤집힌 폭풍우"], ["맑음", "여우비", "바닷바람", "소금 폭풍"],
	["잔잔함", "별 조각 비", "균열 돌풍", "균열 폭풍"], ["고요함", "천장 누수", "환풍기 폭주", "물난리"], ["고요함", "별똥비", "태양풍", "별 폭풍"]]
const EVENT := [
	["댐 방류", "물살을 타고 물고기 떼가 몰려와요", "입질이 훨씬 빨라져요"], ["폭포 뒤집힘", "하늘로 오르던 물이 쏟아져 내려요", "귀한 등급이 잘 나와요"], ["신전의 축복", "기둥이 금빛으로 물들었어요", "잡을 때마다 비늘을 25% 더 받아요"],
	["균열 개방", "다른 바다의 물고기가 떨어져요", "다른 낚시터 물고기가 섞여 물어요"], ["정전", "어둠 속에서 별들이 헤엄쳐요", "높은 별이 잘 나와요"], ["일식", "행성이 달에 가려졌어요", "전설과 신화가 잘 나와요"]]
const HINT := ["특별한 영향이 없는 편안한 날씨예요", "입질은 느리고, 귀한 등급이 잘 와요", "물고기가 거칠고, 높은 별이 잘 와요", "느리고 거칠지만, 등급과 별이 모두 잘 와요"]
const STING := [[["siren", -13.0], ["surge", -9.0]], [["surge", -7.0]], [["bless", -9.0]], [["tear", -8.0]], [["blackout", -6.0]], [["eclipse", -8.0]]]      # 이벤트가 시작될 때 나는 소리
const INK := [Color.WHITE, Color("8fd4ff"), Color("e6f4ff"), Color("b9a8ff")]
const EVENT_INK := [Color("7fd0ff"), Color("bff3ff"), Color("ffd86a"), Color("d89bff"), Color("ff8a6a"), Color("ffe2a0")]
var rain := 0.0      # 지금 보이는 세기 0~1
var wind := 0.0
var show := 0.0      # 이벤트의 세기 0~1
var sky := CLEAR
var event := false
var spot := -1
var banner := {}      # 화면 위에 한 번 지나가는 알림 {kind, t}
var bolt := 9.0      # 마지막 번개가 친 뒤 지난 시간
var bolt_wait := 5.0
var rng := RandomNumberGenerator.new()
static var live := OS.has_feature("mobile")      # 휴대폰에서만 저절로 돈다. 검사가 실제 시각에 휘둘리지 않게 한다(시뮬레이션은 직접 켠다)
var fixed := {}      # 시험·촬영용으로 하늘과 이벤트를 붙들어 둔다 {sky, event}
static func luck(a: int, b: int) -> float: return fposmod(sin(a * 127.1 + b * 311.7) * 43758.5453, 1.0)
static func now() -> float: return Time.get_unix_time_from_system()
## 그 낚시터의 그 시각 하늘
static func sky_at(region: int, at: float) -> int:
	var n := int(at / BLOCK) + region * 3;var deck: Array = DECK.duplicate();var turn := n / DECK.size()
	for i in range(deck.size() - 1, 0, -1):
		var j := int(luck(turn * 13 + i, region * 7 + 5) * (i + 1));var keep: int = deck[i];deck[i] = deck[j];deck[j] = keep
	return deck[n % DECK.size()]
static func sky_left(at: float) -> float: return BLOCK - fposmod(at, BLOCK)
## 이벤트까지 남은 시간. 벌어지는 중이면 0 이하이고, 크기가 지난 시간이다
static func event_in(region: int, at: float) -> float:
	var gone := fposmod(at - region * GAP, TURN);return - gone if gone < SHOW else TURN - gone
var more := {}        # 광고로 늘린 이벤트 {spot, until}
func extra(region: int, at: float) -> float: return maxf(0.0, float(more.until) - at) if not more.is_empty() and int(more.spot) == region else 0.0
## 지금 이벤트가 끝나기까지 남은 시간. 벌어지고 있지 않으면 0
func left(region: int, at: float) -> float: var gone := - event_in(region, at);return maxf(extra(region, at), SHOW - gone if gone >= 0.0 else 0.0)
## 곧 끝나거나(45초 안) 방금 끝난(20초 안) 이벤트면 남은 시간을, 아니면 -1을 돌려준다
func ending(m) -> float:
	if not active(m) or spot < 0: return -1.0
	var at := now();var rest := left(spot, at);if rest > 0.0: return rest if rest <= 45.0 else -1.0
	return 0.0 if fposmod(at - spot * GAP, TURN) < SHOW + 20.0 else -1.0
func stretch():
	var was := more;var at := now();more = {"spot": spot, "until": at + left(spot, at) + SHOW};return func(): more = was
func active(m) -> bool: return (live or not fixed.is_empty()) and not m.tour.active(m) and m.scene == "fish" and m.TUT.get("done", false) and not m.rooms.active and not m.erosion.inside(m) and m.abyss.here(m) == 0 and m.epoch.here(m) == 0 and not m.lab.active and not m.title_open
func update(m, dt: float) -> void:
	var here: int = clampi(int(m.active_region), 0, 5);var on := active(m);var at := now();var was_sky := sky;var was_event := event
	sky = int(fixed.get("sky", sky_at(here, at))) if on else CLEAR;event = bool(fixed.get("event", left(here, at) > 0.0)) if on else false
	var came := here != spot;spot = here
	if came or not on: rain = 1.0 if sky in [RAIN, STORM] else 0.0;wind = 1.0 if sky in [GALE, STORM] else 0.0;show = 1.0 if event else 0.0      # 들어섰을 때는 이미 그 날씨다
	rain = move_toward(rain, 1.0 if sky in [RAIN, STORM] else 0.0, dt / 6.0);wind = move_toward(wind, 1.0 if sky in [GALE, STORM] else 0.0, dt / 5.0);show = move_toward(show, 1.0 if event else 0.0, dt / (5.0 if here == 5 else 2.5))      # 일식은 천천히 가린다
	if on and event and (came or not was_event): _announce(m, "event")
	elif on and sky != CLEAR and (came or was_sky != sky): _announce(m, "sky")
	if not banner.is_empty():
		banner.t += dt
		if banner.t > 3.6: banner = {}
	bolt += dt
	if on and rain > 0.6 and wind > 0.6:
		bolt_wait -= dt
		if bolt_wait <= 0.0: bolt = 0.0;bolt_wait = rng.randf_range(5.0, 13.0);m.audio_feedback.sound(m, "thunder", -15.0, rng.randf_range(0.8, 1.05))
func _announce(m, kind: String) -> void:
	if not m.development_preview or not fixed.is_empty(): banner = {"kind": kind, "t": 0.0}
	if kind == "event":
		m.buzz([60, 40, 60, 40, 160])
		for one in STING[spot]: m.audio_feedback.sound(m, "sky_" + one[0], one[1], 1.0)
## 낚시에 주는 힘. 너무 크지 않게 열에 두셋쯤만 달라진다
func wait_mul() -> float: return (1.18 if sky in [RAIN, STORM] else 1.0) * (0.55 if event and spot == 0 else 1.0)
func grade_mul(grade: int) -> float:
	if grade == 0: return 1.0
	return (1.25 if sky in [RAIN, STORM] else 1.0) * (1.45 if event and spot == 1 else 1.0) * (1.7 if event and spot == 5 and grade >= 3 else 1.0)
func star_mul() -> float: return (1.22 if sky in [GALE, STORM] else 1.0) * (1.4 if event and spot == 4 else 1.0)
func fight_mul() -> float: return 1.08 if sky in [GALE, STORM] else 1.0      # 줄이 팽팽해지는 빠르기
func scale_bonus() -> float: return 0.25 if event and spot == 2 else 0.0
## 균열이 열리면 셋에 하나는 이미 가 본 다른 낚시터의 물고기다
func guest_region(m) -> int:
	if not (event and spot == 3) or randf() > 0.35: return -1
	var seen: Array = range(6).filter(func(r): return r != 3 and m.region_shop.is_unlocked(r));return seen.pick_random() if not seen.is_empty() else -1
