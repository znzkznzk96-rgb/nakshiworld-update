extends SceneTree
class Probe extends "res://root.gd":
 func _ready()->void:pass
 func _start()->void:started=true
var failures:Array=[]
func check(ok:bool,label:String):
 if not ok:failures.append(label);push_error(label)
func _initialize():call_deferred("run")
func run():
 var m=Probe.new();root.add_child(m);DirAccess.make_dir_recursive_absolute(m.UPD_DIR)
 var u=preload("res://boot/updater.gd").new();root.add_child(u);var p:String=u.PART;var data:=PackedByteArray();data.resize(64*1024*1024);data.fill(71)
 var f:=FileAccess.open(p,FileAccess.WRITE);f.store_buffer(data);f=null
 u.size=data.size();u.sha=FileAccess.get_sha256(p);u.code=1;u.label="0.01"
 var before:float=m.animation_time;var frames:int=Engine.get_process_frames()
 await u._build()
 check(u.state=="ready" and FileAccess.get_sha256(u.NEXT)==u.sha,"verified file becomes the next update")
 check(Engine.get_process_frames()-frames>=15,"64MiB hash spans at least15 completed frames")
 check(m.animation_time>before,"animation advances during verification")
 for q in [u.NEXT,u.NEXT_VER]:DirAccess.remove_absolute(q)
 u.free()
 for phase in ["ready","applying","verifying","loading"]:
  m.update_phase=phase;m.progress=.98;m.received_bytes=980;m.total_bytes=1000
  check(not "%" in m.transfer_detail(),"no frozen percentage during "+phase)
 m.update_phase="download";m.expected_size=1000;m.progress=.98
 check("98%" in m.transfer_detail(),"download still shows real98percent")
 print("UPDATER_SMOOTHNESS_VERIFY failures=",failures)
 m.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
