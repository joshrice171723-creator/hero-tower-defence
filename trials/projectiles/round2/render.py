"""Original matched orthographic replay. Run after measure.py."""
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from functools import lru_cache
from collections import defaultdict
from pathlib import Path
from math import sin, cos, pi
import csv, random, sys, subprocess

ROOT=Path(__file__).resolve().parent
W,H=1440,810
TW=676
FPS=30
frames=105
white="#F6F5FF"
dim="#A9BBD3"
mint="#78E6CD"
amber="#FFD182"
red="#FF947B"
dark="#0B1222"
scene=defaultdict(list)
with open(ROOT/"trace.csv") as f:
    for row in csv.DictReader(f):
        scene[row["mode"],row["code"],int(row["index"]),row["arm"]].append(row)
clips=[
    ("moving","hctw",0,"Crossing shield","The shield crosses between ticks. The snapshot misses it and the orb reaches the ground."),
    ("moving","owtw",3,"Early contact","Both register this shield. Sampling its end pose puts the FastCast2 contact 10.72 ms early."),
    ("blocked","owtw",0,"Tall blocker","The stone barrier intercepts both orbs before they reach the moving shield."),
    ("clear","hctw",0,"Clear the low wall","Both orbs pass over the wall. The shield moves out of range and both land at 24 studs."),
    ("visual","hctw",0,"Fire arc","Scenery is ignored. The FastCast2 endpoint follows the same sine lift as the DEV effect."),
    ("visual","owtw",0,"Ice arc","Both effects land together. The cast still issues one empty query on every tick.")
]
@lru_cache(None)
def font(size,style="Bold"):
    family="Mono" if style=="Mono" else "Sans"
    weight="Regular" if style in ("Mono","Regular") else "Bold"
    return ImageFont.truetype(f"/usr/share/fonts/truetype/liberation/Liberation{family}-{weight}.ttf",size)

def label(d,x,y,txt,size=24,color=white,style="Bold",anchor="lm"):
    d.text((x,y),txt,font=font(size,style),fill=color,anchor=anchor)

def dot(d,x,y,r,c,line=None,w=1):
    d.ellipse((x-r,y-r,x+r,y+r),fill=c,outline=line,width=w)

def pos(x,y): return (round(74+23*x),round(262-23*y))

def landscape():
    im=Image.new("RGB",(TW,300))
    d=ImageDraw.Draw(im)
    rng=random.Random(18)
    for y in range(300):
        u=y/300
        d.line((0,y,TW,y),fill=(int(15+50*u),int(26+60*u),int(55+68*u)))
    for _ in range(80):
        dot(d,rng.randrange(TW),rng.randrange(205),rng.choice([.5,1]),"#849ABE")
    for h,c in [(122,"#2B4066"),(163,"#243758"),(205,"#1D304D")]:
        for i in range(-70,TW,67):
            d.polygon([(i-100,260),(i,h+rng.randrange(55)),(i+145,260)],fill=c)
    for x in range(-5,TW,22):
        h=rng.randrange(16,65)
        for j in range(3):
            y=259-h+j*h*.24
            d.polygon([(x,y),(x-6-j*4,y+h*.58),(x+6+j*4,y+h*.58)],fill="#14243D")
    d.rectangle((0,262,TW,300),fill="#0E192C")
    d.line((0,262,TW,262),fill="#8594AE",width=2)
    for k in range(0,25,4):
        x,y=pos(k,0)
        d.line((x,y,x,y+7),fill="#A3B7CE",width=2)
        label(d,x,y+21,str(k),16,dim,"Mono","mm")
    label(d,8,283,"studs",14,dim,"Regular")
    return im

land=landscape()
def draw_tower(d,c):
    x,y=pos(0,4)
    d.polygon([(x-14,y+26),(x+14,y+26),(x+25,261),(x-25,261)],fill="#485575",outline="#8D96B1")
    d.polygon([(x,y+24),(x+14,y+26),(x+25,261),(x,261)],fill="#282F48")
    for j in (0,30,54):
        d.rounded_rectangle((x-21-j*.08,y+28+j,x+21+j*.08,y+34+j),2,fill="#AC936A")
    d.polygon([(x-23,y+2),(x-10,y+17),(x+10,y+17),(x+23,y+2),(x+15,y+27),(x-15,y+27)],fill="#B4A6D1")
    d.polygon([(x,y-14),(x+10,y),(x,y+13),(x-10,y)],fill=c,outline=white)

def shield(d,x):
    x,y=pos(x,0)
    top=pos(0,5.8)[1]
    d.polygon([(x,top),(x+19,top+14),(x+19,y-15),(x,y)],fill="#365675")
    d.line((x,top,x,y),fill="#D1FFE6",width=4)
    for a in range(top+13,y,19):
        d.line((x+4,a,x+14,a-6),fill="#70AEAE",width=2)
    cy=y-68
    d.polygon([(x+19,cy-22),(x+35,cy),(x+19,cy+22),(x+3,cy)],fill="#14283B",outline=mint,width=3)
    dot(d,x+19,cy,5,mint)

def block(d,x,h):
    if not h: return
    x,y=pos(x,h)
    d.rectangle((x,y,x+30,261),fill="#4F4E63")
    for yy in range(y,260,17):
        d.rectangle((x+1,yy,x+29,min(yy+14,261)),fill="#858498",outline="#A5A3B0")
        d.line((x+22,yy,x+22,min(yy+14,261)),fill="#555972",width=4)
    d.line((x,y,x,261),fill=amber,width=3)
    d.rectangle((x,y,x+30,y+4),fill=amber)

@lru_cache(None)
def glow(c):
    im=Image.new("RGBA",(110,110))
    dot(ImageDraw.Draw(im),55,55,19,c)
    return im.filter(ImageFilter.GaussianBlur(13))

def orb(panel,d,x,y,c,age):
    if age<.26:
        panel.paste(glow(c),(x-55,y-55),glow(c))
    if age<0:
        dot(d,x,y,11,c,white,2)
        dot(d,x-2,y-2,6,"#FFFCED")
    elif age<.29:
        u=age/.29
        for a in range(12):
            theta=2*pi*a/12
            r=(26+12*(a%3))*u
            px=x+cos(theta)*r
            py=y+sin(theta)*r+9*u*u
            if py<264: dot(d,px,py,max(1,4*(1-u)),c)
        dot(d,x,y,10+27*u,None,c,2)
    if age>=0:
        dot(d,x,y,6,c,white,2)

def panel(rows,t,code,mode,idx):
    last=rows[-1]
    contact=float(last["contact_s"])
    truth=float(last["true_s"])
    color="#FF904F" if code=="hctw" else "#58D8FF"
    im=land.copy()
    d=ImageDraw.Draw(im)
    draw_tower(d,color)
    block(d,float(last["wall"]),float(last["height"]))
    sx=float(last["shield_x"])+t*float(last["v"])
    if sx<26.1: shield(d,sx)
    x0,y0=pos(30*truth,0)
    u=truth/.8
    height=(4*(1-u)+4*(2.4 if code=="hctw" else .3)*u*(1-u)) if mode!="visual" else 0
    x0,y0=pos(30*truth,height)
    pts=[(0.,0.,4.)]+[(float(r["contact_s"]),float(r["x"]),float(r["y"])) for r in rows]
    path=[]
    for i,(tt,x,y) in enumerate(pts):
        if tt>t:
            old,ax,ay=pts[i-1]
            f=(t-old)/(tt-old)
            path.append(pos(ax+(x-ax)*f,ay+(y-ay)*f))
            break
        path.append(pos(x,y))
    if len(path)>1:
        d.line(path,fill="#8296AC",width=2)
        d.line(path[-5:],fill=color,width=4)
    for px,py in path[::3]: dot(d,px,py,2,white)
    orb(im,d,*path[-1],color,t-contact+max(0,(idx-78)/90))
    if t>=truth-.02:
        dot(d,x0,y0,14,None,amber,3)
        for dx,dy in [(1,0),(-1,0),(0,-1),(0,1)]:
            d.line((x0+dx*12,y0+dy*12,x0+dx*19,y0+dy*19),fill=amber,width=2)
    return im

def frame(j,idx):
    mode,code,case,name,note=clips[j]
    t=min(.8,max(0,(idx-6)/90))
    visual=mode=="visual"
    fire=code=="hctw"
    c="#FFAC74" if fire else "#70DCFF"
    im=Image.new("RGB",(W,H),dark)
    d=ImageDraw.Draw(im)
    label(d,36,36,"HERO TOWER DEFENCE    /    ORB TRIAL     02",21,dim)
    label(d,1404,36,"OFFLINE SIMULATION    •    30 Hz    •    3x SLOW MOTION",21,amber,"Bold","rm")
    label(d,36,94,name,46)
    label(d,1404,96,("VISUAL ONLY" if visual else "COLLISION")+("    /    FIRE" if fire else "    /    ICE"),27,c,"Bold","rm")
    for k in range(6):
        d.rectangle((36+k*229,135,36+k*229+220,139),fill=c if j==k else "#29374F")
    for side,arm in enumerate(("native","fast")):
        x=36+side*692
        rows=scene[mode,code,case,arm]
        last=rows[-1]
        d.rounded_rectangle((x,159,x+TW,605),14,fill="#142138")
        title=(("DEV visual" if visual else "Native Luau") if not side else "FastCast2")
        sub=(("Sine lift" if visual else "Relative sweep") if not side else ("Endpoint + lift" if visual else "End-pose raycast"))
        label(d,x+20,193,title,30)
        label(d,x+TW-20,193,sub,23,dim,"Regular","rm")
        im.paste(panel(rows,t,code,mode,idx),(x,226))
        when=float(last["contact_s"])
        correct=last["truth"]==last["event"]
        error=1000*(when-float(last["true_s"]))
        if t>=when-1e-8:
            action={"shield":"Shield","blocker":"Blocker","ground":"Ground","end":"Landed"}[last["event"]]
            detail=("Missed shield" if not correct else (f"{abs(error):.2f} ms early" if error<-.01 else "On time"))
            label(d,x+19,565,f"{action}   {when*1000:.2f} ms",27)
            label(d,x+TW-20,565,detail,23,red if not correct else (amber if abs(error)>.01 else mint),"Bold","rm")
        else:
            label(d,x+20,565,"In flight" if t else "Ready",26,dim)
            label(d,x+TW-20,565,f"{1000*t:.0f} ms",24,white,"Mono","rm")
    dot(d,49,642,10,None,amber,3)
    tag="Scheduled landing" if visual else "True contact"
    label(d,73,642,f"{tag}   {float(last['true_s'])*1000:.2f} ms",23,amber)
    label(d,1404,642,["Moving shields    48/48 native    •    32/48 FastCast2",
        "Matched shield hits    •    5.85 ms mean absolute error for FastCast2",
        "Blockers    •    48/48 correct on both sides",
        "Ground    •    48/48 correct on both sides",
        "Fire + ice    •    < 0.0000001 stud gap over 48 samples",
        "Fire + ice    •    0 native queries    /    48 FastCast2 queries"][j],23,mint,"Bold","rm")
    d.line((36,675,1404,675),fill="#304158",width=2)
    label(d,36,715,note,26)
    label(d,36,768,"Same view, inputs and clock. Contacts use the orb center. Gold rings mark the reference position.",21,dim,"Regular")
    label(d,1404,768,f"{j+1:02} / 06",22,dim,"Mono","rm")
    return im

if __name__=="__main__":
    if "--check" in sys.argv:
        for i in range(6): frame(i,84).save(ROOT/f"check{i}.png")
    else:
        cmd=["ffmpeg","-v","error","-y","-f","rawvideo","-pix_fmt","rgb24","-s",f"{W}x{H}","-r",str(FPS),"-i","-","-an","-c:v","libx264","-threads","4","-crf","16","-preset","veryfast","-pix_fmt","yuv420p","-movflags","+faststart",str(ROOT/"HTD-FastCast2-round2.mp4")]
        with subprocess.Popen(cmd,stdin=subprocess.PIPE) as proc:
            for j in range(len(clips)):
                for k in range(frames):
                    proc.stdin.write(frame(j,k).tobytes())
            proc.stdin.close()
            assert proc.wait()==0
