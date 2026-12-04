extends SceneTree
# 실제 탐험 모델로 1성 스킬 유무(tier_skill_revision 1/0)에 따른 승률 비교. 인자: 출력파일
const PROFILES=[["1s0",[1,1,1],0],["1s1",[1,1,1],1],["1s2",[1,1,1],2],["1s3",[1,1,1],3],["2s0",[2,2,2],0],["2s3",[2,2,2],3]]
func _initialize() -> void:call_deferred("run")
func run() -> void:
 var out:=OS.get_cmdline_user_args()[0]
 var d=load("res://addons/expedition/model.gd").new()
 var f:=FileAccess.open(out,FileAccess.WRITE);f.store_line("mode,profile,team,round,win,seconds,front_hp,team_hp")
 for mode in ["skills","legacy"]:
  for p in PROFILES:
   for code in range(0,3375):
    var ids:Array=[code/225,(code/15)%15,code%15]
    if d.catalog.soldiers[ids[0]].role!="defense" or d.catalog.soldiers[ids[1]].role!="attack" or d.catalog.soldiers[ids[2]].role!="support":continue
    for r in range(1,11):
     d.battle={};d.pending={};d.soldiers=[];d.team=[];d.next_uid=1;d.recovery_until=0;d.unlocked=10;d.completed=[]
     for i in 3:
      var u:Dictionary=d.add_unit(ids[i],p[1][i],[4,4,4]);u.level=p[2];d.team.append(u.uid)
     d.start(r,1000.0)
     if mode=="legacy":
      d.battle.tier_skill_revision=0;d.spawn_enemy()
     var t:=0.0
     while d.active() and t<900.0:
      d.update(0.25,1000.0+t);t+=0.25
     var hp:=0;var mx:=0
     for x in d.battle.fighters if d.battle.has("fighters") else []:hp+=int(x.hp);mx+=int(x.max_hp)
     f.store_line("%s,%s,%d,%d,%d,%.1f,%.3f,%.3f"%[mode,p[0],code,r,int(d.battle.get("status","")=="win"),t,float(d.battle.fighters[0].hp)/maxf(1,float(d.battle.fighters[0].max_hp)),float(hp)/maxf(1,mx)])
  print("done ",mode)
 f.close();quit()
