"""Evelyn: five directions, cut into parts, and her walk."""
from figure import *

VIEWS = [0, 45, 90, 135, 180]
#        axis  chin eyes (sheet crop)              legs: polyline of the left border, right limit
SPEC = {0:   dict(axis=122, eyes=[(97, 112), (151, 112)], legs=[('a', 40, 122), ('b', 122, 210)]),
        45:  dict(axis=132, eyes=[(114, 111), (157, 111)], legs=[('a', 40, 119), ('b', 119, 230)]),
        90:  dict(axis=122, eyes=[(164, 112)], near=[(74, 650), (76, 690), (85, 768), (82, 774), (82, 830), (78, 846), (78, 895)]),
        135: dict(axis=123, eyes=[], near=[(103, 650), (105, 690), (113, 768), (107, 774), (108, 830), (104, 850), (104, 895)]),
        180: dict(axis=122, eyes=[], legs=[('a', 40, 122), ('b', 122, 230)])}
WAIST, CUFF = 326, 367
# The sides of the skirt behind the arms, left and right, at these rows of the sheet.
ROWS = [327, 350, 400, 450, 510, 560, 640]
SIDES = {0: ([77, 75, 56, 42, 32, 20, 2], [168, 172, 187, 199, 210, 223, 240]), 45: ([95, 93, 74, 58, 42, 31, 11], [173, 177, 188, 197, 206, 215, 228]),
         135: ([82, 78, 64, 50, 37, 26, 4], [165, 167, 174, 184, 195, 203, 219]), 180: ([78, 76, 60, 47, 32, 21, 3], [166, 169, 186, 200, 212, 223, 242])}


def parts(img, view):
    s = SPEC[view]; h, w = img.shape[:2]; y, x = np.mgrid[0:h, 0:w]; a = img[..., 3]
    r, g, b = [img[..., k] / np.maximum(a, .05) for k in range(3)]; solid = a > .3
    red = solid & (y > WAIST) & (y < 690) & (r - g > .08) & (g < .5) & (r > .16) & ~((r > .80) & (g > .45))
    marks, n = nd.label(red); red = marks == (np.bincount(marks.ravel())[1:].argmax() + 1)
    pale = solid & (r > .5) & (g > .30) & (b > .36 * r) & ~red
    light = nd.binary_propagation(nd.binary_opening(pale, iterations=4), mask=pale)
    # skirt: its sides are followed where they are free and drawn straight under the arms
    last = np.array([np.flatnonzero(red[:, c]).max() if red[:, c].any() else 0 for c in range(w)])
    last = nd.median_filter(last, 21); edge = {}
    for side in (0, 1):
        ys, xs = [], []
        for row in range(WAIST + 2, 636):
            c = np.flatnonzero(red[row])
            if len(c) < 8: continue
            e = c[0] if side == 0 else c[-1]; probe = e - 9 if side == 0 else e + 9
            free = probe < 0 or probe >= w or a[row, probe] < .2
            if free and (view == 90 or row > 545): ys.append(row); xs.append(e + (-3 if side == 0 else 3))
        xs = list(nd.median_filter(np.array(xs), 9))
        if view != 90: ys = ROWS[:5] + ys; xs = SIDES[view][side][:5] + xs
        edge[side] = np.interp(np.arange(h), ys, xs)
    inside = (x >= edge[0][:, None]) & (x <= edge[1][:, None]) & (y >= WAIST) & (y <= last[None] + 4) & (last[None] > 500)
    hidden = inside & (nd.binary_dilation(light & (y < 540), iterations=6)) & (y < 540)
    skirt = np.where(inside[..., None], img, 0).astype(np.float32)
    for row in np.flatnonzero(hidden.any(1)):
        ok = np.flatnonzero(inside[row] & ~hidden[row] & red[row] & (r[row] < .47)); hid = np.flatnonzero(hidden[row])
        if len(ok) < 4: continue
        for k in range(3): skirt[row, hid, k] = np.interp(hid, ok, nd.uniform_filter1d(img[row, ok, k], 5))
        skirt[row, hid, 3] = 1
        for e, d in ((edge[0][row], 1), (edge[1][row], -1)):
            for q in range(4):
                c = int(round(e)) + d * q
                if 0 <= c < w and hidden[row, c]: skirt[row, c, :3] = (.17, .06, .05)
    smooth = nd.gaussian_filter(skirt, (3, 1, 0)); skirt = np.where(hidden[..., None], smooth, skirt)
    # forearms
    arm = nd.binary_dilation(light & (y > CUFF) & (y < 540), iterations=4) & solid & (y > CUFF - 2) & (y < 545)
    marks, n = nd.label(arm); arms = []
    for k in range(1, n + 1):
        m = marks == k
        if m.sum() < 900: continue
        p = img * m[..., None]; top = np.flatnonzero(m.any(1))[0] + 3
        for up in range(16): p[top - up] = p[top + 1]
        c = np.flatnonzero(m[top + 1]); arms.append(dict(img=p, x=float(c.mean()), y=float(top)))
    arms.sort(key=lambda q: q['x'])
    cuffs = nd.binary_dilation(light & (y <= CUFF) & (y >= WAIST), iterations=4) & solid
    body = img * (((y < WAIST + 2) | (cuffs & (y <= CUFF + 5))) & ~((y >= WAIST) & red & ~cuffs))[..., None]
    # legs
    low = (y > last[None] + 3) & solid & (y > 600); legs = []
    if 'near' in s:
        border = np.interp(np.arange(h), [q[1] for q in s['near']], [q[0] for q in s['near']]); cuts = [x >= border[:, None]] * 2
    else: cuts = [(x >= l[1]) & (x < l[2]) for l in s['legs']]
    for m in cuts:
        p = (img * (low & m)[..., None]).copy(); boot = (y > 762) & (r < .72)
        grey = (p[..., :3] @ np.array([.3, .5, .2]))[..., None]; p[..., :3] = np.where(boot[..., None], grey * np.array([.80, .78, .84]), p[..., :3])
        top = 684
        for up in range(130): p[top - up] = p[top] * (1 - .0 * up)
        c = np.flatnonzero(p[815, :, 3] > .5); legs.append(dict(img=p, x=float(c.mean()), y=815.))
    return dict(body=body, skirt=skirt, arms=arms, legs=legs)


class Evelyn:
    THIGH, SHIN, HIP = 205., 178., 434.
    CYCLE = 540.                                         # the floor covered by two steps

    def __init__(self, sheet):
        self.view = {}
        for v, img in zip(VIEWS, load_figures(sheet)):
            s = SPEC[v]; p = parts(img, v); dx = AXIS - s['axis']; dy = FLOOR - img.shape[0]; self.dy = dy
            put = lambda i: board(i, s['axis'])
            head = lambda i: big_head(put(i), AXIS + (4 if v in (45, 90) else 0), 175 + dy, 262 + dy)
            q = dict(body=head(p['body']), skirt=put(p['skirt']), eyes=[(e[0] + dx, e[1] + dy) for e in s['eyes']])
            shut = close_eyes(put(p['body']), q['eyes'], (17 if v != 90 else 11, 13)) if q['eyes'] else put(p['body'])
            q['shut'] = big_head(shut, AXIS + (4 if v in (45, 90) else 0), 175 + dy, 262 + dy)
            q['arms'] = [dict(img=put(a['img']), x=a['x'] + dx, y=a['y'] + dy) for a in p['arms']]
            q['legs'] = []
            for l in p['legs']:
                whole = put(l['img']); y = l['y'] + dy; m = step(GY, y - 3, y + 3)[..., None]; x = l['x'] + dx
                ball = np.hypot(GX - x, GY - y) < 15
                q['legs'].append(dict(shin=whole * np.maximum(1 - m, ball[..., None]), boot=whole * np.maximum(m, ball[..., None]), x=x, y=y))
            self.view[v] = q

    def leg(self, v, k, p, bob):
        """One leg at the phase p; 0 is the heel meeting the floor."""
        q = self.view[v]; l = q['legs'][k]; stance = .56; half = self.CYCLE * stance / 2
        if p < stance: f = 1 - 2 * p / stance; lift = 0.
        else: t = (p - stance) / (1 - stance); e = t * t * (3 - 2 * t); f = -1 + 2 * (.25 * t + .75 * e); lift = sin(pi * t) ** 1.2
        keys = [0, .09, .36, .56, .74, .92, 1.]; tilt = np.interp(p, keys, [-17, 0, 0, 34, 26, -12, -17])
        if v in (0, 180):
            towards = 1 if v == 0 else -1; dy = towards * f * 26 - lift * 42 - (max(tilt, 0) * .45 if v == 180 else max(tilt, 0) * .25)
            dx = (AXIS - l['x']) * .32; z = 1 + towards * .035 * f
            img = over(l['shin'], l['boot']); return turned(img, l['x'], FLOOR, 0, dx, dy, z, z * (1 - .10 * lift))
        share = {45: .74, 90: 1., 135: .64}[v]; depth = {45: 15, 90: 0, 135: -15}[v]
        rest = AXIS + {45: -4, 90: -14, 135: -24}[v] + (11 if k == 0 else -11) * (0 if v == 90 else (-1 if v == 45 else -1))
        ax = rest + f * half * share; rise = sin(radians(abs(tilt))) * (66 if tilt > 0 else 24)
        ay = l['y'] + f * depth + (0 if v == 90 else (4 if k else -6)) - rise - lift * 26
        hx, hy = rest + 4, self.HIP + self.dy - bob
        d = min(hypot(ax - hx, ay - hy), self.THIGH + self.SHIN - .5); base = atan2(ax - hx, ay - hy)
        bend = acos(max(-1, min(1, (self.THIGH ** 2 + d * d - self.SHIN ** 2) / (2 * self.THIGH * d))))
        kx = hx + self.THIGH * sin(base + bend); ky = hy + self.THIGH * cos(base + bend)
        shin = -degrees(atan2(ax - kx, ay - ky))
        foot = tilt if v != 135 else tilt * .8
        out = over(turned(l['shin'], l['x'], l['y'], shin, ax - l['x'], ay - l['y']), turned(l['boot'], l['x'], l['y'], foot, ax - l['x'], ay - l['y']))
        if k == 0 and v == 90: out = out * np.array([.86, .78, .75, 1.], np.float32)
        return out

    def frame(self, v, walk=None, blink=False, breath=0.):
        q = self.view[v]; dy = self.dy; body = q['shut'] if blink else q['body']; waist = WAIST + dy; hem = 660 + dy
        if walk is None:
            out = np.zeros((H, W, 4), np.float32)
            for l in q['legs']:
                k = 1 if l is q['legs'][1] else 0
                off = {90: (-26, 0)[k], 135: (-46, 14)[k]}.get(v, 0); up = {135: (-5, 0)[k], 90: (-3, 0)[k]}.get(v, 0)
                i = over(l['shin'], l['boot']); out = over(out, turned(i, 0, 0, 0, off, up) if off or up else i)
            for i in [q['skirt']] + [a['img'] for a in q['arms']] + [body]: out = over(out, i)
            return breathe(out, breath, waist, hem)
        p = walk; bob = 9 * cos(4 * pi * (p - .28)) ; swing = cos(2 * pi * p)          # leg 1 leads at phase 0
        phase = [(p + .5) % 1, p]; out = np.zeros((H, W, 4), np.float32)
        order = (0, 1)
        if v in (0, 180):    # the foot nearer to the viewer covers the other
            order = (0, 1) if (swing > 0) == (v == 0) else (1, 0)
        arms = q['arms']; side = v in (45, 90, 135)
        def fore(n):
            a = arms[n]
            if v == 90: ang = -(6 - 25 * swing)
            elif side: far = n == 1 if v == 45 else n == 0; ang = -(3 + 15 * (swing if far else -swing))
            else:
                s = swing if n == 0 else -swing; s = s if v == 0 else -s
                return turned(a['img'], a['x'], a['y'], (3 if n == 0 else -3) * (1 if v == 0 else 1), 0, -bob, 1, .95 + .055 * s)
            return turned(a['img'], a['x'], a['y'], ang, 0, -bob)
        far = {45: 1, 135: 0}.get(v)
        shown = step(GY, 638 + dy - bob * .5, 646 + dy - bob * .5)[..., None]
        for k in order: out = over(out, self.leg(v, k, phase[k], bob) * shown)
        if far is not None and len(arms) > 1: out = over(out, fore(far))
        t = np.clip((GY - waist) / (hem - waist), 0, 1.1)
        if side: move = 13 * sin(2 * pi * (2 * p) - .6) * .5 - 5; wide = .13 * abs(swing) - .02
        else: move = 9 * sin(2 * pi * p - .5); wide = .02 + .03 * abs(swing)
        x = AXIS + (GX - AXIS - move * t ** 1.5) / (1 + wide * t ** 1.4)
        lift = 7 * (1 - abs(swing)) * t ** 2 if side else 5 * t ** 2 * np.sin(2 * pi * p + (GX - AXIS) / 70)
        out = over(out, sample(q['skirt'], x, GY + bob * (1 - .5 * t) + lift))
        for n in range(len(arms)):
            if n != far: out = over(out, fore(n))
        lag = sin(4 * pi * p - 1.2); y0 = 60 + dy; hair = step(GY, y0, y0 + 230) * (1 - step(GY, 300 + dy, 330 + dy))
        roll = 2.6 * sin(2 * pi * p - .3) * (1 - step(GY, 200 + dy, 330 + dy))
        away = {45: -1, 90: -1, 135: -1}.get(v, 0) * 4 * hair * (GX < AXIS + (10 if v != 90 else -10))
        return over(out, sample(body, GX - roll - away - (2.5 * lag * hair if not side else 0), GY + bob + (2 * lag * hair)))


class Wave:
    """The greeting: four drawn poses, the raised hand swings from the elbow."""
    STEPS = [(0, 0), (1, 0), (2, 0), (2, 7), (2, 0), (2, -6), (2, 0), (2, 7), (2, 0), (2, -6), (2, 0), (1, 0), (3, 0), (0, 0)]

    def __init__(self, sheet):
        self.poses = []
        for img in load_figures(sheet):
            k = 895 / img.shape[0]; img = np.dstack([nd.zoom(img[..., c], k, order=1) for c in range(4)]); self.dy = FLOOR - img.shape[0]
            self.poses.append(big_head(board(img, 116 * k), AXIS, 175 + self.dy, 262 + self.dy))

    def frame(self, n):
        pose, angle = self.STEPS[n]; img = self.poses[pose]
        if angle:
            x, y = AXIS + 88, 272 + self.dy; near = np.clip(1 - np.hypot((GX - x - 12) / 95, (GY - y + 90) / 150) ** 4, 0, 1) * (GY < y + 20) * step(GX, AXIS + 52, AXIS + 74)
            a = np.radians(angle) * near; u, v = GX - x, GY - y
            img = sample(img, x + np.cos(a) * u + np.sin(a) * v, y - np.sin(a) * u + np.cos(a) * v)
        return breathe(img, n / 13, WAIST + self.dy, 660 + self.dy)
