import json,re
DUR=532.95
sil=[tuple(map(float,l.split()[:2])) for l in open('sil.txt')]
cuts=[]
for a,b in sil:
    if b-a>=0.7:
        a2,b2=(0.0 if a<0.1 else a+0.2), b-0.2
        if b2>a2: cuts.append([a2,b2])
cuts.append([235.50,244.20])
cuts.sort(); m=[]
for c in cuts:
    if m and c[0]<=m[-1][1]: m[-1][1]=max(m[-1][1],c[1])
    else: m.append(c)
keep=[];t=0.0
for a,b in m:
    if a>t: keep.append((t,min(a,DUR)))
    t=max(t,b)
if t<DUR: keep.append((t,DUR))
keep=[(round(a,3),round(b,3)) for a,b in keep if b-a>0.05]
json.dump(keep,open('keep.json','w'))
def mp(x):
    o=0
    for a,b in keep:
        if x<a: return o
        if x<=b: return o+x-a
        o+=b-a
    return o
print('segments',len(keep),'new duration',round(sum(b-a for a,b in keep),1))
open('ytsel.txt','w').write('+'.join(f'between(t,{a},{b})' for a,b in keep))
# SRT
r=json.load(open('transcript.json'))
W=[w for s in r['segments'] for w in s['words'] if 'start' in w and w['start']<DUR]
W=[w for w in W if not (235.5<=w['start']<244.2)]
fix=lambda s: s.replace('MyFact','MyFakt').replace('Apple Store Connect','App Store Connect')
def ts(x):
    h=int(x//3600);mi=int(x%3600//60);s=x%60;return f"{h:02}:{mi:02}:{int(s):02},{int((s%1)*1000):03}"
cues=[];cur=[]
for w in W:
    cur.append(w); txt=' '.join(x['word'] for x in cur)
    if len(txt)>38 or re.search(r'[.?!]$',w['word']):
        cues.append(cur);cur=[]
if cur: cues.append(cur)
out=[]
for i,c in enumerate(cues,1):
    a=mp(c[0]['start']);b=mp(min(c[-1]['end'],c[0]['start']+6))
    if b<=a: b=a+0.4
    out.append(f"{i}\n{ts(a)} --> {ts(b)}\n{fix(' '.join(x['word'] for x in c))}\n")
open('MyFakt_episode1.srt','w').write('\n'.join(out))
json.dump({'map':[ [a,b] for a,b in keep]},open('map.json','w'))
for t in [0,28.05,51.11,86.81,152.45,205.51,250.66,298.46,346.22,361.33,409.9,476.86,505.21,519.04]: print(t,'->',round(mp(t),1))
