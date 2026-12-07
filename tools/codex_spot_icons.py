from PIL import Image, ImageDraw
W,H=34,27
def new(bg):
    im=Image.new('RGBA',(W,H),bg);return im,ImageDraw.Draw(im)
def px(d,pts,c):
    for x,y in pts:
        if 0<=x<W and 0<=y<H:d.point((x,y),fill=c)
def rect(d,x0,y0,x1,y1,c):d.rectangle((x0,y0,x1,y1),fill=c)
def blob(d,box,ol,c,hi=None,sh=None):
    x0,y0,x1,y1=box
    d.ellipse(box,fill=ol);d.ellipse((x0+1,y0+1,x1-1,y1-1),fill=c)
    if sh:d.pieslice((x0+1,y0+1,x1-1,y1-1),20,160,fill=sh)
    if hi:px(d,[(x0+2,y0+2),(x0+3,y0+2),(x0+2,y0+3)],hi)

def lake():
    im,d=new("#9fd4ec")
    rect(d,0,6,33,10,"#bfe3ef");rect(d,0,11,33,14,"#d6eef3")
    for (x,y,w) in ((2,2,6),(22,3,7),(12,6,5)):
        rect(d,x,y,x+w,y,"#ffffff");rect(d,x+1,y-1,x+w-1,y-1,"#ffffff");rect(d,x,y+1,x+w,y+1,"#cfe3ee")
    d.polygon([(0,15),(0,11),(6,8),(13,12),(20,9),(27,12),(34,10),(34,15)],fill="#8fbf8a")
    d.polygon([(0,17),(0,14),(8,12),(16,15),(25,13),(34,14),(34,17)],fill="#6fa75a")
    rect(d,0,17,33,26,"#5c9a4a")
    for x,y in ((1,19),(4,24),(11,18),(30,18),(28,25),(21,17),(2,22)):px(d,[(x,y),(x+1,y)],"#7bbd62")
    for x,y in ((6,25),(31,21),(24,26),(12,24)):px(d,[(x,y)],"#3f7a38")
    # pond
    d.ellipse((8,19,31,26),fill="#1f5a85");d.ellipse((9,20,30,25),fill="#3f98d0");d.ellipse((10,20,29,22),fill="#59b0e3")
    rect(d,13,21,17,21,"#a8e0f4");rect(d,22,23,27,23,"#8fd3f0");rect(d,12,24,15,24,"#2f7db3");rect(d,19,24,23,24,"#2f7db3")
    px(d,[(8,22),(9,22),(8,23)],"#a8c46a")
    px(d,[(14,22),(15,22),(14,23)],"#8a5430")   # reflection
    # dock
    rect(d,17,19,24,20,"#3a2412");rect(d,18,19,23,19,"#b27a40");rect(d,18,20,23,20,"#8a5430")
    px(d,[(17,21),(24,21)],"#3a2412")
    # cabin
    OL="#2b1a0e"
    rect(d,3,12,16,19,OL)
    for y,c in ((13,"#b97a44"),(14,"#9a6034"),(15,"#b97a44"),(16,"#9a6034"),(17,"#b97a44"),(18,"#9a6034")):rect(d,4,y,15,y,c)
    px(d,[(4,13),(4,15),(4,17)],"#d89a60")
    rect(d,11,14,14,16,OL);rect(d,12,15,13,15,"#ffe08a");px(d,[(12,14),(13,14)],"#ffcf5a")
    rect(d,6,15,9,19,OL);rect(d,7,16,8,19,"#4a2c14");px(d,[(8,17)],"#ffcf5a")
    d.polygon([(1,13),(9,5),(18,13)],fill=OL)
    d.polygon([(3,12),(9,7),(16,12)],fill="#7a4524")
    for y,c in ((9,"#9b5a2e"),(10,"#6b3a1c"),(11,"#9b5a2e"),(12,"#6b3a1c")):
        pass
    d.line([(4,11),(14,11)],fill="#9b5a2e");d.line([(6,9),(12,9)],fill="#9b5a2e");d.line([(5,12),(15,12)],fill="#5c3318")
    px(d,[(9,7),(8,8),(7,9)],"#b8713a")
    rect(d,13,4,14,8,OL);rect(d,13,5,13,8,"#6b6b6b");px(d,[(14,2),(15,1),(13,0)],"#ffffff");px(d,[(16,2)],"#e8f4fa")
    # tree
    rect(d,26,15,27,19,OL);rect(d,26,16,26,19,"#6b4423")
    blob(d,(22,6,32,16),"#17441f","#2f7a32","#6bbf5a","#245f28")
    px(d,[(25,10),(26,10),(25,11),(28,12),(29,12)],"#4aa045")
    return im

def fall():
    im,d=new("#b9e3e8")
    rect(d,0,0,33,4,"#a2d6e2")
    OL="#1f2e38"
    d.polygon([(0,0),(10,0),(12,10),(11,20),(13,27),(0,27)],fill=OL)
    d.polygon([(0,0),(9,0),(11,10),(10,20),(11,27),(0,27)],fill="#6a7b84")
    d.polygon([(0,0),(4,0),(5,12),(3,27),(0,27)],fill="#8fa2aa")
    d.polygon([(34,0),(24,0),(22,10),(23,20),(21,27),(34,27)],fill=OL)
    d.polygon([(34,0),(25,0),(23,10),(24,20),(23,27),(34,27)],fill="#566870")
    d.polygon([(34,0),(30,0),(29,12),(31,27),(34,27)],fill="#738690")
    for x0,y0,x1,y1 in ((0,6,7,6),(2,13,8,13),(0,20,6,20),(27,8,33,8),(26,16,32,16),(28,23,33,23)):
        d.line([(x0,y0),(x1,y1)],fill="#4a5a62")
    px(d,[(9,2),(10,3),(9,9),(8,16)],"#5e8f4a");px(d,[(24,3),(25,2),(25,11)],"#5e8f4a")
    # upward stream with outline
    d.polygon([(12,27),(22,27),(24,12),(27,0),(7,0),(10,12)],fill="#146b8c")
    d.polygon([(13,27),(21,27),(23,12),(25,0),(9,0),(11,12)],fill="#35b8da")
    d.polygon([(14,27),(20,27),(21,12),(22,0),(12,0),(13,12)],fill="#7fe0f0")
    rect(d,15,0,17,27,"#d4f8ff")
    for y in (2,8,14,20):
        px(d,[(16,y),(17,y),(15,y+1),(18,y+1),(14,y+2),(19,y+2)],"#ffffff")
    # mist at top
    for x,y,w in ((7,0,6),(18,0,7),(11,1,5)):rect(d,x,y,x+w,y,"#e8fbff");rect(d,x+1,y+1,x+w-1,y+1,"#cfeff6")
    # droplets
    px(d,[(11,3),(22,2),(13,6),(21,5),(19,1)],"#ffffff")
    # pool + foam
    rect(d,12,23,22,26,"#146b8c");rect(d,13,24,21,26,"#35b8da");rect(d,15,25,19,25,"#7fe0f0")
    px(d,[(12,22),(14,22),(20,22),(22,22),(13,23),(21,23)],"#ffffff")
    return im

def tile():
    im,d=new("#efe5c6")
    OL="#5f4e33"
    # columns left/right
    for x0 in (1,28):
        rect(d,x0,6,x0+4,26,OL);rect(d,x0+1,7,x0+3,26,"#f6efd8");rect(d,x0+1,7,x0+1,26,"#fffdf0");rect(d,x0+3,7,x0+3,26,"#d9cca4")
        rect(d,x0-1,5,x0+5,6,OL);rect(d,x0,5,x0+4,5,"#e7dcb9")
    # main arch wall
    rect(d,6,2,27,26,OL)
    rect(d,7,3,26,26,"#f6efd8")
    for y in range(6,26,4):rect(d,7,y,26,y,"#d9cca4")
    for r,y in enumerate(range(3,26,4)):
        off=0 if r%2==0 else 3
        for x in range(7+off,27,6):rect(d,x,y,x,y+3,"#d9cca4")
    rect(d,7,3,26,3,"#fffdf0")
    # arch opening
    d.rounded_rectangle((10,6,23,26),radius=7,fill=OL)
    d.rounded_rectangle((11,7,22,26),radius=6,fill="#6a5a3a")
    d.rounded_rectangle((12,8,21,26),radius=5,fill="#9fdfe8")
    rect(d,12,14,21,26,"#9fdfe8")
    rect(d,12,10,21,12,"#c9f0f4");rect(d,14,9,18,9,"#ffffff")
    rect(d,12,16,21,26,"#2fb7b9");rect(d,12,16,21,16,"#7fdad8")
    rect(d,12,20,21,26,"#1f9ea4")
    for x0,y in ((13,18),(17,18),(14,21),(18,23),(13,24)):rect(d,x0,y,x0+2,y,"#bff3f0")
    rect(d,11,26,22,26,"#157a85")
    # keystone
    rect(d,15,5,18,6,"#c7b88a");rect(d,16,5,17,5,"#fffdf0")
    return im

def rift():
    im,d=new("#7e72ad")
    rect(d,0,0,33,4,"#6a5e9a");rect(d,0,5,33,9,"#8a7fba");rect(d,0,10,33,13,"#a79ccc")
    rect(d,0,14,33,26,"#3d3068");rect(d,0,14,33,14,"#6b5fa0")
    for x0,y in ((2,16),(24,17),(6,20),(26,22),(13,24),(1,25),(22,26)):rect(d,x0,y,x0+4,y,"#5a4a90")
    for x0,y in ((3,18),(27,19),(9,23)):rect(d,x0,y,x0+2,y,"#7c6cb8")
    for x,y in ((4,3),(28,2),(23,7),(9,6),(30,10)):px(d,[(x,y)],"#e0d8ff")
    # rocks
    d.polygon([(0,5),(10,0),(13,10),(8,18),(12,27),(0,27)],fill="#1d1540")
    d.polygon([(34,3),(24,0),(21,9),(26,17),(22,27),(34,27)],fill="#1d1540")
    d.polygon([(0,6),(9,2),(11,10),(6,18),(9,27),(0,27)],fill="#32275c")
    d.polygon([(34,4),(25,2),(23,9),(28,17),(25,27),(34,27)],fill="#32275c")
    d.line([(1,8),(6,5)],fill="#5a4a90");d.line([(33,6),(28,4)],fill="#5a4a90")
    d.line([(2,14),(6,12)],fill="#4a3c7a");d.line([(32,13),(28,11)],fill="#4a3c7a")
    # crack
    pts=[(15,0),(20,0),(18,5),(22,9),(19,13),(23,18),(20,22),(22,27),(13,27),(15,22),(11,17),(16,13),(11,9),(15,5)]
    d.polygon(pts,fill="#120b2a")
    pts2=[(16,1),(19,1),(17,5),(20,9),(17,13),(21,18),(18,22),(19,26),(15,26),(16,22),(13,17),(17,13),(13,9),(16,5)]
    d.polygon(pts2,fill="#c836b8")
    d.line([(17,3),(17,7),(18,10),(17,14),(18,19),(17,24)],fill="#ff9be8")
    px(d,[(13,10),(21,16),(14,19)],"#58e0f0")
    # floating fragments
    rect(d,24,10,26,11,"#1d1540");rect(d,24,10,25,10,"#5a4a90");rect(d,7,8,8,9,"#1d1540")
    return im

def deep():
    im,d=new("#0d1f33")
    OL="#050f1a"
    # cave ring
    d.ellipse((4,-2,29,28),fill=OL)
    d.ellipse((6,0,27,26),fill="#1d4259")
    d.ellipse((7,1,26,25),fill="#12303f")
    d.ellipse((9,3,24,23),fill="#15433f")
    d.ellipse((11,5,22,20),fill="#1f7f78")
    d.ellipse((13,7,20,17),fill="#4fd0b8")
    d.ellipse((15,9,18,14),fill="#b8fff0")
    # rock highlight on ring
    px(d,[(8,6),(7,9),(8,12),(25,7),(26,10),(24,13)],"#2f6f87")
    # side walls
    d.polygon([(0,0),(6,0),(4,10),(5,18),(3,27),(0,27)],fill="#16364a")
    d.polygon([(34,0),(28,0),(30,10),(29,18),(31,27),(34,27)],fill="#16364a")
    d.line([(1,4),(3,4)],fill="#2b6179");d.line([(31,6),(33,6)],fill="#2b6179")
    # seabed rocks
    d.polygon([(0,27),(0,22),(7,23),(12,25),(22,25),(27,23),(34,22),(34,27)],fill=OL)
    d.line([(1,22),(6,23)],fill="#1d4259");d.line([(28,23),(33,22)],fill="#1d4259")
    # coral
    for x,y,c in ((3,18,"#2fd8c4"),(7,21,"#3fe8b0"),(27,19,"#2fd8c4"),(31,20,"#3fe8b0")):
        rect(d,x,y,x,y+3,c);px(d,[(x-1,y),(x+1,y),(x-1,y+1),(x+1,y-1)],c)
    px(d,[(14,6),(21,9),(11,14),(22,17),(17,4)],"#9ff5e4")
    return im

def cosmos():
    im,d=new("#241c4e")
    rect(d,0,0,33,4,"#1a1440")
    # nebula
    d.ellipse((-4,2,14,10),fill="#3a2a78");d.ellipse((20,0,38,8),fill="#34286c")
    d.ellipse((0,3,10,8),fill="#4c3a96")
    rect(d,0,15,33,26,"#4d36a0");rect(d,0,15,33,15,"#9a7de0")
    rect(d,0,16,33,19,"#5a40b0")
    for x0,y in ((2,18),(23,17),(8,21),(26,22),(14,24),(1,25),(21,26),(29,19)):rect(d,x0,y,x0+4,y,"#7a5cd0")
    for x,y in ((3,6),(9,10),(29,5),(31,11),(25,3),(5,13),(32,14),(13,2),(21,13)):px(d,[(x,y)],"#e8e0ff")
    px(d,[(29,4),(28,5),(30,5),(29,6)],"#ffffff");px(d,[(5,4),(4,5),(6,5),(5,6)],"#ffffff")
    cx,cy=17,9
    d.ellipse((cx-12,cy-3,cx+12,cy+3),outline="#1a1240")
    d.ellipse((cx-11,cy-2,cx+11,cy+2),outline="#cdb8f0")
    d.ellipse((cx-7,cy-7,cx+7,cy+7),fill="#4a2410")
    d.ellipse((cx-6,cy-6,cx+6,cy+6),fill="#e0954a")
    d.pieslice((cx-6,cy-6,cx+6,cy+6),25,155,fill="#a85e28")
    rect(d,cx-5,cy-3,cx+5,cy-3,"#f0b868");rect(d,cx-6,cy-1,cx+6,cy-1,"#c97a38")
    px(d,[(cx-4,cy-5),(cx-3,cy-5),(cx-5,cy-4)],"#ffe0a8")
    d.arc((cx-11,cy-2,cx+11,cy+2),5,175,fill="#e4d4ff")
    d.arc((cx-12,cy-3,cx+12,cy+3),5,175,fill="#1a1240")
    # reflection
    rect(d,12,17,22,17,"#d8c4ff");rect(d,14,19,20,19,"#b89aee");rect(d,15,21,19,21,"#9a7de0")
    px(d,[(17,23)],"#7a5cd0")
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
    sh.save("/tmp/pil2.png")
