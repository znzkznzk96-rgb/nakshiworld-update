extends SceneTree
var failures=[]
func check(ok,label):
 if not ok:failures.append(label);push_error(label)
func _initialize():call_deferred("run")
func run():
 var m=load("res://main.gd").new();m.development_preview=true;m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame;m.set_process(false)
 m.title_open=false;m.lesson_open=false;m.trans={};m.active_region=1;m._layout();m._switch_scene("fish")
 var v=m.environment.valley
 # 새 계곡 배경에는 거꾸로 폭포·사슴·물고기 장식이 없다
 check(v.layers.has("life") and not v.layers.has("reverse_waterfall") and v.sea_surface!=null,"wildlife and water reflection on the new plate, no waterfall")
 check((v.land.texture.get_size()/v.SOURCE).distance_to(Vector2.ONE*0.38034)<0.002,"valley art keeps the layout proportions")
 for h in [480,540,660]:
  root.content_scale_size=Vector2i(270,h);await process_frame;m._layout()
  check(v.map_rect.has_area(),"valid plate coordinate mapping")
  check(absf(m.WATER-h*v.WATER_TARGET)<=1.0,"water line at target height %d"%h)
  check(v.map_rect.position.y<=0.5 and v.map_rect.end.y>=h-0.5,"plate covers viewport %d"%h)
 m.active_region=0;m._layout();m.environment.show_scene(true);check(not v.root.visible,"valley hidden outside valley")
 m.audio_feedback.dispose();m.queue_free();await process_frame
 print("VALLEY094_VERIFY failures=",failures);quit(0 if failures.is_empty() else 1)
