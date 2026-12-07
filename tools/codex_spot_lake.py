from draw3 import *
import draw2,draw3
def pine(d,x,y,h,c="#1f4a32",hi="#2f6a45"):
    for i in range(h):
        w=i//2+1
        rect(d,x-w,y+i,x+w,y+i,c)
        if i%2==0:px(d,[(x-w,y+i)],hi)
    rect(d,x,y+h,x,y+h+1,"#2a1a0e")
def lake():
    im,d=new("#8fcdd8")
    rect(d,0,4,33,6,"#b8dcc0");rect(d,0,7,33,9,"#f0e0a0");rect(d,0,10,33,12,"#f6c27a")
    dith(d,0,3,33,3,"#b8dcc0",0);dith(d,0,6,33,6,"#f0e0a0",1);dith(d,0,9,33,9,"#f6c27a",0)
    d.ellipse((24,6,29,11),fill="#fff2b0");rect(d,25,7,28,9,"#ffffff")
    rect(d,3,2,9,2,"#ffffff");rect(d,5,1,8,1,"#ffffff");rect(d,22,2,27,2,"#fff4dc")
    d.polygon([(0,14),(0,10),(5,6),(11,12),(16,8),(23,14)],fill="#7a94b0");d.polygon([(34,14),(34,9),(30,7),(25,14)],fill="#6f88a8")
    px(d,[(5,7),(4,8),(16,9),(15,10),(30,8)],"#c8d6e6")
    rect(d,0,13,33,16,"#1a4430")
    for x,y,h in ((2,6,9),(6,8,7),(29,6,9),(32,8,7)):pine(d,x,y,h)
    for x,y,h in ((9,9,6),(25,9,6)):pine(d,x,y,h,"#143a28","#245a3a")
    # cabin
    rect(d,13,11,20,16,"#1a0f08");rect(d,14,12,19,16,"#a8693a");rect(d,14,13,19,13,"#8a5430");rect(d,14,15,19,15,"#8a5430")
    d.polygon([(12,12),(16,7),(21,12)],fill="#1a0f08");d.polygon([(13,11),(16,8),(20,11)],fill="#7a4524");px(d,[(15,9),(14,10)],"#b8713a")
    rect(d,15,13,16,14,"#ffe08a");rect(d,18,13,18,16,"#4a2c14")
    # water
    rect(d,0,17,33,26,"#2f8fa0");rect(d,0,17,33,17,"#1f5a6a")
    rect(d,0,18,33,19,"#37a0ae");dith(d,0,20,33,22,"#37a0ae",0)
    for x0,y,w in ((25,18,3),(24,19,5),(25,21,3),(26,23,2)):rect(d,x0,y,x0+w,y,"#f6dc90")
    for x0,y in ((4,18),(12,18),(18,19),(5,25),(15,25),(29,24),(23,26)):rect(d,x0,y,x0+3,y,"#7fd0d8")
    for x0,y in ((8,19),(20,22),(30,21)):rect(d,x0,y,x0+2,y,"#1f6f86")
    # pier (side view)
    OL="#1a0f08"
    rect(d,0,20,23,22,OL);rect(d,0,20,22,20,"#d89a60");rect(d,0,21,22,21,"#b27a40");rect(d,0,22,22,22,"#8a5430")
    for x in range(3,22,4):px(d,[(x,21)],"#6b4423")
    for x in (2,9,16,22):
        rect(d,x,23,x+1,26,OL);rect(d,x,23,x,26,"#6b4423")
    # lantern at end
    rect(d,22,17,22,20,OL);rect(d,21,15,23,16,OL);rect(d,22,15,22,16,"#ffe08a")
    # reeds
    for x,y in ((26,23),(28,22),(31,23)):rect(d,x,y,x,y+3,"#3f7a3a");px(d,[(x,y-1)],"#8a5430")
    return im
draw2.ICONS=[lake,draw3.fall,draw2.tile,draw3.rift,draw3.deep,draw3.cosmos]
if __name__=="__main__":
    out=sys.argv[1] if False else __import__('sys').argv[1]
    im=lake();im.save(f"{out}/spot0.png")
    im.convert("RGB").resize((W*10,H*10),Image.NEAREST).save("/tmp/lake2.png")
