extends Node2D
# 하늘 그림과 땅 그림 사이를 한 칸씩 흘러가는 도트 구름. 색은 시간대를 따른다.
const Times = preload("res://addons/reservoir/spot_time.gd")
var textures: Array[Texture2D] = []
var clouds: Array = []   # [그림 번호, 처음 x, 높이 y, 초당 칸 수] — 그 낚시터 도트 그림 좌표
var lit: Array = []
var shade: Array = []
var span := 270.0
var clock := 0.0
func setup(list: Array, lit_colors: Array, shade_colors: Array) -> void:
	name = "SpotClouds";clouds = list;lit = lit_colors;shade = shade_colors;texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in 4: textures.append(load("res://art/bg/spots/cloud_%d.png" % i))
	var mat := ShaderMaterial.new();mat.shader = load("res://addons/reservoir/spot_cloud.gdshader");material = mat
func follow(land: Sprite2D) -> void:   # 땅 그림과 같은 자리, 같은 도트 크기
	position = land.position;scale = land.scale;span = land.texture.get_width();queue_redraw()
func update(dt: float, hour: float) -> void:
	clock += dt
	var mat := material as ShaderMaterial
	mat.set_shader_parameter("lit", Times.pick(hour, lit));mat.set_shader_parameter("shade", Times.pick(hour, shade));queue_redraw()
func cloud_x(index: int) -> float:
	var width := float(textures[clouds[index][0]].get_width())
	return fposmod(float(clouds[index][1]) + clock * float(clouds[index][3]) + width, span + width) - width
func _draw() -> void:
	for i in clouds.size(): draw_texture(textures[clouds[i][0]], Vector2(roundf(cloud_x(i) * 2.0) * 0.5, clouds[i][2]), Color(1, 1, 1, 0.94))
