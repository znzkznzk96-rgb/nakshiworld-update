extends SceneTree
var failures: Array=[]
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var FD=load("res://addons/reservoir/fishing_difficulty.gd");var FE=load("res://addons/reservoir/fish_economy.gd")
	check(FD.REGION_RESISTANCE.size()==6 and FD.REGION_RESISTANCE[5]==20.0,"region 6 resistance 20")
	check(FD.SPACE_SPECIES.size()==20,"20 species multipliers")
	var groups=[range(0,8),range(8,14),range(14,17),range(17,19),range(19,20)]
	for g in groups:
		var s:=0.0
		for i in g: s+=FD.SPACE_SPECIES[i]
		check(absf(s/g.size()-1.0)<0.012,"star average multiplier stays 1.0")
	var row:Array=FE.BASE[5];var prev_max:=0
	for g in groups:
		var lo:=1<<60;var hi:=0;var tot:=0
		for i in g: lo=mini(lo,row[i]);hi=maxi(hi,row[i]);tot+=row[i]
		check(lo>prev_max,"higher star always sells for more");prev_max=hi
	check(FD.SPACE_LIMIT==[31.0,43.0],"boss time limits 31/43")
	var s1:=0;for i in 8:s1+=row[i]
	check(s1==58018+81228+104442+116053+69634+69634+116053+127652,"star1 total unchanged by redistribution")
	check(row[19]==58025986,"owner price unchanged")
	var m=load("res://main.gd").new();m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame;m.set_process(false);m.TUT.done=true
	m.active_region=5;m.start_wait();m.S.star=3;m.S.biteAt=10.0;m.S.realUntil=19.0;m.clock=9.0
	check(not m.space_bite_active(),"no effect before bite")
	m.clock=10.2;check(m.space_bite_active(),"effect during bite window for star4")
	m.S.star=2;check(not m.space_bite_active(),"no effect for star3")
	m.S.star=3;m.active_region=4;check(not m.space_bite_active(),"no effect outside spot 6")
	m.S.sp=117;m.S.star=3;m.active_region=5;check(FD.time_limit(m)==31.0,"★4 limit");m.S.star=4;check(FD.time_limit(m)==43.0,"★5 limit");m.S.star=2;check(FD.time_limit(m)==0.0,"★3 no limit");m.active_region=4;m.S.star=3;check(FD.time_limit(m)==0.0,"other spots no limit")
	m.queue_free();await process_frame
	print("SPACE_BALANCE_VERIFY failures=",failures);quit(0 if failures.is_empty() else 1)
