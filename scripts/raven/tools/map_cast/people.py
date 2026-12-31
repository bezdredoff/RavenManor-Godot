"""Those who wait on the map: five directions, breathing and blinking."""
from figure import *
#            axis of each view, rows of the chin and the collar, eyes of the first three views, size of an eye
LOOK = {'ada': dict(axis=[115, 117, 115, 105, 117], neck=(150, 186), eyes=[[(93, 101), (140, 101)], [(115, 101), (148, 101)], [(144, 101)]], size=(12, 8), waist=320, hem=720),
        'rowan': dict(axis=[138, 128, 85, 110, 134], neck=(132, 172), eyes=[[(117, 80), (155, 80)], [(123, 76), (157, 76)], [(116, 78)]], size=(11, 7), waist=390, hem=None),
        'lucas': dict(axis=[120, 118, 75, 100, 118], neck=(140, 180), eyes=[[(100, 80), (139, 80)], [(104, 83), (131, 83)], [(108, 78)]], size=(9, 5), waist=400, hem=None)}


class Person:
    def __init__(self, who, sheet):
        self.look = l = LOOK[who]; self.open = []; self.shut = []
        for v, img in enumerate(load_figures(sheet)):
            dy = FLOOR - img.shape[0]; b = board(img, l['axis'][v]); dx = AXIS - l['axis'][v]
            neck = [n + dy for n in l['neck']]; self.dy = dy
            eyes = [(x + dx, y + dy) for x, y in l['eyes'][v]] if v < 3 else []
            s = close_eyes(b, eyes, l['size']) if eyes else b
            self.open.append(big_head(b, AXIS, *neck)); self.shut.append(big_head(s, AXIS, *neck))

    def frame(self, v, breath=0., blink=False):
        return breathe((self.shut if blink else self.open)[v], breath, self.look['waist'] + self.dy, self.look['hem'] and self.look['hem'] + self.dy, .6)


THINGS = {'ada': ['keys', 'lantern', 'letters_bundle', 'offer_tray', 'teacup'], 'rowan': ['childhood_box', 'garden_gloves', 'thermos_mug', 'toolbox'],
          'lucas': ['closed_folder', 'explain', 'folder_present']}


# Where the chin is on the sheet, the eyes left and right of it, the rows of chin and collar.
FACES = {'ada': dict(x=[343, 728, 1085, 1454, 1827], eyes=[(-19, 103), (19, 103)], neck=(142, 162)),
         'rowan': dict(x=[397, 849, 1301, 1751], eyes=[(-16, 87), (18, 86)], neck=(128, 154)),
         'lucas': dict(x=[310, 832, 1355], eyes=[(-18, 104), (19, 102)], neck=(160, 194))}


class Holder:
    """Somebody with a thing in the hands: one view, a little to the side."""
    def __init__(self, who, thing, sheet):
        n = THINGS[who].index(thing); l = LOOK[who]; f = FACES[who]; left, top, img = load_figures(sheet, True)[n]
        k = 895 / img.shape[0]; img = np.dstack([nd.zoom(img[..., c], k, order=1) for c in range(4)]); dy = FLOOR - img.shape[0]
        b = board(img, (f['x'][n] - left) * k); row = lambda y: round((y - top) * k) + dy
        shut = close_eyes(b, [(AXIS + round(x * k), row(y)) for x, y in f['eyes']], l['size'])
        self.open, self.shut = [big_head(i, AXIS, *map(row, f['neck'])) for i in (b, shut)]
        self.waist = l['waist'] + dy; self.hem = l['hem'] and l['hem'] + dy

    def frame(self, v, breath=0., blink=False):
        return breathe(self.shut if blink else self.open, breath, self.waist, self.hem, .6)
