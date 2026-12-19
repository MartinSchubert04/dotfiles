// The Wanderer. A hooded rider on a pale horse waits on a forest hillside at the golden hour, under
// trees so old their crowns close the sky. The light comes through a gap in the leaves in slanted shafts
// that shimmer, with pollen drifting in them; the grass and the leaves sway, leaves fall, birds cross,
// the clouds go by, the horse breathes, flicks its tail and lowers its head. It never ends.
//
// Painted as pixel art: every pixel of the drawing is a square of the screen, and every color comes from a
// few short ramps, mixed only by an ordered dither. rider.png (sprite.py) is the rider, the rest is here.
//
// It hears: the light breathes with the bass and the pollen glitters with the treble. A command that
// goes well makes the horse toss its head; one that fails sends a flock out of the trees.
//
// On the right, the clock is drawn in its own letters and the sun (or the moon) walks its road.
#ifndef ROWS_V
#define ROWS_V 230      // pixels of the drawing from top to bottom (fewer: bigger pixels)
#endif
#ifndef WIND
#define WIND 1          // how much the grass and the leaves sway
#endif
#ifndef LIGHT
#define LIGHT 1         // how strong the shafts of light are
#endif
#ifndef GOLD
#define GOLD float3(0.914, 0.698, 0.353)
#endif
#ifndef EMBER
#define EMBER float3(0.851, 0.439, 0.247)
#endif
#ifndef PARCH
#define PARCH float3(0.949, 0.886, 0.753)
#endif
#ifndef DEEP
#define DEEP float3(0.227, 0.118, 0.125)
#endif
#ifndef DUSK
#define DUSK float3(0.627, 0.510, 0.580)
#endif

// Before Etherm 0.12 there is no sound: silence.
#ifndef ETHERM_AUDIO
static const float4 Audio = 0, Beat = float4(0, 99, 0, 0);
float spectrum_at(float t) { return 0; }
float wave_at(float t) { return 0; }
#endif
// It only listens in the tab you are in, with this on screen.
static float Hear;

// The splash starts each of its 40 rows with a block whose color says which row it is (blue; red is 0x1a for
// the wide splash, 0x1b for the narrow one). Two of them are enough to know where everything is and the
// size of a cell, also after it scrolled or in the small preview of Settings. They are never seen: the
// overlay paints the background over them.
float2 told() { return Cell; }
static float4 H;        // where it is: x, y, width, height in pixels. 0 wide: not on screen
static float2 Cell_;    // the cell, as measured
static bool Wide;
#define Cell Cell_
// Las marcas, buscadas por todos los hilos de `update` a la vez (antes un hilo leia fila por fila: era
// casi todo lo que costaba el diseño). Da lo mismo que el bucle de a una: la primera fila con marca y su
// numero, el numero mas grande y su primera fila, y si la ultima marca es del splash ancho.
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
    // La primera puede estar cortada: la cuenta sale de la ultima.
    float tall = row1 - row0 >= 4 ? (last - first) / (row1 - row0) : cell.y;
    if (abs(tall - cell.y) > 0.75) cell *= tall / cell.y;
    h = float4(Grid.x, last - (row1 - 1) * cell.y, (wide ? 104 : 64) * cell.x, 40 * cell.y);
}
void here(float4 h, float4 cell) { H = h; Cell_ = cell.xy; Wide = cell.z > 0; Hear = Focus * (h.z > 0); }

[numthreads(256, 1, 1)] void update(uint mark_id : SV_GroupIndex) {
    scan_marks(mark_id, 256);
    if (mark_id != 0) return;
    float4 found;
    float2 size;
    locate(found, size);
    Next[0] = found;
    Next[1] = float4(size, found.z > 80 * size.x, 0);
}

// ---------------------------------------------------------------------------------------------------
// The palette: short ramps, darkest first.
float3 C(uint h) { return float3((h >> 16) & 255, (h >> 8) & 255, h & 255) / 255.0; }
static const uint SKY[7] = { 0x5A3452, 0x8A4358, 0xBA5A5A, 0xE07E5A, 0xF2A75E, 0xF9CF7C, 0xFFEDB4 };
static const uint FAR_[5] = { 0x512F4C, 0x703E56, 0x95525C, 0xBA6C62, 0xDC906C };
static const uint WOOD[5] = { 0x26182E, 0x362038, 0x4C2B42, 0x6C3C4A, 0xA05E52 };
static const uint DARK[6] = { 0x0D0911, 0x160E1B, 0x211523, 0x32202C, 0xB4603C, 0xF2A65A };
static const uint GRASS[7] = { 0x1A121C, 0x2C2026, 0x45342C, 0x645030, 0x8E7436, 0xC49E46, 0xF4D47E };
#define RAMP(A, N, v, d) C(A[clamp(int(floor((v) * ((N) - 1) + (d))), 0, (N) - 1)])
static const float3 SHINE = float3(1.0, 0.95, 0.80);

static float2 S;        // the sun, in units of the drawing (230 from top to bottom, x from the middle)
static float HW;        // half the width, in the same units
static float X0;        // where the rider stands
static float T;         // the time of the drawing

float seg(float2 p, float2 a, float2 b, out float t) {
    float2 pa = p - a, ba = b - a;
    t = saturate(dot(pa, ba) / dot(ba, ba));
    return length(pa - ba * t);
}

// The hillside: flat where the rider waits, down towards the light, up behind him.
float ground(float x) {
    return 181 + 26 * smoothstep(-5, 140, x) - 16 * smoothstep(-55, -170, x)
         + 1.5 * sin(x * 0.11) * smoothstep(12, 40, abs(x - X0));
}

// How much a shaft of light passes through `q` (0..1). They come out of the gap around the sun, fanned
// to the lower left, and change slowly as the leaves above them move.
float rays(float2 q) {
    float2 d = q - S;
    if (d.y < -4) return 0;
    float a = atan2(d.x, max(d.y, 0.5)), r = length(d);
    float b = noise(float2(a * 6.5 + 3, T * 0.07)) * 0.6 + noise(float2(a * 17 - 4, T * 0.11 + 9)) * 0.4;
    float beam = smoothstep(0.46, 0.7, b) * smoothstep(6, 40, r) * exp(-r / 340);
    beam *= smoothstep(-1.45, -0.85, a) * smoothstep(0.55, 0.05, a);
    // Lo que brilla corre a lo largo del rayo.
    beam *= 0.82 + 0.18 * sin(r * 0.06 - T * 0.7 + a * 23);
    return beam * LIGHT * (1 + 0.45 * (Audio.y * Hear));
}

// The crown: leaves where this is over 0.5.
float leaves(float2 q) {
    float sway = WIND * smoothstep(20, 90, q.y);
    float2 p = q + float2(sin(T * 0.8 + q.y * 0.07 + q.x * 0.01) * 1.3, cos(T * 0.6 + q.x * 0.04) * 0.6) * sway;
    float base = 34 + 30 * noise(float2(p.x * 0.013, 3.1)) + 26 * smoothstep(HW * 0.4, HW, abs(p.x - S.x * 0.3));
    float d = fbm(p * float2(0.05, 0.07)) + 0.32 - saturate((p.y - base) / 46) * 0.9;
    d -= 0.55 * exp(-length((p - S) * float2(0.75, 1.05)) / 46);
    return d;
}

// The trunks in front: x of the middle and half the width at height y.
float2 trunk_l(float y) { return float2(-HW + 15 + 3 * sin(y * 0.025), 10 + 15 * exp(-(232 - y) / 13) + 8 * exp(-y / 26)); }
float2 trunk_r(float y) { return float2(HW - 5 + 2 * sin(y * 0.03 + 1), 8 + 12 * exp(-(232 - y) / 12) + 6 * exp(-y / 30)); }

// A branch: how near (negative inside), and whether this is its edge that faces the sun.
float branch(float2 q, float2 a, float2 b, float w0, float w1, out bool lit) {
    float t, d = seg(q, a, b, t);
    float2 c = a + (b - a) * t;
    float r = d - lerp(w0, w1, t);
    lit = r > -1.4 && dot(q - c, S - c) > 0;
    return r;
}

float3 sky(float2 q, float d) {
    float r = length((q - S) * float2(0.8, 1));
    float v = 0.16 + 0.22 * rays(q) + 0.5 * exp(-r / 80) + 0.32 * exp(-r / 22) + 0.22 * smoothstep(30, 150, q.y);
    // Nubes largas que pasan despacio, con el borde del lado del sol encendido.
    if (q.y > 18 && q.y < 112) {
        float2 c = float2(q.x * 0.016 - T * 0.012, q.y * 0.085);
        float n = fbm(c) - 0.12 * abs(q.y - 64) / 46;
        if (n > 0.5) {
            float lit = fbm(c + float2(-0.06, 0.12)) - 0.12 * abs(q.y + 4 - 64) / 46;
            v += lit < 0.5 ? 0.2 : -0.13;
        }
    }
    if (r < 9) v = 1.2;
    return RAMP(SKY, 7, v, d);
}

// A flock: `n` birds from `at`, flying with `vel`, flapping. True where one of them is.
bool birds(float2 q, float s, float2 at, float2 vel, uint n, float seed) {
    [loop] for (uint i = 0; i < n; i++) {
        float own = hash1(i * 7 + uint(seed * 1000));
        float2 b = at + vel * s * (0.92 + 0.16 * own) + float2(-9.0 * i + own * 4, 3.0 * i * (i & 1 ? -1 : 1) + sin(s * 1.6 + i) * 2);
        int2 o = int2(floor(q - b));
        if (abs(o.x) > 2 || abs(o.y) > 1) continue;
        bool up = frac(s * 2.7 + own) < 0.5;
        int w = abs(o.x);
        if (w == 0 && o.y == 0) return true;
        if (w == 1 && o.y == 0) return true;
        if (w == 2 && o.y == (up ? -1 : 1)) return true;
    }
    return false;
}

// The rider: which frame of the sheet (6 phases of breath across, 3 of the head x 3 of the tail down).
uint rider_frame() {
    uint phase = uint(frac(T / 3.6) * 6);
    float n = floor(T / 8.5), e = T - n * 8.5 - 3;
    uint head = 0, tail = 0;
    if (hash1(uint(n) + 11) < 0.7 && e > 0 && e < 2.2) head = e < 0.35 || e > 1.85 ? 1 : 2;
    // Un comando que salio bien: sacude la cabeza.
    if (Shell.w > 0 && Shell.x == 0 && Shell.z == 0 && Shell.y < 1.4) head = uint(frac(Shell.y * 2.8) * 3) % 3;
    float m = floor(T / 5.3), f = T - m * 5.3 - 1;
    if (hash1(uint(m) + 37) < 0.75 && f > 0 && f < 1) tail = uint(f * 5) % 2 ? 2 : 1;
    return (tail * 3 + head) * 6 + phase;
}

float4 scene(float2 px) {
    float z = max(1, floor(H.w / ROWS_V));
    float2 P = floor((px - H.xy) / z);
    float W = floor(H.z / z), V = floor(H.w / z), s = 230 / V;
    float2 q = (P + 0.5 - float2(W / 2, 0)) * s;
    HW = W / 2 * s;
    S = float2(min(62, HW * 0.48), 62);
    X0 = -HW * 0.22 - 6;
    float d = bayer(P);
    float I = rays(q);
    float g = ground(q.x);
    float3 col;

    // De atras para adelante. El cielo, los pajaros, las colinas lejanas.
    col = sky(q, d);
    float far = 126 + 16 * fbm(float2(q.x * 0.011 + 3, 1.7)) - 6 * smoothstep(0, HW, q.x - S.x + HW * 0.3);
    if (q.y > far) col = RAMP(FAR_, 5, 0.42 + 0.42 * exp(-abs(q.x - S.x) / 70) - (q.y - far) * 0.006 + I * 0.35, d);
    // Los pinos de mas alla.
    {
        float k = floor(q.x / 7), fx = q.x / 7 - k;
        float top = 146 - 20 * hash2(float2(k, 3)) - 8 * noise(float2(q.x * 0.02, 5));
        float k2 = floor(q.x / 5 + 0.5), fx2 = q.x / 5 + 0.5 - k2, top2 = 158 - 14 * hash2(float2(k2, 9));
        if (q.y > top + abs(fx - 0.5) * 2 * 15 || q.y > top2 + abs(fx2 - 0.5) * 2 * 11) {
            float v = 0.3 + 0.35 * exp(-abs(q.x - S.x) / 60) - (q.y - 150) * 0.004 + I * 0.45;
            col = RAMP(WOOD, 5, v, d);
        }
    }
    // Troncos a media distancia, con el borde del lado del sol encendido.
    [unroll] for (uint m = 0; m < 5; m++) {
        static const float4 MID[5] = { float4(-0.66, 4.5, 0.3, 0), float4(-0.33, 2.8, -0.2, 1), float4(0.1, 5.5, 0.4, 2), float4(0.44, 3.0, -0.3, 3), float4(0.8, 4.2, 0.2, 4) };
        float cx = MID[m].x * HW + MID[m].z * (q.y - 120) * 0.12 + sin(q.y * 0.05 + m) * 0.8, w = MID[m].y * (1 + 0.6 * exp(-(200 - q.y) / 14));
        float o = q.x - cx;
        if (abs(o) < w) {
            bool lit = (cx < S.x ? o : -o) > w - 1.6;
            float v = 0.18 + 0.18 * hash2(float2(floor(q.y / 9), m)) * step(0.5, noise(float2(o, q.y * 0.08))) + (lit ? 0.55 : 0) + I * 0.55;
            col = RAMP(WOOD, 5, v, d);
        }
    }
    // Pajaros que cruzan de vez en cuando, entre la copa y los pinos.
    {
        float cyc = 23, n = floor(T / cyc), t = T - n * cyc;
        if (t < 14 && q.y < 130 && birds(q, t, float2(-HW - 12, 98 + hash1(uint(n)) * 14), float2(24 + 9 * hash1(uint(n) + 5), -1.2), 3 + uint(hash1(uint(n) + 9) * 3), n * 0.37))
            col = C(WOOD[0]);
    }
    // Los rayos sobre todo lo lejano: dejan puntos claros que tiemblan.
    if (I > 0.06 && q.y > far - 40 && bayer(P + float2(3, 5)) < I * 0.42) col = lerp(col, SHINE, 0.38);

    // La ladera: pasto, el camino que baja hacia la luz, la sombra larga del jinete.
    float wind = WIND * (sin(T * 1.3 + q.x * 0.05) * 0.7 + sin(T * 2.1 + q.x * 0.13) * 0.3) * (1 + 0.6 * (Audio.y * Hear));
    bool blade = false;
    if (q.y < g && q.y > g - 9) {
        float h = g - q.y;
        float cx = floor(q.x - wind * h / 4);
        float tall = hash2(float2(cx, 7)) * (6 + 3 * smoothstep(-20, 60, cx - X0));
        blade = hash2(float2(cx, 2)) > 0.35 && h < tall && ground(cx) - q.y < tall + 0.5;
    }
    float3 grass = 0;
    if (q.y >= g || blade) {
        float deep = max(q.y - g, 0);
        float v = 0.62 - deep * 0.014 + 0.12 * (hash2(float2(floor(q.x / 2), floor(q.y / 3))) - 0.5) + I * 0.85;
        // El lado que mira al sol, mas claro.
        v += 0.1 * smoothstep(-20, 120, q.x);
        if (blade) v = 0.7 + I + (q.y < g - 4 ? 0.2 : 0);
        // El camino: tierra clara que baja serpenteando.
        float path = g + 7 + 9 * sin(q.x * 0.025 + 1.2) + max(q.x - X0, 0) * 0.08;
        if (!blade && abs(q.y - path) < 2.2 - 0.008 * abs(q.x - X0) && q.x > X0 - 50) v = 0.82 + I * 0.4 - (q.y > path ? 0.12 : 0);
        // Sombra larga hacia la izquierda.
        float2 sh = (q - float2(X0 - 34, g + 2.5)) / float2(40, 3.2);
        if (dot(sh, sh) < 1 && !blade) v -= 0.32;
        grass = RAMP(GRASS, 7, v, d);
        if (!blade) col = grass;
    }

    // El jinete, y el pasto que le tapa los cascos.
    {
        float2 corner = floor(float2(X0 / s + W / 2, ground(X0) / s)) - float2(40, 71);
        float4 r = sprite(0, 6, 9, rider_frame(), (P - corner) * z + z * 0.5, z, false);
        if (r.a > 0.5) {
            col = r.rgb;
            // La luz que le cae encima, en puntos.
            if (I > 0.15 && d < I * 0.35) col = lerp(col, SHINE, 0.3);
        }
    }
    if (blade) col = grass;

    // Helechos y pasto alto al frente, abajo, que se mecen.
    {
        float h = 230 - q.y;
        float sway = WIND * sin(T * 1.1 + q.x * 0.04) * 2 * saturate(h / 24);
        float x = q.x - sway;
        float fern = 6 + 14 * noise(float2(x * 0.06, 2)) + 6 * noise(float2(x * 0.35, 8)) - 9 * smoothstep(HW * 0.6, 0, abs(x - X0 * 0.6) + 10);
        if (h < fern) {
            bool tip = h > fern - 2;
            col = RAMP(DARK, 6, tip ? (q.x > S.x - 40 ? 0.62 : 0.55) : 0.1 + 0.25 * step(0.6, noise(float2(x * 0.5, q.y * 0.3))), d);
        }
    }

    // La copa, con el borde que mira al sol encendido.
    float L = q.y < 140 ? leaves(q) : 0;
    if (L > 0.5) {
        float2 to = normalize(S - q) * 2.2;
        float edge = leaves(q + to);
        // Adentro, cada mata un poco mas clara del lado del sol.
        float v = edge < 0.5 ? 0.82 : 0.05 + 0.34 * saturate((L - edge) * 5) + 0.1 * step(L, 0.58) + 0.1 * step(0.6, noise(q * 0.35));
        col = RAMP(DARK, 6, v, d);
    }

    // Los arboles enormes del frente y sus ramas. La luz solo les toca el borde que mira al sol, abajo
    // de la copa, y la corteza la corta.
    {
        float2 l = trunk_l(q.y), r = trunk_r(q.y);
        float ol = q.x - l.x, orr = -(q.x - r.x);
        bool lit1, lit2, lit3;
        float b1 = branch(q, float2(l.x + 4, 106), float2(l.x + 50, 60), 6, 3, lit1);
        float b2 = branch(q, float2(l.x + 48, 62), float2(l.x + 92, 40), 3.2, 1.2, lit2);
        float b3 = branch(q, float2(r.x - 3, 96), float2(r.x - 42, 60), 5, 1.6, lit3);
        bool in_l = abs(ol) < l.y, in_r = abs(orr) < r.y;
        bool in_b = b1 < 0 || b2 < 0 || b3 < 0;
        if (in_l || in_r || in_b) {
            float o = in_l ? ol : orr, w = in_l ? l.y : r.y;
            float groove = noise(float2(o * 0.4 + (in_l ? 0 : 50), q.y * 0.028));
            float v = 0.06 + 0.2 * step(0.58, groove) + 0.08 * step(0.72, noise(q * float2(0.3, 0.06)));
            if (in_l || in_r) {
                float reach = smoothstep(58, 100, q.y) * step(0.32, noise(float2(q.y * 0.09, in_l ? 3 : 7)));
                if (o > w - 1.3) v = lerp(v, 0.84, reach);
                else if (o > w - 3.5) v = lerp(v, 0.5, reach);
            } else if ((b1 < 0 && lit1) || (b2 < 0 && lit2) || (b3 < 0 && lit3)) v = 0.66;
            col = RAMP(DARK, 6, v, d);
        }
    }

    // Hojas que caen.
    [unroll] for (int k = -1; k <= 1; k++) {
        float lane = floor(q.x / 38) + k, own = hash2(float2(lane, 41));
        if (own > 0.55) continue;
        float y = fmod(T * (8 + 5 * own) + own * 300, 270) - 30;
        float x = lane * 38 + 19 + sin(T * 1.2 + own * 9) * 9 - y * 0.22;
        int2 o = int2(floor(q - float2(x, y)));
        bool flat = sin(T * 4 + own * 20) > 0;
        if (o.x >= 0 && o.y >= 0 && o.x < (flat ? 2 : 1) && o.y < (flat ? 1 : 2)) col = C(own < 0.25 ? 0xE0883E : 0xF2B85A);
    }

    // Polen en la luz.
    {
        float2 p = q + float2(T * 2.4, T * -1.2);
        float2 cell = floor(p / 9), f = p - cell * 9;
        float own = hash2(cell + 7.7);
        float2 at = 2 + float2(hash2(cell + 1.3), hash2(cell + 5.9)) * 5 + float2(sin(T * 0.9 + own * 40), cos(T * 0.7 + own * 23)) * 1.4;
        if (own < 0.5 && all(floor(f) == floor(at))) {
            float tw = 0.55 + 0.45 * sin(T * (2 + 3 * own) + own * 60) + 0.6 * (Audio.w * Hear);
            float lit = I * 2.6 * tw;
            if (lit > 0.35) col = lit > 0.9 ? SHINE : C(0xF6C470);
        }
    }

    // Un comando que fallo: una bandada sale de entre las hojas.
    if (Shell.w > 0 && Shell.x == 0 && Shell.z != 0 && Shell.y < 7) {
        if (birds(q, Shell.y, float2(-HW * 0.45, 46), float2(34, -10), 7, Shell.w * 0.1)) col = C(DARK[1]);
    }

    // Los bordes se deshacen en puntos, y al abrir se pinta desde el sol.
    float2 e = float2(min(P.x, W - 1 - P.x), min(P.y, V - 1 - P.y));
    float rim = saturate(min(min(P.x / 4, (W - 1 - P.x) / 22), min(P.y / 2, (V - 1 - P.y) / 12)));
    float open = saturate(T * 1.6 - length(q - S) / 150);
    if (rim < d || open < d) return float4(col, 0);
    return float4(col, 1);
}

// ---------------------------------------------------------------------------------------------------
// The panel. The clock in letters of its own: 5x7, rows from the top, the left bit first.
static const uint FONT[77] = {
    0x0E, 0x11, 0x13, 0x15, 0x19, 0x11, 0x0E,   // 0
    0x04, 0x0C, 0x04, 0x04, 0x04, 0x04, 0x0E,   // 1
    0x0E, 0x11, 0x01, 0x06, 0x08, 0x10, 0x1F,   // 2
    0x1E, 0x01, 0x01, 0x0E, 0x01, 0x01, 0x1E,   // 3
    0x02, 0x06, 0x0A, 0x12, 0x1F, 0x02, 0x02,   // 4
    0x1F, 0x10, 0x1E, 0x01, 0x01, 0x11, 0x0E,   // 5
    0x06, 0x08, 0x10, 0x1E, 0x11, 0x11, 0x0E,   // 6
    0x1F, 0x01, 0x02, 0x04, 0x08, 0x08, 0x08,   // 7
    0x0E, 0x11, 0x11, 0x0E, 0x11, 0x11, 0x0E,   // 8
    0x0E, 0x11, 0x11, 0x0F, 0x01, 0x02, 0x0C,   // 9
    0x00, 0x04, 0x04, 0x00, 0x04, 0x04, 0x00 }; // :
bool glyph(uint g, int2 p) { return all(p >= 0) && p.x < 5 && p.y < 7 && ((FONT[g * 7 + p.y] >> (4 - p.x)) & 1); }
// Gruesas: cada trazo tiene dos de ancho.
bool bold(uint g, int2 p) { return glyph(g, p) || glyph(g, p - int2(1, 0)); }

// "21:24": digits 6 wide, the colon 4. Where the glyph `p` is, in the string.
bool clock_at(int2 p, out float row) {
    uint h = uint(Clock.x), m = uint(Clock.y);
    uint show[5] = { h / 10, h % 10, 10, m / 10, m % 10 };
    static const int X[5] = { 0, 7, 13, 17, 24 };
    row = p.y;
    [unroll] for (uint i = 0; i < 5; i++) {
        // Los dos puntos estan en la columna 2 de su letra: corridos 1 quedan en el medio del hueco de 4
        // (con 2 quedaban pegados al digito de la izquierda y parecia que no estaban).
        int2 o = p - int2(X[i] - (i == 2 ? 1 : 0), 0);
        if (i == 2 && frac(Clock.z / 2) >= 0.5) continue;
        if (bold(show[i], o)) return true;
    }
    return false;
}

float4 clock_(float2 px, float4 at) {
    float z = max(1, floor(at.w / 9.5));
    float2 o = px - at.xy - float2(0, floor((at.w - 8 * z) / 2));
    int2 p = int2(floor(o / z));
    float row;
    if (clock_at(p, row)) {
        // Del pergamino al ascua, de arriba abajo; donde cambia, en damero.
        bool odd = ((p.x + p.y) & 1) != 0;
        float3 c = row < 2 ? PARCH : row == 2 ? (odd ? PARCH : GOLD) : row < 4 ? GOLD : row == 4 ? (odd ? GOLD : EMBER) : EMBER;
        return float4(c, 1);
    }
    if (clock_at(p - int2(1, 1), row)) return float4(DEEP * 1.6, 1);
    return 0;
}

// The sun's road: an arc from dawn (6) to dusk (20), the sun on it; at night the moon on its own.
float4 road(float2 px, float4 at) {
    float z = max(1, floor(H.w / ROWS_V));
    float2 p = floor((px - at.xy) / z), n = floor(at.zw / z);
    float hour = Clock.x + Clock.y / 60, day = (hour - 6) / 14;
    bool night = day < 0 || day > 1;
    float f = night ? fmod(hour - 20 + 24, 24) / 10 : day;
    float base = n.y - 3, high = n.y - 7;
    float2 c = float2(4 + f * (n.x - 8), base - sin(f * PI) * high);
    float2 o = p - c;
    float r = dot(o, o);
    if (night) {
        // Una luna en creciente, con su halo de puntos.
        if (r < 10 && dot(o - float2(-2, -1), o - float2(-2, -1)) > 7) return float4(r < 4 ? PARCH : lerp(PARCH, DUSK, 0.35), 1);
        if (r < 20 && r > 14 && ((uint(p.x) + uint(p.y)) & 1) == 0) return float4(DUSK, 1);
    } else {
        if (r < 8) return float4(r < 3 ? PARCH : GOLD, 1);
        if (r < 20 && r > 12 && (abs(o.x) < 0.5 || abs(o.y) < 0.5 || abs(abs(o.x) - abs(o.y)) < 0.5)) return float4(GOLD, 1);
    }
    // El arco, de puntos; lo que ya se anduvo, encendido.
    float u = (p.x - 4) / (n.x - 8);
    if (u >= 0 && u <= 1 && uint(p.x) % 3 == 0 && abs(p.y - round(base - sin(u * PI) * high)) < 0.5) return float4(u < f ? (night ? DUSK : EMBER) : DEEP * 2.2, 1);
    if (p.y == base + 2 && uint(p.x) % 2 == 0) return float4(DEEP * 2.2, 1);
    return 0;
}

float4 overlay(float2 px) {
    here(State[0], State[1]);
    if (H.z == 0 || px.y < Grid.y || px.y >= Grid.w) return term(px);
    T = Time;
    float col0 = Wide ? 110 : 68;
    float4 ck = float4(H.xy + float2(col0, 1) * Cell, float2(40, 5) * Cell);
    if (all(px >= ck.xy) && all(px < ck.xy + ck.zw)) return over(clock_(px, ck), term(px));
    float4 rd = float4(H.xy + float2(col0 + 16, 27) * Cell, float2(33, 3) * Cell);
    if (all(px >= rd.xy) && all(px < rd.xy + rd.zw)) return over(road(px, rd), term(px));
    if (any(px < H.xy) || any(px >= H.xy + H.zw)) return term(px);

    float4 under = px.x < H.x + Cell.x ? term(float2(H.x + 2.5 * Cell.x, px.y)) : term(px);
    float4 c = scene(px);
    return over(c, under);
}
