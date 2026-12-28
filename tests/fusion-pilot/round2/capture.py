"""Headless browser playback. Capture each independent stream at 12 Hz."""
import csv, io, json, shutil, subprocess, tempfile
from pathlib import Path
from statistics import median
from PIL import Image, ImageChops
from playwright.sync_api import sync_playwright

here=Path(__file__).resolve().parent
modes=("diff","fusion")
views={}
timings={mode:[] for mode in modes}
with (here/"stream.tsv").open() as f:
    for kind,mode,key,*rest in csv.reader(f,delimiter="\t"):
        if kind=="geometry":
            w,h,boxes=rest
            views.setdefault(key,{})[mode]=dict(w=int(w),h=int(h),boxes=[list(map(int,b.split(","))) for b in boxes.split("|")],frames=[])
        elif kind=="frame":
            n,count,values=rest
            frames=views[key][mode]["frames"]
            assert int(n)==len(frames) and len(values.split("|"))==14
            frames.append(dict(writes=int(count),values=values.split("|")))
        elif kind=="timing":
            assert int(rest[1])==2158
            timings[mode].append(float(rest[0]))
        elif kind=="summary":
            assert (int(key),int(rest[0]))==(214,84)
assert list(views)==["Phone","Tablet","Desktop"]
for pair in views.values():
    assert pair["diff"]==pair["fusion"] and len(pair["diff"]["frames"])==180
assert all(len(values)==11 for values in timings.values())
stats={m:median(t) for m,t in timings.items()}
results={"median_us":stats,"source_pairs":540,"field_writes_per_path":214,"device_results":{}}
video=here/"Duel-HUD-Fusion-Round-2.mp4"
with tempfile.TemporaryDirectory(dir=here) as temp, sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path=shutil.which("chromium"),headless=True)
    page=browser.new_page(viewport={"width":1200,"height":720},device_scale_factor=1,offline=True)
    page.set_content((here/"screen.html").read_text())
    step=0
    def paint(pair,n):
        page.evaluate("paint",dict(rows={m:pair[m]["frames"][n] for m in modes},n=n,step=step))
    for device,pair in views.items():
        page.evaluate("setup",dict(device=device,views=pair,timings=stats))
        paint(pair,0)
        targets=page.evaluate("validate()")
        assert len(targets)==26
        for x,y,_ in targets:
            page.mouse.click(x,y)
        assert page.evaluate("clicks")==[t[2] for t in targets]
        page.mouse.move(0,0)
        page.evaluate("clicks=[]")
        crops=page.locator(".screen").evaluate_all("""nodes=>nodes.map(node=>{
            const {left,top,right,bottom}=node.getBoundingClientRect();return [left,top,right,bottom]})""")
        assert all(float(z).is_integer() for box in crops for z in box)
        for n in range(0,180,5):
            paint(pair,n)
            if n in (20,85):
                for j in (0,13):
                    x,y,_=targets[j+(1 if n==20 else 10)]
                    page.mouse.click(x,y)
                page.mouse.move(0,0)
            raw=page.screenshot()
            img=Image.open(io.BytesIO(raw)).convert("RGB")
            a,b=[img.crop(box) for box in crops]
            if step==0:
                print(crops,ImageChops.difference(a,b).getbbox())
                (here/"review.png").write_bytes(raw)
            assert ImageChops.difference(a,b).getbbox() is None, (device,n)
            (Path(temp)/f"{step:03}.png").write_bytes(raw)
            if n==90 and device=="Phone":
                (here/"review.png").write_bytes(raw)
            step+=1
        assert page.evaluate("clicks")==["diff/E","fusion/E","diff/5","fusion/5"]
        results["device_results"][device]={"paired_crops":36,"pixel_mismatches":0,"visible_targets_per_path":13,"browser_clicks_per_path":15}
    assert step==108
    paint(pair,179)
    last=page.screenshot()
    for i in range(step,step+30):
        (Path(temp)/f"{i:03}.png").write_bytes(last)
    results["chromium"]=browser.version
    browser.close()
    subprocess.run(["ffmpeg","-loglevel","error","-y","-framerate","12","-i",temp+"/%03d.png",
                    "-c:v","libx264","-crf","15","-preset","fast","-pix_fmt","yuv420p","-movflags","+faststart",
                    "-threads","3",str(video)],check=True)
results["video"]=json.loads(subprocess.check_output(["ffprobe","-v","error","-show_entries","stream=width,height,duration,nb_frames,codec_name","-of","json",video]))["streams"][0]
assert int(results["video"]["nb_frames"])==138
(here/"results.json").write_text(json.dumps(results,indent=2)+"\n")
print(results)
