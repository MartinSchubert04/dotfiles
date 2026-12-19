// The paladin, in full. A knight in white and gold plate stands in the dark on a still sheet of water, under a
// crown of fire that floats over his helm. The knight is a real model ("VARKHEN // The Obsidian Oathbreaker" by
// Atahan3D on Sketchfab, CC BY 4.0, recolored from obsidian to white and gold and rigged for this), moved by
// layered motion-capture idles and rendered in Blender with a warm key, cold and gold rims and the light of the
// crown. The sheet holds a slow breathing loop and two turns: every 12 to 20 seconds he looks to one side, holds,
// and comes back. Frames are blended, so it moves smooth at any rate.
//
// The water is drawn here: it mirrors him and the fire, darker and bent by its ripples. Ripples run out from his
// feet when he shifts his weight or turns, a drop falls now and then, and typing drips on it too. A command that
// goes well lights the crown white and gold; one that fails flares it red and shakes the water; while one runs,
// the crown turns faster. With music, the flames are as tall as the bass.
//
// Hoja (knight.png): cuadros de FRAME, PER_ROW por fila, COUNT en total: IDLE del loop y LOOK_N de cada giro (a un
// lado y al otro). La ultima fila: donde esta la cabeza en cada cuadro (x e y de a 12 bits en R, G, B).
#ifndef FRAME
#define FRAME float2(232, 450)
#endif
#ifndef PER_ROW
#define PER_ROW 17
#endif
#ifndef COUNT
#define COUNT 224
#endif
#ifndef IDLE
#define IDLE 192
#endif
#ifndef LOOK_N
#define LOOK_N 16
#endif
#ifndef FEET
#define FEET float2(116, 430)
#endif
#ifndef PPU
#define PPU 240.0       // px de la hoja por unidad del modelo
#endif
#ifndef HEAD_ROW
#define HEAD_ROW 3600
#endif
#ifndef FPS_ANIM
#define FPS_ANIM 12.0   // cuadros del loop por segundo (se mezclan: se mueve liso igual)
#endif
#ifndef KNIGHT
#define KNIGHT 0.35     // px de pantalla por unidad del modelo, como parte del alto del dibujo
#endif
#ifndef FEET_Y
#define FEET_Y 0.77     // donde pisa, como parte del alto del dibujo
#endif
#ifndef HALO_UP
#define HALO_UP 0.28    // cuanto mas arriba que la nuca va la corona, en unidades del modelo
#endif
#ifndef HALO_R
#define HALO_R 0.2      // el radio de la corona
#endif
#ifndef FIRE
#define FIRE 1.0        // que tan alto arde
#endif
#ifndef POOL
#define POOL 1.5        // el radio del charco, en unidades del modelo
#endif
#ifndef FAKE_FAIL
#define FAKE_FAIL 0     // segundos: hace de cuenta que fallo un comando (para verlo en --check-design)
#endif
#ifndef FIRST_LOOK
#define FIRST_LOOK 0    // segundos: la primera mirada (0: a los 6 a 9 s)
#endif
#ifndef IVORY
#define IVORY float3(0.925, 0.902, 0.847)
#endif
#ifndef GOLD
#define GOLD float3(0.851, 0.682, 0.373)
#endif

#define SQUASH 0.3      // el piso visto de arriba: cuanto se aplasta un circulo
#define RINGS 8

// State[0]: bendicion, ira, comandos vistos, giro de la corona. [1]: KeyTime de antes, ultima gota de teclas,
// proxima gota, la siguiente onda. [2], [3]: donde esta el dibujo, una celda. [4]: las miradas.
// [5]: el ultimo paso del loop que movio el agua. [8..15]: las ondas (x, y en unidades, cuando, fuerza).
#ifndef ETHERM_AUDIO
static const float4 Audio = 0, Beat = float4(0, 99, 0, 0);
#endif
static float Hear;

// --- Donde esta el dibujo: las marcas del splash (como event-horizon) ---
float2 told() { return Cell; }
static float4 H;
static float2 Cell_;
static bool Wide;
#define Cell Cell_
groupshared uint MarkFirst, MarkLast, MarkWide;
void scan_marks(uint id, uint threads) {
    if (id == 0) { MarkFirst = 0xFFFFFFFF; MarkLast = 0; MarkWide = 0; }
    GroupMemoryBarrierWithGroupSync();
    [loop] for (uint i = id; i < 4000; i += threads) {
        float y = Grid.y + i + 0.5;
        if (y >= min(Grid.w, Size.y)) break;
        uint3 c = uint3(round(term(float2(Grid.x + 1.5, y)).rgb * 255));
        if ((c.r != 0x1a && c.r != 0x1b) || c.g != 0x17 || c.b < 1 || c.b > 40) continue;
        InterlockedMin(MarkFirst, (i << 8) | c.b);
        InterlockedMax(MarkLast, (c.b << 24) | (0xFFFFFF - i));
        InterlockedMax(MarkWide, ((i + 1) << 1) | (c.r == 0x1a));
    }
    GroupMemoryBarrierWithGroupSync();
}
void locate(out float4 h, out float2 cell) {
    float first = -1, row0 = 0, last = -1, row1 = 0;
    bool wide = false;
    if (MarkFirst != 0xFFFFFFFF) {
        first = Grid.y + (MarkFirst >> 8); row0 = MarkFirst & 0xFF;
        last = Grid.y + (0xFFFFFF - (MarkLast & 0xFFFFFF)); row1 = MarkLast >> 24;
        wide = (MarkWide & 1) != 0;
    }
    cell = told();
    h = 0;
    if (first < 0) return;
    float tall = row1 - row0 >= 4 ? (last - first) / (row1 - row0) : cell.y;
    if (abs(tall - cell.y) > 0.75) cell *= tall / cell.y;
    h = float4(Grid.x, last - (row1 - 1) * cell.y, (wide ? 104 : 64) * cell.x, 40 * cell.y);
}
void here(float4 h, float4 cell) { H = h; Cell_ = cell.xy; Wide = cell.z > 0; Hear = Focus * (h.z > 0); }

// --- Las miradas (igual que en el paladin de letras) ---
#define LOOK_EDGE 0.35
#define LOOK_TURN 1.6
#define LOOK_HOLD 2.4
#define LOOK_ALL (2 * LOOK_EDGE + 2 * LOOK_TURN + LOOK_HOLD)
void look() {
    float4 l = Next[4];
    if (Frame == 0) l = float4(0, -1, hash1(uint(Seed * 1e6) + 17) < 0.5 ? 1 : -1, FIRST_LOOK > 0 ? FIRST_LOOK : Time + 6 + 3 * hash1(uint(Seed * 1e6) + 3));
    if (l.y < 0) {
        l.x = fmod(l.x + Delta, IDLE / FPS_ANIM);
        if (LOOK_N > 0 && Time >= l.w) { l.y = 0; l.z = hash1(uint(Time * 977)) < 0.75 ? -l.z : l.z; }
    } else {
        l.y += Delta;
        if (l.y > LOOK_ALL) { l.y = -1; l.w = Time + 12 + 8 * hash1(uint(Time * 613) + 5); }
    }
    Next[4] = l;
}
// Los dos cuadros a mezclar y cuanto del segundo.
void pick(float4 l, out uint f0, out uint f1, out float w) {
    float fi = l.x * FPS_ANIM;
    f0 = uint(fi) % uint(IDLE); f1 = (f0 + 1) % uint(IDLE); w = frac(fi);
    if (l.y < 0 || LOOK_N == 0) return;
    uint clip = uint(IDLE) + (l.z > 0 ? 0 : uint(LOOK_N));
    float t = l.y;
    // Del loop al giro y de vuelta: un fundido corto (el loop esta parado).
    uint idle = uint(round(fi)) % uint(IDLE);
    if (t < LOOK_EDGE) { f0 = idle; f1 = clip; w = ease(t / LOOK_EDGE); return; }
    if (t > LOOK_ALL - LOOK_EDGE) { f0 = clip; f1 = idle; w = ease((t - LOOK_ALL + LOOK_EDGE) / LOOK_EDGE); return; }
    t -= LOOK_EDGE;
    float k = t < LOOK_TURN ? t / LOOK_TURN : t < LOOK_TURN + LOOK_HOLD ? 1 : 1 - (t - LOOK_TURN - LOOK_HOLD) / LOOK_TURN;
    k = saturate(k) * (LOOK_N - 1);
    f0 = clip + min(uint(k), uint(LOOK_N) - 1); f1 = clip + min(uint(k) + 1, uint(LOOK_N) - 1); w = frac(k);
}

// --- La escena en pantalla ---
static float2 Feet;     // donde pisa, en px
static float U;         // px de pantalla por unidad del modelo
static uint F0, F1;
static float FW;
void scene() {
    Feet = H.xy + H.zw * float2(0.5, FEET_Y);
    U = min(H.w * KNIGHT, H.z * 0.6);
    pick(State[4], F0, F1, FW);
}

// Donde esta la cabeza en el cuadro f (unidades del modelo, x al costado, y hacia arriba).
float2 head_at(uint f) {
    uint3 h = uint3(round(image_at(0, float2(f + 0.5, HEAD_ROW + 0.5)).rgb * 255));
    float2 u = float2(h.r << 4 | h.g >> 4, (h.g & 15) << 8 | h.b) / 4095.0;
    return float2((u.x - 0.5) * 2, u.y * 3);
}

// El caballero en `q` (px de la hoja dentro de un cuadro), premultiplicado, con mezcla lineal.
float4 frame_at(uint f, float2 q) {
    float2 base = float2(f % uint(PER_ROW), f / uint(PER_ROW)) * FRAME;
    q = clamp(q - 0.5, 0, FRAME - 1.001);
    float2 i = floor(q), t = q - i;
    float4 a = image_at(0, base + i), b = image_at(0, base + i + float2(1, 0));
    float4 c = image_at(0, base + i + float2(0, 1)), d = image_at(0, base + i + 1);
    a.rgb *= a.a; b.rgb *= b.a; c.rgb *= c.a; d.rgb *= d.a;
    return lerp(lerp(a, b, t.x), lerp(c, d, t.x), t.y);
}
float4 knight(float2 px) {
    float2 q = FEET + (px - Feet) * (PPU / U);
    if (any(q < -1) || any(q > FRAME + 1)) return 0;
    return lerp(frame_at(F0, q), frame_at(F1, q), FW);
}

// --- El fuego ---
float flicker() { return 0.88 + 0.12 * noise(float2(Time * 6, 1.3)) + 0.5 * State[0].x + 0.4 * State[0].y; }
float3 fire_color(float i) {
    float3 c = lerp(float3(0.35, 0.04, 0.01), float3(0.95, 0.3, 0.05), saturate(i * 2.2));
    c = lerp(c, float3(1.0, 0.62, 0.16), saturate(i * 2.2 - 0.9));
    c = lerp(c, float3(1.0, 0.92, 0.66), saturate(i * 2.2 - 1.6));
    c = lerp(c, lerp(float3(1, 0.85, 0.5), float3(1, 1, 0.94), i), State[0].x * 0.8);
    return lerp(c, c * float3(1.15, 0.45, 0.3), State[0].y * 0.75);
}
// La corona en px: el medio y el radio.
static float2 HaloAt;
static float HaloR;
void crown() {
    float2 h = lerp(head_at(F0), head_at(F1), FW);
    HaloAt = Feet + float2(h.x, -(h.y + HALO_UP)) * U;
    HaloR = HALO_R * U;
}
// Las llamas de la corona en `d` (px desde su medio): un anillo fino que arde, con lenguas que suben. `front`: 1
// si lo que se ve ahi es la mitad de adelante (va delante del caballero).
float flames(float2 d, out float front) {
    float rx = HaloR, ry = HaloR * 0.3;
    float x = d.x / rx;
    front = 0;
    if (abs(x) > 1.15 || d.y > ry * 1.6 || d.y < -rx * 1.4) return 0;
    float side = sqrt(saturate(1 - x * x));
    float spin = State[0].w;
    float tall = (0.85 + 0.5 * (Audio.y * Hear) + 0.6 * State[0].y + 0.3 * State[0].x) * FIRE;
    float best = 0;
    [unroll] for (int s = 0; s < 2; s++) {
        float yr = (s == 0 ? ry : -ry) * side;           // el borde de adelante (abajo) y el de atras
        float up = (yr - d.y) / rx;                      // cuanto por encima del anillo
        float ang = atan2(s == 0 ? side : -side, x) + spin;
        float n = noise(float2(ang * 5.5 + s * 11.3, up * 3.2 - Time * 3.1));
        float n2 = fbm(float2(ang * 2.2 + s * 4.7, up * 1.4 - Time * 1.7));
        float h = tall * (0.2 + 0.6 * n2) * (0.55 + 0.45 * side);
        float k = saturate(1 - up / max(h, 0.02));
        float tongue = k * smoothstep(-0.02, 0.03, up) * smoothstep(0.5, 0.75, n * 0.8 + k * 0.45);
        float band = exp(-up * up / 0.0025) * (0.75 + 0.25 * n);
        float v = max(band, tongue) * smoothstep(1.15, 0.85, abs(x));
        if (v > best) { best = v; front = s == 0 ? 1 : 0; }
    }
    return best;
}
// --- El agua ---
// La altura de las ondas y su pendiente en `p` (unidades del modelo sobre el piso, y hacia el que mira).
float2 ripples(float2 p) {
    float2 g = 0;
    [unroll] for (int i = 0; i < RINGS; i++) {
        float4 r = State[8 + i];
        float age = Time - r.z;
        if (r.w <= 0 || age < 0 || age > 7) continue;
        float2 d = p - r.xy;
        float dist = length(d) + 1e-4, front = 0.32 * age;
        float x = dist - front;
        float env = exp(-x * x / (0.012 + 0.03 * age)) * exp(-age * 0.7) * r.w * smoothstep(0, 0.15, age);
        g += d / dist * cos(x * 38) * env;
    }
    return g;
}
// El charco: cuanto hay de agua en `p` (borde irregular).
float pool(float2 p) {
    float a = atan2(p.y, p.x);
    float rr = POOL * (1 + 0.12 * (noise(float2(a * 1.7, 3.1)) - 0.5) * 2 + 0.06 * sin(a * 3 + 1));
    return smoothstep(rr, rr * 0.93, length(p * float2(1, 1.25)));
}

// --- Cada cuadro ---
void reactions() {
    float4 a = Next[0], b = Next[1], s = Next[5];
    float4 l = Next[4];
    if (Frame == 0) { a = float4(0, 0, Shell.w, 0); b = float4(KeyTime, 0, Time + 3, 0); s = 0; [unroll] for (int i = 0; i < RINGS; i++) Next[8 + i] = 0; }
    bool busy = Shell.x > 0 && Shell.y > 0.3;
    bool ended = Frame > 0 && Shell.w != a.z;
    bool failed = ended && Shell.z != 0;
    if (FAKE_FAIL > 0 && Time >= FAKE_FAIL && Time - Delta < FAKE_FAIL) failed = true;
    uint slot = uint(b.w) % RINGS;
    float4 ring = 0;
    bool add = false;
    if (ended && Shell.z == 0) a.x = 1;
    if (failed) { a.y = 1; ring = float4(0, 0.02, Time, 1.6); add = true; }
    a.z = Shell.w;
    a.x *= exp(-Delta * 0.8);
    a.y *= exp(-Delta * 0.6);
    a.w = fmod(a.w + Delta * (0.25 + 1.0 * busy + 0.8 * a.y + 0.3 * Audio.y * Hear), 6283.0);
    // Al cargar el peso (cada vez que el loop pasa por uno de sus cuatro respiros) y al girar: una onda de un pie.
    float step_ = floor(l.x * 4 / (IDLE / FPS_ANIM));
    if (!add && l.y < 0 && step_ != s.x && Frame > 0) {
        ring = float4((hash1(uint(Time * 131)) < 0.5 ? -0.13 : 0.13), 0.02, Time, 0.55); add = true;
    }
    s.x = step_;
    if (!add && l.y >= 0 && l.y - Delta < LOOK_EDGE + 0.2 && l.y >= LOOK_EDGE + 0.2) {
        ring = float4(l.z * 0.1, 0.02, Time, 0.8); add = true;
    }
    // Una gota cada tanto, en cualquier parte del charco.
    if (!add && Time >= b.z) {
        float t = hash1(uint(Time * 733)) * 6.283, r = sqrt(hash1(uint(Time * 977) + 9)) * POOL * 0.75;
        ring = float4(cos(t) * r, sin(t) * r * 0.8, Time, 0.7); add = true;
        b.z = Time + 5 + 6 * hash1(uint(Time * 211));
    }
    // Escribir gotea.
    if (!add && KeyTime < b.x && Frame > 0 && Time - b.y > 0.18) {
        float t = hash1(uint(Time * 5113)) * 6.283, r = (0.35 + 0.5 * hash1(uint(Time * 3301))) * POOL;
        ring = float4(cos(t) * r, sin(t) * r * 0.7, Time, 0.35); add = true;
        b.y = Time;
    }
    b.x = KeyTime;
    if (add) { Next[8 + slot] = ring; b.w = slot + 1; }
    Next[0] = a; Next[1] = b; Next[5] = s;
}

[numthreads(256, 1, 1)] void update(uint id : SV_GroupIndex) {
    scan_marks(id, 256);
    if (id != 0) return;
    float4 found;
    float2 size;
    locate(found, size);
    here(found, float4(size, found.z > 80 * size.x, 0));
    Next[2] = found;
    Next[3] = float4(size, Wide, 0);
    look();
    reactions();
}

float4 overlay(float2 px) {
    here(State[2], State[3]);
    float4 h = H;
    if (h.z == 0 || px.y < Grid.y || px.y >= Grid.w) return term(px);
    // Una linea fina de oro a la izquierda del panel, que se pierde arriba y abajo.
    float lx = h.x + (Wide ? 108.5 : 66.5) * Cell.x;
    if (abs(px.x - lx) < 0.6 * Scale && px.y > h.y + 1.5 * Cell.y && px.y < h.y + 38 * Cell.y) {
        float t = (px.y - h.y) / h.w;
        float a = 0.45 * smoothstep(0.03, 0.25, t) * smoothstep(0.97, 0.7, t);
        return over(float4(GOLD, a), term(px));
    }
    if (any(px < h.xy) || any(px >= h.xy + h.zw)) return term(px);
    float4 under = px.x < h.x + Cell.x ? term(float2(h.x + 2.5 * Cell.x, px.y)) : term(px);
    scene();
    crown();
    float open = ease(Time / 1.2);
    float bless = State[0].x, wrath = State[0].y;
    float fl = flicker();
    float3 fireL = fire_color(0.62) * fl;

    // El fondo: oscuro, con la luz de la corona que se pierde arriba y un piso que apenas se ve.
    float3 base = under.rgb;
    float3 col = base;
    float2 dh = px - HaloAt;
    col += fireL * 0.05 * exp(-length(dh * float2(1, 1.2)) / (U * 0.7));
    float2 fp = (px - Feet) / U;                         // en el piso: x, y (hacia adelante, aplastado)
    float2 pp = float2(fp.x, fp.y / SQUASH);
    float floor_ = smoothstep(-0.05, 0.25, fp.y);
    col += float3(0.05, 0.045, 0.04) * floor_ * exp(-length(pp) / 1.6) * 0.8;

    // El charco: refleja al caballero y al fuego, mas oscuro, movido por las ondas.
    float wet = pool(pp);
    float2 g = ripples(pp);
    if (wet > 0) {
        float2 bend = g * float2(1, SQUASH) * U * 0.05;
        float2 m = float2(px.x, Feet.y - (px.y - Feet.y) * 1.05) + bend;
        float4 rk = knight(m);
        float fade = exp(-max(px.y - Feet.y, 0) / (U * 0.9));
        float3 water = base * 0.35 + float3(0.012, 0.016, 0.024);
        float3 refl = rk.rgb * float3(0.62, 0.66, 0.74) * 0.55 * fade;
        float front_, fr = flames(m - HaloAt, front_);
        refl += fire_color(fr) * fr * 0.45 * fade;
        refl += fireL * 0.06 * exp(-length((m - HaloAt) * float2(1, 1.2)) / (U * 0.6)) * fade;
        float3 w = water * (1 - rk.a * 0.6 * fade) + refl;
        // Las crestas de las ondas toman la luz de la corona.
        float glint = saturate(dot(g, normalize(float2(0.2, -1))) * 2.2);
        w += lerp(fireL, float3(0.72, 0.76, 0.86), 0.45) * glint * glint * 0.24 * (0.4 + fade);
        col = lerp(col, w, wet * open);
    }
    // Sombra de contacto bajo los pies.
    col *= 1 - 0.55 * exp(-dot(pp * float2(1.6, 1.0), pp * float2(1.6, 1.0)) * 6) * smoothstep(-0.1, 0.02, fp.y);

    // Atras: la mitad de atras de la corona.
    float front, fire = flames(dh, front);
    float3 fc = fire_color(fire) * (0.4 + 1.2 * fire);
    if (front < 0.5) col = lerp(col, col + fc, saturate(fire * 1.6) * open);

    // El caballero, alumbrado por la corona desde arriba.
    float4 k = knight(px);
    if (k.a > 0.002) {
        float3 c = k.rgb / k.a;
        float near = exp(-length(dh) / (U * 0.55));
        c += c * fireL * (0.55 * near + 0.08);
        c = lerp(c, c * float3(1.12, 1.05, 0.9) + float3(0.05, 0.04, 0.02), bless * 0.6);
        c = lerp(c, c * float3(1.1, 0.7, 0.6), wrath * 0.35);
        col = lerp(col, c, k.a * open);
    }
    // Adelante: la otra mitad, y el resplandor.
    if (front > 0.5) col += fc * saturate(fire * 1.6) * open;
    col += fireL * 0.22 * exp(-length(dh * float2(1, 2.2)) / (HaloR * 0.8)) * open;

    // Los bordes del dibujo se pierden en el fondo de la terminal.
    float2 e = min(px - h.xy, h.xy + h.zw - px);
    float rim = smoothstep(0, 0.1 * h.z, e.x) * smoothstep(0, 0.05 * h.w, e.y);
    col = lerp(base, col, rim);
    float jitter = frac(52.9829189 * frac(dot(floor(px), float2(0.06711056, 0.00583715))));
    col += (jitter - 0.5) / 255;
    return float4(col, under.a);
}
