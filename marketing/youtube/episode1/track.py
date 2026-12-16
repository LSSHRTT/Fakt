import json,subprocess,cv2,numpy as np,os,sys
keep=json.load(open('keep.json'));clips=json.load(open('clips.json'))
casc=cv2.CascadeClassifier(cv2.data.haarcascades+'haarcascade_frontalface_default.xml')
os.makedirs('tk',exist_ok=True)
for c in clips:
    parts=[]
    for a,b in c['r']:
        for ka,kb in keep:
            s,e=max(a,ka),min(b,kb)
            if e-s>0.15: parts.append([round(s,3),round(e,3)])
    for p in parts:
        s,e=p; d=e-s
        out=subprocess.run(['ffmpeg','-v','error','-ss',str(s),'-t',str(d),'-i','IMG_7680.MOV','-vf','fps=3,scale=960:540','-f','rawvideo','-pix_fmt','gray','-'],capture_output=True).stdout
        fr=np.frombuffer(out,np.uint8).reshape(-1,540,960) if out else []
        xs=[]
        for f in fr:
            fs=casc.detectMultiScale(f,1.15,6,minSize=(70,70))
            if len(fs): x,y,w,h=max(fs,key=lambda q:q[2]*q[3]); xs.append((x+w/2)/960)
        p.append(float(np.median(xs)) if xs else None)
    # fill None
    good=[p[2] for p in parts if p[2] is not None] or [0.5]
    for p in parts:
        if p[2] is None: p[2]=float(np.median(good))
    c['parts']=parts
    print(c['id'],len(parts),[round(p[2],2) for p in parts])
json.dump(clips,open('clips_tracked.json','w'))
