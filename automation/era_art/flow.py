"""4번 물고기 열여섯 장면의 움직임을 재서, 새로 그리는 뼈·기계가 같은 헤엄을 따르게 한다.
inv[f][y,x] = 장면 f의 칸이 첫 장면에서는 어디였는지 (칸 단위)"""
import json,numpy as np,cv2,os,sys
from PIL import Image
from scipy import ndimage as nd
D=os.path.join(os.environ.get('RIFT','art/rift'),'');C=json.load(open(D+'catalog.json'))['species']
def frames(k):
    w,h=C[k]['canvas'];i=np.array(Image.open(D+'%02d.png'%(k+1)).convert('RGBA'));return [i[(f//4)*h:(f//4)*h+h,(f%4)*w:(f%4)*w+w] for f in range(16)]
def img(a):
    m=(a[...,3]>127).astype(np.float32);sd=np.clip(nd.distance_transform_edt(m)-nd.distance_transform_edt(1-m),-14,10);return ((sd+14)/24*255).astype(np.uint8),m
def inv(k,sm=7.):
    F=frames(k);h,w=F[0].shape[:2];I=[img(a) for a in F];dis=cv2.DISOpticalFlow_create(cv2.DISOPTICAL_FLOW_PRESET_MEDIUM);dis.setFinestScale(0);R=[];Q=[]
    gy,gx=np.mgrid[0:h,0:w].astype(np.float32)
    for f in range(16):
        u=np.zeros((h,w,2),np.float32)
        for it in range(3):
            W=cv2.remap(I[0][0],gx+u[...,0],gy+u[...,1],cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE);v=dis.calc(I[f][0],W,None)
            m=nd.binary_dilation(I[f][1]>0,iterations=3).astype(np.float32);n=cv2.GaussianBlur(m,(0,0),sm)+1e-3
            u=u+np.dstack([cv2.GaussianBlur(v[...,c]*m,(0,0),sm)/n for c in(0,1)])
        W=cv2.remap(I[0][1],gx+u[...,0],gy+u[...,1],cv2.INTER_NEAREST)>.5;a=I[f][1]>.5;b=I[0][1]>.5;iou=lambda p,q:(p&q).sum()/(p|q).sum();Q.append((iou(a,b),iou(a,W)));R.append(u)
    U=np.array(R);U=nd.gaussian_filter1d(U,.7,axis=0,mode='wrap');U-=U[:1];return U,Q
if __name__=='__main__':      # RIFT=<art/rift 폴더> python3 flow.py → flow.npz
    o={}
    for k in range(20):
        if k not in(1,2,5,8,9,10,12,13):o['s%02d'%k]=np.round(inv(k)[0][:,::6,::6]/2*20).astype(np.int16)
    np.savez_compressed(os.path.join(os.path.dirname(os.path.abspath(__file__)),'flow.npz'),**o)
