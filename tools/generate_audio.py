"""Original deterministic synthesis for Time Skip. No sampled or third-party audio.
Requires Python stdlib + ffmpeg. Writes compact mono Ogg/Vorbis assets.
"""
import math, random, struct, subprocess, tempfile, wave
from pathlib import Path
RATE=22050
ROOT=Path(__file__).resolve().parents[1]/'assets/audio'
def write(name,samples):
    with tempfile.TemporaryDirectory() as temp:
        wav=Path(temp)/'source.wav'
        with wave.open(str(wav),'wb') as f:
            f.setparams((1,2,RATE,0,'NONE','not compressed'))
            f.writeframes(b''.join(struct.pack('<h',round(max(-.95,min(.95,v))*32767)) for v in samples))
        dest=ROOT/(name+'.ogg');dest.parent.mkdir(parents=True,exist_ok=True)
        subprocess.run(['ffmpeg','-v','error','-y','-i',str(wav),'-c:a','libvorbis','-q:a','2','-map_metadata','-1',str(dest)],check=True)
# Eight-bar seamless patterns. Notes have closed envelopes, no dangling tails.
for theme,bpm,root in [('home',100,57),('prehistoric',100,50),('modern',112,55),('cyber',120,57),('broken',132,45)]:
    beat=60/bpm;duration=32*beat;samples=[0.] * round(duration*RATE)
    notes=[0,7,12,7,3,10,15,10,5,12,17,12,3,10,7,3]
    for step in range(64):
        midi=root+notes[step%16];freq=440*2**((midi-69)/12)
        start=round(step*beat*.5*RATE);length=round(beat*.47*RATE)
        for j in range(length):
            if start+j>=len(samples):break
            t=j/RATE;env=math.sin(math.pi*j/length)**2
            tone=math.sin(2*math.pi*freq*t)+.23*math.sin(4*math.pi*freq*t)
            samples[start+j]+=.105*env*tone
    for b in range(32):
        start=round(b*beat*RATE)
        for j in range(round(.22*RATE)):
            if start+j>=len(samples):break
            t=j/RATE;env=math.exp(-t*23)*min(1,t/.004)
            samples[start+j]+=.14*env*math.sin(2*math.pi*(65*t+2*(1-math.exp(-t*25))))
        bass=440*2**((root-24+(0 if (b//8)%2==0 else 5)-69)/12)
        for j in range(round(beat*.85*RATE)):
            if start+j>=len(samples):break
            env=math.sin(math.pi*j/(beat*.85*RATE))**2
            samples[start+j]+=.075*env*math.sin(2*math.pi*bass*j/RATE)
    write('music/'+theme,samples)
# Short tonal cues with fade-in/out. Shared key, distinguishable envelopes/pitches.
cues={'shard':(.13,1100,1900),'energy':(.27,380,920),'powerUp':(.32,500,1200),
      'jump':(.16,200,650),'slide':(.20,600,120),'timeShift':(.36,260,1800),
      'portal':(.65,160,1300),'collision':(.23,130,45),'boost':(.40,170,850),
      'magnet':(.38,400,720),'rewind':(.55,1500,150),'button':(.055,620,750),
      'mission':(.55,660,1320),'achievement':(.75,520,1560)}
for name,(length,start,end) in cues.items():
    samples=[];phase=0;noise=random.Random(13)
    for i in range(round(length*RATE)):
        x=i/(length*RATE);freq=start+(end-start)*x;phase+=2*math.pi*freq/RATE
        env=min(1,x*24)*(1-x)**1.7
        tone=math.sin(phase)+.18*math.sin(phase*2)
        if name in ('slide','collision'):tone=.6*tone+.3*(noise.random()*2-1)
        if name in ('mission','achievement'):tone*=.65+.35*math.cos(x*math.pi*8)
        samples.append(.22*env*tone)
    write('sfx/'+name,samples)
print('Generated',len(list(ROOT.rglob('*.ogg'))),'original assets,',sum(p.stat().st_size for p in ROOT.rglob('*.ogg')),'bytes')
