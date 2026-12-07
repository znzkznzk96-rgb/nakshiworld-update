from draw5 import *
from PIL import ImageEnhance
import draw2,draw3,draw4,draw5,sys
def boost(im,k=1.45):
    r=ImageEnhance.Color(im.convert("RGB")).enhance(k);r=ImageEnhance.Contrast(r).enhance(1.06);return r.convert("RGBA")
def fall():
    im,d=new("#3fb8f5")
    rect(d,0,0,33,3,"#2a9fe8");rect(d,0,4,33,12,"#6fd4ff");dith(d,0,3,33,4,"#6fd4ff",0)
    for x,y,w in ((2,6,7),(23,8,8)):rect(d,x,y,x+w,y,"#ffffff");rect(d,x+1,y-1,x+w-1,y-1,"#ffffff");rect(d,x,y+1,x+w,y+1,"#cfeeff")
    OL="#3a1408"
    d.polygon([(0,11),(8,11),(11,18),(10,27),(0,27)],fill=OL)
    d.polygon([(0,12),(7,12),(10,18),(9,27),(0,27)],fill="#c0663a")
    d.polygon([(0,12),(3,12),(4,20),(3,27),(0,27)],fill="#e8905a")
    dith(d,5,12,8,26,"#8a4528",0)
    d.polygon([(34,11),(26,11),(23,18),(24,27),(34,27)],fill=OL)
    d.polygon([(34,12),(27,12),(24,18),(25,27),(34,27)],fill="#a8522e")
    d.polygon([(34,12),(31,12),(30,20),(31,27),(34,27)],fill="#d07a48")
    dith(d,25,12,28,26,"#7a3820",1)
    for (x0,y0,x1,y1) in ((0,17,7,17),(1,22,8,22),(27,16,33,16),(26,22,32,22)):d.line([(x0,y0),(x1,y1)],fill="#6a2c14")
    rect(d,0,11,7,11,"#4ad830");rect(d,27,11,33,11,"#4ad830");px(d,[(2,10),(5,10),(29,10),(31,10),(7,12),(26,12)],"#8aff5a")
    # sky lake at top (water rises into it)
    d.ellipse((6,-5,27,6),fill="#0a5a9a");d.ellipse((7,-4,26,5),fill="#1fa0e8");d.ellipse((9,-3,24,3),fill="#4ad0ff")
    rect(d,12,0,16,0,"#ffffff");rect(d,18,1,21,1,"#ffffff")
    # stream widening upward, wavy ribbons
    d.polygon([(12,27),(21,27),(23,14),(24,5),(9,5),(11,14)],fill="#0a5a9a")
    d.polygon([(13,27),(20,27),(22,14),(23,5),(10,5),(12,14)],fill="#1fb8f0")
    d.polygon([(14,27),(19,27),(21,14),(22,5),(11,5),(13,14)],fill="#6fe8ff")
    for y,xs in ((24,(15,17)),(20,(16,18)),(16,(15,17)),(12,(14,16)),(8,(15,18))):
        rect(d,xs[0],y,xs[1]+1,y,"#ffffff");px(d,[(xs[1]+2,y-1)],"#ffffff")
    px(d,[(9,2),(24,2),(11,7),(22,8),(7,5),(26,6),(13,10),(20,11)],"#ffffff")
    # pool
    rect(d,9,24,24,26,"#0a5a9a");rect(d,10,25,23,26,"#1fb8f0");rect(d,12,25,20,25,"#6fe8ff")
    px(d,[(9,23),(11,23),(22,23),(24,23)],"#ffffff")
    return im
def rift():
    im,d=new("#2a0a1e")
    rect(d,0,0,33,15,"#3a0f28");dith(d,0,0,33,15,"#1c0612",0) if False else None
    rect(d,0,0,33,6,"#240818");dith(d,0,7,33,9,"#240818",0)
    for x,y in ((3,2),(29,3),(6,9),(27,11),(1,13),(32,7)):px(d,[(x,y)],"#ffd06a")
    d.polygon([(17,0),(25,8),(21,16),(17,19),(13,16),(9,8)],fill="#080208")
    d.polygon([(17,1),(23,8),(20,15),(17,18),(14,15),(11,8)],fill="#e02a2a")
    d.polygon([(17,3),(21,8),(19,14),(17,16),(15,14),(13,8)],fill="#ff8a1a")
    d.polygon([(17,5),(19,8),(18,13),(17,14),(16,13),(15,8)],fill="#fff0a0")
    px(d,[(14,7),(20,11),(15,12)],"#ffffff")
    d.line([(9,8),(4,6),(1,7)],fill="#080208");d.line([(25,8),(30,5),(33,6)],fill="#080208")
    d.line([(13,3),(10,1)],fill="#080208");d.line([(21,3),(24,0)],fill="#080208")
    d.line([(10,9),(6,12)],fill="#080208");d.line([(24,9),(28,12)],fill="#080208")
    px(d,[(4,6),(30,5),(10,1),(24,0),(6,12),(28,12)],"#ff8a1a")
    rect(d,0,16,33,26,"#4a1428");rect(d,0,16,33,16,"#a82a38");rect(d,0,17,33,20,"#5a1830");dith(d,0,21,33,26,"#2e0c1a",1)
    rect(d,16,18,18,18,"#ff8a1a");rect(d,15,20,19,20,"#e04a1a");rect(d,16,22,18,22,"#a82a2a");rect(d,17,24,17,24,"#ffd06a")
    for x0,y in ((3,19),(24,19),(7,23),(26,24),(12,25),(2,26),(22,26)):rect(d,x0,y,x0+3,y,"#8a2a40")
    d.polygon([(0,26),(0,20),(4,18),(7,22),(9,26)],fill="#080208");d.polygon([(34,26),(34,19),(30,17),(27,22),(25,26)],fill="#080208")
    px(d,[(4,19),(3,20),(30,18),(29,19),(2,21),(32,20)],"#ff8a1a")
    return im
def deep():
    im,d=new("#041c40")
    rect(d,0,0,33,8,"#0b3a7a");rect(d,0,9,33,17,"#072a5c");dith(d,0,8,33,9,"#0b3a7a",0);dith(d,0,17,33,18,"#072a5c",1)
    d.polygon([(8,0),(13,0),(15,26),(5,26)],fill="#0f4a8a");d.polygon([(22,0),(27,0),(30,26),(19,26)],fill="#0f4a8a")
    dith(d,9,0,12,10,"#1f9fe0",0);dith(d,23,0,26,10,"#1f9fe0",1)
    d.ellipse((12,5,22,13),fill="#05606a");d.ellipse((13,6,21,12),fill="#35f0e0");d.ellipse((14,7,20,10),fill="#b0fff6")
    rect(d,12,11,22,12,"#1fc8c0");px(d,[(15,8),(16,8)],"#ffffff")
    for x in (13,15,17,19,21):
        for i,y in enumerate(range(13,22)):
            px(d,[(x+(1 if (i//2)%2 else 0),y)],"#35f0e0" if i<6 else "#1f9fa0")
    d.ellipse((4,14,8,18),fill="#7a1a6a");rect(d,5,15,7,16,"#ff5ac8");px(d,[(5,15)],"#ffd0f0")
    for x in (5,7):d.line([(x,18),(x,22)],fill="#c83aa8")
    px(d,[(27,6),(28,10),(26,14),(3,6),(5,10),(30,18),(9,18)],"#9fe8ff")
    d.polygon([(0,27),(0,23),(6,24),(11,25),(23,25),(28,24),(34,22),(34,27)],fill="#02101f")
    d.line([(1,23),(5,24)],fill="#1d4a7a");d.line([(29,23),(33,22)],fill="#1d4a7a")
    for x,y,c in ((3,20,"#8aff4a"),(28,19,"#2fe8c0"),(31,20,"#8aff4a"),(8,22,"#2fe8c0")):
        rect(d,x,y,x,y+3,c);px(d,[(x-1,y),(x+1,y),(x-1,y+1),(x+1,y-1)],c)
    return im
def build():
    return [boost(draw4.lake()),fall(),boost(draw2.tile()),rift(),deep(),boost(draw3.cosmos(),1.3)]
if __name__=="__main__":
    out=sys.argv[1];ims=build()
    for i,im in enumerate(ims):im.save(f"{out}/spot{i}.png")
    S=8
    sh=Image.new("RGB",(W*S*3+20,H*S*2+10),(40,40,40))
    for i,im in enumerate(ims):sh.paste(im.convert("RGB").resize((W*S,H*S),Image.NEAREST),((i%3)*(W*S+10),(i//3)*(H*S+10)))
    sh.save("/tmp/pil6.png")
