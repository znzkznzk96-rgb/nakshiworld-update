extends SceneTree
# 사용: -- 공격배율(10) 체력배율(10) [프로필들 쉼표]  → 2단계(11~20방) 조합별 승률
const PROFILES={"2s3":[[2,2,2],3],"2s2":[[2,2,2],2],"2s0":[[2,2,2],0],"3s0":[[3,3,3],0],"3s3":[[3,3,3],3]}
func _initialize() -> void:call_deferred("run")
func run() -> void:
 var a:=OS.get_cmdline_user_args()
 var am:Array=Array(a[0].split(",")).map(func(s):return float(s));var hm:Array=Array(a[1].split(",")).map(func(s):return float(s))
 var names:Array=a[2].split(",") if a.size()>2 else ["2s3"]
 var rounds:Array=Array(a[3].split(",")).map(func(s):return int(s)) if a.size()>3 else range(11,21)
 var d=load("res://addons/expedition/model.gd").new();var orig:Array=d.catalog.enemies.duplicate(true)
 for nm in names:
  var p=PROFILES[nm];var line:String=nm+" "
  for r in rounds:
   d.catalog.enemies=orig.duplicate(true)
   for e in d.catalog.enemies:
    if str(e.id).begins_with("S") or (e.id is float and int(e.id)>20):e.atk=roundi(float(e.atk)*am[r-11]);e.hp=roundi(float(e.hp)*hm[r-11])
   var w:=0;var n:=0
   for code in range(0,3375):
    var ids:Array=[code/225,(code/15)%15,code%15]
    if ids.map(func(i):return d.catalog.soldiers[i].role)!=["defense","attack","support"]:continue
    d.battle={};d.pending={};d.soldiers=[];d.team=[];d.next_uid=1;d.recovery_until=0;d.unlocked=20;d.completed=[]
    for i in 3:
     var u:Dictionary=d.add_unit(ids[i],p[0][i],[4,4,4]);u.level=p[1];d.team.append(u.uid)
    d.start(r,1000.0)
    var t:=0.0
    while d.active() and t<900.0:
     d.update(0.25,1000.0+t);t+=0.25
    n+=1;w+=int(d.battle.get("status","")=="win")
   line+="%d:%d%% "%[r,roundi(100.0*w/n)]
  print(line);
 quit()
