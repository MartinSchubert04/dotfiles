// Samurai bajo el arce rojo, en letras. Un ronin con sombrero de paja y capa roja, quieto bajo un arce
// enorme, en un claro negro: la copa en rojo, el tronco y el samurai en blanco, el pasto en ocre. Todo son
// caracteres de una grilla fina: los bordes con / | \ - _ y lo de adentro con letras que cambian solas,
// densas donde hay luz. La capa ondea con el viento (una onda que baja por la tela, mas fuerte en las
// rafagas), caen hojas (+ x *) que el viento lleva hacia la izquierda con su estela, y cada tanto cruza una
// linea de viento blanca, a veces con un rulo. Al abrir, las letras aparecen de derecha a izquierda.
//
// `scene.png` es la escena sacada del reel, una celda por pixel (140x78, celdas de 6x9 a la medida de la
// grilla): R el nivel (percentil de brillo dentro de su clase), G cuanto trazo tiene, B la clase * 8 + el
// borde (0 nada, 1 |, 2 -, 3 /, 4 \, 5 _).
// Clases: 0 vacio, 1 samurai, 2 tronco, 3 copa, 4 capa, 5 pasto.
//
// Escucha: escribir levanta el viento (la capa ondea mas y las hojas vuelan mas rapido). Abajo a la
// izquierda, como en el original: el viento, las hojas en el aire y cuantas letras hay; arriba a la
// derecha, el reloj de la escena.
#ifndef ROWS
#define ROWS 77         // filas de letras que se buscan en el alto del dibujo
#endif
#ifndef GLOW_
#define GLOW_ 1.0       // el resplandor de lo claro
#endif
#ifndef GAIN
#define GAIN 1.15      // brillo de las letras respecto de la referencia
#endif
#ifndef BONE
#define BONE float3(0.93, 0.92, 0.90)
#endif
#ifndef RED
#define RED float3(0.88, 0.25, 0.20)
#endif
#ifndef OLIVE
#define OLIVE float3(0.62, 0.56, 0.36)
#endif
#ifndef ORANGE
#define ORANGE float3(0.90, 0.65, 0.31)
#endif
#ifndef ASH
#define ASH float3(0.55, 0.55, 0.57)
#endif

// `n`, dicho de forma que el driver no pueda desenrollar el lazo.
uint upto(uint n) { return min(n, uint(Size.x)); }

// ---- Donde esta el splash ----
// Cada una de sus 40 filas empieza con un bloque cuyo color dice que fila es (azul; rojo 0x1a para el
// splash ancho, 0x1b para el angosto). Con dos alcanza para saber donde esta todo y el tamano de la celda.
float2 told() { return Cell; }
static float4 H;        // donde esta: x, y, ancho, alto en pixeles. Ancho 0: no esta en pantalla
static float2 Cell_;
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
void here(float4 h, float4 cell) { H = h; Cell_ = cell.xy; Wide = cell.z > 0; }

// ---- La fuente: 5x7 en una celda de 6x9 ----
static const uint2 FONT[61] = { uint2(0u, 0u), uint2(0u, 1u), uint2(2281701376u, 0u), uint2(132u, 0u), uint2(130u, 0u), uint2(134217856u, 0u), uint2(2285895808u, 0u), uint2(1015808u, 0u), uint2(3221225472u, 7u), uint2(32537600u, 0u), uint2(139432064u, 0u), uint2(720353952u, 0u), uint2(1413825536u, 4u), uint2(2736306176u, 3u), uint2(2749904896u, 7u), uint2(2719004672u, 3u), uint2(2214115328u, 3u), uint2(3004744704u, 5u), uint2(1662628864u, 4u), uint2(1108980736u, 0u), uint2(138574980u, 6u), uint2(2458136584u, 1u), uint2(2286032900u, 3u), uint2(3292822528u, 7u), uint2(2286030982u, 3u), uint2(353944576u, 1u), uint2(3772839936u, 3u), uint2(2874721280u, 2u), uint2(2736577040u, 7u), uint2(4329604u, 1u), uint2(138547332u, 1u), uint2(1109533200u, 0u), uint2(545392673u, 4u), uint2(136382600u, 2u), uint2(2290360450u, 0u), uint2(2216757326u, 3u), uint2(2424578318u, 3u), uint2(138481816u, 6u), uint2(3359903875u, 0u), uint2(272699664u, 4u), uint2(1145311297u, 0u), uint2(17732u, 0u), uint2(4473390u, 1u), uint2(524752836u, 1u), uint2(2471564582u, 5u), uint2(2736211502u, 3u), uint2(3809986095u, 3u), uint2(2472068654u, 5u), uint2(2738546222u, 3u), uint2(2515893578u, 2u), uint2(841097827u, 6u), uint2(2212165166u, 7u), uint2(2286031044u, 3u), uint2(3292807726u, 7u), uint2(2734952735u, 3u), uint2(301246856u, 2u), uint2(2735225919u, 3u), uint2(2736227404u, 3u), uint2(2216829471u, 0u), uint2(2433697326u, 1u), uint2(503315904u, 0u) };
static const uint DIG[10] = { 48, 52, 53, 54, 55, 56, 57, 58, 45, 59 };
static const uint B0[5] = { 1, 4, 3, 2, 5 };
static const uint B1[8] = { 5, 6, 7, 29, 22, 41, 9, 3 };
static const uint B2[16] = { 15, 12, 21, 19, 25, 39, 40, 37, 38, 33, 34, 24, 20, 10, 22, 9 };
static const uint B3[15] = { 14, 16, 13, 17, 18, 23, 26, 50, 35, 36, 42, 28, 27, 15, 12 };
static const uint B4[12] = { 45, 43, 44, 46, 47, 48, 49, 51, 50, 45, 43, 46 };
static const uint EDGE[6] = { 0, 30, 7, 31, 32, 8 };
static const uint GRASS[10] = { 32, 32, 32, 30, 32, 3, 1, 2, 30, 32 };
#define G_DOT 1
#define G_COMMA 2
#define G_PCT 50
#define G_t 20
#define G_s 26
#define G_w 27
#define G_i 22
#define G_n 18
#define G_d 28
#define G_l 24
#define G_e 16
#define G_a 14
#define G_v 25
#define G_r 19
#define G_STAR 11
#define G_PLUS 10
#define G_x 12
#define G_BAR 30
#define G_COLON 5
#define G_D0 48
#define G_BULLET 60

bool bit(uint g, int2 p) {
    if (any(p < 0) || p.x > 4 || p.y > 6) return false;
    uint i = uint(p.y) * 5 + uint(p.x);
    uint2 m = FONT[g];
    return ((i < 32 ? m.x >> i : m.y >> (i - 32)) & 1) != 0;
}

// ---- La grilla de letras y la escena ----
#define LEAVES 60
#define LEAF 8              // State[LEAF + 2i]: x, y (px de la referencia), vx, vy; [+1]: semilla, tipo, -, -
#define HEAD (LEAF + 2 * LEAVES)
#define COLS 200
#define MAXR 100
#define GLOWS (HEAD + COLS * MAXR)
static float Z;             // pixeles de pantalla por pixel de la letra
static float2 O;            // la esquina de la grilla
static uint Cols, Rows;
// La ventana de la referencia que cubre el mapa: el cuadro entero del reel (1290x1080).
#define WX 0.0
#define WY 0.0
#define WW 1290.0
#define WH (WW / 140 * 1.5 * 78)
static float F;             // pixeles de pantalla por pixel de la referencia
static float2 SO;           // donde cae el (0, 0) de la referencia
void grid() {
    Z = H.w / (9.0 * ROWS);
    float zi = max(1, round(Z));
    if (abs(Z - zi) < 0.18 * Z || Z < 1) Z = zi;          // cerca de un entero: pixeles limpios
    Cols = min(COLS, uint(H.z / (6 * Z)));
    Rows = min(MAXR, uint(H.w / (9 * Z)));
    O = H.xy + float2((H.z - Cols * 6 * Z) / 2, (H.w - Rows * 9 * Z) / 2);
    // La escena cubre el dibujo: en el ancho entra de lado a lado (se recorta arriba); en el angosto,
    // centrada entre el samurai y el tronco.
    F = max(H.z / WW, H.w / WH);
    float cx = clamp((820 - WX) * F - H.z / 2, 0, WW * F - H.z);
    SO = H.xy - float2(cx, 0) - float2(WX, WY) * F;
}
float2 cell_px(float2 c) { return O + (c + 0.5) * float2(6, 9) * Z; }
float2 to_ref(float2 px) { return (px - SO) / F; }
float2 from_ref(float2 r) { return SO + r * F; }

#define C_NONE 0
#define C_SAM 1
#define C_TRUNK 2
#define C_CANOPY 3
#define C_CAPE 4
#define C_GRASS 5
// El mapa es de 140x78 celdas de 6x9 sobre la ventana: a la medida de la grilla.
#define MAP_CELL float2(WW / 140, WW / 140 * 1.5)
struct Sc { uint cls, edge; float v, ink; };
Sc scene(float2 r) {
    Sc s;
    float2 c = floor((r - float2(WX, WY)) / MAP_CELL);
    uint4 a = uint4(round(image_at(0, c) * 255));
    s.cls = a.b / 8; s.edge = a.b % 8; s.ink = a.r / 255.0; s.v = a.g / 255.0;     // ink: brillo del reel; v: puesto en la clase
    if (s.cls > 5) s.cls = 0;
    return s;
}

// ---- El viento ----
// Rafagas lentas (0..1); escribir las sube.
float gust(float t) {
    float g = 0.12 + 0.75 * smoothstep(0.25, 0.85, noise(float2(t * 0.23, 3.7)));
    float typing = saturate(1 - KeyTime / 1.5) * Focus;
    return saturate(max(g, typing * 0.95));
}
static float G;

// La capa: una onda que baja por la tela, de los hombros a las rodillas, mas fuerte con la rafaga.
// Devuelve cuanto hay que correr la lectura (px de la referencia).
float2 cape_wave(float2 r) {
    if (r.x < 330 || r.x > 780 || r.y < 450) return 0;
    float w = smoothstep(470, 640, r.y) * (0.75 + 0.25 * smoothstep(900, 1000, r.y));
    float ph = 2 * PI * (r.y / 170 - r.x / 420 - Time / 1.25);
    float dx = w * (9 * G + 4.5 * sin(ph) + 2.0 * sin(2.3 * ph + 1.0));
    float dy = w * 2.0 * sin(ph + 1.9);
    return float2(dx, dy);
}
Sc scene_live(float2 r) {
    Sc s = scene(r);
    if (s.cls == C_SAM || s.cls == C_TRUNK || s.cls == C_CANOPY) return s;
    float2 d = cape_wave(r);
    if (dot(d, d) < 0.01) return s;
    Sc m = scene(r + d);
    // La capa se corre: donde llega, se ve; donde se fue, queda lo que hay detras (el vacio), salvo
    // que detras este el cuerpo: ahi la capa sigue tapando.
    if (m.cls == C_CAPE) return m;
    if (s.cls == C_CAPE && (m.cls == C_NONE || m.cls == C_GRASS)) return m;
    return s;
}

// Los alfabetos del reel: la copa y la capa casi solo $ 8 B (y algun & % # Q); los cuerpos $ & 8 Q #;
// lo tenue y los contornos, rayas. ($ 43, & 44, 8 45, B 46, Q 47, 0 48, # 49, % 50, @ 51)
static const uint CAN[12] = { 43, 43, 43, 45, 45, 45, 46, 46, 44, 50, 49, 47 };
static const uint BODY[10] = { 43, 43, 44, 44, 45, 45, 47, 49, 46, 48 };
static const uint THIN[6] = { 7, 30, 5, 31, 32, 7 };          // - | : / \ -
static const uint BLADE[3] = { 32, 30, 31 };                 // \ | /

float4 cell_at(uint2 c) {
    float2 px = cell_px(c);
    float2 r = to_ref(px);
    float h = hash2(float2(c) + 0.37);
    // La entrada: de derecha a izquierda, con letras al azar en el frente.
    float u = (px.x - H.x) / H.z;
    float at = 1.15 * (1 - u) + 0.32 * (h - 0.5) + 0.05;
    float age = Time - at;
    if (age < 0) return 0;
    Sc s = scene_live(r);
    if (s.cls == C_NONE) return 0;

    // Cada celda guarda su letra y la cambia muy de vez en cuando (cada 4 a 9 s, cada una a su tiempo),
    // siempre por otra del mismo alfabeto: como el reel, que cambia letras sueltas.
    float swap = floor(Time / (4 + 5 * h) + h * 7);
    float pick = hash1(c.x * 7919 + c.y * 104729 + uint(swap) * 31);
    float still = hash1(c.x * 131 + c.y * 977);           // lo que no cambia de la celda
    uint g;
    float ink = s.ink;
    float3 col;
    if (s.cls == C_GRASS) {
        // El pasto: rayas finas \ | / sueltas y tenues, sin letras.
        if (still > 0.12 + s.v * 0.45) return 0;
        g = BLADE[uint(frac(still * 7) * 2.99)];
        col = OLIVE * (0.38 + 0.3 * saturate(ink * 2)) * (0.85 + 0.3 * pick);
    } else if (s.cls == C_SAM || s.cls == C_TRUNK) {
        // El samurai y el tronco: gris claro parejo (~#b4b4b4) con luces mas claras; el tronco, denso,
        // con vetas oscuras donde el reel no tiene tinta.
        bool trunk = s.cls == C_TRUNK;
        float t = saturate((ink - 0.15) / 0.6);
        if (s.edge != 0) { g = EDGE[min(s.edge, 5)]; col = BONE * (0.55 + 0.15 * t); }
        else if (trunk && ink < 0.14) { g = still < 0.6 ? G_BAR : EDGE[4]; col = BONE * 0.3; }   // las vetas
        else { g = BODY[uint(pick * 10) % 10]; col = BONE * lerp(trunk ? 0.42 : 0.38, 0.7, t); }
    } else {
        // La copa y la capa: $ 8 B en rojos de #5a0f0f a #d23c3c segun la tinta del reel en esa celda;
        // lo muy tenue, rayas apagadas.
        bool cape = s.cls == C_CAPE;
        float t = pow(saturate((ink - 0.16) / 0.5 + (cape ? 0.08 : 0)), 1.3);
        col = lerp(float3(0.3, 0.045, 0.04), float3(0.74, 0.15, 0.13), t);
        if (s.edge != 0) g = EDGE[min(s.edge, 5)];
        else if (ink < 0.13) { g = THIN[uint(pick * 6) % 6]; col *= 0.75; }
        else g = CAN[uint(pick * 12) % 12];
    }
    col *= 0.94 + 0.12 * still;
    // El frente de la entrada: letras del mismo alfabeto, mas claras.
    if (age < 0.35) {
        float f = 1 - age / 0.35;
        g = CAN[uint(h * 977 + Time * 24) % 12];
        col = lerp(col, lerp(BONE, float3(1, 0.7, 0.68), h), f * 0.7);
    }
    return float4(col, g);
}

// ---- Las hojas ----
void leaf_spawn(inout float4 a, inout float4 b, uint i, bool anywhere) {
    float h1 = hash1(i * 13 + uint(Time * 61) * 7 + 1), h2 = hash1(i * 17 + uint(Time * 53) * 5 + 2);
    float h3 = hash1(i * 19 + uint(Time * 47) * 3 + 3);
    if (anywhere) a.xy = float2(WX + h1 * WW, WY + h2 * WH * 0.95);
    else if (h3 < 0.65) a.xy = float2(WX + h1 * WW, WY + h2 * 300);     // se sueltan de la copa
    else a.xy = float2(1300 + h1 * 40, h2 * 820);                        // o llegan de la derecha
    a.zw = float2(-(18 + 40 * h1), 6 + 16 * h2);
    float kind = h3 < 0.55 ? 0 : 1;
    b = float4(hash1(i * 23 + uint(Time * 29)), kind, 0, 1);
}
void leaf_step(uint i) {
    float4 a = Next[LEAF + 2 * i], b = Next[LEAF + 2 * i + 1];
    float dt = min(Delta, 0.1);
    if (b.w == 0) leaf_spawn(a, b, i, true);
    float s = b.x * 40;
    float2 flutter = float2(sin(Time * (1.3 + b.x) + s) * 14, cos(Time * (1.9 + b.x * 0.7) + s) * 9);
    a.xy += (a.zw * (0.45 + 1.2 * G) * float2(1, 0.8) + flutter) * dt;
    if (a.x < WX - 30 || a.y > 1090 || a.y < WY - 60) leaf_spawn(a, b, i, false);
    Next[LEAF + 2 * i] = a;
    Next[LEAF + 2 * i + 1] = b;
}

groupshared uint Letters, Flying;

[numthreads(1024, 1, 1)] void update(uint id : SV_GroupIndex) {
    scan_marks(id, 1024);
    if (id == 0) {
        float4 found;
        float2 size;
        locate(found, size);
        Next[0] = found;
        Next[1] = float4(size, found.z > 80 * size.x, 0);
        Letters = 0;
        Flying = 0;
    }
    AllMemoryBarrierWithGroupSync();
    here(Next[0], Next[1]);
    bool on = H.z > 0;
    G = gust(Time);
    grid();
    if (id < LEAVES) leaf_step(id);
    uint k, n = 0;
    if (on) [loop] for (k = id; k < Cols * Rows; k += 1024) {
        uint2 c = uint2(k % Cols, k / Cols);
        float4 v = cell_at(c);
        Next[HEAD + c.y * COLS + c.x] = v;
        n += v.w > 0 ? 1 : 0;
    }
    InterlockedAdd(Letters, n);
    AllMemoryBarrierWithGroupSync();
    // Las hojas van a la grilla, con su estela (hacia donde vienen), sobre lo oscuro.
    if (on && id < LEAVES) {
        float4 a = Next[LEAF + 2 * id], b = Next[LEAF + 2 * id + 1];
        float2 p = (from_ref(a.xy) - O) / (float2(6, 9) * Z);
        if (all(p >= 0) && p.x < Cols && p.y < Rows && Time > 0.6) {
            InterlockedAdd(Flying, 1);
            uint kind = uint(b.y);
            uint g = kind == 0 ? G_PLUS : kind == 1 ? G_x : G_STAR;
            float3 col = (kind == 2 ? float3(0.9, 0.8, 0.8) : lerp(RED, float3(1, 0.45, 0.4), b.x * 0.5)) * (0.4 + 0.35 * b.x);
            uint trail = kind == 1 ? uint(b.x * 2.99) : 0;
            [loop] for (uint j = 0; j <= trail; j++) {
                int2 q = int2(p) + int2(j, 0);
                if (q.x >= int(Cols)) break;
                uint at = HEAD + uint(q.y) * COLS + uint(q.x);
                float4 base = Next[at];
                if (base.w > 0) continue;
                float f = j == 0 ? 1 : 0.4 / (j * j);
                Next[at] = float4(col * f, g);
            }
        }
    }
    AllMemoryBarrierWithGroupSync();
    // El resplandor: lo claro, corrido.
    if (on) [loop] for (k = id; k < Cols * Rows; k += 1024) {
        int2 c = int2(k % Cols, k / Cols);
        float3 sum = 0;
        [loop] for (int y = -2; y <= 2; y++) [loop] for (int x = -3; x <= 3; x++) {
            int2 o = c + int2(x, y);
            if (any(o < 0) || o.x >= int(Cols) || o.y >= int(Rows)) continue;
            float4 v = Next[HEAD + o.y * COLS + o.x];
            if (v.w == 0) continue;
            uint2 m = FONT[uint(v.w)];
            float redish = saturate((v.r - v.g) * 3);
            sum += max(v.rgb - 0.06, 0) * (countbits(m.x) + countbits(m.y)) / 35.0 * exp(-(x * x / 4.5 + y * y / 2.2)) * (1 + 0.8 * redish);
        }
        Next[GLOWS + c.y * COLS + c.x] = float4(sum * 0.06, 0);
    }
    if (id == 0) Next[2] = float4(G, Flying, Letters, 0);
}

// ---- Las lineas de viento ----
// Una pasada cada tanto: entra por la derecha, cruza y se va por la izquierda; a veces hace un rulo.
float streak(float2 px, uint j) {
    float period = j == 0 ? 3.9 : 5.3, dur = 2.0;
    float t = Time + (j == 0 ? 1.7 : 3.1);
    uint n = uint(t / period);
    float tau = t - n * period;
    if (tau > dur || Time < 1.2) return 0;
    float hj = hash1(n * 7 + j * 131 + 5), hk = hash1(n * 11 + j * 71 + 9);
    float2 a = (px - H.xy) / H.w;            // en altos del dibujo
    float aspect = H.z / H.w;
    float y0 = 0.25 + 0.5 * hj;
    if (abs(a.y - y0) > 0.12) return 0;
    float head = aspect * 1.2 - (aspect * 2.2) * tau / dur;
    float len = aspect * 0.85;
    // El camino: una curva suave y = y(x); la distancia, corregida por la pendiente.
    float k1 = 3.1, k0 = hj * 6;
    float yc = y0 + 0.035 * sin(a.x * k1 + k0) + 0.02 * (a.x - head) / len;
    float slope = 0.035 * k1 * cos(a.x * k1 + k0) + 0.02 / len;
    float best = abs(a.y - yc) / sqrt(1 + slope * slope);
    float along = (a.x - head) / len;
    // El rulo: un anillo apoyado sobre el camino, en un punto del trazo.
    if (hk < 0.55) {
        float sl = 0.3 + 0.35 * hk, R = 0.008;
        float cx = head + sl * len;
        float2 c = float2(cx, y0 + 0.035 * sin(cx * k1 + k0) + 0.02 * sl - R * 1.35);
        float dr = abs(length((a - c) / float2(1, 1.35)) - R);
        if (dr < best) { best = dr; along = sl; }
    }
    if (along < 0 || along > 1) return 0;
    float d = best * H.w / Scale;            // px a 96 dpi
    float taper = smoothstep(0, 0.12, along) * pow(saturate(1 - along), 1.3);
    float life = smoothstep(0, 0.25, tau) * smoothstep(dur, dur - 0.45, tau);
    float core = smoothstep(1.1, 0.2, d), halo = exp(-d / 1.8) * 0.15;
    return (core + halo) * taper * life * 0.6;
}

// ---- Texto chico (con la fuente de las letras) ----
float4 glyph_at(float2 px, float2 at, uint g, float3 col) {
    int2 p = int2(floor((px - at) / Z));
    return bit(g, p - int2(0, 1)) ? float4(col, 1) : 0;
}
uint digit(uint v, uint place) { uint d = 1; [unroll] for (uint i = 0; i < 6; i++) if (i < place) d *= 10; return DIG[(v / d) % 10]; }

// Abajo a la izquierda: "wind 22%   leaves 196   letters 6,222"
float4 hud(float2 px) {
    float2 at = float2(O.x + 1 * 6 * Z, O.y + (Rows - 2) * 9 * Z);
    float2 q = (px - at) / (6 * Z);
    if (q.y < 0 || q.y >= 9.0 / 6 || q.x < 0 || q.x >= 40) return 0;
    uint i = uint(q.x);
    float4 st = State[2];
    uint w = uint(round(st.x * 100)), l = uint(st.y), t = uint(st.z);
    uint g = 0;
    float3 col = ASH * 0.8;
    // wind
    if (i == 0) g = G_w; else if (i == 1) g = G_i; else if (i == 2) g = G_n; else if (i == 3) g = G_d;
    else if (i >= 5 && i <= 7) {
        uint nd = w >= 100 ? 3 : w >= 10 ? 2 : 1;
        if (i - 5 < nd) g = digit(w, nd - 1 - (i - 5)); else if (i - 5 == nd) g = G_PCT;
    } else if (i == 8 && w >= 100) g = G_PCT;
    // leaves
    else if (i >= 12 && i <= 17) { static const uint L[6] = { G_l, G_e, G_a, G_v, G_e, G_s }; g = L[i - 12]; }
    else if (i >= 19 && i <= 21) { uint nd = l >= 100 ? 3 : l >= 10 ? 2 : 1; if (i - 19 < nd) g = digit(l, nd - 1 - (i - 19)); }
    // letters
    else if (i >= 25 && i <= 31) { static const uint T[7] = { G_l, G_e, G_t, G_t, G_e, G_r, G_s }; g = T[i - 25]; }
    else if (i >= 33) {
        // 6,222 / 12,895: con la coma de los miles
        uint k = i - 33, th = t / 1000, nd = th >= 10 ? 2 : th >= 1 ? 1 : 0;
        if (nd == 0) { if (k < 3) g = digit(t, 2 - k); }
        else if (k < nd) g = digit(th, nd - 1 - k);
        else if (k == nd) g = G_COMMA;
        else if (k <= nd + 3) g = digit(t % 1000, 2 - (k - nd - 1));
    }
    if (g == 0) return 0;
    return glyph_at(px, at + float2(i * 6 * Z, 0), g, col);
}
// Arriba a la derecha: "● t 05.50s"
float4 timer(float2 px) {
    float2 at = float2(O.x + (Cols - 12) * 6 * Z, O.y + 1 * 9 * Z);
    float2 q = (px - at) / (6 * Z);
    if (q.y < 0 || q.y >= 9.0 / 6 || q.x < 0 || q.x >= 11) return 0;
    uint i = uint(q.x);
    uint cs = uint(Time * 100), s = cs / 100;
    uint g = 0;
    float3 col = lerp(ORANGE, BONE, 0.45);
    if (i == 0) { g = G_BULLET; col = ORANGE; }
    else if (i == 2) g = G_t;
    else if (i == 4) g = digit(s % 100, 1);
    else if (i == 5) g = digit(s % 100, 0);
    else if (i == 6) g = G_DOT;
    else if (i == 7) g = digit(cs % 100, 1);
    else if (i == 8) g = digit(cs % 100, 0);
    else if (i == 9) g = G_s;
    if (g == 0) return 0;
    return glyph_at(px, at + float2(i * 6 * Z, 0), g, col * 0.9);
}

// El color de la letra en un pixel de la grilla (0 si ahi no hay tinta)
float3 lit_at(float2 b) {
    b = clamp(b, 0, float2(Cols * 6, Rows * 9) - 1);
    uint2 cell = uint2(b / float2(6, 9));
    int2 p = int2(b) - int2(cell * uint2(6, 9));
    float4 v = State[HEAD + cell.y * COLS + cell.x];
    return v.w > 0 && bit(uint(v.w), p - int2(0, 1)) ? v.rgb : 0;
}

float4 overlay(float2 px) {
    here(State[0], State[1]);
    if (H.z == 0 || px.y < Grid.y || px.y >= Grid.w) return term(px);
    if (any(px < H.xy) || any(px >= H.xy + H.zw)) return term(px);
    // Debajo hay marcas: ahi va el fondo.
    float4 under = px.x < H.x + Cell.x ? term(float2(H.x + 2.5 * Cell.x, px.y)) : term(px);
    grid();
    // El claro es negro: el fondo del dibujo se oscurece, sin borde duro.
    float2 e = min(px - H.xy, H.xy + H.zw - px) / (Cell.x * 3);
    under.rgb *= lerp(1, 0.05, saturate(min(e.x, e.y * 2)));
    float2 q = (px - O) / Z;
    float3 light = 0;
    if (all(q >= 0) && q.x < Cols * 6 && q.y < Rows * 9) {
        // Con Z entero, un pixel por pixel de la letra; si no, cuatro muestras.
        bool whole = abs(Z - round(Z)) < 0.01;
        uint taps = whole ? 1 : 4;
        [loop] for (uint i = 0; i < taps; i++) {
            float2 o = whole ? 0 : (float2(i & 1, i >> 1) - 0.5) * 0.5 / Z;
            float2 b = floor(q + o);
            float3 c = lit_at(b);
            // El trazo del reel es suave (letra chica escalada): alrededor de cada pixel de tinta, un
            // borde tenue de medio pixel, en vez de un resplandor grande.
            if (!any(c)) c = (lit_at(b + float2(1, 0)) + lit_at(b - float2(1, 0)) + lit_at(b + float2(0, 1)) + lit_at(b - float2(0, 1))) * 0.09;
            light += c / taps;
        }
        float2 f = clamp(q / float2(6, 9) - 0.5, 0, float2(Cols, Rows) - 1.001), w = frac(f);
        uint k = GLOWS + uint(f.y) * COLS + uint(f.x);
        light += lerp(lerp(State[k].rgb, State[k + 1].rgb, w.x), lerp(State[k + COLS].rgb, State[k + COLS + 1].rgb, w.x), w.y) * GLOW_;
    }
    float wnd = streak(px, 0) + streak(px, 1);
    light = lerp(light, float3(0.94, 0.94, 0.92), saturate(wnd));
    // Detras del texto chico, el dibujo se apaga: que se lea.
    float2 hb = (px - float2(O.x, O.y + (Rows - 2) * 9 * Z)) / (6 * Z);
    if (hb.x >= 0.5 && hb.x < 40 && hb.y >= -0.1 && hb.y < 1.6) light *= 0.12;
    float2 tb = (px - float2(O.x + (Cols - 12) * 6 * Z, O.y + 9 * Z)) / (6 * Z);
    if (tb.x >= -0.5 && tb.x < 10.5 && tb.y >= -0.1 && tb.y < 1.6) light *= 0.12;
    float4 t = hud(px);
    if (t.a == 0) t = timer(px);
    if (t.a > 0) light = t.rgb;
    return float4(saturate(under.rgb + light), max(under.a, saturate(max(light.r, max(light.g, light.b)))));
}
