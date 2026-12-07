from draw4 import *
import draw2,draw3,draw4,sys
def fall():
    im,d=new("#9fd8ee")
    rect(d,0,0,33,4,"#7cc4e4");dith(d,0,5,33,6,"#7cc4e4",0)
    # clouds top
    for x,y,w in ((2,1,7),(24,2,8),(12,0,8)):rect(d,x,y,x+w,y,"#ffffff");rect(d,x+1,y+1,x+w-1,y+1,"#e4f4fa")
    OL="#1b2a34"
    # cliffs low left/right
    d.polygon([(0,12),(8,12),(11,18),(10,27),(0,27)],fill=OL)
    d.polygon([(0,13),(7,13),(10,18),(9,27),(0,27)],fill="#6a7b84")
    d.polygon([(0,13),(3,13),(4,20),(3,27),(0,27)],fill="#8fa2aa")
    d.polygon([(34,12),(26,12),(23,18),(24,27),(34,27)],fill=OL)
    d.polygon([(34,13),(27,13),(24,18),(25,27),(34,27)],fill="#566870")
    d.polygon([(34,13),(31,13),(30,20),(31,27),(34,27)],fill="#738690")
    rect(d,0,12,7,12,"#5e9a4a");rect(d,27,12,33,12,"#5e9a4a");px(d,[(3,11),(30,11),(5,11)],"#7bc062")
    # water column (outlined) rising to sky
    rect(d,12,3,21,27,"#0f5a78");rect(d,13,3,20,27,"#2aa6cc");rect(d,14,3,19,27,"#6fd8ee");rect(d,16,3,17,27,"#d4f8ff")
    # big up arrow in water
    d.polygon([(16,2),(10,9),(23,9)],fill="#ffffff") if False else None
    d.polygon([(16,3),(11,10),(22,10)],fill="#0f5a78");d.polygon([(16,4),(12,9),(21,9)],fill="#ffffff")
    rect(d,15,10,17,16,"#ffffff");rect(d,14,10,14,16,"#0f5a78");rect(d,18,10,18,16,"#0f5a78")
    # flow dashes
    for y in (18,22):rect(d,15,y,17,y+1,"#ffffff")
    # splash at top (water leaving ground upward)
    px(d,[(10,1),(22,0),(12,3),(20,2),(8,4),(24,5),(9,7),(23,8)],"#ffffff")
    # pool base
    rect(d,9,24,24,26,"#0f5a78");rect(d,10,25,23,26,"#2aa6cc");rect(d,12,25,20,25,"#6fd8ee")
    px(d,[(9,23),(11,23),(22,23),(24,23),(10,22),(23,22)],"#ffffff")
    return im
def rift():
    im,d=new("#1a1238")
    # night sky above sea
    rect(d,0,0,33,15,"#2a2058");dith(d,0,12,33,15,"#1a1238",0)
    for x,y in ((3,2),(29,3),(6,9),(27,11),(1,13),(32,7)):px(d,[(x,y)],"#e0d8ff")
    # rift: tall lens-shaped tear in sky with bright interior
    d.polygon([(17,0),(24,8),(21,16),(17,19),(13,16),(10,8)],fill="#0d0720")
    d.polygon([(17,1),(22,8),(20,15),(17,18),(14,15),(12,8)],fill="#7a2ab8")
    d.polygon([(17,3),(20,8),(19,14),(17,16),(15,14),(14,8)],fill="#d63fe0")
    d.polygon([(17,5),(18,8),(18,13),(17,14),(16,13),(16,8)],fill="#ffd6fa")
    px(d,[(15,7),(19,10),(16,12)],"#58e0f0")
    # cracks radiating
    d.line([(10,8),(5,6),(2,7)],fill="#0d0720");d.line([(24,8),(29,5),(32,6)],fill="#0d0720")
    d.line([(13,3),(10,1)],fill="#0d0720");d.line([(21,3),(24,0)],fill="#0d0720")
    d.line([(10,9),(6,12)],fill="#0d0720");d.line([(24,9),(28,12)],fill="#0d0720")
    px(d,[(5,6),(29,5),(10,1),(24,0)],"#d63fe0")
    # sea
    rect(d,0,16,33,26,"#2a2a6a");rect(d,0,16,33,16,"#6a5ab0");rect(d,0,17,33,20,"#352f7a");dith(d,0,21,33,26,"#241e58",1)
    # reflection of rift
    rect(d,16,18,18,18,"#d63fe0");rect(d,15,20,19,20,"#a02ac0");rect(d,16,22,18,22,"#7a2ab8");rect(d,17,24,17,24,"#58e0f0")
    for x0,y in ((3,19),(24,19),(7,23),(26,24),(12,25),(2,26),(22,26)):rect(d,x0,y,x0+3,y,"#5a4aa0")
    # black rocks
    d.polygon([(0,26),(0,20),(4,18),(7,22),(9,26)],fill="#0d0720");d.polygon([(34,26),(34,19),(30,17),(27,22),(25,26)],fill="#0d0720")
    px(d,[(4,19),(3,20),(30,18),(29,19)],"#5a4aa0")
    return im
def deep():
    im,d=new("#08182a")
    rect(d,0,0,33,8,"#143e5c");rect(d,0,9,33,17,"#0e2c44");dith(d,0,8,33,9,"#143e5c",0);dith(d,0,17,33,18,"#0e2c44",1)
    # light beams from top
    d.polygon([(8,0),(13,0),(15,26),(5,26)],fill="#12445a");d.polygon([(22,0),(27,0),(30,26),(19,26)],fill="#12445a")
    dith(d,9,0,12,10,"#2a7a88",0);dith(d,23,0,26,10,"#2a7a88",1)
    # jellyfish (big)
    d.ellipse((12,5,22,13),fill="#0a3f48");d.ellipse((13,6,21,12),fill="#4fd8c8");d.ellipse((14,7,20,10),fill="#9ff5e8")
    rect(d,13,10,21,13,"#4fd8c8") if False else None
    rect(d,12,11,22,12,"#2aa898")
    px(d,[(15,8),(16,8)],"#ffffff")
    for x in (13,15,17,19,21):
        for i,y in enumerate(range(13,22)):
            px(d,[(x+(1 if (i//2)%2 else 0),y)],"#3ac8b8" if i<6 else "#1f7f78")
    # small jellyfish
    d.ellipse((4,14,8,18),fill="#2a8a96");rect(d,5,15,7,16,"#7fe8e0")
    for x in (5,7):d.line([(x,18),(x,22)],fill="#1f7f78")
    # bubbles
    px(d,[(27,6),(28,10),(26,14),(3,6),(5,10),(30,18),(9,18)],"#7fd8e8")
    # seabed
    d.polygon([(0,27),(0,23),(6,24),(11,25),(23,25),(28,24),(34,22),(34,27)],fill="#040c16")
    d.line([(1,23),(5,24)],fill="#1d4259");d.line([(29,23),(33,22)],fill="#1d4259")
    for x,y,c in ((3,20,"#2fd8c4"),(28,19,"#3fe8b0"),(31,20,"#2fd8c4"),(8,22,"#3fe8b0")):
        rect(d,x,y,x,y+3,c);px(d,[(x-1,y),(x+1,y),(x-1,y+1),(x+1,y-1)],c)
    return im
draw2.ICONS=[draw4.lake,fall,draw2.tile,rift,deep,draw3.cosmos]
if __name__=="__main__":
    out=sys.argv[1]
    ims=[f() for f in draw2.ICONS]
    for i,im in enumerate(ims):im.save(f"{out}/spot{i}.png")
    S=8
    sh=Image.new("RGB",(W*S*3+20,H*S*2+10),(40,40,40))
    for i,im in enumerate(ims):sh.paste(im.convert("RGB").resize((W*S,H*S),Image.NEAREST),((i%3)*(W*S+10),(i//3)*(H*S+10)))
    sh.save("/tmp/pil5.png")
