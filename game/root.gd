extends Node2D

const BUILD_CODE := 123
const BUILD_NAME := "1.23"
const UPDATE_BASE := "https://nakshiworld-update-kr.znzkznzk96.workers.dev/"
## 업데이트 방식: 버전마다 압축 파일(patch.pck) 하나. APK에 든 파일과 달라진 파일(코드·자주 바뀌는 데이터)만 들어 있다.
## 켜기 화면에서 버전 정보(version.json)를 한 번 읽고, 새 버전이면 받는다. 시간 안에 끝나면 바로, 아니면 게임을 시작한 채 백그라운드로 받고 다음 실행 때 적용한다.
const UPD_DIR := "user://upd/"
const CUR := "user://upd/current.pck"
const CUR_VER := "user://upd/current.ver"
const NEXT := "user://upd/next.pck"
const NEXT_VER := "user://upd/next.ver"
const PART := "user://upd/part.pck"      # 지금까지 이어 받은 앞부분
const MORE := "user://upd/more.pck"      # 이번에 받고 있는 조각. 앱을 꺼도 남아서 다음에 PART 뒤에 붙는다
const PART_TAG := "user://upd/part.tag"      # PART가 어느 버전의 조각인지
const WAIT_SECONDS := 5.0      # 이만큼 기다린 뒤에는 먼저 시작할 수 있다
const WAIT_LIMIT := 30.0      # 곧 끝날 것 같으면 여기까지는 기다려 바로 새 버전으로 시작한다
const NAVY := Color("0a1630")
const GOLD := Color("e8b54a")
var backdrop      # 게임 타이틀과 같은 그림(boot/title_back.gd). 잔잔한 달밤에 머물다가 준비가 끝나면 먹구름이 몰려온다
var title_host
var panel_fade:=1.0
var skip_rect:=Rect2()
var badge:Node2D      # 게임이 켜진 뒤에도 받는 중이면 위쪽에 작게 알려 준다
var badge_t:=0.0
var retries:=0
const UPDATE_MESSAGES:=["어장에 물고기 푸는 중...","마을 사람들 오는 중...","백룸에서 출구 찾는 중... (없음)","백룸 형광등 켜는 중...","고양이가 낚싯대 챙기는 중...","떡밥 말리는 중...","부두 널빤지 박는 중...","달 닦는 중..."]
const MESSAGE_REVEAL:=0.6   # 한 줄이 다 찍히는 시간(뒤로 갈수록 빨라진다)
const MESSAGE_HOLD:=1.1
var animation_time:=0.0
var update_phase:="checking"
var received_bytes:=0
var total_bytes:=-1
var preview_only:=false
var box: SubViewportContainer
var http: HTTPRequest
var status := ""
var progress := -1.0
var shown_bar := 0.0   # 화면에 보이는 게이지: 실제 받기가 순식간에 끝나도 부드럽게 끝까지 차오른다
var font: Font
var expected_hash := ""
var expected_size := 0
var started := false
var want_code:=0
var want_name:=""
var fetching:=false
var wait_deadline_msec:=0
const MINIMUM_SPLASH_SECONDS:=2.0
var splash_started_msec:=Time.get_ticks_msec()
var boot_timings:Dictionary={}

func _ready() -> void:
	splash_started_msec=Time.get_ticks_msec()
	font = load("res://font/neodgm.ttf").duplicate(true)
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	_make_backdrop()
	if preview_only:
		status="업데이트 확인 중…"
		return
	if "--shot" in OS.get_cmdline_user_args():
		_start()
		return
	status = "업데이트 확인 중…"
	DirAccess.make_dir_recursive_absolute(UPD_DIR)
	_drop_legacy()
	_apply_pending()
	http = HTTPRequest.new()
	http.timeout = 4.0
	add_child(http)
	http.request_completed.connect(_on_version)
	if http.request(UPDATE_BASE + "version.json") != OK:
		_start()

func _make_backdrop() -> void:
	var stub:=GDScript.new()
	stub.source_code="extends Node2D\nvar ox:=0.0\nvar top_y:=28.0\nvar bot_pad:=0.0\nvar title_open:=true\nvar text_layer=null\n"
	if stub.reload()!=OK:return
	title_host=Node2D.new();title_host.set_script(stub);title_host.z_index=-200;add_child(title_host)
	var vs:Vector2=get_viewport_rect().size
	title_host.ox=floorf(maxf(0.0,vs.x-270.0)/2.0);title_host.position.x=title_host.ox
	if OS.has_feature("mobile"):
		var k:float=float(get_window().size.x)/get_tree().root.get_visible_rect().size.x;var safe:=DisplayServer.get_display_safe_area()
		title_host.top_y=maxf(safe.position.y/k,26.0)+2;title_host.bot_pad=maxf(0.0,(get_window().size.y-safe.end.y)/k)
	backdrop=load("res://boot/title_back.gd").new();backdrop.elapsed=-backdrop.PRELUDE;backdrop.hold=true;backdrop.hurry=true
	backdrop.setup(title_host);get_tree().root.set_meta("boot_title",backdrop)

## 예전 방식(전체 patch.pck)으로 받아 둔 파일은 새 APK에 이미 들어 있어 필요 없다
func _drop_legacy() -> void:
	for f in ["user://patch.pck", "user://patch_ver.txt", "user://patch.pck.new", "user://patch.pck.bak", "user://patch_ver.txt.new"]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(f)

static func _read_ver(path: String) -> Array:
	if not FileAccess.file_exists(path): return [0, ""]
	var t := FileAccess.get_file_as_string(path).strip_edges()
	return [int(t.get_slice("|", 0)), t.get_slice("|", 1) if t.contains("|") else ""]

func _local_code() -> int:
	return maxi(BUILD_CODE, _read_ver(CUR_VER)[0]) if FileAccess.file_exists(CUR) else BUILD_CODE

func _local_name() -> String:
	return _read_ver(CUR_VER)[1] if _local_code() > BUILD_CODE else BUILD_NAME

## 지난번에 다 받아 확인까지 끝낸 새 버전이 있으면 지금(켜기 화면)에 적용한다
func _apply_pending() -> void:
	if not (FileAccess.file_exists(NEXT) and FileAccess.file_exists(NEXT_VER)): return
	if _read_ver(NEXT_VER)[0] <= _local_code():
		DirAccess.remove_absolute(NEXT); DirAccess.remove_absolute(NEXT_VER); return
	status = "업데이트 중…"; update_phase = "applying"
	if FileAccess.file_exists(CUR): DirAccess.remove_absolute(CUR)
	if DirAccess.rename_absolute(NEXT, CUR) == OK and DirAccess.rename_absolute(NEXT_VER, CUR_VER) == OK: return
	for f in [CUR, CUR_VER, NEXT, NEXT_VER]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(f)

func _on_version(result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	http.request_completed.disconnect(_on_version)
	var d = JSON.parse_string(body.get_string_from_utf8()) if result == HTTPRequest.RESULT_SUCCESS and code == 200 else null
	if not (d is Dictionary):
		update_phase="ready";status="기존 버전으로 시작합니다"
		_start()
		return
	want_code = int(d.get("code", 0))
	want_name = str(d.get("name", ""))
	expected_hash = str(d.get("sha256", "")).to_lower()
	expected_size = int(d.get("size", 0))
	if want_code <= _local_code() or (FileAccess.file_exists(NEXT_VER) and _read_ver(NEXT_VER)[0] >= want_code):
		update_phase="ready";status="최신 버전입니다 · 곧 시작합니다"
		_start()
		return
	if expected_hash.length() != 64 or expected_size <= 0 or expected_size > 200000000:
		_start()
		return
	update_phase="download";progress=-1;received_bytes=0;fetching=true
	status="업데이트 받는 중…"
	wait_deadline_msec=Time.get_ticks_msec()+int(WAIT_SECONDS*1000)
	http.use_threads=true;http.accept_gzip=false;http.timeout=600.0
	_request_rest()

## 받다 만 앞부분이 있으면 그 뒤부터 이어 받는다
func _request_rest() -> void:
	var have:=_resume_offset()
	received_bytes=have
	if have==expected_size:_on_download(HTTPRequest.RESULT_SUCCESS,206,PackedStringArray(),PackedByteArray());return
	http.download_file=MORE;http.body_size_limit=expected_size-have+4096
	if not http.request_completed.is_connected(_on_download):http.request_completed.connect(_on_download)
	if http.request(UPDATE_BASE+"patch.pck?v="+str(want_code),PackedStringArray(["Range: bytes=%d-"%have]) if have>0 else PackedStringArray())!=OK:
		fetching=false
		_start()
func _resume_offset() -> int:
	if not FileAccess.file_exists(PART_TAG) or FileAccess.get_file_as_string(PART_TAG)!=expected_hash:      # 다른 버전의 조각은 버린다
		for f in [PART,MORE]:
			if FileAccess.file_exists(f):DirAccess.remove_absolute(f)
		var tag:=FileAccess.open(PART_TAG,FileAccess.WRITE)
		if tag!=null:tag.store_string(expected_hash)
	_join()
	var size:=_size(PART)
	if size>expected_size:DirAccess.remove_absolute(PART);return 0
	return size
static func _size(path:String) -> int:
	var f:=FileAccess.open(path,FileAccess.READ)
	return f.get_length() if f!=null else 0
func _join() -> void:
	if not FileAccess.file_exists(MORE):return
	if not FileAccess.file_exists(PART):DirAccess.rename_absolute(MORE,PART);return
	var from:=FileAccess.open(MORE,FileAccess.READ);var to:=FileAccess.open(PART,FileAccess.READ_WRITE)
	if from!=null and to!=null:
		to.seek_end()
		while from.get_position()<from.get_length():to.store_buffer(from.get_buffer(1048576))
	from=null;to=null;DirAccess.remove_absolute(MORE)

## 다 받았을 때: 크기·파일 머리·sha256이 모두 맞을 때만 다음 적용 후보로 저장한다
func _on_download(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
	if http.request_completed.is_connected(_on_download):http.request_completed.disconnect(_on_download)
	if result==HTTPRequest.RESULT_SUCCESS and code==200 and FileAccess.file_exists(MORE) and FileAccess.file_exists(PART):DirAccess.remove_absolute(PART)      # 서버가 처음부터 다시 보냈다
	if code in [200,206]:_join()
	elif FileAccess.file_exists(MORE):DirAccess.remove_absolute(MORE)
	if result!=HTTPRequest.RESULT_SUCCESS and _size(PART)<expected_size and retries<5:      # 끊기면 받은 데서 잠시 뒤 다시 잇는다
		retries+=1
		await get_tree().create_timer(2.0*retries).timeout
		_request_rest();return
	var valid := FileAccess.file_exists(PART) and _size(PART)==expected_size
	if valid:
		var f := FileAccess.open(PART, FileAccess.READ)
		valid = f != null and f.get_length() == expected_size and f.get_buffer(4) == PackedByteArray([71, 68, 80, 67])
		f = null
	if valid:
		if not started: update_phase="verifying";status="받은 파일 확인 중…"
		valid = await digest_file(self, PART) == expected_hash
	if valid:
		var vf := FileAccess.open(NEXT_VER + ".tmp", FileAccess.WRITE)
		valid = vf != null
		if valid:
			vf.store_string("%d|%s" % [want_code, want_name]); vf.flush(); valid = vf.get_error() == OK; vf = null
		if valid:
			if FileAccess.file_exists(NEXT): DirAccess.remove_absolute(NEXT)
			valid = DirAccess.rename_absolute(PART, NEXT) == OK and DirAccess.rename_absolute(NEXT_VER + ".tmp", NEXT_VER) == OK
	if not valid:
		for f in [PART, MORE, PART_TAG, NEXT_VER + ".tmp"]:
			if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	fetching = false
	if not started:
		if valid: _apply_pending()
		else: status="업데이트를 받지 못했어요 · 기존 버전으로 시작합니다"
		_start()
	badge_t=0.0

static func digest_file(owner: Node, path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null: return ""
	var hash := HashingContext.new(); hash.start(HashingContext.HASH_SHA256)
	var tick := Time.get_ticks_usec(); var chunks := 0
	while f.get_position() < f.get_length():
		var chunk := f.get_buffer(524288)
		if chunk.is_empty(): return ""
		hash.update(chunk)
		chunks += 1
		if chunks >= 8 or Time.get_ticks_usec() - tick >= 3000:
			await owner.get_tree().process_frame
			tick = Time.get_ticks_usec(); chunks = 0
	return hash.finish().hex_encode()

func transfer_snapshot(received:int,declared_size:int,header_size:int=-1) -> Dictionary:
	var total:int=declared_size if declared_size>0 else header_size
	var count:int=maxi(0,received)
	return {"received":count,"total":total,"progress":clampf(float(count)/total,0,1) if total>0 else -1.0}

func transfer_detail() -> String:
	if update_phase=="checking":return "새로운 소식을 확인하고 있어요"
	if update_phase=="applying":return "새 버전을 적용하고 있어요"
	if update_phase=="verifying":return "다운로드 완료 · 파일 안전성을 확인하고 있어요"
	if update_phase=="ready":return "잠시 후 낚시월드로 이동해요"
	if update_phase=="loading":return "게임 화면과 장비를 준비하고 있어요"
	var total:int=expected_size if expected_size>0 else total_bytes
	if total<=0:return "%.1f MB 받음"%(received_bytes/1000000.0)
	return "%d%%   %.1f / %.1f MB"%[int(clampf(progress,0,1)*100),received_bytes/1000000.0,total/1000000.0]

## 단계별로 게이지가 가야 할 곳(받는 단계는 실제 받은 비율을 따른다)
func _bar_target() -> float:
	match update_phase:
		"checking": return 0.15
		"download": return 0.2 + 0.6 * maxf(progress, 0.0) if progress >= 0.0 else 0.3
		"verifying": return 0.85
		"applying": return 0.92
	return 1.0

func _process(dt: float) -> void:
	animation_time+=maxf(dt,0.0)
	if backdrop!=null and is_instance_valid(title_host):
		title_host.ox=floorf(maxf(0.0,get_viewport_rect().size.x-270.0)/2.0);title_host.position.x=title_host.ox
		backdrop.update(title_host,maxf(dt,0.0))
	shown_bar=move_toward(shown_bar,_bar_target(),maxf(dt,0.0)*0.8)
	if fetching and update_phase=="download":
		received_bytes=_size(PART)+http.get_downloaded_bytes()
		progress=clampf(float(received_bytes)/expected_size,0,1) if expected_size>0 else -1.0
		if not started and Time.get_ticks_msec()>wait_deadline_msec and not _nearly_done():
			_start()   # 오래 걸리면 게임을 먼저 켜고, 받기는 뒤에서 계속한다(적용은 다음 실행)
	if is_instance_valid(badge):badge_t+=dt;badge.queue_redraw()
	if status != "":queue_redraw()

## 지금 속도로 30초 안에 끝나면 기다렸다가 바로 새 버전으로 시작한다
func _nearly_done() -> bool:
	var spent:float=float(Time.get_ticks_msec()-wait_deadline_msec)/1000.0+WAIT_SECONDS
	return spent<WAIT_LIMIT and progress>0.0 and spent*(1.0-progress)/progress<WAIT_LIMIT-spent

func _input(e:InputEvent) -> void:
	if started or not fetching or skip_rect.size.x<=0.0:return
	if e is InputEventMouseButton and e.pressed and skip_rect.grow(6).has_point(e.position):_start()

func _label(text:String,x:float,y:float,font_size:int,color:Color,align:int=0) -> void:      # align 0 가운데, -1 왼쪽, 1 오른쪽
	var width:float=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	var p:=Vector2(roundf(x-width*(align+1)*.5),roundf(y))
	for d in [Vector2(1,1),Vector2(0,1)]:draw_string(font,p+d,text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color(0,0.02,0.08,color.a*.85))
	draw_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func _draw() -> void:
	if status=="" or font==null:return
	var size:Vector2=get_viewport_rect().size
	if not is_instance_valid(title_host):draw_rect(Rect2(Vector2.ZERO,size),Color("02060c"))
	if panel_fade>0.0:_draw_bar(size,panel_fade)

## 멘트가 한 글자씩 찍히고, 뒤로 갈수록 글자 사이가 짧아져 빨라진다
func typed_message(t:float) -> String:
	var cycle:float=MESSAGE_REVEAL+MESSAGE_HOLD
	var line:String=UPDATE_MESSAGES[int(t/cycle)%UPDATE_MESSAGES.size()]
	var s:float=clampf(fmod(t,cycle)/MESSAGE_REVEAL,0.0,1.0)
	return line.substr(0,ceili(line.length()*pow(s,1.8)))

func headline() -> String:
	match update_phase:
		"checking":return "새 소식 확인하는 중"
		"download":return "새 버전 %s 받는 중"%want_name
		"verifying":return "받은 파일 확인하는 중"
		"applying":return "새 버전 적용하는 중"
		"ready":return status.get_slice(" · ",0)
	return "게임 준비하는 중"

## 타이틀의 시작 버튼 자리에 얇은 띠로 진행을 보여 준다. 배와 바다는 가리지 않는다
func _draw_bar(size:Vector2,a:float) -> void:
	var pad:float=title_host.bot_pad if is_instance_valid(title_host) else 0.0
	var plate:=Rect2(roundf(size.x*.5)-112,size.y-pad-136+roundf((1.0-a)*8.0),224,74)
	draw_rect(plate.grow(2),Color(NAVY.darkened(.4),a*.9));draw_rect(plate.grow(1),Color(GOLD,a*.9));draw_rect(plate,Color(NAVY,a*.94))
	for p in [plate.position,Vector2(plate.end.x-5,plate.position.y),Vector2(plate.position.x,plate.end.y-5),plate.end-Vector2(5,5)]:draw_rect(Rect2(p,Vector2(5,5)),Color(GOLD,a));draw_rect(Rect2(p+Vector2(2,2),Vector2(1,1)),Color(NAVY,a))
	var x0:float=plate.position.x+12;var x1:float=plate.end.x-12
	_label(headline(),x0,plate.position.y+19,12,Color(1,.95,.80,a),-1)
	if update_phase=="download" and progress>=0.0:_label("%d%%"%int(progress*100),x1,plate.position.y+19,12,Color(.55,.93,1,a),1)
	# 줄이 감기듯 차오르는 띠. 끝에서 찌가 까딱인다
	var bar:=Rect2(x0,plate.position.y+28,x1-x0,9);var fill:float=roundf((bar.size.x-2)*clampf(shown_bar,0,1))
	draw_rect(bar,Color("3d5580",a));draw_rect(bar.grow(-1),Color("050b1a",a))
	draw_rect(Rect2(bar.position+Vector2.ONE,Vector2(fill,7)),Color("1c9fd0",a));draw_rect(Rect2(bar.position+Vector2.ONE,Vector2(fill,2)),Color("8ff0ff",a))
	for i in 3:
		var gleam:float=fposmod(animation_time*70.0+i*75.0,225.0)
		if gleam<fill-3:draw_rect(Rect2(bar.position+Vector2(gleam,1),Vector2(3,7)),Color(1,1,1,a*.28))
	var bob:=Vector2(bar.position.x+fill,bar.position.y+roundf(sin(animation_time*5.0)*1.4))
	draw_rect(Rect2(bob+Vector2(-2,-5),Vector2(5,5)),Color("ff5a4a",a));draw_rect(Rect2(bob+Vector2(-2,0),Vector2(5,4)),Color(1,.97,.9,a));draw_rect(Rect2(bob+Vector2(0,-8),Vector2(1,3)),Color(1,.97,.9,a))
	if update_phase=="download":
		var total:float=expected_size/1000000.0
		_label("%.1f / %.1f MB"%[received_bytes/1000000.0,total],x0,plate.position.y+51,10,Color(.80,.88,.98,a),-1)
		_label("꺼도 다음에 이어 받아요",x1,plate.position.y+51,10,Color(1,.86,.45,a),1)
	else:_label("잠시만 기다려 주세요",x0,plate.position.y+51,10,Color(.80,.88,.98,a),-1)
	_label(typed_message(animation_time),x0,plate.position.y+66,10,Color(.55,.68,.88,a),-1)
	skip_rect=Rect2()
	if fetching and not started and Time.get_ticks_msec()>wait_deadline_msec:
		skip_rect=Rect2(roundf(size.x*.5)-62,plate.end.y+8,124,22)
		draw_rect(skip_rect,Color(GOLD,a*.9));draw_rect(skip_rect.grow(-1),Color("14264a",a));_label("받으면서 먼저 시작하기",skip_rect.get_center().x,skip_rect.position.y+15,10,Color(1,.95,.80,a))

## 게임이 켜진 뒤: 받는 동안 맨 위에 가는 줄, 시작과 끝에는 잠깐 말로 알려 준다
func _draw_badge() -> void:
	var size:Vector2=get_viewport_rect().size;var done:bool=not fetching and FileAccess.file_exists(NEXT_VER)
	if fetching:
		badge.draw_rect(Rect2(0,0,size.x,2),Color(NAVY,.8));badge.draw_rect(Rect2(0,0,roundf(size.x*clampf(progress,0,1)),2),Color("5fe3ff"))
	elif not done:return
	var show:float=smoothstep(0.0,.3,badge_t)*(1.0-smoothstep(5.0,5.4,badge_t))
	if show<=0.0:return
	var text:String="새 버전 %s 다 받았어요. 껐다 켜면 적용돼요"%want_name if done else "새 버전 %s 받는 중 · %d%%"%[want_name,int(maxf(0.0,progress)*100)]
	var wide:float=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x+20;var top:float=(title_top-26.0)+26.0*show
	var r:=Rect2(roundf((size.x-wide)*.5),roundf(top),wide,20)
	badge.draw_rect(r.grow(1),Color(GOLD,show));badge.draw_rect(r,Color(NAVY,show*.96));badge.draw_string(font,r.position+Vector2(10,14),text,HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color(1,.95,.80,show))
var title_top:=30.0

func _start() -> void:
	if started:
		return
	started = true
	if update_phase!="ready":
		update_phase="loading";status="게임 준비 중…"
	queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	var mount_tick:=Time.get_ticks_msec()
	if FileAccess.file_exists(CUR) and _local_code() > BUILD_CODE:
		if not ProjectSettings.load_resource_pack(CUR, true):
			get_tree().root.set_meta("ver", BUILD_NAME)
		else:
			get_tree().root.set_meta("ver", _local_name())
	else:
		get_tree().root.set_meta("ver", BUILD_NAME)
	boot_timings["mount_ms"]=Time.get_ticks_msec()-mount_tick
	var load_tick:=Time.get_ticks_msec()
	var script:Script
	for font_path in ["res://font/neodgm.ttf","res://font/galmuri11.fnt"]: ResourceLoader.load_threaded_request(font_path,"",true)   # 글꼴은 배경에서 미리 읽어 둔다
	var requested:int=ResourceLoader.load_threaded_request("res://main.gd","Script",true)
	if requested==OK:
		while ResourceLoader.load_threaded_get_status("res://main.gd")==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			await get_tree().process_frame
		if ResourceLoader.load_threaded_get_status("res://main.gd")==ResourceLoader.THREAD_LOAD_LOADED:
			script=ResourceLoader.load_threaded_get("res://main.gd")
	if script==null:script=load("res://main.gd")
	boot_timings["script_ms"]=Time.get_ticks_msec()-load_tick
	box = SubViewportContainer.new()
	box.modulate.a=0
	box.stretch = true
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sv := SubViewport.new()
	sv.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	box.add_child(sv)
	add_child(box)
	var hires := Node2D.new()   # 폰 실제 해상도로 그려야 하는 연출(슬롯 등)용 층: 게임 화면 위, 글자 층 아래
	hires.add_to_group("hires_layer")
	hires.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(hires)
	var txt := Node2D.new()
	txt.set_script(load("res://text_layer.gd"))
	txt.modulate.a=0
	add_child(txt)
	if is_instance_valid(title_host):title_top=title_host.top_y+4
	badge=Node2D.new();badge.z_index=50;badge.draw.connect(_draw_badge);add_child(badge)
	_fit()
	get_viewport().size_changed.connect(_fit)
	var m := Node2D.new()
	m.set_script(script)
	m.text_layer = txt
	m.cooperative_boot=true
	var init_tick:=Time.get_ticks_msec()
	sv.add_child(m)
	while not m.boot_ready:await get_tree().process_frame
	boot_timings["game_ready_ms"]=Time.get_ticks_msec()-init_tick
	await get_tree().process_frame
	var remaining:float=MINIMUM_SPLASH_SECONDS-float(Time.get_ticks_msec()-splash_started_msec)/1000.0
	if remaining>0:await get_tree().create_timer(remaining).timeout
	if backdrop!=null:backdrop.hold=false      # 달밤에 먹구름이 몰려오고, 같은 순간을 그리는 게임 타이틀로 겹쳐 넘어간다
	var reveal:=create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	reveal.tween_property(self,"panel_fade",0.0,.30)
	reveal.tween_property(box,"modulate:a",1.0,.55).set_delay(.15)
	reveal.tween_property(txt,"modulate:a",1.0,.55).set_delay(.15)
	await reveal.finished
	status="";queue_redraw();badge_t=0.0
	if get_tree().root.has_meta("boot_title"):get_tree().root.remove_meta("boot_title")
	backdrop=null
	if is_instance_valid(title_host):title_host.queue_free()

func _fit() -> void:
	box.size = get_viewport_rect().size
