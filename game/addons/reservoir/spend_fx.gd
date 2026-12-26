extends RefCounted
# 돈(비늘·진주)을 쓰는 모든 버튼에 붙는 공통 연출.
# 버튼 위치는 눌린 자리에서 화면 그림 명령을 보고 찾고, 돈이 줄어든 순간 연출을 시작하므로 버튼마다 코드를 붙이지 않는다.
# 눌림(86%→튕김), 상단 재화에서 버튼으로 코인이 날아듦(소리), 상단 숫자가 촘촘히 줄어듦, 돈이 모자라면 버튼이 흔들리고 상단 재화가 붉게 깜빡인다.
const PRESS_T := 0.08
const HOLD_T := 0.06
const SETTLE_T := 0.22
const FLY_T := 0.34
const BURST_T := 0.85
const COIN_GAP := 0.07
const NO_PRICE := ["+", "판매", "받기", "수령", "획득", "보상"]
var tap := Vector2(-999, -999)
var tap_t := -10.0
var btn := Rect2()
var fx_rect := Rect2()   # 코인이 터질 자리(확인창을 거친 구매는 목록의 원래 버튼)
var deny_price := {}
var spent_t := -10.0
var prev := {"gold": -1, "pearl": -1}
var count := {}
var fx: Array = []
var denies: Array = []

func on_tap(m, e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed): return
	tap = e.position - Vector2(m.ox, 0)
	tap_t = m.ui_clock
	btn = _find(m, tap)
	deny_price = _price_text(m)
	var cm = m.V.commerce
	fx_rect = cm.origin if not cm.pending.is_empty() and cm.origin.size.x > 0.0 else btn

# 눌린 자리를 덮는 가장 작은 버튼 모양 그림을 찾는다.
func _find(m, pos: Vector2) -> Rect2:
	var best := Rect2(pos - Vector2(40, 14), Vector2(80, 28))
	var area := 1e9
	for r in _rects(m.ui_commands):
		if r.size.x < 36 or r.size.x > 270 or r.size.y < 14 or r.size.y > 64 or not r.has_point(pos): continue
		if r.get_area() < area: area = r.get_area();best = r
	return best

func _rects(cmds: Array) -> Array:
	var out := []
	for c in cmds:
		match c[0]:
			"style", "texture", "region": out.append(c[2])
			"mark": out.append(c[1])
			"clip_group": out.append_array(_rects(c[2]))
	return out

func _items(m, cmds: Array = []) -> Array:
	var out: Array = m.text_items.duplicate()
	for c in m.ui_commands:
		if c[0] == "clip_group": out.append_array(c[3])
	return out

# 버튼 글자에서 "7500비늘" 같은 값을 읽어, 지금 가진 돈보다 많은지 본다. 판매·보상 글자는 제외한다.
func _price_text(m) -> Dictionary:
	var rx := RegEx.new()
	rx.compile("(\\d[\\d,]*)\\s*(비늘|진주)")
	for it in _items(m):
		if not btn.grow(6).has_point(it[1]): continue
		var s: String = str(it[2])
		var skip := false
		for w in NO_PRICE:
			if s.contains(w): skip = true
		if skip: continue
		var r := rx.search(s)
		if r:
			var cur := "pearl" if r.get_string(2) == "진주" else "gold"
			var price := int(r.get_string(1).replace(",", ""))
			var have: int = m.pearl if cur == "pearl" else m.gold
			if price > have: return {"cur": cur, "price": price}
	return {}

func update(m, dt: float) -> void:
	for cur in ["gold", "pearl"]:
		var now: int = m.gold if cur == "gold" else m.pearl
		if prev[cur] >= 0 and now < prev[cur] and m.ui_clock - tap_t < 2.5:
			_spend(m, cur, prev[cur] - now, prev[cur], now)
		prev[cur] = now
	if not deny_price.is_empty() and m.ui_clock - tap_t > 0.12:
		if spent_t < tap_t:
			denies.append({"t0": m.ui_clock, "rect": btn, "cur": deny_price.cur});m.V.stage.react(m, "poor")
			m.audio_feedback.sound(m, "spend_deny", -6.0, 1.0)
		deny_price = {}

func _spend(m, cur: String, amount: int, old: int, now: int) -> void:
	spent_t = m.ui_clock;m.V.stage.react(m, "buy")
	var n := 8 if amount < 100 else (11 if amount < 2000 else 14)
	var big := amount >= 2000 or cur == "pearl"
	var start: Vector2 = m.V.commerce.currency_anchors.get(cur, Vector2(195, m.top_y + 28)) + Vector2(0, -12)
	fx.append({"t0": m.ui_clock, "rect": fx_rect if fx_rect.size.x > 0.0 else btn, "cur": cur, "n": n, "big": big, "from": start, "burst": true, "played": 0, "done": false})
	count[cur] = {"old": old, "new": now, "t0": m.ui_clock}

## 보상을 받을 때: 버튼에서 상단 재화로 코인이 날아가고 숫자가 올라간다(퀘스트 받기).
func gain(m, cur: String, amount: int, old: int, now: int, rect: Rect2) -> void:
	if amount <= 0: return
	var n := 3 if amount < 10 else 6
	var to: Vector2 = m.V.commerce.currency_anchors.get(cur, Vector2(195, m.top_y + 28)) + Vector2(0, -12)
	fx.append({"t0": m.ui_clock, "rect": rect, "cur": cur, "n": n, "big": false, "from": to, "rev": true, "played": 0, "done": false})
	count[cur] = {"old": old, "new": now, "t0": m.ui_clock + 0.3}

# 상단 재화 숫자: 쓴 직후 코인이 날아드는 동안 촘촘히 줄어든다.
func shown(m, cur: String, actual: int) -> int:
	if not count.has(cur): return actual
	var c: Dictionary = count[cur]
	var u := clampf((m.ui_clock - c.t0 - 0.1) / 0.55, 0.0, 1.0)
	if u >= 1.0 or c.new != actual:
		count.erase(cur)
		return actual
	return roundi(lerpf(c.old, c.new, u * u * (3.0 - 2.0 * u)))

func _scale(age: float) -> float:
	if age < PRESS_T: return lerpf(1.0, 0.86, age / PRESS_T)
	if age < PRESS_T + HOLD_T: return 0.86
	var u := (age - PRESS_T - HOLD_T) / SETTLE_T
	if u >= 1.0: return 1.0
	return 1.0 - 0.14 * exp(-5.0 * u) * cos(9.0 * u)

# 그림 명령과 글자 중 이 버튼 안에 있는 것에 크기·위치 변형을 준다. 스크롤 목록(clip_group) 안도 같은 방식.
func _xform(cmds: Array, items: Array, r: Rect2, s: float, shift: Vector2) -> void:
	var c := r.get_center()
	var box := r.grow(3)
	for i in cmds.size():
		var cmd: Array = cmds[i]
		var idx := -1
		match cmd[0]:
			"style", "texture", "region": idx = 2
			"rect": idx = 1
			"clip_group":
				_xform(cmd[2], cmd[3], r, s, shift)
				continue
		if idx < 0: continue
		var rr: Rect2 = cmd[idx]
		if not box.encloses(Rect2(rr.position, rr.size.abs())): continue      # 뒤집어 그린 그림은 폭이 음수다
		var nc: Array = cmd.duplicate()
		nc[idx] = Rect2((c + (rr.position - c) * s + shift).round(), (rr.size * s).round())
		cmds[i] = nc
	for k in items.size():
		var it: Array = items[k]
		if not r.grow(6).has_point(it[1]): continue
		var ni: Array = it.duplicate()
		ni[1] = (c + (it[1] - c) * s + shift).round()
		ni[7] = it[7] * s
		items[k] = ni

func apply(m) -> void:
	var now: float = m.ui_clock
	for f in fx:
		var age: float = now - f.t0
		_xform(m.ui_commands, m.text_items, f.rect, _scale(age), Vector2.ZERO)
	var mark: int = m.ui_commands.size()
	for f in fx: _coins(m, f, now - f.t0)
	if m.desk.shop != "" and m.ui_commands.size() > mark:      # 목록은 따로 잘린 층이라, 그 위로 날아가는 코인은 맨 위 층에 올린다
		var coins: Array = m.ui_commands.slice(mark);m.ui_commands.resize(mark);m.ui_commands.append(["clip_group", Rect2(-m.ox, 0, m.VW + 2.0 * m.ox, m.get_viewport_rect().size.y), coins, []])
	fx = fx.filter(func(f): return now - f.t0 < 0.1 + COIN_GAP * f.n + FLY_T + 0.5)
	for d in denies:
		var age: float = now - d.t0
		if age > 0.5: continue
		var k := 1.0 - age / 0.5
		_xform(m.ui_commands, m.text_items, d.rect, 1.0, Vector2(roundf(sin(age * 55.0) * 3.0 * k), 0))
		var at: Vector2 = m.V.commerce.currency_anchors.get(d.cur, Vector2(195, m.top_y + 28))
		var hud := Rect2(at + Vector2(-26, -22), Vector2(52, 20))
		_redden(m.text_items, d.rect.grow(6), k)
		_redden(m.text_items, hud, k * (0.6 + 0.4 * sin(age * 40.0)))
	denies = denies.filter(func(d): return now - d.t0 < 0.5)

# 글자 색을 붉게 물들인다(네모를 덮지 않고 글자만 바뀐다).
func _redden(items: Array, area: Rect2, k: float) -> void:
	for i in items.size():
		var it: Array = items[i]
		if not area.has_point(it[1]): continue
		var ni: Array = it.duplicate()
		ni[6] = (it[6] as Color).lerp(Color(1.0, 0.28, 0.22), clampf(k, 0.0, 1.0))
		items[i] = ni

# 구매: 버튼 자리에서 코인이 사방으로 흩뿌려지고, 위로 튀었다가 동전처럼 아래로 떨어지며 사라진다.
func _burst(m, f: Dictionary, age: float) -> void:
	var c: Vector2 = f.rect.get_center()
	for i in f.n:
		var t0: float = 0.04 + i * 0.015
		var t: float = age - t0
		var u: float = t / BURST_T
		if u < 0.0: continue
		if f.played <= i and i < 4:
			f.played = i + 1
			m.audio_feedback.sound(m, "spend_coin_%d" % (i % 3 + 1), -7.0, 1.0 + 0.035 * i)
		if u >= 1.0:
			if i == f.n - 1 and f.big and f.played <= f.n:
				f.played = f.n + 1
				m.audio_feedback.sound(m, "spend_done", -7.0, 1.0)
			continue
		var ang: float = i * 2.399 + 0.6
		var speed: float = 70.0 + 60.0 * fmod(i * 0.37, 1.0)
		var vel := Vector2(cos(ang) * speed * 1.3, sin(ang) * speed * 0.7 - 70.0)
		var p: Vector2 = c + vel * t + Vector2(0, 0.5 * 320.0 * t * t)
		_coin(m, p.round(), f.cur, clampf((1.0 - u) / 0.4, 0.0, 1.0))

func _coins(m, f: Dictionary, age: float) -> void:
	if f.get("burst", false):
		_burst(m, f, age)
		return
	var end: Vector2 = f.rect.get_center()
	var start: Vector2 = f.from
	if f.get("rev", false):
		start = end;end = f.from
	for i in f.n:
		var t0: float = 0.05 + i * COIN_GAP
		var u: float = (age - t0) / FLY_T
		if u < 0.0: continue
		if u >= 1.0:
			if f.played <= i:
				f.played = i + 1
				m.audio_feedback.sound(m, "spend_coin_%d" % (i % 3 + 1), -7.0, 1.0 + 0.035 * i)
				if i == f.n - 1 and f.big: m.audio_feedback.sound(m, "spend_done", -7.0, 1.0)
			continue
		var e: float = u * u * (1.2 - 0.2 * u)
		var mid: Vector2 = (start + end) * 0.5 + Vector2((i - f.n * 0.5) * 9.0, -26.0)
		var p: Vector2 = start.lerp(mid, e).lerp(mid.lerp(end, e), e)
		_coin(m, p.round(), f.cur)

func _coin(m, p: Vector2, cur: String, a: float = 1.0) -> void:
	var edge := Color("8a5a14") if cur == "gold" else Color("6c5a9a")
	var fill := Color("f6c445") if cur == "gold" else Color("e8e0ff")
	var shine := Color("fff3a6") if cur == "gold" else Color("ffffff")
	edge.a = a;fill.a = a;shine.a = a
	m._ui_rect(Rect2(p + Vector2(-2, -3), Vector2(4, 6)), edge)
	m._ui_rect(Rect2(p + Vector2(-3, -2), Vector2(6, 4)), edge)
	m._ui_rect(Rect2(p + Vector2(-2, -2), Vector2(4, 4)), fill)
	m._ui_rect(Rect2(p + Vector2(-1, -2), Vector2(1, 1)), shine)
