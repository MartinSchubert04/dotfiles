// Ronin. A swordsman in a straw hat waits in the rain before a temple gate, at night, his back to us, the
// sheathed sword held easy with a hand on the hilt; he breathes and shifts his weight. He is a real model
// moved by motion capture, rendered in Blender to sheets of frames (his shape, how it faces, where the sword
// is); the hat and its strings are drawn here. Drawn in ink like a
// woodblock print: every dot of the scene is one of six greys of the night (mixed with bayer), plus the
// red of one paper lantern.
//
// It rains in three depths, and each drop that lands rings on the wet stone. The cloak, the strings of the
// hat and the lantern go with the wind; mist drifts low. Now and then lightning far away lights the clouds
// and shows what the night hides (the straw of the hat, the tiers of the pagoda). A command that fails
// calls the lightning down on the pagoda, and the journal at the right counts the strikes. One that goes
// well makes the lantern flare. With music, the rain thickens with the volume and the lantern breathes.
//
// The hour at the right is brushed here, with the old name of the hour (the Rat, the Ox...) and a seal.
// La hoja (la arma pack.py): tamano de un cuadro, cuantos por fila, cuantos, donde caen los pies, y su alto
// en px; ALTO: cuanto mide en la escena (sin el sombrero). TOP: lo mas alto de la cabeza, en px del cuadro.
#ifndef FRAME
#define FRAME float2(100, 220)
#endif
#ifndef PER_ROW
#define PER_ROW 40
#endif
#ifndef COUNT
#define COUNT 130
#endif
#ifndef FEET
#define FEET float2(50, 212)
#endif
#ifndef TALL_PX
#define TALL_PX 200.0
#endif
#ifndef TALL
#define TALL 0.5
#endif
#ifndef TOP
#define TOP float2(50, 8)
#endif
#ifndef FPS_ANIM
#define FPS_ANIM 30.0
#endif
#ifndef DOT
#define DOT 2           // screen pixels per dot, at 96 dpi
#endif
#ifndef RAIN
#define RAIN 1          // how much rain, 0: none
#endif
#ifndef FAKE_FAIL
#define FAKE_FAIL 0     // seconds: pretend a command failed then (to see the strike in --check-design)
#endif
#ifndef INK1
#define INK1 float3(0.090, 0.102, 0.122)
#endif
#ifndef INK2
#define INK2 float3(0.137, 0.153, 0.180)
#endif
#ifndef INK3
#define INK3 float3(0.212, 0.231, 0.263)
#endif
#ifndef INK4
#define INK4 float3(0.333, 0.357, 0.392)
#endif
#ifndef MIST
#define MIST float3(0.541, 0.565, 0.588)
#endif
#ifndef BONE
#define BONE float3(0.863, 0.839, 0.784)
#endif
#ifndef RED
#define RED float3(0.784, 0.251, 0.169)
#endif
#ifndef EMBER
#define EMBER float3(0.910, 0.475, 0.227)
#endif
#ifndef WARM
#define WARM float3(0.965, 0.761, 0.478)
#endif
#ifndef ASH
#define ASH float3(0.553, 0.573, 0.596)
#endif
#ifndef SLATE
#define SLATE float3(0.361, 0.384, 0.416)
#endif

// Before Etherm 0.12 there is no sound: silence.
#ifndef ETHERM_AUDIO
static const float4 Audio = 0, Beat = float4(0, 99, 0, 0);
float spectrum_at(float t) { return 0; }
float wave_at(float t) { return 0; }
#endif
// It only listens in the tab you are in, with this on screen.
static float Hear;

static const uint2 FONT[41] = { uint2(0u, 0u), uint2(1663026734u, 4u), uint2(3809986095u, 3u), uint2(2718991918u, 3u), uint2(3810051631u, 3u), uint2(3256321087u, 7u), uint2(1108837439u, 0u), uint2(2736686638u, 7u), uint2(1663026737u, 4u), uint2(2286030990u, 3u), uint2(2458132764u, 1u), uint2(1381078321u, 4u), uint2(3255862305u, 7u), uint2(1662703473u, 4u), uint2(1671089713u, 4u), uint2(2736309806u, 3u), uint2(1108854319u, 0u), uint2(2472068654u, 5u), uint2(1381484079u, 4u), uint2(3775333438u, 3u), uint2(138547359u, 1u), uint2(2736309809u, 3u), uint2(353945137u, 1u), uint2(2874852913u, 2u), uint2(1654794801u, 4u), uint2(138553905u, 1u), uint2(3257016863u, 7u), uint2(2736309806u, 3u), uint2(2286031044u, 3u), uint2(3292807726u, 7u), uint2(2734952735u, 3u), uint2(301246856u, 2u), uint2(2735225919u, 3u), uint2(2736227404u, 3u), uint2(2216829471u, 0u), uint2(2736211502u, 3u), uint2(2433697326u, 1u), uint2(138416256u, 0u), uint2(458752u, 0u), uint2(2348810240u, 1u), uint2(3436157336u, 0u) };
static const uint SEAL[11] = { 2047u, 32u, 2047u, 1057u, 1189u, 1321u, 1057u, 1189u, 1321u, 1057u, 1793u };
static const uint TEXT[101] = { 8, 15, 21, 18, 0, 15, 6, 0, 20, 8, 5, 0, 18, 1, 20, 15, 24, 20, 9, 7, 5, 18, 8, 1, 18, 5, 4, 18, 1, 7, 15, 14, 19, 14, 1, 11, 5, 8, 15, 18, 19, 5, 7, 15, 1, 20, 13, 15, 14, 11, 5, 25, 18, 15, 15, 19, 20, 5, 18, 4, 15, 7, 2, 15, 1, 18, 20, 8, 5, 0, 22, 5, 19, 19, 5, 12, 20, 8, 5, 0, 16, 1, 20, 8, 20, 8, 5, 0, 22, 9, 7, 9, 12, 14, 15, 14, 5, 0, 25, 5, 20 };
static const uint NAME_AT[13] = { 12, 15, 17, 22, 26, 32, 37, 42, 46, 52, 59, 62, 66 };
#define S_HOUR uint2(0, 12)
#define S_VESSEL uint2(66, 10)
#define S_PATH uint2(76, 8)
#define S_VIGIL uint2(84, 9)
#define S_CALM uint2(93, 8)
#define C_ZERO 27
#define C_COLON 37
#define C_BOLT 40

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

// The scene, in units of the height of the picture: x from its middle, y up from its bottom.
#define HOR 0.36        // the horizon (the eye of the camera)
#define TX 0.10         // the gate: its middle and where it stands
#define TY 0.27
#define PX 0.15         // the pagoda, behind it
#define PY 0.385
#define RX -0.205       // the ronin
#define SPIRE 0.842      // the top of the pagoda: where the strikes fall

// State[0], [1]: where it is, the cell.
// State[2]: commands seen, strikes, when the last strike started (+1; 0 none), when the last command went well (+1)
// State[3]: when the last far lightning started (+1), when the next one comes, its seed
// State[4]: the flash now: light, seed, 2 a strike / 1 far, seconds since it started
float flash_of(float dt, float seed, bool strike) {
    if (dt < 0 || dt > 1.8) return 0;
    float f = dt < 0.07 ? 1 : dt < 0.13 ? 0.22 : dt < 0.21 ? 0.9 : dt < 0.27 ? 0.3 : 0.62 * exp(-(dt - 0.27) * 4.5);
    if (strike && dt > 0.36 && dt < 0.42) f = 0.75;       // one more, the thunder answering
    return f * (strike ? 1.2 : 0.75 + 0.3 * hash1(uint(seed) * 7 + 1));
}

[numthreads(256, 1, 1)] void update(uint mark_id : SV_GroupIndex) {
    scan_marks(mark_id, 256);
    if (mark_id != 0) return;
    float4 found;
    float2 size;
    locate(found, size);
    here(found, float4(size, found.z > 80 * size.x, 0));
    Next[0] = found;
    Next[1] = float4(size, Wide, 0);
    float4 a = Next[2], b = Next[3];
    if (Frame == 0) a.x = Shell.w;
    if (Shell.w != a.x) {
        if (Shell.z != 0) { if (found.z > 0) { a.y++; a.z = Time + 1; } }
        else a.w = Time + 1;
        a.x = Shell.w;
    }
    if (FAKE_FAIL > 0 && Time >= FAKE_FAIL && Time - Delta < FAKE_FAIL) { a.y++; a.z = Time + 1; }
    // Lejos, cada tanto.
    if (b.y == 0) b.y = 2.6;
    if (Time >= b.y) {
        b.x = Time + 1;
        b.z = floor(hash1(Frame * 7 + 3) * 1000);
        b.y = Time + 6.5 + 6 * hash1(Frame * 13 + 1);
    }
    float strike = a.z > 0 ? Time + 1 - a.z : 99, far = b.x > 0 ? Time + 1 - b.x : 99;
    if (strike < 3) b.y = max(b.y, Time + 3);
    Next[4] = strike < 2 ? float4(flash_of(strike, a.y, true), a.y + 500, 2, strike) : float4(flash_of(far, b.z, false), b.z, 1, far);
    Next[2] = a;
    Next[3] = b;
}

static float F;         // the flash now (0: none)
static float4 Bolt;     // where it falls (x, y), its seed, 2 a strike
static float BoltOn;    // how much the bolt itself is seen
static float Gust;      // the wind, 0..1
static float2 Lamp;     // the middle of the paper lantern
static float LampA;     // its swing
static float LampGlow;  // how bright it is
static float Since;     // seconds since the flash started
static float T;         // the time, wrapped each hour (what moves fast would shake after days open)

float smooth_(float t) { t = saturate(t); return t * t * (3 - 2 * t); }
float2 rot(float2 p, float a) { float s = sin(a), c = cos(a); return float2(c * p.x - s * p.y, s * p.x + c * p.y); }

// ---------------------------------------------------------------- the sky
float sky(float2 p) {
    float2 q = float2(p.x * 1.7 + Time * 0.011, p.y * 4.4 - Time * 0.003);
    float cl = fbm(q + float2(fbm(q * 0.6 + 3.1), 0) * 0.9);
    float t = 0.27 + 0.24 * smooth_((cl - 0.4) / 0.4) - 0.1 * saturate((p.y - HOR) / 0.6);
    t += 0.14 * exp(-(p.y - HOR) * 9);
    [branch] if (F > 0) {
        float l = F * (0.45 + 0.55 * exp(-abs(p.x - Bolt.x) * 3)) * (0.55 + 0.45 * smooth_((cl - 0.3) / 0.5));
        t = lerp(t, 0.4 + 0.6 * smooth_((cl - 0.25) / 0.6), saturate(l * 1.1));
    }
    return t;
}

// A jagged line: straight pieces between random points.
float zig(float y, float seed) {
    float s = 0, a = 0.055, f = 8;
    [unroll] for (int i = 0; i < 4; i++) {
        float u = y * f + seed * 0.37 + i * 31.7, i0 = floor(u);
        s += (lerp(hash2(float2(i0, seed + i * 9)), hash2(float2(i0 + 1, seed + i * 9)), u - i0) - 0.5) * a;
        a *= 0.5;
        f *= 2.4;
    }
    return s;
}
// The bolt at `p`: 1 the core, less the glow around it.
float bolt(float2 p) {
    float2 to = Bolt.xy;
    float seed = Bolt.z, top = 1.1;
    if (p.y < to.y || p.y > top || abs(p.x - to.x) > 0.35) return 0;
    float lean = (hash1(uint(seed) * 3 + 2) - 0.5) * 0.5;
    float x = to.x + zig(p.y, seed) - zig(to.y, seed) + lean * (p.y - to.y);
    float e = 0.004, slope = (zig(p.y + e, seed) - zig(p.y - e, seed)) / (2 * e) + lean;
    float d = abs(p.x - x) / sqrt(1 + slope * slope);
    float w = Bolt.w > 1 ? 1.6 : 1;
    float got = d < 0.0026 * w ? 1 : d < 0.0075 * w ? 0.55 : 0;
    // Dos ramas.
    [unroll] for (int k = 0; k < 2; k++) {
        float from = to.y + (top - to.y) * (0.3 + 0.4 * hash1(uint(seed) * 5 + k)), len = 0.08 + 0.1 * hash1(uint(seed) * 11 + k);
        if (p.y > from || p.y < from - len) continue;
        float side = k == 0 ? -1 : 1, s = (from - p.y) / len;
        float bx = to.x + zig(from, seed) - zig(to.y, seed) + lean * (from - to.y) + side * s * len * 0.9 + zig(p.y, seed + 40 + k) - zig(from, seed + 40 + k);
        float bd = abs(p.x - bx);
        got = max(got, bd < 0.0022 * (1 - s * 0.6) ? 0.85 * (1 - s * 0.5) : bd < 0.006 * (1 - s * 0.5) ? 0.4 * (1 - s) : 0);
    }
    return got;
}

// The hills and the cedars around the temple.
float land(float2 p) {
    float hill = HOR + 0.02 + 0.035 * fbm(float2(p.x * 2.6, 1.3));
    if (p.y < hill) return 0.2;
    float k = floor((p.x + 5) / 0.042), c = (k + 0.5) * 0.042 - 5 + (hash2(float2(k, 3)) - 0.5) * 0.02;
    float far = abs(c - PX);
    if (far < 0.13) return -1;
    float h = (0.05 + 0.11 * hash2(float2(k, 7))) * smooth_((far - 0.13) / 0.06);
    float y = p.y - (HOR + 0.02);
    float tiers = 0.006 * frac(y * 90 + hash2(float2(k, 9)));
    if (y < h && abs(p.x - c) < (h - y) * 0.32 + tiers) return 0.13 + 0.03 * hash2(float2(k, 5));
    return -1;
}

// ---------------------------------------------------------------- the pagoda
// 1 inside (2 on a line only the lightning shows), 0 outside.
float pagoda(float2 p) {
    float x = p.x - PX, ax = abs(x), y = p.y - PY;
    if (ax > 0.105 || y < 0 || y > SPIRE - PY + 0.002) return 0;
    if (y < 0.014) return ax < 0.08 ? (y > 0.011 ? 2 : 1) : 0;
    float y0 = 0.014;
    [unroll] for (int i = 0; i < 5; i++) {
        float sc = 1 - 0.1 * i, hgt = 0.084 * sc, rw = 0.1 * sc, bw = 0.052 * sc, ty = y - y0;
        if (ty < hgt) {
            float r = ax / rw;
            float up = r * r * r * r;
            float bottom = hgt * 0.48 + 0.022 * sc * up;
            float top = hgt * 0.48 + 0.011 * sc + 0.032 * sc * (1 - r) + 0.022 * sc * up;
            if (r < 1 && ty > bottom && ty < top) return ty < bottom + 0.0035 ? 2 : 1;
            if (ax < bw && ty < hgt * 0.5) {
                // La puerta, que solo se ve con el rayo.
                return ax < bw * 0.28 && ty > hgt * 0.06 && ty < hgt * 0.36 ? 2 : 1;
            }
            if (ax < bw * 0.7 && ty < hgt) return 1;
            return 0;
        }
        y0 += hgt;
    }
    // La aguja: anillos y una joya.
    float sy = y - y0;
    if (ax < 0.0035) return 1;
    if (sy < 0.08 && ax < 0.009 && frac(sy / 0.0105) < 0.4) return 1;
    if (abs(sy - 0.097) < 0.007 && ax < 0.007) return 1;
    return 0;
}

// ---------------------------------------------------------------- the gate
// 1 inside, 2 its edge to the sky (where the lightning catches it).
float torii(float2 p) {
    float x = p.x - TX, ax = abs(x), y = p.y;
    if (ax > 0.32 || y < TY || y > 0.86) return 0;
    // El travesano de arriba, curvado en las puntas.
    float r = ax / 0.30, lift = 0.032 * r * r * r;
    if (ax < 0.30 + (y - 0.772 - lift) * 0.5 && y > 0.772 + lift * 0.8 && y < 0.806 + lift) return y > 0.8 + lift ? 2 : 1;
    if (ax < 0.272 && y > 0.752 && y <= 0.775) return 1;
    // El de abajo, el puntal y la tabla.
    if (ax < 0.25 && y > 0.655 && y < 0.678) return y > 0.674 ? 2 : 1;
    if (ax < 0.013 && y >= 0.678 && y <= 0.752) return 1;
    if (ax < 0.024 && y > 0.688 && y < 0.742) return abs(ax - 0.019) < 0.003 || abs(y - 0.715) > 0.022 ? 2 : 1;
    // Los pilares, un poco mas anchos abajo, con su base.
    float hw = 0.0145 + 0.004 * (0.76 - y) / 0.49 + (y < TY + 0.02 ? 0.004 : 0);
    float d = abs(ax - 0.19);
    if (d < hw && y < 0.76) return d > hw - 0.003 && x < 0 == (ax < 0.19) ? 2 : 1;
    return 0;
}

// The paper lantern under the gate: x red, y its light inside, z dark (caps, cord).
float3 lantern(float2 p) {
    float2 pivot = float2(TX, 0.655);
    float2 l = rot(p - Lamp, -LampA);
    float2 c = rot(p - pivot, -LampA);
    if (abs(c.x) < 0.0018 && c.y < 0 && c.y > -0.016) return float3(0, 0, 1);
    float rx = 0.021, ry = 0.032;
    float e = (l.x / rx) * (l.x / rx) + (l.y / ry) * (l.y / ry);
    if (abs(l.y) > ry * 0.82 && abs(l.y) < ry * 1.02 && abs(l.x) < rx * 0.62) return float3(0, 0, 1);
    if (e >= 1) return 0;
    float rib = frac(l.y / 0.0062 + 0.5) < 0.28 ? 0.55 : 1;
    float core = saturate(1 - e * 1.15) * LampGlow;
    return float3(rib, core * rib, 0);
}

// The stone lanterns at the sides (only in the wide splash): x inside, at the foot `foot`, `tall` high.
float toro(float2 p, float2 foot, float tall) {
    float2 q = (p - foot) / tall;
    float ax = abs(q.x);
    if (q.y < 0 || q.y > 1 || ax > 0.4) return 0;
    if (q.y < 0.08) return ax < 0.22;
    if (q.y < 0.42) return ax < 0.07 + 0.02 * (q.y < 0.12) + 0.05 * (q.y > 0.36);
    if (q.y < 0.62) return ax < 0.16 && !(ax < 0.07 && q.y > 0.47 && q.y < 0.58) ? 1 : 0;
    if (q.y < 0.8) { float r = ax / 0.34; return ax < 0.34 && q.y < 0.62 + 0.18 * (1 - r) + 0.06 * r * r * r * r ? 1 : 0; }
    return ax < 0.05 * (1 - (q.y - 0.8) / 0.2) + 0.02;
}

// ---------------------------------------------------------------- the ronin
// 1 his body, 2 the hat, 3 the sword, 4 the strings and the cloth in the wind. `q` from his feet.
static uint Fr;         // el cuadro de la hoja
static float3 RN;       // hacia donde mira lo que encontro el ultimo `ronin` (camara: x derecha, y arriba)

// Lo que hay en la hoja en `q`: 0 nada, 1 el cuerpo, 3 la espada; y su normal.
float sheet(float2 q, out float3 n) {
    n = float3(0, 0, 1);
    float2 sp = float2(q.x, -q.y) * (TALL_PX / TALL) + FEET;
    if (any(sp < 0) || any(sp >= FRAME)) return 0;
    uint row = uint(PER_ROW);
    float2 at = float2(Fr % row, Fr / row) * FRAME + sp;
    if (image_at(0, at).a < 0.5) return 0;
    float4 v = image_at(1, at);
    float2 xy = v.xy * 2 - 1;
    n = float3(xy, sqrt(saturate(1 - dot(xy, xy))));
    return uint(v.b * 255) / 16 == 3 ? 3 : 1;
}

float ronin(float2 q) {
    RN = float3(0, 0, 1);
    if (q.x < -0.32 || q.x > 0.42 || q.y > 0.64 || q.y < 0.0) return 0;
    float t = T, w = Gust;
    // El sombrero va sobre su cabeza: todo lo de arriba se dibuja desde ahi.
    float2 head = float2(TOP.x - FEET.x, FEET.y - TOP.y) * (TALL / TALL_PX);
    float2 hq = q - (head + float2(0, 0.012) - float2(0.004, 0.528));
    // El sombrero, un cono bajo que el viento inclina un poco.
    float2 h = rot(hq - float2(0.004, 0.528), 0.06 - 0.035 * w - 0.01 * sin(t * 1.7));
    float ax = abs(h.x);
    if (ax < 0.12) {
        float r = ax / 0.12;
        float top = min(0.058 - 0.078 * r, 0.05 - 0.04 * r * r);
        float bottom = -0.02 - 0.013 * sqrt(saturate(1 - r * r));
        if (h.y < top && h.y > bottom) return 2;
    }
    // Las cintas del sombrero.
    [unroll] for (int k = 0; k < 2; k++) {
        float len = 0.12 + 0.04 * k + 0.03 * w, s = (hq.x - 0.03) / len;
        if (s > 0 && s < 1) {
            float y = 0.497 - 0.018 * s - (0.03 - 0.012 * w) * s * s + (0.01 + 0.012 * w) * s * sin(s * 6 - t * 7.3 - k * 1.7);
            if (abs(hq.y - y) < 0.0026) return 4;
        }
    }
    // La tela del cuello, que se va con el viento, rota en la punta.
    {
        float len = 0.17 + 0.07 * w, s = (hq.x - 0.04) / len;
        if (s > 0 && s < 1) {
            float y = 0.463 - (0.07 - 0.03 * w) * s * s - 0.02 * s + (0.014 + 0.016 * w) * s * sin(s * 6.5 - t * 6.1) + 0.005 * sin(t * 2.1);
            float half_ = 0.009 * (1 - s * 0.6);
            bool torn = s > 0.72 && hash2(float2(floor(s * 40), floor((hq.y - y) / 0.004))) > 1.6 - s * 1.2;
            if (abs(hq.y - y) < half_ && !torn) return 4;
        }
    }
    float3 n;
    float b = sheet(q, n);
    RN = n;
    return b;
}

// ---------------------------------------------------------------- the rain
// One layer of drops: how bright the drop at `p` is (0: none).
float rain(float2 p, float speed, float gap_, float len, float spacing, float width, float many, float salt) {
    const float2 dir = float2(0.287, -0.958), across = float2(0.958, 0.287);
    float a = dot(p, across), b = dot(p, dir);
    float k = floor(a / spacing), own = hash2(float2(k, salt));
    if (abs(a - (k + 0.15 + 0.7 * own) * spacing) > width) return 0;
    float v = (b - T * speed) / gap_ + own * 13.1, seg = floor(v);
    float gusts = 0.55 + 0.45 * noise(float2(a * 3 - T * 0.9, b * 2 + salt));
    if (hash2(float2(k * 1.7 + salt, seg)) > many * gusts * (RAIN + 0.6 * Audio.x * Hear)) return 0;
    float f = frac(v) * gap_ / len;
    return f < 1 ? 0.45 + 0.55 * f : 0;
}

// ---------------------------------------------------------------- the ground
// The wet stones: tone, and red (the lantern in the water).
float2 ground(float2 p) {
    float g = HOR - p.y, Z = 1 / max(g, 1e-3), X = p.x * Z;
    float pc = lerp(-0.75, 1.15, smooth_((Z - 3) / 8.5)), u = X - pc;
    bool path = abs(u) < 1.0 + 0.15 * smooth_((Z - 3) / 8);
    float rz = Z / 0.9, row = floor(rz), uu = u / 0.72 + hash2(float2(row, 2)) * 0.5, col = floor(uu);
    float2 f = float2(frac(uu), frac(rz));
    float joint = min(min(f.x, 1 - f.x) * 0.72, min(f.y, 1 - f.y) * 0.9);
    float t = path ? 0.13 + 0.07 * hash2(float2(col, row)) : 0.05 + 0.06 * (hash2(floor(float2(X, Z) * 18)) > 0.7);
    if (path && joint < 0.018 + 0.0035 * Z) t = 0.03;
    float far = smooth_((Z - 4) / 30);
    t = lerp(t, 0.2, far);

    // Charcos: reflejan el cielo, el portal y el farol.
    float pud = smooth_((fbm(float2(X * 0.42, Z * 0.28) + 7.3) - 0.5) / 0.07) * (path ? 1 : 0.5);
    float wet = lerp(0.3, 1, pud);
    float wob = (noise(float2(X * 2.5, Z * 5 - T * 1.7)) - 0.5) * 0.006;
    float refl = 0.3 + 0.1 * (1 - smooth_(g / 0.1));
    [branch] if (pud > 0.05) refl = sky(float2(p.x + wob, 2 * HOR - p.y + 0.02));
    else if (F > 0) refl = lerp(refl, 0.85, F * 0.8);
    if (p.y < TY && torii(float2(p.x + wob * 2, 2 * TY - p.y)) > 0) refl = 0.02;
    if (Wide && p.y < 0.2 && toro(float2(p.x + wob * 2, 0.32 - p.y), float2(-0.47, 0.16), 0.36) > 0) refl = 0.02;
    t = lerp(t, refl, wet * 0.55);

    // Las gotas que caen: anillos que se abren, y una salpicadura al tocar.
    float rings = 0;
    [unroll] for (int k = 0; k < 2; k++) {
        float2 w = float2(X, Z) / 0.42 + k * float2(0.5, 0.37);
        float2 cell = floor(w), at = 0.25 + 0.5 * float2(hash2(cell + k * 17), hash2(cell + k * 17 + 5));
        float per = 0.7 + 0.6 * hash2(cell + 9), age = frac(T / per + hash2(cell + 3));
        float d = length(w - cell - at), r = age * 0.36;
        float ring = abs(d - r) < 0.03 + 0.008 * Z ? (1 - age) : 0;
        float splash = age < 0.09 && d < 0.05 ? 1 : 0;
        rings = max(rings, max(ring * (0.5 + 0.5 * pud), splash));
    }
    rings *= 1 - smooth_((Z - 8) / 10);
    t += rings * (0.26 + 0.5 * F);
    t += F * 0.25 * wet * (1 - far);

    // El farol, estirado en el agua.
    float dx = p.x - Lamp.x - wob * 3;
    float red = p.y < TY - 0.02 ? exp(-dx * dx / 0.00012) * (0.3 + 0.7 * wet) * smooth_((TY - 0.02 - p.y) / 0.12) * (0.55 + 0.45 * noise(float2(Z * 4 - T * 3, 1))) * LampGlow : 0;
    return float2(t, red * 0.85);
}

// ---------------------------------------------------------------- the whole picture
// x tone (0 the night, 1 bone), y red, z the lantern's own light.
float3 scene(float2 p, float unit) {
    float t, red = 0, warm = 0;
    float behind_ = 0;      // 1: the dot is the sky or far away (the far rain falls over it)

    // El cielo y lo lejano, o el piso mojado.
    if (p.y >= HOR) {
        t = sky(p);
        float l = land(p);
        if (l >= 0) t = lerp(l, 0.55, F * 0.25 * (l < 0.1));
        if (BoltOn > 0 && Bolt.w < 2 && l < 0) { float b = bolt(p); if (b > 0) t = max(t, b > 0.9 ? 1 : 0.55 + 0.4 * b); }
    } else {
        float2 g = ground(p);
        t = g.x;
        red = g.y;
    }
    // La pagoda: una silueta, con sus lineas cuando relampaguea.
    float pg = pagoda(p);
    if (pg > 0) t = 0.1 - 0.06 * F + (pg > 1 ? 0.5 * F : 0) + 0.015 * (p.y > 0.55);
    if (BoltOn > 0 && Bolt.w > 1) { float b = bolt(p); if (b > 0) t = max(t, b > 0.9 ? 1 : 0.6 + 0.4 * b); }
    // Donde cayo queda ardiendo un rato.
    if (Bolt.w > 1 && Since < 3) {
        float2 e = (p - float2(PX, SPIRE - 0.004)) / float2(1, 1.6);
        float burn = exp(-dot(e, e) / 0.00004) * (1 - Since / 3) * (0.7 + 0.3 * noise(float2(T * 18, 4)));
        warm = max(warm, burn * 1.6);
        red = max(red, burn * 3);
    }

    // Niebla lejos, y la lluvia de atras.
    float m = fbm(float2(p.x * 2.6 - Time * 0.035, p.y * 7 + Time * 0.01));
    float low = exp(-(p.y - 0.4) * (p.y - 0.4) / 0.004);
    t += 0.13 * low * smooth_((m - 0.38) / 0.4) * (1 - F * 0.5);
    float r0 = rain(p, 1.25, 0.21, 0.022, 0.0085, unit * 0.5, 0.55, 1);
    t += (0.13 + 0.4 * F) * r0;

    // El portal y su farol.
    float to = torii(p);
    if (to > 0) t = to > 1 ? 0.06 + 0.55 * F : 0.05 + 0.04 * F;
    float3 lamp = lantern(p);
    if (lamp.z > 0) { t = 0.02; red = 0; }
    else if (lamp.x > 0) { red = lamp.x; warm = lamp.y; t = 0; }

    // Los faroles de piedra (en el ancho).
    float tr = Wide ? max(toro(p, float2(-0.47, 0.16), 0.36), toro(p, float2(0.5, 0.2), 0.3)) : 0;
    if (tr > 0) { t = 0.04 + 0.12 * F; red = 0; }

    // La niebla de cerca y la lluvia del medio.
    float near_ = exp(-(p.y - 0.25) * (p.y - 0.25) / 0.006);
    t += 0.1 * near_ * smooth_((m - 0.45) / 0.35);
    float r1 = rain(p + float2(0.37, 0), 2.0, 0.33, 0.045, 0.017, unit * 0.5, 0.5, 2);
    t += (0.2 + 0.45 * F) * r1;

    // El ronin: oscuro, con el borde rojo del farol y blanco del rayo.
    float2 q = p - float2(RX, 0);
    float body = ronin(q);
    float3 rn = RN;
    if (body > 0) {
        // Casi negro; el relampago muestra los pliegues (viene de adelante de el, arriba).
        t = 0.015 + F * 0.3 * saturate(dot(rn, normalize(float3(-0.25, 0.75, -0.6))) + 0.25 * rn.y);
        red = 0;
        // El farol, desde su lado, en lo que da vuelta hacia el.
        float2 tl = normalize(Lamp - p);
        float side = saturate(dot(rn.xy, tl)) * pow(saturate(1 - rn.z), 1.5);
        red = max(red, side * saturate(1 - length(Lamp - p) * 2.4) * LampGlow * 0.8);
        if (body == 2 && F > 0) {
            // La paja del sombrero.
            float2 h = q - float2(0.004, 0.586);
            float ang = atan2(h.x, -h.y);
            t = frac(ang * 9) < 0.3 ? 0.35 * F : 0.12 * F;
        }
        if (body == 3) t = ronin(q + float2(0, unit * 2.5)) != 3 ? 0.3 + 0.4 * F : 0.06 + 0.2 * F;
        // Los bordes: rojo del lado del farol, blanco arriba con el rayo.
        float2 toLamp = Lamp - p;
        float near_lamp = saturate(1 - length(toLamp) * 2.6) * LampGlow;
        if (body != 4 && near_lamp > 0.05 && ronin(q + normalize(toLamp) * unit * 2.2) == 0) red = 0.4 + 0.5 * near_lamp;
        if (F > 0.2 && ronin(q + float2(-0.25, 1) * unit * 2.2) == 0) t = 0.85 * F;
        // La lluvia que rebota en el sombrero y los hombros.
        else if (body <= 2 && ronin(q + float2(0, unit * 2.5)) == 0 && hash2(float2(floor(q.x / unit / 2), floor(T * 9))) > 0.86) t = 0.55;
    }

    // La lluvia de adelante: gotas gruesas.
    float r2 = rain(p + float2(0.71, 0), 3.2, 0.62, 0.1, 0.034, unit * 1.0, 0.42, 3);
    t += (0.3 + 0.45 * F) * r2;

    // El farol tine el aire y las gotas que pasan cerca.
    float2 dl = (p - Lamp) / float2(1, 1.25);
    float halo = exp(-dot(dl, dl) / 0.0018) * LampGlow;
    if (lamp.x == 0 && body == 0) {
        float drops = max(r0, max(r1, r2));
        if (drops > 0) red = max(red, saturate(halo * 2.2) * drops);
        red = max(red, halo * 0.45);
    }
    return float3(t, red, warm);
}

// ---------------------------------------------------------------- the journal
bool bit_(uint g, int2 p) {
    if (any(p < 0) || p.x > 4 || p.y > 6) return false;
    uint i = p.y * 5 + p.x;
    uint2 m = FONT[g];
    return ((i < 32 ? m.x >> i : m.y >> (i - 32)) & 1) != 0;
}
// A line of the small font: 1 where it is written.
bool say(uint2 s, float2 px, float2 at, float z) {
    float2 q = floor((px - at) / z);
    if (q.x < 0 || q.y < 0 || q.y > 6) return false;
    uint i = uint(q.x) / 6;
    return i < s.y && bit_(TEXT[s.x + i], int2(uint(q.x) % 6, q.y));
}
// A glyph with the brush: the dots bleed into each other and the edges are dry.
bool brushed(uint g, float2 q, float salt) {
    float2 c = q - 0.5, i = floor(c), f = c - i;
    float v = lerp(lerp(bit_(g, int2(i)), bit_(g, int2(i) + int2(1, 0)), f.x), lerp(bit_(g, int2(i) + int2(0, 1)), bit_(g, int2(i) + int2(1, 1)), f.x), f.y);
    float dry = noise(float2(q.x * 1.3 + salt, q.y * 7)) - 0.5;
    return v > 0.5 + dry * 0.38;
}

float4 journal(float2 px) {
    float2 o = H.xy + float2((Wide ? 111 : 69) - 1, 0) * Cell;
    if (px.x < o.x - Cell.x || px.x > o.x + 50 * Cell.x) return 0;
    float row = floor((px.y - H.y) / Cell.y) + 1;
    float z = max(1, round(DOT * Scale)), fz = max(1, floor(Cell.y / 8));
    float2 d = (floor(px / z) + 0.5) * z;

    // La hora, a pincel.
    if (row >= 2 && row <= 6) {
        float u = max(3, round(Cell.y * 0.64));
        float2 at = o + float2(0, Cell.y + floor((5 * Cell.y - 7 * u) / 2));
        float2 q = (d - at) / u;
        if (q.y > -0.5 && q.y < 7.5 && q.x > -0.5 && q.x < 27.5) {
            uint hh = uint(Clock.x), mm = uint(Clock.y);
            uint glyphs[5] = { 27 + hh / 10, 27 + hh % 10, C_COLON, 27 + mm / 10, 27 + mm % 10 };
            float starts[5] = { 0, 6, 11.5, 16, 22 };
            [unroll] for (uint i = 0; i < 5; i++) {
                if (brushed(glyphs[i], q - float2(starts[i], 0), i * 17.3)) return float4(i == 2 ? RED : BONE, 1);
            }
        }
        // El sello: la lluvia, tallada.
        float S = round(Cell.y * 3.3), right = o.x + 49 * Cell.x;
        float2 sq = (d - float2(right - S, H.y + Cell.y + floor((5 * Cell.y - S) / 2))) / S;
        float m = 0.015 + 0.035 * noise(sq * 9 + 4.1);
        if (all(sq > m) && all(sq < 1 - m)) {
            float2 g = (sq - 0.12) / 0.76 * 11;
            int2 gi = int2(floor(g));
            bool carved = all(g >= 0) && all(g < 11) && ((SEAL[gi.y] >> gi.x) & 1);
            bool worn = noise(sq * 23 + 1.7) > 0.74;
            if (!carved && !worn) return float4(RED, 1);
        }
        return 0;
    }
    // El nombre de la hora.
    float2 mid = float2(0, floor((Cell.y - 7 * fz) / 2));
    if (row == 8) {
        uint h = ((uint(Clock.x) + 1) / 2) % 12;
        if (say(S_HOUR, px, o + mid + float2(0, 7 * Cell.y), fz)) return float4(ASH, 1);
        if (say(uint2(NAME_AT[h], NAME_AT[h + 1] - NAME_AT[h]), px, o + mid + float2(12 * 6 * fz, 7 * Cell.y), fz)) return float4(RED, 1);
        return 0;
    }
    // Los titulos.
    float2 head = o + mid + float2(2 * Cell.x, (row - 1) * Cell.y);
    if (row == 19 && say(S_VESSEL, px, head, fz)) return float4(BONE, 1);
    if (row == 26 && say(S_PATH, px, head, fz)) return float4(BONE, 1);
    if (row == 32 && say(S_VIGIL, px, head, fz)) return float4(BONE, 1);
    // Los rayos que cayeron.
    if (row == 34) {
        float2 at = o + mid + float2(11 * Cell.x, 33 * Cell.y);
        uint n = uint(State[2].y);
        if (n == 0) return say(S_CALM, px, at, fz) ? float4(SLATE, 1) : 0;
        float2 q = floor((px - at) / fz);
        uint i = uint(q.x) / 8;
        if (q.x >= 0 && i < min(n, 16) && bit_(C_BOLT, int2(uint(q.x) % 8, q.y))) {
            // El ultimo arde un rato.
            float fresh = State[2].z > 0 ? Time + 1 - State[2].z : 99;
            return float4(i == min(n, 16) - 1 && fresh < 3 ? lerp(WARM, RED, saturate(fresh / 3)) : RED, 1);
        }
    }
    return 0;
}

float4 overlay(float2 px) {
    { uint n = uint(COUNT), f = uint(Time * FPS_ANIM) % (2 * n - 2); Fr = f < n ? f : 2 * n - 2 - f; }
    here(State[0], State[1]);
    if (H.z == 0 || px.y < Grid.y || px.y >= Grid.w) return term(px);
    if (px.y >= H.y && px.y < H.y + H.w && px.x >= H.x + H.z) {
        float4 j = journal(px);
        return j.a > 0 ? over(j, term(px)) : term(px);
    }
    if (any(px < H.xy) || any(px >= H.xy + H.zw)) return term(px);

    float4 f = State[4];
    T = fmod(Time, 3600);
    F = f.x;
    Since = f.w;
    Bolt.zw = f.yz;
    float wide_ = H.z / H.w / 2;
    if (f.z > 1) Bolt.xy = float2(PX, SPIRE);
    else Bolt.xy = float2((hash1(uint(f.y) * 17 + 5) - 0.5) * 2 * (wide_ - 0.1), HOR + 0.03);
    BoltOn = f.w < 0.3 && F > 0.5 ? 1 : 0;
    Gust = saturate(0.5 + 0.35 * sin(T * 0.41) * sin(T * 0.23 + 1.3) + 0.25 * (noise(float2(T * 0.6, 7)) - 0.5) * 2);
    LampA = 0.09 * sin(T * 1.55) + 0.035 * sin(T * 2.9 + 1) + 0.06 * Gust - 0.03;
    Lamp = float2(TX, 0.655) + rot(float2(0, -0.016 - 0.03), LampA);
    float well = State[2].w > 0 ? Time + 1 - State[2].w : 99;
    float hit = f.z > 1 ? f.w : 99;
    LampGlow = (0.85 + 0.1 * sin(T * 7.3) * sin(T * 3.1) + 0.35 * (Beat.x * Hear)) * (1 + 0.8 * exp(-well * 2)) * (hit < 0.9 ? (noise(float2(T * 30, 2)) > 0.5 ? 0.25 : 1) : 1);

    float4 under = px.x < H.x + Cell.x ? term(float2(H.x + 2.5 * Cell.x, px.y)) : term(px);
    float z = max(1, round(DOT * Scale));
    float2 dot_ = floor((px - H.xy) / z), c = (dot_ + 0.5) * z;
    float2 p = float2((c.x - H.z / 2) / H.w, 1 - c.y / H.w);
    float3 s = scene(p, z / H.w);

    // Los bordes se pierden en la noche, y aparece de a poco.
    float2 edge = min(c, H.zw - c) / Scale;
    float rim = smooth_(edge.x / 70) * smooth_(edge.y / 30) * smooth_(Time / 1.5);
    float tone = s.x * rim, red = s.y * rim, warm = s.z * rim;

    float need = bayer(dot_), need2 = bayer(dot_.yx + 3);
    float4 col = 0;
    uint lv = uint(min(saturate(tone) * 6 + need * 0.999, 6));
    const float3 inks[7] = { float3(0, 0, 0), INK1, INK2, INK3, INK4, MIST, BONE };
    if (lv > 0) col = float4(inks[lv], 1);
    uint lr = uint(min(saturate(red) * 2 + need2 * 0.999, 2));
    if (lr > 0) col = float4(lr == 2 ? RED : lerp(INK1, RED, 0.5), 1);
    uint lw = uint(min(saturate(warm) * 2 + need * 0.999, 2));
    if (lw > 0) col = float4(lw == 2 ? WARM : EMBER, 1);
    return over(col, under);
}
