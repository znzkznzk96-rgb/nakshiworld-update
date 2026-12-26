"""상점 틀(판·칸·단추·머리판)을 가게마다 다른 재료 색으로 갈아입힌다. 모양은 원래 그림(art/shop_repair) 그대로다.
사용: python3 automation/shop_art/frames.py <전체 프로젝트 폴더>   → game/art/shops/<가게>_<이름>.png
"""
import sys,pathlib,colorsys
import numpy as np
from PIL import Image
P=pathlib.Path(sys.argv[1]);OUT=pathlib.Path(__file__).resolve().parents[2]/'game/art/shops'
NAMES=['panel','card','button','teal','header','equipment']
# 나무, 쇠붙이(금빛), 속천(청록), 잎, 종이에 (색상, 채도 배, 밝기 배). None이면 그대로
T={
 'work':  dict(wood=(208,.62,.86),gold=None,fill=(207,.95,1.10),leaf=(24,1.1,1.05),paper=(.965,.995,1.01)),
 'up':    dict(wood=None,gold=None,fill=(146,.72,.98),leaf=None,paper=(1.0,1.0,.97)),
 'forge': dict(wood=(258,.16,.72),gold=(20,.95,.98),fill=(12,.86,1.18),leaf=(18,1.3,1.1),paper=(.955,.925,.885)),
 'aqua':  dict(wood=(190,.72,.74),gold=(178,.42,1.02),fill=(190,1.0,1.22),leaf=(164,1.0,1.0),paper=(.92,1.0,1.0)),
 'hall':  dict(wood=None,gold=None,fill=None,leaf=None,paper=(1.0,1.0,1.0)),
 'museum':dict(wood=(342,.72,.62),gold=(44,1.0,1.04),fill=(336,.84,1.05),leaf=(44,1.0,1.2),paper=(1.0,.975,.94)),
 'harbor':dict(wood=(216,.74,.80),gold=(42,.30,1.16),fill=(217,.88,1.12),leaf=(4,1.2,1.1),paper=(.96,.99,1.01)),
 # 2.41 내 화면들
 'mail':  dict(wood=(212,.72,.80),gold=None,fill=(355,.80,1.32),leaf=(355,1.1,1.1),paper=(.975,.995,1.02)),
 'guide': dict(wood=(356,.80,.70),gold=(42,1.0,1.02),fill=(152,.74,.98),leaf=(44,1.0,1.2),paper=(1.0,.985,.95)),
 'quest': dict(wood=None,gold=None,fill=(23,.94,2.15),leaf=None,paper=(1.0,.995,.96)),
 'bag':   dict(wood=(17,.95,.98),gold=(42,1.0,1.05),fill=(128,.56,.98),leaf=(96,.9,1.0),paper=(1.0,.985,.94)),
 'dex':   dict(wood=(150,.70,.62),gold=(42,1.0,1.05),fill=(172,.86,1.14),leaf=(44,1.0,1.2),paper=(.99,1.0,.965)),
 'set':   dict(wood=(203,.55,.66),gold=(41,.90,1.05),fill=(198,.86,1.24),leaf=(41,1.0,1.1),paper=(.97,.99,1.0)),
 'pet':   dict(wood=(26,.86,1.16),gold=None,fill=(344,.62,1.42),leaf=(340,.75,1.5),paper=(1.0,.975,.935)),
}
def hsv(a):
    a=a.astype(float)/255;mx=a.max(-1);mn=a.min(-1);d=mx-mn;h=np.zeros_like(mx);n=d>0;r,g,b=a[...,0],a[...,1],a[...,2]
    i=n&(mx==r);h[i]=((g-b)[i]/d[i])%6;i=n&(mx==g)&(mx!=r);h[i]=(b-r)[i]/d[i]+2;i=n&(mx==b)&(mx!=r)&(mx!=g);h[i]=(r-g)[i]/d[i]+4
    return h*60,np.where(mx>0,d/np.maximum(mx,1e-6),0),mx
def back(h,s,v):
    h=(h%360)/60;c=v*s;x=c*(1-abs(h%2-1));m=v-c;z=np.zeros_like(h);i=h.astype(int)%6
    r=np.choose(i,[c,x,z,z,x,c]);g=np.choose(i,[x,c,c,x,z,z]);b=np.choose(i,[z,z,x,c,c,x]);return np.stack([r+m,g+m,b+m],-1)
def dress(im,t):
    """재료 넷을 부드러운 무게로 나눠, 경계가 얼룩지지 않게 섞는다"""
    a=np.array(im);h,s,v=hsv(a[...,:3]);o=a[...,:3].astype(float)/255;up=lambda x,p,q:np.clip((x-p)/(q-p),0,1)
    paper=up(v,.74,.84)*(1-up(s,.36,.46))*(h>16)*(h<58);fill=((h>150)&(h<205)&(s>.25)).astype(float);leaf=((h>62)&(h<=150)&(s>.25)).astype(float);rest=(1-paper)*(1-fill)*(1-leaf);bright=up(h,22,33)*up(v,.34,.55)*up(s,.35,.5)
    W={'gold':rest*bright,'wood':rest*(1-bright),'fill':fill,'leaf':leaf};out=paper[...,None]*o*np.array(t['paper'])
    for name,w in W.items():
        q=t[name];out+=w[...,None]*(o if q is None else back(np.full(h.shape,q[0],float),np.clip(s*q[1],0,1),np.clip(v*q[2],0,1)))
    a[...,:3]=(out*255).clip(0,255).round();return Image.fromarray(a)
if __name__=='__main__':
    for k,t in T.items():
        for n in NAMES:dress(Image.open(P/'art/shop_repair'/(n+'.png')).convert('RGBA'),t).save(OUT/('%s_%s.png'%(k,n)))
    print('ok')
