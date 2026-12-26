extends SceneTree
const Model=preload("res://addons/expedition/model.gd")
const Cues=preload("res://addons/expedition/skill_feedback.gd")
var failures:Array=[]
func check(ok:bool,label:String)->void:
	if not ok:failures.append(label);push_error(label)
func team(ids:Array,star:int=3):
	var m=Model.new();m.rng.seed=123;m.unlocked=10
	for id in ids:m.team.append(m.add_unit(id,star,[4,4,4]).uid)
	m.start(1,1000);m.battle.phase="fight";m.battle.enemy.hp=100000;m.battle.enemy.max_hp=100000
	return m
func _init()->void:
	var c=Cues.new();var m=team([0,1,5]);m.battle.skill_time=2.9;m.battle.skill_accumulator=.06
	for f in m.battle.fighters:check(c.cue(m,f).get("kind","")=="prepare","all simultaneous casters get their own advance cue")
	m.battle.skill_time=3;m.battle.skill_accumulator=0
	for f in m.battle.fighters:m.TIER_SKILLS.cast(m,f);f.skill_ready=99
	m.battle.skill_time=3.1
	for f in m.battle.fighters:check(c.cue(m,f).get("kind","")=="cast","real cast holds its source icon")
	var restored=Model.new();restored.restore(JSON.parse_string(JSON.stringify(m.serialize())))
	check(restored.battle.skill_popups.size()==m.battle.skill_popups.size(),"popup count survives existing save roundtrip")
	for i in m.battle.skill_popups.size():
		var a:Dictionary=m.battle.skill_popups[i];var b:Dictionary=restored.battle.skill_popups[i]
		for key in ["source","amount","skill_id","skill_star"]:check(int(a[key])==int(b[key]),"popup identity/amount survives JSON numeric conversion")
		check(absf(float(a.skill_at)-float(b.skill_at))<.000001,"popup event time survives reload")
	var snapshot:Dictionary=m.serialize().duplicate(true);var rng_state:int=m.rng.state
	for f in m.battle.fighters:c.cue(m,f)
	check(m.serialize()==snapshot and m.rng.state==rng_state,"rendering never changes combat save state or RNG")
	m.battle.skill_time=3.91;m.battle.fx.age=0
	for f in m.battle.fighters:check(c.cue(m,f).is_empty(),"other attack age resets cannot extend old source cue")
	m.battle.skill_time=5;m.TIER_SKILLS.hit(m,m.battle.fighters[0],100)
	check(c.cue(m,m.battle.fighters[0]).get("kind","")=="cast","periodic or counter hit identifies its original caster")
	var heal=team([7,6,12]);heal.battle.skill_time=3
	for f in heal.battle.fighters:check(c.cue(heal,f).is_empty(),"full-health conditional heals do not fake a cast")
	heal.battle.fighters[0].hp-=10
	for f in heal.battle.fighters:check(c.cue(heal,f).get("kind","")=="prepare","eligible heal predicts next unchanged .1s step")
	check(m.battle.skill_popups.size()<=48,"presentation event buffer is bounded")
	var old=team([0,1,5]);old.battle.erase("tier_skill_revision")
	check(c.cue(old,old.battle.fighters[0]).is_empty(),"legacy save stays compatible")
	for star in [1,2,3]:
		for id in 15:check(c.texture(id,star)!=null,"all 45 existing skill icons resolve")
	print("SOLDIER_SKILL_CUES_VERIFY failures=",failures);quit(0 if failures.is_empty() else 1)
