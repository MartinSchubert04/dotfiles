// Kestrel. A flying sword that lives over the terminal: a broad single-edged blade with a faint curve
// and a clipped point, a guard of swept-back falcon wings with a gem, a rune-lit fuller, a wrapped grip and a
// ring pommel with a crimson cord. A dark rim keeps its outline on any background.
//
// It hovers in the right margin (in the emptiest place it finds), bobbing and now and then turning its
// face to the light or spinning lazily. When you type it flies to the caret and rides just ahead of it,
// tip toward your text, dipping with every key and never over the character you write. A command that
// fails gets cut: the sword goes to the empty space right of that line, winds up, swings, and a slash of
// light flies from its tip across the line. Everything stops for a few frames, and the line falls apart
// along a slanted cut: the right piece slides down the cut and droops, the left one gives a little, the
// seam glows and bits of letters fly off with the sparks. Half a second later the pieces slide back and
// weld with a flash. One that goes well makes a shine run along the edge (a salute after a failure).
// Interrupted commands (Ctrl+C) are left alone. Nobody there for a while: it sheathes in mid-air and dims.
//
// It is drawn here, not from images: a 2D outline with a cross-section that gives each pixel a normal,
// lit by a fake sky (polished steel), with a sharp line on the edge and the fuller glowing.

#ifndef SIZE
#define SIZE 1.7            // 1: about 3.7 rows long
#endif
#ifndef STEEL
#define STEEL float3(0.76, 0.80, 0.86)
#endif
#ifndef GLOW
#define GLOW float3(0.42, 0.74, 1.0)    // the fuller, the gem, the arc of the slash
#endif
#ifndef BRASS
#define BRASS float3(0.82, 0.64, 0.38)
#endif
#ifndef CORD
#define CORD float3(0.66, 0.15, 0.15)
#endif
#ifndef HOT
#define HOT float3(1.0, 0.84, 0.58)     // sparks and the cut
#endif
#ifndef SHEATHE_AFTER
#define SHEATHE_AFTER 90    // seconds without keys or mouse before it sheathes
#endif
#ifndef ESCORT
#define ESCORT 1            // 0: does not come to the caret
#endif
#ifndef CUT
#define CUT 1               // 0: no slash when a command fails
#endif
// Pruebas con --check-design: un comando de mentira.
#ifndef FAKE_KEY
#define FAKE_KEY 0          // segundos: empieza a "escribir" (0: nada)
#endif
#ifndef FAKE_LEN
#define FAKE_LEN 20         // cuantas letras
#endif
#ifndef FAKE_CODE
#define FAKE_CODE 1         // como termina: 0 bien, otro mal
#endif
#ifndef FAKE_SRC
#define FAKE_SRC float3(0, 0, 1)   // de donde copia las letras: fila, columna; fila del error
#endif
#ifndef FAKE_MOUSE
#define FAKE_MOUSE 0        // segundos: un mouse que se acerca y se queda
#endif
#ifndef FAKE_COL
#define FAKE_COL 0          // celdas: corre la linea de mentira a la derecha
#endif
#ifndef FAKE_BLUR
#define FAKE_BLUR 0         // segundos: pierde el foco
#endif

#define PI2 6.2831853

// Medidas de la espada, en unidades (k pixeles cada una).
#define LB 56.0             // la hoja
#define CLIP 13.0           // la punta recortada
#define POMMEL 16.6
#define ANCHOR 19.8         // donde se ata la borla
#define RP 7.0              // el tajo gira sobre este punto de la empunadura

// El tajo.
#define TAN_CUT 0.34        // la pendiente del corte (unos 19 grados)
#define TH_COCK -0.35       // angulos del amague y del golpe (hacia abajo = PI/2)
#define TH_COCK2 -0.62
#define TH_LAUNCH 1.5708
#define TH_FOL 0.6
#define PHI_MAX 0.07        // cuanto se inclina la parte que cae
#define N_CHIP 8            // pedazos de letra que saltan
// Tiempos (segundos).
#define T_WIND 0.26         // amague
#define T_SWING 0.07        // el golpe, hasta que sale el tajo de la punta
#define T_FOL 0.12          // lo que sigue del golpe
#define T_STOP 0.085        // todo quieto (hit-stop)
#define T_OPEN 0.16         // se abre el corte
#define T_HEAL0 0.78        // empieza a cerrar
#define T_HEAL1 1.06        // cerrado
#define T_BACK 0.85         // despues del corte, vuelve (cuando ya empieza a cerrar)

#define M_IDLE 0
#define M_ESCORT 1
#define M_STRIKE 2
#define M_SHEATH 3

// Estado.
#define S_POS 0     // guarda x, y; velocidad
#define S_ROT 1     // angulo, vel. angular, giro sobre su eje, su velocidad
#define S_MODE 2    // modo, desde cuando, -, desde cuando corre un comando
#define S_HOME 3    // casa x, y; proxima busqueda; su fila
#define S_PREV 4    // KeyTime, Shell.w, -, codigo del ultimo
#define S_CMD 5     // la linea que se escribe: y, x0, x1, vale
#define S_FP 6      // su huella: bits, bits, columnas, y
#define S_CMDP 7    // la anterior
#define S_FPP 8
#define S_CUT 9     // el marco del corte: y del medio del renglon, x del centro, pendiente, 1 desde arriba / -1 desde abajo
#define S_CUT2 10   // en ese marco: x donde sale el tajo, x donde frena; x de la ultima letra; cuanto tarda en cruzar
#define S_SLASH 11  // cuando fallo, cuando empezo el amague, cuando se parte, cuando sacudio
#define S_KIN 12    // donde estaba al empezar el golpe
#define S_FX 13     // brillo, saludo, ultima tecla, cuando se desenvaino
#define S_IDLE 14   // proximo gesto, cual, desde cuando, giro pedido
#define S_SH 15     // vaina, apagado, calma, -
#define S_DASH 16   // desde cuando, a donde (x, y), en vuelo
#define S_FLICK 17  // cuando, guarda x, y, angulo
#define S_MISC 18   // empezo, indice de la estela, -, -
#define S_FAKE 19   // letras, enter, x, y de la base
#define S_DRAW0 20  // lo que se dibuja: guarda, angulo, giro
#define S_DRAW1 21  // vaina, apagado, carga, brillo
#define S_DRAW2 22  // chispa de tecla, halo, -, -
#define S_BOXS 23
#define S_BOXC 24
#define S_TAS 25    // 5: la borla (pos, pos anterior)
#define S_TR 30     // 8: la estela (guarda, punta)
#define S_TRT 38    // 2: sus tiempos
#define N_TR 8
#define S_DBG 40    // pruebas: el mouse de mentira
#define S_PIV 41    // el punto sobre el que gira el tajo

float k_unit() { return Cell.y * SIZE / 20.0; }
float2 dirA(float a) { return float2(cos(a), sin(a)); }
float wrapA(float a) { return a - PI2 * round(a / PI2); }
float sq(float x) { return x * x; }
float hashi(float a, float b) { return hash1(asuint(a) * 0x9E3779B9u ^ hashu(asuint(b) + 0x51ED27u)); }
float ease_out_back(float x) { float c1 = 1.70158, c3 = c1 + 1; x = saturate(x) - 1; return 1 + c3 * x * x * x + c1 * x * x; }
float seg_dist(float2 p, float2 a, float2 b) {
    float2 pa = p - a, ba = b - a;
    float h = saturate(dot(pa, ba) / max(dot(ba, ba), 1e-4));
    return length(pa - ba * h);
}

// ------------------------------------------------------------------ el corte
// Todo el tajo se piensa en un marco propio: x desde el centro del comando, y desde el medio del renglon,
// dada vuelta cuando viene de abajo (C.w = -1). Ahi el corte es la recta y = x * C.z, que baja a la derecha.
float2 to_c(float2 p, float4 C) { return float2(p.x - C.y, (p.y - C.x) * C.w); }
float2 from_c(float2 q, float4 C) { return float2(q.x + C.y, q.y * C.w + C.x); }

// El camino del tajo (en ese marco): sale de la punta a la derecha, por la parte baja del mismo renglon
// (ahi no hay letras), dobla y cruza el renglon en diagonal subiendo hacia la izquierda.
float path_c(float x, float4 C) {
    float ta = C.z, xf = 0.27 * Cell.y / ta, Lb = 2 * Cell.x;
    if (x <= xf) return x * ta;
    float d = min(x - xf, Lb);
    return xf * ta + ta * (d - d * d / (2 * Lb));
}

// El giro de la espada en el tajo (en el marco), segun el reloj del tajo.
float swing_c(float e) {
    if (e < T_WIND) return lerp(TH_COCK, TH_COCK2, ease(e / T_WIND));
    float s = e - T_WIND;
    if (s < T_SWING) { float u = s / T_SWING; return TH_COCK2 + (TH_LAUNCH - TH_COCK2) * u * u; }
    return TH_LAUNCH + TH_FOL * ease_out((s - T_SWING) / T_FOL);
}
// Donde esta el punto de giro respecto del lugar elegido: se echa atras, vuelve, retrocede.
float2 piv_off(float e) {
    float2 back = float2(0.6 * Cell.x, -0.35 * Cell.y), recoil = float2(1.4 * Cell.x, -0.3 * Cell.y);
    if (e < T_WIND) return back * ease(e / T_WIND);
    float s = e - T_WIND;
    if (s < T_SWING) return back * (1 - ease(s / T_SWING));
    return recoil * ease((s - T_SWING) / (T_FOL + 0.15));
}
// El reloj del tajo: segundos desde el amague, quieto durante el hit-stop.
float strike_clock(float r, float ttr) {
    float hs = T_WIND + T_SWING + ttr;
    return min(r, hs) + max(0, r - hs - T_STOP);
}
// Como se mueven las partes: la de la derecha se desliza D por el corte y se inclina phi; la otra cede Dl.
void piece_anim(float ts, out float D, out float phi, out float Dl) {
    float cw = Cell.x, Dm = 2.8 * cw, drift = 0.3 * cw;
    float o = saturate(ts / T_OPEN);
    D = Dm * ease_out_back(o) + drift * smoothstep(T_OPEN, T_HEAL0, ts);
    phi = PHI_MAX * ease_out_back(saturate((ts - 0.03) / 0.24));
    Dl = 0.4 * cw * ease(o);
    if (ts > T_HEAL0) {
        float w = 1 - ease((ts - T_HEAL0) / (T_HEAL1 - T_HEAL0));
        D = (Dm + drift) * w; phi = PHI_MAX * w; Dl = 0.4 * cw * w;
    }
}
// Los pedazos de letra que saltan (en pixeles de la ventana): de donde salen, su medio tamano,
// velocidad, giro y vida.
void chip_def(uint i, float4 C, out float2 o, out float2 hs, out float2 v, out float w, out float life) {
    float h1 = hash1(i * 17 + 301), h2 = hash1(i * 29 + 303), h3 = hash1(i * 37 + 307), h4 = hash1(i * 41 + 311);
    float ta = C.z, hw = 0.5 * Cell.y / ta;
    float x = lerp(-0.85 * hw, 0.85 * hw, (i + 0.2 + 0.6 * h1) / N_CHIP);
    o = from_c(float2(x, x * ta + (h2 - 0.5) * 0.3 * Cell.y), C);
    hs = float2(0.4 + 0.18 * h3, 0.24 + 0.1 * h4) * Cell;
    float2 u = float2(1, ta) / sqrt(1 + ta * ta);
    float2 vc = -u * (90 + 220 * h2) * (h4 < 0.25 ? -0.6 : 1) + float2(0, -(160 + 190 * h3));
    v = float2(vc.x, vc.y * C.w) * max(Scale, 1);
    w = (h1 - 0.5) * 22;
    life = 0.38 + 0.2 * h3;
}

// ------------------------------------------------------------------ lo que entra
struct In { float4 cur; float key; float4 shell; float4 mouse; float focus; };

In read_inputs(float4 fk, float2 home, out float typed, out float entered) {
    In I;
    I.cur = Cursor; I.key = KeyTime; I.shell = Shell; I.mouse = Mouse; I.focus = Focus;
    typed = 0; entered = 0;
    if (FAKE_KEY > 0) {
        float t = Time, tk = FAKE_KEY, last = -1;
        [loop] for (int i = 0; i < FAKE_LEN; i++) {
            tk += 0.07 + 0.075 * hash1(i * 7 + 3) + ((i % 5) == 4 ? 0.11 : 0);
            if (tk <= t) { typed = i + 1; last = tk; }
        }
        float tE = tk + 0.55, tEnd = tE + 0.32;
        float2 base = fk.zw;
        if (t >= tE) { last = tE; entered = 1; }
        I.key = last < 0 ? t : t - last;
        I.cur.xy = float2(base.x + typed * Cell.x, base.y);
        if (t >= tE) I.cur.xy = t < tEnd ? float2(Grid.x, base.y + Cell.y) : float2(base.x, base.y + 2 * Cell.y);
        I.shell = float4(t >= tE && t < tEnd ? 1 : 0, t < tE ? t : (t < tEnd ? t - tE : t - tEnd), t >= tEnd ? FAKE_CODE : 0, t >= tEnd ? 1 : 0);
    }
    if (FAKE_MOUSE > 0) {
        float m = Time - FAKE_MOUSE;
        if (m >= 0) {
            float2 a = home + float2(-22 * Cell.x, 5 * Cell.y), b = home + float2(-5 * Cell.x, 2.2 * Cell.y);
            float g = ease(m / 0.9);
            I.mouse = float4(lerp(a, b, g), m < 0.9 ? 0 : m - 0.9, 0);
        }
    }
    if (FAKE_BLUR > 0 && Time >= FAKE_BLUR) I.focus = 0;
    return I;
}

// ------------------------------------------------------------------ update
groupshared uint gA[64], gB[64], gInk[64], gCol[512];
groupshared uint gFpA, gFpB, gRight;
groupshared int gRow;

// Dos bits por celda: si hay tinta arriba y abajo.
uint cell_bits(float2 o) {
    float a = max(ink(o + Cell * float2(0.35, 0.34)), ink(o + Cell * float2(0.64, 0.28)));
    float b = max(ink(o + Cell * float2(0.38, 0.66)), ink(o + Cell * float2(0.66, 0.60)));
    return (a > 0.3 ? 1u : 0u) | (b > 0.3 ? 2u : 0u);
}
// La columna j (de 24) de una linea que va de x0 a x1.
float fp_x(float x0, float x1, uint j, out bool ok) {
    float n = max(1, round((x1 - x0) / Cell.x));
    ok = j < min(n, 24.0);
    float c = n <= 24 ? j : floor(j * n / 24.0);
    return x0 + c * Cell.x;
}

void spring2(inout float2 p, inout float2 v, float2 to, float f, float z, float h) {
    float w = PI2 * f;
    v += (w * w * (to - p) - 2 * z * w * v) * h;
    p += v * h;
}
void springA(inout float a, inout float v, float to, float f, float z, float h) {
    float w = PI2 * f;
    v += (w * w * wrapA(to - a) - 2 * z * w * v) * h;
    a += v * h;
}
// Desde donde se corta: desde arriba si hay lugar arriba, si no desde abajo.
float dir_v(float r0, float rows) {
    float up = r0, dn = rows - 1 - r0;
    return up >= 9.5 ? 1 : dn >= 9.5 ? -1 : (up >= dn ? 1 : -1);
}
float ttime(float4 a, float4 b, uint j) { return j < 4 ? a[j & 3] : b[j & 3]; }
float lerpA(float a, float b, float t) { return a + wrapA(b - a) * t; }
float4 put(float4 top, float4 under) { return top + under * (1 - top.a); }   // premultiplicados
#define RIM float3(0.025, 0.03, 0.045)      // el borde oscuro: se ve sobre cualquier fondo

[numthreads(256, 1, 1)] void update(uint id : SV_GroupIndex) {
    float t = Time;
    float4 misc = Next[S_MISC], prev = Next[S_PREV], home = Next[S_HOME];
    float4 cmd = Next[S_CMD], fp = Next[S_FP], cmdp = Next[S_CMDP], fpp = Next[S_FPP];
    float4 fk = Next[S_FAKE];
    bool inited = misc.x != 0;
    float typed, entered;
    In I = read_inputs(fk, home.xy, typed, entered);
    bool busy = I.shell.x > 0;
    bool ended = inited && I.shell.w != prev.y;
    // Ctrl+C no es un error: 0xC000013A (Windows) y 130 (SIGINT)
    float code = I.shell.z;
    bool intr = abs(code + 1073741510.0) < 512 || abs(code - 3221225786.0) < 512 || abs(code - 130) < 0.5;
    bool failed = ended && code != 0 && !intr && CUT != 0 && I.focus > 0.5;   // sin el foco, tranquila
    bool fake = FAKE_KEY > 0;
    float cols = floor((Grid.z - Grid.x) / Cell.x + 0.5), rows = floor((Grid.w - Grid.y) / Cell.y + 0.5);
    float crow = floor((I.cur.y - Grid.y) / Cell.y + 0.5);
    bool doFp = !fake && !busy && cmd.w > 0 && cmd.z - cmd.y >= Cell.x * 0.5 && I.key < 0.8;
    bool doSearch = failed && !fake;
    bool doHome = !inited || t >= home.z;
    // Que linea buscar: la ultima que tenia algo escrito, arriba del cursor.
    bool useCur = cmd.w > 0 && cmd.z - cmd.y >= Cell.x * 0.5 && cmd.x < I.cur.y - 0.5 * Cell.y;
    float4 sc = useCur ? cmd : cmdp, sf = useCur ? fp : fpp;

    if (id < 64) { gA[id] = 0; gB[id] = 0; gInk[id] = 0; }
    gCol[id] = 0; gCol[id + 256] = 0;
    if (id == 0) { gFpA = 0; gFpB = 0; gRight = 0; gRow = -1; }
    GroupMemoryBarrierWithGroupSync();

    // La huella de la linea que se esta escribiendo.
    [branch] if (doFp) {
        if (id < 24) {
            bool ok;
            float x = fp_x(cmd.y, cmd.z, id, ok);
            if (ok) {
                uint b = cell_bits(float2(x, cmd.x));
                if (id < 12) InterlockedOr(gFpA, b << (2 * id)); else InterlockedOr(gFpB, b << (2 * (id - 12)));
            }
        }
    }
    // Fallo un comando: donde quedo su linea (pudo subir con la salida).
    [branch] if (doSearch) {
        uint i = id >> 2, part = id & 3;
        float r = crow - 1 - i;
        if (r >= 0 && sc.w > 0) {
            [loop] for (uint j = part * 6; j < part * 6 + 6; j++) {
                bool ok;
                float x = fp_x(sc.y, sc.z, j, ok);
                if (!ok) break;
                uint b = cell_bits(float2(x, Grid.y + r * Cell.y));
                if (j < 12) InterlockedOr(gA[i], b << (2 * j)); else InterlockedOr(gB[i], b << (2 * (j - 12)));
            }
        }
    }
    // La casa: el lugar mas vacio del margen derecho.
    [branch] if (doHome) {
        uint r = id >> 2, c = id & 3;
        if (r < uint(rows)) {
            float2 o = float2(Grid.x + (cols - 4 + c) * Cell.x, Grid.y + r * Cell.y);
            if (cell_bits(o) != 0) InterlockedAdd(gInk[r], 1);
        }
    }
    GroupMemoryBarrierWithGroupSync();
    if (id == 0 && failed && fake) gRow = int(floor((fk.w - Grid.y) / Cell.y + 0.5));
    if (id == 0 && doSearch) {
        uint fa = uint(sf.x), fb = uint(sf.y);
        uint total = countbits(fa) + countbits(fb);
        int found = -1, fallback = -1;
        [loop] for (uint q = 0; q < 64; q++) {
            if (crow - 1 - q < 0) break;
            if (fallback < 0 && (gA[q] | gB[q]) != 0) fallback = int(q);
            uint ham = countbits(gA[q] ^ fa) + countbits(gB[q] ^ fb);
            if (total >= 3 && ham <= max(2u, total / 8)) { found = int(q); break; }
        }
        int q2 = found >= 0 ? found : fallback;
        gRow = q2 >= 0 ? int(crow - 1 - q2) : int(max(crow - 1, 0));
    }
    GroupMemoryBarrierWithGroupSync();
    // Hasta donde llega lo escrito en esa fila, y que columnas estan libres arriba (o abajo) de ella.
    [branch] if (failed) {
        float ry = Grid.y + gRow * Cell.y;
        float dv = dir_v(gRow, rows);
        int ra = dv > 0 ? gRow - 9 : gRow, rb = dv > 0 ? gRow : gRow + 9;
        ra = max(ra, 0); rb = min(rb, int(rows) - 1);
        [loop] for (uint c = id; c < min(uint(cols), 512u); c += 256) {
            if (doSearch && cell_bits(float2(Grid.x + c * Cell.x, ry)) != 0) InterlockedMax(gRight, c + 1);
            uint any = 0;
            [loop] for (int r = ra; r <= rb; r++) any |= cell_bits(float2(Grid.x + c * Cell.x, Grid.y + r * Cell.y));
            gCol[c] = any;
        }
    }
    GroupMemoryBarrierWithGroupSync();
    if (id != 0) return;

    // ---------------------------------------------------------------- hilo 0
    float dt = clamp(Delta, 0.0, 0.1);
    float k = k_unit(), cw = Cell.x, ch = Cell.y;
    float4 pos = Next[S_POS], rot = Next[S_ROT], md = Next[S_MODE];
    float4 cut = Next[S_CUT], cut2 = Next[S_CUT2], sl = Next[S_SLASH], kin = Next[S_KIN];
    float4 fx = Next[S_FX], idl = Next[S_IDLE], sh = Next[S_SH], dash = Next[S_DASH], flick = Next[S_FLICK];
    float4 piv = Next[S_PIV];
    float mode = md.x;

    if (!inited) {
        fk.zw = Cursor.xy + float2(FAKE_COL * Cell.x, 0);
        float2 h0 = float2(Grid.z - 3.0 * cw, Grid.y + rows * 0.3 * ch);
        home = float4(h0, 0, 0);
        pos = float4(h0, 0, 0);
        rot = float4(PI / 2 + 0.16, 0, 0, 0);
        md = float4(M_IDLE, t, 0, 0);
        mode = M_IDLE;
        prev = float4(I.key, I.shell.w, 0, 0);
        idl = float4(t + 4 + 4 * hash1(uint(Seed * 9000)), 0, -10, 0);
        sh = float4(0, 0, 1, 0);
        sl = 0; fx = float4(-10, -10, -10, -10); dash = float4(-10, 0, 0, 0); flick = float4(-10, 0, 0, 0);
        misc = float4(1, 0, 0, 0);
        float2 anc = h0 - dirA(rot.x) * ANCHOR * k;
        [unroll] for (int i = 0; i < 5; i++) {
            float2 p = anc + float2(0, i * 3.9 * k);
            Next[S_TAS + i] = float4(p, p);
        }
        [unroll] for (int j = 0; j < N_TR; j++) Next[S_TR + j] = float4(h0, h0 + dirA(rot.x) * LB * k);
        Next[S_TRT] = -10; Next[S_TRT + 1] = -10;
    }
    fk.xy = float2(typed, entered);

    // La casa.
    if (doHome) {
        float best = 1e9, br = home.w;
        float lo = 2, hi = max(2, rows - 7);
        float near_ = clamp(round(rows * 0.3), lo, hi);
        [loop] for (float r = lo; r <= hi; r++) {
            uint n = 0;
            [unroll] for (int q = -2; q < 7; q++) n += gInk[uint(clamp(r + q, 0, 63))];
            float score = n * 4 + abs(r - home.w) * 0.12 + abs(r - near_) * 0.05 + (abs(r + 2.5 - crow) < 5 ? 3 : 0);
            if (score < best) { best = score; br = r; }
        }
        if (!inited) br = near_;
        home.w = br;
        home.xy = float2(Grid.z - 3.0 * cw, Grid.y + br * ch + 0.9 * ch);
        home.z = t + 0.7;
    }

    // ------------------------------------------------ eventos
    bool key = inited && I.key + 1e-4 < prev.x;
    bool okend = ended && I.shell.z == 0;
    float userIdle = min(I.key, I.mouse.z);
    bool hasCursor = I.cur.z > 0;
    bool focused = I.focus > 0.5;
    sh.z = lerp(sh.z, focused ? 1 : 0, 1 - exp(-dt * 2.5));   // calma
    float calm = sh.z;
    if (busy && prev.z == 0) md.w = t;
    prev.z = busy ? 1 : 0;

    // La huella es de la linea de antes (la de Next): primero se guarda.
    if (doFp) fp = float4(gFpA, gFpB, 0, cmd.x);
    // La linea del comando: donde esta el cursor mientras no corre nada.
    if (!busy && hasCursor) {
        bool newRow = abs(I.cur.y - cmd.x) > 0.5 || cmd.w == 0;
        if (newRow) {
            if (cmd.w > 0 && cmd.z - cmd.y >= cw * 0.5) { cmdp = cmd; fpp = fp; }
            cmd = float4(I.cur.y, I.cur.x, I.cur.x, 1);
            fp = 0;
        } else {
            cmd.y = min(cmd.y, I.cur.x);
            cmd.z = max(cmd.z, I.cur.x);
        }
    }

    // Fallo: a cortar.
    if (failed) {
        float rowTop, rightX, x0;
        if (fake) { rowTop = fk.w; rightX = fk.z + FAKE_LEN * cw; x0 = fk.z; }
        else {
            rowTop = Grid.y + gRow * ch; rightX = Grid.x + gRight * cw;
            x0 = sc.w > 0 && sc.y < rightX - 2 * cw ? sc.y : Grid.x;
        }
        rightX = max(rightX, Grid.x + 2 * cw);
        x0 = clamp(x0, Grid.x, rightX - 2 * cw);
        float ta = TAN_CUT * (0.88 + 0.24 * hash1(uint(t * 997) + 5));
        float hb = 0.5 * ch, hw = hb / ta;
        float xm = lerp(x0, rightX, 0.55);
        float dv = dir_v(gRow, rows);
        cut = float4(rowTop + hb, xm, ta, dv);
        // de donde sale el tajo: la primera franja libre a la derecha de la linea
        float xmin = max(rightX + 2 * cw, xm + hw + 4.5 * cw);
        int g0 = int(ceil((xmin - Grid.x) / cw)), gmax = int(cols) - 12;
        int g = -1, best = 999, gb = min(g0, gmax);
        [loop] for (int c = max(g0, 1); c <= gmax; c++) {
            int n = 0;
            [loop] for (int j = -1; j <= 11; j++) n += gCol[c + j] != 0 ? 1 : 0;
            if (n == 0) { g = c; break; }
            if (n < best) { best = n; gb = c; }
        }
        if (g < 0) g = g0 > gmax ? min(g0, int(cols) - 2) : gb;
        float xLc = Grid.x + (g + 0.5) * cw - xm, xhs = -hw - cw;
        float ttr = clamp((xLc - xhs) / (750 * cw), 0.04, 0.14);
        cut2 = float4(xLc, xhs, rightX, ttr);
        piv = float4(from_c(float2(xLc, path_c(xLc, cut) - (RP + LB) * k), cut), 0, 0);
        sl = float4(t, 0, 0, 0);
        mode = M_STRIKE;
        md.y = t;
        dash.w = 0;
    }
    if (okend) {
        fx.x = t;
        kin.xy = pos.xy;                 // donde saluda
        idl.w += mode == M_ESCORT ? PI2 : 0;
        if (prev.w != 0 || FAKE_KEY > 0 || hash1(uint(I.shell.w) * 31 + 7) < 0.2) fx.y = t;   // saludo: despues de un error, o a veces
    }
    if (ended) prev.w = intr ? 0 : code;

    // ------------------------------------------------ modo
    float sinceKey = I.key;
    if (mode == M_SHEATH) {
        if (userIdle < 0.4) {
            // despierta; si fue una tecla, ya va a acompanar
            bool esc = ESCORT != 0 && key && focused && hasCursor && !busy;
            mode = esc ? M_ESCORT : M_IDLE; md.y = t; fx.w = t; idl.w += PI2;
        }
    } else if (mode == M_IDLE) {
        if (ESCORT != 0 && key && focused && hasCursor && !busy) { mode = M_ESCORT; md.y = t; }
        else if (userIdle > SHEATHE_AFTER && !busy) { mode = M_SHEATH; md.y = t; }
    } else if (mode == M_ESCORT) {
        if (!focused || !hasCursor || (sinceKey > 4.0 && !busy) || (busy && t - md.w > 1.2)) { mode = M_IDLE; md.y = t; }
    }

    // ------------------------------------------------ a donde va
    float2 P = pos.xy, V = pos.zw;
    float th = rot.x;
    float2 tgt = home.xy;
    float tth = PI / 2 + 0.16;
    float f = 0.9, z = 0.55, fa = 1.3, za = 0.5;
    float charge = 0, tremble = 0, front = 0;
    float2 salute_at = kin.xy;
    bool kinematic = false;
    float2 kinP = P; float kinTh = th;

    // casa: flota
    float wob = calm * 0.75 + 0.25;
    float2 wander = float2(noise(float2(t * 0.045, 3.1)) - 0.5, noise(float2(t * 0.05, 9.7)) - 0.5) * float2(1.6 * cw, 1.2 * ch) * wob;
    float bob = (2.4 * sin(t * 1.21 * (0.6 + 0.4 * calm)) + 1.1 * sin(t * 0.63 + 1.7)) * k * wob;
    float sway = (0.07 * sin(t * 0.53) + 0.04 * sin(t * 1.37 + 0.4)) * wob;

    if (mode == M_IDLE || mode == M_SHEATH) {
        tgt = home.xy + wander + float2(0, bob);
        tth = PI / 2 + 0.16 + sway;
        if (mode == M_SHEATH) { tth = PI / 2 + 0.42 + sway * 0.4; tgt = home.xy + float2(0, 0.3 * ch + bob * 0.4); f = 0.6; }
        // gestos de vez en cuando
        if (mode == M_IDLE && focused && t >= idl.x) {
            float r = hash1(uint(t * 977) + uint(Seed * 5000));
            idl.y = r < 0.42 ? 0 : r < 0.72 ? 1 : r < 0.86 ? 2 : 3;
            idl.z = t;
            if (idl.y == 0) idl.w += PI * (hash1(uint(t * 31)) < 0.5 ? 1 : -1);
            idl.x = t + 6.5 + 9 * hash1(uint(t * 131) + 17);
        }
        float ge = t - idl.z;
        if (idl.y == 1 && ge < 6) tgt += float2(-1.2 * cw, -0.6 * ch) * sin(PI * saturate(ge / 6));                 // se corre un poco
        if (idl.y == 3 && ge < 3) tgt.y -= 0.8 * ch * sin(PI * saturate(ge / 3)) * sin(PI * saturate(ge / 3));       // se estira
        if (idl.y == 2 && ge < 2.4) {                                                                                 // un giro lento
            float spin = ge < 0.35 ? -0.3 * sin(PI * ge / 0.35 * 0.5) : -0.3 + (PI2 + 0.3) * ease((ge - 0.35) / 1.6);
            tth += spin;
            fa = 2.2; za = 0.6;
            if (ge > 2.2) idl.y = 0;   // el error del angulo se envuelve: no hay salto
        }
        // el mouse
        float2 m = I.mouse.xy;
        bool mIn = all(m >= Grid.xy) && all(m < Grid.zw) && focused && mode == M_IDLE;
        float dm = length(m - (P + dirA(th) * 20 * k));
        if (mIn && I.mouse.z > 0.35 && I.mouse.z < 8 && length(m - home.xy) < 16 * cw) {
            tgt = m + float2(5.0 * cw, -5.2 * ch) + float2(0, bob);
            f = 0.75; z = 0.8;
        }
        if (mIn && I.mouse.z < 8 && dm < 26 * cw) {
            float want = atan2(m.y - P.y, m.x - P.x);
            tth += clamp(wrapA(want - tth) * 0.45, -0.55, 0.55) * smoothstep(26 * cw, 10 * cw, dm);
        }
    } else if (mode == M_ESCORT) {
        if (!busy) {
            float right = I.cur.x + max(I.cur.z, cw);
            float tipX = right + 0.9 * cw;
            uint taken = 0;
            [unroll] for (int q = 1; q <= 7; q += 2) taken |= cell_bits(float2(right + q * cw, I.cur.y));
            bool want = taken != 0 || tipX + (LB + ANCHOR + 6) * k >= Grid.z;
            md.z = saturate(md.z + (want ? dt : -dt) / 0.35);
            bool room = md.z < 0.5;
            if (room) {
                tth = PI - 0.07;
                float2 tip = float2(tipX, I.cur.y + 0.52 * ch);
                tgt = tip - dirA(tth) * LB * k;
            } else {
                tth = PI - 1.05;
                float2 tip = float2(I.cur.x + 0.3 * cw, I.cur.y - 0.1 * ch);
                tgt = tip - dirA(tth) * LB * k;
            }
            dash.yz = tgt;
            tgt.y += 0.9 * k * sin(t * 2.3);
            tth += 0.03 * sin(t * 1.7);
        } else {
            tgt = dash.yz;
            tth = PI - 0.07;
        }
        f = 4.2; z = 0.5; fa = 2.6; za = 0.42;
        if (key) { rot.y -= 2.4 + 1.4 * hash1(uint(t * 1000)); V += float2(55, 18) * k; fx.z = t; }
    } else if (mode == M_STRIKE) {
        float dv = cut.w;
        float2 Pc = to_c(piv.xy, cut);
        front = 1;
        if (sl.y == 0) {
            // llega al lugar del amague, a la derecha de la linea
            float thd = TH_COCK * dv;
            tgt = from_c(Pc, cut) + dirA(thd) * RP * k; tth = thd;
            f = 3.8; z = 0.8; fa = 3.8; za = 0.7;
            if ((length(P - tgt) < 0.8 * cw && length(V) < 500 * k) || t - sl.x > 0.6) {
                sl.y = t;
                sl.z = t + T_WIND + T_SWING + cut2.w + T_STOP;     // cuando se parte
            }
        }
        if (sl.y > 0) {
            float e = strike_clock(t - sl.y, cut2.w);
            float thd = swing_c(e) * dv;
            float2 G = from_c(Pc + piv_off(e), cut) + dirA(thd) * RP * k;
            if (e < T_WIND) {
                float w = ease(e / T_WIND);
                tgt = G; tth = thd;
                f = 6.5; z = 0.9; fa = 7; za = 0.85;
                charge = w; tremble = w * w;
                kin = float4(P, th, 0);
            } else if (e < T_WIND + T_SWING + T_FOL) {
                float u = saturate((e - T_WIND) / (T_SWING * 0.7));
                float2 G0 = from_c(Pc + piv_off(T_WIND), cut) + dirA(TH_COCK2 * dv) * RP * k;
                kinP = G + (kin.xy - G0) * pow(1 - u, 3);
                kinTh = thd;
                kinematic = true;
                charge = 1 - saturate((e - T_WIND) / T_SWING);
            } else {
                float ts = t - sl.z;
                tgt = G; tth = thd + 0.1 * dv * smoothstep(0, 0.3, ts);
                f = 3.2; z = 0.6; fa = 3.4; za = 0.32;
                if (sl.w == 0 && ts > 0.05) { sl.w = t; rot.y += 15 * dv; flick = float4(t, P, th); }
                front = ts < 0.25 ? 1 : 0;
                if (ts > T_BACK) { mode = (ESCORT != 0 && sinceKey < 4 && focused && hasCursor) ? M_ESCORT : M_IDLE; md.y = t; dash.x = -10; }
            }
        }
    }

    // saludo / exito
    float ts_ = t - fx.y;
    if (ts_ < 0.95 && (mode == M_IDLE || mode == M_ESCORT)) {
        float w = smoothstep(0, 0.14, ts_) * (1 - smoothstep(0.6, 0.95, ts_));
        if (mode == M_ESCORT) {
            tgt = salute_at;                // se queda donde esta mientras saluda
            tth = lerpA(tth, tth + 0.42, w);
        } else {
            tth = lerpA(tth, -PI / 2, w);
            tgt.y -= 0.6 * ch * w;
        }
        fa = max(fa, 3.0); za = 0.38;
    }

    // vuelo largo: amague, sale de punta, frena
    float far = length(tgt - P);
    if (!focused && mode != M_STRIKE) { f = min(f, 0.7); z = max(z, 0.8); dash.w = 0; }
    if (focused && !kinematic && mode != M_STRIKE && far > 5 * cw && length(V) < 260 * k && t - dash.x > 0.5) {
        dash.x = t; dash.w = 1;
    }
    if (mode == M_STRIKE && sl.y == 0 && far > 5 * cw && t - dash.x > 0.5) { dash.x = t; dash.w = 1; }
    float dsn = t - dash.x;
    float2 dir = far > 1 ? (tgt - P) / far : float2(1, 0);
    if (dash.w > 0) {
        if (dsn < 0.13) {
            float e = sin(PI * 0.5 * dsn / 0.13);
            tgt = P - dir * 0.35 * cw * e;   // se echa atras
            tth = atan2(dir.y, dir.x);
            f = 5; z = 0.9; fa = 5.5; za = 0.75;
        } else {
            if (dsn - dt < 0.13) {
                float2 perp = float2(dir.y, -dir.x);
                if (perp.y > 0) perp = -perp;
                V += perp * min(far, 700 * k) * 1.1;   // sale en arco
            }
            f = max(f, 2.3); z = max(z, 0.72);
            if (far < 1.2 * cw || dsn > 1.5) dash.w = 0;
        }
    }
    // de punta cuando va rapido
    float speed = length(V);
    float align = smoothstep(260 * k, 1000 * k, speed) * (dash.w > 0 || mode == M_IDLE || mode == M_STRIKE ? 1 : 0.5);
    if (align > 0) { tth = lerpA(tth, atan2(V.y, V.x), align); fa = max(fa, lerp(fa, 4.5, align)); }

    // ------------------------------------------------ integrar
    float rollT = idl.w + clamp(-rot.y * 0.10, -0.9, 0.9);
    float fr = idl.y == 0 && t - idl.z < 3 ? 0.55 : 1.0;
    int n = clamp(int(ceil(dt * 240)), 1, 24);
    float h = dt / n;
    float2 P0 = P;
    [loop] for (int s = 0; s < n; s++) {
        spring2(P, V, tgt, f, z, h);
        springA(th, rot.y, tth, fa, za, h);
        springA(rot.z, rot.w, rollT, fr, 0.55, h);
    }
    if (kinematic) {
        V = dt > 0 ? (kinP - P0) / dt : 0;
        P = kinP; th = kinTh; rot.y = 0;
        if (t - sl.y > T_WIND + T_SWING) V *= 0.2;    // al soltarlo no sale disparada
    }
    if (length(V) > 9000 * k) V = normalize(V) * 9000 * k;
    th = wrapA(th);
    if (abs(rot.z) > PI2 * 4) { rot.z -= PI2 * round(rot.z / PI2); idl.w -= PI2 * round(idl.w / PI2); }
    // nunca sobre la letra que se escribe
    if (mode == M_ESCORT && !busy) {
        float2 tip = P + dirA(th) * LB * k;
        float right = I.cur.x + max(I.cur.z, cw) + 0.3 * cw;
        bool sameRow = abs(tip.y - (I.cur.y + 0.5 * ch)) < 0.9 * ch;
        if (sameRow && tip.x < right) { P.x += right - tip.x; V.x = max(V.x, 0); }
    }
    pos = float4(P, V);
    rot.x = th;

    // vaina
    float sTarget = mode == M_SHEATH ? 1 : 0;
    sh.x = sTarget > sh.x ? min(1, sh.x + dt / 1.1) : max(0, sh.x - dt / 0.3);
    sh.y = lerp(sh.y, mode == M_SHEATH && sh.x > 0.95 ? 1 : 0, 1 - exp(-dt * (mode == M_SHEATH ? 1.2 : 6)));

    // borla: sale del pomo hacia afuera y hacia arriba, y despues cae; asi no cuelga sobre el mango
    float2 A = dirA(th);
    float2 anc = P - A * ANCHOR * k;
    float4 T0 = float4(anc, anc);
    Next[S_TAS] = T0;
    float2 pp = anc;
    float2 Nup = float2(-A.y, A.x);
    Nup *= -clamp(Nup.y * 5, -1, 1);
    float2 rest = normalize(-0.35 * A + 1.0 * Nup + 1e-4);
    [unroll] for (int i = 1; i < 5; i++) {
        float4 q = Next[S_TAS + i];
        float2 vel = (q.xy - q.zw) * pow(0.9, dt * 60);
        if (length(vel) > 40 * k) vel = normalize(vel) * 40 * k;
        float2 wind = float2(noise(float2(t * 0.8, i * 3.3)) - 0.5, noise(float2(t * 0.7, i * 5.1)) - 0.5) * 220 * k * wob;
        float2 np = q.xy + vel + (float2(0, 520 * k) + wind) * dt * dt;
        float2 want = anc + rest * (i * 3.9 * k);
        np += (want - np) * (1 - exp(-dt * (i == 1 ? 30.0 : i == 2 ? 9.0 : 2.5 / i)));
        float2 d = np - pp;
        float L = length(d);
        np = pp + (L > 1e-3 ? d / L : float2(0, 1)) * 3.9 * k;
        Next[S_TAS + i] = float4(np, q.xy);
        pp = np;
    }

    // estela
    uint head = (uint(misc.y) + 1) % N_TR;
    misc.y = head;
    Next[S_TR + head] = float4(P, P + A * LB * k);
    float4 tt0 = Next[S_TRT], tt1 = Next[S_TRT + 1];
    tt0 = lerp(tt0, t, float4(head == 0, head == 1, head == 2, head == 3));
    tt1 = lerp(tt1, t, float4(head == 4, head == 5, head == 6, head == 7));
    Next[S_TRT] = tt0; Next[S_TRT + 1] = tt1;

    // lo que se dibuja
    float2 trem = tremble * 1.2 * k * float2(sin(t * 97), cos(t * 83));
    Next[S_DRAW0] = float4(P + trem, th, rot.z);
    float shine = saturate((t - fx.x) / 0.42);
    if (t - fx.y < 0.95) shine = saturate((t - fx.y - 0.2) / 0.42);
    Next[S_DRAW1] = float4(sh.x, sh.y, charge, shine);
    Next[S_DRAW2] = float4(t - fx.z, 0.10 + 0.5 * charge, front, kinematic || (mode == M_STRIKE && sl.y > 0) ? 0 : 1);

    // cajas: la espada (con borla, estela y gotas) y el corte
    float2 c0 = P + A * (LB - ANCHOR - 4) * 0.5 * k;
    float rad = (LB + ANCHOR + 4) * 0.5 * k + 15 * k + 6;
    float4 bs = float4(c0 - rad, c0 + rad);
    [unroll] for (int b = 1; b < 5; b++) { float2 q = Next[S_TAS + b].xy; bs.xy = min(bs.xy, q - 4 * k); bs.zw = max(bs.zw, q + 4 * k); }
    [unroll] for (int j = 0; j < N_TR; j++) {
        float tj = ttime(tt0, tt1, j);
        if (t - tj < 0.16) { float4 q = Next[S_TR + j]; bs.xy = min(bs.xy, min(q.xy, q.zw) - 3); bs.zw = max(bs.zw, max(q.xy, q.zw) + 3); }
    }
    if (t - flick.x < 0.9) { bs.xy = min(bs.xy, flick.yz - 300 * k); bs.zw = max(bs.zw, flick.yz + float2(300, 420) * k); }
    bs = float4(max(bs.xy, 0), min(bs.zw, Size));
    Next[S_BOXS] = bs;
    float4 bc = 0;
    if (sl.x > 0 && t - sl.x < 3.2) {
        // en el marco del corte: del borde izquierdo hasta pasar el giro; de bien arriba (pedazos) a un poco abajo
        float2 Pc = to_c(piv.xy, cut);
        float R = (RP + LB + 16) * k;
        float2 a0 = from_c(float2(Grid.x - cut.y - 2, min(-7 * ch, Pc.y - R - 2 * ch)), cut);
        float2 a1 = from_c(float2(max(cut2.x, Pc.x + R) + 3 * cw, 3 * ch), cut);
        bc = float4(min(a0, a1), max(a0, a1));
        bc = float4(max(bc.xy, 0), min(bc.zw, Size));
    }
    Next[S_BOXC] = bc;

    prev.x = I.key;
    prev.y = I.shell.w;
    md.x = mode;
    Next[S_POS] = pos; Next[S_ROT] = rot; Next[S_MODE] = md; Next[S_HOME] = home; Next[S_PREV] = prev;
    Next[S_CMD] = cmd; Next[S_FP] = fp; Next[S_CMDP] = cmdp; Next[S_FPP] = fpp;
    Next[S_CUT] = cut; Next[S_CUT2] = cut2; Next[S_SLASH] = sl; Next[S_KIN] = kin;
    Next[S_FX] = fx; Next[S_IDLE] = idl; Next[S_SH] = sh; Next[S_DASH] = dash; Next[S_FLICK] = flick;
    Next[S_MISC] = misc; Next[S_FAKE] = fk; Next[S_PIV] = piv;
    Next[S_DBG] = I.mouse;
}

// ------------------------------------------------------------------ la terminal (y el comando de mentira)
float4 src(float2 px) {
    [branch] if (FAKE_KEY > 0) {
    float4 F = State[S_FAKE];
    float2 c = floor((px - Grid.xy) / Cell), o = px - (Grid.xy + c * Cell);
    float2 b = floor((F.zw - Grid.xy) / Cell + 0.5);
    float2 cur = F.y > 0 ? float2(b.x, b.y + 2) : float2(b.x + F.x, b.y);
    float4 caret = term(Grid.xy + b * Cell + o);        // el cursor de verdad, para copiarlo
    float4 empty = term(Grid.xy + float2(b.x + 40, b.y) * Cell + o);
    if (c.y == b.y && c.x >= b.x && c.x < b.x + F.x) return term(Grid.xy + float2(FAKE_SRC.y + c.x - b.x, FAKE_SRC.x) * Cell + o);
    if (all(c == cur)) return caret;
    if (all(c == b)) return empty;
    if (F.y > 0) {
        if (c.y == b.y + 1) return term(Grid.xy + float2(c.x, FAKE_SRC.z) * Cell + o);
        if (c.y == b.y + 2 && c.x < b.x) return term(Grid.xy + float2(c.x, b.y) * Cell + o);
    }
    }
    return term(px);
}
float4 src_bilinear(float2 p) {
    p -= 0.5;
    float2 i = floor(p), f = p - i;
    return lerp(lerp(src(i + 0.5), src(i + float2(1.5, 0.5)), f.x), lerp(src(i + float2(0.5, 1.5)), src(i + 1.5), f.x), f.y);
}
float ink_src(float2 p) { float4 c = src(p); return saturate(length(c.rgb - Bg.rgb * c.a) * 4); }
float near_ink(float2 px) {
    float n = 0, r = max(1, round(1.5 * Scale));
    [unroll] for (int y = -1; y <= 1; y++) [unroll] for (int x = -1; x <= 1; x++) n = max(n, ink_src(px + float2(x, y) * r));
    return n;
}

// ------------------------------------------------------------------ el renglon cortado
float ink_of(float4 c) { return saturate(length(c.rgb - Bg.rgb * c.a) * 4); }
float4 bgpix(float2 px) { float a = term(px).a; return float4(Bg.rgb * a, a); }
// Brasa: blanca recien cortada, despues dorada, despues roja.
float3 ember(float h) {
    float3 c = lerp(float3(0.9, 0.24, 0.08), HOT, saturate(h * 1.6));
    return lerp(c, float3(1, 1, 1), saturate(h * 2.5 - 1.5));
}
float4 cut_text(float2 px, float4 C, float4 SL) {
    float ts = Time - SL.z;
    if (SL.z <= 0 || ts < 0 || ts > T_HEAL1 + 0.05) return src(px);
    float ch = Cell.y, cw = Cell.x, hb = 0.5 * ch, ta = C.z, hw = hb / ta;
    float2 q = to_c(px, C);
    if (abs(q.y) > 1.6 * ch) return src(px);
    float2 u = float2(1, ta) / sqrt(1 + ta * ta);
    float ca = u.x;
    float D, phi, Dl;
    piece_anim(ts, D, phi, Dl);
    float2 Pv = float2(hw, hb);                 // donde la parte que cae se apoya
    float xl = Grid.x - C.y, xr = Grid.z - C.y;
    bool inBand = abs(q.y) < hb && q.x >= xl && q.x < xr;
    float4 res = inBand ? bgpix(px) : src(px);
    float heat = exp(-ts / 0.16);
    float3 emb = ember(heat);
    float heal = 1 - smoothstep(T_HEAL0, T_HEAL1, ts);

    // la parte de la izquierda (abajo del corte): cede un poco, en pixeles enteros (sigue nitida)
    float2 sd1 = px + round(float2(Dl * u.x, Dl * u.y * C.w));
    float2 s1 = to_c(sd1, C);
    float d1 = (s1.x * ta - s1.y) * ca;         // > 0: arriba del corte
    float tint = (0.12 + 0.88 * heat) * heal;
    [branch] if (abs(s1.y) < hb && s1.x >= xl && s1.x < xr && d1 < 0.5) {
        float4 c = src(sd1);
        float ia = ink_of(c), cov = saturate(0.5 - d1);
        c.rgb = lerp(c.rgb, emb * c.a, ia * exp(-abs(d1) / (1.2 * max(Scale, 1))) * tint);
        res = lerp(res, c, inBand ? cov : cov * ia);
    }
    // la de la derecha (arriba del corte): se desliza por el corte y se inclina sobre la punta del otro
    float cs = cos(phi), sn = sin(phi);
    float2 r = q - Pv - D * u;
    float2 s2 = Pv + float2(cs * r.x + sn * r.y, -sn * r.x + cs * r.y);
    float d2 = (s2.x * ta - s2.y) * ca;
    [branch] if (abs(s2.y) < hb && s2.x >= xl && s2.x < xr && d2 > -0.5) {
        float4 c = src_bilinear(from_c(s2, C));
        float ia = ink_of(c), cov = saturate(d2 + 0.5);
        c.rgb = lerp(c.rgb, emb * c.a, ia * exp(-abs(d2) / (1.2 * max(Scale, 1))) * tint);
        res = lerp(res, c, inBand ? cov : cov * ia);
    }
    // la grieta entre las dos: brasas, y los bordes encendidos
    float e1 = smoothstep(-hw - 1, -hw + 2, s1.x) * (1 - smoothstep(hw - 2, hw + 1, s1.x));
    float e2 = smoothstep(-hw - 1, -hw + 2, s2.x) * (1 - smoothstep(hw - 2, hw + 1, s2.x));
    float gap = d1 > 0 && d2 < 0 ? e1 * e2 : 0;
    float sc = max(Scale, 1);
    float rim = exp(-sq(d1 / (0.65 * sc))) * e1 + 0.6 * exp(-sq(d2 / (0.65 * sc))) * e2;
    float bloom = (exp(-abs(d1) / (3 * sc)) * e1 + exp(-abs(d2) / (3 * sc)) * e2) * exp(-ts / 0.08);
    float I = gap * (0.35 + 0.55 * heat) + rim * (0.4 + 1.3 * heat) + 0.8 * bloom;
    I *= (0.8 + 0.2 * noise(float2(q.x * 0.3, ts * 20))) * (0.35 + 0.65 * heal);
    res.rgb += emb * I;
    res.a = max(res.a, saturate(I));
    return res;
}

float spark(float2 px, float2 o, float2 v, float g, float tau, float life, float w) {
    if (tau < 0 || tau > life) return 0;
    float2 p = o + v * tau + float2(0, 0.5 * g * tau * tau);
    float t2 = max(0, tau - 0.012);
    float2 q = o + v * t2 + float2(0, 0.5 * g * t2 * t2);
    float d = seg_dist(px, p, q);
    float fl = 1 - tau / life;
    return exp(-sq(d / w)) * fl * fl;
}

float4 slash_fx(float2 px, float4 C, float4 C2, float4 SL, float4 PV) {
    if (SL.y <= 0) return 0;
    float k = k_unit(), ch = Cell.y, cw = Cell.x, hb = 0.5 * ch, ta = C.z, hw = hb / ta;
    float sc = max(Scale, 1), kc = Cell.y / 20 * 1.3;
    float2 q = to_c(px, C);
    float e = strike_clock(Time - SL.y, C2.w);
    float tL = T_WIND + T_SWING;
    float ts = Time - SL.z;
    float4 acc = 0;

    // el barrido de la hoja al golpear
    [branch] if (e > T_WIND && e < tL + T_FOL) {
        float2 d = q - (to_c(PV.xy, C) + piv_off(e));
        float r = length(d) / k;
        if (r > RP + 12 && r < RP + LB + 1) {
            float a1 = swing_c(e), a0 = swing_c(max(e - 0.05, T_WIND));
            float span = a1 - a0;
            if (span > 0.05) {
                float rel = wrapA(atan2(d.y, d.x) - a0) / span;
                if (rel >= 0 && rel <= 1) {
                    float w = smoothstep(RP + 12, RP + LB, r);
                    float al = rel * rel * w * w * 0.6 * saturate(span / 0.6);
                    float3 col = lerp(lerp(STEEL, GLOW, 0.6), float3(1, 1, 1), w * rel * 0.5);
                    acc = put(float4(col * al, al), acc);
                }
            }
        }
    }
    // el tajo: una media luna de luz que sale de la punta y cruza el renglon
    [branch] if (e >= tL) {
        float xLc = C2.x, xhs = C2.y;
        float speed = (xLc - xhs) / C2.w;
        float xh = max(xLc - (e - tL) * speed, xhs - 3 * cw);
        if (q.x >= xh && q.x <= xLc + cw) {
            float yp = path_c(q.x, C);
            float sl_ = (path_c(q.x + 1, C) - path_c(q.x - 1, C)) * 0.5;
            float din = (yp - q.y) / sqrt(1 + sl_ * sl_);          // > 0: del lado de la espada
            float age = max(0, e - (tL + (xLc - q.x) / speed));
            float fade = saturate(1 - age / 0.24);
            if (fade > 0) {
                float taper = smoothstep(xLc + cw, xLc - 4 * cw, q.x) * (1 - smoothstep(xhs, xhs - 3 * cw, q.x));
                float lead = exp(-age / 0.045);
                float Th = (0.07 + 0.42 * lead) * ch * taper;
                float body = din > 0 ? pow(saturate(1 - din / max(Th, 0.5)), 2.2) : exp(-sq(din / (1.1 * sc)));
                float core = exp(-sq(din / (0.85 * sc))) * taper;
                float b = body * pow(fade, 1.5) * (0.3 + 0.7 * lead) * 0.9;
                float c = core * (0.45 + 0.55 * lead) * pow(fade, 0.5);
                float3 rgb = GLOW * b + lerp(GLOW, float3(1, 1, 1), 0.85) * c * 1.4;
                acc = put(float4(rgb, saturate(b * 0.7 + c)), acc);
            }
        }
    }
    // chispas y pedazos de letra al partirse; chispas al soldarse
    [branch] if (ts >= 0 && ts < T_HEAL1 + 0.5) {
        float3 rgb = 0; float a = 0;
        if (ts < 0.6) {
            [loop] for (int i = 0; i < 14; i++) {
                float h1 = hash1(i * 7 + 1), h2 = hash1(i * 13 + 5), h3 = hash1(i * 19 + 11);
                float x0 = lerp(-hw, hw, h1);
                float2 o = from_c(float2(x0, x0 * ta), C);
                float2 vc = float2(-(140 + 420 * h2) * (h3 < 0.15 ? -0.4 : 1), -(90 + 330 * h3)) * kc;
                float sp = spark(px, o, float2(vc.x, vc.y * C.w), 1500 * kc, ts - 0.02 * h1, 0.18 + 0.32 * h2, 0.85 * sc);
                rgb += lerp(float3(1, 1, 1), HOT, saturate(ts * 5)) * sp * 1.4;
                a = max(a, saturate(sp));
            }
        }
        float weld = exp(-sq((ts - (T_HEAL1 - 0.03)) / 0.07));
        if (weld > 0.01) {
            float dl = (q.x * ta - q.y) / sqrt(1 + ta * ta);
            float ed = smoothstep(-hw - 1, -hw + 2, q.x) * (1 - smoothstep(hw - 2, hw + 1, q.x));
            float l = (exp(-sq(dl / (0.8 * sc))) + 0.35 * exp(-abs(dl) / (3 * sc))) * weld * 1.5 * ed;
            rgb += lerp(float3(1, 1, 1), GLOW, 0.35) * l;
            a = max(a, saturate(l));
        }
        if (ts > T_HEAL1 - 0.1) {
            [loop] for (int j = 0; j < 7; j++) {
                float h1 = hash1(j * 5 + 71), h2 = hash1(j * 11 + 73);
                float x0 = lerp(-hw, hw, h1);
                float2 o = from_c(float2(x0, x0 * ta), C);
                float2 vc = float2((h2 - 0.5) * 160, -(40 + 120 * h2)) * kc;
                float sp = spark(px, o, float2(vc.x, vc.y * C.w), 900 * kc, ts - (T_HEAL1 - 0.06), 0.25 + 0.2 * h2, 0.6 * sc);
                rgb += lerp(float3(1, 1, 1), GLOW, 0.5) * sp;
                a = max(a, saturate(sp));
            }
        }
        acc = put(float4(rgb, saturate(a)), acc);
        // los pedazos: trozos de las letras que vuelan girando, todavia calientes
        if (ts < 0.6) {
            [loop] for (uint i = 0; i < N_CHIP; i++) {
                float2 o, hs, v; float w, life;
                chip_def(i, C, o, hs, v, w, life);
                float tau = ts - 0.012 * (i % 3);
                if (tau < 0 || tau > life) continue;
                float2 cc = o + v * tau + float2(0, 0.5 * 1700 * sc * tau * tau);
                float2 d = px - cc;
                if (dot(d, d) > dot(hs, hs) * 1.1) continue;
                float an = w * tau, cs = cos(an), sn = sin(an);
                float2 l = float2(cs * d.x + sn * d.y, -sn * d.x + cs * d.y);
                if (abs(l.x) > hs.x || abs(l.y) > hs.y) continue;
                float4 g = src(o + l);
                float ia = ink_of(g) * (1 - smoothstep(0.6 * life, life, tau));
                float hot = exp(-tau / 0.2);
                float3 col = lerp(g.rgb / max(g.a, 1e-3), ember(hot), 0.6 * hot);
                acc = put(float4(col * ia, ia), acc);
            }
        }
    }
    return acc;
}

// ------------------------------------------------------------------ la espada
float3 env_light(float3 n, float3 tint, float pw, float amt) {
    float3 R = float3(0, 0, -1) + 2 * n.z * n;
    float up = -R.y;
    float sky = smoothstep(-0.35, 0.7, up);
    float3 env = lerp(float3(0.20, 0.20, 0.23), float3(0.82, 0.90, 1.0), sky);
    env += 0.55 * exp(-sq((up - 0.10) / 0.07));
    float3 L = normalize(float3(-0.45, -0.80, 0.55));
    float s = pow(saturate(dot(R, L)), pw) * amt;
    return tint * env + s * float3(1, 0.97, 0.92);
}
float spineB(float u) {
    float ws = lerp(3.1, 2.4, saturate(u / LB));
    float q = saturate((u - (LB - CLIP)) / CLIP);
    return lerp(-ws, -0.3, pow(q, 1.15));
}
float edgeB(float u) {
    float we = lerp(3.9, 3.0, saturate(u / LB));
    float q = saturate((u - (LB - 9)) / 9);
    return lerp(-0.3, we, sqrt(saturate(1 - q * q)));
}
float soriB(float u) { float x = saturate(u / LB); return -1.3 * x * x; }

// Una capsula de radio variable; n: de su eje al borde (0..1).
float capsule(float2 p, float2 a, float2 b, float ra, float rb, out float2 n) {
    float2 pa = p - a, ba = b - a;
    float hh = saturate(dot(pa, ba) / dot(ba, ba));
    float2 q = pa - ba * hh;
    float r = lerp(ra, rb, hh), l = length(q);
    n = q / max(l, 1e-4) * saturate(l / max(r, 1e-3));
    return l - r;
}

float4 tassel(float2 px, float k) {
    float best = 1e9, along = 0;
    float2 prevp = State[S_TAS].xy;
    [unroll] for (int i = 1; i < 5; i++) {
        float2 p = State[S_TAS + i].xy;
        float d = seg_dist(px, prevp, p) - lerp(1.0, 0.7, i / 4.0) * k;
        if (d < best) { best = d; along = i; }
        prevp = p;
    }
    // el pompon al final
    float2 e = State[S_TAS + 4].xy, e0 = State[S_TAS + 3].xy;
    float2 ed = normalize(e - e0 + 1e-4);
    float dt_ = seg_dist(px, e - ed * 0.5 * k, e + ed * 3.4 * k) - 1.8 * k;
    float tuft = 0;
    if (dt_ < best) { best = dt_; tuft = 1; }
    float ow = max(1, round(Scale));
    float cov = saturate(0.5 - best), oc = saturate(0.5 + ow - best) * 0.85;
    if (oc <= 0) return 0;
    float3 c = CORD * (0.75 + 0.35 * sin(along * 2.1 + px.x * 0.3)) * (tuft > 0 ? 0.9 + 0.3 * frac(dot(px, float2(0.7, 0.4))) : 1);
    return put(float4(c * cov, cov), float4(RIM * oc, oc));
}

float4 trail(float2 px, float k) {
    if (State[S_DRAW2].w == 0) return 0;
    float4 tt0 = State[S_TRT], tt1 = State[S_TRT + 1];
    uint head = uint(State[S_MISC].y);
    float4 acc = 0;
    [loop] for (uint j = 0; j < N_TR - 1; j++) {
        uint i0 = (head + N_TR - j) % N_TR, i1 = (head + N_TR - j - 1) % N_TR;
        float t0 = ttime(tt0, tt1, i0), t1 = ttime(tt0, tt1, i1);
        float age0 = Time - t0, age1 = Time - t1;
        if (age1 > 0.10) break;
        float4 A = State[S_TR + i0], B = State[S_TR + i1];
        float moved = length(A.zw - B.zw), gmove = length(A.xy - B.xy);
        float spd = gmove / max(t0 - t1, 1e-3);
        if (moved < 5 * k || spd < 500 * k) continue;
        float strength = smoothstep(500 * k, 1600 * k, spd) / (1 + moved / (90 * k));
        // dos triangulos: (guarda0, punta0, punta1) y (guarda0, punta1, guarda1)
        float2 g0 = A.xy, p0 = A.zw, p1 = B.zw, g1 = B.xy;
        [unroll] for (int tri = 0; tri < 2; tri++) {
            float2 a_ = g0, b_ = tri == 0 ? p0 : p1, c_ = tri == 0 ? p1 : g1;
            float2 v0 = b_ - a_, v1 = c_ - a_, v2 = px - a_;
            float den = v0.x * v1.y - v1.x * v0.y;
            if (abs(den) < 1e-3) continue;
            float wb = (v2.x * v1.y - v1.x * v2.y) / den, wc = (v0.x * v2.y - v2.x * v0.y) / den, wa = 1 - wb - wc;
            if (wa < 0 || wb < 0 || wc < 0) continue;
            float across = tri == 0 ? wb + wc : wb;           // 0 la guarda, 1 la punta
            float ageT = tri == 0 ? wa * age0 + wb * age0 + wc * age1 : wa * age0 + wb * age1 + wc * age1;
            float al = smoothstep(0.35, 1.0, across) * pow(across, 2) * sq(saturate(1 - ageT / 0.10)) * strength * 0.6;
            acc = put(float4(lerp(STEEL, GLOW, 0.55) * al, al), acc);
        }
    }
    return acc;
}

float4 droplets(float2 px, float k) {
    float4 FL = State[S_FLICK], C = State[S_CUT];
    float tau = Time - FL.x;
    if (tau < 0 || tau > 0.9) return 0;
    float2 A = dirA(FL.w), N = float2(-A.y, A.x);
    float3 rgb = 0; float a = 0;
    [loop] for (int i = 0; i < 10; i++) {
        float h1 = hash1(i * 3 + 101), h2 = hash1(i * 7 + 103), h3 = hash1(i * 11 + 107);
        float u = (0.35 + 0.6 * h1) * LB * k;
        float2 o = FL.yz + A * u;
        float2 v = N * C.w * (180 + 520 * h2) * (u / (LB * k)) + A * (h3 - 0.3) * 140 * k + float2(0, -90 * k);
        float sp = spark(px, o, v, 1100 * k, tau - 0.015 * h3, 0.3 + 0.35 * h3, (0.8 + 0.5 * h2) * Scale);
        rgb += lerp(float3(1, 1, 1), GLOW, saturate(tau * 5)) * sp * 1.3;
        a = max(a, saturate(sp));
    }
    return float4(rgb, a);
}

float4 sword_layer(float2 px) {
    float4 D0 = State[S_DRAW0], D1 = State[S_DRAW1], D2 = State[S_DRAW2];
    float k = k_unit();
    float4 acc = 0;
    acc = put(trail(px, k), acc);
    acc = put(tassel(px, k), acc);

    float2 P = D0.xy;
    float th = D0.z, roll = D0.w;
    float2 A = dirA(th), N = float2(-A.y, A.x);
    float2 d = px - P;
    float u = dot(d, A) / k, v = dot(d, N) / k;
    float cr = cos(roll), sr = sin(roll);
    float sq_ = (cr < 0 ? -1 : 1) * max(abs(cr), 0.2);
    float sheath = D1.x, dim = D1.y, charge = D1.z, shine = D1.w;
    float pxu = 1 / k;   // un pixel, en unidades
    float glowAmt = (1 - dim * 0.85) * (0.75 + 0.25 * sin(Time * 1.3)) + charge * 0.8;
    float4 sw = 0;       // la espada, premultiplicada
    float inside = -1e9; // cuanto adentro de la silueta (px): para el borde oscuro

    if (abs(v) < 15 && u > -22 && u < LB + 3) {
        // --- empuñadura
        {
            float hw = u > -2.8 ? 2.3 : u < -12.2 ? 2.2 : 1.85;
            float din = min((hw - abs(v)) * k, min((u + 13.4) * k, (-1.2 - u) * k));
            inside = max(inside, din);
            float cov = saturate(din + 0.5);
            if (cov > 0) {
                float x = v / hw;
                float3 n = normalize(float3(N * x, sqrt(saturate(1 - x * x)) + 0.05));
                float3 c;
                if (u > -2.8 || u < -12.2) c = env_light(n, BRASS, 30, 0.9);
                else {
                    float w1 = abs(frac(u * 0.42 + v * 0.55) - 0.5), w2 = abs(frac(u * 0.42 - v * 0.55) - 0.5);
                    float wrap = smoothstep(0.08, 0.22, min(w1, w2));
                    c = env_light(n, float3(0.42, 0.30, 0.24), 20, 0.5) * lerp(0.5, 1.2, wrap);
                }
                sw = put(float4(c * cov, cov), sw);
            }
        }
        // --- pomo: un aro
        {
            float vr = v / max(abs(cr), 0.55);
            float2 q = float2(u + POMMEL, vr);
            float r = length(q);
            float dd = max(r - 3.5, 1.35 - r);
            inside = max(inside, -dd * k * max(abs(cr), 0.55));
            float cov = saturate(-dd * k + 0.5);
            if (cov > 0) {
                float x = clamp((r - 2.42) / 1.08, -1, 1);
                float2 rd = q / max(r, 1e-3);
                float3 n = normalize(float3((A * rd.x + N * rd.y) * x, sqrt(saturate(1 - x * x)) + 0.05));
                float3 c = env_light(n, BRASS, 30, 1.0);
                sw = put(float4(c * cov, cov), sw);
            }
        }
        // --- la hoja
        float vb = v / sq_;
        float so = soriB(u);
        float bS = spineB(u) + so, bE = edgeB(u) + so;
        float slS = (spineB(u + 0.5) - spineB(u - 0.5)) * abs(sq_), slE = (edgeB(u + 0.5) - edgeB(u - 0.5)) * abs(sq_);
        float dS = (vb - bS) * abs(sq_) * k / sqrt(1 + slS * slS);
        float dE = (bE - vb) * abs(sq_) * k / sqrt(1 + slE * slE);
        float dB = min(min(dS, dE), (u - 0.5) * k);
        float bladeD = dB;
        inside = max(inside, dB);
        float covB = saturate(dB + 0.5) * step(u, LB + 0.5);
        if (covB > 0) {
            float ts = saturate((vb - bS) / max(bE - bS, 1e-3));    // 0 el lomo, 1 el filo
            float na = lerp(-0.10, 0.38, smoothstep(0.36, 0.46, ts));
            na = ts < 0.08 ? lerp(-0.7, -0.12, ts / 0.08) : na;
            // la hoja no es plana: el reflejo cambia a lo largo y se corre cuando se mueve
            float along = 0.22 * sin(u * 0.085 + th * 1.7 + roll * 0.8) + 0.10 * sin(u * 0.21 - th * 2.3);
            float3 n = normalize(float3(N * (na * sign(sq_) - 0.95 * sr) + A * along, abs(cr) * 0.9 + 0.22));
            float3 c = env_light(n, STEEL, 46, 1.5);
            c *= lerp(0.55, 1, smoothstep(0.0, 0.12, ts));                                   // el lomo, oscuro
            float edgeL = smoothstep(0.80, 0.97, ts);
            c = lerp(c, max(c, float3(0.86, 0.92, 1.0) * (0.75 + 0.25 * abs(cr))), edgeL * 0.75);   // el filo
            c += 0.12 * exp(-sq((ts - 0.41) / 0.04));                                       // la arista
            // el canal con runas
            float gm = exp(-sq((ts - 0.21) / 0.075)) * smoothstep(3, 5, u) * (1 - smoothstep(LB - CLIP - 4, LB - CLIP - 1, u));
            float uc = u / 4.3, ci = floor(uc), fr = frac(uc);
            float rune = 0.8 + 0.2 * step(0.15, fr) * step(fr, 0.15 + 0.3 + 0.45 * hash1(uint(ci) * 17 + 3));
            float wave = 0.6 + 0.4 * sin(u * 0.28 - Time * 1.9);
            c = lerp(c, c * 0.6 + GLOW * (0.55 + 0.75 * wave) * rune * glowAmt, gm * abs(cr));
            // brillo que corre por el filo (exito)
            if (shine > 0 && shine < 1) {
                float us = shine * (LB + 14) - 7;
                float s = exp(-sq((u - us) / 3.2)) * smoothstep(0.35, 0.95, ts);
                c += float3(1, 0.96, 0.85) * s * 1.8;
            }
            // carga del amague: el filo se enciende
            c += GLOW * charge * edgeL * 0.9;
            sw = put(float4(c * covB, covB), sw);
        }
        // --- guarda: dos alas
        {
            float sqg = (cr < 0 ? -1 : 1) * max(abs(cr), 0.32);
            float2 p = float2(u, v / sqg);
            float2 n1, n2, n3, n4, nb;
            float d1 = capsule(p, float2(0.6, 2.4), float2(-5.4, 10.2), 2.2, 1.0, n1);
            float d2 = capsule(p, float2(-1.0, 4.0), float2(-8.0, 7.6), 1.45, 0.7, n2);
            float d3 = capsule(p, float2(0.6, -2.3), float2(-4.4, -8.4), 2.0, 0.9, n3);
            float d4 = capsule(p, float2(-0.8, -3.5), float2(-6.8, -6.0), 1.3, 0.62, n4);
            float db = (length((p - float2(-0.5, 0)) / float2(2.2, 3.1)) - 1) * 2.2;
            float2 qb = (p - float2(-0.5, 0)) / float2(2.2, 3.1);
            nb = qb * saturate(length(qb));
            float dm = d1; float2 nn = n1;
            if (d2 < dm) { dm = d2; nn = n2; }
            if (d3 < dm) { dm = d3; nn = n3; }
            if (d4 < dm) { dm = d4; nn = n4; }
            if (db < dm) { dm = db; nn = nb; }
            float gin = -dm * k * min(1, abs(sqg) * 1.6);
            inside = max(inside, gin);
            float cov = saturate(gin + 0.5);
            if (cov > 0) {
                float x2 = saturate(dot(nn, nn));
                float2 ns = A * nn.x + N * nn.y * sign(sqg);
                float3 n = normalize(float3(ns, sqrt(1 - x2) + 0.08));
                float3 c = env_light(n, BRASS, 34, 1.1);
                // la gema
                float gd = length(p - float2(-0.45, 0)) - 1.35;
                float gcov = saturate(-gd * k + 0.5);
                float3 gem = GLOW * (0.7 + 0.5 * glowAmt) + 0.6 * exp(-sq(length(p - float2(-0.1, -0.45)) / 0.45));
                gem *= 0.75 + 0.25 * smoothstep(-1.35, -0.5, gd);
                c = lerp(c, gem, gcov);
                sw = put(float4(c * cov, cov), sw);
            }
        }
        // --- la vaina (se desliza desde la punta)
        if (sheath > 0.001) {
            float off = 1.4 + (1 - sheath) * (LB + 10);
            float len = LB + 3;
            float uu = u - off;
            float sqv = (cr < 0 ? -1 : 1) * max(abs(cr), 0.5);
            float vv = v / sqv - soriB(clamp(u, 0, LB)) * 0.6;
            float hw = lerp(4.0, 3.2, saturate(uu / len));
            float tip = uu > len - 2.5 ? sqrt(saturate(1 - sq((uu - (len - 2.5)) / 2.5))) : 1;
            float dd = max(abs(vv) - hw * tip, max(-uu, uu - len));
            float cov = saturate(-dd * k * abs(sqv) + 0.5) * smoothstep(0, 0.3, sheath);
            if (sheath > 0.3) inside = max(inside, -dd * k * abs(sqv));
            if (cov > 0) {
                float x = clamp(vv / hw, -1, 1);
                float3 n = normalize(float3(N * x * sign(sqv), sqrt(saturate(1 - x * x)) + 0.05));
                bool metal = uu < 1.6 || uu > len - 5.5;
                bool band = abs(uu - len * 0.42) < 0.9;
                metal = metal || band;
                float3 c = metal ? env_light(n, BRASS, 30, 0.9) : env_light(n, float3(0.20, 0.08, 0.09) + CORD * 0.35, 60, 1.4);
                if (!metal) c += GLOW * 0.25 * exp(-sq(vv / 0.3)) * step(6, uu) * step(uu, len - 10) * (0.5 + 0.5 * sin(Time * 0.8));
                sw = put(float4(c * cov, cov), sw);
            }
        }
        // el borde oscuro, abajo de todo
        float ow = max(1, round(Scale));
        float oc = saturate(inside + ow + 0.5) * 0.88;
        sw = put(sw, float4(RIM * oc, oc));
        // apagada cuando duerme
        float gray = dot(sw.rgb, float3(0.3, 0.5, 0.2));
        sw.rgb = lerp(sw.rgb, gray.xxx * 0.8, dim * 0.55) * (1 - dim * 0.45);
        sw *= 1 - dim * 0.25;
        // halo
        float halo = D2.y * (1 - dim) * exp(min(bladeD, 0) / (3.0 * Scale)) * step(bladeD, 0) * step(-1, u) * step(u, LB);
        acc = put(float4(GLOW * halo, halo * 0.6), acc);
    }
    acc = put(sw, acc);
    // chispa en la punta al escribir
    float ks = D2.x;
    if (ks < 0.22) {
        float2 tip = P + A * (LB + 0.5) * k;
        float2 q = px - tip;
        float r = length(q);
        float f = 1 - ks / 0.22;
        float star = exp(-sq(r / (1.4 * Scale))) + 0.5 * exp(-abs(q.x - q.y) * 1.2 / Scale - r / (3.5 * Scale)) + 0.5 * exp(-abs(q.x + q.y) * 1.2 / Scale - r / (3.5 * Scale));
        float l = star * f * f;
        acc = put(float4(lerp(GLOW, float3(1, 1, 1), 0.6) * l, saturate(l)), acc);
    }
    acc = put(droplets(px, k), acc);
    return acc;
}

// ------------------------------------------------------------------ overlay
float4 overlay(float2 px) {
    float4 BS = State[S_BOXS], BC = State[S_BOXC];
    bool inS = all(px >= BS.xy) && all(px <= BS.zw);
    bool inC = all(px >= BC.xy) && all(px <= BC.zw);
    [branch] if (!inS && !inC && FAKE_MOUSE == 0) return src(px);
    float4 C = State[S_CUT], C2 = State[S_CUT2], SL = State[S_SLASH], PV = State[S_PIV];
    float4 base = inC ? cut_text(px, C, SL) : src(px);
    [branch] if (inC) base = put(slash_fx(px, C, C2, SL, PV), base);
    [branch] if (inS) {
        float4 sw = sword_layer(px);
        [branch] if (sw.a > 0.002) {
            sw *= 1 - 0.92 * (1 - 0.75 * State[S_DRAW2].z) * near_ink(px);
            base = put(sw, base);
        }
    }
    if (FAKE_MOUSE > 0 && Time >= FAKE_MOUSE) {
        float2 q = (px - State[S_DBG].xy) / Scale;
        bool inArrow = q.x >= 0 && q.y >= 0 && q.y < 13 && q.x <= q.y * 0.62 && !(q.y > 9 && q.x < 2);
        bool edge = inArrow && (q.x < 1 || q.x > q.y * 0.62 - 1.2 || q.y > 12);
        if (inArrow) base = edge ? float4(0, 0, 0, 1) : float4(1, 1, 1, 1);
    }
    return base;
}
