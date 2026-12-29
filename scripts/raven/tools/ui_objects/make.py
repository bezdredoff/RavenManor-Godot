"""Models and renders the twelve interface objects (hammer, lantern, ...).

Needs the Blender module (`pip install bpy`). Then:
  python make.py OUT_DIR 512 hammer lantern ...   renders raw pictures
  python post.py OUT_DIR hammer lantern ...       grades them into assets/raven/ui/objects
"""
import os,sys; HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
from lib import *; import lib
def T(**k): pass
def hammer():
    def h():
        lathe([(0,-1.12),(.10,-1.12),(.135,-1.05),(.12,-.9),(.085,-.6),(.075,-.1),(.09,.45),(.1,.95),(0,.95)],lib.WOOD)
        for z in(-.86,-.78): tor((0,0,z),.115,.022,lib.BRASS)
        cyl((0,0,.62),.27,.62,lib.STEEL,(0,rad(90),0),.05)
        for s in(-1,1):
            cyl((s*.36,0,.62),.225,.14,lib.IRON,(0,rad(90),0),.02); cyl((s*.53,0,.62),.32,.24,lib.STEEL,(0,rad(90),0),.055)
        cyl((0,-.0,.62),.285,.16,lib.IRON,(0,rad(90),0),.02); ball((0,-.27,.62),.1,lib.RED,(1,.6,1)); tor((0,-.27,.62),.105,.024,lib.BRASS,(rad(90),0,0))
        cyl((0,0,.95),.12,.1,lib.IRON,bev=.03)
    group(h,(rad(8),rad(38),rad(-14)),(-.08,0,-.02),1.12)
def lantern():
    def h():
        lathe([(0,-1.02),(.5,-1.02),(.54,-.96),(.5,-.88),(.42,-.84),(.40,-.76),(0,-.76)],lib.IRON)
        lathe([(.33,-.76),(.43,-.55),(.45,-.2),(.40,.1),(.31,.3)],lib.GLASS); 
        lathe([(0,.62),(.1,.60),(.16,.5),(.38,.36),(.44,.29),(.38,.26),(0,.26)],lib.IRON)
        cyl((0,0,-.6),.15,.36,lib.WAX,bev=.04); flame((0,0,-.4),1.25)
        for i in range(6):
            a=pi/6+i*pi/3; tube([(cos(a)*r,sin(a)*r,z) for r,z in((.41,-.8),(.47,-.5),(.49,-.2),(.44,.1),(.36,.3))],.026,lib.IRON)
        tor((0,0,-.24),.485,.02,lib.BRASS); tor((0,0,.74),.13,.03,lib.BRASS,(rad(90),0,0))
        tube([(-.42,0,.3),(-.56,0,.7),(-.3,0,1.08),(0,0,1.16),(.3,0,1.08),(.56,0,.7),(.42,0,.3)],.03,lib.IRON)
    group(h,(0,0,rad(8)),(0,0,-.06),1.08)
def shuffle():
    def arc(a0,mat,edge):
        R=.70;n=36;span=rad(134);W=lambda t:.035+.15*t**.8
        for dy,k,mt,bv in((0,1.0,edge,.05),(-.10,.62,mat,.05)):
            out=[((R+W(i/n)*k)*cos(a0+span*i/n),(R+W(i/n)*k)*sin(a0+span*i/n)) for i in range(n+1)]; inn=[((R-W(i/n)*k)*cos(a0+span*i/n),(R-W(i/n)*k)*sin(a0+span*i/n)) for i in range(n,-1,-1)]
            e=a0+span; q=.40*k; tip=(R*cos(e+.62*k),R*sin(e+.62*k)); d=.06*(1-k)
            flat(out+[((R+q)*cos(e+d),(R+q)*sin(e+d)),tip,((R-q)*cos(e+d),(R-q)*sin(e+d))]+inn,.16,mt,(0,dy,0),bev=bv)
    def h():
        arc(rad(4),lib.TEAL,lib.IRON); arc(rad(184),lib.RED,lib.IRON)
    group(h,(rad(-8),0,rad(14)),sc=1.16)
def gearpts(R,r,n,w=.5):
    p=[]
    for i in range(n):
        a=2*pi*i/n;s=2*pi/n
        for t,q in((-.30,r),(-.17,R),(.17,R),(.30,r)): p.append((q*cos(a+t*s),q*sin(a+t*s)))
        for j in range(1,3): b=a+(.30+.4*j/3)*s; p.append((r*cos(b),r*sin(b)))
    return p
def circ(r,n=48,c=(0,0)): return [(c[0]+r*cos(-2*pi*i/n),c[1]+r*sin(-2*pi*i/n)) for i in range(n)]
def settings():
    def h():
        holes=[]
        for i in range(5):
            a=2*pi*i/5+.3; holes.append(circ(.155,24,(.42*cos(a),.42*sin(a))))
        flat(gearpts(.88,.70,10),.2,lib.STEEL,(-.2,0,.14),bev=.035,holes=holes)
        cyl((-.2,-.16,.14),.21,.12,lib.IRON,(rad(90),0,0),.03); ball((-.2,-.24,.14),.13,lib.RED,(1,.6,1)); tor((-.2,-.22,.14),.135,.026,lib.BRASS,(rad(90),0,0))
        flat(gearpts(.50,.36,9),.2,lib.BRASS,(.72,-.12,-.66),bev=.03,holes=[circ(.13)]); tor((.72,-.24,-.66),.16,.03,lib.IRON,(rad(90),0,0))
    group(h,(rad(-10),0,rad(16)),(-.04,0,.06),1.02)
def gem(loc,mat,r=.27):
    bpy.ops.mesh.primitive_cone_add(vertices=8,radius1=r,radius2=r*.62,depth=.13,location=(loc[0],loc[1],loc[2]+.05),rotation=(0,0,pi/8)); fin(act(),mat,.018,False)
def levels():
    def h():
        box((0,0,0),(1.86,1.86,.2),lib.DARKWOOD,.09)
        for s in(-1,1): box((s*.86,0,.13),(.16,1.86,.14),lib.WOOD,.05); box((0,s*.86,.13),(1.86,.16,.14),lib.WOOD,.05)
        for x in(-1,1):
            for y in(-1,1): box((x*.385,y*.385,.11),(.70,.70,.08),lib.IRON,.05); cyl((x*.86,y*.86,.2),.09,.06,lib.BRASS,bev=.025)
        G=[P('g1',(.62,.02,.09),.08,coat=1,emit=.12),P('g2',(.03,.42,.34),.08,coat=1,emit=.12),P('g3',(.3,.1,.62),.08,coat=1,emit=.12),P('g4',(.85,.5,.12),.08,coat=1,emit=.1)]
        for k,(x,y) in enumerate(((-1,1),(1,1),(-1,-1),(1,-1))): gem((x*.385,y*.385,.2),G[k])
    group(h,(rad(50),0,rad(0)),(0,0,0),1.12)
def home():
    def roof(x,y,z,r,h): cyl((x,y,z+h/2),r,h,lib.SLATE,r2=.01,v=4,rot=(0,0,pi/4),bev=.015)
    def win(x,y,z,s=1): flat([(-.075*s,-.12*s),(.075*s,-.12*s),(.075*s,.05*s),(.045*s,.12*s),(0,.17*s),(-.045*s,.12*s),(-.075*s,.05*s)],.02,lib.GLOW,(x,y,z),bev=.012); flat([(-.10*s,-.15*s),(.10*s,-.15*s),(.10*s,.06*s),(.06*s,.15*s),(0,.21*s),(-.06*s,.15*s),(-.10*s,.06*s)],.02,lib.IRON,(x,y+.025,z),bev=.012)
    def h():
        box((0,0,-.95),(2.0,1.3,.12),lib.STONE,.04)
        box((0,.05,-.5),(1.25,.8,.85),lib.STONE,.03)
        flat([(-.72,0),(.72,0),(0,.72)],.86,lib.SLATE,(0,.05,-.08),bev=.03)
        box((-.68,-.08,-.3),(.44,.44,1.25),lib.STONE,.03); roof(-.68,-.08,.32,.38,.72)
        box((.70,-.02,-.45),(.38,.40,.95),lib.STONE,.03); roof(.70,-.02,.02,.33,.55)
        box((0,-.40,-.62),(.46,.2,.62),lib.STONE,.02); flat([(-.32,0),(.32,0),(0,.4)],.26,lib.SLATE,(0,-.4,-.31),bev=.02)
        win(0,-.52,-.64,1.35); win(-.68,-.33,-.05); win(-.68,-.33,-.5); win(.7,-.25,-.35); win(0,-.42,.17,1.05); win(-.36,-.38,-.52,.8); win(.37,-.38,-.52,.8)
        ball((-.68,-.08,1.06),.04,lib.BRASS); ball((.7,-.02,.59),.035,lib.BRASS)
    group(h,(rad(6),0,rad(-20)),(0,0,-.02),1.1)
def book():
    def h():
        box((0,0,0),(1.3,.34,1.72),lib.PAPER,.02); 
        for s in(-1,1): box((.03,s*.2,0),(1.46,.08,1.88),lib.RED,.035)
        box((-.70,0,0),(.10,.46,1.88),lib.RED,.045)
        for z in(-.62,-.2,.2,.62): box((-.73,0,z),(.1,.48,.07),lib.DARKWOOD,.03)
        for x in(-1,1):
            for z in(-1,1): flat([(0,0),(.30,0),(.18,.1),(.1,.18),(0,.30)] if x*z>0 else [(0,0),(0,.30),(.1,.18),(.18,.1),(.30,0)],.02,lib.BRASS,(.05+x*.71,-.25,z*.93),(rad(90),0,{(-1,-1):0,(1,-1):rad(90),(1,1):rad(180),(-1,1):rad(270)}[(x,z)]) if 0 else (rad(90),rad({(-1,-1):0,(1,-1):-90,(1,1):180,(-1,1):90}[(x,z)]),0),bev=.012)
        ball((.05,-.25,.0),.2,lib.PLUM,(1,.45,1.25)); tor((.05,-.25,0),.215,.026,lib.STEEL,(rad(90),0,0)).scale=(1,1.25,1)
        tube([(.3,-.12,-.9),(.34,-.16,-1.12),(.28,-.14,-1.24)],.045,lib.PLUM)
    group(h,(rad(-6),rad(9),rad(26)),(0,0,.05),1.06)
def help_():
    def h():
        c=D.curves.new('q','FONT'); c.body='?'; c.font=D.fonts.load(HERE+'/../../../../assets/raven/ui/fonts/Cormorant-Bold.ttf'); c.size=2.75; c.extrude=.17; c.bevel_depth=.075; c.bevel_resolution=4; c.align_x='CENTER'; c.align_y='CENTER'; c.materials.append(lib.IVORY)
        o=D.objects.new('q',c); bpy.context.scene.collection.objects.link(o); o.rotation_euler=(rad(90),0,0); bpy.context.view_layer.update(); bb=[Vector(b) for b in o.bound_box]; cx=sum(b.x for b in bb)/8; cy=sum(b.y for b in bb)/8; o.location=(-cx,0,-cy)
        o.scale=(1.0,1.0,1.0)
    group(h,(0,0,rad(18)),(0,0,0),1.12)
def back():
    def h():
        o=[(-.72,0),(.22,.86),(.52,.60),(.0,0),(.52,-.60),(.22,-.86)]
        flat([(x*.95,y*.92) for x,y in o],.26,lib.IVORY,(0,0,0),bev=.11)
    group(h,(0,0,rad(-14)),(.06,0,0),1.05)
def lens():
    def h():
        lathe([(0,-1.25),(.10,-1.24),(.13,-1.15),(.10,-1.0),(.085,-.75),(.11,-.55),(.09,-.42),(0,-.42)],lib.WOOD); cyl((0,0,-.40),.09,.12,lib.BRASS)
        tor((0,0,.2),.58,.085,lib.STEEL,(rad(90),0,0)); tor((0,-.05,.2),.50,.03,lib.BRASS,(rad(90),0,0))
        ball((0,0,.2),.52,P('lens',(.35,.55,.75),.05,trans=.75,ior=1.2,coat=1),(1,.16,1))
        flat([(-.33,0),(-.27,.17),(-.13,.3),(-.17,.33),(-.33,.21),(-.40,.02)],.004,P('hl',(1,1,1),.4,emit=1.0),(0,-.12,.2),bev=.01)
    group(h,(0,rad(-40),rad(-10)),(.08,0,.02),1.05)
def candle(lit=True):
    lathe([(0,-1.05),(.62,-1.05),(.70,-.96),(.64,-.92),(.3,-.92),(.24,-.8),(.27,-.72),(0,-.72)],lib.IRON); tor((.72,0,-.86),.13,.035,lib.IRON,(rad(90),0,0))
    lathe([(0,-.8),(.23,-.8),(.225,.1),(.24,.2),(.21,.26),(.12,.22),(0,.22)],lib.WAX if lit else P('cold',(.36,.29,.36),.6))
    tube([(.2,-.09,.22),(.235,-.09,.0),(.225,-.09,-.25,1.35),(.225,-.09,-.3,.2)],.05,lib.WAX if lit else P('cold',(.36,.29,.36),.6)); cyl((0,0,.28),.018,.14,lib.IRON,bev=0)
    if lit: flame((0,0,.36),1.35)
def candle_off(): candle(False)
A=dict(hammer=hammer,lantern=lantern,shuffle=shuffle,settings=settings,levels=levels,home=home,book=book,help=help_,back=back,lens=lens,candle=candle,candle_off=candle_off)
out=os.path.abspath(sys.argv[1]); size=int(sys.argv[2])
for n in sys.argv[3:]: lib.reset(size,28 if size<300 else 80); lib.mats(); A[n](); lib.render(out,n)
