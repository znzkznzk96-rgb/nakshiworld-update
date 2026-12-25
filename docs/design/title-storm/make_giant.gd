extends SceneTree
# 타이틀의 거대한 물고기 그림(art/title55/guardian.png)에 뼈대를 심어 art/title_sea/giant.res(그물)로 저장한다.
# 등뼈 LINE은 그림 위 좌표(왼쪽 위에서 12,7칸 잘라 낸 자리 기준). 점마다 가까운 뼈 넷을 섞어 따라가게 하고, 등뼈에서 먼 곳(수염·지느러미 끝)일수록 많이 나부낀다.
# 고도로 실행: godot --headless --path 게임 --script 이파일
const LINE := [Vector2(455,212),Vector2(590,243),Vector2(706,330),Vector2(742,450),Vector2(690,570),Vector2(570,648),Vector2(430,690),Vector2(300,745),Vector2(195,840),Vector2(150,960),Vector2(195,1068),Vector2(310,1135),Vector2(450,1180),Vector2(570,1245),Vector2(655,1330),Vector2(690,1430),Vector2(668,1530),Vector2(600,1600)]
const OFF := Vector2(12,7)
const SIZE := Vector2(928,1651)
const BONES := 17
const CELL := 16.0
func _initialize() -> void:
	var fine: PackedVector2Array = []
	for i in LINE.size()-1:
		var a: Vector2 = LINE[maxi(i-1,0)] if i>0 else LINE[0]*2-LINE[1]
		var d: Vector2 = LINE[i+2] if i+2<LINE.size() else LINE[-1]*2-LINE[-2]
		for k in 40: fine.append(LINE[i].cubic_interpolate(LINE[i+1],a,d,k/40.0))
	fine.append(LINE[-1])
	var lens: PackedFloat32Array = [0.0]
	for i in range(1,fine.size()): lens.append(lens[-1]+fine[i].distance_to(fine[i-1]))
	var bones: PackedVector2Array = []
	for b in BONES:
		var want: float = lens[-1]*b/(BONES-1.0); var i := 1
		while i<fine.size()-1 and lens[i]<want: i+=1
		bones.append(fine[i-1].lerp(fine[i],clampf((want-lens[i-1])/maxf(.001,lens[i]-lens[i-1]),0,1)))
	var tex: Image = load("res://art/title55/guardian.png").get_image()
	var full := Vector2(tex.get_size()); var nx := roundi(SIZE.x/CELL); var ny := roundi(SIZE.y/CELL)
	var step := Vector2(SIZE.x/nx,SIZE.y/ny)
	var use := {}; var cells := []
	for y in ny:
		for x in nx:
			var hit := false
			for q in 25:
				var p := OFF+Vector2(x+(q%5+.5)/5.0,y+(floorf(q/5.0)+.5)/5.0)*step
				if tex.get_pixelv(Vector2i(p).clamp(Vector2i.ZERO,tex.get_size()-Vector2i.ONE)).a>.02: hit=true;break
			if hit: cells.append(Vector2i(x,y))
	var V: PackedVector2Array = []; var U: PackedVector2Array = []; var C: PackedColorArray = []; var I: PackedInt32Array = []
	var S0: PackedFloat32Array = []; var S1: PackedFloat32Array = []
	for c in cells:
		var q := []
		for o in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,1)]:
			var g: Vector2i = c+o
			if not use.has(g):
				use[g]=V.size(); var p := Vector2(g)*step
				V.append(p);U.append((p+OFF)/full)
				var near := INF
				for f in fine: near=minf(near,p.distance_squared_to(f))
				var w := []
				for b in BONES: w.append([exp(-(p.distance_squared_to(bones[b])-near)/(2*85.0*85.0)),b])
				w.sort_custom(func(a,b): return a[0]>b[0])
				var sum: float = w[0][0]+w[1][0]+w[2][0]+w[3][0]
				for k in 4: S0.append(w[k][1])
				for k in 4: S1.append(w[k][0]/sum)
				# 나부낌: 몸통 반폭(머리 쪽 150, 꼬리 쪽 90)보다 먼 만큼
				var half := lerpf(165.0,85.0,p.y/SIZE.y); var far := sqrt(near)
				C.append(Color(clampf((far-half*.75)/190.0,0,1),clampf(far/600.0,0,1),0))
			q.append(use[g])
		I.append_array([q[0],q[1],q[2],q[0],q[2],q[3]])
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=V;arr[Mesh.ARRAY_TEX_UV]=U;arr[Mesh.ARRAY_COLOR]=C;arr[Mesh.ARRAY_INDEX]=I;arr[Mesh.ARRAY_CUSTOM0]=S0;arr[Mesh.ARRAY_CUSTOM1]=S1
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr,[],{},Mesh.ARRAY_FLAG_USE_2D_VERTICES|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	m.set_meta("bones",bones)
	DirAccess.make_dir_recursive_absolute("res://art/title_sea")
	print("점 ",V.size()," 세모 ",I.size()/3," 몸길이 ",lens[-1]," 저장 ",ResourceSaver.save(m,"res://art/title_sea/giant.res",ResourceSaver.FLAG_COMPRESS))
	print(bones)
	quit()
