#!/usr/bin/env python3
"""Build the Plasma style (dock), the penguin icon and the wallpaper package.
Usage: make-assets.py OUTPUT_DIR
"""
import json, pathlib, shutil, sys

out = pathlib.Path(sys.argv[1])
CSS = ('<defs><style id="current-color-scheme" type="text/css">'
       '.ColorScheme-Text{color:#232629}.ColorScheme-Background{color:#eff0f1}'
       '.ColorScheme-NeutralText{color:#f67400}.ColorScheme-PositiveText{color:#27ae60}'
       '</style></defs>')


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text)


def panel(opacity, r=15, pad=4):
    """Nine-patch panel background with round corners and a soft shadow."""
    m = 12                 # shadow width; r is the corner radius, pad the space inside
    t = r + m              # shadow corner tile
    o = []
    bg = f'class="ColorScheme-Background" fill="currentColor" fill-opacity="{opacity}"'
    # The edge line is filled, not stroked: a stroke grows the tile and leaves seams.
    line = 'class="ColorScheme-Text" fill="currentColor" fill-opacity=".16"'

    def frame(prefix, x, y, style, edge):
        c = 32
        a, b = x + r, x + r + c
        e, f = y + r, y + r + c
        q = r - 1
        parts = {
            'topleft': (f'M{x},{e}A{r},{r} 0 0 1 {a},{y}V{e}Z',
                        f'M{x},{e}A{r},{r} 0 0 1 {a},{y}V{y+1}A{q},{q} 0 0 0 {x+1},{e}Z'),
            'topright': (f'M{b},{y}A{r},{r} 0 0 1 {b+r},{e}H{b}Z',
                         f'M{b},{y}A{r},{r} 0 0 1 {b+r},{e}H{b+r-1}A{q},{q} 0 0 0 {b},{y+1}Z'),
            'bottomleft': (f'M{x},{f}A{r},{r} 0 0 0 {a},{f+r}V{f}Z',
                           f'M{x},{f}A{r},{r} 0 0 0 {a},{f+r}V{f+r-1}A{q},{q} 0 0 1 {x+1},{f}Z'),
            'bottomright': (f'M{b},{f+r}A{r},{r} 0 0 0 {b+r},{f}H{b}Z',
                            f'M{b},{f+r}A{r},{r} 0 0 0 {b+r},{f}H{b+r-1}A{q},{q} 0 0 1 {b},{f+r-1}Z'),
            'top': (f'M{a},{y}H{b}V{e}H{a}Z', f'M{a},{y}H{b}V{y+1}H{a}Z'),
            'bottom': (f'M{a},{f}H{b}V{f+r}H{a}Z', f'M{a},{f+r-1}H{b}V{f+r}H{a}Z'),
            'left': (f'M{x},{e}H{a}V{f}H{x}Z', f'M{x},{e}H{x+1}V{f}H{x}Z'),
            'right': (f'M{b},{e}H{b+r}V{f}H{b}Z', f'M{b+r-1},{e}H{b+r}V{f}H{b+r-1}Z'),
            'center': (f'M{a},{e}H{b}V{f}H{a}Z', None),
        }
        for name, (shape, border) in parts.items():
            o.append(f'<g id="{prefix}{name}"><path d="{shape}" {style}/>' +
                     (f'<path d="{border}" {line}/>' if edge and border else '') + '</g>')

    frame('', 0, 0, bg, True)
    frame('mask-', 100, 0, 'fill="#000"', False)
    o.append(f'<rect id="thick-center" x="0" y="80" width="32" height="32" {bg}/>')
    for i, side in enumerate(('top', 'bottom', 'left', 'right')):
        o.append(f'<rect id="hint-{side}-margin" x="{40+i*12}" y="80" width="{pad}" height="{pad}" fill="#f0f"/>')
        o.append(f'<rect id="thick-hint-{side}-margin" x="{40+i*12}" y="90" width="8" height="8" fill="#808"/>')
        o.append(f'<rect id="shadow-hint-{side}-margin" x="{40+i*14}" y="104" width="{m}" height="{m}" fill="#f0f"/>')
    o.append('<rect id="hint-stretch-borders" x="0" y="120" width="4" height="4" fill="#f60"/>')
    # Shadow: fades from the panel edge outwards, empty under the panel itself.
    stops = ''.join(f'<stop offset="{(r + m*k/6)/t:.4f}" stop-color="#000" stop-opacity="{.30*(1-k/6)**2:.4f}"/>'
                    for k in range(7))
    empty = f'<stop offset="{(r-.01)/t:.4f}" stop-color="#000" stop-opacity="0"/>'
    sx, sy = 0, 140
    corners = {'topleft': (sx, sy, t, t), 'topright': (sx+50, sy, 0, t),
               'bottomleft': (sx, sy+50, t, 0), 'bottomright': (sx+50, sy+50, 0, 0)}
    for name, (x, y, cx, cy) in corners.items():
        o.append(f'<radialGradient id="g{name}" gradientUnits="userSpaceOnUse" cx="{x+cx}" cy="{y+cy}" r="{t}">'
                 f'{empty}{stops}</radialGradient>'
                 f'<rect id="shadow-{name}" x="{x}" y="{y}" width="{t}" height="{t}" fill="url(#g{name})"/>')
    side = ''.join(f'<stop offset="{k/6:.4f}" stop-color="#000" stop-opacity="{.30*(1-k/6)**2:.4f}"/>' for k in range(7))
    sides = {'top': (100, 140, 10, m, 0, m, 0, 0), 'bottom': (100, 160, 10, m, 0, 0, 0, m),
             'left': (120, 140, m, 10, m, 0, 0, 0), 'right': (140, 140, m, 10, 0, 0, m, 0)}
    for name, (x, y, w, h, x1, y1, x2, y2) in sides.items():
        o.append(f'<linearGradient id="g{name}" gradientUnits="userSpaceOnUse" x1="{x+x1}" y1="{y+y1}" '
                 f'x2="{x+x2}" y2="{y+y2}">{side}</linearGradient>'
                 f'<rect id="shadow-{name}" x="{x}" y="{y}" width="{w}" height="{h}" fill="url(#g{name})"/>')
    o.append('<rect id="shadow-center" x="120" y="170" width="10" height="10" fill="#000" fill-opacity="0"/>')
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="200" height="240" viewBox="0 0 200 240">{CSS}{"".join(o)}</svg>'


def tasks():
    """Dock items: no boxes, a dot under running apps, a pill under the active one."""
    def item(name, i, dot, back=0, cls='Text'):
        x = i * 70
        s = f'<g id="{name}-center"><rect x="{x}" y="0" width="60" height="60" fill="#000" fill-opacity="0"/>'
        if back:
            s += (f'<rect x="{x+2}" y="2" width="56" height="54" rx="13" class="ColorScheme-Text" '
                  f'fill="currentColor" fill-opacity="{back}"/>')
        if dot:
            w, a = dot
            s += (f'<rect x="{x+30-w/2}" y="56" width="{w}" height="3.6" rx="1.8" class="ColorScheme-{cls}" '
                  f'fill="currentColor" fill-opacity="{a}"/>')
        return s + '</g>'
    body = (item('normal', 0, (3.6, .75)) + item('focus', 1, (12, .9)) + item('minimized', 2, (3.6, .4)) +
            item('hover', 3, None, .10) + item('attention', 4, (12, 1), .10, 'NeutralText') +
            item('progress', 5, (40, .9), 0, 'PositiveText'))
    for i, side in enumerate(('top', 'bottom', 'left', 'right')):
        body += f'<rect id="normal-hint-{side}-margin" x="{i*10}" y="70" width="4" height="4" fill="#f0f"/>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="420" height="80" viewBox="0 0 420 80">{CSS}{body}</svg>'


PENGUIN = '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">
<g stroke="#fff" stroke-width="5" stroke-linejoin="round" fill="#fff">
<path d="M32 4c-8 0-12 6-12 13 0 8-9 15-9 27 0 10 9 16 21 16s21-6 21-16c0-12-9-19-9-27 0-7-4-13-12-13z"/></g>
<path d="M32 4c-8 0-12 6-12 13 0 8-9 15-9 27 0 10 9 16 21 16s21-6 21-16c0-12-9-19-9-27 0-7-4-13-12-13z" fill="#1d1f24"/>
<path d="M32 25c-7 0-13 10-13 20 0 8 5 12 13 12s13-4 13-12c0-10-6-20-13-20z" fill="#fff"/>
<ellipse cx="27.5" cy="15.500" rx="3.300" ry="4.300" fill="#fff"/><ellipse cx="36.500" cy="15.500" rx="3.300" ry="4.300" fill="#fff"/>
<circle cx="28.500" cy="16.500" r="1.700" fill="#1d1f24"/><circle cx="35.500" cy="16.500" r="1.700" fill="#1d1f24"/>
<path d="M32 19c-4 0-7 2-7 3.500s4 4.500 7 4.500 7-3 7-4.500-3-3.500-7-3.500z" fill="#f9a825"/>
<ellipse cx="21" cy="57.500" rx="8.500" ry="4.500" fill="#f9a825"/><ellipse cx="43" cy="57.500" rx="8.500" ry="4.500" fill="#f9a825"/>
</svg>
'''


# Plasma style. Files that are missing here come from Breeze.
style = out / 'plasma/desktoptheme/archmac'
write(style / 'metadata.json', json.dumps({
    'KPlugin': {'Id': 'archmac', 'Name': 'Arch Mac', 'Description': 'Breeze with a rounded dock', 'License': 'MIT'},
    'X-Plasma-API': '5.0'}, indent=4))
write(style / 'plasmarc', '[AdaptiveTransparency]\nenabled=true\n')
write(style / 'widgets/tasks.svg', tasks())
for folder, opacity in (('widgets', .9), ('translucent/widgets', .55), ('solid/widgets', 1), ('opaque/widgets', 1)):
    write(style / folder / 'panel-background.svg', panel(opacity))
# Notifications and pop-ups.
for folder, opacity in (('dialogs', .95), ('translucent/dialogs', .78), ('solid/dialogs', 1), ('opaque/dialogs', 1)):
    write(style / folder / 'background.svg', panel(opacity, r=12, pad=12))

write(out / 'archmac/penguin.svg', PENGUIN)

wp = out / 'wallpapers/ArchMacTahoe'
write(wp / 'metadata.json', json.dumps({
    'KPlugin': {'Id': 'ArchMacTahoe', 'Name': 'Arch Mac Tahoe', 'License': 'CC-BY-2.0',
                'Authors': [{'Name': 'Trevor Bexon (day)'}, {'Name': 'Levi Bare (night)'}]}}, indent=4))
photos = pathlib.Path(__file__).resolve().parent / 'wallpapers'
for name, folder in (('light', 'images'), ('dark', 'images_dark')):
    target = wp / 'contents' / folder / '3072x1920.jpg'
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(photos / f'{name}.jpg', target)
