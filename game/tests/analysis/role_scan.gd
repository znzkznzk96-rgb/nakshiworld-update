extends SceneTree
const PROFILES=[["1s3",[1,1,1],3],["2s0",[2,2,2],0]]
func _initialize() -> void:call_deferred("run")
func run() -> void:
 var a:=OS.get_cmdline_user_args();var d=load("res://addons/expedition/model.gd").new();d.support_power=float(a[0]);d.defense_power=float(a[1])
 var kinds:={}
 for code in range(0,3375):
  var ids:Array=[code/225,(code/15)%15,code%15]
  var roles:Array=ids.map(func(i):return str(d.catalog.soldiers[i].role).substr(0,1))
  roles.sort();var k:String="".join(roles)
  if not kinds.has(k):kinds[k]=[]
  if kinds[k].size()<60 and code%7==0:kinds[k].append(ids)
 for p in PROFILES:
  for k in kinds:
   var line:String="%s %s "%[p[0],k]
   for r in range(4,11):
    var w:=0;var n:=0
    for ids in kinds[k]:
     d.battle={};d.pending={};d.soldiers=[];d.team=[];d.next_uid=1;d.recovery_until=0;d.unlocked=10;d.completed=[]
     for i in 3:
      var u:Dictionary=d.add_unit(ids[i],p[1][i],[4,4,4]);u.level=p[2];d.team.append(u.uid)
     d.start(r,1000.0);var t:=0.0
     while d.active() and t<900.0:
      d.update(0.25,1000.0+t);t+=0.25
     n+=1;w+=int(d.battle.get("status","")=="win")
    line+="%4d"%roundi(100.0*w/n)
   print(line," n=",kinds[k].size())
 quit()
