#!/usr/bin/env python3
"""잡은 카드의 창 그림: 정전 구역과 해구. 구역 배경에서 물낯이 70째 줄에 오게 오린다. 사용: python3 automation/deep_art/windows.py → game/art/catch/win_{dark,trench}.png"""
import os
import numpy as np
from PIL import Image
G=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','game','art');L=lambda n:np.array(Image.open(os.path.join(G,'deep',n+'.png')).convert('RGB')).astype(float)
B4=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16+1/32;D=np.tile(B4,(42,75));yy,xx=np.mgrid[0:168,0:300].astype(float)
cut=lambda a,x,y:np.concatenate([a[y:y+52,x:x+300],a[556:574,x:x+300],a[574:672,x:x+300]])      # 벽 52줄, 물 위 18줄, 물속
k=np.floor(np.clip(1.15-np.hypot(xx-26,(yy-30)*1.2)/84,0,1)*7+D)/7;k[70:]=0;a=cut(L('dark'),113,307)*1.35;a=a*(1-k[...,None])+cut(L('lit'),113,307)*k[...,None];wet=yy>=71
g=np.floor(np.exp(-((xx-150)/95)**2-((yy-118)/40)**2)*6+D)/6;a[wet]+=(g[...,None]*np.array([8,40,52]))[wet];a[70:72]=(70,150,160)
Image.fromarray(np.clip(a,0,255).astype(np.uint8)).save(os.path.join(G,'catch','win_dark.png'),optimize=True)
t=cut(L('trench'),113,250)*1.12;t[70:72]=(150,215,215);Image.fromarray(np.clip(t,0,255).astype(np.uint8)).quantize(64,dither=0).convert('RGB').save(os.path.join(G,'catch','win_trench.png'),optimize=True)
