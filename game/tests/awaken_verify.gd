extends SceneTree
var failures:Array=[]
func check(ok:bool,msg:String):
 if not ok:failures.append(msg)
func _initialize():call_deferred('run')
func run():
 var M=load("res://addons/expedition/model.gd");var d=M.new()
 var u=d.add_unit(0,3,[0,0,0]);var uid:int=int(u.uid)
 check(d.awaken_cost(uid).is_empty(),"no awaken before +3")
 u.level=3
 var base:int=int(d.stats(u).atk)
 check(d.awaken_cost(uid).pearls==10 and d.awaken_cost(uid).gold==100000,"awaken1 cost")
 check(d.awaken(uid,99999,99).is_empty() and int(u.awaken)==0,"lack gold blocks")
 check(d.awaken(uid,100000,9).is_empty(),"lack pearls blocks")
 check(not d.awaken(uid,100000,10).is_empty() and int(u.awaken)==1,"awaken1 ok")
 check(abs(float(d.stats(u).atk)/base-1.25)<0.01,"x1.25")
 check(d.awaken_cost(uid).pearls==30 and d.awaken_cost(uid).gold==500000,"awaken2 cost")
 check(not d.awaken(uid,500000,30).is_empty() and int(u.awaken)==2,"awaken2 ok")
 check(abs(float(d.stats(u).atk)/base-1.5)<0.01,"x1.5")
 check(d.awaken_cost(uid).is_empty(),"max awaken")
 var s=d.serialize();var e=M.new();e.restore(s)
 check(int(e.unit(uid).awaken)==2,"save restore keeps awaken")
 var old=s.duplicate(true);for x in old.soldiers:x.erase("awaken")
 var f=M.new();f.restore(old);check(int(f.unit(uid).awaken)==0 and f.stats(f.unit(uid)).atk==base,"old save defaults 0")
 var g=d.add_unit(1,2,[0,0,0]);g.level=3;check(d.awaken_cost(int(g.uid)).is_empty(),"2star cannot awaken")
 print("AWAKEN_VERIFY failures=",failures);quit()
