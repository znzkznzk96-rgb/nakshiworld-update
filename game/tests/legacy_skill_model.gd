extends "res://addons/expedition/model.gd"
# Archived skill contract fixture. New runtime is covered by tier_skills_verify.
const OLD_ATTACK={0:[34,56,87],1:[38,63,97],5:[36,59,92],10:[32,53,82],13:[40,66,102]}   # 공격형 상향(2026-12-23) 이전 공격력
const OLD_TOP={2:["atk",41],3:["atk",36],8:["atk",46],11:["atk",48],14:["atk",38],4:["hp",570],6:["hp",649],7:["hp",543],9:["hp",610],12:["hp",623]}   # 3성 방어 공격력·지원 체력 상향(2.37) 이전
static func freeze(d) -> void:
 for id in OLD_TOP:d.catalog.soldiers[id].stars["3"][OLD_TOP[id][0]]=OLD_TOP[id][1]
 for id in OLD_ATTACK:
  for star in 3:d.catalog.soldiers[id].stars[str(star+1)].atk=OLD_ATTACK[id][star]
func _init() -> void:
 super._init();role_power=false;freeze(self)
func formation(_uids:Array=team)->Dictionary:return {"name":"","take":1.0,"atk":1.0}   # 대형 보정(2.37) 이전
func start(round_no:int,now:float)->bool:
 if not super.start(round_no,now):return false
 for key in ['tier_skill_revision','skill_time','skill_accumulator','normal_time','skill_effects','skill_casts','stun_left','stun_immune_until','enemy_ready','enemy_delay']:battle.erase(key)
 for f in battle.fighters:
  for key in f.keys():
   if key not in ['id','uid','hp','max_hp','atk','def','shield','hits','support_budget']:f.erase(key)
 battle.balance_revision=1   # 보관본은 상향 이전(리비전 1) 적 수치로 고정
 spawn_enemy()
 return true
