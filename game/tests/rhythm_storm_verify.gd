extends SceneTree
# 폭풍 연타 로직만 결정적으로 검증한다 (전투 무작위 행동과 분리: bt를 직접 줄이고 rhythm.update/on_press만 호출)
var failures: Array=[]
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func prepare(m) -> void:
	m.active_region=3;m.start_wait();m.S.star=2;m.S.sp=60+15;m.S.grade=0;m.start_fight()
	m.S.tut=false;m.S.lesson="";m.S.dist=20.0;m.S.tension=40.0;m.holding=false;m.S.progress_bonus_factor=1.0
	m.TUT.seen=m.BOOK_KEYS.duplicate();m.rhythm.start_storm(m)
func play(m,rate: float) -> void:
	var R=m.rhythm;var dt:=1.0/60.0;var nxt:float=R.STORM_LEAD
	for f in 400:
		if float(m.S.bt)<=0.0 or m.S.beh!="storm":break
		var e:float=R.STORM_TOTAL-float(m.S.bt)
		if rate>0.0 and e>=nxt:nxt+=1.0/rate;R.on_press(m,true)
		m.clock+=dt;m.S.bt-=dt;R.update(m)
func run() -> void:
	var m=load("res://main.gd").new();m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame;m.set_process(false);m.development_preview=true;m.TUT.done=true;m.title_open=false
	var R=m.rhythm
	prepare(m);check(m.S.beh=="storm","storm starts");check(m.msg=="연타!","short keyword bubble")
	var d0:float=m.S.dist;var t0:float=m.S.tension
	play(m,7.0)
	check(m.S.stormDone and m.S.stormG>=1.0,"7/s mashing fills the gauge, G="+str(m.S.stormG))
	check(m.S.stormBest>=10,"combo builds: "+str(m.S.stormBest))
	check(m.S.dist>d0+8.0,"success adds progress")
	check(m.S.tension<t0-15.0,"success lowers tension")
	prepare(m);t0=m.S.tension;play(m,0.0)
	check(m.S.stormDone and m.S.stormG<1.0,"no taps fail")
	check(is_equal_approx(m.S.tension,t0+8.0),"failure adds exactly 8 tension, got "+str(m.S.tension-t0))
	prepare(m);play(m,2.0)
	check(m.S.stormG<1.0,"slow taps do not fill")
	# 콤보 끊김: 0.5초 이내면 이어지고 넘기면 1부터
	prepare(m);m.S.bt=R.STORM_TOTAL-R.STORM_LEAD-0.01;m.clock+=0.0
	R.on_press(m,true);m.clock+=0.45;R.on_press(m,true);check(m.S.stormCombo==2,"0.45s gap keeps combo")
	m.clock+=0.55;R.on_press(m,true);check(m.S.stormCombo==1,"0.55s gap resets combo")
	m.audio_feedback.dispose();m.queue_free();await process_frame
	print("RHYTHM_STORM_VERIFY failures=",failures);quit(1 if failures else 0)
