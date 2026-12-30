# Maakt de geluiden van de tankwagen. Gebruik: python tools/geluid.py
import numpy as np,wave,os
R=22050; D=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','native','scripts','brandstof_geluid')
rng=np.random.default_rng(6)
def band(n,lo,hi):
    f=np.fft.rfft(rng.standard_normal(n)); q=np.fft.rfftfreq(n,1/R); f[(q<lo)|(q>hi)]=0
    s=np.fft.irfft(f,n); return s/np.abs(s).max()
def save(name,s):
    s=(s/np.abs(s).max()*.8*32767).astype('<i2')
    with wave.open(os.path.join(D,name),'wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes(s.tobytes())
n=8*R; t=np.arange(n)/R
hum=sum(a*np.sin(2*np.pi*f*t+p) for f,a,p in ((48,.5,0),(96,.45,1),(144,.2,2),(288,.1,.5)))*(1+.12*np.sin(2*np.pi*7*t))
s=hum+.35*band(n,250,1400)*(1+.25*np.sin(2*np.pi*1.5*t))+.12*band(n,1800,5000)
k=int(.3*R); e=np.ones(n); e[:k]=np.linspace(0,1,k); e[-k:]=np.linspace(1,0,k); save('pomp.wav',s*e)
n=int(.45*R); t=np.arange(n)/R; s=np.zeros(n)
for at,g in ((0,1),(.13,.6)):
    i=int(at*R); u=t[:n-i]; s[i:]+=g*(np.exp(-u*55)*band(n-i,700,5000)+.6*np.exp(-u*30)*(np.sin(2*np.pi*1150*u)+.6*np.sin(2*np.pi*1870*u)))
save('pak.wav',s)
