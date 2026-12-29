extends SceneTree
# 물고기 성격별 헤엄: 끊김 없이 이어지고, 가는 쪽을 보고, 성격마다 빠르기가 다르다. 쉬는 동안 수입이 앱 복귀 때도 들어온다.
const SWIM=preload("res://addons/reservoir/fish_swim.gd")
const BODY=preload("res://addons/reservoir/fish_body.gd")
var failures: Array=[]
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var m=load("res://main.gd").new();m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame;m.set_process(false);m.title_open=false
	check(SWIM.BY_SPECIES.length()==120 and range(120,160).all(func(sp):return SWIM.style_of(sp)==SWIM.style_of(m.CATALOG.base(sp))),"every species has a swimming style")
	var top: Array=[]
	var turns:=0;var minutes:=0.0
	for style in 8:
		var fastest:=0.0
		check(str(style) in SWIM.BY_SPECIES,"style %d used"%style)
		for v in SWIM.VARIANTS:
			var k: Dictionary=SWIM.track(style,v);var period: float=k.period;var hidden:=0.0;var away:=0.0
			check(period>20 and period<240,"loop length %d:%d %.1f"%[style,v,period])
			for s in k.moves: turns+=int(s[5]!=s[6])
			minutes+=period/60
			var last: Vector3=SWIM.pose(style,v,0)
			for n in range(1,int(period*60)+60):
				var p: Vector3=SWIM.pose(style,v,n/60.0);var out: bool=p.x<-0.5 or p.x>1.5
				hidden=hidden+1/60.0 if out else 0.0;away=maxf(away,hidden)
				if absf(p.y)>0.6: check(false,"height in range %d:%d %.2f"%[style,v,p.y]);break
				# 거리·높이·방향은 틀 뒤에 숨었을 때만 바뀐다
				if not out and (absf(p.x-last.x)>0.06 or absf(p.y-last.y)>0.06): check(false,"no jump %d:%d"%[style,v]);break
				if not out and absf(p.x-last.x)>0.0006 and signf(p.x-last.x)!=signf(p.z): check(false,"faces travel direction %d:%d"%[style,v]);break
				fastest=maxf(fastest,absf(p.x-last.x)*60);last=p
			check(away<4.0,"hidden only briefly %d:%d %.1f"%[style,v,away])
		top.append(fastest)
	print("visible turns per fish minute %.2f"%(turns/minutes));check(turns>0 and turns/minutes<0.5,"turning in sight is rare")
	# 몸짓: 120종 모두 매 순간 이어지고, 머리가 앞서고, 돌아설 때도 납작해지지 않고, 꼬리가 눈에 띄게 움직인다
	check(BODY.BY_SPECIES.length()==120,"every species has a body motion")
	var seen: Dictionary={};var size:=Vector2(32,16)
	for sp in 120:
		var v: int=sp%SWIM.VARIANTS;var style: int=SWIM.style_of(sp);var k: Dictionary=SWIM.track(style,v);var old:=PackedVector2Array();var thin:=9.0;var jerk:=0.0;var low:=99.0;var high:=-99.0
		for act in BODY.plan(style,v): seen[act]=true
		for n in int(minf(k.period,40)*60):
			var t: float=20+n/60.0;var now: Dictionary=BODY.shape(sp,v,t,size,Vector2(104,223),60.0);var mid: PackedVector2Array=now.points.slice(now.cuts+1,now.cuts*2+2);var x: float=SWIM.pose(style,v,t).x
			if x<-0.45 or x>1.45: old.clear();continue
			var lo:=99.0;var hi:=-99.0
			for j in mid.size():
				lo=minf(lo,now.spine[j].x);hi=maxf(hi,now.spine[j].x)
				if old.size()==mid.size(): jerk=maxf(jerk,mid[j].distance_to(old[j]))
			if now.folded: hi+=size.y*0.5   # 정면을 볼 때는 두께가 있다
			thin=minf(thin,(hi-lo)/size.x);old=mid.duplicate()
			var face: float=SWIM.pose(style,v,t).z
			if absf(face)==1.0 and not now.folded:
				low=minf(low,mid[0].y-mid[9].y);high=maxf(high,mid[0].y-mid[9].y)
		check(jerk<7.0 and thin>0.15,"body flows %d jerk %.1f thin %.2f"%[sp,jerk,thin])
		check(high-low>3.0,"tail visibly moves %d %.1f"%[sp,high-low])
	check(BODY.VOLUME.SPECIES==120 and BODY.bulk(m,159)[0].size()==BODY.bulk(m,59)[0].size() and BODY.bulk(m,119)[0].size()==(BODY.VOLUME.NX+1)*(BODY.VOLUME.NY+1),"every species has a thickness")
	for act in BODY.ACT_TIME.size(): check(seen.has(act),"every antic appears %d"%act)
	print("top speed (tank widths/s) ",top.map(func(x):return snappedf(x,0.01)))
	check(top[SWIM.DART]>top[SWIM.SWIM]*3 and top[SWIM.SWIM]>top[SWIM.CRUISE]*1.5 and top[SWIM.ZIG]>top[SWIM.SWIM]*1.8,"styles differ clearly in speed")
	# 저장에 남긴 분당 수입으로 위젯이 계산한 금액 = 다시 켰을 때 들어오는 금액
	var store=load("res://addons/reservoir/save_store.gd")
	m.progress_loaded=true;m.development_preview=false;m.gold=1000;m.aqua=[{"sp":8,"star":1,"grade":1,"len":63.0,"w":0.3,"price":50000},null,null]
	check(m._save_game(),"save");var d: Dictionary=store.read("user://save.json")
	check(is_equal_approx(d.aqua_idle.rate,m.aqua_rate()) and int(d.aqua_idle.seconds)==10800,"save tells widget the idle rate")
	for hours in [1.0,5.0]:
		d.time=Time.get_unix_time_from_system()-hours*3600;store.write("user://save.json",d);m._load_game()
		check(absi(m.gold-1000-int(d.aqua_idle.rate*minf(hours*3600,d.aqua_idle.seconds)/60))<=1,"widget amount equals reload income %s"%hours)
	# 앱을 내렸다가 돌아오기
	m._notification(Node.NOTIFICATION_APPLICATION_PAUSED);m.paused_at-=7200;var before: int=m.gold
	m._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(absi(m.gold-before-int(m.aqua_rate()*120))<=1 and m.gold>before,"resume pays two idle hours")
	check(int(store.read("user://save.json").gold)==m.gold,"resume income saved")
	var paid: int=m.gold;m._notification(Node.NOTIFICATION_APPLICATION_RESUMED);check(m.gold==paid,"resume pays once")
	print("AQUARIUM_SWIM_VERIFY failures=",failures)
	m.audio_feedback.dispose();m.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
