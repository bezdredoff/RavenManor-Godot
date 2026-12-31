"""The people of the manor map as small 3D figures (see make.py).

Units: a figure is about 3.3 units tall and stands on z = 0 looking at -Y.
Nothing is imported: every shape is built here, so the figures have no foreign source.
"""
import math, os, sys
from math import sin, cos, pi, radians as rad
import bpy
from mathutils import Vector, Matrix
D = bpy.data
WALK_CYCLE = 1.9        # units covered by one walk cycle; the game reads it from cast.json
HIP, THIGH, SHIN, ANKLE = 1.30, .60, .60, .13
CAMERA_PITCH = 27       # degrees above the horizon, like the furniture of the painting


def lin(h):
    h = h.lstrip('#'); c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c)


def mat(name, col, rough=.6, sss=0., coat=0., metal=0., emit=0., second=None, scale=(1, 1, 1), bump=0., sheen=0.):
    m = D.materials.new(name); m.use_nodes = True; n = m.node_tree.nodes; l = m.node_tree.links; I = n['Principled BSDF'].inputs
    c = lin(col); I['Base Color'].default_value = (*c, 1); I['Roughness'].default_value = rough; I['Metallic'].default_value = metal
    I['Coat Weight'].default_value = coat; I['Sheen Weight'].default_value = sheen; I['Specular IOR Level'].default_value = .35
    if sss: I['Subsurface Weight'].default_value = sss; I['Subsurface Radius'].default_value = (.12, .05, .03); I['Subsurface Scale'].default_value = .5
    if emit: I['Emission Color'].default_value = (*c, 1); I['Emission Strength'].default_value = emit
    if second or bump:
        t = n.new('ShaderNodeTexCoord'); mp = n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = scale
        x = n.new('ShaderNodeTexNoise'); x.inputs['Scale'].default_value = 3; x.inputs['Detail'].default_value = 3
        l.new(t.outputs['Object'], mp.inputs[0]); l.new(mp.outputs[0], x.inputs['Vector'])
        if second:
            r = n.new('ShaderNodeValToRGB'); e = r.color_ramp.elements
            e[0].position = .36; e[1].position = .64; e[0].color = (*lin(second), 1); e[1].color = (*c, 1)
            l.new(x.outputs[0], r.inputs[0]); l.new(r.outputs[0], I['Base Color'])
        if bump:
            u = n.new('ShaderNodeBump'); u.inputs['Strength'].default_value = bump; u.inputs['Distance'].default_value = .03
            l.new(x.outputs[0], u.inputs['Height']); l.new(u.outputs[0], I['Normal'])
    return m


def stage(width=176, height=256, samples=24):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.device = 'CPU'; s.cycles.samples = samples
    s.cycles.use_denoising = True; s.cycles.max_bounces = 4; s.render.use_persistent_data = True
    s.render.film_transparent = True; s.render.resolution_x = width; s.render.resolution_y = height
    s.view_settings.view_transform = 'Standard'
    s.render.image_settings.file_format = 'PNG'; s.render.image_settings.color_mode = 'RGBA'
    w = D.worlds.new('w'); s.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (.80, .62, .60, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .62
    def area(loc, size, power, col):
        L = D.lights.new('a', 'AREA'); L.size = size; L.energy = power; L.color = col
        o = D.objects.new('a', L); s.collection.objects.link(o); o.location = loc
        o.rotation_euler = (Vector((0, 0, 1.8)) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
    area((-3.6, -4.2, 6.5), 2.5, 520, (1, .86, .68))      # warm lamp light from above left
    area((4.4, 2.6, 4.2), 1.6, 420, (1, .66, .42))        # candle rim on the right
    area((-3.8, 3.4, 4.4), 1.6, 260, (.62, .58, 1))       # evening rim on the left
    c = D.cameras.new('c'); c.type = 'ORTHO'; co = D.objects.new('c', c); s.collection.objects.link(co); s.camera = co
    c.sensor_fit = 'VERTICAL'; c.ortho_scale = 3.78
    p = rad(CAMERA_PITCH); look = Vector((0, 0, 1.52)); co.location = look + Vector((0, -cos(p), sin(p))) * 12
    co.rotation_euler = (look - co.location).to_track_quat('-Z', 'Y').to_euler()


def link(o, parent=None):
    bpy.context.scene.collection.objects.link(o)
    if parent is not None: o.parent = parent
    return o


def joint(parent, loc=(0, 0, 0)):
    o = link(D.objects.new('j', None), parent); o.location = loc; return o


def mesh(verts, faces, material, parent, sub=1):
    m = D.meshes.new('m'); m.from_pydata(verts, [], faces); m.update()
    for p in m.polygons: p.use_smooth = True
    m.materials.append(material); o = link(D.objects.new('m', m), parent)
    if sub: x = o.modifiers.new('s', 'SUBSURF'); x.levels = x.render_levels = sub
    return o


def rings(profile, n=28, squash=1.):
    """Lathe around Z: (radius, z) or (rx, z, ry, dy)."""
    v = []; f = []; k = len(profile)
    for p in profile:
        rx, z = p[0], p[1]; ry = p[2] if len(p) > 2 else rx * squash; dy = p[3] if len(p) > 3 else 0
        v += [(rx * cos(2 * pi * i / n), ry * sin(2 * pi * i / n) + dy, z) for i in range(n)]
    for j in range(k - 1):
        for i in range(n): f.append((j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i))
    f.append(tuple(range(n - 1, -1, -1))); f.append(tuple((k - 1) * n + i for i in range(n)))
    return v, f


def lathe(profile, material, parent, loc=(0, 0, 0), rot=(0, 0, 0), squash=1., n=28):
    o = mesh(*rings(profile, n, squash), material, parent); o.location = loc; o.rotation_euler = rot; return o


def ball(loc, r, material, parent, sc=(1, 1, 1), rot=(0, 0, 0)):
    n = 14; prof = [(r * sin(pi * i / n) + .0005, -r * cos(pi * i / n)) for i in range(n + 1)]
    o = mesh(*rings(prof, 24), material, parent); o.location = loc; o.scale = sc; o.rotation_euler = rot; return o


def limb(a, b, length, material, parent, loc=(0, 0, 0)):
    """A rounded limb that hangs down from its joint."""
    p = [(.001, a * .9), (a * .7, a * .7), (a, .0), ((a + b) / 2, -length / 2), (b, -length), (b * .7, -length - b * .7), (.001, -length - b * .9)]
    return lathe(p[::-1], material, parent, loc, n=18)


def box(dim, loc, material, parent, rot=(0, 0, 0), bevel=.03):
    x, y, z = [d / 2 for d in dim]
    v = [(a * x, b * y, c * z) for a in (-1, 1) for b in (-1, 1) for c in (-1, 1)]
    o = mesh(v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], material, parent, 0)
    b = o.modifiers.new('b', 'BEVEL'); b.width = bevel; b.segments = 3; o.location = loc; o.rotation_euler = rot; return o


def tube(points, r, material, parent):
    return strand(points, r, r, material, parent, taper=False)


def strand(points, width, thick, material, parent, centre=(0, 0, 0), taper=True, n=10, steps=12):
    """A lock of hair: a flat tapered tube along a smooth curve, its flat side turned from `centre`."""
    P = [Vector(p) for p in points]; P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]
    line = []
    for s in range(len(P) - 3):
        a, b, c, d = P[s:s + 4]
        for i in range(steps + (1 if s == len(P) - 4 else 0)):
            t = i / steps; line.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    v = []; f = []; k = len(line)
    for i, p in enumerate(line):
        t = i / (k - 1); along = (line[min(i + 1, k - 1)] - line[max(i - 1, 0)]).normalized()
        out = (p - Vector(centre)); out -= along * out.dot(along)
        out = out.normalized() if out.length > 1e-4 else Vector((0, -1, 0)); side = along.cross(out)
        w = (min(1, .35 + t * 3.2) * (1 - t ** 2.6) + .02) if taper else 1.
        for j in range(n):
            a = 2 * pi * j / n; v.append(p + side * cos(a) * width * w + out * sin(a) * thick * (w if taper else 1))
    for i in range(k - 1):
        for j in range(n): f.append((i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j))
    f.append(tuple(range(n - 1, -1, -1))); f.append(tuple((k - 1) * n + j for j in range(n)))
    return mesh([tuple(x) for x in v], f, material, parent, 0)


class Figure:
    """Joints and pose shared by everyone; the look comes from cast.py."""
    def __init__(self, look):
        self.look = look; L = look
        self.root = joint(None); self.body = joint(self.root, (0, 0, HIP))
        self.chest = joint(self.body, (0, 0, .12)); self.head = joint(self.chest, (0, 0, .80)); self.head.scale = (L.get('head', .92),) * 3
        self.skin = mat('skin', L.get('skin', '#f6cdb4'), .5, sss=.25)
        self.legs = []; self.arms = []
        for s in (-1, 1):
            hip = joint(self.body, (s * L.get('hips', .15), 0, 0)); knee = joint(hip, (0, 0, -THIGH)); foot = joint(knee, (0, 0, -SHIN))
            self.legs.append((hip, knee, foot))
            arm = joint(self.chest, (s * L.get('shoulders', .30), 0, .60)); elbow = joint(arm, (0, 0, -.40)); hand = joint(elbow, (0, 0, -.40))
            self.arms.append((arm, elbow, hand))
        self.sway = []          # (joint, how strongly it trails behind)
        self.skirt = None
        self.lids = []
        L['build'](self)

    # ---- pieces of the head -------------------------------------------------
    def face(self, iris, brow, lash='#3a2028', eye=1., mouth='smile'):
        h = self.head; r = .56
        ball((0, 0, .40), r, self.skin, h, (1, .95, .98))
        ball((0, -.10, .10), .36, self.skin, h, (1, .95, .80))        # chin
        white = mat('white', '#fffaf4', .25, emit=.12); ink = mat('ink', lash, .5); ir = mat('iris', iris, .15, emit=.22); dark = mat('pupil', '#1c1626', .15)
        shine = mat('shine', '#ffffff', .1, emit=1.2); blush = mat('blush', '#f0a08e', .7, sss=.2); lip = mat('lip', '#a8483e', .6); hair = mat('brow', brow, .7)
        for s in (-1, 1):
            e = joint(h, (s * .215, -.485, .345)); e.rotation_euler = (rad(4), 0, s * rad(19)); e.scale = (eye,) * 3
            ball((0, 0, 0), .115, white, e, (1, .32, 1.32)); ball((0, -.020, -.008), .090, ir, e, (1, .30, 1.36)); ball((0, -.036, -.004), .055, dark, e, (1, .26, 1.4))
            ball((-.034, -.058, .060), .026, shine, e, (1, .4, 1.1)); ball((.030, -.055, -.062), .014, shine, e, (1, .4, 1))
            strand([(-s * .112, -.030, .128), (-s * .05, -.058, .172), (s * .05, -.052, .150), (s * .155, -.005, .050)], .024, .020, ink, e, taper=False)
            lid = ball((0, -.004, .01), .125, self.skin, e, (1.02, .42, 1.34)); lash_line = strand([(-.115, -.045, -.03), (0, -.062, -.075), (.115, -.045, -.03)], .018, .016, ink, e, taper=False)
            for x in (lid, lash_line): x.hide_render = True; self.lids.append(x)
            strand([(s * .10, -.548, .655), (s * .20, -.530, .640), (s * .31, -.468, .560)], .020, .014, hair, h, taper=False)
            ball((s * .335, -.395, .155), .075, blush, h, (1, .28, .62), (0, 0, s * rad(38)))
            ball((s * .555, .02, .33), .10, self.skin, h, (.45, .8, 1.15))                       # ear
        ball((0, -.575, .235), .034, self.skin, h, (1, .8, .8))
        y = -.505
        strand([(-.065, y, .125), (0, y - .022, .098 if mouth == 'smile' else .115), (.065, y, .125)], .014, .012, lip, h, taper=False)

    def cap(self, material, front=.42, r=.605, low=.02):
        """The hair on the skull: a shell open over the face."""
        v = []; f = []; n = 40; m = 20
        for j in range(m + 1):
            for i in range(n):
                a = 2 * pi * i / n; ahead = max(0., -sin(a)); lowest = low + (front - low + .22) * min(1, ahead * 1.75) ** 1.3
                top = .40 + r; z = top - (top - lowest) * (j / m); d = (z - .40) / r
                q = r * math.sqrt(max(0., 1 - d * d)) if d > 0 else r * (1 - .16 * d * d)
                v.append((q * cos(a), q * sin(a) * .97 + .015, z))
        for j in range(m):
            for i in range(n): f.append((j * n + i, (j + 1) * n + i, (j + 1) * n + (i + 1) % n, j * n + (i + 1) % n))
        o = mesh(v, f, material, self.head, 0); x = o.modifiers.new('t', 'SOLIDIFY'); x.thickness = .05; x.offset = 1
        return o

    def gown(self, material, waist, hem, z_hem, z_top=.10, pleats=9, depth=.035, parent=None):
        """A skirt that gives way to the knees; reshaped for every frame."""
        n = 72; k = 9; v = []; f = []
        for j in range(k):
            for i in range(n): v.append((0, 0, 0))
        for j in range(k - 1):
            for i in range(n): f.append((j * n + i, (j + 1) * n + i, (j + 1) * n + (i + 1) % n, j * n + (i + 1) % n))
        o = mesh(v, f, material, self.body if parent is None else parent, 0); x = o.modifiers.new('t', 'SOLIDIFY'); x.thickness = .035
        self.gowns = getattr(self, 'gowns', []) + [(o, n, k, waist, hem, z_hem, z_top, pleats, depth)]
        return o

    def _shape_gowns(self, feet, swing):
        for o, n, k, waist, hem, z_hem, z_top, pleats, depth in getattr(self, 'gowns', []):
            for j in range(k):
                t = j / (k - 1); z = z_top + (z_hem - z_top) * t; r = waist + (hem - waist) * (t ** .72)
                for i in range(n):
                    a = 2 * pi * i / n; x = cos(a); y = sin(a); q = r * (1 + depth * t * 3 * sin(pleats * a + .6))
                    px, py = q * x, q * y * .92
                    for s, fy in zip((-1, 1), feet):              # the forward knee lifts the cloth, the other pulls it back
                        side = max(0., .5 + .5 * s * x) ** .6
                        py += fy * (.62 if fy * y > 0 else .30) * t ** 1.1 * side
                    for (hip, knee, foot), s in zip(self.legs, (-1, 1)):   # cloth never lets a knee through
                        a = -hip.rotation_euler.x; kx = s * self.look.get('hips', .15)
                        ahead = math.sin(a) * min(1., -min(z, 0) / (THIGH * max(.5, math.cos(a)))) * THIGH
                        near = math.exp(-((px - kx) / .21) ** 2)
                        if ahead > 0 and y < 0: py = min(py, py * (1 - near) - (ahead + .20) * near)
                    px += swing[0] * t * t; py += swing[1] * t * t
                    o.data.vertices[j * n + i].co = (px, py, z)
            o.data.update()

    # ---- pose ----------------------------------------------------------------
    def blink(self, shut):
        for x in self.lids: x.hide_render = not shut

    def turn(self, degrees):
        self.root.rotation_euler = (0, 0, rad(degrees))

    def _leg(self, index, y, z, pitch=0.):
        """Two-bone reach of the ankle to (y, z) under the hip, forward is -Y."""
        hip, knee, foot = self.legs[index]
        top = self.body.location.z; dy = -y; dz = top - (z + ANKLE)
        d = min(math.hypot(dy, dz), THIGH + SHIN - .002)
        a = math.acos((THIGH ** 2 + d * d - SHIN ** 2) / (2 * THIGH * d)); b = math.acos((THIGH ** 2 + SHIN ** 2 - d * d) / (2 * THIGH * SHIN))
        thigh = math.atan2(dy, dz) + a; bend = pi - b
        hip.rotation_euler = (-thigh, 0, 0); knee.rotation_euler = (bend, 0, 0); foot.rotation_euler = (thigh - bend + pitch, 0, 0)

    def stand(self, t=0., weight=0.):
        """Idle at phase t (0..1): breath, a small shift of weight, hair at rest."""
        b = sin(2 * pi * t)
        self.body.location = (weight * .03, 0, HIP + .018 + .005 * b); self.body.rotation_euler = (0, rad(1.4) * weight, 0)
        self.chest.rotation_euler = (rad(-1.2 * b), rad(-1.2) * weight, 0); self.chest.scale = (1 + .010 * b, 1 + .018 * b, 1 + .006 * b)
        self.head.rotation_euler = (rad(1.5 * b), rad(1.5) * weight, 0)
        self._leg(0, .02, 0); self._leg(1, -.03, 0)
        for i, s in enumerate((-1, 1)):
            arm, elbow, hand = self.arms[i]; arm.rotation_euler = (rad(2 + b), rad(-s * 12), 0); elbow.rotation_euler = (rad(-14 - 2 * b), 0, 0); hand.rotation_euler = (0, 0, 0)
        for j, k in self.sway: j.rotation_euler = (rad(.8 * b * k), 0, 0)
        self._shape_gowns((0, 0), (0, 0)); self.hold()

    def walk(self, t):
        """One walk cycle, t in 0..1. The standing foot keeps its place on the floor."""
        feet = []
        for i in (0, 1):
            q = (t + .5 * i) % 1.; duty = .58; reach = WALK_CYCLE * duty / 2
            if q < duty:
                u = q / duty; y = -reach + 2 * reach * u; roll = max(0., (u - .68) / .32); z = .15 * roll ** 1.6; pitch = rad(-16) * max(0., 1 - u * 6) + rad(38) * roll
            else:
                u = (q - duty) / (1 - duty); e = u * u * (3 - 2 * u); y = reach - 2 * reach * e; z = .15 * (1 - u) ** 2 + .27 * sin(pi * u) ** 1.2; pitch = rad(38) * (1 - u) ** 1.5 - rad(16) * u ** 2
            feet.append((y, z, pitch))
        beat = cos(4 * pi * (t - .04)); turn = cos(2 * pi * t)
        self.body.location = (.022 * sin(2 * pi * t), 0, HIP - .075 - .052 * beat)
        self.body.rotation_euler = (rad(5), rad(2.4) * sin(2 * pi * t), rad(-6) * turn)
        self.chest.rotation_euler = (rad(1.5), rad(-2.4) * sin(2 * pi * t), rad(13) * turn); self.chest.scale = (1, 1, 1)
        self.head.rotation_euler = (rad(-5 + 1.4 * beat), rad(1.6) * sin(2 * pi * t), rad(-6) * turn)
        for i, (y, z, pitch) in enumerate(feet): self._leg(i, y, z, pitch)
        for i, s in enumerate((-1, 1)):
            arm, elbow, hand = self.arms[i]; f = -turn * s                 # the arm opposite to the leading leg goes ahead
            arm.rotation_euler = (rad(4 + 30 * f), rad(-s * 11), 0); elbow.rotation_euler = (rad(-26 + 14 * f), 0, 0); hand.rotation_euler = (0, 0, 0)
        for j, k in self.sway: j.rotation_euler = (rad((7 + 3.5 * cos(4 * pi * (t - .16))) * k), rad(3.2 * k) * sin(2 * pi * (t - .12)), 0)
        self._shape_gowns((feet[0][0], feet[1][0]), (.03 * sin(2 * pi * (t - .1)), .06)); self.hold()

    def gesture(self, t):
        """A friendly word: one hand comes up, opens and goes down again (t 0..1)."""
        up = min(1, sin(pi * min(1, max(0, t))) * 1.5); wave = sin(2 * pi * t * 3)
        self.stand(t * 2 % 1, weight=.6 * up)
        arm, elbow, hand = self.arms[1]
        arm.rotation_euler = (rad(-28 * up), rad(-12 - 14 * up), 0); elbow.rotation_euler = (rad(-14 - 96 * up), rad(-12 * up + 9 * wave * up), 0)
        self.head.rotation_euler = (rad(2), rad(6) * up, rad(-4) * up)

    def hold(self):
        """What the figure carries decides where its arms are."""
        pose = self.look.get('pose')
        if pose: pose(self)


def render(path):
    bpy.context.scene.render.filepath = path; bpy.ops.render.render(write_still=True)
