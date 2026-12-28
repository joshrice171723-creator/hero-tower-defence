"""Matched one-pixel-per-unit crops from the recorded Luau view data."""
from pathlib import Path
from statistics import median
import csv
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
trays, boxes, checks = {}, {}, {}
times = {k: [] for k in ("fixed","diff","fusion")}
for row in csv.reader((HERE/"results.tsv").read_text().splitlines(),delimiter="\t"):
    kind,mode,device,*data = row
    key = (mode,device)
    if kind=="tray":
        trays[key] = list(map(int,data))
        boxes[key] = []
    elif kind=="box":
        boxes[key].append((data[0],*map(int,data[1:5]),data[-1]))
    elif kind=="check":
        checks[key] = int(data[0])
    elif kind=="us/frame":
        times[mode].append(float(data[0]))

for name,t in times.items():
    print(name, "median, min, max (us/frame)", *(round(x,3) for x in (median(t),min(t),max(t))))

def font(size):
    return ImageFont.truetype("DejaVuSans-Bold.ttf",size)

def caption(d,xy,text,size,color="#ecf3fe",anchor="mm"):
    d.text(xy,text,font=font(size),fill=color,anchor=anchor)

def capture(key):
    w,h,x,y,width=trays[key]
    picture=Image.new("RGB",(w,h),"#162635")
    d=ImageDraw.Draw(picture)
    for z in range(h-200,h,20):
        d.line((0,z,w,z),fill="#1c3040")
    if key[1]!="desktop":
        scale=max(.82,min(w/760,(h-204)/138,1.3))
        for dx,dy,bw,bh in [(15,-113,108,108),(-95,-80,83,74),(-177,-61,75,55),(-177,-122,75,55),(-92,-138,77,52)]:
            x0=(w if dx<0 else 0)+round(dx*scale)
            y0=h-102+round(dy*scale)
            d.rounded_rectangle((x0,y0,x0+round(bw*scale)-1,y0+max(44,round(bh*scale))-1),12,fill="#203747",outline="#4a6274")
    d.rounded_rectangle((x,y,x+width-1,y+95),6,fill="#0b1928",outline="#648aa2")
    for name,l,t,bw,bh,value in boxes[key]:
        bounds=(l,t,l+bw-1,t+bh-1)
        cx,cy=l+bw//2,t+bh//2
        if name in ("HP","MP"):
            d.rounded_rectangle(bounds,4,fill="#040a13",outline="#b0e5ff")
            color="#1e8e75" if name=="HP" else "#2768cb"
            d.rounded_rectangle((l+2,t+2,l+1+int(value)*108/100,t+31),2,fill=color)
            for i in range(1,10):
                d.line((l+2+10.8*i,t+2,l+2+10.8*i,t+31),fill="#10304b")
            msg=f"{name} {value}/100"
            assert font(14).getlength(msg)<=108
            d.text((cx,cy),msg,font=font(14),anchor="mm",fill="white",stroke_width=1,stroke_fill="#060e19")
        elif name=="Team":
            d.rounded_rectangle(bounds,8,fill="#392211",outline="#648aa2")
            caption(d,(cx,cy),"Team",12,"#fff4b9")
        else:
            skill=name.isalpha()
            d.rounded_rectangle(bounds,6,fill="#294559" if skill else "#192e41",outline="#ffbf48" if skill else "#648aa2")
            d.line((l+5,t+2,l+38,t+2),fill="#597487")
            if value!="_":
                d.rounded_rectangle((l+1,t+1,l+42,t+42),5,fill="#0d1b29")
                caption(d,(cx,t+14),value,14,"#f0c97f")
            caption(d,(cx,t+32),name,14)
    return picture.crop((w//2-240,h-184,w//2+240,h))

sheet=Image.new("RGB",(1040,1278),"#080f1a")
d=ImageDraw.Draw(sheet)
caption(d,(28,30),"DuelKit   /   Matched layout study",25,anchor="lm")
caption(d,(28,63),"Synthetic frames    •    1:1 bottom crops    •    Black marks offscreen space    •    Outlines show lower touch controls",14,"#9fb4cb","lm")
caption(d,(28,104),"A    Fixed strip at scroll origin",17,"#e3eaf3","lm")
caption(d,(532,104),"B    Responsive strip with Fusion",17,"#85e8d3","lm")
for i,device in enumerate(("desktop","tablet","landscape","portrait","small")):
    y=132+224*i
    w,h,*_=trays["fixed",device]
    for x,mode in ((28,"fixed"),(532,"fusion")):
        key=(mode,device)
        caption(d,(x,y+7),f"{device.title()}   {w} × {h} px",14,"#b7cce4","lm")
        caption(d,(x+480,y+7),f"{checks[key]}/13 fully visible",14,"#ffc478" if checks[key]<13 else "#85e8d3","rm")
        img=capture(key)
        if mode=="fusion":
            assert img.tobytes()==capture(("diff",device)).tobytes()
            if w>=440:
                assert img.tobytes()==capture(("fixed",device)).tobytes()
        sheet.paste(img,(x,y+24))
caption(d,(28,1256),"Offline projection of Luau output. Plain Luau reflow matches B. Slot letters and numbers replace art. No Studio capture.",13,"#9fb4cb","lm")
sheet.save(HERE/"matched.png")
