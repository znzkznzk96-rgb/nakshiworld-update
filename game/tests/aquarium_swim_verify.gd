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
	check(SWIM.BY_SPECIES.length()==m.FISH_NAME.size(),"every species has a swimming style")
	var top: Array=[]
	for style in 8:
		var fastest:=0.0
		check(str(style) in SWIM.BY_SPECIES,"style %d used"%style)
		for v in SWIM.VARIANTS:
			var period: float=SWIM.track(style,v).period
			check(period>8 and period<150,"loop length %d:%d %.1f"%[style,v,period])
			check(SWIM.pose(style,v,0).distance_to(SWIM.pose(style,v,period-0.0001))<0.02,"loop closes %d:%d"%[style,v])
			var last: Vector3=SWIM.pose(style,v,0)
			for n in range(1,int(period*60)):
				var p: Vector3=SWIM.pose(style,v,n/60.0)
				if p.x<-0.001 or p.x>1.001 or absf(p.y)>0.35: check(false,"inside glass %d:%d"%[style,v]);break
				if absf(p.x-last.x)>0.06 or absf(p.y-last.y)>0.06: check(false,"no jump %d:%d"%[style,v]);break
				if absf(p.x-last.x)>0.0005 and signf(p.x-last.x)!=signf(p.z): check(false,"faces travel direction %d:%d"%[style,v]);break
				fastest=maxf(fastest,absf(p.x-last.x)*60);last=p
		top.append(fastest)
	# 몸짓: 120종 모두 매 순간 이어지고, 머리가 앞서고, 돌아설 때도 납작해지지 않고, 꼬리가 눈에 띄게 움직인다
	check(BODY.BY_SPECIES.length()==m.FISH_NAME.size(),"every species has a body motion")
	var seen: Dictionary={};var size:=Vector2(32,16)
	for sp in 120:
		var v: int=sp%SWIM.VARIANTS;var style: int=SWIM.style_of(sp);var k: Dictionary=SWIM.track(style,v);var old:=PackedVector2Array();var thin:=9.0;var jerk:=0.0;var low:=99.0;var high:=-99.0
		for act in BODY.plan(style,v): seen[act]=true
		for n in int(minf(k.period,40)*60):
			var t: float=20+n/60.0;var now: Dictionary=BODY.shape(sp,v,t,size,Vector2(104,223),60.0);var mid: PackedVector2Array=now.points.slice(BODY.CUTS+1,BODY.CUTS*2+2)
			var lo:=99.0;var hi:=-99.0
			for j in mid.size():
				lo=minf(lo,now.spine[j].x);hi=maxf(hi,now.spine[j].x)
				if not old.is_empty(): jerk=maxf(jerk,mid[j].distance_to(old[j]))
			thin=minf(thin,(hi-lo)/size.x);old=mid.duplicate()
			var face: float=SWIM.pose(style,v,t).z
			if absf(face)==1.0 and not now.folded:
				low=minf(low,mid[0].y-mid[9].y);high=maxf(high,mid[0].y-mid[9].y)
		check(jerk<7.0 and thin>0.15,"body flows %d jerk %.1f thin %.2f"%[sp,jerk,thin])
		check(high-low>3.0,"tail visibly moves %d %.1f"%[sp,high-low])
	for act in BODY.ACT_TIME.size(): check(seen.has(act),"every antic appears %d"%act)
	print("top speed (tank widths/s) ",top.map(func(x):return snappedf(x,0.01)))
	check(top[SWIM.DART]>top[SWIM.SWIM]*3 and top[SWIM.SWIM]>top[SWIM.CRUISE]*1.5 and top[SWIM.ZIG]>top[SWIM.SWIM]*2,"styles differ clearly in speed")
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
