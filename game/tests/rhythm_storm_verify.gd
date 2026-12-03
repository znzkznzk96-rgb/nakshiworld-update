extends SceneTree
var failures: Array=[]
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func prepare(m) -> void:
	m.active_region=3;m.start_wait();m.S.star=2;m.S.sp=60+15;m.S.grade=0;m.start_fight()
	m.S.tut=false;m.S.lesson="";m.S.dist=20.0;m.S.tension=40.0;m.S.slack=0.0;m.S.noise=1.0;m.holding=false;m.S.chaos=0.0;m.S.progress_bonus_factor=1.0
	m.rhythm.start_storm(m)
func step(m,dt: float) -> void:
	m.clock+=dt;m.update_fight(dt)
func run(rate:float=7.0) -> void:
	var m=load("res://main.gd").new();m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame;m.set_process(false);m.development_preview=true;m.TUT.done=true;m.title_open=false
	var R=m.rhythm;var dt:=1.0/60.0
	# 초당 7회 연타 → 성공
	prepare(m);check(m.S.beh=="storm","storm starts");var d0:float=m.S.dist;var nxt:float=R.STORM_LEAD;var taps:=0
	for f in 400:
		if m.S.beh!="storm":break
		var e:float=R.STORM_TOTAL-float(m.S.bt)
		if e>=nxt:nxt+=1.0/rate;taps+=1;m.holding=false;R.on_press(m,true)
		step(m,dt);m.holding=true
	check(m.S.stormDone and m.S.stormG>=1.0,"7/s mashing fills the gauge, G="+str(m.S.stormG))
	check(m.S.stormBest>=10,"combo builds: "+str(m.S.stormBest))
	check(m.S.dist>d0+8.0,"success adds progress")
	var ok_tension:float=m.S.tension
	# 연타 없음 → 실패
	prepare(m);m.S.tension=40.0;m.holding=true
	for f in 400:
		if m.S.beh!="storm":break
		step(m,dt)
	check(m.S.stormDone and m.S.stormG<1.0,"no taps fail")
	check(m.S.tension>ok_tension+10.0,"failure leaves tension higher")
	# 느린 연타(2/s)는 게이지가 안 참
	prepare(m);nxt=R.STORM_LEAD
	for f in 400:
		if m.S.beh!="storm":break
		var e:float=R.STORM_TOTAL-float(m.S.bt)
		if e>=nxt:nxt+=0.5;m.holding=false;R.on_press(m,true)
		step(m,dt);m.holding=true
	check(m.S.stormG<1.0 and not m.S.stormDone or m.S.stormG<1.0,"slow taps do not fill")
	m.audio_feedback.dispose();m.queue_free();await process_frame
	print("RHYTHM_STORM_VERIFY failures=",failures);quit(1 if failures else 0)
