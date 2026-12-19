// Valley. A floating island in pixel art: a cabin with a water wheel, a river that steps down the hill and
// pours off the edge, autumn trees and pines. scene.png holds the island already lit, one palette index
// per pixel; the shader paints it with the palette of the hour (night, dawn, day, dusk; the PC's clock),
// and moves what should move: the water, the falls, the wheel, the fire, the trees, the smoke, the leaves,
// the clouds and, at night, the fireflies and the stars. src/gen.py makes the images (python -I src/gen.py .)
// and the block between <gen> and </gen>.
//
// It hears: a command that goes well makes a fish leap from the river, one that fails sends a gust through
// the trees, every key shakes a leaf loose, and with music the fireflies blink on the beat.
#ifndef HOUR
#define HOUR -1         // the hour of the light (0..24); -1: the PC's clock
#endif
#ifndef WIND
#define WIND 1          // how much the trees sway
#endif
#ifndef BOB
#define BOB 1           // pixels the island floats up and down
#endif
#ifndef DEMO
#define DEMO 0          // 1: a fish at 2 s and a gust at 6 s, to see them in --check-design
#endif
#ifndef PARCH
#define PARCH float3(0.92, 0.86, 0.72)
#endif
#ifndef EMBER
#define EMBER float3(0.90, 0.54, 0.25)
#endif
#ifndef BARK
#define BARK float3(0.38, 0.27, 0.20)
#endif
#ifndef DIMC
#define DIMC float3(0.60, 0.56, 0.53)
#endif
#ifndef RIVER
#define RIVER float3(0.49, 0.72, 0.79)
#endif

// Before Etherm 0.12 there is no sound: silence.
#ifndef ETHERM_AUDIO
static const float4 Audio = 0, Beat = float4(0, 99, 0, 0);
float spectrum_at(float t) { return 0; }
float wave_at(float t) { return 0; }
#endif
// It only listens in the tab you are in, with this on screen.
static float Hear;

// <gen>
#define M_GRASS 0
#define M_DIRT 1
#define M_ROCK 2
#define M_UNDER 3
#define M_WATER 4
#define M_PINE 5
#define M_ORANGE 6
#define M_RED 7
#define M_YELLOW 8
#define M_GREEN 9
#define M_WOOD 10
#define M_ROOF 11
#define M_GLASS 12
#define M_PUMPKIN 13
#define M_FOAM 14
#define M_MOSS 15
#define M_CLOUD 16
#define M_SMOKE 17
#define CANOPIES 8
static const float4 CANOPY[CANOPIES] = { float4(168.5, 81.5, 15.0, 12.5), float4(157.2, 98.0, 13.0, 10.5), float4(89.9, 68.4, 12.5, 11.0), float4(152.9, 115.2, 13.0, 13.0), float4(54.8, 96.7, 12.5, 9.5), float4(188.3, 110.4, 10.0, 9.0), float4(55.7, 113.6, 11.0, 9.0), float4(124.6, 117.7, 8.5, 8.0) };
static const uint CANOPY_MAT[CANOPIES] = { 6, 7, 8, 9, 9, 8, 6, 6 };
static const float2 CHIMNEY = float2(93.2, 83.8);
static const float2 LANTERN = float2(82.3, 106.2);
static const float2 CAMP = float2(148.3, 140.9);
static const float2 FALL_FOOT = float2(122.9, 275.9);
static const float2 FALL_TOP = float2(120.9, 156.9);
#define SPOTS 8
static const float2 SPOT[SPOTS] = { float2(125.2, 72.6), float2(125.9, 82.3), float2(129.2, 90.9), float2(132.1, 99.3), float2(114.0, 121.4), float2(107.0, 124.9), float2(100.2, 128.6), float2(97.1, 135.6) };
static const float4 ISLAND = float4(27, 22, 210, 199);
#define ART float2(256, 200)
static const uint FONT[42] = { 0, 31599, 11415, 25255, 25230, 23497, 31118, 14831, 29330, 31727, 31694, 11245, 27566, 14627, 27502, 31143, 31140, 14699, 23533, 29847, 4714, 23469, 18727, 24557, 27501, 11114, 27556, 11123, 27565, 14478, 29842, 23407, 23402, 23549, 23213, 23186, 29351, 1040, 2, 20, 448, 9216 };
#define WORDS 24
static const uint PHASE[192] = { 14, 15, 15, 26, 0, 24, 19, 17, 18, 30, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 16, 19, 28, 29, 30, 0, 22, 19, 17, 18, 30, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 23, 25, 28, 24, 19, 24, 17, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 23, 19, 14, 14, 11, 35, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 11, 16, 30, 15, 28, 24, 25, 25, 24, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 17, 25, 22, 14, 15, 24, 0, 18, 25, 31, 28, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 14, 31, 29, 21, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 24, 19, 17, 18, 30, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 };
static const uint NOTE[192] = { 30, 18, 15, 0, 32, 11, 22, 22, 15, 35, 0, 29, 22, 15, 15, 26, 29, 0, 0, 0, 0, 0, 0, 0, 23, 19, 29, 30, 0, 25, 24, 0, 30, 18, 15, 0, 33, 11, 30, 15, 28, 0, 0, 0, 0, 0, 0, 0, 29, 23, 25, 21, 15, 0, 16, 28, 25, 23, 0, 30, 18, 15, 0, 13, 18, 19, 23, 24, 15, 35, 0, 0, 29, 31, 24, 0, 18, 19, 17, 18, 39, 0, 28, 19, 32, 15, 28, 0, 12, 28, 19, 17, 18, 30, 0, 0, 22, 15, 11, 32, 15, 29, 0, 25, 24, 0, 30, 18, 15, 0, 33, 19, 24, 14, 0, 0, 0, 0, 0, 0, 22, 25, 24, 17, 0, 29, 18, 11, 14, 25, 33, 29, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 22, 11, 24, 30, 15, 28, 24, 29, 0, 22, 19, 30, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 16, 19, 28, 15, 16, 22, 19, 15, 29, 0, 11, 12, 25, 31, 30, 0, 0, 0, 0, 0, 0, 0, 0, 0 };
static const uint HEADS[36] = { 18, 25, 23, 15, 29, 30, 15, 11, 14, 0, 0, 0, 30, 18, 15, 0, 22, 11, 24, 14, 0, 0, 0, 0, 24, 25, 30, 15, 29, 0, 0, 0, 0, 0, 0, 0 };
static const uint ICON[3] = { 4685130, 4657631, 3390352 };
static const uint HEAD_LEN[3] = { 9, 8, 5 };
// </gen>

#define AIR 0
#define SOLID 1
#define LEAF 2
#define WATER 3
#define FALL 4
#define WINDOW 5
#define WHEEL_IN 6
#define WHEEL_RIM 7
#define LAMP 8
#define FIRE 9
#define TYPED 12
#define CENTER_X 119.0  // the middle of the island, in pixels of the drawing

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

// State[0], [1]: where it is, the cell. [2]: KeyTime before, commands before, when the fish leapt, from where.
// [3]: when the gust came, keys seen. [4..]: the leaves that keys shook loose: canopy, chance, when, 1.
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
    if (Frame == 0) { a = float4(KeyTime, Shell.w, -99, 0); b = float4(-99, 0, 0, 0); }
    if (KeyTime < a.x && Frame > 0 && H.z > 0) {
        uint n = uint(b.y);
        Next[4 + n % TYPED] = float4(min(floor(hash1(Frame * 3 + n) * CANOPIES), CANOPIES - 1), hash1(Frame * 7 + n * 5 + 1), Time, 1);
        b.y = n + 1;
    }
    if (Shell.w != a.y && Frame > 0) {
        if (Shell.z == 0) { a.z = Time; a.w = min(floor(hash1(Frame * 13 + 5) * SPOTS), SPOTS - 1); }
        else b.x = Time;
    }
    a.xy = float2(KeyTime, Shell.w);
    Next[2] = a;
    Next[3] = b;
}

// ---------------------------------------------------------------- the hour
static uint Row0, Row1;     // rows of the palette: 0 night, 1 dawn, 2 day, 3 dusk
static float Mix, Night, Dawn;
float hour_() { return HOUR >= 0 ? HOUR : Clock.x + Clock.y / 60 + Clock.z / 3600; }
void light(float h) {
    Row0 = 0; Row1 = 0; Mix = 0;
    if (h >= 5 && h < 6.5) { Row0 = 0; Row1 = 1; Mix = (h - 5) / 1.5; }
    else if (h >= 6.5 && h < 8) { Row0 = 1; Row1 = 2; Mix = (h - 6.5) / 1.5; }
    else if (h >= 8 && h < 17) { Row0 = 2; Row1 = 2; }
    else if (h >= 17 && h < 18.5) { Row0 = 2; Row1 = 3; Mix = (h - 17) / 1.5; }
    else if (h >= 18.5 && h < 20) { Row0 = 3; Row1 = 0; Mix = (h - 18.5) / 1.5; }
    Night = h < 5 || h >= 20 ? 1 : h < 6.5 ? 1 - (h - 5) / 1.5 : h >= 18.5 ? (h - 18.5) / 1.5 : 0;
    Dawn = saturate(1 - abs(h - 6.6) / 1.6);
}
float3 pal(uint i) {
    return lerp(Images.Load(int4(i, Row0, 3, 0)).rgb, Images.Load(int4(i, Row1, 3, 0)).rgb, Mix);
}
// bayer() con coordenadas que pueden ser negativas.
float dith(int2 a) { return bayer(float2(a + 4096)); }
uint4 raw(uint img, int2 a) { return uint4(round(image_at(img, float2(a) + 0.5) * 255)); }

// ---------------------------------------------------------------- the wind
static float Gust;
float sway(uint tree) {
    float ph = hash1(tree * 97 + 3) * 6.283, t = Time;
    float s = WIND * (0.8 * sin(t * 1.05 + ph) + 0.45 * sin(t * 0.41 + ph * 1.7)) + Audio.y * Hear * 0.6 * sin(t * 2.3 + ph);
    return s + Gust * (1.4 + 0.8 * sin(t * 6 + ph));
}
int shift(uint tree, float f) { return clamp(int(round(sway(tree) * f)), -2, 2); }

// ---------------------------------------------------------------- the sky
// A cloud of round lumps with a flat belly: 0 nothing, 2 shade, 3 body, 4 lit.
bool lumps(float2 p, float k) {
    float2 c[5] = { float2(0, 0), float2(7, 1), float2(-7, 2), float2(3, -4), float2(-3, -3) };
    float r[5] = { 6, 5, 4.5, 5, 4 };
    if (p.y > 3.2 * k) return false;
    [unroll] for (uint i = 0; i < 5; i++) if (length(p - c[i] * k) < r[i] * k) return true;
    return false;
}
uint cloud(float2 p, float k) {
    if (abs(p.x) > 14 * k || abs(p.y) > 10 * k || !lumps(p, k)) return 0;
    if (!lumps(p - float2(-1, -2), k)) return 4;
    if (p.y > 1.2 * k && lumps(p + float2(0, 2), k) == false) return 2;
    return p.y > 1.6 * k ? 2 : 3;
}
// Clouds that drift across what is seen (x from `Span.x` to `Span.y`); near the edges they fade in a
// pattern of dots. `front`: the low ones that pass in front of the island.
static float2 Span;
uint clouds(int2 a, bool front) {
    float2 p = float2(a) + 0.5;
    uint got = 0;
    float wide = Span.y - Span.x;
    [loop] for (uint i = 0; i < (front ? 2u : 5u); i++) {
        float own = hash1(i * 7 + (front ? 51 : 1)), k = front ? 1.25 + own * 0.4 : 0.75 + own * 0.7;
        float speed = front ? 2.2 + own : 0.9 + own * 1.4, run = wide + 70;
        float x = Span.x - 35 + frac((Time * speed + own * 977) / run) * run;
        float y = front ? 181 + i * 9 : 20 + i * 25 + own * 10;
        uint c = cloud(floor(p - float2(floor(x), y)) + 0.5, k);
        float show = saturate(min(x - Span.x, Span.y - x) / 22);
        if (c > 0 && dith(a) < show) got = c;
    }
    return got;
}
float3 star(int2 a) {
    float2 g = float2(a);
    float h = hash2(g + 0.5);
    if (h > 0.0075) return 0;
    float own = hash2(g + 31.7), tw = 0.55 + 0.45 * sin(Time * (0.8 + 2.4 * own) + own * 50);
    return (own < 0.2 ? float3(1, 0.9, 0.75) : float3(0.85, 0.9, 1)) * tw;
}
// The sun or the moon on their arc. alpha 0: not there.
float4 orb(int2 a, float h) {
    bool sun = h >= 5.5 && h < 19.5;
    float th = sun ? PI * (h - 5.5) / 14 : PI * frac((h - 19.5 + (h < 5.5 ? 24 : 0)) / 10), r = sun ? 7.5 : 6.5;
    float2 c = floor(float2(128 - 112 * cos(th), 112 - 92 * pow(sin(th), 0.8))) + 0.5, p = float2(a) + 0.5 - c;
    float d = length(p);
    if (sun) {
        if (d < r - 1.5) return float4(1, 0.94, 0.70, 1);
        if (d < r) return float4(1, 0.80, 0.40, 1);
        // Un halo de puntos.
        if (d < r + 4 && dith(a) < 0.25 * (1 - (d - r) / 4)) return float4(1, 0.85, 0.5, 1);
        return 0;
    }
    if (d >= r) return d < r + 3 && dith(a) < 0.18 * (1 - (d - r) / 3) * Night ? float4(0.75, 0.8, 0.95, 1) : 0;
    // La parte en sombra tapa las estrellas; la luz depende de la fase.
    float lit = Clock.w;
    bool dark = length(p - float2(-2 * r * lit, -1)) < r && lit < 0.98;
    if (dark) return float4(0.09, 0.1, 0.17, 1);
    bool crater = hash2(floor(p / 2) + 7.7) < 0.22;
    return float4(crater ? float3(0.72, 0.77, 0.86) : float3(0.9, 0.93, 0.97), 1);
}

// ---------------------------------------------------------------- things that move on the island
static const float3 FLAME[4] = { float3(1.0, 0.95, 0.70), float3(1.0, 0.78, 0.30), float3(0.95, 0.47, 0.17), float3(0.70, 0.24, 0.12) };
float4 smoke(int2 s) {
    float2 p = float2(s) + 0.5;
    if (p.y > CHIMNEY.y + 2 || p.y < CHIMNEY.y - 40 || p.x < CHIMNEY.x - 6 || p.x > CHIMNEY.x + 34) return 0;
    float4 got = 0;
    [loop] for (uint i = 0; i < 10; i++) {
        float age = frac(Time / 9 + i / 10.0), own = hash1(i * 5 + 3);
        // Sube y el viento la lleva a la derecha, cada vez mas.
        float2 c = floor(CHIMNEY + float2(age * age * 26 + sin(age * 6 + own * 9) * 1.2, -1.5 - age * 30)) + 0.5;
        float r = 1.1 + age * 2.6, d = length(p - c);
        // Al final se deshace de a pixeles.
        if (d < r && hash2(floor(p) + floor(Time / 9 + i / 10.0) * 7.3 + i) > (age - 0.55) * 2.4) {
            uint tone = d > r - 1.1 && (p.y - c.y) > -0.3 ? 2 : (p.x - c.x) < 0 && (p.y - c.y) < 0 ? 4 : 3;
            got = float4(pal(M_SMOKE * 8 + tone), 1);
        }
    }
    return got;
}
// A leaf that falls from canopy `k`. `age` in seconds.
float4 leaf(int2 s, uint k, float rnd, float age, float push) {
    if (age < 0 || age > 4.2) return 0;
    float4 c = CANOPY[k];
    float2 start = c.xy + float2((rnd - 0.5) * c.z * 1.5, (hash1(uint(rnd * 9e4)) - 0.2) * c.w);
    float2 at = floor(start + float2(sin(age * 2.4 + rnd * 9) * 2.6 + age * (1.5 + push * 9), age * (7.5 + push * 2))) + 0.5;
    int2 o = s - int2(floor(at));
    uint f = uint(age * 5 + rnd * 4) % 4;
    bool on = all(o == 0) || (f == 0 && o.x == 1 && o.y == 0) || (f == 2 && o.x == 0 && o.y == 1);
    return on ? float4(pal(CANOPY_MAT[k] * 8 + (f < 2 ? 4 : 3)), 1) : 0;
}
float4 leaves(int2 s) {
    if (s.x < ISLAND.x - 30 || s.x > ISLAND.z + 40 || s.y < ISLAND.y || s.y > ISLAND.w) return 0;
    float4 got = 0;
    [loop] for (uint i = 0; i < 9; i++) {
        float own = hash1(i * 31 + 7), period = 5.5 + own * 5, n = floor((Time + own * 40) / period);
        float age = (Time + own * 40) - n * period;
        float4 l = leaf(s, i % CANOPIES, hash1(i * 131 + uint(n) * 17), age, 0);
        if (l.a > 0) got = l;
    }
    [loop] for (uint j = 0; j < TYPED; j++) {
        float4 t = State[4 + j];
        if (t.w == 0) continue;
        float4 l = leaf(s, uint(t.x), t.y, Time - t.z, 0.35);
        if (l.a > 0) got = l;
    }
    float g = Time - (DEMO ? 6 : State[3].x);
    if (g < 6) [loop] for (uint m = 0; m < 16; m++) {
        float4 l = leaf(s, m % CANOPIES, hash1(m * 71 + 3), g - m * 0.12, 1);
        if (l.a > 0) got = l;
    }
    return got;
}
float4 fireflies(int2 s) {
    if (Night <= 0.05) return 0;
    float2 p = float2(s) + 0.5;
    float4 got = 0;
    [loop] for (uint i = 0; i < 18; i++) {
        float h1 = hash1(i * 11 + 1), h2 = hash1(i * 11 + 2), h3 = hash1(i * 11 + 3), h4 = hash1(i * 11 + 4);
        float2 base = (i % 2) != 0 ? SPOT[i % SPOTS] : CANOPY[i % CANOPIES].xy + float2(0, CANOPY[i % CANOPIES].w);
        base += float2(h1 - 0.5, h2 - 0.5) * float2(30, 14);
        float2 at = floor(base + float2(sin(Time * (0.25 + 0.2 * h3) + h1 * 40) * 8, sin(Time * (0.21 + 0.15 * h4) + h2 * 40) * 4)) + 0.5;
        float2 o = abs(p - at);
        if (o.x > 1.5 || o.y > 1.5) continue;
        float b = saturate(sin(Time * (0.9 + h4) + h3 * 50) * 1.6 - 0.3) + Beat.x * Hear * 0.8;
        b *= Night;
        if (o.x + o.y < 0.5 && b > 0.1) got = float4(b > 0.5 ? float3(0.97, 1, 0.75) : float3(0.75, 0.85, 0.35), 1);
        else if (o.x + o.y < 1.5 && b > 0.55) got = max(got, float4(0.55, 0.7, 0.22, 1));
    }
    return got;
}
// The fish that leaps when a command goes well, and its splashes.
float4 fish(int2 s) {
    float u = Time - (DEMO ? 2 : State[2].z);
    if (u < 0 || u > 1.6) return 0;
    float2 spot = SPOT[DEMO ? 2 : uint(State[2].w)], p = float2(s) + 0.5;
    if (abs(p.x - spot.x) > 12 || p.y < spot.y - 14 || p.y > spot.y + 4) return 0;
    float k = saturate((u - 0.1) / 0.85);
    float2 at = spot + float2(lerp(-5, 5, k), -sin(k * PI) * 13), dir = normalize(float2(10, -cos(k * PI) * 13 * PI) + 1e-4);
    if (u > 0.1 && u < 0.95) {
        // Una carpa: cabeza blanca, lomo naranja, cola oscura; dos pixeles de alto en el medio.
        float2 side = float2(-dir.y, dir.x) * (dir.x >= 0 ? 1 : -1);
        [unroll] for (int i = 0; i < 6; i++) {
            float2 q = at - dir * i * 0.85;
            bool on = all(int2(floor(q)) == s) || (i >= 1 && i <= 3 && all(int2(floor(q - side)) == s));
            if (on) return float4(i == 0 ? float3(0.96, 0.94, 0.9) : i >= 4 ? float3(0.62, 0.24, 0.14) : (i == 2 ? float3(0.98, 0.62, 0.25) : float3(0.94, 0.47, 0.2)), 1);
        }
    }
    // Las salpicaduras: un anillo al salir y otro al caer.
    [unroll] for (int j = 0; j < 2; j++) {
        float since = u - (j == 0 ? 0.05 : 0.95);
        if (since < 0 || since > 0.6) continue;
        float2 c = spot + float2(j == 0 ? -5 : 5, 0), q = (p - c) * float2(1, 2);
        float r = 1 + since * 9;
        if (abs(length(q) - r) < 0.7 && hash2(float2(s) + floor(since * 10)) < 0.7) return float4(pal(M_FOAM * 8 + 4), 1);
        if (since < 0.3 && abs(p.x - c.x) < 2 && p.y < c.y && p.y > c.y - (1 - since / 0.3) * 4 && hash2(float2(s)) < 0.6) return float4(pal(M_FOAM * 8 + 3), 1);
    }
    return 0;
}
float4 embers(int2 s) {
    float2 p = float2(s) + 0.5;
    if (abs(p.x - CAMP.x) > 10 || p.y > CAMP.y || p.y < CAMP.y - 30) return 0;
    [loop] for (uint i = 0; i < 6; i++) {
        float age = frac(Time / 2.6 + i / 6.0), own = hash1(i * 19 + uint(Time / 2.6 + i / 6.0) * 3);
        float2 at = floor(CAMP + float2((own - 0.5) * 4 + sin(age * 7 + own * 20) * 1.5, -2 - age * 24)) + 0.5;
        if (all(abs(p - at) < 0.5) && age < 0.85) return float4(age < 0.4 ? FLAME[1] : FLAME[2], 1);
    }
    return 0;
}

// Warm light around the fire and the lantern at night, in dots.
float warmth(int2 s) {
    float2 p = float2(s) + 0.5, q = (p - CAMP) * float2(1, 1.8), l = (p - LANTERN) * float2(1, 1.8);
    float flick = 0.9 + 0.1 * sin(Time * 9) * sin(Time * 5.3);
    float g = max(saturate(1 - length(q) / (22 * flick)), saturate(1 - length(l) / 12) * 0.9);
    return g * g * Night;
}

// ---------------------------------------------------------------- the island
float4 island(int2 a) {
    int bob = int(floor(BOB * (0.5 + 0.5 * sin(Time * 0.55)) + 0.5));
    int2 s = a - int2(0, bob);
    float4 col = 0;
    float t = Time;
    if (s.x >= ISLAND.x - 2 && s.x <= ISLAND.z + 2 && s.y >= ISLAND.y - 2 && s.y <= ISLAND.w) {
        uint4 c0 = raw(0, s);
        uint kind = c0.g, idx = c0.r, par = c0.b;
        // Las copas se mecen: cada fila de una copa se corre segun su altura.
        bool found = false;
        uint best = 0;
        float bestNear = -1;
        [unroll] for (int o = -2; o <= 2; o++) {
            uint4 cq = o == 0 ? c0 : raw(0, s + int2(o, 0));
            if (cq.g != LEAF) continue;
            uint4 dq = raw(2, s + int2(o, 0));
            if (o + shift(cq.b, dq.b / 255.0) != 0) continue;
            float nq = dq.r * 256 + dq.g;
            if (nq > bestNear) { bestNear = nq; best = cq.r; found = true; }
        }
        uint4 d0 = raw(2, s);
        bool hidden = kind == LEAF || kind == WHEEL_IN || kind == FIRE || kind == FALL;
        uint4 c1 = hidden ? raw(1, s) : c0;
        if (found && (kind == LEAF || bestNear > d0.r * 256 + d0.g)) { kind = LEAF; idx = best; }
        else if (kind == LEAF) { kind = c1.g; idx = c1.r; par = c1.b; }
        float lit = 0;

        if (kind == WATER) {
            uint baked = idx % 8;
            float n = noise(float2(par * 0.34 - t * 1.7, (s.x * 0.5 + s.y) * 0.21));
            int tone = n > 0.7 ? 3 : n < 0.3 ? 1 : 2;
            if (baked < 2) tone -= 1;
            // Destellos: el sol de dia, la luna de noche, y mas con los agudos.
            float glint = hash2(float2(s) * 1.3 + floor(t * 2.2 + hash2(float2(s)) * 9) * 17.1);
            if (glint < 0.012 * (1 - Night * 0.6) + Audio.w * Hear * 0.02) tone = 4;
            idx = M_WATER * 8 + max(tone, 0);
            col = float4(tone == 4 ? pal(M_FOAM * 8 + 4) : pal(idx), 1);
            // Al amanecer, bruma sobre el agua.
            if (Dawn > 0 && noise(float2(s.x * 0.12 + t * 0.35, s.y * 0.3)) > 0.45 && dith(s) < Dawn * 0.6) col.rgb = pal(M_CLOUD * 8 + 3);
        } else if (kind == FALL) {
            float v = par;
            bool big = v > 20 || s.y > FALL_TOP.y;
            float n = noise(float2(s.x * 0.6, (v - t * (big ? 36 : 22)) * 0.11));
            uint tone = n > 0.62 ? 4 : n > 0.38 ? 3 : 2;
            float gone = big ? saturate((v - 22) / 40 + (hash2(float2(s.x, 3)) - 0.5) * 0.5) : 0;
            if (dith(s) < gone) { kind = c1.g; idx = c1.r; col = c1.g == AIR ? 0 : float4(pal(idx), 1); }
            else col = float4(pal(M_FOAM * 8 + tone), 1);
        } else if (kind == WHEEL_IN || kind == WHEEL_RIM) {
            float ang = par / 255.0;
            // Por dentro oscura, con rayos claros; el aro con paletas que se alternan.
            if (kind == WHEEL_IN) col = float4(pal(M_WOOD * 8 + (frac(ang * 6 - t * 0.11) < 0.17 ? 4 : 1)), 1);
            else col = float4(pal(M_WOOD * 8 + (frac(ang * 12 - t * 0.22) < 0.5 ? 4 : 2)), 1);
        } else if (kind == FIRE) {
            float hf = par / 255.0, n = noise(float2(s.x * 0.9, s.y * 0.7 + t * 7.5));
            if (n > hf * 0.8 + 0.12 + 0.06 * sin(t * 13)) col = float4(FLAME[min(uint(hf * 3.5 + (1 - n) * 0.8), 3)], 1);
            else col = c1.g == AIR ? 0 : float4(pal(c1.r), 1);
        } else if (kind == WINDOW) {
            float fl = noise(float2(t * 2.5, s.x * 0.2));
            col = float4(pal(idx % 8 >= 3 && fl > 0.7 && Night > 0.5 ? idx + 1 : idx), 1);
        } else if (kind == LAMP) {
            col = float4(Night > 0.2 ? FLAME[0] : pal(idx), 1);
        } else if (kind != AIR) {
            col = float4(pal(idx), 1);
        }
        // La luz calida, en puntos.
        if (col.a > 0 && kind != FIRE && kind != LAMP && dith(s) < warmth(s) * 1.25)
            col.rgb = min(col.rgb * float3(1.75, 1.3, 0.85) + float3(0.05, 0.02, 0), 1);
    }
    float4 p = smoke(s);
    if (p.a > 0) col = p;
    p = embers(s);
    if (p.a > 0) col = p;
    p = leaves(s);
    if (p.a > 0) col = p;
    p = fish(s);
    if (p.a > 0) col = p;
    p = fireflies(s);
    if (p.a > 0) col = p;
    return col;
}

// ---------------------------------------------------------------- the journal's headings
uint text_bit(uint code, int2 g) { return all(g >= 0) && g.x < 3 && g.y < 5 ? (FONT[code] >> (14 - g.y * 3 - g.x)) & 1 : 0; }
// Is pixel `o` (from the corner of the text, in font pixels of `z` screen pixels) on a letter of `codes`?
#define LETTER(o, z, code_of) text_bit(code_of(uint(floor(o.x / z)) / 4), int2(floor(o / z)) - int2((uint(floor(o.x / z)) / 4) * 4, 0))
static uint Ph;
uint phase_code(uint i) { return i < WORDS ? PHASE[Ph * WORDS + i] : 0; }
uint note_code(uint i) { return i < WORDS ? NOTE[Ph * WORDS + i] : 0; }
static uint Hd;
uint head_code(uint i) { return i < 12 ? HEADS[Hd * 12 + i] : 0; }
static uint Hh, Mm;
uint clock_code(uint i) {
    if (i == 2) return frac(Time) < 0.6 ? 37 : 0;
    uint v = i < 2 ? Hh : Mm, d = (i % 3 == 0) ? v / 10 : v % 10;
    return i > 4 ? 0 : 1 + d;
}

float4 panel(float2 px) {
    if (H.z == 0) return 0;
    float2 at = H.xy + float2(Wide ? 110 : 68, 0) * Cell;
    float2 o = px - at;
    if (any(o < 0) || o.x > 50 * Cell.x || o.y > 30 * Cell.y) return 0;
    float h = hour_();
    float fz = max(1, floor(Cell.y / 5)), big = fz * 3;
    // El reloj: dos filas de tono, y la sombra corrida un pixel de la letra.
    float2 c = o - float2(0, Cell.y * 1);
    if (c.y >= 0 && c.y < 6 * big && c.x < 26 * big) {
        Hh = uint(Clock.x); Mm = uint(Clock.y);
        if (LETTER(c, big, clock_code)) return float4(floor(c.y / big) < 2 ? PARCH : PARCH * 0.82, 1);
        float2 sh = c - fz;
        if (all(sh >= 0) && LETTER(sh, big, clock_code)) return float4(BARK, 1);
        // El sol o la luna, al lado.
        float2 q = floor((c - float2(20.5 * big, 0.6 * big)) / fz) - 5.5;
        float d = length(q);
        bool sun = h >= 5.5 && h < 19.5;
        if (sun && d < 4) return float4(d < 2.6 ? float3(1, 0.93, 0.66) : float3(1, 0.76, 0.36), 1);
        if (sun && d < 6.5 && d > 5 && frac(atan2(q.y, q.x) / (2 * PI) * 8 + 0.06) < 0.25) return float4(1, 0.76, 0.36, 1);
        if (!sun && d < 4.6 && length(q - float2(-2.2, -1.2)) > 3.8) return float4(0.86, 0.9, 0.97, 1);
        return 0;
    }
    // La hora del dia y lo que pasa en el valle.
    Ph = h < 4.5 ? 0 : h < 6.5 ? 1 : h < 11 ? 2 : h < 13.5 ? 3 : h < 17 ? 4 : h < 18.7 ? 5 : h < 20.3 ? 6 : 7;
    float pad = floor((Cell.y - 5 * fz) / 2);
    float2 w = o - float2(0, Cell.y * 5 + pad);
    if (w.y >= 0 && w.y < 5 * fz && LETTER(w, fz, phase_code)) return float4(Night > 0.5 ? RIVER : EMBER, 1);
    w = o - float2(0, Cell.y * 6 + pad);
    if (w.y >= 0 && w.y < 5 * fz && LETTER(w, fz, note_code)) return float4(DIMC, 1);
    // Los titulos: un icono, el nombre y una linea de puntos.
    const uint rows[3] = { 12, 19, 26 };
    [unroll] for (uint k = 0; k < 3; k++) {
        float2 e = o - float2(0, Cell.y * rows[k] + pad);
        if (e.y < 0 || e.y >= 5 * fz) continue;
        int2 g = int2(floor(e / fz));
        if (g.x < 5) return (ICON[k] >> (24 - g.y * 5 - g.x)) & 1 ? float4(k == 1 ? float3(0.55, 0.67, 0.36) : EMBER, 1) : 0;
        Hd = k;
        float2 tx = e - float2(7 * fz, 0);
        if (tx.x >= 0 && tx.x < 48 * fz && LETTER(tx, fz, head_code)) return float4(PARCH, 1);
        float end = 7 * fz + 4 * fz * HEAD_LEN[k] + 2 * fz;
        if (e.x > end && e.x < 48 * Cell.x && g.y == 2 && (g.x % 2) == 0) return float4(BARK, 1);
    }
    return 0;
}

float4 overlay(float2 px) {
    here(State[0], State[1]);
    float4 h = H;
    light(hour_());
    float4 pan = panel(px);
    if (pan.a > 0) return over(pan, term(px));
    if (h.z == 0 || any(px < h.xy) || any(px >= h.xy + h.zw) || px.y < Grid.y || px.y >= Grid.w) return term(px);
    float4 under = px.x < h.x + Cell.x ? term(float2(h.x + 2.5 * Cell.x, px.y)) : term(px);
    float z = max(1, floor(min(h.z / 200, h.w / ART.y)));
    float2 org = float2(h.x + h.z / 2 - CENTER_X * z, h.y + floor((h.w - ART.y * z) / 2));
    int2 a = int2(floor((px - org) / z));
    float t = Time;
    float u = Time - (DEMO ? 6 : State[3].x);
    Gust = u >= 0 && u < 6 ? sin(saturate(u / 0.5) * PI / 2) * exp(-u * 0.7) * 1.2 : 0;

    Span = float2(CENTER_X - h.z / 2 / z, CENTER_X + h.z / 2 / z);
    float4 col = island(a);
    if (col.a == 0) {
        // El cielo.
        float4 o = orb(a, hour_());
        uint c = clouds(a, false);
        float2 e = min(px - h.xy, h.xy + h.zw - px) / z;
        if (c > 0) col = float4(pal(M_CLOUD * 8 + c - 1) * (0.92 - 0.1 * (c == 2)), 1);
        else if (o.a > 0) col = o;
        else if (Night > 0 && min(e.x, e.y) > 3) { float3 s = star(a) * Night; if (any(s > 0.05)) col = float4(s, 1); }
    }
    // Las nubes bajas pasan por delante.
    if (a.y > 165) {
        uint c = clouds(a, true);
        if (c > 0) col = float4(pal(M_CLOUD * 8 + c), 1);
    }
    return over(col, under);
}
