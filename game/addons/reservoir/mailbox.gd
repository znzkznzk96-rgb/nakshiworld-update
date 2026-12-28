extends RefCounted
const Gifts=preload("res://addons/reservoir/mail_gifts.gd")
const LETTERS: = [
	{"id": "0.57", "title": "우편함과 조작 화면 개선", "summary": "업데이트 우편 · 드랙음 · 주민 표현", "body": ["마을 상단에 업데이트 우편함 추가", "버전별 상세 내용과 NEW 표시", "전체 읽기 및 선택 삭제 지원", "주황색 감기·낚시하러 가기 버튼 제거", "낚시터 이동은 메뉴의 낚시터 이용", "올려준 드랙 녹음으로 감기 소리 교체", "감는 동안 재생하고 손을 떼면 정지", "주민에게 얇은 검은 외곽선 추가", "걷는 동안 얼굴과 눈 모양 일정하게 유지"]}, 
	{"id": "0.56", "title": "배경·주민·강화 밸런스 개선", "summary": "바위 테두리 · 주민 통일 · 강화 비용", "body": ["저수지 바위에 검은 테두리 적용", "타이틀 괴수 머리는 선명하게 표현", "아래로 갈수록 어두워지는 명암 적용", "부채꼴 빛 제거 및 시작 버튼 이동", "모든 연령 주민의 그림체 통일", "걷는 방향과 발 접지 보정", "도로 시작부 및 나무 접지 수정", "강화 비늘 비용 3배, 혼 비용 하향", "단계별 비용 1.2배 증가 유지"]}, 
	{"id": "0.55", "title": "새로운 낚시월드 타이틀", "summary": "폭풍·나룻배·심해 괴수의 등장", "body": ["타이틀 로고 등장과 흔들림 애니메이션", "비·구름·파도·배·물방울 레이어 분리", "작은 번개 두 번, 큰 번개 한 번 연출", "번개에 반응하는 수중 괴수 표현", "게임 시작 시 마을로 진입"]}, 
	{"id": "0.54", "title": "강화 정보와 물고기 표현 개선", "summary": "강화 재료 표시 · 물고기 선명도", "body": ["강화 성공률과 필요·보유 재료 강조", "상점 제목 옆에 서 있던 NPC 제거", "훅 성공 이후 과한 물고기 테두리 정리", "뜰채 진입 시 물고기 크기 변화 보정"]}, 
	{"id": "0.53", "title": "구매 확인과 낚시터 선택", "summary": "구매 확인 · 가방 · 여섯 낚시터 카드", "body": ["아이템 이미지와 구매·취소 확인 창", "구매 완료 알림 애니메이션 추가", "가방 펼침 및 등급별 보유 수량 표시", "고정 범위 줄자로 물고기 길이 표시", "낚시터 선택 화면과 잠금 카드 추가", "마을 이동 버튼을 처음·중간·끝으로 정리"]}
]
var letters: Array = preload("res://addons/reservoir/release_notes.gd").LETTERS + LETTERS
var opened: = false
var read_ids: Array = []
var deleted_ids: Array = []
var checked: Array = []
var deleting: = false
var detail: = ""
var page: = 0
var tab := -1   # 0 보상 · 1 업데이트, -1이면 열 때 자동 선택
func sections(letter: Dictionary) -> Array:
	if letter.id=="2.45": return [{"name":"만선 패스","icon":"museum","body":letter.body.slice(0,2)},{"name":"캐시 상점","icon":"tackle","body":letter.body.slice(2,4)},{"name":"광고 보상","icon":"fish","body":letter.body.slice(4)}]
	if letter.id=="1.26":
		return [{"name":"일회성 선물","icon":"fish","body":letter.body.slice(0,2),"display":["타일바다20종 노멀 각1마리","4,635,000비늘 · 세이브당1회"]},{"name":"균열해역 준비","icon":"museum","body":letter.body.slice(2),"display":["균열 실제입장은 아직 준비 중","선물은 자동 기증·해금하지 않아요"]}]
	if letter.id=="1.08":
		return [{"name":"일회성 확인 선물","icon":"fish","body":letter.body.slice(0,2),"display":["계곡 물고기20종 각1마리","100만 비늘 · 해당 세이브에서1회"]},{"name":"타일바다 입장","icon":"museum","body":letter.body.slice(2),"display":["계곡 필수 번들 기증 → 보상 수령","낚시터에서 타일바다 해금"]}]
	if letter.id=="0.93":
		return [
			{"name":"일회성 선물","icon":"fish","body":letter.body.slice(5),"display":["저수지 전종 전설 물고기 각 1마리","총 20마리 + 100,000비늘 선물!"]},
			{"name":"계곡 해금","icon":"museum","body":letter.body.slice(0,3),"display":["저수지 메인 번들 → 자격증 받기","19,800비늘로 계곡 입장!"]},
			{"name":"미끼·구매창","icon":"tackle","body":letter.body.slice(3,5),"display":["빈 미끼는 빈칸 · 낚시 중 숨김","어혼 구매창 그림 크기 수정"]}]
	# Curated presentation, separate from the complete release archive.
	if letter.id == "0.72":
		return [
			{"name":"강화 오라","icon":"tackle","body":letter.body.slice(0,3),"display":["강화2회마다 낚싯대의 빛이 달라져요.","높은 강화는 입자와 잔광도 화려하게!","최대강화와 성능은 그대로예요."]},
			{"name":"밤의 낚시터","icon":"fish","body":letter.body.slice(3,5),"display":["램프가 캐릭터 주변을 따뜻하게 비춰요.","달빛과 마을 불빛이 더 또렷해졌어요.","굴뚝 연기와 반딧불이를 살펴보세요."]},
			{"name":"조우·포획","icon":"museum","body":letter.body.slice(5),"display":["희귀한 조우는 움직이는 글자로 표시!","물고기는 세로로 흔들리며 올라와요.","물고기와 장비 기록은 그대로 유지돼요."]}]
	if letter.id == "0.71":
		return [
			{"name":"캐릭터","icon":"tackle","body":letter.body.slice(0,3),"display":["표정과 낚시 동작이 새로워졌어요.","장착한 낚싯대의 모습이 달라져요.","의자와 앉은 위치를 정리했어요."]},
			{"name":"고양이·편의","icon":"fish","body":letter.body.slice(3,6),"display":["고양이가 찌를 보고 포획에 반응해요.","어시장의 모든 물고기를 스크롤해요.","긴 한글 설명도 편하게 읽어 보세요."]},
			{"name":"보상·기록","icon":"museum","body":letter.body.slice(6),"display":["저수지 확률과 보상 안내를 개선했어요.","가방과 기증, 장비 기록은 유지돼요."]}]
	if letter.id == "0.70":
		return [
			{"name":"저수지","icon":"fish","body":letter.body.slice(0,1),"display":["큰 달이 뜬 새로운 저수지예요.","낮밤에 따라 물결과 조명이 달라져요."]},
			{"name":"기증·가방","icon":"museum","body":letter.body.slice(1,4),"display":["물고기를 한 마리씩 기증해요.","판매한 물고기는 최근10마리 재구매.","가방은 어종·등급별 목록으로 확인."]},
			{"name":"주인","icon":"tackle","body":letter.body.slice(4),"display":["지역 장비를 모두 장착하면 게이지 표시.","가득 채운 뒤 챔질하면 주인이 등장해요.","계곡 입장은 아직 준비 중이에요."]}]
	if letter.id == "0.69":
		return [
			{"name":"계곡 도감","icon":"fish","body":letter.body.slice(0,2),"display":["계곡 물고기 20종을 등록했어요.","박물관에서 지역별 도감을 확인하세요."]},
			{"name":"기록","icon":"museum","body":letter.body.slice(2,4),"display":["같은 이름도 지역별로 기록해요.","기존 도감과 보관 물고기는 유지돼요."]},
			{"name":"낚시터","icon":"tackle","body":letter.body.slice(4),"display":["메인 번들 자격증을 얻은 뒤 별도 구매.","계곡 입장과 기증은 아직 준비 중이에요."]}]
	if letter.id == "0.68":
		return [
			{"name":"우편","icon":"","body":letter.body.slice(0,3),"display":["목록은 한 줄 설명으로 깔끔하게.","상세는 주제별 그림과 짧은 설명.","새 물고기 인장 봉투를 적용했어요."]},
			{"name":"물고기","icon":"fish","body":letter.body.slice(4,6),"display":["선명함은 유지하고 움직임은 생생하게.","몸 밖으로 퍼지는 오라와 반짝임 강화."]},
			{"name":"소리","icon":"","body":[letter.body[3]],"display":["캐스팅은 짧은 바람 소리로!","드랙과 착수 물소리는 유지했어요."]}]
	if letter.id == "0.67":
		return [
			{"name":"물고기","icon":"fish","body":[letter.body[0],letter.body[1]],"display":["눈과 비늘을 더 선명하게!","몸통은 유지하고 꼬리는 유연하게."]},
			{"name":"우편·가이드","icon":"","body":[letter.body[2]],"display":["필요한 주제를 탭으로 골라요.","그림과 짧은 설명으로 살펴보세요."]},
			{"name":"장비·보상","icon":"tackle","body":letter.body.slice(3),"display":["자격증·미끼 그림 6종씩 추가!","번들에 라이선스와 비늘 보상 표시.","낚싯대 6종을 한 화면에서 확인.","구매가 조정 · 판매가는 구매가 절반.","기증·보상 지급·새 낚시터는 준비 중."]}]
	if letter.id == "0.66":
		return [
			{"name":"박물관","icon":"museum","body":letter.body.slice(0,3),"display":["번들 화면을 둘러볼 수 있어요.","안내 글씨와 창 크기를 정리했어요.","기증은 준비 중 · 기존 도감은 유지."]},
			{"name":"물고기 연출","icon":"fish","body":[letter.body[3],letter.body[6]],"display":["몸통 변형과 오라 겹침을 줄였어요.","챔질 성공은 글자로 가볍게 표시!"]},
			{"name":"소리","icon":"","body":letter.body.slice(4,6),"display":["마을에 갈매기와 뱃고동 추가.","버튼 소리는 낚시 물소리와 분리."]}]
	var groups := [{"name":"콘텐츠","icon":"museum","body":[]},{"name":"연출","icon":"fish","body":[]},{"name":"소리·설정","icon":"","body":[]}]
	for line in letter.body:
		var group := 0
		if ["소리","사운드","음악","클릭음","진동","설정","저장","초기화","드랙","천둥","배경음"].any(func(word): return word in line): group=2
		elif ["연출","물고기","오라","테두리","선명","챔질","몸짓","캐릭터","주민","타이틀","게이지","줄자"].any(func(word): return word in line): group=1
		groups[group].body.append(line)
	return groups.filter(func(group): return not group.body.is_empty())
var button: = Rect2()
var rects: = {}
var tour_mail := false   # 튜토리얼을 끝내거나 건너뛰면(기존 플레이어 포함) 완료 선물 우편이 보인다
const TOUR_LETTER := {"id": "tour", "label": "선물", "title": "튜토리얼 완료 선물", "summary": "강화·연성·펫 뽑기를 한 번씩 해 볼 수 있는 선물", "body": ["낚시월드에 온 걸 환영해요!", "강화 1회분 비늘과 비늘조각, 첫 병사 연성용 어혼, 펫 뽑기 1회분 진주를 보내요."]}
func visible_letters() -> Array:
	return ([TOUR_LETTER] if tour_mail and "tour" not in deleted_ids else []) + letters.filter( func(l): return l.id not in deleted_ids)
func is_reward(letter: Dictionary) -> bool:
	return not Gifts.info(str(letter.id)).is_empty()
## 새로 시작하는 사람에게는 예전에 시험하려고 넣은 선물 편지를 보이지 않는다(튜토리얼 선물만 남긴다)
func skip_old_gifts() -> void: deleted_ids = Gifts.DATA.keys().filter( func(id): return id != "tour")
func tab_letters(which: int) -> Array:
	return visible_letters().filter( func(l): return is_reward(l) == (which == 0))
func tab_unread(which: int) -> int:
	return tab_letters(which).filter( func(l): return l.id not in read_ids).size()
func unread() -> int:
	return visible_letters().filter( func(l): return l.id not in read_ids).size()
func mark(m, id: String) -> void :
	if id not in read_ids: read_ids.append(id);m._save_game()
func _ellipsis(m, value: String, size: int, width: float) -> String:
	var line: = value.replace("\n", " ")
	if m._text_w(line, size) <= width: return line
	while not line.is_empty() and m._text_w(line + "...", size) > width: line = line.left(-1)
	return line.rstrip(" ") + "..."

func draw_button(m) -> void:
	button = Rect2(51, m.get_viewport_rect().size.y-m.bot_pad-100, 34, 32)
	m._ui_texture_rect(preload("res://art/guide64/box.png"),button)
	m._ui_texture_rect(preload("res://art/guide64/mail.png"),Rect2(button.position+Vector2(5,4),Vector2(24,24)))
	m._text("우편",button.position+Vector2(17,41),8,Color("fff0d1"),true,42,true)
	if unread() > 0:
		m._ui_rect(Rect2(button.position+Vector2(27,1),Vector2(6,6)),Color("a43b30"))
		m._ui_rect(Rect2(button.position+Vector2(28,2),Vector2(2,2)),Color("ffb999"))

# ── 화면(2.41): 우체국 창구. 무대와 움직임은 desk_stage, 밀기는 desk_list
const Layout = preload("res://addons/reservoir/text_layout.gd")
const INK := Color("3f2a1a")
const SUB := Color("8a6d4c")
const RED := Color("b8352c")
const PEARL := preload("res://art/icons/pearl.png")
const PITCH := 52.0
var list = preload("res://addons/reservoir/desk_list.gd").new()
var paper = preload("res://addons/reservoir/desk_list.gd").new()
var open_t := -10.0        # 편지를 연 때
var open_from := Vector2(135, 330)
var got_t := -10.0         # 선물을 받은 때
var got_id := ""
var last_t := 0.0
var lines_cache := {}

func draw(m, h: float) -> void :
	var dt := clampf(m.ui_clock - last_t, 0.0, 0.1);if m.ui_clock - last_t > 0.4: list.reset();paper.reset()
	last_t = m.ui_clock
	var r: Rect2 = m.desk.panel_for(m, h, "mail", "우편함" if detail == "" else "편지", 456.0, -1.0, detail != "")
	rects = {"close": m.desk.close_rect, "rows": [], "panel": r}
	if detail != "": _draw_letter(m, r, dt);return
	if tab < 0: tab = 0 if tab_unread(0) > 0 else 1
	m.desk.at_tab(m, ["gift", "news"][tab], tab)
	rects.tabs = []
	for t in 2:
		var tb := Rect2(r.position.x + 11 + t * 117, r.position.y + 50, 115, 26);var on: bool = t == tab
		preload("res://addons/reservoir/shop_restyle.gd").draw_art(m, "button" if on else "card", tb)
		var name: String = ["선물", "마을 소식"][t];var pic: Texture2D = PEARL if t == 0 else m.desk.sheet("mail_open");var w: float = m._text_w(name, 11) + 20.0;var x := roundf(tb.get_center().x - w * 0.5)
		m._ui_texture_rect(pic, Rect2(x, tb.position.y + 5, 16, 16), false, Color.WHITE if on else Color(1, 1, 1, 0.75));m._text(name, Vector2(x + 20, tb.position.y + 17), 11, Color("fff4d8") if on else SUB, false, 80)
		var n := tab_unread(t);if n > 0: m.desk.dot(m, tb.position + Vector2(tb.size.x - 6, 3), n)
		rects.tabs.append(tb)
	var letters: = tab_letters(tab)
	var area := Rect2(r.position.x + 10, r.position.y + 82, 231, r.end.y - 46 - r.position.y - 82)
	list.lay(area, letters.size() * PITCH - 4.0, dt)
	if letters.is_empty(): _empty(m, area)
	var a: int = m.ui_commands.size();var b: int = m.text_items.size();var first := maxi(0, int(list.offset() / PITCH))
	for i in range(first, mini(letters.size(), first + int(area.size.y / PITCH) + 2)):
		_row(m, letters[i], Rect2(area.position.x, area.position.y + i * PITCH - list.offset(), area.size.x, PITCH - 4.0), i)
	var cut: Array = [m.ui_commands.slice(a), m.text_items.slice(b)];m.ui_commands.resize(a);m.text_items.resize(b);m.ui_commands.append(["clip_group", area.grow_individual(2, 4, 2, 0), cut[0], cut[1]])
	list.bar(m)
	rects.read = Rect2(r.position.x + 11, r.end.y - 38, 114, 27);rects.delete = Rect2(r.position.x + 129, r.end.y - 38, 114, 27)
	var shop := preload("res://addons/reservoir/shop_restyle.gd")
	shop.button(m, rects.read, "취소" if deleting else "모두 읽음", false)
	shop.button(m, rects.delete, ("%d통 버리기" % checked.size() if not checked.is_empty() else "버릴 편지 고르기") if deleting else "편지 정리", deleting and not checked.is_empty())

func _empty(m, area: Rect2) -> void:
	var c := area.get_center();m._ui_texture_rect(m.desk.sheet("mail_open"), Rect2((c + Vector2(-32, -54 + sin(m.ui_clock * 1.8) * 2.0)).round(), Vector2(64, 64)), false, Color(1, 1, 1, 0.5))
	m._text("받을 선물이 없어요" if tab == 0 else "새 소식이 없어요", c + Vector2(0, 30), 12, SUB, true, 210)

## 편지 한 통: 안 읽은 것은 봉인된 묶음, 읽은 것은 열린 봉투
func _row(m, letter: Dictionary, row: Rect2, i: int) -> void:
	var fresh: bool = letter.id not in read_ids;var gift: Dictionary = Gifts.info(str(letter.id));var claimed: bool = not gift.is_empty() and gift.id in m.testing_grants;var held: bool = row.has_point(list.held())
	if held: row.position.y += 1.0
	preload("res://addons/reservoir/shop_restyle.gd").draw_art(m, "card", row, Color.WHITE if fresh else Color(0.93, 0.91, 0.88))
	if held: m._ui_rect(row.grow(-3), Color(0.35, 0.2, 0.1, 0.10))
	if fresh: m._ui_rect(Rect2(row.position + Vector2(3, 4), Vector2(3, row.size.y - 8)), RED if tab == 1 else Color("d99a2a"))
	var box := Rect2(row.position + Vector2(9, 7), Vector2(34, 34))
	if deleting:
		var on: bool = letter.id in checked;var c := Rect2(box.get_center() - Vector2(9, 9), Vector2(18, 18));m._ui_rect(c, Color("6e4a2c"));m._ui_rect(c.grow(-1), Color("fff7e2") if not on else RED)
		if on: _tick(m, c.get_center(), Color.WHITE)
	else:
		var hop := roundf(maxf(0.0, sin(m.ui_clock * 2.2 - i * 0.7)) * 1.6) if fresh else 0.0
		m._ui_texture_rect(m.desk.sheet("badge_mail" if fresh else "mail_open"), Rect2(box.position - Vector2(0, hop), box.size), false, Color.WHITE if fresh else Color(1, 1, 1, 0.82))
	var x := row.position.x + 49.0;var label := str(letter.get("label", "v" + letter.id));var lw: float = m._text_w(label, 9) + 8.0
	m._ui_rect(Rect2(x, row.position.y + 7, lw, 13), Color("e9c878") if tab == 0 else Color("e8cfc0"));m._text(label, Vector2(x + 4, row.position.y + 17), 9, Color("7a4a12") if tab == 0 else Color("8a2f26"), false, lw)
	m._text(_ellipsis(m, str(letter.title), 10, 172), Vector2(x, row.position.y + 36), 10, INK if fresh else SUB, false, 174)
	if not gift.is_empty():      # 선물은 무엇이 들었는지 보인다
		var q: float = row.end.x - 12.0
		for one in _goods(m, gift): q -= 15.0;m._ui_texture_rect(one[0], Rect2(q, row.position.y + 6, 14, 14), false, Color(1, 1, 1, 0.45) if claimed else Color.WHITE)
		if claimed: m._text("받음", Vector2(q - 26, row.position.y + 17), 9, Color("7d8a6c"), false, 26)
	elif fresh: m.desk.ribbon(m, Vector2(row.end.x - 30, row.position.y + 5), i * 0.9)
	if fresh: preload("res://addons/reservoir/desk_stage.gd").glint(m, row, fposmod(m.ui_clock * 0.9 - i * 0.16, 4.6) / 0.5, Color(1, 1, 1, 0.34))
	rects.rows.append([row.intersection(list.area), letter.id])
func _tick(m, c: Vector2, ink: Color) -> void:
	c = c.round()
	for i in 3: m._ui_rect(Rect2(c + Vector2(-5 + i, -1 + i), Vector2(2, 2)), ink)
	for i in 6: m._ui_rect(Rect2(c + Vector2(-2 + i, 1 - i), Vector2(2, 2)), ink)
## 선물 속 물건 [그림, 글]
func _goods(m, gift: Dictionary) -> Array:
	var out: Array = [];var fish: Array = gift.species if gift.has("species") else range(gift.region * 20, gift.region * 20 + 20)
	if not fish.is_empty(): out.append([m.fish_tex[int(fish[0])], "물고기 %d마리" % fish.size()])
	if int(gift.gold) > 0: out.append([m.icons.scale, "비늘 %s" % _comma(int(gift.gold))])
	if int(gift.get("pearl", 0)) > 0: out.append([PEARL, "진주 %s" % _comma(int(gift.pearl))])
	if int(gift.souls) > 0: out.append([m.V.tool_icons.soul, "비늘조각 %s" % _comma(int(gift.souls))])
	if int(gift.elements) > 0: out.append([m.personal_dex.codex_tex("soul0"), "어혼 각 %s" % _comma(int(gift.elements))])
	return out
static func _comma(n: int) -> String:
	var s := str(n);var out := ""
	while s.length() > 3: out = "," + s.right(3) + out;s = s.left(-3)
	return s + out

# ── 편지 한 통 펼치기
func _letter() -> Dictionary:
	for item in visible_letters(): if item.id == detail: return item
	return {}
## 편지 글을 줄로 나눈다: [종류, 글, 그림]
func _lines(m, letter: Dictionary) -> Array:
	if lines_cache.has(letter.id): return lines_cache[letter.id]
	var out: Array = []
	for part in sections(letter):
		out.append(["head", part.name, part.icon])
		for paragraph in part.body:
			var rows: Array = Layout.wrap(m, str(paragraph), 10, 194)
			for i in rows.size(): out.append(["first" if i == 0 else "text", rows[i], ""])
			out.append(["gap", "", ""])
	lines_cache[letter.id] = out;return out
func _draw_letter(m, r: Rect2, dt: float) -> void:
	var letter := _letter();if letter.is_empty(): detail = "";return
	var gift: Dictionary = Gifts.info(letter.id);var age: float = m.ui_clock - open_t;var sheet_r := Rect2(r.position.x + 10, r.position.y + 50, 234, r.size.y - 96)
	rects.back = m.desk.back_rect
	if age < 0.46: _open_envelope(m, sheet_r, age)
	if age >= 0.36:
		var k: float = preload("res://addons/reservoir/desk_stage.gd")._soft(clampf((age - 0.36) / 0.20, 0.0, 1.0));var tall := roundf(lerpf(96.0, sheet_r.size.y, k));var p := Rect2(sheet_r.position.x + roundf(20.0 * (1.0 - k)), sheet_r.position.y, sheet_r.size.x - roundf(40.0 * (1.0 - k)), tall)
		_paper(m, p)
		if k >= 1.0: _letter_body(m, letter, gift, sheet_r, dt, age - 0.56)
	var y := r.end.y - 38.0;var ids: Array = tab_letters(0 if is_reward(letter) else 1).map(func(l): return l.id);var at := ids.find(detail);var shop := preload("res://addons/reservoir/shop_restyle.gd")
	var home := Rect2(r.position.x + 62, y, 130, 27);shop.button(m, home, "목록으로", false);rects.home = home
	for side in 2:      # 옆 편지로 바로 넘어간다
		var b := Rect2(r.position.x + 11 if side == 0 else r.end.x - 57, y, 46, 27);var ok: bool = at > 0 if side == 0 else at < ids.size() - 1
		shop.draw_art(m, "card", b, Color.WHITE if ok else Color(1, 1, 1, 0.45));m.desk.chevron(m, b.get_center(), -1.0 if side == 0 else 1.0, Color("4a2c18") if ok else Color(0.3, 0.2, 0.1, 0.3))
		if ok: rects["newer" if side == 0 else "older"] = b
## 접은 자국이 있는 편지지. 위아래는 항공우편 줄무늬
func _paper(m, p: Rect2) -> void:
	m._ui_rect(Rect2(p.position + Vector2(3, 4), p.size), Color(0.25, 0.14, 0.06, 0.22));m._ui_rect(p, Color("b08a58"));m._ui_rect(p.grow(-1), Color("fffaee"))
	for e in 2:
		var y := p.position.y + 1 if e == 0 else p.end.y - 5;var n := int((p.size.x - 2) / 8.0)
		for i in n + 1: m._ui_rect(Rect2(p.position.x + 1 + i * 8.0, y, minf(8.0, p.end.x - 1 - (p.position.x + 1 + i * 8.0)), 4), [Color("d2443a"), Color("fffaee"), Color("3a6a96"), Color("fffaee")][i % 4])
	if p.size.y > 200:      # 접었던 자국은 글을 가로지르지 않게 가장자리에만
		for i in 2: for x in [p.position.x + 1, p.end.x - 8]: m._ui_rect(Rect2(x, roundf(p.position.y + p.size.y * (i + 1) / 3.0), 7, 1), Color("dfcfaa"))
func _open_envelope(m, where: Rect2, age: float) -> void:
	var stage := preload("res://addons/reservoir/desk_stage.gd");var pic: Texture2D = m.desk.sheet("letter");var k: float = stage._pop(clampf(age / 0.17, 0.0, 1.0));var home := Vector2(135, where.position.y + 96.0);var c: Vector2 = open_from.lerp(home, stage._soft(clampf(age / 0.15, 0.0, 1.0)));var fall := clampf((age - 0.36) / 0.10, 0.0, 1.0)
	var size := Vector2(150, 130) * lerpf(0.3, 1.0, k);c.y += 70.0 * fall * fall;var ink := Color(1, 1, 1, 1.0 - fall);var at := Rect2((c - size * 0.5).round(), size.round());var put := func(n: int): m._ui_texture_rect_region(pic, at, Rect2(n * 120, 0, 120, 104), ink)
	if age < 0.19: put.call(0)
	elif age < 0.25: put.call(1)
	else:
		put.call(2);var rise := clampf((age - 0.25) / 0.12, 0.0, 1.0);var pw := size.x * 0.80;var ph := roundf(size.y * (0.28 + 0.62 * rise));var top := at.end.y - size.y * 0.10 - ph
		m._ui_rect(Rect2(roundf(c.x - pw * 0.5) - 1, roundf(top) - 1, roundf(pw) + 2, ph), Color("b08a58"));m._ui_rect(Rect2(roundf(c.x - pw * 0.5), roundf(top), roundf(pw), ph), Color("fffaee"));put.call(3)
func _letter_body(m, letter: Dictionary, gift: Dictionary, p: Rect2, dt: float, age: float) -> void:
	var label := str(letter.get("label", "v" + letter.id));var title: Array = Layout.wrap(m, str(letter.title), 13, 160);var y := p.position.y + 24.0
	m._text(label, Vector2(p.position.x + 14, y), 10, RED, false, 120);m._text("낚시월드 우체국", Vector2(p.position.x + 18 + m._text_w(label, 10), y), 9, SUB, false, 100)
	for i in mini(2, title.size()): m._text(title[i], Vector2(p.position.x + 14, y + 18 + i * 17), 13, INK, false, 170)
	_postage(m, Vector2(p.end.x - 50, p.position.y + 12), letter)
	y += 30.0 + mini(2, title.size()) * 17.0;m._ui_rect(Rect2(p.position.x + 12, y - 8, p.size.x - 24, 1), Color("d8c29a"))
	var tray := 0.0 if gift.is_empty() else 78.0;var lines := _lines(m, letter);var tall := 6.0
	for l in lines: tall += {"head": 24.0, "gap": 5.0}.get(l[0], 16.0)
	var area := Rect2(p.position.x + 8, y - 4, p.size.x - 20, p.end.y - 8 - tray - y + 4);paper.lay(area, tall, dt)
	var a: int = m.ui_commands.size();var b: int = m.text_items.size();var q := area.position.y + 4.0 - paper.offset();var n := 0
	for l in lines:
		var step: float = {"head": 24.0, "gap": 5.0}.get(l[0], 16.0)
		if q > area.position.y - 26.0 and q < area.end.y + 6.0:
			var show := clampf((age - n * 0.022) / 0.14, 0.0, 1.0) if open_t > 0.0 else 1.0
			match l[0]:
				"head": _icon(m, str(l[2]), Rect2(area.position.x + 5, q + 1, 18, 18), show);m._text(l[1], Vector2(area.position.x + 28, q + 15), 11, Color(RED, show), false, 170)
				"first": m._ui_rect(Rect2(area.position.x + 9, q + 6, 3, 3), Color(Color("c99a5a"), show));m._text(l[1], Vector2(area.position.x + 17, q + 12), 10, Color(INK, show), false, 200)
				"text": m._text(l[1], Vector2(area.position.x + 17, q + 12), 10, Color(INK, show), false, 200)
		q += step;n += 1
	var cut: Array = [m.ui_commands.slice(a), m.text_items.slice(b)];m.ui_commands.resize(a);m.text_items.resize(b);m.ui_commands.append(["clip_group", area, cut[0], cut[1]]);paper.bar(m, Color("a8824e"))
	if not gift.is_empty(): _tray(m, letter, gift, Rect2(p.position.x + 8, p.end.y - 8 - tray + 4, p.size.x - 16, tray - 4), age)
func _icon(m, key: String, box: Rect2, a: float) -> void:
	if key == "explore" or key == "soldier" or key == "attack": key = "museum"
	var pic: Texture2D = m.icons.rod if key == "tackle" else (m.fish_tex[1] if key == "fish" else m.V.tex.get(key, m.desk.sheet("badge_mail")));var s: Vector2 = pic.get_size();s *= minf(box.size.x / s.x, box.size.y / s.y);m._ui_texture_rect(pic, Rect2((box.get_center() - s * 0.5).round(), s.round()), false, Color(1, 1, 1, a))
## 우표와 소인
func _postage(m, at: Vector2, letter: Dictionary) -> void:
	var r := Rect2(at, Vector2(36, 42));m._ui_rect(Rect2(r.position + Vector2(1, 2), r.size), Color(0.3, 0.18, 0.08, 0.25));m._ui_rect(r, Color("fffdf6"))
	for i in 9: for y in [r.position.y - 1, r.end.y - 1]: m._ui_rect(Rect2(r.position.x + 1 + i * 4, y, 2, 2), Color("fffaee"))
	for i in 10: for x in [r.position.x - 1, r.end.x - 1]: m._ui_rect(Rect2(x, r.position.y + 2 + i * 4, 2, 2), Color("fffaee"))
	m._ui_rect(r, Color("cdb27c"), false, 1.0);var inner := r.grow(-3);m._ui_rect(inner, Color("7fb4cc"));m._ui_rect(Rect2(inner.position + Vector2(0, 22), Vector2(inner.size.x, 14)), Color("3f7f9c"))
	var sp := 0;for c in str(letter.id): sp += c.unicode_at(0)
	var pic: Texture2D = m.fish_tex[sp * 7 % 58];var s := pic.get_size() * minf(27.0 / pic.get_width(), 24.0 / pic.get_height());m._ui_texture_rect(pic, Rect2((inner.get_center() - s * 0.5).round(), s.round()))
	var c := at + Vector2(-2, 32);m._ui_arc(c, 13, 0, TAU, 28, Color(0.35, 0.2, 0.15, 0.42), 1.0);m._ui_arc(c, 10, 0, TAU, 24, Color(0.35, 0.2, 0.15, 0.32), 1.0)
	for i in 3: m._ui_rect(Rect2(c.x - 34, c.y - 6 + i * 5, 20, 1), Color(0.35, 0.2, 0.15, 0.34))
## 함께 온 선물: 상자 안의 물건과 받기 단추
func _tray(m, letter: Dictionary, gift: Dictionary, r: Rect2, age: float) -> void:
	var goods := _goods(m, gift);var claimed: bool = gift.id in m.testing_grants;var since: float = m.ui_clock - got_t if got_id == letter.id else 10.0
	m._ui_rect(Rect2(r.position.x, r.position.y, r.size.x, 1), Color("d8c29a"));var cell := (r.size.x - 4.0) / maxf(1.0, goods.size())
	for i in goods.size():
		var c := Vector2(r.position.x + 2 + cell * (i + 0.5), r.position.y + 17);var k: float = preload("res://addons/reservoir/desk_stage.gd")._pop(clampf((age - 0.18 - i * 0.07) / 0.24, 0.0, 1.0)) if open_t > 0.0 else 1.0
		var gone := claimed and since > 0.1;var float_y := 0.0 if gone else roundf(sin(m.ui_clock * 2.4 + i * 1.1) * 1.4);var pic: Texture2D = goods[i][0];var s := pic.get_size() * minf(28.0 / pic.get_width(), 24.0 / pic.get_height()) * k
		m._ui_rect(Rect2(c.x - 9, r.position.y + 29, 18, 2), Color(0.35, 0.2, 0.1, 0.16));m._ui_texture_rect(pic, Rect2((c - s * 0.5 + Vector2(0, float_y)).round(), s.round()), false, Color(1, 1, 1, 0.38) if gone else Color.WHITE)
		m._text(goods[i][1], Vector2(c.x, r.position.y + 41), 9 if goods.size() < 4 else 8, SUB if gone else INK, true, cell - 2)
	var b := Rect2(r.position.x + 16, r.end.y - 27, r.size.x - 32, 25);var shop := preload("res://addons/reservoir/shop_restyle.gd")
	if claimed: m._text(gift.claimed, b.get_center() + Vector2(0, 4), 10, Color("7d8a6c"), true, 200)
	else: shop.button(m, b, gift.button, true);rects.gift = b;m.desk.gleams.append(b)
	if claimed: m.desk.above(m, func(): m.desk.stamp(m, "got", Vector2(r.get_center().x, r.position.y + 19), since, -0.16))

func input_event(m, e: InputEvent) -> void:
	(list if detail == "" else paper).input(m, e, func(p): press(m, p))
func _open_letter(m, id: String, from: Vector2) -> void:
	detail = id;paper.reset();open_from = from;open_t = m.ui_clock;got_id = "";mark(m, id);m.desk.talk(m, "read");m.audio_feedback.sound(m, "ui_unfold", -8.0)
func press(m, p: Vector2) -> void :
	if rects.get("close", Rect2()).has_point(p): m.play("ui");opened = false;detail = "";deleting = false;checked.clear();tab = -1;list.shown = false;return
	if detail != "":
		var gift: Dictionary=Gifts.info(detail)
		if not gift.is_empty() and rects.get("gift",Rect2()).has_point(p):
			var old := [m.gold, m.pearl]
			if Gifts.claim(m,detail):
				got_t = m.ui_clock;got_id = detail;m.show_toast(gift.toast,Color("91e8dc"));m.desk.react(m, "buy");m.desk.blast(m, Vector2(135, rects.gift.position.y - 26.0));m.audio_feedback.sound(m, "ui_stamp", -5.0);m.buzz([40])
				m.spend_fx.gain(m, "gold", m.gold - old[0], old[0], m.gold, rects.gift);m.spend_fx.gain(m, "pearl", m.pearl - old[1], old[1], m.pearl, rects.gift)
			elif gift.save_error and gift.id not in m.testing_grants: m.show_toast("저장하지 못했어요. 다시 눌러 주세요")
			return
		if m.desk.press(m, p): return
		m.play("ui")
		if rects.get("back", Rect2()).has_point(p) or rects.get("home", Rect2()).has_point(p): detail = "";return
		for key in ["newer", "older"]:
			if not rects.get(key, Rect2()).has_point(p): continue
			var ids: Array = tab_letters(0 if is_reward(_letter()) else 1).map(func(l): return l.id);_open_letter(m, ids[ids.find(detail) + (-1 if key == "newer" else 1)], p);return
		return
	if m.desk.press(m, p): return
	m.play("ui")
	for t in rects.get("tabs", []).size():
		if rects.tabs[t].has_point(p):
			if t != tab: list.reset()
			tab = t;page = 0;checked.clear();return
	for row in rects.get("rows", []):
		if not row[0].has_point(p): continue
		if deleting:
			if row[1] in checked: checked.erase(row[1])
			else: checked.append(row[1])
		else: _open_letter(m, row[1], row[0].position + Vector2(26, 24))
		return
	if rects.get("read", Rect2()).has_point(p):
		if deleting: deleting = false;checked.clear()
		else:
			for letter in tab_letters(maxi(tab, 0)):
				if letter.id not in read_ids: read_ids.append(letter.id)
			m._save_game()
	if rects.get("delete", Rect2()).has_point(p):
		if not deleting: deleting = true;checked.clear()
		elif not checked.is_empty():
			for id in checked:
				if id not in deleted_ids: deleted_ids.append(id)
			checked.clear();deleting = false;m._save_game()
