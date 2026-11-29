extends Node2D
# 하늘 새는 노을 흐림 효과(z 3) 위에 그려 선명하게 보이게 한다.
var v
var s := {}

func _draw() -> void:
	if v == null or s.is_empty(): return
	v.birds.draw_sky(self, s.vw, s.top, s.shore, s.t, s.cam)
	v.pets.draw_fish(self, s.vw, s.water, s.t, s.ox, s.base)
