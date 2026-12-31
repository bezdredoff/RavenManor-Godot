"""Makes assets/raven/map/crisp from the approved painting and the story things.

    pip install ncnn pillow numpy
    python3 scripts/raven/tools/sharpen_map.py <folder with realesrgan-x4plus-anime.param/.bin>

The model is in the Real-ESRGAN release archive (BSD-3-Clause). The originals are
only read. The painting takes about five minutes on four cores.
"""
import glob
import os
import sys

import ncnn
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../..')
PAINTING = ROOT + '/a_detailed_top_down_isometric_game_map_illustratio.png'
MAP = ROOT + '/assets/raven/map/'
PAD, TILE = 12, 200


def unit(image): return np.asarray(image).astype(np.float32) / 255
def picture(a): return Image.fromarray((a.clip(0, 1) * 255).round().astype(np.uint8))


def enlarge(net, a):
    """Four times larger, tile by tile."""
    H, W, _ = a.shape
    out = np.zeros((H * 4, W * 4, 3), np.float32)
    pad = np.pad(a, ((PAD, PAD), (PAD, PAD), (0, 0)), 'edge')
    for y in range(0, H, TILE):
        for x in range(0, W, TILE):
            h, w = min(TILE, H - y), min(TILE, W - x)
            run = net.create_extractor()
            run.input('data', ncnn.Mat(pad[y:y + h + 2 * PAD, x:x + w + 2 * PAD].transpose(2, 0, 1).copy()))
            o = np.array(run.extract('output')[1]).transpose(1, 2, 0)
            out[y * 4:(y + h) * 4, x * 4:(x + w) * 4] = o[PAD * 4:(PAD + h) * 4, PAD * 4:(PAD + w) * 4]
    return out


def sharpen(net, rgb):
    """Twice as large: mostly the model, a little of the plain enlargement, slightly brighter."""
    size = (rgb.shape[1] * 2, rgb.shape[0] * 2)
    model = unit(picture(enlarge(net, rgb)).resize(size, Image.LANCZOS))
    plain = unit(picture(rgb).resize(size, Image.LANCZOS))
    return ImageEnhance.Color(picture((model * .78 + plain * .22).clip(0, 1) ** .88)).enhance(1.07)


def spread(rgba):
    """Carries the colours of the edge under the transparent part, so no dark rim appears."""
    alpha = rgba[..., 3:].copy()
    rgb = rgba[..., :3] * alpha
    for radius in (1, 2, 4, 8, 16):
        soft = unit(picture(np.concatenate([rgb, alpha], 2)).filter(ImageFilter.GaussianBlur(radius)))
        rest = 1 - alpha.clip(0, 1)
        rgb, alpha = rgb + soft[..., :3] * rest, alpha + soft[..., 3:] * rest
    return (rgb / np.maximum(alpha, 1e-3)).clip(0, 1)


def main():
    net = ncnn.Net()
    net.load_param(sys.argv[1] + '/realesrgan-x4plus-anime.param')
    net.load_model(sys.argv[1] + '/realesrgan-x4plus-anime.bin')
    os.makedirs(MAP + 'crisp/props', exist_ok=True)
    for file in glob.glob(MAP + 'props/*.png') + glob.glob(MAP + 'props/painted/*.png'):
        thing = unit(Image.open(file).convert('RGBA'))
        image = sharpen(net, spread(thing))
        mask = enlarge(net, np.repeat(thing[..., 3:], 3, 2)).mean(2)
        image.putalpha(picture(mask).resize(image.size, Image.LANCZOS))
        image.save(MAP + 'crisp/props/' + os.path.basename(file)[:-4] + '.webp', quality=92, method=6)
    sharpen(net, unit(Image.open(PAINTING).convert('RGB'))).save(MAP + 'crisp/first_floor_2x.webp', quality=90, method=6)


if __name__ == '__main__':
    main()
