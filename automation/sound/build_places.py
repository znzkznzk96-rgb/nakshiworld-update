# 낚시터 6곳 환경음(각 32초 반복). 녹음은 BigSoundBank(CC0), 5·6번은 직접 합성. python3 build.py <mp3폴더> <출력폴더>
import sys,subprocess,os,numpy as np
from scipy.signal import butter,sosfilt,fftconvolve
SR=32000;L=32*SR;X=3*SR
src,out=sys.argv[1],sys.argv[2];os.makedirs(out,exist_ok=True)
rng=np.random.default_rng(20261224)
def load(n,start):
    raw=subprocess.run(['ffmpeg','-v','error','-ss',str(start),'-t',str((L+X)/SR+.2),'-i',f'{src}/{n}.mp3','-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout
    return np.frombuffer(raw,np.float32)[:L+X].astype(np.float64)
def flt(x,lo=None,hi=None,order=2):
    if lo:x=sosfilt(butter(order,lo,'high',fs=SR,output='sos'),x)
    if hi:x=sosfilt(butter(order,hi,'low',fs=SR,output='sos'),x)
    return x
def loop(x):   # 끝 3초를 앞 3초에 겹쳐 이음매를 없앤다
    assert len(x)==L+X,len(x)
    t=np.linspace(0,np.pi/2,X);y=x[:L].copy();y[:X]=x[:X]*np.sin(t)+x[L:]*np.cos(t);return y
def rms(x,db): return x*(10**(db/20)/np.sqrt(np.mean(x**2)))
def circ(x,ir):   # 고리처럼 도는 울림
    n=len(x);k=np.zeros(n);
    for i in range(0,len(ir),n):k[:len(ir[i:i+n])]+=ir[i:i+n]
    return np.fft.irfft(np.fft.rfft(x)*np.fft.rfft(k),n)
def hall(sec,hi):
    n=int(sec*SR);return flt(rng.standard_normal(n)*np.exp(-np.arange(n)/SR*6.9/sec),200,hi)*.02
def noise(lo,hi):   # 이음매 없는 잡음
    s=np.fft.rfft(rng.standard_normal(L));f=np.fft.rfftfreq(L,1/SR);s*=1/np.sqrt(1+(lo/np.maximum(f,1))**4)/np.sqrt(1+(f/hi)**4);return np.fft.irfft(s,L)
T=np.arange(L)/SR
def lfo(cyc,ph=0): return .5+.5*np.sin(2*np.pi*(cyc*T/32+ph))
def tone(freq): return np.sin(2*np.pi*round(freq*32)/32*T+rng.random()*6.28)
S={}
S['reservoir']=rms(loop(flt(load('1046',62),160,4200)),-28)+rms(loop(flt(load('0100',2),2200,9000,4)),-42)
S['valley']=rms(loop(flt(load('0823',20),120,6000)),-28)+rms(loop(flt(np.tile(np.frombuffer(subprocess.run(['ffmpeg','-v','error','-ss','1','-t','27','-i',f'{src}/0507.mp3','-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,np.float32).astype(float),2)[:L+X],60,700)),-31)+rms(loop(flt(load('0100',2),2200,9000,4)),-45)
S['tile']=rms(loop(flt(load('0265',4),110,5200)),-27)
S['rift']=rms(loop(flt(load('0266',8),45,3000)),-27)+rms(loop(flt(load('0595',20),90,1400)),-33)*(.5+.8*lfo(3))+rms(noise(28,75),-33)*(.4+lfo(2,.3))
hum=sum(a*tone(f) for f,a in [(120,1),(240,.55),(360,.22),(480,.14),(720,.06)])
buzz=flt(np.sign(tone(120))*noise(1500,5000),1800,6500)
flick=np.ones(L)
for s in [5.2,5.35,17.8,17.9,18.1,26.4]:
    i=int(s*SR);n=int(.05*SR);flick[i:i+n]*=np.linspace(.35,1,n)
drip=np.zeros(L)
for s in np.sort(rng.uniform(.5,30,9)):
    n=int(.09*SR);t=np.arange(n)/SR;f0=rng.uniform(700,1300);d=np.sin(2*np.pi*(f0*t+f0*3.2*t*t))*np.exp(-t*60);i=int(s*SR);drip[i:i+n]+=d*rng.uniform(.4,1)
drip=drip+circ(drip,hall(2.6,3500))*2.2
S['office']=rms(hum*flick,-37)+rms(buzz*flick,-50)+rms(loop(flt(load('3430',5),60,420)),-31)+drip*.045+rms(noise(40,160),-36)*(.6+.6*lfo(2))
pad=np.zeros(L)
for f,c in [(110,1),(164.8,2),(220,1),(246.9,3),(329.6,2),(415.3,4),(493.9,3)]:
    for det in (-.35,.35):pad+=tone(f*(2**(det*.06/12)))*(.25+.75*lfo(c,rng.random()))*(110/f)**.55
bell=np.zeros(L)
for s in np.sort(rng.uniform(0,31,11)):
    n=int(1.6*SR);t=np.arange(n)/SR;f0=rng.choice([659.3,830.6,987.8,1108.7,1318.5,1661.2]);d=(np.sin(2*np.pi*f0*t)+.3*np.sin(2*np.pi*f0*2.01*t))*np.exp(-t*3.4)*np.minimum(1,t/.02)
    bell[(int(s*SR)+np.arange(n))%L]+=d*rng.uniform(.3,1)
bell=circ(bell,hall(4.5,6000))*1.6+bell*.35
S['space']=rms(circ(pad,hall(3.5,2500)),-31)+rms(bell,-40)+rms(noise(300,1800),-41)*(.4+lfo(2))
for k,x in S.items():
    x=np.tanh(x/ .7)*.7
    w=f'{out}/{k}.raw';(x*1.0).astype(np.float32).tofile(w)
    g=-26.0
    lo=subprocess.run(['ffmpeg','-hide_banner','-f','f32le','-ar',str(SR),'-ac','1','-i',w,'-af','ebur128','-f','null','-'],capture_output=True,text=True).stderr
    I=float(lo.split('I:')[-1].split('LUFS')[0]);x=x*10**((g-I)/20);pk=np.abs(x).max();x.astype(np.float32).tofile(w)
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i',w,'-c:a','libvorbis','-q:a','2',f'{out}/{k}.ogg'],check=True);os.remove(w)
    seam=abs(x[0]-x[-1])/np.abs(np.diff(x)).max()
    print(k,'원래 %.1f LUFS'%I,'최대 %.1f dB'%(20*np.log10(pk)),'이음매 %.2f'%seam,os.path.getsize(f'{out}/{k}.ogg')//1024,'KB')
