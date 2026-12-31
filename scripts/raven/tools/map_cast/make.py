"""Builds the sprite sheets of the people on the manor map from the drawn sheets.

    python3 scripts/raven/tools/map_cast/make.py [evelyn_walk ada_base_neutral ...]

Needs numpy, scipy and pillow. Without names it builds everything. The drawn sheets
are in sheets/ (see README.md there), the results in assets/raven/chibi/map_cast.
Rows are the directions 0 (towards the viewer), 45, 90 (to the right), 135 and 180
degrees; the game mirrors them for the left side. Who holds a thing has one row.
"""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from multiprocessing import Pool
from figure import *
from evelyn import Evelyn, Wave, VIEWS
from people import Person, Holder, THINGS
CELL = (208, 304); WALK = 16; IDLE = 8; GESTURE = 14
HEIGHT_PX = 245.; FEET = (104., 260.92)
LIGHT = 1.08                                             # the carpets are as dark as her skirt
SCALE = .2634                                            # sheet to cell
SHEETS = os.path.join(HERE, 'sheets'); TARGET = os.path.join(HERE, '../../../../assets/raven/chibi/map_cast')


def cell(a):
    """A frame at the size of the game, its floor point on FEET."""
    rgba = Image.fromarray((np.dstack([np.minimum(a[..., :3] * LIGHT, a[..., 3:]), a[..., 3]]).clip(0, 1) * 255).round().astype(np.uint8), 'RGBa')
    box = (AXIS - FEET[0] / SCALE, FLOOR - FEET[1] / SCALE); box += (box[0] + CELL[0] / SCALE, box[1] + CELL[1] / SCALE)
    pad = Image.new('RGBa', (W + 400, H + 400)); pad.paste(rgba, (200, 200))
    return pad.resize(CELL, Image.LANCZOS, box=[v + 200 for v in box]).convert('RGBA')


def sheet(name, rows):
    page = Image.new('RGBA', (CELL[0] * len(rows[0]), CELL[1] * len(rows)))
    for r, row in enumerate(rows):
        for c, f in enumerate(row): page.paste(cell(f), (c * CELL[0], r * CELL[1]))
    page.save(f'{TARGET}/{name}.webp', quality=92, alpha_quality=96, method=6)


def idle(frame, views):                                  # the last column is a blink
    return [[frame(v, c / IDLE if c < IDLE else 0., c == IDLE) for c in range(IDLE + 1)] for v in views]


def build(name):
    if name.startswith('evelyn'):
        if name == 'evelyn_gesture':
            w = Wave(f'{SHEETS}/evelyn_wave.webp'); row = [w.frame(n) for n in range(GESTURE)]; return sheet(name, [row, row])
        e = Evelyn(f'{SHEETS}/evelyn_turnaround.webp')
        if name == 'evelyn_walk': return sheet(name, [[e.frame(v, walk=c / WALK) for c in range(WALK)] for v in VIEWS])
        return sheet(name, idle(lambda v, t, b: e.frame(v, breath=t, blink=b), VIEWS))
    who, _, thing = name.partition('_')
    if thing == 'base_neutral': return sheet(name + '_idle', idle(Person(who, f'{SHEETS}/{who}_turnaround.webp').frame, range(5)))
    sheet(name + '_idle', idle(Holder(who, thing, f'{SHEETS}/{who}_things.webp').frame, [0]))


ALL = ['evelyn_walk', 'evelyn_idle', 'evelyn_gesture', 'ada_base_neutral', 'rowan_base_neutral'] + [f'{w}_{t}' for w in THINGS for t in THINGS[w]]
if __name__ == '__main__':
    with Pool(4) as pool: pool.map(build, sys.argv[1:] or ALL, 1)
    json.dump({'cell': CELL, 'feet': FEET, 'heightPx': HEIGHT_PX, 'walkFrames': WALK, 'idleFrames': IDLE, 'gestureFrames': GESTURE,
        'cyclePx': round(Evelyn.CYCLE * SCALE, 2), 'source': 'scripts/raven/tools/map_cast'}, open(f'{TARGET}/cast.json', 'w'), indent=2)
