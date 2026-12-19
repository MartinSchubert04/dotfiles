// The paladin. A knight in white and gold plate, cape at his back and sword lowered in his right hand, stands
// on a dais of runes under a crown of fire: he breathes, shifts his weight and looks about. The knight is a
// real model ("VARKHEN // The Obsidian Oathbreaker" by Atahan3D on Sketchfab, CC BY 4.0, recolored from
// obsidian to white and gold and rigged for this), moved by layered motion-capture idles and rendered in
// Blender to two sheets of frames. They hold no colors but what each bit of him is: how much is gold trim,
// blade or cape, how shut in it is (the gaps between plates and where one part stands before another), and
// which way it faces. The last row of the normals sheet holds where his head is in each frame. Each
// character of a grid of 104 x 80 looks it up, lights it here (a key light from the upper left, glints on
// the metal, the fire of the crown from above, live) and paints it: plate in white and silver, trim in gold,
// the cape dark and in thin letters. Dense letters (# & @) only on the glints, thin ones (. : -) in the
// shade, and | / - \ along the outline, the edge of the cape and the folds of the armor.
//
// `update` works out each character and the glow of what burns; `overlay` draws the characters, the glow
// and, at the top of the panel, the hour in struck gold, a shield with the knight's level and his renown.
//
// It answers: a command that goes well calls down the light (a shaft from above, the crown and the steel turn
// white and gold, the runes flare) and earns renown (a level every 4); one that fails stokes the fire (red,
// taller flames, more embers); while one runs, the crown spins faster. Typing throws embers. With music, the
// flames are as tall as the bass and the runes pulse on the beat.
// La hoja de cuadros (la arma pack.py): tamano de un cuadro, cuantos por fila, cuantos hay, donde caen los
// pies en el cuadro, px de la hoja por unidad del modelo, y unidades de la escena por unidad del modelo.
#ifndef FRAME
#define FRAME float2(128, 160)
#endif
#ifndef PER_ROW
#define PER_ROW 32
#endif
#ifndef COUNT
#define COUNT 195
#endif
#ifndef FEET
#define FEET float2(64, 150)
#endif
#ifndef PPU
#define PPU 50.0
#endif
#ifndef KS
#define KS 0.667
#endif
#ifndef FPS_ANIM
#define FPS_ANIM 30.0
#endif
#ifndef HEAD_ROW
#define HEAD_ROW 0      // la fila de la hoja de normales con la cabeza de cada cuadro
#endif
#ifndef HALO_UP
#define HALO_UP 0.82    // cuanto mas arriba que la nuca va la corona, en unidades del modelo
#endif
#ifndef GOLD_LO
#define GOLD_LO 0.3      // desde cuanto oro de la hoja se pinta oro
#endif
#ifndef CREASE
#define CREASE 0.4      // desde cuanto quiebre de las normales se dibuja una linea
#endif
#ifndef OCC_LO
#define OCC_LO 0.4      // desde cuanta oclusion de la hoja un lugar queda en sombra
#endif
#ifndef SHINE
#define SHINE 24.0      // que tan chicos son los brillos
#endif
#ifndef GLOW_
#define GLOW_ 1         // the halo of what burns
#endif
#ifndef FAKE_FAIL
#define FAKE_FAIL 0     // segundos: hace de cuenta que fallo un comando (para verlo en --check-design)
#endif
#ifndef FIRE
#define FIRE 1          // how tall the crown burns
#endif

// Before Etherm 0.12 there is no sound: silence.
#ifndef ETHERM_AUDIO
static const float4 Audio = 0, Beat = float4(0, 99, 0, 0);
float spectrum_at(float t) { return 0; }
float wave_at(float t) { return 0; }
#endif
// It only listens in the tab you are in, with this on screen.
static float Hear;

static const uint2 MASK[62] = { uint2(0, 0), uint2(0, 32768), uint2(0, 66560), uint2(132, 0), uint2(136, 0), uint2(4096, 1024), uint2(4096, 66560), uint2(65536, 3), uint2(40960, 21), uint2(31744, 248), uint2(102528, 1063), uint2(87168, 1195), uint2(82944, 141858), uint2(47104, 119180), uint2(97600, 2810), uint2(2872, 29505), uint2(21068, 111274), uint2(56878, 127165), uint2(83502, 119179), uint2(83518, 250255), uint2(55153, 143757), uint2(50737, 146349), uint2(86500, 40491), uint2(4228, 33825), uint2(2113, 133185), uint2(8464, 8721), uint2(0, 253952), uint2(8322, 17474), uint2(67720, 66576), uint2(43136, 4), uint2(330, 0), uint2(4228, 32801), uint2(4227, 25638), uint2(102552, 197664), uint2(8462, 116802), uint2(67662, 115216), uint2(8322, 17476), uint2(34952, 66576), uint2(4228, 177521), uint2(15029, 33825), uint2(83268, 141858), uint2(21956, 33825), uint2(86800, 137380), uint2(55153, 146349), uint2(8322, 66577), uint2(4433, 141857), uint2(52782, 119245), uint2(4484, 115745), uint2(67118, 258113), uint2(67118, 119049), uint2(75970, 17148), uint2(64031, 119048), uint2(82182, 119183), uint2(2111, 67649), uint2(116270, 98827), uint2(16912, 258180), uint2(50737, 35412), uint2(82463, 258183), uint2(55089, 143773), uint2(50734, 119180), uint2(83518, 144039), uint2(50737, 119180) };
#define G_SP 0
#define G_DOT 1
#define G_COMMA 2
#define G_TICK 3
#define G_BTICK 4
#define G_COLON 5
#define G_SEMI 6
#define G_DASH 7
#define G_TILDE 8
#define G_EQ 9
#define G_PLUS 10
#define G_STAR 11
#define G_x 12
#define G_o 13
#define G_HASH 14
#define G_PCT 15
#define G_AMP 16
#define G_AT 17
#define G_8 18
#define G_B 19
#define G_M 20
#define G_W 21
#define G_DOLLAR 22
#define G_BAR 23
#define G_SLASH 24
#define G_BSLASH 25
#define G_UNDER 26
#define G_LP 27
#define G_RP 28
#define G_CARET 29
#define G_QUOTE 30
#define G_BANG 31
#define G_LB 32
#define G_RB 33
#define G_LS 34
#define G_RS 35
#define G_LT 36
#define G_GT 37
#define G_R0 38
#define G_R1 39
#define G_R2 40
#define G_R3 41
#define G_R4 42
#define G_R5 43
#define G_R6 44
#define G_R7 45
#define G_0 46
#define G_1 47
#define G_2 48
#define G_3 49
#define G_4 50
#define G_5 51
#define G_6 52
#define G_7 53
#define G_9 54
#define G_L 55
#define G_V 56
#define G_E 57
#define G_N 58
#define G_O 59
#define G_R 60
#define G_U 61

// `n`, said so that the driver cannot unroll the loop.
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

#define COLS 104
#define ROWS 80
#define HEAD 16         // State[0]: turn, blessing, wrath, commands seen. [1]: spin of the crown, KeyTime before,
                        // sparks. [2]: renown, flash of a new level. [3]: the crown on the grid. [4]: the looks. [5..11]: the ripples. [12], [13]:
                        // where it is, a cell. [HEAD..]: the characters. [GLOWS..]: their glow
#define GLOWS (HEAD + COLS * ROWS)
#define PER_LEVEL 4     // commands that go well for each level

// La camara: mira al caballero un poco desde arriba.
#define FOCAL 2250.0
#define DIST 9.0
#define ELEV 0.2
#ifndef AIM
#define AIM 1.05        // a que altura mira: mas alto, el piso baja en la pantalla
#endif
#define HALO_Y 1.88
#ifndef HALO_R
#define HALO_R 0.27     // el radio de la corona
#endif

static float3 Eye, Right, Up, Ahead;
static float Bless, Wrath, Spin, Sparks;

void scene() {
    Ahead = float3(0, -sin(ELEV), -cos(ELEV));
    Right = float3(1, 0, 0);
    Up = float3(0, cos(ELEV), -sin(ELEV));
    Eye = float3(0, AIM, 0) - Ahead * DIST;
}
// x, y in virtual pixels from the middle of the grid (y down), z how far.
float3 project(float3 w) {
    float3 r = w - Eye;
    float z = dot(r, Ahead);
    return float3(dot(r, Right) * FOCAL / z, -dot(r, Up) * FOCAL / z, z);
}

float3 rot_y(float3 p, float a) { float s = sin(a), c = cos(a); return float3(c * p.x + s * p.z, p.y, c * p.z - s * p.x); }
float2 rot(float2 p, float a) { float s = sin(a), c = cos(a); return float2(c * p.x - s * p.y, s * p.x + c * p.y); }

// --- La luz ---

float3 fire_color(float i) {
    float3 c = lerp(float3(0.45, 0.05, 0.02), float3(0.95, 0.27, 0.04), saturate(i * 3));
    c = lerp(c, float3(1.0, 0.56, 0.1), saturate(i * 3 - 1));
    c = lerp(c, float3(1.0, 0.88, 0.5), saturate(i * 3 - 2));
    // Bendicion: blanco y oro. Ira: rojo.
    c = lerp(c, lerp(float3(1, 0.8, 0.42), float3(1, 0.98, 0.9), i), Bless * 0.8);
    return lerp(c, c * float3(1.1, 0.45, 0.3), Wrath * 0.7);
}
float flicker() { return 0.85 + 0.15 * noise(float2(Time * 7, 1.3)) + 0.6 * Bless + 0.35 * Wrath; }

// --- El fuego ---

static float2 HaloAt;      // el medio de la corona, en pixeles virtuales
static float3 HaloC;       // el medio de la corona en la escena: sobre su cabeza, en cada cuadro
static uint Fr;            // el cuadro de la hoja

// --- Las miradas ---
// La hoja tiene el loop quieto (IDLE cuadros) y despues dos giros de LOOK_N cuadros: torso y cabeza que van de a
// poco hasta mirar a un lado, y al otro. Cada 12 a 20 s (la primera, a los 6 a 9 s) mira a un lado: se da vuelta,
// se queda mirando, vuelve. Mientras mira, el loop se para y despues sigue de donde estaba.
// Next[4]: segundos del loop, segundos de la mirada (-1: no mira), lado (1 o -1), a que hora la proxima.
#ifndef IDLE
#define IDLE COUNT
#endif
#ifndef LOOK_N
#define LOOK_N 0
#endif
#define LOOK_EDGE 0.25  // el paso del loop al giro y de vuelta
#define LOOK_TURN 1.5   // cuanto tarda en darse vuelta
#define LOOK_HOLD 2.4   // cuanto se queda mirando
#define LOOK_ALL (2 * LOOK_EDGE + 2 * LOOK_TURN + LOOK_HOLD)
void look() {
    float4 l = Next[4];
    if (Frame == 0) l = float4(0, -1, hash1(uint(Seed * 1e6) + 17) < 0.5 ? 1 : -1, Time + 6 + 3 * hash1(uint(Seed * 1e6) + 3));
    if (l.y < 0) {
        l.x = fmod(l.x + Delta, IDLE / FPS_ANIM);
        // Casi siempre al otro lado que la vez anterior.
        if (LOOK_N > 0 && Time >= l.w) { l.y = 0; l.z = hash1(uint(Time * 977)) < 0.75 ? -l.z : l.z; }
    } else {
        l.y += Delta;
        if (l.y > LOOK_ALL) { l.y = -1; l.w = Time + 12 + 8 * hash1(uint(Time * 613) + 5); }
    }
    Next[4] = l;
}
// El cuadro de la hoja para el estado `l` de las miradas.
uint look_frame(float4 l) {
    uint idle = uint(l.x * FPS_ANIM) % uint(IDLE);
    if (l.y < 0 || LOOK_N == 0) return idle;
    float t = l.y - LOOK_EDGE, k;
    if (t < 0) return idle;
    if (t < LOOK_TURN) k = t / LOOK_TURN;
    else if (t < LOOK_TURN + LOOK_HOLD) k = 1;
    else k = 1 - (t - LOOK_TURN - LOOK_HOLD) / LOOK_TURN;
    if (k < 0) return idle;
    return uint(IDLE) + (l.z > 0 ? 0 : uint(LOOK_N)) + uint(round(saturate(k) * (LOOK_N - 1)));
}

// El cuadro de ahora y donde tiene la cabeza en el (la ultima fila de las normales: x e y de a 12 bits, en R,G,B).
void follow() {
    Fr = look_frame(Next[4]) % uint(COUNT);
    uint3 h = uint3(round(image_at(1, float2(Fr + 0.5, HEAD_ROW + 0.5)).rgb * 255));
    float2 u = float2(h.r << 4 | h.g >> 4, (h.g & 15) << 8 | h.b) / 4095.0;
    // En unidades del modelo (x: 1 = 0.5 de lado; y: 3 de alto), por KS a la escena; la corona, HALO_UP sobre la nuca.
    HaloC = float3((u.x - 0.5) * 2, u.y * 3 + HALO_UP, 0) * KS;
}
static float HaloRx, HaloK;

void crown() {
    float3 c = project(HaloC), f = project(HaloC + float3(0, 0, HALO_R)), b = project(HaloC - float3(0, 0, HALO_R)), r = project(HaloC + float3(HALO_R, 0, 0));
    HaloAt = c.xy;
    HaloRx = r.x - c.x;
    HaloK = (f.y - b.y) / 2 / HaloRx * 2.1;
}
// How much it burns (0..1) at `sp`, and which side: 1 in front.
float burn(float2 sp, out float front) {
    float2 o = (sp - HaloAt) / HaloRx;
    front = 0;
    if (abs(o.x) > 1.3 || o.y > 0.7 || o.y < -1.9) return 0;
    float t = Time, best = 0;
    float tall = (1.05 + 0.4 * Audio.y * Hear + 0.45 * Wrath + 0.25 * Bless) * FIRE;
    [unroll] for (int side = -1; side <= 1; side += 2) {
        // Las llamas se mecen mas cuanto mas suben.
        float u = o.x + 0.05 * sin(o.y * 7 + t * 2.7) * saturate(-o.y * 2);
        float c = sqrt(saturate(1 - u * u));
        float h = side * HaloK * c - o.y;
        float a = (side > 0 ? 1 : -1) * acos(clamp(u, -1, 1)) + Spin;
        float ends = smoothstep(1.1, 0.9, abs(u));
        float core = exp(-pow(h / 0.06, 2)) * ends;
        // Cada lengua: su altura cambia despacio a lo largo del aro. Las de adelante, bajas: se ve el aro entero.
        float high = tall * (side > 0 ? 0.45 : 1) * (0.3 + 0.9 * pow(noise(float2(a * 2.2 + side * 3, t * 0.9)), 1.6));
        float n = 0.6 * noise(float2(a * 5.5, h * 5 - t * 3.6)) + 0.4 * noise(float2(a * 12 + 5, h * 11 - t * 6.5));
        float shape = saturate(1 - h / high) * smoothstep(-0.08, 0.02, h);
        float lick = saturate((shape * 1.15 + n * 0.85 - 0.95) * 3);
        float f = lick * (0.2 + 0.8 * shape * shape + 0.15 * n) * ends;
        float v = max(core * (side > 0 ? 1 : 0.85), f * (side > 0 ? 0.85 : 0.75));
        if (v > best) { best = v; front = side > 0; }
    }
    return best;
}

static const uint FLAME[12] = { G_DOT, G_TICK, G_BTICK, G_COLON, G_CARET, G_LP, G_RP, G_STAR, G_PCT, G_HASH, G_AMP, G_AT };

// --- El piso: un estrado con un anillo de runas ---

#define RING 0.8
#define DAIS 1.04
float4 dais(float3 g, uint2 c) {
    float r = length(g.xz), a = atan2(g.z, g.x);
    if (r > DAIS) return 0;
    float beat = Beat.x * Hear;
    float lit = 1.4 / (1 + dot(g - HaloC, g - HaloC) * 0.6) * flicker();
    // Las runas, que dan la vuelta despacio; una luz las recorre.
    float turn = a / (2 * PI) + Time * 0.01;
    if (abs(r - RING) < 0.04) {
        float slot = floor(turn * 96);
        float pulse = exp(-pow(frac(turn * 2 - Time * 0.14) - 0.5, 2) / 0.004);
        float3 col = lerp(float3(0.95, 0.62, 0.22), float3(1, 0.9, 0.62), pulse) * (0.5 + 0.9 * pulse + 1.1 * Bless + 0.7 * beat);
        col = lerp(col, col * float3(1.1, 0.4, 0.25), Wrath * 0.8);
        bool gap = hash1(uint(slot + 4099)) < 0.18;
        return float4(col, gap ? G_DOT + 64 : (G_R0 + uint(hash1(uint(slot + 99)) * 8)) + 64 * (1 + uint(pulse > 0.4 || Bless > 0.3)));
    }
    if (abs(r - RING + 0.07) < 0.012 || abs(r - RING - 0.07) < 0.012) return float4(float3(0.8, 0.52, 0.2) * (0.45 + 0.6 * Bless + lit * 0.25), G_DASH + 64);
    // Una estrella de seis puntas, grabada.
    float k = 0;
    [unroll] for (int i = 0; i < 6; i++) {
        float b = i * PI / 3 + PI / 6 + Time * 0.01 * 2 * PI;
        float2 dir = float2(cos(b), sin(b));
        k = max(k, smoothstep(0.02, 0.004, abs(dot(g.xz, dir) - (RING - 0.07) * 0.5)));
    }
    float stone = noise(g.xz * 9) * 0.6 + noise(g.xz * 23) * 0.4;
    float shadow = smoothstep(0.1, 0.45, r);
    float fade = smoothstep(DAIS, DAIS - 0.2, r);
    float3 col = float3(0.42, 0.37, 0.32) * lit * shadow * fade * (0.45 + 0.75 * stone);
    if (k > 0.5 && r < RING - 0.07) return float4(float3(0.95, 0.66, 0.28) * (0.4 + 0.7 * Bless) * fade * shadow, G_DOT + 64);
    float level = dot(col, float3(0.3, 0.59, 0.11)) * 3;
    if (level < 0.08) return 0;
    const uint floor_[4] = { G_DOT, G_DOT, G_UNDER, G_COLON };
    return float4(col * 1.4, floor_[min(uint(level * 4), 3)]);
}

// --- Las brasas ---

float4 embers(int2 c) {
    float4 got = 0;
    float t = Time;
    float2 hc = HaloAt / float2(6, 8) + float2(COLS, ROWS) / 2;     // la corona, en celdas
    float wide = HaloRx / 6;
    [unroll] for (int l = 0; l < 3; l++) {
        float w = 2 + l, from = l < 2 ? hc.y : ROWS - 7.5, reach = l < 2 ? 34 + 8 * l : 44;
        float x = c.x + l * 17.3, lane = floor(x / w), r = hash2(float2(lane, l * 7 + 3));
        float spread = l < 2 ? wide * 1.15 : wide * 2.4;
        float mid = lane * w - l * 17.3 + w / 2 - COLS / 2.0;
        if (abs(mid) > spread || r > 0.8 + 0.2 * saturate(Sparks + Wrath)) continue;
        float speed = (l < 2 ? 4.5 : 2.6) + 4 * hash2(float2(lane, l + 11)) + 4 * Wrath;
        float phase = frac(t * speed / reach + r * 7.1);
        float y = from - phase * reach + (l < 2 ? HaloK * wide * 0.4 : 0);
        float sx = lane * w + floor(hash2(float2(lane, l + 23)) * w) + round(sin(phase * 6 + r * 30) * 1.4) - l * 17.3;
        if (abs(c.x - sx) < 0.5 && abs(c.y - y) < 0.5) {
            float life = 1 - phase;
            float3 col = l < 2 ? fire_color(0.35 + 0.65 * life) : lerp(float3(1, 0.72, 0.3), float3(1, 0.95, 0.8), Bless);
            uint g = life > 0.7 ? G_STAR : life > 0.4 ? G_TICK : G_DOT;
            got = float4(col * (0.4 + 0.8 * life), g + 64 * 2);
        }
    }
    return got;
}

// --- El caballero ---

static float2 FeetAt;   // los pies, en pixeles virtuales
static float SheetK;    // px de la hoja por pixel virtual

// Lo que hay del caballero en un caracter (cuatro muestras de la hoja): cuanto cubre, hacia donde mira (camara: x a
// la derecha, y arriba, z hacia el que mira), cuanto es oro, espada o capa, y el detalle de la textura. La hoja de
// color no guarda colores sino eso (R oro, G espada, B detalle); la de normales, x, y y la capa en el azul. El oro y
// la espada toman la muestra mas fuerte, para que un filo fino no se pierda.
struct Kn { float a, gold, sword, cape, det; float3 n; };

float3 sheet_n(float4 w) { float2 xy = w.rg * 2 - 1; return float3(xy, sqrt(saturate(1 - dot(xy, xy)))); }

Kn knight(float2 sp) {
    Kn k = (Kn)0;
    uint row = uint(PER_ROW);
    float2 base = float2(Fr % row, Fr / row) * FRAME;
    float3 nn = 0;
    [unroll] for (int j = 0; j < 4; j++) {
        float2 q = (sp + (float2(j & 1, j >> 1) - 0.5) * float2(3, 4) - FeetAt) * SheetK + FEET;
        if (any(q < 0) || any(q >= FRAME)) continue;
        float4 v = image_at(0, base + q);
        if (v.a <= 0) continue;
        float4 w = image_at(1, base + q);
        k.a += v.a;
        k.gold = max(k.gold, v.r);
        k.sword = max(k.sword, v.g);
        k.det += v.b * v.a;
        k.cape += w.b * v.a;
        nn += sheet_n(w) * v.a;
    }
    float s = max(k.a, 1e-4);
    k.det /= s;
    k.cape /= s;
    k.a /= 4;
    k.n = normalize(nn + float3(0, 0, 1e-4));
    return k;
}

// De menos a mas tinta; de la % para arriba, solo los brillos.
static const uint RAMP[12] = { G_DOT, G_COLON, G_DASH, G_EQ, G_PLUS, G_x, G_o, G_STAR, G_PCT, G_HASH, G_AMP, G_AT };

// Una sola muestra de la hoja en `sp`: cuanto cubre del cuerpo (sin la capa), de todo y de la espada; y la normal.
float3 tap(float2 sp, out float3 n) {
    uint row = uint(PER_ROW);
    float2 q = (sp - FeetAt) * SheetK + FEET;
    n = float3(0, 0, 1);
    if (any(q < 0) || any(q >= FRAME)) return 0;
    float2 at = float2(Fr % row, Fr / row) * FRAME + q;
    float4 v = image_at(0, at);
    if (v.a <= 0) return 0;
    float4 w = image_at(1, at);
    n = sheet_n(w);
    return float3(v.a * (1 - smoothstep(0.3, 0.7, w.b)), v.a, v.g * v.a);
}

// Los bordes (como Acerola), en el sentido del borde. `kind`: 1 el contorno del cuerpo (contra el fondo o contra la
// capa), 2 un quiebre de la armadura (las normales de al lado no se parecen), 3 el borde de la capa, 4 la hoja.
uint contour(float2 sp, float3 n, bool body, out uint kind) {
    float3 nl, nr, nu, nd;
    float3 l = tap(sp - float2(6, 0), nl), r = tap(sp + float2(6, 0), nr);
    float3 u = tap(sp - float2(0, 8), nu), d = tap(sp + float2(0, 8), nd);
    float2 gs = float2(r.z - l.z, d.z - u.z);
    float2 gb = float2(r.x - l.x, d.x - u.x);
    float2 ga = float2(r.y - l.y, d.y - u.y);
    float crease = max(1 - dot(n, nl), max(1 - dot(n, nr), max(1 - dot(n, nu), 1 - dot(n, nd))));
    float2 dir;
    kind = 0;
    if (dot(gs, gs) > 0.2) { dir = gs; kind = 4; }
    else if (dot(gb, gb) > 0.25) { dir = gb; kind = 1; }
    else if (body && crease > CREASE) { dir = float2(1 - dot(nr, nl), 1 - dot(nd, nu)) * float2(nr.x - nl.x >= 0 ? 1 : -1, nd.y - nu.y >= 0 ? 1 : -1) + 1e-4; kind = 2; }
    else if (dot(ga, ga) > 0.25) { dir = ga; kind = 3; }
    else return 0;
    // La linea va perpendicular al gradiente; en pantalla y crece hacia abajo.
    float o = frac(atan2(-dir.x, dir.y) / PI + 1.125);
    const uint lines[4] = { G_DASH, G_BSLASH, G_BAR, G_SLASH };
    return lines[uint(o * 4) % 4];
}

// El color y la letra (+ 64 si brilla) de un caracter del caballero. La luz es del shader: una clave arriba a la
// izquierda que deja el otro lado en sombra, brillos en el metal (solo ahi las letras mas densas) y la corona que lo
// alumbra desde arriba. Placas en blanco y plata, el oro en oro, la capa oscura y con letras finas.
float4 shade(Kn k, float2 sp) {
    float3 n = k.n;
    float gold = smoothstep(GOLD_LO, GOLD_LO + 0.3, k.gold);
    float sword = smoothstep(0.3, 0.7, k.sword) * (1 - gold);
    float cape = smoothstep(0.3, 0.7, k.cape) * (1 - gold) * (1 - sword);
    float3 L = normalize(float3(-0.5, 0.45, 0.74));
    float dif = saturate(dot(n, L));
    float spec = pow(saturate(dot(n, normalize(L + float3(0, 0, 1)))), SHINE) * (1 - cape);
    // La corona alumbra desde arriba y un poco de atras.
    float2 d = HaloAt - sp;
    float far = length(d) / HaloRx;
    float3 l = normalize(float3(d.x, -d.y, -0.35 * length(d)));
    float3 fire = fire_color(0.6) * flicker();
    float rim = pow(1 - saturate(n.z), 3);
    float hot = saturate(dot(n, l)) * 0.35 * flicker() / (1 + far * far * 0.08) + rim * 0.25;
    // La oclusion (B de la hoja): las rendijas entre placas y lo que queda tapado van mas oscuros.
    float det = lerp(0.35, 1.08, saturate((k.det - OCC_LO) / 0.3));
    float3 plate = lerp(float3(0.26, 0.26, 0.3), float3(1.0, 0.97, 0.92), dif) * det;
    float3 goldc = lerp(float3(0.34, 0.16, 0.04), float3(1.0, 0.74, 0.28), dif) * det;
    float3 capec = lerp(float3(0.12, 0.07, 0.03), float3(0.4, 0.26, 0.09), dif) * det;
    float3 blade = lerp(float3(0.55, 0.6, 0.72), float3(1, 1, 1), dif);
    float3 col = lerp(lerp(lerp(plate, blade, sword), goldc, gold), capec, cape);
    col += lerp(float3(1, 0.97, 0.92), float3(1, 0.86, 0.5), gold) * spec;
    col += fire * hot * lerp(0.35, 0.12, cape);
    // Bendicion: el acero se pone blanco y oro. Ira: rojo.
    col = lerp(col, col * float3(1.2, 1.1, 0.85) + float3(0.08, 0.06, 0.02), Bless * 0.7);
    col = lerp(col, col * float3(1.15, 0.55, 0.4), Wrath * 0.5);

    float lum = (0.14 + 0.8 * dif + 0.25 * hot + 0.15 * sword) * det;
    lum = lerp(lum, lum * 1.2 + 0.08, Bless * 0.7);
    uint glyph = RAMP[min(uint(saturate(lum) * 9), 8)];
    if (cape > 0.5) glyph = RAMP[min(uint(saturate(lum) * 4.5), 3)];
    uint glow = 0;
    if (spec > 0.5) { glyph = spec > 0.8 ? G_AT : spec > 0.62 ? G_AMP : G_HASH; glow = uint(spec > 0.62 && gold > 0.5); }
    // Los bordes: la silueta, el cuerpo contra la capa, los quiebres de la armadura y la hoja.
    uint kind;
    uint line_ = contour(sp, n, cape < 0.5, kind);
    if (line_ > 0 && !(spec > 0.62)) {
        glyph = line_;
        if (kind == 3) col = capec * 1.4;
        else if (kind == 4) { col = float3(0.96, 0.97, 1.0) * (0.75 + 0.35 * dif); glow = 1; }
        else col = max(col * 1.15, lerp(float3(0.5, 0.54, 0.64), float3(0.95, 0.72, 0.32), gold) * (0.55 + 0.5 * dif));
    }
    return float4(max(col, 0.03) * 1.12, glyph + 64 * glow);
}

// --- El agua: un charco sobre el estrado ---
// Refleja al caballero y a la corona (el espejo del piso, mas oscuro y frio, movido por las ondas), y las crestas
// de las ondas toman la luz del fuego. Las ondas (Next[5..10]: x, z en la escena, cuando, fuerza) salen de un pie
// al cargar el peso, de los pies al girar a mirar, de una gota cada tanto, de las teclas y, grande, de un comando
// que falla. Next[11]: KeyTime de antes, la ultima gota de teclas, la proxima gota, la siguiente onda + 8 * paso.
#ifndef POOL
#define POOL 0.66       // el radio del charco, en la escena
#endif
#define WAVES 6
float pool_at(float2 p) {
    float a = atan2(p.y, p.x);
    float rr = POOL * (1 + 0.1 * (noise(float2(a * 1.7, 3.1)) - 0.5) * 2 + 0.04 * sin(a * 3 + 1));
    return length(p) < rr ? 1 : 0;
}
// La altura de las ondas en `p` y hacia donde suben.
float ripples(float2 p, out float2 grad) {
    float h = 0;
    grad = 0;
    [unroll] for (int i = 0; i < WAVES; i++) {
        float4 r = Next[5 + i];
        float age = Time - r.z;
        if (r.w <= 0 || age < 0 || age > 8) continue;
        float2 d = p - r.xy;
        float dist = length(d) + 1e-4, x = dist - 0.24 * age;
        float env = exp(-x * x / (0.006 + 0.012 * age)) * exp(-age * 0.55) * r.w * smoothstep(0, 0.12, age);
        h += sin(x * 17) * env;
        grad += d / dist * cos(x * 17) * env;
    }
    return h;
}
void add_wave(float4 w) {
    float4 s = Next[11];
    uint k = uint(s.w) % 8;
    Next[5 + k % WAVES] = w;
    s.w = float((k + 1) % WAVES) + floor(s.w / 8) * 8;
    Next[11] = s;
}
// En `head`: que ondas nacen este cuadro.
void waves(bool failed) {
    float4 s = Next[11], l = Next[4];
    if (Frame == 0) {
        [unroll] for (int i = 0; i < WAVES; i++) Next[5 + i] = 0;
        s = float4(KeyTime, 0, Time + 3, 0);
        Next[11] = s;
    }
    float step_ = floor(l.x * 4 / (IDLE / FPS_ANIM)), was = floor(s.w / 8);
    bool keys = Frame > 0 && KeyTime < s.x && Time - s.y > 0.18;
    float2 rnd = float2(hash1(uint(Time * 733) + 1), hash1(uint(Time * 977) + 9));
    s.x = KeyTime;
    s.w = fmod(s.w, 8) + step_ * 8;
    if (keys) s.y = Time;
    bool drop = Time >= s.z;
    if (drop) s.z = Time + 5 + 6 * hash1(uint(Time * 211));
    Next[11] = s;
    float2 foot = float2(0.13 * KS, 0.03);
    if (failed) add_wave(float4(0, 0.04, Time, 1.7));
    else if (l.y < 0 && step_ != was && Frame > 0) add_wave(float4(rnd.x < 0.5 ? -foot.x : foot.x, foot.y, Time, 0.6));
    else if (l.y >= 0 && l.y - Delta < LOOK_EDGE + 0.2 && l.y >= LOOK_EDGE + 0.2) add_wave(float4(l.z * 0.08, 0.03, Time, 0.85));
    else if (drop) { float t = rnd.x * 6.283, r = sqrt(rnd.y) * POOL * 0.8; add_wave(float4(cos(t) * r, sin(t) * r, Time, 0.75)); }
    else if (keys) { float t = rnd.y * 6.283, r = (0.35 + 0.5 * rnd.x) * POOL; add_wave(float4(cos(t) * r, sin(t) * r, Time, 0.4)); }
}

// El agua en el punto `g` del piso (ya se sabe que esta en el charco). w = 0: nada (se ve el fondo).
float4 water(float3 g, uint2 c) {
    float2 gr;
    float h = ripples(g.xz, gr);
    float lit = 1.4 / (1 + dot(g - HaloC, g - HaloC) * 0.6) * flicker();
    // Una cresta: la luz del fuego.
    if (h > 0.3) {
        float3 col = lerp(fire_color(0.65), float3(0.8, 0.85, 0.95), 0.3) * (0.55 + 0.65 * saturate(h)) * (0.8 + 0.4 * lit);
        return float4(col, (h > 0.5 ? G_TILDE : G_DASH) + 64 * uint(h > 0.75));
    }
    // El reflejo: el rayo rebota en el agua hasta el plano del caballero (z = 0).
    float3 rd = normalize(g - Eye);
    rd.y = -rd.y;
    float4 got = 0;
    if (g.z > 0 && rd.z < 0) {
        float3 p = g + rd * (-g.z / rd.z);
        float2 sp = project(p).xy + gr * float2(16, 9);
        float fade = 1 - 0.45 * saturate(g.z / POOL);
        Kn k = knight(sp);
        if (k.a > 0.4) {
            float4 s = shade(k, sp);
            float3 col = s.rgb * float3(0.4, 0.46, 0.6) * fade;
            uint g0 = uint(s.w) % 64;
            // De cabeza: las diagonales se dan vuelta.
            uint gl = g0 == G_SLASH ? G_BSLASH : g0 == G_BSLASH ? G_SLASH : g0 == G_BAR ? G_BAR : 0;
            if (gl == 0) {
                const uint wet[6] = { G_DOT, G_COLON, G_TILDE, G_EQ, G_PLUS, G_x };
                gl = wet[min(uint(dot(col, float3(0.3, 0.59, 0.11)) * 14), 5)];
            }
            got = float4(col, gl);
        }
        float front, fire = burn(sp, front);
        if (fire > 0.08 && (front > 0 || k.a <= 0.4)) {
            float j = hash1(c.x * 131 + c.y * 977 + uint(Time * 9) * 7919) - 0.5;
            got = float4(fire_color(fire) * (0.3 + 0.35 * fire) * fade, FLAME[clamp(int(fire * 9 + j * 1.6), 0, 8)]);
        }
    }
    if (got.w > 0) return got;
    // El agua quieta: algun brillo suelto, frio.
    float n = noise(float2(g.x * 7 + Time * 0.15, g.z * 19));
    if (n > 0.66) return float4(float3(0.16, 0.2, 0.28) * (0.6 + 0.6 * lit), G_DASH);
    return float4(0, 0, 0, 0.0001);
}

// --- Cada caracter ---
float4 cell_at(uint2 c) {
    float2 sp = (c + 0.5) * float2(6, 8) - float2(COLS * 3, ROWS * 4);
    float3 rd = normalize(sp.x * Right - sp.y * Up + FOCAL * Ahead);
    float4 got = 0;
    float depth = 1e6;

    // El caballero.
    Kn k = knight(sp);
    if (k.a > 0.4) { depth = 1; got = shade(k, sp); }
    // El piso.
    if (rd.y < 0) {
        float tg = -Eye.y / rd.y;
        if (tg < depth) {
            float3 gp = Eye + rd * tg;
            float4 f = pool_at(gp.xz) > 0 ? water(gp, c) : dais(gp, c);
            if (f.w >= 1) got = f;
        }
    }
    // La corona: la mitad de atras queda detras del caballero.
    float front, fire = burn(sp, front);
    if (fire > 0.04 && (front > 0 || depth > 1e5)) {
        float j = hash1(c.x * 131 + c.y * 977 + uint(Time * 9) * 7919) - 0.5;
        uint g = FLAME[clamp(int(fire * 11.5 + j * 1.6), 0, 11)];
        got = float4(fire_color(fire) * (0.55 + 0.6 * fire), g + 64 * (uint(fire > 0.3) + uint(fire > 0.6) + uint(fire > 0.9)));
    }
    float4 e = embers(int2(c));
    if (e.w > 0 && got.w == 0) got = e;
    // La bendicion: una columna de luz que baja sobre el.
    if (got.w == 0 && Bless > 0.03) {
        float x = abs(sp.x) / 120, fall = noise(float2(sp.x * 0.09, sp.y * 0.03 - Time * 2.2));
        float beam = Bless * smoothstep(1, 0.45, x) * (0.35 + 0.65 * fall) * smoothstep(-330, -200, sp.y);
        if (beam > 0.12) got = float4(float3(1, 0.88, 0.55) * beam * 0.9, (beam > 0.4 ? G_BAR : beam > 0.25 ? G_COLON : G_DOT) + 64);
    }
    return got;
}

void head() {
    float4 found, a = Next[0], b = Next[1];
    float2 size;
    locate(found, size);
    here(found, float4(size, found.z > 80 * size.x, 0));
    Next[12] = found;
    Next[13] = float4(size, Wide, 0);
    bool busy = Shell.x > 0 && Shell.y > 0.3;
    float4 r = Next[2];
    bool failed = false;
    if (Frame > 0 && Shell.w != a.w) {
        if (Shell.z == 0) { a.y = 1; r.x++; if (uint(r.x) % PER_LEVEL == 0) r.y = 1.5; }
        else { a.z = 1; failed = true; }
    }
    if (FAKE_FAIL > 0 && Time >= FAKE_FAIL && Time - Delta < FAKE_FAIL) { a.z = 1; failed = true; }
    r.y = max(r.y - Delta, 0);
    Next[2] = r;
    a.w = Shell.w;
    a.y *= exp(-Delta * 0.8);
    a.z *= exp(-Delta * 0.55);
    b.x = fmod(b.x + Delta * (0.35 + 1.2 * busy + 1.2 * a.z + 0.5 * Audio.y * Hear), 20000);
    if (KeyTime < b.y && Frame > 0) b.z = min(b.z + 0.3, 1);
    b.z *= exp(-Delta * 1.2);
    b.y = KeyTime;
    Next[0] = a;
    Next[1] = b;
    look();
    waves(failed);
    scene();
    follow();
    crown();
    Next[3] = float4(HaloAt, HaloRx, HaloK);
}
void globals_(float4 a, float4 b) {
    Bless = a.y;
    Wrath = a.z;
    Spin = b.x;
    Sparks = b.z;
    scene();
    follow();
    crown();
    float3 f = project(float3(0, 0, 0));
    FeetAt = f.xy;
    SheetK = PPU / (FOCAL / f.z * KS);
}

[numthreads(1024, 1, 1)] void update(uint id : SV_GroupIndex) {
    scan_marks(id, 1024);
    if (id == 0) head();
    AllMemoryBarrierWithGroupSync();
    here(Next[12], Next[13]);
    globals_(Next[0], Next[1]);
    bool on = H.z > 0;
    uint k;
    if (on) [loop] for (k = id; k < COLS * ROWS; k += 1024) Next[HEAD + k] = cell_at(uint2(k % COLS, k / COLS));
    AllMemoryBarrierWithGroupSync();
    // El halo: lo que arde, corrido.
    if (on) [loop] for (k = id; k < COLS * ROWS; k += 1024) {
        int2 c = int2(k % COLS, k / COLS);
        float3 sum = 0;
        [loop] for (int y = -2; y <= 2; y++) [loop] for (int x = -3; x <= 3; x++) {
            int2 o = c + int2(x, y);
            if (any(o < 0) || o.x >= COLS || o.y >= ROWS) continue;
            float4 v = Next[HEAD + o.y * COLS + o.x];
            uint w = uint(v.w), hot = w >> 6;
            if (hot == 0) continue;
            uint2 m = MASK[w & 63];
            sum += v.rgb * hot * (countbits(m.x) + countbits(m.y)) / 35.0 * exp(-(x * x / 4.5 + y * y / 2.2));
        }
        Next[GLOWS + k] = float4(sum * 0.04, 0);
    }
}

bool bit(uint glyph, int2 p) {
    if (any(p < 0) || p.x > 4 || p.y > 6) return false;
    uint2 m = MASK[glyph];
    uint i = p.y * 5 + 4 - p.x;
    return (i < 17 ? m.x >> i : m.y >> (i - 17)) & 1;
}

// --- Arriba del panel: la hora en oro repujado, el escudo con el nivel y el renombre ---

static const uint DIG[10] = { G_0, G_1, G_2, G_3, G_4, G_5, G_6, G_7, G_8, G_9 };
// Is the dot `b` of "HH:MM" on? (5x7 digits, 6 apart, a narrow colon)
bool hour_dot(int2 b) {
    uint hh = uint(Clock.x), mm = uint(Clock.y);
    if (b.y < 0 || b.y > 6 || b.x < 0) return false;
    int x = b.x;
    if (x < 12) return bit(DIG[x < 6 ? hh / 10 : hh % 10], int2(x % 6, b.y));
    if (x < 15) return x == 13 && (b.y == 2 || b.y == 4) && frac(Clock.z / 2) < 0.75;
    x -= 15;
    if (x >= 12) return false;
    return bit(DIG[x < 6 ? mm / 10 : mm % 10], int2(x % 6, b.y));
}
// Gold that looks struck: light from above and the left, a lip on each edge, a shine that crosses now and then.
float3 gilt(float y, float along, float lit) {
    float3 c = lerp(float3(1, 0.94, 0.74), float3(0.98, 0.64, 0.2), saturate(y * 1.25));
    c = lerp(c, float3(0.82, 0.3, 0.07), saturate(y * 2.2 - 1.25));
    float sweep = frac(Time / 9) * 4 - 1.5;
    return c * lit + float3(1, 0.96, 0.85) * exp(-pow((along - sweep) / 0.05, 2)) * 0.55;
}
float4 hour(float2 px, float2 at, float2 blk) {
    float2 o = (px - at) / blk;
    int2 b = int2(floor(o));
    float2 f = frac(o);
    if (hour_dot(b)) {
        float lip = 1;
        if (f.y < 0.18 && !hour_dot(b - int2(0, 1))) lip = 1.25;
        else if (f.x < 0.16 && !hour_dot(b - int2(1, 0))) lip = 1.12;
        else if (f.y > 0.82 && !hour_dot(b + int2(0, 1))) lip = 0.58;
        else if (f.x > 0.84 && !hour_dot(b + int2(1, 0))) lip = 0.72;
        return float4(saturate(gilt((b.y + f.y) / 7, (b.x + f.x) / 27 - (b.y + f.y) / 7 * 0.3, lip * (0.94 + 0.06 * flicker()))), 1);
    }
    // La sombra que tira, abajo a la derecha.
    float2 s = (px - at - max(2, round(2 * Scale))) / blk;
    if (hour_dot(int2(floor(s)))) return float4(0.2, 0.06, 0.03, 0.9);
    return 0;
}

// A heater shield: x across (-1..1), y down (0..1).
float shield_d(float2 u) {
    float side = u.y < 0.42 ? 1 : 1 - pow((u.y - 0.42) / 0.58, 1.7);
    return max(abs(u.x) - side, max(-u.y, u.y - 1));
}
float4 crest(float2 px, float4 box, uint level, float flash) {
    float d = max(1, round(2 * Scale));
    float2 g = floor((px - box.xy) / d), size = floor(box.zw / d);
    float2 u = float2((g.x + 0.5 - size.x / 2) / (size.x / 2), (g.y + 0.5) / size.y);
    float e = shield_d(u);
    if (e > 0) return 0;
    float rim = 2.2 / size.x;
    float y = u.y;
    // El borde de oro, el campo azul con su banda; adentro, LV y el numero.
    if (e > -rim) return float4(gilt(y, u.x * 0.3 + y * 0.2 + 1.2, (u.x < 0 ? 1.15 : 0.8) * (1 + flash)), 1);
    float3 col = lerp(float3(0.1, 0.2, 0.55), float3(0.04, 0.08, 0.25), y) * (1 + 0.6 * flash);
    if (e > -rim * 2) col *= 0.55;
    int2 c = int2(g - floor(float2(size.x / 2, 0)));
    // LV, chico, arriba.
    int2 t = c - int2(-6, 4);
    if (t.y >= 0 && t.y < 7 && t.x >= 0 && t.x < 11) { if (bit(t.x < 6 ? G_L : G_V, int2(t.x % 6, t.y))) return float4(float3(0.95, 0.8, 0.5) * (1 + flash), 1); }
    // El numero, doble.
    uint tens = level / 10 % 10, ones = level % 10;
    int wide = level >= 10 ? 23 : 11;
    int2 n = (c - int2(-wide / 2, 14));
    if (n.y >= 0 && n.y < 14 && n.x >= 0 && n.x < wide) {
        int2 k = n / 2;
        uint gl = level >= 10 ? (k.x < 6 ? DIG[tens] : DIG[ones]) : DIG[ones];
        if (bit(gl, int2(k.x % 6, k.y))) return float4(gilt(n.y / 14.0, n.x / 30.0 + 2, 1.1 + flash), 1);
    }
    return float4(col, 1);
}
// RENOWN and the steps to the next level.
float4 renown(float2 px, float4 box, uint got, float flash) {
    float d = max(1, round(Scale));
    int2 c = int2(floor((px - box.xy) / d));
    int top = int(floor((box.w / d - 7) / 2));
    const uint WORD[6] = { G_R, G_E, G_N, G_O, G_W, G_N };
    int2 t = c - int2(0, top);
    if (t.x < 36 && t.y >= 0 && t.y < 7) return bit(WORD[min(t.x / 6, 5)], int2(t.x % 6, t.y)) ? float4(0.91, 0.71, 0.3, 1) : 0;
    float from = 44, each = (box.z / d - from) / PER_LEVEL;
    float x = c.x - from;
    if (x < 0) return 0;
    uint i = uint(x / each);
    float in_ = x - i * each, mid = box.w / d / 2, h = 3;
    if (in_ > each - 3 || abs(c.y + 0.5 - mid) > h || i >= PER_LEVEL) return 0;
    bool edge = in_ < 1 || in_ > each - 4 || abs(c.y + 0.5 - mid) > h - 1;
    if (i < got || flash > 0.05) {
        float n = noise(float2(c.x * 0.15 - Time * 3, c.y * 0.6));
        return float4(fire_color(0.55 + 0.4 * n + flash * 0.4) * (edge ? 0.8 : 1.1), 1);
    }
    return edge ? float4(0.36, 0.29, 0.21, 1) : 0;
}

float4 overlay(float2 px) {
    here(State[12], State[13]);
    if (H.z == 0 || px.y < Grid.y || px.y >= Grid.w) return term(px);
    Bless = State[0].y;
    Wrath = State[0].z;

    // Arriba del panel (filas 2 a 7).
    float2 P = H.xy + float2((Wide ? 110 : 68) * Cell.x, Cell.y);
    if (px.x >= P.x && px.y >= P.y && px.x < P.x + 50 * Cell.x && px.y < P.y + 6 * Cell.y) {
        float4 r = State[2];
        uint done = uint(r.x), level = 1 + done / PER_LEVEL;
        float flash = saturate(r.y);
        float2 blk = max(2, round(float2(Cell.x, Cell.y * 0.72)));
        float2 at = P + float2(Cell.x, floor((5 * Cell.y - 7 * blk.y) / 2));
        float4 g = 0;
        if (px.y < P.y + 5 * Cell.y && px.x < P.x + 33 * Cell.x) g = hour(px, at, blk);
        else if (px.y < P.y + 5 * Cell.y && px.x >= P.x + 36 * Cell.x) g = crest(px, float4(P.x + 36.5 * Cell.x, P.y + 0.15 * Cell.y, 11 * Cell.x, 4.7 * Cell.y), level, flash);
        else if (px.y >= P.y + 5 * Cell.y) g = renown(px, float4(P.x + Cell.x, P.y + 5 * Cell.y, 47 * Cell.x, Cell.y), done % PER_LEVEL, flash);
        return g.a > 0 ? over(g, term(px)) : term(px);
    }
    if (any(px < H.xy) || any(px >= H.xy + H.zw)) return term(px);

    // Debajo hay marcas: ahi va el fondo de la columna de al lado.
    float4 under = term(float2(H.x + 1.5 * Cell.x, px.y));
    float raw = H.w / (ROWS * 8), z = raw >= 1 && frac(raw) < 0.3 ? floor(raw) : raw;
    float2 q = float2((px.x - H.x - H.z / 2) / z + COLS * 3, (px.y - H.y - (H.w - ROWS * 8 * z) / 2) / z);
    // El resplandor de la corona, ancho y suave (tambien fuera de la grilla).
    float4 cr = State[3];
    float2 hc = (q - float2(COLS * 3, ROWS * 4) - cr.xy + float2(0, cr.z * 0.3)) / (cr.z * float2(1.7, 1.15));
    float3 light = fire_color(0.5) * 0.08 * exp(-dot(hc, hc)) * flicker() * GLOW_;
    if (all(q >= 0) && q.x < COLS * 6 && q.y < ROWS * 8) {
        uint2 cell = uint2(q / float2(6, 8));
        int2 p = int2(floor(q)) - int2(cell * uint2(6, 8));
        float4 v = State[HEAD + cell.y * COLS + cell.x];
        if (bit(uint(v.w) & 63, p)) light += v.rgb;
        // El halo, suavizado entre celdas.
        float2 f = clamp(q / float2(6, 8) - 0.5, 0, float2(COLS, ROWS) - 1.001), w = frac(f);
        uint k = GLOWS + uint(f.y) * COLS + uint(f.x);
        light += lerp(lerp(State[k].rgb, State[k + 1].rgb, w.x), lerp(State[k + COLS].rgb, State[k + COLS + 1].rgb, w.x), w.y) * GLOW_;
    }

    // A los costados se apaga.
    float2 side = min(px - H.xy, H.xy + H.zw - px) / Scale;
    light *= smoothstep(0, 40, side.x) * smoothstep(0, 20, side.y);
    return float4(saturate(under.rgb + light), max(under.a, saturate(max(light.r, max(light.g, light.b)))));
}
