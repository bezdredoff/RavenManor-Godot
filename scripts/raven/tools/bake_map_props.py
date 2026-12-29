#!/usr/bin/env python3
"""Paint the hand-drawn map props into the look of the approved manor painting.

Every SVG in assets/raven/map/props is a line drawing. Beside the painting its
black contours and flat fills read as stickers, so the game shows baked copies:
thin warm contours, a lit upper-left edge, brush mottling and the candle-warm
palette of the place where the prop stands, at the painting's own resolution.

    python3 scripts/raven/tools/bake_map_props.py

Needs Pillow, numpy, opencv-python and cairosvg. No image generation.
"""
from __future__ import annotations

import io
import json
import re
from pathlib import Path

import cairosvg
import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
PLACES = ROOT / "data/raven/manor_story_places.v1.json"
PAINTING = ROOT / "a_detailed_top_down_isometric_game_map_illustratio.png"
SOURCES = ROOT / "assets/raven/map/props"
BAKED = SOURCES / "painted"
WORLD_OFFSET = 128
OVERSAMPLE = 8
CONTOUR = "#2b150d"


def luminance(color: str) -> float:
    digits = color.lstrip("#")
    if len(digits) == 3:
        digits = "".join(c * 2 for c in digits)
    return sum(int(digits[i:i + 2], 16) * k for i, k in ((0, 0.3), (2, 0.59), (4, 0.11)))


def soften_contours(svg: str) -> str:
    def tag(match: re.Match) -> str:
        text = match.group(0)
        stroke = re.search(r'stroke="(#[0-9a-fA-F]+)"', text)
        if stroke and luminance(stroke.group(1)) < 52:
            text = re.sub(r'stroke-width="([\d.]+)"',
                          lambda width: f'stroke-width="{float(width[1]) * 0.62:.2f}"', text)
            text = text.replace(stroke.group(0), f'stroke="{CONTOUR}"')
        return text
    return re.sub(r"<[a-zA-Z][^>]*>", tag, svg)


def bake(svg: str, spot: np.ndarray, rng: np.random.Generator) -> Image.Image:
    height, width = spot.shape[:2]
    big = (width * OVERSAMPLE, height * OVERSAMPLE)
    png = cairosvg.svg2png(bytestring=soften_contours(svg).encode(), output_width=big[0], output_height=big[1])
    pixels = np.array(Image.open(io.BytesIO(png)).convert("RGBA")).astype(np.float32)
    alpha, color = pixels[..., 3] / 255, pixels[..., :3]
    # A lit edge on the upper left and a shade on the lower right of each form.
    light = cv2.cvtColor(color.astype(np.uint8), cv2.COLOR_RGB2GRAY).astype(np.float32) * alpha
    light = cv2.GaussianBlur(light, (0, 0), OVERSAMPLE * 0.8)
    step = np.float32([[1, 0, OVERSAMPLE * 0.9], [0, 1, OVERSAMPLE * 0.9]])
    color = color + ((light - cv2.warpAffine(light, step, big)) * 0.45)[..., None]
    # Mottling at the size of the painting's own brush strokes.
    mottle = np.zeros((big[1], big[0]), np.float32)
    for size, strength in ((1, 9), (2.2, 7), (5, 6)):
        grain = rng.standard_normal((int(height / size) + 2, int(width / size) + 2)).astype(np.float32)
        mottle += cv2.resize(grain, big, interpolation=cv2.INTER_CUBIC) * strength
    color = color * (1 + mottle[..., None] / 170)
    small = cv2.resize(np.dstack([np.clip(color, 0, 255) * alpha[..., None], alpha * 255]),
                       (width, height), interpolation=cv2.INTER_AREA)
    cover = small[..., 3:] / 255
    color = np.where(cover > 0, small[..., :3] / np.maximum(cover, 1e-3), 0)
    lab = cv2.cvtColor(np.clip(color, 0, 255).astype(np.uint8), cv2.COLOR_RGB2LAB).astype(np.float32)
    around = cv2.cvtColor(spot, cv2.COLOR_RGB2LAB).astype(np.float32).reshape(-1, 3)
    down, across = np.mgrid[0:height, 0:width]
    fall = across / width * 0.35 + down / height * 0.65
    tone = np.clip((lab[..., 0] / 255 - 0.45) * 1.18 + 0.43, 0.02, 0.97) * (1.10 - 0.30 * fall)
    lab[..., 0] = tone * 255 * np.where(tone > 0.8, 0.95, 1)
    for channel, candle in ((1, 134.0), (2, 142.0)):
        warmth = (around[:, channel].mean() + candle) * 0.5
        lab[..., channel] = 128 + (lab[..., channel] - 128) * 1.06 + (warmth - 128) * 0.42
    color = cv2.cvtColor(np.clip(lab, 0, 255).astype(np.uint8), cv2.COLOR_LAB2RGB)
    return Image.fromarray(np.dstack([color, np.clip(small[..., 3], 0, 255).astype(np.uint8)]))


def main() -> None:
    painting = np.array(Image.open(PAINTING).convert("RGB"))
    BAKED.mkdir(exist_ok=True)
    done: set[str] = set()
    for prop in json.loads(PLACES.read_text(encoding="utf-8"))["props"]:
        x, y, width, height = (int(v) for v in prop["worldRect"])
        x, y = x - WORLD_OFFSET, y - WORLD_OFFSET
        for key in ("texture", "closedTexture", "openTexture"):
            name = Path(prop.get(key, "")).stem
            source = SOURCES / f"{name}.svg"
            if not name or name in done or not source.exists():
                continue
            done.add(name)
            # The same seed for every prop keeps a repeated run byte-identical.
            image = bake(source.read_text(encoding="utf-8"), painting[y:y + height, x:x + width],
                         np.random.default_rng(7))
            image.save(BAKED / f"{name}.png")
    print(f"baked {len(done)} props")


if __name__ == "__main__":
    main()
