// Wick: un cabo de vela que vive sobre el texto de la terminal. Camina por arriba de las lineas,
// se sienta en la linea del prompt adelante del cursor mientras escribis, juega con el mouse, se
// duerme si no hay nadie (la llama queda en una brasa) y reacciona a los comandos: festeja con
// chispas el que salio bien, se asusta y echa humo con el que fallo. Siempre detras del texto.
//
// Todo el dibujo sale de aca (sin imagenes): pixel art de DOT pixeles por punto. Unidades del
// dibujo: puntos, x hacia donde mira, y para arriba desde los pies.
//
// Festeja solo los comandos que tardaron mas de 1.5 s (un Enter vacio no). Para probarlo con
// --check-design hay params que fingen lo de afuera: FAKE_KEY, FAKE_SHELL, FAKE_MOUSE, FAKE_AWAY
// (ver cada funcion) y FIXED_SEED (siempre las mismas decisiones).

#ifndef DOT
#define DOT 2            // pixeles de pantalla por punto del dibujo, a 96 dpi
#endif
#ifndef SPEED
#define SPEED 22         // puntos por segundo caminando; corriendo, 2.3 veces
#endif
#ifndef SLEEP_AFTER
#define SLEEP_AFTER 75   // segundos sin nadie hasta que se duerme
#endif
#ifndef GLOW
#define GLOW 1.0         // cuanto alumbra la llama alrededor (0: nada)
#endif
#ifndef WAX
#define WAX float3(0.93, 0.87, 0.76)
#endif
#ifndef SHADE
#define SHADE float3(0.74, 0.64, 0.52)
#endif
#ifndef LIGHT
#define LIGHT float3(1.0, 0.95, 0.84)
#endif
#ifndef FLAME
#define FLAME float3(0.98, 0.72, 0.16)
#endif
#ifndef CORE
#define CORE float3(1.0, 0.96, 0.78)
#endif
#ifndef EMBER
#define EMBER float3(0.88, 0.36, 0.17)
#endif
#ifndef LINE
#define LINE float3(0.17, 0.12, 0.10)
#endif

#define STAND 0
#define WALK 1
#define JUMP 2
#define FALL 3
#define SIT 4
#define SLEEP 5

#define CHEER 1
#define FLINCH 2
#define PLAY 3
#define WAKE 4
#define YAWN 5
#define FLARE 6

#define ROW0 16          // State[ROW0 + fila]: donde hay texto en esa fila (primera columna + 1, ultima + 1)
#define MAXROWS 112
#define SCAN 12          // filas que se miran por cuadro, por turno (mas la del gato y la del cursor)

float zoom() { return max(1, round(DOT * Scale)); }

// --- Lo que pasa afuera (o lo que se finge en --check-design con los FAKE_*) ---

float rnd(uint k) {
#ifdef FIXED_SEED
    uint s = uint(FIXED_SEED);
#else
    uint s = uint(Seed * 65536);
#endif
    return hash1(Frame * 7919u + k * 104729u + s * 31u);
}

// FAKE_KEY: [desde, hasta] segundos escribiendo, una tecla cada 0.16 s (el cursor avanza).
float typed() {
#ifdef FAKE_KEY
    if (Time >= FAKE_KEY.x) return floor((min(Time, FAKE_KEY.y) - FAKE_KEY.x) / 0.16) + 1;
#endif
    return 0;
}
float key_time() {
#ifdef FAKE_KEY
    if (Time >= FAKE_KEY.x) return Time <= FAKE_KEY.y ? fmod(Time - FAKE_KEY.x, 0.16) : Time - FAKE_KEY.y;
#endif
    return KeyTime;
}
float cursor_time() {
#ifdef FAKE_KEY
    return key_time();   // en --check-design el cursor de verdad no cuenta
#endif
    return min(CursorTime, key_time());
}
float4 cursor() { float4 c = Cursor; c.x += typed() * Cell.x; return c; }
// FAKE_MOUSE: [desde, hasta, x, y]: el mouse da vueltas alrededor de (x, y) (0..1 de la grilla).
float4 mouse() {
#ifdef FAKE_MOUSE
    if (Time >= FAKE_MOUSE.x) {
        float t = min(Time, FAKE_MOUSE.y) - FAKE_MOUSE.x;
        float2 c = lerp(Grid.xy, Grid.zw, FAKE_MOUSE.zw);
        return float4(c + float2(sin(t * 0.9) * 16, sin(t * 2.3) * 2.5) * Cell, Time <= FAKE_MOUSE.y ? 0 : Time - FAKE_MOUSE.y, 0);
    }
    return float4(-1, -1, Time + 100, 0);
#endif
    return Mouse;
}
// FAKE_SHELL: [x, y] un comando que sale bien; [z, w] uno que falla (empieza, termina).
float4 shell() {
#ifdef FAKE_SHELL
    float4 s = float4(0, Time, 0, 0);
    if (Time >= FAKE_SHELL.x) s = float4(1, Time - FAKE_SHELL.x, 0, 0);
    if (Time >= FAKE_SHELL.y) s = float4(0, Time - FAKE_SHELL.y, 0, 1);
    if (Time >= FAKE_SHELL.z) s = float4(1, Time - FAKE_SHELL.z, 0, 1);
    if (Time >= FAKE_SHELL.w) s = float4(0, Time - FAKE_SHELL.w, 1, 2);
    return s;
#else
    return Shell;
#endif
}
// FAKE_AWAY: [desde, hasta] la ventana sin el foco.
float focus() {
#ifdef FAKE_AWAY
    if (Time >= FAKE_AWAY.x && Time < FAKE_AWAY.y) return 0;
#endif
    return Focus;
}

// --- El mundo: el texto como plataformas ---

float rows_() { return clamp(round((Grid.w - Grid.y) / Cell.y), 1, MAXROWS); }
float top(float r) { return Grid.y + r * Cell.y; }
float col(float x) { return (x - Grid.x) / Cell.x - 0.5; }
// Hay texto en la fila r a la altura de la columna c (los espacios entre palabras cuentan).
bool solid(float r, float c) {
    if (r < 0 || r >= rows_()) return false;
    float4 e = Next[ROW0 + uint(r)];
    return e.y > 0 && c >= e.x - 1.6 && c <= e.y - 0.4;
}
float caret_row(float4 cu) { return floor((cu.y + cu.w * 0.5 - Grid.y) / Cell.y); }
// La linea del prompt como piso, si Wick entra entero arriba (con el prompt en la primera fila, no).
float shelf(float4 cu) {
    float y = min(Grid.w, top(caret_row(cu) + 1));
    return cu.w > 0 && y - 24 * zoom() >= 0 ? y : -1e5;
}

// Se puede parar ahi: el piso, la linea del prompt (de lado a lado) o arriba de una linea con texto.
bool supported(float x, float y, float4 cu) {
    if (abs(y - Grid.w) < 0.5 || abs(y - shelf(cu)) < 0.5) return true;
    float rf = (y - Grid.y) / Cell.y, r = round(rf);
    if (abs(rf - r) * Cell.y > 0.5 || r < 3) return false;
    return solid(r, col(x));
}
// Cayendo de y0 a y1: donde apoya (o -1e5).
float landing(float x, float y0, float y1, float4 cu) {
    float best = 1e5, s = shelf(cu);
    if (Grid.w > y0 && Grid.w <= y1) best = Grid.w;
    if (s > y0 && s <= y1) best = min(best, s);
    float r = floor((y0 - Grid.y) / Cell.y) + 1, last = floor((y1 - Grid.y) / Cell.y);
    [loop] for (int i = 0; i < 8 && r <= last; i++, r++) {
        if (r >= 3 && solid(r, col(x))) { best = min(best, top(r)); break; }
    }
    return best < 1e4 ? best : -1e5;
}
// La primera superficie debajo de (x, y).
float below(float x, float y, float4 cu) {
    float s = shelf(cu), best = Grid.w;
    if (s > y) best = min(best, s);
    float r = max(3, floor((y - Grid.y) / Cell.y) + 1);
    [loop] for (int i = 0; i < MAXROWS && r < rows_(); i++, r++) {
        if (top(r) >= best) break;
        if (solid(r, col(x))) return top(r);
    }
    return best;
}
// Donde se puede caminar sin caerse, sobre la superficie de altura y.
float2 extent(float y, float4 cu) {
    if (abs(y - Grid.w) < 0.5 || abs(y - shelf(cu)) < 0.5) return Grid.xz;
    float4 e = Next[ROW0 + uint(clamp(round((y - Grid.y) / Cell.y), 0, MAXROWS - 1))];
    return e.y > 0 ? Grid.x + float2(e.x - 1, e.y) * Cell.x : float2(0, 0);
}

// Cuanto lugar libre hay arriba de Wick parado en (x, y), en px (hasta la primera linea con texto).
float headroom(float x, float y) {
    float r = round((y - Grid.y) / Cell.y) - 1, c = col(x);
    [loop] for (int i = 0; i < 12 && r >= 0; i++, r--) {
        if (solid(r, c) || solid(r, c - 1.5) || solid(r, c + 1.5)) break;
    }
    return y - top(r + 1);
}

// Que celda tiene algo escrito (tres muestras, para agarrar casi cualquier letra).
bool cell_ink(float2 tl) {
    return ink(tl + Cell * float2(0.5, 0.55)) > 0.3 || ink(tl + Cell * float2(0.3, 0.74)) > 0.3 || ink(tl + Cell * float2(0.64, 0.34)) > 0.3;
}

groupshared uint RowL[24], RowR[24], RowIx[24], RowN;

// --- Lo que recuerda ---
// [0] pies x, y (px), para donde mira (-1, 1), modo
// [1] segundos en el modo, cuando decide de nuevo, a donde va (x, y)
// [2] salto: desde x, y, duracion, altura (cayendo: x = velocidad x, z = velocidad y)
// [3] aplastado y su velocidad; la llama inclinada y su velocidad
// [4] hacia donde mira (-1..1), ultimo parpadeo, fase de los pasos, corre
// [5] comandos vistos, reaccion, cuando empezo, cuando empezo el comando que corre (-1)
// [6] la caja de lo que dibuja (px)
// [7] listo, cuanto se queda sentado, opacidad, -
// [8] de donde salen chispas o humo (x, y), proximo manotazo, proximo toque
// [9] a donde mira cuando no hay nada (-1..1), -, hasta donde camina, cuanto se agacha antes de saltar
// [13] el ultimo cursor visible, [14] cuando se vio
static float4 A, B, J, Q, E, R5, S7, S8, S9;

void set_mode(float m) { A.w = m; B.x = 0; B.y = 1.0 + 2.5 * rnd(3); }
void react(float kind, float2 from) { R5.y = kind; R5.z = Time; S8.xy = from; }
void jump(float2 to, float h, float t, float antic) {
    if (abs(to.x - A.x) > 1) A.z = to.x < A.x ? -1 : 1;
    J = float4(A.xy, t, h);
    B.zw = to;
    S9.w = antic;
    set_mode(JUMP);
}
void leap(float2 to) {
    float z = zoom(), up = A.y - to.y, d = length(to - A.xy);
    jump(to, max(7 * z, up > 0 ? up * 0.6 + 9 * z : 6 * z), clamp(0.3 + d / (1100 * Scale), 0.3, 0.95), 0.12);
}
// Ir hasta `to`: caminando si es la misma superficie, si no caminando lo que se pueda y saltando.
void go(float2 to, bool run, float4 cu) {
    float halfw = 6 * zoom();
    E.w = run;
    if (abs(to.y - A.y) < 0.5) {
        if (abs(to.x - A.x) < 2) return;
        B.zw = to; S9.z = to.x;
        set_mode(WALK);
        return;
    }
    float2 ex = extent(A.y, cu);
    float wx = clamp(to.x, ex.x + halfw, ex.y - halfw);
    if (abs(to.x - A.x) > 8 * Cell.x && abs(wx - A.x) > 2 * Cell.x && ex.y > ex.x) {
        B.zw = to; S9.z = wx;
        set_mode(WALK);
    } else {
        leap(to);
    }
}

// Un lugar lindo para ir: arriba de una linea con texto, sin texto encima, o el piso.
float2 somewhere(float4 cu, float lo, float hi) {
    float rows = rows_(), crow = caret_row(cu);
    [loop] for (uint i = 0; i < 10; i++) {
        float2 to;
        if (rnd(40 + i) < 0.3) {
            // La linea del prompt (o el piso), cerca.
            float sy = shelf(cu);
            to = float2(A.x + (rnd(10 + i) * 2 - 1) * 30 * Cell.x, sy > 0 ? sy : Grid.w);
        } else {
            float r = floor(3 + rnd(10 + i) * (rows - 3));
            float4 e = Next[ROW0 + uint(r)];
            if (e.y == 0 || (cu.w > 0 && abs(r - crow) < 1.5)) continue;
            to = float2(Grid.x + (floor(lerp(e.x - 1, e.y - 1, rnd(20 + i))) + 0.5) * Cell.x, top(r));
        }
        if (to.x < lo || to.x > hi || abs(to.y - A.y) > 14 * Cell.y || abs(to.x - A.x) > 34 * Cell.x || abs(to.x - A.x) < 3 * Cell.x) continue;
        // Que no quede debajo de una linea: tiene que entrar entero.
        if (headroom(to.x, to.y) < 2 * Cell.y) continue;
        return to;
    }
    return A.xy;
}

[numthreads(256, 1, 1)] void update(uint id : SV_GroupIndex) {
    float rows = rows_(), cols = max(1, round((Grid.z - Grid.x) / Cell.x));
    // El cursor se esconde un momento mientras la consola pinta: el ultimo que se vio vale 2 s.
    float4 cu = cursor();
    bool seen = cu.w > 0;
    if (!seen && Time - Next[14].x < 2) cu = Next[13];
    // Las filas que se miran en este cuadro: unas por turno, las de alrededor de Wick y la del cursor.
    if (id == 0) {
        uint n = 0, start = (Frame * SCAN) % uint(rows);
        for (uint k = 0; k < SCAN; k++) RowIx[n++] = (start + k) % uint(rows);
        float fr = round((Next[0].y - Grid.y) / Cell.y);
        for (int d = -3; d <= 1; d++) RowIx[n++] = uint(clamp(fr + d, 0, rows - 1));
        float cr = caret_row(cu);
        RowIx[n++] = uint(clamp(cr, 0, rows - 1));
        RowIx[n++] = uint(clamp(cr - 1, 0, rows - 1));
        RowN = n;
        for (uint k2 = 0; k2 < n; k2++) { RowL[k2] = 0xFFFF; RowR[k2] = 0; }
    }
    GroupMemoryBarrierWithGroupSync();
    uint total = RowN * uint(cols);
    for (uint i = id; i < total; i += 256) {
        uint k = i / uint(cols), c = i % uint(cols);
        if (cell_ink(Grid.xy + float2(c, RowIx[k]) * Cell)) {
            InterlockedMin(RowL[k], c);
            InterlockedMax(RowR[k], c + 1);
        }
    }
    GroupMemoryBarrierWithGroupSync();
    if (id != 0) return;
    for (uint k = 0; k < RowN; k++) Next[ROW0 + RowIx[k]] = RowR[k] > 0 ? float4(RowL[k] + 1, RowR[k], 0, 0) : 0;

    A = Next[0]; B = Next[1]; J = Next[2]; Q = Next[3]; E = Next[4]; R5 = Next[5]; S7 = Next[7]; S8 = Next[8]; S9 = Next[9];
    float z = zoom(), dt = Delta, halfw = 6 * z;
    float lo = Grid.x + halfw, hi = max(lo, Grid.z - halfw);
    float4 sh = shell(), m = mouse();
    if (S7.x == 0) {
        // Llega cayendo desde arriba.
        A = float4(lerp(lo, hi, 0.7 + 0.15 * rnd(1)), Grid.y + Cell.y, -1, FALL);
        B = 0; J = float4(0, 0, 40 * Scale, 0); Q = 0; E = float4(0, Time, 0, 0);
        R5 = float4(sh.w, 0, -99, -1); S7 = float4(1, 0, 1, 0); S8 = float4(0, 0, 0, 0); S9 = 0;
    }
    A.x = clamp(A.x, lo, hi);
    A.y = min(A.y, Grid.w);
    B.x += dt;

    bool focused = focus() > 0.5;
    bool vis = cu.w > 0;
    bool typing = focused && vis && key_time() < 1.5;
    bool inside = all(m.xy >= Grid.xy) && all(m.xy < Grid.zw);
    bool chase = focused && !typing && inside && m.z < 1.2;
    bool busy = sh.x > 0 && sh.y > 0.5;
    // Sin un prompt que avise de los comandos, Shell es todo 0: entonces no cuenta.
    float idle = min(min(key_time(), cursor_time()), min(m.z, sh.w > 0 || sh.x > 0 ? sh.y : 1e9));
    float2 flame = A.xy - float2(0, 20 * z);

    // Los comandos. Sin el foco espera: lo ve cuando volves.
    if (sh.x > 0 && R5.w < 0) R5.w = Time - sh.y;
    if (focused && sh.w != R5.x) {
        float took = R5.w >= 0 ? (Time - sh.y) - R5.w : 0;
        R5.x = sh.w; R5.w = -1;
        bool standing = A.w != JUMP && A.w != FALL;
        if (sh.z != 0) {
            react(FLINCH, flame);
            if (standing) {
                // Da un paso atras, siempre lejos del cursor (no se mete en lo que se escribe).
                float away = cu.w > 0 && abs(A.y - shelf(cu)) < 0.5 ? (A.x < cu.x ? -1 : 1) : -A.z;
                float2 to = float2(clamp(A.x + away * 2.5 * Cell.x, lo, hi), A.y);
                if (!supported(to.x, to.y, cu)) to.x = A.x;
                float face = A.z;
                jump(to, 5 * z, 0.26, 0);
                A.z = face;
                B.y = 99;
            }
        } else if (took > 1.5) {
            react(CHEER, flame);
            // Salta lo que deje el texto de arriba: detras de las letras no se veria.
            if (standing) jump(A.xy, clamp(headroom(A.x, A.y) - 24 * z, 4 * z, 17 * z), 0.5, 0.16);
        }
    }

    // Sin el foco se sienta a dormitar; con el foco de vuelta, se levanta.
    if (!focused && (A.w == STAND || A.w == WALK)) { set_mode(SIT); S7.y = 1e6; }
    if (focused && A.w == SIT && S7.y > 1e5) { set_mode(STAND); B.y = 0.5; }

    float2 caret = float2(cu.x, cu.y + cu.w * 0.5);
    float crow = caret_row(cu);
    bool free_mode = focused && (A.w == STAND || (A.w == SIT && S7.y < 1e5) || A.w == WALK);

    // Escribiendo: se sienta en la linea del prompt, unas celdas adelante del cursor, mirandolo.
    if (typing && free_mode) {
        float2 spot = float2(caret.x + 7.5 * Cell.x, shelf(cu));
        float4 e = Next[ROW0 + uint(clamp(crow, 0, rows - 1))];
        bool ahead = spot.y > 0 && spot.x < hi && (e.y == 0 || e.y <= col(caret.x) + 2.5);
        if (!ahead) {
            spot = float2(caret.x - 4 * Cell.x, top(crow));
            if (crow < 3 || !solid(crow, col(spot.x))) spot = float2(clamp(caret.x, lo, hi), Grid.w);
        }
        spot.x = clamp(spot.x, lo, hi);
        // Se queda donde esta mientras el cursor no se le acerque mucho ni se le aleje.
        float gap = A.x - caret.x;
        bool there = abs(A.y - spot.y) < 0.5 && (ahead ? gap > 3.5 * Cell.x && gap < 11 * Cell.x : abs(A.x - spot.x) < 3 * Cell.x);
        if (A.w == WALK && abs(B.w - spot.y) < 0.5 && abs(B.z - spot.x) < 2 * Cell.x) there = true;
        if (!there) go(spot, abs(spot.x - A.x) > 10 * Cell.x || abs(spot.y - A.y) > 0.5, cu);
        else if (A.w != WALK) { set_mode(STAND); B.y = 2; }
    } else if (chase && free_mode) {
        // El mouse: va abajo de el, y si esta cerca arriba le tira un manotazo.
        float2 spot = float2(clamp(m.x, lo, hi), below(m.x, m.y, cu));
        if (abs(spot.y - A.y) < 0.5) {
            if (A.w == WALK) { S9.z = spot.x; B.z = spot.x; }
            else if (abs(spot.x - A.x) > 2.5 * Cell.x) go(spot, true, cu);
            else if (m.y < A.y - 26 * z && m.y > A.y - 10 * Cell.y && Time > S8.z) {
                react(PLAY, flame);
                jump(A.xy, clamp(min(A.y - m.y - 22 * z, headroom(A.x, A.y) - 20 * z), 5 * z, 46 * z), 0.42, 0.1);
                S8.z = Time + 1.1 + rnd(5);
            }
        } else if (A.w != WALK || abs(B.w - spot.y) > 0.5) {
            go(spot, true, cu);
        }
    }

    // Un toque con el mouse.
    if (focused && m.w > 0 && m.z < 0.3 && abs(m.x - A.x) < 7 * z && m.y < A.y + z && m.y > A.y - 24 * z && Time > S8.w && A.w != JUMP && A.w != FALL) {
        react(PLAY, flame);
        jump(A.xy, 11 * z, 0.38, 0.08);
        S8.w = Time + 0.8;
    }

    float vx = 0;
    if (A.w == STAND || A.w == SIT) {
        if (!supported(A.x, A.y, cu)) { J = float4(0, 0, 0, 0); set_mode(FALL); }
        else if (focused && S7.y < 1e5 && idle > SLEEP_AFTER && !typing && !chase) {
            // Nadie: bosteza y se duerme.
            float yawned = R5.y == YAWN ? Time - R5.z : 99;
            if (yawned > 1.5 && yawned < 8) set_mode(SLEEP);
            else if (yawned >= 8) { react(YAWN, flame); set_mode(SIT); S7.y = 9; }
        }
        else if (A.w == SIT && B.x > S7.y) set_mode(STAND);
        else if (A.w == STAND && focused && B.x > B.y && !typing && !chase) {
            float r = rnd(4);
            B.x = 0; B.y = 1.4 + 3.6 * rnd(5);
            if (busy) {
                // Mira lo que hace el comando.
                S9.x = clamp((caret.x - A.x) / (6 * Cell.x), -1, 1);
                if (r < 0.5) { set_mode(SIT); S7.y = 2 + 3 * rnd(6); }
                else if (r < 0.65) A.z = caret.x < A.x ? -1 : 1;
            } else if (S7.z < 0.8 && r < 0.7) {
                // Tiene texto encima: se va a un lugar mas libre.
                go(somewhere(cu, lo, hi), false, cu);
            } else if (r < 0.26) {
                S9.x = rnd(6) * 2 - 1;
                if (rnd(7) < 0.4) A.z = -A.z;
            } else if (r < 0.38) {
                jump(A.xy, 6 * z, 0.3, 0.1);
            } else if (r < 0.56) {
                set_mode(SIT); S7.y = 2.5 + 4 * rnd(6);
            } else if (r < 0.64) {
                react(FLARE, flame);
            } else if (r < 0.70 && idle > 15) {
                react(YAWN, flame);
            } else {
                go(somewhere(cu, lo, hi), rnd(8) < 0.15, cu);
            }
        }
    } else if (A.w == WALK) {
        float speed = SPEED * z * (E.w > 0 ? 2.3 : 1);
        float left = S9.z - A.x, step = min(abs(left), speed * dt);
        if (abs(left) > 0.5) A.z = left < 0 ? -1 : 1;
        float nx = A.x + A.z * step;
        vx = A.z * step / max(dt, 1e-4);
        E.z = frac(E.z + step / (9 * z));
        if (!supported(nx, A.y, cu)) {
            // Se le acabo el piso.
            float2 ex = extent(A.y, cu);
            if (B.w < A.y - 0.5 && ex.y > ex.x) leap(B.zw);
            else { A.x = nx; J = float4(vx * 0.6, 0, 0, 0); set_mode(FALL); }
        } else {
            A.x = nx;
            // Cansado: se queda donde esta.
            if (idle > SLEEP_AFTER && !typing && !chase && rnd(13) < dt) S9.z = A.x;
            if (abs(S9.z - A.x) < 0.5) {
                if (abs(B.w - A.y) > 0.5) leap(B.zw);
                else { set_mode(STAND); B.y = 0.8 + 2.5 * rnd(9); }
            }
        }
    } else if (A.w == JUMP) {
        float t = B.x - S9.w, t0 = t - dt;
        if (t > 0 && t0 <= 0) Q.y += 7;
        if (t > 0) {
            float s = saturate(t / J.z);
            float2 p = float2(lerp(J.x, B.z, s), lerp(J.y, B.w, s) - 4 * J.w * s * (1 - s));
            vx = (p.x - A.x) / max(dt, 1e-4);
            A.xy = p;
            if (s >= 1) {
                Q.y -= 6 + J.w / (3 * z);
                if (supported(A.x, A.y, cu)) { set_mode(STAND); B.y = R5.z > Time - 1.2 ? 1.4 : 0.5 + 1.5 * rnd(9); }
                else { J = float4(0, 0, 0, 0); set_mode(FALL); }
            }
        }
    } else if (A.w == FALL) {
        float vy = min(J.z + 1500 * Scale * dt, 1100 * Scale);
        float nx = clamp(A.x + J.x * dt, lo, hi), ny = A.y + vy * dt;
        vx = J.x;
        float y = landing(nx, A.y, ny, cu);
        if (y > -1e4) {
            A.xy = float2(nx, y);
            Q.y -= min(vy / (50 * Scale), 10);
            set_mode(STAND); B.y = 0.4 + rnd(9);
        } else {
            A.xy = float2(nx, ny);
            J.z = vy;
        }
    } else if (A.w == SLEEP) {
        if (!supported(A.x, A.y, cu)) { J = 0; set_mode(FALL); }
        else if (focused && idle < 0.6) {
            react(WAKE, flame);
            jump(A.xy, 6 * z, 0.3, 0.05);
        }
    }

    // Lo que se aplasta y se estira (un resorte que rebota un poco), y la llama que se queda atras.
    float want = 0;
    if (A.w == SIT) want = -0.14;
    if (A.w == SLEEP) want = -0.2 + 0.035 * sin(Time * 1.7);
    if (A.w == FALL) want = 0.14;
    if (A.w == JUMP) {
        float t = B.x - S9.w, s = saturate(t / J.z);
        want = t < 0 ? -0.3 : 0.2 * (1 - 1.7 * s) + 0.12 * s * s;
    }
    if (R5.y == YAWN && Time - R5.z < 1.6) want += 0.12 * sin(saturate((Time - R5.z) / 1.6) * PI);
    [unroll] for (int it = 0; it < 2; it++) {
        float h = dt * 0.5;
        Q.y += (300 * (want - Q.x) - 13 * Q.y) * h;
        Q.x += Q.y * h;
        Q.w += (90 * (-vx / (SPEED * z) * 1.5 - Q.z) - 7 * Q.w) * h;
        Q.z += Q.w * h;
    }
    Q.x = clamp(Q.x, -0.45, 0.45);
    Q.z = clamp(Q.z, -3, 3);

    // A donde mira.
    float look = S9.x;
    if (typing) look = clamp((caret.x - A.x) / (5 * Cell.x), -1, 1);
    if (inside && m.z < 2 && focused) look = clamp((m.x - A.x) / (5 * Cell.x), -1, 1);
    E.x = lerp(E.x, look, 1 - exp(-dt * 9));
    if ((A.w == STAND || A.w == SIT) && abs(E.x) > 0.75 && sign(E.x) != A.z && (typing || chase || R5.y == PLAY)) A.z = sign(E.x);
    // Parpadea cada tanto, a veces dos veces.
    float since = Time - E.y;
    if ((since > 2.2 && rnd(11) < dt * 0.45) || (since > 0.24 && since < 0.3 && rnd(12) < 0.25)) E.y = Time;

    // Con texto encima, se vuelve medio transparente.
    float fr = round((A.y - Grid.y) / Cell.y), cc = col(A.x);
    bool covered = solid(fr - 1, cc) || solid(fr - 2, cc) || solid(fr - 1, cc - 1) || solid(fr - 1, cc + 1);
    S7.z = lerp(S7.z, covered ? 0.55 : 1, 1 - exp(-dt * 6));

    // La caja de todo lo que dibuja, para no gastar en el resto de la pantalla.
    float rg = (30 + 14) * Scale * GLOW;
    float w = max(16 * z, rg), up = 34 * z + rg * 0.4;
    float rt = Time - R5.z;
    if (rt < 2.2 && R5.y > 0) { w += 70 * Scale; up += 80 * Scale; }
    if (A.w == SLEEP) { w += 20 * z; up += 26 * z; }
    float2 c0 = min(A.xy, S8.xy * (rt < 2.2) + A.xy * (rt >= 2.2));
    float2 c1 = max(A.xy, S8.xy * (rt < 2.2) + A.xy * (rt >= 2.2));
    Next[6] = float4(c0.x - w, c0.y - up, c1.x + w, c1.y + 4 * z);

    if (seen) { Next[13] = cu; Next[14] = float4(Time, 0, 0, 0); }
    Next[0] = A; Next[1] = B; Next[2] = J; Next[3] = Q; Next[4] = E; Next[5] = R5; Next[7] = S7; Next[8] = S8; Next[9] = S9;
}

// --- El dibujo ---

float sd_rbox(float2 p, float2 b, float r) { float2 q = abs(p) - b + r; return length(max(q, 0)) + min(max(q.x, q.y), 0) - r; }

static const uint ZED[4] = { 0xF, 0x4, 0x2, 0xF };
bool zed(float2 d) { return all(d >= 0) && d.x < 4 && d.y < 4 && ((ZED[uint(d.y)] >> (3 - uint(d.x))) & 1); }

bool at(float2 d, float x, float y) { return d.x == x && d.y == y; }

// Wick en el punto d (enteros: x hacia donde mira, y para arriba desde los pies).
float4 wick(float2 d, float4 a, float4 b, float4 q, float4 e, float4 r5, float4 s7) {
    float alpha = s7.z;
    bool dozing = a.w == SIT && s7.y > 1e5;
    float2 p = d + 0.5;
    float mode = a.w, rt = Time - r5.z;
    float s = q.x + (mode == STAND ? 0.025 * sin(Time * 2.3) : 0);
    float sy = 1 + s, sx = 1 - 0.6 * s;
    bool walking = mode == WALK;
    float ph = e.z * 2 * PI;
    float bob = walking ? floor(abs(sin(ph)) * 1.5) : 0;
    float shake = (r5.y == FLINCH && rt < 0.5) ? round(sin(rt * 70)) : 0;
    p.x -= shake;
    float2 bq = float2(p.x / sx, (p.y - bob) / sy);

    float body = sd_rbox(bq - float2(0, 7.7), float2(5, 5.7), 2.2);
    float drip = min(sd_rbox(bq - float2(-5.0, 10.9), float2(0.75, 2.3), 0.75), length(bq - float2(-5.1, 8.6)) - 1.1);
    body = min(body, drip);
    float lift = walking ? 1.6 : 0;
    float2 fl = float2(-2.4 * sx + (walking ? 0.8 * cos(ph) : 0), 1.2 + lift * max(0, sin(ph)));
    float2 fr = float2(2.4 * sx - (walking ? 0.8 * cos(ph) : 0), 1.2 + lift * max(0, -sin(ph)));
    float feet = min(length((p - fl) / float2(1.7, 1.25)), length((p - fr) / float2(1.7, 1.25))) - 1;
    float sil = min(body, feet * 1.3);

    float4 col = 0;
    if (sil < 0) {
        float3 c = WAX;
        if (feet * 1.3 < body && body > 0) c = lerp(SHADE, LINE, 0.25);
        else {
            if (bq.y < 3.6 || bq.x > 3.9) c = SHADE;
            if (bq.y > 11.4) c = abs(bq.x) < 3.4 && bq.y < 12.6 ? lerp(WAX, SHADE, 0.45) : LIGHT;
            if (bq.x < -3.2 && bq.y > 5 && bq.y < 10.5 && drip > 0) c = LIGHT;
        }
        col = float4(c, alpha);
    } else if (sil < 1.05) {
        col = float4(LINE, alpha);
    }

    // Los ojos (y la boca), segun lo que siente.
    float lk = clamp(e.x * a.z, -0.8, 0.8);
    float ix1 = floor((-1.9 + lk * 1.2) * sx), ix2 = floor((2.1 + lk * 1.2) * sx);
    float iy = floor(7.6 * sy + bob);
    float mx = floor((ix1 + ix2) * 0.5);
    bool blink = Time - e.y < 0.11;
    uint face = 0;   // 0 abiertos, 1 cerrados, 2 contentos, 3 apretados, 4 grandes, 5 medio dormido
    if (mode == SLEEP) face = 1;
    else if (r5.y == FLINCH && rt < 1.1) face = 3;
    else if ((r5.y == CHEER && rt < 1.8) || (r5.y == PLAY && rt < 0.9)) face = 2;
    else if (r5.y == WAKE && rt < 0.7) face = 4;
    else if (r5.y == YAWN && rt < 1.6) face = 1;
    else if (dozing || (mode == SIT && frac(Time / 7.3 + e.z) < 0.25)) face = 5;
    else if (blink) face = 1;
    bool eye = false, dark = false, cheek = false;
    [unroll] for (int k = 0; k < 2; k++) {
        float ix = k == 0 ? ix1 : ix2;
        float2 o = d - float2(ix, iy);
        if (face == 0) eye = eye || (o.x == 0 && (o.y == 0 || o.y == 1));
        if (face == 1) eye = eye || (o.y == 0 && (o.x == 0 || o.x == (k == 0 ? -1 : 1)));
        if (face == 2) { eye = eye || at(o, -1, 0) || at(o, 0, 1) || at(o, 1, 0); cheek = cheek || at(o, k == 0 ? -1 : 1, -2); }
        if (face == 3) eye = eye || at(o, k == 0 ? -1 : 1, 2) || at(o, 0, 1) || at(o, k == 0 ? -1 : 1, 0);
        if (face == 4) eye = eye || (o.x == 0 && o.y >= -1 && o.y <= 1);
        if (face == 5) eye = eye || at(o, 0, 0);
    }
    float2 mo = d - float2(mx, iy - 2);
    if (r5.y == CHEER && rt < 1.4) dark = at(mo, 0, 0) || at(mo, 1, 0);
    if (r5.y == YAWN && rt > 0.2 && rt < 1.4) dark = (mo.x == 0 || mo.x == 1) && (mo.y == 0 || mo.y == -1);
    if (r5.y == FLINCH && rt < 1.1) dark = at(mo, 0, 0) || at(mo, 1, -1) || at(mo, 2, 0) || at(mo, -1, -1);
    if (sil < 0 && (eye || dark)) col = float4(LINE, alpha);
    if (sil < 0 && cheek) col = float4(lerp(WAX, EMBER, 0.6), alpha);

    // La mecha y la llama.
    float lean = q.z * a.z;
    float wtop = 13.4 * sy + bob;
    if (d.x == 0 && p.y > wtop && p.y < wtop + 2) col = float4(LINE, alpha);
    float hgt = 6.5, rad = 2.3, hot = 1;
    if (mode == SLEEP) { hgt = 2.4 + 0.3 * sin(Time * 1.7); rad = 1.3; hot = 0; }
    else if (mode == SIT) hgt = dozing ? 3.6 : 5.6;
    if (r5.y == CHEER && rt < 1.6) hgt += 4.5 * (1 - ease(rt / 1.6));
    if (r5.y == FLARE && rt < 1.2) hgt += 3 * sin(saturate(rt / 1.2) * PI);
    if (r5.y == WAKE && rt < 0.8) hgt += 3 * (1 - rt / 0.8);
    if (r5.y == YAWN && rt < 1.6) hgt -= 2 * sin(saturate(rt / 1.6) * PI);
    if (r5.y == FLINCH && rt < 1.2) { float k = rt < 0.08 ? 1 - rt / 0.08 : smoothstep(0.75, 1.15, rt); hgt = lerp(0.8, hgt, k); rad = lerp(0.9, rad, k); }
    float flick = noise(float2(Time * 7.0, 3.1)) - 0.5;
    hgt *= 1 + 0.16 * flick + 0.06 * sin(Time * 17.0);
    float2 f = p - float2(0.5, wtop + 1.6);
    float t = f.y / hgt;
    float ax = (lean + 1.1 * (noise(float2(Time * 5.0, 9.7)) - 0.5)) * t * t;
    float hw = rad * (t < 0.35 ? sqrt(saturate(t / 0.35 + 0.12)) : pow(saturate((1 - t) / 0.65), 0.85));
    float rel = abs(f.x - ax) / max(hw, 0.01);
    if (t > -0.1 && t < 1 && rel < 1) {
        float3 c = FLAME;
        if (rel < 0.55 && t < 0.6) c = CORE;
        if (t > 0.74 || rel > 0.8) c = EMBER;
        if (hot == 0) c = rel < 0.5 && t < 0.5 ? FLAME : EMBER;
        col = float4(c, max(alpha, 0.85));
    }
    return col;
}

// Lo que rodea a Wick: chispas al festejar, humo al asustarse, las zetas durmiendo.
float4 effects(float2 px, float4 a, float4 r5, float4 s8, float z) {
    float rt = Time - r5.z;
    float4 col = 0;
    if (r5.y == CHEER && rt < 1.9) {
        float tt = rt - 0.16;
        [loop] for (uint i = 0; i < 12 && tt > 0; i++) {
            float ang = -PI / 2 + (hash1(i * 3 + 1) - 0.5) * 2.7;
            float sp = (70 + 90 * hash1(i * 7 + 2)) * Scale, life = 0.8 + 0.7 * hash1(i * 5 + 3);
            if (tt > life) continue;
            float2 c = s8.xy + float2(cos(ang), sin(ang)) * sp * tt + float2(0, 210 * Scale * tt * tt);
            float2 o = floor((px - round(c)) / z + 0.5);
            bool plus = i % 3 == 0 && tt < life * 0.6;
            if (all(o == 0) || (plus && abs(o.x) + abs(o.y) == 1)) {
                float tw = 0.55 + 0.45 * step(0.4, frac(tt * 11 + i * 0.37));
                col = float4(i % 2 == 0 ? CORE : FLAME, (1 - tt / life) * tw);
            }
        }
    }
    if (r5.y == FLINCH && rt < 1.8) {
        [loop] for (uint i = 0; i < 4; i++) {
            float tt = rt - 0.05 - i * 0.12;
            if (tt < 0 || tt > 1.3) continue;
            float2 c = s8.xy + float2((sin(tt * 3 + i * 2.1) * 4 + i * 3 - 4) * Scale, -tt * 40 * Scale - 4 * z);
            float r = 2.2 + tt * 4.2;
            float2 o = floor((px - c) / z) + 0.5;
            if (length(o) < r) col = float4(lerp(Bg.rgb, Fg.rgb, length(o) < r - 1 ? 0.55 : 0.7), 0.85 * (1 - tt / 1.3));
        }
    }
    if (a.w == SLEEP) {
        float2 dd = floor((px - round(a.xy)) / z);
        dd.y = -dd.y - 1;
        dd.x *= a.z;
        [unroll] for (int i = 0; i < 3; i++) {
            float t = frac(Time / 2.6 + i / 3.0);
            float2 o = float2(round(5 + t * 9 + sin(t * 6 + i) * 1.4), round(16 + t * 15));
            float2 g = dd - o;
            if (a.z < 0) g.x = 3 - g.x;
            if (zed(g)) col = float4(WAX, 0.85 * (1 - t) * smoothstep(0, 0.12, t));
        }
    }
    return col;
}

float4 overlay(float2 px) {
#ifdef FAKE_KEY
    // Para las fotos: lo que se escribe de mentira, como bloques grises, y el cursor que avanza.
    float4 cu = cursor();
    if (typed() > 0 && px.y >= Cursor.y && px.y < Cursor.y + Cell.y && px.x >= Cursor.x && px.x < cu.x + Cell.x) {
        float2 o = px - float2(Cursor.x, Cursor.y);
        float2 in_ = float2(fmod(o.x, Cell.x), o.y);
        if (px.x >= cu.x) return float4(Fg.rgb, 1);
        bool letter = in_.x > 1 && in_.x < Cell.x - 1 && in_.y > Cell.y * 0.3 && in_.y < Cell.y * 0.8 && hash1(uint(o.x / Cell.x) * 13) > 0.15;
        return letter ? float4(Fg.rgb * 0.8, 1) : float4(Bg.rgb, 1);
    }
#endif
    float4 bb = State[6];
    if (px.x < bb.x || px.x > bb.z || px.y < bb.y || px.y > bb.w) return term(px);
    float4 a = State[0], b = State[1], q = State[3], e = State[4], r5 = State[5], s7 = State[7], s8 = State[8];
    float z = zoom();
    float4 t = term(px);
    float here = saturate(length(t.rgb - Bg.rgb * t.a) * 4);

    // La luz de la llama, debajo de las letras.
    float4 res = t;
    float2 fc = a.xy - float2(0, (a.w == SLEEP ? 15 : 19) * z);
    float rg = (a.w == SLEEP ? 16 : 30 + 4 * sin(Time * 9.0)) * Scale * GLOW;
    float dist = length(px - fc);
    if (dist < rg && GLOW > 0) {
        float g = 1 - dist / rg;
        res = over(float4(FLAME, (a.w == SLEEP ? 0.08 : 0.14) * g * g * (1 - here)), res);
    }

    float2 d = floor((px - round(a.xy)) / z);
    d.y = -d.y - 1;
    d.x = a.z < 0 ? -d.x - 1 : d.x;
    float4 c = effects(px, a, r5, s8, z);
    float4 w = wick(d, a, b, q, e, r5, s7);
    if (w.a > 0) c = w;
    [branch] if (c.a > 0) {
        float near = here, r = max(1, round(1.5 * Scale));
        [unroll] for (int y = -1; y <= 1; y++) [unroll] for (int x = -1; x <= 1; x++) near = max(near, ink(px + float2(x, y) * r));
        c.a *= 1 - near;
        res = over(c, res);
    }
    return res;
}
