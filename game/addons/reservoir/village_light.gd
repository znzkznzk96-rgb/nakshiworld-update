extends Node2D
## 마을 빛 연출(덧칠 방식): 랜턴·창문의 이중 빛무리(코어 + 넓은 확산광)와 그 아래 물에 비치는 세로 빛줄기.
## 진짜 광원 없이 가산 혼합 그림만 쓴다. 좌표는 village.gd의 건물 그림 좌표와 같다(원점 = 길 기준선, x = 지도 x).
var v
var cam := 0.0
var glow: Texture2D
# 건물 그림 안의 불빛 위치 [x, y, 세기, 종류(0 창문, 1 랜턴, 2 화로)]. 그림에서 눈으로 골랐다.
const SPOTS := {
	"market": [[63, 45, .8, 0], [64, 103, .8, 0], [8, 96, 1.0, 1], [120, 96, 1.0, 1]],
	"tackle": [[62, 41, .8, 0], [61, 101, .8, 0], [32, 97, .8, 0], [9, 91, 1.0, 1], [115, 84, 1.0, 1]],
	"forge": [[69, 46, .8, 0], [65, 105, 1.4, 2], [32, 94, 1.0, 1], [92, 94, 1.0, 1]],
	"aquarium": [[39, 61, .8, 0], [173, 61, .8, 0], [69, 101, 1.0, 1], [147, 101, 1.0, 1]],
	"hall": [[30, 116, .8, 0], [109, 116, .8, 0], [9, 104, 1.0, 1], [130, 104, 1.0, 1]],
	"museum": [[76, 93, .8, 0], [38, 88, .9, 0], [9, 79, 1.0, 1], [118, 79, 1.0, 1]],
	"pet": [[41, 92, .8, 0], [96, 92, .8, 0], [20, 86, 1.0, 1]],
}

func _init() -> void:
	z_index = 3
	var mat := CanvasItemMaterial.new();mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	var g := Gradient.new();g.set_color(0, Color(1, 1, 1, 1));g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new();gt.gradient = g;gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(.5, .5);gt.fill_to = Vector2(1, .5);gt.width = 64;gt.height = 64
	glow = gt

func _draw() -> void:
	if v == null: return
	var t: float = v.town_time
	var arts := ["market", "tackle", "forge", "aquarium", "hall", "museum", "pet"]
	for i in 7:
		var b = v.BUILD[i + 1]
		var tx: Texture2D = v.tex[arts[i]]
		var cx: float = b[2].get_center().x
		if absf(cx - cam - 135.0) > b[2].size.x / 2 + 210.0: continue
		var origin := Vector2(cx - tx.get_width() / 2.0, 3.0 - tx.get_height())
		for sp in SPOTS[arts[i]]:
			var p: Vector2 = origin + Vector2(sp[0], sp[1])
			var flick: float = 0.88 + 0.12 * sin(t * (1.7 + sp[3] * 0.8) + p.x * 0.37)
			var s: float = sp[2] * flick
			# 코어: 작고 밝은 중심빛 / 확산광: 벽과 바닥에 번지는 넓은 은은한 빛
			var core: float = 7.0 + sp[3] * 2.0
			var fill: float = 24.0 + sp[3] * 8.0
			draw_texture_rect(glow, Rect2((p - Vector2(fill, fill)).round(), Vector2(fill, fill) * 2), false, Color(1.0, 0.62, 0.26, 0.20 * s))
			draw_texture_rect(glow, Rect2((p - Vector2(core, core)).round(), Vector2(core, core) * 2), false, Color(1.0, 0.86, 0.55, 0.38 * s))
			# 물에 비치는 세로 빛줄기(랜턴·화로·창문 아래 물가)
			if sp[3] != 2:
				for k in 7:
					var y: float = 40.0 + k * 9.0
					var sway: float = sin(t * 2.1 + k * 1.3 + p.x * 0.21) * (0.8 + k * 0.45)
					var w: float = 7.0 - k * 0.5 + sin(t * 1.4 + k) * 0.9
					draw_texture_rect(glow, Rect2(Vector2(roundf(p.x + sway - w), y), Vector2(w * 2, 12)), false, Color(1.0, 0.8, 0.5, 0.30 * s * (1.0 - k / 7.5)))
