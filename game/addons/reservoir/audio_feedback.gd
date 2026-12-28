extends RefCounted
# Audio players are children of the game; no reference cycle back to the game.
const ROOT = "res://sfx/refresh65/"
const PATTERNS = {"tell":[45],"run":[100,45,150],"turn":[45],"charge":[100,45,110],"rise":[65],"jump":[95],"land":[170],"nose":[50],"dive":[90,60,100],"thrash":[55,40,75,40,55],"glitch":[20,20,20,20,90],"skim":[70,45,70],"spike":[140],"circle":[40],"clone":[50,60,50],"sulk":[65],"swim":[25],"rest":[]}
const SOUNDS = {"tell":"tension","run":"swim","turn":"swim","charge":"swim","rise":"water","jump":"splash","land":"splash","nose":"bubbles","dive":"bubbles","thrash":"water","skim":"swim","spike":"tension","circle":"swim","clone":"bubbles","sulk":"tension","swim":"swim","w_sulk":"bubbles","w_circle":"bubbles","w_thrash":"tension","w_glitch":"tension","glitch":"bubbles","w_skim":"water","w_clone":"bubbles","w_hop":"water","w_gather":"tension","w_tug":"tension","w_shake":"tension","w_sand":"bubbles","hop":"splash","tug":"swim","sand":"water","feint":"tension","gather":"bubbles"}
var streams: Dictionary = {}
var pool: Array = []
var village_music: AudioStreamPlayer
var village_fx: AudioStreamPlayer
var village_horn: AudioStreamPlayer
var village_active := false
var village_gain := 0.0
var gull_timer := 7.0
var horn_timer := 4.0
var music: AudioStreamPlayer
var rain: AudioStreamPlayer
var state := ""
var event_age := 0.0
var tension_age := 0.0
var previous_tension := 0.0
var previous_land := 0.0
var previous_spike := 0.0
var lesson_stage := ""
var click_time := -1000
var suspended := false
var title_gain := 0.0
# 낚시터 1~6번 환경음(32초 반복, 효과음 크기를 따름)과 음악(배경음 크기를 따름)
const PLACES = ["reservoir","valley","tile","rift","office","space"]
var place: AudioStreamPlayer
var sky_sounds: Array=[]   # [소리꾼, 이름, 크기]
var place_song: AudioStreamPlayer
var place_area := -1
var place_gain := 0.0
var place_timer := 12.0
# 타이틀의 천둥·먼 천둥·물고기 울음·밤 물가(만드는 법 docs/design/title-storm/sound.py). 게임으로 넘어가면 함께 잦아든다
const STORM = ["thunder","rumble","giant","arrive"]
const TITLE_START = 4.6      # 타이틀 음악 파일에서 타이틀 0초의 자리(앞은 이음 장면 몫)
var storm: Dictionary = {}
var storm_key := ""
func setup(m) -> void:
	for name in ["water","swim","bubbles","splash","rain","click","hook","catch","record","snap","hammer","reel","thunder","tension","cast"]:
		streams[name] = load(ROOT + name + ".ogg")
	for name in ["unlock_chain_pull","unlock_latch","unlock_chain_release"]: streams[name]=load("res://sfx/unlock/"+name+".wav")
	for cue in ["light", "medium", "heavy", "success", "failure"]:
		streams["forge_" + cue] = load("res://sfx/forge138/" + cue + ".wav")
	streams["cast"]=load("res://sfx/refine68/cast.ogg")
	for name in ["coin_1","coin_2","coin_3","done","deny"]: streams["spend_"+name]=load("res://sfx/spend/"+name+".wav")
	for name in ["village","gull1","gull2","horn"]: streams[name]=load("res://sfx/village/"+name+".ogg")
	village_music=AudioStreamPlayer.new();village_fx=AudioStreamPlayer.new();m.add_child(village_music);m.add_child(village_fx)
	village_horn=AudioStreamPlayer.new();m.add_child(village_horn)
	village_music.stream=streams.village.duplicate();village_music.stream.loop=true
	for i in 10:
		var p := AudioStreamPlayer.new();m.add_child(p);pool.append(p)
	for name in ["music","sea","arrive","thunder1","thunder2","thunder3","rumble1","rumble2","giant1","giant2","deep1","deep2"]: streams["title_"+name]=load("res://sfx/title/"+name+".ogg")
	for name in STORM: storm[name]=AudioStreamPlayer.new();m.add_child(storm[name])
	place = AudioStreamPlayer.new();place_song = AudioStreamPlayer.new();m.add_child(place);m.add_child(place_song)
	music = AudioStreamPlayer.new();rain = AudioStreamPlayer.new();m.add_child(music);m.add_child(rain)
	music.stream = streams.title_music.duplicate();music.stream.loop = true;music.stream.loop_offset = 9.2      # 끝의 4.6초는 되돌이 첫머리와 같다(울림까지 이어지게)
	rain.stream = streams.title_sea.duplicate();rain.stream.loop = true
	for name in ["siren","surge","bless","tear","blackout","eclipse"]: streams["sky_"+name]=load("res://sfx/weather/"+name+".ogg")
	for name in ["rush","chomp","swallow","whale","awaken","chest","paw","golden"]: streams["tw_"+name]=load("res://sfx/weather/"+name+".ogg")
	for name in ["hit","slash","heavy","shot","throw","zap","splash","guard","heal","charge","roar","break","cast","cut","step","wave","win"]: streams["ex_"+name]=load("res://sfx/battle/"+name+".ogg")
	for name in ["bell","ping"]: streams["dia_"+name]=load("res://sfx/dia/"+name+".ogg")
	for name in ["open","close","slip"]: streams["shop_"+name]=load("res://sfx/shop/"+name+".ogg")
	for name in ["page","unfold","stamp","tick","pack","pin","gear"]: streams["ui_"+name]=load("res://sfx/panel/"+name+".ogg")
	for name in ["slap_s","slap_m","slap_l","flop","tape","latch","gate","line","stamp","crack","lens","wash","pillar","night","crystal","plate","star","pop","skip","reel","meteor","seal","ribbon","gift","plop","thud","back","thunder","glass","hole","lamp"]: streams["cs_"+name]=load("res://sfx/catch/"+name+".ogg")   # 잡은 뒤 연출
	for one in [["rain",-19.0],["starfall",-22.0],["wind",-18.0],["flood",-15.0],["hum",-20.0]]:
		var p:=AudioStreamPlayer.new();m.add_child(p);p.stream=(streams.rain if one[0]=="rain" else load("res://sfx/weather/%s.ogg"%one[0])).duplicate();p.stream.loop=true;sky_sounds.append([p,one[0],one[1]])
func stop_all() -> void:
	for p in pool: p.stop()
	for p in storm.values():
		if is_instance_valid(p): p.stop()
	if is_instance_valid(music): music.stop();rain.stop()
	if is_instance_valid(place): place.stop();place_song.stop()
	for one in sky_sounds:
		if is_instance_valid(one[0]): one[0].stop()
	if is_instance_valid(village_music): village_music.stop();village_fx.stop();village_horn.stop()
func sound(m, name: String, db: float = -8.0, pitch: float = 1.0) -> void:
	if suspended or m.SET.sfx <= 0.01 or not streams.has(name): return
	if name=="click":
		var now:=Time.get_ticks_msec()
		if now-click_time<70: return
		click_time=now
	for p in pool:
		if not p.playing:
			p.stream=streams[name];p.volume_db=minf(-1.0,db)+linear_to_db(m.SET.sfx)
			p.pitch_scale=clampf(pitch,0.7,1.35);p.play();return
func action(m, key: String, demo: bool = false) -> void:
	var size: float = clampf(float(m.S.get("lf",1.0)),0.6,1.6)
	if SOUNDS.has(key): sound(m,SOUNDS[key],-13.0 if key in ["tell","swim","circle","nose","feint"] or key.begins_with("w_") else -7.0,1.1-size*0.12+randf_range(-0.04,0.04))
	if PATTERNS.has(key) and not PATTERNS[key].is_empty(): m.buzz(PATTERNS[key])
	event_age=0.0
func update(m,dt: float) -> void:
	if suspended: return
	event_age+=dt;tension_age+=dt
	update_village(m,dt)
	update_place(m,dt)
	update_shower(m)
	var title: bool = (m.title_open or m.title_screen.leaving) and not (m.title_screen.hurry and m.title_screen.elapsed < -0.3)      # 켜기 화면이 걷히기 전에는 조용히
	title_gain=move_toward(title_gain,1.0 if title else 0.0,dt*1.5)
	if title_gain>0.001:
		var now: float=m.title_screen.elapsed;var quiet: float=m.title_screen.quiet
		music.volume_db=quiet-5.0+linear_to_db(maxf(0.0001,m.SET.music*title_gain))
		rain.volume_db=quiet-8.0+linear_to_db(maxf(0.0001,m.SET.sfx*title_gain*m.title_screen.rainy(now)))
		var spot: float=TITLE_START+(now if now<0 else fposmod(now,73.6))
		if m.SET.music>0.01:
			if not music.playing: music.play(spot)
			elif title and now<3.0 and absf(music.get_playback_position()-spot)>0.35: music.seek(spot)      # 이음 장면을 눌러 건너뛰면 음악도 따라간다
		if m.SET.sfx>0.01 and not rain.playing: rain.play()
		for p in storm.values():
			if p.playing: p.volume_db=quiet+float(p.get_meta("db"))+linear_to_db(maxf(0.0001,m.SET.sfx*title_gain))
	else:
		music.stop();rain.stop()
		for p in storm.values(): p.stop()
	if m.SET.music<=0.01: music.stop()
	if m.SET.sfx<=0.01:
		rain.stop()
		for p in pool+storm.values(): p.stop()
	if title:
		update_storm(m)
		state="";return
	if m.lesson_open:
		var frame: Dictionary=m.book.frame(m.lesson_key,(m.ui_clock-m.lesson_clock)*m.book.SPEED)
		var key: String=m.lesson_key+":"+frame.beh
		if key!=lesson_stage: lesson_stage=key;action(m,frame.beh,true)
		return
	lesson_stage=""
	var active: bool=m.scene=="fish" and m.S.get("phase","")=="fight" and not m.settings_open and not m.market_open and not m.personal_dex.opened and not m.guide.opened and not m.mailbox.opened
	if not active: state="";previous_tension=0;previous_land=0;previous_spike=0;return
	var beh: String=m.S.beh
	if beh!=state: state=beh;action(m,beh)
	elif beh in ["thrash","skim","run","dive","circle"] and event_age> (0.48 if beh=="thrash" else 0.8): action(m,beh)
	var land: float=m.S.get("landUntil",0.0)
	if land>previous_land and land>m.clock: action(m,"land")
	previous_land=land
	var spike: float=m.S.get("spike",0.0)
	if spike>previous_spike+0.05: action(m,"spike")
	previous_spike=spike
	var tension: float=m.S.tension
	var rising: bool=tension>previous_tension+0.015
	if rising and tension>=35 and tension_age>lerpf(1.0,0.28,clampf((tension-35)/65,0,1)) and event_age>0.2:
		sound(m,"tension",lerpf(-22,-10,tension/100.0),lerpf(0.8,1.3,tension/100.0))
		if m.vib_queue.is_empty() and m.vib_wait<=0: m.buzz([18 if tension<75 else 28])
		tension_age=0
	previous_tension=tension

## 타이틀의 번개와 물고기에 맞춰 소리를 낸다. 같은 순간은 한 번만
func update_storm(m) -> void:
	var screen=m.title_screen;var now: float=screen.elapsed;var f: Dictionary=screen.flash_at(now);var key := ""
	if now<0: key="far" if now>=screen.FAR_FLASH+0.45 else "arrive"
	elif f.event>=0 and f.age<0.25 and f.event!=1: key="%d:%d"%[f.cycle,f.event]
	elif f.event==2 and f.age>=0.30 and f.age<0.55 and posmod(f.cycle,3)==0: key="giant%d:%d"%[posmod(f.cycle/3,2)+1,f.cycle]      # 물고기가 드러난 순간의 울음. 번개 세 번에 한 번
	else:      # 캄캄할 때: 먼 신음 → 다음 번개 직전까지 조여 오는 소리
		var phase: float=fposmod(now,screen.CYCLE);var turn: int=posmod(f.cycle,3)
		if turn==1 and phase>=2.9 and phase<3.15: key="deep1:%d"%f.cycle
		elif turn==2 and phase>=2.74 and phase<2.95: key="deep2:%d"%f.cycle
	if storm.arrive.playing and absf(storm.arrive.get_playback_position()-(now+screen.PRELUDE))>0.5:
		if now<0: storm.arrive.seek(now+screen.PRELUDE)
		else: storm.arrive.stop()
	if key=="" or key==storm_key: return
	storm_key=key
	if key=="arrive": strike(m,"arrive","arrive",-2.5)
	elif key=="far": strike(m,"rumble","rumble2",-13.0)
	elif key.begins_with("giant"): strike(m,"giant",key.get_slice(":",0),-13.0)
	elif key.begins_with("deep"): strike(m,"giant",key.get_slice(":",0),-17.0 if key.begins_with("deep1") else -11.0)
	elif f.event==2: strike(m,"thunder","thunder%d"%(posmod(f.cycle,3)+1),-7.0 if f.cycle==0 else -11.0)
	else: strike(m,"rumble","rumble%d"%(posmod(f.cycle,2)+1),-16.0)
func strike(m,who: String,name: String,db: float) -> void:
	if m.SET.sfx<=0.01: return
	var p: AudioStreamPlayer=storm[who];p.stream=streams["title_"+name];p.set_meta("db",db);p.volume_db=m.title_screen.quiet+db+linear_to_db(maxf(0.0001,m.SET.sfx*title_gain));p.play()
func dispose() -> void:
	stop_all()
	for p in storm.values():
		if is_instance_valid(p): p.stream=null
	for p in pool:
		if is_instance_valid(p): p.stream=null
	if is_instance_valid(place): place.stream=null;place_song.stream=null
	for one in sky_sounds:
		if is_instance_valid(one[0]): one[0].stream=null
	sky_sounds.clear()
	if is_instance_valid(music): music.stream=null;rain.stream=null
	if is_instance_valid(village_music): village_music.stream=null;village_fx.stream=null;village_horn.stream=null
	pool.clear();storm.clear();streams.clear()

func update_place(m,dt: float) -> void:
	var active: bool=(m.scene=="fish" or m.pack.away) and not m.title_open and not m.title_screen.leaving   # 가게 가방으로 연 가게에서는 낚시터 소리를 잇는다
	var area: int=4 if m.rooms.active or m.erosion.inside(m) else clampi(int(m.active_region),0,5)   # 백룸은 심해 사무실의 형광등 울림을 같이 쓴다
	var fighting: bool=m.S.get("phase","") in ["hook","fight"]
	# 줄다리기 때는 입질·장력 소리가 잘 들리게 줄인다. 다른 낚시터로 바뀌면 줄였다가 새 소리로 켠다
	var target: float=0.0 if not active or area!=place_area else 0.55 if fighting or m.settings_open or m.lesson_open else 1.0
	place_gain=move_toward(place_gain,target,dt*0.9)
	if place_gain<=0.001:
		place.stop();place_song.stop()
		if active and area!=place_area:
			place_area=area;place_timer=randf_range(8,18)
			place.stream=load("res://sfx/places/"+PLACES[area]+".ogg").duplicate();place.stream.loop=true
			place_song.stream=load("res://sfx/places/"+PLACES[area]+"_music.ogg").duplicate();place_song.stream.loop=true
		return
	for part in [[place,m.SET.sfx,-10.0],[place_song,m.SET.music,-12.0]]:
		if part[1]<=0.01: part[0].stop();continue
		part[0].volume_db=part[2]+linear_to_db(maxf(0.0001,part[1]*place_gain))
		if not part[0].playing: part[0].play()
	if not active or area!=2: return
	place_timer-=dt
	if place_timer<=0:   # 타일 바다의 갈매기. 균열 해역의 천둥은 번개가 칠 때 spot_show.gd가 울린다
		sound(m,"gull1" if randf()<0.5 else "gull2",-24.0,randf_range(0.94,1.06));place_timer=randf_range(16,34)
## 낚시터 날씨 소리: 비(별 조각 비는 유리 소리), 바람, 이벤트의 물과 울림
func update_shower(m) -> void:
	var w=m.weather;var on: bool=m.scene=="fish" and m.SET.sfx>0.01 and not m.title_open;var duck: float=0.6 if m.S.get("phase","") in ["hook","fight"] or m.settings_open else 1.0
	for one in sky_sounds:
		var level: float=0.0
		if on:
			match one[1]:
				"rain": level=w.rain if w.spot not in [3,5] else 0.0
				"starfall": level=w.rain if w.spot in [3,5] else (w.show if w.spot==2 else 0.0)
				"wind": level=w.wind
				"flood": level=w.show*[1.0,1.0,0.0,0.45,0.0,0.0][w.spot]
				"hum": level=w.show*[0.0,0.0,0.0,1.0,0.8,1.0][w.spot]
		if level<=0.01: one[0].stop();continue
		one[0].volume_db=one[2]+linear_to_db(m.SET.sfx*level*duck)
		if not one[0].playing: one[0].play()
func update_village(m,dt: float) -> void:
	var active: bool=m.scene=="village" and not m.pack.away and not m.title_open and not m.title_screen.leaving
	if active and not village_active:
		horn_timer=4.0;gull_timer=7.0
	village_active=active
	village_gain=move_toward(village_gain,1.0 if active else 0.0,dt*1.25)
	var duck: float=0.5 if m.settings_open or m.lesson_open or m.guide.opened else 1.0
	village_music.volume_db=-17.0+linear_to_db(maxf(0.0001,m.SET.music*village_gain*duck))
	if village_gain>0.001 and m.SET.music>0.01:
		if not village_music.playing: village_music.play()
	else: village_music.stop()
	if not active or m.SET.sfx<=0.01 or m.lesson_open:
		village_fx.stop();village_horn.stop();return
	village_fx.volume_db=-19.0+linear_to_db(m.SET.sfx*duck)
	village_horn.volume_db=-23.0+linear_to_db(m.SET.sfx*duck)
	gull_timer-=dt;horn_timer-=dt
	if horn_timer<=0 and not village_horn.playing:
		village_horn.stream=streams.horn;village_horn.pitch_scale=randf_range(0.93,1.03);village_horn.play();horn_timer=randf_range(40,70)
	if gull_timer<=0 and not village_fx.playing:
		village_fx.stream=streams.gull1 if randf()<0.5 else streams.gull2;village_fx.pitch_scale=randf_range(0.94,1.06);village_fx.play();gull_timer=randf_range(12,24)
