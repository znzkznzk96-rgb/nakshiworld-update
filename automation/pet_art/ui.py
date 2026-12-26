"""2.40 펫 오두막 네 칸(내 펫·보관함·뽑기·도면)의 틀과 카드와 단추. 도트 한 칸 = 화면 1칸(폰 4픽셀).
사용: python3 automation/pet_art/ui.py [이름…]   → game/art/pet_hut/ui/*.png
"""
import sys,pathlib,math
HERE=pathlib.Path(__file__).resolve();sys.path.insert(0,str(HERE.parent))
import mine as M              # 도트 크기 4로 붓을 켠다
from mine import *
import slot as T
from slot import gold,rrect,bevel,lacquer,jewel,hue,WARM
from PIL import Image,ImageDraw
OUT=HERE.parents[2]/'game/art/pet_hut/ui';OUT.mkdir(parents=True,exist_ok=True)
PET=HERE.parents[2]/'game/art/pet_hut/pets'
u8=lambda c:np.array([int(round(255*v)) for v in np.clip(C(c),0,1)],np.uint8)
def dist(w,h,q,x0=0,y0=0,x1=None,y1=None):
    """둥근 네모 가장자리까지의 거리(안쪽이 +)"""
    x1=w if x1 is None else x1;y1=h if y1 is None else y1;y,x=np.mgrid[0:h,0:w]+.5;cx,cy=(x0+x1)/2,(y0+y1)/2;dx,dy=np.abs(x-cx)-(x1-x0)/2+q,np.abs(y-cy)-(y1-y0)/2+q;return -(np.hypot(np.maximum(dx,0),np.maximum(dy,0))+np.minimum(np.maximum(dx,dy),0)-q),x-cx,y-cy
def nine(name,w,h,q,rim,fill,edge='1c0e14',lip=0,rw=2,gloss=None,inner=None,alpha=1.):
    """늘려 쓰는 틀: 바깥 선, 쇠테(위 밝고 아래 어둡게), 속. lip=아래쪽 두께"""
    o=np.zeros((h,w,4),np.uint8);d,x,y=dist(w,h,q,0,0,w,h);m=d>0;o[m]=(*u8(edge),255);dd,x2,y2=dist(w,h,q-1 if q>1 else q,0,0,w,h-lip);r=(dd>1)&(dd<=1+rw)
    if lip:o[(d>1)&~(dd>1)]=(*u8(hue(rim[2],.62)),255)
    k=np.clip(.5+y2/(h-lip)*1.5+x2/w*.5,0,1);A=np.where((k<.5)[...,None],C(rim[0])*(1-2*k[...,None])+C(rim[1])*2*k[...,None],C(rim[1])*(2-2*k[...,None])+C(rim[2])*(2*k[...,None]-1));o[r,:3]=(np.clip(A[r],0,1)*255).astype(np.uint8);o[r,3]=255
    s=(dd>1+rw)&(dd<=2+rw);o[s]=(*u8(inner or hue(fill[1],.45)),255);f=dd>2+rw;t=(y2+(h-lip)/2-3-rw)/max(1,h-lip-6-2*rw);b=np.tile(B4,(h//4+1,w//4+1))[:h,:w];t=np.clip(np.round(np.clip(t,0,1)*5+b*0)/5,0,1);F=mixc(fill[0],fill[1],t);o[f,:3]=(F[f]*255).astype(np.uint8);o[f,3]=int(255*alpha)
    if gloss:g=(dd>2+rw)&(dd<=3+rw)&(y2<0)&(np.abs(x2)<w/2-q);o[g]=(*u8(gloss),255)
    png(o,str(OUT/(name+'.png')))
GOLD=('ffe9a0','e8a63c','8a4a16');IRON=('d8dee8','8a94a6','444c5c');WOOD=('d09a5c','94582c','4c2812')
def frames():
    nine('btn_gold',36,30,6,('fff2b8','f0b440','9a5416'),('ffb83c','e07a1c'),lip=3,gloss='ffe08c')
    nine('btn_teal',36,30,6,GOLD,('2fb8b0','147078'),lip=3,gloss='8cf0e4')
    nine('btn_red',36,30,6,GOLD,('e8506a','9c1c40'),lip=3,gloss='ffa0b0')
    nine('btn_blue',36,30,6,GOLD,('4a90e4','1c4a9c'),lip=3,gloss='a8d4ff')
    nine('btn_off',36,30,6,('c8b8a4','948270','5a4a3e'),('b0a08c','8c7c6a'),lip=3,gloss='cabca8')
    nine('paper',36,36,5,WOOD,('fff2d4','f0d8aa'),inner='c89a60',rw=2)
    nine('slate',36,36,5,GOLD,('223266','101a40'),rw=2)
    nine('night',36,36,5,IRON,('1c2850','0e1534'),rw=1)
    nine('tube',36,14,6,GOLD,('120c24','2a2048'),rw=2,inner='08040e')
    o=np.zeros((8,8,4),np.uint8)      # 관을 채우는 진줏빛
    for y,c in enumerate(('b4fff4','50dcd0','22b0ac','1a9698','168086','126c74','0e5a64','0a4852')):o[y]=(*u8(c),255)
    png(o,str(OUT/'fill.png'));o[:]=0
    for y,c in enumerate(('fff0b0','ffcc50','f0a02c','dc8420','c46c18','a85814','8c4610','70360c')):o[y]=(*u8(c),255)
    png(o,str(OUT/'fill_gold.png'))
CARD=[dict(rim=('e4e8f0','98a2b2','4a5262'),a='66707e',b='2a303a',glow='c8d4e4',gem='b8c4d4'),
 dict(rim=('c8f8c8','58b878','1e5a38'),a='3c8a5c',b='123c28',glow='b4ffc8',gem='7cf0a0'),
 dict(rim=('d0ecff','4c98e8','1a3c84'),a='3a74c4',b='0e2454',glow='b4dcff',gem='70c0ff'),
 dict(rim=('f0d8ff','a868e4','481c84'),a='7c48c0',b='28104c',glow='e4c4ff',gem='cc8cff'),
 dict(rim=('fff8c8','f4b83c','94500e'),a='d09028',b='5c3008',glow='fff0a0',gem='ffd84c'),
 dict(rim=('ffe0c8','f05c48','7c1020'),a='cc3c3c',b='4c0a18',glow='ffc0a0',gem='ff8070'),
 dict(rim=('fff0ff','ff9ae4','6a2a9c'),a='7a3cb0',b='14062c',glow='ffd0f8',gem='ffe07a'),
 dict(rim=('8c8078','605650','342c2a'),a='4a433e',b='221d1b',glow='5c544e',gem='6c625a')]
def card(w,h,k,name_h=15,big=False):
    """펫 카드: 등급 빛깔 쇠테, 뒤에서 비치는 빛, 받침, 이름표. k=7은 아직 못 만난 펫"""
    p=CARD[k];o=np.zeros((h,w,4),np.uint8);d,x,y=dist(w,h,5);m=d>0;o[m]=(*u8('140a10'),255);b=np.tile(B4,(h//4+1,w//4+1))[:h,:w]
    r=(d>1)&(d<=3.2);t=np.clip(.5+y/h*1.3+x/w*.5,0,1);A=np.where((t<.5)[...,None],C(p['rim'][0])*(1-2*t[...,None])+C(p['rim'][1])*2*t[...,None],C(p['rim'][1])*(2-2*t[...,None])+C(p['rim'][2])*(2*t[...,None]-1))
    if k==6:hu=(x/w+y/h+1)%1;A=A*.45+np.stack([np.interp(hu,[0,.25,.5,.75,1],[C(q)[j] for q in ('ffe27a','ff8ac8','a88aff','6ae4ff','ffe27a')]) for j in range(3)],-1)*.62
    o[r,:3]=(np.clip(A[r],0,1)*255).astype(np.uint8);o[(d>3.2)&(d<=4.2)]=(*u8(hue(p['b'],.5)),255)
    f=d>4.2;ph=h-name_h-4;yy=y+h/2;cy=ph*.52;g=np.clip(1-np.hypot(x/(w*.52),(yy-cy)/(ph*.60)),0,1);an=np.arctan2(yy-cy,x);ray=(np.cos(an*(10 if k<5 else 14)+.3)>.25)*(.30 if 3<=k<7 else .0)*np.clip(g*1.6,0,1);v=np.clip(np.round((g*1.05+ray)*6+b*1.)/6,0,1);F=mixc(p['b'],p['a'],np.clip(v*1.4,0,1))*(1-(v>.72)[...,None]*0)+0;F=np.where((v>.70)[...,None],C(p['a'])*(1-.45)+C(p['glow'])*.45,F);o[f,:3]=(np.clip(F[f],0,1)*255).astype(np.uint8);o[f,3]=255
    fy=ph-7;e=(x/(w*.36))**2+((yy-fy)/4.6)**2;q=f&(e<1);o[q,:3]=(mixc(hue(p['a'],1.15),hue(p['b'],1.1),np.clip(e,0,1))[q]*255).clip(0,255).astype(np.uint8);q=f&(e>=1)&(((x/(w*.36))**2+((yy-fy-3)/4.6)**2)<1)&(yy>fy);o[q]=(*u8(hue(p['b'],.55)),255);q=f&(e<1)&(e>.80);o[q]=(*u8(hue(p['rim'][1],.95)),255)
    n=(yy>=h-name_h-3.5)&(d>2.2);o[n]=(*u8('140a10'),255);n=(yy>=h-name_h-2.5)&(yy<h-3.2)&(d>3.0);tt=np.clip((yy-h+name_h+2.5)/name_h,0,1);o[n,:3]=((mixc('fff4d8','ecd2a0',np.round(tt*4)/4) if k<7 else mixc('6a605a','4c443f',tt))[n]*255).astype(np.uint8)
    # 귀퉁이 장식
    def gem(gx,gy,R):
        q=np.abs(x+w/2-gx)+np.abs(yy-gy);z=q<R+1;o[z]=(*u8('140a10'),255);z=q<R;o[z]=(*u8(p['gem']),255);z=(q<R)&((x+w/2-gx)+(yy-gy)<-.8);o[z]=(*u8(np.clip(C(p['gem'])*.5+.55,0,1)),255);z=(q<R)&((x+w/2-gx)+(yy-gy)>1.2);o[z]=(*u8(hue(p['gem'],.62)),255)
    if k<7:
        if k>=2:gem(w/2,2.6,3.2)
        if k>=4:
            for gx in (3.2,w-3.2):gem(gx,h-name_h-3,2.6)
        if k>=5:
            for gx in (3.4,w-3.4):gem(gx,3.4,2.8)
    return o
def hero(k,w=238,h=140):
    """펫을 크게 보는 자리: 등급 빛살과 둥근 단"""
    p=CARD[k];y,x=np.mgrid[0:h,0:w]+.5;b=np.tile(B4,(h//4+1,w//4+1))[:h,:w];cx,cy=w/2,h*.50;an=np.arctan2(y-cy,x-cx);r=np.hypot(x-cx,(y-cy)*1.1);g=np.clip(1-r/(w*.50),0,1);ray=(np.cos(an*16+.2)>.1)*(.22 if k<7 else 0)*np.clip(g*2,0,1);v=np.clip(np.round((g*1.0+ray)*8+b)/8,0,1);F=mixc(p['b'],p['a'],np.clip(v*1.35,0,1));F=np.where((v>.78)[...,None],C(p['a'])*.5+C(p['glow'])*.5,F);o=np.zeros((h,w,4),np.uint8);d,_,_=dist(w,h,4)
    fy=h-22
    for q,rr,c in ((9,80,hue(p['b'],.55)),(4,80,hue(p['rim'][1],.85)),(0,80,None),(-3,66,None)):
        e=((x-cx)/rr)**2+((y-fy-q)/(13*rr/80))**2<1
        if c is None:F=np.where(e[...,None],mixc(hue(p['a'],1.2),hue(p['a'],.62),np.clip((y-fy+12)/24,0,1)) if rr==80 else mixc(hue(p['a'],1.45),hue(p['a'],.85),np.clip((y-fy+12)/24,0,1)),F)
        else:F=np.where(e[...,None],c,F)
    o[...,:3]=(np.clip(F,0,1)*255).astype(np.uint8);o[d>0,3]=255;o[(d>0)&(d<=1)]=(*u8('140a10'),255);t=np.clip(y/h*1.0+x/w*.4,0,1);A=np.where((t<.5)[...,None],C(p['rim'][0])*(1-2*t[...,None])+C(p['rim'][1])*2*t[...,None],C(p['rim'][1])*(2-2*t[...,None])+C(p['rim'][2])*(2*t[...,None]-1));q=(d>1)&(d<=3.4);o[q,:3]=(np.clip(A[q],0,1)*255).astype(np.uint8);o[(d>3.4)&(d<=4.4)]=(*u8(hue(p['b'],.5)),255);return o
def cards():
    png(np.concatenate([card(54,70,k) for k in range(8)],1),str(OUT/'card.png'))
    png(np.concatenate([card(76,100,k,33) for k in range(8)],1),str(OUT/'crew.png'))
    png(np.concatenate([card(44,57,k,13) for k in range(8)],1),str(OUT/'mini.png'))
    for k in range(8):png(hero(k),str(OUT/('hero_%d.png'%k)))
# ── 아래 칸 단추와 아이콘
def icon(k):
    g=G(48,44);x,y=24.,24.
    if k==0:      # 발자국과 진주
        for a,b,p,q in ((0,6,9.6,8.),(-12,-5,4.6,5.6),(-4.4,-12,4.6,5.8),(4.4,-12,4.6,5.8),(12,-5,4.6,5.6)):c=g.box(x+a-p-1,y+b-q-1,x+a+p+1,y+b+q+1);u,v=(c.X-x-a)/p,(c.Y-y-b)/q;e=u*u+v*v;g.put(c.sub(e<1),mixc('ffb088','c85a4c',np.clip(.2+e*.5+v*.4,0,1)),(u*.8,v*.8-.1,.6),2+(1-e)*4,1,0,line=1.)
        M.pearl_(g,36,34,7.6,12)
    elif k==1:    # 카드 두 장
        for a,c0,c1,z,dx in ((-.22,'5aa4f0','1c4a9c',0,-7),(.14,'ffd860','c07820',6,6)):
            ca,sa=math.cos(a),math.sin(a);P=[(x+dx+px*ca-py*sa,y+px*sa+py*ca) for px,py in ((-10,-15),(10,-15),(10,15),(-10,15))];r=g.poly(P);g.put(r,'fff4dc',(0,-.1,1),z,1,0,line=1.);P=[(x+dx+px*ca-py*sa,y+px*sa+py*ca) for px,py in ((-7.4,-12.4),(7.4,-12.4),(7.4,6),(-7.4,6))];r=g.poly(P);g.put(r,mixc(c0,c1,np.clip((r.Y-y+12)/20,0,1)),(0,-.1,1),z+1,1,0,line=.6)
            for a_,b_,p_,q_ in ((0,-1.4,3.4,2.8),(-4.2,-5.2,1.7,2.),(0,-7.4,1.7,2.),(4.2,-5.2,1.7,2.)):c=g.box(x+dx+a_-p_-1,y+b_-q_-1,x+dx+a_+p_+1,y+b_+q_+1);g.put(c.sub(((c.X-x-dx-a_)/p_)**2+((c.Y-y-b_)/q_)**2<1),'fffae8',(0,-.2,1),z+2,1,0)
    elif k==2:    # 뽑기 기계
        T.scallop(g,x-2,17,3,14,5,0,'ff7a7a','a01838','ffd65c',-1.35,1.35,3,1.2);lacquer(g,[(9,15),(35,15),(36,40),(8,40)],2,4,'e04050','8c1430');r=g.box(12,18,32,30);g.put(r,'fff4dc',(0,0,1),4,1,0,line=.8)
        for i,c in enumerate(('ff5a5a','4ac878','ffb83c')):q=g.box(12+i*6.8,19,18+i*6.8,29);d=np.hypot(q.X-15.2-i*6.8,q.Y-24);g.put(q.sub(d<2.9),c,((q.X-15.2-i*6.8)/4,(q.Y-24)/4,.7),6,1,0)
        gold(g,g.box(6,39,38,43),(0,-.3,.9),6,5);t=tube(g,[(37,30,1.8),(42,16,1.6)],1);g.put(t[0],'ffe9b0',round_n(t[2],t[3],t[4]),6,1,0,line=1.);jewel(g,42.4,13,4.4,'ff4c50',8,1.,False)
    elif k==3:    # 설계도 두루마리
        r=g.poly([(9,10),(39,10),(39,34),(9,34)]);gr=(np.abs(((r.X-9)/6)%1-.5)>.40)|(np.abs(((r.Y-10)/6)%1-.5)>.40);g.put(r,np.where(gr[...,None],C('6cb4f0'),C('2c6cc0')),(0,-.1,1),1,1,0,line=1.)
        for a,b,p,q in ((24,24,5.4,4.4),(17.4,17.6,2.4,2.9),(24,14.8,2.4,2.9),(30.6,17.6,2.4,2.9)):c=g.box(a-p-2,b-q-2,a+p+2,b+q+2);d=((c.X-a)/p)**2+((c.Y-b)/q)**2;g.put(c.sub(d<1),'f4fcff',(0,0,1),2,1,0)
        for xx in (7,41):q=tube(g,[(xx,7,4.),(xx,37,4.)],1);g.put(q[0],mixc('e4f4ff','5c94d0',np.clip(.5+q[2]*.5,0,1)),round_n(q[2],q[3],q[4]),6,1,0,line=1.)
    return outline(finish(shade(g,WARM,ka=.72,shadow_len=6),g.Z>-9e5,28))
def nav():
    F=[]
    for on in (0,1):
        w,h=59,42;o=np.zeros((h,w,4),np.uint8);d,x,y=dist(w,h,7,0,0 if on else 4,w,h+6);yy=y+(h+6+(0 if on else 4))/2;R=('fff4c0','f0b440','8a4a16') if on else ('b8844c','80502a','402010');fa,fb=('38b8b4','0e5c68') if on else ('8a5630','55301a');o[d>0]=(*u8('180c0a'),255);r=(d>1)&(d<=3);k=np.clip(yy/h*1.1+x/w*.4,0,1);A=np.where((k<.5)[...,None],C(R[0])*(1-2*k[...,None])+C(R[1])*2*k[...,None],C(R[1])*(2-2*k[...,None])+C(R[2])*(2*k[...,None]-1));o[r,:3]=(np.clip(A[r],0,1)*255).astype(np.uint8);f=d>3;gr=0
        Y,X=np.mgrid[0:h,0:w];grn=fbm(X.astype(np.float32),Y.astype(np.float32),18,2.2,7+on,2);t=np.clip(np.round(np.clip(yy/h,0,1)*6)/6,0,1);col=mixc(fa,fb,t)*(1-(0 if on else .16)*(grn>.60))[...,None];o[f,:3]=(np.clip(col[f],0,1)*255).astype(np.uint8);g=(d>3)&(d<=4)&(y<0);o[g]=(*u8('a0fff4' if on else 'b07848'),255);F.append(o)
    png(np.concatenate(F,1),str(OUT/'nav.png'));png(np.concatenate([icon(k) for k in range(4)],1),str(OUT/'icon.png'))
def scene_rim(h=178,name='rim'):
    """진주밭 풍경을 두르는 나무와 밧줄 테"""
    w=238;b_=h*2-4;g=G(w*2,h*2);L=lambda x0,y0,x1,y1,s:log(g,x0,y0,x1,y1,5.4,10,s,'b0703c',line=1.,cap=False)
    L(-6,4,482,4,1);L(-6,b_,482,b_,2);L(4,-6,4,b_+10,3);L(472,-6,472,b_+10,4)
    for x in (4,472):
        for y in (4,b_):jewel(g,x+(3 if x<50 else -3),y+(3 if y<50 else -3),6.6,'ffd860',22,1.)
    for x in (118,238,358):gold(g,g.box(x-7,-2,x+7,11),(0,-.2,.9),18,x);gold(g,g.box(x-7,b_-7,x+7,b_+6),(0,.1,1),18,x+1)
    im=finish(shade(g,WARM,ka=.72,shadow_len=4),g.Z>-9e5,40);png(im,str(OUT/(name+'.png')))
def small():
    """작은 표시들"""
    def pix(rows,pal):
        o=np.zeros((len(rows),max(map(len,rows)),4),np.uint8)
        for y,r in enumerate(rows):
            for x,c in enumerate(r):
                if c in pal:o[y,x]=(*u8(pal[c]),255)
        return o
    K={'k':'1c0c10','y':'ffd84c','Y':'fff4b0','o':'d08420','w':'ffffff','t':'2fb8a8','T':'9cf4e4','d':'0f5c5c','g':'c8c0b8','G':'8a8078','r':'f0485c','R':'ffb0b8','b':'8c1434'}
    png(pix(['.k...k...k.','kykkkykkkyk','kyykyYykyyk','kyYyyYyyYyk','kyyyyyyyyyk','kooooooooook'[:11],'.kkkkkkkkk.'],K),str(OUT/'crown.png'))
    png(pix(['.kkkkkkk.','kTTTTTTtk','kTttttwtk','kttttwwtk','ktwtwwtdk','ktwwwttdk','kttwttddk','ktdddddDk'.replace('D','d'),'.kkkkkkk.'],K),str(OUT/'check.png'))
    png(pix(['.....k.....','....kYk....','....kYk....','kkkkyYykkkk','kYYyyyyyyok','.kyyyyyyok.','..kyyyyok..','..kyyyyok..','.kyyokyyok.','.kyokkkyok.','.kkk...kkk.'],K),str(OUT/'star.png'))
    png(pix(['....kkk....','....kwk....','....kwk....','....kwk....','kkkkkwkkkkk','kwwwwwwwwwk','kkkkkwkkkkk','....kwk....','....kwk....','....kwk....','....kkk....'],dict(k='6a4024',w='ffe9b8')),str(OUT/'plus.png'))
    png(pix(['...k','..kw','.kww','kwww','.kww','..kw','...k'],dict(k='3a1c10',w='fff4d8')),str(OUT/'left.png'))
    g=[M.pearls()];p=g[0];png(p[:,:13],str(OUT/'pearl.png'))
    # 켜고 끄는 단추
    F=[]
    for on in (0,1):
        o=np.zeros((14,26,4),np.uint8);d,x,y=dist(26,14,7);o[d>0]=(*u8('1c0c10'),255);o[d>1]=(*u8('2fb890' if on else '7a6c60'),255);o[(d>1)&(d<=2)&(y<0)]=(*u8('14705c' if on else '4e443c'),255);yy,xx=np.mgrid[0:14,0:26]+.5;e=np.hypot(xx-(19 if on else 7),yy-7);o[e<6]=(*u8('1c0c10'),255);o[e<5]=(*u8('fff4d8'),255);o[(e<5)&(yy>8.5)]=(*u8('d8b888'),255);F.append(o)
    png(np.concatenate(F,1),str(OUT/'switch.png'))
def blueprint():
    """설계도 종이: 모눈, 흰 테, 말린 귀퉁이, 붙임 테이프"""
    w,h=238,150;y,x=np.mgrid[0:h,0:w];n=fbm(x.astype(np.float32),y.astype(np.float32),30,24,3,3);A=mixc('2f78c8','1c4f98',np.clip(.35+(n-.5)*1.4+y/h*.35,0,1));A=np.where(((x%10==4)|(y%10==4))[...,None],A*1.18+.02,A);A=np.where(((x%50==4)|(y%50==4))[...,None],A*1.16+.03,A);o=np.zeros((h,w,4),np.uint8);d,_,_=dist(w,h,3);o[...,:3]=(np.clip(A,0,1)*255).astype(np.uint8);o[d>0,3]=255;o[(d>0)&(d<=1)]=(*u8('0e2a58'),255);e=np.minimum(np.minimum(x-5,w-6-x),np.minimum(y-5,h-6-y));o[(e==0)]=(*u8('d4ecff'),255);o[(e==2)]=(*u8('7cb4ec'),255)
    c=(x+y)>(w+h-20);o[c,3]=0;c=((x+y)<=(w+h-20))&((x+y)>(w+h-22));o[c]=(*u8('0e2a58'),255);f=(x>w-19)&(y>h-19)&((x+y)<=(w+h-21))&((w-1-x)+(h-1-y)<=0+36)&(x-(w-19)+(y-(h-19))<19);o[f]=(*u8('b8dcf8'),255);o[f&((x+y)>(w+h-26))]=(*u8('84b4e0'),255)
    for tx in (12,w-44):
        t=(x>=tx)&(x<tx+32)&(y<8);o[t&(o[...,3]>0)]=(*u8('f0dca0'),255);o[t&(((x-tx)%4==0)&(y==7))]=(*u8('c8a868'),255);o[t&(y<1)]=(*u8('fff4cc'),255)
    png(o,str(OUT/'blueprint.png'))
    F=[]
    for k in range(3):      # 작은 설계도 카드: 보통, 고른 것, 재료가 다 모인 것
        w,h=54,60;y,x=np.mgrid[0:h,0:w];d,_,_=dist(w,h,4);A=mixc(('2f70b8','3c8ce0','2f86b0')[k],('1a4484','1f5cb0','186078')[k],y/h);A=np.where(((x%9==4)|(y%9==4))[...,None],A*1.16+.02,A);o=np.zeros((h,w,4),np.uint8);o[...,:3]=(np.clip(A,0,1)*255).astype(np.uint8);o[d>0,3]=255;o[(d>0)&(d<=1)]=(*u8('0c1c40'),255);rc=('8cbcec','fff0a0','7cf0c0')[k];o[(d>1)&(d<=(2 if k==0 else 3))]=(*u8(rc),255);n=(y>=h-17)&(y<h-3)&(d>3);o[n]=(*u8('0e2450'),255);F.append(o)
    png(np.concatenate(F,1),str(OUT/'plan.png'))
    # 펫 선그림: 테두리와 안쪽 큰 금만 남겨 흰 선으로
    for f in sorted(PET.glob('*_move.png')):
        k=f.name[:-9]
        if k.split('_')[0] in ('d','c','b') or k.endswith('_fx'):continue
        a=np.array(Image.open(f).convert('RGBA'));s=a.shape[0];a=a[:,:s];m=a[...,3]>0;L_=a[...,:3].astype(np.float32).mean(-1);ys,xs=np.nonzero(m);a=a[ys.min():ys.max()+1,xs.min():xs.max()+1];m=a[...,3]>0;L_=a[...,:3].astype(np.float32).mean(-1);z=3 if max(m.shape[0]/112,m.shape[1]/106)*3<=1 else 2;up=np.kron(m,np.ones((z,z),bool));lu=np.kron(L_,np.ones((z,z)));K3=np.ones((3,3),np.uint8);out=up&~(cv2.erode(np.pad(up,1).astype(np.uint8),K3)[1:-1,1:-1]>0);ct=np.zeros_like(m);ct[:,1:]|=(L_[:,:-1]-L_[:,1:]>44)&m[:,:-1];ct[1:]|=(L_[:-1]-L_[1:]>44)&m[:-1];ct[:,:-1]|=(L_[:,1:]-L_[:,:-1]>44)&m[:,1:];ct[:-1]|=(L_[1:]-L_[:-1]>44)&m[1:];dk=np.kron(m&((L_<46)|ct),np.ones((z,z),bool));ins=dk&~(cv2.erode(np.pad(dk,1).astype(np.uint8),K3)[1:-1,1:-1]>0)&(cv2.erode(np.pad(up,1).astype(np.uint8),np.ones((5,5),np.uint8))[1:-1,1:-1]>0);o=np.zeros((*up.shape,4),np.uint8);hat=up&(((np.mgrid[0:up.shape[0],0:up.shape[1]].sum(0))%6)==0);o[up]=(140,196,240,46);o[hat]=(170,214,250,90);o[ins]=(190,226,255,200);o[out]=(244,252,255,255);png(o,str(OUT/('line_%s.png'%k)))
def gacha():
    """뽑기 칸의 그림: 막이 열린 무대 위 기계(뽑을 때 나오는 것과 같은 그림을 줄여 찍는다)"""
    W_,H_=560,438;foot=412;base=np.repeat(grad_y(H_*S,[(0,'2a6ea8'),(H_,'10245c')])[:,None],W_*S,1).astype(np.float32);Y,X=np.mgrid[0:H_*S,0:W_*S].astype(np.float32);X/=S;Y/=S;cx,cy=280.,200.;an=np.arctan2(Y-cy,X-cx);rr=np.hypot(X-cx,Y-cy);k=(np.sin(an*16)>.1)*np.clip(1-rr/420,0,1)*.40;base=base*(1-k[...,None])+C('ffe9a0')*k[...,None]
    def lay(g,e,sc,ox,oy,**kw):
        """크게 그린 판을 줄여 얹는다"""
        im=shade(g,e,ka=.72,shadow_len=18,**kw).astype(np.float32);a=(g.Z>-9e5).astype(np.float32);M_=np.float32([[sc,0,ox*S],[0,sc,oy*S]]);im=cv2.warpAffine(im*a[...,None],M_,(W_*S,H_*S),flags=cv2.INTER_AREA if sc<1 else cv2.INTER_LINEAR);a=cv2.warpAffine(a,M_,(W_*S,H_*S),flags=cv2.INTER_LINEAR);return im,a
    global B_
    B_=base
    def on(im,a):global B_;B_=B_*(1-a[...,None])+im
    # 큰 조개, 바닥, 기계, 막은 slot.py의 그림을 그대로 쓴다(도트로 줄이기 전)
    keep=T.cut;box={};T.cut=lambda g,e=WARM,k=90,**kw:box.update(g=g,e=e) or np.zeros((4,4,4),np.uint8)
    T.shell_back();gs,es=box['g'],box['e'];on(*lay(gs,es,.62,280-420*.62,foot-60-436*.62))
    T.stage();gs,es=box['g'],box['e'];on(*lay(gs,es,.70,280-360*.70,foot-70*.70))
    g=T.body();im,a=lay(g,WARM,.50,280-271.5*.50,foot-710*.50);on(im,a);g=T.lever(0);on(*lay(g,WARM,.50,280+(456-271.5)*.50,foot-(710-200)*.50))
    T.drape();gs,es=box['g'],box['e'];d,a=lay(gs,es,.60,-26,-190);on(d,a);on(d[:,::-1],a[:,::-1]);T.valance();gs,es=box['g'],box['e'];on(*lay(gs,es,.78,0,12));T.cut=keep
    im=B_[:,(W_*S-238*4)//2:(W_*S-238*4)//2+238*4];im=cv2.resize(im[:186*4+(H_*S-186*4)][-186*4:],(238,186),interpolation=cv2.INTER_AREA);o=quant(crisp(im),120);o=np.dstack([(np.clip(o,0,1)*255+.5).astype(np.uint8),np.full((186,238),255,np.uint8)])
    off=((W_*S-238*4)//2,H_*S-186*4);at=lambda ux,uy:(((280+(ux-271.5)*.50)*S-off[0])/4,((foot+(uy-710)*.50)*S-off[1])/4);x0,y0=at(T.WX0,T.WY0);x1,y1=at(T.WX1,T.WY1);x0,y0,x1,y1=[int(round(v)) for v in (x0,y0,x1,y1)];print('window',x0,y0,x1,y1,'sign',at(271.5,188));w,h=x1-x0,y1-y0;yy,xx=np.mgrid[0:h,0:w]+.5;v=yy/h*2-1;cu=np.sqrt(np.clip(1-(v*.95)**2,0,1));A=mixc('6a4a4a','fff3da',np.clip(np.round(cu*7)/7*1.1-.1,0,1));c=(xx/w*3)%1;A=np.where(((c<.05)|(c>.95))[...,None],A*.72,A);o[y0:y1,x0:x1,:3]=(A*255).astype(np.uint8)
    # 릴 그림
    rows=(('A','S','B'),('SSS','SSS','SSS'),('D','SS','C'));cw,ch=w/3,h/3
    for r in range(3):
        for q in range(3):
            i=Image.open(HERE.parents[2]/('game/art/pet_hut/slot/sym_%s.png'%rows[r][q])).convert('RGBA');a=np.array(i).astype(np.float32)/255;sz=int(ch-1);al=cv2.resize(a[...,3],(sz,sz),interpolation=cv2.INTER_AREA);rgb=cv2.resize(a[...,:3]*a[...,3:],(sz,sz),interpolation=cv2.INTER_AREA)/np.maximum(al,1e-3)[...,None];ox,oy=int(x0+q*cw+(cw-sz)/2),int(y0+r*ch+(ch-sz)/2);m=al>.45;reg=o[oy:oy+sz,ox:ox+sz];k=1. if r==1 else .80;reg[m,:3]=(np.clip(rgb[m]*k,0,1)*255).astype(np.uint8)
    png(o,str(OUT/'gacha.png'));print('BULB',[tuple(round(v,1) for v in at(*q)) for q in T.BULB])
if __name__=='__main__':
    w=sys.argv[1:]
    for n,f in (('frames',frames),('cards',cards),('nav',nav),('rim',lambda:(scene_rim(),scene_rim(186,'rim2'))),('small',small),('blueprint',blueprint),('gacha',gacha)):
        if not w or n in w:f()
