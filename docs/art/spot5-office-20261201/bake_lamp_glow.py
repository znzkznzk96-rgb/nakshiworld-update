"""5번 낚시터: 배경 그림의 물 모양을 읽어 전등 잔상 지도를 만든다 (R=잔상 세기, G=물 마스크).
물가에서 가장 먼 줄기(지그재그 물길 가운데)를 따라 밝고, 멀수록(위쪽) 옅어진다."""
from PIL import Image
import numpy as np
from scipy import ndimage as ndi
im=np.array(Image.open("game/art/bg/office_abyss_base.png").convert("RGB")).astype(int)
r,g,b=im[...,0],im[...,1],im[...,2]
water=(g>r+25)&(b>r+25)&(g>60)
lab,n=ndi.label(ndi.binary_closing(water,iterations=2))
big=lab==(1+int(np.argmax(ndi.sum(water,lab,range(1,n+1)))))
X0,Y0,W,H=390,680,414,437
full_d=ndi.gaussian_filter(ndi.distance_transform_edt(big),2)
sub=big[Y0:Y0+H,X0:X0+W];d=full_d[Y0:Y0+H,X0:X0+W]
# 위(먼 곳)에서 아래로 물길 중심선을 따라간다: 물가에서 먼 점 중 이전 행 가까이 있는 곳
xp=np.zeros(H);prev=None
for y in range(H):
    row=d[y]
    if row.max()<1.5:
        xp[y]=prev if prev is not None else np.nan;continue
    cand=np.where(row>=row.max()*0.85)[0]
    if prev is None:x=cand[np.argmax(row[cand])]
    else:x=cand[np.argmin(abs(cand-prev))]
    xp[y]=x;prev=x
xp=np.where(np.isnan(xp),np.nanmin(xp),xp)
xp=ndi.gaussian_filter1d(xp,5)
yy=np.arange(H)[:,None];xx=np.arange(W)[None,:]
sig=12+0.12*yy                      # 가까울수록 넓게
ridge=np.exp(-((xx-xp[:,None])/sig)**2)
fade=np.clip((yy+Y0-690)/(1090-690),0,1)**1.4  # 위(먼 곳)일수록 옅게
glow=ridge*(0.28+0.72*fade)*sub
out=np.zeros((H,W,4),np.uint8)
out[...,0]=np.clip(glow*255,0,255);out[...,1]=sub*255;out[...,3]=255
Image.fromarray(out).save("game/art/bg/office_lamp_glow_map.png")
print("saved",out.shape)
