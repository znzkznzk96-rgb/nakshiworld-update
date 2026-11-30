extends RefCounted
const SIZE:=Vector2(22,23)
const ART=preload("res://art/shop_repair/header.png")
static func _frame(m,box:Rect2)->Rect2:
 var r:=Rect2(box.position.round(),SIZE)
 var mouse:Vector2=m.get_viewport().get_mouse_position()-Vector2(m.ox,0)
 var pressed:bool=Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and r.grow(3).has_point(mouse)
 if pressed:r.position.y+=1
 m._ui_texture_rect_region(ART,r,Rect2(16,14,224,48),Color(.85,.85,.85) if pressed else Color.WHITE)
 m._ui_rect(r,Color("2e1a0f"),false,1.0)
 m._ui_rect(Rect2(r.position+Vector2(1,1),r.size-Vector2(2,2)),Color(0.95,0.7,0.3,0.55),false,1.0)
 return r
# 뒤로 가기: X 버튼과 같은 나무 상자에 "<" 모양을 같은 두 겹 색으로 찍는다
static func back(m,box:Rect2)->void:
 var r:=_frame(m,box)
 var origin:Vector2=(r.get_center()-Vector2(3,5)).floor()
 var points:Array[Vector2i]=[Vector2i(2,0),Vector2i(1,1),Vector2i(0,2),Vector2i(1,3),Vector2i(2,4)]
 for p in points:m._ui_rect(Rect2(origin+Vector2(p)*2+Vector2.ONE,Vector2(2,2)),Color("392316"))
 for p in points:m._ui_rect(Rect2(origin+Vector2(p)*2,Vector2(2,2)),Color("fff0cc"))
static func draw(m,box:Rect2)->void:
 var r:=_frame(m,box)
 var origin:Vector2=(r.get_center()-Vector2(5,5)).floor()
 var points:Array[Vector2i]=[Vector2i(0,0),Vector2i(4,0),Vector2i(1,1),Vector2i(3,1),Vector2i(2,2),Vector2i(1,3),Vector2i(3,3),Vector2i(0,4),Vector2i(4,4)]
 for p in points:m._ui_rect(Rect2(origin+Vector2(p)*2+Vector2.ONE,Vector2(2,2)),Color("392316"))
 for p in points:m._ui_rect(Rect2(origin+Vector2(p)*2,Vector2(2,2)),Color("fff0cc"))
