// Moonwalker, in dots. An astronaut in an orange suit walks toward you, in place, on top of a moon barely taller than him;
// the moon rolls back under his boots, so he walks around it forever: craters, rocks and a flag climb its
// face and go over the top, every lap. He is a real suit (NASA's ACES: orange, white helmet, gold visor)
// moved by motion capture, rendered in Blender to sheets of frames (how each bit faces, and what it is
// made of) and lit here by the sun of the scene. The sun burns behind with its corona, the visor catches it, the stars twinkle.
//
// Every dot (DOT screen pixels) is lit from the sun and dithered with `bayer` into a few flat tones per
// material. It hears: the corona breathes with the bass and the stars twinkle with the treble. A command
// that ends flashes the visor (red if it failed).
//
// At the right of the panel, drawn here: the clock and the mission elapsed time (since the tab opened), in
// round dots.
#ifndef DOT
#define DOT 2           // screen pixels per dot, at 96 dpi
#endif
#ifndef SKY
#define SKY 0.85        // how bright the stars are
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

// State[0]: where it is. [1]: the cell, wide. [2]: when the last command ended, how many seen, failed
[numthreads(256, 1, 1)] void update(uint mark_id : SV_GroupIndex) {
    scan_marks(mark_id, 256);
    if (mark_id != 0) return;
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


#define RGB(h) float3(((h) >> 16 & 255) / 255.0, ((h) >> 8 & 255) / 255.0, ((h) & 255) / 255.0)
// Cinco tonos por material, de la sombra a la luz.
static const float3 PAL[45] = {
    RGB(0x000000), RGB(0x000000), RGB(0x000000), RGB(0x000000), RGB(0x000000),
    RGB(0x1E1F27), RGB(0x46444C), RGB(0x7A746D), RGB(0xB3AB9C), RGB(0xEDE5D2),     // luna
    RGB(0x3A170F), RGB(0x8C3214), RGB(0xD95E27), RGB(0xFF9446), RGB(0xFFD6A3),     // traje
    RGB(0x262A38), RGB(0x666C7E), RGB(0xADB2BB), RGB(0xE7E6E1), RGB(0xFFFFFF),     // blanco
    RGB(0x20140A), RGB(0x6B4116), RGB(0xC98D2C), RGB(0xF8D06A), RGB(0xFFF7DC),     // visor
    RGB(0x0F1015), RGB(0x1F2129), RGB(0x343741), RGB(0x535764), RGB(0x8A8E99),     // oscuro
    RGB(0x0E1936), RGB(0x1C3676), RGB(0x2D5BBE), RGB(0x5B8AE6), RGB(0xBBD0F7),     // bandera
    RGB(0x3A0A0A), RGB(0x8A1818), RGB(0xE23A3A), RGB(0xFF7A6A), RGB(0xFFD0C8),     // luz
    RGB(0x6E2410), RGB(0xD9531F), RGB(0xFF9A38), RGB(0xFFD66E), RGB(0xFFF7E3),     // sol
};
#define P_SUN 8
static const float3 CREAM = RGB(0xFCEBCB), NIGHT = RGB(0x8FA3D6);

// Un tono de la paleta, con trama entre los dos mas cercanos (bandas netas, bordes en puntos).
float3 pick(uint pal, float v, float b) {
    float x = saturate(v) * 4, i = floor(x), f = saturate((x - i - 0.5) * 1.7 + 0.5);
    return PAL[pal * 5 + uint(min(i + (f > b ? 1 : 0), 4))];
}

// ---- El cielo ----
float twinkle(float own) { return 0.5 + 0.5 * sin(Time * (0.8 + 2.6 * own) + own * 40) * (1 + 1.5 * (Audio.w * Hear)); }
float4 stars(float2 d) {
    // Una estrella en algunos cuadrados de 13 puntos.
    float2 g = floor(d / 13), at = floor(frac(d / 13) * 13), want = floor(float2(hash2(g + 3.1), hash2(g + 8.7)) * 11 + 1);
    float r = hash2(g + 1.7), own = hash2(g + 4.4);
    float4 col = 0;
    if (r < 0.32 && all(at == want)) col = float4(hash2(g + 9.9) < 0.3 ? CREAM : NIGHT, SKY * (0.35 + 0.65 * twinkle(own)));
    // Destellos: cruces que laten, mas raras.
    float2 G = floor(d / 61), o = d - (G * 61 + floor(float2(hash2(G + 2.2), hash2(G + 6.6)) * 45 + 8));
    if (hash2(G + 5.5) < 0.42) {
        float own2 = hash2(G + 7.3), p = pow(saturate(twinkle(own2)), 3), arm = round(1 + 3 * p);
        if ((o.x == 0 && abs(o.y) <= arm) || (o.y == 0 && abs(o.x) <= arm)) {
            float far = max(abs(o.x), abs(o.y));
            col = float4(far == 0 ? float3(1, 1, 1) : CREAM, SKY * (far == 0 ? 1 : 0.9 - far * 0.15));
        }
    }
    return col;
}

// La luz del sol y su corona (mas de 1: el disco).
float sun_glow(float2 q, out float disc) {
    float2 d = q - SUN;
    float r = length(d), R = 0.3;
    disc = 1 - r / R;
    if (r < R) return 2;
    float2 c = d / r;
    float breathe = 1 + 0.35 * (Audio.y * Hear);
    float rays = 0.55 + 0.6 * noise(c * 2.3 + Time * 0.06) * noise(c * 5.1 - Time * 0.09 + 4);
    float a = atan2(d.y, d.x) + Time * 0.02;
    float spikes = pow(abs(cos(a * 2)), 900) * 1.2 + pow(abs(cos(a * 2 + PI / 4)), 1400) * 0.7;
    float x = (r - R);
    return (exp(-x * 5.5 / breathe) * rays * 1.25 + spikes * exp(-x * 2.2 / breathe)) * saturate(x * 40);
}

// ---- Lo que va en el panel: numeros en puntos redondos ----
static const uint DIGIT[11] = { 0x7B6F, 0x2C97, 0x73E7, 0x73CF, 0x5BC9, 0x79CF, 0x79EF, 0x7249, 0x7BEF, 0x7BCF, 0x0410 };
bool digit(uint n, float2 p) { return all(p >= 0) && p.x < 3 && p.y < 5 && (DIGIT[n] >> (14 - uint(p.y) * 3 - uint(p.x))) & 1; }

// `show` en pelotitas iluminadas como la luna, `z` pixeles cada una. 10 son los dos puntos (angostos).
float4 balls(float2 px, float2 at, float z, uint show[9], uint count, float3 hot, bool blink, bool ghost) {
    float2 p = (px - at) / z, c = floor(p);
    if (any(p < 0) || p.y >= 5) return 0;
    // Cada digito ocupa 4 columnas, los dos puntos 2.
    uint i = 0;
    float x0 = 0;
    [loop] for (; i < count; i++) {
        float w = show[i] == 10 ? 2 : 4;
        if (c.x < x0 + w) break;
        x0 += w;
    }
    if (i >= count) return 0;
    float2 g = c - float2(x0 - (show[i] == 10 ? 1 : 0), 0);
    float2 f = frac(p) * 2 - 1;
    float r = length(f);
    if (r > 0.86 || g.x > 2) return 0;
    bool on = digit(show[i], g) && !(show[i] == 10 && blink && frac(Clock.z * 0.5) > 0.5);
    if (!on) return ghost && show[i] != 10 && r < 0.2 ? float4(PAL[5 * 5 + 2], 1) : 0;
    float3 n = float3(f / 0.86, 0);
    n.z = sqrt(saturate(1 - dot(n.xy, n.xy)));
    float l = 0.2 + 0.85 * saturate(dot(n, normalize(float3(0.6, -0.6, 0.8))));
    float b = bayer(floor(px / max(1, round(Scale))));
    return float4(l > 0.85 + (b - 0.5) * 0.2 ? CREAM : l > 0.45 + (b - 0.5) * 0.3 ? hot : PAL[2 * 5 + 1], 1);
}

float4 panel(float2 px) {
    float2 x0 = H.xy + float2(Wide ? 111 : 69, 0) * Cell;
    // El reloj, grande.
    float2 o = px - (x0 + float2(0, 1.5) * Cell);
    if (all(o >= 0) && o.x < 46 * Cell.x && o.y < 6 * Cell.y) {
        float z = floor(min(6 * Cell.y / 5, 46 * Cell.x / 18));
        uint hh = uint(Clock.x), mm = uint(Clock.y);
        uint show[9] = { hh / 10, hh % 10, 10, mm / 10, mm % 10, 0, 0, 0, 0 };
        return balls(px, x0 + float2(0, 1.5) * Cell, z, show, 5, PAL[2 * 5 + 3], true, false);
    }
    // La hora de la mision: T+ horas, minutos, segundos desde que se abrio.
    float2 m0 = x0 + float2(13, 28.5) * Cell;
    o = px - m0;
    if (all(o >= 0) && o.x < 36 * Cell.x && o.y < 2 * Cell.y) {
        float z = floor(min(2 * Cell.y / 5, 36 * Cell.x / 30));
        uint t = uint(Time), h = min(t / 3600, 99), mi = t / 60 % 60, s = t % 60;
        uint show[9] = { h / 10, h % 10, 10, mi / 10, mi % 10, 10, s / 10, s % 10, 0 };
        return balls(px, m0, z, show, 8, PAL[4 * 5 + 3], false, true);
    }
    return 0;
}

float4 overlay(float2 px) {
    here(State[0], State[1]);
    if (H.z == 0 || px.y < Grid.y || px.y >= Grid.w) return term(px);
    float4 p = panel(px);
    if (p.a > 0) return over(p, term(px));
    if (any(px < H.xy) || any(px >= H.xy + H.zw)) return term(px);

    // Debajo hay marcas: ahi va el fondo.
    float4 under = px.x < H.x + Cell.x ? term(float2(H.x + 2.5 * Cell.x, px.y)) : term(px);
    frame();
    float z = max(1, round(DOT * Scale));
    EDGE = 1.2 * z / U_;
    float2 d = floor((px - H.xy) / z), q = to_scene(H.xy + (d + 0.5) * z);
    float b = bayer(d), open = ease(Time / 1.4);
    float2 edge = min(px - H.xy, H.xy + H.zw - px) / Scale;
    float rim = smoothstep(0, 60, edge.x) * smoothstep(0, 30, edge.y);

    // El cielo: estrellas, la corona y el sol.
    float4 col = stars(d);
    col.a *= step(hash2(d + 9.1), rim);
    float disc, g = sun_glow(q, disc) * open;
    if (g >= 2) {
        float gran = noise((q - SUN) * 28 + Time * 0.4) * 0.18;
        col = float4(pick(P_SUN, 0.55 + 0.55 * sqrt(saturate(disc)) + gran - 0.09, b), 1);
    } else if (g * rim > b * 0.92 + 0.06) {
        float m = bayer(d.yx + 3) - 0.5;
        col = float4(g > 0.85 + m * 0.6 ? PAL[P_SUN * 5 + 3] : g > 0.4 + m * 0.3 ? PAL[P_SUN * 5 + 2] : PAL[P_SUN * 5 + 1], 1);
    }
    // La luna y el astronauta.
    Pose P = pose(Time);
    Px o = scene(q, P);
    if (o.m != M_NONE) {
        float l = lit(o);
        uint pal = o.m;
        if (o.m == M_VISOR) l = visor(o);
        if (o.m == M_FLAG && o.k > 1.5) { pal = M_WHITE; l = lit(o) * 0.45; }
        if (o.m == M_LAMP) l = frac(Time * 0.7) < 0.5 ? 0.75 : 0.3;
        if (o.m == M_DARK) l = l * 0.8 + 0.1;
        col = float4(pick(pal, l, b), 1);
        // El visor avisa cuando termina un comando.
        float since = Time - State[2].x;
        if (o.m == M_VISOR && since < 0.9 && hash2(d + floor(Time * 20)) < (1 - since / 0.9) * 0.7) col.rgb = State[2].z > 0 ? PAL[M_LAMP * 5 + 2] : float3(0.55, 1, 0.75);
    }

    // El polvo de los pasos.
    uint now = uint(Time / (STEP_T * 0.5));
    [loop] for (uint k = max(now, 3) - 3; k <= now; k++) [loop] for (uint i = 0; i < DUST; i++) {
        float age;
        float2 at = dust_at(k, i, age);
        if (age < 0 || age > 1.6 || dot(at, at) < 1.0 || Time < 1) continue;
        float2 dp = floor((to_px(at) - H.xy) / z);
        float fade = 1 - age / 1.6;
        float big = age < 0.7 && i % 2 == 0 ? 1 : 0;
        if (all(d >= dp) && all(d <= dp + big)) {
            if (hash1(k * 13 + i) < fade + 0.2) col = float4(pick(M_MOON, 0.55 + 0.4 * fade, b), 1);
        }
    }

    // El destello del visor: donde se refleja el sol, una cruz que late.
    float3 hv = normalize(LIGHT + float3(0, 0, 1));
    float2 spot = P.head + hv.xy * 0.235;
    float2 sd = d - floor((to_px(spot) - H.xy) / z);
    float flash = pow(saturate(0.5 + 0.5 * sin(Time * 2.1)), 6) * 0.8 + 0.25;
    float arm = round(flash * 9 * Scale / z * 2);
    if ((sd.x == 0 && abs(sd.y) <= arm) || (sd.y == 0 && abs(sd.x) <= arm) || (abs(sd.x) == abs(sd.y) && abs(sd.x) <= arm * 0.3))
        col = float4(max(abs(sd.x), abs(sd.y)) <= 1 ? float3(1, 1, 1) : PAL[4 * 5 + 4], 1);

    col.a *= open;
    return over(col, under);
}
