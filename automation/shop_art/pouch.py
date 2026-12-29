#!/usr/bin/env python3
"""어혼 주머니 여는 연출의 그림. 주머니는 있던 그림(art/items/soul_pouch_brown.png)을 본래 도트 크기로 되돌려 모양만 휜다.
사용: python3 automation/shop_art/pouch.py   → game/art/shops/q_pouch.png(96×96 열 칸), q_beam.png(64×160 네 칸)"""
import os
import numpy as np
from PIL import Image
G=os.path.join(os.path.dirname(__file__),'..','..','game','art')
def native():
    """큰 그림 한 칸이 15~16픽셀이라, 칸의 금을 따라가며 가운데 색만 뽑는다"""
    a=np.array(Image.open(os.path.join(G,'items','soul_pouch_brown.png')).convert('RGBA')).astype(int)
    def lines(ax,lo,hi):
        d=np.abs(np.diff(a,axis=ax)).sum((0,2) if ax==1 else (1,2)).astype(float);out=[lo]
        while out[-1]+15<hi:
            c=out[-1]+15.6;k=int(round(c));out.append(max(range(max(0,k-3),min(len(d),k+4)),key=lambda i:d[i]-abs(i-c)*d.mean()*.15))
        return out
    xs,ys=lines(1,273,1120),lines(0,212,1048)
    o=np.array([[np.median(a[ys[j]+4:ys[j+1]-2,xs[i]+4:xs[i+1]-2].reshape(-1,4),axis=0) for i in range(len(xs)-1)] for j in range(len(ys)-1)]);o[...,3]=np.where(o[...,3]>127,255,0);return o
SRC=native();H,W=SRC.shape[:2];S=96;BASE=88;CX=24.0;NECK=36.0
def warp(sx=1.,sy=1.,mouth=1.,lean=0.,bump=0.,at=18.,dark=False):
    """바닥 가운데를 붙잡고 휜다. mouth=아가리 벌어짐, lean=기울기, bump=속에서 떠미는 자리"""
    src=SRC.copy()
    if dark:      # 비운 주머니: 아가리 속 빛을 끈다
        t=src[:15,:,:].astype(float);cy=(t[...,2]>t[...,0]+18)&(t[...,3]>0);src[:15][cy]=[52,28,26,255]
    o=np.zeros((S,S,4),np.uint8)
    for y in range(S):
        v=(BASE-y-.5)/sy
        if v<0 or v>=H:continue
        k=np.clip((v-NECK)/8,0,1);s=sx*(1+(mouth-1)*k*k*(3-2*k))*(1+.0*v);sh=lean*(v/H)**1.4
        for x in range(S):
            u=(x+.5-S/2-sh);side=np.sign(u);b=bump*np.exp(-((v-at)/12)**2)*(1 if side*bump>0 else 0)*min(1,abs(u)/18)
            i=int(np.floor((u-b)/s+CX));j=H-1-int(np.floor(v))
            if 0<=i<W:o[y,x]=src[j,i]
    return o
FR=[warp(),warp(1.03,.97),warp(1.05,.96,.94,-7,-5),warp(1.05,.96,.94,7,6,24),warp(.92,1.1,.92),warp(1.24,.72,.74),warp(.86,1.26,1.5),warp(.96,1.1,1.62),warp(1.05,.92,1.38),warp(1.1,.74,1.3,dark=True)]
Image.fromarray(np.concatenate(FR,1)).save(os.path.join(G,'shops','q_pouch.png'))
B4=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16+1/32
def beam(f,w=64,h=160):
    """아가리에서 솟는 빛기둥: 가운데가 희고 가장자리는 도트로 흩어진다. 위로 갈수록 넓고 옅다"""
    yy,xx=np.mgrid[0:h,0:w].astype(float);up=1-yy/h;half=11+15*up;d=np.abs(xx-w/2+.5)/half;flow=.5+.5*np.sin(xx*1.7+np.floor(xx/3)*2.4+(yy+f*10)*.157)
    a=np.clip(1.15-d,0,1)*(1-up**1.6)*(.72+.28*flow);q=np.floor(a*5+np.tile(B4,(h//4,w//4)))/5;c=np.clip(.62+.5*(1-d),0,1);o=np.zeros((h,w,4));o[...,:3]=255*np.floor(c*4+.5)[...,None]/4;o[...,3]=255*np.clip(q,0,1);return o.astype(np.uint8)
Image.fromarray(np.concatenate([beam(f) for f in range(4)],1)).save(os.path.join(G,'shops','q_beam.png'))
