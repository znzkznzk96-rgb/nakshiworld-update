extends RefCounted
# 배에서 내려 걸어다니는 사람들. 모두 같은 그림체의 주민 여섯이고 옷·머리 색만 다르다(만드는 법 docs/design/village-folk의 folk.py와 walk.py)
const PEOPLE: = 6
const LOOKS: = 4
const HEIGHT: = 36
const PACE: = [33, 32, 28, 31, 23, 34]
const STEPS: = 8          # 걷는 장면 수. 그다음 한 장면은 서 있는 모습
const CELL: = Vector2(36, 44)      # 한 장면의 크기. 둘레 한 칸은 테두리 자리
const STRIDE: = 27.0      # 한 바퀴(두 걸음) 도는 동안 걷는 거리. 그림에서 딛은 발이 밀리는 만큼과 같아야 미끄러지지 않는다
var roster: = []
var textures: = []
var serial: = 0
var motion_rng := RandomNumberGenerator.new()
func setup() -> void :
	motion_rng.randomize()
	for i in PEOPLE * LOOKS: textures.append(load("res://art/village/folk/folk_%d_%d.png" % [i / LOOKS, i % LOOKS]))
func create(m, index: int = 0) -> Dictionary:
	if roster.is_empty():      # 여섯 사람이 고루 나오고, 스물네 벌을 다 돌 때까지 겹치지 않는다
		var looks: Array = range(LOOKS);looks.shuffle()
		for k in looks:
			var people: Array = range(PEOPLE);people.shuffle()
			for p in people: roster.append(p * LOOKS + (k + p) % LOOKS)
	var who: int = roster.pop_back();var person: int = who / LOOKS
	var sprite: = Sprite2D.new()
	sprite.texture = textures[who];sprite.region_enabled = true;sprite.region_rect = Rect2(Vector2(CELL.x * STEPS, 0), CELL)
	sprite.centered = false;sprite.offset = Vector2(-18, -42);sprite.z_index = 1
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	m.add_child(sprite);sprite.hide()
	serial += 1
	return {"id": serial, "who": who, "person": person, "sprite": sprite, "x": 100.0 - index * 8, "state": 0, "wait": index * 0.45, "speed": PACE[person] * randf_range(0.94, 1.06), "velocity": 0.0, "step": 0.0, "lane": randf_range(-2, 2), "height": float(HEIGHT), "pause_at": randf_range(420, 850), "paused": false, "reward_t": 0.0, "reward": 0}
func update(r: Dictionary, dt: float) -> void :
	var old: float = r.x
	if r.wait > 0: r.wait = maxf(0, r.wait - dt);r.velocity = 0
	elif r.state == 1: r.state = 2;r.velocity = 0
	elif r.state == 3:
		if not r.has("local_goal") or absf(float(r.local_goal) - r.x) < 2.0:
			r.local_goal = motion_rng.randf_range(float(r.local_min), float(r.local_max))
			r.target_lane = motion_rng.randf_range(-7.0, 3.0)
			r.local_dir = 1.0 if float(r.local_goal) > r.x else -1.0
			r.wait = motion_rng.randf_range(0.8, 2.4)
			r.velocity = 0.0
		if r.wait <= 0:
			var dir: float = float(r.local_dir)
			r.velocity = move_toward(float(r.velocity), float(r.speed) * dir, float(r.speed) * 4 * dt)
			r.x = move_toward(r.x, float(r.local_goal), absf(r.velocity) * dt)
	else:
		var signum: = 1.0 if r.state == 0 else -1.0
		r.velocity = move_toward(float(r.velocity), float(r.speed) * signum, float(r.speed) * 4 * dt)
		r.x += r.velocity * dt
		if r.state == 0 and not r.paused and r.x >= r.pause_at:
			r.paused = true
			if randf() < 0.3: r.wait = randf_range(0.8, 2.2);r.velocity = 0
		if r.state == 0 and r.x >= 1140: r.x = 1140.0;r.state = 1;r.wait = randf_range(7, 12);r.velocity = 0
	if r.x < 350.0:
		r.lane = move_toward(float(r.lane), 0.0, dt * 7.0)
	elif absf(r.x - old) > 0.001:
		if r.state != 3:
			r.lane_distance = float(r.get("lane_distance", 90.0)) + absf(r.x - old)
			if r.lane_distance > 75.0:
				r.target_lane = motion_rng.randf_range(-7.0, 3.0);r.lane_distance = 0.0
		r.lane = move_toward(float(r.lane), float(r.get("target_lane", 0.0)), dt * 1.8)
	r.reward_t = maxf(0.0, float(r.reward_t) - dt)
	r.step += absf(r.x - old) / STRIDE * STEPS
func sync(v, m, r: Dictionary, o: Vector2) -> void :
	var sprite: Sprite2D = r.sprite
	sprite.visible = m.scene == "village" and v._visible(r.x, 30) and not (r.get("from_ferry",false) and r.velocity==0 and r.wait>0 and r.x<=136.0+v.ground.BOARDING_OFFSET)
	if not sprite.visible: return
	var walking: bool = absf(r.velocity) > 0.1 and r.wait <= 0
	sprite.region_rect.position.x = CELL.x * (int(r.step) % STEPS if walking else STEPS)
	sprite.flip_h = not (float(r.velocity) > 0 if absf(r.velocity) > 0.1 else (float(r.local_dir) > 0 if r.state == 3 else r.state == 0))
	var target: Vector2 = o + Vector2(r.x, v.visitor_y(r) + r.lane)
	var anchor: = Vector2(135, v.map_y)
	sprite.position = (anchor + (target - anchor) * v.zoom).round()
	sprite.scale = Vector2.ONE * v.zoom
	sprite.z_index = 30 + roundi(v.visitor_y(r) + r.lane)
func hide_all(res: Array) -> void :
	for r in res:
		if r.has("sprite") and is_instance_valid(r.sprite): r.sprite.hide()
func remove(r: Dictionary) -> void :
	if is_instance_valid(r.sprite): r.sprite.queue_free()
