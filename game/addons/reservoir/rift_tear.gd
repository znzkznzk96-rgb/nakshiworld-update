extends Sprite2D
# 하늘 차원 균열: PixelLab 승인 그림 1장(성운 내부·핑크/시안 가장자리)을 정확히 2배로 깐다. 발광만 천천히 일렁인다.
var environment:RefCounted
func _ready()->void:
	var image:=Image.new()
	var error:Error=image.load_png_from_buffer(Marshalls.base64_to_raw(FileAccess.get_file_as_string("res://art/rift_layers/sky_rift.png.b64.txt")))
	assert(error==OK,"sky rift PNG data")
	texture=ImageTexture.create_from_image(image)
	centered=false;scale=Vector2.ONE*2;position=Vector2(4,260)
	# 먼 하늘의 작은 균열: 같은 그림을 1/4로 줄여 흐리고 푸르게 수평선 가까이에 둔다.
	for far in [[Vector2(150,285),false,.8],[Vector2(372,318),true,.62]]:
		var s:=Sprite2D.new();s.texture=texture;s.centered=false;s.scale=Vector2.ONE*.25;s.position=far[0];s.flip_h=far[1];s.modulate=Color(.62,.55,.95,far[2]);add_child(s)
func sync(t:float)->void:
	var pulse:float=1.0+.08*sin(t*1.3)
	self_modulate=Color(pulse,pulse,pulse,1)
