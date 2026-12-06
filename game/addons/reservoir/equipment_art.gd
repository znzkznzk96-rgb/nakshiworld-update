extends RefCounted

const NAMES: = ["rod", "float", "hook", "line", "reel", "worm", "lugworm", "stringer", "bucket", "net", "landing_net", "ice1", "ice2", "ice3", "ice4", "ice5", "bag1", "bag2", "bag3", "bag4", "bag5", "bag6", "bag7", "bag8", "bag9", "bag10", "bag11", "bag12", "bag13", "soul", "hammer", "scale", "pearl"]

static func icon(name: String, size: int) -> Texture2D:
	var master: Texture2D = load("res://art/tools_pixellab/%s.png" % name)
	var source: = master.get_image()
	var region: = source.get_used_rect()
	var image: = source.get_region(region)
	var bound: = maxi(1, size - 2) if size >= 20 else size
	var ratio: = minf(float(bound) / image.get_width(), float(bound) / image.get_height())
	image.resize(maxi(1, roundi(image.get_width() * ratio)), maxi(1, roundi(image.get_height() * ratio)), Image.INTERPOLATE_NEAREST)
	var canvas: = Image.create(size, size, false, Image.FORMAT_RGBA8)
	canvas.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i((size - image.get_width()) / 2, (size - image.get_height()) / 2))
	var texture: = ImageTexture.create_from_image(canvas)
	texture.set_meta("master", master)
	texture.set_meta("region", Rect2(region))
	return texture

static func container_name(level: int) -> String:
	return "" if level <= 0 else "bag%d" % mini(level, 13)
