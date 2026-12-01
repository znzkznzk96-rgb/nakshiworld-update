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
sub=big[Y0:Y0+H,X0:X0+W]
d=ndi.distance_transform_edt(np.pad(sub,((0,0),(0,0)),mode="constant"))
d=ndi.gaussian_filter(d,3)
rowmax=ndi.gaussian_filter1d(np.maximum(d.max(1),4.0),6)[:,None]
ridge=np.clip(d/rowmax,0,1)**4.0
y=np.arange(H)[:,None]+Y0
fade=np.clip((y-690)/(1090-690),0,1)**1.4  # 위(먼 곳)일수록 옅게
glow=ridge*(0.12+0.88*fade)
out=np.zeros((H,W,4),np.uint8)
out[...,0]=np.clip(glow*255,0,255);out[...,1]=sub*255;out[...,3]=255
Image.fromarray(out).save("game/art/bg/office_lamp_glow_map.png")
print("saved",out.shape)
