extends SceneTree
# 물고기 그림의 윤곽에서 몸통 두께를 계산해 game/addons/reservoir/fish_volume.gd를 만든다. 물고기 그림이 바뀌거나 늘면 다시 돌린다.
# 게임 전체 프로젝트에서: godot --headless --path <프로젝트> --script gen_fish_volume.gd -- 출력경로
const NX := 22
const NY := 14
const W := 64
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var m = load("res://main.gd").new();m.development_preview = true;m.SET.sfx = 0;m.SET.music = 0;root.add_child(m);await process_frame;m.set_process(false)
	var body = load("res://addons/reservoir/fish_body.gd");var raw := PackedByteArray()
	for sp in m.fish_tex.size(): raw.append_array(volume(m.fish_tex[sp].get_image().get_region(Rect2i(m.fish_used[sp])), body.faces_left(sp)))
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string("extends RefCounted\n## 물고기 몸통 두께표(tools/gen_fish_volume.gd가 만든다. 손으로 고치지 않는다). 종마다 가로 %d × 세로 %d점, 몸길이의 1/800 단위.\nconst NX := %d\nconst NY := %d\nconst SPECIES := %d\nconst DATA := \"%s\"\n" % [NX + 1, NY + 1, NX, NY, m.fish_tex.size(), Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE))])
	f.close();m.audio_feedback.dispose();m.queue_free();await process_frame;quit()
func volume(im: Image, flip: bool) -> PackedByteArray:
	if im.is_compressed(): im.decompress()
	if flip: im.flip_x()
	var h := maxi(8, int(W * im.get_height() / float(im.get_width())));im.resize(W, h, Image.INTERPOLATE_BILINEAR)
	var d: Array = [];var peak := PackedFloat32Array();peak.resize(W + 2)   # d: 빈 곳까지의 거리, peak: 그 세로줄에서 가장 깊은 곳
	for y in h + 2:
		var row := PackedFloat32Array();row.resize(W + 2)
		if y > 0 and y <= h:
			for x in W: row[x + 1] = 99.0 if im.get_pixel(x, y - 1).a > 0.5 else 0.0
		d.append(row)
	for y in range(1, h + 1):
		for x in range(1, W + 1): d[y][x] = minf(d[y][x], minf(minf(d[y - 1][x], d[y][x - 1]) + 1.0, minf(d[y - 1][x - 1], d[y - 1][x + 1]) + 1.4))
	for y in range(h, 0, -1):
		for x in range(W, 0, -1):
			d[y][x] = minf(d[y][x], minf(minf(d[y + 1][x], d[y][x + 1]) + 1.0, minf(d[y + 1][x + 1], d[y + 1][x - 1]) + 1.4));peak[x] = maxf(peak[x], d[y][x])
	# 빈 곳이 섞인 칸의 네 귀는 두께 0: 양 옆면이 맞붙어 정면에서 틈이 안 생긴다
	var solid := func(i: int, j: int) -> bool:
		if i < 0 or j < 0 or i >= NY or j >= NX: return false
		for y in range(1 + i * h / NY, mini(h, 1 + (i + 1) * h / NY) + 1):
			for x in range(1 + j * W / NX, mini(W, 1 + (j + 1) * W / NX) + 1): if d[y][x] == 0.0: return false
		return true
	var out := PackedByteArray()
	for i in NY + 1:
		for j in NX + 1:
			if not (solid.call(i - 1, j - 1) and solid.call(i - 1, j) and solid.call(i, j - 1) and solid.call(i, j)): out.append(0);continue
			var x := clampi(1 + j * W / NX, 1, W);var y := clampi(1 + i * h / NY, 1, h);var deep := 0.0;var a := maxi(1, x - 2);var b := mini(W, x + 2)
			for q in range(a, b + 1): deep += peak[q] / (b - a + 1)
			var v: float = minf(d[y][x], deep);out.append(clampi(roundi(0.72 * sqrt(maxf(0.0, deep * deep - (deep - v) * (deep - v))) / W * 800.0), 0, 255))
	return out
