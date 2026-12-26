extends RefCounted
# 장비 탭: 낚시 장비 도면. 장착·탈착·강화 계산은 equipment.gd 와 기존 로직을 그대로 쓴다.
const FishingDifficulty = preload("res://addons/reservoir/fishing_difficulty.gd")
const Art := preload("res://addons/reservoir/shop_restyle.gd")
const Stage := preload("res://addons/reservoir/desk_stage.gd")
const SLOT_SIZE := 52.0
const SLOTS: = ["float", "hook", "line", "reel", "rod", "bag"]
const LABELS: = {"float": "찌", "hook": "바늘", "line": "낚싯줄", "reel": "릴", "rod": "낚싯대", "bag": "보관 장비"}
var slot := ""
var pick := ""
var slot_rects: Array = []
var back_rect := Rect2()
var detach_rect := Rect2()
var swap_rect := Rect2()
var cand_rects: Array = []
var last_draw := -100.0
var worn_t := -10.0      # 장비를 갈아 끼운 때
var big_cache := {}

func reset() -> void:
	slot = "";pick = ""
## 갈아 끼웠다: 철컥 소리와 번쩍임
func worn(m, at: Vector2) -> void:
	worn_t = m.ui_clock;m.desk.react(m, "buy");m.desk.blast(m, at, "star", 0.9);m.audio_feedback.sound(m, "ui_gear", -7.0)

# --- 데이터 ---------------------------------------------------------------
func equipped(m, eq, id: String) -> Dictionary:
	if id == "rod": return eq.item(m, "rod:%d" % m.rod_lv) if eq.rod_equipped else {}
	if id == "bag": return eq.item(m, "bag:%d" % m.bag_lv) if m.bag_lv > 0 else {}
	for key in eq.active_parts:
		if m.region_shop.slot_key(key) == id: return eq.item(m, "part:" + key)
	return {}

func candidates(m, eq, id: String) -> Array:
	var out: Array = []
	for d in eq.entries(m, false):
		var kind: String = String(d.key).get_slice(":", 0)
		if id == "rod" and kind == "rod": out.append(d)
		elif id == "bag" and kind == "bag": out.append(d)
		elif kind == "part" and m.region_shop.slot_key(String(d.key).get_slice(":", 1)) == id: out.append(d)
	return out

func rod_n(d: Dictionary) -> int: return int(String(d.key).get_slice(":", 1))
func rod_force(m, n: int) -> float: return FishingDifficulty.rod_power(n) * (1.0 + 0.06 * int(m.rod_enh[n]))
func bag_cap(m, d: Dictionary) -> float: return float(m.BAG_CAP[rod_n(d)])
func part_effect(d: Dictionary) -> String: return String(d.desc).get_slice(" · ", 1)
func part_region(d: Dictionary) -> int: return int(String(d.desc).get_slice(" · ", 0).replace("지역 ", ""))

func effect_text(m, d: Dictionary) -> String:
	if d.is_empty(): return "비어 있어요"
	match String(d.key).get_slice(":", 0):
		"rod": return "강화 +%d (최대 +%d)\n힘 ×%.1f" % [int(m.rod_enh[rod_n(d)]), int(m.ROD_MAX[rod_n(d)]), rod_force(m, rod_n(d))]
		"bag": return "보관 용량 %s" % m._wtxt(bag_cap(m, d))
		_: return String(d.desc)

# 변경 전후 비교 줄: {label, before, after, sign}
func compare_rows(m, before: Dictionary, after: Dictionary) -> Array:
	var rows: Array = []
	var kind: String = String(after.key).get_slice(":", 0)
	if kind == "rod":
		var a: int = rod_n(before) if not before.is_empty() else -1
		var b: int = rod_n(after)
		var ea: int = int(m.rod_enh[a]) if a >= 0 else 0
		var eb: int = int(m.rod_enh[b])
		rows.append({"label": "강화", "before": "+%d" % ea if a >= 0 else "-", "after": "+%d" % eb, "sign": signi(eb - ea)})
		var fa: float = rod_force(m, a) if a >= 0 else 0.0
		var fb: float = rod_force(m, b)
		rows.append({"label": "힘", "before": "×%.1f" % fa if a >= 0 else "-", "after": "×%.1f" % fb, "sign": signi(roundi((fb - fa) * 10))})
	elif kind == "bag":
		var ca: float = bag_cap(m, before) if not before.is_empty() else float(m.BAG_CAP[0])
		var cb: float = bag_cap(m, after)
		rows.append({"label": "용량", "before": m._wtxt(ca), "after": m._wtxt(cb), "sign": signi(roundi((cb - ca) * 10))})
	else:
		rows.append({"label": "지역", "before": "%d" % part_region(before) if not before.is_empty() else "-", "after": "%d" % part_region(after), "sign": 0})
		rows.append({"label": "효과", "before": part_effect(before) if not before.is_empty() else "없음", "after": part_effect(after), "sign": 0})
	return rows

# --- 그리기 ---------------------------------------------------------------
func icon_box(m, tex: Texture2D, center: Vector2, tint: Color = Color.WHITE, fixed: float = 0.0) -> void:
	if tex == null: return
	var w: float = tex.get_width()
	var s: float = fixed / w if fixed > 0 else (float(maxi(1, floori(48.0 / w))) if w <= 32 else 32.0 / w)
	var size := Vector2(w, tex.get_height()) * s
	m._ui_texture_rect(tex, Rect2((center - size / 2).round(), size), false, tint)

# 도트를 정수 배율로만 키워 깨지지 않게 한다(회전은 이 한 장을 그대로 돌린다).
func big_rod(tex: Texture2D, limit: Vector2, shadow: bool = false) -> Texture2D:
	var key: String = "%d:%d:%d:%s" % [tex.get_rid().get_id(), int(limit.x), int(limit.y), shadow]
	if big_cache.has(key): return big_cache[key]
	var img: Image = tex.get_image()
	img.convert(Image.FORMAT_RGBA8)
	img = img.get_region(img.get_used_rect())   # 투명 여백은 빼고 실제 그려진 부분만 기준으로
	var k: int = maxi(2, floori(minf(limit.x / img.get_width(), limit.y / img.get_height()) * 2.0))      # 화면 한 칸이 도트 둘이라 반 칸 배율까지는 깨지지 않는다
	img.resize(img.get_width() * k, img.get_height() * k, Image.INTERPOLATE_NEAREST)
	if shadow:
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0.1: img.set_pixel(x, y, Color(0.16, 0.12, 0.08, 0.28))
	var out: Texture2D = ImageTexture.create_from_image(img)
	big_cache[key] = out
	return out

func slot_icon(m, id: String) -> Texture2D:
	if id == "rod": return m.V.rods[0]
	if id == "bag": return m.V.tool_icons.get("bag3")
	return m.V.tool_icons.get(id)

## 놋쇠 테를 두른 장비 칸. 끼운 것은 밝고 가끔 반짝이며, 빈 칸은 그림자와 + 가 숨 쉰다
func gear_slot(m, eq, id: String, r: Rect2) -> void:
	var d: Dictionary = equipped(m, eq, id);var t: float = m.ui_clock
	var on: bool = not d.is_empty()
	if m.inventory.pointer and not m.inventory.dragged and r.has_point(m.inventory.last): r.position.y += 1.0
	m._ui_rect(Rect2(r.position + Vector2(1, 3), r.size), Color(0, 0, 0, 0.28));m._ui_rect(r, Color("4a2c12"));m._ui_rect(r.grow(-1), Color("e0b050") if on else Color("6f7f70"));m._ui_rect(r.grow(-3), Color("fff1cf") if on else Color("1f4a48"))
	if on: m._ui_rect(Rect2(r.position + Vector2(3, 3), Vector2(r.size.x - 6, 14)), Color(1, 1, 1, 0.35))
	for c in [Vector2(1, 1), Vector2(r.size.x - 3, 1), Vector2(1, r.size.y - 3), r.size - Vector2(3, 3)]: m._ui_rect(Rect2(r.position + c, Vector2(2, 2)), Color("fff0b0") if on else Color("9fb0a0"))
	var fixed: float = 32.0 if id != "bag" else 0.0   # 찌·바늘·줄·릴은 같은 크기
	if on:
		m._ui_rect(Rect2(r.position + Vector2(13, r.size.y - 11), Vector2(r.size.x - 26, 2)), Color(0.25, 0.14, 0.06, 0.22));icon_box(m, d.icon, r.get_center() + Vector2(0, roundf(sin(t * 2.0 + id.length()) * 1.4)), Color.WHITE, fixed);Stage.glint(m, r, fposmod(t * 0.5 - id.length() * 0.21, 2.2) / 0.3, Color(1, 1, 1, 0.45))
	else:
		icon_box(m, slot_icon(m, id), r.get_center(), Color(0.55, 0.78, 0.78, 0.55), fixed);var a := 0.55 + 0.4 * sin(t * 3.0 + id.length());var q := Rect2(r.end - Vector2(15, 15), Vector2(10, 10));m._ui_rect(Rect2(q.position + Vector2(4, 0), Vector2(2, 10)), Color(1.0, 0.86, 0.45, a));m._ui_rect(Rect2(q.position + Vector2(0, 4), Vector2(10, 2)), Color(1.0, 0.86, 0.45, a))
	slot_rects.append({"rect": r, "id": id})

## 작업대: 눈금 천과 놋쇠 귀, 위에서 내려오는 등불빛
func bench(m, r: Rect2) -> void:
	m._ui_rect(r, Color("3a2212"));m._ui_rect(r.grow(-1), Color("9a6a34"));m._ui_rect(r.grow(-3), Color("2a1a0e"));var q := r.grow(-4)
	for i in 6: m._ui_rect(Rect2(q.position.x, q.position.y + roundf(q.size.y * i / 6.0), q.size.x, ceilf(q.size.y / 6.0)), Color("2c6660").lerp(Color("173c40"), i / 5.0))
	var x := q.position.x + 9.0
	while x < q.end.x: m._ui_rect(Rect2(x, q.position.y, 1, q.size.y), Color(0.7, 1.0, 0.92, 0.07));x += 12.0
	var y := q.position.y + 8.0
	while y < q.end.y: m._ui_rect(Rect2(q.position.x, y, q.size.x, 1), Color(0.7, 1.0, 0.92, 0.07));y += 12.0
	m._ui_texture_rect(m.desk.sheet("glow"), Rect2(q.get_center() - Vector2(96, 104), Vector2(192, 176)), false, Color(1.0, 0.85, 0.5, 0.30 + 0.03 * sin(m.ui_clock * 5.0)))
	for c in 4:
		var at := Vector2(r.position.x + 1 if c % 2 == 0 else r.end.x - 11, r.position.y + 1 if c < 2 else r.end.y - 11);m._ui_rect(Rect2(at, Vector2(10, 10)), Color("6a4412"));m._ui_rect(Rect2(at + Vector2.ONE, Vector2(8, 8)), Color("d9a94a"));m._ui_rect(Rect2(at + Vector2(3, 3), Vector2(4, 4)), Color("8a5a1c"));m._ui_rect(Rect2(at + Vector2(3, 3), Vector2(2, 2)), Color("ffe9a0"))
## 칸과 낚싯대를 잇는 놋쇠 고리. 끼워져 있으면 빛이 낚싯대로 흘러든다
func link(m, a: Vector2, b: Vector2, on: bool, phase: float) -> void:
	var x0 := minf(a.x, b.x);var w := absf(b.x - a.x);var r := Rect2(x0 - 1, a.y - 3, w + 2, 6);m._ui_rect(r, Color("3a2212"));m._ui_rect(r.grow_individual(0, -1, 0, -1), Color("e0b050") if on else Color("5a6a60"));m._ui_rect(Rect2(r.position + Vector2(0, 1), Vector2(r.size.x, 1)), Color("fff0b0") if on else Color("8a9a8c"))
	if on: var u := fposmod(m.ui_clock * 0.9 + phase, 1.0);m._ui_rect(Rect2(Vector2(lerpf(a.x, b.x, u) - 1, a.y - 2).round(), Vector2(3, 4)), Color(1, 1, 0.9, sin(u * PI)))

func draw(m, eq, r: Rect2) -> void:
	if m.ui_clock - last_draw > 0.4: reset()
	last_draw = m.ui_clock
	slot_rects = [];cand_rects = [];back_rect = Rect2();detach_rect = Rect2();swap_rect = Rect2()
	eq.inventory_viewport = Rect2();eq.slots_content = 0.0
	if slot != "": detail(m, eq, r);return
	var t: float = m.ui_clock;var room: float = r.size.y - 82.0 - 11.0;var a := Rect2(r.position + Vector2(12, 83), Vector2(230, clampf(room - 118.0, 196.0, 236.0)))
	bench(m, a);var side: float = SLOT_SIZE;var cx: float = a.get_center().x;var step: float = floorf((a.size.y - 48.0 - 2.0 * (side + 14.0)) / 3.0)
	var top_y: float = a.position.y + 4 + step;var low_y: float = top_y + side + 14 + step
	var case := Rect2(cx - 46, a.position.y + 8, 92, a.size.y - 92)
	var cells := {"float": Vector2(a.position.x + 9, top_y), "hook": Vector2(a.position.x + 9, low_y), "line": Vector2(a.end.x - 9 - side, top_y), "reel": Vector2(a.end.x - 9 - side, low_y)}
	for id in cells: var on: bool = not equipped(m, eq, id).is_empty();var left: bool = id in ["float", "hook"];link(m, cells[id] + Vector2(side if left else 0.0, side * 0.5), Vector2(case.position.x if left else case.end.x, cells[id].y + side * 0.5), on, id.length() * 0.17)
	for id in cells:
		var cell := Rect2(cells[id], Vector2(side, side))
		gear_slot(m, eq, id, cell)
		m._text(LABELS[id], cell.position + Vector2(side / 2, side + 11), 10, Color("d8f0e6"), true, 56)
	# 낚싯대 전시 칸: 한 장 그림을 크게 걸고 천천히 흔든다
	var rod: Dictionary = equipped(m, eq, "rod")
	m._ui_rect(Rect2(case.position + Vector2(1, 3), case.size), Color(0, 0, 0, 0.3));m._ui_rect(case, Color("4a2c12"));m._ui_rect(case.grow(-1), Color("e0b050"));m._ui_rect(case.grow(-3), Color("6a4412"));var inner: Rect2 = case.grow(-4)
	for i in 6: m._ui_rect(Rect2(inner.position.x, inner.position.y + roundf(inner.size.y * i / 6.0), inner.size.x, ceilf(inner.size.y / 6.0)), Color("fff6dc").lerp(Color("e8cf9a"), i / 5.0))
	m._ui_texture_rect(m.desk.sheet("glow"), Rect2(inner.get_center() - Vector2(42, 42), Vector2(84, 84)), false, Color(1.0, 0.92, 0.6, 0.85))
	var tex: Texture2D = big_rod(rod.icon if not rod.is_empty() else m.V.rods[0], inner.size - Vector2(4, 4))
	var shadow: Texture2D = big_rod(rod.icon if not rod.is_empty() else m.V.rods[0], inner.size - Vector2(4, 4), true)
	var pos: Vector2 = inner.get_center().round()
	if rod.is_empty(): m._ui_texture_rect(tex, Rect2(pos - tex.get_size() / 4.0, tex.get_size() / 2.0), false, Color(0.45, 0.5, 0.45, 0.45))
	else:
		var age: float = t - worn_t;var sway: float = sin(t * 1.3) * 0.05 + (0.3 * exp(-age * 5.0) * sin(age * 26.0) if age < 1.2 else 0.0)
		m.ui_commands.append(["spin", shadow, pos + Vector2(2, 3), sway, shadow.get_size() / 2.0, Color.WHITE])
		m.ui_commands.append(["spin", tex, pos, sway, tex.get_size() / 2.0, Color.WHITE])
		var lv: int = int(m.rod_enh[rod_n(rod)])
		for i in mini(10, 2 + lv): var k := fposmod(t * (0.24 + 0.03 * (i % 3)) + i * 0.31, 1.0);m._ui_rect(Rect2(Vector2(inner.position.x + 6 + fposmod(i * 29.0, inner.size.x - 12) + sin(t * 2.0 + i) * 2.0, inner.end.y - 5 - k * (inner.size.y - 10)).round(), Vector2.ONE * (1.0 + i % 2)), Color("f0a020", 0.85 * sin(k * PI)))
		Stage.glint(m, case, fposmod(t * 0.4, 1.4) / 0.22, Color(1, 1, 1, 0.45))
	slot_rects.append({"rect": case, "id": "rod"})
	var name_y := case.end.y + 14.0;m._text(rod.name if not rod.is_empty() else "낚싯대 없음", Vector2(cx, name_y), 11, Color("fff6dc"), true, 120, true)
	if not rod.is_empty():
		var chip := Rect2(cx - 19, name_y + 4, 38, 16);m._ui_rect(chip, Color("4a2c12"));m._ui_rect(chip.grow(-1), Color("f0b840"));m._ui_rect(Rect2(chip.position + Vector2(1, 1), Vector2(36, 5)), Color("ffe39a"))
		m._text("+%d" % int(m.rod_enh[rod_n(rod)]), chip.get_center() + Vector2(0, 4), 11, Color("3a2410"), true, 36)
	# 보관 장비: 아래 가로 칸
	var bag: Dictionary = equipped(m, eq, "bag");var has := not bag.is_empty()
	var bs := Rect2(a.position.x + 9, a.end.y - 45, 212, 37);m._ui_rect(Rect2(bs.position + Vector2(1, 3), bs.size), Color(0, 0, 0, 0.28));m._ui_rect(bs, Color("4a2c12"));m._ui_rect(bs.grow(-1), Color("e0b050") if has else Color("6f7f70"));m._ui_rect(bs.grow(-3), Color("fff1cf") if has else Color("1f4a48"))
	var ic := Vector2(bs.position.x + 23, bs.get_center().y + roundf(sin(t * 2.0) * 1.0))
	if has: icon_box(m, bag.icon, ic, Color.WHITE, 32.0)
	else: icon_box(m, slot_icon(m, "bag"), ic, Color(0.55, 0.78, 0.78, 0.7), 32.0)
	m._text(bag.name if has else "맨손", Vector2(bs.position.x + 47, bs.position.y + 16), 11, Color("382619") if has else Color("d8f0e6"), false, 110)
	m._text("보관 용량 %s" % m._wtxt(bag_cap(m, bag) if has else float(m.BAG_CAP[0])), Vector2(bs.position.x + 47, bs.position.y + 30), 9, Color("7a6248") if has else Color("a9d8d0"), false, 130);m.desk.chevron(m, Vector2(bs.end.x - 13, bs.get_center().y), 1.0, Color("8a5a1c") if has else Color("a9d8d0"))
	slot_rects.append({"rect": bs, "id": "bag"})
	# 아래: 지금 장비의 힘
	var b := Rect2(r.position.x + 12, a.end.y + 5, 230, r.end.y - a.end.y - 16);Art.draw_art(m, "card", b)
	var line_col := Color("b89a68", 0.55);var top: float = b.position.y + 7;var pitch: float = minf(27.0, floorf((b.size.y - 28.0) / 3.0));var left: float = b.position.x + 12;var right: float = b.end.x - 12
	var rod_name: String = "%s +%d" % [rod.name, int(m.rod_enh[rod_n(rod)])] if not rod.is_empty() else "장착 안 함"
	var rows: Array = [
		{"icon": m.V.tool_icons.rod, "label": "낚싯대 힘", "sub": rod_name, "value": ("×%.1f" % rod_force(m, rod_n(rod))) if not rod.is_empty() else "-"},
		{"icon": bag.icon if has else slot_icon(m, "bag"), "label": "보관 용량", "sub": bag.name if has else "맨손", "value": m._wtxt(bag_cap(m, bag) if has else float(m.BAG_CAP[0]))},
		{"icon": m.V.tool_icons.hook, "label": "입질 해금", "sub": "주인 자격" if m.region_shop.has_active(m, "reel") else "", "value": ""},
	]
	for i in rows.size():
		var d: Dictionary = rows[i];var yc: float = top + pitch * i + pitch / 2.0
		m._ui_texture_rect(d.icon, Rect2(left, yc - 9, 18, 18));var lx: float = left + 25
		m._text(d.label, Vector2(lx, yc + 4), 10, Color("8a5a1c"), false, 60)
		if d.sub != "": m._text(d.sub, Vector2(lx + 58, yc + 4), 9, Color("8f7d62"), false, 84)
		if i < 2: m._text(d.value, Vector2(right - m._text_w(d.value, 13), yc + 5), 13, Color("382619"), false, 64)
		else:
			var x: float = right
			for s in [["★4", "line"], ["★3", "hook"], ["★2", "float"], ["★1", ""]]:
				var on: bool = s[1] == "" or m.region_shop.has_active(m, s[1])
				x -= m._text_w(s[0], 12)
				m._text(s[0], Vector2(x, yc + 5 - (roundf(maxf(0.0, sin(t * 2.6 - x * 0.03)) * 1.4) if on else 0.0)), 12, Color("d18a14") if on else Color("cdbf9e"), false, 24)
				x -= 4
		m._ui_rect(Rect2(left, top + pitch * (i + 1), right - left, 1), line_col)
	var empties: Array = []
	for id in ["float", "hook", "line", "reel"]:
		if equipped(m, eq, id).is_empty(): empties.append(LABELS[id])
	m._text(("빈 칸: " + ", ".join(empties)) if not empties.is_empty() else "모든 장비를 끼웠어요", Vector2(left, b.end.y - 9), 9, Color("a8641c") if empties.is_empty() else Color("8f7d62"), false, 206)

## 한 칸 자세히: 지금 것과 바꿀 것을 나란히 견준다
func detail(m, eq, r: Rect2) -> void:
	var cur: Dictionary = equipped(m, eq, slot);var t: float = m.ui_clock;back_rect = m.desk.back_rect
	m._text(LABELS[slot] + " 칸", Vector2(r.position.x + 13, r.position.y + 96), 12, Color("382619"), false, 120)
	var card := Rect2(r.position + Vector2(12, 102), Vector2(230, 74));Art.draw_art(m, "card", card)
	var ib := Rect2(card.position + Vector2(10, 10), Vector2(54, 54));m._ui_rect(ib, Color("4a2c12"));m._ui_rect(ib.grow(-1), Color("e0b050") if not cur.is_empty() else Color("6f7f70"));m._ui_rect(ib.grow(-3), Color("fff1cf") if not cur.is_empty() else Color("1f4a48"))
	if cur.is_empty(): icon_box(m, slot_icon(m, slot), ib.get_center(), Color(0.55, 0.78, 0.78, 0.55))
	else: m._ui_texture_rect(m.desk.sheet("glow"), Rect2(ib.position + Vector2(3, 3), Vector2(48, 48)), false, Color(1.0, 0.85, 0.45, 0.6));icon_box(m, cur.icon, ib.get_center() + Vector2(0, roundf(sin(t * 2.0) * 1.5)), Color.WHITE, 40.0 if slot != "bag" and slot != "rod" else 0.0)
	var tw: float = 96.0 if not cur.is_empty() else 150.0
	m._text(cur.name if not cur.is_empty() else "끼운 장비가 없어요", card.position + Vector2(73, 25), 12, Color("382619"), false, tw)
	m._text(m._ui_wrap(effect_text(m, cur), 9, 92 if not cur.is_empty() else 148, 3), card.position + Vector2(73, 42), 9, Color("7a6248"), false, 94 if not cur.is_empty() else 150)
	if not cur.is_empty():
		detach_rect = Rect2(card.end.x - 58, card.position.y + 10, 48, 28);Art.draw_art(m, "card", detach_rect);m._text("빼기", detach_rect.get_center() + Vector2(0, 4), 11, Color("6e5c49"), true, 44)
	var list: Array = candidates(m, eq, slot)
	var keys: Array = list.map(func(d): return d.key)
	if pick not in keys: pick = ""
	var many := "바꿀 수 있는 장비 %d개" % list.size();m._text(many, Vector2(r.position.x + 13, r.position.y + 192), 10, Color("7a6248"), false, 170)
	var tall: float = 94.0 if r.size.y > 430.0 else 47.0;var vp := Rect2(r.position + Vector2(12, 198), Vector2(230, tall))
	eq.inventory_viewport = vp;eq.inventory_count = list.size()
	eq.slots_content = maxf(0, ceilf(list.size() / 5.0) * 47.0 - 5.0)
	eq.inventory_scroll["equipment"] = clampf(float(eq.inventory_scroll["equipment"]), 0, eq.inventory_max_scroll())
	var scroll: float = roundf(float(eq.inventory_scroll["equipment"]))
	var fc: int = m.ui_commands.size();var ft: int = m.text_items.size()
	for i in 5 * (int(tall / 47.0) + ceili(list.size() / 5.0) + 1):
		var cell := Rect2(vp.position + Vector2((i % 5) * 47.0, (i / 5) * 47.0 - scroll), Vector2(42, 42))
		var visible: Rect2 = cell.intersection(vp)
		if not visible.has_area(): continue
		if i >= list.size(): eq.slots.pocket(m, cell, false);continue
		eq.slots.pocket(m, cell, true);m.ui_commands.append(["mark", cell]);var picked: bool = list[i].key == pick
		if picked: m._ui_texture_rect(m.desk.sheet("glow"), Rect2(cell.position + Vector2(1, 1), Vector2(40, 40)), false, Color(1.0, 0.8, 0.35, 0.8))
		icon_box(m, list[i].icon, cell.get_center() - Vector2(0, roundf(maxf(0.0, sin(t * 3.2)) * 2.0) if picked else 0.0), Color.WHITE, 32.0 if slot != "bag" and slot != "rod" else 0.0)
		if picked:
			var gold: Color = Color("e0a030").lerp(Color("fff0b0"), 0.5 + 0.5 * sin(t * 5.0))
			for e in [Rect2(cell.position, Vector2(42, 2)), Rect2(cell.position + Vector2(0, 40), Vector2(42, 2)), Rect2(cell.position, Vector2(2, 42)), Rect2(cell.position + Vector2(40, 0), Vector2(2, 42))]: m._ui_rect(e, gold)
		cand_rects.append({"rect": visible, "key": list[i].key})
	if list.is_empty(): var c := vp.get_center();m._ui_rect(Rect2(c - Vector2(92, 13), Vector2(184, 26)), Color("fffaea", 0.94));m._ui_rect(Rect2(c - Vector2(92, 13), Vector2(184, 26)), Color("b89a68"), false, 1.0);m._text("바꿀 수 있는 장비가 없어요", c + Vector2(0, 4), 10, Color("6e5c49"), true, 176)
	var cmds: Array = m.ui_commands.slice(fc);var txts: Array = m.text_items.slice(ft)
	m.ui_commands.resize(fc);m.text_items.resize(ft)
	m.ui_commands.append(["clip_group", vp, cmds, txts])
	var cmp := Rect2(r.position.x + 12, vp.end.y + 5, 230, r.end.y - vp.end.y - 16);Art.draw_art(m, "card", cmp)
	if pick == "":
		m._text("장비를 고르면 바뀌는 점을 견줘 봐요", cmp.get_center() + Vector2(0, 4), 10, Color("7a6248"), true, 214);return
	var after: Dictionary = eq.item(m, pick)
	for side in 2:
		var dd: Dictionary = cur if side == 0 else after;var o := Vector2(cmp.position.x + 10 if side == 0 else cmp.get_center().x + 14, cmp.position.y + 9)
		if not dd.is_empty(): m._ui_texture_rect(dd.icon, Rect2(o - Vector2(0, roundf(maxf(0.0, sin(t * 3.2)) * 2.0) if side == 1 else 0.0), Vector2(26, 26)))
		m._text(dd.name if not dd.is_empty() else "없음", o + Vector2(30, 17), 9, Color("382619"), false, 62)
	for i in 3: var k := fposmod(t * 1.6 - i * 0.22, 1.0);m.desk.chevron(m, Vector2(cmp.get_center().x - 9 + i * 7, cmp.position.y + 22), 1.0, Color("e0932a", 0.35 + 0.65 * sin(k * PI)))
	var y: float = cmp.position.y + 51
	for row in compare_rows(m, cur, after):
		m._ui_rect(Rect2(cmp.position.x + 10, y - 11, 210, 16), Color("b89a68", 0.18));m._text(row.label, Vector2(cmp.position.x + 14, y + 1), 9, Color("8a5a1c"), false, 30)
		var col: Color = Color("2f7d3a") if row.sign > 0 else (Color("b0382f") if row.sign < 0 else Color("513b29"))
		var mark: String = " ▲" if row.sign > 0 else (" ▼" if row.sign < 0 else "")
		m._text(row.before, Vector2(cmp.position.x + 46, y + 1), 9, Color("7a6248"), false, 66);m._text("→", Vector2(cmp.get_center().x + 3, y + 1), 9, Color("9a8a6a"), true, 12);m._text(row.after + mark, Vector2(cmp.get_center().x + 16, y + 1), 9, col, false, 92)
		y += 18
	var note := ""
	if String(pick).begins_with("bag:") and m.bag_weight() > float(m.BAG_CAP[int(String(pick).get_slice(":", 1))]): note = "물고기를 먼저 비워야 바꿀 수 있어요"
	elif String(pick).begins_with("part:") and not m.region_shop.is_unlocked(part_region(after)): note = "지역 %d 낚시터를 먼저 열어야 해요" % part_region(after)
	elif t - eq.notice_at < 3.5: note = eq.notice
	if note != "": m._text(note, Vector2(cmp.get_center().x, cmp.end.y - 45), 9, Color("a34a40"), true, 212)
	swap_rect = Rect2(cmp.position.x + 28, cmp.end.y - 40, 174, 31);Art.draw_art(m, "button", swap_rect);m._text("바꿔 끼우기" if not cur.is_empty() else "끼우기", swap_rect.get_center() + Vector2(0, 5), 13, Color("fff0d1"), true, 150);m.desk.gleams.append(swap_rect)

func press(m, eq, p: Vector2) -> bool:
	if slot == "":
		for s in slot_rects:
			if s.rect.has_point(p): slot = s.id;pick = "";eq.inventory_scroll["equipment"] = 0.0;m.audio_feedback.sound(m, "ui_page", -9.0);m.desk.tab_t = m.ui_clock;m.desk.tab_from = 1;return true
		return false
	if back_rect.has_point(p): reset();m.play("ui");m.desk.tab_t = m.ui_clock;m.desk.tab_from = -1;return true
	if detach_rect.has_point(p): eq.equip(m, String(equipped(m, eq, slot).key), false);pick = "";return true
	if swap_rect.has_point(p):
		if pick != "" and eq.equip(m, pick, true): pick = "";worn(m, m.inventory.rects.panel.position + Vector2(49, 139))
		return true
	for c in cand_rects:
		if c.rect.has_point(p): pick = c.key;m.play("ui");return true
	return false
