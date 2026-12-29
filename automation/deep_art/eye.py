#!/usr/bin/env python3
"""해구 절벽에서 뜨는 눈. 바위 살갗의 눈꺼풀이 갈라지며 열리는 여섯 장(2×3). 큰 것은 주인 등장, 작은 것은 벽 곳곳에 쓴다.
사용: python3 automation/deep_art/eye.py → game/art/deep/{eye,eye_s}.png"""
import os
import numpy as np
from PIL import Image
from scipy import ndimage as nd
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','game','art','deep');W,H=320,176;yy,xx=np.mgrid[0:H,0:W].astype(float);B4=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16+1/32;D=np.tile(B4,(H//4+1,W//4+1))[:H,:W]
def noise(s,seed):
    r=np.random.default_rng(seed).random((int(H/s)+4,int(W/s)+4));return nd.zoom(r,(H/(r.shape[0]-1),W/(r.shape[1]-1)),order=3)[:H,:W]
hexes=lambda q:np.array([[int(c[i:i+2],16) for i in(0,2,4)] for c in q],float)
def ramp(l,cols,k=.9):c=hexes(cols);return c[np.clip(np.floor(l*(len(c)-1)+D*k),0,len(c)-1).astype(int)]
ROCK=['02060b','06141d','0b232e','133742','1f5058','37767a','6aa8a2'];GOLD=['2a0c06','5c1d0a','943a0c','c8650f','eea02a','ffd766','fff3b4'];cx,cy=160,90
n1,n2,n3,n4=noise(40,3),noise(15,4),noise(6,5),noise(2.6,6)
def frame(o):
    u=(xx-cx)/132;along=np.clip(1-np.abs(u)**2.1,0,1);tilt=(xx-cx)*.035;top=cy+tilt-along**.75*(4+50*o)+(n3-.5)*4;bot=cy+tilt+along**.9*(3+38*o)+(n3-.5)*4;inside=(yy>top)&(yy<bot)&(np.abs(u)<1)
    # 눈꺼풀: 눈을 따라 겹겹이 접힌 바위 살
    d=np.where(yy<cy+tilt,top-yy,yy-bot);d=np.where(np.abs(u)>=1,np.maximum(d,0)+(np.abs(u)-1)*60,d);fold=np.maximum(d,0);wr=np.sin(fold*.36-np.sqrt(np.maximum(fold,0))*1.1+n1*5+n2*1.6);h=wr*5*np.exp(-fold/46)+n2*9+n3*6+n4*2.6+np.exp(-((fold-5)/5)**2)*7;gy,gx=np.gradient(nd.gaussian_filter(h,.7));l=np.clip(.40+gy*-.34*-1*-1+gx*-.12,0,1);l=np.clip(.36-gy*.30-gx*.10,0,1)*np.clip(1.05-fold/110,.25,1);l*=1-.75*np.exp(-fold/2.2);a=ramp(l,ROCK)
    far=np.hypot((xx-cx)/158,(yy-cy)/84);al=(1.12-far+(n2-.5)*.35)*3>D
    # 눈알
    look=np.hypot((xx-cx)/1.0,(yy-cy-3)*1.0);th=np.arctan2(yy-cy-3,xx-cx);e=np.clip(.70-np.hypot((xx-cx)/150,(yy-cy)/62)**2*.52+(n2-.5)*.10,0,1)
    vein=np.abs(np.sin(th*9+n1*7+n2*3))**14*np.clip((look-58)/50,0,1);e=e-vein*.35;ball=ramp(e,['2c0a08','6a1c0e','a4521a','d9973a','f3cb72','fdeeb0'])
    fib=.5+.5*np.sin(th*46+n3*5)*np.sin(th*19+n2*4);ir=look<54+2.5*np.sin(th*23+n2*9);il=np.clip(.30+.62*np.exp(-((look-24)/17)**2)+fib*.26*(look>14)-.55*np.clip((look-42)/12,0,1),0,1);ball[ir]=ramp(il,GOLD)[ir];rim=(look>50)&(look<57);ball[rim]*=.32
    pw=(8.5+2.2*np.sin(yy*.33)+(n4-.5)*3)*np.sqrt(np.clip(1-((yy-cy-3)/50)**2,0,1));pu=np.abs(xx-cx)<pw;ball[pu]=(5,3,9);glow=(np.abs(xx-cx)<pw+3)&~pu&ir;ball[glow]=ball[glow]*.35+np.array([255,120,30])*.6
    shadow=np.clip(1-(yy-top)/(13+6*n2),0,1);ball*=(1-.80*np.floor(shadow*6+D)/6)[...,None];ball*=(1-.45*np.floor(np.clip(1-(bot-yy)/9,0,1)*4+D)/4)[...,None]
    for x,y,rx,ry in((cx-25,cy-20,11,7),(cx-11,cy-9,3.5,2.5),(cx+27,cy+22,6,2.5)):hl=((xx-x)/rx)**2+((yy-y)/ry)**2<1;ball[hl]=(255,252,232) if ry>2.6 else (255,214,130)
    wet=(np.abs(yy-bot+2)<1.2)&(np.abs(u)<.9);a[inside]=ball[inside]
    if o>.15:a[wet&inside]=(255,190,110)
    al|=inside;r=np.dstack([np.clip(a,0,255),al*255.]).astype(np.uint8);r[~al]=0;return r
F=[frame(o) for o in(0,.10,.32,.62,.88,1.)]
S=np.vstack([np.hstack(F[:2]),np.hstack(F[2:4]),np.hstack(F[4:])]);i=Image.fromarray(S);q=i.convert('RGB').quantize(48,method=Image.MEDIANCUT,dither=0,kmeans=2).convert('RGB');q=np.dstack([np.array(q),S[...,3]]);q[S[...,3]==0]=0;Image.fromarray(q).save(os.path.join(OUT,'eye.png'),optimize=True)
# 작은 눈: 네 칸을 하나로
T=q.reshape(H*3//4,4,W*2//4,4,4).astype(float);a=(T[...,3]>0).mean((1,3));c=(T[...,:3]*(T[...,3:]>0)).sum((1,3))/np.maximum((T[...,3]>0).sum((1,3)),1)[...,None];s=np.dstack([np.round(np.clip((c-90)*1.15+96,0,255)/10)*10,(a>.5)*255.]).clip(0,255).astype(np.uint8);s[a<=.5]=0;Image.fromarray(s).save(os.path.join(OUT,'eye_s.png'),optimize=True)
