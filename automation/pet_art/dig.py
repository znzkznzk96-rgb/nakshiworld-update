"""2.40 펫이 진주를 캐는 동작: 원래 일하는 동작(pets/*_work.png)에서 함께 그려져 있던 작은 진주만 지운다.
진주는 조개에서 나오는 큰 것으로 따로 그리므로 두 개가 겹쳐 보이지 않게 한다. 펫 몸은 그대로다.
사용: python3 automation/pet_art/dig.py   → game/art/pet_hut/pets/*_dig.png, *_fx_dig.png
"""
import pathlib,sys
import numpy as np,cv2
from PIL import Image
D=pathlib.Path(__file__).resolve().parents[2]/'game/art/pet_hut/pets'
def run():
    n={}
    for f in sorted(D.glob('*_fx_work.png')):
        k=f.name[:-12];a=np.array(Image.open(D/(k+'_work.png')).convert('RGBA'));x=np.array(Image.open(f).convert('RGBA'));h,s=a.shape[0],x.shape[0];p=(s-h)//2;cut=0
        for i in range(9):
            fr=a[:,i*h:(i+1)*h];m=(fr[...,3]>0).astype(np.uint8);c,l,st,_=cv2.connectedComponentsWithStats(m,connectivity=8)
            if c<2:continue
            body=1+int(np.argmax(st[1:,4]));gone=np.zeros_like(m)
            for q in range(1,c):
                if q==body or st[q,4]>46:continue
                rgb=fr[l==q][:,:3].astype(float);v=rgb.max(1);sat=(v-rgb.min(1))/np.maximum(v,1)
                if np.median(v)>176 and np.median(sat)<.30:gone[l==q]=1
            if not gone.any():continue
            cut+=int(gone.any());fr[gone>0]=0;e=np.ones((7,7),np.uint8);pad=lambda z:np.pad(z,p);near=cv2.dilate(pad(gone),e)>0;keep=cv2.dilate(pad(((fr[...,3]>0)).astype(np.uint8)),e)>0;x[:,i*s:(i+1)*s][near&~keep]=0
        Image.fromarray(a).save(D/(k+'_dig.png'));Image.fromarray(x).save(D/(k+'_fx_dig.png'));n[k]=cut
    print(n)
run()
