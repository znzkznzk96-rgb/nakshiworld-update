extends RefCounted
var owner_ref:WeakRef
var v:
 get:return owner_ref.get_ref() if owner_ref else null
 set(value):owner_ref=weakref(value)
var data
const SoldierCard=preload('res://addons/expedition/soldier_card.gd')
var modal_rects:Dictionary={}
func sprite(m,id,box,star=1):v.sprite(m,id,box,0,1.0,star)
func button(m,key,r,txt):v.button(m,key,r,txt)
func label(m,s,p,size=9,c=Color("493421"),center=false,w=220):m._text(s,p,size,c,center,w)
func stars(m,u,p,center=false):
 label(m,"★".repeat(int(u.star)),p,10,Color("a57425"),center,70)
func draw(owner,m,y:float,bottom:float)->void:
 v=owner;data=v.data;v.role_badges=[]
 var variant:int=1
 var compact:bool=bottom-y<350
 if v.formation_uid>=0 and m.get_viewport_rect().size.y<620:comparison(m,false);return
 var green:=Color("39715c")
 label(m,"출전 편성",Vector2(20,y+10),10)
 label(m,"%d / 3"%data.team.size(),Vector2(238,y+10),9,green,true,30)
 label(m,data.form_text(data.formation()),Vector2(143,y+10),8,Color("a8671c"),true,150)
 y+=18
 var names:Array=["전열","중열","후열"]
 var chip:Array=[Color("b3402f"),Color("c8962b"),Color("3f78c4")]
 for visual in 3:
  var slot:int=2-visual
  var u:Dictionary=data.unit(data.team[slot]) if slot<data.team.size() else {}
  var cr:=Rect2(135+(visual-1)*78-28,y+18,SoldierCard.W,SoldierCard.H)
  var tag:=Rect2(cr.position.x,y,SoldierCard.W,16)
  m._ui_rect(tag,Color("3a2a18"));m._ui_rect(tag.grow(-1),chip[slot])
  label(m,names[slot],tag.position+Vector2(20,12),8,Color("fff4d6"),true,36)
  if not u.is_empty():
   var spec:Dictionary=data.catalog.soldiers[int(u.id)]
   v.role_badges.push_front({"role":spec.role,"rect":cr})
   SoldierCard.draw(v,m,cr,u,0,false,false)
   var xr:=Rect2(tag.end.x-16,tag.position.y,16,16)
   m._ui_rect(xr,Color("3a2a18"));m._ui_rect(xr.grow(-1),Color("7a4f26"))
   label(m,"×",xr.position+Vector2(8,12),9,Color("fff4d6"),true,16)
   v.rects["clear_slot:%d"%slot]=xr.grow(3)
  else:
   m._ui_rect(cr,Color("3a2a18"));m._ui_rect(cr.grow(-1),Color("cdbf9c"));m._ui_rect(cr.grow(-3),Color("e6dcc0"))
   label(m,"+",cr.get_center()+Vector2(0,-2),14,Color("b99460"),true,30)
   label(m,"빈 자리",cr.get_center()+Vector2(0,18),8,Color("75614d"),true,52)
  v.rects["slot:%d"%slot]=cr
  if visual<2:label(m,"▶",Vector2(135+(visual-1)*78+39,y+18+SoldierCard.H/2.0+4),8,Color("b99460"),true,14)

 y+=18+SoldierCard.H+8
 if v.formation_uid>=0:comparison(m,false);return
 for i in 4:
  var r:=Rect2(18+i*59,y,57,20)
  button(m,"role_filter:"+["all","attack","defense","support"][i],r,["전체","공격","방어","지원"][i])
  if v.role_filter==["all","attack","defense","support"][i]:v.management.select(m,r)
 y+=26
 var units:Array=data.soldiers.filter(func(u):return v.role_filter=="all" or data.catalog.soldiers[int(u.id)].role==v.role_filter)
 v.formation_viewport=Rect2(18,y,236,maxf(64,bottom-y-20))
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
 label(m,"%d마리 · 눌러서 배치 · 위아래로 밀기"%units.size(),Vector2(135,bottom-7),8,Color("75614d"),true,234)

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
func _unit_card(m,r:Rect2,u:Dictionary,title:String,hot:bool)->void:
 var muted:=Color("75614d")
 if u.is_empty():
  m._ui_rect(r,Color("5a3a1e"));m._ui_rect(r.grow(-1),Color("e6dcc0"))
  m._ui_rect(Rect2(r.position,Vector2(r.size.x,13)),Color("cdbf9c"))
  label(m,title,r.position+Vector2(r.size.x/2,10),8,Color("5a3a1e"),true,r.size.x-6)
  label(m,"빈 자리",r.get_center()+Vector2(0,6),10,muted,true,r.size.x-8)
  return
 var spec:Dictionary=data.catalog.soldiers[int(u.id)];var st:int=clampi(int(u.star),1,3)-1
 var role:Color=SoldierCard.ROLE_INK[spec.role]
 var edge:Color=SoldierCard.EDGE[st]
 if hot and int(m.ui_clock*3)%2==0:edge=SoldierCard.GOLD
 m._ui_rect(r,edge);m._ui_rect(r.grow(-2),SoldierCard.BG[st])
 var band:=Rect2(r.position+Vector2(2,2),Vector2(r.size.x-4,12))
 m._ui_rect(band,Color("17565d") if hot else Color("cdbf9c"))
 label(m,title,band.position+Vector2(band.size.x/2,9),8,Color("fff4d6") if hot else Color("5a3a1e"),true,band.size.x-6)
 var cx:float=r.position.x+r.size.x/2;var base:float=r.position.y+58
 var bob:float=float(int(m.ui_clock*2.4)%2)
 v.sprite(m,int(u.id),Rect2(cx-28,r.position.y+16-bob,56,50),0,1.0,v.look(u))
 label(m,spec.name,Vector2(cx,r.position.y+76),9,Color("5a3a1e"),true,r.size.x-8)
 var ry:float=r.position.y+r.size.y-12
 m._ui_rect(Rect2(r.position.x+2,ry-2,r.size.x-4,12),SoldierCard.STRIP)
 m._ui_texture_rect(v.textures["role_"+spec.role],Rect2(r.position.x+6,ry-1,10,10))
 label(m,v.ROLES[spec.role],Vector2(r.position.x+19,ry+7),8,role,false,24)
 label(m,"★".repeat(int(u.star)),Vector2(r.position.x+r.size.x-44,ry+7),8,SoldierCard.STAR_INK,true,30)
 label(m,"+%d"%int(u.get("level",0)),Vector2(r.end.x-14,ry+7),8,Color("5a3a1e"),true,20)
func comparison(m,cards:bool):
 var green:=Color("39715c");var red:=Color("a44e3c");var muted:=Color("75614d")
 var old:Dictionary=data.unit(data.team[v.formation_target]) if v.formation_target<data.team.size() else {};var chosen:Dictionary=data.unit(v.formation_uid)
 var before:Dictionary=data.stats(old) if not old.is_empty() else {"atk":0,"hp":0,"def":0};var after:Dictionary=data.stats(chosen)
 var key:String="%d:%d"%[v.formation_uid,v.formation_target]
 if key!=anim_key:anim_key=key;anim_t0=m.ui_clock
 var t:float=clampf((m.ui_clock-anim_t0)/0.6,0,1);var ease:float=1.0-pow(1.0-t,2)
 # Keep the existing popup size and place it in the middle of the dimmed scene.
 v.management.dim(m,Rect2(12,roundf((m.get_viewport_rect().size.y-326)/2),246,326))
 var dy:float=roundf((m.get_viewport_rect().size.y-326)/2)-282
 var r:=Rect2(12,282+dy,246,326);var o:=r.position
 modal_rects={}
 m._ui_style_box(m.sb_chip,r)
 label(m,"병사 배치",o+Vector2(13,20),12)
 for i in 3:
  var tr:=Rect2(o+Vector2(11+i*76,26),Vector2(72,23))
  m._ui_style_box(m.sb_btn,tr)
  if i==2-v.formation_target:v.management.select(m,tr)
  modal_rects["target:%d"%(2-i)]=tr
  label(m,["후열","중열","전열"][i],tr.get_center()+Vector2(0,4),10,green if i==2-v.formation_target else muted,true,66)
 var names:Array=["전열","중열","후열"]
 _unit_card(m,Rect2(o+Vector2(11,54),Vector2(100,92)),old,"현재 "+names[v.formation_target],false)
 _unit_card(m,Rect2(o+Vector2(135,54),Vector2(100,92)),chosen,"교체할 병사",true)
 _gold_arrow(m,o+Vector2(123,103))
 # Stats: icon, name, now -> after, delta, fixed columns plus a comparison gauge.
 for i in 3:
  var k:String=["atk","hp","def"][i];var delta:int=after[k]-before[k];var yy:float=o.y+151+i*21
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
 var ry:float=o.y+216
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
  var bx:=Rect2(o.x+10+i*118,o.y+231,108,52)
  var good_box:bool=i==1
  m._ui_rect(bx,Color("5a3a1e"));m._ui_rect(bx.grow(-1),Color("e1e7d8") if good_box else Color("efded0"))
  m._ui_rect(Rect2(bx.position+Vector2(1,1),Vector2(bx.size.x-2,12)),green if good_box else Color("8b5a4a"))
  label(m,"새로 적용되는 효과" if good_box else "사라지는 효과",bx.position+Vector2(bx.size.x/2,10),8,Color("fff4d6"),true,bx.size.x-6)
  var txt:String="없음"
  if good_box:txt=v.management.skill_description(chosen)
  elif not old.is_empty():txt=v.management.skill_description(old)
  label(m,m._ui_wrap(txt,8,bx.size.x-10,4),bx.position+Vector2(5,25),8,Color("493421") if txt!="없음" else muted,false,bx.size.x-8)
 for i in 2:
  var br:=Rect2(o.x+10+i*118,o.y+289,108,29)
  modal_rects["confirm" if i==1 else "cancel_button"]=br
  if i==0:modal_rects["cancel"]=br
  m._ui_style_box(m.sb_btn,br)
  if i==1:
   m._ui_rect(br.grow(-4),Color("07515c"));m._ui_rect(Rect2(br.position+Vector2(6,5),Vector2(br.size.x-12,2)),Color("16a4ab"));m._ui_rect(Rect2(br.position+Vector2(6,br.size.y-8),Vector2(br.size.x-12,3)),Color("07323b"))
  label(m,["취소",names[v.formation_target]+(" 교체" if not old.is_empty() else "에 배치")][i],br.get_center()+Vector2(0,4),10,Color("fff0d1") if i==1 else muted,true,100)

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
