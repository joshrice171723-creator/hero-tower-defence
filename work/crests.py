import math

def shield(duel,x,y,z,scale):
    """Scale 1 gives a 4.4 x 5.1 shield. y is the back of the relief."""
    def pt(a,b,d):
        return (x+a*scale,y-d*scale,z+b*scale)
    def face(name,coords,d,color,thick=.045):
        area=sum(a*v-b*u for (a,b),(u,v) in zip(coords,coords[1:]+coords[:1]))
        if area<0: coords=coords[::-1]
        poly(name,[pt(a,b,d) for a,b in coords],thick*scale,color)
    outline=[(0,2.55),(.75,2.13),(1.55,1.77),(2.2,1.56),(2.14,.23),(2.01,-.64),(1.78,-1.08),(1.34,-1.53),(.72,-2.02),(0,-2.55)]
    outline+=[(-a,b) for a,b in outline[-2:0:-1]]
    for f,d,c,t in [(1,.19,'824018',.19),(.985,.24,'D38A31',.07),(.945,.28,'FFDB78',.05),(.905,.31,'E39B3C',.04),(.865,.34,'793515',.04),(.837,.36,'300C50' if duel else '721F21',.03)]:
        face('Armorial rim',[(a*f,b*f) for a,b in outline],d,c,t)
    if duel:
        # Two concentric rings of cuts meet at a raised central point.
        cut=[(0,2.03),(.92,1.58),(1.75,1.24),(1.65,.11),(1.44,-.63),(.79,-1.37),(0,-2.07)]
        cut+=[(-a,b) for a,b in cut[-2:0:-1]]
        inner=[(a*.56,b*.56+.14) for a,b in cut]
        rim=['CF66FA','F6BCFF','A73DE6','7116B7','BD36EE','8516DB','C038FF','6013AE','8927D3','4F0E98','7611AE','AE38F5']
        mid=['FFCCFF','DF79FF','9C24DC','500886','9812E1','DA49FF','8E1AE5','A52FEB','560899','381073','6514BB','A341EB']
        core=['E497FF','F9CBFF','C25AF5','8F18CA','6504AA','AB2BEE','6818BE','500C91','801ED0','5A10A2','9F36DE','B754F3']
        for i in range(len(cut)):
            j=(i+1)%len(cut)
            a,b=pt(*cut[i],.38),pt(*cut[j],.38)
            c,d=pt(*inner[i],.56),pt(*inner[j],.56)
            for tri,col in [([a,c,b],rim[i]),([b,c,d],mid[i]),([c,pt(0,.2,.72),d],core[i])]:
                poly('Amethyst facet',tri,.035*scale,col)
        return
    # Laurel leaves with a bright folded edge.
    for side in (-1,1):
        last=(-.29,-1.72)
        for k in range(10):
            angle=k*.184
            a,b=1.34*math.sin(angle),.04-1.59*math.cos(angle)
            beam('Laurel stem',pt(side*last[0],last[1],.43),pt(side*a,b,.43),.038*scale,'E7A33C')
            last=(a,b)
            if k==0: continue
            for sign in (1,-1):
                if k==9 and sign<0: continue
                rot=angle-sign*.65
                dx,dz=math.cos(rot),math.sin(rot)
                def leaf(u,v):
                    return (side*(a+u*dx-v*dz),b+u*dz+v*dx)
                face('Laurel', [leaf(0,0),leaf(.14,.092),leaf(.29,.087),leaf(.48,0),leaf(.26,-.09),leaf(.14,-.07)],.48,'D78A2E')
                face('Laurel fold',[leaf(0,0),leaf(.14,.092),leaf(.29,.087),leaf(.48,0)],.5,'FFDB79',.024)
    tower=[(-.71,-.9),(-.58,.35),(.58,.35),(.71,-.9),(.23,-.9),(.22,-.32),(.16,-.18),(0,-.08),(-.16,-.18),(-.22,-.32),(-.23,-.9)]
    crown=[(-.72,.38),(-.72,.88),(-.47,.88),(-.47,.69),(-.12,.69),(-.12,.88),(.12,.88),(.12,.69),(.47,.69),(.47,.88),(.72,.88),(.72,.38)]
    for outline in (tower,crown):
        face('Tower shadow',[(a+.04,b-.055) for a,b in outline],.48,'9E511D',.12)
        face('Royal keep',outline,.54,'FFD576',.075)
    face('Sunlit stone',[(-.71,-.9),(-.58,.35),(-.43,.35),(-.55,-.9)],.565,'FFEDAB',.03)
    face('Roof',[(-.25,.88),(0,1.29),(.25,.88)],.51,'F7B946',.09)
    beam('Pennant staff',pt(0,1.11,.51),pt(0,1.76,.51),.041*scale,'FFDF89')
    face('Swallowtail',[(.035,1.71),(.38,1.67),(.62,1.54),(.88,1.55),(.67,1.4),(.9,1.22),(.58,1.24),(.33,1.34),(.035,1.35)],.52,'FFBE4E',.075)
    for a in (-.37,0,.37):
        face('Arrowslit',[(a-.031,.08),(a,.21),(a+.031,.08),(a+.031,.015),(a-.031,.015)],.57,'984E22',.035)

def crest(duel):
    if not duel:
        shield(False,0,-3.7,13.6,1.05)
        return
    for sign in (-1,1):
        back=-3.7-(.145 if sign==1 else 0)
        def pos(u,v,d=0):
            return (sign*(1.8+.7071*(u-v)),back-d,14.52+.7071*(u+v))
        def plate(name,points,depth,color,thickness=.07):
            if sign<0: points=points[::-1]
            poly(name,[pos(a,b,depth) for a,b in points],thickness,color)
        plate('Longsword',[(-5.55,0),(-4.89,-.32),(0,-.32),(0,.32),(-4.89,.32)],.07,'747594')
        plate('Blade light',[(-5.55,0),(-4.89,-.3),(0,-.3),(0,0)],.09,'FAF6FF',.026)
        plate('Blade steel',[(-5.55,0),(0,0),(0,.29),(-4.89,.29)],.09,'B3BAD8',.026)
        plate('Blade ridge',[(-5.55,0),(-4.86,-.035),(0,-.035),(0,.035),(-4.86,.035)],.11,'FFFFFF',.025)
        beam('Plum leather',pos(0,0,.08),pos(1.56,0,.08),.184,'421451')
        for i in range(7):
            u=.23+i*.189
            beam('Grip binding',pos(u,0,.08),pos(u+.055,0,.08),.199,'915399' if 0<i<6 else 'F9C253')
        guard=[(-.19,-.9),(.12,-.92),(.21,-.77),(.11,-.65),(.165,-.22),(.31,0),(.165,.22),(.11,.65),(.21,.77),(.12,.92),(-.19,.9),(-.08,.68),(-.15,.24),(-.43,0),(-.15,-.24),(-.08,-.68)]
        plate('Wing guard',guard,.23,'BC6E25',.24)
        plate('Guard filigree',[(a*.76,b*.95) for a,b in guard],.27,'FFDC80')
        for u,r in [(0,.21),(1.62,.38)]:
            for f,d,c in [(1,.29,'D18D30'),(.84,.32,'FFE38B'),(.56,.35,'74289C')]:
                plate('Pommel',[(u-r*f,0),(u,-r*f),(u+r*f,0),(u,r*f)],d,c,.07)
            plate('Pommel glint',[(u,0),(u+r*.55,0),(u,r*.55)],.37,'EAA1FF',.025)
    shield(True,0,-4.21,13.03,.769)
    for r,d,c in [(.58,-4.04,'A5611D'),(.52,-4.1,'FFCF69'),(.29,-4.15,'732395')]:
        poly('Crown jewel',[(-r,d,15.52),(0,d,15.52-r),(r,d,15.52),(0,d,15.52+r)],.09,c)
