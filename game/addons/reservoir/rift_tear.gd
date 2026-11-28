extends Sprite2D
# 하늘 차원 균열: PixelLab 승인 그림 1장(성운 내부·핑크/시안 가장자리)을 정확히 2배로 깐다. 발광만 천천히 일렁인다.
var environment:RefCounted
func _ready()->void:
	var image:=Image.new()
	var error:Error=image.load_png_from_buffer(Marshalls.base64_to_raw(FileAccess.get_file_as_string("res://art/rift_layers/sky_rift.png.b64.txt")))
	assert(error==OK,"sky rift PNG data")
	texture=ImageTexture.create_from_image(image)
	centered=false;scale=Vector2.ONE*2;position=Vector2(4,260)
	# 먼 하늘의 작은 균열 2개: 같은 그림의 다른 조각을 줄이고 돌려서 서로 다른 모양으로 보이게 한다.
	for far in [[Vector2(140,292),Rect2(95,40,200,195),.36,-.22,false,.8],[Vector2(372,315),Rect2(250,40,190,195),.3,.35,true,.65]]:
		var s:=Sprite2D.new();s.texture=texture;s.region_enabled=true;s.region_rect=far[1];s.centered=false;s.scale=Vector2.ONE*far[2];s.rotation=far[3];s.flip_v=far[4];s.position=far[0];s.modulate=Color(.62,.55,.95,far[5]);add_child(s)
func sync(t:float)->void:
	var pulse:float=1.0+.08*sin(t*1.3)
	self_modulate=Color(pulse,pulse,pulse,1)
