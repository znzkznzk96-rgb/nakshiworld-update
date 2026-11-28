extends ColorRect
# 하늘 차원 균열: 셰이더 한 장으로 찢김·성운·발광·안개·파편을 그린다. 절반 해상도 격자를 정확히 2배 확대.
var environment:RefCounted
func _ready()->void:
	scale=Vector2.ONE*2
	position=Vector2.ZERO
	size=Vector2(540,430)
	color=Color.WHITE
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	material=ShaderMaterial.new();material.shader=load("res://addons/reservoir/rift_tear.gdshader")
func sync(t:float)->void:
	if material!=null:material.set_shader_parameter("elapsed",t)
