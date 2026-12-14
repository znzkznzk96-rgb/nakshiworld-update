extends RefCounted
# 낚시 실패 연출(코드로 그림). m.S.failKind: snap 줄 끊김 / tear 줄 끊고 튐(★4+) / shake 털림 / unhook 바늘 빠짐 / early 너무 일찍 챔 / bait 미끼만 뜯김
const LENGTH = {"snap": 1.1, "tear": 1.3, "shake": 1.0, "unhook": 1.1, "early": 0.6, "bait": 0.7}
static func length(kind: String) -> float:
	return float(LENGTH.get(kind, 0.0))
static func _sm(x: float) -> float:
	var u := clampf(x, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)
static func _fish(m, lf: Dictionary, off: Vector2, alpha: float, k: float = 1.0) -> void:
	if alpha <= 0.01 or not lf.has("p"): return
	var body: float = float(lf.get("body_length", 80.0)) * k
	m._shadow_fish(Vector2(lf.p) + off, m.S.star, int(m.S.grade), m.clock * 1000.0, "swim", false, float(lf.get("scale", 2.0)) * k, lf.get("pose", {}), float(lf.get("phase", 0.0)) + m.clock * 14.0, m.S.sp, float(lf.get("face", -1.0)), alpha, body)
static func _hook(m, p: Vector2, rot: float, a: float) -> void:
	var col := Color(0.86, 0.88, 0.9, a)
	var d := Vector2.from_angle(rot) * 1.7
	var n := Vector2(-d.y, d.x)
	m.draw_line(p - d * 3.0, p + d * 3.0, col, 1.5)
	m.draw_line(p + d * 3.0, p + d * 2.0 + n * 3.0, col, 1.5)
	m.draw_line(p + d * 2.0 + n * 3.0, p - d * 0.5 + n * 2.5, col, 1.5)
static func _drops(m, c: Vector2, t: float, n: int, spread: float) -> void:
	for i in n:
		var ang: float = -PI * (0.15 + 0.7 * float(i) / maxf(1.0, n - 1.0))
		var v := Vector2.from_angle(ang) * (spread * (0.6 + 0.4 * fmod(i * 0.37, 1.0)))
		var q := c + v * t + Vector2(0, 160.0 * t * t)
		if q.y > m.WATER + 2.0 and t > 0.1: continue
		m.draw_rect(Rect2(q, Vector2(1.5, 1.5)), Color(0.85, 0.95, 1.0, clampf(1.0 - t * 1.4, 0.0, 1.0)))
static func draw(m, tip: Vector2, t: float) -> void:
	var kind: String = str(m.S.get("failKind", ""))
	if kind == "": return
	var lf: Dictionary = m.S.get("lastF", {})
	var white := Color(1, 1, 1, 0.8)
	match kind:
		"snap", "tear":
			if not lf.has("p"): return
			var p: Vector2 = lf.p
			var big: bool = kind == "tear"
			var tension: float = 0.12
			if t < tension:
				var jitter := Vector2(0, sin(t * 220.0) * 0.8)
				m._line(tip, p + jitter, Color(1, 1, 1, 0.95))
				_fish(m, lf, Vector2(2.0 * sin(t * 160.0), 0), 1.0)
				return
			var s: float = t - tension
			var mid: Vector2 = tip.lerp(p, 0.55)
			if s < 0.16:
				var r: float = (14.0 + (22.0 if big else 8.0)) * (s / 0.16)
				for i in 8:
					var a: float = TAU * i / 8.0
					m.draw_line(mid + Vector2.from_angle(a) * r * 0.4, mid + Vector2.from_angle(a) * r, Color(1, 1, 1, 1.0 - s / 0.16), 1.5)
				if big: m.draw_rect(Rect2(-20, -20, 340, 900), Color(1, 1, 1, 0.5 * (1.0 - s / 0.16)))
			var u: float = _sm(s / 0.5)
			var end_a: Vector2 = tip + (mid - tip) * (1.0 - 0.5 * u) + Vector2(0, 38.0 * u * u)
			m._line(tip, end_a, Color(1, 1, 1, clampf(1.0 - (s - 0.7) / 0.3, 0.0, 0.8)), 10.0 * u)
			var sp: float = 1.6 if big else 1.0
			var off := Vector2((80.0 * s + 300.0 * s * s) * sp, 20.0 * s + 40.0 * s * s)
			var al: float = clampf(1.0 - (s - 0.45) / 0.5, 0.0, 1.0)
			if big:
				for g in 3: _fish(m, lf, off - Vector2(18.0 * (g + 1), 4.0 * (g + 1)), al * (0.35 - g * 0.1), 1.2)
			_fish(m, lf, off, al, 1.2 if big else 1.0)
			var tail: Vector2 = p + off
			m._line(tail, tail - Vector2(26.0 + 40.0 * s, -6.0 * s), Color(1, 1, 1, al * 0.7), 6.0 * s)
		"shake":
			if not lf.has("p"): return
			var p2: Vector2 = lf.p
			var hk: Vector2 = p2 + Vector2(-80.0 * t, -110.0 * t + 260.0 * t * t)
			var mid2: Vector2 = tip.lerp(hk, 0.5)
			m._line(tip, hk, Color(1, 1, 1, clampf(1.0 - t * 0.9, 0.0, 0.8)), 16.0 * _sm(t / 0.5))
			_hook(m, hk, t * 18.0, clampf(1.0 - t * 0.8, 0.0, 1.0))
			var off2 := Vector2(45.0 * t, 150.0 * t * t)
			_fish(m, lf, off2, clampf(1.0 - (t - 0.3) / 0.6, 0.0, 1.0))
			_drops(m, p2 + off2, t, 7, 55.0)
			if t > 0.35:
				m._ripple(p2.x + off2.x, 4.0 + (t - 0.35) * 36.0, clampf(1.0 - (t - 0.35) / 0.65, 0.0, 0.8))
		"unhook":
			if not lf.has("p"): return
			var p3: Vector2 = lf.p
			var u3: float = _sm(t / 0.9)
			var hp: Vector2 = p3.lerp(tip, u3 * 0.85) + Vector2(0, -22.0 * sin(PI * u3))
			m._line(tip, hp, Color(1, 1, 1, clampf(1.0 - (t - 0.8) / 0.3, 0.0, 0.75)), 16.0 * (1.0 - u3 * 0.5))
			_hook(m, hp, 1.2 + t * 4.0, clampf(1.0 - (t - 0.7) / 0.4, 0.0, 1.0))
			_fish(m, lf, Vector2(22.0 * t, 14.0 * t), clampf(1.0 - t / 1.0, 0.0, 1.0))
			for i in 3:
				var bt: float = fmod(t * 1.3 + i * 0.33, 1.0)
				m.draw_circle(p3 + Vector2(sin(i * 2.1 + t * 6.0) * 4.0, -bt * 26.0 - 4.0), 1.0, Color(0.85, 0.95, 1, 0.6 * (1.0 - bt)))
		"early":
			var up: float = sin(PI * clampf(t / 0.5, 0.0, 1.0))
			var by: float = m.WATER - 38.0 * up
			m._line(tip, Vector2(m.LX, by - 6.0), white, 6.0 * (1.0 - up))
			m._draw_bobber(m.LX, by)
			m._ripple(m.LX, 4.0 + t * 30.0, clampf(0.8 - t, 0.0, 0.8))
			_drops(m, Vector2(m.LX, m.WATER - 2.0), t, 6, 50.0)
		"bait":
			var dip: float = 4.0 * sin(t * 34.0) * exp(-t * 3.5)
			m._line(tip, Vector2(m.LX, m.WATER + dip - 6.0), white)
			m._draw_bobber(m.LX, m.WATER + dip)
			var rise: float = _sm((t - 0.2) / 0.4)
			_hook(m, Vector2(m.LX + 4.0, m.WATER + 6.0 - 20.0 * rise), 1.5, clampf(1.0 - (t - 0.5) / 0.2, 0.0, 1.0))
			m._ripple(m.LX, 4.0 + t * 20.0, clampf(0.7 - t, 0.0, 0.7))
