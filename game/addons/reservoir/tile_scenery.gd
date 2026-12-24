extends Node2D
# Approved tile scenery; imported resources, local motion RNG, no save/gameplay state.
const Times=preload("res://addons/reservoir/spot_time.gd")
var dot:=2.2   # 배경 도트 한 칸의 크기(이 층의 좌표로)
var elapsed:float=0
var mist_node:Sprite2D
var assets:Dictionary={}
var bounds:Dictionary={}
var tile_fish:Array[Texture2D]=[]
var fish_bounds:Array[Rect2]=[]
var bird_frames:Array=[]
const BIRD_NATIVE_SIZES=[Vector2i(18,20),Vector2i(26,28),Vector2i(34,36)]
var animated:bool=true
var redraw_clock:float=0
func read_image(path:String)->Image:
 var texture:Texture2D=load(path)
 var image:Image=texture.get_image()
 if image.is_compressed():image.decompress()
 image.convert(Image.FORMAT_RGBA8)
 return image
func _process(dt:float)->void:
 if not animated or not is_visible_in_tree():return
 elapsed+=dt;redraw_clock+=dt
 if redraw_clock<1.0/30.0:return
 redraw_clock=0;queue_redraw()
func _ready():
 add_mist()
 for key in ["water-specks"]:
  var path:String="res://art/atmosphere/tile/"+key+".png"
  if ResourceLoader.exists(path):
   var image:Image=read_image(path);assets[key]=ImageTexture.create_from_image(image);bounds[key]=Rect2(image.get_used_rect())
 for id in [0,1,2,3]:
  var tex:Texture2D=load("res://art/fish/l2_%02d.png"%id);tile_fish.append(tex);fish_bounds.append(Rect2(tex.get_image().get_used_rect()))
 for size in BIRD_NATIVE_SIZES:
  var frames:Array[Texture2D]=[]
  for i in 9:
   var path:String="res://art/atmosphere/tile/gull-flight-%02d.png"%i
   if not ResourceLoader.exists(path):continue
   var image:Image=read_image(path).get_region(Rect2i(10,8,58,62))
   image.premultiply_alpha();image.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
   for y in image.get_height():
    for x in image.get_width():
     var c:Color=image.get_pixel(x,y)
     if c.a<0.035:image.set_pixel(x,y,Color.TRANSPARENT)
     else:image.set_pixel(x,y,Color(c.r/c.a,c.g/c.a,c.b/c.a,c.a))
   frames.append(ImageTexture.create_from_image(image))
  bird_frames.append(frames)
func add_mist():
 var path:String="res://art/atmosphere/tile/mist.png"
 if not ResourceLoader.exists(path):return
 mist_node=Sprite2D.new();mist_node.texture=ImageTexture.create_from_image(read_image(path));mist_node.scale=Vector2(2.8,1.4);mist_node.modulate=Color(1,1,1,.26)
 var mat=ShaderMaterial.new();mat.shader=load("res://addons/reservoir/tile_mist_soft.gdshader");mist_node.material=mat;add_child(mist_node)
func sprite(key:String,pos:Vector2,width:float,tint:Color=Color.WHITE,flip:bool=false):
 if not assets.has(key):return
 var tex:Texture2D=assets[key];var used:Rect2=bounds[key];var h:float=width*used.size.y/used.size.x
 draw_set_transform(pos,0,Vector2(-1 if flip else 1,1))
 draw_texture_rect_region(tex,Rect2(-width*.5,-h*.5,width,h),used,tint)
 draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
func draw_fish(index:int,pos:Vector2,width:float,alpha:float,going_right:bool):
 var tex:Texture2D=tile_fish[index%tile_fish.size()];var used:Rect2=fish_bounds[index%fish_bounds.size()]
 var h:float=width*used.size.y/used.size.x
 # Genuine tile originals all face left. Flip only to follow rightward movement.
 draw_set_transform(pos,0,Vector2(-1 if going_right else 1,1))
 draw_texture_rect_region(tex,Rect2(-width*.5,-h*.5,width,h),used,Color(1,1,1,alpha))
 draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
func _draw():
 if is_instance_valid(mist_node):mist_node.position=Vector2(557+sin(elapsed*.05)*18,826)
 for depth in 3:
  for i in 2:
   var phase:float=elapsed*(.10+depth*.025+i*.007)+i*1.7+depth*1.3
   var pos:Vector2=Vector2(410+sin(phase)*(260+i%2*65),1070+depth*125+(i%3)*68+sin(elapsed*.6+i)*8)
   draw_fish(i+depth*2,pos,[28,40,52][depth]+i%2*4,[.48,.72,.92][depth],cos(phase)>0)
 for i in 8:
  var x:float=(55 if i%2==0 else 729)+sin(elapsed*.7+i)*8
  var y:float=1710-fposmod(elapsed*(26+i*3)+i*83,700)
  var fade:float=clampf((y-1010)/60,0,1)*clampf((1710-y)/60,0,1)
  for k in 3:Times.bubble(self,Vector2(x,y)+[Vector2(-7,3),Vector2(6,-4),Vector2(3,9)][k],k==i%3,dot,Color(.80,1,1,.62*fade))
 for i in 8:
  sprite("water-specks",Vector2(60+fposmod(i*131+elapsed*3,690),1070+fposmod(i*91+elapsed*4,550)),25,Color(.85,1,1,.35))
 # Phase-offset near/far gulls, never above HUD. Motion frames are PixelLab output.
 for i in 7:
  var direction:float=1 if i%3 else -1
  var x:float=335+fposmod(i*127+elapsed*(13+i%3*5)*direction,520)   # 정자 기둥 바깥 하늘에서만 난다
  var y:float=305+(i%4)*95+sin(elapsed*.75+i)*8
  var level:int=i%3
  if bird_frames.size()<=level or bird_frames[level].is_empty():continue
  var frames:Array=bird_frames[level]
  var tex:Texture2D=frames[(int(elapsed*(7+i%2))+i*2)%frames.size()]
  var window:Window=get_window()
  var display_scale:Vector2=Vector2.ONE
  if window.content_scale_mode==Window.CONTENT_SCALE_MODE_CANVAS_ITEMS and window.content_scale_size.x>0 and window.content_scale_size.y>0:display_scale=Vector2(window.size)/Vector2(window.content_scale_size)
  var transform:Transform2D=Transform2D(0,display_scale,0,Vector2.ZERO)*get_global_transform_with_canvas()
  var center:Vector2=transform.affine_inverse()*((transform*Vector2(x,y)).round())
  var native_scale:Vector2=transform.get_scale().abs()
  var size:Vector2=Vector2(tex.get_size())/native_scale
  draw_set_transform(center,0,Vector2(1 if direction>0 else -1,1))
  draw_texture_rect(tex,Rect2(-size*.5,size),false,Color(1,1,1,(.78 if level==0 else .95)*clampf((x-335)/40,0,1)))
  draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
