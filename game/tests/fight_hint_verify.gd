extends SceneTree
var failures:Array=[]
func check(ok:bool,msg:String):
 if not ok:failures.append(msg)
func _initialize():call_deferred('run')
func run():
 var m=load('res://tests/pouch_test_main.gd').new();m.development_preview=true;m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame;m.set_process(false)
 m.SET.fight_hints=0;m.TUT.done=true
 for i in 7:
  m.start_wait();m.S.sp=8;m.S.star=1;m.S.grade=1;m.S.size=1;m.start_fight()
  check((m.msg!="")==(i<5),"hint shown only for first 5 fights: %d"%i)
 print("FIGHT_HINT_VERIFY failures=",failures);quit()
