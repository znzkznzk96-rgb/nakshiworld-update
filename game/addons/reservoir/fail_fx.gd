extends RefCounted
# 낚시 실패 연출. 효과는 PVFX Foundry(CC0) 스프라이트(fx_pvfx_data.gd), 물고기·줄·찌는 게임 기존 그림. m.S.failKind: snap 줄 끊김 / tear 줄 끊고 튐(★4+) / shake 털림 / unhook 바늘 빠짐 / early 너무 일찍 챔 / bait 미끼만 뜯김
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
const PV = preload("res://addons/reservoir/fx_pvfx_data.gd")
const SC = 2.0
static var _tex: Dictionary = {}
# key 효과를 t0초에 시작해 pos에 피벗을 맞춰 정수 2배로 한 번 재생한다.
static func _play(m, key: String, pos: Vector2, t0: float, t: float, sc: float = SC, a: float = 1.0) -> void:
	var d: Dictionary = PV.DATA[key]
	var u: float = (t - t0) * 1000.0
	if u < 0.0: return
	var acc := 0.0
	for f in d.frames:
		acc += float(f[4])
		if u < acc:
			if not _tex.has(key): _tex[key] = load("res://art/fx_pvfx/%s.png" % key)
			var dst := Rect2(pos - Vector2(d.px, d.py) * sc, Vector2(f[2], f[3]) * sc)
			m.draw_texture_rect_region(_tex[key], dst, Rect2(f[0], f[1], f[2], f[3]), Color(1, 1, 1, a))
			return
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
			_play(m, "snap_a", mid, tension, t)
			_play(m, "snap_b", mid, tension, t)
			if big:
				_play(m, "crit", p, tension, t)
				_play(m, "ring", Vector2(p.x, m.WATER), tension + 0.1, t)
			var u: float = _sm(s / 0.5)
			var end_a: Vector2 = tip + (mid - tip) * (1.0 - 0.5 * u) + Vector2(0, 38.0 * u * u)
			m._line(tip, end_a, Color(1, 1, 1, clampf(1.0 - (s - 0.7) / 0.3, 0.0, 0.8)), 10.0 * u)
			var sp: float = 1.6 if big else 1.0
			var off := Vector2((80.0 * s + 300.0 * s * s) * sp, 20.0 * s + 40.0 * s * s)
			var al: float = clampf(1.0 - (s - 0.45) / 0.5, 0.0, 1.0)
			_fish(m, lf, off, al, 1.2 if big else 1.0)
		"shake":
			if not lf.has("p"): return
			var p2: Vector2 = lf.p
			var hk: Vector2 = p2 + Vector2(-80.0 * t, -110.0 * t + 260.0 * t * t)
			m._line(tip, hk, Color(1, 1, 1, clampf(1.0 - t * 0.9, 0.0, 0.8)), 16.0 * _sm(t / 0.5))
			var off2 := Vector2(45.0 * t, 150.0 * t * t)
			_fish(m, lf, off2, clampf(1.0 - (t - 0.3) / 0.6, 0.0, 1.0))
			_play(m, "lines", p2, 0.0, t)
			_play(m, "splash", Vector2(p2.x + 20.0, m.WATER), 0.15, t)
		"unhook":
			if not lf.has("p"): return
			var p3: Vector2 = lf.p
			var u3: float = _sm(t / 0.9)
			var hp: Vector2 = p3.lerp(tip, u3 * 0.85) + Vector2(0, -22.0 * sin(PI * u3))
			m._line(tip, hp, Color(1, 1, 1, clampf(1.0 - (t - 0.8) / 0.3, 0.0, 0.75)), 16.0 * (1.0 - u3 * 0.5))
			_fish(m, lf, Vector2(22.0 * t, 14.0 * t), clampf(1.0 - t / 1.0, 0.0, 1.0))
			_play(m, "drip", Vector2(p3.x, m.WATER), 0.0, t)
			_play(m, "sweat", Vector2(m.PX + 50.0, m.SURF - 44.0), 0.1, t, 1.0)
		"early":
			var up: float = sin(PI * clampf(t / 0.5, 0.0, 1.0))
			var by: float = m.WATER - 38.0 * up
			m._line(tip, Vector2(m.LX, by - 6.0), white, 6.0 * (1.0 - up))
			m._draw_bobber(m.LX, by)
			_play(m, "bobber", Vector2(m.LX, m.WATER), 0.0, t)
			_play(m, "alert", Vector2(m.PX + 30.0, m.SURF - 58.0), 0.05, t, 1.0)
		"bait":
			var dip: float = 4.0 * sin(t * 34.0) * exp(-t * 3.5)
			m._line(tip, Vector2(m.LX, m.WATER + dip - 6.0), white)
			m._draw_bobber(m.LX, m.WATER + dip)
			_play(m, "puff", Vector2(m.LX + 4.0, m.WATER - 8.0), 0.15, t)
			_play(m, "ripple", Vector2(m.LX, m.WATER), 0.0, t)
