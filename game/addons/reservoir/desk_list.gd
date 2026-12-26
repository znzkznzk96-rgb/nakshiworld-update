extends RefCounted
# 손가락으로 미는 목록 하나(2.41): 끌기, 손을 뗀 뒤 미끄러짐, 끝에서 살짝 늘어났다 돌아오기. 누름은 손을 뗄 때 tap으로 넘긴다.
# 안드로이드는 손가락 하나에 진짜 누름과 가짜 마우스를 함께 보낸다. 가짜(device -1)는 버린다.
const Glide = preload("res://addons/reservoir/glide.gd")
var area := Rect2()
var content := 0.0
var y := 0.0
var over := 0.0
var glide = Glide.new()
var down := false
var dragged := false
var origin := Vector2.ZERO
var last := Vector2.ZERO
var finger := -2          # -2 없음, -1 마우스
var shown := false        # 이 화면을 한 번 그린 뒤부터 누름을 받는다(여는 손가락이 속을 누르지 않게)
func reset() -> void: y = 0.0;over = 0.0;glide.stop();down = false;dragged = false;finger = -2
func maximum() -> float: return maxf(0.0, content - area.size.y)
func offset() -> float: return roundf(y + over)
## 그리기 전에 한 번: 자리와 속 높이를 알리고 남은 미끄러짐을 더한다
func lay(where: Rect2, tall: float, dt: float) -> void:
	area = where;content = tall;shown = true
	if not down:
		var d: float = glide.step(dt);y += d
		if y < 0.0 or y > maximum(): over += clampf((y if y < 0.0 else y - maximum()) * 0.4, -16.0, 16.0);glide.stop()
		over = lerpf(over, 0.0, minf(1.0, dt * 13.0));if absf(over) < 0.4: over = 0.0
	y = clampf(y, 0.0, maximum())
func pull(d: float) -> void:
	var to := y + d;y = clampf(to, 0.0, maximum())
	if maximum() > 0.0 or absf(over) > 0.0: over = clampf(over + (to - y) * 0.35, -26.0, 26.0) if to != y else over * 0.6
	glide.feed(d)
func wheel(d: float) -> void: y = clampf(y + d, 0.0, maximum())
## 눌린 채인 자리(칸을 눌린 모습으로 그릴 때)
func held() -> Vector2: return last if down and not dragged else Vector2(-999, -999)
func input(m, e: InputEvent, tap: Callable) -> void:
	if (e is InputEventMouseButton or e is InputEventMouseMotion) and e.device == InputEvent.DEVICE_ID_EMULATION: return
	if not shown: return
	var off := Vector2(m.ox, 0)
	if e is InputEventScreenTouch:
		if e.pressed and finger == -2: finger = e.index;_begin(e.position - off, tap)
		elif not e.pressed and finger == e.index: finger = -2;_end(e.position - off, tap, e.canceled)
	elif e is InputEventScreenDrag:
		if finger == e.index: _drag(e.position - off)
	elif e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if e.pressed and area.has_point(e.position - off): wheel(40.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -40.0)
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed and finger == -2: finger = -1;_begin(e.position - off, tap)
			elif not e.pressed and finger == -1: finger = -2;_end(e.position - off, tap, false)
	elif e is InputEventMouseMotion and finger == -1: _drag(e.position - off)
func _begin(p: Vector2, tap: Callable) -> void:
	origin = p;last = p;dragged = glide.v != 0.0 and area.has_point(p);glide.stop()      # 미끄러지는 목록을 잡아 세운 누름은 칸을 고르지 않는다
	if area.has_point(p): down = true
	else: down = false;tap.call(p)
func _drag(p: Vector2) -> void:
	if not down: return
	if p.distance_to(origin) > 6.0: dragged = true
	if dragged: pull(last.y - p.y)
	last = p
func _end(p: Vector2, tap: Callable, canceled: bool) -> void:
	if not down: return
	down = false;glide.release()
	if not dragged and not canceled: tap.call(p)
## 오른쪽 밀림 막대. 움직이는 동안 또렷하다
func bar(m, ink := Color("7a5236")) -> void:
	if maximum() <= 0.0: return
	var track := Rect2(area.end.x + 1, area.position.y + 2, 3, area.size.y - 4);var tall := maxf(18.0, track.size.y * area.size.y / content);var live := 1.0 if down or glide.v != 0.0 else 0.62
	m._ui_rect(track, Color(ink, 0.22));m._ui_rect(Rect2(track.position + Vector2(0, roundf((track.size.y - tall) * y / maximum())), Vector2(3, tall)), Color(ink, live))
