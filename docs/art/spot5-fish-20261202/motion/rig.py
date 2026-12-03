import math,sys
from PIL import Image
def wave(src,N,A,k,p,base=0.0,pad=0):
    W,H=src.size; bb=src.getbbox(); x0,x1=bb[0],bb[2]; L=x1-x0
    frames=[]
    for t in range(N):
        out=Image.new('RGBA',(W,H),(0,0,0,0)); sp=src.load(); op=out.load()
        for x in range(W):
            u=min(max((x-x0)/L,0),1)
            amp=A*(base+(1-base)*(u**p))
            dy=round(amp*math.sin(2*math.pi*(t/N) - 2*math.pi*k*u))
            for y in range(H):
                c=sp[x,y]
                if c[3]:
                    ny=y+dy
                    if 0<=ny<H: op[x,ny]=c
        frames.append(out)
    return frames
