"""2.41 우편·가이드·퀘스트·가방·도감·설정 소리. 모두 이 파일이 수식으로 만든다(남의 소리를 쓰지 않는다).
사용: python3 make_panel.py <저장할 폴더> [이름들]"""
import sys,os,subprocess,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from make_shop import SR,noise,band,room,T,bell,put,thump,flap,ding
def swish(d,lo,hi,seed,shape):t=T(d);return noise(d,band(lo,hi),seed)*np.interp(t,[d*k for k,_ in shape],[v for _,v in shape])
def page():      # 책장이 휙 넘어가 톡 놓인다
    x=np.zeros(int(.52*SR));put(x,swish(.26,900,7200,51,((0,0),(.25,.5),(.7,1),(1,0)))*.8,0);put(x,swish(.10,400,3000,52,((0,0),(.2,1),(1,0)))*.55,.21);put(x,thump(.10,210,120,.02)*.35,.24);return room(x,.06,.35)
def unfold():      # 봉투를 뜯고 종이를 편다
    x=np.zeros(int(.80*SR));r=np.random.RandomState(5)
    for i in range(9):put(x,swish(.028,2200,8800,60+i,((0,1),(1,0)))*(.35+.3*r.rand()),.02+i*.013+r.rand()*.006)
    put(x,swish(.22,800,6400,71,((0,0),(.3,1),(.6,.4),(1,0)))*.8,.20);put(x,swish(.14,1200,7600,72,((0,0),(.2,1),(1,0)))*.5,.40);put(x,swish(.07,500,3000,73,((0,1),(1,0)))*.4,.50);return room(x,.07,.4)
def stamp():      # 도장이 쾅 찍힌다
    x=np.zeros(int(.60*SR));put(x,swish(.09,500,3400,81,((0,0),(1,1)))*.25,0);put(x,thump(.24,170,58,.045)*1.0,.085);put(x,swish(.06,300,2600,82,((0,1),(1,0)))*.75,.085);k=T(.08);put(x,np.sin(2*np.pi*330*k)*np.exp(-k/.014)*.4,.087);return room(x,.10,.45)
def tick():      # 눈금 한 칸
    x=np.zeros(int(.09*SR));k=T(.05);put(x,np.sin(2*np.pi*1850*k)*np.exp(-k/.006)*.6+np.sin(2*np.pi*3100*k)*np.exp(-k/.003)*.35,.002);return x
def pack():      # 버클이 풀리고 가죽 덮개가 젖혀진다
    x=np.zeros(int(.70*SR));ding(x,.02,3100.,.16);ding(x,.07,2500.,.12);put(x,thump(.10,300,170,.02)*.35,.02);put(x,swish(.24,240,2300,91,((0,0),(.35,1),(1,0)))*.9,.13);put(x,thump(.20,130,70,.05)*.55,.32);return room(x,.09,.5)
def pin():      # 쪽지를 핀으로 꽂는다
    x=np.zeros(int(.30*SR));put(x,swish(.10,1500,7000,95,((0,0),(.4,1),(1,0)))*.4,0);k=T(.06);put(x,np.sin(2*np.pi*980*k)*np.exp(-k/.010)*.6,.09);put(x,thump(.08,260,150,.018)*.5,.09);return room(x,.06,.3)
def gear():      # 톱니가 몇 칸 돌아 걸린다
    x=np.zeros(int(.55*SR))
    for i,a in enumerate((0,.055,.115,.185,.27)):k=T(.05);put(x,np.sin(2*np.pi*(720-i*38)*k)*np.exp(-k/.009)*(.55-.05*i)+noise(.05,band(1200,5200),100+i)*np.exp(-k/.005)*.35,a)
    put(x,thump(.12,210,120,.025)*.5,.27);return room(x,.08,.4)
ALL={'page':(page,-7),'unfold':(unfold,-7),'stamp':(stamp,-3),'tick':(tick,-9),'pack':(pack,-6),'pin':(pin,-8),'gear':(gear,-8)}
if __name__=='__main__':
    os.makedirs(sys.argv[1],exist_ok=True)
    for k,(f,peak) in ALL.items():
        if len(sys.argv)>2 and k not in sys.argv[2:]:continue
        x=f();x=x/np.abs(x).max()*10**(peak/20.);subprocess.run(['ffmpeg','-v','error','-y','-f','s16le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','3','%s/%s.ogg'%(sys.argv[1],k)],input=(x*32767).astype('<i2').tobytes(),check=True)
    print('ok')
