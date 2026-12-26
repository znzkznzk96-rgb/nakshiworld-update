extends SceneTree
var failures: Array=[]
func check(ok,label):
	if not ok: failures.append(label)
func _initialize(): call_deferred("run")
func run():
	var Model=load("res://tests/legacy_skill_model.gd")
	var Old=load("res://tests/combat_feedback_baseline.gd")
	for id in 15:
		var fresh=Model.new();var old=Old.new();Model.freeze(old)
		for model in [fresh,old]:
			model.rng.seed=1234;model.unlocked=10
			for j in [id,(id+1)%15,(id+2)%15]: model.team.append(model.add_unit(j,2,[4,4,4]).uid)
			model.start(10,1000);model.battle.utility_revision=0;model.battle.fighters.map(func(f): f.erase("support_budget"));model.battle.enemy.hp=100000;model.battle.enemy.max_hp=100000
		for step in 12:
			if fresh.battle.fighters.all(func(f): return f.hp<=0): break
			fresh.tick();old.tick()
			check(fresh.battle.fighters==old.battle.fighters,"fighters unchanged %d/%d"%[id,step])
			check(fresh.battle.enemy==old.battle.enemy,"enemy unchanged %d/%d"%[id,step])
			var total: int=int(fresh.battle.fx.poison_damage)
			for event in fresh.battle.fx.attacks: total+=int(event.amount)
			check(mini(int(fresh.battle.fx.enemy_hp_before),total)==int(fresh.battle.fx.outgoing),"damage accounting")
			var restored=Model.new();restored.restore(fresh.serialize())
			check(restored.serialize()==fresh.serialize(),"event save roundtrip")
	var d=Model.new()
	for id in [3,0,7]: d.team.append(d.add_unit(id,2,[0,0,0]).uid)
	d.start(1,1000);d.battle.utility_revision=0;d.battle.phase="fight";d.battle.ticks=2;d.battle.fighters[0].hp=10;d.tick()
	check(d.battle.fx.attacks.size()==2,"support turn excludes support attack")
	print("COMBAT_FEEDBACK_VERIFY failures=",failures);quit(0 if failures.is_empty() else 1)
