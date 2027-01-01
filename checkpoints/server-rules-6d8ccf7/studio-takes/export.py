"""Local-only native takes. Mirrors the recovered clip_batch.py clock and ffmpeg workflow."""
import argparse,json,subprocess,math
from pathlib import Path
routes=json.loads(Path(__file__).with_name('routes.json').read_text())
def plan(events,zero,duration):
    marks={m['event']:m for m in events}
    assert len({m['take'] for m in events})==1 and 'REJECT' not in marks
    first=marks['START']
    k=first['key']
    r=routes[k]
    assert all(m['scenario']==r['id'] and m['key']==k and m['stage']==r['stage'] and m['creative']==first['creative'] for m in events)
    assert first['creative'] in r['creative'] and first['detail']==r['stage']
    def sec(tag):return (marks[tag]['ms']-zero)/1000
    go,obj,end=map(sec,('GO','OBJECTIVE','SETTLED'))
    assert 0<=sec('START')<=go<obj<=end and end<duration
    proof=marks['OBJECTIVE']['detail']
    result=marks['SETTLED']['detail']
    assert result['xp']==0 and abs(proof['ticks']/60-result['seconds'])<=.051
    if r['kind']=='ringout':
        assert 'firstKOSeconds' in marks and result['ringouts']>=len(r['rivals'])
    if k=='HERO_UNLOCK':assert result.get('unlock')
    if k=='TIME_TRIAL':assert 'firstTargetSeconds' in marks
    if k=='LAVA_SURVIVAL':assert proof['ticks']>=1800
    if k=='HERO_MASTERY':assert proof.get('signature') and result['medal'] in (1,2,3,4)
    # Include real countdown and result. Longer rounds retain the decisive stretch.
    finish=end+2.5
    start=max(0,finish-29.7,min(go-1.8,finish-15.25))
    finish=max(finish,start+15.25)
    assert finish<=duration and start<obj-.5 and 15<=finish-start<30
    cue=next((sec(t) for t in ('firstHitSeconds','firstTargetSeconds','firstAttackSeconds') if t in marks and start<sec(t)<obj),None)
    shots=[cue or max(start,go)+.35*(obj-max(start,go)),obj-.16]
    assert all(start<=t<finish for t in shots)
    return dict(key=k,take=first['take'],creative=first['creative'],start=start,end=finish,shots=shots,result=result)
def probe(f):
    return json.loads(subprocess.check_output(['ffprobe','-v','error','-select_streams','v:0','-show_entries','stream=width,height:format=duration','-of','json',str(f)]))
def main():
    p=argparse.ArgumentParser()
    p.add_argument('log',type=Path);p.add_argument('recording',type=Path);p.add_argument('record_start_ms',type=int)
    p.add_argument('out',type=Path);p.add_argument('--take');p.add_argument('--write',action='store_true')
    a=p.parse_args()
    events=[]
    for line in a.log.read_text(encoding='utf-8',errors='replace').splitlines():
        if 'HSA_TAKE|' not in line:continue
        mark=json.JSONDecoder().raw_decode(line.split('HSA_TAKE|',1)[1].strip())[0]
        if not a.take or mark['take']==a.take:events.append(mark)
    source=probe(a.recording)
    view=source['streams'][0]
    aspect=view['width']/view['height']
    orient='16x9' if aspect>1 else '9x16'
    assert abs(aspect-(16/9 if aspect>1 else 9/16))<.01,'Record only the clean native viewport at its intended aspect'
    job=plan(events,a.record_start_ms,float(source['format']['duration']))
    print(json.dumps(job,indent=2))
    if not a.write:return
    a.out.mkdir(parents=True,exist_ok=False)
    def cut(t,options,name):
        subprocess.run(['ffmpeg','-nostdin','-n','-v','error','-ss',str(t),'-i',str(a.recording),'-map','0:v:0','-an',*options,str(a.out/name)],check=True)
    stem=job['key'].lower()
    video=f'{stem}_gameplay_{orient}.mp4'
    cut(job['start'],['-t',str(job['end']-job['start']),'-c:v','libx264','-crf','18','-pix_fmt','yuv420p','-movflags','+faststart'],video)
    assert 15<=float(probe(a.out/video)['format']['duration'])<=30
    for name,t in zip('AB',job['shots']):
        cut(t,['-frames:v','1'],f'{stem}_thumbnail_{name}_{orient}.png')
    (a.out/'take.json').write_text(json.dumps(dict(plan=job,events=events,video=video),indent=2))
if __name__=='__main__':main()
