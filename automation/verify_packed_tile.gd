extends SceneTree
func _initialize() -> void:
	var path: String=OS.get_cmdline_user_args()[0]
	assert(ProjectSettings.load_resource_pack(path),"load current candidate pack")
	var env=load("res://addons/reservoir/tile_environment.gd")
	assert(env!=null,"tile environment exported")
	for spot in 6:
		for time in 4:
			if spot!=4:assert(load("res://art/bg/spots/%d_sky_%d.png"%[spot,time]) is Texture2D,"spot sky exported")
			assert(load("res://art/bg/spots/%d_land_%d.png"%[spot,time]) is Texture2D,"spot land exported")
	assert(not ResourceLoader.exists("res://art/bg/tile_sea_clean.png"),"deleted damaged legacy path excluded")
	for i in 20:
		var tex=load("res://art/fish/l2_%02d.png"%i)
		assert(tex is Texture2D and tex.get_size()==Vector2(96,64),"approved tile fish exported")
		for k in [6,7]:
			var worn=load("res://art/fish/l%d_%02d.png"%[k,i]);assert(worn is Texture2D and worn.get_width()>=64,"eroded tile fish exported")
	var catalog=load("res://addons/reservoir/regional_catalog.gd")
	assert(catalog.NAMES.size()==200 and catalog.by_star(2,4)==[59] and catalog.by_star(3,0)==range(60,68) and catalog.by_star(4,0)==range(80,88),"tile catalog and fifth-region catalog exported")
	var entry=load("res://addons/reservoir/region_shop.gd").new()
	assert(entry!=null,"regional unlock system exported")
	assert(load("res://addons/reservoir/erosion_veil.gdshader") is Shader and load("res://addons/reservoir/erosion.gd")!=null,"eroded zones exported")
	print("PACKED_TILE107_VERIFY failures=[]")
	quit()
