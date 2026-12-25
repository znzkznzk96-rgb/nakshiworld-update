extends SceneTree
# 컷 하나를 정한 시각마다 찍는다. 인자: 재생기 컷번호(0부터) 폴더 시각들(쉼표)
func _initialize():call_deferred("run")
func run():
	var A=OS.get_cmdline_user_args();DirAccess.make_dir_recursive_absolute(A[2]);var c0:=int(A[1]);var ts:=[]
	for q in A[3].split(","):ts.append(float(q))
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.content_scale_size=Vector2i(270,600);root.content_scale_stretch=Window.CONTENT_SCALE_STRETCH_FRACTIONAL;root.size=Vector2i(360,800)
	var s=load(A[0]).new();s.idx=c0-1;root.add_child(s);var i:=0
	while is_instance_valid(s) and s.idx==c0 and i<ts.size():
		await process_frame
		if not is_instance_valid(s) or not is_instance_valid(s.cut) or s.idx!=c0:break
		if float(s.cut.t)>=ts[i]:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().get_region(Rect2i(0,80,360,720)).save_png(A[2].path_join("c%d_%05.2f.png"%[c0+1,ts[i]]));i+=1
	print("끝 ",i);quit()
