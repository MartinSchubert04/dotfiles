// El ojo. Un solo ojo humano, grande, hecho de letras, que te mira. Sigue al mouse mientras se mueve; cuando
// escribis, mira la ultima letra que pusiste: gana lo que paso mas cerca en el tiempo. Si no pasa nada, se queda
// donde estaba, con los micro movimientos de un ojo de verdad, y cada tanto mira para otro lado; si nadie lo usa
// por un rato le pesan los parpados. Parpadea solo (rapido al cerrar, lento al abrir) y los parpados siguen a la
// mirada: el de arriba baja cuando mira abajo. La pupila respira, se achica cuando lee y, con musica, se abre
// con los graves.
//
// `update` lleva la mirada (resortes con amortiguamiento critico, iguales a cualquier cantidad de cuadros), el
// parpadeo y la pupila, y despues calcula cada caracter de una grilla de letras de 6x8: su color y su letra
// (densas en lo claro, finas en la sombra, / | \ en las pestanas y en el borde de los parpados). La mirada es una
// rotacion de verdad: el iris es un disco dentro de una esfera, y se achata al mirar de costado; el brillo de la
// cornea queda donde lo pone la luz, no pegado al iris. `overlay` dibuja las letras con un poco de aberracion
// cromatica y su resplandor, y en el panel la hora, lo que esta mirando, los parpadeos y la pupila.
#ifndef FAKE_TARGET
#define FAKE_TARGET 0   // 1: un mouse y un cursor de mentira que se turnan, para probar con --check-design
#endif
#ifndef CA
#define CA 0.8          // aberracion cromatica, en pixeles de las letras
#endif
#ifndef GLOW_
#define GLOW_ 1         // el resplandor del iris y del brillo
#endif
#ifndef IDLE
#define IDLE 6.0        // segundos sin nada para que empiece a mirar alrededor
#endif
#ifndef IRIS
#define IRIS float3(0.886, 0.204, 0.247)
#endif
#ifndef BONE
#define BONE float3(0.925, 0.898, 0.863)
#endif
#ifndef BLOOD
#define BLOOD float3(0.549, 0.11, 0.141)
#endif
#ifndef RULE
#define RULE float3(0.294, 0.204, 0.216)
#endif
#ifndef PANEL
#define PANEL float2(110, 68)       // columna del panel (desde la primera del dibujo), ancho y angosto
#endif
#ifndef GAZE_AT
#define GAZE_AT float3(14, 26, 36)  // los ○ de "fixed on", desde el panel
#endif
#ifndef GAZE_LEN
#define GAZE_LEN float3(7, 5, 9)
#endif

// Antes de Etherm 0.12 no hay sonido: silencio.
#ifndef ETHERM_AUDIO
static const float4 Audio = 0, Beat = float4(0, 99, 0, 0);
#endif
// Solo escucha en la pestaña en la que estas, con esto en pantalla.
static float Hear;

// Una letra de 5x7 por indice: los bits de cada fila, de arriba abajo.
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

// `n`, dicho de forma que el driver no pueda desenrollar el loop.
uint upto(uint n) { return min(n, uint(Size.x)); }

// El splash empieza cada una de sus 40 filas con un bloque cuyo color dice que fila es (azul; rojo 0x1a en el
// splash ancho, 0x1b en el angosto). Con dos alcanza para saber donde esta todo y el tamaño de una celda, tambien
// despues de que corrio para arriba o en la vista chica de Settings. No se ven: el overlay pinta el fondo encima.
float2 told() { return Cell; }
static float4 H;        // donde esta: x, y, ancho, alto en pixeles. 0 de ancho: no esta en pantalla
static float2 Cell_;    // la celda, medida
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

// La grilla de letras: cuantas entran como mucho. Cada letra es de 6x8 pixeles virtuales; un pixel virtual es
// uno de pantalla (o dos, con pantallas de mucho dpi), asi las letras quedan nitidas.
#define MAXC 176
#define MAXR 104
#define HEAD 16
#define GLOWS (HEAD + MAXC * MAXR)

// State:
// [0] la mirada: yaw, pitch (radianes; pitch positivo arriba) y sus velocidades
// [1] adonde va: yaw, pitch; que mira (1 el mouse, 2 el cursor); cuanto falta para saltar al nuevo
// [2] parpadeo: segundos desde que empezo, cuanto falta para el proximo, cuantos van
// [3] micro sacadas: el desvio (yaw, pitch) y sus velocidades
// [4] adonde va el desvio (yaw, pitch); cuanto falta para la proxima; cuanto falta para mirar a otro lado
// [5] mirar a otro lado: yaw, pitch, cuanto le queda mirando; sueño (0..1)
// [6] pupila y su velocidad; que mostraba el panel; cuanto le queda a una sacada
// [8] lo que usan las letras: yaw, pitch, cerrado (0..1), pupila
// [9] sueño, que muestra el panel (1 mouse, 2 cursor, 3 otro lado), parpadeos
// [10] el mouse o cursor de mentira (x, y, cual), para la cruz de --check-design
// [12], [13] el lugar y la celda; [14] columnas, filas, pixeles por pixel virtual, medio ancho del ojo

static uint2 GC;        // columnas y filas de letras
static float Z, Wv;     // pixeles de pantalla por pixel virtual; medio ancho del ojo en pixeles virtuales

void grid_() {
    float zi = max(1, round(H.w / 800));
    Z = max(zi, H.w / (8 * MAXR));
    GC = uint2(min(uint(H.z / (6 * Z)), MAXC), min(uint(H.w / (8 * Z)), MAXR));
    Wv = min(0.86 * GC.x * 3, 1.05 * GC.y * 4);
}

// Un resorte con amortiguamiento critico, exacto para cualquier paso: llega sin pasarse.
void spring(inout float x, inout float v, float to, float w, float dt) {
    float d = x - to, k = v + w * d, e = exp(-w * dt);
    x = to + (d + k * dt) * e;
    v = (v - w * k * dt) * e;
}
float rnd(uint salt) { return hash1(Frame * 9781u + salt * 6271u + uint(Seed * 65536)); }

// Cuanto esta cerrado el parpado, `t` segundos despues de empezar a parpadear: cierra en 85 ms, espera y abre
// en 240 ms, rapido al principio y despacio al final.
float blink_curve(float t) {
    if (t < 0.085) { float a = t / 0.085; return a * a; }
    if (t < 0.12) return 1;
    if (t < 0.36) return 1 - ease_out((t - 0.12) / 0.24);
    return 0;
}

// Un guion de 22 s: el mouse da vueltas arriba a la derecha (0-4), alguien escribe en el prompt (4-8), el mouse
// baja por la izquierda (8-11) y despues nada (11-22: mira alrededor).
void fake(out float2 mp, out float ma, out float2 cp, out float ca) {
    float t = fmod(Time, 22);
    float2 g0 = Grid.xy, gs = Grid.zw - Grid.xy;
    float2 c = Cursor.w > 0 ? Cursor.xy : float2(g0.x, Grid.w - 2 * Cell.y);
    float2 m0 = g0 + gs * float2(0.82, 0.3) + float2(cos(4 * 2.1), sin(4 * 2.1)) * gs.y * 0.18;
    float n = floor(min(t - 4, 4) / 0.14);
    cp = float2(c.x + (n + 2) * Cell.x - Cell.x * 0.5, c.y + Cell.y * 0.5);
    if (t < 4) {
        mp = g0 + gs * float2(0.82, 0.3) + float2(cos(t * 2.1), sin(t * 2.1)) * gs.y * 0.18;
        ma = 0; ca = 50 + t;
    } else if (t < 8) {
        mp = m0; ma = t - 4; ca = frac((t - 4) / 0.14) * 0.14;
    } else if (t < 11) {
        float k = ease((t - 8) / 3);
        mp = lerp(g0 + gs * float2(0.55, 0.97), g0 + gs * float2(0.04, 0.15), k);
        ma = 0; ca = t - 8;
    } else {
        mp = g0 + gs * float2(0.04, 0.15); ma = t - 11; ca = t - 8;
    }
}

void head() {
    float4 found;
    float2 size;
    locate(found, size);
    here(found, float4(size, found.z > 80 * size.x, 0));
    Next[12] = found;
    Next[13] = float4(size, Wide, 0);
    grid_();
    Next[14] = float4(GC, Z, Wv);
    float4 g = Next[0], to = Next[1], b = Next[2], m = Next[3], mt = Next[4], gl = Next[5], pu = Next[6];
    bool first = pu.x == 0;
    float dt = first ? 0 : Delta;

    // Lo que puede mirar: el mouse, o la ultima letra (el cursor esta justo despues).
    float mouseAge = Mouse.z, caretAge = min(KeyTime, CursorTime);
    bool hasMouse = Mouse.x >= 0 && Mouse.y >= 0, hasCaret = Cursor.w > 0;
    float2 mouseP = Mouse.xy, caretP = float2(Cursor.x - Cell.x * 0.5, Cursor.y + Cursor.w * 0.5);
    if (FAKE_TARGET > 0) {
        fake(mouseP, mouseAge, caretP, caretAge);
        hasMouse = hasCaret = true;
    }
    // Gana lo que paso mas cerca en el tiempo.
    bool useMouse = hasMouse && (!hasCaret || mouseAge < caretAge);
    float age = useMouse ? mouseAge : hasCaret ? caretAge : 1e4, mode = useMouse ? 1 : 2;
    float2 T = useMouse ? mouseP : caretP;
    Next[10] = float4(T, mode, 0);

    // De un pixel a una direccion: el ojo esta en el medio del dibujo y la pantalla a D pixeles de el.
    float2 E = H.xy + H.zw * 0.5, d = T - E;
    float D = 0.95 * max(H.z, H.w);
    float2 want = float2(atan2(d.x, D), atan2(-d.y, length(float2(d.x, D))));
    // Hasta donde llega un ojo, sin topes duros.
    want = float2(0.62 * tanh(want.x / 0.62), 0.42 * tanh(want.y / 0.42));
    if (!hasMouse && !hasCaret) want = 0;

    // Sin nada que mirar: cada tanto mira a otro lado, y con mucho tiempo le da sueño.
    bool idle = age > IDLE || Focus < 0.5;
    if (first) { mt.w = 3; gl = 0; }
    if (idle) {
        mt.w -= dt;
        if (gl.z > 0) gl.z -= dt;
        else if (mt.w <= 0) {
            gl.xy = float2(rnd(1) * 2 - 1, rnd(2) * 1.6 - 0.9) * float2(0.5, 0.3);
            gl.z = 0.7 + 1.4 * rnd(3);
            mt.w = gl.z + 2.5 + 6 * rnd(4);
        }
    } else { gl.z = 0; mt.w = 1.5 + 3 * rnd(4); }
    float sleepy = Focus < 0.5 ? 0.45 : saturate((age - 45) / 30);
    gl.w += (sleepy - gl.w) * (1 - exp(-dt * (sleepy > gl.w ? 0.25 : 5)));
    bool glancing = gl.z > 0;
    if (glancing) { want = gl.xy; mode = 3; }
    // Dormido, baja la vista y vaga despacio.
    want += gl.w * float2(0.35 * (noise(float2(Time * 0.07, 2.3)) - 0.5), -0.12 + 0.2 * (noise(float2(Time * 0.05, 7.1)) - 0.5));

    // Cambiar de cosa lleva una latencia, como un ojo de verdad (~120 ms), y despues un salto rapido.
    if (first) to = float4(want, mode, 0);
    if (mode != to.z) { to.z = mode; to.w = 0.12; }
    to.w -= dt;
    if (to.w <= 0) {
        float jump = length(want - to.xy);
        if (jump > 0.09) {
            pu.w = 0.25;
            // Los saltos grandes a veces traen un parpadeo.
            if (jump > 0.3 && b.x > 0.6 && rnd(11) < 0.35) { b.x = 0; b.z += 1; }
        }
        to.xy = want;
    }
    pu.w = max(pu.w - dt, 0);
    float w = pu.w > 0 ? 24 : mode == 1 ? 11 : 7;
    if (first) g = float4(to.xy, 0, 0);
    spring(g.x, g.z, to.x, w, dt);
    spring(g.y, g.w, to.y, w, dt);

    // Fijando: micro sacadas cada medio a dos segundos, y una deriva lenta.
    bool fix = length(g.xy - to.xy) < 0.03 && pu.w == 0;
    mt.z -= dt;
    if (mt.z <= 0) {
        float a = rnd(5) * 2 * PI, r = 0.006 + 0.013 * rnd(6);
        mt.xy = fix ? float2(cos(a), sin(a)) * r : mt.xy * 0.3;
        mt.z = 0.5 + 1.6 * rnd(7);
    }
    spring(m.x, m.z, mt.x, 45, dt);
    spring(m.y, m.w, mt.y, 45, dt);
    float2 drift = (float2(noise(float2(Time * 0.45, 3.1)), noise(float2(Time * 0.45, 8.7))) - 0.5) * 0.018;
    float2 look = g.xy + m.xy + drift;

    // Parpadeo: cada 2 a 7 s (a veces dos seguidos); con sueño, mas lento.
    if (first) b = float4(99, 1.2 + 2 * rnd(8), 0, 0);
    float slow = 1 + 1.3 * gl.w;
    b.x += dt;
    b.y -= dt;
    if (b.y <= 0 && b.x > 0.4) { b.x = 0; b.z += 1; b.y = (rnd(9) < 0.12 ? 0.45 : 2.0 + 5.0 * rnd(10)) * slow; }
    float shut = blink_curve(b.x / slow);
    // Al abrir la pestaña se despierta.
    shut = max(shut, 1 - ease_out(Time / 1.1));

    // La pupila: respira sola (hippus), se achica al leer (de cerca), se abre con sueño y con los graves.
    float reading = mode == 2 && !idle ? exp(-KeyTime * 0.4) : 0;
    float wantP = 0.28 + 0.07 * (noise(float2(Time * 0.3, 1.7)) - 0.5) - 0.07 * reading + 0.06 * gl.w
        + (0.12 * Audio.y + 0.05 * Beat.x) * Hear + 0.03 * exp(-mouseAge * 2) * (mode == 1);
    if (first) pu.x = wantP;
    spring(pu.x, pu.y, wantP, 3, dt);
    pu.x = clamp(pu.x, 0.2, 0.6);

    Next[0] = g; Next[1] = to; Next[2] = b; Next[3] = m; Next[4] = mt; Next[5] = gl; Next[6] = pu;
    Next[8] = float4(look, shut, pu.x);
    Next[9] = float4(gl.w, glancing || gl.w > 0.5 ? 3 : mode, b.z, 0);
}

// --- El ojo ---
// Las medidas van en medios anchos del ojo (W): x a la derecha, y abajo. El lagrimal esta a la izquierda.

#define R 1.02          // el globo
#define RI 0.47         // el iris
#define D0 0.9048       // a que profundidad esta el disco del iris: sqrt(R² - RI²)
static const float3 L = float3(-0.451, 0.551, 0.702);       // la luz, arriba a la izquierda (y arriba)
static const float3 HV = float3(-0.2445, 0.2986, 0.9225);   // entre la luz y el que mira

static float GY, GP, SHUT, PUP, SLEEPY;
static float3 Gd, E1, E2;
static float2 GLINT;    // el brillo de la cornea, en pantalla
static float GLON;      // 1 si cae sobre la cornea

void prep(float4 s, float4 t) {
    GY = s.x; GP = s.y; SHUT = s.z; PUP = s.w; SLEEPY = t.x;
    Gd = float3(sin(GY) * cos(GP), sin(GP), cos(GY) * cos(GP));
    E1 = normalize(float3(Gd.z, 0, -Gd.x));
    E2 = cross(Gd, E1);
    // La cornea es una esfera mas chica que sobresale: el brillo es donde su normal mira entre la luz y el ojo
    // que mira. Se mueve menos que el iris, como en un ojo de verdad.
    float3 c = Gd * 0.47 + 0.62 * HV;
    GLINT = float2(c.x, -c.y);
    GLON = smoothstep(0.55, 0.7, dot(HV, Gd));
}

// Donde estan los parpados en `u` (y del de arriba, y del de abajo), sin mirada ni parpadeo si `rest`.
float2 lids(float u, float shut, bool rest) {
    float k = saturate(1 - u * u);
    float up = -0.37 * pow(k, u < 0 ? 0.6 : 0.8) * (1 - 0.1 * u);
    float lo = 0.25 * pow(k, u < 0 ? 0.68 : 0.9) * (1 + 0.15 * u);
    if (!rest) {
        // El de arriba acompaña a la mirada (baja cuando mira abajo) y se inclina hacia donde mira; el de abajo,
        // un poco. Con sueño, cae.
        up *= clamp(1 + 0.95 * GP, 0.4, 1.3) * (1 + 0.22 * GY * u) * (1 - 0.33 * SLEEPY);
        lo *= clamp(1 - 0.5 * GP, 0.75, 1.3) * (1 - 0.1 * GY * u);
        float lo2 = lerp(lo, lo * 0.82, shut);
        up = lerp(up, lo2, shut);
        lo = lo2;
    }
    return float2(up, lo) - 0.06 * u;
}

// La piel alrededor: una altura, para iluminarla.
float skin_h(float2 p) {
    float u = p.x, y = p.y;
    float ball = sqrt(saturate(1 - (u * u / 1.3 + y * y / 0.6)));
    float2 r = lids(clamp(u * 0.93, -1, 1), 0, true);
    float fade = smoothstep(1.15, 0.8, abs(u));
    float crease = r.x - 0.15 - 0.04 * (1 - saturate(1 - u * u));
    float h = 0.2 * ball;
    h -= 0.04 * exp(-pow((y - crease) / 0.035, 2)) * fade;
    h += 0.025 * smoothstep(crease, crease + 0.08, y) * smoothstep(r.x + 0.02, r.x - 0.06, y) * fade;
    h -= 0.03 * exp(-pow((y - r.y - 0.22) / 0.07, 2)) * smoothstep(1.2, 0.5, abs(u - 0.1));
    h += 0.12 * smoothstep(-0.55, -0.95, y);
    // Patas de gallo, del lado de afuera.
    float2 c = p - float2(1.08, -0.05);
    float a = atan2(c.y, c.x), rr = length(c);
    h += 0.006 * sin(a * 16 + 3 * noise(p * 6)) * exp(-rr * 5) * smoothstep(0.03, 0.12, rr) * (c.x > -0.05);
    h += 0.012 * fbm(p * 13) + 0.004 * noise(p * 70);
    return h;
}

// Una fila de pestañas, que salen de `root` (la y del borde) hacia arriba (`dir` -1) o abajo (1).
// Devuelve cuanto cubre y el angulo del pelo en pantalla.
float lashes(float u, float y, float root, float dir, float sp, float len0, float tilt0, uint salt, out float ang) {
    ang = 0;
    float h = (root - y) * -dir;    // cuanto se alejo del borde
    if (h < -0.004 || h > 0.24) return 0;
    // La raiz: vuelvo por el pelo, que se abre hacia afuera y se curva.
    float ur = u;
    [unroll] for (int it = 0; it < 2; it++) {
        float a = clamp(tilt0 * ur * (1 + 1.3 * h), -1.25, 1.25);
        ur = u - h * tan(a) * 0.9;
    }
    if (abs(ur) > 0.96) return 0;
    float i = floor(ur / sp + 0.5);
    uint id = uint(i + 4096) * 3 + salt;
    float j = (hash1(id) - 0.5) * 0.7 * sp;
    float k = saturate(1 - ur * ur);
    // De frente, las del medio apuntan al que mira y se ven cortas; las de los costados, de perfil.
    float len = len0 * (0.3 + 0.7 * pow(k, 0.5)) * (0.35 + 0.65 * smoothstep(0, 0.6, abs(ur))) * (0.6 + 0.7 * hash1(id + 1)) * (1 - 0.7 * SHUT);
    if (h > len || hash1(id + 2) < 0.18) return 0;
    float a = clamp(tilt0 * ur * (1 + 1.3 * h) + (hash1(id + 3) - 0.5) * 0.35, -1.3, 1.3);
    float across = abs(ur - i * sp - j) * cos(a);
    float wid = 0.0035 + 0.006 * (1 - h / len);
    ang = atan2(dir * cos(a), sin(a));
    return smoothstep(wid * 1.6, wid * 0.5, across);
}

// El color de un punto del ojo y que es: 0 piel, 1 blanco, 2 iris, 3 pupila, 4 borde de parpado, 5 pestaña,
// 6 brillo. `ang`: el sentido de la linea, para los bordes y las pestañas. `hot`: cuanto brilla.
float4 eye(float2 p, out float ang, out float hot) {
    ang = 0; hot = 0;
    float u = p.x, y = p.y;
    float2 lid = lids(clamp(u, -1, 1), SHUT, false);
    float dUp = y - lid.x, dLo = lid.y - y;
    if (abs(u) < 1 && dUp > 0 && dLo > 0) {
        float3 n = float3(u / R, -y / R, 0);
        n.z = sqrt(saturate(1 - dot(n.xy, n.xy)));
        float3 col;
        float kind = 1;
        // El iris: un disco plano adentro del globo, visto a traves de la cornea.
        float z = (D0 - u * Gd.x + y * Gd.y) / Gd.z;
        float3 t = float3(u, -y, z) - Gd * D0;
        float rho = length(t) / RI;
        // El blanco: rosado y con venas hacia las esquinas, gris azulado junto al iris.
        float side = smoothstep(0.45, 1.0, abs(u));
        col = lerp(float3(0.95, 0.93, 0.9), float3(0.92, 0.72, 0.68), side * 0.6);
        col = lerp(col, float3(0.8, 0.83, 0.88), smoothstep(1.25, 1.0, rho) * 0.5);
        float vn = abs(fbm(p * 5.5 + 11) - 0.5), vn2 = abs(noise(p * 17 + 3) - 0.5);
        float vein = (smoothstep(0.035, 0.0, vn) * 0.8 + smoothstep(0.03, 0.0, vn2) * 0.4) * smoothstep(0.35, 0.95, abs(u)) * step(0.42, noise(p * 3.1 + 5));
        col = lerp(col, float3(0.78, 0.16, 0.16), saturate(vein) * 0.75);
        float lit = saturate(dot(n, L)) * 0.6 + 0.4;
        col *= lit * lerp(0.55, 1, n.z);
        col += pow(saturate(dot(n, HV)), 30) * 0.25;    // humedo
        // El lagrimal: la caruncula y el pliegue.
        float2 cl = lids(-0.95, SHUT, false);
        float cy = (cl.x + cl.y) * 0.5 + 0.01;
        float e = pow((u + 0.955) / 0.085, 2) + pow((y - cy) / 0.075, 2);
        if (e < 1.8) col = lerp(col, float3(0.9, 0.55, 0.53) * lit, smoothstep(1.8, 1.2, e) * 0.6);
        if (e < 1) {
            float bump = noise(p * 60);
            col = float3(0.8, 0.36, 0.37) * (0.55 + 0.45 * bump) * (0.7 + 0.5 * (1 - e));
            col += smoothstep(0.35, 0.05, length((p - float2(-0.97, cy - 0.035)) / float2(0.03, 0.02))) * 0.6;
        }
        if (rho < 1.03) {
            float s = (rho - PUP) / (1 - PUP);
            float th = atan2(dot(t, E2), dot(t, E1)), a = th / (2 * PI) + 0.5;
            // Fibras radiales: mucho detalle alrededor, poco hacia afuera.
            float wob = 0.006 * sin(s * 23 + a * 40);
            float fib = 0.55 * noise(float2((a + wob) * 110, s * 3.5 + 7)) + 0.45 * noise(float2((a - wob) * 230, s * 7));
            // El collarete, ondulado; las criptas entre el y el borde; los surcos de afuera.
            float c0 = 0.34 + 0.07 * (noise(float2(a * 14, 2.5)) - 0.5);
            float coll = exp(-pow((s - c0) / 0.045, 2));
            float crypt = smoothstep(0.63, 0.77, noise(float2(a * 52, s * 4.2 + 1.3)) * 0.8 + 0.2 * noise(float2(a * 140, s * 9))) * smoothstep(c0, c0 + 0.08, s) * smoothstep(0.92, 0.7, s);
            float furrow = smoothstep(0.75, 1, sin(s * 38 + 3 * noise(float2(a * 9, 4)))) * smoothstep(0.55, 0.8, s);
            float3 warm = IRIS * float3(1.2, 1.55, 1.35) + float3(0.06, 0.02, 0.0);
            float3 ic = lerp(warm, IRIS * 1.05, smoothstep(c0 - 0.1, c0 + 0.15, s));
            ic *= 0.55 + 0.75 * fib;
            ic += IRIS * 0.3 * coll;
            ic *= (1 - 0.7 * crypt) * (1 - 0.3 * furrow);
            // El anillo limbal, oscuro y angosto; el borde de la pupila.
            ic = lerp(ic, IRIS * 0.1, smoothstep(0.86, 1.0, s) * 0.9);
            ic = lerp(ic, float3(0.12, 0.03, 0.03), smoothstep(0.06, 0.0, s));
            // La luz entra por arriba a la izquierda y se junta abajo a la derecha del iris.
            float2 off = (float2(u, y) - float2(Gd.x, -Gd.y) * D0) / RI;
            float caustic = smoothstep(0.1, 0.9, dot(off, float2(0.63, 0.77))) * smoothstep(1.0, 0.5, rho);
            ic *= (0.75 + 0.75 * caustic) * 1.35;
            kind = 2;
            ang = atan2(off.y, off.x);
            hot = 1;
            if (rho < PUP) { ic = float3(0.012, 0.004, 0.006); kind = 3; hot = 0; }
            float limbus = smoothstep(1.03, 0.97, rho);
            col = lerp(col, ic, limbus);
        }
        // La sombra del parpado de arriba (la luz viene de arriba) y la de las pestañas; el de abajo, poco.
        float sh = lerp(0.3, 1, smoothstep(0, 0.12, dUp)) * lerp(0.7, 1, smoothstep(0, 0.05, dLo));
        sh *= 1 - 0.3 * smoothstep(0.1, 0, dUp) * step(0.55, noise(float2(u * 45, 1.7)));
        col *= sh;
        // El menisco de lagrimas sobre el parpado de abajo.
        col = lerp(col, float3(1, 0.93, 0.92), smoothstep(0.016, 0.004, dLo) * 0.55 * smoothstep(1, 0.6, abs(u)));
        // El brillo de la cornea, una ventana; y uno chico de otra luz.
        float2 q = (p - GLINT) / float2(0.075, 0.055);
        float win = pow(abs(q.x), 4) + pow(abs(q.y), 4), small = length((p - GLINT - float2(0.14, 0.12)) / 0.024);
        float glint = (smoothstep(1, 0.55, win) + 0.8 * smoothstep(1, 0.4, small)) * GLON * smoothstep(1.08, 0.95, rho);
        if (glint > 0.05) { col = lerp(col, float3(1.15, 1.12, 1.1), saturate(glint)); kind = 6; hot = 2 * saturate(glint); }
        return float4(col, kind);
    }

    // Afuera: la piel, iluminada por su altura.
    float e = 0.012, h0 = skin_h(p);
    float3 nn = normalize(float3(-(skin_h(p + float2(e, 0)) - h0) / e, (skin_h(p + float2(0, e)) - h0) / e, 1));
    float diff = saturate(dot(nn, L));
    float2 v = p / float2(1.5, 0.95);
    float near = exp(-pow(dot(v, v), 1.3));
    float3 col = float3(0.6, 0.33, 0.31) * (0.1 + 0.75 * diff) * (0.3 + 0.7 * near);
    float kind = 0;
    if (abs(u) < 1.02) {
        // El borde de arriba: mira abajo, oscuro, con una linea mojada donde toca el ojo.
        float m = -dUp;
        if (m >= 0 && m < 0.05) {
            float t = m / 0.05;
            col = lerp(float3(0.75, 0.5, 0.48) * 0.8, float3(0.36, 0.17, 0.17) * (0.6 + 0.4 * diff), smoothstep(0, 0.35, t));
            if (m < 0.016) { kind = 4; ang = atan2(lids(clamp(u + 0.02, -1, 1), SHUT, false).x - lids(clamp(u - 0.02, -1, 1), SHUT, false).x, 0.04); }
        }
        // El de abajo: mira arriba, recibe luz; la linea de agua brilla.
        m = -dLo;
        if (m > 0 && m < 0.042) {
            float t = m / 0.042;
            col = lerp(float3(0.95, 0.72, 0.7), float3(0.72, 0.42, 0.4) * 0.75, smoothstep(0, 0.5, t));
            if (m < 0.012) { kind = 4; ang = atan2(lids(clamp(u + 0.02, -1, 1), SHUT, false).y - lids(clamp(u - 0.02, -1, 1), SHUT, false).y, 0.04); }
        }
    }
    // Las pestañas: dos filas arriba, largas y curvas; una abajo, cortas y ralas.
    float a1, a2, a3;
    float l1 = lashes(u, y, lid.x - 0.03, -1, 0.042, 0.17, 1.15, 0, a1);
    float l2 = lashes(u, y, lid.x - 0.035, -1, 0.057, 0.13, 1.3, 91, a2);
    float l3 = lashes(u, y, lid.y + 0.03, 1, 0.075, 0.05, 1.1, 37, a3);
    float lash = max(l1, max(l2, l3));
    if (lash > 0.3) {
        // El pelo: oscuro, con un brillo frio; tapa la piel de atras.
        col = lerp(col * 0.4, float3(0.5, 0.43, 0.46) * (0.6 + 0.5 * diff), lash);
        kind = 5;
        ang = l1 >= l2 && l1 >= l3 ? a1 : l2 >= l3 ? a2 : a3;
    }
    return float4(col, kind);
}

static const uint RAMP[11] = { G_DOT, G_COLON, G_DASH, G_EQ, G_PLUS, G_STAR, G_PCT, G_HASH, G_AMP, G_8, G_AT };

// Una letra de la grilla: el color y la letra (+ 64 * cuanto brilla).
float4 cell_at(uint2 c) {
    float2 sp = (float2(c) + 0.5) * float2(6, 8) - float2(GC) * float2(3, 4);
    // Los bordes del dibujo se apagan.
    float2 hw = float2(GC) * float2(3, 4);
    float fade = smoothstep(hw.x, hw.x - 70, abs(sp.x)) * smoothstep(hw.y, hw.y - 50, abs(sp.y));
    if (fade <= 0) return 0;
    float3 sum = 0;
    float kind = 0, ang = 0, hot = 0, lines_ = 0, lineAng = 0;
    float2 far_ = sp / Wv / float2(1.2, 0.7);
    uint many = dot(far_, far_) > 1 ? 1 : 4;
    [loop] for (uint j = 0; j < many; j++) {
        float2 o = many == 1 ? 0 : (float2(j & 1, j >> 1) - 0.5) * float2(3, 4);
        float a, h;
        float4 e = eye((sp + o) / Wv, a, h);
        sum += e.rgb;
        if (e.w == 4 || e.w == 5) { lines_ += 1; lineAng = a; }
        else if (e.w > kind) { kind = e.w; ang = a; }
        hot = max(hot, h);
    }
    float3 col = sum / many * fade;
    if (lines_ * 2 >= many && kind < 6) { kind = 5; ang = lineAng; }
    float lum = dot(col, float3(0.299, 0.587, 0.114)) * 0.6 + max(col.r, max(col.g, col.b)) * 0.4;
    // Un poco de ruido mezcla las letras vecinas, como en el original (& % # en el blanco).
    lum += (hash1(c.x * 131 + c.y * 977 + 7) - 0.5) * 0.07;
    if (lum < 0.045) return 0;
    uint g = RAMP[min(uint(saturate(pow(saturate(lum), 1.25) * 1.2) * 11), 10)];
    if (kind >= 4 && kind < 6 && lum > 0.06) {
        // Una linea en el sentido del pelo o del borde: - \ | /
        const uint lines[4] = { G_DASH, G_BSLASH, G_BAR, G_SLASH };
        g = lines[uint(frac(ang / PI + 1.125) * 4) % 4];
    }
    if (kind == 2 && lum > 0.22 && lum < 0.62 && hash1(c.x * 71 + c.y * 313 + 5) < 0.55) {
        // Las fibras del iris: una raya hacia el centro.
        const uint rays[4] = { G_DASH, G_BSLASH, G_BAR, G_SLASH };
        g = rays[uint(frac(ang / PI + 1.125) * 4) % 4];
    }
    if (kind == 3) return 0;
    return float4(max(col, 0.05) * 1.2, g + 64 * uint(round(hot)));
}

[numthreads(1024, 1, 1)] void update(uint id : SV_GroupIndex) {
    scan_marks(id, 1024);
    if (id == 0) head();
    AllMemoryBarrierWithGroupSync();
    here(Next[12], Next[13]);
    float4 gc = Next[14];
    GC = uint2(gc.xy); Z = gc.z; Wv = gc.w;
    prep(Next[8], Next[9]);
    bool on = H.z > 0;
    uint n = GC.x * GC.y, k;
    if (on) [loop] for (k = id; k < n; k += 1024) Next[HEAD + k] = cell_at(uint2(k % GC.x, k / GC.x));
    AllMemoryBarrierWithGroupSync();
    // El resplandor: lo que brilla, corrido.
    if (on && GLOW_ > 0) [loop] for (k = id; k < n; k += 1024) {
        int2 c = int2(k % GC.x, k / GC.x);
        float3 sum = 0;
        [loop] for (int y = -2; y <= 2; y++) [loop] for (int x = -3; x <= 3; x++) {
            int2 o = c + int2(x, y) * int2(2, 2);
            if (any(o < 0) || o.x >= int(GC.x) || o.y >= int(GC.y)) continue;
            float4 v = Next[HEAD + o.y * GC.x + o.x];
            uint w = uint(v.w), hot = w >> 6;
            if (hot == 0) continue;
            sum += v.rgb * hot * exp(-(x * x / 4.5 + y * y / 2.2));
        }
        Next[GLOWS + k] = float4(sum * 0.012, 0);
    }
}

bool bit(uint glyph, int2 p) {
    if (any(p < 0) || p.x > 4 || p.y > 6) return false;
    uint2 m = MASK[glyph];
    uint i = p.y * 5 + 4 - p.x;
    return (i < 17 ? m.x >> i : m.y >> (i - 17)) & 1;
}

// La letra de la grilla en `q` (pixeles virtuales desde la esquina de la grilla): su color si hay tinta ahi.
float3 ink_at(float2 q) {
    if (any(q < 0) || q.x >= GC.x * 6 || q.y >= GC.y * 8) return 0;
    uint2 cell = uint2(q / float2(6, 8));
    int2 p = int2(floor(q)) - int2(cell * uint2(6, 8));
    float4 v = State[HEAD + cell.y * GC.x + cell.x];
    return bit(uint(v.w) & 63, p) ? v.rgb : 0;
}

// La letra en `q` y sus fantasmas: uno rojo corrido a la derecha y uno cian a la izquierda, como un lente barato.
float3 ghost(float2 q, float ca) {
    float3 c = ink_at(q);
    if (ca < 0.5) return c;
    float3 r = ink_at(q - float2(ca, 0)), b = ink_at(q + float2(ca, 0));
    return max(c, float3(0.55 * r.r, 0.3 * b.g, 0.55 * b.b));
}

// --- El panel: la hora en letras, lo que mira, los parpadeos, la pupila ---

static const uint DIG[10] = { G_0, G_1, G_2, G_3, G_4, G_5, G_6, G_7, G_8, G_9 };
// ¿Esta prendido el punto `b` de "HH:MM"? (digitos de 5x7, cada 6, los dos puntos angostos)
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
// La hora, cada punto de 2x2 letras: densas y claras arriba, rojas abajo, con su sombra de puntos.
float3 hour_ink(float2 g) {
    if (any(g < 0)) return 0;
    int2 c = int2(floor(g / float2(6, 8)));
    int2 p = int2(floor(g)) - c * int2(6, 8);
    int2 b = c / 2;
    if (hour_dot(b)) {
        float y = (c.y + 0.5) / 14;
        float l = 0.95 - 0.35 * y + 0.12 * (noise(float2(c.x * 0.7, c.y * 0.7 + Time * 0.5)) - 0.5);
        uint gl = RAMP[min(uint(saturate(l) * 11), 10)];
        float3 col = lerp(BONE, IRIS * 1.1, smoothstep(0.35, 1.0, y));
        return bit(gl, p) ? col : 0;
    }
    if (hour_dot((c - 1) / 2) && all(c >= 1)) return bit(G_COLON, p) ? BLOOD * 0.9 : 0;
    return 0;
}
// Un numero de digitos de 5x7 en puntos de `dot` pixeles.
bool number_dot(uint n, int2 b) {
    uint digits = n >= 10000 ? 5 : n >= 1000 ? 4 : n >= 100 ? 3 : n >= 10 ? 2 : 1;
    if (b.x < 0 || b.y < 0 || b.y > 6 || uint(b.x) >= digits * 6) return false;
    uint i = uint(b.x) / 6, k = digits - 1 - i, d = n;
    [loop] for (uint j = 0; j < k; j++) d /= 10;
    return bit(DIG[d % 10], int2(b.x % 6, b.y));
}

float4 panel(float2 px, float2 P) {
    float4 s9 = State[9];
    // La hora (filas 2 a 7).
    float2 at = P + float2(0, Cell.y + floor((6 * Cell.y - 112 * Z) / 2));
    if (px.y >= P.y + Cell.y && px.y < P.y + 7 * Cell.y && px.x < P.x + 46 * Cell.x) {
        float2 g = (px - at) / Z;
        float ca = max(1, round(CA));
        float3 c = hour_ink(g), r = hour_ink(g - float2(ca, 0)), b = hour_ink(g + float2(ca, 0));
        c = max(c, float3(0.55 * r.r, 0.3 * b.g, 0.55 * b.b));
        return float4(c * 1.1, saturate(max(c.r, max(c.g, c.b)) * 2));
    }
    float row = floor((px.y - P.y) / Cell.y) + 1;
    float2 in_ = float2(px.x - P.x, px.y - P.y - (row - 1) * Cell.y);
    // Lo que mira: el ○ lleno y la palabra subrayada.
    if (row == 26) {
        uint mode = uint(s9.y);
        float on = mode == 1 ? GAZE_AT.x : mode == 2 ? GAZE_AT.y : GAZE_AT.z;
        float len = mode == 1 ? GAZE_LEN.x : mode == 2 ? GAZE_LEN.y : GAZE_LEN.z;
        float2 dc = in_ - float2((on + 0.5) * Cell.x, Cell.y * 0.5);
        float r = min(Cell.x * 0.34, Cell.y * 0.2);
        float dot_ = smoothstep(r + 0.75, r - 0.75, length(dc));
        float x0 = (on + 2) * Cell.x, uline = Cell.y - max(2, round(2 * Scale));
        bool under = in_.x >= x0 && in_.x < x0 + len * Cell.x && in_.y >= uline && in_.y < uline + max(1, round(Scale));
        float a = max(dot_, under ? 0.85 : 0);
        return float4(IRIS * (1 + 0.25 * dot_), a);
    }
    // Los parpadeos.
    if (row == 27 && in_.x >= 14 * Cell.x) {
        float dot_ = max(1, round(Cell.y / 8));
        float2 b = floor((in_ - float2(14 * Cell.x, floor((Cell.y - 7 * dot_) / 2))) / dot_);
        return number_dot(uint(s9.z), int2(b)) ? float4(BONE, 1) : 0;
    }
    // La pupila: 24 rayitas, las abiertas en rojo.
    if (row == 28 && in_.x >= 14 * Cell.x && in_.x < 38 * Cell.x) {
        float x = in_.x - 14 * Cell.x, i = floor(x / Cell.x), f = x / Cell.x - i;
        float open_ = saturate((State[8].w - 0.2) / (0.6 - 0.2)) * 24;
        bool bar = f > 0.25 && f < 0.7 && abs(in_.y - Cell.y * 0.5) < Cell.y * 0.28;
        float lit = saturate(open_ - i);
        return bar ? float4(lerp(RULE, IRIS, lit), 1) : 0;
    }
    return 0;
}

float4 overlay(float2 px) {
    here(State[12], State[13]);
    float4 gc = State[14];
    GC = uint2(gc.xy); Z = gc.z; Wv = gc.w;
    if (FAKE_TARGET > 0) {
        // Una cruz donde esta lo que mira: celeste el mouse, amarilla la letra.
        float4 f = State[10];
        float2 df = abs(px - f.xy);
        float rr = length(px - f.xy);
        if ((min(df.x, df.y) < Scale && max(df.x, df.y) < 9 * Scale) || abs(rr - 7 * Scale) < 0.8 * Scale)
            return over(float4(f.z == 1 ? float3(0.3, 0.9, 1) : float3(1, 0.85, 0.2), 1), term(px));
    }
    if (H.z == 0 || px.y < Grid.y || px.y >= Grid.w) return term(px);
    float2 P = H.xy + float2((Wide ? PANEL.x : PANEL.y) * Cell.x, 0);
    if (px.x >= P.x && px.y >= P.y && px.y < P.y + 40 * Cell.y) {
        float4 c = panel(px, P);
        return c.a > 0 ? over(c, term(px)) : term(px);
    }
    if (any(px < H.xy) || any(px >= H.xy + H.zw)) return term(px);

    // Debajo hay marcas: ahi va el fondo de la columna de al lado.
    float4 under = term(float2(H.x + 1.5 * Cell.x, px.y));
    float2 q = (px - H.xy - H.zw / 2) / Z + float2(GC.x * 3, GC.y * 4);
    // Aberracion cromatica: mas hacia los bordes, como un lente.
    float ca = round(CA * (1 + saturate(length(q - float2(GC) * float2(3, 4)) / (GC.x * 3))));
    float3 light = ghost(q, ca);
    if (GLOW_ > 0 && all(q >= 0) && q.x < GC.x * 6 && q.y < GC.y * 8) {
        float2 fq = clamp(q / float2(6, 8) - 0.5, 0, float2(GC) - 1.001), w = frac(fq);
        uint k = GLOWS + uint(fq.y) * GC.x + uint(fq.x);
        light += lerp(lerp(State[k].rgb, State[k + 1].rgb, w.x), lerp(State[k + GC.x].rgb, State[k + GC.x + 1].rgb, w.x), w.y) * GLOW_;
    }
    float2 side = min(px - H.xy, H.xy + H.zw - px) / Scale;
    light *= smoothstep(0, 30, side.x) * smoothstep(0, 16, side.y);
    return float4(saturate(under.rgb + light), max(under.a, saturate(max(light.r, max(light.g, light.b)))));
}
