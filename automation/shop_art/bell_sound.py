"""두 번째 낚싯대의 방울과 어군탐지기 소리(2.47). 남의 녹음을 쓰지 않고 사인파로 만든다.
    python3 automation/shop_art/bell_sound.py game/sfx/dia   → bell.ogg, ping.ogg (ffmpeg 필요)"""
import sys,pathlib,subprocess,wave
import numpy as np
R=44100
def save(a,out):
    a=a/np.abs(a).max()*.82;w=out.with_suffix('.wav')
    with wave.open(str(w),'wb') as f:f.setnchannels(1);f.setsampwidth(2);f.setframerate(R);f.writeframes((a*32767).astype('<i2').tobytes())
    subprocess.run(['ffmpeg','-y','-loglevel','error','-i',str(w),'-c:a','libvorbis','-q:a','4',str(out)],check=True);w.unlink()
def strike(a,at,base,gain):      # 작은 놋쇠 방울: 어긋난 배음 다섯이 저마다 다른 빠르기로 사라진다
    n=int(R*.55);t=np.arange(n)/R;s=np.zeros(n)
    for k,g,d in((1,1,7),(1.506,.62,9),(2.004,.45,12),(2.74,.34,17),(3.76,.2,26)):s+=g*np.sin(2*np.pi*base*k*t+k)*np.exp(-d*t)
    s*=1-np.exp(-t*1800);i=int(at*R);a[i:i+n]+=s*gain
def bell():
    a=np.zeros(int(R*1.45))
    for at,f,g in((0,2350,1),(.13,2620,.72),(.29,2350,.9),(.42,2620,.62),(.62,2350,.6),(.75,2620,.36)):strike(a,at,f,g)
    return a
def ping():
    a=np.zeros(int(R*.7))
    for at,g in((0,1),(.16,.34),(.32,.12)):n=int(R*.36);t=np.arange(n)/R;i=int(at*R);a[i:i+n]+=g*np.sin(2*np.pi*(1380+60*np.exp(-t*30))*t)*np.exp(-t*13)*(1-np.exp(-t*600))
    return a
if __name__=='__main__':
    out=pathlib.Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True);save(bell(),out/'bell.ogg');save(ping(),out/'ping.ogg')
