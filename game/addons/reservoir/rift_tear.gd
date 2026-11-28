extends Sprite2D
# 하늘 차원 균열: PixelLab 승인 그림 1장(성운 내부·핑크/시안 가장자리)을 정확히 2배로 깐다. 발광만 천천히 일렁인다.
var environment:RefCounted
func _ready()->void:
	var image:=Image.new()
	var error:Error=image.load_png_from_buffer(Marshalls.base64_to_raw(FileAccess.get_file_as_string("res://art/rift_layers/sky_rift.png.b64.txt")))
	assert(error==OK,"sky rift PNG data")
	texture=ImageTexture.create_from_image(image)
	centered=false;scale=Vector2.ONE*2;position=Vector2(4,260)
	# 먼 하늘의 작은 균열 2개: 각각 따로 만든 PixelLab 그림(좁고 긴 균열 / 넓고 얕은 찢김)을 흐리게 깐다.
	for far in [["sky_rift_far0",Vector2(150,262),.85],["sky_rift_far1",Vector2(318,318),.75]]:
		var f:=Image.new()
		assert(f.load_png_from_buffer(Marshalls.base64_to_raw(FileAccess.get_file_as_string("res://art/rift_layers/"+far[0]+".png.b64.txt")))==OK,"far rift PNG data")
		var sprite:=Sprite2D.new();sprite.texture=ImageTexture.create_from_image(f);sprite.centered=false;sprite.scale=Vector2.ONE*.5;sprite.position=far[1];sprite.modulate=Color(.82,.76,1,far[2]);add_child(sprite)
func sync(t:float)->void:
	var pulse:float=1.0+.08*sin(t*1.3)
	self_modulate=Color(pulse,pulse,pulse,1)
