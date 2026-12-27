extends SceneTree
const PORT:=18941
const HERE:="http://127.0.0.1:18941/"
class Probe extends "res://root.gd":
 func _ready()->void:pass
 func _start()->void:started=true
## 묶음을 내려 주는 가짜 서버. 끊거나(cut), 입을 다물거나(hush), 이어받기를 모르거나(deaf), 그새 새 버전이 나온(gone) 서버를 흉내 낸다
class Server:
 var tcp:=TCPServer.new();var th:=Thread.new();var on:=true;var held:=[]
 var file:=PackedByteArray();var info:="";var asks:=[];var cut:=0;var hush:=0;var deaf:=false;var gone:=false
 func _init()->void:tcp.listen(PORT,"127.0.0.1");th.start(loop)
 func stop()->void:on=false;th.wait_to_finish();held.clear();tcp.stop()
 func fresh(f:PackedByteArray)->void:file=f;asks=[];cut=0;hush=0;deaf=false;gone=false
 func loop()->void:
  while on:
   if tcp.is_connection_available():serve(tcp.take_connection())
   else:OS.delay_msec(1)
 func serve(c:StreamPeerTCP)->void:
  var q:="";var t:=Time.get_ticks_msec()
  while not q.contains("\r\n\r\n") and Time.get_ticks_msec()-t<2000:
   c.poll();var n:=c.get_available_bytes()
   if n>0:q+=c.get_utf8_string(n)
   else:OS.delay_msec(1)
  if q.contains("version.json"):c.put_data(("HTTP/1.1 200 OK\r\nContent-Length: %d\r\n\r\n%s"%[info.to_utf8_buffer().size(),info]).to_utf8_buffer());held.append(c);return
  if gone:c.put_data("HTTP/1.1 409 Conflict\r\nContent-Length: 4\r\n\r\nnope".to_utf8_buffer());held.append(c);return
  var a:=0;var z:=file.size()-1;var ranged:=q.contains("Range: bytes=")
  if ranged:
   var s:=q.get_slice("Range: bytes=",1).get_slice("\r\n",0);a=int(s.get_slice("-",0));z=int(s.get_slice("-",1)) if s.get_slice("-",1)!="" else z
  asks.append([a,z])
  if ranged and not deaf:c.put_data(("HTTP/1.1 206 Partial Content\r\nContent-Range: bytes %d-%d/%d\r\nContent-Length: %d\r\n\r\n"%[a,z,file.size(),z-a+1]).to_utf8_buffer())
  else:a=0;z=file.size()-1;c.put_data(("HTTP/1.1 200 OK\r\nContent-Length: %d\r\n\r\n"%file.size()).to_utf8_buffer())
  var sent:=0
  while a<=z and on:
   var n:=mini(20000,z-a+1)
   if c.put_data(file.slice(a,a+n))!=OK:return
   a+=n;sent+=n;OS.delay_msec(4)
   if cut>0 and sent>=cut:c.disconnect_from_host();return
   if hush>0 and sent>=hush:held.append(c);return
  held.append(c)
## 2.40까지의 켜기 화면이 가진 것
class OldApp extends Node2D:
 const UPDATE_BASE:=HERE
 var http:HTTPRequest;var fetching:=true;var want_code:=0;var want_name:="";var expected_hash:="";var expected_size:=0;var font:Font;var badge:=Node2D.new()
 func _on_download(_a:int,_b:int,_c:PackedStringArray,_d:PackedByteArray)->void:pass
class Game extends Node2D:
 var top_y:=28.0
var failures:Array=[]
var server:Server
var last:=[]      # 방금 끝난 받기의 [받을 양, 받은 양]
var U:=preload("res://boot/updater.gd")
func check(ok:bool,label:String)->void:
 if not ok:failures.append(label);push_error(label)
func _put(p:String,b:PackedByteArray)->void:
 var f:=FileAccess.open(p,FileAccess.WRITE);f.store_buffer(b);f=null
func _put_text(p:String,t:String)->void:_put(p,t.to_utf8_buffer())
func _bytes(p:String)->PackedByteArray:return FileAccess.get_file_as_bytes(p) if FileAccess.file_exists(p) else PackedByteArray()
func _sha(b:PackedByteArray)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(b);return h.finish().hex_encode()
func _md5(b:PackedByteArray)->PackedByteArray:
 var h:=HashingContext.new();h.start(HashingContext.HASH_MD5)
 if not b.is_empty():h.update(b)
 return h.finish()
func _noise(n:int,s:int)->PackedByteArray:
 var g:=RandomNumberGenerator.new();g.seed=s;var b:=PackedByteArray();b.resize(n)
 for i in n:b[i]=g.randi()&255
 return b
## automation/delta_pack.py의 write_pck과 같은 모양. items=[[이름, 내용], …]
func _pack(items:Array)->PackedByteArray:
 var index:=PackedByteArray();var body:=PackedByteArray()
 for e in items:
  var name_:PackedByteArray=str(e[0]).to_utf8_buffer();name_.append(0)
  while name_.size()%4:name_.append(0)
  var r:=PackedByteArray();r.resize(20);r.encode_u32(0,name_.size());index.append_array(r.slice(0,4)+name_);r.encode_u64(0,body.size());r.encode_u64(8,e[1].size())
  index.append_array(r.slice(0,16)+_md5(e[1]));r.fill(0);index.append_array(r.slice(0,4));body.append_array(e[1])
  while body.size()%16:body.append(0)
 var h:=PackedByteArray();h.resize(100);h.encode_u32(0,0x43504447);h.encode_u32(4,2);h.encode_u32(8,4);h.encode_u32(12,4);h.encode_u32(16,1)
 var base:int=(100+index.size()+15)/16*16;h.encode_u64(24,base);h.encode_u32(96,items.size());h.append_array(index);h.resize(base);return h+body
func _wipe(m)->void:
 for p in [m.CUR,m.CUR_VER,m.NEXT,m.NEXT_VER,m.NEXT_VER+".tmp",U.PART,U.MORE,U.PART_TAG]+U.OLD:
  if FileAccess.file_exists(p):DirAccess.remove_absolute(p)
func _start(b:PackedByteArray,c:=242)->Node2D:
 var u:Node2D=U.new();root.add_child(u);u.begin(HERE,c,"2.42",_sha(b),b.size());return u
func _until(ok:Callable,sec:=20.0)->bool:
 var t:=Time.get_ticks_msec()
 while not ok.call():
  if Time.get_ticks_msec()-t>sec*1000:return false
  await process_frame
 return true
func _finish(u:Node2D,b:PackedByteArray,m,label:String)->void:
 check(await _until(func():return u.state in ["ready","fail"]),label+": 끝나지 않는다")
 check(u.state=="ready" and _bytes(m.NEXT)==b and _bytes(m.NEXT_VER).get_string_from_utf8()=="242|2.42" and not FileAccess.file_exists(U.PART),label+": 서버의 묶음과 똑같지 않다")
 last=[u.need,u.got];u.queue_free();await process_frame
func _initialize()->void:call_deferred("run")
func run()->void:
 var m=Probe.new();root.add_child(m);m.set_process(false)
 for size in [1000000,59319104,80000000]:
  var d:Dictionary=m.transfer_snapshot(size/2,size,7)
  check(is_equal_approx(d.progress,.5) and d.total==size,"manifest size controls progress not response metadata")
  m.update_phase="download";m.expected_size=size;m.received_bytes=size/2;m.progress=d.progress
  check(m.transfer_detail().contains("%.1f MB"%(size/1000000.0)),"actual decimal MB for each file size")
 check(m.transfer_snapshot(500,-1,-1).progress<0,"unknown total never fabricates percent")
 check(m.transfer_snapshot(200,100).progress==1,"progress caps at100")
 m.update_phase="checking";m.progress=1;check(not m.transfer_detail().contains("%"),"manifest request cannot show download completion")
 var copy:=FileAccess.get_file_as_string("res://boot/title_back.gd");var from:=FileAccess.get_file_as_string("res://addons/reservoir/title_storm.gd")
 check(copy.ends_with(from) and copy.length()-from.length()<500,"boot backdrop stays identical to the game title")
 DirAccess.make_dir_recursive_absolute(m.UPD_DIR)
 var good:=PackedByteArray([71,68,80,67,1,2,3,4])
 # 1) 지난번에 받아 둔 새 버전은 켤 때 적용된다 / 더 낮은 버전은 버려진다
 _wipe(m);_put(m.NEXT,good);_put_text(m.NEXT_VER,"999|9.99");m._apply_pending()
 check(_bytes(m.CUR)==good and m._local_code()==999 and m._local_name()=="9.99" and not FileAccess.file_exists(m.NEXT),"pending update applied at launch")
 _put(m.NEXT,PackedByteArray([71,68,80,67,9]));_put_text(m.NEXT_VER,"5|0.05");m._apply_pending()
 check(_bytes(m.CUR)==good and not FileAccess.file_exists(m.NEXT),"older pending is discarded and installed kept")
 # 2) 폰에 없는 데까지만 받고 나머지는 가진 파일로 채운다. 폰: 지난 묶음(keep은 같고 old는 다름)과 APK에 든 파일(root.gd)
 server=Server.new()
 var keep:=_noise(150001,1);var res_:=_bytes("res://root.gd");var tail:=[["zz/keep.bin",keep],["root.gd",res_],["zz/empty.bin",PackedByteArray()]]
 var items:=[["zz/new.bin",_noise(200003,2)],["zz/old.bin",_noise(90001,3)]]+tail;var pack:=_pack(items);var cur:=_pack([["zz/empty.bin",PackedByteArray()],["zz/old.bin",_noise(90001,4)],["zz/keep.bin",keep]])
 var parsed:Array=U.table(pack);check(parsed.size()==5 and parsed[1][0]=="zz/old.bin" and pack.slice(parsed[1][1],parsed[1][1]+parsed[1][2])==items[1][1],"파일표를 읽지 못한다")
 var enough:int=parsed[1][1]+parsed[1][2]
 _wipe(m);_put(m.CUR,cur);server.fresh(pack);var u:=_start(pack);await _finish(u,pack,m,"가진 파일로 채우기")
 check(last[0]==enough and server.asks==[[0,pack.size()-1]] and last[1]<pack.size(),"폰에 있는 것까지 받는다 %s %s"%[server.asks,last])
 # 3) 끊겨도 받은 데서 이어 받는다
 _wipe(m);_put(m.CUR,cur);server.fresh(pack);server.cut=60000;u=_start(pack);await _finish(u,pack,m,"끊기는 회선")
 var starts:=server.asks.map(func(a):return a[0]);var sorted_:=starts.duplicate();sorted_.sort();check(starts.size()>=4 and starts==sorted_ and starts.count(0)==1,"끊기면 처음부터 다시 받는다 %s"%[starts])
 # 4) 먹통이 된 회선은 스스로 끊고 잇는다. 그동안 화면은 멈추지 않는다
 _wipe(m);_put(m.CUR,cur);server.fresh(pack);server.hush=100000;u=_start(pack);u.patience=.3;var frames:=Engine.get_process_frames();await _finish(u,pack,m,"먹통 회선");check(Engine.get_process_frames()-frames>20 and server.asks.size()>=3,"먹통 회선에서 화면이 멈춘다")
 # 5) 앱을 끄면 받던 조각이 남고 다음에 이어 받는다. 다른 버전의 조각은 버린다
 _wipe(m);_put(m.CUR,cur);server.fresh(pack);u=_start(pack);await _until(func():return u.got>120000);u.free();server.asks=[];u=_start(pack);await _finish(u,pack,m,"껐다 켠 뒤");check(server.asks[0][0]>=100000,"껐다 켜면 처음부터 받는다")
 _wipe(m);_put(U.PART,_noise(5000,9));_put_text(U.PART_TAG,"a".repeat(64));server.fresh(pack);u=_start(pack);await _finish(u,pack,m,"다른 버전의 조각");check(server.asks[0][0]==0,"다른 버전의 조각에 이어 붙인다")
 # 6) 폰에 있던 파일이 망가져 채운 결과가 틀리면 나머지도 받아서 맞춘다
 var bad:=cur.duplicate();bad[bad.size()-100]^=1;_wipe(m);_put(m.CUR,bad);server.fresh(pack);u=_start(pack);await _finish(u,pack,m,"망가진 파일");check(server.asks.size()==2 and server.asks[1][0]==enough,"나머지만 더 받지 않는다 %s"%[server.asks])
 # 7) 이어받기를 모르는 서버, 순서가 섞인 옛 묶음, 묶음이 아닌 파일
 _wipe(m);_put(m.CUR,cur);server.fresh(pack);server.cut=60000;server.deaf=true;u=_start(pack);await _until(func():return server.asks.size()>1);server.cut=0;await _finish(u,pack,m,"이어받기를 모르는 서버")
 var mixed:=_pack(tail+items.slice(0,2));_wipe(m);_put(m.CUR,cur);server.fresh(mixed);u=_start(mixed);await _finish(u,mixed,m,"옛 순서의 묶음")
 # 8) 받은 것이 서버가 알려 준 sha256과 다르거나, 그새 더 새 버전이 나오면 적용하지 않는다
 _wipe(m);server.fresh(pack);u=U.new();root.add_child(u);u.begin(HERE,242,"2.42","0".repeat(64),pack.size());await _until(func():return u.state=="fail");check(u.state=="fail" and not FileAccess.file_exists(m.NEXT) and not FileAccess.file_exists(U.PART),"hash mismatch rejected");u.queue_free()
 _wipe(m);server.fresh(pack);server.gone=true;u=_start(pack);await _until(func():return u.state=="fail");check(u.state=="fail" and not FileAccess.file_exists(m.NEXT),"새 버전이 또 나왔을 때");u.queue_free()
 # 9) 켜기 화면: 제때 다 받으면 바로 적용하고 시작한다. 게임이 먼저 켜졌으면 다음 실행 몫으로 둔다
 var src:=FileAccess.get_file_as_string("res://root.gd").replace("https://nakshiworld-update-kr.znzkznzk96.workers.dev/",HERE).replace("func _start() -> void:\n","func _start() -> void:\n\tstarted=true;return\n")
 var boot:=GDScript.new();boot.source_code=src;check(boot.reload()==OK,"켜기 화면을 읽지 못한다")
 server.info=JSON.stringify({"code":242,"name":"2.42","size":pack.size(),"sha256":_sha(pack)})
 for late in [false,true]:
  _wipe(m);_put(m.CUR,cur);_put_text(m.CUR_VER,"241|2.41");server.fresh(pack);var app=Node2D.new();app.set_script(boot);root.add_child(app)
  check(await _until(func():return app.updater!=null and app.progress>.2),"켜기 화면이 받기를 시작하지 않는다")
  check(app.total_bytes==enough and not app.started,"받을 양이 전체 크기로 보인다")
  if late:app.started=true
  check(await _until(func():return not app.fetching),"켜기 화면의 받기가 끝나지 않는다")
  check(_bytes(m.NEXT if late else m.CUR)==pack and _bytes(m.NEXT_VER if late else m.CUR_VER).get_string_from_utf8()=="242|2.42" and app.started,"켜기 화면: "+("다음 실행 몫" if late else "바로 적용"))
  if late:app._apply_pending();check(_bytes(m.CUR)==pack and app._local_code()==242,"next launch applies it")
  app.free()
 # 10) 옛 앱(2.40까지)의 켜기 화면이 받던 것을 게임이 이어받는다: 받는 중(조각을 나누던 앱과 바로 받던 앱), 먹통
 for kind in ["조각","바로","먹통"]:
  _wipe(m);_put(m.CUR,cur);server.fresh(pack);if kind=="먹통":server.hush=100000
  var app:=OldApp.new();app.want_code=242;app.want_name="2.42";app.expected_hash=_sha(pack);app.expected_size=pack.size();app.http=HTTPRequest.new();app.http.use_threads=true;app.http.download_file=U.OLD[0 if kind=="바로" else 1];app.add_child(app.http);app.add_child(app.badge);root.add_child(app)
  if kind=="조각":_put(U.OLD[0],pack.slice(0,30000))      # 지난번에 받다 만 앞부분
  var box:=SubViewportContainer.new();var sv:=SubViewport.new();var g:=Game.new();app.add_child(box);box.add_child(sv);sv.add_child(g)
  app.http.request_completed.connect(app._on_download);app.http.request(HERE+"patch.pck?v=242",["Range: bytes=30000-"] if kind=="조각" else []);await _until(func():return app.http.get_downloaded_bytes()>50000)
  U.adopt(g,.4);check(await _until(func():return not app.fetching),"옛 앱에서 이어받지 않는다: "+kind);server.hush=0
  u=null
  for c in app.get_children():
   if c.get_script()==U:u=c
  check(u!=null and not app.badge.visible,"옛 앱의 받기를 넘겨받지 못했다: "+kind)
  if u!=null:
   await _finish(u,pack,m,"옛 앱에서 이어받기("+kind+")");check(server.asks.size()==1 or server.asks[1][0]>(70000 if kind=="조각" else 40000),"이어받지 않고 처음부터 받는다: %s %s"%[kind,server.asks])
  if kind!="먹통":app.free()
  else:app.hide()      # 옛 받기는 먹통인 채 버려 둔다. 서버가 회선을 놓으면 끝난다
 server.stop();await _until(func():return false,.3)
 # 11) 예전 방식 파일 정리
 _put("user://patch.pck",good);_put_text("user://patch_ver.txt","50|0.50");m._drop_legacy()
 check(not FileAccess.file_exists("user://patch.pck") and not FileAccess.file_exists("user://patch_ver.txt"),"legacy full patch removed")
 _wipe(m)
 print("UPDATER_VERIFY failures=",failures);m.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
