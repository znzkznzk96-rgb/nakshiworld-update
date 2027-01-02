#!/usr/bin/env python3
"""4번 낚시터 태고의 바다·멈춘 미래의 그림을 모두 뽑는다 → game/art/era, game/art/catch/win_{past,next}.png
물고기는 원래 4번 물고기의 자리 표(spec.py)와 잰 헤엄(fl/, flow.py)을 따라 뼈(bone.py)와 기계(mech.py)로 그린다. 배경은 past.py, next.py.
사용: python3 automation/era_art/render.py [fish] [bg] [win]"""
import sys,os,json,subprocess,numpy as np
from PIL import Image
from multiprocessing import Pool
HERE=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,HERE);ART=os.path.join(HERE,'..','..','game','art');OUT=os.path.join(ART,'era')
CAT=json.load(open(os.path.join(HERE,'canvas.json')))      # 원래 4번 물고기의 판 크기와 빠르기
def flat(im):
    """색 수가 적은 그림은 색 표를 붙여 작게 저장한다. 색은 그대로다"""
    a=np.array(im);p=a.reshape(-1,a.shape[2]);u,i=np.unique(p,axis=0,return_inverse=True)
    if len(u)>256:return im
    o=Image.fromarray(i.reshape(a.shape[:2]).astype(np.uint8),'P');o.putpalette(u[:,:3].astype(np.uint8).tobytes());o.info.clear()
    if a.shape[2]==4:o.info['transparency']=bytes(u[:,3].astype(np.uint8))
    return o
def save(im,path):
    o=flat(im);k={'transparency':o.info['transparency']} if 'transparency' in o.info else {};o.save(path,optimize=True,**k);assert (np.array(Image.open(path).convert(im.mode))==np.array(im)).all(),path
def one(a):
    import swim,bone,mech
    kind,k=a;w,h=CAT[k]['canvas'];M={'past':bone,'next':mech}[kind];o=np.zeros((h*4,w*4,4),np.uint8);B=[w,h,0,0]
    for f in range(16):
        i=M.draw(k,w//2,h//2,swim.inv(k,f,w//2,h//2),f).out();y,x=np.nonzero(i[...,3]);B=[min(B[0],x.min()),min(B[1],y.min()),max(B[2],x.max()+1),max(B[3],y.max()+1)];o[(f//4)*h:(f//4)*h+h,(f%4)*w:(f%4)*w+w]=i
    save(Image.fromarray(o),'%s/%s_%02d.png'%(OUT,kind,k+1));return dict(canvas=[w,h],used_union=[int(v) for v in B],frames=16,fps=round(CAT[k]['fps'],3))
if __name__=='__main__':
    what=sys.argv[1:] or ['fish','bg','win'];os.makedirs(OUT,exist_ok=True)
    if 'fish' in what:
        with Pool(2) as p:R=p.map(one,[(m,k) for m in('past','next') for k in range(20)],1)
        json.dump(dict(past=R[:20],next=R[20:]),open(OUT+'/fish.json','w'))
    if 'bg' in what:
        for n in('past','next'):
            q='/tmp/era_%s.png'%n;subprocess.run([sys.executable,HERE+'/%s.py'%n,q],check=True,stderr=subprocess.DEVNULL);save(Image.open(q).convert('RGB').quantize(256,method=Image.MEDIANCUT,dither=0,kmeans=3).convert('RGB'),OUT+'/%s.png'%n)
    if 'win' in what:      # 잡은 카드의 창: 물낯이 70째 줄. 먼 풍경 52줄, 물 위 18줄, 물속
        for n in('past','next'):a=np.array(Image.open(OUT+'/%s.png'%n).convert('RGB'));o=np.concatenate([a[313:365,30:330],a[422:440,30:330],a[440:538,30:330]]);assert o.shape==(168,300,3);save(Image.fromarray(o),ART+'/catch/win_%s.png'%n)
