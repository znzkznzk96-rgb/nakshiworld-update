extends RefCounted
# Approved final_Q study: 71,380 isolated fights. Reservoir keeps its legacy rules and only gets the gap term.
const REGION_RESISTANCE = [1.0,1.4,3.8,7.0,10.0,20.0]
const ROD_POWER = [1.0,1.65,2.9,5.3,10.0,20.0]
# 6번 낚시터(우주 바다) 종별 저항 보정: 별 등급 평균은 1.0으로 유지하고 종 성격만 반영.
const SPACE_SPECIES = [0.90,0.92,0.95,1.0,1.05,1.05,1.0,1.10,0.95,1.12,0.90,1.05,1.0,1.0,0.95,1.05,1.0,0.95,1.05,1.0]
# 장비가 물고기보다 약할수록(gap>1) 장력이 빨리 오르고 느슨한 시간이 짧게 허용된다(줄 끊김·바늘 빠짐).
const GAP_STRENGTH = [0.25,0.3,0.5,0.65,0.7,0.7] # 낚시터별 장비 격차 반영 강도(2026-12-14 전 낚시터 시뮬로 조정)
const GAP_ENH = 0.025 # 격차 계산에서 강화 1당 장비 이득(실제 감기·장력 이득 6%보다 작게 잡아 +0 ~ 최대 사이 곡선을 완만하게)
const STAR_FACTOR = [1.0,1.3,2.2,2.8,3.4]
static func rod_power(tier: int) -> float:
 var n:int=clampi(tier,0,5)
 if n<ROD_POWER.size():return ROD_POWER[n]
 # Preserve existing tier increments beyond the three calibrated rods.
 # Future-region 5.3/10/20 proposal values remain inactive until tested.
 return ROD_POWER[2]*(1.0+0.12*n)/(1.0+0.12*2)
static func configure(m) -> void:
 m.S.progress_loss_factor=1.0;m.S.progress_bonus_factor=1.0
 var area:int=int(m.active_region)
 if m.S.get("tutFish",false):return
 if m.rooms.active:m.rooms.configure(m,m.FISHING_DIFFICULTY);return
 if area==0:
  # 저수지: 기존 규칙 위에 격차 보정만 얹는다
  var r0:float=pow(maxf(.5,float(m.FISH_LEN[m.S.sp])/float(m.FISH_LEN[0])),.04)*pow(float(m.S.lf),.45)*(STAR_FACTOR[clampi(int(m.S.star),0,4)]+.04*int(m.S.grade))
  var g0:float=maxf(1.0,r0*rod_power(0)/(rod_power(m.rod_lv)*(1.0+GAP_ENH*m.forge_lv)))
  m.S.tensionMul*=pow(g0,GAP_STRENGTH[0]);m.S.slackMul=pow(g0,GAP_STRENGTH[0]);return
 var region:float=REGION_RESISTANCE[area]
 var species:float=pow(maxf(.5,float(m.FISH_LEN[m.S.sp])/float(m.FISH_LEN[area*20])),.04)
 var individual:float=pow(float(m.S.lf),.45)
 var rank:float=STAR_FACTOR[clampi(int(m.S.star),0,4)]+.04*int(m.S.grade)
 var resistance:float=region*species*individual*rank
 if area==5 and int(m.S.sp)>=100:resistance*=SPACE_SPECIES[(int(m.S.sp)-100)%20]
 var power:float=rod_power(m.rod_lv)
 m.S.reelMul=power*(1.0+.06*m.forge_lv)/resistance
 m.S.tensionMul=pow(region,.32)/(pow(power,.9)*(1.0+.06*m.forge_lv))*(1.0-m.pet_fx("tension"))
 var gap:float=maxf(1.0,resistance/region*rod_power(area)/(power*(1.0+GAP_ENH*m.forge_lv)))
 m.S.tensionMul*=pow(gap,GAP_STRENGTH[area])
 m.S.slackMul=pow(gap,GAP_STRENGTH[area])
 m.S.progress_loss_factor=pow(resistance,-.75)
 m.S.progress_bonus_factor=minf(1.5,m.S.reelMul)
static func warning_floor(m) -> void:
 if m.active_region in [2,3,4,5] and not m.S.get("tutFish",false) and m.S.beh in ["tell","nose","rise","turn"]:
  m.S.bt=maxf(m.S.bt,.55);m.S.warningDuration=m.S.bt
static func base_reel_power(tier:int,area:int) -> float:
 return rod_power(tier) if area in [1,2,3,4,5] else 1.0+.12*tier
static func upgrade_labels(level:int,area:int) -> Array:
 if area in [1,2,3,4,5]:return ["+%d%%"%roundi(6.0*level),"-%d%%"%roundi(100.0*(1.0-1.0/(1.0+.06*level))),"+%d%%"%(level*5)]
 return ["+%d%%"%(level*3),"-%d%%"%(level*2),"+%d%%"%(level*5)]
