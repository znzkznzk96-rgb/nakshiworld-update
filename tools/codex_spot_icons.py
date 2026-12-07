from PIL import Image, ImageDraw
W,H=34,27
def new(bg):
    im=Image.new('RGBA',(W,H),bg);return im,ImageDraw.Draw(im)
def px(d,pts,c):
    for x,y in pts:
        if 0<=x<W and 0<=y<H:d.point((x,y),fill=c)
def rect(d,x0,y0,x1,y1,c):d.rectangle((x0,y0,x1,y1),fill=c)

# 1 저수지
def lake():
    im,d=new("#bfe3ef")
    rect(d,3,3,8,3,"#ffffff");rect(d,5,2,10,2,"#ffffff");rect(d,24,5,29,5,"#ffffff");rect(d,26,4,31,4,"#ffffff")
    rect(d,0,12,33,16,"#7fb069");rect(d,0,11,10,11,"#7fb069");rect(d,22,11,33,11,"#7fb069")   # hills
    rect(d,0,16,33,26,"#5c9a4a")
    d.ellipse((7,18,30,26),fill="#2b6f9f");d.ellipse((8,19,29,25),fill="#4aa3d8")
    rect(d,12,21,17,21,"#8fd3f0");rect(d,20,23,25,23,"#8fd3f0");rect(d,10,24,13,24,"#2f84b8")
    # cabin
    OL="#2b1a0e"
    rect(d,3,12,16,18,OL);rect(d,4,13,15,17,"#a8693a");rect(d,4,16,15,17,"#8a5430")
    for x in (6,9,12):rect(d,x,13,x,15,"#c98a54")
    rect(d,7,15,10,18,OL);rect(d,8,16,9,18,"#4a2c14")
    # roof
    d.polygon([(2,12),(9,6),(17,12)],fill=OL);d.polygon([(4,11),(9,8),(14,11)],fill="#7a4524")
    rect(d,5,11,13,11,"#7a4524");rect(d,9,8,9,8,"#9b5a2e");rect(d,13,5,14,8,OL);rect(d,13,6,13,7,"#6b6b6b")
    # tree
    rect(d,26,15,27,19,"#4a2c14");d.ellipse((22,8,31,16),fill="#1f5a2a");d.ellipse((23,9,30,15),fill="#3f8f3a");rect(d,25,10,27,11,"#6bbf5a")
    # dock
    rect(d,16,19,23,20,"#6b4423");rect(d,17,19,22,19,"#a8743c")
    return im
# 2 거꾸로 폭포
def fall():
    im,d=new("#b9e3e8")
    rect(d,24,4,30,4,"#ffffff");rect(d,26,3,32,3,"#ffffff")
    OL="#2a3a46"
    # cliffs
    d.polygon([(0,0),(9,0),(11,10),(10,20),(12,27),(0,27)],fill=OL)
    d.polygon([(0,0),(8,0),(10,10),(9,20),(10,27),(0,27)],fill="#6f7f86")
    d.polygon([(0,0),(3,0),(4,12),(3,27),(0,27)],fill="#8fa0a6")
    d.polygon([(34,0),(25,0),(23,10),(24,20),(22,27),(34,27)],fill=OL)
    d.polygon([(34,0),(26,0),(24,10),(25,20),(24,27),(34,27)],fill="#5d6d74")
    d.polygon([(34,0),(31,0),(30,12),(31,27),(34,27)],fill="#7c8d94")
    for y in (6,13,20):rect(d,0,y,6,y,"#556870");rect(d,28,y+2,33,y+2,"#46565d")
    # water column widening upward
    d.polygon([(11,27),(23,27),(25,12),(27,0),(7,0),(9,12)],fill="#1f8fb0")
    d.polygon([(12,27),(22,27),(24,12),(25,0),(9,0),(10,12)],fill="#5fd0ea")
    rect(d,14,6,19,27,"#a8eef8")
    # upward chevrons
    for y in (3,9,15,21):
        px(d,[(16,y),(17,y),(15,y+1),(18,y+1),(14,y+2),(19,y+2)],"#ffffff")
    # droplets rising
    px(d,[(12,2),(21,1),(17,0)],"#ffffff")
    # pool
    rect(d,11,24,23,26,"#1f8fb0");rect(d,12,25,22,26,"#5fd0ea");rect(d,14,25,17,25,"#a8eef8")
    return im
# 3 타일 바다
def tile():
    im,d=new("#f0e6c8")
    OL="#6b5a3c"
    d.rectangle((3,2,30,26),fill=OL)
    d.rectangle((4,3,29,26),fill="#f6efd8")
    # tile grid on wall
    for y in range(4,26,4):rect(d,4,y,29,y,"#dcd0a8")
    for x in range(8,29,6):rect(d,x,3,x,26,"#dcd0a8")
    rect(d,4,3,5,26,"#e7dcb9");rect(d,28,3,29,26,"#d6c99f")
    # opening
    d.rounded_rectangle((9,7,24,26),radius=7,fill=OL)
    d.rounded_rectangle((10,8,23,26),radius=6,fill="#9fe0ea")
    rect(d,10,15,23,26,"#9fe0ea")
    rect(d,10,17,23,26,"#2fb7b9")
    rect(d,10,19,23,26,"#1f9ea4")
    for x0,y in ((11,18),(17,18),(14,21),(19,23),(11,24)):rect(d,x0,y,x0+3,y,"#bff3f0")
    rect(d,10,26,23,26,"#157a85")
    # arch top highlight
    rect(d,11,9,22,9,"#ffffff") if False else None
    return im
# 4 균열 해역
def rift():
    im,d=new("#8d82b8")
    rect(d,0,0,33,12,"#8d82b8");rect(d,0,13,33,26,"#4a3d73")
    rect(d,0,13,33,13,"#2d2450")
    for x0,y in ((2,16),(22,18),(6,22),(25,24),(14,25)):rect(d,x0,y,x0+4,y,"#6a5aa0")
    for x0,y in ((3,4),(26,3),(20,8)):rect(d,x0,y,x0+3,y,"#b2a8d6")
    # dark rocks both sides of crack
    d.polygon([(0,6),(10,0),(12,10),(8,18),(11,27),(0,27)],fill="#2d2450")
    d.polygon([(34,4),(24,0),(22,9),(26,17),(23,27),(34,27)],fill="#2d2450")
    d.polygon([(0,7),(9,2),(10,10),(6,18),(9,27),(0,27)],fill="#3f3466")
    d.polygon([(34,5),(25,2),(24,9),(28,17),(25,27),(34,27)],fill="#3f3466")
    # crack zigzag
    pts=[(15,0),(19,0),(17,5),(21,9),(18,13),(22,18),(19,22),(21,27),(14,27),(15,22),(12,17),(16,13),(12,9),(15,5)]
    d.polygon(pts,fill="#1a1236")
    pts2=[(16,1),(18,1),(16,5),(19,9),(16,13),(20,18),(17,22),(18,26),(15,26),(16,22),(14,17),(17,13),(14,9),(16,5)]
    d.polygon(pts2,fill="#d63fc4")
    d.line([(17,3),(17,7),(18,10),(17,14),(18,19),(17,24)],fill="#ffb3f0")
    return im
# 5 심해
def deep():
    im,d=new("#10243b")
    OL="#07131f"
    d.polygon([(0,0),(10,0),(8,8),(11,16),(9,27),(0,27)],fill="#1d4259")
    d.polygon([(34,0),(24,0),(26,8),(23,16),(25,27),(34,27)],fill="#1d4259")
    d.polygon([(0,0),(5,0),(4,10),(6,18),(4,27),(0,27)],fill="#2b6179")
    d.polygon([(34,0),(29,0),(30,10),(28,18),(30,27),(34,27)],fill="#2b6179")
    # canyon light shaft
    d.polygon([(10,0),(24,0),(21,27),(13,27)],fill="#15433f")
    d.polygon([(13,0),(21,0),(19,27),(15,27)],fill="#1f7f78")
    rect(d,16,0,18,27,"#4fd0b8")
    # seabed
    d.polygon([(0,27),(0,23),(8,24),(13,26),(21,26),(27,24),(34,23),(34,27)],fill=OL)
    rect(d,13,26,21,26,"#1f7f78")
    # glow corals
    for x,y in ((3,19),(7,22),(28,20),(31,22)):rect(d,x,y,x,y+2,"#3fd8c4");px(d,[(x-1,y),(x+1,y)],"#3fd8c4")
    px(d,[(14,6),(20,12),(15,18),(19,3)],"#9ff5e4")
    return im
# 6 우주 바다
def cosmos():
    im,d=new("#2a2358")
    rect(d,0,15,33,26,"#5a3fa3")
    rect(d,0,15,33,15,"#8466d0")
    for x0,y in ((2,18),(22,17),(8,21),(26,22),(14,24),(1,25),(20,26)):rect(d,x0,y,x0+4,y,"#7c5cc8")
    for x,y in ((3,3),(8,8),(28,4),(30,10),(24,2),(5,13),(31,14),(12,2)):px(d,[(x,y)],"#e8e0ff")
    # planet
    cx,cy=17,9
    d.ellipse((cx-11,cy-3,cx+11,cy+3),outline="#241a4a")
    d.ellipse((cx-10,cy-2,cx+10,cy+2),outline="#cdb8f0")
    d.ellipse((cx-6,cy-6,cx+6,cy+6),fill="#6b3a1a");d.ellipse((cx-5,cy-5,cx+5,cy+5),fill="#d98f45")
    d.pieslice((cx-5,cy-5,cx+5,cy+5),30,150,fill="#b4682c")
    rect(d,cx-3,cy-3,cx-2,cy-3,"#f4c47a");px(d,[(cx-4,cy-2)],"#f4c47a")
    d.arc((cx-10,cy-2,cx+10,cy+2),10,170,fill="#cdb8f0")
    d.arc((cx-11,cy-3,cx+11,cy+3),10,170,fill="#241a4a")
    # reflection on water
    rect(d,13,17,21,17,"#c0a8f0");rect(d,15,19,19,19,"#a88ae0");rect(d,16,21,18,21,"#8f6fd4")
    return im
ICONS=[lake,fall,tile,rift,deep,cosmos]
if __name__=="__main__":
    import sys
    out=sys.argv[1]
    ims=[f() for f in ICONS]
    for i,im in enumerate(ims):im.save(f"{out}/spot{i}.png")
    S=8
    sh=Image.new("RGB",(W*S*3+20,H*S*2+10),(40,40,40))
    for i,im in enumerate(ims):sh.paste(im.convert("RGB").resize((W*S,H*S),Image.NEAREST),((i%3)*(W*S+10),(i//3)*(H*S+10)))
    sh.save("/tmp/pil_icons.png")
