"""Draws the frames of the interface: python scripts/raven/tools/ui_frames.py

One idea for every surface: a dark outline, a coloured rim and a bright, glossy
face. The files are imported as DPITexture (see the committed .import files), so
they stay sharp on any phone. Sizes are pixels of the 390 px wide screen.
"""
import os
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../assets/raven/ui/frames')


def grad(id, *stops, h=False):
    n = len(stops) - 1
    s = ''.join(f'<stop offset="{(c[1] if isinstance(c, tuple) else i / n):.3g}" stop-color="{c[0] if isinstance(c, tuple) else c}"/>' for i, c in enumerate(stops))
    return f'<linearGradient id="{id}" x1="0" y1="0" x2="{1 if h else 0}" y2="{0 if h else 1}">{s}</linearGradient>'


def svg(name, w, h, defs, body):
    open(f'{OUT}/{name}.svg', 'w').write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{defs}</defs>{body}</svg>\n')
    path = f'{OUT}/{name}.svg.import'
    if not os.path.exists(path) or 'importer="svg"' not in open(path).read():
        open(path, 'w').write(f'[remap]\n\nimporter="svg"\ntype="DPITexture"\n\n[deps]\n\nsource_file="res://assets/raven/ui/frames/{name}.svg"\n\n[params]\n\nbase_scale=1.0\nsaturation=1.0\ncolor_map={{}}\ncompress=true\n')


def r(x, y, w, h, rx, fill, extra=''): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{fill}" {extra}/>'


def button(name, outline, lip, rim, face, down=0):
    """60 x 52, stretched from margins 20 / 18 / 20 / 24, so even a 44 px button keeps its corners."""
    W, H, y = 60, 52, 3 * down
    b = r(0, 2, W, H - 2, 18, '#0b0512', 'fill-opacity=".35"') + r(0, y, W, H - 3 - y, 18, outline) + r(2.5, y + 2.5, W - 5, H - 8 - y, 15.5, lip)
    f = H - 14 + (2 if down else 0) - y * .4
    b += r(2.5, y + 2.5, W - 5, f, 15.5, rim) + r(4.3, y + 4.3, W - 8.6, f - 3.6, 13.7, 'url(#f)')
    b += f'<path d="M8 {y + 16}a8.500 8.500 0 0 1 8.500-8.500h27a8.500 8.500 0 0 1 8.500 8.500q-22 5-44 0z" fill="#fff" fill-opacity="{.16 if down else .28}"/>'
    svg(name, W, H, grad('f', *face), b)


def panel(name, outline, rim, inner, face, radius=24, thick=5, W=80, light='.5'):
    b = r(0, 3, W, W - 3, radius, '#0b0512', 'fill-opacity=".38"') + r(0, 0, W, W - 3, radius, outline) + r(2, 2, W - 4, W - 7, radius - 2, 'url(#r)')
    t = 2 + thick
    b += r(t - 1.2, t - 1.2, W - 2 * t + 2.4, W - 3 - 2 * t + 2.4, radius - t + 1.2, inner) + r(t, t, W - 2 * t, W - 3 - 2 * t, radius - t, 'url(#f)')
    b += f'<path d="M4 {radius}a{radius - 4} {radius - 4} 0 0 1 {radius - 4}-{radius - 4}h{W - 2 * radius}a{radius - 4} {radius - 4} 0 0 1 {radius - 4} {radius - 4}" fill="none" stroke="#fff" stroke-width="1.6" stroke-opacity="{light}" stroke-linecap="round"/>'
    svg(name, W, W, grad('r', *rim) + grad('f', *face), b)


WOOD = ('#eab06c', '#c9803f', '#9c5527'); PAPER = ('#fffbef', '#fdf1d6', '#f6e2ba'); VIOLET = ('#c8a4f5', '#8f66cc', '#6a449f'); NIGHT = ('#59397f', '#452a68', '#382055')
button('button_primary', '#123f16', '#2a7a22', '#d9f98e', ('#b2ee56', ('#6bcb38', .5), '#43a92c'))
button('button_primary_hover', '#123f16', '#2f8626', '#eaffaf', ('#c5f76c', ('#7bd946', .5), '#4cb633'))
button('button_primary_pressed', '#123f16', '#2a7a22', '#a8d966', ('#7fc93e', ('#55b22f', .5), '#3b9a28'), 1)
button('button_plain', '#27134a', '#4a2b87', '#dcc4ff', ('#b48ff2', ('#8c63d8', .5), '#7049bd'))
button('button_plain_hover', '#27134a', '#533195', '#ecdcff', ('#c4a3fa', ('#9a72e4', .5), '#7c54ca'))
button('button_plain_pressed', '#27134a', '#4a2b87', '#a988d8', ('#8560c6', ('#7450b8', .5), '#6541a8'), 1)
button('button_plain_disabled', '#2b2333', '#4c4257', '#a79bb3', ('#8f849b', ('#776c84', .5), '#675d74'))
panel('panel_plum', '#1e0d35', VIOLET, '#24123c', NIGHT, thick=3.5)
panel('panel_paper', '#4a2413', WOOD, '#7a4322', PAPER)
panel('bubble', '#4a2413', WOOD, '#a8693a', PAPER, radius=20, thick=3, W=60)
# The room stays visible through the board, so its frame is drawn as strokes.
svg('board', 64, 64, grad('r', *VIOLET) + grad('f', '#2a1844', '#1f1035'),
    r(4, 4, 56, 54, 17, 'url(#f)', 'fill-opacity=".72"') + r(3.5, 3.5, 57, 55, 18, 'none', 'stroke="#1e0d35" stroke-width="7"') + r(3.8, 3.8, 56.4, 54.4, 17.7, 'none', 'stroke="url(#r)" stroke-width="3.6"')
    + '<path d="M3 20a17 17 0 0 1 17-17h24a17 17 0 0 1 17 17" fill="none" stroke="#fff" stroke-opacity=".5" stroke-width="1.4" stroke-linecap="round"/>')

panel('plate_wine', '#43081d', ('#ffb3bf', '#d9486a', '#9c1c40'), '#43081d', ('#de4b6a', '#a81f44'), radius=17, thick=2, W=44)


def big(name, outline, rim, inner, face, dots):
    """160 x 160 with fixed corners of 54 px and a small stud in each of them."""
    W = 160; b = r(0, 4, W, W - 4, 30, '#0b0512', 'fill-opacity=".4"') + r(0, 0, W, W - 4, 30, outline) + r(2.5, 2.5, W - 5, W - 9, 27.5, 'url(#r)') + r(9, 9, W - 18, W - 22, 21.5, inner) + r(10.5, 10.5, W - 21, W - 25, 20, 'url(#f)')
    b += r(15, 15, W - 30, W - 34, 16, 'none', f'stroke="{dots}" stroke-opacity=".45" stroke-width="1.4"')
    b += f'<path d="M5 30a25 25 0 0 1 25-25h{W - 60}a25 25 0 0 1 25 25" fill="none" stroke="#fff" stroke-opacity=".55" stroke-width="1.8" stroke-linecap="round"/>'
    svg(name, W, W, grad('r', *rim) + grad('f', *face), b)


big('frame_parchment', '#4a2413', WOOD, '#7a4322', PAPER, '#c9975c')
big('frame_window', '#1e0d35', VIOLET, '#24123c', NIGHT, '#a582d4')

svg('ribbon', 300, 70, grad('f', '#f0607a', ('#cc2f52', .5), '#a01c40') + grad('t', '#a81f44', '#7c1232'),
    '<path d="M3 24h44v42H3l13-21zM297 24h-44v42h44l-13-21z" fill="url(#t)" stroke="#43081d" stroke-width="2.5" stroke-linejoin="round"/><path d="M30 54l17 12V54zM270 54l-17 12V54z" fill="#43081d"/>'
    '<path d="M28 9q122-11 244 0v47q-122-11-244 0z" fill="url(#f)" stroke="#43081d" stroke-width="2.5" stroke-linejoin="round"/><path d="M33 14q117-10 234 0v13q-117-10-234 0z" fill="#fff" fill-opacity=".22"/>'
    '<path d="M33 50.500q117-10 234 0" stroke="#ffd98a" stroke-opacity=".8" stroke-width="1.8" fill="none"/>')


def disc(name, outline, rim, face):
    svg(name, 96, 100, grad('r', *rim) + grad('f', *face),
        f'<circle cx="48" cy="52" r="48" fill="#0b0512" fill-opacity=".35"/><circle cx="48" cy="48" r="48" fill="{outline}"/><circle cx="48" cy="48" r="45" fill="url(#r)"/><circle cx="48" cy="48" r="38.500" fill="{outline}" fill-opacity=".55"/><circle cx="48" cy="48" r="37" fill="url(#f)"/>'
        '<path d="M17 40a32 32 0 0 1 62 0q-31 9-62 0z" fill="#fff" fill-opacity=".20"/><path d="M8.500 36a41 41 0 0 1 79 0" fill="none" stroke="#fff" stroke-opacity=".6" stroke-width="2" stroke-linecap="round"/>')


disc('disc', '#1e0d35', VIOLET, ('#8a62c8', '#4d2f78')); disc('disc_paper', '#4a2413', WOOD, ('#fffaea', '#f3dcae')); disc('disc_wine', '#43081d', ('#ffb3bf', '#d9486a', '#9c1c40'), ('#e0506f', '#9c1c40'))
disc('disc_green', '#123f16', ('#e2fba0', '#7ccf43', '#358f22'), ('#9fe34c', '#3f9f2a'))
svg('moves_shield', 86, 104, grad('r', *WOOD) + grad('f', '#ee5f7a', ('#c42c50', .55), '#971a3d'),
    '<path d="M0 20A20 20 0 0 1 20 0h46a20 20 0 0 1 20 20v41a43 43 0 0 1-86 0z" fill="#43081d"/><path d="M2.500 20.500a18 18 0 0 1 18-18h45a18 18 0 0 1 18 18V61a40.500 40.500 0 0 1-81 0z" fill="url(#r)"/>'
    '<path d="M7 22a15 15 0 0 1 15-15h42a15 15 0 0 1 15 15v39a36 36 0 0 1-72 0z" fill="url(#f)"/><path d="M11 32V24a13 13 0 0 1 13-13h38a13 13 0 0 1 13 13v8q-32 9-64 0z" fill="#fff" fill-opacity=".20"/>')
# The balloon over the place where the story goes on; its tip is the lowest point.
svg('pin', 76, 92, grad('r', *WOOD) + grad('f', *PAPER),
    '<path d="M38 91Q31 78 22 72A36.500 36.500 0 1 1 54 72Q45 78 38 91z" fill="#4a2413"/><path d="M38 86.500Q32 76 23.500 70A34 34 0 1 1 52.500 70Q44 76 38 86.500z" fill="url(#r)"/><circle cx="38" cy="39.500" r="29" fill="#7a4322"/><circle cx="38" cy="39.500" r="27.800" fill="url(#f)"/><path d="M9 30a31 31 0 0 1 58 0" fill="none" stroke="#fff" stroke-opacity=".6" stroke-width="2" stroke-linecap="round"/>')
svg('pill', 40, 34, '', r(0, 1.5, 40, 32.5, 16, '#0b0512', 'fill-opacity=".3"') + r(0, 0, 40, 32, 16, '#1e0d35', 'fill-opacity=".92"') + r(1.5, 1.5, 37, 29, 14.5, '#553678', 'fill-opacity=".92"') + '<path d="M6 11a9 9 0 0 1 9-7h10a9 9 0 0 1 9 7" fill="none" stroke="#fff" stroke-opacity=".35" stroke-width="1.4" stroke-linecap="round"/>')
svg('bar_back', 24, 16, '', r(0, 0, 24, 16, 8, '#1e0d35') + r(1.8, 1.8, 20.4, 12.4, 6.2, '#2f1a4b'))
svg('bar_fill', 20, 12, grad('f', '#fff0a0', ('#ffc63c', .5), '#ee8f1e'), r(0, 0, 20, 12, 6, 'url(#f)') + r(4, 2, 12, 3, 1.5, '#fff', 'fill-opacity=".6"'))
