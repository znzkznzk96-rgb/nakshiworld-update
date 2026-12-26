extends RefCounted
# 겨루는 물고기의 몸 연출(v2.35). 규칙은 moves.gd에 있고, 여기는 보이는 것만 다룬다.
#   몸: 용수철처럼 움츠렸다 늘어나고(form), 뒤로 당겼다 튀어 나간다(kick). 머리 모양은 바꾸지 않고 몸 전체를 함께 움직인다.
#   빛: 전조 동안 몸이 손짓 색으로 점점 빠르게 번쩍인다(떼기 산호, 감기 라임, 탭 파랑, 지켜보기 보라).
#   물: 잔상, 터지는 물고리, 물살 줄기, 물보라, 바닥 모래.
const CORAL := Color("ff716a")
const LIME := Color("cdff54")
const BLUE := Color("6ac4ff")
const VIOLET := Color("de9aff")
const HAND_COLOR := {"rel": CORAL, "hold": LIME, "pump": LIME, "tap": BLUE, "mash": BLUE, "left": BLUE, "right": BLUE, "look": VIOLET}
const FAST := ["run", "charge", "dive", "skim", "hop", "thrash", "jump"]
const SAND := [Color("c9b482"), Color("a3a284"), Color("8fc3c0"), Color("b3a6ea"), Color("9aa57c"), Color("b4aef0")]
var rng := RandomNumberGenerator.new()      # 물방울 모양만 정한다. 물고기 뽑기의 난수와 섞이지 않는다
var form := Vector2.ONE
var form_v := Vector2.ZERO
var kick := Vector2.ZERO
var kick_v := Vector2.ZERO
var lean := 0.0
var ghosts: Array = []
var rings: Array = []
var dust: Array = []
var crowns: Array = []      # 수면에 솟는 물기둥
var dust_t := 0.0
var ghost_t := 0.0
var was := ""
var phase := 0.0
var tick := 0.0
var beat := 0.0
func reset() -> void: form = Vector2.ONE;form_v = Vector2.ZERO;kick = Vector2.ZERO;kick_v = Vector2.ZERO;lean = 0.0;ghosts.clear();rings.clear();dust.clear();crowns.clear();was = "";beat = 0.0

static func ready(s: Dictionary) -> float: return clampf(1.0 - float(s.get("bt", 0.0)) / maxf(0.01, float(s.get("warningDuration", 1.0))), 0.0, 1.0)
## 전조에 물고기가 띠는 색. 속임 돌진은 보라라서 눈썰미로 가릴 수 있다
static func signal_color(s: Dictionary) -> Color:
	var beh: String = s.get("beh", "")
	if beh == "feint": return VIOLET
	if beh in ["w_hop", "w_sand"]: return BLUE
	return HAND_COLOR.get(preload("res://addons/reservoir/moves.gd").want(s), CORAL)

## 몸의 상태를 한 걸음 진행한다. at은 물고기 한가운데(물 좌표), 돌려주는 값은 그리기에 얹을 것들
func step(m, dt: float, at: Vector2, face: float) -> Dictionary:
	var s: Dictionary = m.S;var beh: String = s.beh;tick += dt
	if beh != was: _enter(m, beh, at, face);was = beh
	var k: float = ready(s);var e: float = k * k * (3.0 - 2.0 * k);var big: float = m.move_visual()
	var tf := Vector2.ONE;var tk := Vector2.ZERO;var tl := 0.0;var stiff := 260.0
	match beh:
		"swim": tk.y = sin(tick * 1.9) * 4.5 + sin(tick * 3.1) * 1.4;tl = cos(tick * 1.9) * 0.10;tf.x = 1.0 + sin(tick * 3.8) * 0.02
		"rest": tk.y = sin(tick * 1.4) * 3.0 + 3.0;tl = 0.10 + sin(tick * 1.1) * 0.06;tf = Vector2(0.98, 1.02)
		"tired": tk.y = 5.0 + sin(tick * 2.0) * 2.0;tl = 0.55 + sin(tick * 2.6) * 0.12;tf = Vector2(0.97, 1.04)
		"tell": tf = Vector2(1.0 - 0.20 * e, 1.0 + 0.15 * e);tk = Vector2( - face * 11.0 * e * big, 1.5 * e)
		"feint": tf = Vector2(1.0 - 0.16 * sin(minf(1.0, _span(s) * 1.6) * PI), 1.0 + 0.12 * sin(minf(1.0, _span(s) * 1.6) * PI));tk.x = - face * 8.0 * sin(_span(s) * PI)
		"turn": tf = Vector2(1.0 - 0.12 * e, 1.0 + 0.10 * e);tk = Vector2(5.0 * e, -4.0 * e)
		"nose": tf = Vector2(1.0 - 0.12 * e, 1.0 + 0.10 * e);tk = Vector2(0, -12.0 * e * big)
		"rise": tf = Vector2(1.0 - 0.14 * e, 1.0 + 0.12 * e)
		"w_sulk": tf = Vector2(1.0 + 0.07 * e, 1.0 - 0.10 * e);tl = 0.12 * e
		"sulk": tf = Vector2(1.05, 0.93) if m.holding else Vector2(1.0, 0.98);tk.x = -3.0 if m.holding else 0.0;tl = -0.14 if m.holding else 0.0
		"w_circle": tl = sin(k * TAU * 1.5) * 0.34 * e;tf.x = 1.0 - 0.10 * e
		"circle": tf = Vector2(1.08, 0.95) if m.moves.near(s) else Vector2(1.14, 0.90);tl = -cos(float(s.circA)) * 0.30 * face
		"w_thrash": tl = sin(tick * 26.0) * 0.10 * e;tf = Vector2(1.0 - 0.10 * e, 1.0 + 0.14 * e)
		"thrash":
			var wild: bool = m.moves.thrashing(s);stiff = 520.0
			tl = sin(tick * (17.0 if wild else 5.0)) * (0.62 if wild else 0.10);tf = Vector2(1.0 + (0.13 * sin(tick * 23.0) if wild else -0.03), 1.0 + (0.12 * cos(tick * 19.0) if wild else 0.03));tk = Vector2(sin(tick * 15.0) * 5.0, cos(tick * 21.0) * 6.0) * (big if wild else 0.0)
		"w_skim": tf = Vector2(1.0 - 0.14 * e, 1.0 + 0.08 * e);tk.x = - float(s.get("skimDir", 1)) * 10.0 * e;tl = -0.18 * e
		"skim": tk.y = sin(tick * 13.0) * 1.5;tf = Vector2(1.14, 0.90)
		"w_clone": tk.x = sin(tick * 44.0) * 3.0 * e;tf.x = 1.0 + sin(tick * 30.0) * 0.08 * e
		"w_hop": tk.y = - absf(sin(k * PI * 3.0)) * 9.0;tf.y = 1.0 + 0.10 * e
		"hop":
			var p: float = m.moves.hop_step(s, float(s.hopT)).y;tl = -cos(p * PI) * 0.62;tf = Vector2(1.0 + 0.10 * absf(cos(p * PI)), 1.0 - 0.07 * absf(cos(p * PI)));stiff = 420.0
		"jump": tl = -cos(clampf(float(s.jumpT) / 1.2, 0.0, 1.0) * PI) * 0.72;tf = Vector2(1.06, 0.96)
		"w_gather": tf = Vector2(1.0 - 0.10 * e, 1.0 + 0.13 * e);tk.x = 4.0 * e
		"gather":
			var g: float = float(s.gaT) / m.moves.gather_end(s)
			if g < 1.0: tf = Vector2(0.90 - 0.08 * g, 1.13 + 0.07 * g + sin(tick * lerpf(12, 40, g)) * 0.03);tk = Vector2(sin(tick * 47.0), cos(tick * 39.0)) * 2.2 * g * g
			else: stiff = 420.0;tk = Vector2(36.0 * big * (1.0 - clampf((g - 1.0) * 2.4, 0.0, 1.0)), 6.0);tf = Vector2(1.18, 0.88)
		"w_tug": tk = Vector2(9.0 * e, 4.0 * e);tl = 0.24 * e
		"tug":
			var gap: float = clampf((float(s.tension) - m.moves.tug_center(s)) / 30.0, -1.0, 1.0)
			tk = Vector2(8.0 - gap * 16.0 * big, 3.0 + sin(tick * 9.0) * 1.5);tl = 0.22 + sin(tick * 11.0) * 0.07;tf = Vector2(1.10, 0.94)
		"w_shake": tl = sin(k * PI * 4.0) * 0.30 * e
		"shake":
			stiff = 460.0
			if int(s.shI) >= 0:
				var u: float = clampf(float(s.shT) / m.moves.sway(s), 0.0, 1.0);var swing: float = sin(minf(1.0, u * 2.6) * PI * 0.5) * (1.0 - smoothstep(0.72, 1.0, u))
				if s.shDone: swing *= -0.5 if float(s.get("hitAt", -9.0)) > m.clock - 1.0 else 1.0
				tk = Vector2( - float(s.shSide) * 26.0 * swing, sin(tick * 18.0) * 2.0);tl = - float(s.shSide) * 0.30 * swing
		"w_sand": tl = -0.34 * e;tk.y = 4.0 * e
	if m.moves.is_warning(beh) and k > 0.55: tk += Vector2(sin(tick * 61.0), cos(tick * 53.0)) * (k - 0.55) * 2.6      # 터지기 직전의 떨림
	var left: float = dt
	while left > 0.0:
		var h: float = minf(left, 1.0 / 60);left -= h
		form_v += ((tf - form) * stiff - form_v * 17.0) * h;form += form_v * h
		kick_v += ((tk - kick) * stiff * 0.8 - kick_v * 20.0) * h;kick += kick_v * h
	form = form.clamp(Vector2(0.66, 0.68), Vector2(1.42, 1.36));lean = lerpf(lean, tl, 1.0 - exp( - dt * (22.0 if beh in ["thrash", "shake", "hop", "jump"] else 9.0)))
	phase = k
	_trail(m, dt, at, face)
	return {"at": kick, "sx": form.x, "sy": form.y, "lean": lean, "tint": _tint(m, s, k)}
static func _span(s: Dictionary) -> float: return clampf(1.0 - float(s.get("bt", 0.0)) / 0.9, 0.0, 1.0)

func _tint(m, s: Dictionary, k: float) -> Color:
	var beh: String = s.beh
	var c: Color = signal_color(s);var on := 0.0
	if m.moves.is_warning(beh): on = 1.0 if fposmod(k * (1.0 + k) * 2.6, 1.0) < 0.36 or k > 0.92 else 0.0      # 뒤로 갈수록 빨리 번쩍인다
	elif beh == "feint": on = 0.7 if fposmod(_span(s) * 3.0, 1.0) < 0.3 else 0.0
	elif beh == "gather" and float(s.gaT) < m.moves.gather_end(s): on = float(s.gaT) / m.moves.gather_end(s) * (0.6 + 0.4 * sin(tick * 24.0));c = Color("ffe08a")
	elif beh == "sand" and float(s.saT) >= float(s.saAt): on = 1.0;c = BLUE
	if on <= 0.0: return Color.WHITE
	return Color.WHITE.lerp(Color(0.95 + c.r * 1.05, 0.95 + c.g * 1.05, 0.95 + c.b * 1.05), on)

## 상태가 바뀌는 순간의 한 방
func _enter(m, beh: String, at: Vector2, face: float) -> void:
	if was == "": return
	var tail: Vector2 = at - Vector2(face * float(m.aura.get("L", 40.0)) * 0.4, 0);var big: float = m.move_visual()
	match beh:
		"run": form_v = Vector2(8.5, -6.5);kick_v = Vector2(face * 260.0 * big, 0);boom(m, tail, 1.0);m.shake_t = maxf(m.shake_t, 0.09)
		"charge": form_v = Vector2(8.5, -6.5);kick_v = Vector2(-240.0 * big, 0);boom(m, at + Vector2(20, 0), 1.0);m.shake_t = maxf(m.shake_t, 0.09)
		"dive": form_v = Vector2(7.0, -6.0);kick_v = Vector2(0, 260.0 * big);boom(m, at - Vector2(0, 10), 0.9);m.shake_t = maxf(m.shake_t, 0.09)
		"jump": form_v = Vector2(6.0, -5.0);splash(m, at.x, 1.0)
		"skim": form_v = Vector2(8.0, -6.0);splash(m, at.x, 0.9)
		"hop": form_v = Vector2(5.0, -4.0);splash(m, at.x, 0.7);beat = 0.0
		"thrash": boom(m, at, 0.8);kick_v = Vector2(0, -160.0)
		"sulk": form_v = Vector2(3.0, -4.0);puff(m, at + Vector2(0, 8), 10, 1.0)
		"sand": puff(m, at + Vector2(0, 6), 26, 1.7);boom(m, at, 0.7)
		"circle", "clone", "tug": form_v = Vector2(4.0, -3.0);boom(m, at, 0.6)
		"rest": form_v = Vector2(-5.0, 4.5);if was in FAST: bubbles(m, at, 8, 26.0)
		"tired": form_v = Vector2(-7.0, 6.0);kick_v = Vector2(0, 90.0);boom(m, at, 1.2, Color("ffe08a"));bubbles(m, at, 16, 40.0)
		_: if m.moves.is_warning(beh): bubbles(m, at + Vector2(face * 14, -4), 3, 12.0)

## 손을 맞춘 순간: 빛 고리가 퍼지고 물고기가 이쪽으로 끌려온다
func hit(m, tier: int) -> void:
	var c: Vector2 = m.S.get("lastF", {}).get("p", Vector2(135, m.WATER + 60));rings.append({"p": c, "t": 0.0, "power": 0.7 + 0.35 * tier, "color": [Color("b8f5a0"), Color("ffe9a0"), Color("ffb3ea")][tier]})
	kick_v += Vector2(-90.0 - 50.0 * tier, -40.0);form_v += Vector2(-3.0, 3.0)
	if tier == 2: m.hitstop = maxf(m.hitstop, 0.06)

func boom(m, at: Vector2, power: float, color := Color("d8f6ff")) -> void: rings.append({"p": at, "t": 0.0, "power": power, "color": color});bubbles(m, at, int(9 * power), 44.0 * power)
func bubbles(m, at: Vector2, count: int, speed: float) -> void:
	for i in count:
		if m.parts.size() > 110: return
		var a: float = rng.randf() * TAU;var life: float = rng.randf_range(0.4, 0.8)
		m.parts.append({"kind": "bubble", "p": at + Vector2(cos(a), sin(a)) * rng.randf_range(2, 9), "v": Vector2(cos(a), sin(a) * 0.7) * speed * rng.randf_range(0.4, 1.0) - Vector2(0, 10), "life": life, "max": life, "col": Color("c9f3ff"), "ph": rng.randf() * TAU, "sz": 3 if rng.randf() < 0.45 else 1})
func splash(m, x: float, power: float) -> void:
	crowns.append({"x": x, "t": 0.0, "power": power})
	for i in int(20 * power):
		if m.parts.size() > 130: return
		var life: float = rng.randf_range(0.45, 0.75)
		m.parts.append({"kind": "drop", "p": Vector2(x + rng.randf_range(-9, 9), m.WATER - 1), "v": Vector2(rng.randf_range(-52, 52), rng.randf_range(-120, -45) * (0.6 + 0.5 * power)), "life": life, "max": life, "col": Color(0.88, 0.96, 1.0), "ph": 0.0, "sz": 1})
	for i in 3: m.ripples.append({"x": x, "t0": m.clock + i * 0.09, "w0": 5.0, "spd": 30.0 * power + 8.0 * i, "a": 0.75, "dur": 0.8})
func puff(m, at: Vector2, count: int, size: float) -> void:
	for i in count:
		if dust.size() > 60: return
		var a: float = rng.randf() * TAU
		dust.append({"p": at + Vector2(cos(a) * 16, sin(a) * 7) * size * rng.randf(), "v": Vector2(cos(a) * 26, sin(a) * 12 - 8) * size * rng.randf_range(0.3, 1.0), "r": rng.randf_range(3.5, 7.5) * size, "t": 0.0, "life": rng.randf_range(0.7, 1.3), "tone": rng.randf()})

func _trail(m, dt: float, at: Vector2, _face: float) -> void:
	var beh: String = m.S.beh
	for r in rings: r.t += dt
	rings = rings.filter(func(r): return r.t < 0.42)
	for c in crowns: c.t += dt
	crowns = crowns.filter(func(c): return c.t < 0.55)
	for d in dust: d.t += dt;d.p += d.v * dt;d.v *= exp( - dt * 2.4)
	dust = dust.filter(func(d): return d.t < d.life)
	for g in ghosts: g.t += dt
	ghosts = ghosts.filter(func(g): return g.t < 0.26)
	ghost_t -= dt
	var bursting: bool = beh == "gather" and float(m.S.gaT) > m.moves.gather_end(m.S)
	if (beh in FAST or bursting) and ghost_t <= 0.0 and m.aura.has("quads") and not (beh == "thrash" and not m.moves.thrashing(m.S)):
		ghost_t = 0.05;ghosts.append({"q": m.aura.quads, "tex": m.aura.tex, "t": 0.0})
		if ghosts.size() > 5: ghosts.pop_front()
	dust_t -= dt
	if dust_t <= 0.0:
		dust_t = 0.07
		if beh == "sand": puff(m, at + Vector2(rng.randf_range(-20, 20), rng.randf_range(-4, 10)), 3, 1.5)
		elif beh == "sulk" and m.holding: puff(m, at + Vector2(0, 9), 1, 0.8)
		elif beh == "w_sand": puff(m, at + Vector2(rng.randf_range(-10, 16), 10), 1, 0.6)
		elif beh == "gather" and not bursting:      # 물방울이 몸으로 빨려 든다
			var a: float = rng.randf() * TAU;var far: float = rng.randf_range(30, 46)
			if m.parts.size() < 100: m.parts.append({"kind": "bubble", "p": at + Vector2(cos(a), sin(a) * 0.7) * far, "v": - Vector2(cos(a), sin(a) * 0.7) * far * 2.2, "life": 0.42, "max": 0.42, "col": Color("ffe9a8"), "ph": 0.0, "sz": 1})
		elif beh == "circle" and m.parts.size() < 90: bubbles(m, at, 1, 14.0)
	if beh == "hop":
		var n: float = m.moves.hop_step(m.S, float(m.S.hopT)).x
		if n > beat: beat = n;splash(m, at.x, 0.9);form_v = Vector2(-6.0, 5.0);m.shake_t = maxf(m.shake_t, 0.07)
	elif beh == "gather" and beat != -1.0 and bursting: beat = -1.0;boom(m, at, 1.5, Color("ffe08a"));form_v = Vector2(10.0, -8.0)
	elif beh != "gather" and beh != "hop": beat = 0.0

## 물고기보다 뒤에 깔리는 것: 잔상, 물고리, 물살
func draw_behind(m, at: Vector2, face: float, length: float, half: float) -> void:
	for g in ghosts:
		var a: float = 1.0 - g.t / 0.26
		for q in g.q: m._fish_quad(q, Color(0.42, 0.86, 1.0, 0.34 * a * a), g.tex)
	for r in rings:
		var u: float = r.t / 0.42;var far: float = (7.0 + 46.0 * (1.0 - pow(1.0 - u, 2.5))) * r.power;var c := Color(r.color, (1.0 - u) * 0.9)
		var count: int = clampi(int(far * 0.9), 14, 44)
		for i in count:
			if (i * 7 + int(u * 9)) % 5 == 0 and u > 0.35: continue      # 퍼질수록 고리가 끊어진다
			var a: float = TAU * i / count;m._fish_effect_rect(Rect2((r.p + Vector2(cos(a) * far, sin(a) * far * 0.62)).round(), Vector2(2, 2) if u < 0.4 else Vector2.ONE), c)
	var beh: String = m.S.beh
	if beh in ["run", "charge", "dive", "skim"] or (beh == "gather" and float(m.S.gaT) > m.moves.gather_end(m.S)):
		var down: bool = beh == "dive"
		for i in 7:      # 몸을 스쳐 뒤로 흐르는 물살
			var run: float = fposmod(tick * (3.4 + 0.5 * (i % 3)) + i * 0.37, 1.0);var side: float = (i / 6.0 - 0.5) * 2.0;var span: float = 9.0 + 13.0 * (1.0 - run)
			var c := Color(0.86, 0.96, 1.0, 0.62 * sin(PI * run))
			if down: m._fish_effect_rect(Rect2((at + Vector2(side * length * 0.42, half + 4 - run * (half * 2 + 34))).round(), Vector2(1, roundf(span))), c)
			else: m._fish_effect_rect(Rect2((at + Vector2( - face * (length * 0.15 + run * (length * 0.55 + 26)) - (span if face > 0 else 0.0), side * (half + 3))).round(), Vector2(roundf(span), 1)), c)

## 물고기보다 앞에 오는 것: 모래 구름, 반짝임
func draw_front(m, at: Vector2) -> void:
	var s: Dictionary = m.S
	if not dust.is_empty():
		var tone: Color = SAND[clampi(int(m.active_region), 0, 5)]
		for d in dust:
			var u: float = d.t / d.life;var r: float = roundf(d.r * (0.7 + 0.9 * u));var c: Color = tone.lerp(tone.darkened(0.28), d.tone);c.a = (0.92 if s.beh == "sand" else 0.62) * (1.0 - u * u)
			var p: Vector2 = d.p.round()
			m._fish_effect_rect(Rect2(p + Vector2( - r, - roundf(r * 0.5)), Vector2(r * 2, roundf(r))), c);m._fish_effect_rect(Rect2(p + Vector2( - roundf(r * 0.66), - roundf(r * 0.8)), Vector2(roundf(r * 1.32), roundf(r * 1.6))), Color(c.lightened(0.10), c.a * 0.8))
	for c in crowns:      # 가운데가 높은 왕관 모양으로 솟았다 떨어진다
		var u: float = c.t / 0.55;var wide: float = (9.0 + 26.0 * u) * c.power
		for i in range(-6, 7):
			var side: float = i / 6.0;var tall: float = sin(minf(1.0, u * 1.25) * PI) * (30.0 - 20.0 * absf(side) + 7.0 * sin(i * 2.3)) * c.power
			if tall < 1.0: continue
			var x: float = roundf(c.x + side * wide);var y: float = roundf(m.WATER - tall)
			m._fish_effect_rect(Rect2(x, y, 2 if i % 3 else 3, roundf(tall * (1.0 - u * 0.7)) + 1), Color(0.70, 0.90, 1.0, 0.75 * (1.0 - u)));m._fish_effect_rect(Rect2(x, y, 2, 2), Color(1, 1, 1, 1.0 - u * u))
	if s.beh == "gather" and float(s.gaT) < m.moves.gather_end(s):      # 고리가 몸에 닿는 순간이 손을 뗄 때다
		var g: float = float(s.gaT) / m.moves.gather_end(s);var c: Color = LIME.lerp(Color("ffd166"), g) if g < 0.93 else CORAL
		m.rhythm.ring_spans(m, at, lerpf(58.0, 17.0, g), 5.0, Color(0.02, 0.06, 0.14, 0.45));m.rhythm.ring_spans(m, at, lerpf(58.0, 17.0, g), 2.0, Color(c, 0.55 + 0.45 * g));m.rhythm.ring_spans(m, at, 15.0, 1.0, Color(1, 1, 1, 0.75))
	if s.beh == "hop" and float(s.hopT) < m.moves.hop_beats(s)[-1]:      # 떨어질 자리의 과녁이 좁아진다
		var p: float = m.moves.hop_step(s, float(s.hopT)).y;var x: float = clampf(at.x + float(s.skimDir) * 25.0 * (1.0 - p), 36, 240);var far: float = lerpf(20.0, 4.0, p);var hot: Color = BLUE if p < 0.75 else Color.WHITE
		m._fish_effect_rect(Rect2(roundf(x - far) - 5, m.WATER - 1, 6, 2), hot);m._fish_effect_rect(Rect2(roundf(x + far), m.WATER - 1, 6, 2), hot);m._fish_effect_rect(Rect2(roundf(x) - 1, m.WATER - 2, 3, 3), Color(hot, 0.4 + 0.6 * p))
	if s.beh == "shake" and not s.shDone:      # 당길 쪽을 화면 끝에서 크게 알려 준다
		var way: float = float(s.shSide);var edge: float = 26.0 if way < 0 else m.VW - 26.0
		for j in 3:
			var x: float = edge + way * (j * 7.0 - 8.0 + 3.0 * sin(m.clock * 14.0));var c := Color(BLUE, 0.35 + 0.65 * (1.0 if int(m.clock * 9.0) % 3 == j else 0.35))
			for y in range(-10, 11): m._fish_effect_rect(Rect2(roundf(x - way * absf(y) * 0.6) - 1, at.y + y, 4, 1), c)
	if s.beh == "tug":      # 줄이 팽팽할 때 입가에서 튀는 물방울
		var good: bool = absf(float(s.tension) - m.moves.tug_center(s)) <= m.moves.tug_half(s)
		for i in 5:
			var u: float = fposmod(tick * 3.2 + i * 0.2, 1.0);var a: float = -2.4 + i * 0.42
			m._fish_effect_rect(Rect2((m.fish_mouth + Vector2(cos(a), sin(a)) * (4.0 + 15.0 * u)).round(), Vector2(2, 2) if u < 0.5 else Vector2.ONE), Color(LIME if good else CORAL, 1.0 - u))
	if s.beh == "sand" and float(s.saT) >= float(s.saAt): _star(m, at, 5.0 + 4.0 * sin(clampf((float(s.saT) - float(s.saAt)) * 5.0, 0.0, 1.0) * PI * 0.5), Color("d9f3ff"))
	if s.beh in ["run", "charge", "dive"] and not s.get("tut", false) and float(s.get("grace", 0.0)) > 0: _star(m, at, 4.0, Color(CORAL, 0.9))
func _star(m, at: Vector2, arm: float, c: Color) -> void:
	var a: float = roundf(arm);var p: Vector2 = at.round()
	m._fish_effect_rect(Rect2(p + Vector2( - a, 0), Vector2(a * 2 + 1, 1)), c);m._fish_effect_rect(Rect2(p + Vector2(0, - a), Vector2(1, a * 2 + 1)), c);m._fish_effect_rect(Rect2(p - Vector2(2, 2), Vector2(5, 5)), Color(c, c.a * 0.8));m._fish_effect_rect(Rect2(p - Vector2.ONE, Vector2(3, 3)), Color.WHITE)
