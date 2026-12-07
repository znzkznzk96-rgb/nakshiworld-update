extends RefCounted
# 한 줄 이름 맞춤: 기본 크기 → 너비를 넘으면 최대 80%까지 축소 → 그래도 넘으면 말줄임표.
# 글자 너비는 실제 글꼴(font)로 잰다. base_sc는 글꼴 배율(없으면 1).
const MIN_RATIO := 0.8

static func fit(font: Font, px: int, base_sc: float, s: String, width: float) -> Dictionary:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * base_sc
	if w <= width: return {"text": s, "k": 1.0}
	var k := maxf(MIN_RATIO, width / w)
	if w * k <= width: return {"text": s, "k": k}
	var t := s
	while not t.is_empty() and font.get_string_size(t + "..", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * base_sc * MIN_RATIO > width:
		t = t.left(-1)
	return {"text": t + "..", "k": MIN_RATIO}

## 글자 층 항목(가운데 정렬, 줄바꿈 없음). pos.y는 글자 기준선.
static func item(font: Font, px: int, base_sc: float, s: String, cx: float, y: float, width: float, col: Color) -> Array:
	var r := fit(font, px, base_sc, s, width)
	var sc: float = base_sc * float(r.k)
	return [font, Vector2(roundf(cx - width / 2.0), roundf(y)), r.text, HORIZONTAL_ALIGNMENT_CENTER, (width + 1.0) / sc, px, col, sc]
