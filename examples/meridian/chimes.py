"""Optional original sound for the supplied seven-second orrery. Python stdlib."""
import array, math, random, sys, wave
from pathlib import Path

rate=48000
duration=7
frames=rate*duration
rng=random.Random(741)
audio=array.array("d",[0.0])*(2*frames)
tau=math.tau

def strike(start,hz,amplitude,decay,pan=0,attack=.003,sweep=0):
    left=amplitude*math.sqrt((1-pan)/2)
    right=amplitude*math.sqrt((1+pan)/2)
    for i in range(int(start*rate),min(frames,int((start+decay*8)*rate))):
        t=i/rate-start
        phase=tau*(hz*t+sweep*(1-math.exp(-10*t)))
        v=(1-math.exp(-t/attack))*math.exp(-t/decay)*math.sin(phase)
        audio[2*i]+=v*left
        audio[2*i+1]+=v*right

for i in range(14):
    pan=rng.uniform(-.6,.6)
    for hz,level,life in [(1037,.084,.013),(3970,.023,.017),(602,.054,.025)]:
        strike(.23+i*.5,hz*(1 if i%2 else .79),level,life,pan,.0004)
for at,hz in [(0,146.83),(.75,220),(1.75,293.66),(2.5,440),(3,554.37),(3.75,220),(4.5,329.63),(5,440),(5.75,587.33)]:
    for mult,gain,decay in [(1,.145,1.14),(2.004,.048,.82),(3.012,.03,.57),(5.23,.012,.32)]:
        strike(at,hz*mult,gain,decay,rng.uniform(-.54,.54),.008)
    strike(at+.18,hz*1.002,.06,1.34,.61,.08)
for at,hz in [(0,73.415),(1.75,55),(3.75,73.415)]:
    strike(at,hz,.23,2.32,0,.095)
    strike(at,2*hz,.1,1.78,.27,.14)
    strike(at,47,.2,.37,0,.016,6)
for delay,gain in [(.117,.21),(.197,.17),(.316,.12)]:
    n=int(rate*delay)*2
    for j in range(n,len(audio)):
        audio[j]+=audio[(j-n)^1]*gain
peak=max(map(abs,audio))
pcm=array.array("h",(int(26700*x/peak*min(1,(len(audio)-j)/(rate*1.7))) for j,x in enumerate(audio)))
if sys.byteorder=="big":pcm.byteswap()
path=Path(__file__).parent/"build"/"chimes.wav"
path.parent.mkdir(exist_ok=True)
with wave.open(str(path),"wb") as f:
    f.setparams((2,2,rate,0,"NONE","not compressed"))
    f.writeframes(pcm.tobytes())
print(path)
