extends SceneTree
# 몸짓 규칙과 몸짓 도감: 모든 몸짓이 읽을 수 있는 전조를 거치고, 도감은 겨루는 중의 값을 건드리지 않는다
var failures:Array=[]
func check(ok:bool,label:String)->void:
	if not ok:failures.append(label);push_error(label)
func _initialize()->void:call_deferred("run")
func fresh(m,area:int,star:int=2,grade:int=0)->void:
	m.active_region=area;m.rod_lv=area;m.start_wait();m.S.sp=area*20+3;m.S.star=star;m.S.grade=grade;m.S.len=30.0;m.S.lf=1.0;m.start_fight();m.S.tut=false;m.S.dist=40.0;m.S.tension=30.0;m.holding=false;m.lesson_open=false
func run()->void:
	var m=load("res://main.gd").new();m.SET.sfx=0;m.SET.music=0;m.title_open=false;root.add_child(m);await process_frame;m.set_process(false);m.title_open=false;m.TUT.done=true;m.TUT.seen=m.BOOK_KEYS.duplicate();m.development_preview=true;m.trans={};m.lesson_open=false;m.SET.fight_hints=9
	var V=m.moves
	# 종류: 등급이 바꾸지 않고, 종마다 늘 같고, 뒤 낚시터에서는 스무 가지가 모두 나온다
	for area in 6:
		for star in 5:
			var book:Dictionary=V.vocabulary(area,area*20+7,star);check(book==V.vocabulary(area,area*20+7,star) and book.size()>=2,"stable vocabulary")
			for key in book:check(m.BOOK.DATA.has("tell" if key=="run" else key),"every move is taught "+key)
	# 낚시터마다 새 몸짓이 늘고, 첫 낚시터에는 다섯 가지뿐이다. 마지막 낚시터에서 모두 나온다
	var before_n:=0
	for area in 6:
		var n:int=V.vocabulary(area,area*20+19,4).size();var fresh_n:int=V.UNLOCK.values().filter(func(u):return u[0]==area).size()
		check(fresh_n>=2,"every water teaches something new %d"%area);check(n<=V.UNLOCK.values().filter(func(u):return u[0]<=area).size(),"later moves stay hidden %d"%area);before_n=n
	check(V.vocabulary(0,3,4).size()==5 and before_n==V.UNLOCK.values().filter(func(u):return u[0]<=5).size(),"five moves first, every move last")
	check(V.tier_of("run",0,0,0)==1 and V.tier_of("run",2,0,0)==2 and V.tier_of("run",4,0,0)==3 and V.tier_of("clone",5,0,0)==1 and V.tier_of("clone",5,4,4)==2,"tiers grow with the water")
	# 전조 → 동작 → 빈틈
	for area in [0,3,5]:
		for grade in [0,4]:
			for key in V.UNLOCK:
				fresh(m,area,4,grade);V.begin(m,key)
				if V.WARN.has(key):
					check(V.is_warning(m.S.beh) and m.S.bt>=V.FLOOR,"readable warning "+key);check(m.fight_telegraph.word(m)!="","spoken cue "+key)
					m.S.bt=0.0;V.finish(m)
				check(m.S.beh==key,"warning leads to its own action "+key)
				check(V.lesson_key(m.S.beh) in m.BOOK_KEYS,"lesson key "+key)
				var n:=0;var linked:bool=not m.S.combo.is_empty()
				while m.S.phase=="fight" and m.S.beh==key and n<700:
					m.holding=V.want(m.S)=="hold";m.S.tension=clampf(m.S.tension,5,70);m.S.slack=0.0;m.S.dist=clampf(m.S.dist,20,60);m.clock+=1.0/60;m.fclock+=1.0/60;m.update_fight(1.0/60);n+=1
				check(m.S.phase=="fight" and n<700,"action ends %s %s %d %s"%[key,m.S.phase,n,m.S.get("reason",m.S.get("fail",""))])
				if key!="feint" and not linked:check(m.S.beh in ["rest","tired"],"opening follows "+key)
	# 대응 판정: 직전에 뗄수록 높고, 못 떼면 기세가 꺾인다
	for part in [[0.1,2],[0.35,1],[0.6,0]]:
		fresh(m,2);V.begin(m,"run");m.holding=true;m.S.hand=true;var turns:=0
		while V.is_warning(m.S.beh) and turns<200:
			if m.S.bt<=part[0]:m.holding=false
			m.clock+=.01;m.update_fight(.01);turns+=1
		check(m.S.hits[part[1]]==1 and m.S.miss==0,"release tier %s"%part[0])
	fresh(m,2);m.S.mo=5;V.begin(m,"run");m.holding=true
	for i in 130:m.S.tension=20.0;m.update_fight(.01)
	check(m.S.miss==1 and m.S.mo==3,"late hand loses momentum")
	# 기세가 차면 지치고, 연타로 당긴다
	fresh(m,2);m.S.mo=V.MAX;V.open(m,1.0);check(m.S.beh=="tired","full momentum tires the fish");var d:float=m.S.dist
	for i in 5:V.on_press(m,true,Vector2(135,400))
	check(m.S.dist>d+1.0,"mashing pulls hard");m.S.bt=0.0;V.finish(m);check(m.S.mo==0 and m.S.beh=="swim","momentum spent")
	# 새 몸짓의 손
	fresh(m,2);V.act(m,"shake");m.update_fight(.01);V.on_press(m,true,Vector2(10 if m.S.shSide<0 else 260,400));check(m.S.shHit==1,"side tap");V.on_press(m,true,Vector2(135,400));check(m.S.shHit==1,"one answer per swing")
	fresh(m,2);V.act(m,"hop");m.S.hopT=V.hop_beats(m.S)[0]-.02;V.on_press(m,true,Vector2.ZERO);check(m.S.hopJ[0]==3,"landing tap")
	fresh(m,2);V.act(m,"sand");m.S.saT=m.S.saAt+.1;V.on_press(m,true,Vector2.ZERO);check(m.S.saTap==1 and m.S.hits[2]==1,"glint tap")
	fresh(m,2);V.act(m,"gather");m.holding=true
	for i in int(V.GATHER*100):m.S.tension=30.0;m.update_fight(.01)
	m.holding=false;m.update_fight(.01);check(m.S.hits[2]==1,"release at the burst")
	# 솜씨 보너스는 한 번만
	fresh(m,1);m.S.hits=[0,3,3];m.S.miss=0;m.S.len=30.0;var gold:int=m.gold;m.start_catch();var gain:int=m.gold-gold
	check(m.S.rank=="S" and gain==roundi(m.fish_price(m.S.sp,m.S.star,m.S.grade,m.S.lf)*V.RANKS.S) and gain>0,"skill bonus");m.start_catch();check(m.gold-gold==gain,"bonus once")
	fresh(m,1);m.S.tutFish=true;m.S.hits=[0,3,3];gold=m.gold;m.start_catch();check(m.gold==gold,"no bonus for the lesson fish")
	# 도감은 겨루는 값과 물고기 뽑기 난수를 그대로 둔다
	m.S={"phase":"idle","sp":6,"sentinel":"preserve"};m.fish_mouth=Vector2(99,111);m.holding=true;m.parts=[];var before:Dictionary=m.S.duplicate(true);gold=m.gold;var clock:float=m.clock;var water=m.WATER
	seed(745);var expected:float=randf();seed(745)
	for key in m.BOOK_KEYS: for tier in ([1,2,3] if m.BOOK.TIERS.has(key) else [1]):
		m.TUT.tiers={key:3};m.open_card(key,"book");m.book.tier=tier;m.holding=true;m.lesson_clock=0
		for i in 60:m.ui_clock=.4+i*.1;m.ui_commands=[];m.text_items=[];m._draw_lesson_card(0)
		check(m.S==before and m.gold==gold and m.holding and m.fish_mouth==Vector2(99,111) and m.clock==clock and m.WATER==water and m.parts.is_empty() and not m.ui_demo,"book never changes the fight "+key)
		check(m.ui_commands.size()>25,"book draws "+key)
	check(is_equal_approx(randf(),expected),"book preserves catch RNG")
	print("BODY_BOOK_TELEGRAPH_VERIFY failures=",failures)
	m.audio_feedback.dispose();m.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
