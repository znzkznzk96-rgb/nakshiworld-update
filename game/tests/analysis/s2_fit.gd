extends SceneTree
# 사용: -- 별 레벨 방 목표승률(%) → 그 방 적 공격·체력에 곱할 배율(둘 다 같은 값)을 이분탐색
func _initialize() -> void:call_deferred("run")
func rate(d,orig:Array,star:int,lv:int,r:int,m:float)->float:
 d.catalog.enemies=orig.duplicate(true)
 for e in d.catalog.enemies:
  if str(e.id).begins_with("S") or (e.id is float and int(e.id)>20):e.atk=roundi(float(e.atk)*m);e.hp=roundi(float(e.hp)*m)
 var w:=0;var n:=0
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
  n+=1;w+=int(d.battle.get("status","")=="win")
 return 100.0*w/n
func run() -> void:
 var a:=OS.get_cmdline_user_args()
 var d=load("res://addons/expedition/model.gd").new();var orig:Array=d.catalog.enemies.duplicate(true)
 var star:=int(a[0]);var lv:=int(a[1]);var r:=int(a[2]);var target:=float(a[3])
 var lo:=0.3;var hi:=4.0
 for i in 7:
  var mid:=(lo+hi)/2.0
  if rate(d,orig,star,lv,r,mid)>target:lo=mid
  else:hi=mid
 var m:=(lo+hi)/2.0
 print("FIT round=%d m=%.3f rate=%.0f"%[r,m,rate(d,orig,star,lv,r,m)]);quit()
