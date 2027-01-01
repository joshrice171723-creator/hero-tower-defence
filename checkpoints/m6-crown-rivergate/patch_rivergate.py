from pathlib import Path
import math
root=Path(__file__).parent
def edit(name,fn):
 p=next(root.glob(name+'-*.luau'));p.write_text(fn(p.read_text()))
def rep(s,a,b):
 assert s.count(a)==1,(a,s.count(a));return s.replace(a,b)
rows=[]
for ln in Path('arena-v2-concept-pack/source/proposed_footprints_v3.txt').read_text().splitlines():
 if ln.startswith('#'):continue
 fid,_,spawns,surfaces,zones=ln.split('|');fid=int(fid)
 if not 23<=fid<=27:continue
 ss=[]
 for i,seg in enumerate(surfaces.split(';'),1):
  k,a,b,c,d=seg.split();assert k in ('S','O','R')
  ss.append((i,a,b,c,d,k))
 pts=[list(map(float,p.strip().split(','))) for p in spawns.split(';')]
 spawn=[]
 for x,y in pts:
  matches=[float(c)+(float(d)-float(c))*(x-float(a))/(float(b)-float(a)) for i,a,b,c,d,k in ss if float(a)<=x<=float(b)]
  ground=min(matches,key=lambda h:abs(h-y));assert abs(ground-y)<3
  spawn.append('{%g,%g}'%(x,ground+3))
 hx=max(80,math.ceil((max(max(abs(float(a)),abs(float(b))) for i,a,b,c,d,k in ss)+8)/4)*4)
 hy=max(45,math.ceil((max(max(abs(float(c)),abs(float(d))) for i,a,b,c,d,k in ss)+9)/4)*4)
 hx=max(hx,math.ceil(hy*16/9/4)*4);hy=hx*9/16
 ceiling=max(36,max(max(float(c),float(d)) for i,a,b,c,d,k in ss)+21)
 low=min(min(float(c),float(d)) for i,a,b,c,d,k in ss)
 segments=','.join('{id=%d,a=%s,b=%s,c=%s,d=%s,kind="%s",amp=0,period=0,phase=0}'%(i,a,b,c,d,'stable' if k=='S' else 'oneWay') for i,a,b,c,d,k in ss)
 channels,controls=[],[]
 for z in zones.split(';'):
  k,*rest=z.split(); a,b,c,d=list(map(float,rest[-4:]))
  if k=='Z':
   if fid==27:
    channels += [(-47,-4,c,d,1),(4,47,c,d,2)]
   else: channels.append((a,b,c,d,len(channels)+1))
  elif k=='C': controls.append(((a+b)/2,(c+d)/2,len(controls)+1))
 flow=','.join('{a=%g,b=%g,c=%g,d=%g,id=%d}'%x for x in channels)
 valve=','.join('{x=%g,y=%g,id=%d,r=4}'%x for x in controls)
 rows.append('[%d]={id=%d,segments={%s},spawns={%s},viewHalfX=%g,viewHalfY=%g,blastX=%g,blastDown=%g,blastUp=%g,jumpCeiling=%g,mechanic="water",channels={%s},controls={%s}}'%(fid,fid,segments,','.join(spawn),hx,hy,hx+32,min(-68,low-26),max(65,ceiling+29),ceiling,flow,valve))
def stage(s):
 # extend the existing immutable registry, no new module.
 s=rep(s,'local pilotLayouts=freezeTree({','local pilotLayouts=freezeTree({'+','.join(rows)+',')
 s=rep(s,'f.covers={}\n        for _,z','''if v3.channels then
            f.channels,f.waterValves={},{}
            for _,z in v3.channels do
                local vx,vy=0,0
                if id==23 then vx=13
                elseif id==24 then
                    local selected=m.waterBranch or 1
                    local before=m.waterPrevious or selected
                    if m.waterReady and t<m.waterReady then selected=before end
                    vx=if z.id==selected then (if z.id==1 then -20 else 20) else 0
                elseif id==25 then vx=if z.id==1 then 21 else -4
                elseif id==26 then vy=-42
                elseif id==27 then
                    -- Signed pressure decays smoothly to neutral without
                    -- storing a second mutable time source.
                    local pressure=(m.waterPressure or 0)*math.exp(-math.max(0,t-(m.waterChanged or t))/6)
                    vx=(if z.id==1 then -1 else 1)*(12+(if z.id==1 then pressure else -pressure))
                end
                table.insert(f.channels,{id=z.id,a=z.a,b=z.b,c=z.c,d=z.d,vx=vx,vy=vy})
            end
            for _,z in v3.controls do
                table.insert(f.waterValves,{id=z.id,x=z.x,y=z.y,r=z.r,ready=t>=(m.waterLock or 0),pending=m.waterReady and t<m.waterReady})
            end
        end
        f.covers={}
        for _,z''')
 s=rep(s,'[22]="Breach barricades to open a shortcut"','[22]="Breach barricades to open a shortcut",[23]="Ride the shallow ford current; dry banks are safe",[24]="Strike the upper valve to redirect flow",[25]="Fast outer current; sheltered inner eddy",[26]="The marked waterfall pulls airborne fighters down",[27]="Strike either valve to redistribute basin pressure"')
 return s
edit('RingStage',stage)
def mechanics(s):
 a='    -- Crown Meadow: persistent local cover.'
 block="""    -- Rivergate channels are local stage velocities; no global wind.
    -- Only grounded fighters in shallow channels receive horizontal flow.
    -- The waterfall affects airborne bodies inside its marked rectangle.
    function Rules.current(frame,p)
        local vx,vy=0,0
        if not frame or not frame.channels then return vx,vy end
        for _,z in frame.channels do
            if p.x<z.a or p.x>z.b or p.y<z.c-.2 or p.y>z.d then continue end
            if p.ground then vx+=z.vx else vy+=z.vy end
        end
        return vx,vy
    end
    local function operateValve(s,p,z)
        local m=s.ringMap
        if s.time<(m.waterLock or 0) then return end
        m.waterLock=s.time+2.5
        if s.id==24 then
            m.waterPrevious=m.waterBranch or 1
            m.waterBranch=3-m.waterPrevious
            m.waterReady=s.time+.45
        else
            m.waterPressure=if z.id==1 then 10 else -10
            m.waterChanged=s.time
        end
        mark(s,p,"regionValve",z,z.id)
    end

"""
 s=rep(s,a,block+a)
 s=rep(s,'if f.covers and not ranged then','''if f.waterValves then
                for _,z in f.waterValves do
                    if z.ready and touches(z,z.r) then operateValve(s,p,z);break end
                end
            end
            if f.covers and not ranged then''')
 return s
edit('RingMechanics',mechanics)
def eng(s):
 s=rep(s,'local target = x*(ground and RUN or AIR)*scale','local target = x*(ground and RUN or AIR)*scale\n            local current=Rules.current(frame,p)\n            if ground then target+=current end')
 s=rep(s,'local g = Engine.fallGravity(p)\n        local terminal=','local g = Engine.fallGravity(p)\n        local _,verticalCurrent=Rules.current(frame,p)\n        p.vy+=verticalCurrent*DT\n        local terminal=')
 return s
edit('RingEngine',eng)
def view(s):
 s=rep(s,'local halfX,halfY=80,45','''local currents,valves={},{}
    if id>=23 and id<=27 then
        for i=1,2 do
            local c=frame("WaterFlow"..i,rgb(45,174,208),5)
            c.BackgroundTransparency=.76;c.Visible=false
            local arrow=Instance.new("TextLabel")
            arrow.BackgroundTransparency=1;arrow.Size=UDim2.fromScale(1,1)
            arrow.TextColor3=rgb(173,244,255);arrow.TextStrokeTransparency=.5
            arrow.Font=Enum.Font.GothamBold;arrow.TextScaled=true
            arrow.Parent=c
            local cap=Instance.new("UITextSizeConstraint");cap.MaxTextSize=32;cap.Parent=arrow
            currents[i]={root=c,arrow=arrow}
            local v=frame("SluiceControl"..i,rgb(155,100,38),8)
            v.Visible=false
            local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(1,0);corner.Parent=v
            local edge=Instance.new("UIStroke");edge.Color=rgb(244,220,137);edge.Thickness=3;edge.Parent=v
            local text=Instance.new("TextLabel");text.BackgroundTransparency=1;text.Size=UDim2.fromScale(1,1)
            text.TextScaled=true;text.Font=Enum.Font.GothamBold;text.TextColor3=rgb(255,243,186);text.Parent=v
            valves[i]={root=v,text=text}
        end
    end
    local halfX,halfY=80,45''')
 s=rep(s,'lava.Visible=f.lavaY~=nil','''for _,v in currents do v.root.Visible=false end
        for _,v in valves do v.root.Visible=false end
        for _,z in f.channels or {} do
            local c=currents[z.id]
            if c then
                c.root.Visible=true
                c.root.Position=UDim2.fromOffset(px(z.a),py(z.d))
                c.root.Size=UDim2.fromOffset(px(z.b)-px(z.a),py(z.c)-py(z.d))
                c.root.BackgroundTransparency=if z.vx==0 and z.vy==0 then .92 else .75
                c.arrow.Text=if z.vy<0 then "▼   ▼   ▼" elseif z.vx>0 then "»   »   »" elseif z.vx<0 then "«   «   «" else "·   ·   ·"
            end
        end
        for _,z in f.waterValves or {} do
            local v=valves[z.id]
            if v then
                v.root.Visible=true
                local size=px(z.r*2)-px(0)
                v.root.Size=UDim2.fromOffset(size,size)
                v.root.Position=UDim2.fromOffset(px(z.x)-size/2,py(z.y)-size/2)
                v.text.Text=if z.pending then "TURN" elseif z.ready then "VALVE" else "WAIT"
            end
        end
        lava.Visible=f.lavaY~=nil''')
 return s
edit('RingView',view)
