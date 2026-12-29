"""다이아와 다이아 장비 그림(2.47). 캐릭터·낚싯대와 같은 굵기의 도트로 찍고 검은 외곽선을 두른다.
    python3 automation/shop_art/gear.py game/art/shops
    → gem.png(24칸), gear_dia.png(40칸 × 다섯: 두 번째 낚싯대, 가게 가방, 아이스박스, 어군탐지기, 전동릴), finder.png(66×50 기계 몸통), bell.png(13×8 × 세 모습)"""
import sys,pathlib,math
from PIL import Image,ImageDraw
INK='1c1016'
def rgb(c):return tuple(int(c[i:i+2],16) for i in(0,2,4))+(255,)
class Pic:
    def __init__(s,w,h=0):s.im=Image.new('RGBA',(w,h or w));s.d=ImageDraw.Draw(s.im)
    def dot(s,x,y,c):
        if 0<=x<s.im.width and 0<=y<s.im.height:s.im.putpixel((int(x),int(y)),rgb(c))
    def box(s,x0,y0,x1,y1,c):s.d.rectangle((x0,y0,x1,y1),fill=rgb(c))
    def poly(s,p,c):s.d.polygon(p,fill=rgb(c))
    def line(s,p,c):s.d.line(p,fill=rgb(c))
    def art(s,rows,x,y,pal):
        for b,row in enumerate(rows):
            for a,ch in enumerate(row):
                if ch not in '. ':s.dot(x+a,y+b,pal[ch])
    def rim(s,c=INK):      # 둘레에 한 칸 외곽선
        p=s.im.load();w,h=s.im.size;out=[]
        for y in range(h):
            for x in range(w):
                if p[x,y][3]==0 and any(0<=x+a<w and 0<=y+b<h and p[x+a,y+b][3] for a,b in((1,0),(-1,0),(0,1),(0,-1))):out.append((x,y))
        for x,y in out:s.dot(x,y,c)
    def round(s,x0,y0,x1,y1,tones,cut=2):      # 모서리를 깎은 덩어리: [밝은 데, 몸, 그늘, 짙은 그늘]
        hi,mid,lo,deep=tones
        for y in range(y0,y1+1):
            q=max(0,cut-(y-y0),cut-(y1-y));s.line([(x0+q,y),(x1-q,y)],mid)
        s.line([(x0+cut,y0),(x1-cut,y0)],hi);s.line([(x0,y0+cut),(x0,y1-cut)],hi);s.line([(x1,y0+cut),(x1,y1-cut)],lo);s.line([(x0+cut,y1),(x1-cut,y1)],deep);s.line([(x0+cut-1,y1-1),(x1-cut+1,y1-1)],lo)
def gem():
    P=Pic(24);W,A,B,C,D,E=['ffffff','c9f6ff','7fdcf8','3fa9ea','2a78cf','1c4f9e']
    P.poly([(6,4),(17,4),(21,9),(2,9)],B);P.poly([(6,4),(17,4),(15,9),(8,9)],A);P.poly([(6,4),(8,9),(2,9)],B);P.poly([(17,4),(21,9),(15,9)],C)
    for y in range(10,20):      # 아래로 모이는 세 면
        k=y-9;l=2+k;r=21-k;a=round(8+.36*k);b=round(15-.36*k)
        P.line([(l,y),(r,y)],C);P.line([(l,y),(max(l,a-1),y)],B);P.line([(min(b+1,r),y),(r,y)],D)
        if r-l>5:P.dot(r,y,E)
    P.line([(2,9),(21,9)],'e8fcff');P.line([(8,10),(10,16)],A);P.dot(9,11,A);P.dot(7,5,W);P.dot(8,5,W);P.dot(7,6,W);P.dot(5,11,A);P.dot(6,12,A);P.rim();return P.im
def rod():
    P=Pic(40)
    # 갈래 받침대
    for i in range(20):P.line([(11,37-i),(13,37-i)],'a3653a');P.dot(11,37-i,'d29a5c');P.dot(13,37-i,'6e4022')
    for a,b in((10,17),(9,16),(8,15),(8,14)):P.box(a-1,b-1,a,b,'a3653a');P.dot(a-1,b-1,'d29a5c')
    for a,b in((14,17),(15,16),(16,15),(16,14)):P.box(a,b-1,a+1,b,'8a522c');P.dot(a,b-1,'c08850')
    P.box(9,36,15,37,'6e4022')
    # 대: 손잡이는 굵고 끝은 가늘다. 오른쪽 위로 뻗고 끝이 살짝 휜다
    pts=[(2+i,round(25-i*.62-(max(0,i-20)**2)*-.006)) for i in range(31)]
    for n,(x,y) in enumerate(pts):
        if n<9:P.box(x,y-1,x,y+2,'7a4c2c');P.dot(x,y-1,'c08850');P.dot(x,y+2,'4e2c18')
        else:P.box(x,y-(1 if n<20 else 0),x,y+1,'e8f2fa');P.dot(x,y+1,'7f9fc0')
        if n in(9,16,23):P.box(x,y-1,x,y+1,'e2483c')
    x,y=pts[-1]
    for i in range(y+1,33):P.dot(x+1,i,'ffffff')
    P.rim()
    P.box(x-1,33,x+3,34,'f0503e');P.box(x-1,35,x+3,36,'fff6df');P.dot(x-1,33,'ffa08a')
    for a,b in((-1,32),(0,32),(1,32),(2,32),(3,32),(-2,33),(-2,34),(-2,35),(-2,36),(4,33),(4,34),(4,35),(4,36),(-1,37),(0,37),(1,37),(2,37),(3,37)):P.dot(x+a,b,INK)
    P.art(['..k..','.kYk.','kYYyk','kYYyk','kYYyk','kyyyyk'[:5],'kkkkk','..k..'],24,14,{'k':INK,'Y':'ffe45c','y':'f0a62a'})      # 방울
    for a,b in((21,13),(20,15),(21,18),(31,14),(32,16),(31,19)):P.dot(a,b,'fff1a8')
    return P.im
def bag():
    P=Pic(40)
    P.d.arc((12,2,27,16),180,360,fill=rgb('8a522c'),width=3);P.d.arc((12,2,27,15),190,300,fill=rgb('c08850'),width=1)
    P.round(5,15,34,36,('d8a05c','b0713a','8a522c','6a3c20'),3)
    for y in range(24,35):P.line([(7,y),(8,y)],'c4884a')
    P.box(5,30,34,30,'8a522c');P.box(5,31,34,31,'c4884a')
    # 차양이 달린 덮개
    for i in range(6):
        x=3+i*6;c,l=(('e2483c','ff7a62') if i%2==0 else ('fff6df','ffffff'));lo='a82c2c' if i%2==0 else 'd8c4a0'
        w=5 if i<5 else 3
        P.box(x,10,x+w,20,c);P.line([(x,10),(x+w,10)],l);P.box(x,18,x+w,20,lo);P.line([(x+1,21),(x+w-1,21)],lo)
    P.box(3,8,36,10,'8a522c');P.line([(3,8),(36,8)],'d29a5c');P.rim()
    P.line([(3,11),(36,11)],INK)
    # 가운데 비늘 단추
    P.d.ellipse((14,20,25,31),fill=rgb(INK));P.d.ellipse((15,21,24,30),fill=rgb('f2ae2c'));P.d.ellipse((15,21,22,28),fill=rgb('ffd94a'));P.art(['..a..','.aba.','aabaa','.aba.','..a..'],17,23,{'a':'fff1a8','b':'d8861c'})
    return P.im
def ice():
    P=Pic(40)
    # 뚜껑 밖으로 나온 꼬리와 얼음
    P.poly([(22,13),(24,7),(20,2),(27,4),(33,1),(31,7),(30,13)],'5fa8dc');P.poly([(23,12),(25,8),(23,4),(27,6),(27,12)],'a8dcf4');P.line([(29,12),(31,4)],'3a78b8')
    P.poly([(7,13),(7,8),(12,6),(15,9),(15,13)],'d6f6ff');P.poly([(7,8),(12,6),(15,9),(10,10)],'ffffff');P.line([(10,10),(10,13)],'9adcf0')
    P.round(5,18,34,36,('7cc4f4','3f8edc','2a68b4','1c4888'),2)
    for y in range(20,35):P.line([(7,y),(8,y)],'62b0ee')
    P.round(3,12,36,18,('ffffff','eef4fb','b9c8dc','93a6c0'),1);P.rim()
    P.line([(4,19),(35,19)],INK);P.box(17,17,22,21,INK);P.box(18,18,21,20,'ffd23e');P.dot(18,18,'fff1a8')
    for a,b in((0,-4),(0,-3),(0,-2),(0,-1),(0,0),(0,1),(0,2),(0,3),(0,4),(-4,0),(-3,0),(-2,0),(-1,0),(1,0),(2,0),(3,0),(4,0),(-2,-2),(-3,-3),(2,2),(3,3),(-2,2),(-3,3),(2,-2),(3,-3),(-1,-3),(1,-3),(-1,3),(1,3)):P.dot(20+a,28+b,'e6fbff')      # 눈송이
    return P.im
FISH=['......aaa.....','a...aaaaaaaa..','aa.aaaaaaaaaa.','aaaaaaaaaaa.aa','aa.aaaaaaaaaaa','a...aaaaaaaa..','......aa......']
def sonar():
    P=Pic(40);P.box(28,1,30,7,'6a7488');P.dot(28,1,'aab4c8');P.box(27,0,31,1,'e2483c')
    P.round(5,6,34,37,('8c98b4','566078','3c4458','2a3040'),3);P.rim()
    P.box(8,9,31,25,INK);P.box(9,10,30,24,'a9d06a');P.line([(9,10),(30,10)],'7fa648');P.line([(9,11),(9,24)],'7fa648')
    P.art(FISH,13,14,{'a':'2c4a24'})
    for x,y in((26,12),(27,13),(28,14),(28,20),(27,21),(26,22)):P.dot(x,y,'5d8a3a')
    for i in range(3):P.box(10+i*3,22,11+i*3,23,'2c4a24')
    for x,c,l in((9,'e2483c','ff8a72'),(17,'ffd23e','fff1a8'),(25,'4fae3c','a8e05a')):P.box(x-1,28,x+6,34,INK);P.box(x,29,x+5,33,c);P.line([(x,29),(x+5,29)],l)
    return P.im
def reel():
    P=Pic(40)
    P.box(8,2,28,5,'8a94a8');P.line([(8,2),(28,2)],'d9dfe8');P.box(16,6,21,10,'6a7488')      # 대에 끼우는 발
    P.d.ellipse((4,8,31,35),fill=rgb('3f5f9c'));P.d.arc((4,8,31,35),150,290,fill=rgb('8ab0e8'),width=2);P.d.arc((4,8,31,35),-20,110,fill=rgb('26396a'),width=2)
    P.d.ellipse((9,13,26,30),fill=rgb('1c2848'));P.d.ellipse((10,14,25,29),fill=rgb('e2483c'));P.d.arc((10,14,25,29),160,280,fill=rgb('ff8a72'),width=2)
    for r in(5,3):P.d.arc((17.5-r,21.5-r,17.5+r,21.5+r),0,360,fill=rgb('a82c2c'))
    P.box(29,20,34,22,'d9dfe8');P.line([(29,22),(34,22)],'8a94a8');P.box(33,17,37,25,'f2ae2c');P.line([(33,17),(37,17)],'fff1a8');P.line([(37,18),(37,25)],'b8701c');P.rim()
    P.poly([(21,12),(29,12),(25,20),(31,20),(17,37),(20,25),(14,25)],INK);P.poly([(22,13),(27,13),(23,21),(28,21),(19,33),(22,24),(16,24)],'ffe45c');P.line([(22,13),(17,23)],'fff8d0');P.line([(27,22),(20,32)],'f2ae2c')
    return P.im
def finder():
    """낚시 화면 오른쪽 아래에 뜨는 기계. 가운데 52×30 액정은 게임이 그린다"""
    P=Pic(66,50);P.box(55,0,57,6,'6a7488');P.dot(55,1,'aab4c8')
    P.round(1,5,64,48,('9aa6c2','5c6680','414a60','2a3040'),3);P.rim()
    P.line([(4,7),(61,7)],'7c88a4');P.box(6,9,59,40,INK);P.box(7,10,58,39,'a9d06a')
    for x,c,l in((8,'e2483c','ff8a72'),(16,'ffd23e','fff1a8')):P.box(x-1,42,x+5,46,INK);P.box(x,43,x+4,45,c);P.line([(x,43),(x+4,43)],l)
    for x in range(44,58,3):P.line([(x,43),(x,45)],'2a3040')
    return P.im
def bell():      # 가만히, 왼쪽으로, 오른쪽으로(위는 매달려 있고 아래가 흔들린다)
    rows=['....k....','...kYk...','..kYYyk..','..kYYyk..','.kYYYyyk.','.kkkkkkk.','...kyk...','....k....'];S=Image.new('RGBA',(39,8));pal={'k':INK,'Y':'ffe45c','y':'f0a62a'}
    for i,way in enumerate((0,-1,1)):
        P=Pic(13,8)
        for y,row in enumerate(rows):P.art([row],2+way*((y+1)//3),y,pal)
        S.paste(P.im,(13*i,0))
    return S
if __name__=='__main__':
    out=pathlib.Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True);sheet=Image.new('RGBA',(200,40))
    for i,f in enumerate((rod,bag,ice,sonar,reel)):sheet.paste(f(),(40*i,0))
    sheet.save(out/'gear_dia.png');gem().save(out/'gem.png');finder().save(out/'finder.png');bell().save(out/'bell.png')
