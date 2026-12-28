extends RefCounted
# Presentation only. Deterministic particles never touch catch RNG or save data.
func active(m)->bool:return m.active_region in [1,2] and m.scene=="fish" and not m.erosion.inside(m)
func flame(m)->Vector2:return m.angler_scene.headlamp_world
func draw(m)->void:
 m.headlamp_light.sync(m)
 m.lantern.sync(m)
 if not active(m):return
 var night:float=m.environment.night_strength()
 if night<=.00001:return
 var ground=m.environment.valley if m.active_region==1 else m.environment.tile
 ground.night_glow.update_play(m,ground.map_rect)
 var fighting:bool=m.S.get("phase","")=="fight"
 var fish:Vector2=m.S.get("lastF",{}).get("p",Vector2(-1000,-1000))
 var radius:float=maxf(34,float(m.S.get("lastF",{}).get("body_length",48))*.65)
 var color:Color=Color(.42,.88,1.0) if m.active_region==1 else Color(.63,.61,1.0)
 for i in 10:
  var ph:float=fposmod(m.clock*(.025+float(i%3)*.006)+i*.173,1)
  var x:float=25+fposmod(i*39.7+sin(m.clock*.21+i)*9,220)
  var y:float=lerpf(m.uw_bot,m.WATER+12,ph)
  var q:=Vector2(x,y)
  if fighting and q.distance_to(fish)<radius:continue
  var fade:float=sin(ph*PI)*night*(.16+.04*(i%3))
  m._ui_circle(q+Vector2(0,m.oy),2.0 if i%4==0 else 1.25,Color(color,fade*.18))
  m._ui_circle(q+Vector2(0,m.oy),.65,Color(color,fade))
