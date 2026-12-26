extends SceneTree
# 2.37 탐험 조율: 권장 성장, 대형, 위력표가 서로 맞물리는지 실제 전투로 확인한다
const Model = preload("res://addons/expedition/model.gd")
var failures: Array = []
func check(ok: bool, label: String) -> void:
	if not ok: failures.append(label)
func squad(ids: Array, g: int):
	var d = Model.new();d.unlocked = 60;d.rng.seed = 3
	for id in ids:
		var u = d.add_unit(id, mini(g / 4, 2) + 1, [4, 4, 4]);u.level = g % 4 if g < 12 else 3;u.awaken = maxi(0, g - 11);d.team.append(u.uid)
	return d
func fight(d, r: int) -> bool:
	d.battle = {};d.recovery_until = 0.0;check(d.start(r, 1000.0), "출발 %d" % r)
	var n := 0
	while d.active() and n < 9000: d.update(0.1, 1000.0);n += 1
	return d.battle.status == "win"
func _init() -> void:
	var d = Model.new();var T = d.TIER_SKILLS
	for name in ["FOE_HP", "FOE_ATK", "ADVICE"]: check(d.get(name).size() == Model.CHAPTERS * 10, name + " 길이")
	check(Model.FOE_HP.min() > 0.0 and Model.FOE_ATK.min() > 0.0, "적 배율은 0보다 크다")
	for c in 6: check(Model.ADVICE[c * 10] <= Model.ADVICE[c * 10 + 9], "장 안에서 권장 성장이 오른다 %d" % c)
	check(d.growth_text(0) == "1성 +0" and d.growth_text(11) == "3성 +3" and d.growth_text(14) == "초월", "권장 성장 글")
	# 대형: 방어 한 명이면 그대로, 없으면 덜 맞고, 둘 이상이면 더 세다
	var last := 1.0
	for ids in [[3, 0, 7], [6, 7, 9], [0, 7, 9], [0, 1, 7], [0, 1, 5]]:
		var f: Dictionary = squad(ids, 0).formation();check(f.atk == 1.0 and f.take <= last, "대형 %s" % str(f));last = f.take
	last = 1.0
	for ids in [[2, 3, 0], [2, 3, 7], [2, 3, 8]]:
		var f: Dictionary = squad(ids, 0).formation();check(f.take == 1.0 and f.atk > last, "대형 %s" % str(f));last = f.atk
	var two = squad([3, 0, 7], 0);two.team.pop_back();check(two.formation().is_empty() and two.form_text({}) == "", "두 명이면 대형 없음")
	var a = squad([2, 3, 8], 8);a.start(1, 1000.0);check(int(a.battle.fighters[0].atk) == roundi(float(a.stats(a.unit(a.team[0])).atk) * Model.FORM_ATK[2]), "성벽 대형 공격력")
	var b = squad([0, 1, 5], 8);b.start(1, 1000.0);check(float(b.battle.take) == Model.FORM_TAKE[3], "총공격 대형 피해")
	var saved = Model.new();saved.restore(JSON.parse_string(JSON.stringify(b.serialize())));check(is_equal_approx(float(saved.battle.take), Model.FORM_TAKE[3]), "대형은 저장해도 남는다")
	# 권장 성장이면 어떤 구성이든 이기고, 두 단계 모자라면 거의 진다
	var teams := [[3, 0, 7], [8, 1, 4], [11, 5, 13], [14, 6, 9], [0, 7, 12], [10, 1, 6], [0, 1, 13], [2, 8, 10], [3, 11, 6], [6, 7, 9]];var win := 0;var low := 0;var lost: Array = [];var all := 0;var lows := 0
	for r in [4, 9, 13, 20, 24, 30, 36, 40, 45, 50, 55, 60]:
		for ids in teams:
			var good := fight(squad(ids, Model.ADVICE[r - 1]), r);all += 1;win += int(good);if not good: lost.append([r, ids])
			if Model.ADVICE[r - 1] >= 2 and ids[0] != 8: lows += 1;low += int(fight(squad(ids, Model.ADVICE[r - 1] - 2), r))
	check(win >= all * 0.9, "권장 성장 승률 %d/%d %s" % [win, all, str(lost)]);check(low <= lows * 0.3, "두 단계 모자라면 승률 %d/%d" % [low, lows])
	var weak = squad([3, 0, 7], 0);check(weak.short_of(60) == 14.0 and squad([3, 0, 7], 14).short_of(60) == 0.0, "모자란 단계")
	print("EXPEDITION_TUNE_VERIFY failures=", failures, " 권장 %d/%d 두 단계 아래 %d/%d 진 팀 %s" % [win, all, low, lows, str(lost)]);quit(0 if failures.is_empty() else 1)
