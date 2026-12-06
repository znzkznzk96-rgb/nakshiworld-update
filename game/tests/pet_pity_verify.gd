extends SceneTree
var failures: Array=[]
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var U=load("res://addons/reservoir/pet_hut/pet_hut_ui.gd")
	var s=0.0
	for p in U.GRADE_P: s+=p
	check(absf(s-100.0)<0.0001,"odds sum 100")
	var u=U.new()
	var counts=[0,0,0,0,0,0,0];var gap=0;var maxgap=0;var n=200000
	for i in n:
		var g=U.grade_of(u.roll_pet());counts[g]+=1
		if g>=5: gap=0
		else:
			gap+=1;maxgap=maxi(maxgap,gap)
	check(maxgap<=U.PITY-1,"never more than 99 without SS+ (max %d)"%maxgap)
	for g in 7:
		var want=U.GRADE_P[g]/100.0
		if g==5 or g==6: want*=1.0
		check(absf(counts[g]/float(n)-want)<0.012+(0.002 if g>=5 else 0.0),"grade %d share %.4f"%[g,counts[g]/float(n)])
	u.pity=U.PITY-1
	var g2=U.grade_of(u.roll_pet());check(g2>=5 and u.pity==0,"pity forces SS+ and resets")
	var d=u.serialize();u.pity=0;u.restore(d,Time.get_unix_time_from_system());check(u.pity==0,"pity saved")
	u.pity=37;var d2=u.serialize();var v=U.new();v.restore(d2,Time.get_unix_time_from_system());check(v.pity==37,"pity restored")
	print("PET_PITY_VERIFY failures=",failures," maxgap=",maxgap," counts=",counts)
	quit()
