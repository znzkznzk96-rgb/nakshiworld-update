extends RefCounted
## 고른 뒤의 짧은 장면: 통에 퐁당, 어깨에 척, 물로 돌아가며 꼬리 인사. 게임은 이미 다음 낚시로 넘어가 있고, 이 장면은 손을 막지 않는다. t = 고른 뒤 흐른 시간(초)
const STAGE := preload("res://addons/reservoir/catch_show/stage.gd")
const M := preload("res://addons/reservoir/catch_show/measure.gd")
const LONG := {"keep": 1.0, "shoulder": 1.15, "release": 1.5}

static func draw(m, show, s: STAGE, past: Dictionary, t: float) -> void:
	var S: Dictionary = past.S;var sp := int(S.sp);var from: Vector2 = past.at;var big: float = past.k;var row := int(S.grade);var size: Vector2 = s.size_of(m, sp);var low: float = (m.get_viewport_rect().size.y - 68.0 - m.bot_pad) / s.DOT
	var w := {"head": 0.0, "rate": 18.0, "face": past.face, "turn": 9.0, "coil": 0.0, "snap": 300.0, "damp": 18.0, "neck": 0.0, "wave": 0.30, "beat": 3.4, "reach": 0.85, "flick": 0.7, "lag": 0.09}
	match past.kind:
		"keep":
			var up := M.pop(t / 0.20) * (1.0 - smoothstep(0.0, 1.0, (t - 0.80) / 0.18));var squash := sin(clampf((t - 0.46) / 0.22, 0.0, 1.0) * TAU) * 4.0;var foot := Vector2(180, low + 62.0 - 74.0 * up + squash);var mouth := foot - Vector2(0, 58)
			s.foot(s.BACK, "bucket", 0, foot)
			var u := clampf(t / 0.46, 0.0, 1.0)
			if u < 1.0:
				var at := from.lerp(mouth + Vector2(0, 22), u) - Vector2(0, sin(u * PI) * 74.0);w.head = (0.95 * u - 0.25) * (1.0 if float(past.face) > 0 else 1.0);w.coil = 0.9 * sin(t * 24.0);show.swim.step(show.dt, w)
				var k := maxf(1.0, roundf(lerpf(big, minf(big, maxf(1.0, roundf(190.0 / size.x))), minf(1.0, u * 1.25))));s.lay(s.FISH, s.mesh(m, sp, show.swim, at, k, t))
				for i in 8: var q := fmod(t * 2.2 + M.noise(i), 1.0);s.drop(s.WET, 3 - i % 3, at + Vector2((M.noise(i + 2.0) - 0.5) * 70.0, 6.0 + 60.0 * q * q), row, 1.0 - q)
			s.foot(s.FRONT, "bucket", 1, foot)
			if t > 0.44: for i in 20: var q := t - 0.44;var v := Vector2((M.noise(i) - 0.5) * 190.0, -120.0 - 130.0 * M.noise(i + 5.0));if q < 0.6: s.drop(s.WET, 4 - i % 4, mouth + v * q + Vector2(0, 430.0 * q * q), 0, 1.0 - q / 0.6)
			s.play(s.WET, "ripple", t - 0.46, 15.0, mouth + Vector2(0, 2), s.dye(0));s.play(s.TOP, "twinkle", t - 0.56, 13.0, mouth + Vector2(34, -10))
			if show.cue("plop", t - 0.45): show.snd(m, "plop", -3.0);m.buzz([18, 20, 26])
		"shoulder":
			var spot := Vector2((m.PX + 31.0) / s.DOT, (m.PY + m.oy + 15.0) / s.DOT);var u := clampf(t / 0.44, 0.0, 1.0);var k := maxf(1.0, roundf(lerpf(big, minf(big, maxf(1.0, roundf(330.0 / size.x))), u)));var hit := t - 0.44
			var at := from.lerp(spot, u) - Vector2(0, sin(u * PI) * 96.0) + Vector2(0, 5.0 * maxf(0.0, 1.0 - hit / 0.2) if hit > 0.0 else 0.0);w.coil = 1.0 * sin(t * 22.0) * (1.0 - u) - (1.0 + 0.7 * exp(-hit * 5.0) * cos(hit * 24.0) if hit > 0.0 else 0.0);w.wave = 0.1;w.face = -1.0;w.turn = 14.0;show.swim.step(show.dt, w)
			var one: Array = s.mesh(m, sp, show.swim, at, k, t, Color(1, 1, 1, 1.0 - clampf((t - 0.95) / 0.2, 0.0, 1.0)));s.lay(s.FISH, one)
			for side in 2: s.play(s.FRONT, "dust", hit, 19.0, spot + Vector2(side * 60 - 30, 40), Color.WHITE, side == 0)
			if hit > 0.0: for i in 10: var v := Vector2((M.noise(i) - 0.5) * 200.0, -80.0 - 90.0 * M.noise(i + 3.0));if hit < 0.5: s.drop(s.WET, 3 - i % 3, spot + v * hit + Vector2(0, 400.0 * hit * hit), row, 1.0 - hit * 2.0)
			if show.cue("plop", hit): show.snd(m, "thud", -2.0);m.buzz([45, 20, 25])
		"release":
			var line: float = (m.WATER + m.oy) / s.DOT;var spot := Vector2(214, line);var u := clampf(t / 0.40, 0.0, 1.0);var k := maxf(1.0, roundf(lerpf(big, minf(big, maxf(1.0, roundf(250.0 / size.x))), u)));var wet := t - 0.40
			if wet < 0.0: w.head = 1.0 * u - 0.3;w.coil = 0.9 * sin(t * 22.0);show.swim.step(show.dt, w);s.lay(s.FISH, s.mesh(m, sp, show.swim, from.lerp(spot, u) - Vector2(0, sin(u * PI) * 70.0), k, t))
			else:      # 물속에서 한 번 돌아보고 꼬리를 흔든 뒤 멀어진다
				var away := smoothstep(0.0, 1.0, (wet - 0.52) / 0.55);w.face = -1.0 if wet < 0.40 else 1.0;w.coil = 0.7 * sin(wet * 19.0) if wet > 0.12 and wet < 0.46 else 0.0;w.wave = 0.22 + 0.3 * away;w.beat = 2.0 + 3.6 * away;show.swim.step(show.dt, w)
				var one: Array = s.mesh(m, sp, show.swim, spot + Vector2(10.0 + 170.0 * away * away, 34.0 + 30.0 * minf(1.0, wet * 3.0) + 60.0 * away), k, t, Color(0.62, 0.82, 1.0, 0.92 * (1.0 - away)));s.lay(s.BACK, one)
				for i in 9: var q := wet - 0.05 * i;if q > 0.0 and q < 0.8: s.drop(s.WET, i % 4, spot + Vector2(sin(i * 2.4) * 34.0, 56.0 - 62.0 * q + 20.0 * M.noise(i)), 0, 0.8 * (1.0 - q / 0.8))
			s.play(s.WET, "land", wet, 24.0, spot + Vector2(0, 9), s.dye(0), false, 1.0, true)
			for i in 3: s.play(s.WET, "ripple", wet - 0.10 - i * 0.16, 11.0, spot + Vector2(i * 9 - 9, 5), s.dye(0), i == 1)
			if show.cue("plop", wet): show.snd(m, "back", -3.0);m.buzz([20])
