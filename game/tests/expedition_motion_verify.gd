extends SceneTree
var failures: Array=[]
func check(ok: bool,label: String):
	if not ok: failures.append(label)
func _initialize(): call_deferred("run")
func run():
	var v=load("res://addons/expedition/view.gd").new();v.setup()
	for rarity in 3: check(v.rarity_label({"star":3,"rarity":rarity}).contains(["레어","유니크","전설"][rarity]),"rarity labels")
	check(v.rarity_label({"star":2,"rarity":2})=="","no false low-star rarity")
	var Model=load("res://tests/legacy_skill_model.gd")
	for id in 15:
		var b=Model.new();var skill: String=b.catalog.soldiers[id].skill
		if skill not in ["heal","regen","ward"]: continue
		for j in [3,0,id]: b.team.append(b.add_unit(j,2,[0,0,0]).uid)
		b.start(1,1000);b.battle.utility_revision=0;b.battle.enemy.hp=100000;b.battle.enemy.atk=1;b.battle.ticks=2
		b.battle.fighters[0].hp=100;b.tick()
		check(b.battle.fx.support.size()==1,skill+" emits one actual event")
		var event: Dictionary=b.battle.fx.support[0]
		check(event.source==3 and event.target==1 and event.amount>0,skill+" correct source target delta")
		var copy=Model.new();copy.restore(b.serialize());check(copy.serialize()==b.serialize(),skill+" event survives save")
		copy.update(.2,1000);check(float(copy.battle.fx.age)>=.2,"event clock advances")
	print("EXPEDITION_MOTION_VERIFY failures=",failures);quit(0 if failures.is_empty() else 1)
