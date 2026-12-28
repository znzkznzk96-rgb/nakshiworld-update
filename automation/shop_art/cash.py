"""2.45 만선 패스와 캐시 상점의 무대(벽·바닥·윗장식)와 소품.
마을 가게(make.py)와 같은 방법: 배·상자·생선은 있던 마을 그림에서 떼어 쓰고, 노을·벽·선반·표·텔레비전만 그린다. 사람과 동물은 새로 그리지 않는다.
사용: python3 automation/shop_art/cash.py <전체 프로젝트 폴더> [이름…]   → game/art/shops/*.png, game/art/guide64/{pass,cash}.png
"""
import sys,random,pathlib
import numpy as np
from PIL import Image,ImageDraw
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent))
import make as M
from make import Scene,rgb,art,cut,icon,planks,beam,bolt,shelf,light,PROP,BAY,W,H
import frames as F
P,OUT=M.P,M.OUT;ICON=OUT.parent/'guide64'
def mix(a,b,k):return tuple(int(x*(1-k)+y*k) for x,y in zip(a,b))
def tint(im,k):a=np.array(im.convert('RGBA')).astype(float);a[...,:3]*=np.array(k);return Image.fromarray(a.clip(0,255).astype('uint8'))
def fit(im,h):im=im.crop(im.getbbox());return im.resize((max(1,round(im.width*h/im.height)),h),Image.LANCZOS)
def hard(im,at=110):a=np.array(im);a[...,3]=np.where(a[...,3]>at,255,0);return Image.fromarray(a)
def line(im,ink=(42,22,12,255)):
    """둘레에 한 칸 테두리"""
    a=np.array(im);k=a[...,3]>120;e=np.zeros_like(k)
    for dy,dx in((0,1),(0,-1),(1,0),(-1,0)):e|=np.roll(k,(dy,dx),(0,1))
    a[e&~k]=ink;return Image.fromarray(a)

# ── 만선 패스: 노을 진 항구
def wall_pass():
    s=Scene();yy,xx=np.mgrid[0:H,0:W];stops=[(0,'4a5aa6'),(30,'8b7fc0'),(58,'e79f94'),(80,'f9c98d'),(98,'ffe7b4')];a=np.zeros((H,W,3))
    q=np.clip(np.round((yy+(BAY[yy%4,xx%4]-.5)*9)/7)*7,0,98)
    for (y0,c0),(y1,c1) in zip(stops,stops[1:]):
        k=np.clip((q-y0)/(y1-y0),0,1)[...,None];w=(q>=y0)[...,None];a=np.where(w,np.array(rgb(c0))*(1-k)+np.array(rgb(c1))*k,a)
    s.im=Image.fromarray(a.astype('uint8')).convert('RGBA');s.d=ImageDraw.Draw(s.im);r=random.Random(7)
    for cx,cy,n in((70,30,5),(150,18,4),(236,40,6),(318,24,5),(372,52,4),(20,58,4)):      # 납작하게 겹친 노을 구름
        for i in range(n):
            w=r.randint(18,40);x=cx+r.randint(-26,20);y=cy+i*3-n;c=[rgb('ffe2bf'),rgb('f7b79c'),rgb('cf8fa8')][min(2,i*3//n)];s.d.rectangle((x,y,x+w,y+2),fill=c);s.d.line((x+3,y-1,x+w-5,y-1),fill=mix(c,(255,250,236),.45))
    ridge=tint(art('refresh52/ridge_native.png').crop((0,0,W,80)),(.62,.50,.80));s.paste(ridge,0,18)
    water=np.array(art('refresh52/water_native.png').crop((0,0,W,60)).convert('RGB')).astype(float);g=water.mean(-1,keepdims=True)/255;k=np.linspace(0,1,60)[:,None,None]
    c=(np.array(rgb('ffd9a2'))*(1-k)+np.array(rgb('5b6fae'))*k)*(.42+.72*g);s.im.paste(Image.fromarray(c.clip(0,255).astype('uint8')),(0,96));s.d=ImageDraw.Draw(s.im)
    for i in range(46):x=r.randint(0,W);y=98+int(46*r.random()**1.4);l=r.randint(4,14);s.d.line((x,y,x+l,y),fill=mix(rgb('ffe9bd'),rgb('f3a98a'),r.random()))
    x=352;d=s.d      # 먼 등대
    for i in range(34):w=5-i//12 if i<30 else 4;d.line((x-w+0,95-i,x+w,95-i),fill=rgb('f4e2c4') if (i//8)%2==0 else rgb('b0483c'));d.point((x-w,95-i),fill=rgb('fff6df'));d.line((x+w-1,95-i,x+w,95-i),fill=mix(rgb('6b3a4a'),rgb('b0483c'),.4))
    d.rectangle((x-4,55,x+4,61),fill=rgb('3a2a48'));d.rectangle((x-2,56,x+2,60),fill=rgb('fff0a8'));d.polygon([(x-5,54),(x+5,54),(x,49)],fill=rgb('8a3440'));d.rectangle((x-12,95,x+12,99),fill=rgb('5a4668'));return s
def floor_pass():
    s=M.floor('harbor');s.im=tint(s.im,(.94,.74,.70));return s
def boat():
    """여객선의 지붕과 의자를 걷어 낸 고깃배. 여섯 장면: 빈 배에서 만선까지(칸마다 222×112)"""
    ferry=art('town/passenger_ferry.png');a=np.array(ferry);a[:51,61:164]=0;a[:51,164:200][a[:51,164:200,3]<200]=0;hull=Image.fromarray(a);d=ImageDraw.Draw(hull)
    d.line((61,14,61,25),fill=rgb('3a2214')+(255,));d.line((60,26,60,50),fill=rgb('2a160c')+(255,));d.rectangle((61,46,163,50),fill=rgb('4a2a16')+(255,));d.line((61,45,163,45),fill=rgb('2a160c')+(255,));d.line((61,47,163,47),fill=rgb('6f4224')+(255,))
    TOP=43;ice,shrimp,barrel,crate,box=[PROP[n] for n in('ice','shrimp','barrel','crate','box')]
    pile=[[(ice,64,50)],[(barrel,100,50),(crate,120,50)],[(shrimp,140,51),(crate,172,49)],[(ice,70,33),(crate,104,30),(ice,122,34)],[(shrimp,84,16),(crate,146,26),(ice,116,17)]]
    flags=['e2483c','f2b632','3f9a5c','3a7fc0','8a55b8'];sheet=Image.new('RGBA',(222*6,112))
    for k in range(6):
        im=Image.new('RGBA',(222,112));d=ImageDraw.Draw(im);mx=113
        d.rectangle((mx-1,4,mx+1,TOP+48),fill=rgb('2a160c'));d.line((mx,5,mx,TOP+48),fill=rgb('a3653a'))      # 돛대
        for q in range(k-1,-1,-1):
            for g,x,b in pile[q]:im.alpha_composite(g,(x,b+TOP-g.height))
        im.alpha_composite(hull,(0,TOP));d=ImageDraw.Draw(im)
        for side,(ex,ey) in enumerate(((14,TOP+10),(214,TOP+42))):      # 돛대에서 뱃머리와 뱃고물로 매단 줄과 깃발
            n=46
            for i in range(n+1):
                t=i/n;x=round(mx+(ex-mx)*t);y=round(8+(ey-8)*t+9*np.sin(np.pi*t));d.point((x,y),fill=rgb('5a3a22'))
            for i in range(k):
                t=(i+1)/6.2;x=round(mx+(ex-mx)*t);y=round(8+(ey-8)*t+9*np.sin(np.pi*t));c=rgb(flags[(i+side*2)%5])
                for j in range(9):w=(9-j)//2;d.line((x-w,y+1+j,x+w,y+1+j),fill=mix(c,(0,0,0),.25) if j>5 else c)
                d.line((x-4,y+1,x+4,y+1),fill=mix(c,(255,255,255),.45))
        if k==5:      # 만선 깃발: 금빛 바탕에 물고기
            d.rectangle((mx+2,3,mx+38,25),fill=rgb('7a3f10'));d.rectangle((mx+2,4,mx+37,24),fill=rgb('f2b632'));d.line((mx+2,4,mx+37,4),fill=rgb('fff0a8'));d.rectangle((mx+2,21,mx+37,24),fill=rgb('d8902a'))
            for x0,y0,x1,y1 in((11,11,26,17),(9,12,28,16),(13,10,23,18)):d.rectangle((mx+x0,y0,mx+x1,y1),fill=rgb('b8342c'))
            d.polygon([(mx+27,14),(mx+33,9),(mx+33,19)],fill=rgb('b8342c'));d.rectangle((mx+12,12,mx+13,13),fill=rgb('fff6df'))
        sheet.paste(im,(222*k,0))
    return sheet

# ── 캐시 상점: 등불 켜진 보물 가게
VIOLET=('241536','43295c','6b4686','140a20')
def jar(d,x,y,w,h,c,lid='c79a3c'):
    c=rgb(c);o=rgb('140a20');d.rectangle((x,y,x+w-1,y+h-1),fill=o);d.rectangle((x+1,y+3,x+w-2,y+h-2),fill=c);d.rectangle((x+1,y+3,x+w-2,y+5),fill=mix(c,(255,255,255),.35));d.line((x+2,y+4,x+2,y+h-4),fill=mix(c,(255,255,255),.6));d.line((x+w-2,y+5,x+w-2,y+h-2),fill=mix(c,(0,0,0),.35));d.rectangle((x+1,y,x+w-2,y+2),fill=rgb(lid));d.line((x+1,y,x+w-2,y),fill=rgb('ffe9a0'))
def gift(d,x,y,w,h,c,tie):
    c=rgb(c);t=rgb(tie);o=rgb('140a20');d.rectangle((x,y,x+w-1,y+h-1),fill=o);d.rectangle((x+1,y+1,x+w-2,y+h-2),fill=c);d.line((x+1,y+1,x+w-2,y+1),fill=mix(c,(255,255,255),.45));d.line((x+1,y+h-2,x+w-2,y+h-2),fill=mix(c,(0,0,0),.4));m=x+w//2
    d.rectangle((m-1,y+1,m,y+h-2),fill=t);d.line((x+1,y+h//2,x+w-2,y+h//2),fill=t)
    for s in(-1,1):d.line((m,y,m+s*3,y-3),fill=t);d.line((m+s*3,y-3,m+s*4,y-1),fill=t)
def wall_cash():
    s=Scene();planks(s,0,0,W,H,VIOLET,16,seed=245,knots=.2);beam(s,0,0,W,8);beam(s,0,112,W,6)
    for x in(62,330):beam(s,x,0,9,H);bolt(s,x+2,113)
    chest=art('pet_hut/prop_chest.png').crop((0,0,32,32));pouch=hard(fit(art('items/soul_pouch_brown.png'),22));coins=hard(fit(art('icons/coin.png'),12));d=s.d
    for y,x0,w in((62,206,112),(100,206,112),(62,84,46)):shelf(s,x0,y,w)
    d=s.d;r=random.Random(3)
    for x,c in((210,'4fb8c8'),(224,'e07a9a'),(238,'8fd05a')):jar(d,x,47,11,15,c)
    s.paste(line(coins),254,50);s.paste(line(coins),266,50);s.paste(line(coins),260,42);d=s.d;gift(d,284,46,16,16,'d8574a','ffe08a');gift(d,302,50,12,12,'3f8fc0','fff0c4')
    s.paste(chest,208,75);s.paste(line(pouch),244,78);d=s.d;gift(d,272,80,20,20,'5aa86a','fff0c4');jar(d,297,84,12,16,'f2b632');gift(d,88,47,15,15,'c05aa8','ffe08a');jar(d,108,46,12,16,'7ab8f0')
    s.prop('barrel2',300,H);s.prop('crate',216,H);s.prop('crate',236,H);s.prop('crate',226,130);s.prop('barrel',30,H);s.prop('crate',352,H);s.prop('crate',372,H);d=s.d;gift(d,262,128,24,22,'8a55b8','ffe08a');gift(d,12,130,16,20,'d8574a','ffe08a')
    d.rectangle((144,50,190,82),fill=rgb('140a20'));d.rectangle((145,51,189,81),fill=rgb('6f3f20'));d.rectangle((147,53,187,79),fill=rgb('3a2150'));d.line((145,51,189,51),fill=rgb('c08448'))      # 벽에 건 보석 간판
    for y,w in enumerate((5,7,9,10,11,10,9,8,7,6,5,4,3,2,1)):d.line((167-w,58+y,167+w,58+y),fill=mix(rgb('7ff0ff'),rgb('2f7fd0'),y/15) if y>3 else rgb('c8fbff'))
    d.line((160,62,167,72),fill=rgb('e8ffff'));d.line((174,62,167,72),fill=rgb('4fb0e8'));d.line((156,61,178,61),fill=rgb('e8ffff'));d.line((152,50,152,44),fill=rgb('140a20'));d.line((182,50,182,44),fill=rgb('140a20'))
    light(s,[(106,60,100,.52),(262,70,130,.62),(167,66,70,.34),(20,120,60,.2),(372,120,60,.2)],.60,(1.0,.88,.80));return s
def floor_cash():
    s=Scene(W,190);planks(s,0,0,W,190,('2a183a','4a2f5a','74508a','160b22'),15,vertical=False,seed=246,knots=.3);yy,xx=np.mgrid[0:190,0:W];a=np.array(s.im).astype(float);k=np.clip(1-yy/26.0,0,1)*.62+np.clip((yy-60)/130.0,0,1)*.34
    a[...,:3]*=np.clip((((1-k)*7+(BAY[yy%4,xx%4]-.5)*.9).round()/7),.25,1)[...,None]*.84;s.im=Image.fromarray(a.clip(0,255).astype('uint8'));return s
def tv():
    """광고가 나올 나무 텔레비전(136×124). 화면 자리는 (12,26)에서 112×66"""
    im=Image.new('RGBA',(136,124));d=ImageDraw.Draw(im);o=rgb('1d0e07')
    for x0,x1 in((66,40),(70,98)):
        for w,c in((3,o),(1,rgb('c9ced8'))):d.line((x0,17,x1,2),fill=c+(255,),width=w)
    for x in(40,98):d.rectangle((x-2,0,x+2,4),fill=o+(255,));d.rectangle((x-1,1,x+1,3),fill=rgb('f2b632')+(255,))
    d.rectangle((56,13,80,18),fill=o+(255,));d.rectangle((57,14,79,17),fill=rgb('8a5426')+(255,))
    for x in(20,106):d.polygon([(x,112),(x+10,112),(x+7,123),(x+3,123)],fill=o+(255,));d.polygon([(x+2,112),(x+8,112),(x+6,121),(x+4,121)],fill=rgb('8a5426')+(255,))
    d.rectangle((2,18,133,113),fill=o+(255,));d.rectangle((0,21,135,110),fill=o+(255,));q=Scene(132,92);planks(q,0,0,132,92,('5a3216','8a5426','c08448','2a1408'),18,vertical=False,seed=9,knots=.2);im.paste(q.im,(2,20));d=ImageDraw.Draw(im)
    d.line((3,20,132,20),fill=rgb('e8b070')+(255,));d.line((2,21,2,110),fill=rgb('d89a58')+(255,));d.line((3,111,132,111),fill=rgb('3a2010')+(255,));d.rectangle((8,22,127,95),fill=o+(255,));d.rectangle((9,23,126,94),fill=rgb('c9a24a')+(255,));d.line((9,23,126,23),fill=rgb('fff0b0')+(255,));d.rectangle((11,25,124,92),fill=o+(255,));d.rectangle((12,26,123,91),fill=(18,40,70,255))
    for x in(18,34):d.ellipse((x,98,x+10,108),fill=o+(255,));d.ellipse((x+1,99,x+9,107),fill=rgb('e2b850')+(255,));d.line((x+5,100,x+5,103),fill=rgb('6a4510')+(255,))
    for y in range(99,108,2):d.line((66,y,122,y),fill=rgb('3a2010')+(255,))
    d.rectangle((52,101,55,104),fill=rgb('ff5a4a')+(255,));return im

# ── 표와 주머니 그림(34칸 단추와 머리판에 놓는다)
def ticket(plus=False):
    """금빛 배표 한 장(48칸 도트)"""
    im=Image.new('RGBA',(48,48));d=ImageDraw.Draw(im);o=rgb('3a1c0a')+(255,)
    def one(x,y,w,h,c,hi,lo):
        d.rectangle((x,y,x+w-1,y+h-1),fill=o);d.rectangle((x+1,y+1,x+w-2,y+h-2),fill=rgb(c));d.rectangle((x+1,y+1,x+w-2,y+2),fill=rgb(hi));d.rectangle((x+1,y+h-3,x+w-2,y+h-2),fill=rgb(lo));cy=y+h//2
        for sx in(x,x+w-1):      # 옆구리 홈
            for i in range(-3,4):
                r=3-abs(i)*abs(i)//4;a,b=(sx,sx+r) if sx==x else (sx-r,sx);d.line((a,cy+i,b,cy+i),fill=(0,0,0,0));d.point((b+1 if sx==x else a-1,cy+i),fill=o)
    one(5,7,38,24,'3a62b0','7fb0f0','24407c');one(3,14,42,27,'f2b632','fff0a0','c9801e')
    d.rectangle((8,18,39,37),outline=rgb('b8701a'));fish=rgb('8a2c20')
    for x0,y0,x1,y1 in((14,25,29,31),(12,26,31,30),(17,23,26,33)):d.rectangle((x0,y0,x1,y1),fill=fish)
    d.polygon([(30,28),(36,22),(36,34)],fill=fish);d.rectangle((14,27,15,28),fill=rgb('fff6df'));d.line((18,24,25,24),fill=rgb('d8604a'));d.line((16,26,27,26),fill=rgb('c04a38'))
    for x in(20,24):d.line((x,29,x,31),fill=rgb('5f1a12'))
    if plus:      # 금별 하나 더
        cx,cy=38,10;d.ellipse((cx-10,cy-10,cx+9,cy+9),fill=o);d.ellipse((cx-9,cy-9,cx+8,cy+8),fill=rgb('24407c'));d.arc((cx-9,cy-9,cx+8,cy+8),200,320,fill=rgb('7fb0f0'))
        for y,w in((-6,1),(-5,1),(-4,2),(-3,2),(-2,7),(-1,6),(0,5),(1,4),(2,4),(3,5),(4,5),(5,3 if False else 5)):d.line((cx-w,cy+y,cx+w-1,cy+y),fill=rgb('ffd94a'))
        d.line((cx-1,cy+4,cx,cy+4),fill=rgb('24407c'));d.line((cx-3,cy+5,cx+2,cy+5),fill=rgb('24407c'));d.line((cx-1,cy-6,cx-1,cy-2),fill=rgb('fff6c0'))
    return im.resize((144,144),Image.NEAREST)
def purse():
    """어혼 주머니 그림을 보랏빛으로 물들이고 끈과 무늬는 금빛으로"""
    a=np.array(art('items/soul_pouch_brown.png'));h,s,v=F.hsv(a[...,:3]);teal=(h>140)&(h<215)&(s>.22);out=F.back(np.where(teal,43.0,272.0),np.clip(np.where(teal,s*.95+.12,s*.78),0,1),np.clip(np.where(teal,v*1.12,v*1.10),0,1));a[...,:3]=(out*255).round();im=Image.fromarray(a);im=im.crop(im.getbbox());n=max(im.size);q=Image.new('RGBA',(n,n));q.paste(im,((n-im.width)//2,(n-im.height)//2));return q.resize((256,256),Image.LANCZOS)
def calendar():
    im=Image.new('RGBA',(48,48));d=ImageDraw.Draw(im);o=rgb('3a1c0a');d.rectangle((5,8,42,43),fill=o);d.rectangle((6,9,41,42),fill=rgb('fbf0d2'));d.rectangle((6,9,41,17),fill=rgb('d8402f'));d.line((6,9,41,9),fill=rgb('ff9a80'));d.line((6,42,41,42),fill=rgb('c9b182'))
    for x in(14,32):d.rectangle((x,4,x+3,12),fill=o);d.rectangle((x+1,5,x+2,11),fill=rgb('e2b850'))
    for j in range(3):
        for i in range(4):x=9+i*8;y=21+j*7;d.rectangle((x,y,x+5,y+4),fill=rgb('e2c98f') if j*4+i>4 else rgb('5fae54'));d.line((x,y,x+5,y),fill=rgb('f4e2b4') if j*4+i>4 else rgb('a8e89a'))
    return im.resize((144,144),Image.NEAREST)
def noads():
    im=tv();im=im.crop((0,0,136,124)).convert('RGBA');q=Image.new('RGBA',(140,140));q.paste(im,(2,8),im);d=ImageDraw.Draw(q);d.rectangle((14,34,125,99),fill=rgb('24406a')+(255,))
    for w,c in((22,'3a0f0a'),(14,'e2483c')):d.line((34,40,106,94),fill=rgb(c)+(255,),width=w);d.line((106,40,34,94),fill=rgb(c)+(255,),width=w)
    return q
def rods():
    """자라는 낚싯대 여섯 단계(칸마다 48×48). 스토어판 전까지는 윤곽만 보여 준다"""
    sheet=Image.new('RGBA',(48*6,48))
    def leaf(d,x,y,s,c):
        c=rgb(c);d.line((x,y,x+s*2,y-2),fill=c);d.line((x+s,y+1,x+s*3,y-1),fill=mix(c,(0,0,0),.25));d.point((x+s*2,y-3),fill=mix(c,(255,255,255),.4))
    for k in range(6):
        im=Image.new('RGBA',(48,48));d=ImageDraw.Draw(im);wood='b98048' if k<5 else 'f2b632'
        for i in range(34):x=7+i;y=41-i;d.rectangle((x,y,x+(2 if i<14 else 1),y+(2 if i<14 else 1)),fill=rgb(wood));d.point((x,y),fill=mix(rgb(wood),(255,250,220),.5))
        d.line((40,8,43,11),fill=rgb('cfd8e0'));d.line((43,11,43,20),fill=rgb('cfd8e0'));d.rectangle((42,20,44,23),fill=rgb('e2483c'));d.rectangle((6,38,12,44),fill=rgb('6f3f20'));d.rectangle((15,33,20,38),fill=rgb('8a93a0'));d.rectangle((16,34,18,36),fill=rgb('dfe6ee'))
        spots=[(14,34),(19,28),(24,24),(29,18),(33,14),(37,10)]
        for j,(x,y) in enumerate(spots[:1+k*2] if k<3 else spots):leaf(d,x,y,1 if j%2 else -1,'5fae54' if k<5 else 'ffe08a')
        if k>=1:
            for i in range(4,30,3):d.point((8+i+(i//3%2)*2-1,40-i),fill=rgb('3f8a3a'))
        if k in(2,3,4,5):
            for j,(x,y) in enumerate([(22,20),(30,13),(17,27)][:k] if k<4 else [(22,20),(30,13),(17,27),(36,7),(26,27)]):
                c={2:'f09ab8',3:'f06a9a',4:'e2483c',5:'fff0a0'}[k];R={2:1,3:3,4:2,5:3}[k];d.ellipse((x-R,y-R,x+R,y+R),fill=rgb(c));d.point((x-1,y-1),fill=(255,255,255));
                if k==3:d.rectangle((x-1,y-1,x,y),fill=rgb('ffe08a'))
        if k==5:
            for i in range(9):a=i*.7;x=int(24+18*np.cos(a));y=int(22+17*np.sin(a));d.point((x,y),fill=rgb('fff6c0'))
        im=line(im);sheet.paste(im,(48*k,0))
    return sheet
DRESS={'pass':dict(wood=(222,.62,.66),gold=None,fill=(222,.80,1.20),leaf=(44,1.0,1.2),paper=(1.0,.985,.95)),'cash':dict(wood=(268,.46,.74),gold=(43,1.0,1.06),fill=(270,.66,1.34),leaf=(43,1.0,1.2),paper=(1.0,.98,.965))}
CLOTH={'pass':('2b4390','f4d684','101a44'),'cash':('6a3f9e','f6e6bd','261040')}
def main():
    only=sys.argv[2:];go=lambda n:not only or n in only
    for k in('pass','cash'):
        if go('wall'):globals()['wall_'+k]().im.convert('RGB').save(OUT/('wall_%s.png'%k));globals()['floor_'+k]().im.convert('RGB').save(OUT/('floor_%s.png'%k))
        if go('dress'):
            M.CLOTH[k]=CLOTH[k];M.cloth(k).save(OUT/('cloth_%s.png'%k))
            for n in F.NAMES:F.dress(Image.open(P/'art/shop_repair'/(n+'.png')).convert('RGBA'),DRESS[k]).save(OUT/('%s_%s.png'%(k,n)))
    if go('boat'):boat().save(OUT/'boat_pass.png')
    if go('tv'):tv().save(OUT/'tv.png')
    if go('icon'):
        ticket().save(OUT/'badge_pass.png');ticket(True).save(OUT/'badge_pass_plus.png');purse().save(OUT/'badge_cash.png');calendar().save(OUT/'badge_calendar.png');noads().save(OUT/'badge_noads.png');ticket().save(ICON/'pass.png');purse().save(ICON/'cash.png');rods().save(OUT/'rods_pass.png')
    print('ok')
if __name__=='__main__':main()
