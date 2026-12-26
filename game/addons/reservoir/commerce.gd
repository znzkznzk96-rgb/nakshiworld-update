extends RefCounted
var pending: = {}
var origin := Rect2()   # 구매 확인창을 연 목록 버튼 자리: 코인 연출은 확인창이 아니라 이 버튼에서 터진다
var rects: = {}
var notice: = ""
var notice_time: = -10.0
var notice_icon: Texture2D
var notice_delta := 0
var notice_currency := "gold"
var notice_shop := ""
var feedback_rect := Rect2()
var feedback_dark := false
var currency_anchors := {}
var notice_bounds := Rect2()
func report(m,text: String,delta: int=0,currency: String="gold") -> void:
	notice=text;notice_time=m.ui_clock;notice_delta=delta;notice_currency=currency;notice_shop=m.V.shop;m.toast_t=0.0
	if m.V.shop!="": m.audio_feedback.sound(m,"shop_slip",-13.0)
func alive(m) -> bool:
	return notice!="" and m.ui_clock-notice_time<1.5
func draw_currency_delta(m) -> void:
	if not alive(m) or notice_delta==0 or m.scene!="village" or m.V.shop!="" or m.market_open: return
	if m.settings_open or m.guide.opened or m.mailbox.opened or m.personal_dex.opened or m.expedition.opened!="": return
	var at: Vector2=currency_anchors.get(notice_currency,Vector2(195,m.top_y+28))
	m._text(("+" if notice_delta>0 else "")+str(notice_delta),at,6,Color("92e5bf") if notice_delta>0 else Color("f2c482"),true,66)
func draw_inline(v,m) -> void:
	notice_bounds=Rect2()
	if not alive(m) or v.shop=="" or v.shop!=notice_shop or feedback_rect.size==Vector2.ZERO: return
	notice_bounds=feedback_rect
	m.text_items=m.text_items.filter(func(it):return not notice_bounds.has_point(it[1]))
	var slip: bool=v.stage.roomy() and not feedback_dark and notice_bounds.position.y<v.stage.panel.position.y
	if slip:
		if not v.stage.slip(m,notice_bounds,m.ui_clock-notice_time): return
	else: m._ui_rect(notice_bounds,Color("15343d") if feedback_dark else Color("f3e5c5"))
	var line: String=notice
	while line.length()>1 and m._text_w(line,8)>notice_bounds.size.x-12: line=line.left(line.length()-2)+"…"
	m._text(line,notice_bounds.get_center()+Vector2(0,3),8,Color("ffe4a4") if feedback_dark else Color("6c4d28"),true,notice_bounds.size.x-10)

func quote(v, m, a: String) -> Dictionary:
	var k = a.split(":"); var n: int = int(k[1]) if k.size() > 1 else 0
	var q: Dictionary = {"action": a, "currency": "gold", "price": 0, "title": "", "icon": null, "target": 0}
	match k[0]:
		"buyback":
			var entry: Dictionary=m.buyback.find(n)
			if entry.is_empty(): return {}
			q.title=m.FISH_NAME[int(entry.fish.sp)]+" · "+m.GRADE_N[int(entry.fish.grade)]+" · %.1fcm"%float(entry.fish.len)
			q.price=m.buyback.price(entry);q.target=n;q.icon=m.fish_tex[int(entry.fish.sp)]
		"rpart":
			if k.size()!=3 or n<0 or n>5 or not m.region_shop.is_unlocked(n): return {}
			var slot:=int(k[2])
			if slot<0 or slot>3: return {}
			var key: String=m.region_shop.part_key(n,slot)
			if key in m.parts_owned: return {}
			for i in slot:
				if m.region_shop.part_key(n,i) not in m.equipment.unlocked_parts: return {}
			q.title=m.region_shop.TITLES[n]+" "+v.PARTS[slot][1];q.price=m.region_shop.price(m,n,slot);q.icon=m.region_shop.icon(m,n,slot);q.target=n*4+slot
		"soul_pouch":
			if n not in [1,5,10]: return {}
			q.title="어혼 주머니 %d개"%n;q.price=m.expedition.data.POUCH_PRICE*n;q.target=n;q.icon=preload("res://addons/reservoir/soul_pouch_shop.gd").icon()
		"bait":
			if k.size()!=3 or not m.region_shop.bait_unlocked(n): return {}
			var count:=int(k[2])
			if count not in m.region_shop.QUANTITIES: return {}
			q.title=m.region_shop.BAIT_NAMES[n]+" %d개" % count;q.price=m.region_shop.BAIT_PRICES[n]*count;q.icon=m.region_shop.bait_icon(n);q.target=n*1000+count
		"part":
			if n < 0 or n >= v.PARTS.size(): return {}
			var p: Array = v.PARTS[n]
			if p[0] in m.parts_owned: return {}
			for i in n:
				if v.PARTS[i][0] not in m.equipment.unlocked_parts: return {}
			q.title = p[1];q.price = p[3];q.icon = v.tool_icons[p[0]];q.target = n
		"bag":
			n = m.equipment.bag_progress + 1
			if n >= m.BAG_CAP.size(): return {}
			q.title = m.BAG_NAME[n];q.price = m.BAG_PRICE[n];q.icon = v.tool_icons[preload("res://addons/reservoir/equipment_art.gd").container_name(n)];q.target = n
		"worm":
			if n not in [1, 10]: return {}
			q.title = "지렁이 %d개" % n;q.price = n * m.region_shop.BAIT_PRICES[0];q.icon = v.tool_icons.worm;q.target = n
		"rod":
			if n < 0 or n > m.rod_owned + 1 or n >= v.ROD_NAME.size() or n in m.equipment.rods: return {}
			q.title = v.ROD_NAME[n];q.price = v.ROD_COST[n];q.icon = v.rods[n];q.target = n
		"boat":
			if not m.FACILITIES.unlocked(m,"boat"): return {}
			q.title = "배 확장 Lv.%d" % (m.boat_lv + 1);q.price = v.UPGRADE_COST[m.boat_lv];q.icon = v.tool_icons.boat;q.target = m.boat_lv + 1
		"pondcap":
			if not m.FACILITIES.unlocked(m,"pondcap"): return {}
			q.title = "어장 규모 확장";q.price = v.POND_CAP_COST[m.pond_cap_lv];q.icon = m.V.art.stock;q.target = m.pond_cap_lv + 1
		"pondregen":
			if not m.FACILITIES.unlocked(m,"pondregen"): return {}
			q.title = "어장 회복 시설";q.price = v.POND_REGEN_COST[m.pond_regen_lv];q.icon = m.V.art.stock;q.target = m.pond_regen_lv + 1
		"aexpand":
			if not m.FACILITIES.unlocked(m,"aexpand"): return {}
			q.title = "수족관 %d마리 확장" % m.AQUA_CAP[m.aqua_lv + 1];q.price = m.AQUA_COST[m.aqua_lv];q.icon = v.tool_icons.bucket;q.target = m.aqua_lv + 1
		"forge_ticket":
			q.title = "하락 보호권 1장";q.price = 1;q.currency = "pearl";q.icon = m.icons.pearl_s;q.target = m.protection_tickets + 1
		_: return {}
	return q
func request(v, m, a: String) -> bool:
	var q: = quote(v, m, a)
	if q.is_empty(): return false
	if a.begins_with("buyback:") and m.buyback.too_heavy(m,m.buyback.find(int(q.target))):
		report(m,"무게 초과 · 보관통을 먼저 비워 주세요");return true
	pending = q;origin = m.spend_fx.btn;m.holding = false;m.play("ui", -8.0);return true
func balance(m, q: Dictionary) -> int: return m.pearl if q.currency == "pearl" else m.gold
func confirm(v, m) -> bool:
	if pending.is_empty(): return false
	var q: Dictionary = pending.duplicate(); var current: = quote(v, m, q.action)
	if current.is_empty() or current.target != q.target or current.price != q.price:
		pending = {};report(m,"상품 상태가 바뀌었어요. 다시 선택해 주세요.");return false
	if balance(m, q) < q.price:
		report(m,"재화가 부족해요");return false

	pending = {}; var before: = balance(m, q);var had_shoulder: bool=m.bag_shoulder()
	if str(q.action).begins_with("buyback:"):
		if not m.buyback.purchase(m,int(q.target)):
			report(m,"저장하지 못했어요. 다시 시도해 주세요.");return false
	else: v._act(m, q.action)
	if before - balance(m, q) != int(q.price): return false
	var done: String="구매 완료 · −%d %s"%[int(q.price),"진주" if q.currency=="pearl" else "비늘"]
	if str(q.action).begins_with("buyback:") and m.bag_shoulder() and not had_shoulder: done="구매 완료 · 제일 큰 물고기를 어깨에 멨어요"
	report(m,done,-int(q.price),str(q.currency));notice_icon=q.icon
	return true
func press(v, m, p: Vector2) -> void :
	for item in rects.get("quantities",[]):
		if item[0].has_point(p):
			pending=quote(v,m,"bait:%s:%d" % [pending.action.get_slice(":",1),item[1]]);return
	if rects.get("buy", Rect2()).has_point(p): confirm(v, m);return
	if rects.get("cancel", Rect2()).has_point(p) or not rects.get("panel", Rect2()).has_point(p): pending = {}
func draw(v, m, h: float) -> void :
	if not pending.is_empty():
		m.text_items = m.text_items.filter( func(it): return it[1].y < m.top_y + 70)
		v.stage.wear(m)
		m._ui_rect(Rect2( - m.ox, 0, m.VW + 2 * m.ox, h), Color(0.025, 0.04, 0.07, 0.78))
		var is_bait: bool = str(pending.action).begins_with("bait:")
		var r: = Rect2(20, roundf(h * 0.5) - (160 if is_bait else 140), 230, 320 if is_bait else 240)
		m._ui_style_box(m.sb_panel, r)
		m._ui_style_box(m.hud_reference_style, Rect2(r.position + Vector2(7, 7), Vector2(216, 31)))
		m._text("구매 확인", Vector2(135, r.position.y + 28), 14, Color("fff0d1"), true, 200)
		var icon: Texture2D = pending.icon
		if str(pending.action).begins_with("buyback:"):
			var entry: Dictionary=m.buyback.find(int(pending.target))
			if not entry.is_empty(): m._ui_fish(int(entry.fish.sp),Rect2(85,r.position.y+49,100,58))
		elif icon:
			var master: Texture2D = icon.get_meta("master", icon)
			var size: Vector2 = master.get_size() if master.get_width()<=80 and master.get_height()<=80 else icon.get_size()
			var shown: Texture2D = master if master.get_width()<=80 and master.get_height()<=80 else icon
			var scale: float = minf(1.0,minf(96.0/maxf(size.x,1.0),64.0/maxf(size.y,1.0)))
			var fitted: Vector2 = (size*scale).floor()
			m._ui_texture_rect(shown,Rect2((Vector2(135,r.position.y+82)-fitted/2).floor(),fitted))
		m._text(m._ui_wrap(pending.title, 12, 208, 2), Vector2(135, r.position.y + 132), 12, Color("513b29"), true, 208)
		var unit: String = "진주" if pending.currency == "pearl" else "비늘"
		m._text("%s %s" % [str(pending.price), unit], Vector2(135, r.position.y + 157), 14, Color("513b29"), true, 205)
		var enough: bool = balance(m, pending) >= pending.price
		m._text("보유 %d %s" % [balance(m, pending), unit], Vector2(135, r.position.y + 176), 10, Color("6d644f") if enough else Color("a33c3c"), true, 208)
		var cancel: = Rect2(34, r.end.y - 48, 94, 29); var buy: = Rect2(142, r.end.y - 48, 94, 29)
		m._ui_style_box(m.sb_btn, cancel);m._ui_style_box(m.sb_primary if enough else m.sb_chip, buy)
		m._text("취소", cancel.get_center() + Vector2(0, 5), 12, Color("513b29"), true, 84)
		m._text("구매하기" if enough else "부족해요", buy.get_center() + Vector2(0, 5), 12, Color("fff0d1") if enough else Color("817767"), true, 86)
		rects = {"panel": r, "cancel": cancel, "buy": buy if enough else Rect2(), "quantities":[]}
		if is_bait:
			var bait_id: int=int(pending.action.get_slice(":",1))
			var rs=m.region_shop
			var desc: String=rs.bait_effect(bait_id)
			var extra: String="모든 낚시터에서 사용" if rs.BAIT_SPOT[bait_id]<0 else "%s 전용" % rs.SPOTS.NAMES[rs.BAIT_SPOT[bait_id]]
			if rs.BAIT_ROLES[bait_id]=="수집" or rs.BAIT_ROLES[bait_id]=="희귀":
				var area: int=rs.BAIT_SPOT[bait_id] if rs.BAIT_SPOT[bait_id]>=0 else m.active_region
				var base: Array=m.GRADE_P if area==0 else m.OTHER_REGION_GRADE_P
				var plain:=0.0;var tot:=0.0
				for g in 5: tot+=float(base[g]);plain+=float(base[g]) if g>0 else 0.0
				desc="레어 이상 %.1f%% → %.1f%%"%[plain/tot*100.0,rs.grade_chance(m,bait_id)]
			m._text(desc,Vector2(135,r.position.y+232),9,Color("513b29"),true,208)
			m._text(extra,Vector2(135,r.position.y+247),8,Color("7c6448"),true,208)
			for i in m.region_shop.QUANTITIES.size():
				var amount: int=m.region_shop.QUANTITIES[i]
				var b:=Rect2(30+i*43,r.position.y+190,39,25)
				m._ui_style_box(m.sb_primary if int(pending.action.get_slice(":",2))==amount else m.sb_btn,b)
				m._text("%d개" % amount,b.get_center()+Vector2(0,4),9,Color("fff0d1") if int(pending.action.get_slice(":",2))==amount else Color("513b29"),true,36)
				rects.quantities.append([b,amount])
		v.stage.bare(m, "buy")
	if pending.is_empty(): draw_inline(v,m)
