extends SceneTree
var failures:Array=[]
func check(ok:bool,msg:String):
 if not ok:failures.append(msg)
func _initialize():call_deferred('run')
func run():
 var M=load("res://addons/expedition/model.gd");var V=load("res://addons/expedition/view.gd")
 var d=M.new();var n:int=d.CHAPTERS*10
 check(d.catalog.rounds.size()==n,"rounds per chapter x6")
 for name in ["ENEMY_ATTACK_SCALE","ENEMY_ATTACK_BOOST","ENEMY_HP_BOOST","FIRST_GOLD","REPEAT_GOLD","FIRST_POUCHES"]:check(d.get(name).size()==n,name+" length")
 check(V.ROOMS.size()==n,"room names")
 var ids:={}
 for e in d.catalog.enemies:
  check(not ids.has(str(e.id)),"unique enemy id "+str(e.id));ids[str(e.id)]=true
 for r in n:
  check(d.catalog.rounds[r].size()==3,"3 encounters round %d"%(r+1))
  for k in d.catalog.rounds[r]:check(ids.has(str(k)),"enemy %s exists (round %d)"%[str(k),r+1])
 for c in range(1,d.CHAPTERS):
  check(int(d.FIRST_GOLD[c*10])<=int(d.FIRST_GOLD[c*10+9]),"reward grows inside chapter")
 check(d.FIRST_PEARLS.size()==n,"FIRST_PEARLS length")
 check(d.FIRST_PEARLS.slice(0,20).all(func(x): return x==0),"no pearls in chapters 1-2")
 check(d.FIRST_PEARLS.slice(20,60).all(func(x): return x>0),"pearls in chapters 3-6")
 var pd=load("res://addons/expedition/model.gd").new();pd.unlocked=40;pd.completed=[]
 for id in 3:
  var u=pd.add_unit(id,3,[8,8,8]);pd.team.append(u.uid)
 pd.start(23,1000);pd.finish(true,1000);check(pd.battle.pearl_reward==pd.FIRST_PEARLS[22] and pd.claim().pearls==pd.FIRST_PEARLS[22],"first clear gives pearls")
 pd.start(23,2000);pd.finish(true,2000);check(pd.battle.pearl_reward==pd.REPEAT_PEARLS[22] and pd.REPEAT_PEARLS[22]==2,"repeat gives pearls")
 check(pd.REPEAT_PEARLS.size()==n and pd.REPEAT_PEARLS.slice(0,20).all(func(x): return x==0) and pd.REPEAT_PEARLS.slice(40,50).all(func(x): return x==6) and pd.REPEAT_PEARLS.slice(50,60).all(func(x): return x==8),"repeat pearls chapters 3-6")
 print("EXPEDITION_CHAPTERS_VERIFY failures=",failures);quit()
