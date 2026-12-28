extends RefCounted
# 전동릴(다이아 장비, 2.47): 겨루는 동안 손을 떼고 있으면 줄이 감기고, 누르면 멈춘다.
# 톡톡·탭·연타로 맞추는 몸짓에서는 릴이 쉬고 손가락이 보통 때처럼 듣는다. 거기까지 뒤집으면 점프에서 누르고 있다가 뗐다 다시 눌러야 해서 더 어려워진다.
const TAPS := ["rise", "jump", "w_sulk", "sulk", "w_hop", "hop", "w_shake", "shake", "w_sand", "sand", "beat", "storm", "tired"]
const TAP_CARDS := ["jump", "sulk", "hop", "shake", "sand", "beat", "storm", "tired"]
# 안내판의 말을 손가락이 할 일로 바꾼다
const SAY := {"떼!": "꾹 눌러!", "멈추면 감아!": "깨지면 눌러!", "떼고 버텨!": "누르고 버텨!", "다가오면 감아!": "멀어지면 눌러!", "속임수! 감아!": "속임수! 누르지 마!", "꾹 감다가…": "감다가…", "떼!!": "꾹 눌러!!", "잠깐 떼!": "잠깐 눌러!", "꾹 감아!": "손 떼!", "지금 감아!": "손 떼!", "감아!": "손 떼!"}
const LOST := {"모은 힘이 터질 때 손을 못 뗐어요": "모은 힘이 터질 때 릴을 못 멈췄어요", "몸부림칠 땐 손을 떼세요": "몸부림칠 땐 눌러서 멈춰요", "멀어질 땐 손을 떼세요": "멀어질 땐 눌러서 멈춰요", "줄이 끊어졌어요. 돌진할 땐 손을 떼세요": "줄이 끊어졌어요. 돌진할 땐 눌러서 멈춰요", "나를 향해 돌진할 땐 꾹 감아야 해요": "나를 향해 돌진할 땐 손을 떼고 감아요"}
var finger := false      # 화면에 손가락이 닿아 있다
var stale := false       # 앞 몸짓부터 누르고 있던 손가락. 탭 몸짓에서는 새로 누른 것만 친다
var flipped := true      # 앞 순간에 손과 릴이 반대였나
var live := false        # 앞 순간에 전동릴이 켜져 있었나

func on(m) -> bool: return m.dia.on("reel") and m.S.get("phase", "") == "fight" and not m.S.get("tutFish", false) and not m.lab.active and not m.helper.reeling
static func flips(m) -> bool: return str(m.S.get("beh", "")) not in TAPS
## 겨루는 동안 매 순간. 고양이가 감거나 전동릴이 없으면 손대지 않는다
func hand(m) -> void:
	if not on(m): live = false;return
	if m.lesson_open: m.holding = false;return
	var flip := flips(m);var turned := not live or flip != flipped;if turned: stale = finger and not flip
	live = true;flipped = flip;var now: bool = not finger if flip else finger and not stale
	if now == m.holding: return
	m.holding = now;if turned: m.S.hand = now;m.S.handT = 9.0      # 릴이 저절로 서거나 돈 것은 손을 맞게 바꾼 것으로 치지 않는다
## 눌렀다. 참이면 겨루기에서 새로 누른 것이다
func press(m) -> bool:
	finger = true;if not on(m): return false
	stale = false;m.holding = not flips(m);return true
func release(m) -> void:
	var was := finger;finger = false;stale = false;if not was or not on(m) or not flips(m) or m.lesson_open: return
	m.holding = true;m.fight_telegraph.on_press(m, true)      # 떼는 순간이 다시 감는 순간이다
func say(m, words: String) -> String:
	if words == "" or not on(m): return words
	if not flips(m): return "기다려!" if words == "떼!" else words
	var said: String = SAY.get(words, words);return "그대로 감아!" if said == "손 떼!" and not finger else said
func lost(m, words: String) -> String: return LOST.get(words, words) if on(m) else words
## 아래 릴 칸에 붙는 번개. 감는 동안 켜진다
const BOLT := ["...kkkk", "..kYYk.", ".kYYk..", "kYYYYk.", "kkkYYk.", "..kYk..", ".kYk...", ".kk...."]
func badge(m, slot: Vector2) -> void:
	if not m.dia.on("reel"): return
	var lit: bool = on(m) and m.holding;var at := slot + Vector2(26, 1);var glow := 0.5 + 0.5 * sin(m.ui_clock * 16.0)
	for y in BOLT.size(): for x in BOLT[y].length(): if BOLT[y][x] != ".": m._ui_rect(Rect2(at + Vector2(x, y), Vector2.ONE), Color("1c1016") if BOLT[y][x] == "k" else (Color("ffe45c").lerp(Color.WHITE, glow) if lit else Color("9a8450")))
