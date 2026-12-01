extends SceneTree
## 낚시터 4곳의 현재 물 모습을 한 장씩 저장한다(미리보기용).
func _initialize():call_deferred("run")
func capture(m,out:String,name:String):
 for i in 3:
  m.queue_redraw();await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(out.path_join(name+".png"))
func run():
 var out:String=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(out)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS;root.content_scale_size=Vector2i(270,660);root.size=Vector2i(810,1980)
 var app=load("res://tests/valley_native_root.gd").new();root.add_child(app);await app._start()
 var m=app.box.get_child(0).get_child(0);m.development_preview=true;m.SET.music=0;m.SET.sfx=0;m.set_process(false);m.title_open=false;m.lesson_open=false;m.trans={};m.TUT.done=true;m.tip_t=0;m.S={"phase":"idle"}
 for r in 5:
  m.active_region=r;m._layout();m._switch_scene("fish");m.environment.elapsed=3;m.environment.set_hour(12)
  if r==4:
   var o=m.environment.office;o.lights.burst(1);o.lights.burst(2);o.lights.flick[3]=0.4
   for k in 4:o.update(0.1)
  await capture(m,out,"fish_region_%d"%r)
 m.audio_feedback.dispose();app.queue_free();await process_frame
 print("FISHING_WATER_PREVIEW");quit()
