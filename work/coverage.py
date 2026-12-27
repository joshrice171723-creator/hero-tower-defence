from towers import BATTERIES
import json,math
def patch(data):
    final=[]
    for code,t,_,_,x,y in BATTERIES:
        a,b=x,y
        if x in (-448,2112):
            mid=round(-4208-(x+4272)*32/8064) if t==1 else 1392
            ys=sorted(v for k,z,_,_,u,v in BATTERIES if z==t and u==x)
            dy=([-528,-352,-176,0,176,352,528] if x==-448 else [-480,-304,-128,128,304,480])[ys.index(y)]
            b=mid+dy
            dist=abs(dy)+145
        elif abs(y-(-2112 if t==1 else -512))<=128:
            a={2944:3264,3200:3456,3776:3792,4352:4128,4608:4320}[x]
            dist=abs(a-3792)+144
        else:
            s=-1 if t==1 else 1
            off={4224:-144,4352:0,4480:144}[x]
            a,b=3792+240+off,(-4240 if t==1 else 1392)+s*(240-off)
            dist=math.hypot(a-3792,b-(-4240 if t==1 else 1392))+144*math.sqrt(2)
        if code!='h00M':assert dist<800
        row=lambda x,y:f'{{"{code}",{t},{x},{y},270,"unit"}}'.encode()
        assert data.count(row(x,y))==1
        data=data.replace(row(x,y),row(a,b))
        final.append([code,t,a,b])
    assert len(set((x,y) for _,_,x,y in final))==44
    open('work/towers/final.json','w').write(json.dumps(final))
    return data
