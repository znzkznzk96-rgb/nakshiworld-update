extends RefCounted
# 길잡이(2.41): 고양이 서재. 첫 화면은 책 여덟 권, 고르면 책장이 넘어가며 글이 나온다.
const Art := preload("res://addons/reservoir/shop_restyle.gd")
const Stage := preload("res://addons/reservoir/desk_stage.gd")
const TABS := ["낚시", "장비", "어장", "마을", "성장", "어혼·연성", "병사", "탐험"]
const TOPICS := [["기본 조작", "별과 등급", "길이 측정", "주인 낚시", "몸짓 판정", "전조 표시", "몸짓 단계", "날씨와 이벤트", "뜻밖의 순간"], ["파츠 해금", "장착·판매", "강화"], ["어장 상태", "회복과 확장", "낚시터", "노란 문", "침식 구역", "정전 구역과 해구", "태고의 바다와 미래"], ["배와 방문객", "시설 안내", "우편함", "펫 오두막", "퀘스트", "포획 로봇", "만선 패스", "캐시 상점", "광고 보상", "다이아 장비"], ["비늘조각", "수족관", "쉬는 동안", "진주"], ["어혼 주머니", "어혼 연성", "병사 합성", "각성과 초월"], ["역할과 배치", "강화와 희귀", "조합의 요령"], ["출발과 진행", "전투 표시", "기술과 강공", "장과 보상"]]
var opened := false
var tab := 0
var topic := 0
var page := 0
const Reader = preload("res://addons/reservoir/topic_reader.gd")
var button := Rect2()
var rects := {}
var screen := "home"
var scroll := 0.0
var content_height := 0.0
var viewport := Rect2()
var body_text: Array=[]
var body_commands: Array=[]
var textures := {}
var pointer := -2
var start := Vector2.ZERO
var last := Vector2.ZERO
var dragged := false
var native_at := -1000
const HOME_ICONS := ["fishing","equipment","pond","village","growth","alchemy","soldier","exploration"]
const SUBTITLES := ["기본 조작","장착·강화","재고·지역","마을 시설","손질·수익","어혼 조합","병사 편성","탐험 보상"]
const INK := Color("513b29")
const PAPER := Color("fff1d5")
const TEAL := Color("08646b")
var text_boxes: Array=[]
const COVERS := [Color("2c5a78"),Color("8a5a2c"),Color("2f6a4c"),Color("a0402c"),Color("b07a20"),Color("5f3f80"),Color("34506e"),Color("5a4a3a")]      # 책 여덟 권의 가죽 빛깔
var glide = preload("res://addons/reservoir/glide.gd").new()
var last_t := 0.0
var flip_t := -10.0      # 책장이 넘어가기 시작한 때
var flip_side := 1.0
var turned := false      # 방금 다른 쪽으로 넘어갔다

func draw_button(m) -> void:
	button = Rect2(96, m.get_viewport_rect().size.y-m.bot_pad-100, 34, 32)
	m._ui_texture_rect(preload("res://art/guide64/box.png"),button)
	m._ui_texture_rect(preload("res://art/guide64/book.png"),Rect2(button.position+Vector2(5,4),Vector2(24,24)))
	m._text("가이드",button.position+Vector2(17,41),8,Color("fff0d1"),true,42,true)

func content(m) -> Array:
	match "%d:%d" % [tab, topic]:
		"0:0": return ["찌가 완전히 잠긴 뒤 0.5초 안에 탭하면 분홍 구간이 2배로 넓어지고 양끝에서 불꽃이 팡 터져요.", "훅 게이지의 별이 중앙에 오면 탭!", "싸울 때 누르면 감고, 떼면 풀어요.", "돌진 전 웅크리면 미리 손을 떼요.", "점프 중에는 떼고 착수할 때 탭!", "자세한 동작: 설정 → 몸짓 도감"]
		"0:1": return ["별은 어종군, 등급은 희귀도예요.", "등급: 노멀 → 레어 → 유니크", "→ 전설 → 신화", "파츠를 순서대로 장착하면", "더 높은 별의 입질이 열려요.", "미끼와 어장 재고도 영향을 줘요.", "낚시터 왼쪽 메뉴 옆 미끼 버튼에서 보유 미끼를 골라요.", "캐스팅 전에 변경할 수 있고, 소진 시 다른 미끼를 자동 사용하지 않아요.", "빈 바늘도 직접 선택할 수 있어요.", "분홍 구간에서 탭하면 PERFECT! 튜토리얼 이후에는 20% 확률로 한 등급 올라요. 신화가 최고 등급이에요.", "파이팅 게이지 옆 글자는 물고기의 등급이에요.", "R 레어 · 청록 물결과 물방울", "U 유니크 · 보랏빛 결정 조각과 번개", "L 전설 · 황금 불길과 불티", "M 신화 · 오로라 자락과 도는 별"]
		"0:2": return ["잡으면 판에 올려 길이를 재요.", "판 아래 찌 여섯 개는 크기 관문이에요. 줄자가 지나가면 불이 켜져요.", "치어 → 소형 → 보통 → 대형", "→ 월척 → 대물 → 괴물", "붉은 점선은 그 어종의 지난 기록이에요. 넘으면 최대어가 돼요.", "클수록 무겁고 비싸게 팔려요.", "재는 화면과 결과 카드는 눌러서 넘길 수 있어요."]
		"1:0": return ["찌 장착: ★2 어종군 입질 해금", "찌 + 바늘: ★3 해금", "찌 + 바늘 + 줄: ★4 해금", "앞 단계 파츠도 장착해야 해요.", "릴은 주인 낚시를 위한 마지막 파츠예요.", "모든 지역 파츠 장착 후 주인 게이지를 채워요.", "별 해금과 희귀 등급은 별개예요."]
		"1:1": return ["가방에서 장착·해제할 수 있어요.", "장착한 장비는 먼저 해제해야 팔려요.", "물고기가 든 보관함은 비워 주세요.", "판매한 낚싯대의 강화는 초기화돼요.", "다시 구매할 수 있지만 강화는 복구 안 돼요."]
		"1:2":
			var e = m.V.enhancement
			return ["대장간에서 비늘과 비늘조각으로 강화해요.", "현재 낚싯대 강화: +%d" % m.forge_lv, "다음 비용: %d 비늘 / %d 비늘조각" % [e.cost(m.forge_lv, m.rod_lv), e.soul_cost(m.rod_lv, m.forge_lv)], "성공률: %.0f%%" % (e.chance(m.rod_lv, m.forge_lv)*100), "낚싯대별 강화 한도가 있어요.", "높은 단계는 실패 시 하락할 수 있어요.", "보호권 사용 여부를 확인하세요."]
		"2:0": return ["현재 재고: %d / %d마리" % [floori(m.pond_stock), m.pond_max()], "시간당 회복: %d마리" % m.pond_recovery(), "낚시를 던질 때 재고를 사용해요.", "재고가 적으면 높은 별 입질이 줄어요.", "어장이 1마리 미만이면 낚시할 수 없어요.", "1마리 이상 회복되면 다시 던질 수 있어요.", "마지막 1마리로 시작한 낚시는 계속돼요."]
		"2:1": return ["어장 확장: 최대 재고가 늘어요.", "회복 강화: 시간당 회복이 늘어요.", "현재 최대: %d마리" % m.pond_max(), "현재 회복: 시간당 %d마리" % m.pond_recovery(), "쉬는 동안에도 재고가 회복돼요.", "회복 계산은 최대 8시간이에요.", "낚시터마다 시설을 2단계 더 강화해요.", "기존 초과 재고는 잔여량으로 보존돼요."]
		"2:2": return ["동네 저수지부터 우주 바다까지 낚시터가 6곳 있어요.", "메뉴 → 낚시터에서 이동해요.", "어류 박물관의 지역 메인 번들을 완료하면 자격증과 다음 지역의 구매 자격을 얻어요.", "새 지역은 상점에서 비늘로 해금해요.", "낚시터는 순서대로만 열 수 있어요.", "지역별 장비와 번들 조건을 확인하세요."]
		"3:0": return ["배 강화 %d / 8" % m.boat_lv, "한 번에 %d명 / %.0f초마다 입항" % [m.V.capacity(m), m.V.interval(m)], "수족관 수익 배수: ×%.2f" % m.V.multiplier(m), "선착장에서 배를 업그레이드해요.", "저수지·계곡은 각각 2회 강화해요.", "타일바다부터 각각 1회, 총 8단계예요.", "방문객 수와 입항 간격이 개선돼요."]
		"3:1": return ["어시장: 물고기를 팔고, 손질해서 비늘조각을 얻어요. 판 물고기는 재구매 칸에서 되찾아요.", "낚시점: 장비와 미끼, 어혼 주머니를 사고 안 쓰는 장비를 팔아요.", "대장간: 낚싯대를 사고 강화해요. 포획 로봇도 여기서 만들어요.", "수족관: 물고기를 넣어 두면 방문객이 비늘을 내요.", "어류 박물관: 번들에 물고기를 등록하고 자격증을 받아요.", "마을 회관: 어장 규모와 회복을 키워요.", "선착장: 배를 키워 방문객을 더 많이, 더 자주 태워 와요.", "펫 오두막: 펫을 뽑고 진주를 캐요.", "가게 위쪽 칸을 누르면 하는 일이 바뀌어요. 가게 주인을 누르면 한마디 해 줘요.", "마을을 좌우로 밀어 둘러보세요."]
		"3:2": return ["마을 아래 메뉴 옆 봉투가 우편함이에요.", "카드 요약을 보고 상세 보기로 원문을 읽어요.", "읽지 않은 우편이 있으면 빨간 점이 보여요.", "읽음·삭제 상태는 저장돼요.", "삭제한 우편이 다시 생기지 않아요."]
		"3:3": return ["내 펫 탭에서 일할 펫을 최대 3마리까지 고르세요. 펫마다 조개를 하나씩 맡아요.", "일하는 펫이 시간당 진주를 캐고, 12시간치까지 상자에 쌓여요. 진주 받기로 가져가요.", "왕관이 붙은 대표 펫 1마리의 능력만 적용돼요. 대표는 보관함에서 펫을 눌러 정해요.", "뽑기 탭은 진주 10개로 한 번, 100개로 열 번 뽑아요. SS 이상이 안 나오면 100번째는 SS 확정이에요.", "겹친 펫은 보관함에서 분해해 조각으로 바꿔요. 처음 얻은 1마리는 분해할 수 없어요.", "도면 탭에서는 조각과 진주로 A 등급 이상 펫을 골라 만들어요."]
		"4:0": return ["어시장에서 손질하면 비늘조각을 얻어요.", "비늘조각은 낚싯대 강화에 사용해요.", "병사 연성용 속성 어혼과는 다른 재료예요.", "물고기의 별과 희귀 등급에 따라", "얻는 비늘조각의 수가 달라져요.", "손질할 물고기와 수족관에 둘 물고기를", "나눠서 선택해 보세요."]
		"4:1": return ["현재 수족관: %d / %d마리" % [m.aqua_count(), m.aqua_capacity()], "예상 수익: 시간당 %.1f 비늘" % (m.aqua_rate()*60), "물고기의 판매가와 마을 배수가", "수익에 반영돼요.", "수족관을 확장하면 더 넣을 수 있어요.", "낚시터마다 2단계씩 확장할 수 있어요.", "박물관 기록과 수족관 수익은 별개예요."]
		"4:2": return ["수족관에 물고기를 넣어 두세요.", "다시 접속하면 쉬는 동안의 수익을", "자동으로 받고 안내를 볼 수 있어요.", "오프라인 계산은 최대 %d시간이에요." % m.AQUARIUM_OFFLINE_HOURS, "현재 예상: 시간당 %.1f 비늘" % (m.aqua_rate()*60), "적은 금액은 정수로 계산돼요."]
		"4:3": return ["진주는 비늘과 따로 쓰는 재화예요.", "★3·★4 물고기를 낚으면 가끔 진주가 나와요. 탐험 3장부터와 퀘스트에서도 진주를 받아요.", "마을 펫 오두막에서 펫이 일하면 시간당 진주가 쌓여요. 오두막에서 진주 받기를 눌러 가져가요.", "주인 번들 보상과 우편 선물로도 받을 수 있어요.", "펫 뽑기는 1회에 10개, 10회에 100개를 써요.", "대장간 하락 보호권 1장은 진주 1개예요.", "펫 도면 제작과 병사 각성에도 진주가 들어가요."]
		"0:3": return ["해당 지역의 찌·바늘·줄·릴을 모두 장착해야 주인 게이지가 쌓여요.", "포획 성공: 노멀·레어 +1%, 유니크 +2%, 전설 +3%, 신화 +5%예요.", "100%가 되면 다음 GREAT 이상 챔질에서 주인이 등장해요.", "캐스팅이나 입질을 놓친 것으로 게이지가 줄지는 않아요.", "주인을 잡으면 0%, 전투에서 놓치면 70%가 돼요. 게이지는 지역마다 따로예요.", "싸울 때 위쪽 긴 칸이 주인의 남은 힘이에요. 분노해도 풍경만 거칠어져요."]
		"0:4": return ["글자 위의 흰 칸이 금색 끝에 닿을 때 손을 바꾸면 EXCELLENT예요.", "판정이 쌓이면 게이지 아래 기세 여섯 칸이 차고, 감는 힘이 세져요.", "기세가 가득 차면 물고기가 지쳐요. 마구 두드리면 크게 끌려와요.", "틀리면 기세가 두 칸 줄어요.", "잡고 나면 솜씨 S·A·B·C가 나오고, B부터 비늘 보너스를 받아요.", "훅 게이지의 PERFECT 챔질과는 별개예요."]
		"0:5": return ["물고기가 번쩍이면 곧 움직인다는 신호예요. 글자 위 점 세 개는 몸짓의 단계예요.", "빨강은 떼기, 라임은 감기, 파랑은 탭, 보라는 지켜보기예요.", "게이지 위 안내판이 지금 손이 할 일을 알려 줘요.", "번개 표시는 급당김 경고예요. 다 차기 전에 손을 떼요.", "보라색으로 번쩍이면 속임수거나 분신이에요. 바로 떼지 말고 살펴요.", "만난 몸짓과 단계는 설정의 몸짓 도감에서 다시 배울 수 있어요."]
		"0:6": return ["낚시터를 옮길 때마다 새 몸짓이 나와요. 앞에서 배운 몸짓도 계속 나와요.", "만난 몸짓은 설정의 몸짓 도감에 모여요.", "몸짓마다 1·2·3단계가 있어요.", "뒤쪽 낚시터일수록, 전설·신화·주인일수록 높은 단계로 와요.", "안내판 위의 점 세 개가 지금 단계예요.", "높은 단계는 전조가 짧고 몸짓이 이어져요.", "처음 만난 단계는 도감의 숫자 칸에서 다시 볼 수 있어요."]
		"0:7": return ["낚시터 오른쪽 위의 작은 표가 지금 날씨와 다음 이벤트예요.", "표를 누르면 영향과 남은 시간을 볼 수 있어요.", "비: 입질이 조금 느린 대신 귀한 등급이 잘 와요.", "강풍: 물고기가 조금 거친 대신 높은 별이 잘 와요.", "폭풍우: 비와 강풍이 함께 와요.", "저수지 · 댐 방류: 입질이 훨씬 빨라져요.", "계곡 · 폭포 뒤집힘: 귀한 등급이 잘 나와요.", "타일 바다 · 신전의 축복: 잡을 때마다 비늘을 25% 더 받아요.", "균열 해역 · 균열 개방: 다른 낚시터 물고기가 섞여 물고, 잡으면 진주도 받아요.", "심해 사무실 · 정전: 높은 별이 잘 나와요.", "우주 바다 · 일식: 전설과 신화가 잘 나와요.", "날씨는 5분마다, 이벤트는 낚시터마다 12분에 한 번 75초 동안 와요.", "낚시터 고르는 화면에서 여섯 곳의 날씨와 이벤트를 미리 볼 수 있어요."]
		"0:8": return twist_lines(m)
		"2:3": return ["우주 바다의 주인을 한 번 잡으면 낚시터 맨 끝에 노란 문이 나타나요.", "낚시터 화면을 끝까지 넘겨 들어가요.", "물고기를 잡을 때마다 문 게이지가 차요. 별과 등급이 높을수록 많이 차요.", "100%가 되면 문이 열려 다음 층으로 내려가요. 내려갈수록 물고기가 세져요.", "겨루다 놓치면 불이 하나 꺼져요. 불 세 개가 모두 꺼지면 마지막 안전지대 아래부터 다시 내려가요.", "5층마다 층 주인이 문을 지켜요. 잡아야 문이 열려요.", "층 주인을 잡은 곳은 안전지대가 되고 불이 모두 켜져요.", "힘·줄·챔질·행운을 비늘로 올려요. 힘과 줄은 끝없이 올릴 수 있어요.", "백룸에서는 진주와 어혼 주머니가 나오지 않아요."]
		"3:4": return ["메인: 낚시터와 탐험이 열릴 때마다 새 과제가 나와요.", "일일: 날마다 3개, 모두 끝내면 진주 6개와 다이아 5개를 더 받아요.", "주간: 7일마다 4개, 모두 끝내면 진주 25개와 다이아 20개를 더 받아요.", "마을 아래 퀘스트 버튼에 빨간 점이 뜨면 받을 보상이 있어요.", "하는 일은 저절로 세어지니 보상만 받으면 돼요."]
		"2:4": return ["타일 바다에서 낚시하면 왼쪽 위 이름표의 게이지가 차요. 가득 차면 문지기가 물어요.", "문지기를 잡으면 침식 지대가 열려요. 침식 지대에서 한 번 더 잡으면 오류 구역이 열려요.", "이름표를 누르면 구역을 옮겨요. 한 번 연 구역은 언제든 오갈 수 있어요.", "문지기를 놓치면 게이지가 조금 줄어요.", "침식 지대: 물고기가 ★2부터 나와요. 값은 평균 1.5배예요.", "오류 구역: 물고기가 ★3부터 나와요. 값은 평균 2배예요.", "게이지가 한 칸 찰 때마다 새 물고기가 다섯 종쯤 섞여 나와요.", "도감은 따로 모아요. 침식 20종을 다 모으면 진주 40개, 오류 20종은 80개를 받아요.", "오류 몸짓: 몸이 멈춘 동안 감고, 깨지며 튈 때 떼요.", "오류 구역에서는 포획 로봇이 움직이지 않아요."]
		"2:5": return ["심해 사무실에서 낚시하면 왼쪽 위 이름표의 게이지가 차요. 가득 차면 문지기 산갈치가 물어요.", "산갈치를 잡으면 정전 구역이, 정전 구역의 문지기까지 잡으면 해구가 열려요.", "이름표를 누르면 구역을 옮겨요. 문지기를 놓치면 게이지가 조금 줄어요.", "정전 구역: 불이 모두 나가 랜턴 둘레만 보여요. 야광 물고기 20종이 ★2부터 나오고, 값은 평균 2배예요.", "물기 전에 다가오는 불빛 색이 별이에요. 초록 ★2, 노랑 ★3, 분홍 ★4", "해구: 바닥이 무너진 절벽이에요. 거대 물고기 20종이 ★3부터 나오고, 값은 평균 3배예요.", "거대 물고기는 너무 커서 물기 전에는 몸의 일부만 보여요. 물면 화면이 크게 기울어요.", "해구에서는 수압 때문에 포획 로봇이 멈춰요.", "게이지가 한 칸 찰 때마다 새 물고기가 다섯 종쯤 섞여 나와요. 도감 20종을 다 모으면 진주를 받아요. 정전 구역 80개, 해구 160개"]
		"2:6": return ["균열 해역에서 낚시하면 왼쪽 위 이름표의 게이지가 차요. 가득 차면 문지기 차원창 청새치가 물어요.", "청새치를 잡으면 태고의 바다가, 그곳의 문지기 화석 상어까지 잡으면 멈춘 미래가 열려요.", "이름표를 누르면 구역을 옮겨요. 문지기를 놓치면 게이지가 조금 줄어요.", "태고의 바다: 등대가 서기 훨씬 전, 화산이 살아 있던 바다예요. 뼈만 남은 화석 물고기 20종이 ★2부터 나오고, 값은 평균 1.5배예요.", "물고기가 물면 화산이 터져요.", "멈춘 미래: 물에 잠긴 도시예요. 시계가 부서져 비도 번개도 공중에 멈춰 있어요. 기계 물고기 20종이 ★3부터 나오고, 값은 평균 2배예요.", "물고기가 물면 멈췄던 시간이 한 칸 흘러요.", "멈춘 미래에서는 포획 로봇도 멈춰요.", "게이지가 한 칸 찰 때마다 새 물고기가 다섯 종쯤 섞여 나와요. 도감 20종을 다 모으면 진주를 받아요. 태고의 바다 60개, 멈춘 미래 120개"]
		"3:5": return ["대장간의 포획 로봇 탭에서 1000비늘로 만들어요.", "켜 두면 게임을 하는 동안 물고기를 대신 잡아요. 어디에 있든 계속 일해요.", "속도: 한 시간에 잡는 수가 늘어요.", "보관: 담아 두는 수가 늘어요.", "정밀: 높은 별과 등급이 나와요.", "대물 탐지기: 더 큰 물고기를 잡아요.", "보관함이 차면 멈춰요. 들러서 비워 주세요.", "낚시터 자격증을 얻을수록 더 높은 단계로 강화할 수 있어요."]
		"3:6": return ["마을 아래 패스 버튼에서 열어요. 28일이 한 시즌이고, 100점마다 한 칸씩 50칸까지 올라요.", "공짜 줄은 누구나 받아요. 금색 줄은 플레이 스토어에 나올 때 열려요.", "일일 퀘스트: 하나에 20점, 세 개를 모두 끝내면 40점 더", "주간 퀘스트: 하나에 100점, 네 개를 모두 끝내면 100점 더", "물고기: 한 마리에 1점, 하루 100점까지", "광고 보상: 하루 두 번, 30점씩", "받을 칸이 있으면 패스 버튼에 빨간 점이 떠요.", "50칸을 넘기면 200점마다 진주 5개를 더 받아요.", "시즌이 끝나면 점수와 칸이 처음으로 돌아가요. 못 받은 보상은 새 시즌에 한꺼번에 드려요."]
		"3:7": return ["마을 아래 상점 버튼에서 열어요.", "오늘의 공짜 상자에서 펫 조각 5개와 미끼 3개를 하루에 한 번 받아요.", "다른 상품과 다이아 충전은 플레이 스토어에 나올 때 열려요. 지금은 값과 내용만 볼 수 있어요.", "다이아 장비 칸에서는 모은 다이아로 장비를 사요."]
		"3:8": return ["광고 표가 붙은 버튼을 누르면 보상을 받아요. 누르지 않으면 광고는 나오지 않아요.", "지금은 시험 중이라 영상 대신 5초만 기다리면 돼요.", "자리마다 하루 횟수가 있고, 모두 합쳐 하루 10번까지예요. 날이 바뀌면 다시 채워져요.", "중간에 그만두면 보상은 없고 횟수도 줄지 않아요.", "낚시터: 빈 어장 채우기, 가득 찬 보관통 팔기, 떨어진 미끼, 놓친 ★3 이상 다시 걸기, 보물상자 하나 더, 이벤트 75초 더", "마을: 강화 하락 되돌리기, 공짜 펫 뽑기, 진주밭 2시간 치, 단체 손님 배, 일일 퀘스트 바꾸기, 공짜 상자, 패스 점수", "탐험: 다시 돈 방의 보상 2배, 힘 10% 올려 다시 도전, 바로 회복", "그 밖에: 쉬는 동안 번 비늘 절반 더, 노란 문에서 등불 1개로 이어 하기"]
		"3:9": return ["캐시 상점의 다이아 장비 칸에서 사요. 한 번 사면 계속 쓰고, 카드의 켬·끔으로 쉬게 할 수 있어요.", "다이아는 일일 퀘스트를 다 깨면 5개, 주간을 다 깨면 20개 받아요.", "두 번째 낚싯대: 만나 본 ★1·★2 물고기가 물면 방울이 울려요. 눌러서 건져요. 어장 물고기를 한 마리 써요.", "가게 가방: 미끼 칸 옆의 가방을 누르면 가게 여덟 곳이 떠요. 가게를 닫으면 낚시터로 돌아와요.", "대형 아이스박스: 보관통이 두 배로 커져요. 산 뒤에는 끌 수 없어요.", "어군탐지기: 던지면 ★ 수와 새 물고기인지가 떠요. 주인이 올 차례면 ???로 보여요.", "전동릴: 손을 떼고 있으면 감기고 누르면 멈춰요. 톡톡·탭·연타 몸짓은 보통 때처럼 눌러요."]
		"5:3": return ["3성이면서 +3인 병사는 각성할 수 있어요.", "연성 → 병사에서 병사를 골라 진행해요.", "각성 1단계: 능력치 1.25배", "각성 2단계: 능력치 1.5배", "초월: 능력치 2배", "진주와 비늘이 들어가요. 단계가 오를수록 많이 들어가요.", "초월에는 주인의 혼 3개가 더 필요해요. 주인 물고기를 손질하면 얻어요.", "단계마다 겉모습이 달라지고, 탐험 5·6장은 각성한 병사를 기준으로 만들었어요."]
		"7:3": return ["탐험은 6장까지 있고, 한 장은 10방이에요.", "앞 방을 깨면 다음 방이 열려요. 3·5·7·10번째 방에는 보스가 있어요.", "노선 화면에 방마다 권장 성장이 보여요. 초록이면 충분하고, 빨강이면 병사를 더 키워요.", "처음 깬 방은 비늘과 어혼 주머니를 넉넉히 줘요.", "3장부터는 처음과 반복 모두 진주도 줘요.", "보스는 어혼 주머니를 더 떨어뜨리기도 해요."]
		"5:0": return ["물·전기·독·빛·어둠, 다섯 속성 어혼으로 병사를 만들어요.", "낚시 포획 성공 시 어혼 주머니를 얻을 수 있어요.", "낚시 상점에서 주머니를 구매할 수도 있어요.", "가방 → 인벤토리 → 어혼 주머니 → 열기를 눌러요.", "1개 열기 또는 모두 열기를 선택해요.", "주머니 1개는 무작위 어혼 1개예요. 각 속성 확률은 20%예요.", "탐험의 첫 완료 보상과 일부 보스 보상에서도 주머니를 얻어요."]
		"5:1": return ["메뉴 → 연성 → 어혼 연성에서 만들어요.", "아래 어혼 병을 눌러 두 재료를 정해요. 위에 뜬 어혼을 누르면 그 자리를 바꿀 수 있어요.", "같은 속성 두 개도 사용할 수 있어요.", "두 어혼의 조합으로 병사 종류가 정해져요. 재료 순서는 상관없어요.", "처음 만드는 병사는 물음표로 보여요. 발견한 병사는 미리 볼 수 있어요.", "연성 한 번에 어혼 2개를 사용하고 1성 병사 한 마리를 얻어요.", "병사는 최대 60마리까지 보유해요."]
		"5:2": return ["연성 → 병사 합성에서 병사 두 마리를 선택해요.", "같은 별이며 둘 다 +3인 병사끼리 합성할 수 있어요.", "1성 둘은 2성으로, 2성 둘은 3성으로 합성돼요.", "재료 병사는 소모돼요. 확인창에서 후보 병사와 어혼·비늘 비용을 먼저 확인하세요.", "부모의 개체값 두 가지와 새 개체값 중 하나를 선택해요.", "아끼는 병사는 잠가 두면 합성에서 보호돼요.", "탐험 중에는 병사 합성을 할 수 없어요."]
		"6:0": return ["탐험 → 병사 배치에서 3마리를 편성해요.", "위쪽 무대는 왼쪽부터 뒤·중간·앞이에요.", "공격·방어·지원은 역할이고, 앞·중간·뒤는 자리예요.", "살아 있는 병사는 각자 공격해요. 지원 병사도 공격해요.", "적은 앞 병사부터 때려요. 앞에는 잘 버티는 병사를 세워요.", "병사 위의 ×를 누르면 바로 빠져요. 병사를 끌면 자리가 바뀌어요."]
		"6:1": return ["병사 강화는 비늘과 해당 속성 어혼을 사용해요.", "강화는 +3까지예요. 현재·다음 능력치와 비용을 확인하세요.", "별, 강화 단계, 개체값, 3성 희귀도가 능력치에 영향을 줘요.", "3성 합성 결과는 레어 75%·유니크 20%·전설 5%예요.", "유니크는 능력치 +4%, 전설은 +8% 보너스예요.", "탐험 중에는 병사 강화를 할 수 없어요."]
		"6:2": return ["방어 병사가 몇 명인지에 따라 팀의 대형이 정해져요.", "방어 한 명: 기본 대형이에요. 어느 병사와도 잘 맞아요.", "방어 없음: 적에게 받는 피해가 줄어요. 공격 병사가 많을수록 더 줄어요.", "방어 둘이나 셋: 팀 전체의 공격력이 올라요. 공격 병사가 적을수록 더 올라요.", "지금 대형과 효과는 병사 배치 화면 맨 위에 보여요.", "앞 병사가 금방 쓰러지면 방어나 회복을, 시간이 오래 걸리면 공격이나 약화를 넣어 보세요.", "같은 효과는 겹치지 않으니 서로 다른 효과를 모아 보세요."]
		"7:0": return ["메뉴 → 탐험에서 노선을 고르고 병사 3마리를 보내요.", "탐험 중 낚시를 계속할 수 있어요.", "낚시터에서는 한 줄로 단계와 진행률을 보고, 누르면 탐험 화면을 열어요.", "성공·실패 결과 카드에서 보상과 처치 기록을 확인해요.", "보상 수령 또는 실패 확인 뒤 병사 배치로 돌아가요.", "실패 시 결과 카드에 표시된 실제 보상을 확인하세요.", "3장부터는 이미 깬 방을 다시 돌고 나면 병사들이 5분 쉬어요.", "아직 못 깬 방과 1·2장은 30초만 쉬면 다시 떠날 수 있어요."]
		"7:1": return ["병사 카드에는 체력과 기술이 보여요. 기술 그림이 다 밝아지면 저절로 써요.", "체력 막대 위의 하늘색 줄은 보호막이에요.", "흰 숫자는 보통 공격, 색이 있는 숫자는 기술 피해예요.", "빨간 숫자는 우리 병사가 받은 피해예요.", "초록은 회복, 파랑은 보호막이에요.", "위쪽 이름표에서 적의 체력을 볼 수 있어요."]
		"7:2": return ["기술은 별마다 하나씩이에요. 별이 오르면 새 기술로 바뀌어요.", "위력은 그 병사의 공격력·체력·방어력을 따라 커져요.", "적의 공격력이나 방어력을 깎는 기술은 40%까지 깎고, 겹치지 않아요.", "보스는 세 번 때린 뒤 힘을 모아요. 강공 준비! 글자가 떠요.", "힘을 다 모으면 강공으로 우리 셋을 모두 때려요. 앞 병사가 가장 아파요.", "힘을 모으는 동안 기절시키면 강공이 끊겨요.", "보호막과 피해 감소로 버틸 수도 있어요."]
	return []
## 겪어 본 일만 이름이 보인다. 아직 못 본 것은 물음표로 남겨 둔다
func twist_lines(m) -> Array:
	var seen: Dictionary=m.TUT.get("twists",{});var out:=["아주 가끔, 겨루는 도중에 뜻밖의 일이 벌어져요. 화면이 다가가며 느려지면 구경하세요.","벌어지는 동안에는 줄이 끊어지거나 바늘이 빠지지 않아요."]
	for k in m.twist.NAME: out.append("%s %s (%d번 봄)" % [m.twist.NAME[k],m.twist.TELL[k],int(seen[k])] if seen.has(k) else "??? 아직 못 봤어요")
	return out+["한 판에 많아야 한 번이고, 어느 낚시터에서든 생겨요.","주인 낚시와 노란 문 안에서는 생기지 않아요."]
func open_home() -> void:
	opened=true;screen="home";scroll=0;page=0;pointer=-2;turned=false;flip_t=-10.0;glide.stop()
func icon(m,name: String,r: Rect2) -> void:
	var path: String="res://art/ui/guide_ac/"+name+".png"
	if not textures.has(name): textures[name]=load(path)
	var tex: Texture2D=textures[name]
	if tex==null: return
	var size: Vector2=tex.get_size()
	size*=minf(r.size.x/size.x,r.size.y/size.y)
	m._ui_texture_rect(tex,Rect2(r.get_center()-size/2,size))
func paragraph(m,value: String,pos: Vector2,width: float,size: int=10,col: Color=INK) -> float:
	var lines: Array[String]=preload("res://addons/reservoir/text_layout.gd").wrap(m,value,size,width)
	for i in lines.size():
		m._text(lines[i],pos+Vector2(0,i*(size+5)),size,col,false,width)
		text_boxes.append([Rect2(pos+Vector2(0,i*(size+5)-size),Vector2(width,size+5)),lines[i]])
	return float(lines.size()*(size+5))
func card(m,r: Rect2) -> void: Art.draw_art(m,"card",r)
func held(r: Rect2) -> bool: return pointer!=-2 and not dragged and r.has_point(last)
func row(m,r: Rect2,title: String,kind: String="") -> void:
	if held(r): r.position.y+=1
	card(m,r)
	if kind!="": icon(m,kind,Rect2(r.position+Vector2(7,5),Vector2(r.size.y-10,r.size.y-10)))
	var inset: float=r.size.y+4 if kind!="" else 13
	paragraph(m,title,r.position+Vector2(inset,r.size.y/2+4),r.size.x-inset-24,11)
	m.desk.chevron(m,Vector2(r.end.x-14,r.get_center().y),1.0)
## 가죽 표지 책 한 권
func cover(m,b: Rect2,i: int) -> void:
	if held(b): b.position.y+=1
	var c: Color=COVERS[i];var t: float=m.ui_clock
	m._ui_rect(Rect2(b.position+Vector2(2,4),b.size),Color(0.12,0.06,0.02,0.35));m._ui_rect(b,c.darkened(0.65));m.ui_commands.append(["mark",b])
	m._ui_rect(Rect2(b.position+Vector2(4,b.size.y-4),Vector2(b.size.x-5,3)),Color("e8d6aa"));m._ui_rect(Rect2(b.end.x-4,b.position.y+3,3,b.size.y-5),Color("f6e8c6"));for k in 2: m._ui_rect(Rect2(b.position+Vector2(4,b.size.y-3+k),Vector2(b.size.x-6,1)),Color("b89a68",0.6))      # 책배
	var q:=Rect2(b.position+Vector2(1,1),Vector2(b.size.x-5,b.size.y-5));m._ui_rect(q,c);m._ui_rect(Rect2(q.position,Vector2(q.size.x,1)),c.lightened(0.35));m._ui_rect(Rect2(q.position,Vector2(10,q.size.y)),c.darkened(0.28));m._ui_rect(Rect2(q.position+Vector2(10,0),Vector2(1,q.size.y)),c.darkened(0.5));m._ui_rect(Rect2(q.position+Vector2(11,0),Vector2(1,q.size.y)),c.lightened(0.18))
	for y in [6.0,10.0,q.size.y-11.0,q.size.y-7.0]: m._ui_rect(Rect2(q.position+Vector2(1,y),Vector2(8,1)),Color("e8c768"))      # 책등의 금줄
	var f:=Rect2(q.position+Vector2(15,4),q.size-Vector2(19,8));m._ui_rect(f,Color("e8c768",0.85),false,1.0)
	for k in 4:      # 금 귀퉁이
		var at:=Vector2(f.position.x-1 if k%2==0 else f.end.x-5,f.position.y-1 if k<2 else f.end.y-5);m._ui_rect(Rect2(at,Vector2(6,6)),Color("8a5a14"));m._ui_rect(Rect2(at+Vector2.ONE,Vector2(4,4)),Color("fbe08a"))
	var tall:=b.size.y>=78.0;var bob:=roundf(sin(t*1.8+i*0.8)*1.3)
	var mid:=f.get_center().x if tall else f.position.x+23.0;var s:=clampf(f.size.y-36.0,30.0,50.0) if tall else minf(38.0,f.size.y-8.0);var top:=f.position.y+3.0 if tall else f.get_center().y-s*0.5
	m._ui_texture_rect(m.desk.sheet("glow"),Rect2(Vector2(mid-s*0.75,top-s*0.25),Vector2(s*1.5,s*1.5)),false,Color(1,0.93,0.72,0.55));icon(m,HOME_ICONS[i],Rect2(mid-s*0.5,top+bob,s,s))
	if tall:
		var pl:=Rect2(f.position.x+4,f.end.y-31,f.size.x-8,28);m._ui_rect(pl,c.darkened(0.5));m._ui_rect(pl.grow(-1),Color("fbeecb"));m._text(TABS[i],Vector2(mid,pl.position.y+12),12,INK,true,pl.size.x);m._text(SUBTITLES[i],Vector2(mid,pl.position.y+22),8,Color("7d654d"),true,pl.size.x)
	else: m._text(TABS[i],Vector2(f.position.x+45,f.get_center().y),11,Color("fff0d1"),false,48);m._text(SUBTITLES[i],Vector2(f.position.x+45,f.get_center().y+13),8,Color("e8d6aa"),false,50)
	Stage.glint(m,b,fposmod(t*0.55-i*0.16,3.0)/0.32,Color(1,1,0.9,0.28))
func draw(m,h: float) -> void:
	m.text_items.clear();text_boxes.clear();var t: float=m.ui_clock
	var r: Rect2=m.desk.panel_for(m,h,"guide","낚시월드 길잡이" if screen=="home" else TABS[tab],524.0,0.0,screen!="home")
	rects={"close":m.desk.close_rect,"tabs":[],"topics":[],"links":[]}
	if screen!="home": rects.back=m.desk.back_rect
	if turned:
		turned=false;flip_t=t;m.audio_feedback.sound(m,"ui_page",-6.0,1.0 if flip_side>0.0 else 0.88)
		if screen!="home": m.desk.talk(m,screen);m.desk.say_t=t
	viewport=Rect2(r.position+Vector2(11,48),Vector2(232,r.size.y-58))
	if screen=="home":
		var lamp:=0.55+0.1*sin(t*6.0)+0.05*sin(t*13.0);m._ui_texture_rect(m.desk.sheet("glow"),Rect2(r.position+Vector2(6,43),Vector2(48,48)),false,Color(1.0,0.8,0.4,lamp));icon(m,"lantern",Rect2(r.position+Vector2(17,50),Vector2(26,31)))
		paragraph(m,"무엇이 궁금한가요?",r.position+Vector2(50,64),176,13);paragraph(m,"책을 고르면 짧게 알려 드려요",r.position+Vector2(50,80),176,9,Color("7d654d"))
		var rh: float=floorf((r.size.y-140)/4)
		for i in 8:
			var b:=Rect2(r.position+Vector2(12+(i%2)*117,91+(i/2)*rh),Vector2(113,rh-6));cover(m,b,i);rects.tabs.append(b)
		var quick:=Rect2(r.position.x+12,r.end.y-47,230,36);if held(quick): quick.position.y+=1
		Art.draw_art(m,"button",quick);icon(m,"book",Rect2(quick.position+Vector2(9,7+roundf(sin(t*2.4))),Vector2(22,22)));m._text("처음이라면? 기본 조작부터",quick.get_center()+Vector2(4,4),12,Color("fff0d1"),true,176);m.desk.chevron(m,Vector2(quick.end.x-15,quick.get_center().y),1.0,Color("fff0d1"));m.desk.gleams.append(quick);rects.quick=quick
		_flip(m);last_t=t;return
	if pointer==-2 and glide.v!=0.0: scroll=clampf(scroll+glide.step(clampf(t-last_t,0.0,0.05)),0,maximum())
	last_t=t
	var old_text: Array=m.text_items;var old_commands: Array=m.ui_commands;m.text_items=[];m.ui_commands=[]
	var y: float=viewport.position.y+8-roundf(scroll)
	if screen=="topics":y=draw_topics(m,y)
	elif tab==0 and topic==0:y=draw_basics(m,y)
	elif tab==0 and topic==1:y=draw_stars(m,y)
	else:y=draw_article(m,y)
	content_height=y+roundf(scroll)-viewport.position.y+8
	scroll=clampf(scroll,0,maximum())
	body_text=m.text_items;body_commands=m.ui_commands;m.text_items=old_text;m.ui_commands=old_commands
	m.ui_commands.append(["clip_group",viewport,body_commands,body_text])
	if maximum()>0:
		var track:=Rect2(r.end.x-9,viewport.position.y+2,3,viewport.size.y-4);m._ui_rect(track,Color("7a5236",0.22))
		var thumb: float=maxf(18,track.size.y*viewport.size.y/content_height)
		m._ui_rect(Rect2(track.position+Vector2(0,roundf((track.size.y-thumb)*scroll/maximum())),Vector2(3,thumb)),Color("7a5236",1.0 if pointer!=-2 or glide.v!=0.0 else 0.62))
	_flip(m)
## 책장 넘기기: 앞쪽 종이가 책등 쪽으로 접히며 새 글이 드러난다
func _flip(m) -> void:
	var k: float=(m.ui_clock-flip_t)/0.34;if k<0.0 or k>=1.0: return
	m.desk.above(m,func():
		var a:=Rect2(viewport.position-Vector2(3,2),viewport.size+Vector2(6,4));var e:=k*k*(3.0-2.0*k);var w:=a.size.x*(1.0-e);var lift:=sin(k*PI)*7.0;var x0:=a.position.x if flip_side>0.0 else a.end.x-w
		for i in 12: var s:=Rect2(x0+w+i*3 if flip_side>0.0 else x0-3-i*3,a.position.y,3,a.size.y);if s.position.x>=a.position.x and s.end.x<=a.end.x: m._ui_rect(s,Color(0.2,0.1,0.03,0.30*(1.0-i/12.0)*(1.0-k)))      # 드러난 쪽에 지는 그늘
		var n:=14
		for i in n:      # 휘어진 종이: 접히는 쪽으로 갈수록 어둡고 살짝 들린다
			var u0:=float(i)/n;var u:=u0 if flip_side>0.0 else 1.0-u0;var up:=roundf(lift*u*u);var strip:=Rect2(roundf(x0+w*u0),a.position.y-up,ceilf(w/n)+1.0,a.size.y+up*2.0)
			m._ui_rect(strip,Color("fff4d8").lerp(Color("a98a58"),0.12+0.55*pow(u,3.0)*sin(k*PI)+0.25*k))
			for l in 9: if l%4!=0: m._ui_rect(Rect2(strip.position.x,a.position.y+26+l*(a.size.y-50)/9.0-up*0.5,strip.size.x,2),Color("8a6a40",0.28))
		m._ui_rect(Rect2(roundf(x0+w-1 if flip_side>0.0 else x0),a.position.y-roundf(lift),1,a.size.y+roundf(lift)*2.0),Color("fffaea")))
## 한가운데 그림과 제목
func title(m,y: float,text: String,note: String="") -> float:
	var c:=Vector2(135,y+32);var t: float=m.ui_clock
	m._ui_texture_rect(m.desk.sheet("glow"),Rect2(c-Vector2(46,46),Vector2(92,92)),false,Color(1.0,0.86,0.5,0.75))
	for i in 5: var k:=fposmod(t*0.25+i*0.23,1.0);m._ui_rect(Rect2((c+Vector2(-34+i*17+sin(t*1.6+i)*3.0,24-k*54.0)).round(),Vector2.ONE*(1.0+i%2)),Color("d9a02c",0.8*sin(k*PI)))
	if tab==4 and topic==0 and screen=="article": m._ui_texture_rect(m.V.tool_icons.soul,Rect2(c-Vector2(25,25)+Vector2(0,roundf(sin(t*2.0)*1.5)),Vector2(50,50)))
	else: icon(m,HOME_ICONS[tab],Rect2(c-Vector2(30,30)+Vector2(0,roundf(sin(t*2.0)*1.5)),Vector2(60,60)))
	y+=82;m._text(text,Vector2(135,y),16,INK,true,216);var w: float=m._text_w(text,16)*0.5+10.0
	for s in [-1.0,1.0]: m._ui_rect(Rect2(135+s*w-(22 if s<0 else 0),y-5,22,1),Color("b8883c"));m._ui_rect(Rect2(135+s*(w+25)-1.5,y-6,3,3),Color("d9a02c"))
	if note!="": y+=16;m._text(note,Vector2(135,y),10,Color("7d654d"),true,216)
	return y+12
func draw_topics(m,y: float) -> float:
	y=title(m,y,TABS[tab]+" 도움말","궁금한 쪽을 펼쳐 보세요")+2
	for i in TOPICS[tab].size():
		var r:=Rect2(20,y,230,40);var b:=r;if held(r): b.position.y+=1
		card(m,b);var n:=Rect2(b.position+Vector2(9,9),Vector2(22,22));m._ui_rect(n,COVERS[tab].darkened(0.55));m._ui_rect(n.grow(-1),Color("e8c768"));m._ui_rect(n.grow(-2),COVERS[tab]);m._text(str(i+1),n.get_center()+Vector2(0,4),11,Color("fff0d1"),true,20)
		paragraph(m,TOPICS[tab][i],b.position+Vector2(41,24),160,12);m.desk.chevron(m,Vector2(b.end.x-14,b.get_center().y),1.0);rects.topics.append(r);y+=45
	return y
func article_footer(m,y: float) -> float:
	if tab==0 and topic!=0:
		var b:=Rect2(20,y,230,34);row(m,b,"기본 조작 보기","fishing");rects.links.append([b,"basics"]);y+=39
	var b:=Rect2(20,y,230,34);row(m,b,TABS[tab]+" 도움말 목록",HOME_ICONS[tab]);rects.links.append([b,"topics"]);return y+38
func draw_stars(m,y: float) -> float:
	var t: float=m.ui_clock;y=title(m,y,"별과 등급","서로 다른 두 가지 기준이에요")
	var r:=Rect2(20,y,230,178);card(m,r)
	m._text("★ 별 = 어종군",Vector2(34,y+24),14,TEAL,false,192)
	m._ui_texture_rect(m.desk.sheet("glow"),Rect2(90,y+26,90,62),false,Color(0.6,0.95,1.0,0.7));m._ui_fish(1,Rect2(94+roundf(sin(t*0.9)*8.0),y+38+roundf(sin(t*2.0)*2.0),78,41))
	m._text("★1 ~ ★5 어종군",Vector2(135,y+96),12,Color("a8641c"),true,190)
	paragraph(m,"어떤 어종이 입질할지 정해요",Vector2(35,y+114),200,11)
	m._ui_rect(Rect2(30,y+124,210,44),Color("b9d8c8"));m._ui_rect(Rect2(31,y+125,208,42),Color("e2f2e6"))
	for i in 3: m._ui_texture_rect(m.V.tool_icons[["float","hook","line"][i]],Rect2(36+i*23,y+134-roundf(maxf(0.0,sin(t*2.4-i*0.7))*2.0),22,22))
	paragraph(m,"지역 파츠를 차례로 장착",Vector2(110,y+142),124,9,TEAL)
	paragraph(m,"높은 별 입질이 열려요",Vector2(110,y+157),124,9,TEAL)
	y+=184
	r=Rect2(20,y,230,232);card(m,r)
	m._text("등급 = 희귀도",Vector2(34,y+25),14,TEAL,false,192)
	for i in 5:
		var x: float=30+(i%3)*71 if i<3 else 66+(i-3)*71
		var cy: float=y+36+(0 if i<3 else 74)
		var cell:=Rect2(x,cy,67,70);card(m,cell);m._ui_texture_rect(m.desk.sheet("glow"),Rect2(x+8,cy-1,51,51),false,Color(m.GRADE_C[i],0.55+0.2*sin(t*2.0+i)));icon(m,"gem%d"%i,Rect2(x+16,cy+5-roundf(maxf(0.0,sin(t*2.2-i*0.6))*2.0),36,40))
		m._text(m.GRADE_N[i],Vector2(x+33.5,cy+61),11,preload("res://addons/reservoir/codex_ui.gd").GRADE_INK[i],true,60);Stage.glint(m,cell,fposmod(t*0.6-i*0.18,2.4)/0.35,Color(1,1,1,0.4))
	paragraph(m,"같은 어종도 등급이 달라요",Vector2(35,y+199),200,11)
	m._ui_rect(Rect2(30,y+206,210,18),Color("e2f2e6"));m._text("미끼와 어장 재고도 영향을 줘요",Vector2(135,y+219),9,TEAL,true,200)
	y+=238
	y=draw_sections(m,y)
	return article_footer(m,y+2)

func draw_basics(m,y: float) -> float:
	var t: float=m.ui_clock;y=title(m,y,"이렇게 낚아요","그림으로 배우는 기본 조작")
	var art := ["bite","hook","reel","dash","land"]
	var titles := ["찌가 잠기면 탭!","별이 중앙에 오면 탭!","누르면 감고, 떼면 풀어요","돌진 전에는 손 떼기","착수하는 순간 탭!"]
	for i in 5:
		var words: String=str(content(m)[i]);var tall:=maxf(132.0,44.0+preload("res://addons/reservoir/text_layout.gd").wrap(m,words,11,128).size()*16.0+8.0);var r:=Rect2(20,y,230,tall);card(m,r);if i<4: for k in 3: m._ui_rect(Rect2(134,y+tall+k*2,2,1),Color("b8883c"))
		var n:=Rect2(30,y+9,22,22);m._ui_rect(n,Color("4a2c12"));m._ui_rect(n.grow(-1),Color("fbe08a"));m._ui_rect(n.grow(-2),Color("a0402c"));m._text(str(i+1),n.get_center()+Vector2(0,4),12,Color("fff1d5"),true,18)
		paragraph(m,titles[i],Vector2(59,y+25),180,12,TEAL)
		var pic:=Rect2(32,y+37,68,84);m._ui_rect(pic.grow(2),Color("4a2c12"));m._ui_rect(pic.grow(1),Color("d9a94a"));m._ui_rect(pic,Color("173a52"));icon(m,"lesson_"+art[i],pic);Stage.glint(m,pic.grow(3),fposmod(t*0.5-i*0.2,2.2)/0.3,Color(1,1,1,0.35))
		paragraph(m,words,Vector2(110,y+48),128,11)
		y+=tall+6
	var last_r:=Rect2(20,y,230,34);card(m,last_r);icon(m,"book",Rect2(29,y+7,20,20));y+=maxf(0.0,paragraph(m,str(content(m)[5]),Vector2(56,y+21),180,11)-16.0)+40
	return article_footer(m,y)
func draw_article(m,y: float) -> float:
	y=title(m,y,TOPICS[tab][topic]);y=draw_sections(m,y)
	return article_footer(m,y+2)
# Each range groups related original explanations; joining keeps old line breaks
# from splitting a sentence into separate UI boxes. No gameplay values are copied.
func section_specs() -> Array:
	match "%d:%d" % [tab,topic]:
		"0:1":return [["별과 희귀도",0,3],["높은 별을 만나려면",3,6],["미끼 고르기",6,9],["PERFECT 챔질",9,10],["파이팅 등급 읽기",10,11],["등급별 수중 효과",11,15,true]]
		"0:2":return [["길이 재기",0,4],["기록과 넘기기",4,7]]
		"0:3":return [["주인 게이지 쌓기",0,2],["주인 등장 조건",2,4],["도전 후 게이지",4,6]]
		"0:4":return [["판정 받는 법",0,3],["판정 보상",3,6]]
		"0:5":return [["표시 읽기",0,3],["색과 모양",3,6]]
		"0:6":return [["낚시터마다 다른 몸짓",0,2],["세 단계",2,5],["이어지는 몸짓",5,7]]
		"0:7":return [["날씨 읽기",0,2],["날씨가 주는 영향",2,5,true],["낚시터마다 하나씩 있는 이벤트",5,11,true],["이벤트가 오는 때",11,13]]
		"0:8":return [["겨루는 도중에 생기는 일",0,2],["무슨 일이 있을까요",2,9,true],["알아 두기",9,11]]
		"1:0":return [["별 해금 순서",0,3,true],["파츠 장착 조건",3,7]]
		"1:1":return [["장착과 판매",0,3],["낚싯대 판매 시 주의",3,5]]
		"1:2":return [["강화 방법",0,1],["현재 강화 정보",1,4,true],["강화 전 확인",4,7]]
		"2:0":return [["현재 어장",0,2,true],["재고와 입질",2,4],["어장 고갈과 회복",4,7]]
		"2:1":return [["어장 키우기",0,2],["현재 회복 능력",2,4,true],["쉬는 동안 회복",4,6],["지역별 성장과 재고 보존",6,8]]
		"2:2":return [["낚시터 이동",0,2],["다음 지역 해금",2,6]]
		"2:3":return [["들어가는 법",0,2],["불과 문 게이지",2,5],["층 주인과 안전지대",5,7],["능력치",7,9]]
		"3:0":return [["현재 운항 정보",0,3,true],["배 업그레이드",3,7]]
		"3:1":return [["시설별 할 일",0,8,true],["마을 둘러보기",8,10]]
		"3:2":return [["우편 읽기",0,3],["읽음과 삭제",3,5]]
		"3:3":return [["펫 일 시키기",0,3],["뽑기와 분해",3,5],["도면 제작",5,6]]
		"3:4":return [["퀘스트 종류",0,3,true],["보상 받기",3,5]]
		"2:4":return [["구역 열기",0,4],["무엇이 다를까요",4,7,true],["도감 보상",7,8],["조심할 것",8,10]]
		"2:5":return [["구역 열기",0,3],["불이 나간 정전 구역",3,5],["무너진 해구",5,8],["새 물고기와 도감",8,9]]
		"2:6":return [["구역 열기",0,3],["뼈만 남은 태고의 바다",3,5],["시계가 부서진 멈춘 미래",5,8],["새 물고기와 도감",8,9]]
		"3:5":return [["로봇 만들기",0,2],["네 가지 강화",2,6,true],["잡은 물고기",6,8]]
		"3:6":return [["시즌과 칸",0,2],["점수 얻기",2,6,true],["보상 받기",6,9]]
		"3:7":return [["오늘의 공짜 상자",0,2],["상품",2,4]]
		"3:9":return [["사는 법",0,2],["장비 다섯 가지",2,7]]
		"3:8":return [["광고 버튼",0,2],["하루 횟수",2,4],["어디에 있나요",4,8,true]]
		"4:0":return [["비늘조각 얻기와 사용",0,3],["손질할 물고기 고르기",3,7]]
		"4:1":return [["현재 수족관",0,2,true],["수익과 확장",2,7]]
		"4:2":return [["쉬는 동안 수익 받기",0,4],["예상 수익",4,6]]
		"4:3":return [["진주 얻기",0,4],["진주 쓰는 곳",4,7]]
		"5:0":return [["어혼과 주머니 얻기",0,3],["주머니 열기",3,6],["탐험 보상",6,7]]
		"5:1":return [["재료 선택",0,3],["조합과 미리보기",3,5],["소모 재료와 보유 한도",5,7]]
		"5:2":return [["합성 조건",0,3],["비용과 개체값",3,5],["병사 보호와 제한",5,7]]
		"5:3":return [["각성할 수 있는 병사",0,2],["단계마다 강해져요",2,5,true],["들어가는 재료",5,8]]
		"6:0":return [["역할과 자리",0,3],["공격과 생존",3,5],["배치 바꾸기",5,6]]
		"6:1":return [["병사 강화",0,3],["3성 희귀도",3,5],["탐험 중 제한",5,6]]
		"6:2":return [["팀 대형",0,5],["잘 안 풀릴 때",5,7]]
		"7:0":return [["출발과 진행 확인",0,3],["결과와 보상",3,6],["다시 돌기",6,8]]
		"7:1":return [["병사 카드",0,2],["숫자와 적 체력",2,6]]
		"7:2":return [["병사의 기술",0,3],["보스의 강공",3,7]]
		"7:3":return [["장과 방",0,3],["보상",3,6]]
	return []
## 글 한 묶음마다 종이 한 장. 줄마다 뜻이 다른 묶음은 이름을 떼어 조목조목 보여 준다
func draw_sections(m,y: float) -> float:
	var source: Array=content(m)
	for spec in section_specs():
		var from: int=m.ui_commands.size();var ft: int=m.text_items.size();var y0:=y;y+=22
		paragraph(m,str(spec[0]),Vector2(45,y),190,13,TEAL);y+=11
		if spec.size()>3 and spec[3]:
			for i in range(spec[1],spec[2]):
				var line: String=str(source[i]);var cut:=line.find(": ");var top:=y+2;y+=14
				if cut>0: y+=paragraph(m,line.left(cut+1),Vector2(43,y),190,11,Color("a8641c"));line=line.substr(cut+2)
				y+=paragraph(m,line,Vector2(43,y),194,11,INK if not line.begins_with("???") else Color("8f7d62"));y-=5
				m._ui_rect(Rect2(33,top+2,3,y-top-9),COVERS[tab].lightened(0.15));m._ui_rect(Rect2(33,top+2,3,2),Color("fbe08a"))
				if i<spec[2]-1: m._ui_rect(Rect2(33,y-1,204,1),Color("b89a68",0.45))
			y+=6
		else:
			y+=13
			var parts: PackedStringArray=[]
			for i in range(spec[1],spec[2]):parts.append(str(source[i]))
			y+=paragraph(m," ".join(parts),Vector2(33,y),204,11)
		var body: Array=m.ui_commands.slice(from);m.ui_commands.resize(from);var r:=Rect2(20,y0,230,y-y0)
		if r.intersects(viewport): card(m,r);m._ui_rect(Rect2(33,y0+12,6,6),Color("8a5a14"));m._ui_rect(Rect2(34,y0+13,4,4),Color("fbe08a"));m._ui_rect(Rect2(33,y0+27,204,1),Color("b8883c",0.7))
		m.ui_commands.append_array(body);y+=6
	return y

func maximum() -> float:return maxf(0,content_height-viewport.size.y)
func change_screen(value: String) -> void:
	var depth:={"home":0,"topics":1,"article":2};flip_side=1.0 if int(depth[value])>=int(depth[screen]) else -1.0;turned=true
	screen=value;scroll=0;page=0;pointer=-2;dragged=false;glide.stop()
func press(m,pos: Vector2) -> void:
	if rects.get("close",Rect2()).has_point(pos):m.play("ui");opened=false;return
	if rects.get("back",Rect2()).has_point(pos):change_screen("home" if screen=="topics" else "topics");return
	if m.desk.press(m,pos):return
	if screen=="home":
		if rects.get("quick",Rect2()).has_point(pos):tab=0;topic=0;change_screen("article");return
		for i in rects.get("tabs",[]).size():
			if rects.tabs[i].has_point(pos):tab=i;topic=0;change_screen("topics");return
	elif viewport.has_point(pos):
		for i in rects.get("topics",[]).size():
			if rects.topics[i].has_point(pos):topic=i;change_screen("article");return
		for link in rects.get("links",[]):
			if link[0].has_point(pos):
				if link[1]=="basics":topic=0;change_screen("article")
				else:change_screen("topics")
				return
func _begin(p: Vector2) -> void: start=p;last=p;dragged=glide.v!=0.0 and viewport.has_point(p);glide.stop()      # 미끄러지는 글을 잡아 세운 누름은 칸을 고르지 않는다
func _drag(p: Vector2) -> void:
	if start.distance_to(p)>5:dragged=true
	if dragged and viewport.has_point(start) and screen!="home":scroll=clampf(scroll+last.y-p.y,0,maximum());glide.feed(last.y-p.y)
	last=p
func input_event(m,e: InputEvent) -> bool:
	if not opened:return false
	if (e is InputEventMouseButton or e is InputEventMouseMotion) and e.device==-1:return true
	if e is InputEventScreenTouch:
		native_at=Time.get_ticks_msec();var p: Vector2=e.position-Vector2(m.ox,0)
		if e.pressed:
			if pointer==-2:pointer=e.index;_begin(p)
		elif pointer==e.index:
			pointer=-2;glide.release()
			if not e.canceled and not dragged:press(m,p)
		return true
	if e is InputEventScreenDrag:
		if pointer==e.index:
			_drag(e.position-Vector2(m.ox,0))
		return true
	if e is InputEventMouseButton:
		var p: Vector2=e.position-Vector2(m.ox,0)
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if e.pressed and viewport.has_point(p):scroll=clampf(scroll+(42 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -42),0,maximum())
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if e.pressed:pointer=-1;_begin(p)
			elif pointer==-1:
				pointer=-2;glide.release()
				if not dragged:press(m,p)
		return true
	if e is InputEventMouseMotion and pointer==-1:
		_drag(e.position-Vector2(m.ox,0))
	return true
