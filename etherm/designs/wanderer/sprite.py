# Genera rider.png: el jinete encapuchado en el caballo palido, a contraluz (el sol arriba a la derecha).
# Hoja de 6 fases (respiracion y viento) x 3 cabeza x 3 cola = 54 cuadros de FW x FH.
# Uso: python -I sprite.py <carpeta del diseño> <carpeta de pruebas>
import math, sys
from PIL import Image

FW, FH = 80, 74
GROUND = 73
PHASES, HEADS, TAILS = 6, 3, 3

def hexc(s):
    s = s.lstrip('#'); return tuple(int(s[i:i + 2], 16) for i in (0, 2, 4))

RAMP = {
    'horse':   ['#3E2F3E', '#6A5560', '#9A8380', '#C7B19A', '#E9D9BC', '#FFF6DE'],
    'mane':    ['#2A2030', '#4A3C4C', '#73646E', '#A39498', '#D8CBC2', '#F6E9D2'],
    'hoof':    ['#1E1520', '#3A2A30', '#5E4A48', '#8A7060', '#B89878', '#D8B888'],
    'cloak':   ['#141C22', '#1F3036', '#2E4A48', '#43655A', '#C98E52', '#F4C474'],
    'face':    ['#0E0A10', '#0E0A10', '#1A1218', '#1A1218', '#3A2A2A', '#3A2A2A'],
    'leather': ['#24161A', '#3E2420', '#61382A', '#8A5434', '#C98A4A', '#F0B868'],
    'staff':   ['#2A1C1E', '#4A3026', '#6E4A30', '#9A6C42', '#D9A060', '#FFE2A0'],
    'steel':   ['#3A3440', '#6A6470', '#9A96A0', '#C8C4C4', '#F2EEDC', '#FFFFF0'],
    'pennant': ['#3A1220', '#5E1E26', '#8E2E30', '#C04A3C', '#F08A56', '#FFC27A'],
}
BASE = {'horse': 3, 'mane': 2, 'hoof': 1, 'cloak': 2, 'face': 0, 'leather': 2, 'staff': 2, 'steel': 2, 'pennant': 3}

class Canvas:
    def __init__(s):
        s.mat = [[None] * FW for _ in range(FH)]
        s.part = [[0] * FW for _ in range(FH)]
        s.mod = [[0] * FW for _ in range(FH)]
    def put(s, x, y, m, part, mod=0):
        if 0 <= x < FW and 0 <= y < FH:
            s.mat[y][x] = m; s.part[y][x] = part; s.mod[y][x] = mod
    def fill(s, inside, m, part, mod=0, box=(0, 0, FW, FH)):
        for y in range(max(0, box[1]), min(FH, box[3])):
            for x in range(max(0, box[0]), min(FW, box[2])):
                if inside(x + 0.5, y + 0.5): s.put(x, y, m, part, mod)

def ellipse(cx, cy, rx, ry, rot=0):
    c, sn = math.cos(rot), math.sin(rot)
    def f(x, y):
        dx, dy = x - cx, y - cy
        u, v = dx * c + dy * sn, -dx * sn + dy * c
        return (u / rx) ** 2 + (v / ry) ** 2 <= 1
    return f

def poly(pts):
    def f(x, y):
        inside = False
        n = len(pts)
        for i in range(n):
            x1, y1 = pts[i]; x2, y2 = pts[(i + 1) % n]
            if (y1 > y) != (y2 > y) and x < x1 + (y - y1) * (x2 - x1) / (y2 - y1):
                inside = not inside
        return inside
    return f

def capsule(pts, widths):
    # Una linea gruesa por varios puntos, con ancho que cambia de punta a punta.
    def f(x, y):
        for i in range(len(pts) - 1):
            ax, ay = pts[i]; bx, by = pts[i + 1]
            dx, dy = bx - ax, by - ay
            t = max(0, min(1, ((x - ax) * dx + (y - ay) * dy) / max(dx * dx + dy * dy, 1e-9)))
            px, py = ax + dx * t, ay + dy * t
            w = widths[i] + (widths[i + 1] - widths[i]) * t
            if (x - px) ** 2 + (y - py) ** 2 <= (w / 2) ** 2: return True
        return False
    return f

def rot(p, o, a):
    c, s = math.cos(a), math.sin(a)
    x, y = p[0] - o[0], p[1] - o[1]
    return (o[0] + x * c - y * s, o[1] + x * s + y * c)

def bezier(p0, p1, p2, n=8):
    return [((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0], (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]) for t in [i / n for i in range(n + 1)]]

def line(c, pts, m, part, mod=0):
    # Una linea de un pixel, sin huecos, por varios puntos.
    for i in range(len(pts) - 1):
        (ax, ay), (bx, by) = pts[i], pts[i + 1]
        n = int(max(abs(bx - ax), abs(by - ay)) * 2) + 1
        for k in range(n + 1):
            t = k / n
            c.put(int(ax + (bx - ax) * t), int(ay + (by - ay) * t), m, part, mod)

def frame(phase, head, tail):
    w = phase / PHASES * 2 * math.pi
    breath = (1 - math.cos(w)) / 2        # 0..1
    c = Canvas()
    D = 2   # todo lo de arriba de las patas, mas abajo
    far = 1
    # Patas del lado lejano, mas oscuras
    c.fill(capsule([(48, 46 + D), (49, 58), (48, 67), (48, 69)], [4.4, 3, 2.4, 2.4]), 'horse', far)
    c.fill(capsule([(23, 44 + D), (22, 54), (18.5, 60), (20, 67), (21, 69)], [6, 3.6, 2.6, 2.4, 2.4]), 'horse', far)
    c.fill(lambda x, y: True, 'hoof', far, box=(46, 68, 51, 72))
    c.fill(lambda x, y: True, 'hoof', far, box=(19, 68, 24, 72))
    # Cola
    ta = [0, 0.24, 0.46][tail]
    root = (17, 33 + D)
    sway = math.sin(w * 2) * 0.6
    p1 = rot((8.5, 42 + D + sway), root, ta)
    p2 = rot((11 + sway, 60), root, ta * 0.8)
    pts = bezier(root, p1, p2, 10)
    c.fill(capsule(pts, [5, 5.5, 5.5, 5, 4.6, 4.2, 3.8, 3.2, 2.8, 2.2, 1.4]), 'mane', 2)
    p1b = rot((10.5, 43 + D + sway), root, ta); p2b = rot((12 + sway, 58), root, ta * 0.8)
    line(c, bezier((17.5, 37 + D), p1b, p2b, 12)[2:], 'mane', 2, -1)
    # Cuerpo
    c.fill(ellipse(25, 39 + D, 8.6, 9), 'horse', 2)
    c.fill(ellipse(37, 40.5 + D, 15, 8.4 + 0.5 * breath), 'horse', 2)
    c.fill(ellipse(49, 40.5 + D, 7.2, 8 + 0.3 * breath), 'horse', 2)
    # Pata de atras cercana y de adelante cercana
    c.fill(capsule([(30, 43 + D), (31, 53), (27, 59), (28, 67), (28, 69)], [8, 4.6, 3, 2.6, 2.6]), 'horse', 2)
    c.fill(capsule([(52, 45 + D), (53, 57), (54, 66), (54, 69)], [5.6, 3.4, 2.6, 2.6]), 'horse', 2)
    c.fill(lambda x, y: True, 'hoof', 2, box=(26, 68, 31, 72))
    c.fill(lambda x, y: True, 'hoof', 2, box=(52, 68, 57, 72))
    # Cuello y cabeza: bajan un poco con `head`
    ha = [0, 0.09, 0.19][head] + 0.03 * breath
    o = (50, 36 + D)
    R = lambda p: rot((p[0], p[1] + D), o, ha)
    c.fill(poly([R(p) for p in [(42, 35), (46, 29), (51, 22), (56, 17.5), (60, 19), (60, 28), (57, 38), (53, 44)]]), 'horse', 2)
    c.fill(poly([R(p) for p in [(55, 19), (58, 15.5), (62, 16), (67, 22), (71, 27), (71, 30), (68, 31.5), (65, 31), (59, 27)]]), 'horse', 2)
    c.fill(ellipse(*R((59.5, 23.5)), 3.4, 4.4, 0.5), 'horse', 2)
    # Orejas
    c.fill(poly([R(p) for p in [(56, 18), (56.5, 12), (59, 16)]]), 'horse', 2)
    c.fill(poly([R(p) for p in [(58.5, 16), (60, 11.5), (61.5, 16.5)]]), 'horse', 2)
    # Crin a lo largo del cuello, y el copete
    mane = [R(p) for p in bezier((57, 15.5), (50, 20), (42, 33), 12)]
    c.fill(capsule(mane, [2.4, 3, 3.6, 4, 4.2, 4.2, 4.2, 4, 3.6, 3.2, 2.8, 2.4, 2]), 'mane', 2)
    c.fill(capsule([R((59, 15.5)), R((61.5, 18.5))], [2.2, 1.4]), 'mane', 2)
    # Ojo y ollar
    ex, ey = R((62.5, 20.5)); c.put(int(ex), int(ey), 'face', 2)
    nx, ny = R((69.5, 28.5)); c.put(int(nx), int(ny), 'horse', 2, -2)
    # Brida y riendas
    line(c, [R((58.5, 16.5)), R((60, 22)), R((63, 26)), R((68, 29))], 'leather', 2)
    line(c, [R((60, 22)), R((65, 21))], 'leather', 2)
    up = -round(breath)
    hand = (48, 29 + up)
    line(c, bezier(R((68, 29)), (60, 33), hand, 12), 'leather', 2)
    # Manta y montura
    c.fill(poly([(31, 32 + D), (46, 32 + D), (45, 40 + D), (32, 40 + D)]), 'pennant', 2, -1)
    c.fill(ellipse(38.5, 32.5 + D, 8, 3.2), 'leather', 2)
    # Jinete: sube un pixel con la respiracion
    J = lambda p: (p[0], p[1] + up)
    # Pierna y bota
    c.fill(capsule([J((42, 31)), J((44, 39)), (43, 46)], [4.2, 3.6, 3]), 'cloak', 3, -1)
    c.fill(capsule([(42.5, 46), (43.5, 49.5), (46.5, 49.5)], [3.2, 2.8, 2]), 'leather', 3, -1)
    # Lanza: de la mano hasta arriba
    top = (54, 1 + up)
    c.fill(capsule([(46, 46 + up), top], [1.3, 1.3]), 'staff', 3)
    c.fill(capsule([top, (54.6, -3 + up)], [1.8, 0.6]), 'steel', 3)
    # Banderin: flamea con el viento hacia la izquierda
    for i in range(11):
        x = 53 - i
        wave = math.sin(w * 2 - i * 0.55) * (0.2 + i * 0.1)
        h = max(1.6, 3.8 - i * 0.22)
        y0 = 2.6 + up + wave + i * 0.12
        a, b = int(math.floor(y0 + 0.5)), int(math.floor(y0 + h + 0.5))
        for y in range(a, max(b, a + 1)):
            c.put(x, y, 'pennant', 3)
    # Capa: cae por el anca y flamea un poco
    flap = math.sin(w * 2 + 1) * 1.0
    cloak = [J((38, 13)), J((43, 13.5)), J((46, 19)), J((46.5, 27)), J((45, 33)), (42, 36), (36, 39), (29 + flap, 40.5 + flap * 0.3), (24.5 + flap, 38.5), (27 + flap * 0.5, 33), J((33, 27)), J((35, 19))]
    c.fill(poly(cloak), 'cloak', 3)
    # Pliegue
    line(c, bezier(J((39, 19)), J((37, 29)), (30 + flap, 39), 14), 'cloak', 3, -1)
    # Brazo hacia las riendas
    c.fill(capsule([J((43.5, 17)), J((46, 23)), hand], [3.6, 3.2, 2.6]), 'cloak', 3)
    c.fill(ellipse(hand[0] + 0.5, hand[1] + 0.5, 1.5, 1.5), 'leather', 3, -1)
    # Capucha con la punta hacia atras
    c.fill(ellipse(*J((40.5, 10.5)), 4.4, 4.6), 'cloak', 3)
    c.fill(poly([J((37, 7)), J((34, 12.5)), J((38.5, 12)), J((39.5, 6.5))]), 'cloak', 3)
    c.fill(ellipse(*J((43, 11.3)), 1.8, 2.6), 'face', 3)
    return c

def shade(c):
    img = Image.new('RGBA', (FW, FH), (0, 0, 0, 0))
    px = img.load()
    def empty(x, y):
        return not (0 <= x < FW and 0 <= y < FH) or c.mat[y][x] is None
    def behind(x, y, part):
        return empty(x, y) or c.part[y][x] < part
    for y in range(FH):
        for x in range(FW):
            m = c.mat[y][x]
            if m is None: continue
            part = c.part[y][x]
            lv = BASE[m] + c.mod[y][x]
            # Borde del lado del sol (arriba a la derecha): luz
            sun = empty(x + 1, y - 1) + empty(x, y - 1) + empty(x + 1, y)
            near_ = sum(empty(x + dx, y + dy) for dx, dy in ((2, -2), (2, -1), (1, -2), (2, 0), (0, -2)))
            if sun >= 2: lv += 3
            elif sun == 1: lv += 2
            elif near_ >= 2: lv += 1
            # Lo de atras de otra parte, en su borde, mas oscuro
            elif any(not empty(x + dx, y + dy) and c.part[y + dy][x + dx] > part for dx, dy in ((1, 0), (0, -1), (1, -1))):
                lv -= 1
            # El lado de la sombra (abajo a la izquierda): oscuro
            if sun == 0 and (empty(x - 1, y + 1) or empty(x, y + 1)): lv -= 1
            if m == 'horse' and part == 2 and y > 42 and sun == 0 and near_ < 2: lv -= 1
            lv = max(0, min(5, lv))
            px[x, y] = hexc(RAMP[m][lv]) + (255,)
    return img

def main():
    out, test = sys.argv[1], sys.argv[2]
    sheet = Image.new('RGBA', (FW * PHASES, FH * HEADS * TAILS), (0, 0, 0, 0))
    for t in range(TAILS):
        for h in range(HEADS):
            for p in range(PHASES):
                f = shade(frame(p, h, t))
                sheet.paste(f, (p * FW, (t * HEADS + h) * FH))
    sheet.save(out + '/rider.png')
    # Prueba: sobre un fondo calido, grande
    bg = Image.new('RGBA', sheet.size, hexc('#B8705A') + (255,))
    bg.alpha_composite(sheet)
    bg.resize((sheet.size[0] * 3, sheet.size[1] * 3), Image.NEAREST).save(test + '/rider-sheet.png')
    one = Image.new('RGBA', (FW, FH), hexc('#8A5A58') + (255,))
    one.alpha_composite(sheet.crop((0, 0, FW, FH)))
    one.resize((FW * 8, FH * 8), Image.NEAREST).save(test + '/rider-one.png')

main()
