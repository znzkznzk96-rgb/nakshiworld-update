"""오두막 그림에 같이 쓰는 붓: 누런 쇠와 둥근 보석. 낚시터 배경과 같은 화가(automation/spot_art/gb.py)로 그린다."""
import sys,pathlib
HERE=pathlib.Path(__file__).resolve();sys.path.insert(0,str(HERE.parents[1]/'spot_art'))
from scene import *
from crag import *
hue=lambda c,k:np.clip(C(c)*k,0,1)
def gold(g,r,n,z,seed=1,line=1.,occ=1.,k=1.):
    """누런 쇠: 위는 밝고 아래는 붉다"""
    if r is None or not r.m.any():return
    y0,y1=r.Y[r.m].min(),r.Y[r.m].max();t=(r.Y-y0)/max(2.,y1-y0);A=mixc('ffd65c','b0641c',np.clip(.18+t*.62+(fbm(r.X,r.Y,7,3,seed,2)-.5)*.5,0,1))*k;g.put(r,A,n,z,occ,0,line=line)
def jewel(g,x,y,R,col,z,on=1.,ring=True):
    """둥근 등"""
    if ring:c=g.box(x-R-5,y-R-5,x+R+5,y+R+5);d=np.hypot(c.X-x,c.Y-y);q=c.sub((d<R+3.6)&(d>R-1));gold(g,q,((c.X-x)/(R+4)*.8,(c.Y-y)/(R+4)*.8,.6),z,3)
    c=g.box(x-R-1,y-R-1,x+R+1,y+R+1);u,v=(c.X-x)/R,(c.Y-y)/R;q=u*u+v*v;A=mixc(hue(col,1.25),hue(col,.45),np.clip(.2+q*.8,0,1));A=np.where((np.hypot(u+.36,v+.40)<.26)[...,None],1.,A);g.put(c.sub(q<1),A if on else A*.42,(u,v,np.sqrt(np.clip(1-q,0,1))+.2),z+3,1,0,emis=(hue(col,1.)*np.clip(1.1-q*.7,0,1)[...,None]*.75) if on else None,line=.8)
WARM=Env((-.42,-.62,.72),(.92,.86,.80),(.44,.42,.60),(.46,.34,.30),'0c1238',steps=(.06,.30,.56,.82),rim='fff4d0',rim_a=.45)
