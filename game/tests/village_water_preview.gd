extends SceneTree
## 마을 물 미리보기: 시간 3장(카메라 0, 360)을 3배 크기로 저장한다.
var output:String
func _initialize():call_deferred('run')
func run():
 seed(131)
 output=OS.get_cmdline_user_args()[0];DirAccess.make_dir_recursive_absolute(output)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
 var ui:=CanvasLayer.new();ui.layer=10;root.add_child(ui)
 var txt:=Node2D.new();txt.set_script(load('res://text_layer.gd'));ui.add_child(txt)
 var m=load('res://main.gd').new();m.text_layer=txt;m.SET.music=0;m.SET.sfx=0;root.add_child(m);await process_frame;m.set_process(false)
 for k in [[0,0.46],[2,0.5],[2,1.23],[3,1.27],[2,1.5],[2,1.8]]:
  m.title_screen.elapsed=k[0]*4.6+k[1]-0.016;m.title_screen.update(m,0.016)
  for i in 3:
   m.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(output.path_join('title-%d-%d.png'%[k[0],int(k[1]*100)]))
 m.title_open=false;m.title_screen.leaving=false;m.title_screen.root.hide();m.lesson_open=false;m.guide.opened=false;m.mailbox.opened=false;m.trans={};m.TUT.done=true;m.tip_t=0
 root.content_scale_size=Vector2i(270,660);root.size=Vector2i(810,1980);await process_frame
 m.position=Vector2(m.ox,0)
 m._switch_scene('village');m.trans={};m.V.ferry_clock=8;m.V.visitors.motion_rng.seed=131
 for x in [0,360]:
  m.V.camera_x=x
  for frame in [0,3,6]:
   m.V.town_time=frame*1.0+2.0;m.V.ferry_clock=8
   for i in 3:
    m.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png(output.path_join('village-%d-%d.png'%[x,frame]))
 m.bag=[]
 for gg in 5: m.bag.append({"sp":gg%2,"grade":gg,"w":1.2,"len":20.0,"price":30})
 m.protection_tickets=3;m.bait=5
 m.market_open=true;m.market_sell=false
 for tb in ['fish','inventory','equipment']:
  m.inventory.tab=tb
  for i in 4:
   m.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(output.path_join('bag-%s.png'%tb))
 m.market_open=false;m.inventory.displayed=false
 m.mailbox.opened=true;m.mailbox.page=0
 for i in 4:
  m.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(output.path_join('mailbox.png'))
 m.mailbox.opened=false
 m.V.open_shop(m,'aqua')
 for k in [0,1,2]:
  m.ui_clock=1.0+k*1.1
  for i in 3:
   m.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(output.path_join('aquarium-%d.png'%k))
 for sk in ['harbor','work','up','forge','hall','museum','bait']:
  m.V.open_shop(m,sk)
  for i in 3:
   m.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(output.path_join('shop-%s.png'%sk))
 m.pet_hut={"c":{"b_hamster":1},"e":["b_hamster"],"l":"b_hamster","f":10,"s":0.0,"t":Time.get_unix_time_from_system()}
 m.V.open_shop(m,'pet');await process_frame
 m.V.hut.tab="plans";m.V.hut.plan_scroll=99999.0
 for i in 4:
  m.queue_redraw();m.V.hut.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(output.path_join('shop-plans.png'))
 m.V.open_shop(m,'aqua')
 m.gold=20000;m.spend_fx.update(m,0.0)
 m.spend_fx.btn=Rect2(137,508,116,32);m.spend_fx.tap_t=m.ui_clock;m.gold-=7500;m.spend_fx.update(m,0.0)
 var t0:float=m.ui_clock
 for a in [0.07,0.15,0.35,0.55,0.8]:
  m.ui_clock=t0+a
  for i in 2:
   m.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
  root.get_texture().get_image().save_png(output.path_join('spend-%d.png'%int(a*100)))
 m.gold=100;m.spend_fx.update(m,0.0);m.spend_fx.denies.append({'t0':m.ui_clock,'rect':Rect2(137,508,116,32),'cur':'gold'});m.ui_clock+=0.05
 for i in 2:
  m.queue_redraw();await process_frame;await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(output.path_join('spend-deny.png'))
 m.V.visitors.hide_all(m.V.res+m.V.locals);m.audio_feedback.dispose();m.queue_free();await process_frame
 print('VILLAGE_WATER_PREVIEW');quit()
