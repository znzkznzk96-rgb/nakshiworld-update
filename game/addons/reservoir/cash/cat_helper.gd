extends RefCounted
# 고양이 조수(만선 패스 금색 줄). 산 동안 낚시꾼 옆에 앉아 귀찮은 일을 대신한다. 어느 일을 맡는지는 season_pass.gd의 duty, 여기는 하는 법.
# 던지기는 늘 사람이 한다. 화면을 누르면 그 물고기는 바로 사람 손으로 돌아간다. 모든 일은 저장하지 못하면 되돌린다.
const SENDS := 30          # 하루에 병사를 다시 보내는 횟수. 없으면 밤새 켜 둔 폰에서 끝없이 돈다
const LATE := 0.3          # 사람이 안 채면 입질이 끝나기 이만큼 전에 고양이가 챈다
const EASY := 0.78         # 손놀림이 어긋나지 않는 대신 조금씩 감아, 사람이 감는 만큼 걸린다(★1 한 판 13초쯤)
const STAY := 1.1          # 결과 카드를 보여 주는 시간. 새 기록은 두 배
const ROUND := 15.0        # 보상과 미끼를 둘러보는 간격
const FULL := 0.9          # 보관통이 이만큼 차면 판다
var reeling := false       # 지금 물고기를 고양이가 맡았다
var line := ""             # 하는 말
var line_t := -99.0
var hop_t := -99.0
var t := 0.0
var beh := ""              # 앞서 본 몸짓
var done := -1             # 이번 몸짓에서 이미 누른 박자
var rest := false          # 줄이 팽팽해 쉬는 중
var far := 0.0             # 앞 장면까지 감은 정도
var stuck := -1            # 팔 것이 없던 때의 마릿수
var dry := -1              # 수족관에 바꿔 넣을 것이 없던 때의 마릿수. 번들을 따지는 데 몇 밀리초가 걸려 매 순간 하지 않는다
var took_t := -9.0         # 고양이가 챈 때
var round_t := 0.0
var hold_t := 0.0          # 저장하지 못했을 때 다시 해 볼 때

func talk(m, words: String) -> void: line = words;line_t = m.ui_clock;hop_t = m.ui_clock
static func num(n: int) -> String: return preload("res://addons/reservoir/market_ui.gd").short(n)
func hand_over() -> void: reeling = false
## 고양이와 거의 같이 챈 손가락: 별 맞추기를 눌러 버리지 않고, 거기서부터 사람이 한다
func late(m) -> bool:
	if not reeling or m.S.get("phase", "") != "hook" or m.clock - took_t > 0.45: return false
	reeling = false;return true
func ready(m) -> bool: return m.season.bought() and not m.rooms.active and not m.lab.active and m.TUT.get("done", false) and not m.tour.active(m)
## 낚시터에서 매 순간. 창이 떠 있는 동안에는 불리지 않는다
func update(m, dt: float) -> void:
	if not ready(m): reeling = false;return
	var S: Dictionary = m.S
	match str(S.get("phase", "idle")):
		"idle":
			reeling = false;if not m.menu_open and m.ui_clock > hold_t: _chores(m, dt)
		"cast": reeling = false
		"wait":
			if m.clock >= float(S.biteAt) and not S.get("cat_seen", false): S.cat_seen = true;if m.season.duty("reel") and not takes(m): talk(m, "이건 직접 채세요!")      # 고양이가 할 줄 알고 놓치지 않게
			if not reeling and m.clock >= float(S.realUntil) - LATE and m.clock <= float(S.realUntil) and takes(m): _take(m)
		"hook": if reeling:
			t += dt;var off := absf(float(S.pos) - float(S.zc))      # 한가운데(등급이 오르는 자리)는 사람 몫으로 남긴다
			if t > 0.35 and off < float(m.BAR_GREAT[S.grade]) * m.rooms.hook_mul() * 0.9 and (off >= m._perfect_half_width() or t > 3.0): t = 0.0;m.hook_tap()
		"fight": if reeling: _hands(m, dt)
		"result": if reeling and S.get("ok", false) and m.result_t >= m.catch_show.CARD.intro(m) + STAY * (2.0 if S.get("newRec", false) else 1.0):
			m.season.note("reel");reeling = false;if not m.catch_show.first and int(S.grade) < 3 and int(S.star) < 2: m.keep_fish()      # 감는 도중 더 귀한 물고기로 바뀌었으면 카드를 남겨 사람이 본다
		"fail": reeling = false

# ── 감기: 잡아 본 ★1(20칸부터 ★2). 전설·신화와 다른 바다에서 온 물고기, 주인이 나올 때는 사람이 한다
func takes(m) -> bool:
	var S: Dictionary = m.S;var star := int(S.get("star", 9))
	if star > 1 or not m.season.duty("reel" if star == 0 else "reel2") or int(S.grade) >= 3 or S.get("tutFish", false) or S.get("guest", false) or m.progression.owner_ready(m, m.active_region): return false
	return m.catch_counts.get(m.fish_key(int(S.sp)), []).any(func(n): return int(n) > 0)
func _take(m) -> void: reeling = true;took_t = m.clock;t = 0.0;beh = "";done = -1;rest = false;far = 0.0;m.start_hook();m.msg = "";talk(m, "제가 감을게요!")
func _press(m, at := Vector2(135, 400)) -> void: m.moves.on_press(m, true, at);m.fight_telegraph.on_press(m, true);m.rhythm.on_press(m, true)
func _hands(m, dt: float) -> void:
	var s: Dictionary = m.S;t += dt;if str(s.beh) != beh: beh = str(s.beh);done = -1
	if float(s.dist) > far: s.dist = far + (float(s.dist) - far) * EASY
	far = float(s.dist)
	var want: String = m.moves.want(s);var pull := want == "hold";var tap := false
	match want:
		"mash": tap = fposmod(t, 0.2) < dt
		"pump": pull = fposmod(t, 0.55) < 0.25
		"look": pull = beh == "clone" and str(s.get("cloneSub", "")) == "rest"
	match beh:
		"shake": if not s.shDone and int(s.shI) != done and float(s.shT) > 0.32: done = int(s.shI);_press(m, Vector2(60 if int(s.shSide) < 0 else 210, 400))
		"sand": tap = done < 0 and float(s.saT) > float(s.saAt) + 0.25;if tap: done = 1
		"hop": tap = want == "tap" and absf(m.moves.hop_gap(s, float(s.hopT))) < 0.08 and float(s.hopT) - t0 > 0.25;if tap: t0 = float(s.hopT)
		"beat": var i: int = m.rhythm.current(m);tap = i >= 0 and i != done and m.rhythm.elapsed(m) >= m.rhythm.target(m, i);if tap: done = i
	if beh != "hop": t0 = -1.0
	if float(s.tension) > 78.0: rest = true
	elif float(s.tension) < 44.0: rest = false
	if rest and beh not in ["turn", "charge", "tug", "gather"]: pull = false
	if float(s.slack) > 2.4 and float(s.tension) < 65.0 and beh != "jump": pull = true
	if tap or (pull and not m.holding): m.holding = true;_press(m)
	m.holding = pull
	if float(s.landUntil) > 0.0 and m.clock <= float(s.landUntil) and not s.jumpUsed and m.clock >= float(s.landUntil) - 0.3: s.jumpUsed = true;m.move_judge(0, "landing")
	s.tension = minf(float(s.tension), 92.0);s.slack = minf(float(s.slack), 3.0)      # 고양이는 놓치지 않는다. 대신 등급이 오르지 않고 솜씨 보너스도 없다
var t0 := -1.0             # 연속 점프에서 앞서 누른 때

# ── 쉬는 틈에 하는 일
func _chores(m, dt: float) -> void:
	round_t += dt
	if m.season.duty("aqua") and _tank(m): return
	if m.season.duty("sell") and _sell(m): return
	if round_t < ROUND: return
	round_t = 0.0
	if m.season.duty("care") and _care(m): return
	if m.season.duty("bait"): _bait(m)
func _failed(m) -> void: hold_t = m.ui_clock + 30.0
## 팔아도 되는 물고기: 번들에 모자란 것과 주인(ads.gd), 수족관에 있는 것보다 비싼 것은 남긴다
func spare(m) -> Array:
	var out: Array = m.ads.loot(m);var slots: Array = m.aqua.map(func(f): return 0.0 if f == null else float(f.price));out.sort_custom(func(a, b): return int(m.bag[a].price) > int(m.bag[b].price));var rows: Array = []
	for i in out:
		slots.sort()
		if not slots.is_empty() and float(m.bag[i].price) > float(slots[0]): slots[0] = float(m.bag[i].price)
		else: rows.append(i)
	return rows
func _sell(m) -> bool:
	if not (m.bag_shoulder() or m.bag_weight() >= m.bag_cap() * FULL) or stuck == m.bag.size(): return false
	var out := spare(m)
	if out.is_empty(): stuck = m.bag.size();talk(m, "수족관에 넣을 물고기만 남았어요");return true
	var gain: int = m.ads.worth(m, out);var was: int = m.gold;var undo: Callable = m.ads.sell(m, out);m.season.note("sell")
	if not m._save_game(): undo.call();m.season.note("sell", -1);_failed(m);return true
	stuck = -1;m.spend_fx.gain(m, "gold", gain, was, m.gold, seat(m));talk(m, "%d마리 팔았어요! +%s" % [out.size(), num(gain)]);return true
## 수족관의 가장 싼 물고기를 보관통의 더 비싼 물고기와 바꾼다. 한 번에 한 마리
func _tank(m) -> bool:
	if m.bag.is_empty() or dry == m.bag.size(): return false
	dry = m.bag.size();var best := -1;for i in m.ads.loot(m): if best < 0 or int(m.bag[i].price) > int(m.bag[best].price): best = i
	if best < 0: return false
	var slot := -1;var low := INF
	for i in m.aqua.size():
		var f = m.aqua[i];if f != null and int(f.sp) % 20 == 19: continue
		var price := 0.0 if f == null else float(f.price);if price < low: low = price;slot = i
	if slot < 0 or float(m.bag[best].price) <= low: return false
	var bag: Array = m.bag.duplicate(true);var old = m.aqua[slot];var fish: Dictionary = m.bag[best].duplicate(true);fish.erase("shoulder");m.bag.remove_at(best);m.aqua[slot] = fish
	if old != null: old = old.duplicate(true);old.shoulder = m.bag_weight() + float(old.w) > m.bag_cap();m.bag.append(old)
	dry = -1;m.season.note("aqua");if m._save_game(): stuck = -1;talk(m, "수족관에 넣었어요!" if old == null else "수족관을 더 비싼 물고기로 바꿨어요!");return true
	m.bag = bag;m.aqua[slot] = null if old == null else bag_free(old);m.season.note("aqua", -1);_failed(m);return true
static func bag_free(f: Dictionary) -> Dictionary: f.erase("shoulder");return f
## 퀘스트, 진주밭, 로봇이 낚은 물고기
func _care(m) -> bool:
	var n: int = m.quest_panel.quests.claim_all(m) if m.quest_panel.quests.claimable(m) > 0 else 0
	if n > 0: m.season.note("care", n);talk(m, "퀘스트 보상 %d개 받아 왔어요!" % n);return true
	var hut: Dictionary = m.pet_hut;var now := Time.get_unix_time_from_system();var rate := 0.0;for k in hut.get("e", []): rate += PetHutUI.RATE[PetHutUI.grade_of(str(k))]
	var pile := minf(float(hut.get("s", 0.0)) + rate * clampf((now - float(hut.get("t", now))) / 3600.0, 0.0, PetHutUI.CAP_HOURS), rate * PetHutUI.CAP_HOURS);n = int(pile)
	if n > 0:
		var was: Dictionary = hut.duplicate(true);hut.s = pile - n;hut.t = now;m.pearl += n;m.season.note("care")
		if m._save_game(): m.spend_fx.gain(m, "pearl", n, m.pearl - n, m.pearl, seat(m));talk(m, "진주 %d개 캐 왔어요!" % n)
		else: m.pet_hut = was;m.pearl -= n;m.season.note("care", -1);_failed(m)
		return true
	var robot = m.capture_robot;var room: float = m.bag_cap() - m.bag_weight()
	if not robot.owned or m.bag_shoulder() or not robot.fish.any(func(f): return float(f.w) <= room): return false
	n = m.bag.size();if robot.transact(m, "collect"): m.season.note("care");talk(m, "로봇이 낚은 %d마리 옮겨 왔어요!" % (m.bag.size() - n))
	else: _failed(m)
	return true
## 고른 미끼가 다 떨어지면 다섯 개를 사 온다. 가진 비늘의 10분의 1을 넘게 쓰지는 않는다
func _bait(m) -> void:
	var shop = m.region_shop;var id: int = shop.selected_bait;if id < 0 or not shop.bait_unlocked(id) or not shop.bait_usable(m, id) or shop.stock(m, id) > 0: return
	var cost: int = shop.BAIT_PRICES[id] * 5;if cost * 10 > m.gold: return
	var undo: Callable = m.ads.bait(m, id);m.gold -= cost;m.season.note("bait")
	if m._save_game(): talk(m, "%s 5개 사 왔어요! -%s" % [shop.BAIT_NAMES[id], num(cost)])
	else: undo.call();m.gold += cost;m.season.note("bait", -1);_failed(m)

# ── 병사: 이미 깬 방을 이기고 돌아오면 보상을 받고 다시 보낸다. 새 방과 진 싸움은 사람이 본다. 게임을 켜 둔 동안만
func won(m) -> bool:      # 고양이가 받을 결과인가(참이면 결과 창을 띄우지 않는다)
	var b: Dictionary = m.expedition.data.battle;return ready(m) and m.season.duty("send") and b.get("status", "") == "win" and not bool(b.get("first", true))
func soldiers(m) -> void:
	if m.scene != "fish": stuck = -1;dry = -1      # 마을에서 보관통이나 수족관을 만졌을 수 있다
	if not m.season.duty("send") or m.title_open or not m.trans.is_empty() or not ready(m): return
	var d = m.expedition.data
	if not d.battle.is_empty() and (int(d.battle.round) != int(m.season.trial.again) or not d.active() and not won(m)): m.season.trial.again = 0      # 사람이 다른 방을 보냈거나, 졌거나, 처음 깬 방이면 고양이는 앞서 보내던 방을 잊는다
	if m.expedition.opened != "" or m.V.shop != "" or m.ui_clock < hold_t: return
	if not d.battle.is_empty():
		if d.active() or not won(m): return
		var old: Dictionary = d.serialize().duplicate(true);var gold: int = m.gold;var pearl: int = m.pearl;var room := int(d.battle.round);var got: Dictionary = d.claim();if got.is_empty(): return
		m.gold += int(got.gold);m.pearl += int(got.pearls);m.season.trial.again = room
		if not m._save_game(): d.restore(old);m.gold = gold;m.pearl = pearl;m.season.trial.again = 0;_failed(m);return
		if m.scene == "fish": m.spend_fx.gain(m, "gold", int(got.gold), gold, m.gold, seat(m))
		tell(m, "탐험 보상 받아 왔어요! +%s" % num(int(got.gold)));return
	var room := int(m.season.trial.get("again", 0));var now := Time.get_unix_time_from_system()
	if room <= 0 or m.season.did("send") >= SENDS or d.wait_left(room, now) > 0.0: return
	if m.expedition.chapter_state(m, (room - 1) / 10) != "open" or not d.start(room, now): m.season.trial.again = 0;return
	m.quest_panel.quests.runs += 1;m.season.note("send")
	if m._save_game(): tell(m, "병사들을 다시 보냈어요!" if m.season.did("send") < SENDS else "병사들을 오늘 마지막으로 보냈어요!")
func tell(m, words: String) -> void:
	if m.scene == "fish": talk(m, words)
	else: m.show_toast(words, Color("ffe08a"))

# ── 말풍선: 고양이 오른쪽 위
func seat(m) -> Rect2: return Rect2(Vector2(m.PX, m.SURF + m.oy) + Vector2(m.angler_scene.HELPER_X, -36.0) * float(m.angler_zoom), Vector2(36, 36) * float(m.angler_zoom))
func draw(m) -> void:
	var age: float = m.ui_clock - line_t;if line == "" or age > 2.8 or not m.season.bought() or m.menu_open: return
	var z: float = m.angler_zoom;var p := Vector2(m.PX, m.SURF + m.oy) + Vector2(m.angler_scene.HELPER_X + 30.0, -34.0) * z;if p.y < m.top_y + 70.0: return
	var pop := 1.0 - pow(1.0 - clampf(age / 0.16, 0.0, 1.0), 3.0);var w: float = m._text_w(line, 9) + 14.0;var r := Rect2(roundf(minf(p.x, 264.0 - w)), roundf(p.y - 14.0 + 5.0 * (1.0 - pop)), w, 17)
	m._ui_rect(r, Color("593720"));m._ui_rect(r.grow(-1), Color("dfa654"));m._ui_rect(r.grow(-2), Color("fff1ce"))
	m._ui_rect(Rect2(r.position.x + 5, r.end.y, 6, 2), Color("593720"));m._ui_rect(Rect2(r.position.x + 6, r.end.y - 1, 4, 2), Color("fff1ce"));m._ui_rect(Rect2(r.position.x + 7, r.end.y + 1, 2, 1), Color("593720"));m._text(line, r.position + Vector2(7, 12), 9, Color("4a2c18"), false, w)
