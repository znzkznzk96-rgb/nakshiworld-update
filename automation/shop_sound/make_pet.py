"""2.41 펫 뽑기 등급별 등장 소리. 모두 이 파일이 수식으로 만든다(남의 소리를 쓰지 않는다).
사용: python3 make_pet.py <저장할 폴더> [이름들]"""
import sys,os,subprocess,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from make_shop import SR,noise,band,room,T,put,thump
from make_panel import swish
def glass(f,d,k=1.):      # 유리 종: 배음이 어긋난 맑은 소리
    t=T(d);return sum(a*np.sin(2*np.pi*f*m*t+p)*np.exp(-t/(d*s)) for m,a,s,p in((1,1,.30,0),(2.01,.5,.20,1),(3.03,.32,.13,2),(4.7,.18,.08,0),(6.1,.12,.05,1)))*k
def hop():      # 폴짝
    x=np.zeros(int(.22*SR));t=T(.12);f=np.linspace(320,720,len(t));put(x,np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/.05)*.8,0);put(x,thump(.08,220,120,.02)*.5,.0);return room(x,.05,.25)
def leaf():      # 잎이 와르르
    x=np.zeros(int(.70*SR));r=np.random.RandomState(4)
    for i in range(22):put(x,swish(.05+.04*r.rand(),1800,8600,300+i,((0,0),(.2,1),(1,0)))*(.25+.45*r.rand()),r.rand()*.42)
    return room(x,.08,.4)
def ting():      # 수정이 돋는다
    x=np.zeros(int(.95*SR));put(x,glass(1318.5,.80),0);put(x,glass(1975.5,.60,.5),.035);put(x,swish(.10,3000,9000,320,((0,0),(.2,1),(1,0)))*.22,0);return room(x,.16,.7)
def shatter():      # 수정이 깨진다
    x=np.zeros(int(1.3*SR));r=np.random.RandomState(9);put(x,thump(.16,300,90,.03)*.8,0);put(x,swish(.16,1500,10000,330,((0,1),(1,0)))*.9,0)
    for i in range(26):put(x,glass(1500+r.rand()*3600,.16+.24*r.rand(),.20+.25*r.rand()),.01+(r.rand()**1.7)*.62)
    return room(x,.16,.8)
def rocket():      # 슈웅
    x=np.zeros(int(.50*SR));t=T(.42);f=np.linspace(900,2600,len(t))+60*np.sin(2*np.pi*23*t);put(x,np.sin(2*np.pi*np.cumsum(f)/SR)*np.interp(t,[0,.05,.30,.42],[0,.5,.4,0]),0);put(x,swish(.42,1200,6500,340,((0,0),(.3,.6),(.8,.5),(1,0)))*.5,0);return room(x,.05,.3)
def boom():      # 펑, 타닥타닥
    x=np.zeros(int(1.5*SR));r=np.random.RandomState(12);put(x,thump(.50,150,38,.12)*1.0,0);put(x,swish(.30,120,2600,350,((0,1),(.2,.6),(1,0)))*.8,0)
    for i in range(46):put(x,swish(.014,2600,9800,360+i,((0,1),(1,0)))*(.15+.45*r.rand()),.16+(r.rand()**1.4)*.95)
    return room(x,.22,1.0)
def comet():      # 멀리서 다가오는 별
    d=1.0;t=T(d);x=np.zeros(int(1.05*SR));put(x,noise(d,band(180,2400),370)*np.interp(t,[0,.5,.93,1.],[0,.35,1,0]),0);f=np.interp(t,[0,.7,1.],[2100,1500,520]);put(x,np.sin(2*np.pi*np.cumsum(f)/SR)*np.interp(t,[0,.4,.95,1.],[0,.16,.45,0]),0);put(x,np.sin(2*np.pi*np.cumsum(f*1.5)/SR)*np.interp(t,[0,.4,.95,1.],[0,.08,.22,0]),0);return room(x,.10,.6)
def impact():      # 세상이 하얘지는 부딪힘
    x=np.zeros(int(2.6*SR));put(x,thump(1.6,110,24,.42)*1.0,0);put(x,swish(1.2,40,900,380,((0,1),(.1,.8),(1,0)))*.8,0);put(x,swish(.25,900,9000,381,((0,1),(1,0)))*.5,0)
    for i,f in enumerate((1046.5,1318.5,1568.,2093.,2637.)):put(x,glass(f,1.7,.13),.30+i*.09)
    return room(x,.30,1.6)
def halo():      # 빛이 내려온다: 잔잔한 화음
    d=1.9;t=T(d);x=np.zeros(int(2.1*SR));e=np.interp(t,[0,.7,1.3,d],[0,1,.8,0])
    for f,a in((261.6,.5),(392.,.45),(523.3,.5),(659.3,.38),(784.,.32),(1046.5,.22)):put(x,sum(np.sin(2*np.pi*f*q*t+i) for i,q in enumerate((.997,1.,1.004)))*a/3*e,0)
    for i in range(9):put(x,glass([1568.,2093.,2637.,3136.][i%4],.9,.10),.35+i*.13)
    return room(x,.30,1.4)
ALL={'hop':(hop,-9),'leaf':(leaf,-9),'ting':(ting,-8),'shatter':(shatter,-4),'rocket':(rocket,-10),'boom':(boom,-3),'comet':(comet,-4),'impact':(impact,-1.5),'halo':(halo,-6)}
if __name__=='__main__':
    os.makedirs(sys.argv[1],exist_ok=True)
    for k,(f,peak) in ALL.items():
        if len(sys.argv)>2 and k not in sys.argv[2:]:continue
        x=f();x=x/np.abs(x).max()*10**(peak/20.);subprocess.run(['ffmpeg','-v','error','-y','-f','s16le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','3','%s/%s.ogg'%(sys.argv[1],k)],input=(x*32767).astype('<i2').tobytes(),check=True)
    print('ok')
