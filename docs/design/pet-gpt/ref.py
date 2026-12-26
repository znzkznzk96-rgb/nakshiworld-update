import sys;import os;H=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,H);sys.dont_write_bytecode=True
from data import *;from PIL import Image
R=H+'/../../../game/art/pet_hut/pets/'
for i,p in enumerate(P):
    im=Image.open(R+p[0]+'_move.png').convert('RGBA');h=im.height;im=im.crop((0,0,h,h));im=im.crop(im.getbbox())
    if p[0]=='s_wisp':      # 떠 있는 반짝이는 참고 그림에서 뺀다
        import numpy as np;from scipy import ndimage as nd;q=np.array(im);l,n=nd.label(q[...,3]>0,np.ones((3,3)));z=nd.sum(q[...,3]>0,l,range(1,n+1));q[l!=1+int(np.argmax(z))]=0;im=Image.fromarray(q);im=im.crop(im.getbbox())
    k=min(840//im.width,840//im.height);im=im.resize((im.width*k,im.height*k),0)
    o=Image.new('RGB',(1024,1024),tuple(int(p[5][1][j:j+2],16) for j in(1,3,5)));o.paste(im,((1024-im.width)//2,(1024-im.height)//2),im.getchannel('A').point(lambda v:255 if v>127 else 0));o.quantize(64).save('/tmp/petp/ref/%02d %s.png'%(i+1,p[1]))
print(len(P));L=[len('\n\n'.join(prompt(p))) for p in P];print(min(L),max(L));print('\n\n'.join(prompt(P[0])));print('=====');print('\n\n'.join(prompt(P[16])))
