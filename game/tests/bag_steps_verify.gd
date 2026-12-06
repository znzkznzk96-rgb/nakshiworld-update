extends SceneTree
var errors: Array=[]
func check(ok: bool,label: String):
 if not ok: errors.append(label);push_error(label)
func _initialize(): call_deferred("run")
func run():
 var m=load("res://main.gd").new();m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame;m.set_process(false);m.title_open=false;m.TUT.done=true;m.trans={};m.lesson_open=false
 check(m.BAG_NAME.size()==14 and m.BAG_CAP.size()==14 and m.BAG_PRICE.size()==14,"fourteen bag steps")
 for i in 13: check(m.BAG_CAP[i]<m.BAG_CAP[i+1] and m.BAG_PRICE[i]<m.BAG_PRICE[i+1],"bag capacity and price rise")
 # 옛 9단계 저장은 같은 용량의 새 단계로 옮겨진다.
 var old_caps:=[0.5,1.5,3.0,6.0,12.0,20.0,30.0,45.0,65.0]
 for old in 9:
  check(is_equal_approx(m.BAG_CAP[m.BAG_FROM_OLD[old]],old_caps[old]),"old bag %d keeps capacity"%old)
 m.bag_lv=3;m.equipment.bags=[0,1,2,3];m.equipment.bag_progress=3
 var store=preload("res://addons/reservoir/save_store.gd")
 m._save_game();var d:Dictionary=store.read("user://save.json")
 check(int(d.get("bag_v",0))==2,"new save marks bag version")
 d["bag_v"]=1;d["bag_lv"]=4;d["equipment"]={"bags":[0,1,2,3,4],"bag_progress":4,"rods":[0,1]}
 store.write("user://save.json",d)
 m._load_game()
 check(m.bag_lv==7 and is_equal_approx(m.bag_cap(),12.0),"old 12kg box stays 12kg")
 check(m.equipment.bags==[0,2,3,5,7] and m.equipment.bag_progress==7,"old owned bags map to same capacities")
 m.audio_feedback.dispose();m.queue_free();await process_frame
 print("BAG_STEPS_VERIFY failures=",errors)
 quit(0 if errors.is_empty() else 1)
