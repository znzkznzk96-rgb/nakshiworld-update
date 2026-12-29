extends RefCounted
var owner_ref:WeakRef
var v:
 get:return owner_ref.get_ref() if owner_ref else null
var uid:int=-1
var confirm:bool=false
const SoldierCard=preload('res://addons/expedition/soldier_card.gd')
const Q=preload('res://addons/expedition/quarters.gd')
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
 m.text_items=kept;lifted=[m.ui_commands.size(),kept.size()]
 m._ui_rect(Rect2(-m.ox,0,m.VW+2.0*m.ox,m.get_viewport_rect().size.y),Color(0,0,0,.67))
## 창을 뒤 목록(잘라 그린 층)보다 위로 올린다. 창을 다 그린 뒤에 부른다
var lifted:Array=[0,0]
func lift(m):
 var h:float=m.get_viewport_rect().size.y;var cmds:Array=m.ui_commands.slice(lifted[0]);var words:Array=m.text_items.slice(lifted[1]);m.ui_commands.resize(lifted[0]);m.text_items.resize(lifted[1]);m.ui_commands.append(['clip_group',Rect2(-m.ox,0,m.VW+2.0*m.ox,h),cmds,words])
func modal(m,height:float)->float:
 var y:float=roundf((m.get_viewport_rect().size.y-height)/2)
 dim(m,Rect2(17,y,236,height));v.rects={}
 v.panel(m,Rect2(10,y-5,250,height+10));return y
func grid(m,y:float,bottom:float):
 if v.tab==1:
  merge_list(m,y,bottom);return
 var d=v.data
 if v.tab==1:
  text(m,'같은 별 · +3 병사 2마리',Vector2(135,y+8),9,true)
  for i in 2:
   var r:=Rect2(48+i*83,y+15,49,47);v.card(m,r)
   if i<v.selected.size():
    var u:Dictionary=d.unit(v.selected[i]);v.sprite(m,u.id,r.grow(-6),0,1.0,v.look(u));select(m,r,str(i+1))
   else:text(m,'재료 선택',r.get_center()+Vector2(0,3),7,true,46)
  text(m,'+',Vector2(114,y+43),14,true,20)
  text(m,'→ ★'+str(int(d.unit(v.selected[0]).star)+1) if not v.selected.is_empty() else '→ ?',Vector2(233,y+43),9,true,38)
  y+=70
 else:
  for i in 4:
   var r:=Rect2(17+i*59.5,y,57,22);v.button(m,'manage_filter:'+['all','attack','defense','support'][i],r,['전체','공격','방어','지원'][i])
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
  v.button(m,'bulk_exit',Rect2(17,bottom-32,66,32),'취소')
  var n:int=v.bulk_picks.size()
  v.primary(m,'bulk_review',Rect2(87,bottom-32,166,32),'%d마리 분해하기'%n if n>0 else '분해할 병사를 골라요',n>0)
 else:
  text(m,'%d / 60마리'%d.soldiers.size(),Vector2(20,bottom-12),10,false,92,Color('5a4a78'))
  v.button(m,'bulk_open',Rect2(133,bottom-32,120,32),'분해하기',not units.is_empty())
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
 var height:float=(196.0 if risky>0 else 182.0)+ceilf((rows.size()+1)/3.0)*37
 var y:float=modal(m,height);var stage:=Rect2(24,y+30,222,62)
 text(m,'병사 %d마리를 분해할까요?'%v.bulk_picks.size(),Vector2(135,y+20),12,true)
 Q.stage(m,'brew',stage);var show:int=mini(6,v.bulk_picks.size())
 for i in show:
  var u:Dictionary=d.unit(int(v.bulk_picks[i]))
  if not u.is_empty():Q.hero(v,m,u,Vector2(135+(i-(show-1)*0.5)*34,stage.end.y-10),34.0,false)
 if v.bulk_picks.size()>show:text(m,'+%d'%(v.bulk_picks.size()-show),Vector2(stage.end.x-14,stage.position.y+13),9,true,30,Color('ffe9a8'))
 text(m,'돌려받는 보상',Vector2(135,stage.end.y+17),10,true,200,Color('5a4a78'))
 var gift:Array=[[m.icons['coin_s'],'×%d'%(250*v.bulk_picks.size())]]
 for e in rows:gift.append([v.textures[v.EFILES[e]],d.ELEMENTS[e]+' ×%d'%counts[e]])
 gifts(m,gift,stage.end.y+24)
 var wy:float=y+height-(60 if risky>0 else 46)
 if risky>0:
  text(m,'★2 이상·강화한 병사 %d마리가 있어요'%risky,Vector2(135,wy),9,true,216,Color('a44e3c'));wy+=14
 text(m,'분해한 병사는 사라져요',Vector2(135,wy),9,true,210,Color('a44e3c'))
 v.button(m,'bulk_back',Rect2(24,y+height-38,80,30),'취소')
 v.primary(m,'bulk_confirm',Rect2(108,y+height-38,138,30),'분해하기')
## 돌려받는 것 칸: 한 줄에 셋
func gifts(m,list:Array,y:float):
 for i in list.size():
  var count:int=mini(3,list.size()-(i/3)*3);var r:=Rect2(135-count*37.0+(i%3)*74+1,y+(i/3)*37,72,34);v.Art.draw_art(m,'equipment',r);var t:Texture2D=list[i][0];var z:float=minf(20.0/t.get_width(),20.0/t.get_height());var size:Vector2=t.get_size()*z
  m._ui_texture_rect(t,Rect2((r.position+Vector2(16,17)-size*0.5).round(),size));text(m,list[i][1],r.position+Vector2(29,21),9,false,41)
func detail(m):
 var d=v.data;var u:Dictionary=d.unit(uid)
 if u.is_empty():v.opened='alchemy';return
 var spec:Dictionary=d.catalog.soldiers[int(u.id)];var st:Dictionary=d.stats(u)
 var y:float=modal(m,308 if not confirm else 244)
 if confirm:
  text(m,'이 병사를 분해할까요?',Vector2(135,y+20),12,true)
  portrait(m,Rect2(24,y+30,222,96),u,'brew',true)
  text(m,'돌려받는 보상',Vector2(135,y+143),10,true,200,Color('5a4a78'))
  gifts(m,[[v.textures[v.EFILES[d.native_element(uid)]],d.ELEMENTS[d.native_element(uid)]+' ×1'],[m.icons['coin_s'],'×250']],y+150)
  text(m,'분해한 병사는 사라져요',Vector2(135,y+200),9,true,210,Color('a44e3c'))
  v.button(m,'salvage_cancel',Rect2(24,y+208,80,30),'취소')
  v.primary(m,'salvage_confirm',Rect2(108,y+208,138,30),'분해하기',d.can_salvage(uid));return
 var stage:=Rect2(24,y+9,222,118);portrait(m,stage,u,'brew',true)
 for i in 3:Q.stat(v,m,Rect2(24+i*75,stage.end.y+7,72,33),['hp','attack','defense'][i],['체력','공격','방어'][i],str(st[['hp','atk','def'][i]]))
 Q.skill(v,m,Rect2(24,stage.end.y+44,222,52),u)
 v.button(m,'manage_lock',Rect2(24,stage.end.y+101,222,24),'잠금 중이에요 · 눌러서 풀기' if u.locked else '잠그면 실수로 분해되지 않아요');v.lock_icon(m,'manage_lock_icon',Rect2(31,stage.end.y+102,20,20),u.locked);v.rects['manage_lock']=Rect2(24,stage.end.y+101,222,24)
 v.button(m,'manage_back',Rect2(24,y+274,60,30),'목록')
 v.button(m,'salvage_open',Rect2(88,y+274,66,30),'분해',d.can_salvage(uid))
 v.primary(m,'upgrade:%d'%uid,Rect2(158,y+274,88,30),'강화하기')
## 받침대 위의 병사와 이름표. 별이 높을수록 뒤의 빛이 짙다
func portrait(m,r:Rect2,u:Dictionary,kind:String,named:bool):
 var d=v.data;var spec:Dictionary=d.catalog.soldiers[int(u.id)];var t:float=m.ui_clock;Q.stage(m,kind,r);var foot:=Vector2(r.get_center().x,r.end.y-20.0);var tone:Color=[Color('9ad0b0'),Color('7ab8ff'),Color('ffcf6a')][clampi(int(u.star),1,3)-1];var up:int=int(u.get('awaken',0))
 Q.glow(m,foot-Vector2(0,r.size.y*0.36),r.size.y*1.3,Color(tone,0.34+0.06*sin(t*2.0)))
 if up>0:Q.circle(m,'gold',foot+Vector2(0,3),0.72,0.9,8.0)
 Q.plinth(m,kind,foot,1.0);Q.hero(v,m,u,foot+Vector2(0,1),clampf(r.size.y-52.0,44.0,96.0))
 Q.sparks(m,Rect2(r.position+Vector2(24,20),r.size-Vector2(48,46)),[tone,Color.WHITE],10+up*6)
 if named:
  var tag:=Rect2(r.position+Vector2(5,5),Vector2(r.size.x-10,17));Q.plate(m,tag);m._ui_texture_rect(v.textures['role_'+str(spec.role)],Rect2(tag.position+Vector2(4,2),Vector2(12,12)));text(m,spec.name,tag.position+Vector2(20,12),11,false,120,Color('fff0d1'))
  var note:String=v.ROLES[spec.role]+' · '+d.ELEMENTS[d.native_element(int(u.uid))];text(m,note,Vector2(tag.end.x-5-m._text_w(note,9),tag.position.y+12),9,false,90,Color('ffd88a'))
 Q.stars(m,Vector2(r.position.x+36,r.end.y-11),int(u.star),3,10.0)
 var rank:String='+%d'%int(u.level) if up==0 else ('초월' if up==3 else '각성 %d'%up);var chip:=Rect2(r.end.x-m._text_w(rank,10)-18,r.end.y-19,m._text_w(rank,10)+12,15);Q.plate(m,chip,Color('ffd23e') if up==0 else Color('ff8ad8'));text(m,rank,chip.get_center()+Vector2(0,4),10,true,60,Color('ffe9a8'))
func result(m,u:Dictionary):
 var y:float=modal(m,350);var t:float=m.ui_clock
 var head:=Rect2(47,y+7,176,21);Q.plate(m,head);text(m,'연성 완료!',head.get_center()+Vector2(0,5),13,true,170,Color('ffe9a8'))
 var r:=Rect2(24,y+32,222,136);portrait(m,r,u,'brew',true)
 for i in 12:var k:=fposmod(t*0.55+i*0.31,1.0);var a:=i*2.4;m._ui_rect(Rect2((r.get_center()+Vector2(cos(a)*(20.0+70.0*k),sin(a)*(14.0+40.0*k)-8.0)).round(),Vector2.ONE*(2.0 if i%2 else 1.0)),Color([Color('ffe08a'),Color('c8a8ff'),Color.WHITE][i%3],(1.0-k)))
 for i in 3:Q.stat(v,m,Rect2(24+i*75,y+176,72,33),['hp','attack','defense'][i],['체력','공격','방어'][i],'+%d%%'%int(u.iv[i]),Color('2f7d4f'))
 Q.skill(v,m,Rect2(24,y+214,222,52),u)
 v.primary(m,'pending_again',Rect2(24,y+274,222,34),'계속 연성하기')
 v.button(m,'pending_done',Rect2(24,y+313,222,26),'병사 보관함으로')

func merge_ok(u:Dictionary)->bool:
 if int(u.star)>=3 or int(u.get('level',0))!=3 or bool(u.locked):return false
 if v.selected.size()==1:
  var first:Dictionary=v.data.unit(v.selected[0])
  if not first.is_empty() and int(first.star)!=int(u.star):return false
 return true
## 합성 무대: 양쪽 받침대의 재료 둘이 가운데 금빛 마법진으로 모인다. 결과는 나올 수 있는 병사들의 그림자가 번갈아 비친다
func altar(m,r:Rect2,picks:Array,q:Dictionary):
 var d=v.data;var t:float=m.ui_clock;Q.stage(m,'brew',r);var base:float=r.end.y-maxf(24.0,r.size.y*0.22);var size:float=clampf(r.size.y-62.0,34.0,72.0);var mid:=Vector2(135,base-6.0)
 Q.circle(m,'gold',mid+Vector2(0,2),0.58,1.0 if not q.is_empty() else 0.35,10.0 if not q.is_empty() else 3.0)
 for i in 2:
  var foot:=Vector2(135+(i*2-1)*78,base);Q.plinth(m,'brew',foot,0.86)
  if i<picks.size():
   var u:Dictionary=d.unit(int(picks[i]))
   for k in 8:var w:=fposmod(k/8.0+t*0.5,1.0);var p:=foot+Vector2(0,-size*0.5);p=p.lerp(mid+Vector2(0,-size*0.45),w)+Vector2(0,-sin(w*PI)*16.0);m._ui_rect(Rect2(p.round(),Vector2(2,2)),Color(1.0,0.85,0.45,sin(w*PI)))
   Q.hero(v,m,u,foot+Vector2(0,1),size,false);Q.stars(m,foot+Vector2(0,11),int(u.star),0,9.0)
   var tag:=Rect2(foot.x-33,r.position.y+5,66,13);Q.plate(m,tag);text(m,d.catalog.soldiers[int(u.id)].name,tag.get_center()+Vector2(0,3),8,true,62,Color('fff0d1'))
  else:
   m._outline_text('+',foot+Vector2(0,-12),Color(0.80,0.74,1.0,0.55+0.35*sin(t*3.0+i)),Color('140a30'),1.7);text(m,'재료 %d'%(i+1),foot+Vector2(0,-36),8,true,60,Color('c8bcf0'))
 if q.is_empty():m._outline_text('?',mid+Vector2(0,-14),Color('b8a8e8'),Color('140a30'),2.0)
 else:
  var id:int=int(q.candidates[int(t*1.6)%q.candidates.size()]);Q.glow(m,mid+Vector2(0,-size*0.45),size*1.8,Color(1.0,0.78,0.36,0.50+0.12*sin(t*4.0)));Q.stand(v,m,id,1,mid,size*0.95,false,Color(0.10,0.05,0.16));Q.stars(m,mid+Vector2(0,17),int(q.star),0,10.0)
func merge_list(m,y:float,bottom:float):
 var d=v.data
 var q:Dictionary=d.merge_cost(v.selected[0],v.selected[1]) if v.selected.size()==2 else {}
 var stage:=Rect2(17,y,236,110.0 if bottom-y>300 else 84.0);altar(m,stage,v.selected,q)
 for i in v.selected.size():v.rects['unpick:%d'%int(v.selected[i])]=Rect2(135+(i*2-1)*78-38,y,76,stage.size.y)
 y=stage.end.y+3
 var hint:String=v.notice if v.notice!='' else ('+3 병사 두 마리를 골라요' if v.selected.is_empty() else ('한 마리 더 골라요' if v.selected.size()==1 else '합성할 준비가 됐어요'))
 text(m,hint,Vector2(18,y+15),9,false,136,Color('a8332a') if v.notice!='' else Color('5a4a78'))
 v.button(m,'merge_filter',Rect2(153,y+2,100,20),'되는 병사만')
 y+=26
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
 v.primary(m,'merge_review',Rect2(17,bottom-32,236,32),'결과와 재료 보기' if v.selected.size()==2 else '병사 %d마리를 더 골라요'%(2-v.selected.size()),not q.is_empty() and not d.active())
