extends RefCounted
# Approved artwork only. Gameplay means/prices/unlock conditions remain unassigned.
const BACKGROUND := "res://art/rift/base.png"
const SOURCE := Vector2(1080,2640)
const DECK_Y := 1194.0
const WATER_Y := 1314.0
const SAND_Y := 2420.0
var catalog: Array=[]
var atlases: Dictionary={}
var shades: Dictionary={}
var deep: Dictionary={}
var era: Dictionary={}      # 태고의 바다 화석(200~219)과 멈춘 미래 기계(220~239)
var huge:=-1      # 지금 큰 그림으로 그리는 거대 물고기(180~199). 낚시하는 동안만 켠다
# 60..79 균열해협, 80..99 심해 사무실(art/office), 100..119 우주 바다(art/space). 사무실 종은 승인 프레임 수(8~16)가 종마다 달라 entry.frames만큼만 돈다.
func setup() -> void:
	if not catalog.is_empty():return
	catalog=JSON.parse_string(FileAccess.get_file_as_string("res://art/rift/catalog.json")).species
	catalog.append_array(JSON.parse_string(FileAccess.get_file_as_string("res://art/office/catalog.json")).species)
	catalog.append_array(JSON.parse_string(FileAccess.get_file_as_string("res://art/space/catalog.json")).species)
	deep=JSON.parse_string(FileAccess.get_file_as_string("res://art/deep/fish.json"))
	era=JSON.parse_string(FileAccess.get_file_as_string("res://art/era/fish.json"))
func has_species(sp: int) -> bool:return sp>=60 and sp<120 or sp>=160
func entry(sp: int,big: bool=true) -> Dictionary:
	setup()
	if sp>=200:return era["past" if sp<220 else "next"][sp%20]
	if sp>=160:return deep["glow" if sp<180 else "big" if big and huge==sp else "small"][sp%20]
	return catalog[sp-60]
var titan: Texture2D      # 큰 그림은 한 번에 하나만 들고 있는다
var titan_sp:=-1
func texture(sp: int,big: bool=true) -> Texture2D:
	if big and sp==huge:
		if titan_sp!=sp:shades.erase(titan_sp+1000);titan=load("res://art/deep/b%02d.png"%(sp-179));titan_sp=sp
		return titan
	if sp>=200 and not atlases.has(sp):atlases[sp]=load("res://art/era/%s_%02d.png"%["past" if sp<220 else "next",sp%20+1])
	if sp>=160 and not atlases.has(sp):atlases[sp]=load("res://art/deep/%s%02d.png"%["g" if sp<180 else "s",sp%20+1])
	if not atlases.has(sp):atlases[sp]=load(("res://art/rift/%02d.png"%(sp-59)) if sp<80 else ("res://art/office/%02d.png"%(sp-79)) if sp<100 else ("res://art/space/%02d.png"%(sp-99)))
	return atlases[sp]
## 잔상에 쓰는 흰 그림자. 처음 쓸 때 한 번만 만든다
func silhouette(sp: int) -> Texture2D:
	var at:=sp+1000 if sp==huge else sp      # 큰 그림과 작은 그림은 따로
	if not shades.has(at):
		var ink:Image=texture(sp).get_image();if ink.is_compressed():ink.decompress()
		ink.convert(Image.FORMAT_RGBA8);var white:=Image.create(ink.get_width(),ink.get_height(),false,Image.FORMAT_RGBA8);white.fill(Color.WHITE)
		var out:=Image.create(ink.get_width(),ink.get_height(),false,Image.FORMAT_RGBA8);out.blit_rect_mask(white,ink,Rect2i(Vector2i.ZERO,ink.get_size()),Vector2i.ZERO);shades[at]=ImageTexture.create_from_image(out)
	return shades[at]
func frame_index(sp: int, seconds: float,big: bool=true) -> int:return posmod(floori(seconds*float(entry(sp,big).fps)),int(entry(sp,big).get("frames",16)))
func source_rect(sp: int, seconds: float,big: bool=true) -> Rect2:
	var e:=entry(sp,big);var i:=frame_index(sp,seconds,big);var size:=Vector2(e.canvas[0],e.canvas[1]);var u:Array=e.used_union
	return Rect2(Vector2(i%4,i/4)*size+Vector2(u[0],u[1]),Vector2(u[2]-u[0],u[3]-u[1]))
# 원본 픽셀의 정수 배율로 맞춘 몸길이. 균열(60~79)은 1배를 넘겨 키우지 않는다(2배로 뛰면 너무 커짐)
func snapped_length(sp: int, length: float) -> float:
	var src:=source_rect(sp,0.0);var px_scale:=2.0*length/src.size.x
	if px_scale<0.5:return length   # 입질 전 작은 실루엣은 보정하지 않는다
	var snapped:=floorf(px_scale+0.52) if px_scale>=1.0 else (0.5 if px_scale<0.75 else 1.0)
	if sp<80 or sp>=180:snapped=minf(snapped,1.0)
	return src.size.x*snapped*0.5
func draw(m, sp: int, center: Vector2, length: float, seconds: float, face: float=1.0, revealed: bool=true, alpha: float=1.0, grade: int=0, tilt: float=0.0, pose: Dictionary={}) -> Vector2:
	var tex:=texture(sp);var src:=source_rect(sp,seconds)
	# 화면은 게임 해상도의 2배: 원본 픽셀의 정수 배율로 내려 맞춰 확대 뭉개짐을 막는다 (덜 확대 방향)
	length=snapped_length(sp,length)
	var size:=src.size*(length/src.size.x);tilt*=face      # 왼쪽을 볼 때도 머리를 숙이면 아래를 본다
	# Fixed union crop and scale across all 16 frames; never per-frame auto-fit.
	var points:=PackedVector2Array()
	for v in [Vector2(-.5,-.5),Vector2(.5,-.5),Vector2(.5,.5),Vector2(-.5,.5)]:
		var p:Vector2=v*size;p.x*=-face;points.append(center+p.rotated(tilt))
	var ts:=tex.get_size()
	var uv:=PackedVector2Array([src.position/ts,Vector2(src.end.x,src.position.y)/ts,src.end/ts,Vector2(src.position.x,src.end.y)/ts])
	var quad:Array=[points,uv]
	if alpha>=1.0 and m.aura.get("tex")==tex:m.aura.quads=[quad]
	if revealed:m._draw_pixel_halo([quad],tex,grade,m.fclock*1000.0)
	m._fish_quad(quad,Color(pose.get("tint",Color.WHITE),alpha) if revealed else Color(.025,.02,.07,alpha),tex)
	return center+Vector2(.45*length*face,0).rotated(tilt)
func ui_draw(m,sp: int,box: Rect2) -> Rect2:
	var src:=source_rect(sp,0);var size:=src.size*minf(box.size.x/src.size.x,box.size.y/src.size.y)
	var r:=Rect2(box.get_center()-size/2,size)
	var tex:=texture(sp);var ts:=tex.get_size()   # 원본은 왼쪽을 보므로 도감·결과 화면에서는 오른쪽을 보게 좌우를 뒤집는다
	var uv:=PackedVector2Array([Vector2(src.end.x,src.position.y)/ts,src.position/ts,Vector2(src.position.x,src.end.y)/ts,src.end/ts])
	m._ui_polygon(PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]),PackedColorArray([Color.WHITE,Color.WHITE,Color.WHITE,Color.WHITE]),uv,tex)
	return r
