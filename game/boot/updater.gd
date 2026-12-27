extends Node2D
## 새 버전 받기. 켜기 화면(root.gd)이 쓰고, 이 코드가 없는 옛 앱에서는 게임이 켜진 뒤 이어받는다(adopt).
## 서버의 묶음(patch.pck)에는 새로 바뀐 파일부터 들어 있다(automation/delta_pack.py). 폰에 없는 마지막 파일까지만 받고, 그 뒤는 폰에 있는 파일로 채워 서버와 똑같은 묶음을 만든다.
signal finished(ok:bool)
const CUR := "user://upd/current.pck"
const NEXT := "user://upd/next.pck"
const NEXT_VER := "user://upd/next.ver"
const PART := "user://upd/have.pck"      # 지금까지 받은 앞부분
const MORE := "user://upd/rest.pck"      # 이번에 받고 있는 조각. 앱을 꺼도 남아서 다음에 PART 뒤에 붙는다
const PART_TAG := "user://upd/have.tag"      # PART가 어느 버전의 조각인지
const OLD := ["user://upd/part.pck","user://upd/more.pck"]      # 2.40까지의 켜기 화면이 받던 조각
var http:HTTPRequest
var url:="";var code:=0;var label:="";var sha:="";var size:=0
var state:="get"      # get 받는 중, build 채우고 확인하는 중, ready 다 됨, fail 못 받음
var got:=0
var head:=0      # 앞에서부터 여기까지가 파일표
var need:=0      # 여기까지 받으면 된다. 파일표를 읽기 전에는 0
var fill:=[]      # need 뒤를 채울 것 [묶음 속 자리, 크기, 어느 파일, 그 파일 속 자리]
var have:=0      # PART 길이
var asked:=0
var live:=false
var sound:=true      # MORE에 든 것이 오류 글이 아니라 묶음 조각이다
var planning:=false
var picked:=[]
var built:=false
var idle:=0.0
var patience:=12.0      # 이만큼 한 바이트도 안 오면 끊고, 받은 데서 다시 잇는다
var tries:=0
var font:Font
var top:=28.0      # 게임 맨 윗줄 자리. 글은 그 위에 쓴다
var shown:=0.0

func begin(base:String,c:int,name_:String,hash_:String,bytes:int) -> void:
	url=base+"patch.pck?v="+str(c);code=c;label=name_;sha=hash_;size=bytes
	http=HTTPRequest.new();http.accept_gzip=false;http.download_chunk_size=262144;http.body_size_limit=size+4096;http.download_file=MORE      # use_threads로 받으면 회선이 먹통일 때 끊는 순간 게임이 통째로 멈춘다
	add_child(http);http.request_completed.connect(_on_reply)
	if not FileAccess.file_exists(PART_TAG) or FileAccess.get_file_as_string(PART_TAG)!=sha:      # 다른 버전의 조각은 버린다
		for f in [PART,MORE]:_drop(f)
		_write(PART_TAG,sha)
	_ask()

func share() -> float:return clampf(float(got)/need,0.0,1.0) if need>0 else -1.0

## 받은 데서 이어 달라고 한다. 다 받았으면 채우기로 넘어간다
func _ask() -> void:
	_join();have=_size(PART);got=have;idle=0.0
	var end:int=need if need>0 else size
	if have>=end:_build();return
	asked=end-have;sound=false
	live=http.request(url,PackedStringArray(["Range: bytes=%d-%d"%[have,end-1]]) if have>0 else PackedStringArray())==OK
	if not live:_later()

func _later() -> void:
	tries+=1
	await get_tree().create_timer(minf(15.0,2.0*tries)).timeout
	_ask()

func _on_reply(result:int,reply:int,_h:PackedStringArray,_b:PackedByteArray) -> void:
	live=false
	if reply==409:state="fail";finished.emit(false);return      # 그새 더 새 버전이 나왔다. 다음에 켤 때 그것을 받는다
	if result==HTTPRequest.RESULT_SUCCESS and reply in [200,206]:sound=true;_ask()
	else:_later()

func _process(dt:float) -> void:
	if state=="ready":shown+=dt
	queue_redraw()
	if not live:return
	if have>0 and http.get_body_size()==size:_drop(PART);have=0;got=0;asked=size      # 서버가 처음부터 다시 보낸다
	if http.get_body_size()==asked:sound=true
	var now:int=have+(http.get_downloaded_bytes() if sound else 0)
	if now>got:got=now;idle=0.0;tries=0
	else:idle+=minf(dt,.25)
	if need==0 and not planning and got>maxi(32,head):_plan()
	if need>0 and got>=need or idle>patience:http.cancel_request();live=false;_ask()

func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_RESUMED:idle=maxf(idle,patience-3.0)      # 다른 앱에 다녀오면 회선이 죽어 있기 쉽다

## 앞부분에 든 파일표를 읽어, 어디까지 받으면 되는지 정한다
func _plan() -> void:
	planning=true
	if head==0:
		var first:=_peek(32)
		if first.size()==32 and first.decode_u32(0)==0x43504447:head=mini(size,first.decode_u64(24))
	var raw:=_peek(head)
	if head>100 and raw.size()==head:
		await _off(_choose.bind(raw));need=picked[0];fill=picked[1]
	planning=false

## 묶음 뒤쪽부터, 폰에 똑같은 파일이 있는 동안 거슬러 올라간다. 없는 파일을 만나면 거기까지가 받을 양이다
func _choose(raw:PackedByteArray) -> void:
	var mine:={}
	var cur:=_read(CUR,32)
	if cur.size()==32:
		for e in table(_read(CUR,cur.decode_u64(24))):mine[e[0]]=e
	var list:=table(raw);var out:=[];var end:=raw.size()
	for i in range(list.size()-1,-1,-1):
		var e:Array=list[i];var c:Array=mine.get(e[0],[]);var path:String="res://"+e[0]
		if not c.is_empty() and c[2]==e[2] and c[3]==e[3]:out.append([e[1],e[2],CUR,c[1]])
		elif FileAccess.file_exists(path) and _size(path)==e[2] and FileAccess.get_md5(path)==e[3]:out.append([e[1],e[2],path,0])
		else:end=e[1]+e[2];break
	out.reverse();picked=[end,out]

static func table(raw:PackedByteArray) -> Array:      # 묶음에 든 차례대로 [이름, 자리, 크기, md5]
	var out:=[]
	if raw.size()<100 or raw.decode_u32(0)!=0x43504447:return out
	var base:int=raw.decode_u64(24);var q:=100
	for i in raw.decode_u32(96):
		var n:int=raw.decode_u32(q)
		out.append([raw.slice(q+4,q+4+n).get_string_from_utf8().trim_prefix("res://"),base+raw.decode_u64(q+4+n),raw.decode_u64(q+12+n),raw.slice(q+20+n,q+36+n).hex_encode()])
		q+=40+n
	return out

## 나머지를 폰에 있는 파일로 채우고, 서버가 알려 준 sha256과 같을 때만 다음 적용 후보로 둔다
func _build() -> void:
	state="build";await _off(_fill)
	if not built and not fill.is_empty():      # 채운 것이 틀리면 나머지도 서버에서 받는다
		var f:=FileAccess.open(PART,FileAccess.READ_WRITE);f.resize(need);f=null
		fill=[];need=size;state="get";_ask();return
	if built:
		_write(NEXT_VER+".tmp","%d|%s"%[code,label]);_drop(NEXT)
		built=DirAccess.rename_absolute(PART,NEXT)==OK and DirAccess.rename_absolute(NEXT_VER+".tmp",NEXT_VER)==OK
	if not built:
		for f in [PART,MORE,PART_TAG,NEXT_VER+".tmp"]:_drop(f)
	state="ready" if built else "fail";finished.emit(built)

func _fill() -> void:
	var to:=FileAccess.open(PART,FileAccess.READ_WRITE);var from:FileAccess;var at:=""
	if not fill.is_empty():
		to.seek(need)
		for e in fill+[[size,0,at,0]]:
			var pad:=PackedByteArray();pad.resize(e[0]-to.get_position());to.store_buffer(pad)
			if e[1]==0:continue
			if at!=e[2]:at=e[2];from=FileAccess.open(at,FileAccess.READ)
			from.seek(e[3]);to.store_buffer(from.get_buffer(e[1]))
	to=null;built=_size(PART)==size and FileAccess.get_sha256(PART)==sha

func _off(work:Callable) -> void:      # 화면이 멈추지 않게 뒤에서 한다
	var id:=WorkerThreadPool.add_task(work)
	while not WorkerThreadPool.is_task_completed(id):await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(id)

func _join() -> void:
	if not FileAccess.file_exists(MORE):return
	if not sound:_drop(MORE);return
	if not FileAccess.file_exists(PART):DirAccess.rename_absolute(MORE,PART);return
	var from:=FileAccess.open(MORE,FileAccess.READ);var to:=FileAccess.open(PART,FileAccess.READ_WRITE);to.seek_end()
	while from.get_position()<from.get_length():to.store_buffer(from.get_buffer(1048576))
	from=null;to=null;_drop(MORE)

func _peek(n:int) -> PackedByteArray:
	var b:=_read(PART,n)
	if b.size()<n:b.append_array(_read(MORE,n-b.size()))
	return b
static func _read(path:String,n:int) -> PackedByteArray:
	var f:=FileAccess.open(path,FileAccess.READ)
	return f.get_buffer(n) if f!=null else PackedByteArray()
static func _size(path:String) -> int:
	var f:=FileAccess.open(path,FileAccess.READ)
	return f.get_length() if f!=null else 0
static func _write(path:String,text:String) -> void:
	var f:=FileAccess.open(path,FileAccess.WRITE)
	if f!=null:f.store_string(text)
static func _drop(path:String) -> void:
	if FileAccess.file_exists(path):DirAccess.remove_absolute(path)

## 게임이 켜진 뒤: 받는 동안에는 맨 위 왼쪽에 작게, 다 되면 잠깐 크게 알린다
func _draw() -> void:
	if font==null or state=="fail":return
	var ready:bool=state=="ready"
	_say(Vector2(12,top-9),"껐다 켜면 새 버전" if ready else ("새 버전 확인 중" if state=="build" else ("새 버전 받는 중" if need==0 else "새 버전 받는 중 %d%%"%int(share()*100))),Color("ffe9a8") if ready else Color("9fefff"))
	var show:float=smoothstep(0.0,.3,shown)*(1.0-smoothstep(8.0,8.4,shown))
	if show<=0.0:return
	var text:="새 버전 %s 준비됐어요. 껐다 켜면 적용돼요"%label;var wide:float=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x+20
	var r:=Rect2(roundf((get_viewport_rect().size.x-wide)*.5),roundf(top-22.0+26.0*show),wide,20)
	draw_rect(r.grow(1),Color("e8b54a",show));draw_rect(r,Color(Color("0a1630"),show*.96))
	draw_string(font,r.position+Vector2(10,14),text,HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color(1,.95,.80,show))
func _say(p:Vector2,text:String,color:Color) -> void:
	for d in [Vector2(-1,0),Vector2(1,0),Vector2(0,-1),Vector2(0,1)]:draw_string(font,p+d,text,HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color(0,.02,.08,.85))
	draw_string(font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,10,color)

## 옛 앱(2.40까지)의 켜기 화면은 게임이 켜지면 숫자가 멈추고, 끊기면 받은 조각을 버린다. 아직 받고 있으면 여기서 이어받는다
static func adopt(game:Node,wait:=12.0) -> void:
	var app:Node=game.get_viewport().get_parent()      # 게임 화면 → 상자 → 켜기 화면
	if app!=null:app=app.get_parent()
	if app==null or not "want_code" in app or "updater" in app:return
	var old:HTTPRequest=app.http;var before:=-1;var quiet:=0.0
	while true:      # 끊겨서 쉬는 중이거나 다 받아 확인하는 중이면 기다린다
		await game.get_tree().process_frame
		if not app.fetching:return
		if old.get_http_client_status()==HTTPClient.STATUS_DISCONNECTED:continue
		var now:int=old.get_downloaded_bytes()
		if before>=0 and now>before or quiet>wait:break
		quiet+=minf(game.get_process_delta_time(),.25);before=now
	if old.request_completed.is_connected(app._on_download):old.request_completed.disconnect(app._on_download)
	app.fetching=false
	var good:bool=old.get_body_size()+(_size(OLD[0]) if old.download_file==OLD[1] else 0)==app.expected_size      # 오류 글이 아니라 묶음을 받고 있었다
	if quiet<=wait:old.cancel_request()      # 먹통인 회선을 끊으면 게임이 통째로 멈춘다. 그때는 버려 둔다
	var kept:=PackedByteArray()
	for p in OLD:
		if FileAccess.file_exists(p) and (good or p!=old.download_file):kept.append_array(FileAccess.get_file_as_bytes(p))
		_drop(p)
	if _read(PART_TAG,64).get_string_from_utf8()!=app.expected_hash or _size(PART)+_size(MORE)<kept.size():
		_drop(MORE);_write(PART_TAG,app.expected_hash);var f:=FileAccess.open(PART,FileAccess.WRITE);f.store_buffer(kept);f=null
	if "badge" in app:app.badge.hide()
	var u:Node2D=load("res://boot/updater.gd").new();u.font=app.font;u.top=game.top_y;u.z_index=50;app.add_child(u)
	u.begin(app.UPDATE_BASE,app.want_code,app.want_name,app.expected_hash,app.expected_size)
