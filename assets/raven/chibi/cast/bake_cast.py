#!/usr/bin/env python3
"""Bake standing map figures of Ada, Rowan and Lucas from accepted VN portraits.

The map uses mildly chibi proportions (about four heads), as Evelyn does, so a
portrait is not merely shrunk: the head keeps its size, the body is drawn
narrower and shorter under it, and the feet stand on the pivot of Evelyn's
frames (256x512, pivot 128,480). Run with --check to compare committed pixels.
"""
import argparse
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
PORTRAITS = HERE.parents[1] / "characters"
FRAME = (256, 512)
PIVOT = (128, 480)
WIDTH = 0.64
TORSO, LEGS = 0.60, 0.47
# Per person, in portrait pixels: head outline below the ears, neck point,
# how far the head is turned clockwise and moved, how far the collar is tucked up, collar row, hip row, and the figure's height in the frame (Evelyn is 448).
CAST = {
    "ada": {"jaw": [(330, 0), (330, 300), (420, 300), (500, 326), (590, 326), (665, 300), (760, 300), (760, 0)],
            "neck": (546, 330), "lift": 12, "body": 338, "hip": 800, "height": 448,
            "poses": ["base_neutral", "offer_tray", "teacup", "keys", "lantern", "letters_bundle"]},
    "rowan": {"jaw": [(260, 0), (260, 230), (450, 240), (478, 286), (530, 300), (560, 298), (596, 258), (618, 224), (800, 214), (800, 0)],
              "neck": (548, 306), "turn": 9, "shift": (18, 0), "lift": 27, "body": 290, "hip": 860, "height": 470,
              "poses": ["base_neutral", "toolbox", "thermos_mug", "childhood_box", "garden_gloves"]},
    "lucas": {"jaw": [(300, 0), (300, 215), (484, 215), (502, 246), (526, 276), (545, 280), (570, 280), (605, 240), (640, 212), (800, 212), (800, 0)],
              "neck": (556, 296), "lift": 30, "body": 282, "hip": 860, "height": 468,
              "poses": ["base_neutral", "closed_folder", "folder_present", "explain"]},
}


def premultiplied(image):
    data = np.asarray(image, dtype=np.float32) / 255.0
    data = data.copy()
    data[..., :3] *= data[..., 3:]
    return data


def resized(data, width, height):
    channels = [Image.fromarray(data[..., i]).resize((width, height), Image.LANCZOS) for i in range(4)]
    return np.clip(np.stack([np.asarray(c) for c in channels], -1), 0, 1)


def over(canvas, layer, left, top):
    h, w = layer.shape[:2]
    y0, x0 = max(0, top), max(0, left)
    y1, x1 = min(canvas.shape[0], top + h), min(canvas.shape[1], left + w)
    part = layer[y0 - top:y1 - top, x0 - left:x1 - left]
    canvas[y0:y1, x0:x1] = part + canvas[y0:y1, x0:x1] * (1 - part[..., 3:])


def turned(head, spec):
    """Straighten a head that the portrait tilts; at map size a tilt looks broken."""
    if "turn" not in spec:
        return head
    channels = [Image.fromarray(head[..., i]).rotate(
        -spec["turn"], Image.BICUBIC, center=spec["neck"], translate=spec["shift"]) for i in range(4)]
    return np.clip(np.stack([np.asarray(c) for c in channels], -1), 0, 1)


def bake(person, pose):
    spec = CAST[person]
    source = premultiplied(Image.open(PORTRAITS / person / f"{pose}.webp").convert("RGBA"))
    height, width = source.shape[:2]
    mask = Image.new("L", (width, height), 0)
    ImageDraw.Draw(mask).polygon(spec["jaw"], fill=255)
    mask = np.asarray(mask.filter(ImageFilter.GaussianBlur(3)), dtype=np.float32)[..., None] / 255.0
    head = source * mask
    neck_x, neck_y = spec["neck"]
    feet = int(np.nonzero(source[..., 3].max(1) > 0.5)[0][-1]) + 1
    canvas = np.zeros((height, width, 4), np.float32)
    # The collar is tucked up under the chin: the head is laid over it afterwards.
    top = neck_y - round((neck_y - spec["body"]) * TORSO) - spec["lift"]
    body_width = round(width * WIDTH)
    left = round(neck_x - neck_x * WIDTH)
    row = top
    for start, end, scale in [(spec["body"], spec["hip"], TORSO), (spec["hip"], feet, LEGS)]:
        rows = round((end - start) * scale)
        # Two spare rows on each side keep the seam between the parts invisible.
        pad = 20
        a, b = max(0, start - pad), min(height, end + pad)
        part = source[a:b].copy()
        whole = resized(part, body_width, round((b - a) * scale))
        skip = round((start - a) * scale)
        over(canvas, whole[skip:skip + rows], left, row)
        row += rows
    over(canvas, turned(head, spec), 0, 0)
    top_row = int(np.nonzero(canvas[..., 3].max(1) > 0.5)[0][0])
    scale = spec["height"] / (row - top_row)
    small = resized(canvas, round(width * scale), round(height * scale))
    # Feet centre on the pivot.
    foot_rows = small[round((row - 40) * scale):round(row * scale), :, 3]
    columns = np.nonzero(foot_rows.max(0) > 0.5)[0]
    centre = (int(columns[0]) + int(columns[-1])) // 2
    frame = np.zeros((FRAME[1], FRAME[0], 4), np.float32)
    over(frame, small, PIVOT[0] - centre, PIVOT[1] - round(row * scale))
    alpha = frame[..., 3:]
    frame[..., :3] = np.where(alpha > 0.002, frame[..., :3] / np.maximum(alpha, 0.002), 0)
    frame[alpha[..., 0] <= 0.002] = 0
    return Image.fromarray((np.clip(frame, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    check = parser.parse_args().check
    failed = False
    for person, spec in CAST.items():
        for pose in spec["poses"]:
            path = HERE / f"{person}_{pose}.png"
            image = bake(person, pose)
            if check:
                old = np.asarray(Image.open(path).convert("RGBA"), dtype=np.int16)
                if np.abs(old - np.asarray(image, dtype=np.int16)).max() > 2:
                    failed = True
                    print("differs:", path.name)
            else:
                image.save(path, optimize=True)
    print("FAILED" if failed else "PASS: map figures match their portraits" if check else "baked")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
