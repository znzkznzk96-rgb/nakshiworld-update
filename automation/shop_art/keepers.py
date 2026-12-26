"""2.40 여객선착장 선장과 마을회관 촌장: 다른 가게 주인과 같은 크기의 상반신.
얼굴은 원래 있던 주인 그림(대장장이, 낚시점)을 그대로 쓰고 모자·옷·수염 색만 바꾼다. 웃옷은 박물관장의 외투를 물들여 쓴다.
사용: python3 automation/shop_art/keepers.py <전체 프로젝트 폴더>   → game/art/shops/keeper_*.png
"""
import sys,pathlib,math
import numpy as np
from PIL import Image
P=pathlib.Path(sys.argv[1]);OUT=pathlib.Path(__file__).resolve().parents[2]/'game/art/shops'
def art(n):return np.array(Image.open(P/'art/village'/(n+'.png')).convert('RGBA'))
def c(h):return np.array([int(h[i:i+2],16) for i in (0,2,4)]+[255],np.uint8)
def dye(im,table,where=None):
    """색 바꾸기: table={원래 색: 새 색}. where=바꿀 자리"""
    o=im.copy();m=np.ones(im.shape[:2],bool) if where is None else where
    for a,b in table.items():o[m&(im[...,3]>0)&(im[...,:3]==c(a)[:3]).all(-1)]=c(b)
    return o
def ramp(table,cs):return {a:b for a,b in zip(table.split(),cs.split())}
def paste(dst,src,dx,dy,mask=None):
    m=src[...,3]>0
    if mask is not None:m&=mask
    for y,x in zip(*np.nonzero(m)):
        if 0<=y+dy<dst.shape[0] and 0<=x+dx<dst.shape[1]:dst[y+dy,x+dx]=src[y,x]
def paint(dst,inside,tone,cols,box,line=None):
    """inside(x,y)=모양 안쪽인지, tone(x,y)=밝기 0~1. 모양 안을 색 단계로 칠하고 바깥 테두리를 두른다"""
    x0,y0,x1,y1=box;m={}
    for y in range(y0,y1):
        for x in range(x0,x1):
            if inside(x+.5,y+.5):m[x,y]=1
    k=cols.split();n=len(k)
    for (x,y) in m:
        if 0<=y<dst.shape[0] and 0<=x<dst.shape[1]:dst[y,x]=c(k[int(np.clip(tone(x+.5,y+.5)*n,0,n-1))])
    if line:
        for (x,y) in m:
            for a,b in ((1,0),(-1,0),(0,1),(0,-1)):
                q=(x+a,y+b)
                if q not in m and 0<=q[1]<dst.shape[0] and 0<=q[0]<dst.shape[1]:dst[q[1],q[0]]=c(line)
def poly(p):
    def f(x,y):
        s=False;j=len(p)-1
        for i in range(len(p)):
            (a,b),(d,e)=p[i],p[j]
            if (b>y)!=(e>y) and x<(d-a)*(y-b)/(e-b)+a:s=not s
            j=i
        return s
    return f
def curve(p,n=10):
    """둥글게 이은 닫힌 선"""
    p=[np.array(q,float) for q in p];o=[];k=len(p)
    for i in range(k):
        a,b,d,e=p[i-1],p[i],p[(i+1)%k],p[(i+2)%k]
        for t in np.linspace(0,1,n,endpoint=False):o.append(tuple(.5*((2*b)+(-a+d)*t+(2*a-5*b+4*d-e)*t*t+(-a+3*b-3*d+e)*t**3)))
    return o
def crop(im):a=im[...,3]>0;y=np.nonzero(a.any(1))[0];x=np.nonzero(a.any(0))[0];return im[y[0]:,x[0]:x[-1]+1]

SKIN='facdb1 d77f68 c26d54 f29c7e f8bd9d f7826b 743c27 9e553c 90602c c67332 513222'.split()
def captain():
    b=art('k_museum');h=art('k_work');D=np.zeros((72,62,4),np.uint8);oy=8      # 모자가 들어갈 자리를 위에 둔다
    Y,X=np.mgrid[0:b.shape[0],0:b.shape[1]];coat=Y>=31
    for s in SKIN:coat&=~((b[...,:3]==c(s)[:3]).all(-1)&(Y<41))
    b=dye(b,ramp('603b28 3c2215 643e29 c79047 d0964c','27467f 16294f 2f5291 f0b83c ffd968'))      # 외투
    b=dye(b,ramp('ecaa60 fbfd8f a56118 816109 c67332 d77f68 743c27','e4e9f0 ffffff a9b6c8 7787a0 c3cdda c3cdda 7787a0'),(Y>46)&(X<31))   # 조끼
    b=dye(b,ramp('816109 743c27','16294f a86a18'),Y>41)
    b=dye(b,ramp('528675 1c4335 183c31','c5303c 8a1626 6a0f1e'))      # 넥타이
    paste(D,b,3,oy,coat)
    # 목: 수염 아래 그늘
    for y in range(oy+31,oy+44):
        for x in range(14,42):
            if D[y,x,3]==0 and (D[y,:x,3]>0).any() and (D[y,x:,3]>0).any():D[y,x]=c('4a1f16' if y>oy+33 else '79403a')
    # 얼굴과 수염(대장장이). 수염과 머리는 밤색으로
    Y,X=np.mgrid[0:h.shape[0],0:h.shape[1]];face=(Y>=6)&(Y<=34)&(X>=17)&(X<=42)
    shirt=np.zeros_like(face)
    for s in 'f7efde beab99 c1b09e c6b4a4 5e5a58 575351 514d4c 4c4745 ab9989 93857b ebe0cb 391217 552e2e 653833 79403a'.split():shirt|=(h[...,:3]==c(s)[:3]).all(-1)&(Y>=29)
    face&=~shirt
    hair=(Y>=20)|(X<=22)|(X>=39)
    h=dye(h,ramp('0a0706 0e0c0c 1a1818 1e1d1e 292829 3a3736 4c4745 15080a','2b120a 34170c 5a2c14 6a361a 8a4a22 96562a 8a4a22 2b120a'),hair)
    h=dye(h,ramp('c92d47 790d2d 4b0620 e04d5a a01a38 b4203c 3a0718 49151c 300e12','34170c 2b120a 2b120a 34170c 2b120a 34170c 2b120a 2b120a 2b120a'),Y<16)      # 두건은 머리카락으로
    face&=~((X<=18)&(Y>=22))|(X>18)
    paste(D,h,-3,oy+6,face)
    # 모자: 넓은 윗부분, 띠, 금줄, 챙, 닻 장식
    D[:20]=0;navy='0d1a38 142850 1c376a 26478a 3560ae 5583cc 8db4ea'
    top=poly(curve([(10,14.6),(13.5,10.4),(20,7.6),(28,5.6),(36,7.4),(42.5,10.2),(46.5,14.4),(42.5,18.6),(28,19.6),(14,18.6)]))
    seam=lambda x:16.2-3.4*(((x-28)/18)**2)
    paint(D,top,lambda x,y:(.98 if 0<=y-(5.9+.0155*(x-28)**2)<1.2 and 13<x<38 else (.74-.045*(y-6)-.012*abs(x-22)+.07*math.sin(x*.7+y*.5) if y<seam(x) else (.50 if y<seam(x)+1.1 and x<36 else .24-.006*abs(x-24)))),navy,(4,3,53,23),'060a16')
    band=poly([(16,17.6),(28,19),(40.4,17.6),(39.8,22.6),(28,24),(16.6,22.6)])
    paint(D,band,lambda x,y:.60-.022*abs(x-24)-.06*(y-19),'080f20 0e1a36 162a54 22407a',(14,16,43,26))
    for x in range(16,41):   # 꼰 금줄
        y=int(22.3+1.3*(1-((x-28)/12.4)**2));D[y,x]=c('fff0a8' if x%3==0 else ('f0b83c' if x%3==1 else 'a86a18'))
    visor=poly(curve([(16.4,22.9),(21,24.1),(28,24.8),(35,24.1),(40,22.9),(37.8,25.2),(33,26.6),(28,27.1),(22.8,26.6),(18.4,25.2)]))
    paint(D,visor,lambda x,y:(.97 if 24.9+.004*(28-x)**2*-1<y<25.9 and 21<x<29 else (.62 if 24.6<y<25.8 and 19<x<33 else .22)),'05070d 0c111e 1b2740 4c638f 9ab4e0',(13,21,43,29))
    A=('...o...','..o.o..','...o...','.ooooo.','...o...','o..o..o','oo.o.oo','.ooooo.');ax,ay=25,9
    for y,r in enumerate(A):
        for x,q in enumerate(r):
            if q=='o':
                for u,v in ((1,0),(-1,0),(0,1),(0,-1)):
                    j,i=y+v,x+u
                    if not(0<=j<8 and 0<=i<7 and A[j][i]=='o'):D[ay+j,ax+i]=c('0a1430')
    for y,r in enumerate(A):
        for x,q in enumerate(r):
            if q=='o':D[ay+y,ax+x]=c('fff0a8' if x<3 or y==0 else ('ffcf55' if x<5 and y<7 else 'd89428'))
    # 어깨 장식과 금단추
    for (x0,y0,x1,y1,o) in ((8,55.4,16.5,48.6,0),(46.,49.,54.6,55.4,8)):
        for i in range(9):
            x=int(round(x0+(x1-x0)*i/8));y=int(round(y0+(y1-y0)*i/8));D[y-1,x]=c('3a2208')
            for k,q in enumerate(('fff0a8','ffcf55','d89428')):D[y+k,x]=c(q)
            D[y+3,x]=c('7a4a10')
            if abs(i-o)<4:D[y+3,x]=c('f0b83c' if i%2==o%2 else 'a86a18');D[y+4,x]=c('d89428' if i%2==o%2 else '7a4a10');D[y+5,x]=c('4a2c08')
    for x,y in ((13,62),(13,66),(34,62),(34,66)):D[y,x]=c('fff0a8');D[y,x+1]=c('f0b83c');D[y+1,x]=c('f0b83c');D[y+1,x+1]=c('8a5414')
    return crop(D)

def chief():
    h=art('k_up');D=np.zeros((74,64,4),np.uint8);ox,oy=4,12;Y,X=np.mgrid[0:h.shape[0],0:h.shape[1]]
    keep=(Y>=13)&~((Y<=16)&(X<=18))&~((X<=17)&(Y>=20)&(Y<=33))
    h[~keep]=0
    hair=(Y<=41)&(X>=17)
    h=dye(h,ramp('cdcdcc c5c3bf aaa8a6 949493 878584 7c7a77 767472 6e6c6a 636161 535250 494746 413f3d','f3f3f6 e9eaef d3d6df c2c6d2 b3b8c6 a2a8b8 9aa0b0 8f95a6 7f8598 6a7084 5c6276 50566a'),hair)
    cloth=Y>=33
    h=dye(h,ramp('faca7b f7c677 eab871 c89552 bb8846 b78242 ac7b3e 9f6f37 926655 875623 7c4a1d 714118','fff6de fdeecb f3dfb4 dcc08c cfae78 c8a56e bf9b64 b08a56 a57f4e 957044 86623a 785432'),cloth)      # 셔츠
    h=dye(h,ramp('8a5c4f 926655 45181d 40151a 391418 4c1d21','6f8f35 7da03e 33501d 2c4719 243c14 3a5a21'),cloth)      # 멜빵 → 풀빛 조끼
    paste(D,h,ox,oy)
    for y in range(oy+13,oy+21):   # 모자 밑 뒤통수
        for x in range(ox+17,ox+24):
            if D[y,x,3]==0:D[y,x]=c('8f95a6' if (x+y)%3 else 'b3b8c6')
    straw='6b3e0a 8d5b23 b4782c d79a3c edbf5e fbe093'
    weave=lambda x,y:.07*(((int(x)+2*int(y))%4<2)-.5)
    crown=poly(curve([(ox+17,oy+8),(ox+18,oy+1),(ox+21.5,oy-5),(ox+29,oy-7.4),(ox+37,oy-5.4),(ox+41,oy+.5),(ox+42,oy+8),(ox+30,oy+10)]))
    paint(D,crown,lambda x,y:.80-.030*abs(x-ox-26)-.012*(y-oy+6)+weave(x,y)-(.10 if x>ox+38 else 0),straw,(ox+14,2,ox+46,oy+12),'2a1605')
    for x in range(ox+17,ox+43):   # 띠
        for k in range(4):
            y=int(oy+3.6+k+1.5*(1-((x-ox-29.5)/13)**2))
            if D[y,x,3]:D[y,x]=c(('d9553f' if k<1 else 'b23a2a') if x<ox+34 else ('9a2f22' if k<3 else '7a2018'))
    brim=poly(curve([(ox+1.5,oy+8.6),(ox+9,oy+7.6),(ox+17,oy+7.4),(ox+30,oy+8.6),(ox+42,oy+7.2),(ox+51,oy+6.4),(ox+57.5,oy+7.2),(ox+53,oy+10.8),(ox+43,oy+12.8),(ox+30,oy+13.4),(ox+16,oy+13.2),(ox+6,oy+11.6)]))
    low=lambda x:oy+13.4-.0062*(x-ox-28)**2
    paint(D,brim,lambda x,y:(.93 if y>low(x)-1.5 and x<ox+46 else .66-.010*abs(x-ox-22)+weave(x,y)*1.2+(.12 if y<oy+9 else 0)),straw,(0,oy+4,64,oy+16),'2a1605')
    for x in range(ox+20,ox+45):   # 챙 그늘
        y=int(low(x+.5))+2
        if D[y,x,3] and D[y,x][:3].max()>90:D[y,x][:3]=(D[y,x][:3]*.72).astype(np.uint8)
    return crop(D)[:,::-1]
def show(im,f):Image.fromarray(im).save(f)
if __name__=='__main__':
    show(captain(),OUT/'keeper_captain.png');show(chief(),OUT/'keeper_chief.png')
