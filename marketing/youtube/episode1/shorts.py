import json,subprocess,re,sys
clips=json.load(open('clips_tracked.json'))
r=json.load(open('transcript.json'))
W=[w for s in r['segments'] for w in s['words'] if 'start' in w]
fix=lambda s: s.replace('MyFact','MyFakt')
def at(x):
    h=int(x//3600);m=int(x%3600//60);s=x%60;return f"{h}:{m:02}:{s:05.2f}"
HEAD="""[Script Info]
ScriptType: v4.00+
PlayResX: 1080
PlayResY: 1920
WrapStyle: 0
[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Sub,Sora XB,98,&H00FFFFFF,&H00FFFFFF,&H00000000,&H64000000,0,0,0,0,100,100,0,0,1,8,3,5,70,70,0,1
Style: Hook,Sora XB,70,&H00020300,&H00020300,&H008CFF19,&H008CFF19,0,0,0,0,100,100,0,0,3,24,0,5,110,110,0,1
Style: Tag,Sora XB,50,&H00FFFFFF,&H00FFFFFF,&H00000000,&H96000000,0,0,0,0,100,100,0,0,3,18,0,5,90,90,0,1
[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
"""
for c in clips:
    if len(sys.argv)>1 and c['id'] not in sys.argv[1:]: continue
    parts=c['parts']; off=0; words=[]
    for s,e,cx in parts:
        for w in W:
            if s-0.05<=w['start']<e: words.append((off+max(w['start'],s)-s, off+min(w['end'],e)-s, fix(w['word'])))
        off+=e-s
    dur=off
    # chunks of <=3 words / 16 chars, break at punctuation
    ch=[];cur=[]
    for w in words:
        cur.append(w)
        if len(cur)>=3 or len(' '.join(x[2] for x in cur))>15 or re.search(r'[.,?!]$',w[2]):
            ch.append(cur);cur=[]
    if cur: ch.append(cur)
    ev=[]
    for i,k in enumerate(ch):
        end_chunk=min(k[-1][1]+0.25, ch[i+1][0][0] if i+1<len(ch) else dur)
        for j,w in enumerate(k):
            a=w[0]; b=k[j+1][0] if j+1<len(k) else end_chunk
            if b<=a: b=a+0.08
            txt=' '.join(('{\\c&H8CFF19&}'+x[2].upper()+'{\\c&HFFFFFF&}') if n==j else x[2].upper() for n,x in enumerate(k))
            pop='{\\fscx108\\fscy108\\t(0,90,\\fscx100\\fscy100)}' if j==0 else ''
            ev.append(f"Dialogue: 1,{at(a)},{at(b)},Sub,,0,0,0,,{{\\pos(540,1330)}}{pop}{txt}")
    ev.append(f"Dialogue: 2,{at(0)},{at(3.2)},Hook,,0,0,0,,{{\\pos(540,330)\\fscx70\\fscy70\\t(0,180,\\fscx100\\fscy100)\\fad(0,250)}}{c['hook']}")
    ev.append(f"Dialogue: 2,{at(dur-3.5)},{at(dur)},Tag,,0,0,0,,{{\\pos(540,330)\\fad(250,0)}}MyFakt · gratuit sur l'App Store")
    open(f"{c['id']}.ass",'w').write(HEAD+'\n'.join(ev)+'\n')
    # ffmpeg
    args=['nice','-n','5','ffmpeg','-v','error','-y']
    for s,e,cx in parts: args+=['-ss',str(s),'-t',str(round(e-s,3)),'-i','IMG_7680.MOV']
    fc=[]
    for i,(s,e,cx) in enumerate(parts):
        x=int(min(max(cx*3840-607,0),3840-1215))
        fc.append(f"[{i}:v]crop=1215:2160:{x}:0,scale=1080:1920:flags=lanczos,fps=60,setsar=1[v{i}];[{i}:a]aresample=48000[a{i}]")
    fc.append(''.join(f"[v{i}][a{i}]" for i in range(len(parts)))+f"concat=n={len(parts)}:v=1:a=1[cv][ca]")
    fc.append(f"[cv]ass={c['id']}.ass:fontsdir=fonts[v];[ca]loudnorm=I=-14:TP=-1:LRA=11[a]")
    args+=['-filter_complex',';'.join(fc),'-map','[v]','-map','[a]','-c:v','libx264','-preset','veryfast','-crf','17','-pix_fmt','yuv420p','-c:a','aac','-b:a','256k','-ar','48000','-movflags','+faststart',f"short_{c['id']}.mp4"]
    subprocess.run(args,check=True)
    print(c['id'],round(dur,1),'s')
