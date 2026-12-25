extends SceneTree
# 컷신을 처음부터 끝까지 재생한다(--write-movie로 그림과 소리를 함께 남긴다). 인자: [첫 컷] [끝 컷] (0부터)
func _initialize():call_deferred("run")
func run():
	var A=OS.get_cmdline_user_args();var c0:=int(A[0]) if A.size()>0 else 0;var c1:=int(A[1]) if A.size()>1 else 4
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.content_scale_size=Vector2i(270,600);root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	var s=load("res://addons/reservoir/intro_cutscene.gd").new();s.idx=c0-1;root.add_child(s);var n:=0;var last:=c0-1
	while is_instance_valid(s) and s.idx<=c1:
		if s.idx!=last:last=s.idx;print("컷 ",last+1," 시작 ",n)
		await process_frame;n+=1
	print("끝 ",n);quit()
