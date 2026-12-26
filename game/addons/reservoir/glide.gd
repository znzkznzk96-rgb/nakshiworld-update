extends RefCounted
# 손을 뗀 목록이 미끄러지다 멈춘다. 끄는 동안 feed, 뗄 때 release, 다시 누르면 stop, 그릴 때마다 step이 더 움직일 칸을 돌려준다.
var v := 0.0
var hand: Array = []      # [때, 움직인 칸]
func stop() -> void: v = 0.0;hand = []
func feed(d: float) -> void:
	var now := Time.get_ticks_msec();hand.append([now, d]);hand = hand.filter(func(q): return now - int(q[0]) <= 90)
func release() -> void:
	var now := Time.get_ticks_msec();var sum := 0.0;var from := now
	for q in hand:
		if now - int(q[0]) > 90: continue
		sum += float(q[1]);from = mini(from, int(q[0]))
	v = clampf(sum / maxf(0.03, (now - from) / 1000.0), -1500.0, 1500.0) if absf(sum) > 5.0 else 0.0;hand = []
func step(dt: float) -> float:
	if v == 0.0: return 0.0
	var d := v * dt;v *= exp(-dt * 4.2)
	if absf(v) < 9.0: v = 0.0
	return d
