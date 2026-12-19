// Afterlight: lo que pasa en la terminal deja una luz que se enfria.
//
// - El cursor: la punta llega al instante y la cola lo sigue con resortes (una esquina por resorte,
//   como Neovide), solo cuando lo movio la persona; la salida lo mueve sin estela.
// - Cada tecla que escribe una letra suelta unas motas del color de esa letra; escribir rapido
//   calienta la linea (la racha) y se enfria sola.
// - Las lineas nuevas llegan encendidas, de izquierda a derecha, y se apagan.
// - Un comando que falla manda una onda roja desde el prompt; uno que anda, un brillo dorado sobre
//   su salida.
// - Sin nadie: el cursor respira y cada tanto una luz lenta cruza el texto. La musica la mueve apenas.
//
// Nada tapa las letras: lo que va detras deja un borde libre y lo que va encima solo las aclara.

// ---- Parametros (design.json los pisa) ----
#ifndef SMEAR
#define SMEAR 1.0          // estela del cursor (0 la apaga)
#endif
#ifndef SMEAR_LEN
#define SMEAR_LEN 0.13     // segundos de la cola en un salto
#endif
#ifndef TRAIL
#define TRAIL 1.0          // 1: la punta llega ya y solo la cola se estira; 0: todo junto
#endif
#ifndef GLIDE
#define GLIDE 0.035        // segundos del paso de una celda al escribir
#endif
#ifndef MOTES
#define MOTES 3            // motas por letra (con la racha, hasta el doble)
#endif
#ifndef MOTE_SIZE
#define MOTE_SIZE 1.0
#endif
#ifndef COMBO
#define COMBO 1.0          // cuanto calienta escribir rapido
#endif
#ifndef ARRIVE
#define ARRIVE 1.0         // brillo de las lineas nuevas
#endif
#ifndef ARRIVE_LIFE
#define ARRIVE_LIFE 0.5    // segundos en apagarse (a un tercio)
#endif
#ifndef RESULT
#define RESULT 1.0         // onda y brillo de los comandos
#endif
#ifndef SHIMMER_MIN
#define SHIMMER_MIN 0.25   // segundos que tiene que durar un comando para brillar al terminar bien
#endif
#ifndef IDLE
#define IDLE 1.0           // la luz de cuando no hay nadie
#endif
#ifndef IDLE_AFTER
#define IDLE_AFTER 45      // segundos sin teclas, mouse ni salida
#endif
#ifndef SWEEP_EVERY
#define SWEEP_EVERY 18     // segundos entre una pasada de luz y la otra
#endif
#ifndef BREATHE
#define BREATHE 1.0
#endif
#ifndef BEAT
#define BEAT 1.0           // cuanto mueve la musica (0: nada)
#endif
#ifndef CARET_W
#define CARET_W 1.0        // ancho de la estela en celdas: 1 un bloque, 0.15 una barra
#endif
#ifndef SHAKE
#define SHAKE 0            // pixeles que tiembla al escribir en racha (0: nunca)
#endif
#ifndef GLOW
#define GLOW Accent.rgb
#endif
#ifndef WARM
#define WARM Ansi[3].rgb
#endif
#ifndef GOOD
#define GOOD Ansi[3].rgb
#endif
#ifndef BAD
#define BAD Ansi[1].rgb
#endif
// Para --check-design: eventos de mentira (0: apagados). Columnas y filas desde 1.
#ifndef FAKE_CARET
#define FAKE_CARET float3(0, 0, 0)        // segundo, columna, fila: salta ahi y vuelve 1 s despues
#endif
#ifndef FAKE_KEY
#define FAKE_KEY float3(0, 0, 0)          // desde, hasta, teclas por segundo
#endif
#ifndef FAKE_TYPE
#define FAKE_TYPE float2(1, 1)            // donde empieza a escribir
#endif
#ifndef FAKE_SHELL
#define FAKE_SHELL float4(0, 0, 0, 0)     // segundo y codigo de salida, dos veces
#endif
#ifndef FAKE_OUTPUT
#define FAKE_OUTPUT float3(0, 0, 0)       // segundo, primera y ultima fila que llegan
#endif
#ifndef ETHERM_AUDIO
static const float4 Audio = 0, Beat = 0;
#endif

// ---- Lo que recuerda (State / Next) ----
#define H_DIM 0      // columnas, filas, listo, KeyTime del cuadro anterior
#define H_HEAT 1     // racha, comandos terminados, cuanto duro el ultimo (-1: no se vio), anillo de motas
#define H_ROWS 2     // rafaga, primera y ultima fila que brillan, ultima salida
#define H_TGT 3      // donde va el cursor (x, y, ancho, alto)
#define H_CCOL 4     // color del cursor, cuanto se estira la estela (px)
#define H_SBOX 5     // caja de la estela
#define H_SHELL 6    // segundo, que fue (1 fallo, 2 anduvo), origen
#define H_PBOX 7     // caja de las motas
#define H_KEY 8      // ultima tecla, teclas de mentira, -, cuando aterrizo un salto
#define H_DUR 9      // segundos de cada esquina
#define H_CORNER 10  // 10..13: cuanto le falta (xy) y velocidad (zw) de cada esquina
#define H_IDLE 14    // ultima vez que paso algo
#define P0 16        // motas: lugar y velocidad
#define NP 48
#define PC (P0 + NP) // motas: color y cuando nacieron
#define R0 (PC + NP) // filas: firma, cuando llego, ultimo cambio, fuerza
#define MAXR 200

// Donde se mira cada celda para su firma.
static const float2 AT[3] = { float2(0.5, 0.42), float2(0.28, 0.7), float2(0.66, 0.82) };
static const float2 CORNER[4] = { float2(0, 0), float2(1, 0), float2(1, 1), float2(0, 1) };

float inkv(float4 t) { return saturate(length(t.rgb - Bg.rgb * t.a) * 4); }
float3 straight(float4 t) { return t.a > 0.001 ? t.rgb / t.a : t.rgb; }

uint2 dims() {
    if (Cell.x < 1 || Cell.y < 1) return 0;
    uint c = uint(max(0, floor((Grid.z - Grid.x) / Cell.x + 0.5)));
    uint r = min(MAXR, uint(max(0, floor((Grid.w - Grid.y) / Cell.y + 0.5))));
    return uint2(c, r);
}

// El cursor que vale: el de verdad, o el de mentira de --check-design.
float4 caret_now(out bool fake) {
    fake = false;
    float2 wh = float2((Cursor.z > 0 ? Cursor.z : Cell.x) * CARET_W, Cursor.w > 0 ? Cursor.w : Cell.y);
    if (FAKE_KEY.z > 0 && Time >= FAKE_KEY.x - 0.3 && Time < FAKE_KEY.y + 0.8) {
        float n = Time < FAKE_KEY.x ? 0 : floor((min(Time, FAKE_KEY.y) - FAKE_KEY.x) * FAKE_KEY.z) + 1;
        fake = true;
        return float4(Grid.xy + (FAKE_TYPE - 1 + float2(n, 0)) * Cell, wh);
    }
    if (FAKE_CARET.x > 0 && Time >= FAKE_CARET.x && Time < FAKE_CARET.x + 1) {
        fake = true;
        return float4(Grid.xy + (FAKE_CARET.yz - 1) * Cell, wh);
    }
    // La vuelta al cursor de verdad tambien cuenta como movida de la persona.
    fake = FAKE_CARET.x > 0 && Time >= FAKE_CARET.x + 1 && Time < FAKE_CARET.x + 1.5;
    return float4(Cursor.xy, wh);
}

// El color de la letra de esa celda (la parte con mas tinta).
float3 glyph_color(float2 o, out float best) {
    best = 0;
    float3 col = Fg.rgb;
    [unroll] for (uint j = 0; j < 9; j++) {
        float4 t = term(o + float2((j % 3 + 0.5) / 3, (j / 3 + 0.5) / 3) * Cell);
        float k = inkv(t);
        if (k > best) { best = k; col = straight(t); }
    }
    return col;
}

// ---- update: una vez por cuadro ----
#define NT 1024
groupshared uint Sig[MAXR];
groupshared uint OldSig[MAXR];
groupshared uint Best;
groupshared uint Changed;
groupshared int GMin, GMax;
groupshared int PB[4];

[numthreads(NT, 1, 1)] void update(uint id : SV_GroupIndex) {
    uint2 gd = dims();
    float4 h0 = Next[H_DIM], h1 = Next[H_HEAT], h2 = Next[H_ROWS], h3 = Next[H_TGT], h8 = Next[H_KEY];
    bool ready = h0.z > 0.5 && all(uint2(h0.xy) == gd) && gd.y > 0;

    if (id < MAXR) { OldSig[id] = uint(Next[R0 + id].x); Sig[id] = 0; }
    if (id == 0) { Best = 0; Changed = 0; GMin = 100000; GMax = -1; PB[0] = 100000; PB[1] = 100000; PB[2] = -100000; PB[3] = -100000; }
    GroupMemoryBarrierWithGroupSync();

    // 1. La firma de cada fila (sin la celda del cursor, que parpadea).
    int2 cc = int2(floor((Cursor.xy + Cursor.zw * 0.5 - Grid.xy) / max(Cell, 1)));
    uint cells = gd.x * gd.y;
    [loop] for (uint k = id; k < cells; k += NT) {
        uint col = k % gd.x, row = k / gd.x;
        if (int(col) == cc.x && int(row) == cc.y) continue;
        float2 o = Grid.xy + float2(col, row) * Cell;
        uint h = 0;
        [unroll] for (uint j = 0; j < 3; j++) {
            uint3 q = uint3(saturate(term(o + AT[j] * Cell).rgb) * 255 + 0.5);
            h += hashu((q.r | (q.g << 8) | (q.b << 16)) ^ hashu(col * 3 + j + 1));
        }
        InterlockedAdd(Sig[row], h);
    }
    GroupMemoryBarrierWithGroupSync();

    // 2. Si la pantalla corrio (salida que empuja hacia arriba, o la rueda): cuantas filas.
    uint nr = gd.y;
    if (ready && id < 2 * nr - 1) {
        int sh = int(id) - int(nr - 1);
        uint m = 0;
        [loop] for (uint r = 0; r < nr; r++) {
            int src = int(r) + sh;
            if (src < 0 || src >= int(nr)) continue;
            uint s = Sig[r] & 0xFFFFFF;
            bool distinct = (r > 0 && Sig[r] != Sig[r - 1]) || (r + 1 < nr && Sig[r] != Sig[r + 1]);
            if (distinct && s == OldSig[src]) m++;
        }
        uint pr = uint(abs(sh)) * 2 + (sh < 0 ? 1 : 0);
        InterlockedMax(Best, (m << 12) | (4095 - pr));
    }
    GroupMemoryBarrierWithGroupSync();
    uint pr0 = 4095 - (Best & 4095);
    int shift = int(pr0 / 2) * ((pr0 & 1) ? -1 : 1);
    if ((Best >> 12) < 2) shift = 0;

    // 3. Cada fila: si cambio, si llego (brilla) o si solo se movio con la pantalla.
    float4 e = 0;
    bool fromTop = false, changed = false;
    if (id < nr) {
        int src = int(id) + shift;
        fromTop = src < 0;
        e = (ready && src >= 0 && src < int(nr)) ? Next[R0 + src] : float4(-1, -100, ready ? -100 : Time, 0);
        changed = ready && uint(e.x) != (Sig[id] & 0xFFFFFF);
        if (changed) InterlockedAdd(Changed, 1);
    }
    GroupMemoryBarrierWithGroupSync();
    bool keyNow = ready && KeyTime < h0.w + Delta * 0.5;
    if (id < nr) {
        if (changed) {
            float burst = h2.x + Changed / float(max(nr, 1)) * 0.6;
            bool stable = Time - e.z > 0.45;
            bool typing = int(id) == cc.y && KeyTime < 0.6;
            bool pointer = Mouse.z < 0.3 || Mouse.w > 0.5;
            if (stable && !fromTop && !typing && !pointer) { e.y = Time; e.w = saturate(1.3 - burst); }
            else e.w *= 0.4;
            e.z = Time;
        }
        if (FAKE_OUTPUT.x > 0 && Time >= FAKE_OUTPUT.x && Time - Delta < FAKE_OUTPUT.x && id + 1 >= uint(FAKE_OUTPUT.y) && id + 1 <= uint(FAKE_OUTPUT.z)) {
            e.y = Time; e.w = 1;
        }
        e.x = float(Sig[id] & 0xFFFFFF);
        if (e.w > 0.01 && Time - e.y < ARRIVE_LIFE * 3 + 0.3) { InterlockedMin(GMin, int(id)); InterlockedMax(GMax, int(id)); }
        Next[R0 + id] = e;
    }

    // 4. Teclas, el cursor y las motas.
    bool fake;
    float4 cur = caret_now(fake);
    float fk = h8.y;
    if (FAKE_KEY.z > 0 && Time >= FAKE_KEY.x && Time <= FAKE_KEY.y) {
        float n = floor((Time - FAKE_KEY.x) * FAKE_KEY.z) + 1;
        if (n > fk) keyNow = true;
        fk = n;
    }
    float keyAt = keyNow ? Time : h8.x;
    bool moved = ready && any(abs(cur.xy - h3.xy) > 0.5);
    float2 step = moved ? (cur.xy - h3.xy) / Cell : 0;
    // Un programa que esconde el cursor (Claude Code, htop) no tiene donde echar motas.
    bool shown = Cursor.z > 0 || fake;
    bool typed = shown && moved && abs(step.y) < 0.1 && abs(step.x - 1) < 0.1 && Time - keyAt < 0.35;
    bool erased = shown && moved && abs(step.y) < 0.1 && abs(step.x + 1) < 0.1 && Time - keyAt < 0.35;
    float heat = h1.x;
    uint born = typed ? uint(round(MOTES * (1 + heat))) : erased ? 2 : 0;
    born = min(born, 12u);
    uint ring = uint(h1.w) % NP;

    if (id < NP) {
        uint j = (id + NP - ring) % NP;
        float4 p = Next[P0 + id], c = Next[PC + id];
        if (j < born) {
            uint s = hashu(Frame * 977 + id * 131 + 7);
            float a = hash1(s), b = hash1(s + 1), d = hash1(s + 2), f = hash1(s + 3);
            float2 o = typed ? cur.xy - float2(Cell.x, 0) : cur.xy;
            float ink;
            float3 col = glyph_color(o, ink);
            if (ink < 0.3) col = typed ? Fg.rgb : Fg.rgb * 0.6;
            if (erased) col = lerp(col, Bg.rgb, 0.35);
            float2 v = typed ? float2((a - 0.5) * 60, -(22 + 48 * b)) * (1 + heat * 0.7) : float2((a - 0.5) * 24, 8 + 18 * b);
            p = float4(o + float2(d, 0.15 + 0.7 * f) * Cell, v * Scale);
            c = float4(col, Time + 0.0001 * j);
        }
        float age = Time - c.w, life = 0.45 + 0.35 * hash1(id * 7 + uint(c.w * 1000));
        if (c.w > 0 && age < life) {
            p.zw *= exp(-2.4 * Delta);
            p.zw += curl(p.xy / (28 * Scale) + Time * 0.5) * 55 * Scale * Delta;
            p.w -= (p.w < 0 ? 16 : -6) * Scale * Delta;
            p.xy += p.zw * Delta;
            int4 bb = int4(floor(p.xy) - 8 * Scale, ceil(p.xy) + 8 * Scale);
            InterlockedMin(PB[0], bb.x); InterlockedMin(PB[1], bb.y); InterlockedMax(PB[2], bb.z); InterlockedMax(PB[3], bb.w);
        }
        Next[P0 + id] = p;
        Next[PC + id] = c;
    }
    GroupMemoryBarrierWithGroupSync();
    if (id != 0) return;

    // ---- Solo el hilo 0 desde aca ----
    float4 h4 = Next[H_CCOL], h6 = Next[H_SHELL], h9 = Next[H_DUR], h14 = Next[H_IDLE];
    float lastAct = ready ? h14.x : Time;
    if (keyNow || Mouse.z < 0.05 || Shell.x > 0.5) lastAct = Time;

    // La racha.
    if (keyNow) heat += 0.16 * (1 - heat);
    if (Time - keyAt > 0.4) heat *= exp(-Delta / 1.0);

    // El cursor: cuatro esquinas con resortes amortiguados justo (Neovide, rio).
    float4 tgt = h3;
    if (!ready || h3.z <= 0) { tgt = cur; h4 = float4(GLOW, 0); [unroll] for (uint i = 0; i < 4; i++) Next[H_CORNER + i] = 0; }
    if (moved) {
        bool far_ = !(abs(step.y) < 0.1 && abs(step.x) <= 2.01);
        bool user = fake || KeyTime < 0.5 || Mouse.z < 0.5;
        float2 c0 = 0;
        float4 off[4];
        [unroll] for (uint i = 0; i < 4; i++) { off[i] = Next[H_CORNER + i]; c0 += h3.xy + CORNER[i] * h3.zw - off[i].xy; }
        c0 *= 0.25;
        float2 dir = cur.xy + cur.zw * 0.5 - c0;
        dir = dot(dir, dir) > 0.01 ? normalize(dir) : float2(1, 0);
        [unroll] for (uint i = 0; i < 4; i++) {
            float2 was = h3.xy + CORNER[i] * h3.zw - off[i].xy;
            off[i].xy = cur.xy + CORNER[i] * cur.zw - was;
            float al = dot(normalize(CORNER[i] - 0.5), dir);
            h9[i] = !user ? 0 : !far_ ? GLIDE : lerp(SMEAR_LEN * (1 - TRAIL), SMEAR_LEN, saturate(0.5 - 0.7 * al));
            Next[H_CORNER + i] = off[i];
        }
        if (far_ && user) h8.w = Time + SMEAR_LEN * 0.5;
        lastAct = user ? Time : lastAct;
        tgt = cur;
    }
    tgt.zw = cur.zw;
    float stretch = 0;
    float2 lo = tgt.xy, hi = tgt.xy + tgt.zw;
    [unroll] for (uint i = 0; i < 4; i++) {
        float4 s = Next[H_CORNER + i];
        float len = h9[i];
        if (len <= Delta) s = 0;
        else {
            float w = 4 / len, ex = exp(-w * Delta);
            float2 a = s.xy, b = a * w + s.zw;
            s.xy = (a + b * Delta) * ex;
            s.zw = ex * (-a * w - b * Delta * w + b);
            if (all(abs(s.xy) < 0.3)) s = 0;
        }
        Next[H_CORNER + i] = s;
        stretch = max(stretch, max(abs(s.x), abs(s.y)));
        float2 c = tgt.xy + CORNER[i] * tgt.zw - s.xy;
        lo = min(lo, c); hi = max(hi, c);
    }
    // El color del cursor: lo que tiene mas tinta adentro, quieto y a la vista.
    if (!moved && CursorTime > 0.08 && Cursor.z > 0 && !fake) {
        float best = 0;
        float3 col = h4.rgb;
        [unroll] for (uint i = 0; i < 4; i++) {
            float4 t = term(Cursor.xy + Cursor.zw * float2(0.25 + 0.5 * (i & 1), 0.25 + 0.5 * (i >> 1)));
            float k = inkv(t);
            if (k > best) { best = k; col = straight(t); }
        }
        if (best > 0.5) h4.rgb = lerp(h4.rgb, col, 0.3);
    }

    // Los comandos.
    float dur = h1.z;
    if (Shell.x > 0.5) dur = Shell.y;
    bool ev = false, fail = false;
    if (ready && Shell.w != h1.y) { ev = true; fail = Shell.z != 0; }
    if (FAKE_SHELL.x > 0 && Time >= FAKE_SHELL.x && Time - Delta < FAKE_SHELL.x) { ev = true; fail = FAKE_SHELL.y != 0; dur = 1; }
    if (FAKE_SHELL.z > 0 && Time >= FAKE_SHELL.z && Time - Delta < FAKE_SHELL.z) { ev = true; fail = FAKE_SHELL.w != 0; dur = 1; }
    if (ev) {
        float kind = fail ? 1 : (dur >= SHIMMER_MIN ? 2 : 0);
        if (kind > 0) h6 = float4(Time, kind, cur.x + cur.z * 0.5, cur.y + cur.w * 0.5);
        dur = -1;
        lastAct = Time;
    }

    // Salida que llego: la rafaga (cuanto cambia la pantalla) y la ultima vez.
    float burst = h2.x * exp(-Delta / 0.6) + Changed / float(max(nr, 1));
    if (GMax >= 0 && Changed > 0) lastAct = Time;

    Next[H_DIM] = float4(gd, 1, KeyTime);
    Next[H_HEAT] = float4(heat, Shell.w, dur, (ring + born) % NP);
    Next[H_ROWS] = float4(burst, GMin, GMax, 0);
    Next[H_TGT] = tgt;
    Next[H_CCOL] = float4(h4.rgb, stretch);
    Next[H_SBOX] = float4(lo - 4 * Scale, hi + 4 * Scale);
    Next[H_SHELL] = h6;
    Next[H_PBOX] = float4(PB[0], PB[1], PB[2], PB[3]);
    Next[H_KEY] = float4(keyAt, fk, shown ? 1 : 0, h8.w);
    Next[H_DUR] = h9;
    Next[H_IDLE] = float4(lastAct, 0, 0, 0);
}

// ---- Dibujo ----

// Distancia con signo a un triangulo (Inigo Quilez).
float sd_tri(float2 p, float2 a, float2 b, float2 c) {
    float2 e0 = b - a, e1 = c - b, e2 = a - c, v0 = p - a, v1 = p - b, v2 = p - c;
    float2 pq0 = v0 - e0 * saturate(dot(v0, e0) / max(dot(e0, e0), 1e-4));
    float2 pq1 = v1 - e1 * saturate(dot(v1, e1) / max(dot(e1, e1), 1e-4));
    float2 pq2 = v2 - e2 * saturate(dot(v2, e2) / max(dot(e2, e2), 1e-4));
    float s = sign(e0.x * e2.y - e0.y * e2.x);
    float2 d = min(min(float2(dot(pq0, pq0), s * (v0.x * e0.y - v0.y * e0.x)), float2(dot(pq1, pq1), s * (v1.x * e1.y - v1.y * e1.x))), float2(dot(pq2, pq2), s * (v2.x * e2.y - v2.y * e2.x)));
    return -sqrt(d.x) * sign(d.y);
}

bool in_box(float2 p, float4 b) { return all(p >= b.xy) && all(p <= b.zw); }

// `c` detras de las letras (premultiplicado, acumulado).
void wash(inout float4 acc, float3 c, float a) {
    a = saturate(a);
    acc.rgb += c * a * (1 - acc.a);
    acc.a += a * (1 - acc.a);
}

float4 overlay(float2 px) {
    float4 h0 = State[H_DIM];
    // Sin foco no dibuja nada: con "unfocused": "pause" el ultimo cuadro queda quieto, y asi queda limpio.
    [branch] if (h0.z < 0.5 || Focus < 0.5) return term(px);
    float4 h1 = State[H_HEAT], tg = State[H_TGT], h8 = State[H_KEY];
    float heat = h1.x;

    float2 sp = px;
    if (SHAKE > 0) {
        float s = SHAKE * Scale * smoothstep(0.4, 0.9, heat) * exp(-(Time - h8.x) / 0.05);
        sp += (hash22(float2(Frame, 3)) - 0.5) * 2 * s;
    }
    float4 base = term(sp);
    float3 G = 0;     // luz en las letras (por su tinta)
    float3 L = 0;     // luz en el fondo (motas, halo)
    float4 W = 0;     // velo detras de las letras
    bool touched = false;
    float2 cc = tg.xy + tg.zw * 0.5;
    bool music = Beat.w > 0.5 && BEAT > 0;

    // Las filas que llegaron.
    float4 h2 = State[H_ROWS];
    [branch] if (ARRIVE > 0 && h2.y <= h2.z) {
        int row = int(floor((px.y - Grid.y) / Cell.y));
        [branch] if (row >= int(h2.y) && row <= int(h2.z)) {
            float4 e = State[R0 + row];
            float t = Time - e.y;
            [branch] if (e.w > 0.01 && t >= 0 && t < ARRIVE_LIFE * 3 + 0.3) {
                float xf = Grid.x + t / 0.22 * (Grid.z - Grid.x);
                float lit = smoothstep(xf + 30 * Scale, xf - 10 * Scale, px.x);
                float g = e.w * ARRIVE * lit * exp(-t / ARRIVE_LIFE) * smoothstep(0, 0.04, t);
                float q = (px.x - xf) / (34 * Scale);
                float front = e.w * ARRIVE * exp(-q * q) * saturate(1 - t / 0.3);
                G += straight(base) * 0.8 * g + GLOW * (0.35 * g + 0.7 * front);
                wash(W, GLOW, 0.035 * front);
                touched = true;
            }
        }
    }

    // La racha: la linea que se escribe se calienta. Y el halo del cursor.
    float combo = smoothstep(0.3, 0.8, heat) * COMBO;
    float4 h14 = State[H_IDLE];
    float idleFor = Time - h14.x;
    float iv = smoothstep(IDLE_AFTER, IDLE_AFTER + 3, idleFor) * IDLE;
    float land = saturate(1 - abs(Time - h8.w) / 0.25);
    land *= land;
    float halo = combo * 0.5 + land * 0.5 + iv * BREATHE * 0.35 * (0.5 - 0.5 * cos(2 * PI * Time / 4.2)) + (music ? Beat.x * 0.25 * BEAT : 0);
    [branch] if ((combo > 0.001 || halo > 0.001) && h8.z > 0.5) {
        float2 d = px - cc;
        [branch] if (d.y > -2.5 * Cell.y && d.y < 2.5 * Cell.y && d.x > -60 * Cell.x && d.x < 4 * Cell.x) {
            float3 warm = lerp(GLOW, WARM, combo);
            float dy = d.y / Cell.y;
            float fx = d.x < 0 ? exp(d.x / (14 * Cell.x)) : exp(-d.x / (1.2 * Cell.x));
            float g = combo * fx * exp(-dy * dy * 1.6);
            // Las letras toman el color de la brasa, sin perder brillo.
            G += (warm * 1.2 - straight(base) * 0.45) * g * 0.6;
            wash(W, warm, 0.09 * g);
            // Una linea de brasa bajo lo que se escribio.
            float ul = (d.y - tg.w * 0.5 + 1.5 * Scale) / (1.3 * Scale);
            float ux = d.x < 0 ? exp(d.x / (10 * Cell.x)) : saturate(1 - d.x / Cell.x);
            L += warm * exp(-ul * ul) * ux * combo * 0.55;
            float2 n = d / (Cell * float2(1.3, 0.9));
            L += lerp(State[H_CCOL].rgb, warm, combo) * exp(-dot(n, n) * 0.5) * halo * 0.22;
            touched = true;
        }
    }

    // La estela del cursor.
    float4 h4 = State[H_CCOL];
    [branch] if (SMEAR > 0 && h4.w > 0.5 && h8.z > 0.5) {
        float4 sb = State[H_SBOX];
        [branch] if (in_box(px, sb)) {
            float2 c[4];
            [unroll] for (uint i = 0; i < 4; i++) c[i] = tg.xy + CORNER[i] * tg.zw - State[H_CORNER + i].xy;
            // Dos triangulos que comparten la diagonal: sumados, sin costura en el medio.
            float cov = saturate(saturate(0.5 - sd_tri(px, c[0], c[1], c[2])) + saturate(0.5 - sd_tri(px, c[0], c[2], c[3])));
            float far_ = max(length(sb.zw - sb.xy) - length(tg.zw), 1);
            float near = saturate(1 - length(px - cc) / far_);
            float a = SMEAR * cov * (0.18 + 0.62 * near * near);
            wash(W, h4.rgb, a);
            touched = true;
        }
    }

    // Las motas.
    float4 pb = State[H_PBOX];
    [branch] if (in_box(px, pb)) {
        [loop] for (uint i = 0; i < NP; i++) {
            float4 c = State[PC + i];
            float age = Time - c.w, life = 0.45 + 0.35 * hash1(i * 7 + uint(c.w * 1000));
            [branch] if (c.w > 0 && age >= 0 && age < life) {
                float2 d = px - State[P0 + i].xy;
                float r = (0.8 + 1.0 * hash1(i * 13 + uint(c.w * 1000))) * Scale * MOTE_SIZE * (1 - 0.4 * age / life);
                float k = dot(d, d) / (r * r);
                [branch] if (k < 16) {
                    float f = pow(1 - age / life, 1.5);
                    L += lerp(c.rgb, 1, 0.25) * f * (exp(-k) * 0.9 + exp(-k * 0.12) * 0.12);
                }
            }
        }
        touched = true;
    }

    // Los comandos: la onda roja o el brillo dorado.
    float4 h6 = State[H_SHELL];
    float ts = Time - h6.x;
    [branch] if (RESULT > 0 && h6.y > 0.5 && ts >= 0 && ts < 1.1) {
        float2 q = px - h6.zw;
        [branch] if (h6.y < 1.5) {
            float R = ease_out(ts / 0.95) * 34 * Cell.x, w = (5 + 14 * ts) * Scale;
            [branch] if (abs(q.x) < R + 3 * w && abs(q.y) < (R + 3 * w) / 2.2 + Cell.y) {
                float e = length(q * float2(1, 2.2));
                float f = pow(1 - ts / 1.1, 2) * RESULT;
                float ring = exp(-pow((e - R) / w, 2)) + 0.5 * exp(-pow((e - R * 0.72) / (w * 0.8), 2)) * step(0.14, ts);
                float flash = exp(-pow(q.y / (0.6 * Cell.y), 2)) * exp(-abs(q.x) / (R + Cell.x)) * exp(-ts / 0.25);
                wash(W, BAD, (ring * 0.4 + flash * 0.14) * f);
                G += BAD * ring * f * 0.35;
                touched = true;
            }
        } else if (ts < 0.9 && q.y > -6.5 * Cell.y && q.y < 0.6 * Cell.y) {
            // Pasa por donde suele estar la salida (las primeras 100 columnas), no por la ventana entera.
            float xf = Grid.x + (ts / 0.75 * 106 - 6) * Cell.x;
            float band = exp(-pow((px.x - xf) / (60 * Scale), 2));
            float wake = px.x < xf ? exp(-(xf - px.x) / (300 * Scale)) * 0.55 : 0;
            float fy = exp(-pow((q.y + 2.8 * Cell.y) / (2.2 * Cell.y), 2));
            float s = (band + wake) * fy * sin(PI * saturate(ts / 0.9)) * RESULT;
            G += (GOOD * 1.1 - straight(base) * 0.3) * s;
            wash(W, GOOD, 0.045 * s);
            touched = true;
        }
    }

    // Sin nadie: el texto respira y cada tanto pasa una luz lenta.
    [branch] if (iv > 0.001) {
        float br = music ? Beat.x * 0.6 * BEAT : 0.5 - 0.5 * cos(2 * PI * Time / 7.5);
        G += straight(base) * 0.05 * BREATHE * iv * br;
        float ph = fmod(max(idleFor - IDLE_AFTER - 1, 0), SWEEP_EVERY);
        [branch] if (ph < 4) {
            float u = (px.x - Grid.x) + (px.y - Grid.y) * 0.5;
            float span = (Grid.z - Grid.x) + (Grid.w - Grid.y) * 0.5;
            float uf = lerp(-300 * Scale, span + 300 * Scale, ph / 4);
            float b = exp(-pow((u - uf) / (150 * Scale), 2)) * iv * (1 + (music ? Audio.y * 0.5 * BEAT : 0));
            G += (lerp(Fg.rgb, GLOW, 0.5) * 0.22 + straight(base) * 0.2) * b;
        }
        touched = true;
    }

    [branch] if (!touched) return base;

    // Componer: luz en las letras, el velo detras (con borde libre), la luz del fondo.
    float k = inkv(base);
    float4 o = base;
    o.rgb += G * k * max(base.a, 0.001);
    [branch] if (W.a > 0.002) {
        bool inCursor = Cursor.z > 0 && all(px >= Cursor.xy) && all(px < Cursor.xy + Cursor.zw);
        float near = 0;
        if (!inCursor) {
            float r = max(1, round(1.5 * Scale));
            [unroll] for (int y = -1; y <= 1; y++) [unroll] for (int x = -1; x <= 1; x++) {
                float2 p = px + float2(x, y) * r;
                bool cur = Cursor.z > 0 && all(p >= Cursor.xy) && all(p < Cursor.xy + Cursor.zw);
                near = max(near, cur ? 0 : inkv(term(p)));
            }
        } else near = 1;
        W *= 1 - near;
        o = W + o * (1 - W.a);
    }
    float lm = max(L.r, max(L.g, L.b));
    [branch] if (lm > 0) {
        float3 l = L * (1 - k * 0.85);
        o.rgb += l;
        o.a = saturate(o.a + max(l.r, max(l.g, l.b)) * (1 - o.a));
    }
    return o;
}
