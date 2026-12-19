// Sailboat. A three-masted ship in profile, running east on a moonlit sea, drawn in square dots of a few
// flat colors (like an old dithered woodcut). The sea is a real one seen from low over the water: eight
// trains of waves with their true speeds, faces that catch the moon or go dark, the moon's road glittering,
// foam where she cuts it; the dots only say how light each bit is. She rides the height of the water under
// her bow and stern. Her sails breathe with the gusts, ripples run aft through the canvas and the leeches
// shiver; the flag at the main truck streams and snaps.
//
// The water answers: dragging the mouse through it leaves a wake, a click or a pause drops a stone (fine
// rings that spread, the long ones first), each key drops one under the cursor, a command that fails
// brings a squall (lightning, rain, a heavier sea) and a big splash. Her bow throws a V of broken water
// and her wake trails astern; all of it drifts behind her as she sails. Typing fills the sails and she
// makes more knots; one that goes well rings the ship's bell. With music the lantern beats and the sea
// glitters with the treble.
//
// The panel at the right is her log: the chronometer, the watch and its bells (struck every half hour,
// as at sea), and the course and speed, in the ship's own lettering.
#ifndef DOT
#define DOT 2           // screen pixels per dot, at 96 dpi
#endif
#ifndef LOOP
#define LOOP 24.0       // seconds until it all repeats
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

// The rest of the palette: the sea, the sky, the wood and the canvas.
static const float3 C_DEEP = float3(0.075, 0.18, 0.27);
static const float3 C_WATER = float3(0.16, 0.35, 0.44);
static const float3 C_CREST = float3(0.36, 0.60, 0.67);
static const float3 C_HAZE = float3(0.10, 0.13, 0.22);
static const float3 C_HALO = float3(0.16, 0.20, 0.32);
static const float3 C_CLOUD = float3(0.12, 0.15, 0.24);
static const float3 C_CLOUD2 = float3(0.22, 0.26, 0.38);
static const float3 C_RIM = float3(0.62, 0.69, 0.78);
static const float3 C_MARE = float3(0.74, 0.72, 0.64);
static const float3 C_HULL0 = float3(0.085, 0.065, 0.075);
static const float3 C_HULL1 = float3(0.19, 0.14, 0.12);
static const float3 C_HULL2 = float3(0.33, 0.25, 0.19);
static const float3 C_OCHRE = float3(0.72, 0.53, 0.26);
static const float3 C_WOOD = float3(0.42, 0.33, 0.24);
static const float3 C_SAIL0 = float3(0.36, 0.36, 0.37);
static const float3 C_SAIL1 = float3(0.63, 0.62, 0.57);
static const float3 C_SAIL2 = float3(0.89, 0.87, 0.79);
static const float3 C_LINE = float3(0.30, 0.33, 0.42);
static const float3 C_LAMP = float3(1.0, 0.78, 0.42);
static const float3 C_GLOW = float3(0.86, 0.45, 0.17);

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

// One of the three tones, with the dots of the threshold `need`.
float3 ramp3(float t, float need, float3 a, float3 b, float3 c) {
    t = saturate(t) * 2;
    return t < 1 ? (t > need ? b : a) : (t - 1 > need ? c : b);
}

// State[0]: where the art is. [1]: the cell, wide. [2]: wind from typing, KeyTime before, commands seen,
// squall. [3]: bell, where the lightning falls, knots, how far she has sailed (world units). [4]: the ship:
// x, waterline y, pitch, length. [5]: the mouse a frame ago: x, y, pressed, seconds still. [6]: gust, heave
// speed, pitch speed, how clear the moon is. [8..15]: what was dropped in the water. [16..31]: how far each
// row of the ripples drifted. [32..]: the ripples, two grids of 128 x 56 (A: height, speed, foam; B: slopes,
// height, foam).

static float3 MoonC;    // x, y, radius (heights of the art)

// --- Time ---
static float T, TC;     // seconds, back to 0 every loop (the clouds, every 8)
static float Sailed;    // world units she has run (the water drifts astern by this much)
static float Rough;     // the sea, rougher in a squall
float ph(float n) { return 2 * PI * n * T / LOOP; }
void clocks(float sailed, float squall) {
    T = fmod(Time, LOOP);
    TC = fmod(Time, LOOP * 8);
    Sailed = sailed;
    Rough = SEA_ * (1 + 0.6 * squall) * (1 + 0.2 * (Audio.y * Hear));
}

// --- The camera over the sea ---
// Everything in heights of the art from its middle, y down. The eye is 1 above the water, looking level:
// a point of the sea at `dy` below the horizon is 1 / dy away, and 1 across there is dy across on screen.
#define HOR 0.035       // the horizon
#define WL 0.215        // her waterline at rest
#define ZB (1.0 / (WL - HOR))
float art_w() { return H.z / H.w; }

// --- The swell: trains of waves with their true speeds (deep water: w^2 = g k) ---
// x, z of where it goes; its length; its height.
static const float4 WAVES[8] = {
    float4(0.94, -0.34, 3.4, 0.046), float4(0.62, 0.78, 2.1, 0.026), float4(0.99, 0.12, 1.27, 0.016),
    float4(0.34, -0.94, 0.79, 0.0095), float4(0.81, 0.59, 0.47, 0.0056), float4(-0.17, 0.98, 0.29, 0.0034),
    float4(0.70, -0.71, 0.17, 0.0020), float4(0.97, 0.26, 0.105, 0.0012) };
#define GRAV 0.82
// Height, slopes along x and z, and how much the crests are pinched, at world (x, z). `fp`: how big a dot
// is there; waves smaller than a few dots fade instead of shimmering.
float4 swell(float2 P, float fp) {
    float4 o = 0;
    [unroll] for (uint i = 0; i < 8; i++) {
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
float sea_height(float x_screen, float z) { return swell(float2(x_screen * z + Sailed, z), 0.02).x; }

// --- The ripples: a wave grid on the water in front of the eye ---
// Its cells are square on screen; each row is a strip of water at one distance, so the waves cross a row
// as fast as they would there, and each row drifts astern at the speed she makes, seen from there. A cell
// keeps the water it holds: the row's columns wrap around, and what comes in at the bow side is calm.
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
// k = G t^2 / 4r^2, with the phase G t^2 / 4r; how big each is comes from the size of what fell.
#define GR 16.0
// Slopes along x and z at world P. `fx`, `fz`: a dot in world units each way.
float2 rings(float2 P, float fx, float fz) {
    float2 sl = 0;
    [loop] for (uint i = 8; i < 16; i++) {
        float4 d = State[i];
        if (d.w == 0) continue;
        float t = d.z + 0.08;
        float a = (0.010 + 0.0035 * d.w) * max(1, d.y * 0.45);
        float lead = 0.5 * sqrt(GR * a) * t * 1.6 + a * 3;
        float2 v = P - d.xy;
        float r2 = dot(v, v);
        if (r2 > lead * lead) continue;
        float r = sqrt(r2) + 1e-4;
        float ph_ = GR * t * t / (4 * r), k = ph_ / r, ka = k * a;
        float2 dir = v / r;
        float fade = saturate(2 * PI / (k * length(dir * float2(fx, fz)) * 3) - 1);
        float A = ka * ka * exp(2 - 2 * ka) * fade * exp(-t * 1.0) / (1 + r / 0.3) * (0.5 + 0.12 * min(d.w, 5)) * 1.6 * smoothstep(lead, lead * 0.75, r);
        sl -= A * cos(ph_) * dir;
    }
    return sl * RIPPLE;
}

// --- Her bow wave: the V a ship drags (Kelvin's wedge), still around her while she sails: short crests
// in echelon along each arm, broken water near the stem ---
static float BowX, Spd;
// Slopes along x and z, and foam, at the water seen at q (z away).
float3 kelvin(float2 q, float z, float fx, float fz) {
    float s = BowX * ZB - q.x * z;      // how far astern of her stem, world units
    if (s < -0.15 || Spd <= 0) return 0;
    float lat = z - ZB, al = abs(lat), sp = max(s, 0);
    // Near the stem the bow wave spreads wider, then settles toward Kelvin's angle (a little wider than
    // his 19.5 degrees: from this low eye the true wedge would hide under her side).
    float u = al - (0.55 + 0.35 * exp(-sp / 1.2)) * sp;   // 0 on the arm, below 0 inside the wedge
    float w = 0.03 + 0.06 * sp;
    float env = exp(-pow(max(u, -u * 0.4) / w, 2));
    float k = 2 * PI / (0.12 + 0.04 * sp);
    float ph_ = k * (al - 0.72 * sp) + Time * 2.4;
    float fade = saturate(2 * PI / (k * length(float2(0.58, 0.81) * float2(fx, fz)) * 3) - 1);
    float on = smoothstep(-0.15, 0.2, s);
    float A = 0.25 * Spd * env * exp(-sp / 3.5) * fade * on;
    float foam = Spd * exp(-pow(max(u, -u * 0.5) / (0.06 + 0.16 * sp), 2)) * exp(-sp / 2.4) * on;
    return float3(A * cos(ph_) * float2(0.72, sign(lat)), foam);
}

// One of four tones, with the dots of the threshold `need`.
float3 ramp4(float t, float need, float3 a, float3 b, float3 c, float3 d) {
    t = saturate(t) * 3;
    float i = floor(min(t, 2.999)), f = t - i;
    bool up = f > need;
    return i < 1 ? (up ? b : a) : i < 2 ? (up ? c : b) : (up ? d : c);
}

static float MoonLit, MoonClear;
static float SeaFoam;   // the foam `sea` put there (her reflection does not cover it)
float3 moon_dir() { return normalize(float3(MoonC.x, -(MoonC.y - HOR), 1)); }

// The sea at q in dots: how light it is from the waves (faces to the moon lit, faces to us darker, the
// water toward the horizon mirroring the sky), the moon's road in glints, and the foam. `z`: how far.
float4 sea(float2 q, float e, float need, float2 dot_, float squall, out float z) {
    float dy = max(q.y - HOR, 1e-4);
    z = 1 / dy;
    float2 P = float2(q.x * z + Sailed, z);
    float fx = z * e, fp = z * z * e;
    float4 w = swell(P, fp);
    float4 rp = ripple(q_to_g(q));
    float dxq = 1.2 / GW, dyq = (0.5 - HOR) / GH;
    float3 kv = kelvin(q, z, fx, fp);
    float2 xs = float2(rp.x * dy / dxq, -rp.y * dy * dy / dyq) * 0.85 * RIPPLE + rings(P, fx, fp) + kv.xy;
    float2 slope = w.yz + xs;
    float3 L = moon_dir();
    float facing = -dot(slope, normalize(L.xz));
    float flash = squall > 0.45 && frac(squall * 9) > 0.4 ? squall : 0;
    // Toward the horizon the water mirrors the low sky; a face turned away from us mirrors more of it.
    float t = 0.10 + 0.32 * exp(-dy / 0.035) * (0.6 + 0.4 * MoonLit) + 0.06 * exp(-dy / 0.15)
            + clamp(facing * 2.6, -0.12, 0.5) * (0.45 + 0.55 * MoonLit)
            + clamp(-slope.y * 1.8, -0.1, 0.22)
            + saturate(w.w / (0.09 * Rough)) * 0.14 + 0.3 * flash;
    // The darkest dots are no dots: the night shows through, as in a woodcut.
    float t3 = saturate(t) * 3;
    float4 col = float4(ramp4(t, need, C_DEEP, C_DEEP, C_WATER, C_CREST), t3 >= 1 || frac(t3) > need);
    // The moon's road: glints where a face turns the moon toward us, thicker near her and narrow far away.
    float path = exp(-pow((q.x - MoonC.x) / (0.012 + 0.13 * dy), 2)) * (0.35 + 0.65 * Clock.w) * MoonClear;
    float spark = hash2(dot_ + floor(Time * 7) * float2(17.3, 5.1));
    float glint = path * saturate(facing * 5 + 0.6) * (1 + Audio.w * Hear);
    if (spark < glint * 0.45) col = float4(spark < glint * 0.12 ? MOON : FOAM, 1);
    else if (spark < glint * 0.7) col = float4(C_CREST, 1);
    // Foam: what the ripples and her wake left, the arms of her bow wave, crests breaking in a squall.
    float n = noise(P * float2(10, 26) + float2(Time * 0.3, 0));
    float foam = rp.w * (0.45 + 0.55 * n) + kv.z * (0.45 + 1.2 * smoothstep(0.25, 0.75, noise(P * float2(30, 22) + float2(0, Time * 0.4)) * 0.7 + n * 0.3));
    float pinch = w.w / (0.09 * Rough + 0.001);
    if (Rough > 1.05) foam += smoothstep(0.85, 1.15, pinch + n * 0.4 - 0.2) * smoothstep(0.45, 0.75, n) * saturate(1.3 - z * 0.08) * saturate(Rough - 1.05) * 0.6;
    SeaFoam = foam;
    if (foam > need * 0.9 + 0.08) col = float4(foam > 0.45 + need * 0.4 ? FOAM : C_CREST, 1);
    return col;
}

// --- The sky ---

// Noise that repeats every `per` along x, so the clouds can go around forever.
float tnoise(float2 p, float per) {
    float2 i = floor(p), f = p - i;
    f = f * f * (3 - 2 * f);
    float x0 = i.x - per * floor(i.x / per), x1 = x0 + 1 >= per ? 0 : x0 + 1;
    return lerp(lerp(hash2(float2(x0, i.y)), hash2(float2(x1, i.y)), f.x), lerp(hash2(float2(x0, i.y + 1)), hash2(float2(x1, i.y + 1)), f.x), f.y);
}
float tfbm(float2 p, float per) {
    return (tnoise(p, per) * 0.55 + tnoise(p * 2 + float2(0, 7.3), per * 2) * 0.3 + tnoise(p * 4 + float2(0, 3.1), per * 4) * 0.15);
}
// How much cloud there is at q: two long bands, each drifting at its own speed.
float cloud(float2 q) {
    float hi = exp(-pow((q.y + 0.34 + 0.03 * sin(q.x * 5)) / 0.07, 2)), lo = exp(-pow((q.y + 0.12 - 0.02 * sin(q.x * 7 + 1)) / 0.04, 2)), got = 0;
    if (hi > 0.02) got = max(got, smoothstep(0.38, 0.72, tfbm(float2(q.x * 2.2 + TC * 8 / (LOOP * 8) + 3, q.y * 8), 8)) * hi);
    if (lo > 0.02) got = max(got, smoothstep(0.42, 0.75, tfbm(float2(q.x * 3.0 + TC * 12 / (LOOP * 8), q.y * 11 + 40), 12)) * lo);
    return got;
}

float star(float2 q, float size, float many, float e) {
    float2 g = floor(q * size), at = frac(q * size) - 0.25 - 0.5 * float2(hash2(g), hash2(g + 13));
    if (hash2(g + 29) > many || dot(at, at) > pow(e * 0.7 * size, 2)) return 0;
    float own = hash2(g + 41);
    return 0.45 + 0.55 * own + 0.4 * sin(ph(round(2 + own * 9)) + own * 40);
}

float4 sky(float2 q, float2 dot_, float need, float squall, float e) {
    float4 col = 0;
    // The haze over the horizon.
    float haze = 0.42 * exp(-(HOR - q.y) / 0.025);
    if (haze > need) col = float4(C_HAZE, 1);
    // Stars, fewer near the horizon.
    float s = max(star(q, 34, 0.09, e), star(q, 13, 0.07, e * 1.6)) * saturate((HOR - 0.04 - q.y) / 0.15);
    if (s > 0.35) col = float4(lerp(NIGHT, MOON, saturate(s - 0.3)), 1);
    // The moon in its phase, and its halo.
    float2 m = (q - MoonC.xy) / MoonC.z;
    float r = length(m), lit = Clock.w;
    if (r < 2.8 && r >= 1) {
        float g = 0.55 * exp(-(r - 1) * 1.6) * (0.35 + 0.65 * lit);
        if (r < 1.1 && g > need * 0.8) col = float4(C_RIM * (0.6 + 0.4 * lit), 1);
        else if (g > need) col = float4(C_HALO, 1);
    }
    if (r < 1) {
        float3 n = float3(m, sqrt(1 - r * r));
        float al = acos(1 - 2 * lit);
        float3 L = float3(sin(al), 0, -cos(al));
        float day = dot(n, L);
        float mare = tnoise(m * 2.6 + 4, 99) * 0.7 + tnoise(m * 6 + 9, 99) * 0.3;
        if (day > (need - 0.5) * 0.25) col = float4(mare > 0.58 ? C_MARE : MOON, 1);
        else col = float4(need < 0.18 ? C_CLOUD2 : C_CLOUD, 1);       // earthshine
    }
    // Clouds over it all, lit on the side of the moon.
    float c = cloud(q);
    if (c > 0.33) {
        float edge = saturate((c - 0.33) / 0.08);
        if (edge > need) {
            float2 to = normalize(MoonC.xy - q);
            float near = exp(-length(q - MoonC.xy) / 0.28) * (0.3 + 0.7 * lit) + 0.9 * squall * (frac(squall * 9) > 0.4);
            bool rim = cloud(q + to * 0.012) < 0.36;
            col = float4(rim && near > need * 0.8 ? C_RIM : c > 0.4 + near * 0.15 * (1 - need) && need < near + 0.25 ? C_CLOUD2 : C_CLOUD, 1);
        }
    }
    return col;
}

// --- The ship, in her own units: the hull is 1 long, x to the bow, y up, 0 the waterline ---
static float4 Ship;     // x, y on screen (heights of the art), pitch, length
static float Belly[3];  // how full each mast's sails are
static float Wind, Gust;
// How fast the cloth moves: the wind of the keys and a gust make it work harder.
float cloth_speed() { return 1 + 1.2 * Gust + 0.3 * Wind; }

float deck(float x) { return 0.085 + 0.18 * x * x + (x < -0.30 ? 0.035 : 0) + (x > 0.35 ? 0.016 : 0); }
float stem(float y) { return 0.47 + 0.10 * pow(saturate(y / 0.14), 1.4); }
float stern_(float y) { return -0.47 - 0.07 * saturate((y + 0.02) / 0.2); }
float seg(float2 p, float2 a, float2 b) { float2 pa = p - a, ba = b - a; return length(pa - ba * saturate(dot(pa, ba) / dot(ba, ba))); }
// How far `p` is to the left of a -> b (negative: to the right).
float side(float2 a, float2 b, float2 p) { float2 d = b - a; return (d.x * (p.y - a.y) - d.y * (p.x - a.x)) / length(d); }


// A square sail hanging from its yard at `yt`, sheeted to `yb`: light 0..1, or -1 outside. The canvas is
// a curved sheet: full in the middle, lit from the bow side where the moon is, a shadow under the yard;
// ripples run across it, its leeches shiver and its foot lifts and falls with the wind.
float square(float2 l, float x0, float yt, float yb, float wt, float wb, float belly, float e, float own) {
    if (l.y > yt || l.y < yb - 0.05) return -1;
    float v = saturate((l.y - yb) / (yt - yb));
    float sp = cloth_speed();
    float hw = lerp(wb, wt, v) + belly * 0.012 * sin(PI * v);
    float side = l.x - x0;
    hw += (0.002 + 0.0035 * Gust + 0.001 * Wind) * sin(v * 9 - Time * 6.5 * sp + own + (side > 0) * 2.1) * (1 - 0.6 * v);
    float u = side / hw;
    if (abs(u) > 1) return -1;
    float foot = yb - belly * 0.028 * (1 - u * u) + (0.003 + 0.003 * Gust) * sin(u * 8 - Time * 3.3 * sp + own) * (1.25 - belly);
    if (l.y < foot) return -1;
    float vv = (l.y - foot) / (yt - foot);
    float run = sin(u * 7 + Time * 2.6 * sp + vv * 3 + own) * (0.4 + 0.6 * (1 - vv));
    float light = 0.40 + 0.36 * u + 0.28 * belly * sin(PI * (0.15 + vv * 0.7)) - 0.42 * smoothstep(0.8, 1, vv) + 0.07 * run
                - 0.18 * smoothstep(0.75, 1, abs(u)) * (1 - belly * 0.5);
    if (frac((l.x - x0 + 2) / 0.032) < e / 0.032) light -= 0.2;           // the seams
    if (min((1 - abs(u)) * hw, l.y - foot) < e * 1.1) light = 0.02;       // the edge
    return saturate(light);
}
// A triangle sail on a stay: head, tack and clew (clockwise); the leech (clew -> head) bellies aft and
// shivers, more where it is free.
float jib(float2 l, float2 head, float2 tack, float2 clew, float belly, float e, float own) {
    float d1 = side(head, tack, l), d2 = side(tack, clew, l), d3 = side(clew, head, l);
    if (d1 > 0 || d2 > 0) return -1;
    float2 ch = head - clew;
    float sp = cloth_speed();
    float t = saturate(dot(l - clew, ch) / dot(ch, ch));
    float bulge = belly * 0.03 * sin(PI * t) + (0.002 + 0.004 * Gust + 0.001 * Wind) * sin(t * 22 - Time * 10 * sp + own) * sin(PI * t);
    if (d3 > bulge) return -1;
    float run = sin((bulge - d3) * 70 - Time * 2.8 * sp + t * 4 + own);
    float light = 0.28 + 0.55 * saturate((bulge - d3) / 0.09) + 0.15 * belly + 0.06 * run;
    if (min(min(-d1, -d2), bulge - d3) < e * 1.1) light = 0.02;
    return saturate(light);
}
// The spanker, the fore-and-aft sail of the mizzen (counter-clockwise; the leech c -> d bellies aft).
float spanker(float2 l, float belly, float e) {
    float2 a = float2(-0.284, 0.17), b = float2(-0.284, 0.50), c = float2(-0.47, 0.585), d = float2(-0.55, 0.19);
    float d1 = side(a, b, l), d2 = side(b, c, l), d3 = side(c, d, l), d4 = side(d, a, l);
    if (d1 < 0 || d2 < 0 || d4 < 0) return -1;
    float2 cd = d - c;
    float sp = cloth_speed();
    float t = saturate(dot(l - c, cd) / dot(cd, cd));
    float bulge = belly * 0.032 * sin(PI * t) + (0.002 + 0.004 * Gust) * sin(t * 20 - Time * 9 * sp + 0.7) * sin(PI * t);
    if (d3 < -bulge) return -1;
    float run = sin(d1 * 45 - Time * 2.4 * sp + t * 3);
    float light = 0.22 + 0.45 * saturate(d1 / 0.15) + 0.1 * belly + 0.06 * run;
    if (min(min(d1, d2), min(d3 + bulge, d4)) < e * 1.1) light = 0.02;
    return saturate(light);
}

static const float4 STAYS[12] = {
    float4(0.25, 0.79, 0.86, 0.195), float4(-0.02, 0.91, 0.25, 0.66), float4(-0.02, 0.72, 0.25, 0.50),
    float4(-0.29, 0.66, -0.02, 0.55), float4(-0.02, 0.91, -0.40, 0.15), float4(0.25, 0.79, 0.10, 0.11),
    float4(-0.29, 0.66, -0.49, 0.18), float4(0.25, 0.48, 0.19, 0.105), float4(-0.02, 0.52, -0.085, 0.095),
    float4(-0.29, 0.45, -0.345, 0.11), float4(0.84, 0.19, 0.50, 0.02), float4(0.25, 0.30, 0.86, 0.195) };
// Masts: x, top, and their yards (height, half width) from the course up.
static const float3 MASTS[3] = { float3(0.25, 0.79, 0), float3(-0.02, 0.91, 1), float3(-0.29, 0.66, 2) };
static const float2 FORE[5] = { float2(0.165, 0.14), float2(0.30, 0.13), float2(0.47, 0.11), float2(0.62, 0.085), float2(0.735, 0.06) };
static const float2 MAIN[5] = { float2(0.175, 0.155), float2(0.32, 0.145), float2(0.50, 0.12), float2(0.665, 0.095), float2(0.80, 0.065) };

// The flag at the main truck: a cloth streaming to the bow. A wave runs out from the mast, faster and
// wilder at the free end; its folds catch the moon or fall into shadow; a gust makes it crack.
float4 flag(float2 l, float e, float need) {
    const float2 top = float2(-0.012, 0.935);
    const float hoist = 0.04;
    float sp = 1 + 1.4 * Gust + 0.4 * Wind;
    float len = 0.115 * (1 + 0.05 * sin(Time * 1.1)) * (1 - 0.1 * (0.5 + 0.5 * sin(Time * 2.3 * sp + 0.7)));
    float s = (l.x - top.x) / len;
    if (s < 0 || s > 1.02) return 0;
    float a = (0.13 + 0.10 * Gust) * pow(s, 1.1);
    float ph1 = s * 9 - Time * 7.5 * sp, ph2 = s * 17 - Time * 12.7 * sp + 1.3;
    float wv = a * (sin(ph1) + 0.35 * sin(ph2));
    float dw = a * (9 * cos(ph1) + 0.35 * 17 * cos(ph2));
    float droop = 0.3 * (1 - saturate(Wind * 0.6 + Gust * 1.2 + 0.35)) * s;
    float t = (top.y - l.y) / hoist - wv - droop;
    if (t < 0 || t > 1 - 0.22 * s) return 0;
    float fold = clamp(-dw * 1.1, -1, 1);
    float light = (0.45 + 0.45 * fold) * (0.55 + 0.45 * MoonLit) - 0.15 * (s < 0.04);
    return float4(ramp3(light, need, SIGNAL * 0.28, SIGNAL * 0.5, SIGNAL * 0.78), 1);
}

// `cheap`: only her shape and colors, for her reflection.
float4 ship(float2 l, float e, float need, bool cheap) {
    if (l.x < -0.62 || l.x > 0.9 || l.y < -0.14 || l.y > 0.99) return 0;
    float4 col = 0;
    // The rigging, behind everything.
    if (!cheap) [loop] for (uint i = 0; i < 12; i++)
        if (seg(l, STAYS[i].xy, STAYS[i].zw) < e * 0.55) col = float4(C_LINE, 1);
    // The masts, lit from the right (the moon).
    [unroll] for (uint m = 0; m < 3; m++) {
        float3 ms = MASTS[m];
        float w = max(0.0085 - 0.005 * l.y / ms.y, 0.0035);
        if (abs(l.x - ms.x) < w && l.y > 0 && l.y < ms.y + 0.012) col = float4(l.x - ms.x > w * 0.1 ? C_WOOD : C_HULL1, 1);
        if (length(l - float2(ms.x, ms.y + 0.014)) < 0.009) col = float4(C_WOOD, 1);
    }
    // The square sails: main, then fore in front, and the mizzen topsail.
    float s = -1, bm = Belly[1], bf = Belly[0];
    [unroll] for (uint k = 0; k < 4; k++) {
        float a = square(l, -0.02, MAIN[k + 1].x, k == 0 ? MAIN[0].x : MAIN[k].x + 0.012, MAIN[k + 1].y - 0.008, k == 0 ? MAIN[0].y : MAIN[k].y, bm * (1 - 0.15 * k), e, k * 1.7);
        if (a >= 0) s = a;
    }
    [unroll] for (uint f = 0; f < 4; f++) {
        float a = square(l, 0.25, FORE[f + 1].x, f == 0 ? FORE[0].x : FORE[f].x + 0.012, FORE[f + 1].y - 0.008, f == 0 ? FORE[0].y : FORE[f].y, bf * (1 - 0.15 * f), e, f * 2.3 + 0.9);
        if (a >= 0) s = a;
    }
    float a2 = square(l, -0.284, 0.645, 0.535, 0.055, 0.075, Belly[2], e, 4.1);
    if (a2 >= 0) s = a2;
    a2 = spanker(l, Belly[2], e);
    if (a2 >= 0) s = a2;
    // The jibs on the stays to the bowsprit.
    a2 = jib(l, float2(0.258, 0.70), float2(0.80, 0.18), float2(0.45, 0.225), bf, e, 0.3);
    if (a2 >= 0) s = a2;
    a2 = jib(l, float2(0.256, 0.56), float2(0.67, 0.16), float2(0.39, 0.19), bf, e, 2.2);
    if (a2 >= 0) s = a2;
    a2 = jib(l, float2(0.254, 0.42), float2(0.53, 0.14), float2(0.33, 0.165), bf, e, 4.4);
    if (a2 >= 0) s = a2;
    // Canvas by moonlight: four tones, the lightest only where it faces the moon squarely.
    if (s >= 0) col = float4(s < 0.05 ? C_SAIL0 * 0.6 : ramp4(s * (0.75 + 0.25 * MoonLit), need, C_SAIL0 * 0.72, C_SAIL0, C_SAIL1, C_SAIL2), 1);
    if (cheap) {
        if (l.y > -0.14 && l.x < stem(l.y) && l.x > stern_(l.y) && deck(l.x) - l.y >= 0) col = float4(C_HULL0, 1);
        return col;
    }
    // Yards and tops over the sails.
    [unroll] for (uint y = 1; y < 5; y++) {
        float2 fy = FORE[y], my = MAIN[y];
        float tf = 0.0055 * (1 - 0.5 * abs(l.x - 0.25) / fy.y), tm = 0.0055 * (1 - 0.5 * abs(l.x + 0.02) / my.y);
        if (abs(l.y - fy.x) < tf && abs(l.x - 0.25) < fy.y + 0.008) col = float4(l.y > fy.x ? C_WOOD : C_HULL1, 1);
        if (abs(l.y - my.x) < tm && abs(l.x + 0.02) < my.y + 0.008) col = float4(l.y > my.x ? C_WOOD : C_HULL1, 1);
    }
    if (abs(l.y - 0.645) < 0.005 && abs(l.x + 0.284) < 0.066) col = float4(C_WOOD, 1);
    if (abs(l.y - 0.49) < 0.006 && abs(l.x - 0.25) < 0.03) col = float4(C_HULL1, 1);
    if (abs(l.y - 0.52) < 0.006 && abs(l.x + 0.02) < 0.034) col = float4(C_HULL1, 1);
    if (seg(l, float2(-0.284, 0.50), float2(-0.47, 0.585)) < 0.006 || seg(l, float2(-0.284, 0.17), float2(-0.57, 0.19)) < 0.006) col = float4(C_WOOD, 1);
    // The bowsprit.
    if (seg(l, float2(0.42, 0.12), float2(0.87, 0.197)) < 0.0085 - 0.004 * saturate((l.x - 0.5) / 0.37)) col = float4(l.y > 0.12 + (l.x - 0.42) * 0.171 ? C_WOOD : C_HULL1, 1);

    // The hull: a black side with the ochre band and its gun ports, planks, the lit rail.
    if (l.y > -0.14 && l.x < stem(l.y) && l.x > stern_(l.y)) {
        float top = deck(l.x) - l.y;
        if (top >= 0) {
            float3 c;
            if (top < e * 1.1) c = C_RIM;
            else if (top < 0.013) c = C_WOOD;
            else if (top > 0.022 && top < 0.040) {
                bool port = l.x > -0.27 && l.x < 0.37 && frac((l.x + 0.5) / 0.062) > 0.38 && frac((l.x + 0.5) / 0.062) < 0.66 && top > 0.026 && top < 0.036;
                c = port ? C_HULL0 : C_OCHRE;
            } else {
                float shade = 0.62 - top * 4.5 + 0.25 * saturate((l.x - 0.2) / 0.3);
                c = ramp3(shade, need, C_HULL0, C_HULL1, C_HULL2);
                if (frac(top / 0.019) < e / 0.019 && top > 0.04) c = C_HULL0;
            }
            // The stern windows, warm.
            if (l.x < -0.34 && l.x > -0.47 && top > 0.013 && top < 0.028 && frac((l.x + 0.47) / 0.032) < 0.55)
                c = lerp(C_GLOW, C_LAMP, 0.6 + 0.4 * sin(ph(19) + l.x * 40));
            // The stem catches the moon.
            if (l.x > stem(l.y) - e * 1.2 && l.y > 0.0) c = C_RIM;
            col = float4(c, 1);
        }
    }
    float4 fl = flag(l, e, need);
    if (fl.a > 0) col = fl;
    // Lights: the stern lantern, the green one to starboard, the white one at the masthead.
    float flick = 0.8 + 0.1 * sin(ph(23)) * sin(ph(31)) + 0.25 * (Beat.x * Hear);
    if (abs(l.x + 0.52) < 0.0035 && l.y > 0.16 && l.y < 0.19) col = float4(C_WOOD, 1);
    if (all(abs(l - float2(-0.52, 0.198)) < e * 1.05)) col = float4(lerp(C_GLOW, C_LAMP, flick), 1);
    if (all(abs(l - float2(0.20, deck(0.2) + 0.016)) < e * 0.8)) col = float4(STARBOARD, 1);
    if (all(abs(l - float2(0.25, 0.81)) < e * 0.8)) col = float4(FOAM, 1);
    return col;
}

// The glow around the lights (dots over the sky and the water).
float4 halo(float2 l, float need) {
    float flick = 0.8 + 0.1 * sin(ph(23)) * sin(ph(31)) + 0.3 * (Beat.x * Hear);
    float r = length(l - float2(-0.52, 0.198)) / 0.05, g = 0.7 * exp(-r * r) * flick;
    if (g > need * 1.3 + 0.05) return float4(g > 0.45 + need * 0.4 ? C_LAMP : C_GLOW, 1);
    r = length(l - float2(0.20, deck(0.2) + 0.016)) / 0.022;
    if (exp(-r * r) * 0.5 > need + 0.1) return float4(STARBOARD * 0.7, 1);
    r = length(l - float2(0.25, 0.81)) / 0.02;
    if (exp(-r * r) * 0.5 > need + 0.1) return float4(FOAM * 0.7, 1);
    return 0;
}

// --- Gulls, spray, wake, lightning, rain ---
float4 gulls(float2 q, float e) {
    const float4 path[3] = { float4(0.12, -0.37, 0.10, 0.035), float4(-0.36, -0.26, 0.08, 0.04), float4(0.44, -0.10, 0.06, 0.02) };
    const float size[3] = { 1.0, 0.8, 0.55 };
    [unroll] for (uint i = 0; i < 3; i++) {
        float own = i * 2.1 + 0.4;
        float2 c = path[i].xy + path[i].zw * float2(sin(ph(i == 1 ? -1 : 1) + own), sin(ph(2) + own * 2));
        if (!Wide) c.x *= 0.6;
        float2 p = (q - c) / e;
        float S = 7.0 * size[i];
        if (any(abs(p) > S + 2)) continue;
        float glide = smoothstep(-0.3, 0.3, sin(ph(1) + own * 3)), f = lerp(0.35, sin(ph(30) + own), glide);
        float2 el = float2(0.42 * S, -0.30 * S - 0.25 * S * f), tip = float2(S, el.y + 0.45 * S * f + 0.1 * S);
        p.x = abs(p.x);
        if (seg(p, float2(0, 0.3), el) < 0.65 || seg(p, el, tip) < 0.55) {
            float2 m = (q - MoonC.xy) / MoonC.z;
            return float4(dot(m, m) < 1.2 ? C_HULL0 : C_RIM, 1);
        }
    }
    return 0;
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

// Something dropped in the water: where (world x with the way she made, so it drifts astern; world z),
// its age and how hard. The dots draw its rings (`rings`).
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

        // The ship: where she floats, from the water under her stern, middle and bow; a heavy hull follows
        // it late, like a spring with a lot of damping.
        float x = Wide ? -0.16 : -0.05, L = Wide ? 0.55 : 0.45;
        float xs = x - 0.46 * L, xb = x + 0.48 * L;
        float hs = sea_height(xs, ZB), hm = sea_height(x, ZB), hb = sea_height(xb, ZB);
        float heave = (hs + 2 * hm + hb) / 4, pitch = atan2(hb - hs, (xb - xs) * ZB) * 0.85;
        float4 sh = Next[4];
        float yt = WL - heave / ZB;
        if (Frame == 0 || sh.w == 0) sh = float4(x, yt, pitch, L);
        six.y += ((yt - sh.y) * 18 - six.y * 6) * Delta;
        six.z += ((pitch - sh.z) * 14 - six.z * 5) * Delta;
        sh = float4(x, sh.y + six.y * Delta, sh.z + six.z * Delta, L);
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
                    [unroll] for (uint k = 0; k < 4; k++) add_src(lerp(pg, mg, (k + 0.5) / 4), 1.1, push * 0.3, push * 0.12);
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
            // Her bow wave is drawn by the dots (`kelvin`); the stern churns the water and leaves foam in
            // her wake.
            float2 gs = float2(((xs + 0.01) / aw + 0.5) * GW, (WL - HOR) / (0.5 - HOR) * GH + 0.6);
            float spd = vw / 0.186;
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
        // How much cloud is in front of the moon (its road on the water dims).
        MoonC = Wide ? float3(0.36, -0.27, 0.062) : float3(0.17, -0.33, 0.052);
        six.w = 1 - 0.75 * saturate(cloud(MoonC.xy) * 1.5);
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
    // What the dots read: slopes, height, foam.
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

// The water's height under her side at screen x (heights of the art, y down).
float waterline_at(float x) {
    float4 r = ripple(q_to_g(float2(x, WL)));
    return WL - (sea_height(x, ZB) + r.z * 0.004 * RIPPLE) / ZB;
}
// From the screen to her own units.
float2 to_ship(float2 q) {
    float2 d = q - Ship.xy;
    d.y = -d.y;
    float cs = cos(Ship.z), sn = sin(Ship.z);
    return float2(d.x * cs + d.y * sn, -d.x * sn + d.y * cs) / Ship.w;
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
    // The sails breathe: two slow swells of wind, what the keys add, and a gust when a command fails.
    float puff = 0.5 + 0.3 * sin(Time * 0.63) + 0.2 * sin(Time * 1.71 + 1) * sin(Time * 0.37);
    [unroll] for (uint m = 0; m < 3; m++) Belly[m] = saturate(0.42 + 0.22 * puff + 0.1 * sin(Time * 0.9 + m * 0.8) + 0.45 * Wind + 0.35 * Gust - Ship.z * 2);
    MoonC = Wide ? float3(0.36, -0.27, 0.062) : float3(0.17, -0.33, 0.052);
    MoonLit = (0.35 + 0.65 * Clock.w) * (1 - 0.45 * saturate(squall * 1.5));
    MoonClear = State[6].w;

    float4 under = px.x < h.x + Cell.x ? term(float2(h.x + 2.5 * Cell.x, px.y)) : term(px);
    float z = max(1, round(DOT * Scale)), e = z / h.w;
    float2 dot_ = floor((px - h.xy) / z), q = ((dot_ + 0.5) * z - h.zw / 2) / h.w;
    float need = bayer(dot_);
    // The edges dissolve.
    float2 edge = min(q + h.zw / h.w / 2, h.zw / h.w / 2 - q);
    float rim = smoothstep(0, 0.09, edge.x) * smoothstep(0, 0.035, edge.y);
    if (hash2(dot_ + 9.1) > rim) return under;

    float2 l = to_ship(q);
    float le = e / Ship.w;
    // Where her stem and stern meet the water; the water there, raised at the stem by her bow wave.
    float xb = Ship.x + 0.48 * Ship.w, xs = Ship.x - 0.46 * Ship.w;
    float spd = State[3].z / 6.2;
    BowX = xb;
    Spd = spd;
    bool near_her = abs(q.x - Ship.x) < Ship.w * 0.75 && q.y > Ship.y - 0.07 && q.y < Ship.y + 0.2;
    float yw = near_her ? waterline_at(q.x) : WL;
    yw -= 0.007 * spd * exp(-pow((q.x - xb + 0.012) / 0.022, 2)) * (0.8 + 0.3 * sin(Time * 2.1));
    float below = q.y - yw;
    float4 col = 0;

    if (q.y < HOR) {
        col = sky(q, dot_, need, squall, e);
        // Lightning, out in the open sea ahead.
        float bx = (State[3].y * 0.5 + 0.5) * (Wide ? 0.27 : 0.16) + (Wide ? 0.25 : 0.16);
        if (squall > 0.45 && frac(squall * 9) > 0.3 && q.y > -0.13) {
            float y0 = -0.13, step_ = (HOR - y0) / 9, k = floor((q.y - y0) / step_), x = bx, xn = bx;
            [loop] for (int j = 0; j <= 9; j++) { x = xn; xn += (hash1(j * 31 + uint(abs(bx) * 1000)) - 0.5) * 0.06; if (j >= k) break; }
            float bolt = lerp(x, xn, frac((q.y - y0) / step_));
            float off = abs(q.x - bolt) / e;
            if (off < 1.2) col = float4(FOAM, 1);
            else if (off < 6 && need < 0.4 * (1 - off / 6)) col = float4(C_RIM, 1);
        }
    } else {
        float depth;
        col = sea(q, e, need, dot_, squall, depth);
        // Her reflection, broken by the waves: dark dots under the hull, grey under the sails.
        if (near_her && below > 0 && below < 0.16 && SeaFoam < need * 0.9 + 0.08) {
            float wob = noise(float2(q.x * 40, q.y * 160 - Time * 2.5)) - 0.5, wob2 = noise(float2(q.x * 9 + 3, q.y * 70 - Time * 1.3)) - 0.5;
            float2 rq = float2(q.x + (wob * 0.016 + wob2 * 0.02) * (0.3 + below * 8), yw - below * 1.15 + wob * 0.014 * (1 + below * 20));
            float4 rb = ship(to_ship(rq), le, need, true);
            if (rb.a > 0 && need < 0.75 * exp(-below / 0.07) * smoothstep(-0.3, 0.1, wob2))
                col = dot(rb.rgb, 1) > 1.2 ? float4(C_WATER, 1) : 0;
        }
        // The lantern on the water, under the stern.
        float lx = Ship.x + (-0.52 * cos(Ship.z)) * Ship.w;
        float spark = hash2(dot_ + floor(Time * 7) * float2(17.3, 5.1));
        if (below > 0 && below < 0.1 && abs(q.x - lx + 0.0025 * sin(q.y * 260 + Time * 2)) < e * 1.2 && spark < 0.55 * exp(-below / 0.05)) col = float4(spark < 0.2 ? C_LAMP : C_GLOW, 1);
        // Her side shades the water right under it.
        if (q.x > xs && q.x < xb && below > 0 && below < 3 * e && need < 0.6) col = 0;
        // Foam where she meets the water, whiter at the stem; the wake astern, a band of broken water
        // that widens and drifts behind her.
        float d = below / e, xw = q.x + Sailed / ZB, foam = 0;
        if (q.x >= xs && q.x < xb + 0.012) {
            float bowk = saturate(1 - (xb - q.x) / 0.06);
            float n = noise(float2(xw * 45, Time * 0.7 + d * 0.15));
            foam = exp(-abs(d - 1.0) / (1.0 + 2 * bowk)) * (0.05 + 0.9 * bowk * (0.5 + 0.5 * spd)) * smoothstep(0.4, 0.8, n + bowk * 0.35) * smoothstep(xb + 0.012, xb - 0.002, q.x);
        } else if (q.x < xs) {
            float s = xs - q.x, w = 2.0 + s / e * 0.05;
            float n = noise(float2(xw * 70, d / w * 2.5)) * 0.65 + noise(float2(xw * 190, d * 0.6 + 7)) * 0.35;
            foam = exp(-pow(max(d, -d * 1.6) / w, 2)) * exp(-s / 0.22) * (0.45 + 0.5 * spd) * smoothstep(0.3, 0.75, n);
        }
        if (foam > need * 0.9 + 0.05) col = float4(foam > 0.55 + need * 0.35 ? FOAM : C_CREST, 1);
    }
    // The glow of her lights.
    float4 glow = halo(l, need);
    if (glow.a > 0 && (col.a == 0 || dot(col.rgb, 1) < 0.8)) col = glow;
    // The ship, over the water behind her and under the water in front.
    float4 sh = ship(l, le, need, false);
    if (sh.a > 0 && (below < 0 || l.y > 0.05)) col = sh;
    // Spray when she dips, from the bow.
    float2 bowp = Ship.xy + float2(0.50 * Ship.w, -0.02 * Ship.w);
    if (all(abs(q - bowp - float2(0.06, -0.06)) < 0.12)) {
        [loop] for (uint k = 0; k < 10; k++) {
            float own = hash1(k * 7 + 3), age = frac(T * 3 / LOOP + 0.72 + own * 0.06) * LOOP / 3;
            if (age > 1.1) continue;
            float2 v = float2(0.03 + 0.07 * hash1(k * 5 + 1), -0.08 - 0.07 * hash1(k * 11 + 2)) * (0.7 + 0.4 * Wind + 0.4 * Gust);
            float2 at = bowp + v * age + float2(0, 0.17 * age * age);
            if (all(abs(q - at) < e * (age < 0.5 ? 1.0 : 0.55))) col = float4(age < 0.7 ? FOAM : C_CREST, 1);
        }
    }
    // Rain: thin streaks slanting with the wind, two depths of them.
    if (squall > 0.08) {
        [unroll] for (uint L = 0; L < 2; L++) {
            float sc = L == 0 ? 1 : 1.6;
            float u = dot_.x / sc + dot_.y / sc * 0.18, c = floor(u / 5);
            float along = frac((dot_.y / sc + Time * 160 / sc + hash1(uint(c + 900 + L * 77)) * 500) / 70);
            if (hash1(uint(c + 4000 + L * 31)) < squall * 0.6 && along < 0.12 && frac(u / 5) < 0.2) col = float4(L == 0 ? C_RIM * 0.8 : C_CLOUD2, 1);
        }
    }
    if (q.y < HOR) { float4 g = gulls(q, e); if (g.a > 0) col = g; }
    return over(col, under);
}
