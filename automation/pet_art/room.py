"""펫 뽑기 장면(2.40): 오두막 방, 매달린 나무 간판, 펫 카드(릴에 도는 문양), 열리는 상자 뚜껑.
기계 몸통은 처음부터 쓰던 나무 상자 그림(art/pet_hut/slot/body_empty.png)이고, 도트 한 칸 크기(폰 3픽셀)를 거기에 맞췄다.
사용: python3 automation/pet_art/room.py <전체 프로젝트 폴더>   → game/art/pet_hut/room/*.png
"""
import sys,pathlib,random,math
import numpy as np
from PIL import Image,ImageDraw,ImageFont
HERE=pathlib.Path(__file__).resolve();sys.path.insert(0,str(HERE.parents[1]/'shop_art'))
import make as K                                   # 가게 벽을 그린 도구(널빤지, 기둥, 선반, 불빛)
rgb=K.rgb;BAY=K.BAY;P=K.P;OUT=HERE.parents[2]/'game/art/pet_hut/room'
W,H,FOOT=640,1050,760                               # 방 그림 크기와, 기계 발이 놓이는 높이. 폰에서는 가운데 360칸이 보인다
CX=W//2;WALL=FOOT-44;LAMPS=(166,474)                               # 벽과 마루가 만나는 높이
INK=rgb('1d0e07')
def mix(a,b,t):return tuple(int(x+(y-x)*t) for x,y in zip(a,b))
def box(s,x,y,w,h,pal,edge=True):
    """나무 토막: 위 밝고 아래 어둡게, 결 몇 줄, 짙은 테두리"""
    dark,mid,lite,seam=[rgb(c) for c in pal];d=s.d;d.rectangle((x-1,y-1,x+w,y+h),fill=seam);d.rectangle((x,y,x+w-1,y+h-1),fill=mid);d.line((x,y,x+w-1,y),fill=lite);d.line((x,y,x,y+h-1),fill=mix(mid,lite,.5));d.line((x,y+h-1,x+w-1,y+h-1),fill=dark);d.line((x+w-1,y+1,x+w-1,y+h-1),fill=mix(mid,dark,.6))
    r=random.Random(x*31+y*17+w)
    for _ in range(w*h//90):
        gx=x+r.randint(2,max(2,w-12));gy=y+r.randint(2,max(2,h-3));d.line((gx,gy,min(x+w-3,gx+r.randint(4,16)),gy),fill=dark if r.random()<.6 else mix(mid,lite,.6))
def disc(s,cx,cy,rx,ry,cols,line=INK):
    """둥근 것: 왼쪽 위가 밝은 단계 칠"""
    a=np.array(s.im);yy,xx=np.mgrid[0:s.h,0:s.w];u=(xx-cx)/rx;v=(yy-cy)/ry;r=np.hypot(u,v);o=np.hypot((xx-cx)/(rx+1),(yy-cy)/(ry+1));a[(o<=1)&(r>1)]=line+(255,);k=(u*.6+v*.8+1)/2;n=len(cols)
    q=np.clip((k*n+(BAY[yy%4,xx%4]-.5)*.5).astype(int),0,n-1)
    for i,c in enumerate(cols):a[(r<=1)&(q==i)]=rgb(c)+(255,)
    s.im=Image.fromarray(a);s.d=ImageDraw.Draw(s.im)
def window(s,x,y,w,h,moon=True):
    """밤하늘이 보이는 창: 네 칸 유리, 두꺼운 틀, 턱"""
    pal=('5a3018','8e5a30','c98d50','2a1409');a=np.array(s.im);yy,xx=np.mgrid[0:s.h,0:s.w];m=(xx>=x)&(xx<x+w)&(yy>=y)&(yy<y+h);k=(yy-y)/h;C=[rgb(c) for c in ('14224a','1d3568','2a4f88','4678a8')];q=np.clip((k*4+(BAY[yy%4,xx%4]-.5)*.8).astype(int),0,3)
    for i,c in enumerate(C):a[m&(q==i)]=c+(255,)
    s.im=Image.fromarray(a);s.d=ImageDraw.Draw(s.im);d=s.d;r=random.Random(5)
    for _ in range(16):px,py=x+r.randint(3,w-4),y+r.randint(3,int(h*.6));d.point((px,py),fill=rgb('dcecff' if r.random()<.6 else '8ab4e4'))
    for px,py in ((x+16,y+14),(x+w-22,y+40)):d.line((px-1,py,px+1,py),fill=rgb('f4f8ff'));d.line((px,py-1,px,py+1),fill=rgb('f4f8ff'))
    if moon:mx,my=x+w-26,y+20;disc(s,mx,my,10,10,('fffbe0','f8e8a8','e8cc78'),line=rgb('3c6098'));a=np.array(s.im);yy,xx=np.mgrid[0:s.h,0:s.w];m=(np.hypot(xx-mx+6,yy-my+3)<=9)&(np.hypot(xx-mx,yy-my)<=11);a[m]=rgb('1d3568')+(255,);s.im=Image.fromarray(a);s.d=d=ImageDraw.Draw(s.im)
    for i in range(w):      # 먼 산과 나무
        t=int(9+5*math.sin(i*.09)+3*math.sin(i*.23+1));d.line((x+i,y+h-t,x+i,y+h-1),fill=rgb('16305a'));u=int(4+3*abs(math.sin(i*.31))+(i%5==0)*3);d.line((x+i,y+h-u,x+i,y+h-1),fill=rgb('0d1c3a'))
    t=7;box(s,x-t,y-t,w+2*t,t,pal);box(s,x-t,y+h,w+2*t,t,pal);box(s,x-t,y-t,t,h+2*t,pal);box(s,x+w,y-t,t,h+2*t,pal);box(s,x+w//2-2,y,4,h,pal);box(s,x,y+h//2-2,w,4,pal);box(s,x-t-5,y+h+t,w+2*t+10,6,pal)
    d=s.d;d.line((x+4,y+h//2-8,x+14,y+4),fill=rgb('7fb0dc'));d.line((x+6,y+h//2-8,x+17,y+4),fill=rgb('5c90c4'))
def pot(s,x,y,leaf=('1f4a28','3a7a3a','6cb04c')):
    """화분: 밑동이 (x,y)"""
    d=s.d;c=[rgb(v) for v in ('8a3c22','bc5c34','e08a54')];d.polygon([(x-10,y-15),(x+10,y-15),(x+7,y),(x-7,y)],fill=c[1],outline=INK);d.line((x-7,y-13,x-5,y-2),fill=c[2]);d.line((x-6,y-13,x-4,y-2),fill=c[2]);d.line((x+7,y-13,x+5,y-2),fill=c[0]);d.rectangle((x-12,y-19,x+12,y-15),fill=c[1],outline=INK);d.line((x-11,y-18,x+11,y-18),fill=c[2])
    L=[rgb(v) for v in leaf];r=random.Random(x)
    for i in range(13):
        a=-math.pi*(.12+.76*i/12);l=r.randint(13,24);ex=x+math.cos(a)*l*.95;ey=y-19+math.sin(a)*l;mx=x+math.cos(a)*l*.5;my=y-19+math.sin(a)*l*.62
        for w_,col in ((5,INK),(3,L[i%2])):d.line((x,y-19,mx,my),fill=col,width=w_);d.line((mx,my,ex,ey),fill=col,width=max(1,w_-1))
        d.line((mx,my,ex,ey),fill=L[2])
def jar(s,x,y,w,h,fill):
    d=s.d;c=[rgb(v) for v in fill];d.rounded_rectangle((x,y-h,x+w-1,y-1),3,fill=rgb('5a7a80'),outline=INK);d.rectangle((x+2,y-h+8,x+w-3,y-3),fill=c[1]);r=random.Random(x)
    for _ in range(w*h//14):px,py=r.randint(x+2,x+w-4),r.randint(y-h+8,y-4);d.rectangle((px,py,px+1,py+1),fill=c[r.randint(0,2)])
    d.line((x+3,y-h+4,x+3,y-5),fill=rgb('d4f0ec'));d.rectangle((x+1,y-h-3,x+w-2,y-h+1),fill=rgb('b07a3c'),outline=INK);d.line((x+2,y-h-2,x+w-3,y-h-2),fill=rgb('e0b064'))
def book(s,x,y,w,h,col):
    c=rgb(col);d=s.d;d.rectangle((x,y-h,x+w-1,y-1),fill=c,outline=INK);d.line((x+1,y-h+1,x+1,y-2),fill=mix(c,(255,255,255),.35));d.line((x+2,y-h+4,x+w-2,y-h+4),fill=rgb('f0cc78'));d.line((x+2,y-5,x+w-2,y-5),fill=rgb('f0cc78'))
def picture(s,x,y,w,h):
    """액자 속 물고기"""
    box(s,x,y,w,h,('6a3a18','b07a34','e8bc64','2a1409'));d=s.d;d.rectangle((x+4,y+4,x+w-5,y+h-5),fill=rgb('f0dcae'));d.line((x+4,y+4,x+w-5,y+4),fill=rgb('c8a870'));cx,cy=x+w//2-2,y+h//2;d.ellipse((cx-11,cy-6,cx+8,cy+6),fill=rgb('4a9aa8'),outline=INK);d.polygon([(cx+7,cy),(cx+15,cy-6),(cx+15,cy+6)],fill=rgb('3a7a8c'),outline=INK);d.point((cx-6,cy-2),fill=INK);d.line((cx-4,cy+3,cx+4,cy+3),fill=rgb('9ad8d8'))
def bunting(s,x0,y0,x1,sag,cols):
    """줄에 매단 세모 깃발"""
    d=s.d;n=(x1-x0)//22;f=lambda t:y0+sag*4*t*(1-t);pts=[(x0+(x1-x0)*i/60,f(i/60)) for i in range(61)];d.line(pts,fill=INK,width=2)
    for i in range(n):
        t0=(i+.12)/n;t1=(i+.88)/n;a=(x0+(x1-x0)*t0,f(t0)+1);b=(x0+(x1-x0)*t1,f(t1)+1);c=rgb(cols[i%len(cols)]);m=((a[0]+b[0])/2,max(a[1],b[1])+17);d.polygon([a,b,m],fill=c,outline=INK);d.line((a[0]+2,a[1]+2,m[0],m[1]-3),fill=mix(c,(255,255,255),.4));d.line((b[0]-2,b[1]+2,m[0]+1,m[1]-3),fill=mix(c,(0,0,0),.25))
def lantern(s,x,y):
    """기둥에 걸린 등불"""
    d=s.d;d.rectangle((x-1,y-14,x+1,y-9),fill=INK);d.polygon([(x-9,y-4),(x-5,y-10),(x+5,y-10),(x+9,y-4)],fill=rgb('8a5a26'),outline=INK);d.line((x-5,y-9,x+4,y-9),fill=rgb('d8a04c'));d.rectangle((x-7,y-3,x+7,y+13),fill=rgb('ffcf62'),outline=INK);d.rectangle((x-4,y,x+4,y+11),fill=rgb('fff0b4'));d.rectangle((x-2,y+3,x+2,y+10),fill=rgb('ffffff'));d.line((x-4,y-2,x-4,y+12),fill=rgb('8a5a26'));d.line((x+4,y-2,x+4,y+12),fill=rgb('8a5a26'));d.rectangle((x-9,y+14,x+9,y+17),fill=rgb('8a5a26'),outline=INK);d.line((x-8,y+15,x+8,y+15),fill=rgb('d8a04c'))
def rug(s,cx,cy,rx,ry):
    """둥근 깔개: 물결 띠와 술"""
    a=np.array(s.im);yy,xx=np.mgrid[0:s.h,0:s.w];u=(xx-cx)/rx;v=(yy-cy)/ry;r=np.hypot(u,v);an=np.arctan2(v,u);m=r<=1
    fr=(np.hypot((xx-cx)/(rx+6),(yy-cy)/(ry+5))<=1)&~m&((np.floor(an*46/math.pi)%2)==0);a[fr]=rgb('e8cf98')+(255,)
    z=r+.022*np.sin(an*26);C=['f2dfb0','1f7a78','f2dfb0','c9503c','f2dfb0','2a8f8a','1f7a78'];E=[0,.18,.42,.50,.70,.78,.94,1.01]
    for c,e0,e1 in zip(C,E,E[1:]):a[m&(z>=e0)&(z<e1)]=rgb(c)+(255,)
    a[m&(r>.94)]=rgb('155450')+(255,)
    dot=m&(r>.52)&(r<.68)&((np.floor((an+math.pi)*20/math.pi)%2)==0)&(np.abs(r-.6)<.045);a[dot]=rgb('f2dfb0')+(255,)
    g=((xx//2+yy)%3==0)&m;a[g,:3]=(a[g,:3]*.93).astype('uint8');sh=m&(v>.55);a[sh,:3]=(a[sh,:3]*.86).astype('uint8');s.im=Image.fromarray(a);s.d=ImageDraw.Draw(s.im)
def ball(s,x,y,r):
    disc(s,x,y-r,r,r,('ffe08a','f0a83c','c8702a','8a4218'));d=s.d;d.arc((x-r,y-2*r,x+r,y),200,340,fill=rgb('fff6d0'));d.arc((x-r-4,y-2*r+4,x+r-4,y+8),250,360,fill=rgb('2a8f8a'),width=2)
def yarn(s,x,y,r):
    disc(s,x,y-r,r,r,('f2a098','dc6a5e','b04a44','7a2c30'));d=s.d
    for i in range(-2,3):d.arc((x-r+2+i,y-2*r+2+i*2,x+r-2+i,y-2+i*2),20,150,fill=rgb('f8c4b8'))
    d.line([(x+r-2,y-3),(x+r+7,y-1),(x+r+13,y-4),(x+r+20,y-2)],fill=rgb('dc6a5e'),width=2)
def bowl(s,x,y):
    d=s.d;d.ellipse((x-15,y-14,x+15,y-6),fill=rgb('7a4a24'),outline=INK);d.polygon([(x-16,y-10),(x+16,y-10),(x+12,y),(x-12,y)],fill=rgb('2a8f8a'),outline=INK);d.line((x-14,y-9,x+14,y-9),fill=rgb('7ad8cc'));d.ellipse((x-3,y-6,x+3,y-2),fill=rgb('f2dfb0'))
    for px,py in ((x-9,y-11),(x-4,y-13),(x+2,y-12),(x+7,y-11),(x,y-10)):d.rectangle((px,py,px+3,py+2),fill=rgb('c98a4a'));d.point((px,py),fill=rgb('f0c080'))
def room():
    K.W,K.H=W,H;s=K.Scene(W,H);K.planks(s,0,0,W,WALL,('5e341a','935b32','bd814c','3a1e0e'),25,vertical=False,seed=71,knots=.5);o=FOOT-700
    # 마루: 앞으로 올수록 널이 넓어진다
    y=WALL;i=0
    while y<H:
        h=14+i*3;K.planks(s,0,y,W,min(h,H-y),('6b3f20','a0683a','cd945e','3e210f'),h,vertical=False,seed=300+i,knots=.35);y+=h;i+=1
    pal=('4a2612','7c4824','b0703a','24110a')
    box(s,0,WALL-13,W,13,pal);box(s,0,84+o,W,17,pal)
    for x in (142,484,20,606):box(s,x,0,14,WALL-13,pal);[K.bolt(s,x+4,yy) for yy in (89+o,WALL-10)]
    window(s,176,132+o,74,88);pot(s,192,226+o)
    e=222+o;K.shelf(s,384,e,96);book(s,390,e,8,26,'a83c34');book(s,398,e,7,22,'2a7a78');book(s,405,e,9,28,'c9903c');jar(s,418,e,19,24,('8adcd0','f4f0e0','fff8e8'));jar(s,441,e,16,19,('f0a83c','dc6a5e','ffe08a'));pot(s,468,e,('1f4a28','4a8a3a','8cc45a'));picture(s,408,136+o,46,34)
    bunting(s,150,102+o,490,15,('d8604c','f2dfb0','2a8f8a','e8b04a'));bunting(s,-6,104+o,148,9,('2a8f8a','e8b04a','d8604c','f2dfb0'));bunting(s,494,104+o,646,9,('d8604c','f2dfb0','2a8f8a','e8b04a'))
    window(s,52,132+o,74,88,False);window(s,516,132+o,74,88,False)                 # 넓은 화면에서만 보이는 양옆
    for x in LAMPS:lantern(s,x,300+o)
    s.shade(190,FOOT-12,262,16,.6);rug(s,CX,FOOT+52,166,46);s.shade(196,FOOT-2,250,10,.8)
    ball(s,178,FOOT+128,13);yarn(s,452,FOOT+120,14);bowl(s,398,FOOT+176);pot(s,96,WALL+22);pot(s,556,WALL+24)
    K.light(s,[(166,300+o,230,.52),(474,300+o,230,.52),(CX,FOOT+30,260,.36),(CX,180+o,190,.16)],.62,(1.0,.90,.70));return s
# ── 상자: 뚜껑, 뚜껑 안쪽, 뚜껑을 뗀 몸통, 안에 든 보물, 새어 나오는 빛
SLOT=HERE.parents[2]/'game/art/pet_hut/slot'
def chest():
    a=np.array(Image.open(SLOT/'body_empty.png').convert('RGBA'));h,w=a.shape[:2];yy,xx=np.mgrid[0:h,0:w];r=np.hypot(xx-140,yy-102.5);ring=(yy>=103)&(r>=10.4)&(r<=18.6)
    lid=a.copy();lid[~((yy<=102)|ring)]=0;lid=lid[:122];body=a.copy()
    body[103:122,121:160]=a[103:122,164:203]                       # 고리에 가렸던 창틀을 옆에서 옮겨 메운다
    M=a[...,3]>0;body[:103]=0;Image.fromarray(lid).save(OUT/'lid.png');Image.fromarray(body).save(OUT/'body.png')
    # 뚜껑 안쪽: 놋쇠 테는 남기고 널빤지 자리에 누빈 천
    o=np.zeros((104,w,4),np.uint8);m=M[:104]&(yy[:104]<100);d=np.zeros((104,w));e=np.pad(m,1)
    for i in range(1,40):
        d[e[1:-1,1:-1]]=i;q=e.copy();q[1:]&=e[:-1];q[:-1]&=e[1:];q[:,1:]&=e[:,:-1];q[:,:-1]&=e[:,1:];e=q
    Y,X=yy[:104],xx[:104];C=[rgb(c) for c in ('0f3b40','17555a','22757a','3a9a98')];lit=np.clip(1.25-np.hypot((X-138)/130.,(Y-20)/80.),0,1);q=np.clip((lit*3.4+(BAY[Y%4,X%4]-.5)*.9).astype(int),0,3)
    for i,c in enumerate(C):o[m&(q==i)]=c+(255,)
    dia=((X+Y)%22==0)|((X-Y)%22==0);o[m&dia]=C[0]+(255,);dot=(((X+Y)%22<=1)&((X-Y)%22<=1));o[m&dot]=rgb('f0c860')+(255,)
    B=[rgb(c) for c in ('140a08','6a4818','b0802e','e0b050','8a5c20','2a1409')]
    for i,(e0,e1) in enumerate(((1,2),(2,5),(5,9),(9,12),(12,15),(15,17))):o[m&(d>=e0)&(d<e1)&(Y<98)]=B[i]+(255,)
    Image.fromarray(o).save(OUT/'lid_in.png')
    # 보물 더미
    s=K.Scene(232,34);s.im=Image.new('RGBA',(232,34));s.d=ImageDraw.Draw(s.im);r_=random.Random(8);D=s.d
    for row,(y,n) in enumerate(((14,26),(20,30),(26,32))):
        for i in range(n):
            x=6+i*(220/(n-1))+r_.randint(-2,2);t=y-int(9*math.exp(-((x-116)/70.)**2))+r_.randint(-2,2)
            if r_.random()<.36:D.ellipse((x-5,t-4,x+5,t+4),fill=rgb('e8a828'),outline=INK);D.arc((x-4,t-3,x+4,t+3),180,300,fill=rgb('fff0a0'));D.line((x-1,t-1,x+1,t-1),fill=rgb('a86c14'))
            else:D.ellipse((x-5,t-5,x+5,t+5),fill=rgb('e4dce8'),outline=INK);D.ellipse((x-4,t-4,x+2,t+2),fill=rgb('fffaf4'));D.point((x-2,t-3),fill=rgb('ffffff'));D.arc((x-4,t-4,x+4,t+4),20,110,fill=rgb('a898b8'))
    Image.fromarray(np.array(s.im)).save(OUT/'heap.png')
    # 빛: 위로 갈수록 옅어지는 점무늬(부채꼴 살은 쓰지 않는다)
    hh,ww=250,276;Y,X=np.mgrid[0:hh,0:ww];up=(hh-Y)/hh;half=104+26*up;side=np.clip(1-np.abs(X-138)/half,0,1)**.6;k=side*(1-up)**1.1;q=np.clip((k*6+(BAY[Y%4,X%4]-.5)*.95).round()/6,0,1);g=np.full((hh,ww,4),255,np.uint8);g[...,3]=(q*235).astype(np.uint8);Image.fromarray(g).save(OUT/'shine.png')
    n=220;Y,X=np.mgrid[0:n,0:n];k=np.clip(1-np.hypot(X-109.5,Y-109.5)/109.5,0,1)**1.2;q=np.clip((k*6+(BAY[Y%4,X%4]-.5)*.95).round()/6,0,1);g=np.full((n,n,4),255,np.uint8);g[...,3]=(q*225).astype(np.uint8);Image.fromarray(g).save(OUT/'halo.png')
def sign(w=164,h=46):
    """줄에 매달린 나무 간판"""
    s=K.Scene(w,h);s.im=Image.new('RGBA',(w,h));s.d=ImageDraw.Draw(s.im);box(s,1,1,w-2,h-2,('6a3a18','a4682e','dc9c50','2a1409'));d=s.d;d.rectangle((6,6,w-7,h-7),outline=rgb('5a3014'));d.rectangle((7,7,w-8,h-8),fill=rgb('f2dfb0'));d.line((7,7,w-8,7),fill=rgb('c9a468'));d.line((7,8,w-8,8),fill=rgb('dcc08a'))
    for x,y in((3,3),(w-6,3),(3,h-6),(w-6,h-6)):d.rectangle((x,y,x+2,y+2),fill=rgb('f0c860'),outline=INK)
    return s.im
# ── 릴에 도는 펫 카드: 등급마다 바탕색이 다르고, 펫은 두 배로 크게(큰 펫은 얼굴 쪽만)
PETS=['d_chick','d_frog','d_mouse','c_mushroom','c_puffbird','c_slime','b_hamster','b_hedgehog','b_sparrow','a_fennec','a_otter','a_owl','s_fairy','s_tome','s_wisp','ss_golem','ss_knight','ss_storm','sss_apostle','sss_demon','sss_lunar','sss_seraph']
GRADE={'d':0,'c':1,'b':2,'a':3,'s':4,'ss':5,'sss':6}
TONE=[('4e5a68','7d8a9a','a9b6c4','dfe8f0','3a4452'),('1f5a3a','3d8f5c','79c98e','c0f4c4','143c26'),('1d4a86','3c7fc4','84c0f0','cdeaff','122e58'),('4a3488','7a5cc0','b49cec','e4d8ff','2c1e58'),('a06a10','dca02c','ffd860','fff4b8','5e3a08'),('9c2c28','dc5a40','ffa070','ffe0c0','561214'),('141c40','2c3c78','5a78c0','ffe27a','0a0e22')]
TW,TH=58,49
def tile(pet):
    w,h=TW,TH;g=GRADE[pet.split('_')[0]];dk,md,lt,hi,ed=[rgb(c) for c in TONE[g]];a=np.zeros((h,w,4),np.uint8);yy,xx=np.mgrid[0:h,0:w]
    q=np.hypot((xx-w/2+.5)/(w*.52),(yy-h*.56)/(h*.62))*2.6+(BAY[yy%4,xx%4]-.5)*.8;a[...]=dk+(255,);a[q<1.9]=md+(255,);a[q<.9]=lt+(255,);im=Image.fromarray(a);d=ImageDraw.Draw(im);r=random.Random(g*7+3)
    if g==4:      # 마름모 무늬
        for i in range(-2,8):
            for j in range(-1,6):
                x,y=i*12+(j%2)*6,j*10+2
                if math.hypot((x-w/2)/(w*.5),(y-h/2)/(h*.5))>.62:d.point([(x,y-1),(x-1,y),(x+1,y),(x,y+1)],fill=hi)
    if g==5:      # 아래에서 일렁이는 불꽃
        for x in range(0,w,2):t=int(7+4*math.sin(x*.55)+3*math.sin(x*1.3));d.line((x,h-t,x,h),fill=lt);d.line((x+1,h-t+3,x+1,h),fill=hi)
    if g==6:      # 밤하늘 별
        for _ in range(16):
            x,y=r.randint(4,w-5),r.randint(4,h-8);d.point((x,y),fill=rgb('ffffff'))
            if r.random()<.35:d.point([(x-1,y),(x+1,y),(x,y-1),(x,y+1)],fill=hi)
    m=Image.open(HERE.parents[2]/('game/art/pet_hut/pets/%s_idle.png'%pet)).convert('RGBA');s=m.height;p=m.crop((0,0,s,s));bx=p.getbbox();low=bx[3]-bx[1]<=h-3;px=w//2-((bx[0]+bx[2])//2 if bx[2]-bx[0]<=w-6 else s//2);py=(h-4 if h-4-bx[3]+bx[1]>=2 else h-2)-bx[3] if low else 4-bx[1]      # 키가 크면 윗몸만
    if low:sh=Image.new('RGBA',(w,h));ImageDraw.Draw(sh).ellipse((w//2-17,h-10,w//2+17,h-4),fill=ed+(170,));im.alpha_composite(sh)
    on=Image.new('RGBA',(w,h));on.paste(p,(px,py));im.alpha_composite(on)
    d=ImageDraw.Draw(im);line=rgb('140a10');fl,fd=(hi,md) if g<6 else (rgb('ffe99a'),rgb('b0782a'));d.rectangle((0,0,w-1,h-1),outline=line);d.rectangle((1,1,w-2,h-2),outline=fd);d.line((1,1,w-2,1),fill=fl);d.line((1,1,1,h-2),fill=fl);d.rectangle((2,2,w-3,h-3),outline=ed)
    for x,y in((0,0),(w-1,0),(0,h-1),(w-1,h-1)):im.putpixel((x,y),(0,0,0,0))
    for x,y in((1,1),(w-2,1),(1,h-2),(w-2,h-2)):im.putpixel((x,y),line+(255,))
    return im
def smear(im,r=9):
    """돌 때 쓰는 세로로 번진 카드: 네 단계로 끊어 도트가 보이게"""
    a=np.array(im).astype(np.float32);p=np.pad(a,((r,r),(0,0),(0,0)));al=p[...,3:]/255;n=2*r+1;c=sum(p[i:i+a.shape[0],:,:3]*al[i:i+a.shape[0]] for i in range(n));w=sum(al[i:i+a.shape[0]] for i in range(n));o=np.zeros_like(a);o[...,:3]=(c/np.maximum(w,1e-3))//14*14+7;o[...,3]=np.where(w[...,0]/n>.45,255,0);return Image.fromarray(o.clip(0,255).astype(np.uint8))
def cards():
    T=[tile(p) for p in PETS];a=Image.new('RGBA',(TW*len(T),TH*2))
    for i,t in enumerate(T):a.paste(t,(i*TW,0));a.paste(smear(t),(i*TW,TH))
    a.save(OUT/'tiles.png')
def letters():
    """등급 글자: 게임 글꼴을 정수배로 키워 띠 칠과 두 겹 테두리를 두른다"""
    f=ImageFont.truetype(str(P/'font/neodgm.ttf'),16);T=[('f4f8ff','b4c0d0','74849a'),('e4ffd8','74d488','2f8c50'),('e0f6ff','6cb8f4','2a68b4'),('f6e8ff','b48cf0','6c44b4'),('fffbd0','ffd04a','d8841c'),('fff0c8','ff7a50','c02c30'),('ffffff','ffe27a','e89a30')]
    for g,n in enumerate(('D','C','B','A','S','SS','SSS')):
        k=7 if g>=4 else 5;im=Image.new('L',(60,20));ImageDraw.Draw(im).text((2,2),n,font=f,fill=255);b=im.getbbox();m=np.array(im.crop(b))>100;m=np.kron(m,np.ones((k,k),bool));h,w=m.shape;p=np.pad(m,9);H_,W_=p.shape;yy,xx=np.mgrid[0:H_,0:W_]
        def grow(q,r):
            o=q.copy()
            for dy in range(-r,r+1):
                for dx in range(-r,r+1):
                    if dx*dx+dy*dy<=r*r+1:o|=np.roll(q,(dy,dx),(0,1))
            return o
        a=np.zeros((H_,W_,4),np.uint8);o1=grow(p,3);o2=grow(p,5);a[np.roll(o2,(3,0),(0,1))]=(20,8,6,130);a[o2]=rgb('fff6dc')+(255,);a[o1]=rgb('2a1409')+(255,);t=(yy-9)/h;C=[rgb(c) for c in T[g]];q=np.clip((t*3+(BAY[yy%4,xx%4]-.5)*.5).astype(int),0,2)
        for i in range(3):a[p&(q==i)]=C[i]+(255,)
        a[p&~np.roll(p,1,0)]=(255,255,255,255);a[p&~np.roll(p,1,1)]=C[0]+(255,);lo=p&~np.roll(p,-1,0);a[lo]=tuple(int(v*.62) for v in C[2])+(255,)
        if g>=4:      # 결을 가르는 흰 빗금
            z=p&(((xx+yy)%46)<4);a[z,:3]=(a[z,:3]*.35+255*.65).astype(np.uint8)
        Image.fromarray(a).save(OUT/('grade_%d.png'%g))
def star():
    """도트 별 두 장(반짝임). 흰색으로 두고 게임에서 등급 색을 입힌다"""
    F=[["......#......","......#......",".....###.....",".....###.....","....#####....","#############",".###########.","...#######...","...#######...","..#########..","..####.####..",".###.....###.",".#.........#."],[".............","......#......","......#......",".....###.....",".....###.....","..#########..","...#######...","....#####....","....#####....","...###.###...","...#.....#...",".............","............."]]
    a=np.zeros((13,26,4),np.uint8)
    for i,f in enumerate(F):
        m=np.array([[c=='#' for c in r] for r in f]);o=m.copy()
        for dy,dx in((0,1),(0,-1),(1,0),(-1,0)):o|=np.roll(m,(dy,dx),(0,1))
        b=a[:,i*13:i*13+13];b[o]=(42,20,9,255);b[m]=(255,255,255,255);lo=m&~np.roll(m,-2,0);b[lo]=(214,200,190,255)
    Image.fromarray(a).save(OUT/'star.png')
def glass(w=187,h=161):
    """릴 창의 위아래 그늘"""
    a=np.zeros((h,w,4),np.uint8);yy,xx=np.mgrid[0:h,0:w];d=np.minimum(yy,h-1-yy);a[(d<13)&(BAY[yy%4,xx%4]>d/13.)]=(30,14,8,150);a[d<3]=(30,14,8,190);return Image.fromarray(a)
def preview():
    """뽑기 칸에 보이는 작은 그림: 방과 상자를 절반으로 줄여 다시 도트로 다듬는다"""
    import cv2
    o=lambda n:Image.open(OUT/(n+'.png')).convert('RGBA');v=o('room');bx,by=CX-138,FOOT-397
    v.alpha_composite(Image.open(SLOT/'lever_pull_00.png').convert('RGBA'),(bx+247,by+156));v.alpha_composite(o('body'),(bx,by));R=Image.new('RGBA',(186,159),rgb('f2dfb4')+(255,));d=ImageDraw.Draw(R);t=o('tiles')
    for c in range(3):
        d.line((c*62+61,0,c*62+61,159),fill=rgb('3a2010'));d.line((c*62+60,0,c*62+60,159),fill=rgb('c9a468'))
        for r in range(3):g=((2,4,0),(6,1,5),(3,0,6))[r][c];i=[k for k,p_ in enumerate(PETS) if GRADE[p_.split('_')[0]]==g][0];R.alpha_composite(t.crop((i*TW,0,i*TW+TW,TH)),(c*62+2,r*53+2))
    v.alpha_composite(R,(bx+48,by+119));v.alpha_composite(o('glass'),(bx+48,by+118));v.alpha_composite(o('lid'),(bx,by));v.alpha_composite(o('sign'),(bx+56,by-62))
    d=ImageDraw.Draw(v)
    for x in (bx+78,bx+198):d.rectangle((x-1,by-200,x+1,by-62),fill=INK);d.line((x,by-200,x,by-62),fill=rgb('c9a468'))
    for i in range(5):v.alpha_composite(Image.open(SLOT/('btn_on%d.png'%i)).convert('RGBA'),(bx+(57,92,128,164,200)[i],by+289))
    a=np.array(v.convert('RGB').crop((CX-238,by-76,CX+238,by+296))).astype(np.float32);a=cv2.resize(a,(238,186),interpolation=cv2.INTER_AREA);a=np.clip(a+(a-cv2.GaussianBlur(a,(0,0),1.))*.75,0,255)/255;sys.path.insert(0,str(HERE.parents[1]/'spot_art'));from gb import quant
    Image.fromarray((np.clip(quant(a,150),0,1)*255+.5).astype(np.uint8)).save(HERE.parents[2]/'game/art/pet_hut/ui/gacha.png')
def main():
    OUT.mkdir(parents=True,exist_ok=True);room().im.convert('RGB').save(OUT/'room.png');chest();cards();letters();star();glass().save(OUT/'glass.png');sign().save(OUT/'sign.png');sign(248,62).save(OUT/'plate.png');preview();print('ok')
if __name__=='__main__':main()
