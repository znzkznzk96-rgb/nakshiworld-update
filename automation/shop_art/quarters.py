"""2.48 연성소와 탐험 관문의 무대(벽·바닥·윗장식)와 틀.
마을 가게(make.py)와 같은 방법: 가마솥·관문은 있던 메뉴 원화를 줄여 쓰고, 돌벽·선반·유리병·횃불대·지도·빛만 그린다. 사람과 동물은 새로 그리지 않는다.
사용: python3 automation/shop_art/quarters.py <전체 프로젝트 폴더>   → game/art/shops/{wall,floor,cloth,badge}_{brew,expo}.png, {brew,expo}_<틀>.png
"""
import sys,random,pathlib
import numpy as np
from PIL import Image,ImageDraw
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent))
import make as M
from make import Scene,rgb,art,stones,beam,bolt,light,planks,PROP,BAY,W,H
import frames as F
import panels as N
from panels import mix,hard,big,books,scroll,note
P,OUT=M.P,M.OUT
SOUL=('5ab8ff','ffc83c','7ed957','fff2a8','a070e0')      # 물 전기 독 빛 어둠
IRON=('1c1e26','3d4250','7a8296','0c0d12')
def flask(d,x,base,h,c,kind=0):
    """유리병: 속이 빛나는 물약. kind 0 둥근 병, 1 긴 병, 2 세모 병"""
    c=rgb(c);o=rgb('120c1c');g=(196,214,232);body=int(h*.62);w=[body,max(5,int(h*.42)),body+1][kind]|1;cx=x+w//2
    for y in range(h):
        yy=base-1-y;k=y/(h-1)
        if y<body:
            q=y/(body-1);half=[int(round((w/2)*np.sqrt(max(0,1-(2*q-1)**2*.92)))),w//2,int(round((w/2)*(1-q*.72)))][kind]
        else:half=max(1,w//6)
        if y>=h-2:half+=1
        d.line((cx-half,yy,cx+half,yy),fill=o)
        if half>0 and y<h-2:
            fill=y<body*.68 or kind==1 and y<body*.8
            d.line((cx-half+1,yy,cx+half-1,yy),fill=mix(c,(0,0,0),.12+.25*(1-k)) if fill else mix(rgb('4a4468'),g,.18))
            if half>1:d.point((cx-half+1,yy),fill=mix(c,(255,255,255),.55) if fill else mix(g,(255,255,255),.3))
            if half>2:d.point((cx+half-1,yy),fill=mix(c,(0,0,0),.45) if fill else rgb('4a4468'))
        elif y>=h-2:d.line((cx-half,yy,cx+half,yy),fill=rgb('8a5a34'))
    top=base-1-int(body*(.66 if kind!=1 else .78));half=max(1,w//3 if kind!=2 else w//4);d.line((cx-half+1,top,cx+half-1,top),fill=mix(c,(255,255,255),.6));d.point((cx-1,base-3),fill=mix(c,(255,255,255),.5));d.point((cx+1,base-5),fill=mix(c,(255,255,255),.35))
    return w
def candle(d,x,base,h,on=True):
    d.rectangle((x-1,base-h-1,x+4,base-1),fill=rgb('2a1a10'));d.rectangle((x,base-h,x+3,base-1),fill=rgb('e8dcc0'));d.line((x+3,base-h,x+3,base-1),fill=rgb('b49a70'));d.line((x,base-h,x,base-h+2),fill=rgb('fffaf0'));d.point((x+1,base-h+3),fill=rgb('c8b48c'))
    if on:d.line((x+1,base-h-4,x+1,base-h-1),fill=rgb('ffb03a'));d.line((x+2,base-h-3,x+2,base-h-1),fill=rgb('ffe89a'));d.point((x+1,base-h-5),fill=rgb('ff7a2a'))
def herb(d,x,y,seed,c='5a8a3c'):
    r=random.Random(seed);d.line((x,y,x,y+3),fill=rgb('8a6a3a'))
    for i in range(22):
        k=i/22;px=x+int(r.uniform(-1,1)*(2+4*np.sin(k*np.pi)));py=y+3+int(k*17);q=mix(rgb(c),(0,0,0) if r.random()<.5 else (230,255,180),r.uniform(0,.38));d.line((px,py,px+r.choice((-1,0,1)),py+2),fill=q)
def ring(d,cx,cy,rx,ry,c,step=1,dash=0):
    n=int(max(rx,ry)*7)
    for i in range(0,n,step):
        if dash and (i//dash)%2:continue
        a=i/n*2*np.pi;d.point((round(cx+np.cos(a)*rx),round(cy+np.sin(a)*ry)),fill=c)
def torch(d,x,y):
    o=rgb('0c0d12');d.polygon([(x-4,y),(x+5,y),(x+2,y+9),(x-1,y+9)],fill=o);d.polygon([(x-3,y+1),(x+4,y+1),(x+1,y+8),(x,y+8)],fill=rgb('6a4a2a'));d.line((x-3,y+1,x+4,y+1),fill=rgb('c89a5a'));d.rectangle((x-1,y+9,x+2,y+20),fill=o);d.line((x,y+9,x,y+19),fill=rgb('8a5a34'));d.line((x+1,y+9,x+1,y+19),fill=rgb('5a3418'))
    d.rectangle((x-4,y+12,x+5,y+14),fill=o);d.line((x-3,y+13,x+4,y+13),fill=rgb('7a8296'))
def arch(s,x0,x1,top,pal,seed,inside='07050e'):
    """돌로 두른 둥근 벽감"""
    d=s.d;cx=(x0+x1)/2;rx=(x1-x0)/2;ry=rx*.82;r=random.Random(seed);lo,mid,hi,o=[rgb(c) for c in pal]
    for y in range(top-9,H):
        for x in range(x0-10,x1+11):
            def q(gr):
                yy=min(0,(y-(top+ry))/(ry+gr));return ((x-cx)/(rx+gr))**2+yy**2
            if q(0)<=1:d.point((x,y),fill=rgb(inside))
            elif q(9)<=1:
                a=np.degrees(np.arctan2(y-(top+ry),x-cx)) if y<top+ry else (y-(top+ry))*2.2+(0 if x>cx else 500);cell=int(a//13);edge=q(1.4)<=1 or q(7.8)>1 or (a%13)<1.3;t=((cell*37)%7-3)*.035;c=o if edge else tuple(int(np.clip(v*(1+t),0,255)) for v in (hi if (x-cx)<-rx*.25 and q(4)>1 else mid))
                d.point((x,y),fill=c)

def wall_brew():
    s=Scene();stones(s,0,0,W,H,('2a2146','43376a','6a5c94','130d24'),201,10);r=random.Random(202)
    arch(s,150,250,20,('2c2450','584a88','8a7cc0','120c22'),203,'0d0820');d=s.d
    for y in range(24,H):      # 벽감 속 푸른 안개
        for x in range(150,251):
            if s.im.getpixel((x,y))[:3]==rgb('0d0820'):
                k=np.clip(1-np.hypot((x-200)/52,(y-112)/84),0,1);k=round((k*7+(BAY[y%4,x%4]-.5)*.9))/7;s.im.putpixel((x,y),mix(rgb('0d0820'),rgb('4a3cae'),max(0,k)*.9)+(255,))
    d=s.d
    for rr,c,ds in((37,'8f7cf0',0),(33,'5a49b8',3),(24,'8f7cf0',2),(12,'c9b8ff',0)):ring(d,200,58,rr,rr*.92,rgb(c),1,ds)
    for t in range(2):      # 벽에 새긴 여섯모 문양
        pts=[(200+31*np.cos(np.pi/2+t*np.pi+k*2*np.pi/3),58+28.5*np.sin(np.pi/2+t*np.pi+k*2*np.pi/3)) for k in range(3)];d.line(pts+[pts[0]],fill=rgb('6a58c8'))
    pot=hard(big('ui_forest/menu_icon4.png',86));s.paste(pot,200-pot.width//2,H-pot.height+3);d=s.d
    for x0,x1,ys in((6,58,(46,82,118)),(72,142,(52,92)),(262,328,(48,86)),(342,396,(44,82,118))):      # 약병 선반
        for n,y in enumerate(ys):
            s.shade(x0+1,y+4,x1-x0-2,6,.55);beam(s,x0,y,x1-x0,4,pal=('2c1a2c','5a3a4c','9a6a72','140a16'));d=s.d;x=x0+3;k=(x0+n*7)%5
            while x<x1-9:
                q=r.random();h=r.randint(15,25)
                if q<.70:x+=flask(d,x,y,h,SOUL[k%5],r.choice((0,0,1,2)))+r.randint(1,4);k+=r.choice((1,2,3))
                elif q<.82 and x<x1-17:books(s,x,y-17,14,17,300+x+y,0);d=s.d;x+=17
                elif q<.90:candle(d,x+1,y,r.randint(6,11));x+=9
                else:d.ellipse((x,y-10,x+9,y-1),fill=rgb('e8dfc8'),outline=rgb('2a2030'));d.rectangle((x+2,y-3,x+7,y),fill=rgb('e8dfc8'));d.rectangle((x+2,y-7,x+3,y-5),fill=rgb('1a1020'));d.rectangle((x+6,y-7,x+7,y-5),fill=rgb('1a1020'));d.point((x+4,y-3),fill=rgb('1a1020'));x+=12
    for i,x in enumerate((78,92,104,120,134,268,284,298,314)):herb(d,x,26,400+i,('5a8a3c','7a6a3a','4a7a5a','8a4a5a')[i%4])
    beam(s,66,22,82,4,pal=('2c1a2c','5a3a4c','9a6a72','140a16'));beam(s,258,22,76,4,pal=('2c1a2c','5a3a4c','9a6a72','140a16'));d=s.d
    beam(s,0,0,W,9,pal=('241630','4a3058','8a6498','100818'));d=s.d
    for x in(158,238):candle(d,x,H,24);candle(d,x+6 if x<200 else x-7,H,15)
    for x,k in((76,0),(100,1),(300,2),(322,4),(18,3),(372,0)):flask(d,x,H,r.randint(24,30),SOUL[k],k%3)      # 바닥의 큰 병
    light(s,[(200,104,96,.86),(110,70,76,.42),(294,66,76,.42),(30,80,60,.34),(370,80,60,.34)],.46,(.84,.80,1.22));return s

def wall_expo():
    s=Scene();stones(s,0,0,W,H,('24303a','42525c','6e808a','10181e'),221,12);r=random.Random(222);a=np.array(s.im).astype(float);yy,xx=np.mgrid[0:H,0:W];a[...,:3]*=(1-.10*np.sin(xx*.05+yy*.09))[...,None];s.im=Image.fromarray(a.clip(0,255).astype('uint8'));s.d=ImageDraw.Draw(s.im);d=s.d
    for x in(64,328):      # 돌기둥
        d.rectangle((x-1,0,x+15,H),fill=rgb('0c1216'));d.rectangle((x,0,x+13,H),fill=rgb('56676f'));d.line((x+1,0,x+1,H),fill=rgb('93a6ae'));d.rectangle((x+10,0,x+13,H),fill=rgb('36444c'))
        for y in range(6,H,19):d.line((x,y,x+13,y),fill=rgb('1c282e'));d.line((x,y+1,x+13,y+1),fill=rgb('7f939b'))
        d.rectangle((x-4,H-9,x+17,H),fill=rgb('0c1216'));d.rectangle((x-3,H-8,x+16,H),fill=rgb('65777f'));d.line((x-3,H-8,x+16,H-8),fill=rgb('9fb2ba'))
    gate=hard(big('ui_forest/menu_icon3.png',124));s.paste(gate,206-gate.width//2,H-gate.height+3);d=s.d
    torch(d,100,72)
    d.rectangle((262,34,322,84),fill=rgb('1d0e07'));d.rectangle((263,35,321,83),fill=rgb('8a5a30'));d.rectangle((265,37,319,81),fill=rgb('ead6a2'))      # 벽에 건 탐사 지도
    for y in range(37,82):
        for x in range(265,320):
            q=np.sin(x*.21+1)*3+np.sin(y*.17)*4+np.sin((x+y)*.11)*3
            if q>5.2:d.point((x,y),fill=rgb('c4a566'))
            elif q<-5.4:d.point((x,y),fill=rgb('9cc0b4'))
    path=[(270,75),(278,66),(290,70),(298,58),(288,50),(302,44),(312,47)]
    for p,q in zip(path,path[1:]):
        for i in range(0,10,2):d.point((round(p[0]+(q[0]-p[0])*i/10),round(p[1]+(q[1]-p[1])*i/10)),fill=rgb('8a2a1c'));d.point((round(p[0]+(q[0]-p[0])*i/10)+1,round(p[1]+(q[1]-p[1])*i/10)),fill=rgb('8a2a1c'))
    for x,y in path[:-1]:d.rectangle((x-1,y-1,x+1,y+1),fill=rgb('5a2a14'))
    d.line((309,44,315,50),fill=rgb('d8301c'),width=2);d.line((315,44,309,50),fill=rgb('d8301c'),width=2)
    for x,y in((264,36),(318,36),(264,80),(318,80)):d.rectangle((x,y,x+2,y+2),fill=rgb('e0b050'))
    for i,(x,c) in enumerate(((86,'5a3418'),(90,'6a4022'))):pass
    s.prop('crate',84,H);s.prop('crate',104,H);s.prop('barrel2',300,H);s.prop('barrel',320,H);s.prop('crate',10,H);s.prop('barrel',34,H);s.prop('barrel2',368,H);s.prop('crate',384,H);d=s.d
    crate=PROP['crate'];s.paste(crate,94,H-crate.height*2+2);d=s.d
    for i in range(3):scroll(d,86+i*2,H-crate.height-6-i*5+3,15)      # 상자 위 두루마리
    for x in(20,346,376):      # 갈고리에 건 밧줄
        d.rectangle((x+4,48,x+7,51),fill=rgb('7a8296'))
        for k in range(3):ring(d,x+6,62+k,8-k,12-k,rgb(('d8b070','a87a40','6a4622')[k]))
    for x,y0,l in((8,0,30),(46,0,22),(148,0,18),(250,0,16),(356,0,26),(390,0,34),(122,0,14)):      # 늘어진 덩굴
        for y in range(y0,y0+l):
            px=x+round(np.sin(y*.35)*1.6);d.point((px,y),fill=rgb('2f6a44'))
            if y%4==0:d.rectangle((px-2,y,px-1,y+1),fill=rgb('4a9458'));d.rectangle((px+1,y+2,px+2,y+3),fill=rgb('387a4a'))
    light(s,[(206,92,104,.72),(102,66,72,.62),(306,66,72,.62),(20,90,60,.26),(376,90,60,.26)],.48,(1.0,.92,.74));a=np.array(s.im).astype(float);g=np.clip(1-np.hypot(xx-206,(yy-96)*1.0)/86,0,1);k=((g*6+(BAY[yy%4,xx%4]-.5)*.9).round()/6)[...,None];a[...,:3]=a[...,:3]*(1-k*.16)+np.array(rgb('4affe0'))*k*.16;s.im=Image.fromarray(a.clip(0,255).astype('uint8'));return s

def floor(k):
    s=Scene(W,190);pal={'brew':('241b3e','3c305e','5c4e86','100a20'),'expo':('202a32','3a4850','5c6c74','0e151a')}[k];stones(s,0,0,W,190,pal,240+len(k),13);yy,xx=np.mgrid[0:190,0:W];a=np.array(s.im).astype(float)
    d=np.clip(1-yy/22.0,0,1)*.5+np.clip((yy-70)/120.0,0,1)*.45;z=np.clip(((1-d)*7+(BAY[yy%4,xx%4]-.5)*.9).round()/7,.25,1);a[...,:3]*=z[...,None]
    s.im=Image.fromarray(a.clip(0,255).astype('uint8'));s.d=ImageDraw.Draw(s.im);r=random.Random(9)
    for _ in range(26):x=r.randint(0,W-6);y=r.randint(26,170);c=rgb('8f7cf0' if k=='brew' else '4a9458');s.d.line((x,y,x+r.randint(1,4),y),fill=mix(s.im.getpixel((x,y))[:3],c,.5))
    return s
def cloth(k):
    if k=='brew':      # 별이 수놓인 보라 휘장과 은술
        im=Image.new('RGBA',(64,24),(0,0,0,0));d=ImageDraw.Draw(im);c=rgb('4a2c8a');lo=rgb('281452');hi=rgb('7a5cc8');g=rgb('d8d4f4')
        for x in range(64):
            e=12+int(round(5*np.sin(np.pi*((x%32)+.5)/32)));d.line((x,0,x,e),fill=[lo,c,c,hi,c,c,lo,c][x%8]);d.point((x,e),fill=rgb('140828'));d.line((x,e+1,x,e+2),fill=g if x%2 else rgb('8a84b4'));d.point((x,e+3),fill=rgb('140828'))
        d.rectangle((0,0,63,2),fill=lo);d.line((0,3,63,3),fill=g)
        for x,y in((16,9),(48,9)):d.line((x-3,y,x+3,y),fill=rgb('ffe28a'));d.line((x,y-3,x,y+3),fill=rgb('ffe28a'));d.rectangle((x-1,y-1,x+1,y+1),fill=rgb('fff6cc'))
        for x,y in((6,6),(26,7),(38,6),(58,7)):d.point((x,y),fill=rgb('fff6cc'))
        for x in(0,31,32,63):d.line((x,13,x,20),fill=g)
        return im
    im=Image.new('RGBA',(64,24),(0,0,0,0));d=ImageDraw.Draw(im);o=rgb('0e1a1c')      # 낡은 탐험대 깃발: 뼈·나침반 무늬
    d.rectangle((0,1,63,4),fill=o);d.line((0,2,63,2),fill=rgb('d8b070'));d.line((0,3,63,3),fill=rgb('8a6234'))
    for i,(c,lo) in enumerate((('1f7a72','0f4844'),('b0482c','6a2414'))):
        x=i*32
        for y in range(5,22):
            cutx=max(0,y-14);d.line((x+3+0,y,x+28,y),fill=o);d.line((x+4,y,x+27,y),fill=rgb(c));d.line((x+4,y,x+5,y),fill=mix(rgb(c),(255,255,255),.3));d.line((x+25,y,x+27,y),fill=rgb(lo))
            if y>15:d.line((x+16-(y-15),y,x+15+(y-15),y),fill=(0,0,0,0))
        for y in range(15,22):im.putpixel((x+16-(y-15)-1,y),o+(255,));im.putpixel((x+15+(y-15)+1,y),o+(255,))
        w=rgb('f4e6c2')
        if i==0:ring(d,x+15.5,10,4,4,w);d.line((x+15,7,x+15,13),fill=w);d.line((x+12,10,x+19,10),fill=w)
        else:
            d.line((x+11,7,x+20,13),fill=w);d.line((x+20,7,x+11,13),fill=w)
            for p in((10,6),(10,8),(21,6),(21,8),(10,12),(10,14),(21,12),(21,14)):d.point((x+p[0],p[1]),fill=w)
    return im
F.T.update({'brew':dict(wood=(264,.66,.74),gold=(256,.30,1.12),fill=(268,.74,1.36),leaf=(176,1.1,1.25),paper=(.925,.945,1.06)),
 'expo':dict(wood=(196,.42,.66),gold=(41,.92,1.05),fill=(172,.92,1.22),leaf=(140,.9,1.0),paper=(1.0,.975,.915))})
def main():
    for k,w in(('brew',wall_brew),('expo',wall_expo)):
        w().im.convert('RGB').save(OUT/('wall_%s.png'%k));floor(k).im.convert('RGB').save(OUT/('floor_%s.png'%k));cloth(k).save(OUT/('cloth_%s.png'%k))
        im=art('ui_forest/menu_icon%d.png'%(4 if k=='brew' else 3));im=im.crop(im.getbbox());z=min(124/im.width,124/im.height);im=im.resize((round(im.width*z),round(im.height*z)),Image.LANCZOS);o=Image.new('RGBA',(128,128));o.paste(im,((128-im.width)//2,(128-im.height)//2));o.save(OUT/('badge_%s.png'%k))
        for n in F.NAMES:F.dress(Image.open(P/'art/shop_repair'/(n+'.png')).convert('RGBA'),F.T[k]).save(OUT/('%s_%s.png'%(k,n)))
    print('ok')
if __name__=='__main__':main()
