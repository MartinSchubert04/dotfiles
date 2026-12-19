# Escribe design.json de wanderer: las marcas ocultas, y el panel (la cronica del viajero) en las dos medidas.
# Uso: python -I make.py <carpeta del diseño>
import json, sys

W = 50          # ancho del panel

def rule(title, icon):
    # ══════════╡ ♣ The Road So Far ♣ ╞══════════
    mid = f'╡ {icon} {title} {icon} ╞'
    left = (W - len(mid)) // 2
    right = W - len(mid) - left
    return '{#bark}' + '═' * left + '╡ {#ember}' + icon + ' {#moss}' + title + ' {#ember}' + icon + '{#bark} ╞' + '═' * right

def entry(label, value):
    return '{#ember}►{#gold} ' + label.ljust(13) + '{#parch}' + value

PANEL = [
    # (fila, columna relativa, texto o lista, extra)
    (8, 1, '{date.weekday}, the {date.day-ordinal} of {date.month-name}', {'color': 'parch', 'bold': True}),
    (9, 1, 'The light is going gold; the road runs west.', {'color': 'haze', 'italic': True}),
    (11, 0, rule('The Road So Far', '♣'), {}),
    (12, 1, [
        entry('Steed', '{cpu.name}'),
        entry('Lantern', '{gpu.name}'),
        entry('Provisions', '{memory}'),
        entry('Saddlebags', '{disk}'),
        entry('Spyglass', '{display}'),
    ], {'width': W - 1}),
    (18, 0, rule('Of the Realm', '⌂'), {}),
    (19, 1, [
        entry('Kingdom', '{os.name}'),
        entry('Hearth', '{title.host}'),
        entry('Tongue', '{shell.name} {shell.version}'),
        entry('Trinkets', '{packages.count} carried'),
    ], {'width': W - 1}),
    (24, 0, rule('The Journey', '☼'), {}),
    (25, 1, [
        entry('On the road', '{uptime}'),
        entry('Company', '{processes.count} fellow travellers'),
        entry('Moon', '{moon.phase}, {moon.lit} lit'),
    ], {'width': W - 1}),
    (29, 1, entry('Sun\'s road', ''), {}),
    (32, 0, '{#bark}' + '─' * 18 + ' {#ember}♦{#bark} ' + '─' * (W - 21), {}),
    (33, 3, 'Ride while the light holds, wanderer;', {'color': 'dusk', 'italic': True}),
    (34, 3, 'the dark is patient, and so is the road.', {'color': 'dusk', 'italic': True}),
]

def layers():
    out = []
    for wide, red in ((True, '1a'), (False, '1b')):
        cond = {'from': [162, 0]} if wide else {'upto': [161, 1000]}
        out.append({'at': [1, 1], 'text': ['{##' + red + '17%02x}█' % i for i in range(1, 41)], **cond})
    for wide in (True, False):
        cond = {'from': [162, 0]} if wide else {'upto': [161, 1000]}
        x0 = 110 if wide else 68
        for row, dx, text, extra in PANEL:
            layer = {'at': [x0 + dx, row], 'text': text}
            layer.setdefault('color', 'parch')
            layer.update(extra)
            layer.update(cond)
            out.append(layer)
    return out

design = {
    'name': 'The Wanderer',
    'about': 'A hooded rider on a pale horse waits in an old forest at the golden hour, in shafts of light. Pixel art that never stops moving.',
    'colors': {
        'parch': '#F2E2C0',
        'gold': '#E9B25A',
        'ember': '#D9703F',
        'moss': '#A6AE66',
        'bark': '#6A4E44',
        'haze': '#D69A74',
        'dusk': '#A08294',
        'deep': '#3A1E20',
    },
    'splash': {'min': [120, 43], 'cursor': 42, 'layers': layers()},
    'overlay': {
        'shader': 'wanderer.hlsl',
        'images': 'rider.png',
        'audio': True,
        'fps': 20,
        'state': 2,
        'params': {'GOLD': 'gold', 'EMBER': 'ember', 'PARCH': 'parch', 'DEEP': 'deep', 'DUSK': 'dusk', 'ROWS_V': 230, 'WIND': 1, 'LIGHT': 1},
    },
}

with open(sys.argv[1] + '/design.json', 'w', encoding='utf-8') as f:
    json.dump(design, f, ensure_ascii=False, indent=2)
