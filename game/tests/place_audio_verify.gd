extends SceneTree
# 낚시터 환경음: 낚시터마다 다른 소리, 줄다리기 때 작아짐, 마을·타이틀·소리 끔에서는 멈춤
var failures: Array=[]
func check(ok: bool,label: String) -> void:
	if not ok:failures.append(label)
func _initialize() -> void:call_deferred("run")
func run() -> void:
	var m=load("res://main.gd").new();m.development_preview=true;m.SET.sfx=1.0;m.SET.music=0.65;root.add_child(m);await process_frame
	m.set_process(false);m.title_open=false;m.title_screen.leaving=false;m.TUT.done=true;m.scene="fish";m.S={"phase":"idle"}
	var a=m.audio_feedback;var lengths: Array=[]
	for area in 6:
		m.active_region=area
		for i in 80:a.update_place(m,0.05)
		check(a.place.playing and a.place_area==area and is_equal_approx(a.place_gain,1.0),"area %d plays"%area)
		check(a.place.stream.loop and absf(a.place.stream.get_length()-32.0)<.05,"area %d loops 32s"%area)
		check(a.place_song.playing and a.place_song.stream.loop and a.place_song.stream.get_length()>60.0,"area %d music"%area)
		lengths.append(a.place_song.stream.get_length())
	for i in 6:for j in range(i+1,6):check(absf(lengths[i]-lengths[j])>1.0,"six different songs")
	var loud: float=a.place.volume_db
	m.S.phase="fight"
	for i in 40:a.update_place(m,0.05)
	check(a.place.volume_db<loud-4.0,"ducks during the fight")
	m.S.phase="idle";m.scene="village"
	for i in 60:a.update_place(m,0.05)
	check(not a.place.playing and not a.place_song.playing,"stops in the village")
	m.scene="fish"
	for i in 60:a.update_place(m,0.05)
	check(a.place.playing,"comes back")
	m.SET.sfx=0.0
	for i in 60:a.update_place(m,0.05)
	check(not a.place.playing and a.place_song.playing,"ambience follows the sound setting")
	m.SET.sfx=1.0;m.SET.music=0.0
	for i in 60:a.update_place(m,0.05)
	check(a.place.playing and not a.place_song.playing,"music follows the music setting")
	a.dispose();m.queue_free();await process_frame
	print("PLACE_AUDIO_VERIFY failures=",failures);quit(0 if failures.is_empty() else 1)
