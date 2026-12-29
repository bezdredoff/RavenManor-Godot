#!/usr/bin/env python3
"""Check pictures of the running game: compare_shots.py <picture> [<previous picture>]

The picture must not be blank. With a previous picture, the screen must have
changed since then. Prints the measured values, so a CI log shows them.
"""
import sys

from PIL import Image, ImageChops

MIN_COLOURS = 1000
MIN_CHANGED_PERCENT = 2.0


def main() -> int:
    picture = Image.open(sys.argv[1]).convert("RGB")
    colours = len(picture.resize((400, 400), Image.NEAREST).getcolors(400 * 400))
    print(f"{sys.argv[1]}: {picture.width}x{picture.height}, {colours} colours, middle {picture.getpixel((picture.width // 2, picture.height // 2))}")
    if colours < MIN_COLOURS:
        print("::error::The screen is blank or almost blank")
        return 1
    if len(sys.argv) > 2:
        before = Image.open(sys.argv[2]).convert("RGB")
        if before.size != picture.size:
            print("::error::The screen turned")
            return 1
        difference = ImageChops.difference(before, picture).convert("L").point(lambda v: 255 if v > 24 else 0)
        changed = 100.0 * difference.histogram()[255] / (picture.width * picture.height)
        print(f"changed since {sys.argv[2]}: {changed:.1f}%")
        if changed < MIN_CHANGED_PERCENT:
            print("::error::Nothing changed on the screen")
            return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
