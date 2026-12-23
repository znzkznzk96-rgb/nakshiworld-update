extends SceneTree
# 게임의 물고기 헤엄(fish_swim.gd)을 위젯용으로 뽑는다. 게임 전체 프로젝트에서 실행:
# godot --headless --path <프로젝트> --script export_swim.gd -- swim.json   그다음 python3 gen_res.py
func _initialize() -> void:
	var S=load("res://addons/reservoir/fish_swim.gd");var tracks: Array=[]
	for style in 8:
		for v in S.VARIANTS:
			var period: float=S.track(style,v).period;var n:=int(ceilf(period*40));var pts: Array=[]
			for i in n+1:
				var p: Vector3=S.pose(style,v,minf(period*i/n,period-0.0001))
				pts.append([snappedf(p.x,0.0001),snappedf(p.y,0.0001),snappedf(p.z,0.001)])
			tracks.append({"style":style,"variant":v,"period":period,"points":pts})
	var f:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	f.store_string(JSON.stringify({"species":S.BY_SPECIES,"lanes":S.LANES,"wag":S.WAG,"variants":S.VARIANTS,"tracks":tracks}));f.close();quit()
