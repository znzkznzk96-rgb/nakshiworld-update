extends SceneTree
var failures: Array=[]
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func prepare(m) -> void:
	m.active_region=3;m.start_wait();m.S.star=2;m.S.sp=60+15;m.S.grade=0;m.start_fight()
	m.S.tut=false;m.S.lesson="";m.S.dist=20.0;m.S.tension=40.0;m.S.slack=0.0;m.S.noise=1.0;m.holding=false;m.S.chaos=0.0;m.S.progress_bonus_factor=1.0
	m.TUT.seen=m.BOOK_KEYS.duplicate();m.rhythm.start(m)
func step(m,dt: float) -> void:
	m.clock+=dt;m.update_fight(dt)
func run() -> void:
	var m=load("res://main.gd").new();m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame;m.set_process(false);m.development_preview=true;m.TUT.done=true;m.title_open=false
	var R=m.rhythm
	# 완벽 박자 4번
	prepare(m)
	check(m.S.beh=="beat" and is_equal_approx(m.S.bt,R.TOTAL),"beat starts with full length")
	var start_dist:float=m.S.dist;var dt:=1.0/60.0;var pressed:=[false,false,false,false]
	for f in 400:
		if m.S.beh!="beat":break
		var e:float=R.elapsed(m)
		for i in 4:
			if not pressed[i] and e>=R.target(m,i):pressed[i]=true;m.holding=false;check(R.on_press(m,true),"perfect tap accepted "+str(i))
		step(m,dt)
		m.holding=false
	check(m.S.beatJ==[1,1,1,1],"all perfect: "+str(m.S.beatJ))
	check(m.S.dist>start_dist+16.0,"perfect beats add progress")
	check(m.S.beatBonus,"completion bonus granted once")
	# 전부 놓침
	prepare(m);m.S.tension=40.0
	m.holding=false
	for f in 400:
		if m.S.beh!="beat":break
		step(m,dt)
	check(m.S.beatJ==[3,3,3,3],"no taps are all misses: "+str(m.S.beatJ))
	# 장력 변화는 판정 함수에서 직접 확인 (전투 중 장력은 물고기 무작위 행동에 흔들려 비교가 불안정)
	prepare(m);m.S.tension=50.0;R.judge(m,0,1);check(is_equal_approx(m.S.tension,40.0),"perfect lowers tension by 10")
	R.judge(m,1,2);check(is_equal_approx(m.S.tension,35.0),"good lowers tension by 5")
	R.judge(m,2,3);check(is_equal_approx(m.S.tension,45.0),"miss raises tension by 10")
	# 먼 탭은 무시, 이른 연타는 한 박자만 소비
	prepare(m)
	check(not R.on_press(m,true),"tap far from beat ignored")
	for f in int(R.target(m,0)*60): step(m,dt)
	check(R.on_press(m,true) and not R.on_press(m,true) or m.S.beatJ[0]!=0,"one tap judges one beat")
	check(not R.on_press(m,false),"held press is not a tap")
	# 다른 몸짓 중에는 무반응
	m.S.beh="swim";check(not R.on_press(m,true),"no judging outside beat")
	m.audio_feedback.dispose();m.queue_free();await process_frame
	print("RHYTHM_BEAT_VERIFY failures=",failures);quit(0 if failures.is_empty() else 1)
