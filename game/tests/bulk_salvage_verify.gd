extends SceneTree
var failures:Array=[]
func check(ok:bool,msg:String):
 if not ok:failures.append(msg)
func _initialize():call_deferred('run')
func run():
 var m=load('res://tests/pouch_test_main.gd').new();m.development_preview=true;m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame;m.set_process(false)
 var v=m.expedition;var d=v.data;d.restore({})
 for i in 8:d.add_unit([5,14,6][i%3],1,[0,0,0])
 d.team=[d.soldiers[0].uid,d.soldiers[1].uid,d.soldiers[2].uid]
 d.soldiers[3].locked=true
 v.open(m,"alchemy");v.tab=2;m.gold=0
 v.bulk_mode=true;v.bulk_picks=[]
 # emulate pick keys directly through press handler keys
 for uid in [d.soldiers[0].uid,d.soldiers[3].uid]:
  var before:int=v.bulk_picks.size();v.rects={"select:%d"%uid:Rect2(0,0,10,10)};v.press(m,Vector2(5,5));check(v.bulk_picks.size()==before,"team/locked cannot be picked")
 var ok_uids:Array=[d.soldiers[4].uid,d.soldiers[5].uid,d.soldiers[6].uid]
 for uid in ok_uids:v.rects={"select:%d"%uid:Rect2(0,0,10,10)};v.press(m,Vector2(5,5))
 check(v.bulk_picks==ok_uids,"pickable soldiers toggled on")
 v.rects={"select:%d"%ok_uids[0]:Rect2(0,0,10,10)};v.press(m,Vector2(5,5));check(v.bulk_picks.size()==2,"toggle off")
 v.rects={"select:%d"%ok_uids[0]:Rect2(0,0,10,10)};v.press(m,Vector2(5,5))
 var n:int=d.soldiers.size();var souls_before:int=d.souls.reduce(func(a,b):return a+b,0)
 v.rects={"bulk_review":Rect2(0,0,10,10)};v.press(m,Vector2(5,5));check(v.bulk_confirm,"review opens confirm")
 v.rects={"bulk_confirm":Rect2(0,0,10,10)};v.press(m,Vector2(5,5))
 check(d.soldiers.size()==n-3 and m.gold==750 and d.souls.reduce(func(a,b):return a+b,0)==souls_before+3,"bulk salvage result")
 check(not v.bulk_mode and not v.bulk_confirm and v.bulk_picks.is_empty(),"state reset")
 check(d.team.size()==3 and d.unit(d.soldiers[0].uid).size()>0,"team untouched")
 check(d.salvage_many([d.team[0]]).is_empty(),"team refused by model")
 print("BULK_SALVAGE_VERIFY failures=",failures);quit()
