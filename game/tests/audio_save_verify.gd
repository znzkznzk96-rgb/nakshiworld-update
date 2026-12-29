extends SceneTree
var failures: Array=[]
func check(value: bool,label: String) -> void:
	if not value: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var early=load("res://main.gd").new()
	var initial_path := "user://save.json"
	var fixture := FileAccess.open(initial_path,FileAccess.WRITE)
	fixture.store_string('{"gold":1234,"souls":19}');fixture.close()
	early._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(JSON.parse_string(FileAccess.get_file_as_string(initial_path)).gold==1234,"pause before initial load preserves previous game")
	early.free()
	var m=load("res://main.gd").new();m.SET.sfx=0;m.SET.music=0;m.title_open=false;root.add_child(m);await process_frame;m.set_process(false)
	m.audio_feedback.stop_all();m.title_open=false;m.SET.sfx=0;m.SET.music=0;m.SET.vib=false
	var store=load("res://addons/reservoir/save_store.gd")
	check(store.write("user://transaction_test.json",{"gold":50}),"first atomic save")
	check(store.write("user://transaction_test.json",{"gold":25}),"second atomic save")
	check(store.read("user://transaction_test.json").gold==25,"latest committed save wins")
	DirAccess.remove_absolute("user://transaction_test.json")
	check(store.read("user://transaction_test.json").gold==50,"missing primary recovers backup")
	check(not store.write("user://absent_directory/save.json",{}),"write failure detected")
	m.gold=10000;m.souls=10000;m.rod_lv=0;m.rod_enh[0]=0;m.equipment.rod_equipped=true
	check(m.V.enhancement.start(m,1.0),"forced failed enhancement starts")
	var paid: int=m.gold;var level: int=m.forge_lv
	m.gold=0;m.forge_pending={};m._load_game()
	check(m.gold==paid and m.forge_lv==level and not m.forge_pending.success,"failure/cost persisted before animation")
	var saved: Dictionary=store.read("user://save.json")
	saved.boat_lv=0;saved.aqua=[{"price":500.0},null,null];saved.time=Time.get_unix_time_from_system()-3600
	store.write("user://save.json",saved);m._load_game();var settled: int=m.gold;m._load_game()
	check(settled-int(saved.gold)==30,"one offline hour pays two thirds of former 45")
	check(m.gold==settled,"offline reward cannot repeat on reload")
	check(is_equal_approx(m.aqua_rate(),0.5),"base aquarium rate reduced to two thirds")
	# Isolated save timestamps exercise the actual offline settlement path.
	for hours in [0.0,2.0,3.0,4.0,8.0,12.0,-1.0]:
		saved.gold=10000;saved.boat_lv=0;saved.aqua=[{"price":500.0},null,null]
		saved.pond_base=30.0;saved.pond_cap_lv=6;saved.pond_overflow=0;saved.pond_regen_lv=0;saved.pond_stock=0.0
		saved.time=Time.get_unix_time_from_system()-hours*3600.0
		store.write("user://save.json",saved);m._load_game()
		var expected_income:int=int(clampf(hours,0,3)*30)
		check(m.gold==10000+expected_income,"offline income capped3h at %s hours"%hours)
		check(absf(m.pond_stock-minf(130.0,maxf(0,hours)*60.0))<.1,"pond recovery remains8h independent of income cap at %s"%hours)
		var paid_once:int=m.gold;m._load_game()
		check(m.gold==paid_once,"repeat reload never duplicates capped income at %s"%hours)
	m.gold=settled
	m.boat_lv=6
	check(is_equal_approx(m.V.multiplier(m),5.25) and is_equal_approx(m.aqua_rate(),2.625),"maximum visitor multiplier remains unchanged")
	m.boat_lv=0
	m.settings_open=true;m.set_view="main";m.reset_confirm=false;m._draw_settings()
	m._settings_press(m.set_rects.reset.get_center());check(m.reset_confirm,"reset requires confirmation")
	m._draw_settings();m._settings_press(m.set_rects.no.get_center());check(not m.reset_confirm and m.gold==settled,"no preserves progress")
	m.SET.sfx=1.0
	for key in m.audio_feedback.PATTERNS:
		m.audio_feedback.action(m,key);await create_timer(0.06).timeout;m.audio_feedback.stop_all();await process_frame
	var expected_sounds:Array=["water","swim","bubbles","splash","rain","click","hook","catch","record","snap","hammer","reel","thunder","tension","cast","village","gull1","gull2","horn","unlock_chain_pull","unlock_latch","unlock_chain_release"]+["music","sea","arrive","thunder1","thunder2","thunder3","rumble1","rumble2","giant1","giant2","deep1","deep2"].map(func(x):return "title_"+x)
	expected_sounds.append_array(["forge_light","forge_medium","forge_heavy","forge_success","forge_failure"])
	expected_sounds.append_array(["siren","surge","bless","tear","blackout","eclipse"].map(func(x):return "sky_"+x)+["rush","chomp","swallow","whale","awaken","chest","paw","golden"].map(func(x):return "tw_"+x))
	expected_sounds.append_array(["spend_coin_1","spend_coin_2","spend_coin_3","spend_done","spend_deny"])
	expected_sounds.append_array(["hit","slash","heavy","shot","throw","zap","splash","guard","heal","charge","roar","break","cast","cut","step","wave","win"].map(func(x):return "ex_"+x))
	expected_sounds.append_array(["shop_open","shop_close","shop_slip"]+["page","unfold","stamp","tick","pack","pin","gear"].map(func(x):return "ui_"+x))
	expected_sounds.append_array(["slap_s","slap_m","slap_l","flop","tape","latch","gate","line","stamp","crack","lens","wash","pillar","night","crystal","plate","star","pop","skip","reel","meteor","seal","ribbon","gift","plop","thud","back","thunder","glass","hole","lamp"].map(func(x):return "cs_"+x))
	expected_sounds.append_array(["dia_bell","dia_ping"])
	check(m.audio_feedback.streams.size()==expected_sounds.size(),"all named sound resources imported")
	for key in expected_sounds:check(m.audio_feedback.streams.get(key) is AudioStream,"valid imported sound "+key)
	check(m.audio_feedback.music.stream.loop and m.audio_feedback.rain.stream.loop,"title seamless loops enabled")
	m.audio_feedback.suspended=true;m.audio_feedback.sound(m,"thunder");check(m.audio_feedback.pool.all(func(p):return not p.playing),"background audio blocked")
	m.audio_feedback.suspended=false;m.SET.sfx=0
	m.scene="village";m.title_screen.leaving=false;m.settings_open=false;m.SET.music=1.0;m.SET.sfx=1.0
	var af=m.audio_feedback
	af.update_village(m,0.0);af.gull_timer=0.0;af.horn_timer=60.0;af.update_village(m,1.0)
	check(af.village_music.playing and af.village_music.stream.loop,"village music loops")
	check(af.village_fx.playing and af.village_fx.stream in [af.streams.gull1,af.streams.gull2],"village seagull trigger")
	await create_timer(0.08).timeout;af.village_fx.stop();af.horn_timer=0.0;af.update_village(m,0.1)
	check(af.village_horn.playing and af.village_horn.stream==af.streams.horn,"village horn trigger")
	await create_timer(0.08).timeout;m.scene="fishing";af.update_village(m,1.0)
	check(not af.village_music.playing and not af.village_fx.playing and not af.village_horn.playing,"village sounds stop on scene exit")
	m.scene="village";m.SET.music=0.0;m.SET.sfx=0.0;af.update_village(m,1.0)
	check(not af.village_music.playing and not af.village_fx.playing and not af.village_horn.playing,"village sound respects mute")
	check(af.streams.click!=af.streams.water,"UI and water use different streams")
	var critical_cases:Array=load("res://tests/critical_transaction_cases.gd").new().run_with(m)
	for result in critical_cases:
		check(result.memory_unchanged and result.disk_unchanged,"real write failure rolls back "+result.case)
		if result.reported_result is bool:check(not result.reported_result,"failed transaction reports failure "+result.case)
	# Test deletion allowlist in isolated XDG_DATA_HOME, never user's files.
	for name in ["settings.json","patch_ver.txt","reset.pending","rec.json","tut.json","intro_seen"]:
		var f=FileAccess.open("user://"+name,FileAccess.WRITE);f.store_string("sentinel");f.close()
	m._cleanup_reset()
	check(not FileAccess.file_exists("user://save.json") and not FileAccess.file_exists("user://save.json.bak"),"reset removes progress and backups")
	check(not FileAccess.file_exists("user://intro_seen"),"reset lets the intro cutscene play again")
	check(FileAccess.file_exists("user://settings.json") and FileAccess.file_exists("user://patch_ver.txt"),"reset preserves settings and updater")
	DirAccess.remove_absolute("user://settings.json")
	m.audio_feedback.dispose();await create_timer(0.15).timeout;m.S={"phase":"idle"};m.scene="village";m.queue_free();await process_frame
	print("AUDIO_SAVE_VERIFY failures=",failures);quit(0 if failures.is_empty() else 1)
