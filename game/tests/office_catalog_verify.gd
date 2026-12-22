extends SceneTree
var failures:Array=[]
func check(ok:bool,label:String)->void:
	if not ok:failures.append(label)
func _initialize():call_deferred("run")
func run():
	var m=load("res://main.gd").new();m.SET.music=0;m.SET.sfx=0;m.development_preview=true;root.add_child(m);await process_frame;m.set_process(false)
	var art=m.rift_art;var p=m.progression
	check(m.FISH_NAME.size()==120 and m.FISH_LEN.size()==120 and m.fish_tex.size()==120,"120 catalog entries and textures")
	check(m.CATALOG.by_star(4,0).size()==8 and m.CATALOG.by_star(4,1).size()==6 and m.CATALOG.by_star(4,2).size()==3 and m.CATALOG.by_star(4,3).size()==2 and m.CATALOG.by_star(4,4)==[99],"8/6/3/2/1 stars")
	check(m.FISH_NAME[80]=="랜턴피시" and m.FISH_NAME[99]=="심해 용고기" and m.FISH_NAME[97]=="산갈치","approved names and order")
	for sp in range(80,100):
		check(art.has_species(sp) and art.entry(sp).name==m.FISH_NAME[sp],"art name matches catalog %d"%sp)
		var e=art.entry(sp);var n:int=int(e.frames)
		check(n>=8 and n<=16 and art.texture(sp).get_size()==Vector2(e.canvas[0]*4,e.canvas[1]*4),"atlas size %d"%sp)
		var seen:={}
		for i in 40:seen[art.frame_index(sp,i/float(e.fps))]=true
		check(seen.size()==n and seen.keys().max()==n-1,"loop uses exactly the approved frames %d"%sp)
		check(art.source_rect(sp,0).size.x>0 and m.species_max_cm(sp)==float(m.FISH_LEN[sp])*1.65,"drawable and max length %d"%sp)
		check(m.FISH_ECONOMY.BASE[4][sp%20]>0 and m.fish_price(sp,0,0,1.0)>0,"price %d"%sp)
	check(art.entry(60).frames==16 or not art.entry(60).has("frames") or art.entry(60).frames==16,"rift species still 16 frames")
	check(art.frame_index(60,0.5)>=0 and art.frame_index(60,0.5)<16,"rift loop unchanged")
	check(p.bundle_targets(4,0).size()==6 and p.bundle_targets(4,1).size()==6 and p.bundle_targets(4,2).size()==1,"6/6/1 structure")
	for kind in 3:
		for t in p.bundle_targets(4,kind):check(int(t.grade)==0 and int(t.count)==1,"normal minimum one specimen")
	check(p.bundle_targets(4,2)[0].species=="r4:s19","owner bundle is dragon king")
	var keys:={}
	for kind in 2:
		for t in p.bundle_targets(4,kind):keys[t.species]=true
	check(keys.size()==12,"main and sub bundles use twelve distinct species")
	check(m.spots.PRICES[4]==120600000 and m.spots.PRICES[5]==1200000000,"existing entry fees kept")
	check(p.reward_gold(4,1)==12735000 and p.reward_gold(4,2)==38205000,"next-fee rewards 10% and 30%")
	check(m._fish_display_length(2,2.2,false,94)==160.0 and m._fish_display_length(3,2.2,false,97)==170.0 and m._fish_display_length(4,2.2,false,99)==180.0,"star 3/4/5 display caps")
	for sp in range(80,94):check(m._fish_display_length(0,2.2,false,sp)<=150.0,"star 1-2 below star 3 cap %d"%sp)
	check(p.licensed(4)==false,"fifth ground needs fourth certificate")
	p.restore({"certificates":[true,true,true,true],"main_completed":[true,true,true,true]})
	check(p.licensed(4),"licensed after fourth main bundle")
	m.audio_feedback.dispose();m.queue_free();await process_frame
	print("OFFICE_CATALOG_VERIFY failures=",failures);quit(0 if failures.is_empty() else 1)
