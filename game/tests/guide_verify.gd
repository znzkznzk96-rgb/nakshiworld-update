extends SceneTree
var failures: Array = []
func check(ok: bool, label: String) -> void:
	if not ok: failures.append(label);push_error(label)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var m = load("res://main.gd").new()
	m.SET.sfx=0;m.SET.music=0;m.title_open=false;root.add_child(m);await process_frame;m.set_process(false);m.title_open=false
	# 도감: 공중에서는 떼고 착수에서 누르며, 전조 때 손을 바꾸는 순간이 보인다
	var B = m.BOOK
	for k in [0.2,0.5,0.9]: check(not B.pressed({"beh":"jump","k":k,"at":1.2*k,"span":1.2,"index":2,"loop":0}), "airborne release")
	check(B.pressed({"beh":"land","k":.4,"at":.2,"span":.5,"index":3,"loop":0}), "landing tap")
	check(B.pressed({"beh":"tell","k":.5,"at":.45,"span":.9,"index":1,"loop":0}) and not B.pressed({"beh":"tell","k":.9,"at":.81,"span":.9,"index":1,"loop":0}), "release during crouch telegraph")
	check(m.measurement_tick(12.5)=="12.5" and m.measurement_tick(50)=="50", "numeric ruler labels")
	for sp in m.FISH_NAME.size():
		var u: Rect2 = Rect2(m.fish_used[sp])
		check(m.measurement_width(sp) * u.size.y / u.size.x <= 130.01, "proportional fish fits measurement area")
	m.S={"phase":"idle","sp":3}
	check(m.measurement_max_cm(3)==20.0,"loach fixed 20cm ruler")
	check(m.measurement_x(10.0)==135.0,"10cm loach occupies half ruler")
	for sp in 20: check(m.species_max_cm(sp)<=150.0,"reservoir cap")
	m.mailbox.read_ids=[];m.mailbox.deleted_ids=[]
	var ids: Array=[]
	for letter in m.mailbox.visible_letters():
		check(letter.id not in ids,"unique mail "+letter.id);ids.append(letter.id)
	check(ids[0]==preload("res://addons/reservoir/release_notes.gd").LETTERS[0].id and "0.83" in ids and "0.82" in ids and "0.81" in ids and "0.80" in ids and "0.79" in ids and "0.78" in ids and "0.77" in ids and "0.76" in ids and "0.75" in ids and "0.72" in ids and "0.71" in ids and "0.70" in ids and "0.69" in ids and "0.61" in ids and "0.63" in ids,"release mail backfill")
	m.mailbox.read_ids=["0.64"];m.mailbox.deleted_ids=["0.63"];m._save_game()
	m.mailbox.read_ids=[];m.mailbox.deleted_ids=[];m._load_game()
	check("0.64" in m.mailbox.read_ids and "0.63" in m.mailbox.deleted_ids,"mail state persists")
	check(m.mailbox.visible_letters().all(func(l): return l.id != "0.63"),"deleted mail stays deleted")
	for tab in m.guide.TABS.size():
		m.guide.tab=tab
		for topic in m.guide.TOPICS[tab].size():
			m.guide.topic=topic;m.ui_commands=[];m.text_items=[];m.guide.draw(m,540)
			check(m.guide.content(m).size()>0,"guide content")
			for item in m.text_items: check(item[1].y < 540,"guide fits short viewport")
	m.guide.opened=true;m.S={"phase":"fight","dist":31.0};m._process(0.05)
	check(m.S.dist==31.0,"guide pauses fight")
	m.guide.draw_button(m);m.mailbox.draw_button(m)
	check(not m.guide.button.intersects(m.mailbox.button),"separate icon touch targets")
	print("GUIDE_VERIFY failures=",failures)
	m.S={"phase":"idle"};m.scene="village";m.queue_free();await process_frame;quit(0 if failures.is_empty() else 1)
