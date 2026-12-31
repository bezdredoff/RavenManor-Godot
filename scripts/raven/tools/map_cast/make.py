"""Renders the people of the manor map into sprite sheets.

Needs the Blender module (`pip install bpy pillow`). Then:
  python make.py OUT_DIR evelyn             Evelyn: walk, idle and gesture sheets
  python make.py OUT_DIR ada:keys rowan:toolbox   people who wait on the map
Sheets and cast.json go to assets/raven/chibi/map_cast. OUT_DIR keeps the raw frames:
a frame that is already there is not rendered again.

Directions are 0 (towards the viewer), 45, 90 (to the right), 135 and 180 (away);
the game mirrors them for the left side.
"""
import json, os, sys, math
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
from figure import *; from cast import CAST
from PIL import Image
CELL = (208, 304); WALK = 16; IDLE = 8; GESTURE = 14
TARGET = os.path.join(HERE, '../../../../assets/raven/chibi/map_cast')


def feet_px():
    """Where the floor point under the figure falls in a cell."""
    p = rad(CAMERA_PITCH); down = 1.52 * cos(p); unit = CELL[1] / 3.78
    return [CELL[0] / 2, CELL[1] / 2 + down * unit], unit


def main(out, names):
    os.makedirs(TARGET, exist_ok=True); os.makedirs(out, exist_ok=True)
    for name in names:
        who, _, thing = name.partition(':'); stage(*CELL, samples=28)
        bpy.context.scene.render.threads_mode = 'FIXED'; bpy.context.scene.render.threads = 2
        look = dict(CAST[who]); f = Figure(look); make = look.get('things', {}).get(thing)
        if make: look['pose'] = make(f)
        label = who if not thing else f'{who}_{thing}'
        def sheet(kind, dirs, columns, pose):
            page = Image.new('RGBA', (CELL[0] * columns, CELL[1] * len(dirs)))
            for r, a in enumerate(dirs):
                f.turn(a)
                for c in range(columns):
                    p = f'{out}/{label}_{kind}_{a}_{c}.png'
                    if not os.path.exists(p): pose(c); render(p)
                    page.paste(Image.open(p), (c * CELL[0], r * CELL[1]))
            page.save(f'{TARGET}/{label}_{kind}.webp', quality=90, alpha_quality=95, method=6)
        def idle(c):                          # the last column is a blink
            f.blink(c == IDLE); t = 0. if c == IDLE else c / IDLE; f.stand(t, .6 * sin(2 * pi * t)); 
        sheet('idle', (0, 45, 90, 135, 180) if not thing else (0, 45, 90), IDLE + 1, idle); f.blink(False)
        if not thing:
            sheet('walk', (0, 45, 90, 135, 180), WALK, lambda c: f.walk(c / WALK))
            sheet('gesture', (0, 45), GESTURE, lambda c: f.gesture(c / (GESTURE - 1)))
    feet, unit = feet_px()
    json.dump({'cell': CELL, 'feet': [round(x, 2) for x in feet], 'heightPx': round(3.05 * unit, 1), 'walkFrames': WALK, 'idleFrames': IDLE,
        'gestureFrames': GESTURE, 'cyclePx': round(WALK_CYCLE * unit, 2), 'source': 'scripts/raven/tools/map_cast'}, open(f'{TARGET}/cast.json', 'w'), indent=2)


if __name__ == '__main__': main(sys.argv[1], sys.argv[2:])
