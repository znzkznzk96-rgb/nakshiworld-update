extends RefCounted
func label(m,s:String,p:Vector2,size:int=10,c:Color=Color("493421"),center:bool=false,w:float=220):
 m._text(s,p,size,c,center,w)
func line(m,x:float,y:float,w:float):
 m._ui_rect(Rect2(x,y,w,1),Color("c6b59b"))
 m._ui_rect(Rect2(x+w/2-2,y-1,4,3),Color("a88b64"))
func badge(m,r:Rect2,s:String):
 m._ui_rect(r,Color("e0e5d5"));m._ui_rect(Rect2(r.position.x,r.end.y-1,r.size.x,1),Color("91a38a"))
 label(m,s,r.get_center()+Vector2(0,3),7,Color("436951"),true,r.size.x-4)
func corners(m,r:Rect2):
 for p in [r.position,r.position+Vector2(r.size.x-6,0),r.position+Vector2(0,r.size.y-6),r.end-Vector2(6,6)]:
  m._ui_rect(Rect2(p,Vector2(6,1)),Color("64836a"))
  m._ui_rect(Rect2(p+Vector2(0 if p.x==r.position.x else 5,0),Vector2(1,6)),Color("64836a"))
static var rods:={}      # 들고 있지 않으면 그릴 때마다 파일을 다시 읽어 느려진다
func rod(v,m,i:int,box:Rect2,tint:Color=Color.WHITE):
 if not rods.has(i):rods[i]=load("res://art/shop_repair/rod_%d.png"%i)
 var t:Texture2D=rods[i]
 var sz:=t.get_size()*minf(box.size.x/t.get_width(),box.size.y/t.get_height())
 m._ui_texture_rect(t,Rect2((box.get_center()-sz/2).round(),sz.round()),false,tint)
func button(m,r:Rect2,s:String):
 m._ui_style_box(m.sb_btn,r);label(m,s,r.get_center()+Vector2(0,4),10,Color("493421"),true,r.size.x-12)
func chip(m,r:Rect2,s:String,fill:Color,ink:Color):
 m._ui_rect(r,Color("1b1209"))
 m._ui_rect(r.grow(-1),fill)
 label(m,s,r.get_center()+Vector2(0,3),8,ink,true,r.size.x-4)
func padlock(m,c:Vector2):
 m._ui_rect(Rect2(c+Vector2(-3,-6),Vector2(6,1)),Color("6e5c49"))
 m._ui_rect(Rect2(c+Vector2(-3,-5),Vector2(1,3)),Color("6e5c49"))
 m._ui_rect(Rect2(c+Vector2(2,-5),Vector2(1,3)),Color("6e5c49"))
 m._ui_rect(Rect2(c+Vector2(-4,-2),Vector2(8,6)),Color("8a7962"))
 m._ui_rect(Rect2(c+Vector2(-1,0),Vector2(2,2)),Color("3b2c1f"))
func check_mark(m,c:Vector2):
 m._ui_circle(c,5.5,Color("0a4f55"))
 m._ui_circle(c,4.5,Color("2fb7a8"))
 for pt in [Vector2(-2,0),Vector2(-1,1),Vector2(0,0),Vector2(1,-1),Vector2(2,-2)]:
  m._ui_rect(Rect2(c+pt,Vector2(1,1)),Color("ffffff"))
 m._ui_rect(Rect2(c+Vector2(-2,1),Vector2(1,1)),Color("ffffff"))
func exhibit(m,r:Rect2,workbench:bool):
 var skin=preload("res://addons/reservoir/shop_restyle.gd")
 if workbench:
  m._ui_rect(r,Color("2a1a11"))
  for n in 5:m._ui_rect(Rect2(r.position.x,r.position.y+8+n*floorf(r.size.y/5.0),r.size.x,1),Color(0,0,0,.28))
  var cx:float=r.get_center().x
  m._ui_polygon(PackedVector2Array([Vector2(cx-14,r.position.y+2),Vector2(cx+14,r.position.y+2),Vector2(cx+r.size.x*.34,r.end.y-2),Vector2(cx-r.size.x*.34,r.end.y-2)]),PackedColorArray([Color(1,.78,.4,.22),Color(1,.78,.4,.22),Color(1,.6,.25,.04),Color(1,.6,.25,.04)]))
  m._ui_rect(r,Color("a9783a"),false,2.0)
  m._ui_rect(r.grow(-2),Color("4a2f1c"),false,1.0)
 else:
  skin.frame(m,r,Color("07515b"),false,true)      # 붉은 벨벳을 깐 진열장에 위에서 불빛이 내린다
  var inner:=r.grow(-6);var mid:float=inner.get_center().x
  m._ui_rect(inner,Color("35141a"))
  for i in 4:m._ui_rect(Rect2(inner.position.x,inner.end.y-inner.size.y*(.5-i*.12),inner.size.x,inner.size.y*(.5-i*.12)),Color(0,0,0,.13))
  m._ui_polygon(PackedVector2Array([Vector2(mid-16,inner.position.y),Vector2(mid+16,inner.position.y),Vector2(mid+inner.size.x*.36,inner.end.y),Vector2(mid-inner.size.x*.36,inner.end.y)]),PackedColorArray([Color(1,.84,.55,.26),Color(1,.84,.55,.26),Color(1,.7,.4,.05),Color(1,.7,.4,.05)]))
  var cols:int=int(inner.size.x/18.0);var rows:int=int(inner.size.y/18.0)
  for a in cols:
   for b in rows:
    m._ui_rect(Rect2(inner.position+Vector2(9+a*18+(9 if b%2==1 else 0),9+b*18),Vector2(2,2)),Color(1,.8,.5,.09))
func draw_rods(v,m,r:Rect2,y:float):
 var skin=preload("res://addons/reservoir/shop_restyle.gd")
 var x:float=r.position.x+14;var w:float=226
 var selected:int=clampi(v.rod_page,0,5)
 var owned:bool=selected in m.equipment.rods
 var current:bool=selected==m.rod_lv and m.equipment.rod_equipped
 var locked:bool=not owned and selected>m.rod_owned+1
 var available:float=r.end.y-12-y
 var cell_h:float=76.0 if available>=340 else 62.0
 var hero_h:float=clampf(available-(24+6+6+cell_h*2+4+6+34)-5,80,140)
 var hero:=Rect2(x,y,w,hero_h)
 exhibit(m,hero,false)
 var big:float=minf(hero_h-32,104.0)
 rod(v,m,selected,Rect2(hero.get_center().x-big/2,y+6,big,big),Color(.62,.62,.68,.9) if locked else Color.WHITE)
 var glint:float=fposmod(m.ui_clock,3.4)/.8      # 손잡이에서 끝으로 반짝임이 타고 오른다
 if glint<1.0 and not locked:v.stage._star(m,Vector2(hero.get_center().x-big*.38,y+6+big*.88).lerp(Vector2(hero.get_center().x+big*.44,y+6+big*.06),glint),Color(1,.97,.8,sin(glint*PI)),3.0 if glint>.8 else 1.0)
 var can_buy:bool=not owned and not locked
 var afford:bool=m.gold>=v.ROD_COST[selected]
 var tag:String="사용 중" if current else "보유" if owned else "잠김" if locked else "구매 가능" if afford else "비늘 부족"
 var tag_fill:Color=Color("2fb7a8") if current else Color("d9a93f") if owned else Color("8a8f92") if locked else Color("5fae62") if afford else Color("d99a7f")
 chip(m,Rect2(x+8,y+8,58,14),tag,tag_fill,Color("1b1209") if tag!="사용 중" else Color("ffffff"))
 if locked:padlock(m,Vector2(x+w-14,y+16))
 label(m,v.ROD_NAME[selected],Vector2(hero.get_center().x,y+hero_h-9),12,Color("fff0d1"),true,w-20)
 var area:int=0   # 마지막에 간 곳이 아니라 열어 둔 가장 먼 낚시터 기준으로 비교한다
 for i in 6:
  if m.region_shop.is_unlocked(i):area=i
 var current_power:float=m.FISHING_DIFFICULTY.base_reel_power(m.rod_lv,area)
 var selected_power:float=m.FISHING_DIFFICULTY.base_reel_power(selected,area)
 var cmp:=Rect2(x,hero.end.y+5,w,24)
 skin.frame(m,cmp,Color("fff0d1"),false,false)
 label(m,"감는 힘",Vector2(x+10,cmp.position.y+16),9,Color("68533d"))
 if selected==m.rod_lv:
  label(m,"×%.2f"%selected_power,Vector2(x+112,cmp.position.y+17),12,Color("08646b"),true,70)
  label(m,"현재 장비",Vector2(x+184,cmp.position.y+16),9,Color("68533d"),true,60)
 else:
  var pct:int=roundi((selected_power/maxf(0.01,current_power)-1.0)*100.0)
  label(m,"×%.2f"%current_power,Vector2(x+84,cmp.position.y+16),10,Color("68533d"),true,50)
  label(m,"→",Vector2(x+112,cmp.position.y+16),10,Color("987145"),true,14)
  label(m,"×%.2f"%selected_power,Vector2(x+144,cmp.position.y+17),12,Color("1f7a43") if pct>=0 else Color("a34a40"),true,52)
  label(m,"%s%d%%"%["+" if pct>=0 else "",pct],Vector2(x+198,cmp.position.y+16),10,Color("1f7a43") if pct>=0 else Color("a34a40"),true,44)
 y=cmp.end.y+6
 for i in 6:
  var cr:=Rect2(x+(i%3)*77,y+floori(i/3.0)*(cell_h+4),72,cell_h)
  var is_locked:bool=i not in m.equipment.rods and i>m.rod_owned+1
  var is_owned:bool=i in m.equipment.rods
  var is_current:bool=i==m.rod_lv and m.equipment.rod_equipped
  var can_pay:bool=m.gold>=v.ROD_COST[i]
  skin.frame(m,cr,Color("dfd1b7") if is_locked else Color("fff0d1"),false,false)
  var rs:float=cell_h-38.0
  rod(v,m,i,Rect2(cr.position.x+(72-rs)/2,cr.position.y+5,rs,rs),Color(.6,.6,.64,.8) if is_locked else Color.WHITE)
  label(m,["대나무","카본","원투","선상","심해","은하"][i],Vector2(cr.get_center().x,cr.end.y-23),9,Color("8a7962") if is_locked else Color("493421"),true,64)
  label(m,"사용 중" if is_current else "보유" if is_owned else "잠김" if is_locked else "구매 가능" if can_pay else "비늘 부족",Vector2(cr.get_center().x,cr.end.y-11),8,Color("08646b") if is_current else Color("68533d") if is_owned else Color("8a7962") if is_locked else Color("1f7a43") if can_pay else Color("a34a40"),true,64)
  if i==selected:m._ui_rect(cr.grow(-1),Color("e7b950"),false,2.0)
  if is_current:check_mark(m,cr.position+Vector2(cr.size.x-11,11))
  elif is_locked:padlock(m,cr.position+Vector2(cr.size.x-11,12))
  v.rects.rows.append([cr,"rodselect:%d"%i])
 y+=cell_h*2+4+6
 var br:=Rect2(x,y,w,34)
 var cost:int=v.ROD_COST[selected]
 if can_buy:
  skin.draw_art(m,"button" if afford else "card",br)
  m._ui_texture_rect(m.icons.scale,Rect2(br.position.x+11,br.position.y+8,15,18))
  label(m,m.spots.price_text(cost),Vector2(br.position.x+33,br.position.y+22),12,Color("fff0d1") if afford else Color("a34a40"),false,100)
  label(m,"구매하기" if afford else "비늘 부족",Vector2(br.end.x-56,br.position.y+22),11,Color("fff0d1") if afford else Color("6e5c49"),true,90)
  if afford:v.rects.rows.append([br,"rod:%d"%selected])
 else:
  var can_equip:bool=owned and not current
  skin.button(m,br,"장착하기" if can_equip else "사용 중" if current else "앞 낚싯대를 먼저 구매해요",can_equip)
  if can_equip:v.rects.rows.append([br,"equip:%d"%selected])
func num(s:String)->int:
 return int(s.replace("%","").replace("+",""))
func delta_text(a:String,b:String)->String:
 var d:int=num(b)-num(a)
 return "%s%d%%"%["+" if d>=0 else "",d]
func draw_track(m,x:float,y:float,w:float,lv:int,limit:int):
 var gap:float=2.0;var nw:float=floorf((w-gap*(limit-1))/limit)
 var x0:float=x+(w-(nw*limit+gap*(limit-1)))/2.0
 for i in limit:
  var nr:=Rect2(x0+i*(nw+gap),y,nw,14)
  var done:bool=i<lv;var nxt:bool=i==lv and lv<limit
  m._ui_rect(nr,Color("2a1a11"))
  m._ui_rect(nr.grow(-1),Color("e7b950") if done else Color("2fb7a8") if nxt else Color("b8a68a"))
  if nw>=14:label(m,str(i+1),nr.get_center()+Vector2(0,3),8,Color("3a2410") if done else Color("ffffff") if nxt else Color("7a6a54"),true,nw)
  if nxt:m._ui_rect(nr,Color("fff0d1"),false,1.0)
func draw_upgrade(v,m,r:Rect2,y:float):
 var e=v.enhancement;var skin=preload("res://addons/reservoir/shop_restyle.gd")
 var ri:int=m.rod_lv;var lv:int=m.forge_lv;var limit:int=e.LIMIT[ri]
 var maxed:bool=lv>=limit;var nxt:int=mini(lv+1,limit)
 var x:=r.position.x+14;var w:=226.0
 var available:float=r.end.y-12-y
 var below:float=162.0 if maxed else (250.0 if e.risky(ri,lv) else 226.0)
 var hero_h:float=clampf(available-below,60,170 if maxed else 150)
 var hero:=Rect2(x,y,w,hero_h)
 exhibit(m,hero,true)
 var hm=v.tool_icons.hammer
 m._ui_texture_rect(hm,Rect2(x+8,y+8,24,24),false,Color(1,1,1,.45))
 var big:float=hero_h-32.0
 rod(v,m,ri,Rect2(hero.get_center().x-big/2,y+6,big,big))
 var nm:String=v.ROD_NAME[ri];var tv:String="+%d"%lv
 var nw:float=m._text_w(nm,12);var vw:float=m._text_w(tv,15)
 var sx:float=hero.get_center().x-(nw+8+vw)/2.0
 label(m,nm,Vector2(sx,y+hero_h-9),12,Color("fff0d1"),false,nw+4)
 label(m,tv,Vector2(sx+nw+8,y+hero_h-8),15,Color("ffd36b"),false,vw+4)
 if maxed:chip(m,Rect2(x+w-52,y+8,44,14),"MAX",Color("e7b950"),Color("3a2410"))
 y+=hero_h+6
 draw_track(m,x,y,w,lv,limit)
 y+=20
 var labels_now:Array=m.FISHING_DIFFICULTY.upgrade_labels(lv,m.active_region)
 var labels_next:Array=m.FISHING_DIFFICULTY.upgrade_labels(nxt,m.active_region)
 var names:=["감기 성능","장력 증가","판매가"]
 if maxed:
  label(m,"최종 강화 효과",Vector2(x,y+12),10,Color("493421"))
  y+=18
  for i in 3:
   var rr:=Rect2(x,y+i*28,w,25)
   skin.frame(m,rr,Color("fff0d1"),false,false)
   m._ui_texture_rect(v.tool_icons[["reel","line","scale"][i]],Rect2(x+8,y+i*28+5,15,15))
   label(m,names[i],Vector2(x+30,y+i*28+17),10,Color("493421"),false,100)
   label(m,labels_now[i],Vector2(x+w-44,y+i*28+18),13,Color("1f7a43"),true,70)
  y+=3*28+4
  var done:=Rect2(x,y,w,30)
  skin.frame(m,done,Color("e0e5d5"),false,false)
  check_mark(m,Vector2(x+20,y+15))
  label(m,"최대 강화 완료",Vector2(x+w/2+8,y+19),12,Color("1f7a43"),true,w-50)
  return
 var hdr_y:float=y
 label(m,"현재",Vector2(x+124,hdr_y+8),8,Color("75614d"),true)
 label(m,"강화 후",Vector2(x+170,hdr_y+8),8,Color("39715c"),true)
 y+=12
 for i in 3:
  var rr:=Rect2(x,y+i*22,w,20)
  if i%2==0:m._ui_rect(rr,Color(0.55,0.42,0.25,.10))
  m._ui_texture_rect(v.tool_icons[["reel","line","scale"][i]],Rect2(x+4,y+i*22+3,14,14))
  label(m,names[i],Vector2(x+23,y+i*22+14),10)
  label(m,labels_now[i],Vector2(x+124,y+i*22+14),10,Color("75614d"),true,40)
  label(m,"→",Vector2(x+146,y+i*22+13),9,Color("9b8468"),true,12)
  label(m,labels_next[i],Vector2(x+170,y+i*22+14),11,Color("1f7a43"),true,42)
  label(m,delta_text(labels_now[i],labels_next[i]),Vector2(x+208,y+i*22+14),9,Color("1f7a43"),true,32)
 y+=3*22+4
 var risk:bool=e.risky(ri,lv)
 m._ui_rect(Rect2(x,y,w,20),Color("e4e7da"))
 label(m,"성공률 %d%%"%roundi(e.chance(ri,lv)*100),Vector2(x+6,y+14),11,Color("39715c"),false,90)
 label(m,"실패 시 1단계 하락" if risk else "실패해도 단계 유지",Vector2(x+w-66,y+14),9,Color("a34a40") if risk else Color("75614d"),true,120)
 y+=24
 var soul_need:int=e.soul_cost(ri,lv);var gold_need:int=e.cost(lv,ri)
 for i in 2:
  var cr:=Rect2(x+i*115,y,111,36)
  var need:int=soul_need if i==0 else gold_need;var own:int=m.souls if i==0 else m.gold
  skin.frame(m,cr,Color("fff0d1"),false,false)
  if i==0:m._ui_texture_rect(v.tool_icons.soul,Rect2(cr.position.x+6,cr.position.y+8,20,20))
  else:m._ui_texture_rect(m.icons.scale,Rect2(cr.position.x+8,cr.position.y+8,16,19))
  label(m,("조각 " if i==0 else "비늘 ")+m.spots.price_text(need),Vector2(cr.position.x+30,cr.position.y+15),10,Color("493421") if own>=need else Color("a34a40"),false,78)
  label(m,"보유 %s"%m.spots.price_text(own) if own>=need else "부족 %s"%m.spots.price_text(need-own),Vector2(cr.position.x+30,cr.position.y+28),8,Color("75614d") if own>=need else Color("a34a40"),false,78)
 y+=40
 if risk:
  e._button(v,m,Rect2(x,y,146,20),"보호권 %s · 보유 %d장"%["사용" if e.use_protection else "미사용",m.protection_tickets],"forge_protect",m.protection_tickets>0)
  e._button(v,m,Rect2(x+150,y,76,20),"보호권 1진주","forge_ticket",m.pearl>=1)
  y+=24
 var can:bool=m.equipment.rod_equipped and m.gold>=gold_need and m.souls>=soul_need
 var caption:String="강화하기" if can else ("낚싯대 미장착" if not m.equipment.rod_equipped else "재료 부족")
 var br:=Rect2(x,y,w,30)
 skin.button(m,br,caption,can)
 if can:v.rects.rows.append([br,"forge"])
