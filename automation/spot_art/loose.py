# 땅이나 화면 끝에 붙지 않고 떠 있는 조각 찾기. 그림을 고친 뒤 돌려서 일부러 띄운 것(섬, 연잎, 달 조각)만 남는지 본다. 쓰는 법: python3 loose.py reservoir valley tile_sea rift office space
import sys,importlib
from common import *
VIEW=dict(valley=(27,1),office=(40,189),space=(38,185))   # 폰 화면 왼쪽 위가 놓이는 자리(u)
for name in sys.argv[1:]:
    m=importlib.import_module(name);s=Scene(m.HZ if hasattr(m,'HZ') else m.WL,m.WL,getattr(m,'W',540),getattr(m,'H',1320))
    if name=='office':m.front(s.g,1);m.under(s,1)   # 방은 벽까지 꽉 차 있어 앞쪽 물건만 본다
    else:m.build(s,None);name=='reservoir' and m.under(s)
    getattr(m,'SPECKS',False) or tidy(s.g);tidy(s.u);k=int(s.WL*S/DOT);ox,oy=VIEW.get(name,(0,0))
    for part,Z in (('위',s.g.Z),('물속',s.u.Z)):
        A=(down((Z>-9e5).astype(np.float32))>.5).astype(np.uint8);A=A[:k] if part=='위' else A[k:];n,l,st,_=cv2.connectedComponentsWithStats(A,connectivity=8);base=set(l[-1])|(set(l[0]) if part=='물속' else set());top=0 if part=='위' else k
        for x,y,w,h,a in sorted((tuple(st[i]) for i in range(1,n) if i not in base and st[i,4]>5),key=lambda q:-q[4]):print(name,part,'폰 x%d~%d y%d~%d 넓이 %d'%((x*1.5-ox)*2,((x+w)*1.5-ox)*2,((y+top)*1.5-oy)*2,((y+top+h)*1.5-oy)*2,a),'화면 끝에 닿음' if x==0 or x+w==A.shape[1] else '')
