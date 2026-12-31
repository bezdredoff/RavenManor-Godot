#!/usr/bin/env python3
"""Put 78 tarot pictures into the one frame the game shows.

    python3 scripts/raven/tools/fortune/bake_tarot_deck.py <folder> [--scans]

The folder holds one picture a card, named by the card id of
data/raven/fortune.v1.json: m00..m21, w01..w14, c01..c14, s01..s14, p01..p14
(.png, .webp or .jpg). Every picture is cut to the inside of the frame, so any
size works; 864x1504 needs no cutting. A deck may be replaced card by card:
files that are not in the folder stay as they are.

--scans is for the temporary 1909 deck: it takes the file names of its source,
drops the black edge and the English title.

Needs Pillow.
"""
import argparse
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageOps

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / "assets/raven/fortune/cards"
CARDS = json.loads((ROOT / "data/raven/fortune.v1.json").read_text(encoding="utf-8"))["cards"]
CARD = (320, 532)
EDGE = 16
SUITS = {"w": "Wands", "c": "Cups", "s": "Swords", "p": "Pentacles"}
PLUM = "#2c1748"
GOLD = ((0.0, "#fff0c0"), (0.45, "#d9a951"), (0.62, "#a06c2a"), (1.0, "#f0cf86"))
FINE = 4


def rounded(box, radius, width=0):
    """A smooth mask of a rounded rectangle, or of its outline."""
    mask = Image.new("L", (CARD[0] * FINE, CARD[1] * FINE))
    box = tuple(round(side * FINE) - (1 if index > 1 else 0) for index, side in enumerate(box))
    draw = ImageDraw.Draw(mask)
    if width:
        draw.rounded_rectangle(box, radius * FINE, outline=255, width=width * FINE)
    else:
        draw.rounded_rectangle(box, radius * FINE, fill=255)
    return mask.resize(CARD, Image.LANCZOS)


def golden():
    """Gold that runs from corner to corner."""
    line = Image.new("RGB", (256, 1))
    for x in range(256):
        share = x / 255
        for (start, first), (end, last) in zip(GOLD, GOLD[1:]):
            if share <= end:
                line.putpixel((x, 0), Image.blend(Image.new("RGB", (1, 1), first), Image.new("RGB", (1, 1), last),
                                                  (share - start) / (end - start)).getpixel((0, 0)))
                break
    index = Image.new("L", CARD)
    index.putdata([round((x / CARD[0] + y / CARD[1]) * 127) for y in range(CARD[1]) for x in range(CARD[0])])
    picture = Image.merge("RGB", [index.point([line.getpixel((v, 0))[c] for v in range(256)]) for c in range(3)])
    return picture


def scan(folder, card):
    """The scans carry a black edge; aces, courts and majors also a title below."""
    kind, number = card[0], int(card[1:])
    name = f"{number:02d}-*" if kind == "m" else f"{SUITS[kind]}{number:02d}.*"
    titled = kind == "m" or number == 1 or number > 10
    return Image.open(next(folder.glob(name))).convert("RGB").crop((9, 10, 291, 485 if titled else 517))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--scans", action="store_true")
    args = parser.parse_args()
    gold = golden()
    shape = rounded((0, 0, *CARD), 20)
    window = rounded((EDGE, EDGE, CARD[0] - EDGE, CARD[1] - EDGE), 8)
    lines = [rounded((3, 3, 317, 529), 18, 4), rounded((13, 13, 307, 519), 10, 3)]
    OUT.mkdir(parents=True, exist_ok=True)
    done = 0
    for card in CARDS:
        if args.scans:
            picture = scan(args.folder, card["id"])
        else:
            files = [f for f in args.folder.glob(card["id"] + ".*") if f.suffix.lower() in (".png", ".webp", ".jpg", ".jpeg")]
            if not files:
                continue
            picture = Image.open(files[0]).convert("RGB")
        inside = (CARD[0] - 2 * EDGE, CARD[1] - 2 * EDGE)
        ready = Image.new("RGB", CARD, PLUM)
        ready.paste(ImageOps.fit(picture, inside, Image.LANCZOS), (EDGE, EDGE), window.crop((EDGE, EDGE, EDGE + inside[0], EDGE + inside[1])))
        for line in lines:
            ready.paste(gold, (0, 0), line)
        ready.putalpha(shape)
        ready.save(OUT / f"{card['id']}.webp", quality=86, method=6)
        done += 1
    print(f"{done} of {len(CARDS)} cards are ready in {OUT.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
