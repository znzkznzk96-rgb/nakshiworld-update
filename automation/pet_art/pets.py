"""펫 그림(2.41): 사용자가 뽑아 준 그림(pets22/<펫>.png, 96칸 네 개 × 세 줄, 발밑 (48,85))을 게임 띠로 만든다.
띠는 여덟 칸이고 칸은 정사각형, 발밑이 칸의 가운데 아래 끝이다.
pets/        받은 크기 그대로. 보관함, 도면, 뽑기에 쓴다 (idle, trick)
pets/small/  네 점을 세 점으로 줄인 것. 낚시터, 진주밭, 가게 앞에서 캐릭터보다 살짝 작게 (idle, move, work, trick)
사용: python3 automation/pet_art/pets.py   (그 뒤 aura.py, room.py, ui.py)"""
import pathlib
import numpy as np,cv2
from PIL import Image
from scipy import ndimage as nd
HERE=pathlib.Path(__file__).resolve().parent;SRC=HERE/'pets22';OUT=HERE.parents[1]/'game/art/pet_hut/pets';N=8
GREEN={'d_mouse','c_mushroom','b_hedgehog','a_fennec','ss_knight','sss_demon','sss_lunar'}      # 초록 바탕에서 오려 낸 그림
KIN="d_chick d_frog d_mouse c_mushroom c_puffbird c_slime b_hamster b_hedgehog b_sparrow a_fennec a_otter a_owl s_fairy s_tome s_wisp ss_golem ss_knight ss_storm sss_apostle sss_demon sss_lunar sss_seraph".split()
# 여덟 칸에 놓는 순서. w=걷기 k=일하기 t=재주, 뒤에 b가 붙으면 한 점 내려앉은 숨쉬기
TWICE='w0 w1 w2 w3 w0 w1 w2 w3';SLOW='w0 w0 w1 w1 w2 w2 w3 w3'
def rest(f):return ' '.join([f]*4+[f+'b']*4)
MOVE=dict(d_frog='w0 w1 w2 w2 w2 w3 w3 w0',c_puffbird='w0 w1 w1 w2 w0 w1 w1 w2',c_slime='w0 w1 w2 w2 w2 w3 w0 w0',b_sparrow='w0 w1 w1 w2 w0 w1 w1 w2',s_wisp='w0 w1 w1 w1 w2 w3 w3 w0',ss_golem=SLOW,ss_knight=SLOW,ss_storm=SLOW,sss_apostle=SLOW,sss_demon=SLOW,sss_lunar='w0 w0 w1 w1 w2 w2 w1 w1',sss_seraph=SLOW)
IDLE=dict(d_frog=rest('w0'),c_puffbird=rest('w3'),b_sparrow=rest('w3'),sss_lunar=rest('w3'),s_fairy=TWICE,ss_knight=SLOW,ss_storm=SLOW,sss_seraph=SLOW,c_slime='w3 w3 w3 w3 w1 w1 w1 w1',s_wisp='w2 w2 w3 w3 k0 k0 k3 k3')
# 받은 그림은 장면마다 테두리의 한가운데를 맞춰서, 혀나 칼을 뻗으면 몸이 뒤로 밀린다. 몸이 제자리에 서게 장면마다 옆으로 옮기는 도트(걷기, 일하기, 재주 네 장씩)
SLIDE=dict(d_chick=[0,0,0,0,0,-1,-1,1,0,2,3,0],d_frog=[2,0,0,2,3,2,12,3,3,3,3,2],d_mouse=[0,0,0,0,0,-1,-1,0,1,0,1,0],c_mushroom=[-1,0,0,0,-3,-1,0,1,0,0,1,1],c_puffbird=[0,0,0,0,0,0,0,0,1,2,3,2],b_hamster=[0,0,0,0,0,-1,-2,1,0,0,0,0],b_hedgehog=[0,0,0,0,0,0,1,0,0,-1,0,0],b_sparrow=[0,0,0,0,-1,0,2,1,0,0,1,0],a_fennec=[-2,0,-1,0,2,1,-1,1,-2,-1,-2,1],a_otter=[-1,0,-1,0,2,1,-3,4,0,6,5,3],a_owl=[0,0,0,0,1,-2,-1,-2,0,1,2,0],s_fairy=[2,0,0,2,-2,-2,1,1,0,-2,1,0],s_tome=[0,0,0,0,1,3,7,6,0,0,0,0],s_wisp=[0,0,-1,0,0,-2,6,0,0,0,0,0],ss_golem=[-1,0,-2,-1,3,5,1,2,2,2,2,2],ss_knight=[2,0,0,1,-1,-10,0,1,-6,-8,6,-6],ss_storm=[3,0,-1,-7,-5,-10,-3,2,-1,5,6,-2],sss_apostle=[-4,0,-4,-1,1,-1,-7,0,-2,-1,-6,-1],sss_demon=[-15,-14,-15,-15,-12,-6,6,6,2,2,3,5],sss_lunar=[-4,0,2,4,1,0,5,6,1,2,-2,6],sss_seraph=[1,0,-2,-1,1,0,1,1,0,1,0,1])
WORK='k0 k0 k1 k1 k2 k2 k2 k3';TRICK='t0 t0 t1 t1 t2 t2 t2 t3'
def clean(k,a):
    """바탕색이 묻은 어두운 테두리는 물들지 않은 테두리 색으로, 악마 발밑의 가는 줄은 지운다"""
    a=a.copy();f=a[...,:3].astype(int);m=a[...,3]>0;R,G,B=f[...,0],f[...,1],f[...,2];edge=m&(nd.distance_transform_cdt(np.pad(m,1),'chessboard')[1:-1,1:-1]<=2);tint=(G>np.maximum(R,B)+10) if k in GREEN else (np.minimum(R,B)>G+26);bad=edge&tint&(f.max(2)<120)
    good=edge&~tint&(f.max(2)<90)
    if bad.any() and good.any():
        pal,n=np.unique(f[good],axis=0,return_counts=True);pal=pal[n>=max(3,n.max()//12)];L=f[bad].sum(1);a[bad,:3]=pal[np.argmin(abs(pal.sum(1)[None]-L[:,None]),1)]
    if k=='sss_demon':
        for y in [r*96+q for r in range(3) for q in (84,83,82)]:
            l,n=nd.label((a[y,:,3]>0)&(a[y-1,:,3]==0))
            for i in range(1,n+1):
                if (l==i).sum()>3:a[y,l==i]=0
    a[a[...,3]==0]=0;return a
def poses(k):
    a=clean(k,np.array(Image.open(SRC/(k+'.png')).convert('RGBA')));o={}
    for r,n in enumerate('wkt'):
        for c in range(4):o['%s%d'%(n,c)]=slide(a[r*96:r*96+96,c*96:c*96+96],SLIDE.get(k,[0]*12)[r*4+c])
    return o
def slide(f,dx):
    """가로 160칸(발밑은 80)에 옮겨 놓는다"""
    o=np.zeros((96,160,4),np.uint8);o[:,32+dx:128+dx]=f;return o
def breathe(f):
    """허리께 한 줄을 빼서 윗몸을 한 점 내린다"""
    y=np.nonzero(f[...,3].any(1))[0];cut=int(y[0]+(y[-1]-y[0])*.62);o=np.zeros_like(f);o[1:cut+1]=f[:cut];o[cut+1:]=f[cut+1:];return o
def strips(k):
    p=poses(k);S=dict(idle=IDLE.get(k,rest('w1')),move=MOVE.get(k,TWICE),work=WORK,trick=TRICK);al=np.max([f[...,3] for f in p.values()],0);y,x=np.nonzero(al);half=max(80-x.min(),x.max()-79)+1;s=max(half*2,86-y.min());s+=-s%8;assert y.max()<=84,k;o={}
    for n,q in S.items():
        z=np.zeros((s,s*N,4),np.uint8)
        for i,c in enumerate(q.split()):
            f=breathe(p[c[:2]]) if c.endswith('b') else p[c];z[:,i*s:i*s+s]=np.pad(f,((90,0),(0,0),(0,0)))[90+85-s:175,80-s//2:80+s//2]
        o[n]=z
    return o
def lab(x):return cv2.cvtColor(x.astype(np.float32).reshape(1,-1,3)/255,cv2.COLOR_RGB2LAB)[0]
def shrink(f,crisp):
    """네 점을 세 점으로 줄인다. 새 점의 색은 그 펫이 쓰던 색에서만 고른다. crisp=넓이를 가장 많이 차지한 색(작은 펫의 눈이 또렷하다), 아니면 섞은 색에 가장 가까운 색"""
    n=f.shape[0];h=n*3//4;A=np.zeros((h,n))
    for i in range(h):
        for j in range(n):A[i,j]=max(0,min((i+1)*4/3,j+1)-max(i*4/3,j))
    al=(f[...,3]>0).astype(float);m=A@al@A.T/(16/9)>=.5;c=f[...,:3].astype(float);lum=c@[.3,.59,.11];pal=np.unique(c[al>0].astype(int),axis=0).astype(float);o=np.zeros((h,h,4),np.uint8)
    if crisp:o[...,:3]=pal[np.stack([A@((c==q).all(2)*al)@A.T for q in pal],-1).argmax(-1)]
    else:
        near=nd.uniform_filter(lum*al,3)/np.maximum(nd.uniform_filter(al,3),1e-3);w=al*(1+np.clip(np.abs(lum-near)/40,0,1.6));q=np.stack([A@(w*c[...,i])@A.T for i in range(3)],-1)/np.maximum(A@w@A.T,1e-6)[...,None];o[...,:3]=pal[((lab(q)[:,None]-lab(pal)[None])**2).sum(2).argmin(1)].reshape(h,h,3)
    o[...,3]=m*255;o[~m]=0;cross=np.array([[0,1,0],[1,1,1],[0,1,0]]);rim=lambda z:z&nd.binary_dilation(np.pad(~z,1,constant_values=True),cross)[1:-1,1:-1];src=rim(al>0);cols,cnt=np.unique(c[src].astype(int),axis=0,return_counts=True);dark=cols@[.3,.59,.11]<95      # 줄이면서 끊긴 바깥 선을 잇는다
    if dark.any():o[rim(m)&(o[...,:3]@np.array([.3,.59,.11])>78)&(A@(src&(lum<95)).astype(float)@A.T>.25),:3]=cols[dark][cnt[dark].argmax()]
    return o
if __name__=='__main__':
    (OUT/'small').mkdir(exist_ok=True)
    for k in KIN:
        for n,z in strips(k).items():
            if n in ('idle','trick'):Image.fromarray(z).save(OUT/('%s_%s.png'%(k,n)))
            s=z.shape[0];Image.fromarray(np.concatenate([shrink(z[:,i*s:i*s+s],k[0] in 'dcba') for i in range(N)],1)).save(OUT/('small/%s_%s.png'%(k,n)))
    print('띠',len(KIN)*6)
