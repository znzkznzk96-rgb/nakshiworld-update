extends RefCounted
var owner_ref:WeakRef
var v:
 get:return owner_ref.get_ref() if owner_ref else null
 set(value):owner_ref=weakref(value)
var data
const SoldierCard=preload('res://addons/expedition/soldier_card.gd')
const Q=preload('res://addons/expedition/quarters.gd')
var modal_rects:Dictionary={}
func sprite(m,id,box,star=1):v.sprite(m,id,box,0,1.0,star)
func button(m,key,r,txt):v.button(m,key,r,txt)
func label(m,s,p,size=9,c=Color("493421"),center=false,w=220):m._text(s,p,size,c,center,w)
func draw(owner,m,y:float,bottom:float)->void:
 v=owner;data=v.data;v.role_badges=[]
 var high:float=118.0 if bottom-y>330 else 92.0
 var field:=Rect2(17,y,236,high)
 Q.stage(m,"expo",field)
 var room:Texture2D=v.textures.get("room%d"%(v.selected_round-1),v.textures["room0"]);var wall:=Rect2(field.position,Vector2(236,high-34))      # 고른 방을 배경으로 선다
 m._ui_texture_rect_region(room,wall,v.room_window(room.get_size(),wall.size,0.5),Color(0.62,0.68,0.74));m._ui_rect(Rect2(wall.position+Vector2(0,wall.size.y-1),Vector2(236,2)),Color(0,0,0,0.5))
 var form:String=data.form_text(data.formation());var head:=Rect2(field.position+Vector2(5,5),Vector2(226,14));Q.plate(m,head,Color("c79a4a"),Color(0.03,0.07,0.08,0.82));label(m,form if form!="" else "기본 대형",head.position+Vector2(6,10),9,Color("ffd88a"),false,160);var full:String="%d / 3"%data.team.size();label(m,full,Vector2(head.end.x-6-m._text_w(full,9),head.position.y+10),9,Color("8ff0dc"),false,40)
 var names:Array=["전열","중열","후열"]
 var chip:Array=[Color("b3402f"),Color("c8862b"),Color("3f78c4")]
 for visual in 3:
  var slot:int=2-visual;var u:Dictionary=data.unit(data.team[slot]) if slot<data.team.size() else {}
  var foot:=Vector2(135+(visual-1)*74,field.end.y-28.0);var size:float=60.0 if high>100 else 44.0
  Q.plinth(m,"expo",foot,0.86);var cr:=Rect2(foot.x-33,foot.y-size+2,66,size+18)
  if u.is_empty():
   var pulse:float=0.45+0.35*sin(m.ui_clock*3.0+visual)
   m._outline_text("+",foot+Vector2(0,-12),Color(0.62,1.0,0.9,pulse+0.2),Color("0a2a28"),1.6);label(m,"빈 자리",foot+Vector2(0,-34),8,Color("a8d8cc"),true,60)
  else:
   var spec:Dictionary=data.catalog.soldiers[int(u.id)];Q.hero(v,m,u,foot+Vector2(0,1),size);v.role_badges.push_front({"role":spec.role,"rect":cr})
   Q.stars(m,foot+Vector2(0,9),int(u.star),0,9.0)
   var xr:=Rect2(foot.x+20,field.position.y+22,13,13);Q.plate(m,xr,Color("d8705a"),Color("5a1a12"));label(m,"×",xr.get_center()+Vector2(0,4),9,Color("ffe2d8"),true,13);v.rects["clear_slot:%d"%slot]=xr.grow(4)
  var tag:=Rect2(foot.x-17,field.end.y-13,34,12);m._ui_rect(tag,Color("120a08"));m._ui_rect(tag.grow(-1),chip[slot]);label(m,names[slot],tag.get_center()+Vector2(0,3),8,Color("fff4d6"),true,32)
  v.rects["slot:%d"%slot]=cr
 y+=high+7
 for i in 4:
  var r:=Rect2(17+i*59.5,y,57,22)
  button(m,"role_filter:"+["all","attack","defense","support"][i],r,["전체","공격","방어","지원"][i])
 y+=28
 var units:Array=data.soldiers.filter(func(u):return v.role_filter=="all" or data.catalog.soldiers[int(u.id)].role==v.role_filter)
 v.formation_viewport=Rect2(18,y,236,maxf(64,bottom-y-14))
 v.formation_max_scroll=maxf(0,ceilf(units.size()/4.0)*SoldierCard.PITCH_Y-v.formation_viewport.size.y)
 v.formation_scroll=clampf(v.formation_scroll,0,v.formation_max_scroll)
 var first_command:int=m.ui_commands.size()
 var first_text:int=m.text_items.size()
 for i in units.size():
  var u:Dictionary=units[i]
  var r:=SoldierCard.rect_at(18,y,i,v.formation_scroll)
  var visible:Rect2=r.intersection(v.formation_viewport)
  if not visible.has_area():continue
  SoldierCard.draw(v,m,r,u,1 if int(u.uid) in data.team else 0,false,false)
  v.rects["formation_unit:%d"%u.uid]=visible
 # Keep all card layers in one clipped canvas, including text and texture frames.
 var card_commands:Array=m.ui_commands.slice(first_command)
 var card_text:Array=m.text_items.slice(first_text)
 m.ui_commands.resize(first_command);m.text_items.resize(first_text)
 m.ui_commands.append(["clip_group",v.formation_viewport,card_commands,card_text])
 if v.formation_max_scroll>0:
  m._ui_rect(Rect2(254,y,2,v.formation_viewport.size.y),Color("d3c39e"))
  var thumb:float=maxf(15,v.formation_viewport.size.y*v.formation_viewport.size.y/(ceilf(units.size()/4.0)*SoldierCard.PITCH_Y))
  m._ui_rect(Rect2(254,y+v.formation_scroll/v.formation_max_scroll*(v.formation_viewport.size.y-thumb),2,thumb),Color("9d7c4c"))
 if units.is_empty():label(m,"아직 병사가 없어요\n연성소에서 어혼 둘로 만들어 봐요" if data.soldiers.is_empty() else "이 역할의 병사가 없어요",v.formation_viewport.get_center()-Vector2(0,14),10,Color("6c553b"),true,220)
 label(m,"%d마리 · 누르면 배치해요"%units.size(),Vector2(135,bottom-1),8,Color("75614d"),true,234)
 if v.formation_uid>=0:comparison(m);v.management.lift(m)      # 뒤에는 보던 목록이 비친다

const AlchemyUI=preload('res://addons/expedition/alchemy_ui.gd')
var anim_key:String=""
var anim_t0:float=0.0
func _stat_max(key:String)->float:
 var top:float=1.0
 for u in data.soldiers:top=maxf(top,float(data.stats(u)[key]))
 return top
func _gold_arrow(m,c:Vector2)->void:
 var gold:=Color("f4bd4d");var shade:=Color("c8962b");var lite:=Color("fff0b0");var dark:=Color("5a3a1e")
 # 7x7 chunky pixel arrow (2px cells) pointing right; nudges right in steps.
 var cells:Array=[]
 for row in 7:
  for col in 4:
   if row in [2,3,4]:cells.append(Vector2(col,row))
 for row in 7:cells.append(Vector2(4,row))
 for row in range(1,6):cells.append(Vector2(5,row))
 for row in range(2,5):cells.append(Vector2(6,row))
 cells.append(Vector2(7,3))
 var org:=c+Vector2(-8+float(int(m.ui_clock*3)%2),-7)
 for off in [Vector2(-1,0),Vector2(1,0),Vector2(0,-1),Vector2(0,1)]:
  for q in cells:m._ui_rect(Rect2(org+q*2+off,Vector2(2,2)),dark)
 for q in cells:
  var col:Color=lite if q.y<=1 or (q.y==2 and q.x<4) else (shade if q.y>=5 or (q.y==4 and q.x<4) else gold)
  m._ui_rect(Rect2(org+q*2,Vector2(2,2)),col)
func comparison(m):
 var green:=Color("39715c");var red:=Color("a44e3c");var muted:=Color("75614d")
 var old:Dictionary=data.unit(data.team[v.formation_target]) if v.formation_target<data.team.size() else {};var chosen:Dictionary=data.unit(v.formation_uid)
 var before:Dictionary=data.stats(old) if not old.is_empty() else {"atk":0,"hp":0,"def":0};var after:Dictionary=data.stats(chosen)
 var key:String="%d:%d"%[v.formation_uid,v.formation_target]
 if key!=anim_key:anim_key=key;anim_t0=m.ui_clock
 var t:float=clampf((m.ui_clock-anim_t0)/0.6,0,1);var ease:float=1.0-pow(1.0-t,2)
 var o:=Vector2(12,roundf((m.get_viewport_rect().size.y-326)/2))
 v.management.dim(m,Rect2(17,o.y+5,236,316));v.panel(m,Rect2(10,o.y-3,250,332))
 modal_rects={}
 for i in 3:
  var tr:=Rect2(o+Vector2(11+i*76,8),Vector2(72,23));var on:bool=i==2-v.formation_target
  v.Art.draw_art(m,"button" if on else "card",tr);modal_rects["target:%d"%(2-i)]=tr
  label(m,["후열","중열","전열"][i],tr.get_center()+Vector2(0,4),10,Color("eafff4") if on else muted,true,66)
 var names:Array=["전열","중열","후열"]
 var field:=Rect2(o+Vector2(11,36),Vector2(224,92));Q.stage(m,"expo",field)
 for i in 2:
  var u:Dictionary=chosen if i==1 else old;var foot:=Vector2(field.position.x+54+i*116,field.end.y-20)
  if i==1:Q.glow(m,foot-Vector2(0,26),92.0,Color(0.55,1.0,0.86,0.40+0.08*sin(m.ui_clock*3.0)))
  Q.plinth(m,"expo",foot,0.86);var head:=Rect2(foot.x-48,field.position.y+5,96,14);Q.plate(m,head,Color("5ff0dc") if i==1 else Color("c79a4a"))
  if u.is_empty():label(m,"빈 자리",head.get_center()+Vector2(0,4),9,Color("ffd88a"),true,92);continue
  label(m,data.catalog.soldiers[int(u.id)].name,head.get_center()+Vector2(0,4),9,Color("e2fff8") if i==1 else Color("ffe9c0"),true,92)
  Q.hero(v,m,u,foot+Vector2(0,1),46.0,i==1);Q.stars(m,foot+Vector2(-7,10),int(u.star),0,9.0);label(m,"+%d"%int(u.get("level",0)),foot+Vector2(17,13),8,Color("ffe08a"),true,20)
 _gold_arrow(m,Vector2(field.get_center().x,field.end.y-42))
 # Stats: icon, name, now -> after, delta, fixed columns plus a comparison gauge.
 for i in 3:
  var k:String=["atk","hp","def"][i];var delta:int=after[k]-before[k];var yy:float=o.y+133+i*21
  var good:bool=delta>0;var bad:bool=delta<0
  var ink:Color=Color("2f8a4a") if good else (Color("b3402f") if bad else muted)
  m._ui_rect(Rect2(o.x+10,yy,226,19),Color("e1e7d8") if good else (Color("efded0") if bad else Color("ece3c8")))
  var ic:=Rect2(o.x+13,yy+3,12,12)
  if i==0:m._ui_texture_rect(v.textures["role_attack"],ic)
  elif i==2:m._ui_texture_rect(v.textures["role_defense"],ic)
  else:
   var pat:Array=v.SYMBOLS.hp
   for gy in 9:
    for gx in 9:
     if pat[gy][gx]=="1":m._ui_rect(Rect2(ic.position+Vector2(gx+1,gy+1),Vector2.ONE),Color(v.ROLE_COLORS.hp))
  label(m,["공격력","체력","방어력"][i],Vector2(o.x+29,yy+13),9,Color("493421"),false,38)
  var shown:int=roundi(before[k]+(after[k]-before[k])*ease)
  label(m,str(before[k]),Vector2(o.x+92,yy+13),9,muted,true,30)
  label(m,"→",Vector2(o.x+110,yy+13),9,muted,true,12)
  label(m,str(shown),Vector2(o.x+129,yy+13),9,Color("493421"),true,32)
  var ds:int=shown-before[k]
  label(m,("▲ +%d"%ds) if good else (("▼ %d"%ds) if bad else "동일"),Vector2(o.x+168,yy+13),9,ink,true,44)
  var gr:=Rect2(o.x+194,yy+7,36,5);var top:float=_stat_max(k)
  m._ui_rect(gr,Color("5a3a1e"));m._ui_rect(gr.grow(-1),Color("cdbf9c"))
  var bw:float=floorf((gr.size.x-2)*clampf(before[k]/top,0,1));var aw:float=floorf((gr.size.x-2)*clampf((before[k]+(after[k]-before[k])*ease)/top,0,1))
  if bad:
   m._ui_rect(Rect2(gr.position+Vector2(1,1),Vector2(aw,3)),Color("b99460"))
   m._ui_rect(Rect2(gr.position+Vector2(1+aw,1),Vector2(bw-aw,3)),Color("b3402f"))
  else:
   m._ui_rect(Rect2(gr.position+Vector2(1,1),Vector2(bw,3)),Color("b99460"))
   if aw>bw:m._ui_rect(Rect2(gr.position+Vector2(1+bw,1),Vector2(aw-bw,3)),Color("3fae6a"))
 # Role: icons and colours; guidance stays neutral and never ranks the swap.
 var orole:String=data.catalog.soldiers[int(old.id)].role if not old.is_empty() else ""
 var nrole:String=data.catalog.soldiers[int(chosen.id)].role
 var ry:float=o.y+199
 if orole!="":
  m._ui_texture_rect(v.textures["role_"+orole],Rect2(o.x+13,ry,12,12))
  label(m,v.ROLES[orole],Vector2(o.x+27,ry+10),9,SoldierCard.ROLE_INK[orole],false,28)
  label(m,"→",Vector2(o.x+60,ry+10),9,muted,true,12)
 m._ui_texture_rect(v.textures["role_"+nrole],Rect2(o.x+69,ry,12,12))
 label(m,v.ROLES[nrole],Vector2(o.x+83,ry+10),9,SoldierCard.ROLE_INK[nrole],false,28)
 var next:Array=data.team.duplicate();var at:int=next.find(v.formation_uid)
 if v.formation_target<next.size():
  if at>=0:next[at]=next[v.formation_target]
  next[v.formation_target]=v.formation_uid
 elif at<0:next.append(v.formation_uid)
 var form:String=data.form_text(data.formation(next))
 label(m,form if form!="" else ("같은 역할이에요" if orole==nrole else ("역할이 바뀌어요" if orole!="" else "빈 자리에 배치해요")),Vector2(o.x+114,ry+10),8,muted,false,122)
 for i in 2:
  var bx:=Rect2(o.x+11+i*114,o.y+216,110,64);var good_box:bool=i==1
  v.Art.draw_art(m,"card",bx);var head:=Rect2(bx.position+Vector2(3,3),Vector2(bx.size.x-6,14));m._ui_rect(head,Color("0f5a54") if good_box else Color("6e3a2c"))
  label(m,"새 기술" if good_box else "지금 기술",head.get_center()+Vector2(0,4),8,Color("fff4d6"),true,bx.size.x-6)
  var txt:String="없음"
  if good_box:txt=v.management.skill_description(chosen)
  elif not old.is_empty():txt=v.management.skill_description(old)
  label(m,m._ui_wrap(txt,8,bx.size.x-14,3),bx.position+Vector2(7,28),8,Color("493421") if txt!="없음" else muted,false,bx.size.x-10)
 for i in 2:
  var br:=Rect2(o.x+11+i*72,o.y+286,152 if i==1 else 68,32)
  modal_rects["confirm" if i==1 else "cancel_button"]=br
  if i==0:modal_rects["cancel"]=br
  v.Art.draw_art(m,"teal" if i==1 else "card",br)
  label(m,["취소",names[v.formation_target]+(" 교체" if not old.is_empty() else "에 배치")][i],br.get_center()+Vector2(0,4),12 if i==1 else 10,Color("eafff4") if i==1 else muted,true,br.size.x-8)

func press(owner,m,pos:Vector2):
 v=owner;data=v.data
 for key in modal_rects:
  if not modal_rects[key].has_point(pos):continue
  if str(key).begins_with("cancel"):v.formation_uid=-1;return
  if str(key).begins_with("target:"):v.formation_target=int(str(key).get_slice(":",1));return
  if key=="confirm":
   if data.active():m.show_toast("탐험 중에는 편성을 바꿀 수 없어요",Color("ffdc96"));return
   if data.unit(v.formation_uid).is_empty():v.formation_uid=-1;return
   var previous:Array=data.team.duplicate()
   var source:int=data.team.find(v.formation_uid)
   var target:int=mini(v.formation_target,data.team.size())
   if target<data.team.size():
    if source>=0:data.team[source]=data.team[target]
    data.team[target]=v.formation_uid
   elif source<0 and data.team.size()<3:data.team.append(v.formation_uid)
   if not m._save_game():data.team=previous;m.show_toast("저장하지 못했어요. 다시 시도해 주세요",Color("ffdc96"));return
   v.formation_uid=-1;return
