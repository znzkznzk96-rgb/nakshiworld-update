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
	return {"pct": roundi(100.0 * f.skill_damage / f.atk), "text": T.DESCS[star - 1][id]}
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
	return {"pct": got, "text": T.DESCS[star - 1][id]}
func run() -> void:
	for c in [[6, 1, 2.4], [6, 2, 3.2], [6, 3, 4.0], [7, 1, 192.0], [7, 2, 288.0], [7, 3, 480.0], [12, 1, 192.0], [12, 2, 224.0], [12, 3, 384.0]]:
		var r := aid_pct(c[0], c[1])
		check(absf(r.pct - c[2]) <= c[2] * 0.02 and str(c[2]).trim_suffix(".0") + "%" in r.text, "회복 설명과 실제 값 일치 %s %s" % [str(c), str(r)])
	for c in [[9, 1, 240], [9, 2, 300], [9, 3, 600], [4, 2, 360], [1, 3, 420]]:
		var r := skill_hit(c[0], c[1])
		check(absi(r.pct - c[2]) <= 2 and "%d%%" % c[2] in r.text, "설명과 실제 피해 일치 %s %s" % [str(c), str(r)])
	var m = load("res://main.gd").new();m.development_preview = true;m.SET.sfx = 0;m.SET.music = 0;root.add_child(m);await process_frame;m.set_process(false)
	m.title_open = false;m.TUT.done = true;seed(7)
	var T = load("res://addons/expedition/tier_skills.gd")
	for star in 3:
		for id in 15:
			var text: String = T.DESCS[star][id]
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
