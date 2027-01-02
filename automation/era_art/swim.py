"""장면마다의 움직임. 대개는 원래 헤엄을 잰 것(fl)을 쓰고(flow.npz: 세 칸마다 한 점, 1/20칸), 재기 어려운 여덟은 몸 자리를 직접 움직인다."""
import numpy as np,copy,os
from scipy import ndimage as nd
from spec import S,PU
TAU=2*np.pi;FLOW=np.load(os.path.join(os.path.dirname(os.path.abspath(__file__)),'flow.npz'))
def tailmap(w,h,f,xa,X0,low,per=8.,ph=0.,dy=0.,bend=2.):
    """꼬리가 옆으로 돌아가며 짧아 보이는 것. 머리 쪽은 그대로, 꼬리로 갈수록 많이 접힌다"""
    q=.5-.5*np.cos(TAU*(f/per+ph));Xf=xa+(X0-xa)*(1-(1-low)*q);y,x=np.mgrid[0:h,0:w].astype(float);u=np.maximum(0,(x-xa)/(Xf-xa));g=(X0-xa)/(Xf-xa);a=(g-1);slope=1/g;t=slope*u+(1-slope)*np.where(u<1,u**bend,1+bend*(u-1));o=np.zeros((h,w,2));o[...,0]=np.where(u>0,xa+(X0-xa)*t-x,0);o[...,1]=-dy*np.sin(TAU*(f/per+ph))*np.clip((x-xa)/(X0-xa),0,1.2)**1.6;return o
P={1:(40,102,.80),5:(44,102,.82),8:(42,103,.82),9:(40,97,.84),2:(50,103,.90)}
def inv(k,f,w,h):
    if k in P:xa,X0,lo=P[k];return tailmap(w,h,f,xa,X0,lo,dy=.9 if k!=5 else 0)
    if k==13:return tailmap(w,h,f,56,119,.94,16.,0.,dy=-4.)
    y,x=np.mgrid[0:h,0:w].astype(float);o=np.zeros((h,w,2))
    if k==10:
        A=3.1*np.clip((x-22)/26,.0,1)**1.2+.5;c=lambda p:-A*np.cos(TAU*((x-74)/58-p));o[...,1]=-(c(f/16)-c(0));return o
    if k==12:
        o=tailmap(w,h,f,62,100,.84);cx,cy=PU['c'];q=1+.045*np.sin(TAU*f/16);e=np.clip(1.5-np.hypot((x-cx)/46,(y-cy)/40),0,1);o[...,1]+=(y-cy)*(1/q-1)*e;o[...,0]+=(x-cx)*(1/q-1)*e*np.clip((70-x)/20,0,1);return o
    a=FLOW['s%02d'%k][f]/20.;return np.dstack([nd.map_coordinates(a[...,c],[y/3,x/3],order=1,mode='nearest') for c in(0,1)])
def at(k,f):
    """날개와 리본처럼 몸과 따로 노는 것"""
    s=S[k]
    if k not in(2,9,13):return s
    s=copy.deepcopy(s)
    def flap(g,lo,per,ph,back=0.):
        q=.5+.5*np.cos(TAU*(f/per-ph));a=lo+(1-lo)*q;b=(np.array(g['b0'],float)+g['b1'])/2;t=np.array(g['t'],float);d=t-b;L=np.hypot(*d);d=d*(1,a);n=np.hypot(*d);d=d*(1+.32*(L/n-1));g['t']=tuple(b+d+(back*(1-q),0))
    if k==2:flap(s['fins'][0],.30,8,0);flap(s['fins'][1],.62,8,.07);flap(s['low'][0],.30,8,0);flap(s['low'][1],.58,8,.07)
    if k==13:flap(s['fins'][0],.42,16,0);flap(s['low'][0],.42,16,.05)
    if k==9:
        R=[]
        for j,Q in enumerate(s['whip']):
            Q=np.array(Q,float);n=len(Q);u=np.linspace(0,1,n);sg=-1 if j<2 else 1;dy=sg*(4.6*u**1.2)*(np.sin(TAU*(f/16-u*.62+.04*j))-np.sin(TAU*(-u*.62+.04*j)));Q[:,1]+=dy;Q[:,0]+=-.35*np.abs(dy);R.append(Q.tolist())
        s['whip']=R
    return s
