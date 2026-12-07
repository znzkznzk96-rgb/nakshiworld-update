from draw2 import *
import draw2
def dith(d,x0,y0,x1,y1,c,par=0):
    for y in range(y0,y1+1):
        for x in range(x0,x1+1):
            if (x+y)%2==par:px(d,[(x,y)],c)

def fall():
    im,d=new("#b9e3e8")
    rect(d,0,0,33,5,"#a2d6e2");dith(d,0,6,33,8,"#a2d6e2")
    OL="#1b2a34"
    d.polygon([(0,0),(10,0),(12,10),(11,20),(13,27),(0,27)],fill=OL)
    d.polygon([(0,0),(9,0),(11,10),(10,20),(11,27),(0,27)],fill="#6a7b84")
    d.polygon([(0,0),(4,0),(5,12),(3,27),(0,27)],fill="#8fa2aa")
    dith(d,5,0,8,26,"#5a6b74",0)
    d.polygon([(34,0),(24,0),(22,10),(23,20),(21,27),(34,27)],fill=OL)
    d.polygon([(34,0),(25,0),(23,10),(24,20),(23,27),(34,27)],fill="#566870")
    d.polygon([(34,0),(30,0),(29,12),(31,27),(34,27)],fill="#738690")
    dith(d,25,0,28,26,"#46565e",1)
    for (x0,y0,x1,y1) in ((0,5,7,5),(1,12,8,12),(0,19,6,19),(27,8,33,8),(26,15,32,15),(28,22,33,22)):
        d.line([(x0,y0),(x1,y1)],fill="#3e4e56");d.line([(x0,y0+1),(x1,y1+1)],fill="#8fa2aa" if x0<10 else "#7c909a")
    # moss ledges
    for x,y in ((7,5),(8,5),(9,6),(6,12),(7,12),(8,13),(25,8),(26,8),(24,15),(25,15)):px(d,[(x,y)],"#5e9a4a")
    px(d,[(8,4),(25,7)],"#7bc062")
    # stream
    d.polygon([(13,27),(21,27),(24,12),(28,0),(6,0),(10,12)],fill="#0f5a78")
    d.polygon([(14,27),(20,27),(23,12),(26,0),(8,0),(11,12)],fill="#2aa6cc")
    d.polygon([(15,27),(19,27),(21,12),(24,0),(10,0),(13,12)],fill="#6fd8ee")
    rect(d,16,0,17,27,"#d4f8ff")
    for y in (3,10,17):
        px(d,[(16,y),(17,y),(15,y+1),(18,y+1),(14,y+2),(19,y+2)],"#ffffff")
    for y in (6,13,20):px(d,[(13,y),(21,y)],"#9fe8f8")
    # spray at top
    for x,y,w in ((5,0,6),(20,0,8),(9,1,5),(22,1,5)):rect(d,x,y,x+w,y,"#f0fdff");rect(d,x+1,y+1,x+w-1,y+1,"#cfeff6")
    px(d,[(11,4),(23,3),(13,7),(21,6),(19,1),(12,1),(25,5),(9,6)],"#ffffff")
    # pool + foam
    rect(d,11,24,23,26,"#0f5a78");rect(d,12,25,22,26,"#2aa6cc");rect(d,14,25,19,25,"#6fd8ee");rect(d,15,26,18,26,"#d4f8ff")
    px(d,[(11,23),(13,23),(21,23),(23,23),(12,22),(22,22),(10,24),(24,24)],"#ffffff")
    return im

def rift():
    im,d=new("#7e72ad")
    rect(d,0,0,33,4,"#6a5e9a");dith(d,0,5,33,6,"#6a5e9a")
    rect(d,0,7,33,10,"#8a7fba");dith(d,0,11,33,12,"#8a7fba");rect(d,0,11,33,13,"#a79ccc") if False else None
    rect(d,0,13,33,13,"#a79ccc")
    rect(d,0,14,33,26,"#3d3068");rect(d,0,14,33,14,"#7a6eb0")
    for x0,y in ((2,16),(24,17),(6,20),(26,22),(13,24),(1,25),(22,26)):rect(d,x0,y,x0+4,y,"#5a4a90")
    for x0,y in ((3,18),(27,19),(9,23),(20,25)):rect(d,x0,y,x0+2,y,"#7c6cb8")
    for x,y in ((4,3),(28,2),(23,7),(9,6),(30,10),(15,2)):px(d,[(x,y)],"#e0d8ff")
    d.polygon([(0,5),(10,0),(13,10),(8,18),(12,27),(0,27)],fill="#150f36")
    d.polygon([(34,3),(24,0),(21,9),(26,17),(22,27),(34,27)],fill="#150f36")
    d.polygon([(0,6),(9,2),(11,10),(6,18),(9,27),(0,27)],fill="#2a2052")
    d.polygon([(34,4),(25,2),(23,9),(28,17),(25,27),(34,27)],fill="#2a2052")
    dith(d,0,8,6,26,"#382c66",0);dith(d,28,8,33,26,"#382c66",1)
    d.line([(1,8),(6,5)],fill="#6a5aa0");d.line([(33,6),(28,4)],fill="#6a5aa0")
    d.line([(2,14),(6,12)],fill="#4a3c7a");d.line([(32,13),(28,11)],fill="#4a3c7a")
    d.line([(1,21),(5,19)],fill="#4a3c7a");d.line([(33,20),(29,18)],fill="#4a3c7a")
    # rock edges lit by crack
    for p in ((10,9),(11,6),(9,13),(12,20),(23,8),(22,14),(24,20),(21,23)):px(d,[p],"#9a3aa8")
    pts=[(15,0),(20,0),(18,5),(22,9),(19,13),(23,18),(20,22),(22,27),(13,27),(15,22),(11,17),(16,13),(11,9),(15,5)]
    d.polygon(pts,fill="#0d0720")
    pts2=[(16,1),(19,1),(17,5),(20,9),(17,13),(21,18),(18,22),(19,26),(15,26),(16,22),(13,17),(17,13),(13,9),(16,5)]
    d.polygon(pts2,fill="#c836b8")
    d.line([(17,3),(17,7),(18,10),(17,14),(18,19),(17,24)],fill="#ff9be8")
    px(d,[(17,2),(18,8),(17,16),(18,21)],"#ffffff")
    # branches
    d.line([(13,9),(11,8),(10,10)],fill="#c836b8");d.line([(20,16),(22,15),(23,16)],fill="#c836b8");d.line([(14,19),(12,20),(11,22)],fill="#c836b8")
    px(d,[(10,7),(23,13),(12,24),(21,10)],"#58e0f0")
    rect(d,24,10,26,11,"#150f36");rect(d,24,10,25,10,"#6a5aa0");rect(d,7,8,8,9,"#150f36");px(d,[(7,8)],"#6a5aa0")
    return im

def deep():
    im,d=new("#0a1a2c")
    OL="#040c16"
    d.ellipse((3,-3,30,29),fill=OL)
    d.ellipse((5,-1,28,27),fill="#1d4259")
    d.ellipse((6,0,27,26),fill="#102a3c")
    d.ellipse((7,2,26,24),fill="#081a28")
    # glow gradient rings toward bottom center
    d.ellipse((9,8,24,25),fill="#0f3a44");d.ellipse((11,11,22,25),fill="#17615f");d.ellipse((13,14,20,25),fill="#2aa898");d.ellipse((15,17,18,25),fill="#8ff0dc")
    dith(d,8,4,25,10,"#0f2e40",0)
    # light shaft from top
    d.polygon([(14,2),(19,2),(21,16),(12,16)],fill="#0f3f48");d.polygon([(15,2),(18,2),(19,16),(14,16)],fill="#17615f")
    rect(d,16,2,17,15,"#2aa898")
    # stalactites
    for x,h in ((8,5),(11,3),(21,4),(24,6)):
        d.polygon([(x-1,1),(x+1,1),(x,h+1)],fill="#16364a");px(d,[(x,h)],"#2b6179")
    # rim highlights
    px(d,[(6,6),(5,9),(6,12),(27,7),(28,10),(27,13),(9,3),(24,3)],"#3f8aa5")
    d.polygon([(0,0),(5,0),(3,10),(4,18),(2,27),(0,27)],fill="#16364a")
    d.polygon([(34,0),(29,0),(31,10),(30,18),(32,27),(34,27)],fill="#16364a")
    d.line([(1,4),(3,4)],fill="#2b6179");d.line([(31,6),(33,6)],fill="#2b6179");d.line([(1,12),(2,12)],fill="#2b6179");d.line([(32,15),(33,15)],fill="#2b6179")
    d.polygon([(0,27),(0,22),(7,23),(12,25),(22,25),(27,23),(34,22),(34,27)],fill=OL)
    d.line([(1,22),(6,23)],fill="#1d4259");d.line([(28,23),(33,22)],fill="#1d4259");d.line([(13,25),(21,25)],fill="#17615f")
    for x,y,c,c2 in ((2,17,"#2fd8c4","#8ff5e8"),(6,20,"#3fe8b0","#b8ffe0"),(28,18,"#2fd8c4","#8ff5e8"),(31,19,"#3fe8b0","#b8ffe0")):
        rect(d,x,y,x,y+4,c);px(d,[(x-1,y),(x+1,y),(x-1,y+1),(x+1,y-1),(x-1,y+3),(x+1,y+3)],c);px(d,[(x,y-1)],c2)
    px(d,[(12,6),(22,8),(10,14),(23,16),(17,5),(14,12),(20,13)],"#9ff5e4")
    return im

def cosmos():
    im,d=new("#241c4e")
    rect(d,0,0,33,3,"#190f3a")
    d.ellipse((-4,1,14,10),fill="#3a2a78");d.ellipse((20,-1,38,8),fill="#34286c");d.ellipse((0,3,11,8),fill="#4c3a96");d.ellipse((24,1,34,6),fill="#47368c")
    dith(d,0,9,33,12,"#2e2262",0)
    rect(d,0,15,33,26,"#4d36a0");rect(d,0,15,33,15,"#a888ee")
    rect(d,0,16,33,19,"#5a40b0");dith(d,0,20,33,22,"#5a40b0",1)
    for x0,y in ((2,18),(23,17),(8,21),(26,22),(14,24),(1,25),(21,26),(29,19),(5,17)):rect(d,x0,y,x0+4,y,"#7a5cd0")
    for x,y in ((3,6),(9,10),(30,6),(31,12),(25,3),(5,13),(32,14),(13,2),(21,13),(1,9),(28,11)):px(d,[(x,y)],"#e8e0ff")
    px(d,[(29,4),(28,5),(30,5),(29,6),(29,5)],"#ffffff");px(d,[(5,4),(4,5),(6,5),(5,6),(5,5)],"#ffffff")
    cx,cy=17,9
    d.ellipse((cx-13,cy-3,cx+13,cy+3),outline="#150e34");d.ellipse((cx-12,cy-2,cx+12,cy+2),outline="#9a84d8");d.ellipse((cx-11,cy-1,cx+11,cy+1),outline="#cdb8f0")
    d.ellipse((cx-7,cy-7,cx+7,cy+7),fill="#4a2410")
    d.ellipse((cx-6,cy-6,cx+6,cy+6),fill="#e0954a")
    # bands
    for y,c in ((cy-5,"#f0b868"),(cy-3,"#c97a38"),(cy-1,"#f0b868"),(cy+2,"#c97a38"),(cy+4,"#b8682c")):
        for x in range(cx-6,cx+7):
            if (x-cx)**2+(y-cy)**2<=34:px(d,[(x,y)],c)
    # terminator shading
    for y in range(cy-6,cy+7):
        for x in range(cx+1,cx+7):
            if (x-cx)**2+(y-cy)**2<=36 and (x+y)%2==0:px(d,[(x,y)],"#8a4c20")
    px(d,[(cx-4,cy-5),(cx-3,cy-5),(cx-5,cy-4),(cx-4,cy-4)],"#ffe0a8")
    # front ring over planet
    d.arc((cx-11,cy-1,cx+11,cy+1),0,180,fill="#e8dcff");d.arc((cx-12,cy-2,cx+12,cy+2),0,180,fill="#9a84d8");d.arc((cx-13,cy-3,cx+13,cy+3),0,180,fill="#150e34")
    rect(d,12,17,22,17,"#d8c4ff");rect(d,14,19,20,19,"#b89aee");rect(d,15,21,19,21,"#9a7de0")
    px(d,[(17,23),(16,17),(18,17)],"#f0b868")
    px(d,[(4,22),(29,23),(10,19)],"#e8e0ff")
    return im
draw2.ICONS=[draw2.lake,fall,draw2.tile,rift,deep,cosmos]
if __name__=="__main__":
    import sys
    out=sys.argv[1]
    ims=[f() for f in draw2.ICONS]
    for i,im in enumerate(ims):im.save(f"{out}/spot{i}.png")
    S=8
    sh=Image.new("RGB",(W*S*3+20,H*S*2+10),(40,40,40))
    for i,im in enumerate(ims):sh.paste(im.convert("RGB").resize((W*S,H*S),Image.NEAREST),((i%3)*(W*S+10),(i//3)*(H*S+10)))
    sh.save("/tmp/pil3.png")
