extends SceneTree
var failures: Array=[]
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func fight(m,star:int):
	m.rod_lv=5;m.forge_lv=20;m.active_region=4
	m.S={"sp":90,"star":star,"grade":0,"lf":1.0,"judge":"GREAT","tutFish":false};m.clock=0;m.start_fight();m.S.tut=false;m.S.lesson="";m.holding=true
func run() -> void:
	var m=load("res://main.gd").new();m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame;m.set_process(false);m.TUT.done=true
	var FX=load("res://addons/reservoir/fail_fx.gd")
	for k in ["snap","tear","shake","unhook","early","bait"]: check(FX.length(k)>0.0,"length "+k)
	check(FX.length("")==0.0,"no kind no delay")
	fight(m,1);m.S.beh="run";m.S.bt=9.0;m.S.tension=100.0;m.update_fight(0.05)
	check(m.S.phase=="fail" and m.S.failKind=="snap","star2 snap kind")
	fight(m,3);m.S.beh="run";m.S.bt=9.0;m.S.tension=100.0;m.update_fight(0.05)
	check(m.S.phase=="fail" and m.S.failKind=="tear","star4 tear kind")
	fight(m,1);m.S.beh="jump";m.S.bt=9.0;m.S.jumpT=0.5;m.S.tension=130.0;m.update_fight(0.05)
	check(m.S.phase=="fail" and m.S.failKind=="shake","jump shake kind")
	fight(m,1);m.S.beh="swim";m.S.bt=9.0;m.holding=false;m.S.slack=5.0;m.update_fight(0.05)
	check(m.S.phase=="fail" and m.S.failKind=="unhook","slack unhook kind")
	check(float(m.S.failFx)==FX.length("unhook"),"fx delay stored")
	m.S.t=0.2;m._draw_failure();check(m.result_rect==Rect2(),"panel hidden while effect plays")
	m.queue_free();await process_frame
	print("FAIL_FX_VERIFY failures=",failures);quit(0 if failures.is_empty() else 1)
