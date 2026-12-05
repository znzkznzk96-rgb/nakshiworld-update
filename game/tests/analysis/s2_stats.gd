extends SceneTree
# 사용: -- 별 레벨 출력파일 [공격배율(11~20방 쉼표) 체력배율 시작방 끝방]
func _initialize() -> void:call_deferred("run")
func run() -> void:
 var a:=OS.get_cmdline_user_args()
 var star:=int(a[0]);var lv:=int(a[1])
 var d=load("res://addons/expedition/model.gd").new();var orig:Array=d.catalog.enemies.duplicate(true)
 var am:Array=Array(a[3].split(",")).map(func(x):return float(x)) if a.size()>3 else [1,1,1,1,1,1,1,1,1,1]
 var hm:Array=Array(a[4].split(",")).map(func(x):return float(x)) if a.size()>4 else [1,1,1,1,1,1,1,1,1,1]
 var r0:=int(a[5]) if a.size()>5 else 11;var r1:=int(a[6]) if a.size()>6 else 20
 var f:=FileAccess.open(a[2],FileAccess.WRITE)
 f.store_line("star,level,round,def,atk,sup,win,sec,team_hp_left,enemy_hp_left")
 for r in range(r0,r1+1):
  d.catalog.enemies=orig.duplicate(true)
  for e in d.catalog.enemies:
   if str(e.id).begins_with("S") or (e.id is float and int(e.id)>20):e.atk=roundi(float(e.atk)*am[r-11]);e.hp=roundi(float(e.hp)*hm[r-11])
  for code in range(0,3375):
   var ids:Array=[code/225,(code/15)%15,code%15]
   if ids.map(func(i):return d.catalog.soldiers[i].role)!=["defense","attack","support"]:continue
   d.battle={};d.pending={};d.soldiers=[];d.team=[];d.next_uid=1;d.recovery_until=0;d.unlocked=20;d.completed=[]
   for i in 3:
    var u:Dictionary=d.add_unit(ids[i],star,[4,4,4]);u.level=lv;d.team.append(u.uid)
   d.start(r,1000.0)
   var t:=0.0
   while d.active() and t<900.0:
    d.update(0.25,1000.0+t);t+=0.25
   var th:=0.0;var tm:=0.0
   for x in d.battle.fighters:th+=maxf(0,float(x.hp));tm+=float(x.max_hp)
   f.store_line("%d,%d,%d,%s,%s,%s,%d,%.0f,%.3f,%.3f"%[star,lv,r,d.catalog.soldiers[ids[0]].id,d.catalog.soldiers[ids[1]].id,d.catalog.soldiers[ids[2]].id,int(d.battle.get("status","")=="win"),t,th/tm,maxf(0,float(d.battle.enemy.hp))/float(d.battle.enemy.max_hp)])
 f.close();quit()
