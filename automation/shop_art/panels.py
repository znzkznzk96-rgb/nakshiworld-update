"""2.41 우편·가이드·퀘스트·가방·도감·설정 화면의 무대(벽·바닥·윗장식)와 소품.
마을 가게(make.py)와 같은 방법: 있던 그림을 떼어 쓰고 벽·선반·빛만 그린다. 사람과 동물은 새로 그리지 않는다.
사용: python3 automation/shop_art/panels.py <전체 프로젝트 폴더> [이름…]   → game/art/shops/*.png
"""
import sys,random,pathlib,io,base64
import numpy as np
from PIL import Image,ImageDraw
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parent))
import make as M
from make import Scene,rgb,art,cut,icon,planks,plaster,beam,bolt,shelf,light,small,PROP,BAY,W,H
P,OUT=M.P,M.OUT
def big(p,h):
    """크게 그린 원화를 화면 크기로 줄인다"""
    im=art(p);im=im.crop(im.getbbox());return im.resize((max(1,round(im.width*h/im.height)),h),Image.LANCZOS)
def hard(im,cut_at=110):
    a=np.array(im);a[...,3]=np.where(a[...,3]>cut_at,255,0);return Image.fromarray(a)
def mix(a,b,k):return tuple(int(x*(1-k)+y*k) for x,y in zip(a,b))

# ── 작은 물건: 봉투, 소포, 두루마리, 책, 쪽지
def envelope(d,x,y,w,h,paper='f3e2bd',seal='b8352c',lean=0):
    p=rgb(paper);o=rgb('4a2c18');d.rectangle((x,y,x+w-1,y+h-1),fill=o);d.rectangle((x+1,y+1,x+w-2,y+h-2),fill=p);m=x+w//2
    for i in range(min(h-3,w//2)):
        if y+1+i*2//3<y+h-2:d.point((x+1+i,y+1+i*2//3),fill=mix(p,o,.45));d.point((x+w-2-i,y+1+i*2//3),fill=mix(p,o,.45))
    d.line((x+1,y+1,x+w-2,y+1),fill=mix(p,(255,255,255),.6))
    if seal and w>7:d.rectangle((m-1,y+h//2-1,m,y+h//2),fill=rgb(seal))
def parcel(d,x,y,w,h,c='b98048',tape='7a4a24',tie='e8d9ae'):
    c=rgb(c);o=rgb('2c170b');d.rectangle((x,y,x+w-1,y+h-1),fill=o);d.rectangle((x+1,y+1,x+w-2,y+h-2),fill=c);d.line((x+1,y+1,x+w-2,y+1),fill=mix(c,(255,240,200),.5));d.line((x+1,y+h-2,x+w-2,y+h-2),fill=mix(c,o,.4));d.line((x+w-2,y+1,x+w-2,y+h-2),fill=mix(c,o,.3))
    m=x+w//2;d.line((m,y+1,m,y+h-2),fill=rgb(tie));d.line((x+1,y+h//2,x+w-2,y+h//2),fill=rgb(tie));d.rectangle((m-1,y-2,m+1,y),fill=rgb(tie));d.point((m,y-1),fill=o)
def scroll(d,x,y,w,c='ecd9ab',tie='b8352c'):
    o=rgb('4a2c18');d.rectangle((x,y,x+w-1,y+4),fill=o);d.rectangle((x+1,y+1,x+w-2,y+3),fill=rgb(c));d.line((x+1,y+1,x+w-2,y+1),fill=(255,248,224));d.rectangle((x+w//2-1,y,x+w//2,y+4),fill=rgb(tie))
SPINES=['8e3b2c','b3582f','2f6a4c','2c5a78','7a5a2a','c79a3c','5b3a5c','a8452f','36705f','d9c49a','4a6d8a','95402f','6b7f3a']
def books(s,x,y,w,h,seed,gap=.12):
    """책장 한 칸: 높이와 두께가 제각각인 책등"""
    r=random.Random(seed);d=s.d;q=x
    while q<x+w-2:
        if r.random()<gap:
            g=r.randint(3,7)
            if r.random()<.5 and q+12<x+w:      # 눕힌 책
                yy=y+h
                for _ in range(r.randint(2,4)):
                    c=rgb(r.choice(SPINES));b=r.randint(9,12);yy-=3
                    if q+b<x+w:d.rectangle((q,yy,q+b,yy+2),fill=c);d.line((q,yy,q+b,yy),fill=mix(c,(255,240,210),.35));d.line((q,yy+2,q+b,yy+2),fill=mix(c,(0,0,0),.4))
                q+=13
            else:q+=g
            continue
        b=min(r.randint(3,6),x+w-q);t=r.randint(int(h*.62),h-1);c=rgb(r.choice(SPINES));yy=y+h-t;lean=r.random()<.07 and q+b+4<x+w
        if lean:
            for i in range(t):d.line((q+(t-i)*3//t,yy+i,q+(t-i)*3//t+b-1,yy+i),fill=c)
            q+=b+4;continue
        d.rectangle((q,yy,q+b-1,y+h-1),fill=c);d.line((q,yy,q,y+h-1),fill=mix(c,(255,240,210),.32));d.line((q+b-1,yy,q+b-1,y+h-1),fill=mix(c,(0,0,0),.42))
        if b>3:
            g=rgb('e8c768');d.line((q+1,yy+2,q+b-2,yy+2),fill=mix(c,g,.75))
            if t>12:d.line((q+1,y+h-4,q+b-2,y+h-4),fill=mix(c,g,.6))
        q+=b
def note(d,x,y,w,h,seed=0,paper='f4e6c2',pin='d8402f',mark=None):
    """핀으로 꽂은 쪽지"""
    r=random.Random(seed);p=rgb(paper);d.rectangle((x+1,y+2,x+w,y+h+1),fill=(52,30,16));d.rectangle((x,y,x+w-1,y+h-1),fill=p);d.line((x,y,x+w-1,y),fill=mix(p,(255,255,255),.6));d.line((x,y+h-1,x+w-1,y+h-1),fill=mix(p,rgb('8a6238'),.45));d.line((x+w-1,y,x+w-1,y+h-1),fill=mix(p,rgb('8a6238'),.3))
    d.point((x+w-1,y+h-1),fill=(52,30,16));d.point((x+w-2,y+h-1),fill=mix(p,rgb('8a6238'),.7));yy=y+5
    while yy<y+h-3 and mark is None:
        l=r.randint(int(w*.45),w-5);d.line((x+2,yy,x+2+l,yy),fill=mix(p,rgb('6b4526'),.55));yy+=3
    m=x+w//2;c=rgb(pin);d.rectangle((m-1,y,m+1,y+2),fill=c);d.point((m-1,y),fill=mix(c,(255,255,255),.6));d.line((m-1,y+3,m+1,y+3),fill=mix(c,(0,0,0),.5))

# ── 여섯 무대. 화면에 보이는 곳은 대개 아래 110칸, 가로 65~335
def wall_mail():
    s=Scene();plaster(s,0,0,W,H,('7ba0ba','9cc0d2','c6dfe4'),101);planks(s,0,110,W,40,('22384f','33526e','587c98','121f2e'),14,seed=102);beam(s,0,105,W,6,pal=('22384f','3f6484','86abc2','121f2e'));beam(s,0,0,W,8)
    for x in(62,330):beam(s,x,0,9,H);bolt(s,x+2,106)
    d=s.d;x0,y0,cw,ch,nx,ny=172,48,19,17,8,4      # 편지 칸
    d.rectangle((x0-5,y0-7,x0+nx*cw+4,y0+ny*ch+5),fill=rgb('1d0e07'));beam(s,x0-4,y0-6,nx*cw+8,5);beam(s,x0-4,y0+ny*ch+1,nx*cw+8,4);d=s.d;r=random.Random(103)
    for j in range(ny):
        for i in range(nx):
            x=x0+i*cw;y=y0+j*ch;d.rectangle((x,y,x+cw-1,y+ch-1),fill=rgb('6f3f20'));d.rectangle((x+1,y+1,x+cw-2,y+ch-2),fill=rgb('241208'));d.line((x+1,y+1,x+cw-2,y+1),fill=rgb('120803'));d.line((x+1,y+ch-1,x+cw-2,y+ch-1),fill=rgb('a3653a'));k=r.random()
            if k<.50:
                for q in range(r.randint(1,3)):envelope(d,x+3+q,y+ch-10-q*2,cw-7,9,r.choice(['f3e2bd','e9d3a4','dfe6e2','f6ecd4']),r.choice(['b8352c','2c6a8a',None]))
            elif k<.66:
                for q in range(3):scroll(d,x+3,y+ch-6-q*4,cw-6,tie=r.choice(['b8352c','2f6a4c']))
            elif k<.80:parcel(d,x+4,y+ch-11,cw-8,10,r.choice(['b98048','a86b3a','c79a5c']))
    d.rectangle((x0+nx*cw//2-15,y0-14,x0+nx*cw//2+15,y0-4),fill=rgb('1d0e07'));d.rectangle((x0+nx*cw//2-14,y0-13,x0+nx*cw//2+14,y0-5),fill=rgb('d9a441'));d.line((x0+nx*cw//2-14,y0-13,x0+nx*cw//2+14,y0-13),fill=rgb('fbe08a'));envelope(d,x0+nx*cw//2-6,y0-12,13,7)
    parcel(d,176,30,20,12,'c79a5c');parcel(d,199,33,14,9,'a86b3a');parcel(d,258,26,17,16,'b98048');parcel(d,278,32,22,10,'d0a868')
    s.prop('hwindow',78,96);s.prop('hwindow',112,96);d=s.d
    for a in((20,118,30,30),(352,122,26,26),(300,130,24,19),(14,98,18,18)):parcel(d,*a)
    for x in(208,226,244):envelope(d,x,136,17,12)
    light(s,[(95,80,90,.42),(250,80,120,.46),(300,30,80,.22)],.64);return s
def wall_guide():
    s=Scene();planks(s,0,0,W,H,('2c170d','4a2917','6e4125','160a05'),16,seed=111)
    rows=[(4,30),(40,30),(76,30),(112,34)]      # 책장 네 줄
    for x0,x1 in((0,58),(72,196),(208,328),(342,400)):
        for k,(y,h) in enumerate(rows):
            s.d.rectangle((x0,y,x1-1,y+h-1),fill=rgb('1a0c06'));books(s,x0+1,y+3,x1-x0-2,h-3,200+x0+k*7)
            s.shade(x0,y,x1-x0,4,.6);beam(s,x0,y+h,x1-x0,5)
    for x in(58,196,328):beam(s,x,0,14 if x!=196 else 12,H);bolt(s,x+4,38);bolt(s,x+4,110)
    d=s.d      # 둥근 창: 달밤 호수
    cx,cy,rr=268,66,30
    for y in range(cy-rr-4,cy+rr+5):
        for x in range(cx-rr-4,cx+rr+5):
            q=((x-cx)**2+(y-cy)**2)**.5
            if q<=rr+4.4:
                if q>rr+3.2 or (rr-.6<q<=rr+.4):c=rgb('1d0e07')
                elif q>rr:c=rgb('d9a441') if (x+y)<(cx+cy) else rgb('9c6a24')
                else:
                    k=(y-cy+rr)/(2*rr);k=round((k*8+(BAY[y%4,x%4]-.5)*.9))/8;c=mix(rgb('1c3a66'),rgb('6fa6c8'),min(1,max(0,k*1.25)))
                    if y>cy+12:c=mix(rgb('2f6f92'),rgb('163a5c'),min(1,(y-cy-12)/18))
                    elif y>cy+7-abs((x-cx+9)%22-11)*.55:c=rgb('17324a')
                d.point((x,y),fill=c)
    for y in range(cy-18,cy-6):
        for x in range(cx+4,cx+17):
            if (x-cx-10)**2+(y-cy+12)**2<=30:d.point((x,y),fill=rgb('fff3c4'))
    for i in range(6):d.line((cx+5+i%3,cy+15+i*2,cx+14-i%2,cy+15+i*2),fill=rgb('cfe6e0') if i%2==0 else rgb('6fa6c8'))
    d.line((cx,cy-rr,cx,cy+rr),fill=rgb('6f3f20'));d.line((cx-rr,cy,cx+rr,cy),fill=rgb('6f3f20'));d.line((cx-1,cy-rr,cx-1,cy+rr),fill=rgb('a3653a'));d.line((cx-rr,cy-1,cx+rr,cy-1),fill=rgb('a3653a'))
    s.paste(hard(big('guide64/book.png',34)),172,112);s.paste(icon('book'),212,122);d=s.d
    for k,c in enumerate(('8e3b2c','2c5a78','c79a3c')):d.rectangle((300,142-k*5,326-k*3,146-k*5),fill=rgb('1a0c06'));d.rectangle((301,143-k*5,325-k*3,145-k*5),fill=rgb(c));d.line((301,143-k*5,325-k*3,143-k*5),fill=mix(rgb(c),(255,240,210),.4))
    light(s,[(268,66,120,.40),(110,70,110,.52),(190,110,90,.36)],.56,(1.0,.84,.58));return s
def wall_quest():
    s=Scene();b=art('town/backdrop.png');s.paste(b.crop((250,10,250+W,160)),0,-6);s.paste(art('town/tree.png'),28,72);s.paste(art('town/tree.png'),326,70);s.d.rectangle((0,140,W,H),fill=rgb('569344'));s.d.line((0,140,W,140),fill=rgb('7cb45a'));s.paste(art('town/hedge.png'),0,128);s.paste(art('town/hedge.png'),66,131);s.paste(art('town/hedge.png'),318,130)
    a=np.array(s.im).astype(float);a[...,:3]*=np.array((1.02,.97,.90));s.im=Image.fromarray(a.clip(0,255).astype('uint8'));s.d=ImageDraw.Draw(s.im)
    for x in(162,320):beam(s,x,34,9,H);bolt(s,x+2,140)
    d=s.d;d.rectangle((166,40,324,137),fill=rgb('1d0e07'));planks(s,168,42,155,94,('7a4a24','a86f3c','c9935a','4a2a14'),19,vertical=False,seed=121);beam(s,164,37,163,6);beam(s,164,132,163,6)
    for j in range(5):      # 엇물린 둥근 기와
        y=16+j*5
        for i in range(-1,26):
            x=146+i*8-(j%2)*4+3
            if x<150-j*2 or x+7>339+j*2:continue
            q=rgb(['2f7a4a','2a6b42','37895a','256339'][(i*7+j*3)%4]);d.rectangle((x,y,x+7,y+5),fill=rgb('0f2c1c'));d.rectangle((x+1,y,x+6,y+4),fill=q);d.line((x+2,y+5,x+5,y+5),fill=q);d.line((x+1,y,x+6,y),fill=mix(q,(210,255,190),.42));d.line((x+6,y+1,x+6,y+4),fill=mix(q,(0,0,0),.3));d.point((x+1,y+4),fill=rgb('0f2c1c'));d.point((x+6,y+4),fill=rgb('0f2c1c'))
    beam(s,146,12,196,5);beam(s,140,40,208,4)
    d=s.d
    for a in((178,50,26,30,1),(210,54,22,20,2),(236,49,30,24,3,'f4e6c2','2c6a8a'),(272,52,24,32,4),(300,50,17,22,5,'e7efe0','d9a441'),(180,86,20,24,6,'f0dcb0','2f6a4c'),(206,80,34,40,7),(246,80,22,26,8,'f7ecd0','d9a441'),(274,90,30,28,9,'f4e6c2','2c6a8a'),(182,114,18,14,10),(246,112,24,16,11,'e9d3a4')):note(d,*a[:5],*(a[5:]))
    s.paste(hard(big('quest/fish.png',15)),211,97);s.paste(hard(big('quest/map.png',18)),279,95);s.prop('barrel2',140,H);s.prop('crate',322,H)
    light(s,[(245,80,150,.30),(110,80,120,.30)],.80,(1.0,.93,.78));return s
def canvas(s,x,y,w,h,pal,seed):
    """천막 천: 세로 솔기와 주름"""
    lo,mid,hi,seam=[rgb(c) for c in pal];r=random.Random(seed)
    for px in range(w):
        k=.5+.5*np.sin((px+seed)*.105)+.22*np.sin(px*.31+seed);c=mix(lo,hi,min(1,max(0,k*.62+.12)))
        for py in range(h):
            q=((k*.62+.12)*5+(BAY[(y+py)%4,(x+px)%4]-.5)*.9)//1/5;s.im.putpixel((x+px,y+py),(mix(lo,hi,min(1,max(0,q)))if q<.5 else mix(mid,hi,min(1,max(0,(q-.5)*2))))+(255,))
    s.d=ImageDraw.Draw(s.im)
    for px in range(34,w,66):
        s.d.line((x+px,y,x+px,y+h-1),fill=seam);s.d.line((x+px+1,y,x+px+1,y+h-1),fill=mix(hi,(255,255,255),.3))
        for py in range(3,h,6):s.d.line((x+px-3,y+py,x+px-3,y+py+2),fill=mix(lo,seam,.5));s.d.line((x+px+4,y+py,x+px+4,y+py+2),fill=mix(lo,seam,.5))
def wall_bag():
    s=Scene();canvas(s,0,0,W,H,('a8743c','cf9c5a','efcf94','6d4420'),9)
    d=s.d      # 천막 사이로 보이는 저녁 호수
    b=art('town/backdrop.png').crop((352,86,452,216)).resize((100,130),0);m=Image.new('L',(100,130),0);ImageDraw.Draw(m).polygon([(50,0),(8,129),(92,129)],fill=255);a=np.array(b).astype(float);a[...,:3]=a[...,:3]*np.array((1.02,.80,.72))+np.array((26,8,14));b=Image.fromarray(a.clip(0,255).astype('uint8'));b.putalpha(m);s.im.alpha_composite(b,(150,22))
    d=s.d
    for i in range(130):
        k=i/129;xl=int(200-42*k);xr=int(200+42*k)
        for e,c in((-3,'6d4420'),(-2,'efcf94'),(-1,'cf9c5a'),(0,'6d4420')):d.point((xl+e,22+i),fill=rgb(c));d.point((xr-e,22+i),fill=rgb(c))
    d.polygon([(158,150),(130,150),(172,74),(176,80)],fill=rgb('b98a4c'));d.line((172,74,130,150),fill=rgb('6d4420'));d.line((174,78,146,150),fill=rgb('efcf94'))
    d.polygon([(242,150),(270,150),(228,74),(224,80)],fill=rgb('a87a40'));d.line((228,74,270,150),fill=rgb('6d4420'));d.line((226,78,254,150),fill=rgb('dcb878'))
    for x in(58,334):beam(s,x,0,8,H,pal=('5a3216','8a5426','c08448','2a1408'))
    d=s.d      # 줄에 건 채비
    for x in range(66,334):
        y=30+int(9*(1-((x-200)/134)**2));d.point((x,y),fill=rgb('3a2412'));d.point((x,y+1),fill=rgb('d8c090'))
    for n,x in(('net',246),('stringer',272),('bucket',296)):
        im=icon(n,32);y=32+int(9*(1-((x+16-200)/134)**2));d.line((x+16,y,x+16,y+5),fill=rgb('d8c090'));s.paste(im,x,y+3)
    s.paste(icon('reel'),306,126);s.prop('box',276,H);s.prop('crate',310,H);s.prop('barrel',16,H);s.prop('crate',352,H)
    light(s,[(110,70,120,.44),(290,60,110,.40),(200,60,80,.20)],.66,(1.0,.88,.64));return s
def wall_dex():
    s=Scene();plaster(s,0,0,W,H,('1f4a3a','2b6049','3d7a5e'),131);d=s.d
    for x in range(6,W,22):      # 벽지 무늬
        for y in range(10+(x//22%2)*11,118,22):
            c=rgb('5a9a78');d.line((x-3,y,x+1,y),fill=c);d.line((x-2,y-1,x,y-1),fill=c);d.line((x-2,y+1,x,y+1),fill=c);d.point((x+2,y-1),fill=c);d.point((x+2,y+1),fill=c)
    planks(s,0,124,W,26,('2c170d','4a2917','6e4125','160a05'),17,seed=132);beam(s,0,119,W,6);beam(s,0,0,W,8)
    x0,y0,w,h=80,32,240,94;d=s.d      # 낚시터를 비추는 액자(안쪽 224×80은 게임이 그린다)
    d.rectangle((x0-2,y0-2,x0+w+1,y0+h+1),fill=rgb('160a05'))
    for i,c in enumerate(('6a4315','d9a441','fbe08a','d9a441','a87428','6a4315','2a160a')):d.rectangle((x0-1+i,y0-1+i,x0+w-i,y0+h-i),outline=rgb(c))
    for cx,cy in((x0+1,y0+1),(x0+w-8,y0+1),(x0+1,y0+h-8),(x0+w-8,y0+h-8)):d.rectangle((cx-3,cy-3,cx+8,cy+8),fill=rgb('6a4315'));d.rectangle((cx-2,cy-2,cx+7,cy+7),fill=rgb('d9a441'));d.line((cx-2,cy-2,cx+7,cy-2),fill=rgb('fff0b0'));d.rectangle((cx+1,cy+1,cx+4,cy+4),fill=rgb('2f8a6a'));d.point((cx+1,cy+1),fill=rgb('c8ffe0'))
    s.d.rectangle((88,40,311,119),fill=(0,0,0));light(s,[(200,20,190,.40)],.66,(1.0,.92,.70));a=np.array(s.im);a[40:120,88:312]=0;s.im=Image.fromarray(a);return s
def wall_set():
    s=Scene();planks(s,0,0,W,H,('274458','3b6178','6a93a4','14242f'),17,vertical=False,seed=141,knots=.1);brass=('7a5418','c4933a','f6d982','3a2408');beam(s,0,0,W,9,pal=brass);beam(s,0,114,W,6,pal=brass);planks(s,0,120,W,30,('2c170d','5a331b','8a5730','160a05'),15,seed=142);a=np.array(s.im)
    yy,xx=np.mgrid[0:H,0:W]
    for cx in(104,296,18,382):      # 둥근 창 넷. 속은 뚫어 두고 게임이 바다를 흘려 그린다
        q=np.hypot(xx-cx,yy-66);bay=(BAY[yy%4,xx%4]-.5)*.5
        for lo,hi,c in((30,33,'14242f'),(24,30,'c4933a')):a[(q>lo)&(q<=hi)]=rgb(c)+(255,)
        k=(xx-cx)+(yy-66);a[(q>24.6)&(q<=29.4)&(k+bay*20<-12)]=rgb('f6d982')+(255,);a[(q>24.6)&(q<=29.4)&(k+bay*20>14)]=rgb('7a5418')+(255,);a[(q>22.6)&(q<=24)]=rgb('14242f')+(255,)
        for t in range(8):
            bx=int(round(cx+27*np.cos(t*np.pi/4+.39)));by=int(round(66+27*np.sin(t*np.pi/4+.39)))
            if bx<2:continue
            a[by-1:by+2,max(0,bx-1):bx+2]=rgb('3a2408')+(255,);a[by-1:by+1,max(0,bx-1):bx+1]=rgb('fff0b0')+(255,)
        a[q<=22.6]=0
    s.im=Image.fromarray(a);s.d=ImageDraw.Draw(s.im);d=s.d
    for x0 in(138,234):      # 계기 두 개(바늘은 게임이 돌린다)
        d.ellipse((x0-1,83,x0+28,112),fill=rgb('14242f'));d.ellipse((x0,84,x0+27,111),fill=rgb('7a5418'));d.ellipse((x0,84,x0+26,110),fill=rgb('c4933a'));d.arc((x0+1,85,x0+25,109),150,320,fill=rgb('fbe6a0'));d.ellipse((x0+3,87,x0+24,108),fill=rgb('3a2408'));d.ellipse((x0+4,88,x0+23,107),fill=rgb('f4ead0'))
        for q,c in((0,'3f8a5a'),(1,'3f8a5a'),(2,'8aa84a'),(3,'e3b64e'),(4,'e08a3a'),(5,'c8382f')):d.arc((x0+5,89,x0+22,106),160+q*37,160+q*37+36,fill=rgb(c),width=2)
        for q in range(7):an=np.pi*(1.11-q*1.22/6);d.point((int(round(x0+13.5+5.6*np.cos(an))),int(round(97.5-5.6*np.sin(an)))),fill=rgb('4a2c18'))
    d.ellipse((165,23,235,93),fill=rgb('14242f'));d.ellipse((166,24,234,92),fill=rgb('1d3646'))      # 톱니가 도는 자리
    for q in range(3):d.arc((168+q*2,26+q*2,232-q*2,90-q*2),200,300,fill=rgb(('3b6178','2b4c60','22404f')[q]))
    beam(s,136,114,128,5,pal=brass);d=s.d
    for x in():d.rectangle((x,8,x+4,20),fill=rgb('7a5418'));d.line((x+1,8,x+1,20),fill=rgb('f6d982'))
    hole=np.array(s.im)[...,3]==0;light(s,[(200,60,130,.44),(104,66,70,.26),(296,66,70,.26)],.66,(1.0,.92,.74));a=np.array(s.im);a[hole]=0;s.im=Image.fromarray(a);return s
WALL={'mail':wall_mail,'guide':wall_guide,'quest':wall_quest,'bag':wall_bag,'dex':wall_dex,'set':wall_set}
M.FLOOR.update({'mail':('1d2f42','2f4b64','4f7088','0e1823'),'guide':('2c170d','54301b','7d4b2a','160a05'),'quest':'grass','bag':('6d4420','9a6a34','c79452','3a2210'),'dex':('24160d','4a2c18','6f4526','120905'),'set':('2c170d','5a331b','8a5730','160a05')})
def floor(k):
    if k!='quest':return M.floor(k)
    s=Scene(W,190);r=random.Random(151);g=('3f7a34','569344','7cb45a','2b5626')      # 게시판 앞 풀밭과 흙길
    a=np.zeros((190,W,3));yy,xx=np.mgrid[0:190,0:W];n=(np.sin(xx*.21+yy*.35)+np.sin(xx*.07-yy*.19)+(BAY[yy%4,xx%4]-.5)*2.4)
    a[...]=rgb(g[1]);a[n>1.15]=rgb(g[2]);a[n<-1.2]=rgb(g[0]);path=np.abs((yy-26)-6*np.sin(xx*.022))<13+2*np.sin(xx*.11);a[path]=rgb('c79a5c');a[path&(n>1.0)]=rgb('dbb47a');a[path&(n<-1.1)]=rgb('a87a42')
    s.im=Image.fromarray(a.astype('uint8')).convert('RGBA');s.d=ImageDraw.Draw(s.im)
    for _ in range(110):
        x=r.randint(0,W-4);y=r.randint(44,186);c=rgb(r.choice([g[0],g[2],g[3]]));s.d.line((x,y,x,y-r.randint(2,4)),fill=c);s.d.point((x+1,y-1),fill=c)
        if r.random()<.18:s.d.rectangle((x,y-5,x+1,y-4),fill=rgb(r.choice(['fff3c4','f2a0a0','ffd24a'])))
    q=np.array(s.im).astype(float);d=np.clip(1-yy/20.0,0,1)*.5+np.clip((yy-70)/120.0,0,1)*.38;z=((1-d)*7+(BAY[yy%4,xx%4]-.5)*.9).round()/7;q[...,:3]*=np.clip(z,.3,1)[...,None]*.92;s.im=Image.fromarray(q.clip(0,255).astype('uint8'));return s
def cloth(k):
    """윗장식 한 무늬(높이 24). 폭은 16의 배수: 게임이 16칸씩 물결치게 잇는다"""
    d0=lambda n:(lambda im:(im,ImageDraw.Draw(im)))(Image.new('RGBA',(n,24),(0,0,0,0)))
    if k=='mail':      # 항공우편 줄무늬 천막
        M.CLOTH['mail']=('c8382f','f4ecd8','5e1512');a=M.cloth('mail');M.CLOTH['mail2']=('2c5a86','f4ecd8','122c46');b=M.cloth('mail2');im=Image.new('RGBA',(64,24));im.paste(a,(0,0));im.paste(b,(32,0));return im
    if k=='guide':      # 벨벳 커튼과 금술
        im,d=d0(32);c=rgb('8c2a34');lo=rgb('4f121c');hi=rgb('c4525a');g=rgb('e3b64e')
        for x in range(32):
            e=11+int(round(5*np.sin(np.pi*(x+.5)/32)));q=[lo,c,c,hi,c,c,lo,c][x%8];d.line((x,0,x,e),fill=q);d.point((x,e),fill=rgb('2a0a10'));d.line((x,e+1,x,e+2),fill=g if x%2 else rgb('9c6a24'));d.point((x,e+3),fill=rgb('2a160a'))
        d.rectangle((0,0,31,2),fill=lo);d.line((0,3,31,3),fill=g);d.rectangle((30,12,31,20),fill=g);d.rectangle((0,12,0,20),fill=g);return im
    if k=='quest':      # 삼각 깃발 줄
        im,d=d0(64)
        for i,c in enumerate(('d9482f','f2c14a','3f8a5a','3a78a8')):
            x=i*16;c=rgb(c);lo=mix(c,(0,0,0),.35)
            for y in range(15):w=int(6.6*(1-y/15));d.line((x+8-w-1,3+y,x+8+w,3+y),fill=rgb('2a160a'));w>0 and d.line((x+8-w,3+y,x+8+w-1,3+y),fill=c);w>1 and d.line((x+8+w-2,3+y,x+8+w-1,3+y),fill=lo);w>2 and d.point((x+8-w,3+y),fill=mix(c,(255,255,255),.45))
            d.point((x+7,18),fill=rgb('2a160a'))
        d.rectangle((0,1,63,3),fill=rgb('2a160a'));d.line((0,2,63,2),fill=rgb('ecd9ab'));return im
    if k=='bag':      # 가죽 덮개와 바늘땀
        im,d=d0(64);c=rgb('a3552a');lo=rgb('6e3215');hi=rgb('d0804a');o=rgb('2e1408')
        for x in range(64):
            e=15+int(round(3.4*np.sin(np.pi*((x%32)+.5)/32)));d.line((x,0,x,e),fill=c);d.line((x,e-3,x,e),fill=lo);d.point((x,e+1),fill=o)
            if x%4<2:d.point((x,e-5),fill=rgb('f3d9a0'))
        d.rectangle((0,0,63,2),fill=lo);d.line((0,3,63,3),fill=hi)
        for x in(0,32):d.line((x,3,x,15),fill=lo)
        d.rectangle((11,0,20,22),fill=o);d.rectangle((12,0,19,21),fill=rgb('7e3c1a'));d.line((13,0,13,21),fill=hi);d.rectangle((9,9,22,17),fill=o);d.rectangle((10,10,21,16),fill=rgb('e3b64e'));d.line((10,10,21,10),fill=rgb('fff0b0'));d.rectangle((13,12,18,14),fill=rgb('5a2a10'));return im
    if k=='dex':      # 초록 벨벳과 금술
        im,d=d0(32);c=rgb('1f6a4a');lo=rgb('0f3a28');hi=rgb('4a9c72');g=rgb('e3b64e')
        for x in range(32):
            e=11+int(round(5*np.sin(np.pi*(x+.5)/32)));q=[lo,c,c,hi,c,c,lo,c][x%8];d.line((x,0,x,e),fill=q);d.point((x,e),fill=rgb('08200f'));d.line((x,e+1,x,e+2),fill=g if x%2 else rgb('9c6a24'));d.point((x,e+3),fill=rgb('2a160a'))
        d.rectangle((0,0,31,2),fill=lo);d.line((0,3,31,3),fill=g);d.rectangle((30,12,31,20),fill=g);d.rectangle((0,12,0,20),fill=g);return im
    im,d=d0(96);o=rgb('14242f')      # 배 신호 깃발
    F=[('b8352c','f4ead0'),('2c5a86','f4ead0'),('e3b64e','2c5a86'),('f4ead0','b8352c'),('1f3a4c','e3b64e'),('3f8a5a','f4ead0')]
    for i,(a,b) in enumerate(F):
        x=i*16;d.rectangle((x+1,4,x+14,17),fill=o);d.rectangle((x+2,5,x+13,16),fill=rgb(a));b=rgb(b)
        if i%3==0:d.rectangle((x+6,5,x+9,16),fill=b);d.rectangle((x+2,9,x+13,12),fill=b)
        elif i%3==1:d.rectangle((x+5,8,x+10,13),fill=b)
        else:d.rectangle((x+8,5,x+13,10),fill=b);d.rectangle((x+2,11,x+7,16),fill=b)
        d.line((x+2,5,x+13,5),fill=mix(rgb(a),(255,255,255),.4));d.line((x+13,6,x+13,16),fill=mix(rgb(a),(0,0,0),.3))
    d.rectangle((0,1,95,3),fill=o);d.line((0,2,95,2),fill=rgb('ecd9ab'));return im

# ── 소품과 움직이는 것
def gull():
    """항구 말뚝의 갈매기(있던 그림): 앉기 네 장과 날아오르기. 말뚝째 쓴다"""
    im=Image.open(io.BytesIO(base64.b64decode((P/'art/rift/pet_gullperch.json').read_text()))).convert('RGBA');return im
def gull_fly():
    """나는 갈매기 여덟 장(30×20): 노을빛 원화를 말뚝 갈매기와 같은 흰빛으로 바꾼다"""
    a=np.array(Image.open(io.BytesIO(base64.b64decode((P/'art/rift/bird_gull_sheet.json').read_text()))).convert('RGBA'));l=a[...,:3].astype(float)@np.array([.3,.59,.11]);k=a[...,3]>110;o=np.zeros_like(a)
    for lo,c in((0,'2c2228'),(70,'7f787c'),(112,'b7b1b0'),(150,'dcd6d0'),(186,'f3efe8'),(214,'ffffff')):o[k&(l>=lo)]=rgb(c)+(255,)
    beak=k&(a[...,0]>200)&(a[...,2]<70);o[beak]=rgb('f2a33a')+(255,);return Image.fromarray(o)
def gear():
    """설정 톱니: 큰 원화를 한 이빨만큼 여덟 장으로 돌려 둔다"""
    im=art('ui_forest/menu_icon5.png');im=im.crop(im.getbbox());n=max(im.size)+8;q=Image.new('RGBA',(n,n));q.paste(im,((n-im.width)//2,(n-im.height)//2));o=Image.new('RGBA',(8*72,72))
    for i in range(8):o.paste(hard(q.rotate(-45/8*i,Image.BICUBIC).resize((72,72),Image.LANCZOS),120),(i*72,0))
    return o
ICONS={'mail':'guide64/mail.png','guide':'guide64/book.png','quest':'guide64/quest.png','bag':'ui_forest/menu_icon1.png','dex':'ui_forest/menu_icon2.png','set':'ui_forest/menu_icon5.png'}
def badge(k):
    im=art(ICONS[k]);im=im.crop(im.getbbox());z=min(124/im.width,124/im.height);im=im.resize((round(im.width*z),round(im.height*z)),Image.LANCZOS);o=Image.new('RGBA',(128,128));o.paste(im,((128-im.width)//2,(128-im.height)//2));return o
FONT=lambda n:__import__('PIL.ImageFont',fromlist=['x']).truetype(str(P/'font/neodgm.ttf'),n)
def inked(im,ink,seed,wear=.13):
    """잉크가 고르지 않게 묻은 도장"""
    a=np.array(im);r=np.random.RandomState(seed);h,w=a.shape[:2];n=np.array(Image.fromarray((r.rand(h//6+2,w//6+2)*255).astype('uint8')).resize((w,h),Image.BICUBIC))/255.0;k=a[...,3]>120;o=np.zeros_like(a);o[k]=rgb(ink)+(255,)
    g=np.array(Image.fromarray((r.rand(h//4+1,w//4+1)*255).astype('uint8')).resize((w,h),Image.NEAREST))/255.0;o[k&(g<wear)&(n<.62),3]=0;o[k&(n>.70),:3]=np.minimum(255,np.array(rgb(ink))*1.18+8).astype('uint8');return Image.fromarray(o)
def stamp(txt,ink,seed,round_=False):
    """실제 크기의 4배. 글자 한 칸 16"""
    f=FONT(64);w=64*len(txt)+44;h=w if round_ else 104;im=Image.new('RGBA',(w,h));d=ImageDraw.Draw(im);k=(255,255,255,255)
    if round_:
        d.ellipse((2,2,w-3,h-3),outline=k,width=8);d.ellipse((16,16,w-17,h-17),outline=k,width=4)
    else:
        d.rounded_rectangle((2,2,w-3,h-3),16,outline=k,width=8);d.rounded_rectangle((14,14,w-15,h-15),8,outline=k,width=4)
    d.fontmode='1';b=d.textbbox((0,0),txt,font=f);d.text(((w-(b[2]-b[0]))//2-b[0],(h-(b[3]-b[1]))//2-b[1]),txt,font=f,fill=k);return inked(im,ink,seed)
def new_tag():
    G={'N':['x...x','xx..x','x.x.x','x..xx','x...x'],'E':['xxxx','x...','xxx.','x...','xxxx'],'W':['x...x','x...x','x.x.x','xx.xx','x...x']};im=Image.new('RGBA',(23,11));d=ImageDraw.Draw(im)
    d.polygon([(0,0),(22,0),(19,5),(22,10),(0,10)],fill=rgb('5e1512'));d.polygon([(1,1),(20,1),(18,5),(20,9),(1,9)],fill=rgb('d8402f'));d.line((1,1,20,1),fill=rgb('ff9a80'));x=3
    for c in 'NEW':
        for j,l in enumerate(G[c]):
            for i,q in enumerate(l):
                if q=='x':d.point((x+i,3+j),fill=(255,255,255))
        x+=len(G[c][0])+1
    return im.resize((92,44),0)
def letter():
    """편지 봉투 네 장(120×104): 닫힘, 덮개가 반쯤 들림, 열린 뒤판, 앞주머니"""
    W0,H0,y0=120,104,34;o=Image.new('RGBA',(W0*4,H0));P0,P1,P2,LN,OL=[rgb(c) for c in('f6e8c6','e6d0a0','cdb27c','9a7446','3a2212')];R,N=rgb('c8382f'),rgb('2c5a86')
    def body(d,x):
        d.rectangle((x+1,y0,x+118,H0-1),fill=OL)
        for q in range(116):
            for e in(0,1,2):
                c=[R,P0,N,P0][((q+e)//6)%4];d.point((x+2+q,y0+1+e),fill=c);d.point((x+2+q,H0-3-e+0),fill=c)
        for q in range(H0-y0-3):
            for e in(0,1,2):
                c=[R,P0,N,P0][((q+e)//6)%4];d.point((x+2+e,y0+1+q),fill=c);d.point((x+117-e,y0+1+q),fill=c)
        d.rectangle((x+5,y0+4,x+114,H0-6),fill=P0)
    def pocket(d,x):
        d.polygon([(x+5,y0+4),(x+5,H0-6),(x+52,y0+38)],fill=P1);d.polygon([(x+114,y0+4),(x+114,H0-6),(x+67,y0+38)],fill=P1);d.polygon([(x+5,H0-6),(x+60,y0+30),(x+114,H0-6)],fill=P0);d.line((x+5,H0-6,x+59,y0+30),fill=LN);d.line((x+60,y0+30,x+114,H0-6),fill=LN);d.line((x+6,H0-7,x+59,y0+31),fill=(255,248,228));d.line((x+5,y0+4,x+50,y0+36),fill=P2);d.line((x+114,y0+4,x+69,y0+36),fill=P2)
    d=ImageDraw.Draw(o);body(d,0);pocket(d,0)
    d.polygon([(4,y0+3),(115,y0+3),(62,y0+41),(57,y0+41)],fill=OL);d.polygon([(6,y0+4),(113,y0+4),(61,y0+39),(58,y0+39)],fill=rgb('fbf0d4'));d.line((7,y0+5,58,y0+38),fill=P1);d.line((112,y0+5,61,y0+38),fill=P2);d.line((6,y0+4,113,y0+4),fill=(255,255,255))      # 닫힌 덮개
    d.ellipse((50,y0+27,69,y0+46),fill=rgb('5e1512'));d.ellipse((51,y0+27,68,y0+44),fill=R);d.ellipse((54,y0+30,65,y0+41),fill=rgb('a8281f'));d.arc((52,y0+28,67,y0+43),190,290,fill=rgb('ff9a80'))
    for a in((57,34,62,38),(63,35,64,37),(55,35,56,37)):d.rectangle((a[0],y0+a[1]-1,a[2],y0+a[3]-1),fill=rgb('ffd9a0'))
    x=W0;body(d,x);d.rectangle((x+5,y0+4,x+114,y0+36),fill=rgb('6e5230'));pocket(d,x);d.polygon([(x+4,y0+3),(x+115,y0+3),(x+61,y0-9),(x+58,y0-9)],fill=OL);d.polygon([(x+7,y0+2),(x+112,y0+2),(x+61,y0-8),(x+58,y0-8)],fill=P1)      # 반쯤
    x=W0*2;d.rectangle((x+1,y0,x+118,H0-1),fill=OL);d.rectangle((x+3,y0+1,x+116,H0-3),fill=rgb('6e5230'));d.polygon([(x+3,y0+3),(x+116,y0+3),(x+62,0),(x+57,0)],fill=OL);d.polygon([(x+6,y0+3),(x+113,y0+3),(x+61,2),(x+58,2)],fill=P1);d.polygon([(x+16,y0+3),(x+103,y0+3),(x+61,6),(x+58,6)],fill=P2)      # 열린 뒤판
    for q in range(8,100,10):d.line((x+10+q,y0+3,x+10+q-3,y0+1),fill=R if q%20==8 else N)
    x=W0*3;q=Image.new('RGBA',(W0,H0));e=ImageDraw.Draw(q);body(e,0);pocket(e,0);m=Image.new('L',(W0,H0),0);ImageDraw.Draw(m).polygon([(0,y0+1),(5,y0+4),(52,y0+37),(60,y0+30),(67,y0+37),(114,y0+4),(119,y0+1),(119,H0),(0,H0)],fill=255);a=np.array(q);a[...,3]=np.minimum(a[...,3],np.array(m));o.paste(Image.fromarray(a),(x,0));return o
def open_mail():
    """읽은 편지: 열린 봉투와 살짝 나온 종이(32×32의 4배 크기로 줄임)"""
    s=letter();w=Image.new('RGBA',(120,120));w.alpha_composite(s.crop((240,0,360,104)),(0,16));d=ImageDraw.Draw(w);d.rectangle((16,18,103,80),fill=rgb('4a2c18'));d.rectangle((18,20,101,80),fill=rgb('fffaf0'))
    for y in range(27,60,7):d.rectangle((26,y,26+[66,58,64,40,60][(y-27)//7],y+2),fill=rgb('b79a72'))
    w.alpha_composite(s.crop((360,0,480,104)),(0,16));return w.resize((96,96),Image.LANCZOS)
def chest():
    """퀘스트 보물상자 세 장(62×56): 닫힘, 진주가 가득한 열림, 비운 열림. 진주밭의 상자를 고쳐 쓴다"""
    s=art('pet_hut/mine/chest.png');f=[s.crop((i*62,0,i*62+62,56)) for i in range(6)];o=Image.new('RGBA',(186,56));e=f[0];dome=np.array(e.crop((0,0,62,30)));h,sat,v=[None]*3;a=dome.astype(int);inner=(a[...,3]>200)&((a[...,0]-a[...,1]>28)&(a[...,2]>a[...,1]-6)|(a[...,:3].max(-1)<62))
    ys,xs=np.nonzero(inner);keep=np.zeros_like(inner)
    for y in range(30):      # 안감만 나무로 바꾼다(테두리의 어두운 줄은 그대로)
        q=xs[ys==y]
        if len(q)>12:
            l,r=q.min(),q.max()
            if y>3:keep[y,max(l,11):min(r,50)+1]=True
    wood=[rgb(c) for c in('5a3216','7d4a26','9a6234','b87c48')];r=random.Random(5)
    for y in range(30):
        for x in range(62):
            if keep[y,x]:dome[y,x,:3]=wood[0] if (y+1)%7==0 else mix(wood[1],wood[3],max(0,1-abs(y-9)/14)*.7+(.12 if r.random()<.2 else 0))
    g=[rgb(c) for c in('8a5a14','d9a02c','fbe08a')]
    for x0 in(27,33):pass
    for y in range(3,30):
        for x,c in((27,0),(28,2),(29,1),(30,1),(31,1),(32,1),(33,1),(34,0)):dome[y,x,:3]=g[c];dome[y,x,3]=255
    lid=Image.fromarray(dome).resize((62,20),Image.NEAREST);o.alpha_composite(lid,(0,10));o.alpha_composite(e.crop((0,30,62,56)),(0,30));o.paste(f[5],(62,0));o.paste(f[0],(124,0));return o
PIC={'#':'1c2c44','w':'fff4d8','W':'ffffff','y':'f2c14e','Y':'b07a20','r':'e2604f','R':'9a2f24','t':'46c8b4','T':'177a78','b':'7fb8e6','B':'3a6ea6','g':'b9c6cf','G':'6f7f8c','n':'c08a50','N':'7a4a26','k':'0c1422','o':'f29a4a','p':'b98af0','P':'7a4ab8'}
PICTO={
'sfx':['..................','........y.........','.......yy......w..','......yyy.......w.','.....yyyy...w...w.','.YyyYyyyy....w...w','.YyyYyyyy....w...w','.YyyYyyyy.w...w..w','.YyyYyyyy.w...w..w','.YyyYyyyy.w...w..w','.YyyYyyyy.w...w..w','.YyyYyyyy....w...w','.YyyYyyyy....w...w','.....Yyyy...w...w.','......Yyy.......w.','.......Yy......w..','........Y.........','..................'],
'music':['..................','......bbbbbbbbbb..','......bbbbbbbbbb..','......bbbbbbbbbb..','......bb......bb..','......bb......bb..','......bb......bb..','......bb......bb..','......bb......bb..','......bb......bb..','......bb......bb..','...bbbbb...bbbbb..','..bWbbbb..bWbbbb..','..bbbbbb..bbbbbb..','..Bbbbbb..Bbbbbb..','...BBBB....BBBB...','..................','..................'],
'buzz':['..................','.....gggggggg.....','.....gkkkkkkg.....','..w..gBbbbbBg..w..','.w...gbbbbbbg...w.','.w.w.gbWbbbbg.w.w.','.w.w.gbbbbbbg.w.w.','..ww.gbbbbbbg.ww..','..ww.gbbbbbbg.ww..','.w.w.gbbbbbbg.w.w.','.w.w.gbbbbbbg.w.w.','.w...gbbbbbbg...w.','..w..gBbbbbBg..w..','.....gkkggkkg.....','.....ggggWggg.....','.....GGGGGGGG.....','..................','..................'],
'moves':['..................','......www.........','....ww...ww.......','...w.......w......','..w.........w.w...','..w..........ww...','.w..........www...','..................','.....oooo.........','o..ooooooo........','oooooWoooooo......','.ooooooooookoo....','.ooooooooooooo....','oooooyyyyooo......','o..Yyyyyy.........','.....YYY..........','..................','..................'],
'film':['..................','.kkkkkkkkkkkkkkkk.','.kwkwkwkwkwkwkwkk.','.kkkkkkkkkkkkkkkk.','.kBBBBBBBBBBBBBBk.','.kBBBBBWWBBBBBBBk.','.kBBBBBWWWWBBBBBk.','.kBBBBBWWWWWWBBBk.','.kBBBBBWWWWWWBBBk.','.kbbbbbWWWWbbbbbk.','.kbbbbbWWbbbbbbbk.','.kbbbbbbbbbbbbbbk.','.kbbbbbbbbbbbbbbk.','.kkkkkkkkkkkkkkkk.','.kwkwkwkwkwkwkwkk.','.kkkkkkkkkkkkkkkk.','..................','..................'],
'text':['..................','..YwwwwwwwwwwwwY..','..NwwwwwwwwwwwwN..','...wwwwwwwwwwww...','...wNNNNNNwwwww...','...wwwwwwwwwwww...','...wNNNNNNNNNww...','...wwwwwwwwwwww...','...wNNNNNNNwwww...','...wwwwwwwwwwww...','...wNNNNNwwrrww...','...wwwwwwwrrrrw...','...wwwwwwwrrrrw...','..YwwwwwwwwrrwwY..','..NnnnnnnnnnnnnN..','..................','..................','..................'],
'lab':['..................','......gggggg......','.......gWWg.......','.......gWgg.......','.......gWgg.......','.......gWgg.......','......gWgggg......','.....gWg...gg.....','.....gWttttgg.....','....gWtttttttg....','...gWttWtttttgg...','...gWtttttWttgg...','..gWtttttttttttg..','..gttttWttttttTg..','..gttttttttttTTg..','..GTTTTTTTTTTTTG..','...GGGGGGGGGGGG...','..................'],
'wipe':['..................','........rr........','.......rrrr.......','.......rrrr.......','......rrwwrr......','......rwwwwr......','.....rrwRRwrr.....','.....rwwRRwwr.....','....rrwwRRwwrr....','....rwwwRRwwwr....','...rrwwwRRwwwrr...','...rwwwwRRwwwwr...','..rrwwwwwwwwwwrr..','..rwwwwwRRwwwwwr..','.rrwwwwwRRwwwwwrr.','.rrrrrrrrrrrrrrrr.','.RRRRRRRRRRRRRRRR.','..................'],
'pond':['..................','.........r........','.........r........','........rrr.......','.......rrrrr......','.......rrWrr......','.......wwwww......','.......wwwww......','........www.......','.b.......k........','bbb...bbbkbbb...bb','b.bbbbb..k..bbbbbb','.................b','bbb...bbbbbbb...bb','.bbbbbb..k..bbbbb.','.........kk.......','..................','..................'],
}
def pictos():
    """설정 칸의 작은 그림 아홉(18칸, 두 배 크기)"""
    o=Image.new('RGBA',(18*len(PICTO),18))
    for n,(k,rows) in enumerate(PICTO.items()):
        assert len(rows)==18 and all(len(r)==18 for r in rows),(k,[len(r) for r in rows],len(rows))
        for y,r in enumerate(rows):
            for x,c in enumerate(r):
                if c!='.':o.putpixel((n*18+x,y),rgb(PIC[c])+(255,))
    return o.resize((o.width*2,36),0)
def main():
    only=sys.argv[2:]
    for k in WALL:
        if only and k not in only:continue
        w=WALL[k]().im;(w if k in('dex','set') else w.convert('RGB')).save(OUT/('wall_%s.png'%k));floor(k).im.convert('RGB').save(OUT/('floor_%s.png'%k));cloth(k).save(OUT/('cloth_%s.png'%k));badge(k).save(OUT/('badge_%s.png'%k))
    stamp('받음','c8382f',7).save(OUT/'stamp_got.png');stamp('완료','c8382f',8).save(OUT/'stamp_done.png');stamp('완성','b8782a',9,True).save(OUT/'stamp_full.png');new_tag().save(OUT/'stamp_new.png');letter().save(OUT/'letter.png');open_mail().save(OUT/'mail_open.png')
    chest().save(OUT/'chest_box.png');gull().save(OUT/'gull.png');gull_fly().save(OUT/'gull_fly.png');gear().save(OUT/'gear.png');pictos().save(OUT/'set_icons.png');hard(big('ui_forest/menu_icon1.png',66)).save(OUT/'pack.png');print('ok')
if __name__=='__main__':main()
