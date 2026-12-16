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
 # 장 열림 조건: 1장은 항상, 2장은 1장 10방 돌파+2번 낚시터 자격증, 3·4장은 이전 장 클리어+자격증, 5장 이후는 준비 중
 d.completed=[];d.unlocked=5;m.progression.certificates=[false,false,false,false,false,false];m.progression.main_completed=[false,false,false,false,false,false]
 check(v.chapter_state(m,0)=="open","chapter1 always open")
 check(v.chapter_state(m,1)=="clear","chapter2 needs chapter1 clear")
 d.unlocked=11;check(v.chapter_state(m,1)=="license","chapter2 needs spot2 license")
 v.stage_view=0;v.selected_round=3;v.turn_page(m,1);check(v.stage_view==1 and v.selected_round==3,"locked chapter can be previewed without moving selection")
 v.rects={};v.draw_explore(m,139,600);v.press(m,v.rects["round:11"].get_center());check(v.selected_round==3 and v.notice.contains("자격증"),"locked chapter room cannot be selected")
 v.stage_view=0
 m.progression.certificates[0]=true;m.progression.main_completed[0]=true
 check(v.chapter_state(m,1)=="open","chapter2 opens with license")
 v.turn_page(m,1);check(v.stage_view==1,"pages into chapter2")
 check(v.chapter_state(m,2)=="clear","chapter3 needs chapter2 clear")
 v.turn_page(m,1);check(v.stage_view==2,"unfinished chapter can be previewed")
 v.stage_view=1
 check(v.chapter_state(m,4)=="clear","chapter5 needs chapter4 clear");check(v.chapter_state(m,6)=="soon","chapter7 not ready yet")
 m.progression.certificates[0]=false;d.completed=[11];d.unlocked=12
 check(v.chapter_state(m,1)=="open","played chapter stays open (old saves)")
 d.completed=[];d.unlocked=11;v.stage_view=1;v.selected_round=11;v.fit_chapter(m)
 check(v.stage_view==0 and v.selected_round==10,"fit_chapter falls back to open chapter")
 # 방 그림은 768 또는 반으로 자른 384 폭: 어느 쪽이든 표시 창이 그림 안에 들어와야 한다
 for key in v.textures:
  if not str(key).begins_with("room"):continue
  var tex=v.textures[key];var src:Vector2=tex.get_size()
  for vp in [Vector2(112,50),Vector2(238,150),Vector2(238,200)]:
   for pr in [0.0,0.5,1.0]:
    var w:Rect2=v.room_window(src,vp,pr)
    check(w.position.x>=0 and w.position.y>=0 and w.end.x<=src.x+1.0 and w.end.y<=src.y+1.0,"room window inside %s %s"%[str(key),str(src)])
 print("ROUTE_UI_VERIFY failures=",failures);quit()
