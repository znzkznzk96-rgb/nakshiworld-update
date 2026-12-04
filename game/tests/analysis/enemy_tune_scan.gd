extends SceneTree
# 사용: -- 공격배율(10개,쉼표) 체력배율(10개,쉼표). 조합별·프로필별·라운드별 승률 출력.
const PROFILES=[["1s0",[1,1,1],0],["1s2",[1,1,1],2],["1s3",[1,1,1],3],["2s0",[2,2,2],0],["2s3",[2,2,2],3]]
func _initialize() -> void:call_deferred("run")
func run() -> void:
 var a:=OS.get_cmdline_user_args()
 var am:Array=Array(a[0].split(",")).map(func(s):return float(s));var hm:Array=Array(a[1].split(",")).map(func(s):return float(s))
 var d=load("res://addons/expedition/model.gd").new();var orig:Array=d.catalog.enemies.duplicate(true)
 for kind in ["bal","atk3"]:
  for p in PROFILES:
   var line:String=kind+" "+p[0]+" "
   for r in range(1,11):
    d.catalog.enemies=orig.duplicate(true)
    for e in d.catalog.enemies:e.atk=roundi(float(e.atk)*am[r-1]);e.hp=roundi(float(e.hp)*hm[r-1])
    var w:=0;var n:=0
    for code in range(0,3375):
     var ids:Array=[code/225,(code/15)%15,code%15]
     var roles:Array=ids.map(func(i):return d.catalog.soldiers[i].role)
     if kind=="bal" and roles!=["defense","attack","support"]:continue
     if kind=="atk3" and roles!=["attack","attack","attack"]:continue
     d.battle={};d.pending={};d.soldiers=[];d.team=[];d.next_uid=1;d.recovery_until=0;d.unlocked=10;d.completed=[]
     for i in 3:
      var u:Dictionary=d.add_unit(ids[i],p[1][i],[4,4,4]);u.level=p[2];d.team.append(u.uid)
     d.start(r,1000.0)
     var t:=0.0
     while d.active() and t<900.0:
      d.update(0.25,1000.0+t);t+=0.25
     n+=1;w+=int(d.battle.get("status","")=="win")
    line+="%4d"%roundi(100.0*w/n)
   print(line)
 quit()
