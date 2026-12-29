"""Materials, light and shapes shared by the interface objects (see make.py)."""
import bpy,math,sys
from mathutils import Vector
from math import pi,sin,cos,radians as rad
D=bpy.data
def reset(size=512,samples=72):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=samples; s.cycles.use_denoising=True
    s.render.film_transparent=True; s.render.resolution_x=s.render.resolution_y=size; s.view_settings.view_transform='Standard'
    s.render.image_settings.file_format='PNG'; s.render.image_settings.color_mode='RGBA'
    w=D.worlds.new('w'); s.world=w; w.use_nodes=True; n=w.node_tree.nodes; l=w.node_tree.links; bg=n['Background']
    tc=n.new('ShaderNodeTexCoord'); sep=n.new('ShaderNodeSeparateXYZ'); r=n.new('ShaderNodeValToRGB'); m=n.new('ShaderNodeMapRange')
    m.inputs[1].default_value=-1; l.new(tc.outputs['Generated'],sep.inputs[0]); l.new(sep.outputs[2],m.inputs[0]); l.new(m.outputs[0],r.inputs[0]); l.new(r.outputs[0],bg.inputs[0])
    e=r.color_ramp.elements; e[0].color=(.05,.02,.09,1); e[1].color=(1,.86,.68,1)
    for p,c in((.45,(.16,.07,.22,1)),(.62,(.55,.32,.3,1))): x=e.new(p); x.color=c
    bg.inputs[1].default_value=.55
    def area(loc,size,power,col):
        L=D.lights.new('a','AREA'); L.size=size; L.energy=power; L.color=col; o=D.objects.new('a',L); s.collection.objects.link(o); o.location=loc; o.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
    area((-3.2,-3.4,4.6),2.0,270,(1,.84,.62)); area((3.8,1.6,2.4),1.4,230,(.55,.38,1)); area((1.5,-4.5,.2),3,30,(1,.72,.6)); area((-2.5,3.5,2),1.5,120,(1,.55,.45))
    c=D.cameras.new('c'); c.type='ORTHO'; c.ortho_scale=2.9; co=D.objects.new('c',c); s.collection.objects.link(co); s.camera=co
    co.location=(0,-8,3.4); co.rotation_euler=(Vector((0,0,0))-co.location).to_track_quat('-Z','Y').to_euler()
def P(name,col,rough=.4,metal=0,noise=None,scale=6,bump=0,coat=0,emit=0,trans=0,stretch=(1,1,1),ior=1.45,sss=0):
    m=D.materials.new(name); m.use_nodes=True; n=m.node_tree.nodes; l=m.node_tree.links; b=n['Principled BSDF']; I=b.inputs
    I['Base Color'].default_value=(*col,1); I['Roughness'].default_value=rough; I['Metallic'].default_value=metal; I['Coat Weight'].default_value=coat; I['Coat Roughness'].default_value=.12
    I['Transmission Weight'].default_value=trans; I['IOR'].default_value=ior
    if sss: I['Subsurface Weight'].default_value=sss; I['Subsurface Radius'].default_value=(.3,.12,.05)
    if emit: I['Emission Color'].default_value=(*col,1); I['Emission Strength'].default_value=emit
    if noise or bump:
        t=n.new('ShaderNodeTexCoord'); mp=n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value=stretch; x=n.new('ShaderNodeTexNoise'); x.inputs['Scale'].default_value=scale; x.inputs['Detail'].default_value=6
        l.new(t.outputs['Object'],mp.inputs[0]); l.new(mp.outputs[0],x.inputs['Vector'])
        if noise:
            r=n.new('ShaderNodeValToRGB'); r.color_ramp.elements[0].position=.32; r.color_ramp.elements[1].position=.68; r.color_ramp.elements[0].color=(*noise,1); r.color_ramp.elements[1].color=(*col,1); l.new(x.outputs[0],r.inputs[0]); l.new(r.outputs[0],I['Base Color'])
        if bump: u=n.new('ShaderNodeBump'); u.inputs['Strength'].default_value=bump; u.inputs['Distance'].default_value=.05; l.new(x.outputs[0],u.inputs['Height']); l.new(u.outputs[0],I['Normal'])
    return m
def mats():
    g=globals()
    g['WOOD']=P('wood',(.36,.13,.045),.42,noise=(.12,.035,.012),scale=3,stretch=(9,9,1),bump=.3,coat=.35)
    g['DARKWOOD']=P('dw',(.16,.05,.03),.4,noise=(.05,.014,.012),scale=3,stretch=(9,9,1),bump=.3,coat=.4)
    g['STEEL']=P('steel',(.46,.43,.54),.27,1,noise=(.2,.17,.27),scale=4,bump=.08)
    g['IRON']=P('iron',(.17,.14,.2),.36,1,noise=(.07,.05,.09),scale=5,bump=.18)
    g['BRASS']=P('brass',(.62,.33,.1),.3,1,noise=(.26,.11,.035),scale=5,bump=.1)
    g['PAPER']=P('paper',(.82,.66,.42),.75,noise=(.62,.43,.22),scale=3,bump=.12)
    g['RED']=P('red',(.42,.006,.045),.26,noise=(.2,.003,.025),scale=4,coat=.6,bump=.05)
    g['PLUM']=P('plum',(.13,.03,.24),.32,noise=(.055,.012,.12),scale=4,coat=.6,bump=.05)
    g['TEAL']=P('teal',(.01,.24,.2),.26,noise=(.004,.1,.1),scale=4,coat=.6,bump=.05)
    g['IVORY']=P('ivory',(.82,.62,.36),.36,noise=(.60,.36,.16),scale=3,coat=.3,sss=.2)
    g['WAX']=P('wax',(.9,.74,.5),.45,sss=.5,coat=.2)
    g['FLAME']=P('flame',(1,.20,.015),.6,emit=1.05); g['CORE']=P('core',(1,.70,.22),.6,emit=1.1)
    g['GLASS']=P('glass',(1,.93,.85),.03,trans=1,ior=1.25); g['GLOW']=P('glow',(1,.40,.07),.5,emit=1.15)
    g['STONE']=P('stone',(.30,.20,.30),.8,noise=(.12,.075,.15),scale=7,bump=.5); g['SLATE']=P('slate',(.10,.07,.19),.5,noise=(.04,.025,.09),scale=8,bump=.5)
def fin(o,mat,bev=0,sm=True,seg=4):
    o.data.materials.append(mat)
    if bev: b=o.modifiers.new('b','BEVEL'); b.width=bev; b.segments=seg; b.limit_method='ANGLE'
    if sm and o.type=='MESH':
        for p in o.data.polygons: p.use_smooth=True
        w=o.modifiers.new('w','WEIGHTED_NORMAL'); w.keep_sharp=True
    return o
def act(): return bpy.context.active_object
def box(loc,dim,mat,bev=.05,rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(location=loc,rotation=rot); o=act(); o.scale=[d/2 for d in dim]; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); return fin(o,mat,bev)
def cyl(loc,r,h,mat,rot=(0,0,0),bev=.02,r2=None,v=64):
    bpy.ops.mesh.primitive_cone_add(vertices=v,radius1=r,radius2=r if r2 is None else r2,depth=h,location=loc,rotation=rot); return fin(act(),mat,bev)
def ball(loc,r,mat,sc=(1,1,1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=64,ring_count=32,radius=r,location=loc); o=act(); o.scale=sc; return fin(o,mat)
def tor(loc,R,r,mat,rot=(0,0,0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=R,minor_radius=r,major_segments=96,minor_segments=24,location=loc,rotation=rot); return fin(act(),mat)
def lathe(prof,mat,loc=(0,0,0),rot=(0,0,0),n=72):
    v=[];f=[];k=len(prof)
    for i in range(n):
        a=2*pi*i/n; v+=[(r*cos(a),r*sin(a),z) for r,z in prof]
    for i in range(n):
        for j in range(k-1): a=i*k+j;b=((i+1)%n)*k+j; f.append((a,b,b+1,a+1))
    m=D.meshes.new('l'); m.from_pydata(v,[],f); m.update(); o=D.objects.new('l',m); bpy.context.scene.collection.objects.link(o); o.location=loc; o.rotation_euler=rot
    s=o.modifiers.new('s','SUBSURF'); s.levels=s.render_levels=1
    o.data.materials.append(mat); [setattr(p,'use_smooth',True) for p in m.polygons]; return o
def flat(pts,depth,mat,loc=(0,0,0),rot=(rad(90),0,0),bev=.03,holes=()):
    c=D.curves.new('c','CURVE'); c.dimensions='2D'; c.fill_mode='BOTH'; c.extrude=depth/2; c.bevel_depth=bev; c.bevel_resolution=4
    for q in (pts,*holes):
        s=c.splines.new('POLY'); s.points.add(len(q)-1); s.use_cyclic_u=True
        for i,p in enumerate(q): s.points[i].co=(p[0],p[1],0,1)
    o=D.objects.new('c',c); bpy.context.scene.collection.objects.link(o); o.location=loc; o.rotation_euler=rot; c.materials.append(mat); return o
def tube(pts,r,mat,cyc=False):
    c=D.curves.new('t','CURVE'); c.dimensions='3D'; c.bevel_depth=r; c.bevel_resolution=8; s=c.splines.new('NURBS'); s.points.add(len(pts)-1); s.order_u=3; s.use_endpoint_u=True; s.use_cyclic_u=cyc
    for i,p in enumerate(pts): s.points[i].co=(*p[:3],1); s.points[i].radius=p[3] if len(p)>3 else 1
    o=D.objects.new('t',c); bpy.context.scene.collection.objects.link(o); c.materials.append(mat); return o
def flame(loc,s=1):
    lathe([(0,-.02),(.09,.02),(.135,.12),(.11,.25),(.05,.38),(0,.5)],FLAME,loc).scale=(s,)*3
    lathe([(0,.02),(.05,.05),(.075,.13),(.05,.22),(0,.32)],CORE,(loc[0],loc[1]-.09*s,loc[2])).scale=(s,)*3
    L=D.lights.new('p','POINT'); L.energy=14*s; L.color=(1,.55,.2); L.shadow_soft_size=.15; o=D.objects.new('p',L); bpy.context.scene.collection.objects.link(o); o.location=(loc[0],loc[1]-.35,loc[2]+.2)
def group(fn,rot=(0,0,0),loc=(0,0,0),sc=1):
    before=set(D.objects); fn(); e=D.objects.new('g',None); bpy.context.scene.collection.objects.link(e)
    for o in set(D.objects)-before-{e}:
        if o.parent is None: o.parent=e
    e.rotation_euler=rot; e.location=loc; e.scale=(sc,)*3; return e
def render(out,name):
    bpy.context.scene.render.filepath=f'{out}/{name}.png'; bpy.ops.render.render(write_still=True)
