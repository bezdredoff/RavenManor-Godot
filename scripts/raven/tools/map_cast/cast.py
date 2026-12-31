"""Clothes, hair and things of Evelyn, Ada, Rowan and Lucas (see figure.py)."""
from figure import *


def boots(f, material, sole, high=.30, r=.125):
    for hip, knee, foot in f.legs:
        lathe([(r * .92, -.10), (r, 0), (r * .98, high * .6), (r * 1.06, high)], material, foot)
        ball((0, -.085, -.050), .125, material, foot, (.92, 1.55, .68))
        ball((0, -.080, -.105), .118, sole, foot, (.90, 1.58, .22))


def hands(f):
    for arm, elbow, hand in f.arms:
        ball((0, 0, -.05), .082, f.skin, hand, (.85, 1, 1.15)); ball((0, -.065, -.03), .034, f.skin, hand)


def evelyn(f):
    hair = mat('hair', '#b07a52', .45, second='#a06a44', scale=(7, 7, .5), coat=.12); linen = mat('linen', '#f3ead9', .75, second='#e3d5bf', sheen=.3)
    wine = mat('wine', '#8c2740', .65, second='#741c34', sheen=.4); band = mat('band', '#5d1529', .6); black = mat('boot', '#2e2830', .35, coat=.3); sole = mat('sole', '#1b161c', .6); brass = mat('brass', '#e0b35c', .3, metal=.7)
    f.face('#2fb79a', '#8a5232')
    f.cap(hair, front=.46)
    for x, z, w in ((-.02, .54, .10), (-.16, .52, .11), (.13, .52, .10), (-.31, .44, .11), (.28, .44, .11)):   # fringe
        strand([(x * .35 + .04, -.20, .955), (x * .8, -.44, .81), (x * 1.12, -.575, .64), (x * 1.18, -.585, z)], w, .040, hair, f.head, (0, 0, .4))
    for s in (-1, 1):                                                                                            # locks beside the face
        j = joint(f.head, (s * .50, -.20, .40)); f.sway.append((j, .8))
        strand([(-s * .10, -.10, .30), (s * .04, -.16, .02), (s * .06, -.15, -.32), (s * .00, -.17, -.72)], .10, .055, hair, j, (-s * .5, .2, 0))
        strand([(-s * .02, .02, .22), (s * .09, .0, -.08), (s * .10, .0, -.42), (s * .06, -.04, -.86)], .13, .065, hair, j, (-s * .5, .2, 0))
    back = joint(f.head, (0, .30, .42)); f.sway.append((back, 1.))
    for i in range(9):                                                                                           # long hair down the back
        a = rad(-88 + 22 * i); x = sin(a); y = cos(a); low = -1.14 - .10 * cos(a * 3)
        strand([(x * .42, y * .20 - .02, .34), (x * .60, y * .34, -.06), (x * .57, y * .36, -.56), (x * .40, y * .30, low)], .20, .075, hair, back, (0, -.3, 0))
    lathe([(.15, -.10), (.13, .02), (.125, .14)], f.skin, f.head, (0, .02, -.12))
    lathe([(.235, -.06), (.250, .10), (.285, .34), (.300, .50), (.245, .66), (.150, .73), (.145, .80)], linen, f.chest, squash=.80)
    lathe([(.150, 0), (.165, .05), (.150, .10)], linen, f.chest, (0, 0, .70), squash=.9)
    for z in (.20, .36, .52): ball((0, -.238 - .02 * (z > .3), z), .018, brass, f.chest)
    for arm, elbow, hand in f.arms:
        limb(.125, .135, .40, linen, arm); lathe([(.100, -.34), (.150, -.28), (.165, -.12), (.135, .02), (.10, .08)], linen, elbow); lathe([(.105, -.36), (.108, -.30)], linen, elbow)
        limb(.07, .058, .34, f.skin, elbow)
    hands(f)
    f.gown(wine, .255, .50, -.72, z_top=.13, pleats=10); lathe([(.262, .06), (.270, .10), (.262, .16)], band, f.body, squash=.90)
    for hip, knee, foot in f.legs: limb(.12, .10, THIGH, f.skin, hip); limb(.10, .085, SHIN, f.skin, knee)
    boots(f, black, sole)


def trousers(f, material, shoe, sole, wide=.150, high=.20):
    for hip, knee, foot in f.legs:
        limb(wide, wide * .92, THIGH, material, hip); lathe([(wide * .92, -SHIN - .02), (wide * .95, -SHIN + .06), (wide * .90, -.25), (wide * .94, .02), (wide * .7, .10)], material, knee)
    ball((0, 0, .0), .27, material, f.body, (1.08, .82, .72)); boots(f, shoe, sole, high=high)


def ada(f):
    grey = mat('hair', '#8f8791', .45, second='#7d7580', scale=(7, 7, .5), coat=.12); coal = mat('coal', '#4b4d5e', .7, second='#414353', sheen=.3); linen = mat('apron', '#e0cfae', .8, second='#d1be9b', sheen=.2)
    black = mat('shoe', '#2a262e', .3, coat=.4); sole = mat('sole', '#1b161c', .6); stocking = mat('stocking', '#d9b9a8', .6); pin = mat('pin', '#d9a84e', .3, metal=.7)
    f.face('#6f83a8', '#6b6470', eye=.90); f.cap(grey, front=.66, low=.10)
    for s in (-1, 1):
        for k in range(3):
            strand([(s * .02, -.36 + .12 * k, 1.0), (s * (.26 + .05 * k), -.47 + .14 * k, .88), (s * (.49 + .03 * k), -.33 + .16 * k, .60), (s * .50, .05 + .1 * k, .42)], .11, .035, grey, f.head, (0, 0, .4))
        j = joint(f.head, (s * .47, -.22, .42)); f.sway.append((j, .8)); strand([(0, 0, .12), (s * .05, -.05, -.05), (s * .02, -.05, -.32)], .030, .020, grey, j)
    ball((0, .20, 1.10), .235, grey, f.head, (1.1, 1, .82)); tor = [(.20 * cos(a), .20 + .19 * sin(a), 1.00) for a in [2 * pi * i / 10 for i in range(11)]]
    strand(tor, .05, .05, grey, f.head, (0, .2, 1.0), taper=False); ball((.17, .06, 1.13), .045, pin, f.head)
    lathe([(.15, -.10), (.13, .02), (.125, .14)], f.skin, f.head, (0, .02, -.12))
    lathe([(.230, -.06), (.245, .10), (.280, .34), (.290, .50), (.235, .66), (.150, .73), (.140, .82)], coal, f.chest, squash=.80)
    ball((0, -.165, .72), .035, pin, f.chest)
    for arm, elbow, hand in f.arms: limb(.112, .092, .40, coal, arm); limb(.095, .078, .36, coal, elbow)
    hands(f); f.gown(coal, .250, .47, -.84, z_top=.13, pleats=8, depth=.028)
    o = f.gown(linen, .262, .462, -.62, z_top=.14, pleats=8, depth=.020)                         # the apron is the front part of a second skirt
    n, k = 72, 9; bad = [p for p in o.data.polygons if sin(2 * pi * ((p.index % n) + .5) / n) > -.28]
    import bmesh; b = bmesh.new(); b.from_mesh(o.data); b.faces.ensure_lookup_table(); bmesh.ops.delete(b, geom=[b.faces[p.index] for p in bad], context='FACES_ONLY'); b.to_mesh(o.data); b.free()
    lathe([(.262, .07), (.270, .11), (.262, .15)], linen, f.body, squash=.90)
    for s in (-1, 1): strand([(0, .24, .11), (s * .12, .30, .16), (s * .15, .30, .06), (0, .25, .10)], .045, .02, linen, f.body); strand([(0, .24, .10), (s * .05, .30, -.10), (s * .09, .33, -.34)], .04, .015, linen, f.body)
    for hip, knee, foot in f.legs: limb(.11, .10, THIGH, stocking, hip); limb(.10, .085, SHIN, stocking, knee)
    boots(f, black, sole, high=.08, r=.105)


def rowan(f):
    ginger = mat('hair', '#a8623c', .5, second='#93522f', scale=(6, 6, 1), coat=.1); shirt = mat('shirt', '#f1e6d3', .75, second='#e2d4bd'); olive = mat('vest', '#7d8745', .8, second='#6d7739', sheen=.2); dark = mat('pocket', '#667036', .8)
    brown = mat('trousers', '#7a5236', .8, second='#6b4630'); boot = mat('boot', '#7b4727', .45, coat=.2); sole = mat('sole', '#33211a', .7); brass = mat('brass', '#d9b05c', .35, metal=.7); stubble = mat('stubble', '#dda184', .7)
    f.face('#c98a3a', '#a65424', eye=.86); f.cap(ginger, front=.62, low=.16, r=.60)
    import random; q = random.Random(7)
    for i in range(30):                                                                                         # tousled short hair
        a = q.uniform(0, 2 * pi); up = q.uniform(.15, 1.1); x, y, z = cos(a) * cos(up), sin(a) * cos(up), sin(up)
        if y < -.35 and z < .45: z = .55
        p = Vector((x, y, z)).normalized(); d = Vector((q.uniform(-.5, .5), q.uniform(-.8, .1), q.uniform(-.1, .5)))
        c = Vector((0, .015, .40)); strand([c + p * .56, c + p * .66 + d * .09, c + p * .69 + d * .22], .10, .05, ginger, f.head, (0, 0, .4))
    for x in (-.30, -.14, .02, .18, .32): strand([(x * .6, -.30, .93), (x * .95, -.56, .84), (x * 1.1 + .05, -.60, .66)], .10, .05, ginger, f.head, (0, 0, .4))
    for s in (-1, 1): strand([(s * .52, -.12, .50), (s * .525, -.20, .32), (s * .49, -.25, .16)], .06, .03, ginger, f.head, (0, 0, .3))
    lathe([(.17, -.12), (.15, .02), (.145, .14)], f.skin, f.head, (0, .02, -.12))
    lathe([(.275, -.10), (.285, .10), (.325, .36), (.345, .52), (.270, .67), (.165, .73), (.160, .76)], shirt, f.chest, squash=.78)
    v = lathe([(.300, -.20), (.310, .08), (.350, .34), (.365, .52), (.285, .675), (.215, .71)], olive, f.chest, squash=.80, n=36)
    import bmesh; b = bmesh.new(); b.from_mesh(v.data)
    cut = [p for p in b.faces if (p.calc_center_median().y < 0 and abs(p.calc_center_median().x) < .075 + max(0, p.calc_center_median().z - .3) * .16) or len(p.verts) > 4]
    bmesh.ops.delete(b, geom=cut, context='FACES'); b.to_mesh(v.data); b.free(); m = v.modifiers.new('t', 'SOLIDIFY'); m.thickness = .035; m.offset = 1
    for s in (-1, 1):
        box((.15, .05, .15), (s * .19, -.255, .02), dark, f.chest, (0, 0, s * rad(30))); box((.12, .05, .11), (s * .21, -.275, .36), dark, f.chest, (0, 0, s * rad(32)))
        strand([(s * .03, -.17, .72), (s * .12, -.20, .69), (s * .15, -.16, .60)], .06, .025, shirt, f.chest)
    for z in (.12, .30, .48): ball((0, -.245 - .02 * (z > .2), z), .016, brass, f.chest)
    for arm, elbow, hand in f.arms: limb(.135, .125, .40, shirt, arm); lathe([(.105, -.16), (.130, -.13), (.130, -.02), (.10, .06)], shirt, elbow); limb(.085, .072, .34, f.skin, elbow)
    hands(f); trousers(f, brown, boot, sole, high=.24); lathe([(.285, .02), (.292, .06), (.285, .10)], boot, f.body, squash=.80); box((.09, .04, .08), (0, -.235, .06), brass, f.body, bevel=.012)


def lucas(f):
    hair = mat('hair', '#5d4a45', .4, second='#524039', scale=(6, 6, 1), coat=.2); suit = mat('suit', '#46505f', .75, second='#3d4654', sheen=.25); shirt = mat('shirt', '#f4ece0', .7); tie = mat('tie', '#8c2740', .5)
    shoe = mat('shoe', '#241f25', .25, coat=.5); sole = mat('sole', '#151216', .6); rim = mat('rim', '#2b2430', .3, coat=.4)
    f.face('#8a7a5c', '#4d3c37', eye=.80); f.cap(hair, front=.66, low=.16, r=.592)
    for k, x in enumerate((.30, .20, .10, .0, -.10, -.20, -.30)): strand([(.26 + x * .15, -.42, .86), (x * .9 - .02, -.40 + .10 * abs(x), 1.0), (x * 1.2 - .20, .0, 1.02), (x * 1.3 - .16, .30, .86)], .10, .045, hair, f.head, (0, 0, .4))
    strand([(.27, -.44, .84), (.42, -.36, .72), (.51, -.18, .52)], .09, .04, hair, f.head, (0, 0, .4))
    for s in (-1, 1):
        strand([(s * .52, -.10, .50), (s * .52, -.19, .30)], .05, .025, hair, f.head, (0, 0, .3))
        c = [(s * .215 + .135 * cos(a), -.545 + .10 * (s * cos(a) * .5 + .5) ** 2, .345 + .125 * sin(a)) for a in [2 * pi * i / 16 for i in range(17)]]
        strand(c, .014, .014, rim, f.head, taper=False); strand([(s * .345, -.47, .37), (s * .46, -.32, .38), (s * .55, -.02, .38)], .013, .013, rim, f.head, taper=False)
    strand([(-.085, -.560, .36), (0, -.585, .375), (.085, -.560, .36)], .013, .013, rim, f.head, taper=False)
    lathe([(.16, -.12), (.14, .02), (.135, .14)], f.skin, f.head, (0, .02, -.12))
    lathe([(.24, .05), (.27, .30), (.29, .50), (.235, .67), (.160, .73), (.158, .79)], shirt, f.chest, squash=.80)
    v = lathe([(.330, -.26), (.300, -.02), (.300, .14), (.335, .36), (.350, .52), (.275, .68), (.185, .73)], suit, f.chest, squash=.80, n=36)
    import bmesh; b = bmesh.new(); b.from_mesh(v.data)
    cut = [p for p in b.faces if (p.calc_center_median().y < 0 and p.calc_center_median().z > .22 and abs(p.calc_center_median().x) < .02 + (p.calc_center_median().z - .22) * .26) or len(p.verts) > 4]
    bmesh.ops.delete(b, geom=cut, context='FACES'); b.to_mesh(v.data); b.free(); m = v.modifiers.new('t', 'SOLIDIFY'); m.thickness = .035; m.offset = 1
    strand([(0, -.185, .71), (0, -.250, .55), (0, -.275, .22)], .045, .02, tie, f.chest, taper=False); ball((0, -.190, .70), .040, tie, f.chest)
    for s in (-1, 1): strand([(s * .13, -.16, .73), (s * .17, -.27, .52), (s * .03, -.315, .20)], .055, .020, suit, f.chest); box((.13, .03, .035), (s * .20, -.255, -.02), suit, f.chest, (0, 0, s * rad(30)), .012)
    for z in (.06, .16): ball((0, -.285, z), .020, rim, f.chest)
    for arm, elbow, hand in f.arms: limb(.128, .108, .40, suit, arm); limb(.110, .092, .34, suit, elbow); lathe([(.075, -.40), (.078, -.34)], shirt, elbow)
    hands(f); trousers(f, suit, shoe, sole, wide=.140, high=.06)


# ---- what they carry ---------------------------------------------------------
def before(f, spread=16, bend=-78, lift=-16):
    """Both hands in front of the chest."""
    for i, s in enumerate((-1, 1)):
        arm, elbow, hand = f.arms[i]; arm.rotation_euler = (rad(lift), rad(-s * 6), 0); elbow.rotation_euler = (rad(bend), 0, rad(-s * spread) * -1)


def one(f, bend=-80, lift=-10, inward=20):
    arm, elbow, hand = f.arms[1]; arm.rotation_euler = (rad(lift), rad(-8), 0); elbow.rotation_euler = (rad(bend), 0, rad(-inward))


def _cup(f, parent, loc):
    white = mat('china', '#fbf3e6', .25, coat=.5); rose = mat('rose', '#b23a55', .4); tea = mat('tea', '#8a4a22', .2)
    j = joint(parent, loc); lathe([(.05, 0), (.13, .012), (.15, .03), (.10, .025)], white, j); lathe([(.045, .02), (.085, .07), (.105, .15), (.095, .15), (.08, .08)], white, j); lathe([(.09, .135), (.092, .14)], tea, j); lathe([(.106, .105), (.108, .125)], rose, j)
    return j


def teacup(f): _cup(f, f.chest, (.02, -.52, .14)); return lambda x: before(x, -14, -84, -10)


def tray(f):
    wood = mat('tray', '#a5673a', .5, coat=.3); j = joint(f.chest, (0, -.56, .12)); box((.62, .40, .035), (0, 0, 0), wood, j, bevel=.015)
    _cup(f, j, (-.15, -.04, .02)); _cup(f, j, (.16, .02, .02)); return lambda x: before(x, -4, -86, -8)


def lantern(f):
    iron = mat('iron', '#4a4150', .4, metal=.6); glow = mat('glow', '#ffc46a', .5, emit=2.2); j = joint(f.chest, (.33, -.52, .02))
    lathe([(.11, -.02), (.13, .0), (.11, .04)], iron, j); lathe([(.08, .04), (.105, .13), (.08, .24)], glow, j); lathe([(.10, .24), (.09, .28), (.03, .33)], iron, j)
    strand([(-.10, 0, .26), (-.07, 0, .40), (.07, 0, .40), (.10, 0, .26)], .012, .012, iron, j, taper=False)
    L = D.lights.new('p', 'POINT'); L.energy = 16; L.color = (1, .62, .28); L.shadow_soft_size = .12; o = link(D.objects.new('p', L), j); o.location = (0, -.2, .2); return lambda x: one(x, -62, -30, 0)


def keys(f):
    brass = mat('key', '#e3b35a', .3, metal=.7); j = joint(f.chest, (.16, -.50, .16)); strand([(.08 * cos(a), 0, .08 * sin(a)) for a in [2 * pi * i / 12 for i in range(13)]], .012, .012, brass, j, taper=False)
    for a in (-.5, 0, .5): strand([(sin(a) * .08, -.01, -.08), (sin(a) * .24, -.02, -.27)], .016, .016, brass, j, taper=False); box((.05, .02, .05), (sin(a) * .24 + .02, -.02, -.26), brass, j, bevel=.006)
    return lambda x: one(x, -84, -8, 28)


def letters(f):
    paper = mat('paper', '#f0dfba', .8); ribbon = mat('ribbon', '#a32c49', .5); j = joint(f.chest, (0, -.44, .16)); j.rotation_euler = (rad(28), 0, 0)
    for k in range(4): box((.34, .22, .022), (0, 0, .026 * k), paper, j, (0, 0, rad((k % 3 - 1) * 5)), .006)
    box((.05, .235, .115), (0, 0, .038), ribbon, j, bevel=.006); return lambda x: before(x, -8, -80, -8)


def gloves(f):
    g = mat('glove', '#d8a24a', .8, second='#c58f3c')
    for arm, elbow, hand in f.arms: ball((0, 0, -.05), .105, g, hand, (.9, 1, 1.2)); ball((0, -.09, -.02), .045, g, hand); lathe([(.095, .0), (.115, .10)], g, hand)
    return None


def chest_box(f):
    wood = mat('box', '#8d5a34', .5, coat=.3, second='#7a4b2a'); brass = mat('lock', '#e0b35c', .3, metal=.7); j = joint(f.chest, (0, -.56, .10)); box((.52, .34, .20), (0, 0, .06), wood, j); box((.55, .37, .08), (0, 0, .20), wood, j); box((.08, .03, .09), (0, -.185, .15), brass, j, bevel=.01)
    return lambda x: before(x, -2, -84, -6)


def mug(f):
    steel = mat('steel', '#7e95a0', .3, metal=.6); green = mat('green', '#3e7d68', .35, coat=.4); j = joint(f.chest, (.20, -.52, .12)); lathe([(.075, 0), (.08, .02), (.085, .18), (.075, .18), (.07, .04)], green, j); lathe([(.086, .165), (.088, .185)], steel, j); return lambda x: one(x, -84, -8, 22)


def toolbox(f):
    red = mat('toolbox', '#b5413a', .4, coat=.4); steel = mat('steel', '#8b8894', .3, metal=.7); arm, elbow, hand = f.arms[1]; j = joint(hand, (.05, 0, -.16)); box((.18, .46, .20), (0, 0, -.14), red, j); box((.19, .47, .03), (0, 0, -.05), steel, j, bevel=.01)
    strand([(0, -.13, -.03), (0, -.10, .06), (0, .10, .06), (0, .13, -.03)], .02, .02, steel, j, taper=False)
    def pose(x): x.arms[1][0].rotation_euler = (rad(2), rad(-15), 0); x.arms[1][1].rotation_euler = (rad(-6), 0, 0)
    return pose


def folder(f):
    c = mat('folder', '#a8653a', .6); p = mat('sheet', '#f7efdd', .8); arm, elbow, hand = f.arms[0]; j = joint(f.chest, (-.27, -.32, .16)); j.rotation_euler = (rad(8), rad(6), rad(-24)); box((.34, .035, .44), (0, 0, 0), c, j, bevel=.012); box((.31, .028, .43), (0, -.018, .02), p, j, bevel=.004); box((.34, .014, .44), (0, -.038, 0), c, j, bevel=.004)
    def pose(x): x.arms[0][0].rotation_euler = (rad(6), rad(16), 0); x.arms[0][1].rotation_euler = (rad(-92), 0, rad(34))
    return pose


def show(f):
    hold = folder(f)
    def pose(x): hold(x); x.arms[1][0].rotation_euler = (rad(-18), rad(-16), 0); x.arms[1][1].rotation_euler = (rad(-70), rad(-24), 0)
    return pose


CAST = {
    'evelyn': dict(build=evelyn),
    'ada': dict(build=ada, things={'base_neutral': None, 'teacup': teacup, 'lantern': lantern, 'keys': keys, 'offer_tray': tray, 'letters_bundle': letters}),
    'rowan': dict(build=rowan, shoulders=.36, hips=.16, skin='#f0bf9f', things={'base_neutral': None, 'childhood_box': chest_box, 'garden_gloves': gloves, 'thermos_mug': mug, 'toolbox': toolbox}),
    'lucas': dict(build=lucas, shoulders=.35, hips=.15, things={'base_neutral': None, 'closed_folder': folder, 'explain': show, 'folder_present': show}),
}
