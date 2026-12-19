// Sailboat. A two-masted schooner in profile, running east on a moonlit sea. The ship is a real model
// ("Merchant Schooner" by gogiart, Sketchfab, CC BY 4.0) rendered in Blender to three images: the ship lit by
// the moon, her normals, and where each pixel sits on its sail. The shader lights them again: the sails
// breathe with the wind and their leeches flutter, the flag at the main truck streams and snaps.
//
// The sea is a camera over a real plane: eight swells and chop with their true speeds, sky and moon in the
// Fresnel reflection, light through the crests, foam where they break, the moon's road glittering, haze at
// the horizon. Over it runs a wave simulation (a grid in `update`): the mouse drags a wake through the water
// and a click or a pause drops rings; each key drops a ring under the cursor; a failed command brings a
// squall and a big splash; the ship herself pushes a bow wave and leaves her wake, and all of it drifts
// astern while she sails. She rides the real height of the water under her bow and stern.
//
// The panel at the right is her log: the chronometer, the watch and its bells (struck every half hour,
// as at sea), and the course and speed, in the ship's own lettering.
#ifndef DOT
#define DOT 2           // screen pixels per dot of the log's lettering, at 96 dpi
#endif
#ifndef LOOP
#define LOOP 24.0       // seconds of the slow cycles (the heading, the lights)
#endif
#ifndef SEA_
#define SEA_ 1.0        // how rough the sea is
#endif
#ifndef BRASS
#define BRASS float3(0.84, 0.66, 0.36)
#endif
#ifndef PARCHMENT
#define PARCHMENT float3(0.92, 0.87, 0.77)
#endif
#ifndef SEA
#define SEA float3(0.44, 0.66, 0.71)
#endif
#ifndef ROPE
#define ROPE float3(0.52, 0.46, 0.38)
#endif
#ifndef FOAM
#define FOAM float3(0.81, 0.89, 0.91)
#endif
#ifndef SIGNAL
#define SIGNAL float3(0.83, 0.34, 0.25)
#endif
#ifndef STARBOARD
#define STARBOARD float3(0.39, 0.76, 0.48)
#endif
#ifndef NIGHT
#define NIGHT float3(0.5, 0.58, 0.76)
#endif
#ifndef MOON
#define MOON float3(0.95, 0.92, 0.82)
#endif
#ifndef RIPPLE
#define RIPPLE 1.0      // how strongly the water answers the mouse and the keys
#endif

// 5x7: fila r, columna c -> bit r * 5 + c (los de 32 en adelante, en .y).
// Codigos: 0 espacio, 1..26 A..Z, 27..36 0..9, 37 :, 38 ., 39 grado, 40 -, 41 /
static const uint2 FONT[42] = { uint2(0, 0), uint2(1663026734, 4), uint2(3809986095, 3), uint2(2718991918, 3), uint2(3810051631, 3), uint2(3256321087, 7), uint2(1108837439, 0), uint2(2736686638, 7), uint2(1663026737, 4), uint2(2286030990, 3), uint2(2458132764, 1), uint2(1381078321, 4), uint2(3255862305, 7), uint2(1662703473, 4), uint2(1671089713, 4), uint2(2736309806, 3), uint2(1108854319, 0), uint2(2472068654, 5), uint2(1381484079, 4), uint2(3775333438, 3), uint2(138547359, 1), uint2(2736309809, 3), uint2(353945137, 1), uint2(2874852913, 2), uint2(1654794801, 4), uint2(138553905, 1), uint2(3257016863, 7), uint2(2738546222, 3), uint2(2286031044, 3), uint2(3292807726, 7), uint2(2734952735, 3), uint2(301246856, 2), uint2(2735225919, 3), uint2(2736227404, 3), uint2(2216829471, 0), uint2(2736211502, 3), uint2(2433697326, 1), uint2(207624384, 0), uint2(2348810240, 1), uint2(206118, 0), uint2(1015808, 0), uint2(1143087376, 0) };
// 0 MIDDLE WATCH, 1 MORNING WATCH, 2 FORENOON WATCH, 3 AFTERNOON WATCH, 4 FIRST DOG WATCH, 5 LAST DOG WATCH, 6 FIRST WATCH, 7 THE VESSEL, 8 HER PAPERS, 9 THE DECK LOG, 10 COURSE, 11 KNOTS, 12 BELLS, 13 BELL
static const uint SAID[146] = { 13, 9, 4, 4, 12, 5, 0, 23, 1, 20, 3, 8, 13, 15, 18, 14, 9, 14, 7, 0, 23, 1, 20, 3, 8, 6, 15, 18, 5, 14, 15, 15, 14, 0, 23, 1, 20, 3, 8, 1, 6, 20, 5, 18, 14, 15, 15, 14, 0, 23, 1, 20, 3, 8, 6, 9, 18, 19, 20, 0, 4, 15, 7, 0, 23, 1, 20, 3, 8, 12, 1, 19, 20, 0, 4, 15, 7, 0, 23, 1, 20, 3, 8, 6, 9, 18, 19, 20, 0, 23, 1, 20, 3, 8, 20, 8, 5, 0, 22, 5, 19, 19, 5, 12, 8, 5, 18, 0, 16, 1, 16, 5, 18, 19, 20, 8, 5, 0, 4, 5, 3, 11, 0, 12, 15, 7, 3, 15, 21, 18, 19, 5, 11, 14, 15, 20, 19, 2, 5, 12, 12, 19, 2, 5, 12, 12 };
static const uint2 SAYS[14] = { uint2(0, 12), uint2(12, 13), uint2(25, 14), uint2(39, 15), uint2(54, 15), uint2(69, 14), uint2(83, 11), uint2(94, 10), uint2(104, 10), uint2(114, 12), uint2(126, 6), uint2(132, 5), uint2(137, 5), uint2(142, 4) };
static const uint2 BELL[2] = { uint2(608733704, 1018), uint2(3889139208, 9211) };   // 7x7: sin tocar, tocada
// COURSE 000` EE  00.0 KNOTS
static const uint LIVE[26] = { 3, 15, 21, 18, 19, 5, 0, 27, 27, 27, 39, 0, 5, 5, 0, 0, 27, 27, 38, 27, 0, 11, 14, 15, 20, 19 };

// Before Etherm 0.12 there is no sound: silence.
#ifndef ETHERM_AUDIO
static const float4 Audio = 0, Beat = float4(0, 99, 0, 0);
float spectrum_at(float t) { return 0; }
float wave_at(float t) { return 0; }
#endif
// It only listens in the tab you are in, with this on screen.
static float Hear;

// State[0]: where the art is. [1]: the cell, wide. [2]: wind from typing, KeyTime before, commands seen,
// squall. [3]: bell, where the lightning falls, knots, how far she has sailed (world units). [4]: the ship:
// x, waterline y, pitch, width. [5]: the mouse a frame ago: x, y, pressed, seconds still. [6]: gust, heave
// speed, pitch speed, the splash of the last failed command. [16..31]: how far each row of water drifted.
// [32..]: the water, two grids of 128 x 56 (A: height, speed, foam; B: slopes, height, foam).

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

// --- Time ---
static float T;         // seconds, back to 0 every LOOP (the slow cycles)
static float Sailed;    // world units she has run (the water drifts astern by this much)
static float Rough;     // the sea, rougher in a squall
float ph(float n) { return 2 * PI * n * T / LOOP; }
void clocks(float sailed, float squall) {
    T = fmod(Time, LOOP);
    Sailed = sailed;
    Rough = SEA_ * (1 + 0.6 * squall) * (1 + 0.2 * (Audio.y * Hear));
}

// --- The camera over the sea ---
// Everything in heights of the art from its middle, y down. The camera is 1 above the water, looking level:
// a point of the sea at `dy` below the horizon is 1 / dy away, and 1 across there is dy across on screen.
#define HOR (-0.04)     // the horizon
#define WL 0.15         // the ship's waterline at rest
#define ZB (1.0 / (WL - HOR))
float art_w() { return H.z / H.w; }
float2 to_q(float2 px) { return (px - H.xy - H.zw * 0.5) / H.w; }

// --- The swell: ten trains of waves with their true speeds (deep water: w^2 = g k) ---
// x, z of where it goes; its length; its height.
static const float4 WAVES[10] = {
    float4(0.94, -0.34, 3.4, 0.042), float4(0.62, 0.78, 2.1, 0.024), float4(0.99, 0.12, 1.27, 0.014),
    float4(0.34, -0.94, 0.79, 0.0085), float4(0.81, 0.59, 0.47, 0.0050), float4(-0.17, 0.98, 0.29, 0.0030),
    float4(0.70, -0.71, 0.17, 0.0018), float4(0.97, 0.26, 0.105, 0.0011), float4(0.42, 0.91, 0.063, 0.00068),
    float4(0.88, -0.47, 0.037, 0.00042) };
#define GRAV 0.82
// Height, slopes along x and z, and how much the crests are pinched (for foam), at world (x, z).
// `fp` is how big a pixel is there: waves smaller than a few pixels fade instead of shimmering.
float4 swell(float2 P, float fp) {
    float4 o = float4(0, 0, 0, 0);
    [unroll] for (uint i = 0; i < 10; i++) {
        float4 w = WAVES[i];
        float k = 2 * PI / w.z, fade = saturate(w.z / (fp * 5) - 1);
        if (fade <= 0) continue;
        float th = k * dot(w.xy, P) - sqrt(GRAV * k) * Time + i * 1.7;
        float s, c;
        sincos(th, s, c);
        float a = w.w * Rough * fade;
        o.x += a * s;
        o.yz += a * k * c * w.xy;
        o.w += a * k * s * 0.55;
    }
    return o;
}
float sea_height(float x_screen, float z) {
    float2 P = float2(x_screen * z + Sailed, z);
    return swell(P, 0.02).x;
}

// --- The ripples: a wave grid on the water in front of the camera ---
// Its cells are square on screen; each row is a strip of water at one distance, so the waves cross a row
// as fast as they would there (slower far away, and more slowly in depth than across), and each row
// drifts astern at the speed she makes, seen from there. A cell keeps the water it holds: the row's
// columns wrap around, and what comes in at the bow side is calm water.
#define GW 128
#define GH 56
#define G_OFF 16
#define G_A 32
#define G_B (G_A + GW * GH)
#define NSUB 3
#define C_W 0.42        // how fast ripples run, world units per second
float row_dy(float j) { return (j + 0.5) / GH * (0.5 - HOR); }
float2 q_to_g(float2 q) { return float2((q.x / art_w() + 0.5) * GW, (q.y - HOR) / (0.5 - HOR) * GH); }
float row_off(int j) { return State[G_OFF + (j >> 2)][j & 3]; }
uint wrapc(int s) { return uint((s % GW + GW) % GW); }
// B of row j at logical column x (cell units, centers at .5).
float4 row_sample(int j, float x) {
    if (j < 0 || j >= GH) return 0;
    float s = x - 0.5 + row_off(j), s0 = floor(s), f = s - s0;
    uint base = G_B + j * GW;
    return lerp(State[base + wrapc(int(s0))], State[base + wrapc(int(s0) + 1)], f);
}
// Slopes across and in depth (per cell), height, foam.
float4 ripple(float2 g) {
    if (g.y < 0.5 || g.y > GH - 0.5 || g.x < 0 || g.x > GW) return 0;
    float y = g.y - 0.5, j0 = floor(y), f = y - j0;
    return lerp(row_sample(int(j0), g.x), row_sample(int(j0) + 1, g.x), f);
}

// --- What was dropped in rings out like a stone in a pond (Cauchy-Poisson): the long waves run ahead,
// shorter and shorter ones follow, the finest at the middle. At distance r and time t the waves there are
// k = G t^2 / 4r^2 long, with the phase G t^2 / 4r; how big each is comes from the size of what fell.
#define GR 16.0
// Slopes along x and z at world P (x with the way she made). `fx`, `fz`: a pixel in world units each way.
float2 rings(float2 P, float fx, float fz) {
    float2 sl = 0;
    [loop] for (uint i = 8; i < 16; i++) {
        float4 d = State[i];
        if (d.w == 0) continue;
        float t = d.z + 0.08;
        float a = (0.008 + 0.003 * d.w) * max(1, d.y * 0.45);
        float lead = 0.5 * sqrt(GR * a) * t * 1.6 + a * 3;
        float2 v = P - d.xy;
        float r2 = dot(v, v);
        if (r2 > lead * lead) continue;
        float r = sqrt(r2) + 1e-4;
        float ph_ = GR * t * t / (4 * r), k = ph_ / r, ka = k * a;
        // The finest waves fade before they are smaller than a few pixels.
        float2 dir = v / r;
        float px_ = length(dir * float2(fx, fz));
        float fade = saturate(2 * PI / (k * px_ * 3.5) - 1);
        float A = ka * ka * exp(2 - 2 * ka) * fade * exp(-t * 1.0) / (1 + r / 0.3) * (0.5 + 0.12 * min(d.w, 5)) * 1.6 * smoothstep(lead, lead * 0.75, r);
        sl -= A * cos(ph_) * dir;
    }
    return sl * RIPPLE;
}

// --- The sky ---
static float3 MoonC;    // x, y, radius (heights of the art)
static float MoonLit;   // how bright the moon is (its phase)
static float MoonClear; // 1 with no cloud in front of it
static float Flash;     // lightning, 0..1
static float Gust;
static float4 Ship;     // x, waterline y, pitch, width
static float Wind;
static const float3 ZENITH = float3(0.0030, 0.0050, 0.0140);
static const float3 LOWSKY = float3(0.016, 0.024, 0.045);
static const float3 MOONLIGHT = float3(0.62, 0.68, 0.80);

float3 moon_dir() { return normalize(float3(MoonC.x, -(MoonC.y - HOR), 1)); }

// Cloud cover (0..1) at q: two long banks drifting at their own speed.
float cloud(float2 q, bool cheap) {
    float hi = exp(-pow((q.y + 0.33 + 0.03 * sin(q.x * 5)) / 0.075, 2)), lo = exp(-pow((q.y + 0.10 - 0.02 * sin(q.x * 7 + 1)) / 0.045, 2));
    float got = 0;
    if (hi > 0.02) {
        float2 p = float2(q.x * 3.0 + Time * 0.006 + 3, q.y * 9);
        float n = cheap ? noise(p) : fbm(p);
        got = max(got, smoothstep(0.42, 0.78, n) * hi);
    }
    if (lo > 0.02) {
        float2 p = float2(q.x * 4.5 + Time * 0.011, q.y * 13 + 40);
        float n = cheap ? noise(p) : fbm(p);
        got = max(got, smoothstep(0.45, 0.8, n) * lo);
    }
    return got;
}

float3 sky(float2 q, float e, bool cheap) {
    float up = saturate((HOR - q.y) / 0.5);
    float3 col = lerp(LOWSKY, ZENITH, pow(up, 0.45));
    float2 m = (q - MoonC.xy) / MoonC.z;
    float r = length(m);
    // The halo of the moon, and a wide glow.
    col += MOONLIGHT * MoonLit * (0.10 * exp(-(r - 1) * 0.9) * (r > 1) + 0.035 * exp(-r * MoonC.z / 0.35));
    if (!cheap) {
        // Stars, fewer near the horizon and near the moon.
        float2 g = floor(q * 90), f = frac(q * 90) - 0.5 + 0.35 * (float2(hash2(g), hash2(g + 13)) - 0.5);
        float own = hash2(g + 29);
        if (own < 0.16) {
            float b = exp(-dot(f, f) / pow(e * 90 * (0.5 + 0.6 * hash2(g + 41)), 2)) * (0.6 + 0.4 * sin(Time * (1 + own * 9) + own * 40));
            col += b * 0.25 * saturate((HOR - 0.03 - q.y) / 0.2) * saturate(r * MoonC.z / 0.15 - 0.6) * lerp(float3(0.7, 0.8, 1), float3(1, 0.9, 0.75), hash2(g + 7));
        }
    }
    // The moon in its phase: lit side, its seas, earthshine.
    if (r < 1 + 2 * e / MoonC.z) {
        float rr = min(r, 0.999);
        float3 n = float3(m / max(r, 1e-4) * rr, sqrt(1 - rr * rr));
        float lit = Clock.w;
        float al = acos(1 - 2 * lit);
        float3 L = float3(sin(al), 0, -cos(al));
        float day = smoothstep(-0.06, 0.06, dot(n, L));
        float mare = noise(m * 2.6 + 4) * 0.7 + noise(m * 6 + 9) * 0.3;
        float3 face = float3(1.9, 1.85, 1.7) * (1 - 0.35 * smoothstep(0.45, 0.7, mare)) * (0.75 + 0.25 * n.z);
        float3 disc = lerp(LOWSKY * 1.6, face, day);
        col = lerp(col, disc, saturate((1 - r) * MoonC.z / (1.2 * e) + 0.5));
    }
    // Clouds over it all: dark bellies, edges silvered on the moon's side.
    float c = cloud(q, cheap);
    if (c > 0.001) {
        float near = exp(-length(q - MoonC.xy) / 0.22) * MoonLit;
        float3 body = lerp(float3(0.006, 0.008, 0.016), float3(0.03, 0.035, 0.05), up);
        float rim = cheap ? 0.5 : saturate(1 - cloud(q + normalize(MoonC.xy - q) * 0.02, true) * 1.4);
        float3 cc = body + MOONLIGHT * near * (0.15 + 0.9 * rim * (1 - c)) + Flash * float3(0.5, 0.55, 0.7) * c;
        col = lerp(col, cc, saturate(c * 1.3));
    }
    return col + Flash * float3(0.05, 0.06, 0.09);
}

// --- The ship's three images ---
#define SPR float2(764, 664)
#define SPR_WL float2(254.8, 618.7)     // middle of her waterline
#define SPR_HULL float2(27, 495)        // her hull at the waterline, stern to stem
#define SPR_FLAG float4(167.8, 4.6, 167.8, 16.4)   // the main truck: top and foot of the flag's hoist
#define SPR_LAMP float2(17.9, 526.8)    // the stern lantern
#define SPR_GREEN float2(372, 548)      // the starboard light
float k_spr() { return Ship.w / SPR.x; }
float2 to_spr(float2 q) {
    float2 d = q - Ship.xy;
    float c = cos(Ship.z), s = sin(Ship.z);
    return SPR_WL + float2(c * d.x - s * d.y, s * d.x + c * d.y) / k_spr();
}
float2 from_spr(float2 p) {
    float2 d = (p - SPR_WL) * k_spr();
    float c = cos(Ship.z), s = sin(Ship.z);
    return Ship.xy + float2(c * d.x + s * d.y, -s * d.x + c * d.y);
}
// Bilinear, premultiplied (divide by .a to get the straight value back).
float4 pm(float4 c) { return float4(c.rgb * c.a, c.a); }
float4 bil(uint i, float2 p) {
    p -= 0.5;
    float2 f = frac(p), b = floor(p);
    return lerp(lerp(pm(image_at(i, b)), pm(image_at(i, b + float2(1, 0))), f.x), lerp(pm(image_at(i, b + float2(0, 1))), pm(image_at(i, b + 1)), f.x), f.y);
}
float3 lin(float3 c) { return c * c * (0.3 + 0.7 * c); }    // sRGB a lineal, aproximado

// How the sails move: a slow breath of the whole belly, ripples running aft, and the leech flapping.
// Returns: how much the sampling moves aft (sprite px), the change of light.
float2 sail_motion(float u, float v, float gust) {
    // The wind in gusts: two slow swells of it, and what the keys and a squall add.
    float puff = 0.5 + 0.3 * sin(Time * 0.63) + 0.2 * sin(Time * 1.71 + 1) * sin(Time * 0.37);
    float breath = puff + 0.8 * gust + 0.35 * Wind;
    // Rolling on the swell moves the belly up and down the sail.
    float heel = Ship.z * 8;
    float belly = sin(PI * u) * sin(PI * saturate(v * 0.9 + 0.05 + heel * 0.1));
    float leech = smoothstep(0.68, 1.0, u) * (0.3 + 0.7 * v);
    float sp = 1 + 1.2 * gust + 0.3 * Wind;
    float flap = sin(v * 16 - Time * 9.5 * sp + u * 3) * 0.6 + sin(v * 29 - Time * 15.1 * sp) * 0.4;
    // Ripples of the cloth that run aft from the luff.
    float run = sin(u * 8 - Time * 2.4 * sp + v * 3.5) * (0.3 + 0.7 * u);
    float dx = leech * flap * (2.2 + 5 * gust + 1.5 * Wind) + belly * (breath - 0.5) * 5;
    float light = (breath - 0.5) * 0.55 * cos(PI * u) * (0.4 + 0.6 * belly) + heel * 0.25 * (v - 0.5) + run * 0.07 + leech * flap * (0.18 + 0.2 * gust);
    return float2(dx, light);
}

// The ship at q: color (linear, premultiplied by coverage), its normal and what it is.
float4 bil_plain(uint i, float2 p) {
    p -= 0.5;
    float2 f = frac(p), b = floor(p);
    return lerp(lerp(image_at(i, b), image_at(i, b + float2(1, 0)), f.x), lerp(image_at(i, b + float2(0, 1)), image_at(i, b + 1), f.x), f.y);
}
// `full`: with the sails moving, normals and lights; without, only her colors (for the reflection).
float4 ship_at(float2 q, out float3 nrm, out float id, bool full) {
    nrm = float3(0, 0, 1);
    id = 0;
    float2 p = to_spr(q);
    if (any(p < -1) || any(p > SPR + 1)) return 0;
    // One read says if anything of her is near (the empty sky between the masts is most of the picture).
    if (image_at(2, p).a == 0) return 0;
    float lightd = 0;
    if (full) {
        float4 s = bil_plain(2, p);
        if (s.b > 0.3) {
            float2 m = sail_motion(s.r / s.b, s.g / s.b, Gust);
            p.x += m.x * s.b;
            lightd = m.y * s.b;
        }
    }
    float4 c = bil(0, p);
    if (c.a < 0.004) return 0;
    if (!full) return float4(lin(c.rgb / c.a) * float3(0.55, 0.62, 0.78) * (0.45 + 0.55 * MoonLit) * c.a, c.a);
    float4 n = bil(1, p);
    id = round(n.b * 15 / max(n.a, 0.01));
    nrm = float3(n.rg / max(n.a, 0.01) * 2 - 1, 0);
    nrm.z = sqrt(saturate(1 - dot(nrm.xy, nrm.xy)));
    float3 col = lin(c.rgb / c.a);
    // Her colors under the moon: cooler, and the canvas a touch darker than the render made it.
    bool sail = id == 1;
    col *= sail ? float3(0.50, 0.56, 0.68) : float3(0.62, 0.68, 0.85);
    col *= 0.45 + 0.55 * MoonLit;
    if (sail) col *= max(0.2, 1 + lightd * 2.2);
    // Lightning: everything facing us is lit white for an instant.
    // Lightning is behind her: the canvas glows through, the hull stays a silhouette with a lit edge.
    col += Flash * (sail ? float3(0.10, 0.11, 0.14) : float3(0.015, 0.017, 0.022) * (1 - nrm.z) * 4);
    // The stern lantern warms what is near it.
    float2 dl = (p - SPR_LAMP) / 60;
    col += float3(1.0, 0.55, 0.22) * 0.25 * exp(-dot(dl, dl) * 3) * (0.85 + 0.15 * sin(Time * 7.1) * sin(Time * 3.3));
    return float4(col * c.a, c.a);
}

// The water's height under her side at screen x (heights of the art, y down).
float waterline_at(float x) {
    float h = sea_height(x, ZB);
    float2 g = q_to_g(float2(x, WL));
    float4 r = ripple(g);
    return WL - (h + r.z * 0.004 * RIPPLE) / ZB;
}

// --- Her bow wave: the V a ship drags (Kelvin's wedge, about 20 degrees each side of her track), still
// around her while she sails: short crests in echelon along each arm, broken water near the stem ---
static float BowX, Spd;
// Slopes along x and z, and foam, at the water seen at q (z away). `fx`, `fz`: a pixel in world units.
float3 kelvin(float2 q, float z, float fx, float fz) {
    float s = BowX * ZB - q.x * z;      // how far astern of her stem, world units
    if (s < -0.15 || Spd <= 0) return 0;
    float lat = z - ZB, al = abs(lat), sp = max(s, 0);
    // Near the stem the bow wave spreads wider, then settles toward Kelvin's angle (a little wider than
    // his 19.5 degrees: from this low eye the true wedge would hide under her side).
    float u = al - (0.42 + 0.3 * exp(-sp / 1.2)) * sp;   // 0 on the arm, below 0 inside the wedge
    float w = 0.03 + 0.06 * sp;
    float env = exp(-pow(max(u, -u * 0.4) / w, 2));
    float k = 2 * PI / (0.12 + 0.04 * sp);
    float ph_ = k * (al - 0.72 * sp) + Time * 2.4;
    float px_ = length(float2(0.58, 0.81) * float2(fx, fz));
    float fade = saturate(2 * PI / (k * px_ * 3.5) - 1);
    float on = smoothstep(-0.15, 0.2, s);
    float A = 0.25 * Spd * env * exp(-sp / 3.5) * fade * on;
    float foam = Spd * exp(-pow(max(u, -u * 0.5) / (0.04 + 0.1 * sp), 2)) * exp(-sp / 2.2) * on;
    return float3(A * cos(ph_) * float2(0.72, sign(lat)), foam);
}

// --- The sea ---
float3 sea(float2 q, float e, out float depth) {
    float dy = max(q.y - HOR, 1e-4), z = 1 / dy;
    depth = z;
    float2 P = float2(q.x * z + Sailed, z);
    float fp = z * z * e;
    float4 w = swell(P, fp);
    // The ripples, in the same slopes as the swell.
    float2 g = q_to_g(q);
    float4 rp = ripple(g);
    // Slopes per cell, in the same units whatever the width of the art (a narrow one has smaller cells).
    float dxq = 1.2 / GW, dyq = (0.5 - HOR) / GH;
    float rk = 0.85 * RIPPLE;
    float3 kv = kelvin(q, z, z * e, fp);
    float2 xs = float2(rp.x * dy / dxq, -rp.y * dy * dy / dyq) * rk + rings(P, z * e, fp) + kv.xy;
    float2 slope = w.yz + xs;
    float3 n = normalize(float3(-slope.x, 1 - w.w * 0.6, -slope.y));
    float3 d = normalize(float3(q.x, -dy, 1));
    float3 r = reflect(d, n);
    r.y = max(r.y, 0.004);
    float3 refl = sky(float2(r.x / r.z, HOR - r.y / r.z), e, true);
    float fres = 0.02 + 0.98 * pow(1 - saturate(dot(n, -d)), 5);
    float3 L = moon_dir();
    // Light through the crests, toward us when the moon is ahead.
    float back = pow(saturate(dot(d, L) * 0.5 + 0.5), 5);
    float crest = saturate(w.x / (0.03 * Rough) + 0.5);
    float3 body = float3(0.0012, 0.0040, 0.0075) + float3(0.008, 0.032, 0.036) * MoonLit * (0.1 + crest * crest) * (0.25 + back);
    float3 col = lerp(body, refl, fres);
    // The moon on the water: a sharp core, its road, and glints that come and go.
    float rl = saturate(dot(r, L));
    // Near the camera the facets are big: a broad hot spot there would be a white blotch, so the sharp
    // part gets sharper with nearness and the road is made of small glints instead.
    float nearer = saturate(1.6 - z * 0.3);
    float spec = pow(rl, 2400 + 6000 * nearer) * 9 + pow(rl, 500) * 0.22 + pow(rl, 40) * 0.035;
    float road = pow(rl, 45) * saturate(1 - fp * 30);
    [branch] if (road > 0.01) {
        float2 gp = P * float2(16, 40);
        float glint = smoothstep(0.9, 0.99, noise(gp + float2(Time * 1.3, Time * -0.7)) * noise(gp * 1.7 - Time * 0.9) * 1.6);
        spec += glint * road * 2.0;
    }
    col += MOONLIGHT * MoonLit * spec * MoonClear * (1 + Audio.w * Hear * 0.5);
    // What the mouse, the keys and her bow stir up: the faces turned to the moon catch its light, the
    // others go dark (at night that is all the eye sees of small waves).
    float facing = -dot(xs, normalize(L.xz));
    col = col * (1 + clamp(facing * 3, -0.6, 1.5)) + MOONLIGHT * MoonLit * 0.018 * saturate(facing * 3) * MoonClear;
    // Foam: where crests pinch, and what the ripples and the wake left.
    float pinch = w.w / (0.09 * Rough + 0.001);
    float foam = 0;
    [branch] if ((pinch > 0.7 && Rough > 1.05) || rp.w > 0.01 || kv.z > 0.01) {
        float n = noise(P * float2(10, 26) + float2(Time * 0.3, 0));
        float cf = smoothstep(0.85, 1.15, pinch + n * 0.4 - 0.2) * smoothstep(0.45, 0.75, n) * saturate(1.3 - z * 0.08) * saturate(Rough - 1.05);
        float n2 = noise(P * float2(30, 22) + float2(0, Time * 0.4));
        foam = saturate(cf * 0.35 + rp.w * (0.45 + 0.55 * n) + kv.z * smoothstep(0.35, 0.8, n2 * 0.7 + n * 0.3) * 0.9);
    }
    col = lerp(col, float3(0.22, 0.25, 0.30) * (0.25 + 0.75 * MoonLit) + Flash * 0.1, foam * 0.8);
    // Lightning on the water.
    col += Flash * fres * float3(0.15, 0.17, 0.22);
    // Haze toward the horizon.
    col = lerp(col, LOWSKY * 1.15 + MOONLIGHT * MoonLit * 0.03 * exp(-abs(q.x - MoonC.x) / 0.25), 1 - exp(-z * 0.035));
    return col;
}

// --- The flag at the main truck: a cloth that streams toward the bow and flutters ---
float4 flag(float2 q, float e) {
    float2 top = from_spr(SPR_FLAG.xy), foot = from_spr(SPR_FLAG.zw);
    float hoist = length(foot - top) * 1.45;
    float len = hoist * (2.3 + 0.15 * sin(Time * 1.1));
    if (abs(q.y - top.y - hoist * 0.5) > len * 0.9 || q.x < top.x - e * 2 || q.x > top.x + len * 1.05) return 0;
    float droop = 0.25 * (1 - saturate(Wind * 0.6 + Gust * 1.2 + 0.35));
    float2 fly = normalize(float2(1, droop)), down = float2(-fly.y, fly.x);
    float2 d = q - top;
    float s = dot(d, fly) / len;
    if (s < -0.02 || s > 1.05) return 0;
    // A wave runs along it from the mast, faster and wilder at the free end; a gust makes it crack.
    float sp = 1 + 1.4 * Gust + 0.4 * Wind;
    float a = (0.13 + 0.10 * Gust) * pow(saturate(s), 1.1);
    float ph1 = s * 9 - Time * 7.5 * sp, ph2 = s * 17 - Time * 12.7 * sp + 1.3;
    float w = a * (sin(ph1) + 0.35 * sin(ph2));
    float dw = a * (9 * cos(ph1) + 0.35 * 17 * cos(ph2)) + 1.2 * pow(saturate(s), 0.2) * 0.1 * (sin(ph1) + 0.35 * sin(ph2));
    // It also swings in and out of the picture: the fly looks shorter.
    float shorten = 1 - 0.12 * (0.5 + 0.5 * sin(Time * 2.3 * sp + 0.7));
    s /= shorten;
    float t = (dot(d, down) / hoist) - w;
    float tip = 1 - 0.25 * saturate(s);
    float ins = smoothstep(-e, e, s * len) * smoothstep(-e, e, (1 - s) * len) * smoothstep(-e, e, t * hoist) * smoothstep(-e, e, (tip - t) * hoist);
    if (ins <= 0) return 0;
    float fold = clamp(-dw * 1.2, -1, 1);
    // Red bunting by moonlight: dark, the folds that face the moon catch a sheen, the others go to shadow.
    float3 base = lin(SIGNAL) * float3(0.055, 0.05, 0.06);
    float3 col = base * (0.3 + 0.7 * MoonLit) * (0.4 + 0.7 * saturate(0.5 + fold * 0.8)) + MOONLIGHT * 0.012 * pow(saturate(fold), 4) * MoonLit;
    col += Flash * base * 3;
    return float4(col * ins, ins);
}

// --- The log, in the ship's lettering ---
bool font_bit(uint code, int2 p) {
    if (any(p < 0) || p.x > 4 || p.y > 6) return false;
    uint i = uint(p.y) * 5 + uint(p.x);
    uint2 m = FONT[code];
    return ((i < 32 ? m.x >> i : m.y >> (i - 32)) & 1) != 0;
}
// The phrase `k` with its corner at `at`, `z` pixels per dot of the letters.
bool say(uint k, float2 px, float2 at, float z) {
    float2 p = floor((px - at) / z);
    if (p.x < 0 || p.y < 0 || p.y > 6) return false;
    uint i = uint(p.x) / 6;
    uint2 s = SAYS[k];
    return i < s.y && font_bit(SAID[s.x + i], int2(uint(p.x) % 6, p.y));
}
uint watch_() {
    uint h = uint(Clock.x);
    return h < 4 ? 0 : h < 8 ? 1 : h < 12 ? 2 : h < 16 ? 3 : h < 18 ? 4 : h < 20 ? 5 : 6;
}
// Bells: one more each half hour, eight at the end of the watch (the dog watches start again at 18:30).
uint bells() {
    uint m = uint(Clock.x) * 60 + uint(Clock.y), h = m / 30, b = h % 8;
    if (m >= 18 * 60 + 30 && m < 20 * 60) b -= 4;
    return b == 0 ? 8 : b;
}
// One of the three tones, with the dots of the threshold `need`.
float3 ramp3(float t, float need, float3 a, float3 b, float3 c) {
    t = saturate(t) * 2;
    return t < 1 ? (t > need ? b : a) : (t - 1 > need ? c : b);
}
float heading() { return 87 + 3.5 * sin(ph(1)) + 1.5 * sin(ph(3) + 1); }

float4 panel(float2 px) {
    float px0 = H.x + (Wide ? 109 : 67) * Cell.x, z = max(1, round(DOT * Scale)), wide = 50 * Cell.x;
    float2 o = px - float2(px0, H.y);
    if (o.x < 0 || o.x >= wide || o.y < 0 || o.y >= 30 * Cell.y) return -1;
    float row = floor(o.y / Cell.y);
    // The chronometer: big engraved figures, the seconds small beside them.
    if (row >= 1 && row < 7) {
        float zc = 2 * floor(Cell.y * 5.6 / 14), top = Cell.y + floor((6 * Cell.y - 7 * zc) / 2);
        float2 p = floor((o - float2(Cell.x, top)) / zc), in_ = o - float2(Cell.x, top) - p * zc;
        uint hh = uint(Clock.x), mm = uint(Clock.y), ss = uint(Clock.z);
        uint code = 99;
        int x = int(p.x);
        if (x >= 0 && x < 5) code = 27 + hh / 10; else if (x >= 6 && x < 11) { code = 27 + hh % 10; x -= 6; }
        else if (x >= 11 && x < 14) { code = 37; x -= 11; } else if (x >= 15 && x < 20) { code = 27 + mm / 10; x -= 15; }
        else if (x >= 21 && x < 26) { code = 27 + mm % 10; x -= 21; }
        if (code < 99 && font_bit(code, int2(x, p.y)) && all(in_ < zc - z)) {
            float t = (p.y * zc + in_.y) / (7 * zc), need = bayer(floor(o / z));
            return float4(ramp3(1 - t * 0.9, need, BRASS * 0.55, BRASS, PARCHMENT), 1);
        }
        // Seconds: ":07", bottom aligned.
        float zs = 2 * z;
        float2 q = floor((o - float2(Cell.x + 27 * zc, top + 7 * zc - 7 * zs)) / zs);
        if (q.x >= 0 && q.x < 15 && q.y >= 0 && q.y < 7) {
            int x2 = int(q.x);
            uint c = x2 < 3 ? 37 : 27 + (x2 < 9 ? ss / 10 : ss % 10);
            int cx = x2 < 3 ? x2 : x2 < 9 ? x2 - 3 : x2 - 9;
            if (font_bit(c, int2(cx, q.y))) return float4(ROPE * 1.3, 1);
        }
        return 0;
    }
    float zt = max(1, floor(Cell.y / 8)), lift = floor((Cell.y - 7 * zt) / 2);
    // The watch and its bells.
    if (row == 8) {
        float2 at = float2(Cell.x, 8 * Cell.y + lift);
        if (say(watch_(), px, float2(px0, H.y) + at, zt)) return float4(BRASS, 1);
        uint n = bells();
        float ring = max(Clock.y % 30 == 0 && Clock.z < 6 ? 1 - Clock.z / 6 : 0, State[3].x);
        float2 b = floor((o - float2(wide - 8 * 10 * zt - Cell.x, 8 * Cell.y + lift)) / zt);
        uint i = uint(b.x) / 10;
        if (b.x >= 0 && i < 8 && b.y >= 0 && b.y < 7) {
            int bx = int(b.x) - int(i) * 10;
            if (i == n - 1) bx -= int(round(sin(Time * 14) * 1.4 * ring));
            bool on = i < n;
            uint2 m = BELL[on ? 1 : 0];
            uint k = uint(b.y) * 7 + uint(bx);
            if (bx >= 0 && bx < 7 && ((k < 32 ? m.x >> k : m.y >> (k - 32)) & 1))
                return float4(on ? (i == n - 1 && ring > 0.05 ? PARCHMENT : BRASS) : ROPE * 0.8, 1);
        }
        return 0;
    }
    // Headings between rolling waves.
    uint k = row == 13 ? 7 : row == 20 ? 8 : row == 27 ? 9 : 99;
    if (k < 99) {
        float2 at = float2(px0 + Cell.x, H.y + row * Cell.y + lift);
        if (say(k, px, at, zt)) return float4(BRASS, 1);
        float len = SAYS[k].y * 6 * zt, x = o.x - Cell.x;
        if (x > len + 0.8 * Cell.x) {
            float2 d = floor(o / z) * z;
            float w = sin(d.x / (7 * Scale) - ph(6)), y = row * Cell.y + Cell.y / 2 + 2.5 * Scale * w;
            if (abs(d.y + z / 2 - y) < z * 0.75) return float4(w > 0.75 ? FOAM : SEA * 0.8, 1);
        }
        return 0;
    }
    // The live line of the deck log: course and speed.
    if (row == 28) {
        float2 p = floor((o - float2(Cell.x, 28 * Cell.y + lift)) / zt);
        uint i = uint(p.x) / 6;
        if (p.x < 0 || p.y < 0 || p.y > 6 || i >= 26) return 0;
        uint code = LIVE[i], hd = uint(round(heading())) % 360, kn = uint(round(State[3].z * 10));
        static const uint POINT[8] = { 14, 14 * 32 + 5, 5, 19 * 32 + 5, 19, 19 * 32 + 23, 23, 14 * 32 + 23 };
        uint pt = POINT[uint(round(hd / 45.0)) % 8];
        if (i == 7) code = 27 + hd / 100; else if (i == 8) code = 27 + hd / 10 % 10; else if (i == 9) code = 27 + hd % 10;
        else if (i == 12) code = pt >= 32 ? pt / 32 : pt; else if (i == 13) code = pt >= 32 ? pt % 32 : 0;
        else if (i == 16) code = kn >= 100 ? 27 + kn / 100 : 0; else if (i == 17) code = 27 + kn / 10 % 10; else if (i == 19) code = 27 + kn % 10;
        bool value = (i >= 7 && i <= 13) || (i >= 16 && i <= 19);
        return font_bit(code, int2(uint(p.x) % 6, p.y)) ? float4(value ? PARCHMENT : SEA, 1) : 0;
    }
    return -1;
}

// --- Once per frame: where the art is, what happened, and the water ---
groupshared float4 SrcA[16];    // x, y (grid cells), radius across (cells), push
groupshared float SrcF[16];     // foam it leaves
groupshared uint SrcN;
groupshared float OffOld[GH], OffNew[GH], Ax[GH], Ay[GH];
groupshared float DampF;
groupshared float2 BowG;        // her stem in the grid: the water ahead of it stays calm
groupshared float Hs[GW * GH];  // the heights, while it steps

// Something dropped in the water: State[8..15] keep where (world x with the way she made, so it drifts
// astern; world z), its age and how hard. The pixels draw its rings (`rings`).
void drop(float2 q, float strength) {
    if (q.y < HOR + 0.004) return;
    float z = 1 / (q.y - HOR);
    uint best = 8;
    float oldest = -1;
    [unroll] for (uint i = 8; i < 16; i++) { float a = Next[i].z; if (Next[i].w == 0) a = 99; if (a > oldest) { oldest = a; best = i; } }
    Next[best] = float4(q.x * z + Sailed, z, 0, strength);
}
void add_src(float2 g, float r, float push, float foam) {
    if (SrcN >= 16 || g.y < 0 || g.y > GH || g.x < -4 || g.x > GW + 4) return;
    SrcA[SrcN] = float4(g, r, push);
    SrcF[SrcN] = foam;
    SrcN++;
}
// The mouse in the window, or (to test it) one drawn by the shader.
float4 mouse_now() {
#ifdef DEMO
    float t = Time;
    float2 c = H.xy + H.zw * float2(0.5, 0.5);
    float4 m = float4(-1, -1, 99, 0);
    if (t > 0.4 && t < 3.2) {
        float k = (t - 0.4) / 2.8;
        m = float4(c + float2(lerp(-0.42, 0.40, k) * H.z, (0.30 + 0.07 * sin(k * 7)) * H.w), 0, 0);
    } else if (t >= 3.2) {
        m = float4(c + float2(0.40 * H.z, 0.37 * H.w), t - 3.2, (t > 4.0 && t < 4.15) ? 1 : 0);
    }
    if (t > 5.5) m = float4(c + float2(-0.25 * H.z, 0.40 * H.w), t - 5.5, (t > 5.6 && t < 5.7) ? 1 : 0);
    return m;
#else
    return Mouse;
#endif
}

[numthreads(1024, 1, 1)] void update(uint id : SV_GroupIndex) {
    scan_marks(id, 1024);
    float4 found;
    float2 size;
    locate(found, size);
    here(found, float4(size, found.z > 80 * size.x, 0));
    if (id == 0) {
        SrcN = 0;
        Next[0] = found;
        Next[1] = float4(size, Wide, 0);
        float4 a = Next[2], b = Next[3], six = Next[6], m0 = Next[5];
        bool busy = Shell.x > 0 && Shell.y > 0.3;
        bool typed = KeyTime < a.y && Frame > 0;
        if (typed) a.x = min(a.x + 0.07, 1);
        a.x *= exp(-Delta * 0.22);
        bool failed = false;
        if (Frame > 0 && Shell.w != a.z && Shell.x == 0) {
            if (Shell.z != 0) { a.w = 1; b.y = hash1(Frame * 13 + 7) * 2 - 1; failed = true; }
            else b.x = 1;
        }
#ifdef DEMO
        if (Time >= 6.5 && Time - Delta < 6.5) { a.w = 1; b.y = 0.35; b.x = 1; failed = true; }
        if (Time > 1.5 && frac(Time * 3) < frac((Time - Delta) * 3)) typed = true;
#endif
        a.w *= exp(-Delta * 0.45);
        b.x *= exp(-Delta * 0.5);
        if (failed) six.x = 1;
        six.x *= exp(-Delta * 0.9);
        float knots = 6.2 + 5.5 * a.x + 2.2 * busy;
        b.z = Frame == 0 ? knots : lerp(b.z, knots, 1 - exp(-Delta * 1.2));
        float vw = b.z * 0.03;          // world units per second
        b.w = fmod(b.w + Delta * vw, 4096);
        a.yz = float2(KeyTime, Shell.w);
        Next[2] = a;
        Next[3] = b;
        clocks(b.w, a.w);
        Gust = six.x;

        // The ship: where she floats, from the water under her stern, middle and bow.
        float bw = Wide ? 0.71 : 0.55, bx = Wide ? -0.12 : -0.06;
        float kk = bw / SPR.x;
        float xs = bx + (SPR_HULL.x - SPR_WL.x) * kk, xb = bx + (SPR_HULL.y - SPR_WL.x) * kk;
        float hs = sea_height(xs, ZB), hm = sea_height(bx, ZB), hb = sea_height(xb, ZB);
        float heave = (hs + 2 * hm + hb) / 4, pitch = atan2(hb - hs, (xb - xs) * ZB) * 0.85;
        float4 sh = Next[4];
        if (Frame == 0 || sh.w == 0) sh = float4(bx, WL - heave / ZB, pitch, bw);
        // A heavy hull follows the water late, like a spring with a lot of damping.
        float yt = WL - heave / ZB;
        six.y += ((yt - sh.y) * 18 - six.y * 6) * Delta;
        six.z += ((pitch - sh.z) * 14 - six.z * 5) * Delta;
        sh = float4(bx, sh.y + six.y * Delta, sh.z + six.z * Delta, bw);
        Next[4] = sh;

        // What disturbs the water this frame.
        if (found.z > 0) {
            float aw = found.z / found.w;
            float4 m = mouse_now();
            float2 mq = (m.xy - found.xy - found.zw * 0.5) / found.w, pq = (m0.xy - found.xy - found.zw * 0.5) / found.w;
            float2 mg = float2((mq.x / aw + 0.5) * GW, (mq.y - HOR) / (0.5 - HOR) * GH);
            float2 pg = float2((pq.x / aw + 0.5) * GW, (pq.y - HOR) / (0.5 - HOR) * GH);
            bool on_sea = m.x >= 0 && mq.y > HOR + 0.01 && abs(mq.x) < aw * 0.5 && mq.y < 0.5;
            float moved = length(m.xy - m0.xy) / found.w;
            if (on_sea && Frame > 0 && m0.w >= 0) {
                // Dragging through the water: a wake along the path, stronger the faster it goes.
                if (moved > 1e-4 && moved < 0.3) {
                    float push = min(moved / max(Delta, 0.005), 1.2) * 0.9;
                    [unroll] for (uint k = 0; k < 4; k++) add_src(lerp(pg, mg, (k + 0.5) / 4), 1.1, push * 0.3, push * 0.1);
                }
                // A click: a stone dropped in.
                if (m.w > 0.5 && m0.z < 0.5) { drop(mq, 4.0); add_src(mg, 1.6, 0, 0.6); }
                // Where it stops after moving: a ring.
                if (m.z >= 0.25 && m0.w < 0.25) drop(mq, 1.5);
            }
            Next[5] = float4(m.xy, m.w, m.z);
            // A key: a drop under the cursor, or at the front of the water below it.
            if (typed) {
                float2 cq = (Cursor.xy + Cursor.zw * 0.5 - found.xy - found.zw * 0.5) / found.w;
                if (cq.y > 0.48 || cq.y < HOR + 0.02) cq.y = HOR + (0.5 - HOR) * (0.78 + 0.12 * hash1(Frame * 7));
#ifdef DEMO
                cq = float2(aw * (0.5 * hash1(Frame * 3) - 0.25), HOR + (0.5 - HOR) * (0.55 + 0.35 * hash1(Frame * 5)));
#endif
                drop(cq, 1.3);
            }
            // A failed command: a heavy sea breaks under her lee.
            if (failed) {
                float2 sq = float2(aw * (0.05 + 0.25 * b.y), HOR + (0.5 - HOR) * 0.7);
                drop(sq, 7.0);
                add_src(float2((sq.x / aw + 0.5) * GW, GH * 0.7), 3.0, 0, 1.0);
            }
            [unroll] for (uint r = 8; r < 16; r++) {
                float4 d = Next[r];
                if (d.w == 0) continue;
                d.z += Delta;
                if (d.z > 3.5) d = 0;
                Next[r] = d;
            }
            // Her bow pushes the water aside; the stern drags it.
            float2 gb = float2(((xb - 0.01) / aw + 0.5) * GW, (WL - HOR) / (0.5 - HOR) * GH + 0.6);
            float2 gs = float2(((xs + 0.01) / aw + 0.5) * GW, gb.y);
            float spd = vw / 0.186;
            // Her bow wave is drawn by the pixels (`kelvin`); the stern churns the water and leaves foam in
            // her wake.
            add_src(gs, 1.3, 0.12 * spd * sin(Time * 2 * PI * 2.1 + 2), 0.12 * spd);
        }

        // Each row drifts astern at her speed as seen from its distance; and how fast ripples cross it.
        float dt = min(Delta, 0.05) / NSUB;
        float dxq = max(found.z / found.w, 0.3) / GW, dyq = (0.5 - HOR) / GH;
        [loop] for (uint j = 0; j < GH; j++) {
            float dy = row_dy(j);
            float o = Next[G_OFF + (j >> 2)][j & 3];
            OffOld[j] = o;
            float on = o + vw * Delta * dy / dxq;
            on -= GW * floor(on / GW);
            OffNew[j] = on;
            Ax[j] = min(pow(C_W * dt * dy / dxq, 2), 0.22);
            Ay[j] = min(pow(C_W * dt * dy * dy / dyq, 2), 0.22);
        }
        [loop] for (uint j2 = 0; j2 < GH; j2 += 4)
            Next[G_OFF + (j2 >> 2)] = float4(OffNew[j2], OffNew[j2 + 1], OffNew[j2 + 2], OffNew[j2 + 3]);
        DampF = exp(-min(Delta, 0.1) * 0.35);
        BowG = float2(((xb + 0.005) / max(found.z / found.w, 0.3) + 0.5) * GW, (WL - HOR) / (0.5 - HOR) * GH);
        // How much cloud is in front of the moon (the road on the water dims).
        MoonC = Wide ? float3(0.40, -0.29, 0.042) : float3(0.21, -0.35, 0.036);
        six.w = 1 - 0.75 * saturate(cloud(MoonC.xy, false) * 1.5);
        Next[6] = six;
    }
    GroupMemoryBarrierWithGroupSync();

    // Each thread keeps its cells (height, speed, foam); the heights go to shared memory to step.
    const uint N = GW * GH, PER = N / 1024;
    float3 own[PER];
    [unroll] for (uint k = 0; k < PER; k++) {
        uint c = id + k * 1024, j = c / GW, s = c % GW;
        float po = frac((s - OffOld[j] + 4 * GW) / GW), pn = frac((s - OffNew[j] + 4 * GW) / GW);
        // Water that drifted in from the bow side is calm.
        float3 A = pn > po + 1e-5 ? 0 : Next[G_A + c].xyz;
        A.z *= DampF;
        own[k] = A;
        Hs[c] = A.x;
    }
    GroupMemoryBarrierWithGroupSync();
    [loop] for (uint sub = 0; sub < NSUB; sub++) {
        // Speed: from the curvature of the water around, damping, and what was dropped in.
        [unroll] for (uint k = 0; k < PER; k++) {
            uint c = id + k * 1024, j = c / GW, s = c % GW, base = j * GW;
            float h = own[k].x;
            float lx = Hs[base + ((s + 1) & (GW - 1))] + Hs[base + ((s + GW - 1) & (GW - 1))] - 2 * h;
            float hv0 = h, hv1 = h;
            if (j > 0) { float sf = s + OffNew[j - 1] - OffNew[j], s0 = floor(sf); uint rb = base - GW; hv0 = lerp(Hs[rb + wrapc(int(s0))], Hs[rb + wrapc(int(s0) + 1)], sf - s0); }
            if (j < GH - 1) { float sf = s + OffNew[j + 1] - OffNew[j], s0 = floor(sf); uint rb = base + GW; hv1 = lerp(Hs[rb + wrapc(int(s0))], Hs[rb + wrapc(int(s0) + 1)], sf - s0); }
            float v = own[k].y + Ax[j] * lx + Ay[j] * (hv0 + hv1 - 2 * h);
            // The edges swallow what reaches them, so nothing comes back in from the other side.
            float p = s + 0.5 - OffNew[j];
            p -= GW * floor(p / GW);
            float edge = min(p, GW - p);
            float ahead = saturate((p - BowG.x) / 3) * saturate(1 - abs(j + 0.5 - BowG.y) / 5);
            v *= 0.996 - 0.08 * saturate(1 - edge / 6) - 0.05 * saturate(1 - (GH - 1 - j) / 3.0) - 0.12 * ahead;
            if (sub == 0) {
                [loop] for (uint m = 0; m < SrcN; m++) {
                    float4 sr = SrcA[m];
                    float ry = sr.z * row_dy(j) * 0.85 + 0.35;
                    float2 dd = float2(p - sr.x, j + 0.5 - sr.y) / float2(sr.z, ry);
                    float r2 = dot(dd, dd), gk = exp(-r2);
                    // A dip ringed by a rise that weighs the same: it makes waves, never a mound.
                    v += sr.w * gk * (1 - r2) * 0.05;
                    own[k].z = min(own[k].z + SrcF[m] * gk, 1.5);
                }
            }
            own[k].y = v;
        }
        GroupMemoryBarrierWithGroupSync();
        [unroll] for (uint k2 = 0; k2 < PER; k2++) {
            own[k2].x = (own[k2].x + own[k2].y) * 0.997;
            Hs[id + k2 * 1024] = own[k2].x;
        }
        GroupMemoryBarrierWithGroupSync();
    }
    // What the pixels read: slopes, height, foam.
    [unroll] for (uint k3 = 0; k3 < PER; k3++) {
        uint c = id + k3 * 1024, j = c / GW, s = c % GW, base = j * GW;
        float h = own[k3].x;
        float gx = (Hs[base + ((s + 1) & (GW - 1))] - Hs[base + ((s + GW - 1) & (GW - 1))]) * 0.5;
        float hv0 = h, hv1 = h;
        if (j > 0) { float sf = s + OffNew[j - 1] - OffNew[j], s0 = floor(sf); uint rb = base - GW; hv0 = lerp(Hs[rb + wrapc(int(s0))], Hs[rb + wrapc(int(s0) + 1)], sf - s0); }
        if (j < GH - 1) { float sf = s + OffNew[j + 1] - OffNew[j], s0 = floor(sf); uint rb = base + GW; hv1 = lerp(Hs[rb + wrapc(int(s0))], Hs[rb + wrapc(int(s0) + 1)], sf - s0); }
        Next[G_A + c] = float4(own[k3], 0);
        Next[G_B + c] = float4(gx, (hv1 - hv0) * 0.5, h, own[k3].z);
    }
}

float3 tonemap(float3 x) {
    x *= 1.25;
    return saturate((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14));
}

float4 overlay(float2 px) {
    here(State[0], State[1]);
    float4 h = H;
    if (h.z == 0 || px.y < Grid.y || px.y >= Grid.w) return term(px);
    float4 log_ = panel(px);
    if (log_.x >= 0) return log_.a > 0 ? over(log_, term(px)) : term(px);
    if (any(px < h.xy) || any(px >= h.xy + h.zw)) return term(px);

    float squall = State[2].w;
    clocks(State[3].w, squall);
    Ship = State[4];
    Gust = State[6].x;
    Wind = State[2].x + 0.4 * (Shell.x > 0);
    MoonC = Wide ? float3(0.40, -0.29, 0.042) : float3(0.21, -0.35, 0.036);
    // A squall hides the moon behind its clouds for a while.
    MoonLit = (0.35 + 0.65 * Clock.w) * (1 - 0.45 * saturate(squall * 1.5));
    MoonClear = State[6].w;
    // Lightning: a few short flickers while the squall is fresh.
    float fk = frac(squall * 9);
    Flash = squall > 0.45 ? squall * saturate(1 - abs(fk - 0.62) / 0.06) * (0.6 + 0.4 * (hash1(uint(squall * 9)) > 0.4)) : 0;

    float4 under = px.x < h.x + Cell.x ? term(float2(h.x + 2.5 * Cell.x, px.y)) : term(px);
    float2 q = to_q(px + 0.5);
    float e = 1 / h.w;
    float3 col;
    float depth = 1e9;
    float3 nrm;
    float id;
    float4 boat = ship_at(q, nrm, id, true);
    float yw = WL;
    bool near_hull = abs(q.x - Ship.x) < Ship.w * 0.5 && q.y > Ship.y - 0.05 && q.y < Ship.y + 0.08;
    if (near_hull || boat.a > 0) yw = waterline_at(q.x);
    // The bow throws the water up against her stem.
    float xb = from_spr(float2(SPR_HULL.y, SPR_WL.y)).x, xs = from_spr(float2(SPR_HULL.x, SPR_WL.y)).x;
    float spd = State[3].z / 6.2;
    BowX = xb;
    Spd = spd;
    yw -= 0.009 * spd * exp(-pow((q.x - xb + 0.025) / 0.03, 2)) * (0.8 + 0.3 * sin(Time * 2.1));
    bool hullx = q.x > xs && q.x < xb + 0.01;

    if (q.y < HOR) col = sky(q, e, false);
    else {
        col = sea(q, e, depth);
        // The ship in the water: her reflection, broken by the waves, under the stern to the bow.
        float below = q.y - yw;
        if (below > 0 && below < 0.25 && abs(q.x - Ship.x) < Ship.w * 0.6) {
            float wob = noise(float2(q.x * 40, q.y * 160 - Time * 2.5)) - 0.5, wob2 = noise(float2(q.x * 9 + 3, q.y * 70 - Time * 1.3)) - 0.5;
            float2 rq = float2(q.x + (wob * 0.016 + wob2 * 0.02) * (0.3 + below * 8), yw - below * 1.1 + wob * 0.016 * (1 + below * 20));
            float3 rn; float rid;
            float4 rb = ship_at(rq, rn, rid, false);
            float k = rb.a * 0.2 * exp(-below / 0.07) * smoothstep(0, 0.006, below) * smoothstep(-0.25, 0.15, wob2);
            col = lerp(col, rb.rgb / max(rb.a, 1e-3) * 0.55, k);
        }
    }
    // Foam where she meets the water, the bow wave curling off her stem, and the wake astern; all of it
    // drifts with the water at her distance.
    if (q.y > HOR && q.x < xb + 0.02 && abs(q.y - yw) < 0.06) {
        float d = (q.y - yw) / e, xw = q.x + Sailed / ZB;
        float foam = 0;
        if (q.x >= xs) {
            // Along her side, whiter toward the stem, where the bow wave breaks.
            float bowk = saturate(1 - (xb - q.x) / 0.07) * smoothstep(xb + 0.014, xb - 0.004, q.x);
            float n = noise(float2(xw * 45, Time * 0.7 + d * 0.15));
            foam = exp(-abs(d - 1.0) / (1.0 + 2 * bowk)) * (0.04 + 0.75 * bowk * (0.5 + 0.5 * spd)) * smoothstep(0.45, 0.8, n + bowk * 0.3) * smoothstep(xb + 0.012, xb - 0.002, q.x);
            // Her side shades the water right under it.
            col *= 1 - 0.45 * exp(-max(d, 0) / 3) * (d > -0.5);
        } else {
            // The wake: a widening band of broken water, streaked along her track.
            float s = xs - q.x, w = 2.0 + s / e * 0.05;
            float n = noise(float2(xw * 70, d / w * 2.5)) * 0.65 + noise(float2(xw * 190, d * 0.6 + 7)) * 0.35;
            foam = exp(-pow(max(d, -d * 1.6) / w, 2)) * exp(-s / 0.22) * (0.35 + 0.5 * spd) * smoothstep(0.35, 0.75, n);
        }
        col = lerp(col, float3(0.24, 0.27, 0.32) * (0.3 + 0.7 * MoonLit) + Flash * 0.1, saturate(foam));
    }
    // The ship over the water behind her; under the water in front.
    if (boat.a > 0) {
        float above = smoothstep(yw + e, yw - e, q.y);
        float3 bc = boat.rgb / boat.a;
        // Under the surface only a dark ghost of the hull shows, for a little depth.
        float sub = (1 - above) * 0.12 * exp(-max(q.y - yw, 0) / 0.008);
        col = lerp(col, lerp(bc * float3(0.2, 0.35, 0.4), bc, above), boat.a * (above + sub));
    }
    // Her lights: the stern lantern and the green one to starboard, with their glow.
    {
        float2 lp = from_spr(SPR_LAMP), gp = from_spr(SPR_GREEN);
        float fl = 0.85 + 0.1 * sin(Time * 7.1) * sin(Time * 3.3) + 0.25 * (Beat.x * Hear);
        float r1 = length(q - lp) / e, r2 = length(q - gp) / e;
        col += float3(1.0, 0.55, 0.20) * fl * (1.2 * exp(-r1 * r1 / 3) + 0.10 * exp(-r1 / 9));
        col += lin(STARBOARD) * (0.9 * exp(-r2 * r2 / 2) + 0.05 * exp(-r2 / 6));
        // The lantern's road on the water.
        if (q.y > yw) {
            float sx = abs(q.x - lp.x + 0.004 * sin(q.y * 300 + Time * 2)) / (e * (1.2 + (q.y - yw) * 60));
            col += float3(1.0, 0.5, 0.18) * 0.35 * exp(-sx * sx) * exp(-(q.y - yw) / 0.05) * smoothstep(0.3, 0.7, noise(float2(q.x * 200, q.y * 500 - Time * 2)));
        }
    }
    float4 fg = flag(q, e);
    col = col * (1 - fg.a) + fg.rgb;

    // A squall: the bolt, and rain.
    if (Flash > 0.05 && q.y < HOR + 0.004 && q.y > -0.42) {
        float bx = (State[3].y * 0.5 + 0.5) * (Wide ? 0.27 : 0.16) + (Wide ? 0.22 : 0.12);
        float y0 = -0.42, st = (HOR - y0) / 10, k = floor((q.y - y0) / st), x = bx, xn = bx;
        [loop] for (int j = 0; j <= 10; j++) { x = xn; xn += (hash1(j * 31 + uint(abs(bx) * 1000)) - 0.5) * 0.05; if (j >= k) break; }
        float off = abs(q.x - lerp(x, xn, frac((q.y - y0) / st))) / e;
        col += float3(0.8, 0.85, 1.0) * (2.5 * exp(-off * off / 1.5) + 0.25 * exp(-off / 10)) * saturate(Flash * 2);
    }
    if (squall > 0.06) {
        // Rain: thin, fast streaks, slanting with the wind, two depths of them.
        [unroll] for (uint L = 0; L < 2; L++) {
            float sc = L == 0 ? 1 : 1.7;
            float2 rp = q / e / sc;
            float u = rp.x - rp.y * 0.16, c = floor(u / 6);
            float lane = frac(u / 6) - 0.5;
            float along = frac((rp.y + Time * 700 / sc + hash1(uint(c + 900 + L * 77)) * 400) / 90);
            float on = step(hash1(uint(c + 4000 + L * 31)), squall * 0.55) * smoothstep(0.62, 0.92, along) * (1 - smoothstep(0.97, 1, along));
            col += float3(0.03, 0.036, 0.05) * (L == 0 ? 0.6 : 1.0) * on * exp(-lane * lane * 60 * sc * sc);
        }
    }

    // The edges of the picture fade into the terminal.
    float2 qa = (px - h.xy) / h.zw;
    float fade = smoothstep(0, 0.09, qa.x) * smoothstep(0, 0.10, 1 - qa.x) * smoothstep(0, 0.05, qa.y) * smoothstep(0, 0.10, 1 - qa.y);
    float3 outc = pow(tonemap(col), 1 / 2.2) + (hash2(px) - 0.5) / 255;
    return over(float4(outc, fade), under);
}
