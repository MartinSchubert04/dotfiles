// A Christmas tree made of characters that builds itself, gets its gifts and stays turning in a snowy night.
// Ported, for use on this PC, from https://maxi-andres.github.io/ascii-christmas-tree/ (the scene, its points
// and its colors are that page's). points.png: the 69,666 points of the tree and the gifts (place, moment,
// color, character). scene.png: the mountains, the pines, the snowman and the ground.
//
// Every frame `update` projects every point and keeps the nearest one of each character; `overlay` draws the
// characters, the stars and the snow.
//
// On top of the original: every command that goes well leaves one more gift (6), one that fails makes the
// lights flicker, and with music the lights of each height are a note and the star shines with the beat.
#ifndef SPEED
#define SPEED 1         // of everything: building and turning
#endif
#ifndef SNOW
#define SNOW 1          // how bright the snow is, 0: none
#endif
#ifndef GLOW_
#define GLOW_ 1         // the halo of the lights
#endif

#define POINTS 69666
#define PER_ROW 200
#define COLS 142
#define ROWS 86
#define LAST 11.56479
static const float3 LOW = float3(-2.00405, 0.11624, -1.96200), HIGH = float3(2.11216, 3.76123, 1.97826);
static const uint2 MASK[52] = { uint2(0, 0), uint2(0, 32768), uint2(4096, 1024), uint2(65536, 3), uint2(69632, 35), uint2(87168, 1195), uint2(14336, 112), uint2(97610, 84730), uint2(2641, 141633), uint2(56878, 118973), uint2(21068, 111274), uint2(32768, 83028), uint2(10801, 143697), uint2(47104, 119180), uint2(50734, 119180), uint2(50737, 146349), uint2(55153, 143757), uint2(116270, 143759), uint2(16942, 119172), uint2(82463, 258183), uint2(116273, 143759), uint2(4238, 115745), uint2(83518, 144039), uint2(82447, 246027), uint2(4255, 33825), uint2(10801, 33825), uint2(52782, 119245), uint2(67118, 258113), uint2(82182, 119183), uint2(16912, 258180), uint2(21073, 144038), uint2(58929, 143773), uint2(115246, 127373), uint2(4484, 115745), uint2(69727, 119048), uint2(75970, 17148), uint2(64031, 119048), uint2(2111, 67649), uint2(83502, 119179), uint2(116270, 98827), uint2(50780, 234124), uint2(82463, 135303), uint2(83518, 135303), uint2(50737, 119180), uint2(50737, 35468), uint2(2111, 258113), uint2(50190, 144302), uint2(17732, 0), uint2(2081, 135233), uint2(8720, 8465), uint2(34952, 66576), uint2(4228, 33825) };
static const float3 GIFT_AT[6] = { float3(1.7650, 0.1600, 0.2307), float3(0.8857, 0.1600, 1.5440), float3(-0.7816, 0.1600, 1.6214), float3(-1.6917, 0.1600, 0.3106), float3(-1.1835, 0.1600, -1.3429), float3(0.7791, 0.1600, -1.6227) };
static const float3 GIFT_TIE[6] = { float3(255.0000, 204.0000, 103.0000), float3(249.0000, 241.0000, 216.0000), float3(255.0000, 211.0000, 94.0000), float3(255.0000, 212.0000, 108.0000), float3(255.0000, 224.0000, 125.0000), float3(255.0000, 141.0000, 119.0000) };
static const float GIFT_T[6] = { 9.8000, 10.0900, 10.3800, 10.6700, 10.9600, 11.2500 };

// Before Etherm 0.12 there is no sound: silence.
#ifndef ETHERM_AUDIO
static const float4 Audio = 0, Beat = float4(0, 99, 0, 0);
float spectrum_at(float t) { return 0; }
float wave_at(float t) { return 0; }
#endif
// It only listens in the tab you are in, with this on screen.
static float Hear;

// `n`, said so that the driver cannot unroll the loop: it would spend a minute on it.
uint upto(uint n) { return min(n, uint(Size.x)); }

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
    [loop] for (uint i = id; i < upto(4000) * 3; i += threads) {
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

#define MIDDLE (COLS * 3)
#define WIN 96          // columns the tree can reach
#define HEAD 40         // State[0]: commands seen, gifts earned. [1], [2]: when each fell. [3]: month, day, the hour
                        // before, midnights since. [12], [13]: where it is, a cell. [16..39]: the 12 gifts
#define GLOWS (HEAD + COLS * ROWS)
#define T_GROW 1.25
#define T_LIGHT 6.47
#define T_STAR 11.69
#define T_WORDS 13.72
#define STAR_Y 109.3
#define NEEDLE 0
#define GARLAND 1
#define LIGHT 2
#define BALL 3
#define GIFT 4
#define SEED 5

float el() { return Time * 1.24 * SPEED; }
float smooth(float t) { t = saturate(t); return t * t * (3 - 2 * t); }
float2 turned() { float a = el() * PI / 10; return float2(sin(a), cos(a)); }
// x, y in pixels of the scene, z how near.
float3 project(float3 p, float2 t) {
    float rx = p.x * t.y + p.z * t.x, rz = p.z * t.y - p.x * t.x, y = p.y - 1.85;
    float up = y * 0.9915 - rz * 0.13, near = y * 0.13 + rz * 0.9915, k = 1230 / (10.2 - near);
    return float3(MIDDLE + rx * k, 346 - up * k * 0.95, near);
}
uint3 bytes(uint img, uint2 at) { return uint3(round(Images.Load(int4(at, img, 0)).rgb * 255)); }

float3 gift_at(uint g) {
    float3 c = GIFT_AT[g % 6];
    // Los que se ganan van entre los otros, mas afuera y mas chicos.
    return g < 6 ? c : float3((c.x * 0.87 - c.z * 0.49) * 1.16, c.y * 0.8 + 0.03, (c.x * 0.49 + c.z * 0.87) * 1.16);
}

// Where the point `p` is (a second copy of them, for the gifts that are earned). False: not yet, or not this one.
bool dot_at(uint p, out float3 at, out float age, out uint mat, out uint g, out float frost) {
    bool again = p >= POINTS;
    uint i = again ? p - POINTS : p;
    uint2 tx = uint2(i % PER_ROW * 5, i / PER_ROW);
    uint3 a = bytes(0, tx), b = bytes(0, tx + uint2(1, 0)), c = bytes(0, tx + uint2(2, 0)), e = bytes(0, tx + uint2(4, 0));
    at = LOW + (HIGH - LOW) * float3(a.x * 256 + a.y, a.z * 256 + b.x, b.y * 256 + b.z) / 65535;
    age = el() - (c.x * 256 + c.y) / 65535.0 * LAST;
    mat = e.x;
    frost = e.y / 255.0;
    g = max(e.z, 1) - 1;
    if (again) {
        if (mat != GIFT || Next[16 + (g + 6) * 2].w <= 0) return false;
        age = age - (el() - GIFT_T[g]) + Next[16 + (g + 6) * 2].w;
        at = gift_at(g + 6) + (at - GIFT_AT[g]) * 0.8;
        g += 6;
    }
    if (age < 0.045 || (mat == SEED && el() >= T_GROW + 0.62)) return false;
    if (mat == NEEDLE && age < 0.58) {
        float left = 1 - smooth(age / 0.58);
        at.xz *= 1 - left * 0.22;
        at.y += left * 0.055;
    } else if (mat == GIFT && Next[16 + g * 2].w < 0.77) {
        // Cada regalo se abre de un salto.
        float3 c_ = gift_at(g);
        float4 how = Next[17 + g * 2];
        at = c_ + (at - c_) * how.xyx + float3(0, how.z, 0);
    }
    return true;
}
float flash(float age) { return smooth((age - 0.03) / 0.13) * (1 - smooth((age - 0.25) / 0.54)); }

// The digit written (hidden) in the last row of the splash: 0 to 9 and then month and day, to know the date.
float read(uint slot) {
    uint best = 0;
    float least = 1e6;
    [loop] for (uint v = 0; v < upto(10); v++) {
        float2 one = floor(H.xy + float2(21 + slot, 39) * Cell), two = floor(H.xy + float2(1 + v * 2, 39) * Cell);
        float off = 0;
        [loop] for (uint i = 0; i < upto(400); i++) {
            float2 p = float2(i % 16, i / 16) + 0.5;
            if (p.x < Cell.x && p.y < Cell.y) off += length(term(one + p).rgb - term(two + p).rgb);
        }
        if (off < least) { least = off; best = v; }
    }
    return best;
}
bool written() {
    float some = 0;
    [loop] for (uint i = 0; i < 64; i++) some += ink(H.xy + (float2(1, 39) + (float2(i % 8, i / 8) + 0.5) / 8) * Cell);
    return some > 4;
}

void head() {
    float4 found, a = Next[0], day = Next[3];
    float2 size;
    locate(found, size);
    here(found, float4(size, found.z > 80 * size.x, 0));
    Next[12] = found;
    Next[13] = float4(size, Wide, 0);
    if (Frame > 0 && Shell.w > a.x && Shell.z == 0 && found.z > 0) {
        uint n = uint(a.y) % 6;
        Next[1 + n / 4] = uint4(0, 1, 2, 3) == (n % 4) ? max(el(), GIFT_T[5] + 1) : Next[1 + n / 4];
        a.y++;
    }
    a.x = Shell.w;
    Next[0] = a;
    if (day.x == 0 && found.z > 0 && found.y + 40 * Cell.y <= Grid.w + 1 && written()) day = float4(read(0) * 10 + read(1), read(2) * 10 + read(3), Clock.x, 0);
    if (Clock.x < day.z) day.w++;
    day.z = Clock.x;
    Next[3] = day;
    [loop] for (uint g = 0; g < upto(12); g++) {
        float born = g < 6 ? GIFT_T[g % 6] : Next[1 + (g - 6) / 4][(g - 6) % 4], age = born > 0 ? el() - born : -1;
        float open = smooth(age / 0.38), hop = pow(sin(PI * saturate((age - 0.15) / 0.61)), 2);
        Next[16 + g * 2] = float4(project(gift_at(g), turned()), age);
        Next[17 + g * 2] = float4(0.53 + 0.47 * open + 0.085 * hop, 0.34 + 0.66 * open + 0.12 * hop, 0.085 * hop, smooth((age - 0.045) / 0.16) * (1 - smooth((age - 0.3) / 0.49)));
    }
}

static const uint SAY[15] = { 16, 19, 22, 22, 25, 0, 18, 20, 22, 21, 23, 24, 16, 17, 23 };     // MERRY CHRISTMAS

groupshared uint Nearest[WIN * 76];

// The character of a cell: its color, and which one + 64 * what it hides (1 the stars, 2.. layers of snow).
float4 cell_at(uint2 c, uint key) {
    float t = el(), fade = smooth(t / 1.5), near = -1e6, cell_y = (c.y + 0.5) * 8, x = (c.x + 0.5) * 6 - MIDDLE;
    uint3 s0 = bytes(1, c * uint2(6, 1)), s4 = bytes(1, c * uint2(6, 1) + uint2(4, 0)), s5 = bytes(1, c * uint2(6, 1) + uint2(5, 0));
    uint glyph = s0.y;
    bool plain = true;

    // El piso: la sombra del arbol, la luz calida y lo que reflejan los regalos.
    float phase = (s4.x * 256 + s4.y) / 65535.0 * 2 * PI;
    float shade = (0.96 + 0.09 * sin(phase + t * 0.95)) * (1 - 0.3 * smooth((t - T_GROW) / 3.3) * exp(-(pow(abs(x) / 147, 2) + pow(abs(cell_y - 559) / 22, 2)))) * s4.z / 255.0;
    float warm = smooth((t - T_LIGHT) / 2.6) * (0.92 + 0.08 * sin(t * 2.2)) * exp(-(pow(abs(x) / 159, 2) + pow(abs(cell_y - 573) / 39, 2)));
    float3 col = bytes(1, c * uint2(6, 1) + uint2(3, 0)) * shade + warm * float3(28, 16, 5);
    if (c.y > 44) [loop] for (uint g = 0; g < upto(12); g++) {
        float4 at = Next[16 + g * 2];
        if (at.w <= 0) continue;
        float k = 1 + 0.14 * at.z, contact = smooth(at.w / 0.46), burst = smooth(at.w / 0.22) * (1 - smooth((at.w - 0.23) / 0.57));
        float2 o = float2(x + MIDDLE - at.x, cell_y - at.y) / k;
        col = col * (1 - 0.25 * contact * exp(-(o.x * o.x / 841 + o.y * o.y / 81))) + exp(-(o.x * o.x / 2401 + (o.y - 13) * (o.y - 13) / 324)) * (0.096 * contact * GIFT_TIE[g % 6] + burst * float3(26, 29, 30));
    }
    if (s0.x != 255) { glyph = s0.x; col = bytes(1, c * uint2(6, 1) + uint2(1, 0)) * fade; plain = false; }

    // El arbol y los regalos.
    if (key > 0) {
        uint p = (key & 0x3ffff) - 1, mat, g;
        float3 at;
        float age, frost;
        dot_at(p, at, age, mat, g, frost);
        float2 turn = turned();
        float rx = at.x * turn.y + at.z * turn.x;
        near = project(at, turn).z;
        uint i = p >= POINTS ? p - POINTS : p;
        uint2 tx = uint2(i % PER_ROW * 5, i / PER_ROW);
        uint3 c2 = bytes(0, tx + uint2(2, 0)), c3 = bytes(0, tx + uint2(3, 0));
        col = float3(c2.z, c3.x, c3.y);
        if (p >= POINTS) col = col.gbr;
        glyph = c3.z;
        plain = false;
        // La luz viene de la izquierda.
        float light = clamp(0.85 + near * 0.16, 0.48, 1.19);
        if (mat <= GARLAND || mat == BALL) {
            float side = rx / (1.62 * pow(abs(1 - saturate(at.y / 3.65)), 0.79) * 1.05 + 0.06);
            light *= (1 - smooth(side + 0.1) * (mat == NEEDLE ? 0.62 : 0.42)) * (1 + 0.14 * smooth((-side - 0.25) / 0.7));
        }
        col *= light;
        const float slow[6] = { 0.27, 0.07, 0.07, 0.07, 0.18, 0.125 };
        float seen = smooth(age / slow[min(mat, 5)]);
        // Con musica, cada altura es una nota. Un comando que falla: titilan.
        float bad = Shell.w > 0 && Shell.x == 0 && Shell.z != 0 ? saturate(1 - Shell.y / 1.6) : 0;
        float power = lerp(1, 0.45 + 1.5 * spectrum_at(saturate(at.y / 3.65)), Beat.w * Hear) * (bad > 0 && noise(float2(Time * 14, 3)) < bad * 1.1 ? 0.2 : 1);
        if (mat == NEEDLE) col = lerp(col, float3(232, 255, 242), age < 0.79 ? flash(age) * frost : 0);
        else if (mat <= BALL) {
            col = lerp(col, float3(255, 255, 250), 1 - smooth(age / 0.6));
            if (mat == GARLAND) seen *= (0.93 + 0.14 * exp(-pow(abs(age - 0.48) / 0.3, 2))) * lerp(1, power, 0.6);
            if (mat == LIGHT) seen *= (0.85 + 0.12 * exp(-pow(abs(fmod(max(t - T_LIGHT, 0), 0.58) - 0.12) / 0.085, 2)) + 0.15 * sin(t * 3.7 + i * 0.26)) * power;
        } else if (mat == SEED) seen *= 1 - smooth((age - 0.16) / 0.38);
        else col = lerp(col, float3(238, 248, 255) * float3(1, 1, 1) * (0.8 + 0.2 * pow(sin(i * 1.77), 2)), Next[17 + g * 2].w);
        col *= seen;
    }

    // Los pinos y el muñeco de nieve.
    float prop = (s5.y * 256 + s5.z) / 65535.0 * 16 - 12;
    if (s5.x > 0 && prop >= near) { near = prop; glyph = s0.z; col = bytes(1, c * uint2(6, 1) + uint2(2, 0)) * fade; plain = false; }

    // Las chispas de cada regalo.
    if (plain) [loop] for (uint h = 0; h < upto(12); h++) {
        float age = Next[16 + h * 2].w;
        [branch] if (age > 0.12 && age < 0.73) {
            float go = smooth((age - 0.12) / 0.61), wide = 0.23 + 0.28 * go, glow = smooth((age - 0.12) / 0.11) * (1 - smooth((age - 0.3) / 0.43));
            [loop] for (uint k = 0; k < upto(11); k++) {
                float a = k * 2 * PI / 11 + h * 0.8;
                float3 q = project(gift_at(h) + float3(sin(a) * wide, 0.38 + 0.15 * cos(a * 2) + 0.22 * go, cos(a) * wide), turned());
                if (all(uint2(q.xy / float2(6, 8)) == c)) { glyph = 5; col = float3(174, 207, 221) * glow; plain = false; }
            }
        }
    }

    // La estrella de la punta.
    float age = t - T_STAR;
    float2 v = float2((c.x + 0.42) * 6 - MIDDLE, (c.y + 0.44) * 8 - STAR_Y);
    if (age > 0 && all(abs(v) < 36)) {
        v /= 0.61 + 0.39 * smooth(age / 0.49);
        // Dentro de una estrella de cinco puntas, de radios 33 y 14.
        float a = abs(frac(atan2(v.x, -v.y) / (2 * PI) * 5 + 0.5) - 0.5) * 2 * PI / 5, r = length(v);
        float2 q = r * float2(cos(a), sin(a)), tip = float2(33, 0), dip = 14 * float2(cos(PI / 5), sin(PI / 5)), e = dip - tip;
        if (e.x * (q.y - tip.y) - e.y * (q.x - tip.x) > 0) {
            const uint of[5] = { 5, 5, 4, 7, 9 };
            float w = smooth((age - 0.35) / 0.63), glow = (0.96 - 0.1 * w + 0.065 * sin(t * 3.8 + v.x * 0.1)) * smooth(age / 0.19);
            glyph = of[(c.x + c.y * 3) % 5];
            col = float3(241 + 14 * w, 251 - 33 * w, 255 - 151 * w) * glow;
            plain = false;
            near = 9;
        }
    }

    // MERRY CHRISTMAS
    age = t - T_WORDS;
    int from = COLS / 2 - 15, i = int(c.x) - from;
    if (age > 0 && c.y >= 79 && c.y <= 83 && i >= -3 && i < 33) {
        col *= 1 - 0.93 * smooth(age / 0.42);
        if (c.y == 81 && i >= 0 && i < 30 && (i & 1) == 0 && age * 13 + 1 > i / 2) {
            const float3 tone[3] = { float3(215, 92, 84), float3(244, 191, 104), float3(121, 213, 165) };
            glyph = SAY[uint(i) / 2];
            col = tone[(uint(i) / 4) % 3] * smooth((age - i / 26.0) / 0.36);
        }
    }

    col = min(col, 255) / 255;
    col = max(lerp(dot(col, float3(0.213, 0.715, 0.072)), col, 1.3) * 1.15, 0);
    return float4(col, glyph + 64 * (plain ? 0 : 1 + (near > -3.35) + (near > -0.6) + (near > 3.1)));
}

[numthreads(1024, 1, 1)] void update(uint id : SV_GroupIndex) {
    scan_marks(id, 1024);
    if (id == 0) head();
    uint k;
    for (k = id; k < WIN * 76; k += 1024) Nearest[k] = 0;
    AllMemoryBarrierWithGroupSync();
    here(Next[12], Next[13]);
    bool on = H.z > 0;
    float2 turn = turned();
    // Cada punto a su celda: queda el mas cercano.
    uint all_ = Next[0].y > 0 ? POINTS * 2 : POINTS;
    if (on) [loop] for (uint p = id; p < all_; p += 1024) {
        float3 at;
        float age, frost;
        uint mat, g;
        if (!dot_at(p, at, age, mat, g, frost)) continue;
        float3 q = project(at, turn);
        int2 c = int2(q.xy / float2(6, 8)) - int2((COLS - WIN) / 2, 0);
        if (c.x < 0 || c.x >= WIN || c.y < 1 || c.y >= 76) continue;
        float first = q.z - (1 - smooth(age / 0.28)) * 0.19 + (mat == NEEDLE && age < 0.79 ? flash(age) * 0.31 * (frost > 0.99) : 0);
        InterlockedMax(Nearest[c.y * WIN + c.x], (uint(saturate((first + 4) / 8) * 16383) << 18) | (p + 1));
    }
    GroupMemoryBarrierWithGroupSync();
    if (on) [loop] for (k = id; k < COLS * ROWS; k += 1024) {
        uint2 c = uint2(k % COLS, k / COLS);
        uint x = c.x - (COLS - WIN) / 2;
        Next[HEAD + k] = cell_at(c, c.x >= (COLS - WIN) / 2 && x < WIN && c.y < 76 ? Nearest[c.y * WIN + x] : 0);
    }
    AllMemoryBarrierWithGroupSync();
    // El halo: lo que brilla mucho, corrido.
    if (on) [loop] for (k = id; k < COLS * ROWS; k += 1024) {
        int2 c = int2(k % COLS, k / COLS);
        float3 sum = 0;
        [loop] for (int y = -2; y <= 2; y++) [loop] for (int x = -3; x <= 3; x++) {
            int2 o = c + int2(x, y);
            if (any(o < 0) || o.x >= COLS || o.y >= ROWS) continue;
            float4 v = Next[HEAD + o.y * COLS + o.x];
            uint2 m = MASK[uint(v.w) & 63];
            sum += max((min(v.rgb, 1.15) - 0.5) * 2.6 + 0.5, 0) * (countbits(m.x) + countbits(m.y)) / 48.0 * exp(-(x * x / 3.8 + y * y / 2.1));
        }
        Next[GLOWS + k] = float4(sum * 0.042, 0);
    }
}

bool bit(uint glyph, int2 p) {
    if (any(p < 0) || p.x > 4 || p.y > 6) return false;
    uint2 m = MASK[glyph];
    uint i = p.y * 5 + 4 - p.x;
    return (i < 17 ? m.x >> i : m.y >> (i - 17)) & 1;
}

uint days_left() {
    uint len[12] = { 31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 };
    uint m = uint(State[3].x), d = uint(State[3].y + State[3].w);
    if (m == 12 && d > 25) { m = 1; d -= 31; }        // da la vuelta al restar, y la resta de abajo lo deshace
    uint sum = 25;
    for (uint i = m; i < 12; i++) sum += len[i - 1];
    return sum - d;
}
// "07D 06H 41M 12S", or the greeting on the day.
uint letter(uint i) {
    if (i > 14) return 0;
    if (days_left() == 0) return SAY[i];
    const uint digit[10] = { 26, 33, 27, 34, 35, 36, 28, 37, 38, 39 };
    uint left = 86399 - min(uint(Clock.x) * 3600 + uint(Clock.y) * 60 + uint(Clock.z), 86399), d = days_left() - 1;
    uint n[4] = { min(d, 99), left / 3600, left / 60 % 60, left % 60 }, unit[4] = { 40, 20, 16, 23 };
    uint k = i % 4, v = n[i / 4];
    return k == 3 ? 0 : k == 2 ? unit[i / 4] : digit[k ? v % 10 : v / 10];
}

// The stars of the sky: one in some of the squares of 27 pixels.
float3 heaven(int2 b) {
    int2 g = b / 27, o = abs(b % 27 - 3 - int2(float2(hash2(g + 5.1), hash2(g + 71.7)) * 21));
    float low = b.y > 351, r = hash2(g + 19.3);
    bool big = hash2(g + 37.9) < (low ? 0.15 : 0.38);
    if (r > (low ? 0.28 : 1 - b.y / 1100.0) || min(o.x, o.y) > 0 || max(o.x, o.y) > (big ? 2 : 1)) return 0;
    float own = hash2(g + 3.3), far = max(o.x, o.y), arm = far == 0 ? 1 : far == 1 ? (big ? 0.75 : 0.32) : 0.35;
    float s = (low ? 0.35 : 0.55) + own * 0.45;
    return (hash2(g + 57.1) < 0.12 ? float3(1, 0.925, 0.77) : float3(0.88, 0.933, 1)) * s * arm * (0.45 + 0.55 * pow(sin(el() * (0.8 + 2.6 * own) + own * 37), 2));
}

// The snow, in three layers: `hid` of them are behind what is drawn here.
float3 snow(float2 b, uint hid) {
    float t = el(), got = 0;
    [loop] for (uint l = min(hid, 3); l < 3; l++) {
        float wide = 14 + 3 * l + (l == 2) * 6, gap = l == 0 ? 126 : l == 1 ? 140 : 310;
        float x = b.x - t * (5 + 3 * l) - sin(t * (0.79 + 0.23 * l) + b.y * 0.012 + l) * (2.5 + 3.5 * l) + 900;
        float col = floor(x / wide), own = hash2(float2(col, l * 17 + 1)), fall = (l == 0 ? 7 : l == 1 ? 15 : 34) + 17 * own;
        float y = b.y - t * fall + own * 977, run = floor(y / gap), r = hash2(float2(col * 3 + l, run));
        int2 p = int2(floor(float2(x - col * wide - r * (wide - 5), y - run * gap - hash2(float2(run, col)) * (gap - 8))));
        if (bit(l == 0 ? 1 : l == 1 ? 4 : 5, p)) got = max(got, (0.3 + 0.2 * l + 0.3 * r) * (0.7 + 0.3 * pow(sin(t * 2.35 + r * 40), 2)));
    }
    return float3(0.843, 0.914, 0.984) * got * SNOW;
}

// The rays of the star.
float3 rays(float2 o) {
    float age = el() - T_STAR;
    if (age <= 0 || abs(o.x) > 92 || o.y < -104 || o.y > 45) return 0;
    const float3 ray[9] = { float3(-90, 89, 0.96), float3(-57, 76, 0.72), float3(-125, 77, 0.72), float3(-33, 70, 0.31), float3(-152, 68, 0.35), float3(0, 91, 0.44), float3(180, 91, 0.44), float3(58, 39, 0.24), float3(120, 38, 0.22) };
    float power = max(smooth(age / 0.14) * (1 - smooth((age - 0.26) / 0.9)), 0.34 * smooth((age - 0.5) / 0.9) * (0.82 + 0.18 * sin(el() * 1.9))) + 0.5 * (Beat.x * Hear);
    float most = exp(-0.5 * (o.x * o.x / 484 + o.y * o.y / 324)) * 0.18, rise = smooth(age / 0.42);
    [loop] for (uint i = 0; i < 9; i++) {
        float a = radians(ray[i].x), s = sin(a), c = cos(a), along = o.x * c + o.y * s, across = o.y * c - o.x * s;
        if (along <= 0) continue;
        float stripe = i == 0 ? 0.192 : 0.6, tip = 12 + ray[i].y * rise;
        most = max(most, exp(-abs(across) / 0.82) * smooth(along / 8) * ray[i].z * (1 - smooth((along - tip + 24) / 24)) * (1 - stripe + stripe * pow(cos(along * 0.26 - el() * 3.1), 6)));
    }
    return float3(0.92, 0.933, 0.87) * most * power;
}

float4 overlay(float2 px) {
    here(State[12], State[13]);
    if (H.z == 0 || px.y < Grid.y || px.y >= Grid.w) return term(px);

    // La cuenta regresiva, en el panel.
    float2 c = H.xy + float2(Wide ? 123 : 81, 13) * Cell, o = px - c;
    if (State[3].x > 0 && all(o >= 0) && o.x < 24 * Cell.x && o.y < Cell.y) {
        float z = max(1, floor(Cell.y / 8));
        int2 p = int2(floor((o - float2(0, floor((Cell.y - 7 * z) / 2))) / z));
        uint i = uint(p.x) / 6;
        return bit(letter(i), int2(p.x % 6, p.y)) ? float4(i % 4 == 2 && days_left() > 0 ? DIM : GOLD, 1) : term(px);
    }
    if (any(px < H.xy) || any(px >= H.xy + H.zw)) return term(px);

    // Debajo hay marcas y la fecha escrita: ahi va el fondo.
    float4 under = px.x < H.x + Cell.x || px.y >= H.y + 39 * Cell.y ? term(float2(H.x + 60.5 * Cell.x, px.y)) : term(px);
    float z = H.w / (ROWS * 8);
    float2 q = float2((px.x - H.x - H.z / 2) / z + MIDDLE, (px.y - H.y) / z);
    if (q.x < 0 || q.x >= COLS * 6 || q.y >= ROWS * 8) return under;

    float3 light = 0;
    [unroll] for (uint i = 0; i < 4; i++) {
        float2 b = clamp(floor(q + (float2(i & 1, i >> 1) - 0.5) * 0.5 / z), 0, float2(COLS * 6, ROWS * 8) - 1);
        uint2 cell = uint2(b / float2(6, 8));
        int2 p = int2(b) - int2(cell * uint2(6, 8));
        float4 v = State[HEAD + cell.y * COLS + cell.x];
        uint glyph = uint(v.w) & 63;
        float on = bit(glyph, p) ? 1 : bit(glyph, p - int2(0, 1)) ? 0.33 : bit(glyph, p + int2(1, 0)) || bit(glyph, p - int2(1, 0)) || bit(glyph, p + int2(0, 1)) ? 0.25 : 0;
        light += v.rgb * on / 4;
    }
    uint2 at = uint2(q / float2(6, 8));
    uint hides = uint(State[HEAD + at.y * COLS + at.x].w) >> 6;
    if (hides == 0) light = max(light, heaven(int2(q)));
    light = max(light, max(snow(floor(q), hides > 0 ? hides - 1 : 0), rays(floor(q) - float2(MIDDLE, STAR_Y))));

    // El halo, suavizado entre celdas.
    float2 f = clamp(q / float2(6, 8) - 0.5, 0, float2(COLS, ROWS) - 1.001), w = frac(f);
    uint k = GLOWS + uint(f.y) * COLS + uint(f.x);
    light += lerp(lerp(State[k].rgb, State[k + 1].rgb, w.x), lerp(State[k + COLS].rgb, State[k + COLS + 1].rgb, w.x), w.y) * GLOW_;

    // A los costados se apaga.
    float2 side = min(px - H.xy, H.xy + H.zw - px) / Scale;
    light *= smoothstep(0, 60, side.x) * smoothstep(0, 24, H.y + H.w > px.y ? (H.y + H.w - px.y) / Scale : 0);
    return float4(saturate(under.rgb + light), max(under.a, saturate(max(light.r, max(light.g, light.b)))));
}
