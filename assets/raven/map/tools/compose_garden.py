#!/usr/bin/env python3
"""Compose the two pieces the painted manor lacks for chapter four.

The painting already has the garden and the closed conservatory. This script
builds a flagstone link between the two garden paths and the inside of the
conservatory from pieces of the same painting, so the light and brushwork match.
Coordinates are pixels of the painting (world = pixel + 128).
"""
from pathlib import Path

import cv2
import numpy as np

ROOT = Path(__file__).resolve().parents[4]
PROPS = ROOT / "assets/raven/map/props"
MAP = cv2.imread(str(ROOT / "a_detailed_top_down_isometric_game_map_illustratio.png")).astype(np.float32)
FINE = 4  # Lines are drawn four times larger and reduced.

PATH = (1006, 170, 1096, 200)
HALL = (1230, 0, 1590, 200)
OUTER = [(1318, 14), (1512, 14), (1571, 60), (1573, 150), (1541, 193), (1330, 193), (1277, 152), (1275, 60)]
FLOOR = [(1322, 50), (1508, 50), (1565, 82), (1567, 148), (1538, 188), (1332, 188), (1283, 150), (1281, 82)]
SILL = [(1238, 124), (1312, 124), (1312, 171), (1238, 166)]
STEEL, STEEL_LIGHT, INK = (74, 66, 70), (138, 126, 128), (22, 16, 20)


def crop(x0, y0, x1, y1):
    return MAP[y0:y1, x0:x1].copy()


def tiled(piece, height, width):
    rows, cols = piece.shape[:2]
    return np.tile(piece, (height // rows + 1, width // cols + 1, 1))[:height, :width]


def mask(points, box, feather=0.0):
    x0, y0, x1, y1 = box
    big = np.zeros(((y1 - y0) * FINE, (x1 - x0) * FINE), np.uint8)
    shape = np.array([[(x - x0) * FINE, (y - y0) * FINE] for x, y in points], np.int32)
    cv2.fillPoly(big, [shape], 255, cv2.LINE_AA)
    small = cv2.resize(big, (x1 - x0, y1 - y0), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
    return cv2.GaussianBlur(small, (0, 0), feather) if feather else small


def lay(canvas, colour, amount):
    canvas[:] = canvas * (1 - amount[..., None]) + colour * amount[..., None]


def lines(canvas, box, segments, colour, width):
    x0, y0, x1, y1 = box
    big = np.zeros(((y1 - y0) * FINE, (x1 - x0) * FINE), np.uint8)
    for a, b in segments:
        cv2.line(big, (int((a[0] - x0) * FINE), int((a[1] - y0) * FINE)),
                 (int((b[0] - x0) * FINE), int((b[1] - y0) * FINE)), 255, int(width * FINE), cv2.LINE_AA)
    lay(canvas, np.array(colour, np.float32), cv2.resize(big, (x1 - x0, y1 - y0), interpolation=cv2.INTER_AREA) / 255.0)


def ring(points):
    return list(zip(points, points[1:] + points[:1]))


def save(name, colour, alpha):
    image = np.dstack([np.clip(colour, 0, 255), np.clip(alpha, 0, 1) * 255]).round().astype(np.uint8)
    cv2.imwrite(str(PROPS / name), image)


def garden_path():
    x0, y0, x1, y1 = PATH
    stones = np.hstack([crop(1092, 140, 1182, 158)] * 2)[:, :x1 - x0]
    canvas = crop(*PATH)
    band = np.zeros(canvas.shape[:2], np.float32)
    band[8:26, :] = 1
    laid = canvas.copy()
    laid[8:26, :] = stones
    # A darker kerb on both sides, like the other paths.
    for row in (7, 8, 25, 26):
        laid[row] = laid[row] * 0.35 + np.array((60, 70, 82), np.float32) * 0.65
        band[row] = 1
    band[:, :8] *= np.linspace(0, 1, 8)
    band[:, -8:] *= np.linspace(1, 0, 8)
    # The house wall stays in front of the stones.
    band[:, 1078 - x0:] *= (np.arange(y1 - y0) + y0 < 186)[:, None]
    save("garden_path.png", laid, band)


def plant(left, top, pot):
    """Cut a painted hall plant out: its leaves by colour, its pot by outline."""
    box = (left, top, left + 74, top + 88)
    piece = crop(*box)
    hue = cv2.cvtColor(piece.astype(np.uint8), cv2.COLOR_BGR2HSV)
    ys, xs = np.mgrid[0:88, 0:74]
    inside = ((xs - 33) / 33.0) ** 2 + ((ys - 32) / 32.0) ** 2 < 1
    leaves = ((hue[..., 0] > 17) & (hue[..., 0] < 95) & inside).astype(np.uint8)
    leaves = cv2.morphologyEx(leaves, cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8))
    count, labels, stats, _ = cv2.connectedComponentsWithStats(leaves)
    for index in range(1, count):
        if stats[index, cv2.CC_STAT_AREA] < 12:
            leaves[labels == index] = 0
    shape = mask([(left + x, top + y) for x, y in pot], box)
    return piece, np.maximum(cv2.GaussianBlur(leaves.astype(np.float32), (0, 0), 0.5), shape)


def put(canvas, box, piece, alpha, left, top):
    y, x = top - box[1], left - box[0]
    h, w = piece.shape[:2]
    lay(canvas[y:y + h, x:x + w], piece, alpha)


def shadow(canvas, box, centre, size, strength=0.45):
    ys, xs = np.mgrid[box[1]:box[3], box[0]:box[2]]
    far = ((xs - centre[0]) / size[0]) ** 2 + ((ys - centre[1]) / size[1]) ** 2
    lay(canvas, np.array((12, 8, 16), np.float32), (np.clip(1 - far, 0, 1) * strength).astype(np.float32))


def bed(canvas, box, area, flowers):
    """A timber bed with painted flowers from the garden in it."""
    x0, y0, x1, y1 = area
    shadow(canvas, box, ((x0 + x1) / 2, y1 + 1), ((x1 - x0) * 0.6, 9))
    wood = [(x0, y0 + 14), (x1, y0 + 14), (x1, y1), (x0, y1)]
    lay(canvas, np.array((38, 66, 112), np.float32), mask(wood, box))
    lines(canvas, box, [((x0, y0 + 20), (x1, y0 + 20)), ((x0, y1 - 5), (x1, y1 - 5))], (28, 46, 80), 1.2)
    lines(canvas, box, [((x0, y1 - 9), (x1, y1 - 9))], (60, 98, 158), 1.0)
    lines(canvas, box, ring(wood), INK, 1.4)
    piece = tiled(crop(*flowers), y1 - y0 - 8, x1 - x0 - 2)
    height, width = piece.shape[:2]
    edge = np.ones((height, width), np.float32)
    # Leaves end in an uneven line above and hang over the timber below.
    wave = 2.5 + 2.0 * np.sin(np.arange(width) * 0.55) + 1.5 * np.sin(np.arange(width) * 0.23 + 1)
    rows = np.arange(height)[:, None]
    edge *= np.clip(rows - wave, 0, 1) * np.clip(height - rows - wave, 0, 1)
    put(canvas, box, piece, edge, x0 + 1, y0)


def conservatory():
    box = HALL
    x0, y0, x1, y1 = box
    canvas = crop(*box)
    outer, floor = mask(OUTER, box), np.maximum(mask(FLOOR, box), mask(SILL, box))
    # Night garden behind the glass.
    leaves = cv2.GaussianBlur(tiled(crop(1060, 0, 1240, 70), y1 - y0, x1 - x0), (0, 0), 1.2)
    lay(canvas, leaves * 0.5 + np.array((58, 40, 22), np.float32) * 0.6, outer)
    panes = [((x, 14), (x, 50)) for x in range(1342, 1512, 24)]
    panes += [((1318, 32), (1512, 32)), ((1318, 32), (1275, 72)), ((1512, 32), (1571, 72)),
              ((1296, 36), (1300, 68)), ((1541, 38), (1537, 68))]
    lines(canvas, box, panes, STEEL, 2.6)
    lines(canvas, box, panes, STEEL_LIGHT, 0.8)
    # Kitchen tiles, a little greener here.
    tile = tiled(crop(1093, 571, 1126, 624), y1 - y0, x1 - x0)
    light = np.ones(tile.shape[:2], np.float32) * 0.66
    ys, xs = np.mgrid[y0:y1, x0:x1]
    for lamp in ((1306, 104), (1420, 118), (1530, 112)):
        light += 0.42 * np.exp(-(((xs - lamp[0]) / 60.0) ** 2 + ((ys - lamp[1]) / 42.0) ** 2))
    lay(canvas, tile * light[..., None] * np.array((0.88, 1.0, 0.98), np.float32), floor)
    lines(canvas, box, [((1322, 51), (1508, 51)), ((1508, 51), (1565, 83)), ((1281, 83), (1322, 51))], INK, 3)
    lines(canvas, box, ring(OUTER), INK, 6.5)
    lines(canvas, box, ring(OUTER), STEEL, 4.5)
    lines(canvas, box, ring(OUTER), STEEL_LIGHT, 1.2)
    # The doorway in the west side, with the same gold sill as inside the house.
    lay(canvas, tile * light[..., None], mask(SILL, box))
    lines(canvas, box, [((1238, 123), (1290, 123)), ((1238, 167), (1290, 167))], INK, 5)
    lines(canvas, box, [((1238, 123), (1290, 123)), ((1238, 167), (1290, 167))], STEEL_LIGHT, 2)
    lines(canvas, box, [((1277, 126), (1277, 164))], (24, 58, 92), 6)
    lines(canvas, box, [((1277, 126), (1277, 164))], (120, 214, 252), 3)
    bed(canvas, box, (1328, 42, 1398, 78), (902, 200, 972, 228))
    bed(canvas, box, (1424, 42, 1500, 78), (1530, 236, 1606, 264))
    west = [(20, 60), (25, 57), (31, 55), (31, 40), (35, 40), (35, 55), (41, 58), (44, 63), (43, 74), (40, 82), (32, 85), (24, 82), (21, 74)]
    east = [(27, 60), (32, 57), (37, 55), (37, 40), (41, 40), (41, 55), (47, 58), (50, 63), (49, 74), (46, 82), (39, 85), (31, 82), (28, 74)]
    for source, at in (((665, 665, west), (1510, 48)), ((936, 665, east), (1278, 40))):
        piece, alpha = plant(*source)
        shadow(canvas, box, (at[0] + 36, at[1] + 82), (24, 9))
        put(canvas, box, piece, alpha, *at)
    # The roofs of the house stand in front of the south-west corner.
    whole = np.clip(outer + mask([(1236, 120), (1292, 120), (1292, 170), (1236, 170)], box), 0, 1)
    ring_mask = mask([(1312, 8), (1518, 8), (1577, 56), (1579, 154), (1545, 198), (1324, 198), (1271, 156), (1269, 56)], box)
    whole = np.maximum(whole, ring_mask)
    whole[(ys >= 170) & (xs < 1346)] = 0
    whole[(ys >= 187) & (xs < 1406)] = 0
    save("conservatory_inside.png", canvas, whole)


if __name__ == "__main__":
    garden_path()
    conservatory()
    print("composed")
