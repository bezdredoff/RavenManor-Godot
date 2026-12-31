"""Cuts figures out of the drawn sheets and moves them.

A sheet shows whole figures on plain ground. Evelyn is taken apart into legs, skirt,
forearms and the rest, so that she can walk; the others are only bent a little.
All lengths are pixels of the sheet, about 895 from the soles to the hair.
"""
import numpy as np
from math import sin, cos, pi, atan2, acos, degrees, radians, hypot
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd

W, H = 780, 1040          # the board a frame is put together on
AXIS, FLOOR = 390, 985    # where the figure stands on it
HEAD = 1.20               # heads are drawn larger, so that faces read on a phone


def load_figures(path, places=False):
    """The figures of a sheet from left to right: premultiplied RGBA arrays, 0..1."""
    a = np.asarray(Image.open(path).convert('RGB')).astype(np.float32)
    ground = np.median(np.concatenate([a[:6].reshape(-1, 3), a[-6:].reshape(-1, 3)]), 0)
    far = np.abs(a - ground).max(2); alpha = np.clip((far - 14) / 34, 0, 1)
    # Ground is what looks like it in one large even piece; pale skin only comes near it.
    spots, n = nd.label(far < 12); size = np.bincount(spots.ravel()); mean = nd.mean(far, spots, np.arange(n + 1))
    open_ground = (size >= 90) & (mean < 8); open_ground[0] = False; open_ground = open_ground[spots]
    alpha = np.where(nd.binary_dilation(open_ground, iterations=4), alpha, 1)
    colour = (a - ground * (1 - alpha[..., None])).clip(0, 255) / 255
    whole = np.dstack([np.minimum(colour, alpha[..., None]), alpha])
    marks, n = nd.label(nd.binary_dilation(alpha > .3, iterations=3)); out = []
    for k, box in enumerate(nd.find_objects(marks), 1):
        if (marks[box] == k).sum() < 12000: continue
        f = whole[box] * (marks[box] == k)[..., None]; solid = f[..., 3] > .12
        r = np.flatnonzero(solid.any(1)); c = np.flatnonzero(solid.any(0))
        out.append((box[1].start + c[0], box[0].start + r[0], f[r[0]:r[-1] + 1, c[0]:c[-1] + 1]))
    out.sort(key=lambda t: t[0]); return out if places else [f for _, _, f in out]


def sample(img, x, y):
    """The picture read at the places x, y; nothing outside it."""
    return np.dstack([nd.map_coordinates(img[..., k], [y, x], order=1, cval=0.) for k in range(4)])


GY, GX = np.mgrid[0:H, 0:W].astype(np.float32)


def board(img, axis):
    """Puts a cut figure on the board with its soles on the floor."""
    out = np.zeros((H, W, 4), np.float32); y = FLOOR - img.shape[0]; x = AXIS - round(axis)
    out[y:FLOOR, x:x + img.shape[1]] = img; return out


def over(low, high): return high + low * (1 - high[..., 3:])


def step(y, a, b):
    t = np.clip((y - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def big_head(img, x, chin, chest):
    """Enlarges everything above the chin; the change fades out towards the chest."""
    # the height grows by the same measure, so the neck is stretched, not cut
    rows = np.arange(H, dtype=np.float32); k = 1 + (HEAD - 1) * (1 - step(rows, chin, chest))
    new = chest - np.cumsum((k)[::-1])[::-1]                   # where a row of the drawing goes
    new += (rows - (chest - np.cumsum(np.ones(H))[::-1])) * 0
    shift = chest - np.interp(chest, rows, new); new = new + shift
    back = np.interp(GY[:, 0], new, rows); kk = np.interp(back, rows, k)
    return sample(img, x + (GX - x) / kk[:, None], np.repeat(back[:, None], W, 1))


def close_eyes(img, eyes, r):
    """Lids over the eyes, with lashes."""
    out = img.copy(); skin = None; layer = Image.new('RGBA', (W * 2, H * 2))
    d = ImageDraw.Draw(layer)
    for x, y in eyes:
        patch = img[y + r[1] + 5:y + r[1] + 10, x - 4:x + 5, :3].reshape(-1, 3); c = np.median(patch, 0)
        d.ellipse([2 * (x - r[0]), 2 * (y - r[1]), 2 * (x + r[0]), 2 * (y + r[1])], fill=tuple(int(v * 255) for v in c) + (255,))
        d.arc([2 * (x - r[0] + 1), 2 * (y - r[1] - 2), 2 * (x + r[0] - 1), 2 * (y + r[1] * .55)], 15, 165, fill=(58, 30, 26, 255), width=6)
    l = np.asarray(layer.filter(ImageFilter.GaussianBlur(1.6)).resize((W, H), Image.LANCZOS)).astype(np.float32) / 255
    l = np.dstack([l[..., :3] * l[..., 3:], l[..., 3]]); return over(out, l)


def breathe(img, t, waist, hem=None, sway=1.):
    """Chest up and down, a soft lag in the hair and the hem. t runs 0..1."""
    s = sin(2 * pi * t); up = 1 - step(GY, waist - 150, waist)
    y = GY + 4.2 * s * up; x = GX - 2.2 * sway * sin(2 * pi * t - .9) * (1 - step(GY, 120, waist - 60))
    if hem: x = x - 2.0 * sway * sin(2 * pi * t - 1.6) * step(GY, waist, hem) * (GY < hem + 30)
    return sample(img, x, y)


def turned(img, px, py, angle, dx=0., dy=0., sx=1., sy=1.):
    """Rotates about (px, py) clockwise on the screen, then moves."""
    c, s = cos(radians(angle)), sin(radians(angle)); u = GX - px - dx; v = GY - py - dy
    return sample(img, px + (c * u + s * v) / sx, py + (-s * u + c * v) / sy)
