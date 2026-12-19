# Genera las imagenes del diseño "valley": una isla flotante isometrica en pixel art.
# Renderiza por puntos (splats) con z-buffer, sombreado plano por paleta, y escribe:
#   scene.png   R indice de paleta, G tipo, B parametro       (todo opaco)
#   behind.png  lo mismo sin el follaje ni la rueda (lo que hay detras)
#   depth.png   R,G cercania (16 bits), B cuanto se mece (0..255)
#   palette.png 128 x 4: noche, amanecer, dia, atardecer
# y reemplaza el bloque // <gen> ... // </gen> de valley.hlsl con las constantes.
import sys, os, math
import numpy as np
from PIL import Image

OUT = sys.argv[1]
SHADER = os.path.join(OUT, "valley.hlsl")
PREVIEW = sys.argv[2] if len(sys.argv) > 2 else None

W, H = 256, 200
K = 1.15            # pixeles por unidad de altura
SC = 1.45           # pixeles por unidad
OX, OY = 128.0, 44.0
rng = np.random.default_rng(11)

# ---------------------------------------------------------------- ruido
def hash3(ix, iy, iz):
    h = (ix * 374761393 + iy * 668265263 + iz * 1274126177) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFFFF) / 16777216.0

def vnoise2(x, y, seed=0):
    ix, iy = np.floor(x).astype(np.int64), np.floor(y).astype(np.int64)
    fx, fy = x - ix, y - iy
    fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
    a = hash3(ix, iy, seed); b = hash3(ix + 1, iy, seed)
    c = hash3(ix, iy + 1, seed); d = hash3(ix + 1, iy + 1, seed)
    return (a + (b - a) * fx) + ((c + (d - c) * fx) - (a + (b - a) * fx)) * fy

def fbm2(x, y, seed=0, o=4):
    s, a, t = 0, 0.5, 0
    for i in range(o):
        s = s + a * vnoise2(x, y, seed + i * 17); t += a
        x = x * 2.03 + 5.1; y = y * 2.03 + 1.7; a *= 0.5
    return s / t

# ---------------------------------------------------------------- materiales
def hexs(*c): return [tuple(int(h[i:i + 2], 16) for i in (1, 3, 5)) for h in c]
MATS = {
    "grass":  hexs("#1b3326", "#2c5234", "#46773a", "#6d9c40", "#a3c455"),
    "dirt":   hexs("#2e1c24", "#52302c", "#7a4a35", "#a06a45", "#c4935e"),
    "rock":   hexs("#211f2b", "#363546", "#545468", "#77798f", "#a3a6b8"),
    "under":  hexs("#15111c", "#231c2c", "#352a3d", "#4b3c52", "#66546b"),
    "water":  hexs("#163252", "#1f4f72", "#2b7593", "#4fa9be", "#a2e0df"),
    "pine":   hexs("#11252a", "#1a3b37", "#265443", "#367253", "#55915f"),
    "orange": hexs("#3d1a1a", "#7a2f22", "#b5532a", "#e08638", "#f6bb5c"),
    "red":    hexs("#331220", "#62202f", "#963339", "#c85543", "#ea8662"),
    "yellow": hexs("#3f2f17", "#7a5c20", "#b98f2a", "#e3bd45", "#f6e08a"),
    "green":  hexs("#182e22", "#264c30", "#3a7339", "#609c43", "#93c759"),
    "wood":   hexs("#24161a", "#432824", "#663f2e", "#8c5d3d", "#b58253"),
    "roof":   hexs("#231521", "#47222c", "#723532", "#9c4f3c", "#c2744c"),
    "glass":  hexs("#111a26", "#1b2a3b", "#2a4058", "#3d5a78", "#5a7c9c"),
    "pumpkin":hexs("#3b1a10", "#7a3414", "#c05a18", "#ec8a26", "#ffbf4f"),
    "foam":   hexs("#4c7f95", "#7fb7c4", "#b6e3e2", "#dcf5f0", "#f6fffb"),
    "moss":   hexs("#1c2e24", "#2d4a2e", "#466b35", "#678f3e", "#8fb24f"),
    "cloud":  hexs("#5d6688", "#8890ad", "#b3bbd0", "#dcdfe8", "#f6f4ec"),
    "smoke":  hexs("#3a3a48", "#5c5c6c", "#8a8a98", "#b4b4bf", "#d8d8de"),
}
MAT_ID = {k: i for i, k in enumerate(MATS)}
# tipos
AIR, SOLID, LEAF, WATER, FALL, WINDOW, WHEEL_IN, WHEEL_RIM, LAMP, FIRE = 0, 1, 2, 3, 4, 5, 6, 7, 8, 9

L = np.array([-0.55, 0.32, 0.80]); L = L / np.linalg.norm(L)

# ---------------------------------------------------------------- puntos
class Pts:
    def __init__(self):
        self.parts = []
    def add(self, P, N, mat, kind=SOLID, param=0, tree=0, tone=None, shadowable=True, dt=0):
        n = len(P)
        if n == 0: return
        d = dict(P=np.asarray(P, float), N=np.asarray(N, float),
                 mat=np.full(n, MAT_ID[mat] if isinstance(mat, str) else mat) if np.isscalar(mat) or isinstance(mat, str) else np.asarray(mat),
                 kind=np.full(n, kind) if np.isscalar(kind) else np.asarray(kind),
                 param=np.full(n, param, float) if np.isscalar(param) else np.asarray(param, float),
                 tree=np.full(n, tree) if np.isscalar(tree) else np.asarray(tree),
                 tone=np.full(n, -1) if tone is None else (np.full(n, tone) if np.isscalar(tone) else np.asarray(tone)),
                 shadow=np.full(n, shadowable), dt=np.full(n, dt) if np.isscalar(dt) else np.asarray(dt))
        self.parts.append(d)
    def cat(self):
        return {k: np.concatenate([p[k] for p in self.parts]) for k in self.parts[0]}

pts = Pts()
STEP = 0.33 / SC

# ---------------------------------------------------------------- terreno
S = 100
C = 50.0
g = np.arange(0, S, STEP)
GX, GY = np.meshgrid(g, g, indexing="ij")
ang = np.arctan2(GY - C, GX - C)
rr = np.hypot(GX - C, GY - C)
edge_r = 43 + 3.5 * np.sin(ang * 3 + 0.7) + 2.5 * np.sin(ang * 5 + 2.1) + 3 * (fbm2(np.cos(ang) * 2 + 3, np.sin(ang) * 2 + 3, 5) - 0.5)
inside = rr < edge_r

# relieve: un cerro atras (x,y chicos), una terraza media, el frente bajo
hill = 17 * np.exp(-(((GX - 29) ** 2) / (2 * 13 ** 2) + ((GY - 29) ** 2) / (2 * 14 ** 2)))
ridge = 5 * np.exp(-(((GX - 22) ** 2) / (2 * 9 ** 2) + ((GY - 62) ** 2) / (2 * 12 ** 2)))
base = 4 + hill + ridge + 3.2 * (fbm2(GX / 14, GY / 14, 2) - 0.5)
# bajar hacia el frente
base -= 2.0 * np.clip((GX + GY - 100) / 60, 0, 1)
TER = 3.0
height = np.floor(base / TER) * TER
height = np.maximum(height, 3.0)

# ---------------------------------------------------------------- rio
ctrl = np.array([[31, 31], [37, 39], [46, 43], [51, 50], [51, 58], [51, 66], [52, 73], [58, 78], [67, 79], [76, 82], [84, 86], [96, 96]], float)
def catmull(P, n=40):
    out = []
    P = np.vstack([P[0], P, P[-1]])
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        for t in np.linspace(0, 1, n, endpoint=False):
            t2, t3 = t * t, t * t * t
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    out.append(P[-2])
    return np.array(out)
path = catmull(ctrl)
seg = np.hypot(*np.diff(path, axis=0).T)
along = np.concatenate([[0], np.cumsum(seg)])
# distancia de cada punto de la grilla al rio, y su parametro
from scipy.spatial import cKDTree  # noqa
tree_k = cKDTree(path)
dist, idx = tree_k.query(np.stack([GX.ravel(), GY.ravel()], 1))
dist = dist.reshape(GX.shape); ridx = idx.reshape(GX.shape)
s_at = along[ridx]
RW = 2.6 + 0.9 * np.clip(s_at / along[-1], 0, 1)     # ancho del rio, crece
# nivel del agua: el del terreno en el rio, pero nunca sube rio abajo
path_h = np.floor((4 + 17 * np.exp(-(((path[:, 0] - 29) ** 2) / (2 * 13 ** 2) + ((path[:, 1] - 29) ** 2) / (2 * 14 ** 2)))
                   + 5 * np.exp(-(((path[:, 0] - 22) ** 2) / (2 * 9 ** 2) + ((path[:, 1] - 62) ** 2) / (2 * 12 ** 2)))
                   - 2.0 * np.clip((path[:, 0] + path[:, 1] - 100) / 60, 0, 1)) / TER) * TER
path_h = np.maximum(path_h, 3.0)
path_h = np.minimum.accumulate(path_h)
water_lvl = path_h[ridx] - 0.9
in_river = (dist < RW) & inside
bank = (dist < RW + 1.6) & inside & ~in_river
TRAIL = catmull(np.array([[38.5, 68.0], [41, 75], [48, 81], [56, 84.5], [63, 84.5], [63, 79], [63, 73.5], [67, 70], [74, 67], [78, 65.5]], float), 20)
tdist, _ = cKDTree(TRAIL).query(np.stack([GX.ravel(), GY.ravel()], 1))
tdist = tdist.reshape(GX.shape)
on_trail = (tdist < 1.25 + 0.35 * vnoise2(GX * 0.7, GY * 0.7, 77)) & inside & ~in_river & ~bank
# el lecho y las orillas a la altura del agua
height = np.where(in_river, water_lvl - 1.0, height)
height = np.where(bank, np.minimum(height, path_h[ridx]), height)
# pileta del manantial
spring = np.array([27.0, 27.0])

# altura de la base de la isla (por debajo)
bottom = (height.min() - 4) - 27 * np.clip(1 - (rr / edge_r), 0, 1) ** 0.75 - 7 * fbm2(GX / 5, GY / 5, 9) * np.clip(1 - rr / edge_r, 0, 1) ** 0.3
# estalactitas
spikes = fbm2(GX / 2.2, GY / 2.2, 13)
bottom -= np.where(spikes > 0.62, (spikes - 0.62) * 40, 0) * np.clip(1 - rr / edge_r, 0, 1) ** 0.2

def terrain_points():
    P, N, M, KND, PAR, TONE = [], [], [], [], [], []
    hx = height
    m = inside
    # techo
    sel = m
    x, y, z = GX[sel], GY[sel], hx[sel]
    river = in_river[sel]
    zz = np.where(river, water_lvl[sel], z)
    P.append(np.stack([x, y, zz], 1)); N.append(np.tile([0, 0, 1.0], (len(x), 1)))
    mat = np.full(len(x), MAT_ID["grass"])
    bk = bank[sel]
    mat[bk] = MAT_ID["dirt"]
    mat[on_trail[sel]] = MAT_ID["dirt"]
    mat[river] = MAT_ID["water"]
    M.append(mat)
    kind = np.full(len(x), SOLID); kind[river] = WATER
    KND.append(kind)
    PAR.append(np.where(river, s_at[sel], 0))
    TONE.append(np.full(len(x), -1))
    # paredes entre celdas vecinas (caidas en +x, +y y -x, -y)
    # solo las paredes que miran a la camara (+x, +y)
    for dx, dy, nrm in [(1, 0, (1, 0, 0)), (0, 1, (0, 1, 0))]:
        h0 = np.where(in_river, water_lvl, hx)
        h1 = np.roll(np.roll(np.where(inside, np.where(in_river, water_lvl, hx), -999), -dx, 0), -dy, 1)
        h1r = np.roll(np.roll(np.where(inside, np.where(in_river, bottom * 0 + -999, -999), -999), -dx, 0), -dy, 1)
        drop = m & (h1 < h0 - 0.01)
        xs, ys = np.nonzero(drop)
        if len(xs) == 0: continue
        top = h0[xs, ys]
        low = h1[xs, ys]
        edge = low < -900
        low = np.where(edge, bottom[xs, ys], low)
        # rio: las caidas son cascadas
        isr = in_river[xs, ys]
        for x0, y0, t, lo, e, r in zip(GX[xs, ys], GY[xs, ys], top, low, edge, isr):
            n = max(1, int((t - lo) / STEP))
            zs = t - np.arange(n) * STEP
            px = np.full(n, x0 + dx * STEP * 0.5); py = np.full(n, y0 + dy * STEP * 0.5)
            P.append(np.stack([px, py, zs], 1))
            ii, jj = int(round(x0 / STEP)), int(round(y0 / STEP))
            if e:
                sm = np.array([x0 - C, y0 - C, 0.0])
            else:
                sm = np.array([-gbx[ii, jj], -gby[ii, jj], 0.0])
            sm = sm / (np.linalg.norm(sm) + 1e-9)
            if np.linalg.norm(sm) < 0.5: sm = np.array(nrm, float)
            N.append(np.tile(sm, (n, 1)))
            depth = t - zs
            if r and not e:
                M.append(np.full(n, MAT_ID["foam"])); KND.append(np.full(n, FALL)); PAR.append(depth * 6); TONE.append(np.full(n, -1))
            elif r and e:
                # la caida grande se dibuja aparte
                M.append(np.full(n, MAT_ID["rock"])); KND.append(np.full(n, SOLID)); PAR.append(np.zeros(n)); TONE.append(np.full(n, -1))
            else:
                mm = np.where(depth < 1.0, MAT_ID["grass"], np.where(depth < 3.2, MAT_ID["dirt"], MAT_ID["rock"] if not e else MAT_ID["rock"]))
                if e:
                    mm = np.where(depth < 1.0, MAT_ID["grass"], np.where(depth < 4.0, MAT_ID["dirt"], np.where(depth < 9, MAT_ID["rock"], MAT_ID["under"])))
                M.append(mm); KND.append(np.full(n, SOLID)); PAR.append(np.zeros(n)); TONE.append(np.full(n, -1))
    return P, N, M, KND, PAR, TONE

from scipy.ndimage import gaussian_filter
_sb = gaussian_filter(base, 6)
gbx, gby = np.gradient(_sb, STEP)
P, N, M, KND, PAR, TONE = terrain_points()
for p, n_, m_, k_, a_, t_ in zip(P, N, M, KND, PAR, TONE):
    pts.add(p, n_, m_, k_, a_, -1, t_, shadowable=False)

# la panza: superficie de abajo, normales del gradiente
gyb, gxb = np.gradient(bottom, STEP)
sel = inside
nb = np.stack([gyb[sel] * 0 + np.gradient(bottom, STEP, axis=0)[sel], np.gradient(bottom, STEP, axis=1)[sel], -np.ones(sel.sum())], 1)
nb = nb / np.linalg.norm(nb, axis=1, keepdims=True)
pts.add(np.stack([GX[sel], GY[sel], bottom[sel]], 1), nb, "under", SOLID, 0, -1)

def h_at(x, y):
    i = int(np.clip(round(x / STEP), 0, len(g) - 1)); j = int(np.clip(round(y / STEP), 0, len(g) - 1))
    return float(height[i, j])

# ---------------------------------------------------------------- primitivas
def fib_sphere(n):
    i = np.arange(n) + 0.5
    phi = np.arccos(1 - 2 * i / n); th = np.pi * (1 + 5 ** 0.5) * i
    return np.stack([np.cos(th) * np.sin(phi), np.sin(th) * np.sin(phi), np.cos(phi)], 1)

BALLS = []          # (centro, radio) que hacen sombra
def ball(c, r, mat, kind=SOLID, tree=0, squash=1.0, bumpy=0.0, seed=0):
    n = int(4 * np.pi * r * r / (STEP * STEP) * 1.3) + 20
    d = fib_sphere(n)
    rad = r * (1 + bumpy * (vnoise2(d[:, 0] * 3 + seed, d[:, 1] * 3 + d[:, 2] * 2, seed) - 0.5))
    p = np.array(c) + d * rad[:, None] * np.array([1, 1, squash])
    nn = d / np.array([1, 1, squash]); nn /= np.linalg.norm(nn, axis=1, keepdims=True)
    pts.add(p, nn, mat, kind, 0, tree)
    BALLS.append((np.array(c, float), r * (0.92 if squash == 1 else 0.85), squash))

def cylinder(c, r, h, mat, tree=0, kind=SOLID):
    n_ang = max(8, int(2 * np.pi * r / STEP)); n_h = max(2, int(h / STEP))
    a = np.linspace(0, 2 * np.pi, n_ang, endpoint=False)
    A, Z = np.meshgrid(a, np.linspace(0, h, n_h), indexing="ij")
    p = np.stack([c[0] + r * np.cos(A).ravel(), c[1] + r * np.sin(A).ravel(), c[2] + Z.ravel()], 1)
    nn = np.stack([np.cos(A).ravel(), np.sin(A).ravel(), 0 * A.ravel()], 1)
    pts.add(p, nn, mat, kind, 0, tree)

def cone(c, r, h, mat, tree=0, kind=SOLID):
    n_h = max(3, int(h / STEP * 1.2))
    out_p, out_n = [], []
    for zi in np.linspace(0, 1, n_h):
        rr_ = r * (1 - zi)
        n_ang = max(6, int(2 * np.pi * rr_ / STEP * 1.2))
        a = np.linspace(0, 2 * np.pi, n_ang, endpoint=False) + zi * 3
        jag = 1 + 0.12 * np.sin(a * 7 + zi * 20)
        out_p.append(np.stack([c[0] + rr_ * jag * np.cos(a), c[1] + rr_ * jag * np.sin(a), np.full(n_ang, c[2] + zi * h)], 1))
        s = r / h
        nn = np.stack([np.cos(a), np.sin(a), np.full(n_ang, s)], 1); nn /= np.linalg.norm(nn, axis=1, keepdims=True)
        out_n.append(nn)
    # base
    for rr_ in np.arange(0, r, STEP):
        n_ang = max(6, int(2 * np.pi * rr_ / STEP))
        a = np.linspace(0, 2 * np.pi, n_ang, endpoint=False)
        out_p.append(np.stack([c[0] + rr_ * np.cos(a), c[1] + rr_ * np.sin(a), np.full(n_ang, c[2])], 1))
        out_n.append(np.tile([0, 0, -1.0], (n_ang, 1)))
    pts.add(np.concatenate(out_p), np.concatenate(out_n), mat, kind, 0, tree)
    BALLS.append((np.array([c[0], c[1], c[2] + h * 0.33]), r * 0.62, 1.0))

def quad(o, u, v, nrm, mat, kind=SOLID, tone=None, param=0, dt_of=None):
    u = np.array(u, float); v = np.array(v, float)
    nu = max(2, int(np.linalg.norm(u) / STEP) + 1); nv = max(2, int(np.linalg.norm(v) / STEP) + 1)
    a, b = np.meshgrid(np.linspace(0, 1, nu), np.linspace(0, 1, nv), indexing="ij")
    p = np.array(o, float) + a.ravel()[:, None] * u + b.ravel()[:, None] * v
    pts.add(p, np.tile(nrm, (len(p), 1)), mat, kind, param, 0, tone, dt=0 if dt_of is None else dt_of(a.ravel(), b.ravel(), p))
    return a.ravel(), b.ravel(), p

# ---------------------------------------------------------------- arboles
TREES = []
def deciduous(x, y, r, mat, tid, trunk_h=None):
    z0 = h_at(x, y)
    th = trunk_h if trunk_h else r * 0.9
    cylinder((x, y, z0), 0.9, th + r * 0.6, "wood", 0)
    cz = z0 + th + r * 0.85
    lobes = [(0, 0, 0, 1.0)]
    k = rng.integers(4, 7)
    for i in range(k):
        a = i / k * 2 * np.pi + rng.random()
        lobes.append((np.cos(a) * r * 0.55, np.sin(a) * r * 0.55, rng.uniform(-0.35, 0.25) * r, rng.uniform(0.5, 0.68)))
    lobes.append((0, 0, r * 0.55, 0.62))
    for ox, oy, oz, s in lobes:
        ball((x + ox, y + oy, cz + oz), r * s, mat, LEAF, tid, bumpy=0.25, seed=tid * 7 + int(s * 10))
    TREES.append(dict(id=tid, x=x, y=y, top=cz + r * 1.2, bot=cz - r * 0.8, r=r, mat=mat, z0=z0))

def pine(x, y, h, tid):
    z0 = h_at(x, y)
    cylinder((x, y, z0), 0.7, h * 0.3, "wood", 0)
    tiers = 3
    for i in range(tiers):
        rr_ = h * 0.33 * (1 - i * 0.24)
        cone((x, y, z0 + h * 0.18 + i * h * 0.24), rr_, h * 0.48, "pine", tid, LEAF)
    TREES.append(dict(id=tid, x=x, y=y, top=z0 + h * 1.15, bot=z0 + h * 0.18, r=h * 0.33, mat="pine", z0=z0))

def clear_of(x, y, rad):
    i = int(round(x / STEP)); j = int(round(y / STEP))
    if not (0 <= i < len(g) and 0 <= j < len(g)): return False
    if not inside[i, j] or rr[i, j] > edge_r[i, j] - rad - 1: return False
    return dist[i, j] > RW[i, j] + rad + 1.5

# casa
CAB = dict(x=40.5, y=63.0, w=11.0, d=8.0, hw=6.5, rh=5.5)

tid = 1
plan = [
    ("pine", 21, 35, 16), ("pine", 25, 23, 14), ("pine", 36, 19, 15), ("pine", 17, 46, 12), ("pine", 46, 15, 12),
    ("orange", 58, 30, 6.5), ("red", 64, 44, 5.5), ("yellow", 26, 52, 5.5), ("green", 74, 56, 6.0),
    ("pine", 70, 26, 12), ("green", 26, 76, 5.0), ("red", 66, 92, 4.5),
    ("yellow", 80, 38, 4.5), ("orange", 36, 86, 4.5), ("orange", 62, 64, 4.0), ("green", 50, 88, 4.0),
]
for kind_, x, y, s in plan:
    if not clear_of(x, y, 2): continue
    if abs(x - CAB["x"]) < CAB["w"] / 2 + s and abs(y - CAB["y"]) < CAB["d"] / 2 + s: continue
    if kind_ == "pine": pine(x, y, s, tid)
    else: deciduous(x, y, s, kind_, tid)
    tid += 1

# ---------------------------------------------------------------- casa
cx, cy = CAB["x"], CAB["y"]
z0 = h_at(cx, cy)
w2, d2, hw, rh = CAB["w"] / 2, CAB["d"] / 2, CAB["hw"], CAB["rh"]
# piso de piedra
quad((cx - w2 - 0.6, cy - d2 - 0.6, z0 + 0.8), (2 * w2 + 1.2, 0, 0), (0, 2 * d2 + 1.2, 0), (0, 0, 1), "rock")
quad((cx - w2 - 0.6, cy + d2 + 0.6, z0), (2 * w2 + 1.2, 0, 0), (0, 0, 0.8), (0, 1, 0), "rock")
quad((cx + w2 + 0.6, cy - d2 - 0.6, z0), (0, 2 * d2 + 1.2, 0), (0, 0, 0.8), (1, 0, 0), "rock")
zb = z0 + 0.8
# paredes: tablas (tono segun franja)
for (o, u, v, n) in [((cx - w2, cy + d2, zb), (2 * w2, 0, 0), (0, 0, hw), (0, 1, 0)),
                     ((cx + w2, cy - d2, zb), (0, 2 * d2, 0), (0, 0, hw), (1, 0, 0)),
                     ((cx - w2, cy - d2, zb), (2 * w2, 0, 0), (0, 0, hw), (0, -1, 0)),
                     ((cx - w2, cy - d2, zb), (0, 2 * d2, 0), (0, 0, hw), (-1, 0, 0))]:
    a, b, p = quad(o, u, v, n, "wood", dt_of=lambda a, b, p: np.where(((p[:, 2] - zb) % 1.1) < 0.33, -1, 0))
# frontones (triangulos) en los lados x
for side in (-1, 1):
    xs = cx + side * w2
    for zz in np.arange(0, rh, STEP):
        half = d2 * (1 - zz / rh) + 0.3
        ys = np.arange(cy - half, cy + half, STEP)
        pts.add(np.stack([np.full(len(ys), xs), ys, np.full(len(ys), zb + hw + zz)], 1), np.tile([side, 0, 0.0], (len(ys), 1)), "wood")
# techo: dos aguas a lo largo de x
ov = 1.3
for sgn in (-1, 1):
    o = (cx - w2 - ov, cy + sgn * (d2 + ov), zb + hw - ov * rh / d2 * 0.5)
    u = (2 * w2 + 2 * ov, 0, 0)
    v = (0, -sgn * (d2 + ov), rh + ov * rh / d2 * 0.5)
    nrm = np.array([0, sgn * rh, d2]); nrm = nrm / np.linalg.norm(nrm)
    a, b, p = quad(o, u, v, nrm, "roof", dt_of=lambda a, b, p: np.where(b > 0.93, 1, np.where((b * 7.0 + 0.5 * (np.floor(a * 14) % 2)) % 1 < 0.28, -1, 0)))
# chimenea
chx, chy = cx - w2 + 2.5, cy - 1.5
for (o, u, v, n) in [((chx - 1.1, chy + 1.1, zb + hw), (2.2, 0, 0), (0, 0, rh + 3.2), (0, 1, 0)),
                     ((chx + 1.1, chy - 1.1, zb + hw), (0, 2.2, 0), (0, 0, rh + 3.2), (1, 0, 0)),
                     ((chx - 1.1, chy - 1.1, zb + hw + rh + 3.2), (2.2, 0, 0), (0, 2.2, 0), (0, 0, 1))]:
    quad(o, u, v, n, "rock")
CHIMNEY = (chx, chy, zb + hw + rh + 3.4)
BALLS.append((np.array([cx, cy, zb + hw * 0.6]), 4.5, 1.0))

# ventanas y puerta (encima de la pared, un poco afuera)
def window(o, u, v, n):
    quad(np.array(o) + np.array(n) * 0.08, u, v, n, "glass", WINDOW)
def frame(o, u, v, n):
    quad(np.array(o) + np.array(n) * 0.12, u, v, n, "wood", SOLID, tone=1)
# frente (+y): puerta y una ventana
frame((cx - 3.6, cy + d2, zb), (2.6, 0, 0), (0, 0, 4.6), (0, 1, 0))
quad((cx - 3.3, cy + d2 + 0.16, zb), (2.0, 0, 0), (0, 0, 4.1), (0, 1, 0), "wood", SOLID, tone=2)
window((cx + 1.0, cy + d2, zb + 2.0), (2.6, 0, 0), (0, 0, 2.2), (0, 1, 0))
window((cx + 4.0, cy + d2, zb + 2.0), (1.0, 0, 0), (0, 0, 2.2), (0, 1, 0))
# costado (+x): una ventana
window((cx + w2, cy - 1.4, zb + 2.0), (0, 2.8, 0), (0, 0, 2.2), (1, 0, 0))
# farol junto a la puerta
LANTERN = (cx - 4.4, cy + d2 + 0.6, zb + 4.0)
ball(LANTERN, 0.55, "glass", LAMP)

# rueda de agua: al costado +x de la casa? va sobre el rio, plano xz (eje en y)
# busco el punto del rio mas cercano a la casa
# ---------------------------------------------------------------- rocas
def rock(x, y, r, mat="rock", sq=0.7):
    z = h_at(x, y)
    ball((x, y, z + r * 0.35), r, mat, SOLID, 0, squash=sq, bumpy=0.35, seed=int(x * 3 + y))

# a lo largo del rio, en las orillas
for i in range(6, len(path) - 6, 23):
    px_, py_ = path[i]
    t = path[min(i + 1, len(path) - 1)] - path[i]; t /= (np.linalg.norm(t) + 1e-6)
    nrm = np.array([-t[1], t[0]])
    side = 1 if (i // 23) % 2 else -1
    q = np.array([px_, py_]) + nrm * side * (RW.max() + 0.6)
    rock(q[0], q[1], rng.uniform(1.2, 2.0), "rock" if rng.random() < 0.6 else "moss")
# manantial
for a in np.linspace(0, 2 * np.pi, 6, endpoint=False):
    rock(31 + np.cos(a + 0.4) * 4.6, 31 + np.sin(a + 0.4) * 4.6, rng.uniform(1.4, 2.3), "rock")
# sueltas
for (x, y, r) in [(62, 70, 1.6), (34, 52, 1.3), (86, 66, 1.4), (50, 20, 1.8), (16, 60, 1.5)]:
    if clear_of(x, y, 1): rock(x, y, r, "moss" if r < 1.5 else "rock")
# calabazas
for (x, y) in [(33.5, 70.5), (35.2, 72.2), (31.8, 69.4)]:
    z = h_at(x, y)
    ball((x, y, z + 0.6), 0.85, "pumpkin", SOLID, 0, squash=0.75)

# ---------------------------------------------------------------- puente
bi = int(np.argmin(np.hypot(path[:, 0] - 63, path[:, 1] - 79)))
bz = path_h[bi] + 0.5
for k_, yy in enumerate(np.arange(73.6, 84.6, 1.0)):
    quad((61.4, yy, bz), (3.2, 0, 0), (0, 0.85, 0), (0, 0, 1), "wood", SOLID, tone=3 if k_ % 2 else 4)
    quad((61.4, yy + 0.85, bz - 0.5), (3.2, 0, 0), (0, 0, 0.5), (0, 1, 0), "wood", SOLID, tone=2)
for yy in (74.0, 79.0, 84.0):
    for xx in (61.4, 64.6):
        cylinder((xx, yy, bz), 0.25, 1.8, "wood")
for xx in (61.4, 64.6):
    quad((xx, 74.0, bz + 1.6), (0, 10.0, 0), (0, 0, 0.3), (1, 0, 0), "wood", SOLID, tone=3)

# ---------------------------------------------------------------- fogata
FX, FY = 79.0, 65.0
fz = h_at(FX, FY)
for a in np.linspace(0, 2 * np.pi, 8, endpoint=False):
    ball((FX + np.cos(a) * 1.7, FY + np.sin(a) * 1.7, fz + 0.2), 0.55, "rock", SOLID, 0, squash=0.8)
for a in (0.5, 2.1):
    for t in np.linspace(-1.3, 1.3, 9):
        ball((FX + np.cos(a) * t, FY + np.sin(a) * t, fz + 0.35), 0.38, "wood", SOLID, 0)
# llama: un cono de puntos que el shader hace titilar
FIREP = []
for zz in np.arange(0, 3.2, STEP * 0.7):
    rad = 1.0 * (1 - zz / 3.2) ** 0.8
    for a in np.linspace(0, 2 * np.pi, max(6, int(2 * np.pi * rad / (STEP * 0.7))), endpoint=False):
        FIREP.append((FX + np.cos(a) * rad, FY + np.sin(a) * rad, fz + 0.5 + zz, zz / 3.2))
FIREP = np.array(FIREP)
pts.add(FIREP[:, :3], np.tile([0.6, 0.6, 0.5], (len(FIREP), 1)), "pumpkin", FIRE, FIREP[:, 3] * 255, tone=4)
# troncos para sentarse
for (bx, by, ax) in [(75.6, 63.2, 0), (81.8, 61.8, 1)]:
    for t in np.linspace(-1.6, 1.6, 12):
        ball((bx + (t if ax == 0 else 0), by + (t if ax == 1 else 0), h_at(bx, by) + 0.6), 0.62, "wood", SOLID, 0)
CAMP = (FX, FY, fz + 1.5)

# ---------------------------------------------------------------- arbustos
for (x, y, r, m) in [(88, 58, 1.8, "green"), (70, 89, 1.6, "red"), (86, 74, 1.7, "yellow"), (18, 62, 1.6, "green"),
                     (56, 22, 1.5, "moss"), (30, 82, 1.4, "orange"), (47, 72, 1.3, "green"), (72, 48, 1.5, "moss")]:
    if clear_of(x, y, 0.5):
        z = h_at(x, y)
        ball((x, y, z + r * 0.6), r, m, SOLID, 0, squash=0.8, bumpy=0.3, seed=int(x + y))

# ---------------------------------------------------------------- cascada al vacio
mouth = path[-1]
# ultimo punto del rio dentro de la isla
k_in = [i for i, (x, y) in enumerate(path) if inside[int(np.clip(round(x / STEP), 0, len(g) - 1)), int(np.clip(round(y / STEP), 0, len(g) - 1))]]
k_last = k_in[-1]
mx, my = path[k_last]
fdir = path[k_last] - path[k_last - 3]; fdir /= np.linalg.norm(fdir)
lvl = path_h[k_last] - 0.9
side_v = np.array([-fdir[1], fdir[0]])
FALLP = []
for dz in np.arange(0, 78, STEP * 0.8):
    out = 0.4 + 0.028 * dz ** 1.35
    widen = RW.max() * (1 + dz / 90)
    for t in np.arange(-widen, widen, STEP):
        q = np.array([mx, my]) + fdir * out + side_v * t
        FALLP.append((q[0], q[1], lvl - dz, dz))
FALLP = np.array(FALLP)
nf = np.tile(np.r_[fdir, 0.25], (len(FALLP), 1))
pts.add(FALLP[:, :3], nf, "foam", FALL, FALLP[:, 3] * 3.2)

# ---------------------------------------------------------------- rueda de agua (aparte)
# en la pared +x de la casa, en el plano y-z (se ve como una elipse de frente a la derecha)
WR = 5.4
wyc = CAB["y"]
wi = int(np.argmin(np.abs(path[:, 1] - wyc) + 5 * np.abs(path[:, 0] - 51)))
wz = path_h[wi] - 0.9 + WR * 0.45
wheel_c = np.array([CAB["x"] + CAB["w"] / 2 + 2.2, wyc, wz])
WHEELP = []
for side in (-0.8, 0.8):
    for rad in np.arange(0, WR, STEP * 0.6):
        n_a = max(6, int(2 * np.pi * rad / (STEP * 0.6)))
        for a in np.linspace(0, 2 * np.pi, n_a, endpoint=False):
            p = wheel_c + np.array([side, np.cos(a) * rad, np.sin(a) * rad])
            WHEELP.append((*p, rad / WR, (a / (2 * np.pi)) % 1.0, side))
WHEELP = np.array(WHEELP)
wk = np.where(WHEELP[:, 3] > 0.74, WHEEL_RIM, np.where(WHEELP[:, 3] < 0.17, SOLID, WHEEL_IN))
pts.add(WHEELP[:, :3], np.tile([1.0, 0, 0], (len(WHEELP), 1)), "wood", wk, WHEELP[:, 4] * 255, tone=np.where(WHEELP[:, 3] < 0.17, 1, 3))
# el eje entra a la casa
cylinder((wheel_c[0] - 2.2, wyc, wz - 0.4), 0.4, 0.8, "wood")
# ---------------------------------------------------------------- proyeccion y z-buffer
D = pts.cat()
Pp, Nn = D["P"], D["N"]
Nn = Nn / (np.linalg.norm(Nn, axis=1, keepdims=True) + 1e-9)
sx = ((Pp[:, 0] - Pp[:, 1])) * SC + OX
sy = (0.5 * (Pp[:, 0] + Pp[:, 1]) - K * Pp[:, 2]) * SC + OY
near = (Pp[:, 0] + Pp[:, 1]) + 2 * K * Pp[:, 2]
# solo lo que mira a la camara
view = np.array([1.0, 1.0, 2 * K * 0.5 * 2]); view /= np.linalg.norm(view)
facing = ((Nn @ view) > -0.05) | ~D["shadow"]
ix, iy = np.floor(sx).astype(int), np.floor(sy).astype(int)
ok = facing & (ix >= 0) & (ix < W) & (iy >= 0) & (iy < H)

# sombras: el sol contra las bolas (copas, casa)
def shadowed(P):
    out = np.zeros(len(P), bool)
    for c, r, sq in BALLS:
        oc = (P - c) / np.array([1, 1, sq]); ld = L / np.array([1, 1, sq])
        a = ld @ ld; b = 2 * (oc @ ld); cc = (oc * oc).sum(1) - r * r
        disc = b * b - 4 * a * cc
        t = (-b - np.sqrt(np.maximum(disc, 0))) / (2 * a)
        t2 = (-b + np.sqrt(np.maximum(disc, 0))) / (2 * a)
        out |= (disc > 0) & (t2 > 0.6) & (cc > 0)
    return out
SH = np.zeros(len(Pp), bool)
SH[ok] = shadowed(Pp[ok])

lam = Nn @ L
mat = D["mat"]; kind = D["kind"]
tone = np.where(lam < -0.1, 1, np.where(lam < 0.3, 2, np.where(lam < 0.72, 3, 4)))
# textura: pasto con matas, piedra con estratos, follaje con racimos
hn = vnoise2(Pp[:, 0] * 1.7, Pp[:, 1] * 1.7 + Pp[:, 2], 3)
grass = mat == MAT_ID["grass"]
top = Nn[:, 2] > 0.9
tone = np.where(grass & top, np.where(hn > 0.78, 4, np.where(hn < 0.22, 2, 3)), tone)
rk = (mat == MAT_ID["rock"]) | (mat == MAT_ID["under"]) | (mat == MAT_ID["dirt"])
strata = vnoise2(Pp[:, 2] * 1.1, (Pp[:, 0] + Pp[:, 1]) * 0.15, 21)
tone = np.where(rk & ~top, np.clip(tone + np.where(strata > 0.7, 1, np.where(strata < 0.25, -1, 0)), 1, 4), tone)
leaf = kind == LEAF
ln = vnoise2(Pp[:, 0] * 1.3 + Pp[:, 2] * 0.7, Pp[:, 1] * 1.3 - Pp[:, 2] * 0.5, 31)
tone = np.where(leaf & (ln > 0.8), np.minimum(tone + 1, 4), tone)
tone = np.where(leaf & (ln < 0.18), np.maximum(tone - 1, 1), tone)
# la panza: mas oscura abajo
und = mat == MAT_ID["under"]
zb_ = Pp[:, 2] + 2.5 * vnoise2(Pp[:, 0] * 0.6, Pp[:, 1] * 0.6, 41)
tone = np.where(und, np.where(zb_ > -3, 3, np.where(zb_ > -11, 2, 1)) + ((lam > 0.45) & (zb_ > -16)), tone)
tone = np.where(SH, np.maximum(tone - 1 - (tone >= 4), 1), tone)
# tonos fijos
tone = np.clip(tone + D["dt"], 1, 4)
fixed = D["tone"] >= 0
tone = np.where(fixed, D["tone"], tone)
# agua: tono por luz y orilla
wat = kind == WATER
tone = np.where(wat, 2, tone)
tone = np.where(wat & SH, 1, tone)
pal_idx = (mat * 8 + tone).astype(int)

def zbuffer(mask):
    sel = np.nonzero(ok & mask)[0]
    pix = iy[sel] * W + ix[sel]
    order = np.lexsort((near[sel], pix))
    sel = sel[order]; pix = pix[order]
    last = np.r_[pix[1:] != pix[:-1], True]
    sel = sel[last]; pix = pix[last]
    return sel, pix

def layer(mask):
    sel, pix = zbuffer(mask)
    R = np.zeros(W * H, int); G = np.zeros(W * H, int); B = np.zeros(W * H, int)
    NEAR = np.full(W * H, -1e9); TREE = np.full(W * H, -1, int)
    R[pix] = pal_idx[sel]; G[pix] = kind[sel]; B[pix] = np.clip(np.round(D["param"][sel]) % 256, 0, 255)
    NEAR[pix] = near[sel]; TREE[pix] = D["tree"][sel]
    return R.reshape(H, W), G.reshape(H, W), B.reshape(H, W), NEAR.reshape(H, W), TREE.reshape(H, W), sel, pix

R0, G0, B0, N0, T0, sel0, pix0 = layer(np.ones(len(Pp), bool))
R1, G1, B1, N1, T1, _, _ = layer((kind != LEAF) & (kind != WHEEL_IN) & (kind != FIRE) & (kind != FALL))

# contornos: donde el vecino esta mucho mas lejos o es aire
def outline(R, G, NR, objects_only_mask, TR):
    R = R.copy()
    air = G == AIR
    for dy, dx in [(0, 1), (0, -1), (1, 0), (-1, 0)]:
        nb_air = np.roll(np.roll(air, dy, 0), dx, 1)
        nb_far = (np.roll(np.roll(NR, dy, 0), dx, 1) < NR - 6) & (TR >= 0)
        edge = (~air) & (nb_air | nb_far) & objects_only_mask
        tone_ = R % 8
        R = np.where(edge, R - tone_ + np.maximum(tone_ - 2, 0), R)
    return R
water_like = (G0 == WATER) | (G0 == FALL)
R0 = outline(R0, G0, N0, ~water_like, T0)
R1 = outline(R1, G1, N1, ~((G1 == WATER) | (G1 == FALL)), T1)

# cuanto se mece cada pixel de follaje: de la base de la copa (0) a la punta (255), en filas
SW = np.zeros((H, W), int)
trees_px = {}
for t in TREES:
    m = (T0 == t["id"]) & (G0 == LEAF)
    ys, xs = np.nonzero(m)
    if len(ys) == 0: continue
    y0, y1 = ys.min(), ys.max()
    f = (y1 - ys) / max(1, y1 - y0)
    SW[ys, xs] = np.clip(f * 255, 0, 255)
    trees_px[t["id"]] = (xs.mean(), ys.mean(), xs.min(), xs.max(), y0, y1)

def u16(v):
    v = np.clip((v + 200) * 64, 0, 65535).astype(int)
    return v >> 8, v & 255

# tree id en B para follaje
B0 = np.where(G0 == LEAF, T0, B0)
B1 = np.where(G1 == LEAF, T1, B1)

def save(R, G, B, A, name):
    im = np.stack([R, G, B, A], -1).astype(np.uint8)
    Image.fromarray(im, "RGBA").save(os.path.join(OUT, name))

A = np.full((H, W), 255)
save(R0, G0, B0, A, "scene.png")
save(R1, G1, B1, A, "behind.png")
hi, lo = u16(np.where(G0 == AIR, -200, N0))
save(hi, lo, SW, A, "depth.png")

# ---------------------------------------------------------------- paletas
def srgb2lin(c): c = np.asarray(c) / 255.0; return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
def lin2srgb(c): c = np.clip(c, 0, 1); return np.round(255 * np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)).astype(int)
NP = 256
pal = np.zeros((4, NP, 3), int)
names = list(MATS)
for mi, name in enumerate(names):
    ramp = MATS[name]
    for t in range(8):
        c = ramp[min(max(t, 0), 4)] if t <= 4 else ramp[4]
        lin = srgb2lin(c)
        luma = lin @ np.array([0.2126, 0.7152, 0.0722])
        day = lin
        # noche: luz de luna, azul, comprimida, con algo de contraste
        night = 0.30 * lin * np.array([0.52, 0.66, 1.25]) + 0.20 * luma * np.array([0.20, 0.34, 0.85])
        # amanecer: lavanda y rosa, un poco oscuro
        dawn = lin * np.array([0.92, 0.70, 0.80]) * 0.8 + luma * np.array([0.10, 0.04, 0.10])
        # atardecer: dorado y naranja
        dusk = lin * np.array([1.22, 0.70, 0.46]) * 0.85 + luma * np.array([0.24, 0.07, 0.03])
        if name == "cloud":
            night = night * 0.5
            dusk = lin * np.array([1.0, 0.72, 0.62])
        if name == "glass":
            warm = srgb2lin([(70, 40, 30), (150, 80, 40), (255, 176, 80), (255, 214, 130), (255, 240, 190)][min(t, 4)])
            night = warm; dusk = warm * 0.8 + dusk * 0.2; dawn = dawn
        pal[0, mi * 8 + t] = lin2srgb(night)
        pal[1, mi * 8 + t] = lin2srgb(dawn)
        pal[2, mi * 8 + t] = lin2srgb(day)
        pal[3, mi * 8 + t] = lin2srgb(dusk)
Image.fromarray(np.concatenate([pal, np.full((4, NP, 1), 255)], -1).astype(np.uint8), "RGBA").save(os.path.join(OUT, "palette.png"))

# ---------------------------------------------------------------- constantes para el shader
def proj(p):
    return ((p[0] - p[1]) * SC + OX, (0.5 * (p[0] + p[1]) - K * p[2]) * SC + OY)
lines = []
lines.append("\n".join(f"#define M_{k.upper()} {v}" for k, v in MAT_ID.items()))
tl = [trees_px[t["id"]] for t in TREES if t["id"] in trees_px and t["mat"] != "pine"]
lines.append(f"#define CANOPIES {len(tl)}")
lines.append("static const float4 CANOPY[CANOPIES] = { " + ", ".join(f"float4({a:.1f}, {b:.1f}, {(d - c) / 2:.1f}, {(f - e) / 2:.1f})" for a, b, c, d, e, f in tl) + " };")
tm = [MAT_ID[t["mat"]] for t in TREES if t["id"] in trees_px and t["mat"] != "pine"]
lines.append("static const uint CANOPY_MAT[CANOPIES] = { " + ", ".join(str(m) for m in tm) + " };")
ch = proj(CHIMNEY); lines.append(f"static const float2 CHIMNEY = float2({ch[0]:.1f}, {ch[1]:.1f});")
ln_ = proj(LANTERN); lines.append(f"static const float2 LANTERN = float2({ln_[0]:.1f}, {ln_[1]:.1f});")
cp = proj(CAMP); lines.append(f"static const float2 CAMP = float2({cp[0]:.1f}, {cp[1]:.1f});")
fb = proj((mx + fdir[0] * 2.5, my + fdir[1] * 2.5, lvl - 70)); lines.append(f"static const float2 FALL_FOOT = float2({fb[0]:.1f}, {fb[1]:.1f});")
ft = proj((mx, my, lvl)); lines.append(f"static const float2 FALL_TOP = float2({ft[0]:.1f}, {ft[1]:.1f});")
# puntos del rio para los peces
rp = []
for i in range(20, k_last - 6, 3):
    x_, y_ = proj((path[i][0], path[i][1], path_h[i] - 0.9))
    xi, yi = int(x_), int(y_)
    if not (0 <= xi < W and 6 <= yi < H): continue
    win = G0[yi - 2:yi + 3, xi - 3:xi + 4]
    if (win == WATER).mean() < 0.6: continue
    if rp and min(abs(x_ - p_[0]) + abs(y_ - p_[1]) for p_ in rp) < 10: continue
    rp.append((x_, y_))
rp = rp[:8]
lines.append(f"#define SPOTS {len(rp)}")
lines.append("static const float2 SPOT[SPOTS] = { " + ", ".join(f"float2({a:.1f}, {b:.1f})" for a, b in rp) + " };")
ys_, xs_ = np.nonzero(G0 != AIR)
lines.append(f"static const float4 ISLAND = float4({xs_.min()}, {ys_.min()}, {xs_.max()}, {ys_.max()});")
lines.append(f"#define ART float2({W}, {H})")
FONT = {
 "A": [".#.", "#.#", "###", "#.#", "#.#"], "B": ["##.", "#.#", "##.", "#.#", "##."], "C": [".##", "#..", "#..", "#..", ".##"],
 "D": ["##.", "#.#", "#.#", "#.#", "##."], "E": ["###", "#..", "##.", "#..", "###"], "F": ["###", "#..", "##.", "#..", "#.."],
 "G": [".##", "#..", "#.#", "#.#", ".##"], "H": ["#.#", "#.#", "###", "#.#", "#.#"], "I": ["###", ".#.", ".#.", ".#.", "###"],
 "J": ["..#", "..#", "..#", "#.#", ".#."], "K": ["#.#", "#.#", "##.", "#.#", "#.#"], "L": ["#..", "#..", "#..", "#..", "###"],
 "M": ["#.#", "###", "###", "#.#", "#.#"], "N": ["##.", "#.#", "#.#", "#.#", "#.#"], "O": [".#.", "#.#", "#.#", "#.#", ".#."],
 "P": ["##.", "#.#", "##.", "#..", "#.."], "Q": [".#.", "#.#", "#.#", "##.", ".##"], "R": ["##.", "#.#", "##.", "#.#", "#.#"],
 "S": [".##", "#..", ".#.", "..#", "##."], "T": ["###", ".#.", ".#.", ".#.", ".#."], "U": ["#.#", "#.#", "#.#", "#.#", "###"],
 "V": ["#.#", "#.#", "#.#", "#.#", ".#."], "W": ["#.#", "#.#", "###", "###", "#.#"], "X": ["#.#", "#.#", ".#.", "#.#", "#.#"],
 "Y": ["#.#", "#.#", ".#.", ".#.", ".#."], "Z": ["###", "..#", ".#.", "#..", "###"],
 "0": ["###", "#.#", "#.#", "#.#", "###"], "1": [".#.", "##.", ".#.", ".#.", "###"], "2": ["##.", "..#", ".#.", "#..", "###"],
 "3": ["##.", "..#", ".#.", "..#", "##."], "4": ["#.#", "#.#", "###", "..#", "..#"], "5": ["###", "#..", "##.", "..#", "##."],
 "6": [".##", "#..", "###", "#.#", "###"], "7": ["###", "..#", ".#.", ".#.", ".#."], "8": ["###", "#.#", "###", "#.#", "###"],
 "9": ["###", "#.#", "###", "..#", "##."], ":": ["...", ".#.", "...", ".#.", "..."], ".": ["...", "...", "...", "...", ".#."],
 ",": ["...", "...", "...", ".#.", "#.."], "-": ["...", "...", "###", "...", "..."], "'": [".#.", ".#.", "...", "...", "..."],
 " ": ["...", "...", "...", "...", "..."],
}
ORDER = " 0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ:.,-'"
def glyph(c):
    rows = FONT[c]; v = 0
    for r in rows:
        for ch in r: v = v * 2 + (ch == "#")
    return v
lines.append("static const uint FONT[%d] = { %s };" % (len(ORDER), ", ".join(str(glyph(c)) for c in ORDER)))
def enc(t, n):
    t = t.upper().ljust(n)[:n]
    return [ORDER.index(c) for c in t]
PH = [("DEEP NIGHT", "THE VALLEY SLEEPS"), ("FIRST LIGHT", "MIST ON THE WATER"), ("MORNING", "SMOKE FROM THE CHIMNEY"),
      ("MIDDAY", "SUN HIGH, RIVER BRIGHT"), ("AFTERNOON", "LEAVES ON THE WIND"), ("GOLDEN HOUR", "LONG SHADOWS"),
      ("DUSK", "LANTERNS LIT"), ("NIGHT", "FIREFLIES ABOUT")]
NW = 24
lines.append(f"#define WORDS {NW}")
lines.append("static const uint PHASE[%d] = { %s };" % (len(PH) * NW, ", ".join(str(x) for a, b in PH for x in enc(a, NW))))
lines.append("static const uint NOTE[%d] = { %s };" % (len(PH) * NW, ", ".join(str(x) for a, b in PH for x in enc(b, NW))))
HEADS = ["HOMESTEAD", "THE LAND", "NOTES"]
lines.append("static const uint HEADS[%d] = { %s };" % (len(HEADS) * 12, ", ".join(str(x) for h in HEADS for x in enc(h, 12))))
ICONS = [["..#..", ".###.", "#####", ".#.#.", ".#.#."], ["..#..", ".###.", "..#..", ".###.", "#####"], ["...##", "..###", ".###.", "###..", "#...."]]
def icon(rows):
    v = 0
    for r in rows:
        for ch in r: v = v * 2 + (ch == "#")
    return v
lines.append("static const uint ICON[3] = { %s };" % ", ".join(str(icon(i)) for i in ICONS))
lines.append("static const uint HEAD_LEN[3] = { %s };" % ", ".join(str(len(h)) for h in HEADS))
gen = "\n".join(lines)
if os.path.exists(SHADER):
    s = open(SHADER, encoding="utf-8").read()
    a = s.index("// <gen>"); b = s.index("// </gen>")
    s = s[:a] + "// <gen>\n" + gen + "\n" + s[b:]
    open(SHADER, "w", encoding="utf-8", newline="\n").write(s)
print(gen)

if PREVIEW:
    for row, nm in [(2, "day"), (0, "night"), (3, "dusk"), (1, "dawn")]:
        img = np.zeros((H, W, 3), np.uint8) + np.array([16, 18, 24], np.uint8)
        m = G0 != AIR
        img[m] = pal[row][R0[m]]
        Image.fromarray(img).resize((W * 4, H * 4), Image.NEAREST).save(os.path.join(PREVIEW, f"prev-{nm}.png"))
