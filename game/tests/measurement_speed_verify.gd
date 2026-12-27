extends SceneTree
var failures: Array = []
func check(ok: bool, label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var m=load("res://main.gd").new();m.SET.sfx=0;m.SET.music=0;root.add_child(m)
	await process_frame
	m.set_process(false);m.development_preview=true;m.title_open=false;m.TUT.done=true
	for record in [false,true]:
		m.bait=10;m.start_wait();m.S.sp=1;m.S.star=0;m.S.grade=1;m.S.len=25.0;m.S.lf=1.0
		m.REC[m.fish_key(1)]=0.0 if record else 30.0
		m.start_catch()
		var count_before: Array=m.fish_counts(1).duplicate()
		check(m.S.newRec==record,"record fixture")
		check(is_equal_approx(m.S.netEnd,2.68),"landing duration unchanged")
		check(is_equal_approx(m.S.catchEnd-m.S.netEnd,2.5 if record else 1.9),"result timing")
		var run: Array=m.catch_show.MEASURE.RUN[2]
		m.S.t=m.S.netEnd+(run[0]+run[1])*0.5;m.text_items=[];m.ui_commands=[];m.catch_show.draw_measure(m)
		check(m.text_items.any(func(it):return str(it[2]).begins_with("12.5cm")),"half sweep halfway through the run")
		await process_frame;m.S.t=m.S.netEnd+1.0;m.text_items=[];m.ui_commands=[];m.catch_show.draw_measure(m)
		check(m.text_items.any(func(it):return str(it[2]).begins_with("25.0cm")),"full sweep at 1s")
		m.S.t=m.S.catchEnd-.01;m.update_catch(0)
		await process_frame;m.text_items=[];m.catch_show.draw_measure(m)
		check(not m.text_items.is_empty(),"card stays until the result, no empty screen")
		check(m.S.phase=="catch","does not finish early")
		m.update_catch(.02)
		check(m.S.phase=="result" and m.S.ok,"finishes successfully")
		await process_frame;m.result_t=1.2;m.catch_show.draw_card(m)
		check(m.catch_show.heard.has("ribbon")==record,"new record cue only for a record")
		check(m.fish_counts(1)==count_before,"timing does not duplicate catch records")
	# 빨리 넘기기: 두드리던 탭은 무시하고, 두 번에 나눠 넘어가며, 이어지는 탭이 놓아주기에 닿지 않는다
	m.bait=10;m.start_wait();m.S.sp=1;m.S.star=0;m.S.grade=3;m.S.len=25.0;m.S.lf=1.0;m.REC[m.fish_key(1)]=0.0;m.start_catch()
	m.S.t=0.3;m.press(Vector2(135,400));check(m.S.phase=="catch" and m.S.t<1.0,"tap right after the fight is ignored")
	m.S.t=0.6;m.press(Vector2(135,400));check(is_equal_approx(m.S.t,m.S.netEnd),"first tap jumps to the ruler")
	m.press(Vector2(135,400));check(m.S.phase=="catch","fast second tap does not skip the ruler")
	m.S.t=m.S.netEnd+0.45;m.press(Vector2(135,400));check(m.S.phase=="result","second tap opens the result")
	m.ui_rects={"rel":Rect2(0,0,270,660)};m.press(Vector2(135,400));check(m.S.phase=="result","fast tap cannot release the fish")
	m.result_t=0.5;m.press(Vector2(135,400));check(m.S.phase=="result" and is_equal_approx(m.result_t,m.catch_show.CARD.intro(m)),"a tap during the legend scene jumps to the card")
	m.result_t+=0.5;m.press(Vector2(135,400));check(m.S.phase=="idle","buttons work after a moment")
	m.audio_feedback.dispose();m.queue_free();await process_frame
	print("MEASUREMENT_SPEED_VERIFY failures=",failures);quit(0 if failures.is_empty() else 1)
