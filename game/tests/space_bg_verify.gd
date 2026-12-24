extends SceneTree
var failures: Array = []
func check(ok: bool, label: String) -> void:
	if not ok: failures.append(label)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	root.content_scale_size = Vector2i(270, 660);root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.size = Vector2i(540, 1320)
	var ui := CanvasLayer.new();ui.layer = 10;root.add_child(ui)
	var text := Node2D.new();text.set_script(load("res://text_layer.gd"));ui.add_child(text)
	var m = load("res://main.gd").new();m.text_layer = text;m.SET.sfx = 0;m.SET.music = 0;m.development_preview = true;root.add_child(m);await process_frame;m.set_process(false)
	m.active_region = 5;m._layout();m.environment.show_scene(true)
	var sp = m.environment.space
	check(sp.SOURCE == Vector2(802, 1961), "원본 크기")
	check(absf(float(m.WATER) - 660.0 * 0.51) <= 2.0, "물 경계가 화면의 51퍼센트 (다른 낚시터와 같은 높이) got %d" % m.WATER)
	check(m.SURF >= 245 and m.SURF <= 270, "낚시꾼 앉는 높이가 5번 낚시터와 같은 범위 got %d" % m.SURF)
	check(sp.root.visible and sp.land.texture != null, "6번 배경이 보임")
	check(sp.sky.stars.size() == 16, "별 16개")
	for s in sp.sky.stars:
		var p: Vector2 = s.p
		check(p.distance_to(sp.sky.PLANET_C) >= sp.sky.PLANET_R, "별이 행성 자리에 없음")
	check(sp.deep.beams.size() == 2 and sp.deep.dot == sp.land.scale.x, "빛줄기와 기포가 배경 도트 굵기를 따름")
	m.active_region = 4;m._layout();m.environment.show_scene(true)
	check(not sp.root.visible, "5번 낚시터에서는 6번 배경이 꺼짐")
	print("SPACE_BG_VERIFY failures=", failures)
	quit(0 if failures.is_empty() else 1)
