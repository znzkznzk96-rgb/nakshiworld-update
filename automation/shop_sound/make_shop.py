"""마을 가게 소리(v2.38). 모두 이 파일이 수식으로 만든다(남의 소리를 쓰지 않는다).
사용: python3 make_shop.py <저장할 폴더> [이름들]"""
import sys,os,subprocess,numpy as np
HERE=os.path.dirname(os.path.abspath(__file__))
for d in ('weather_sound','battle_sound'):sys.path.insert(0,os.path.join(HERE,'..',d))
from make import SR,noise,band,room
from make_battle import T,bell,put,thump
def flap(at,x,g=1.):t=T(.20);return put(x,noise(.20,band(260,1700),31+int(at*100))*np.interp(t,[0,.02,.07,.20],[0,1,.35,0])*g,at)
def ding(x,at,f,g):t=T(1.0);return put(x,bell(t,f,.34,((1,1.),(2.41,.42),(4.1,.20),(6.2,.10)))*np.minimum(1,t/.0012)*g,at)
def door_open():      # 문 여닫는 나무 소리, 천막이 펴지는 소리, 딸랑이는 종
    x=np.zeros(int(1.55*SR));put(x,thump(.22,190,96,.05)*.55,0);flap(.04,x,.42);flap(.13,x,.30)
    for at,f,g in ((.10,2093.,.34),(.21,2637.,.27),(.33,2093.,.20),(.46,2637.,.12)):ding(x,at,f,g)
    return room(x,.22,1.1)
def door_close():
    x=np.zeros(int(1.25*SR));flap(0,x,.26);put(x,thump(.26,150,70,.06)*.8,.09);ding(x,.10,2093.,.13);return room(x,.16,.7)
def slip():      # 쪽지가 스윽 올라와 톡 멈춘다
    x=np.zeros(int(.34*SR));t=T(.16);put(x,noise(.16,band(1700,6200),32)*np.interp(t,[0,.05,.13,.16],[.1,1,.6,0])*.5,0);k=T(.09);put(x,np.sin(2*np.pi*620*k)*np.exp(-k/.018)*.42,.125);return room(x,.08,.3)
ALL={'open':(door_open,-4),'close':(door_close,-6),'slip':(slip,-8)}
if __name__=='__main__':
    for k,(f,peak) in ALL.items():
        if len(sys.argv)>2 and k not in sys.argv[2:]:continue
        x=f();x=x/np.abs(x).max()*10**(peak/20.);subprocess.run(['ffmpeg','-v','error','-y','-f','s16le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','3','%s/%s.ogg'%(sys.argv[1],k)],input=(np.clip(x,-1,1)*32767).astype('<i2').tobytes(),check=True)
