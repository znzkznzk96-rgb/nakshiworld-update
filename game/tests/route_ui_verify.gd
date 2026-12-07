extends SceneTree
var failures:Array=[]
func check(ok:bool,msg:String):
 if not ok:failures.append(msg)
func _initialize():call_deferred('run')
func run():
 var m=load('res://tests/pouch_test_main.gd').new();m.development_preview=true;m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame;m.set_process(false)
 var v=m.expedition;var d=v.data;d.restore({})
 for i in 3:d.add_unit(5,1,[0,0,0])
 d.team=[d.soldiers[0].uid,d.soldiers[1].uid,d.soldiers[2].uid]
 d.completed=[1,2];d.unlocked=3
 v.open(m,"explore");v.explore_tab=0;v.stage_view=0;v.selected_round=3
 for height in [480,540,660]:
  v.rects={};m.ui_commands=[];v.draw_explore(m,139,height-8)
  for n in range(1,11):check(v.rects.has("round:%d"%n),"round rect %d at %d"%[n,height])
  check(v.rects.has("start") and v.rects.has("stage_prev") and v.rects.has("route_team"),"controls exist")
 v.press(m,v.rects["round:6"].get_center());check(v.selected_round==3,"locked room cannot be selected")
 v.press(m,v.rects["round:2"].get_center());check(v.selected_round==2,"unlocked room selectable")
 v.press(m,v.rects["route_team"].get_center());check(v.explore_tab==1,"team preview opens formation tab")
 v.explore_tab=0;v.route_seen=3;m.ui_clock=10.0;d.unlocked=4;d.completed.append(3)
 v.rects={};v.draw_explore(m,139,600);check(v.route_anim_round==3 and v.route_anim_t==10.0,"unlock animation starts")
 m.ui_clock=14.0;v.rects={};v.draw_explore(m,139,600);check(v.route_anim_t<0.0,"unlock animation ends")
 print("ROUTE_UI_VERIFY failures=",failures);quit()
