extends RefCounted
var owner_ref:WeakRef
var v:
 get:return owner_ref.get_ref() if owner_ref else null
var uid:int=-1
var confirm:bool=false
const SoldierCard=preload('res://addons/expedition/soldier_card.gd')
var skill_textures:Dictionary={}
const SKILLS=['drain','bolt','thorns','shield','curse','flurry','regen','heal','mend','weaken','pierce','counter','ward','poison','reflect']
const NAMES=['흡수','전격 화살','독가시','보호막','등불의 격려','연속 베기','재생','긴급 회복','자가 회복','약화','방어 관통','반격','보호 약초','맹독','피해 반사']
func bind(owner):owner_ref=weakref(owner)
func skill_name(u:Dictionary)->String:
 var info:Dictionary=v.data.TIER_SKILLS.info(int(u.id),int(u.star))
 return str(info.name)+' · %d초'%int(info.cd) if not info.is_empty() else NAMES[int(u.id)]
func skill_description(u:Dictionary)->String:
 var info:Dictionary=v.data.TIER_SKILLS.info(int(u.id),int(u.star))
 return str(info.description) if not info.is_empty() else str(v.data.catalog.soldiers[int(u.id)].description)
func text(m,s,p,size=9,center=false,w=220,c=Color('493421')):m._text(s,p,size,c,center,w)
func skill(m,key:String,r:Rect2,star:int=1):
 var i:int=SKILLS.find(key)
 if i<0:return
 var cache_key:String='%d_%02d'%[star,i]
 if not skill_textures.has(cache_key):
  skill_textures[cache_key]=load('res://art/ui/soldier_skills/tiered/t%d_%02d.tres'%[star,i])
 m._ui_texture_rect(skill_textures[cache_key],r)
func select(m,r:Rect2,number:String=''):
 m._ui_rect(r.grow(-1),Color('68411d'),false,3)
 m._ui_rect(r.grow(-2),Color('f4bd4d'),false,2)
 for p in [r.position+Vector2(1,1),r.position+Vector2(r.size.x-6,1),r.end-Vector2(6,6),r.position+Vector2(1,r.size.y-6)]:m._ui_rect(Rect2(p,Vector2(5,5)),Color('ffe49b'))
 if number!='':
  var width:int=23 if number.length()>1 else 14
  var b:=Rect2(r.end.x-width,r.position.y,width,13)
  m._ui_rect(b,Color('68411d'));m._ui_rect(b.grow(-1),Color('f4bd4d'))
  text(m,number,b.position+Vector2(width/2.0,10),8,true,width-2)
func dim(m,cover:Rect2=Rect2()):
 var kept:Array=[]
 for item in m.text_items:
  if cover.has_area() and item[1].y>=cover.position.y-4 and item[1].y<=cover.end.y+12:continue
  var row:Array=item.duplicate();row[6].a*=.28;kept.append(row)
 m.text_items=kept
 m._ui_rect(Rect2(0,0,270,m.get_viewport_rect().size.y),Color(0,0,0,.67))
func modal(m,height:float)->float:
 var y:float=roundf((m.get_viewport_rect().size.y-height)/2)
 dim(m,Rect2(17,y,236,height));v.rects={}
 v.panel(m,Rect2(17,y,236,height));return y
func grid(m,y:float,bottom:float):
 if v.tab==1:
  merge_list(m,y,bottom);return
 var d=v.data
 if v.tab==1:
  text(m,'같은 별 · +3 병사 2마리',Vector2(135,y+8),9,true)
  for i in 2:
   var r:=Rect2(48+i*83,y+15,49,47);v.card(m,r)
   if i<v.selected.size():
    var u:Dictionary=d.unit(v.selected[i]);v.sprite(m,u.id,r.grow(-6),0,1.0,int(u.star));select(m,r,str(i+1))
   else:text(m,'재료 선택',r.get_center()+Vector2(0,3),7,true,46)
  text(m,'+',Vector2(114,y+43),14,true,20)
  text(m,'→ ★'+str(int(d.unit(v.selected[0]).star)+1) if not v.selected.is_empty() else '→ ?',Vector2(233,y+43),9,true,38)
  y+=70
 else:
  for i in 4:
   var r:=Rect2(18+i*59,y,57,22);v.button(m,'manage_filter:'+['all','attack','defense','support'][i],r,['전체','공격','방어','지원'][i])
   if v.role_filter==['all','attack','defense','support'][i]:select(m,r)
  y+=29
 var units:Array=d.soldiers.filter(func(u):return v.tab==1 or v.role_filter=='all' or d.catalog.soldiers[int(u.id)].role==v.role_filter)
 var vh:float=maxf(70.0,floorf(bottom-y-38))
 v.roster_viewport=Rect2(18,y,236,vh)
 v.roster_max_scroll=maxf(0,ceilf(units.size()/4.0)*70-vh)
 v.roster_scroll=clampf(v.roster_scroll,0,v.roster_max_scroll)
 var first_command:int=m.ui_commands.size()
 var first_text:int=m.text_items.size()
 for i in units.size():
  var u:Dictionary=units[i]
  var r:Rect2=SoldierCard.rect_at(18,y,i,v.roster_scroll)
  var visible:Rect2=r.intersection(v.roster_viewport)
  if not visible.has_area():continue
  if v.bulk_mode:SoldierCard.draw(v,m,r,u,1 if int(u.uid) in v.bulk_picks else 0,not d.can_salvage(int(u.uid)))
  else:SoldierCard.draw(v,m,r,u)
  if bool(u.locked):
   v.rects['lock_status:%d'%u.uid]=v.rects['lock_status:%d'%u.uid].intersection(v.roster_viewport)
  v.rects['select:%d'%u.uid]=visible
 var card_commands:Array=m.ui_commands.slice(first_command)
 var card_text:Array=m.text_items.slice(first_text)
 m.ui_commands.resize(first_command);m.text_items.resize(first_text)
 m.ui_commands.append(['clip_group',v.roster_viewport,card_commands,card_text])
 if units.is_empty():text(m,'어혼을 연성해 병사를 만들어 주세요',Vector2(135,y+35),9,true)
 var foot:float=v.roster_viewport.end.y
 if v.bulk_mode:
  v.button(m,'bulk_exit',Rect2(18,foot+6,62,26),'취소')
  var n:int=v.bulk_picks.size()
  v.button(m,'bulk_review',Rect2(86,foot+6,168,26),'%d마리 분해하기'%n if n>0 else '분해할 병사를 고르세요',n>0)
 else:
  text(m,'%d마리 보유'%units.size(),Vector2(18,foot+23),9,false,92)
  v.button(m,'bulk_open',Rect2(116,foot+6,138,26),'분해하기',not units.is_empty())
func rewards(m,element:int,y:float):
 m._ui_texture_rect(v.textures[v.EFILES[element]],Rect2(37,y,25,25))
 text(m,v.data.ELEMENTS[element]+' 어혼 1개',Vector2(73,y+17),9,false,95)
 m._ui_texture_rect(m.icons['coin_s'],Rect2(165,y+2,18,20))
 text(m,'250 비늘',Vector2(188,y+17),9,false,56)
func bulk_modal(m):
 var d=v.data;var counts:Array=[0,0,0,0,0];var risky:int=0
 for uid in v.bulk_picks:
  var u:Dictionary=d.unit(int(uid))
  if u.is_empty():continue
  counts[d.native_element(int(uid))]+=1
  if int(u.star)>=2 or int(u.get('level',0))>0:risky+=1
 var rows:Array=[]
 for e in 5:
  if counts[e]>0:rows.append(e)
 var height:float=56.0+ceilf(rows.size()/2.0)*28+4+34+(14 if risky>0 else 0)+14+46
 var y:float=modal(m,height)
 text(m,'병사 %d마리를 분해할까요?'%v.bulk_picks.size(),Vector2(135,y+24),12,true)
 text(m,'돌려받는 보상',Vector2(135,y+46),10,true)
 var ry:float=y+56
 for i in rows.size():
  var e:int=rows[i];var x:float=28+(i%2)*108;var yy:float=ry+floorf(i/2.0)*28
  m._ui_texture_rect(v.textures[v.EFILES[e]],Rect2(x,yy,25,25))
  text(m,d.ELEMENTS[e]+' 어혼 ×%d'%counts[e],Vector2(x+30,yy+17),9,false,74)
 var cy:float=ry+ceilf(rows.size()/2.0)*28+4
 m._ui_texture_rect(m.icons['coin_s'],Rect2(28,cy,18,20))
 text(m,'%d 비늘'%(250*v.bulk_picks.size()),Vector2(52,cy+16),10,false,120)
 var wy:float=cy+34
 if risky>0:
  text(m,'★2 이상·강화한 병사 %d마리가 있어요'%risky,Vector2(135,wy),9,true,216,Color('a44e3c'));wy+=14
 text(m,'분해한 병사는 사라져요',Vector2(135,wy),9,true,210,Color('a44e3c'))
 v.button(m,'bulk_back',Rect2(28,y+height-40,103,28),'취소')
 v.button(m,'bulk_confirm',Rect2(139,y+height-40,103,28),'분해 확정')
func detail(m):
 var d=v.data;var u:Dictionary=d.unit(uid)
 if u.is_empty():v.opened='alchemy';return
 var spec:Dictionary=d.catalog.soldiers[int(u.id)];var st:Dictionary=d.stats(u)
 var y:float=modal(m,308 if not confirm else 244)
 if confirm:
  text(m,'병사를 분해할까요?',Vector2(135,y+23),13,true)
  v.sprite(m,int(u.id),Rect2(34,y+34,66,55),0,1.0,int(u.star))
  text(m,spec.name,Vector2(111,y+51),10,false,130)
  text(m,'★'.repeat(int(u.star))+' +%d'%u.level,Vector2(111,y+69),9)
  text(m,d.ELEMENTS[d.native_element(uid)]+' 속성 · '+v.ROLES[spec.role],Vector2(111,y+85),9)
  text(m,'돌려받는 보상',Vector2(135,y+114),11,true)
  rewards(m,d.native_element(uid),y+124)
  text(m,'분해한 병사는 사라져요',Vector2(135,y+177),9,true,210,Color('a44e3c'))
  v.button(m,'salvage_cancel',Rect2(28,y+200,103,28),'취소')
  v.button(m,'salvage_confirm',Rect2(139,y+200,103,28),'분해 확정',d.can_salvage(uid));return
 var s:int=clampi(int(u.star),1,3)-1
 text(m,spec.name,Vector2(135,y+22),12,true,200,SoldierCard.ROLE_INK[spec.role])
 text(m,'★'.repeat(int(u.star))+'  강화 +%d'%u.level,Vector2(135,y+37),9,true,200,Color('a57425'))
 var back:=Rect2(27,y+43,216,92)
 m._ui_rect(back,SoldierCard.DARK);m._ui_rect(back.grow(-1),SoldierCard.EDGE[s]);m._ui_rect(back.grow(-2),SoldierCard.BG[s])
 m._ui_rect(Rect2(back.position+Vector2(2,2),Vector2(212,4)),SoldierCard.TOP[s])
 v.sprite(m,int(u.id),Rect2(back.position+Vector2(48,6),Vector2(120,80)),int(m.ui_clock*7),1.0,int(u.star),true)
 m._ui_texture_rect(v.textures['role_'+str(spec.role)],Rect2(back.position+Vector2(6,6),Vector2(14,14)))
 text(m,v.ROLES[spec.role]+' · '+d.ELEMENTS[d.native_element(uid)],back.position+Vector2(170,15),8,true,80)
 for box in [Rect2(27,y+140,216,32),Rect2(27,y+177,216,48)]:
  m._ui_rect(box,Color('b99460'),false,1)
 for i in 3:
  var x:float=30+i*73
  v.symbol(m,['hp','attack','defense'][i],Rect2(x,y+146,16,16))
  text(m,['체력','공격','방어'][i],Vector2(x+20,y+155),8,false,45)
  text(m,str(st[['hp','atk','def'][i]]),Vector2(x+34,y+168),9,true,65)
 skill(m,spec.skill,Rect2(30,y+185,32,32),int(u.star))
 text(m,skill_name(u),Vector2(69,y+196),10,false,170)
 var index:int=0
 for line in m._ui_wrap(skill_description(u),8,165,2).split('\n'):
  text(m,line,Vector2(69,y+209+index*12),8,false,168);index+=1
 v.lock_icon(m,'manage_lock',Rect2(30,y+232,24,24),u.locked)
 text(m,'잠금 중 · 분해 보호' if u.locked else '잠금 해제',Vector2(61,y+248),9)
 v.button(m,'manage_lock',Rect2(169,y+230,70,25),'잠금 해제' if u.locked else '잠그기')
 v.button(m,'manage_back',Rect2(27,y+268,65,28),'목록')
 v.button(m,'upgrade:%d'%uid,Rect2(99,y+268,65,28),'강화')
 v.button(m,'salvage_open',Rect2(171,y+268,72,28),'분해하기',d.can_salvage(uid))
func result(m,u:Dictionary):
 var spec:Dictionary=v.data.catalog.soldiers[int(u.id)]
 var y:float=modal(m,350)
 text(m,'연성 완료!',Vector2(135,y+24),15,true)
 text(m,'새로운 병사를 획득했어요',Vector2(135,y+41),9,true)
 m._ui_style_box(m.sb_chip,Rect2(42,y+49,186,128))
 v.sprite(m,u.id,Rect2(96,y+56,78,69),0,1.0,int(u.star))
 text(m,'★'.repeat(int(u.star)),Vector2(135,y+141),11,true,210,Color('a57425'))
 text(m,spec.name,Vector2(135,y+163),12,true,174)
 for i in 3:
  var x:float=28+i*73
  m._ui_style_box(m.sb_chip,Rect2(x,y+184,69,38))
  v.symbol(m,['hp','attack','defense'][i],Rect2(x+5,y+191,16,16))
  text(m,['체력','공격','방어'][i],Vector2(x+24,y+197),8,false,42)
  text(m,'+%d%%'%int(u.iv[i]),Vector2(x+43,y+214),10,true,45)
 m._ui_style_box(m.sb_chip,Rect2(28,y+229,214,49))
 skill(m,spec.skill,Rect2(33,y+235,32,32),int(u.star))
 text(m,skill_name(u),Vector2(72,y+243),10,false,160)
 var n:int=0
 for line in m._ui_wrap(skill_description(u),8,160,2).split('\n'):
  text(m,line,Vector2(72,y+257+n*11),8,false,160);n+=1
 v.primary(m,'pending_again',Rect2(29,y+285,212,25),'어혼 연성으로 돌아가기')
 v.button(m,'pending_done',Rect2(29,y+316,212,24),'병사 보관함으로')

func merge_ok(u:Dictionary)->bool:
 if int(u.star)>=3 or int(u.get('level',0))!=3 or bool(u.locked):return false
 if v.selected.size()==1:
  var first:Dictionary=v.data.unit(v.selected[0])
  if not first.is_empty() and int(first.star)!=int(u.star):return false
 return true
func empty_slot(m,r:Rect2,label:String):
 m._ui_rect(r,Color('68411d'));m._ui_rect(r.grow(-1),Color('b99460'));m._ui_rect(r.grow(-2),Color('e8dcc0'))
 text(m,'+',r.get_center()+Vector2(0,-1),14,true,30,Color('b99460'))
 text(m,label,r.get_center()+Vector2(0,15),7,true,52)
func merge_list(m,y:float,bottom:float):
 var d=v.data
 var q:Dictionary=d.merge_cost(v.selected[0],v.selected[1]) if v.selected.size()==2 else {}
 for i in 2:
  var r:=Rect2(22+i*72,y,56,66)
  if i<v.selected.size():
   var u:Dictionary=d.unit(v.selected[i]);SoldierCard.draw(v,m,r,u)
   v.rects['unpick:%d'%u.uid]=r
  else:empty_slot(m,r,'재료 %d'%(i+1))
 text(m,'+',Vector2(86,y+37),14,true,16)
 text(m,'→',Vector2(158,y+37),14,true,22)
 var res:=Rect2(180,y,56,66)
 m._ui_rect(res,Color('68411d'));m._ui_rect(res.grow(-1),Color('d09a22'));m._ui_rect(res.grow(-2),Color('faeec6') if not q.is_empty() else Color('e8dcc0'))
 text(m,'?',res.get_center()+Vector2(0,-4),20,true,40,Color('a57425') if not q.is_empty() else Color('b99460'))
 text(m,'★'.repeat(int(q.star)) if not q.is_empty() else '결과',res.get_center()+Vector2(0,20),8,true,52,Color('a57425'))
 var hint:String=v.notice if v.notice!='' else ('선택 %d / 2 · 같은 별 · +3 · 잠금 제외'%v.selected.size())
 text(m,hint,Vector2(135,y+80),8,true,234,Color('9b4329') if v.notice!='' else Color('493421'))
 var fr:=Rect2(18,y+86,236,20)
 v.button(m,'merge_filter',fr,'합성 가능 병사만 보기 ✓' if v.merge_only else '합성 가능 병사만 보기',true)
 if v.merge_only:select(m,fr)
 y+=112
 var units:Array=d.soldiers.filter(func(u):return not v.merge_only or merge_ok(u))
 var vh:float=maxf(70.0,floorf(bottom-y-38))
 v.roster_viewport=Rect2(18,y,236,vh)
 v.roster_max_scroll=maxf(0,ceilf(units.size()/4.0)*70-vh)
 v.roster_scroll=clampf(v.roster_scroll,0,v.roster_max_scroll)
 var first_command:int=m.ui_commands.size()
 var first_text:int=m.text_items.size()
 for i in units.size():
  var u:Dictionary=units[i]
  var r:Rect2=SoldierCard.rect_at(18,y,i,v.roster_scroll)
  var visible:Rect2=r.intersection(v.roster_viewport)
  if not visible.has_area():continue
  SoldierCard.draw(v,m,r,u,v.selected.find(int(u.uid))+1,not merge_ok(u) and not int(u.uid) in v.selected)
  if bool(u.locked):
   v.rects['lock_status:%d'%u.uid]=v.rects['lock_status:%d'%u.uid].intersection(v.roster_viewport)
  v.rects['select:%d'%u.uid]=visible
 var card_commands:Array=m.ui_commands.slice(first_command)
 var card_text:Array=m.text_items.slice(first_text)
 m.ui_commands.resize(first_command);m.text_items.resize(first_text)
 m.ui_commands.append(['clip_group',v.roster_viewport,card_commands,card_text])
 if units.is_empty():text(m,'합성할 수 있는 병사가 없어요',Vector2(135,y+35),9,true)
 var foot:float=v.roster_viewport.end.y
 var caption:String='합성 결과 · 소모 재료 확인' if v.selected.size()==2 else '병사 %d마리를 더 선택하세요'%(2-v.selected.size())
 v.button(m,'merge_review',Rect2(18,foot+6,236,26),caption,not q.is_empty() and not d.active())
