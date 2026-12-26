extends SceneTree
# 공격형 상향, 지원 병사 설명=실제 값, 설명 잘림, 낚시 진주, 6번 해금비
var failures: Array = []
func check(ok: bool, label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func skill_hit(id: int, star: int) -> Dictionary:
	var T = load("res://addons/expedition/tier_skills.gd")
	var d = load("res://addons/expedition/model.gd").new();d.unlocked = 60
	for sid in [id, 3, 7]:
		var u = d.add_unit(sid, star, [0, 0, 0]);u.level = 3;d.team.append(u.uid)
	d.start(20, 1000);d.battle.enemy.defense = 0;d.battle.enemy.hp = 100000;d.battle.enemy.max_hp = 100000
	var f: Dictionary = d.battle.fighters[0];T.cast(d, f)
	return {"pct": 100.0 * f.skill_damage / f.atk, "text": T.describe(id, star)}
## 회복·보호막: 대상 체력을 아주 크게 해 상한에 걸리지 않은 실제 배율을 잰다
func aid_pct(id: int, star: int) -> Dictionary:
	var T = load("res://addons/expedition/tier_skills.gd")
	var d = load("res://addons/expedition/model.gd").new();d.unlocked = 60
	for sid in [3, id, 1]:
		var u = d.add_unit(sid, star, [0, 0, 0]);u.level = 3;d.team.append(u.uid)
	d.start(20, 1000)
	var t: Dictionary = d.battle.fighters[0];t.max_hp = 1000000;t.hp = 500000
	var f: Dictionary = d.battle.fighters[1];T.cast(d, f)
	var got: float = 100.0 * maxi(f.skill_healing, f.skill_shield) / f.atk
	if id == 6: got = 100.0 * d.battle.skill_effects[0].value / f.max_hp
	return {"pct": got, "text": T.describe(id, star)}
## 설명에 적힌 첫 백분율
func told(text: String) -> float:
	var r := RegEx.create_from_string("([0-9.]+)%");return float(r.search(text).get_string(1))
func run() -> void:
	for id in [6, 7, 12]: for star in [1, 2, 3]:
		var r := aid_pct(id, star)
		check(absf(r.pct - told(r.text)) <= told(r.text) * 0.025, "회복 설명과 실제 값 일치 %d %d성 %s" % [id, star, str(r)])
	for c in [[9, 1], [9, 2], [9, 3], [4, 2], [1, 1], [1, 3], [10, 1], [10, 2], [10, 3], [13, 2]]:
		var r := skill_hit(c[0], c[1])
		check(absf(r.pct - told(r.text)) <= 3.0, "설명과 실제 피해 일치 %s %s" % [str(c), str(r)])
	for star in 3: for id in 15: check(not "{" in load("res://addons/expedition/tier_skills.gd").describe(id, star + 1) and not "}" in load("res://addons/expedition/tier_skills.gd").describe(id, star + 1), "설명에 틀이 남지 않음")
	var m = load("res://main.gd").new();m.development_preview = true;m.SET.sfx = 0;m.SET.music = 0;root.add_child(m);await process_frame;m.set_process(false)
	m.title_open = false;m.TUT.done = true;seed(7)
	var T = load("res://addons/expedition/tier_skills.gd")
	for star in 3:
		for id in 15:
			var text: String = T.describe(id, star + 1)
			for box in [[8, 98, 3], [8, 160, 2]] + ([[7, 178, 2]] if star == 0 else []):
				check(not m._ui_wrap(text, box[0], box[1], box[2]).ends_with(".."), "설명 잘림 %d성 %d %s" % [star + 1, id, str(box)])
	for c in [[0, 0.0], [1, 0.0], [2, 0.5], [3, 1.0], [4, 0.0]]:
		m.pearl = 0
		for i in 600:
			m.S = {"phase": "fight", "sp": 0, "star": c[0], "grade": 0, "lf": 1.0, "len": 20.0, "owner": c[0] == 4, "owner_settled": true}
			m.start_catch()
		check(absf(m.pearl / 600.0 - c[1]) < 0.09, "★%d 낚시 진주 기대값 %.1f 실제 %.2f" % [c[0] + 1, c[1], m.pearl / 600.0])
	var before: int = m.pearl
	m.S = {"phase": "fight", "sp": 0, "star": 3, "grade": 0, "lf": 1.0, "len": 20.0, "capture_logged": true};m.start_catch()
	check(m.pearl == before, "같은 물고기로 두 번 받지 않음")
	check(m.spots.price_text(m.spots.PRICES[5]) == "12억", "6번 해금비 표기")
	check(m.progression.reward_gold(4, 1) == 12735000 and m.progression.reward_gold(4, 2) == 38205000, "5번 번들 보상 그대로")
	print("SOLDIER_DIVERSITY_VERIFY failures=", failures)
	m.audio_feedback.dispose();m.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
