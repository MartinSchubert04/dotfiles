// Moonwalker, in characters. An astronaut in an orange suit walks toward you, in place, on top of a moon barely taller than him;
// the moon rolls back under his boots, so he walks around it forever: craters, rocks and a flag climb its
// face and go over the top, every lap. He is a real suit (NASA's ACES: orange, white helmet, gold visor)
// moved by motion capture, rendered in Blender to sheets of frames (how each bit faces, and what it is
// made of) and lit here by the sun of the scene. The sun burns behind, its rays drawn with / | \ -, the visor catches it, the stars twinkle.
//
// Every frame `update` lights the scene once per character of a grid (ROWS rows) and picks the character
// by how much light it gets; `overlay` draws them from a 5x7 bitmap font, with a halo around what shines.
// It hears: the corona breathes with the bass and the stars twinkle with the treble. A command that ends
// flashes the visor (red if it failed).
//
// In the panel, drawn here: the clock in big characters and the mission elapsed time (since the tab opened).
#ifndef GLOW_
#define GLOW_ 1         // the halo of what shines
#endif
#ifndef SKY
#define SKY 1           // how bright the stars are
#endif

// Before Etherm 0.12 there is no sound: silence.
#ifndef ETHERM_AUDIO
static const float4 Audio = 0, Beat = float4(0, 99, 0, 0);
float spectrum_at(float t) { return 0; }
float wave_at(float t) { return 0; }
#endif
// It only listens in the tab you are in, with this on screen.
static float Hear;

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

// ---- La escena (igual en los dos estilos) ----
// Unidades: el radio de la luna es 1, su centro el origen, y para arriba es +y. El astronauta mide ~1.75
// y camina en el lugar arriba de todo; la luna gira debajo a la misma velocidad que los pies, asi no patina.
// La hoja (la arma pack.py): tamano de un cuadro, cuantos por fila, cuantos, donde caen los pies, px de la
// hoja por unidad del modelo y unidades de la escena por unidad del modelo.
#ifndef FRAME
#define FRAME float2(95, 222)
#endif
#ifndef PER_ROW
#define PER_ROW 43
#endif
#ifndef COUNT
#define COUNT 32
#endif
#ifndef FEET
#define FEET float2(48, 212)
#endif
#ifndef PPU
#define PPU 105.0
#endif
#ifndef KS
#define KS 0.88
#endif
#ifndef FPS_ANIM
#define FPS_ANIM 24.0       // cuadros por segundo de la captura: un poco lento, como con poca gravedad
#endif
#ifndef GROUND_V
#define GROUND_V 0.62       // radianes por segundo de la luna: lo que avanzan los pies
#endif
#define STEP_T (COUNT / FPS_ANIM)   // segundos de un ciclo (dos pasos)
#ifndef FIT
#define FIT 5.05            // alto de la zona, en radios de la luna
#endif
#ifndef LOW
#define LOW 0.69            // donde va el centro de la luna, de arriba (0) a abajo (1)
#endif

#define M_NONE 0
#define M_MOON 1
#define M_SUIT 2
#define M_WHITE 3
#define M_VISOR 4
#define M_DARK 5
#define M_FLAG 6
#define M_LAMP 7

struct Px {
    uint m;         // material
    float3 n;       // normal (x a la derecha, y arriba, z hacia la camara)
    float k;        // cuanta luz le llega (albedo, sombra)
    float c;        // en la luna: 1 dentro de un crater, 2 en su borde
};

static float U_;            // pixeles por unidad
static float2 MC;           // centro de la luna en pixeles
static float2 SUN;          // el sol, en unidades
static float3 LIGHT;        // hacia el sol
static float EDGE;          // ancho del contorno, en unidades (0: sin contorno)

float2 rot(float2 p, float a) { float s = sin(a), c = cos(a); return float2(c * p.x - s * p.y, s * p.x + c * p.y); }

void frame() {
    U_ = H.w / FIT;
    MC = H.xy + float2(H.z * 0.40, H.w * LOW);
    float2 s = H.xy + float2(H.z * (Wide ? 0.80 : 0.86), H.w * (Wide ? 0.21 : 0.15));
    SUN = float2(s.x - MC.x, MC.y - s.y) / U_;
    LIGHT = normalize(float3(SUN - float2(0, 1.3), 1.9));
}
float2 to_scene(float2 px) { return float2(px.x - MC.x, MC.y - px.y) / U_; }
float2 to_px(float2 q) { return MC + float2(q.x, -q.y) * U_; }

float moon_angle() { return Time * GROUND_V; }

void hit(inout Px o, float2 xy, uint m, float k) { o.m = m; o.n = float3(xy, sqrt(saturate(1 - dot(xy, xy)))); o.k = k; o.c = 0; }
// Con contorno: el borde de cada pieza, oscuro, la separa de la que tiene atras.
void part(inout Px o, float2 d, float r, uint m, float k) {
    float l2 = dot(d, d), e = max(r - EDGE, 0);
    if (l2 < r * r) hit(o, d / r, m, l2 > e * e ? k * 0.3 : k);
}
void limb(inout Px o, float2 p, float2 a, float2 b, float r, uint m, float k) {
    float2 pa = p - a, ba = b - a;
    part(o, pa - ba * saturate(dot(pa, ba) / dot(ba, ba)), r, m, k);
}
void ball(inout Px o, float2 p, float2 c, float r, uint m, float k) { part(o, p - c, r, m, k); }
// Una caja de esquinas redondas (radio r) girada `ang`.
void slab(inout Px o, float2 p, float2 c, float2 b, float r, float ang, uint m, float k) {
    float2 l = rot(p - c, -ang), e = b - r, d = l - clamp(l, -e, e);
    float l2 = dot(d, d), w = max(r - EDGE, 0);
    if (l2 < r * r) hit(o, rot(d / r, ang), m, l2 > w * w ? k * 0.3 : k);
}

// La pose de este momento: el cuadro de la hoja, y donde esta el casco (para el reflejo del visor).
struct Pose {
    uint fr;
    float2 head;
};
Pose pose(float t) {
    Pose P;
    P.fr = uint(t * FPS_ANIM) % uint(COUNT);
    P.head = float2(0, 1 + 1.75 * 0.905);
    return P;
}

// El astronauta, de la hoja: el azul de la normal dice el material.
static const uint MAT[16] = { M_NONE, M_SUIT, M_SUIT, M_WHITE, M_VISOR, M_DARK, M_FLAG, M_SUIT, M_DARK, M_WHITE, M_WHITE, M_WHITE, M_WHITE, M_WHITE, M_WHITE, M_WHITE };
float4 suit_at(uint fr, float2 sp, out uint m) {
    m = M_NONE;
    if (any(sp < 0) || any(sp >= FRAME)) return 0;
    uint row = uint(PER_ROW);
    float2 at = float2(fr % row, fr / row) * FRAME + sp;
    if (image_at(0, at).a < 0.5) return 0;
    float4 n = image_at(1, at);
    m = MAT[min(uint(n.b * 255) / 16, 15)];
    return n;
}
void astronaut(inout Px o, float2 q, Pose P) {
    if (abs(q.x) > 0.8 || q.y < 0.8 || q.y > 3) return;
    float k = PPU / KS;
    float2 sp = float2(q.x, 1 - q.y) * k + FEET;
    uint m;
    float4 n = suit_at(P.fr, sp, m);
    if (m == M_NONE) return;
    float2 xy = n.xy * 2 - 1;
    o.m = m;
    o.n = float3(xy, sqrt(saturate(1 - dot(xy, xy))));
    o.k = m == M_DARK ? 0.8 : 1;
    o.c = 0;
    // El contorno: donde cambia el material o se termina el traje (con el ancho de EDGE).
    float e = max(EDGE * k, 0.75);
    uint a, b, c, d;
    suit_at(P.fr, sp + float2(e, 0), a);
    suit_at(P.fr, sp - float2(e, 0), b);
    suit_at(P.fr, sp + float2(0, e), c);
    suit_at(P.fr, sp - float2(0, e), d);
    if (EDGE > 0 && (a != m || b != m || c != m || d != m)) o.k *= 0.3;
}

// La luna gira sobre el eje x (de lado a lado): lo de adelante sube y se va por arriba, debajo de las botas.
// Del mundo a la luna y de vuelta.
float3 to_moon(float3 n, float a) { float s = sin(a), c = cos(a); return float3(n.x, n.y * c - n.z * s, n.y * s + n.z * c); }
float3 from_moon(float3 n, float a) { float s = sin(a), c = cos(a); return float3(n.x, n.y * c + n.z * s, -n.y * s + n.z * c); }

// Las piedras grandes (en la luna: lugar alrededor del eje, de lado, tamano) y la bandera.
static const float3 ROCKS[7] = { float3(0.4, 0.3, 0.06), float3(1.3, -0.45, 0.09), float3(2.2, 0.55, 0.05), float3(2.9, -0.2, 0.075), float3(3.9, 0.35, 0.055), float3(4.6, -0.6, 0.1), float3(5.5, 0.1, 0.065) };
#define FLAG_AT 1.75
#define FLAG_X 0.42

// Los crateres: direccion en la luna (de un hash) y radio.
float3 crater(uint i, out float r) {
    float az = hash1(i * 7 + 1) * 2 * PI, z = lerp(-1, 1, hash1(i * 7 + 2)), h = hash1(i * 7 + 3);
    r = 0.07 + 0.22 * h * h;
    float s = sqrt(1 - z * z);
    return float3(z, s * cos(az), s * sin(az));
}

// Un lugar de la luna (en su circulo de lado `x`, angulo `t`), en el mundo.
float3 on_moon(float t, float x, float lift) {
    float s = sqrt(max(1 - x * x, 0));
    return from_moon(float3(x, s * cos(t), s * sin(t)), moon_angle()) * (1 + lift);
}

void moon(inout Px o, float2 q) {
    float r2 = dot(q, q);
    if (r2 > 1.9 * 1.9) return;
    float a = moon_angle();
    float r = sqrt(r2);
    // El borde, con piedras chicas que pasan.
    float2 c = q / max(r, 1e-4);
    float3 rim = to_moon(float3(c, 0), a);
    float edge = 1 + 0.022 * (noise(rim.xy * 3.1 + rim.z * 5 + 7) - 0.5) + 0.012 * (noise(rim.yz * 9 + 2) - 0.5);
    if (r < edge) {
        float3 n = normalize(float3(q, sqrt(max(1 - r2, 0.0004))));
        float3 nl = to_moon(n, a);
        float k = 0.9 + 0.2 * noise(nl.xy * 7 + nl.z * float2(3, -4));
        // Mares: manchas grandes y oscuras.
        static const float4 MARE[3] = { float4(0.55, 0.45, 0.70, 0.42), float4(-0.6, -0.3, -0.74, 0.38), float4(0.1, -0.8, 0.58, 0.3) };
        [unroll] for (int m = 0; m < 3; m++) {
            float dm = length(nl - normalize(MARE[m].xyz));
            k *= 1 - 0.28 * smoothstep(MARE[m].w, MARE[m].w * 0.45, dm + 0.06 * noise(nl.xy * 9 + m * 5));
        }
        float3 nn = nl, cr_ = 0;
        [loop] for (uint i = 0; i < 26; i++) {
            float cr;
            float3 cc = crater(i, cr);
            float3 dv = nl - cc;
            float d = length(dv) / cr;
            if (d > 1.4) continue;
            float3 t = normalize(dv - dot(dv, nl) * nl + 1e-5);
            // Pendiente: el cuenco sube hacia afuera, el borde baja.
            float slope = d < 1 ? 1.6 * d : -1.6 * (1.4 - d) / 0.4 * 0.9;
            nn = normalize(nn - t * slope * 0.45);
            k *= d < 0.85 ? 0.84 : d < 1.1 ? 1.08 : 1;
            cr_.x = max(cr_.x, d < 0.85 ? 1 : d < 1.12 ? 2 : 0);
        }
        o.m = M_MOON;
        o.n = from_moon(nn, a);
        o.k = k;
        o.c = cr_.x;
        // La sombra del astronauta: el sol esta atras, arriba a la derecha; cae hacia adelante, a la izquierda.
        float2 sd = (q - float2(-0.2, 0.86)) / float2(0.34, 0.11);
        if (q.y > 0.6 && dot(sd, sd) < 1) o.k *= 0.35;
    }
    // Piedras grandes: se ven en la cara de adelante y asomando por el borde de arriba.
    [unroll] for (int j = 0; j < 7; j++) {
        float3 p = on_moon(ROCKS[j].x, ROCKS[j].y, ROCKS[j].z * 0.1);
        if (p.z < -0.35) continue;
        float2 d = q - p.xy;
        float rr = ROCKS[j].z * (p.z > 0 ? 1 : 0.9);
        if (dot(d, d) < rr * rr && (p.z > 0 || r > 0.995)) hit(o, d / rr, M_MOON, 0.95);
    }
    // La bandera: el palo sale de la luna, derecho para arriba en el lugar donde esta plantado.
    float3 base = on_moon(FLAG_AT, FLAG_X, 0), up = normalize(base);
    float2 b0 = base.xy, b1 = base.xy + up.xy * 0.66;
    bool front = base.z > -0.02;
    float2 pa = q - b0, ba = b1 - b0;
    float h = saturate(dot(pa, ba) / max(dot(ba, ba), 1e-6));
    if (length(pa - ba * h) < 0.013 && (front || r > 0.995)) hit(o, float2(0.6, 0.4), M_WHITE, 0.9);
    // La tela: de 0.64 a 0.95 del palo, hacia la derecha.
    float2 A = b0 + ba * 0.64, B = b0 + ba * 0.95;
    float u = (q.y - A.y) / (abs(B.y - A.y) > 1e-4 ? B.y - A.y : 1e-4);
    float v = (q.x - A.x - u * (B.x - A.x)) / 0.33;
    float wave = 0.03 * sin(v * 9 - Time * 2.2);
    if (u + wave > 0 && u + wave < 1 && v > 0 && v < 1 && (front || r > 0.995)) {
        o.m = M_FLAG;
        o.n = normalize(float3(-0.35 * cos(v * 9 - Time * 2.2), up.y * 0.5, 1));
        // Un parche redondo, claro, en la tela.
        float2 e = float2((v - 0.5) * 0.33, (u - 0.5) * 0.21);
        o.k = dot(e, e) < 0.048 * 0.048 ? 2 : 1;
    }
}

Px scene(float2 q, Pose P) {
    Px o;
    o.m = M_NONE; o.n = float3(0, 0, 1); o.k = 1; o.c = 0;
    moon(o, q);
    astronaut(o, q, P);
    return o;
}

// La luz de cada material (0..1), de un lado el sol y del otro un reflejo frio.
float lit(Px o) {
    float d = dot(o.n, LIGHT);
    float rim = pow(saturate(1 - o.n.z), 3) * saturate(-o.n.x * 0.8 - o.n.y * 0.2) * 0.35;
    float l = o.k * (0.07 + 0.95 * saturate(d));
    if (o.m == M_WHITE) l += pow(saturate(dot(reflect(-LIGHT, o.n), float3(0, 0, 1))), 18) * 0.5 * o.k;
    return l + rim;
}

// El visor: dorado, refleja el cielo, el sol y el suelo.
float visor(Px o) {
    float3 r = reflect(float3(0, 0, -1), o.n);
    float sun = pow(saturate(dot(r, LIGHT)), 60) * 2.5;
    float ground = smoothstep(-0.05, -0.3, r.y) * 0.45;
    float sky = 0.12 + 0.3 * saturate(r.x * 0.5 + r.y * 0.5);
    return saturate(sky + ground + sun + 0.15 * saturate(dot(o.n, LIGHT)));
}

// El polvo que levanta cada paso: sale del pie que despega y cae despacio (poca gravedad).
#define DUST 10
float2 dust_at(uint k, uint i, out float age) {
    float born = k * STEP_T * 0.5;
    age = Time - born;
    float side = (k & 1) ? -1 : 1;
    float2 v = float2(side * (0.1 + 0.35 * hash1(k * 31 + i * 3)), 0.12 + 0.45 * hash1(k * 31 + i * 3 + 1));
    float2 p0 = float2(side * (0.13 + 0.05 * hash1(k * 17 + i)), 1.0);
    return p0 + v * age + float2(0, -0.55) * age * age;
}


static const uint2 MASK[36] = { uint2(0, 0), uint2(0, 32768), uint2(0, 66560), uint2(132, 0), uint2(136, 0), uint2(4096, 1024), uint2(4096, 66560), uint2(65536, 3), uint2(31744, 248), uint2(102528, 1063), uint2(87168, 1195), uint2(97610, 84730), uint2(2872, 29505), uint2(56878, 127165), uint2(47104, 119180), uint2(50734, 119180), uint2(2081, 135233), uint2(8720, 8465), uint2(4228, 33825), uint2(0, 253952), uint2(82944, 141858), uint2(40960, 21), uint2(17732, 0), uint2(52782, 119245), uint2(4484, 115745), uint2(67118, 256032), uint2(69727, 119048), uint2(75970, 17148), uint2(64031, 119048), uint2(82182, 119183), uint2(2111, 67649), uint2(83502, 119179), uint2(116270, 98827), uint2(8322, 17474), uint2(67720, 66576), uint2(4255, 33825) };
#define G_SPACE 0
#define G_DOT_ 1
#define G_COMMA 2
#define G_TICK 3
#define G_BACK 4
#define G_COLON 5
#define G_SEMI 6
#define G_DASH 7
#define G_EQ 8
#define G_PLUS 9
#define G_STAR 10
#define G_HASH 11
#define G_PCT 12
#define G_AT 13
#define G_o 14
#define G_O 15
#define G_SLASH 16
#define G_BSLASH 17
#define G_BAR 18
#define G_UNDER 19
#define G_x 20
#define G_TILDE 21
#define G_HAT 22
#define G_LPAR 33
#define G_RPAR 34
#define G_T 35
#define G_0 23
static const uint RAMP[10] = { 0, 1, 5, 7, 8, 9, 10, 11, 12, 13 };

#define RGB(h) float3(((h) >> 16 & 255) / 255.0, ((h) >> 8 & 255) / 255.0, ((h) & 255) / 255.0)
// Cinco tonos por material, de la sombra a la luz.
static const float3 PAL[45] = {
    RGB(0x000000), RGB(0x000000), RGB(0x000000), RGB(0x000000), RGB(0x000000),
    RGB(0x2A2C38), RGB(0x55535C), RGB(0x8A847B), RGB(0xC2BAAA), RGB(0xF4EDDC),     // luna
    RGB(0x5A2414), RGB(0xA63C14), RGB(0xF06A22), RGB(0xFF9F55), RGB(0xFFDDB0),     // traje
    RGB(0x343A4C), RGB(0x767D90), RGB(0xB8BEC8), RGB(0xEEEEEA), RGB(0xFFFFFF),     // blanco
    RGB(0x3A2510), RGB(0x8A5A1C), RGB(0xD99A30), RGB(0xFFD670), RGB(0xFFF8E0),     // visor
    RGB(0x22242E), RGB(0x343844), RGB(0x4A4E5C), RGB(0x6A6E7C), RGB(0x9A9EA9),     // oscuro
    RGB(0x1A2A5A), RGB(0x2A4A9A), RGB(0x3D6FD6), RGB(0x6E9BF0), RGB(0xC4D6F8),     // bandera
    RGB(0x5A1010), RGB(0xA02020), RGB(0xFF4A40), RGB(0xFF8A7A), RGB(0xFFD8D0),     // luz
    RGB(0x8A3010), RGB(0xE85A1E), RGB(0xFFA040), RGB(0xFFDA78), RGB(0xFFFAEA),     // sol
};
#define P_SUN 8
static const uint MOON_G[8] = { G_DOT_, G_COLON, G_DASH, G_EQ, G_PLUS, G_STAR, G_HASH, G_HASH };
static const uint SUIT_G[4] = { G_x, G_STAR, G_HASH, G_HASH }, WHITE_G[4] = { G_o, G_O, G_0, G_AT },
    VISOR_G[4] = { G_DASH, G_EQ, G_EQ, G_HASH }, DARK_G[4] = { G_DOT_, G_COLON, G_DASH, G_EQ };
static const float3 CREAM = RGB(0xFCEBCB), NIGHT = RGB(0x9DB2E6);

float3 tone(uint pal, float v) {
    float x = saturate(v) * 4;
    uint i = min(uint(x), 3);
    return lerp(PAL[pal * 5 + i], PAL[pal * 5 + i + 1], x - i);
}

#define HEAD 8          // State[0]: where it is. [1]: the cell, wide. [2]: when the last command ended, how many, failed
#define COLS 140
#define ROWS 84
#define GLOWS (HEAD + COLS * ROWS)
static float Z;         // pixeles de pantalla por pixel de la grilla (cada caracter es de 6x8)
static float2 O;        // la esquina de la grilla
static uint Cols;
void grid() {
    Z = H.w / (ROWS * 8);
    Cols = min(COLS, uint(H.z / (6 * Z)));
    O = H.xy + float2((H.z - Cols * 6 * Z) / 2, 0);
}
float2 cell_px(float2 c) { return O + (c + 0.5) * float2(6, 8) * Z; }
int2 cell_of(float2 q) { return int2(floor((to_px(q) - O) / (float2(6, 8) * Z))); }

// ---- El cielo ----
float twinkle(float own) { return 0.5 + 0.5 * sin(Time * (0.8 + 2.6 * own) + own * 40) * (1 + 1.5 * (Audio.w * Hear)); }
// Las estrellas grandes, que en su mejor momento tiran brazos.
bool big_star(int2 c, out float p) {
    p = 0;
    float2 g = float2(c);
    if (hash2(g + 41.7) > 0.0028) return false;
    p = pow(saturate(twinkle(hash2(g + 7.3))), 3);
    return true;
}

// La luz del sol y su corona (2: el disco). `ray`: cuanto de eso son los rayos.
float sun_glow(float2 q, out float disc, out float ray) {
    float2 d = q - SUN;
    float r = length(d), R = 0.3;
    disc = 1 - r / R;
    ray = 0;
    if (r < R) return 2;
    float2 c = d / r;
    float breathe = 1 + 0.35 * (Audio.y * Hear);
    float rays = 0.55 + 0.6 * noise(c * 2.3 + Time * 0.06) * noise(c * 5.1 - Time * 0.09 + 4);
    float a = atan2(d.y, d.x) + Time * 0.02;
    float x = r - R;
    ray = (pow(abs(cos(a * 2)), 300) * 1.2 + pow(abs(cos(a * 2 + PI / 4)), 500) * 0.75) * exp(-x * 1.9 / breathe);
    return exp(-x * 5 / breathe) * rays * 1.25 + ray;
}

// Un caracter de la grilla: su color y cual (+ 128 si brilla con luz propia).
float4 cell_at(uint2 c, Pose P) {
    float2 q = to_scene(cell_px(c));
    float h = hash2(float2(c) + 0.37), open = ease(Time / 1.4);
    float2 side = min(cell_px(c) - H.xy, H.xy + H.zw - cell_px(c)) / Scale;
    float rim = smoothstep(0, 50, side.x) * smoothstep(0, 24, side.y);

    Px o = scene(q, P);
    // Cerca de algo, cuanto de la celda tapa (3x3 muestras): en los bordes va un caracter con la forma del borde.
    uint cnt = o.m != M_NONE ? 9 : 0;
    float2 cen = 0;
    if (dot(q, q) < 1.72 * 1.72 || (abs(q.x) < 0.7 && q.y > 0.85 && q.y < 2.95)) {
        float2 sub = float2(6, 8) * Z / U_ / 3;
        Px first = o;
        cnt = 0;
        [loop] for (uint j = 0; j < 9; j++) {
            float2 d = float2(float(j % 3) - 1, 1 - float(j / 3));
            Px s = o;
            if (j != 4) s = scene(q + d * sub, P);
            if (s.m == M_NONE) continue;
            if (cnt == 0 || (j == 4)) first = s;
            cnt++;
            cen += d;
        }
        if (cnt > 0) o = first;
    }
    if (cnt > 0) {
        float l = lit(o);
        uint pal = o.m;
        if (o.m == M_VISOR) l = visor(o);
        if (o.m == M_FLAG && o.k > 1.5) { pal = M_WHITE; l *= 0.6; }
        if (o.m == M_LAMP) l = frac(Time * 0.7) < 0.5 ? 0.9 : 0.3;
        if (o.m == M_DARK) l = l * 0.8 + 0.1;
        // El traje no llega al crema: con el sol de frente quedaria lavado.
        float v = o.m == M_MOON ? 0.2 + 0.8 * l : o.m == M_SUIT ? 0.12 + 0.66 * l : 0.3 + 0.75 * l;
        float3 col = tone(pal, v);
        uint g = RAMP[clamp(uint(round(1.5 + l * 8 + (h - 0.5) * 0.9)), 1, 9)];
        // Cada material con su textura de caracteres; la luz la da el color.
        uint i = clamp(uint(l * 4 + (h - 0.5) * 0.6), 0, 3);
        if (o.m == M_MOON) g = o.c == 2 && l > 0.2 ? (l > 0.6 ? G_O : G_o) : MOON_G[clamp(uint(round(l * 7.5 + (h - 0.5) * 0.9 - (o.c == 1) * 1.5)), 0, 7)];
        if (o.m == M_SUIT) g = SUIT_G[i];
        if (o.m == M_WHITE) g = WHITE_G[i];
        if (o.m == M_VISOR) g = l > 0.92 ? G_AT : VISOR_G[i];
        if (o.m == M_DARK) g = DARK_G[i];
        if (o.m == M_FLAG) g = o.k > 1.5 ? G_O : G_x;
        if (o.m == M_LAMP) g = G_STAR;
        if (cnt < 9) {
            // El borde: la direccion de lo que tapa dice cual.
            float2 n = cen / cnt;
            float a = atan2(n.y, n.x) * 180 / PI, f = cnt / 9.0;
            if (cnt <= 2 || length(n) < 0.05) g = n.y > 0.3 ? G_TICK : G_DOT_;
            else if (abs(a) < 28) g = G_LPAR;
            else if (abs(a) > 152) g = G_RPAR;
            else if (a < -62 && a > -118) g = f < 0.45 ? G_UNDER : G_DASH;
            else if (a > 62 && a < 118) g = f < 0.45 ? G_TICK : G_DASH;
            else g = (a < 0) == (abs(a) < 90) ? G_SLASH : G_BSLASH;
            col = tone(pal, v);
        }
        if (o.m == M_VISOR) {
            float since = Time - State[2].x;
            if (since < 0.9 && hash1(c.x * 131 + c.y * 7 + uint(Time * 20)) < (1 - since / 0.9) * 0.8) col = State[2].z > 0 ? PAL[M_LAMP * 5 + 2] : float3(0.55, 1, 0.75);
        }
        return float4(col * open, g + (o.m == M_LAMP ? 128 : 0));
    }

    // El polvo de los pasos.
    if (q.y > 0.9 && q.y < 1.9 && q.x < 0.2 && q.x > -1.6 && Time > 1) {
        uint now = uint(Time / (STEP_T * 0.5));
        [loop] for (uint k = max(now, 3) - 3; k <= now; k++) [loop] for (uint i = 0; i < upto(DUST); i++) {
            float age;
            float2 at = dust_at(k, i, age);
            if (age < 0 || age > 1.6 || dot(at, at) < 1.0 || any(cell_of(at) != int2(c))) continue;
            float fade = 1 - age / 1.6;
            float vy = 0.18 + 0.55 * hash1(k * 31 + i * 3 + 1) - 1.1 * age;
            return float4(tone(M_MOON, 0.5 + 0.5 * fade), vy > 0.15 ? G_TICK : vy < -0.15 ? G_COMMA : G_DOT_);
        }
    }

    // El sol, la corona y sus rayos.
    float disc, ray, g = sun_glow(q, disc, ray) * open;
    if (g >= 2) {
        float gran = noise((q - SUN) * 30 + Time * 0.5);
        uint glyph = disc > 0.3 ? (gran > 0.45 ? G_AT : G_HASH) : disc > 0.1 ? G_HASH : G_STAR;
        return float4(tone(P_SUN, 0.55 + 0.32 * sqrt(saturate(disc)) + 0.08 * gran), glyph + 128);
    }
    g *= rim;
    if (ray * rim > 0.28 + h * 0.2 && ray > g * 0.5) {
        // Los rayos, con el caracter de su direccion.
        float a = frac(atan2(q.y - SUN.y, (q.x - SUN.x) * 0.75) / PI + 1.0625);
        uint glyph = a < 0.25 ? G_DASH : a < 0.5 ? G_SLASH : a < 0.75 ? G_BAR : G_BSLASH;
        return float4(tone(P_SUN, 0.35 + 0.5 * saturate(ray)), glyph + 128);
    }
    if (g > 0.1 + h * 0.3) {
        uint glyph = g < 0.3 ? G_DOT_ : g < 0.5 ? G_COLON : g < 0.75 ? G_PLUS : g < 1.05 ? G_STAR : G_HASH;
        return float4(tone(P_SUN, 0.1 + 0.75 * saturate(g)), glyph + 128);
    }

    // Las estrellas: un punto que a veces es + o *, y algunas grandes con brazos - y |.
    float p;
    if (big_star(int2(c), p)) return float4((p > 0.6 ? float3(1, 1, 1) : CREAM) * SKY * (0.5 + 0.5 * p) * rim * open, (p > 0.5 ? G_STAR : G_PLUS) + 128);
    [unroll] for (int k = 0; k < 4; k++) {
        int2 d = int2(k == 0 ? 1 : k == 1 ? -1 : 0, k == 2 ? 1 : k == 3 ? -1 : 0);
        if (big_star(int2(c) + d, p) && p > 0.45) return float4(CREAM * SKY * p * 0.8 * rim * open, (k < 2 ? G_DASH : G_BAR) + 128);
    }
    if (h < 0.022) {
        float own = hash2(float2(c) + 4.4), t = twinkle(own);
        uint glyph = t > 0.85 ? G_PLUS : t > 0.35 ? G_DOT_ : G_TICK;
        float3 col = (hash2(float2(c) + 9.9) < 0.3 ? CREAM : NIGHT) * SKY * (0.3 + 0.6 * t);
        return float4(col * rim * open, glyph + 128);
    }
    return 0;
}

[numthreads(1024, 1, 1)] void update(uint id : SV_GroupIndex) {
    scan_marks(id, 1024);
    if (id == 0) {
        float4 found;
        float2 size;
        locate(found, size);
        Next[0] = found;
        Next[1] = float4(size, found.z > 80 * size.x, 0);
        float4 s = Next[2];
        if (Frame == 0) s = float4(-99, Shell.w, 0, 0);
        if (Shell.w != s.y) s = float4(Time, Shell.w, Shell.z != 0, 0);
        Next[2] = s;
    }
    AllMemoryBarrierWithGroupSync();
    here(Next[0], Next[1]);
    bool on = H.z > 0;
    frame();
    grid();
    EDGE = 0.45 * 6 * Z / U_;
    Pose P = pose(Time);
    uint k;
    if (on) [loop] for (k = id; k < Cols * ROWS; k += 1024) {
        uint2 c = uint2(k % Cols, k / Cols);
        Next[HEAD + c.y * COLS + c.x] = cell_at(c, P);
    }
    // El destello del visor: una cruz de caracteres donde se refleja el sol.
    AllMemoryBarrierWithGroupSync();
    if (id == 0 && on) {
        float3 hv = normalize(LIGHT + float3(0, 0, 1));
        int2 at = clamp(cell_of(P.head + hv.xy * 0.25), 3, int2(Cols, ROWS) - 4);
        float flash = pow(saturate(0.5 + 0.5 * sin(Time * 2.1)), 6);
        int arm = int(round(flash * 2.4));
        Next[HEAD + at.y * COLS + at.x] = float4(1, 1, 1, G_STAR + 128);
        for (int j = 1; j <= arm; j++) {
            float4 w = float4(PAL[4 * 5 + 4] * (1.1 - j * 0.25), 128);
            Next[HEAD + at.y * COLS + at.x + j] = w + float4(0, 0, 0, G_DASH);
            Next[HEAD + at.y * COLS + at.x - j] = w + float4(0, 0, 0, G_DASH);
            Next[HEAD + (at.y + j) * COLS + at.x] = w + float4(0, 0, 0, G_BAR);
            Next[HEAD + (at.y - j) * COLS + at.x] = w + float4(0, 0, 0, G_BAR);
        }
    }
    AllMemoryBarrierWithGroupSync();
    // El halo: lo que brilla, corrido. Lo que tiene luz propia, mucho mas.
    if (on) [loop] for (k = id; k < Cols * ROWS; k += 1024) {
        int2 c = int2(k % Cols, k / Cols);
        float3 sum = 0;
        [loop] for (int y = -2; y <= 2; y++) [loop] for (int x = -3; x <= 3; x++) {
            int2 o = c + int2(x, y);
            if (any(o < 0) || o.x >= int(Cols) || o.y >= ROWS) continue;
            float4 v = Next[HEAD + o.y * COLS + o.x];
            uint g = uint(v.w);
            uint2 m = MASK[g & 127];
            float own = g >= 128 ? 1.4 : 0.3;
            sum += max(v.rgb - 0.25, 0) * own * (countbits(m.x) + countbits(m.y)) / 35.0 * exp(-(x * x / 3.8 + y * y / 2.1));
        }
        Next[GLOWS + c.y * COLS + c.x] = float4(sum * 0.06, 0);
    }
}

bool bit(uint glyph, int2 p) {
    if (any(p < 0) || p.x > 4 || p.y > 6) return false;
    uint2 m = MASK[glyph];
    uint i = p.y * 5 + 4 - p.x;
    return (i < 17 ? m.x >> i : m.y >> (i - 17)) & 1;
}

// ---- El panel: el reloj en caracteres grandes y la hora de la mision ----
// Cada pixel de un digito grande es un caracter: @ arriba, # y * abajo; los apagados, un punto.
float4 clock(float2 px, float2 at) {
    float z = max(1, round(Cell.y / 8.5));
    float2 big = float2(6, 8) * z;
    float2 c = floor((px - at) / big);
    if (any(c < 0) || c.x >= 30 || c.y >= 7) return 0;
    uint i = uint(c.x) / 6;
    uint hh = uint(Clock.x), mm = uint(Clock.y);
    uint show[5] = { hh / 10, hh % 10, 10, mm / 10, mm % 10 };
    int2 f = int2(c.x - i * 6, c.y);
    bool on = show[i] == 10 ? (f.x == 2 && (f.y == 2 || f.y == 5) && frac(Clock.z * 0.5) < 0.5) : bit(G_0 + show[i], f);
    int2 p = int2(floor((px - at - c * big) / z));
    if (!on) return show[i] != 10 && f.x < 5 && bit(G_DOT_, p) ? float4(PAL[5 * 5 + 2], 1) : 0;
    uint glyph = f.y < 3 ? G_AT : G_HASH;
    return bit(glyph, p) ? float4(lerp(PAL[2 * 5 + 4], PAL[2 * 5 + 2], f.y / 6.0), 1) : 0;
}
// "T+00:12:34", desde que se abrio la pestaña.
float4 met(float2 px, float2 at) {
    float z = max(1, floor(Cell.y / 8));
    float2 o = px - at - float2(0, floor((Cell.y - 7 * z) / 2));
    int2 p = int2(floor(o / z));
    if (any(p < 0) || p.y > 6) return 0;
    uint i = uint(p.x) / 6;
    if (i >= 10) return 0;
    uint t = uint(Time), h = min(t / 3600, 99), mi = t / 60 % 60, s = t % 60;
    uint show[10] = { G_T, G_PLUS, G_0 + h / 10, G_0 + h % 10, G_COLON, G_0 + mi / 10, G_0 + mi % 10, G_COLON, G_0 + s / 10, G_0 + s % 10 };
    return bit(show[i], int2(p.x % 6, p.y)) ? float4(i < 2 ? PAL[2 * 5 + 2] : PAL[4 * 5 + 3], 1) : 0;
}

float4 overlay(float2 px) {
    here(State[0], State[1]);
    if (H.z == 0 || px.y < Grid.y || px.y >= Grid.w) return term(px);

    float2 x0 = H.xy + float2(Wide ? 111 : 69, 0) * Cell;
    float4 t = clock(px, x0 + float2(0, 0.9) * Cell);
    if (t.a == 0) t = met(px, x0 + float2(15, 29) * Cell);
    if (t.a > 0) return over(t, term(px));
    if (any(px < H.xy) || any(px >= H.xy + H.zw)) return term(px);

    // Debajo hay marcas: ahi va el fondo.
    float4 under = px.x < H.x + Cell.x ? term(float2(H.x + 2.5 * Cell.x, px.y)) : term(px);
    grid();
    float2 q = (px - O) / Z;
    if (q.x < 0 || q.x >= Cols * 6 || q.y >= ROWS * 8) return under;

    float3 light = 0;
    [unroll] for (uint i = 0; i < 4; i++) {
        float2 b = clamp(floor(q + (float2(i & 1, i >> 1) - 0.5) * 0.5 / Z), 0, float2(Cols * 6, ROWS * 8) - 1);
        uint2 cell = uint2(b / float2(6, 8));
        int2 p = int2(b) - int2(cell * uint2(6, 8));
        float4 v = State[HEAD + cell.y * COLS + cell.x];
        uint glyph = uint(v.w) & 127;
        float on = bit(glyph, p) ? 1 : bit(glyph, p - int2(0, 1)) ? 0.3 : bit(glyph, p + int2(1, 0)) || bit(glyph, p - int2(1, 0)) ? 0.2 : 0;
        light += v.rgb * on / 4;
    }
    // El halo, suavizado entre celdas.
    float2 f = clamp(q / float2(6, 8) - 0.5, 0, float2(Cols, ROWS) - 1.001), w = frac(f);
    uint k = GLOWS + uint(f.y) * COLS + uint(f.x);
    light += lerp(lerp(State[k].rgb, State[k + 1].rgb, w.x), lerp(State[k + COLS].rgb, State[k + COLS + 1].rgb, w.x), w.y) * GLOW_;

    return float4(saturate(under.rgb + light), max(under.a, saturate(max(light.r, max(light.g, light.b)))));
}
