extends SceneTree
var failures: Array=[]
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label)
func _initialize() -> void: call_deferred("run")
func draw(u) -> void:
	u.queue_redraw();await process_frame;await process_frame
func run() -> void:
	var now: float=Time.get_unix_time_from_system()
	var u=load("res://addons/reservoir/pet_hut/pet_hut_ui.gd").new()
	u.size=Vector2(270,620);u.panel_y=70;root.add_child(u)
	var c={"d_chick":3,"c_slime":2,"a_owl":1,"s_tome":1,"ss_golem":2,"sss_seraph":1}
	u.restore({"c":c,"e":["a_owl"],"l":"a_owl","f":10,"s":0.0,"t":now},now)
	u.tab="box";await draw(u)
	check(u.rects.has("bx:sss_seraph") and u.rects.has("bx:ss_golem"),"4열 카드가 위쪽 등급부터 보임")
	check(u.box_order().slice(0,6)==["sss_seraph","ss_golem","s_tome","a_owl","c_slime","d_chick"] and u.counts.get(u.box_order()[6],0)==0,"가진 펫이 높은 등급부터 앞에, 못 얻은 펫은 뒤")
	var cw: float=u.rects["bx:sss_seraph"].size.x
	check(cw>=44.0 and u.rects["bx:sss_seraph"].size.y>=44.0,"카드 터치 영역 확보")
	var before=u.serialize().duplicate(true)
	u.box_scroll=40.0;u._box_max=200.0
	u.press(u.rects["bx:ss_golem"].get_center());await draw(u)
	check(u.detail and u.box_sel=="ss_golem","카드를 누르면 상세 화면")
	check(u.rects.has("d_back") and u.rects.has("d_prev") and u.rects.has("d_next") and u.rects.has("bx_equip"),"상세 화면 버튼들")
	check(u.rects["d_prev"].size.x>=20.0 and u.rects["d_prev"].size.y>=40.0,"화살표 터치 영역")
	u.press(u.rects["d_next"].get_center());await draw(u)
	check(u.box_sel!="ss_golem","다음 펫으로 이동")
	u.press(u.rects["d_prev"].get_center());await draw(u)
	check(u.box_sel=="ss_golem","이전 펫으로 이동")
	u.press(u.rects["bx_equip"].get_center());await draw(u)
	check(u.equipped==["a_owl","ss_golem"],"상세에서 장착")
	u.press(u.rects["bx_equip"].get_center());await draw(u)
	check(u.equipped==["a_owl"],"상세에서 장착 해제")
	u.press(u.rects["bx_dis"].get_center());await draw(u)
	check(u.counts["ss_golem"]==1 and u.frags==10+u.frag_of("ss_golem"),"분해 기능 유지")
	u.press(u.rects["d_back"].get_center());await draw(u)
	check(not u.detail and absf(u.box_scroll-minf(40.0,u._box_max))<0.01,"뒤로 가면 보관함 스크롤 위치 유지")
	u.tab="pets";u.press(Vector2(-1,-1)) if false else null
	# 미획득 펫 상세도 열림(이름 비공개, 장착 불가)
	u.tab="box";u.box_scroll=0.0;await draw(u)
	check(u.rects.has("bx:sss_apostle"),"미획득 카드도 보임")
	u.press(u.rects["bx:sss_apostle"].get_center());await draw(u)
	u.press(u.rects["bx_equip"].get_center());await draw(u)
	check(u.detail and not u.equipped.has("sss_apostle") and u.counts.get("sss_apostle",0)==0,"미획득 펫은 장착 불가")
	check(u.serialize().keys()==before.keys(),"저장 데이터 형식 그대로")
	print("PET_BOX_DETAIL_VERIFY failures=",failures)
	quit()
