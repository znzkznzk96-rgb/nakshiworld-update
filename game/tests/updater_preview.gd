extends SceneTree
var failures:Array=[]
func _initialize()->void:call_deferred("run")
func run()->void:
 var out:String=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(out)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
 var m=load("res://root.gd").new();m.preview_only=true;m.started=true;root.add_child(m);await process_frame;m.set_process(false);m.http=HTTPRequest.new();m.add_child(m.http)
 for h in [480,660,740]:
  root.content_scale_size=Vector2i(270,h);root.size=Vector2i(540,h*2);await process_frame
  for phase in ["checking","download"]:
   m.update_phase=phase;m.status="업데이트 확인 중…" if phase=="checking" else "새 버전 1.18 받는 중…";m.total_bytes=650541;m.received_bytes=487905;m.progress=.75;m.animation_time=1.2;m.queue_redraw();await process_frame;await process_frame;await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(out.path_join("%s-h%d.png"%[phase,h]))
  if h==660:
   for part in [["loading",1.0],["download",.2],["ready",1.0]]:
    m.update_phase=part[0];m.status="최신 버전입니다 · 곧 시작합니다";m.want_name="2.35";m.total_bytes=7100000;m.received_bytes=int(7100000*part[1]);m.progress=part[1];m.shown_bar=m._bar_target();m.fetching=part[0]=="download";m.wait_deadline_msec=0
    for i in 60:m._process(1.0/30);await process_frame
    m.queue_redraw();await process_frame;await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(out.path_join("boot-%s.png"%part[0]))
 # 게임이 켜진 뒤의 알림: 받는 동안 맨 위 왼쪽, 다 되면 잠깐 크게
 m.hide();var u=preload("res://boot/updater.gd").new();u.font=m.font;u.label="2.42";u.need=7100000;u.got=4402000;root.add_child(u);u.set_process(false)
 for step in [["get",0.0],["ready",3.0],["ready",9.0]]:
  u.state=step[0];u.shown=step[1];u.queue_redraw();await process_frame;await RenderingServer.frame_post_draw;root.get_texture().get_image().save_png(out.path_join("notice-%s-%d.png"%[step[0],int(step[1])]))
 u.queue_free()
 print("UPDATER_PREVIEW failures=",failures);m.queue_free();await process_frame;quit()
