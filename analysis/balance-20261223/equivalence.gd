extends SceneTree
func _initialize() -> void:
	var Model=load("res://addons/expedition/model.gd");var rng=RandomNumberGenerator.new();rng.seed=5
	for n in 500:
		var d=Model.new();d.unlocked=60;var r: int=rng.randi_range(1,60);var us=[]
		var tgt: int=[1,2,3,3,3,3][(r-1)/10];var aw: int=[0,0,0,0,2,3][(r-1)/10]
		for i in 3:
			var iv=[rng.randi_range(0,8),rng.randi_range(0,8),rng.randi_range(0,8)]
			var u=d.add_unit(rng.randi_range(0,14),tgt,iv);u.level=rng.randi_range(1,3) if aw==0 else 3;u.awaken=aw;u.rarity=rng.randi_range(0,2) if tgt==3 else 0
			d.team.append(u.uid);us.append([u.id,u.star,u.level,u.awaken,u.rarity]+iv)
		d.start(r,1000);var t:=0
		while d.active() and t<60000: d.update(.1,1000);t+=1
		print("EQ ",JSON.stringify({"r":r,"u":us,"w":1 if d.battle.status=="win" else 0,"t":t*0.1,"hp":d.battle.fighters.map(func(f):return f.hp),"i":d.battle.index}))
	quit()
