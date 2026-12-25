# 2컷 물살: flood.c로 물의 움직임을 계산해 그림(기울기·깊이·거품)과 표(다리 물 높이, 튀는 때)로 남긴다. 약 1분. python3 flood.py
from kept import *
import subprocess,json,os
N,FPS,C,R_=110,30,10,11
def run():
    L,T,m=legs();tr=T[0]|T[1];b=m&~tr;Y=np.mgrid[0:640,0:360][0];b|=tr&(Y<452);s=b.reshape(320,2,180,2).mean((1,3))>.5;s.astype(np.uint8).tofile('/tmp/solid.raw')      # 부츠와 발목이 물살을 막는다
    subprocess.run(['gcc','-O3','-march=native','-ffast-math','-o','/tmp/flood',str(HERE/'flood.c'),'-lm'],check=True);subprocess.run(['/tmp/flood','/tmp/solid.raw','/tmp/flood.raw',str(N),str(FPS)],check=True);return s
if __name__=='__main__':
    s=run() if not os.environ.get('KEEP') else np.fromfile('/tmp/solid.raw',np.uint8).reshape(320,180)>0;a=np.fromfile('/tmp/flood.raw',np.float32).reshape(N,4,320,180);ix=nd.distance_transform_edt(s,return_distances=False,return_indices=True);A=np.zeros((R_*160,C*90,3),np.uint8);B=np.zeros((R_*160,C*90),np.uint8);dn=lambda q:q.reshape(160,2,90,2).mean((1,3))
    for i in range(N):
        h=a[i,0][ix[0],ix[1]];h=cv2.GaussianBlur(h,(0,0),.9);gy,gx=np.gradient(h);wet=a[i,0]>.02;k=np.where(h>.01,1,0);o=(i//C)*160,(i%C)*90;e=lambda g:np.clip(127.5+127.5*np.tanh(dn(g*k)*4.2),0,255).round().astype(np.uint8);A[o[0]:o[0]+160,o[1]:o[1]+90]=np.dstack([e(gx),e(gy),np.clip(dn(h)/3*255,0,255).round().astype(np.uint8)]);B[o[0]:o[0]+160,o[1]:o[1]+90]=np.clip(dn(np.where(s,0,a[i,1]))*200,0,255)
    write(A,'cut2/img/wave.png');write(B,'cut2/img/foam.png')
    # 두 다리 둘레의 물 높이 → 다리에 그어지는 수면 높이
    Yy,Xx=np.mgrid[0:320,0:180];J={}
    for nm,cx,cy in (('l',64,200),('r',114,208)):
        w=(np.hypot(Xx-cx,(Yy-cy)*.8)<44)&~s;q=np.array([a[i,0][w].mean() for i in range(N)]);sl=np.convolve(np.pad(q,(12,12),'edge'),np.hanning(25)/np.hanning(25).sum(),'valid');J[nm]=[round(float(v),3) for v in q];J[nm+'s']=[round(float(v),3) for v in sl]
        toe=(np.hypot(Xx-cx,Yy-(cy-26))<13)&~s;p=np.array([a[i,0][toe].max() for i in range(N)]);dp=np.diff(p,prepend=0);J[nm+'hit']=[[i,round(float(dp[i]),2)] for i in range(1,N) if dp[i]>.16 and dp[i]>=dp[max(0,i-3):i+4].max()]
    json.dump(J,open(OUT/'cut2/img/flood.json','w'));print(J['lhit'],J['rhit'],J['l'][::10],sum(os.path.getsize(OUT/('cut2/img/%s.png'%n)) for n in ('wave','foam'))//1024,'KB')
