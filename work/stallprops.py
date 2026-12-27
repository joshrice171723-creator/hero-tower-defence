def props(duel):
    import math
    pi=math.pi
    gold,brass,wood,paper,ink='FFBF46','BA7028','65311F','FFE5A4','92431F'
    silk='7621AE' if duel else 'C52324'
    def scroll(x,y,z,length,r):
        axis=(0,pi/2,.16)
        cyl('Vellum',(x,y,z),r,length,paper,axis)
        cyl('Silk binding',(x,y,z),r*1.08,.16,silk,axis)
        for i,c in enumerate((brass,paper,wood)):
            d=length/2+.006*(i+1)
            cyl('Rolled edge',(x-d*.987,y-d*.159,z),r*(.87-.25*i),.013,c,axis)
    for j in range(3):
        scroll(4.38,(-2.03,-1.45,-1.74)[j],4.21+(.48 if j==2 else 0),1.93,.265)
    cyl('Wax seal',(4.36,-2.02,4.66),.19,.12,silk,(pi/2,0,0))
    cyl('Stamped star',(4.36,-2.091,4.66),.102,.03,gold,(pi/2,0,0),4)
    box('Supply shelf',(-3.76,3.39,6.18),(2.5,.84,.16),wood)
    for s in [-1,1]:
        beam('Shelf bracket',(-3.76+s*.86,3.72,5.6),(-3.76+s*.86,3.12,6.1),.072,brass)
    for j in range(2):
        scroll(-3.77,3.32,6.46+j*.39,1.97-j*.35,.199)
    if duel:
        # Sketchbook tilted toward the player. All marks lie on the page plane.
        a=.82
        co,si=math.cos(a),math.sin(a)
        def page(x,v,h):
            return (-2.96+x,-2.23+v*co-h*si,4.06+v*si+h*co)
        box('Leather folio',page(0,.95,0),(3.3,1.98,.18),wood,.05,(a,0,0))
        beam('Spine',page(0,-.04,.13),page(0,1.95,.13),.095,brass)
        for s in (-1,1):
            x=.78*s
            box('Gilt page edge',page(x,.95,.14),(1.47,1.83,.14),gold,.032,(a,0,0))
            box('Illuminated leaf',page(x,.95,.221),(1.43,1.79,.05),paper,.018,(a,0,0))
            for v,w in ((.21,1.24),(.31,.84),(1.46,1.13),(1.56,.89),(1.67,1.06)):
                box('Inscription',page(x,v,.252),(w,.032,.012),ink,.004,(a,0,0))
            for k in [-1,1]:
                box('Margin',page(x+.61*k,.95,.252),(.023,1.48,.014),brass,.002,(a,0,0))
            def mark(u,v):
                return page(x+s*u,v,.262)
            cyl('Portrait',mark(0,1.18),.119,.021,ink,(a,0,0),8)
            for u,v,p,q,w in [(0,1.06,.08,.76,.094),(.08,.76,.36,.43,.05),(.08,.76,-.28,.48,.06),(.02,1,.29,.85,.055),(0,1,-.26,.91,.058),(-.2,.79,-.43,1.32,.032)]:
                beam('Duelist',mark(u,v),mark(p,q),w,ink)
        for z,r,h,c in [(4.01,.29,.12,brass),(4.19,.25,.26,gold),(4.36,.16,.13,wood),(4.44,.21,.07,gold)]:
            cyl('Inkwell',(-4.96,-1.91,z),r,h,c)
        poly('Swan quill',[(x,-1.94,z) for x,z in [(-4.99,4.6),(-5.21,4.83),(-5.37,5.19),(-5.27,5.15),(-5.45,5.36),(-5.53,5.86),(-5.25,5.68),(-5.04,5.36),(-5.12,5.32),(-5.0,5.22)]],.055,'FFF4E0')
        beam('Quill shaft',(-4.94,-1.96,4.43),(-5.49,-1.96,5.79),.024,'DFC498')
        box('Armoury rail',(3.64,3.67,5.91),(2.74,.25,.23),wood)
        for j in range(3):
            x=2.73+j*.88
            z=6.17-.18*j
            poly('Blade',[(x+u,3.37,z+v) for u,v in [(-.139,0),(-.139,-1.85),(0,-2.3),(.139,-1.85),(.139,0)]],.14,'D7E7FF')
            beam('Fuller',(x,3.348,z-.1),(x,3.348,z-1.97),.028,'7187AB')
            box('Quillon',(x,3.42,z),(.78,.25,.115),gold)
            cyl('Grip',(x,3.42,z+.42),.085,.74,silk)
            for k in [0,1,2]:
                cyl('Wire wrap',(x,3.42,z+.24+k*.16),.092,.036,gold)
            box('Pommel',(x,3.42,z+.84),(.22,.21,.22),gold,.025,(0,.785,0))
            cyl('Guard stone',(x,3.25,z),.113,.088,silk,(pi/2,0,0),6)
    else:
        box('War table',(-3.35,-1.56,4.046),(4.25,1.83,.19),'648047',.083)
        route=[(-5.35,-1.78),(-4.6,-1.97),(-3.88,-1.55),(-3.45,-1.78),(-3.1,-2.17),(-2.67,-1.78),(-2.39,-1.34),(-1.35,-1.14)]
        for j,((x,y),(u,v)) in enumerate(zip(route,route[1:])):
            box('Trade road',((x+u)/2,(y+v)/2,4.147+j*.001),(math.hypot(u-x,v-y)+.085,.148,.016),'F5D581',.007,(0,0,math.atan2(v-y,u-x)))
        for x,y,h in [(-4.54,-1.27,.84),(-3.03,-1.08,1.19),(-1.94,-1.94,.73)]:
            z=4.14+h
            cyl('Limestone keep',(x,y,4.14+h/2),.265,h,'D0BCA9',n=10)
            cyl('Battlement',(x,y,z),.32,.15,'E8D8BA',n=10)
            box('Gateway',(x,y-.258,4.33),(.136,.044,.37),'493134')
            box('Window',(x,y-.26,z-.2),(.071,.035,.131),'493134')
            for j in range(5):
                a=j*pi*.4
                box('Merlon',(x+.242*math.cos(a),y+.242*math.sin(a),z+.126),(.129,.166,.165),'EDD6B6',.01,(0,0,a))
            beam('Standard',(x,y,z),(x,y,z+.71),.022,gold)
            poly('Pennant',[(x+u,y,z+v) for u,v in [(0,.69),(.51,.6),(.36,.49),(.56,.36),(0,.42)]],.032,'E82727')
        for j,(x,y) in enumerate([(-5.23,-1.1),(-5,-1.43),(-4.08,-.96),(-3.63,-1.12),(-4.14,-2.11),(-2.35,-.95),(-1.53,-1.62),(-1.37,-2.14)]):
            for k in range(2):
                w=.155-k*.036
                z=4.14+k*.186
                poly('Alpine fir',[(x-w,y,z),(x+w,y,z),(x,y,z+.35+.07*(j%3))],.104,('245541','47905C')[k])
        box('Old chart',(3.62,3.58,5.91),(2.66,.062,2.39),'E6B970')
        for s in [-1,1]:
            cyl('Chart roller',(3.62,3.55,5.91+s*1.17),.066,2.79,brass,(0,pi/2,0))
        for x,z in [(2.81,6.1),(3.23,6.28),(4.45,5.16)]:
            for s in [-1,1]:
                beam('Mountain',(x+.33*s,3.528,z),(x,3.528,z+.41),.025,ink)
        path=[(2.45,5.12),(3.36,5.25),(3,5.66),(4,6.02),(3.82,6.45),(4.65,6.76)]
        for (x,z),(u,v) in zip(path,path[1:]):
            beam('River',(x,3.522,z),(u,3.522,v),.036,'687878')
        for s in [-1,1]:
            beam('Treasure',(4.37+s*.13,3.49,6.48),(4.37-s*.13,3.49,6.78),.042,silk)
