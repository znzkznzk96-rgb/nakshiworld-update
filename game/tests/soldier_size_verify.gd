extends SceneTree
# 전투 무대에 선 병사: 발이 같은 바닥에 닿고, 성급이 오를수록 커지고, 움직여도 크기가 그대로이며, 그림이 무대를 벗어나지 않는다
var failures: Array = []
func check(ok: bool, what: String) -> void: if not ok: failures.append(what)
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var m = load("res://main.gd").new();m.development_preview = true;m.SET.sfx = 0;m.SET.music = 0;root.add_child(m);await process_frame;m.set_process(false)
	var v = m.expedition;var d = v.data;var s = v.stage
	for id in 15:
		var sizes: Array = []
		for look in range(1, 7):
			var g: Dictionary = s._form(id, look);var t: Texture2D = v.textures[g.t];var name := "%s %d" % [d.catalog.soldiers[id].name, look]
			var idle: Rect2 = v.base_idle_bounds[d.catalog.soldiers[id].id]
			if look >= 2: var a: Array = v.tier_art(look)[d.catalog.soldiers[id].id].idle_bounds;idle = Rect2(a[0], a[1], a[2] - a[0], a[3] - a[1])
			sizes.append(maxf(idle.size.x, idle.size.y) * g.u)
			check(g.foot == Vector2(idle.get_center().x, idle.end.y), name + ": 발 자리")
			check(idle.size.y * g.u <= 72.0 and idle.size.x * g.u <= 72.0, name + ": 너무 크다")
			for f in g.n: check(Rect2(Vector2.ZERO, t.get_size()).encloses(Rect2(g.motion.position + Vector2(f * g.w, 0), g.motion.size)), name + ": 그림 밖을 읽는다 %d" % f)
		check(sizes[2] > sizes[0] * 1.2 and sizes[5] > sizes[2], "%d번 병사: 자라도 커지지 않는다 %s" % [id, sizes])
	# 준비 → 타격 → 돌아옴 동안 장면이 뒤로 가지 않는다
	for n in [7, 8, 9, 15]:
		var last := -1
		for i in 66: var f: int = s._frame(n, -0.3 + i * 0.0122, 0.3);check(f >= last and f < n, "장면 순서 %d/%d" % [f, n]);last = f
		check(last == n - 1, "마지막 장면까지 간다 %d" % n)
	print("SOLDIER_SIZE_VERIFY failures=", failures);m.audio_feedback.dispose();m.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
