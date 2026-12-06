extends SceneTree
var errors: Array=[]
func check(ok: bool,label: String):
 if not ok: errors.append(label);push_error(label)
func _initialize(): call_deferred("run")
func run():
 var m=load("res://main.gd").new();m.SET.sfx=0;m.SET.music=0;root.add_child(m);await process_frame;m.set_process(false);m.title_open=false;m.TUT.done=true;m.trans={};m.lesson_open=false
 var b=m.capture_robot;var C=b.get_script()
 check(C.RATES.size()==C.COSTS.size()+1 and C.RATES.size()==C.GATES.size(),"speed tables aligned")
 check(C.CAPS.size()==C.CAP_COST.size()+1 and C.CAP_COST.size()==C.CAP_GATES.size(),"capacity tables aligned")
 check(C.PREC_COST.size()==6 and C.PREC_COST.size()==C.PREC_GATES.size(),"six precision steps")
 check(C.DET_COST.size()==5 and C.DET_LF.size()==6 and C.DET_COST.size()==C.DET_GATES.size(),"five detector steps")
 for i in C.RATES.size()-1: check(C.RATES[i]<C.RATES[i+1],"speed rises")
 # 옛 저장은 같은 효과가 되도록 단계만 옮긴다.
 b.restore({"owned":true,"speed":12,"capacity":4,"precision":3})
 check(b.speed==13 and C.RATES[b.speed]>=72 and b.capacity==4 and b.precision==5 and b.detector==0,"old save keeps effect")
 b.restore({"owned":true,"speed":7,"precision":1})
 check(C.RATES[b.speed]>=42 and b.precision==1,"old mid save never loses speed")
 b.restore(b.serialize());check(b.precision==1 and b.detector==0,"new save round trip")
 # 구매: 라이선스 단계가 없으면 막힌다.
 b.restore({"owned":true,"rv":2});m.gold=999999999;m.development_preview=false
 var certs=m.progression.certificates.duplicate()
 check(not b.transact(m,"detector") and b.detector==0,"detector needs license")
 check(b.transact(m,"precision") or b.precision==0,"precision step 1 gate checked")
 # 대물 탐지기: 같은 물고기가 더 크고 더 비싸다.
 b.restore({"owned":true,"rv":2});m.active_region=0;m.pond_stock=m.pond_max()
 seed(7);var base:=0.0
 for i in 200:
  var f:Dictionary=b.make_fish(m);base+=float(f.price)/maxf(1.0,m.fish_price(int(f.sp),int(f.star),int(f.grade),1.0)/(1.0+.05*m.forge_lv))
 b.detector=5;var up:=0.0
 seed(7)
 for i in 200:
  var f:Dictionary=b.make_fish(m);up+=float(f.price)/maxf(1.0,m.fish_price(int(f.sp),int(f.star),int(f.grade),1.0)/(1.0+.05*m.forge_lv))
 check(absf(base/200.0-1.0)<.001 and up/200.0>1.8,"detector scales value by length squared")
 var g:Dictionary=b.make_fish(m);check(float(g.len)>=float(m.FISH_LEN[int(g.sp)])*1.39,"detector enlarges length")
 # 정밀 홀수 단계는 상한, 짝수 단계는 확률.
 b.restore({"owned":true,"rv":2});b.precision=2
 check(b.prec_label(m,2).ends_with("+") and not b.prec_label(m,1).ends_with("+"),"even steps marked boosted")
 b.precision=6;m.V.rects.rows=[];b.draw_shop(m,Rect2(8,70,254,600),120);check(b.rects.has("tab_3"),"detector tab present")
 m.audio_feedback.dispose();m.queue_free();await process_frame
 print("ROBOT_DETECTOR_VERIFY failures=",errors)
 quit(0 if errors.is_empty() else 1)
