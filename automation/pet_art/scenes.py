"""펫 등급마다 다른 풍경(2.41): 뽑기에서 펫이 나올 때와 보관함의 큰 무대가 함께 쓴다.
새로 그린 것은 하늘의 단계 색과 빛기둥뿐이고, 나머지는 게임에 있던 낚시터·인트로 그림을 떼어 색을 맞춘 것이다.
크기 320×300, 발밑 줄은 위에서 280칸. 사용: python3 automation/pet_art/scenes.py <전체 프로젝트 폴더>   → game/art/pet_hut/scene/*.png
"""
import sys,pathlib
import numpy as np
from PIL import Image,ImageDraw
P=pathlib.Path(sys.argv[1]);OUT=pathlib.Path(__file__).resolve().parents[2]/'game/art/pet_hut/scene'
W,H=320,300
BAY=(np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])+.5)/16
rgb=lambda c:np.array([int(c[i:i+2],16) for i in(0,2,4)],float)
def art(n):return Image.open(P/'art'/n).convert('RGBA')
def spot(n,time):
    s=art('bg/spots/%d_sky_%d.png'%(n,time));l=art('bg/spots/%d_land_%d.png'%(n,time));s=s.resize(l.size) if s.size!=l.size else s;s.alpha_composite(l);return s
def cut(im,x,y):return im.crop((x,y,x+W,y+H))
def ramp(im,cols,lo=0,hi=255,mixin=0.0):
    """밝기에 따라 정한 색으로 갈아입힌다. 단계 사이는 점을 섞어 잇는다"""
    a=np.array(im).astype(float);l=np.clip((a[...,:3]@np.array([.3,.59,.11])-lo)/(hi-lo),0,1)*(len(cols)-1);h,w=l.shape;b=np.tile(BAY,(h//4+1,w//4+1))[:h,:w];q=np.clip(np.floor(l+b*.9),0,len(cols)-1).astype(int);C=np.array([rgb(c) for c in cols]);o=a.copy();o[...,:3]=C[q]*(1-mixin)+a[...,:3]*mixin;return Image.fromarray(o.clip(0,255).astype('uint8'))
def sky(cols,h=H,w=W):
    """위에서 아래로 색이 바뀌는 하늘. 경계는 점으로 섞는다"""
    n=len(cols)-1;y=np.arange(h)[:,None]/(h-1)*n;b=np.tile(BAY,(h//4+1,w//4+1))[:h,:w];q=np.clip(np.floor(y*4+b)/4,0,n);i=np.minimum(q.astype(int),n-1);f=(q-i)[...,None];C=np.array([rgb(c) for c in cols]);o=np.zeros((h,w,4));o[...,:3]=C[i]*(1-f)+C[i+1]*f;o[...,3]=255;return Image.fromarray(o.astype('uint8'))
def tune(im,gain=(1,1,1),lift=0,sat=1.0):
    a=np.array(im).astype(float);l=(a[...,:3]@np.array([.3,.59,.11]))[...,None];a[...,:3]=(l+(a[...,:3]-l)*sat)*np.array(gain)+lift;return Image.fromarray(a.clip(0,255).astype('uint8'))
def fade(im,side,n):
    """잘린 가장자리를 점으로 풀어 준다"""
    a=np.array(im);h,w=a.shape[:2];x=np.arange(w);k=np.clip((w-1-x if side=='r' else x)/n,0,1);b=np.tile(BAY,(h//4+1,w//4+1))[:h,:w];a[...,3]=np.where(k[None,:]>b,a[...,3],0);return Image.fromarray(a)
def stars(im,seed,n,y1,cols=('ffffff','cfe0ff','fff0c0')):
    r=np.random.RandomState(seed);d=ImageDraw.Draw(im)
    for i in range(n):
        x,y=r.randint(2,W-2),r.randint(2,y1);c=tuple(int(v) for v in rgb(cols[r.randint(len(cols))]))
        if i%9==0:d.line((x-1,y,x+1,y),fill=c);d.line((x,y-1,x,y+1),fill=c)
        else:d.point((x,y),fill=c)
    return im
def meadow():return tune(cut(spot(0,1),20,140),(1.04,1.03,1.0),6)
def forest():return tune(cut(spot(1,1),52,152),(1.02,1.05,.98),4)
def temple():im=art('bg/tile_sea_approved_20261107.png');im=im.resize((360,round(im.height*360/im.width)),Image.LANCZOS);return tune(cut(im,20,im.height-H),(1.0,1.05,1.08),8)
def crystal():return tune(cut(spot(3,3),4,144),(1.08,1.0,1.06),8)
def palace():return tune(cut(spot(2,3),40,146),(1.10,1.02,1.0),6)
def storm(lit=False):
    im=art('rift/base.png');im=im.resize((360,round(im.height*360/im.width)),Image.LANCZOS);im=cut(im,20,78);R=['0a0204','1c0508','38090c','5e1010','8e1c14','c8381c','f07a34','ffd08a'] if not lit else ['2a0c12','5c1a1e','9a3428','cc5c3c','f09058','ffc890','ffe8c4','fffaf0'];im=ramp(im,R,6,200)
    for n,x,y,z in(('cloud1',-60,-10,1.0),('cloud2',-90,74,.9),('cloud1',-150,-58,1.0)):
        c=art('title_sea/%s_%s.png'%(n,'l' if lit else 'd'));c=c.resize((round(c.width*z),round(c.height*z)),Image.LANCZOS);im.alpha_composite(ramp(c,['0a0305','1e080b','3a1012','60201a','8e3a28'] if not lit else ['3a1416','7a302a','b86044','eaa06c','ffe4bc'],10,110 if not lit else 235),(max(0,x),max(0,y)),(max(0,-x),max(0,-y)))
    return im
def stage():return stars(tune(cut(spot(5,3),74,160),(1.0,1.0,1.08),4),5,70,120)
def abyss():
    im=cut(spot(3,2),20,580);im=ramp(im,['060102','160406','320608','5c0c0c','921a10','d0401a','ff8a3a','ffd890'],14,205);m=art('title_sea/moon.png').resize((216,216),Image.LANCZOS);im.alpha_composite(ramp(m,['1a0406','3a080a','6a100e','a82014','e04a20','ff9a4a'],10,240),(W//2-108,30));a=np.array(im).astype(float);y=np.arange(H)[:,None]/H;k=np.clip((y-.72)/.28,0,1)**2;b=np.tile(BAY,(H//4,W//4));a[...,0]+=90*k*(b>.25);a[...,1]+=26*k*(b>.4);return Image.fromarray(a.clip(0,255).astype('uint8'))
def moon():
    im=art('intro2/cut5/img/back.png');z=.72;im=im.resize((round(im.width*z),round(im.height*z)),Image.LANCZOS);a=np.array(im);p=(W-a.shape[1])//2+1;e=np.pad(a,((0,0),(p,p),(0,0)),mode='edge')[:, :W];f=np.pad(a,((0,0),(p,p),(0,0)),mode='reflect')[:, :W];low=a.shape[0]-42;e[low:]=f[low:];return Image.fromarray(e).crop((0,a.shape[0]-H-2,W,a.shape[0]-2))      # 양옆은 가로로 흐르는 구름을 늘리고, 숲만 되비춘다
def heaven():
    im=sky(['3a78d8','6aa8ec','a8d4f6','e8ecd8','ffe9a8','ffd070']);a=np.array(im).astype(float);b=np.tile(BAY,(H//4,W//4))
    for x,w,k in((36,20,.30),(88,34,.40),(160,58,.62),(236,34,.40),(286,18,.30)):      # 곧게 내리는 빛기둥
        d=np.abs(np.arange(W)-x)/(w/2);m=np.clip(1-d,0,1)**.5*k;m=np.floor(m*8+b)/8;a[...,:3]=a[...,:3]*(1-m[...,None])+np.array([255,252,232])*m[...,None]
    im=Image.fromarray(a.clip(0,255).astype('uint8'));c=art('intro2/cut3/img/clouds.png');c=ramp(c,['c8a4c0','e6c4c4','f8dcc8','ffefd4','fffaf0','ffffff'],70,225)
    low=c.crop((0,470,440,720));im.alpha_composite(fade(low.crop((0,0,W//2+20,250)),'r',40),(0,H-196));im.alpha_composite(fade(low.crop((440-W//2-20,0,440,250)),'l',40),(W//2-20,H-196));im.alpha_composite(fade(c.crop((0,0,104,150)),'r',26),(0,0));im.alpha_composite(fade(c.crop((336,0,440,150)),'l',26),(W-104,0));return im
ALL={'scene_0':meadow,'scene_1':forest,'scene_2':temple,'scene_3':crystal,'scene_4':palace,'scene_5':storm,'scene_5_lit':lambda:storm(True),'scene_sss_apostle':stage,'scene_sss_demon':abyss,'scene_sss_lunar':moon,'scene_sss_seraph':heaven}
if __name__=='__main__':
    OUT.mkdir(parents=True,exist_ok=True)
    for n,f in ALL.items():
        im=f().convert('RGB');assert im.size==(W,H),(n,im.size);im.quantize(96,method=Image.MEDIANCUT,dither=Image.NONE).save(OUT/(n+'.png'))
    print('ok')
