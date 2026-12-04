extends RefCounted
## 마을 시간대 표. 게임 시각(0~24)을 넣으면 키프레임 사이를 부드럽게 섞어
## 하늘·색보정·별·불빛 값을 돌려준다. 뼈대는 새벽(5.9) · 아침(7.2~9.5) · 낮(12.5~15.5) · 노을(18) · 밤(20.4~4.8).
## 해와 달은 오른쪽에서 떠서 왼쪽으로 진다. 해는 5시에 떠서 19시에 지고, 달은 19시에 떠서 다음 날 5시에 진다.

static func _k(h: float, top: String, mid: String, hor: String, tint: Color, warm: float, star: float, lamp: float,
		cloud: Color, haze: Color, wash: Color, far: Color, near: Color, sea: String) -> Dictionary:
	return {"h": h, "top": Color(top), "mid": Color(mid), "hor": Color(hor), "tint": tint, "warm": warm, "star": star, "lamp": lamp,
		"cloud": cloud, "haze": haze, "wash": wash, "far": far, "near": near, "sea": Color(sea)}

static var _keys: Array = []

static func keys() -> Array:
	if _keys.is_empty():
		var night := {"top": "060b2c", "mid": "122056", "hor": "2a3b86"}
		var nt := Color(0.55, 0.63, 0.90)
		var nc := Color(0.5, 0.55, 0.85, 0.42)
		var nh := Color(0.3, 0.4, 0.75, 0.28)
		var nw := Color(0.3, 0.4, 0.8, 0.0)
		var nf := Color(0.7, 0.78, 1.0, 0.9)
		var nn := Color(0.6, 0.68, 1.0, 0.95)
		_keys = [
			_k(0.0, night.top, night.mid, night.hor, nt, 0.0, 1.0, 1.0, nc, nh, nw, nf, nn, "1f6f8f"),
			_k(4.8, "0a1236", "172766", "34478f", nt, 0.0, 1.0, 1.0, nc, nh, nw, nf, nn, "1f6f8f"),
			# 새벽: 노을보다 차갑고 옅다. 남보라 → 연한 보라분홍 → 복숭아빛 수평선
			_k(5.9, "34428a", "a8629e", "f59a78", Color(0.80, 0.78, 0.96), 0.3, 0.25, 0.8,
				Color(1.0, 0.72, 0.8, 0.7), Color(1.0, 0.7, 0.6, 0.30), Color(1.0, 0.58, 0.55, 0.36), Color(0.92, 0.88, 1.0, 0.9), Color(0.85, 0.8, 1.0, 0.95), "3a96b8"),
			# 아침: 맑고 밝은 하늘, 수평선은 크림빛
			_k(7.2, "3f8fdc", "6fb4e8", "f3cf94", Color(0.95, 0.92, 0.84), 0.4, 0.0, 0.1,
				Color(1.0, 0.92, 0.82, 0.85), Color(1.0, 0.84, 0.66, 0.2), Color(1.0, 0.85, 0.6, 0.10), Color(1.0, 1.0, 0.95, 0.9), Color(0.95, 0.98, 0.9, 0.95), "2f9cc0"),
			_k(9.5, "3b92e2", "73baee", "d2e8f2", Color(0.97, 0.96, 0.9), 0.2, 0.0, 0.0,
				Color(1.0, 0.97, 0.92, 0.88), Color(0.95, 0.94, 0.88, 0.2), Color(1.0, 0.9, 0.7, 0.04), Color(0.95, 1.0, 0.97, 0.9), Color(0.9, 0.99, 0.93, 0.95), "2c9fc8"),
			# 낮: 가장 깊은 파랑, 색보정은 거의 중립(살짝 차갑게)
			_k(12.5, "2c8be6", "63b8f4", "bfe6ff", Color(0.97, 1.0, 1.04), 0.0, 0.0, 0.0,
				Color(1.0, 1.0, 1.0, 0.92), Color(0.85, 0.95, 1.0, 0.26), Color(0.8, 0.95, 1.0, 0.0), Color(0.88, 1.0, 1.0, 0.9), Color(0.82, 0.98, 0.92, 0.95), "2aa6d0"),
			_k(15.5, "3893e6", "78c1f3", "d6efff", Color(1.0, 0.99, 0.94), 0.15, 0.0, 0.0,
				Color(1.0, 0.98, 0.94, 0.9), Color(0.95, 0.97, 1.0, 0.28), Color(1.0, 0.9, 0.75, 0.03), Color(0.95, 1.0, 1.0, 0.9), Color(0.9, 0.98, 0.95, 0.95), "2ba0c8"),
			_k(17.2, "4a6fbf", "e3a6a8", "ffcf90", Color(1.0, 0.93, 0.84), 0.75, 0.0, 0.25,
				Color(1.0, 0.85, 0.78, 0.75), Color(1.0, 0.8, 0.62, 0.36), Color(1.0, 0.6, 0.45, 0.40), Color(1.0, 0.97, 1.0, 0.9), Color(0.97, 0.9, 1.0, 0.95), "238fb0"),
			# 노을: 지금까지 쓰던 마을 기본 색
			_k(18.0, "2f3f86", "c9739a", "ffb870", Color(1.0, 0.93, 0.9), 1.0, 0.0, 0.55,
				Color(1.0, 0.76, 0.7, 0.62), Color(1.0, 0.76, 0.58, 0.38), Color(1.0, 0.52, 0.38, 0.56), Color(1.0, 1.0, 1.0, 0.9), Color(0.95, 0.86, 1.0, 0.95), "228fac"),
			_k(19.0, "141c56", "6b4a8e", "e4768a", Color(0.72, 0.66, 0.86), 0.4, 0.55, 1.0,
				Color(0.9, 0.6, 0.75, 0.55), Color(0.9, 0.5, 0.6, 0.34), Color(0.85, 0.38, 0.5, 0.38), Color(0.85, 0.8, 1.0, 0.9), Color(0.78, 0.72, 1.0, 0.95), "1c7a9c"),
			_k(20.4, night.top, night.mid, night.hor, nt, 0.0, 1.0, 1.0, nc, nh, nw, nf, nn, "1f6f8f"),
			_k(24.0, night.top, night.mid, night.hor, nt, 0.0, 1.0, 1.0, nc, nh, nw, nf, nn, "1f6f8f"),
		]
	return _keys

## 시각 h(0~24)에서의 값 묶음. 키프레임 사이는 smoothstep으로 이어 붙여 경계가 보이지 않는다.
static func at(h: float) -> Dictionary:
	var ks := keys()
	h = fposmod(h, 24.0)
	var i := 0
	while i < ks.size() - 2 and h >= float(ks[i + 1].h): i += 1
	var a: Dictionary = ks[i]
	var b: Dictionary = ks[i + 1]
	var k := smoothstep(0.0, 1.0, (h - float(a.h)) / (float(b.h) - float(a.h)))
	var r := {}
	for key in a:
		if key == "h": continue
		r[key] = lerpf(a[key], b[key], k) if a[key] is float else a[key].lerp(b[key], k)
	return r

## 해의 진행도: 0=뜨는 순간, 1=지는 순간. 밖이면 0 미만 또는 1 초과.
static func sun_p(h: float) -> float:
	h = fposmod(h, 24.0)
	return (h - 5.0) / 14.0

## 달의 진행도: 19시에 뜨고 다음 날 5시에 진다.
static func moon_p(h: float) -> float:
	return fposmod(h - 19.0, 24.0) / 10.0

## 하늘의 보이는 영역(top~shore) 안에서 천체의 자리. p는 0~1 진행도.
static func body_pos(p: float, vw: float, cam: float, shore: float, top: float, reach: float) -> Vector2:
	var rise: float = (shore - top) * reach
	return Vector2(roundf(lerpf(vw * 0.9, vw * 0.1, p) - cam * 0.03), roundf(shore + 6.0 - rise * sin(p * PI)))

## 천체가 하늘에 떠 있는 정도(수평선 근처에서 부드럽게 나타나고 사라진다)
static func vis(p: float) -> float:
	return smoothstep(-0.04, 0.03, p) * (1.0 - smoothstep(0.97, 1.04, p))
