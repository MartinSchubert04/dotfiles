// Event Horizon. Un agujero negro casi de canto, como el final de "Using Raymarching to create a Black Hole":
// la camara apenas por encima de un disco de gas grueso, azul y blanco. Cada pixel sigue a su rayo de luz
// hacia atras (la luz se curva cerca del agujero) y lo hace atravesar el disco como una nube: el gas emite y
// tapa. Asi el lado de atras del disco aparece doblado por arriba de la sombra, en un arco con estrias, el
// lado de adelante es un plano de niebla que tapa la mitad de abajo, y queda el anillo de fotones, finito,
// pegado a la sombra. El lado que viene hacia la camara (la izquierda) brilla mas.
//
// El gas gira mas rapido adentro que afuera y tiene turbulencia; la camara sube y baja despacio, y se
// inclina. Al abrir la pestaña baja hasta el plano del disco.
//
// Lo que oye: los graves suben la luz del disco y cada golpe hace latir el anillo. Un comando que corre hace
// girar el disco mas rapido; uno que falla cae adentro: una onda de luz sale del borde de adentro hacia
// afuera. El mouse cerca mueve un poco la camara.
//
// En el panel, la curva de luz (como las de Sagitario A*): lo que brillo el disco en los ultimos 16 segundos.
// Los comandos que fallaron quedan como picos.
#ifndef SIZE
#define SIZE 0.19       // radio de la sombra, como parte del alto del dibujo
#endif
#ifndef ELEV
#define ELEV 4.5        // grados de la camara sobre el disco
#endif
#ifndef LOWEST
#define LOWEST 3.5      // grados: lo mas bajo que llega la camara (mas abajo queda adentro del gas)
#endif
#ifndef EXPOSURE
#define EXPOSURE 1.0
#endif
#ifndef STARS
#define STARS 0.35      // cuanto se ven las estrellas de atras (0: nada, como en el video)
#endif
#ifndef FAKE_FAIL
#define FAKE_FAIL 0     // segundos: hace de cuenta que fallo un comando (para verlo en --check-design)
#endif
#ifndef ICE
#define ICE float3(0.902, 0.941, 1.0)
#endif
#ifndef PERI
#define PERI float3(0.616, 0.718, 0.910)
#endif
#ifndef STEEL
#define STEEL float3(0.435, 0.525, 0.678)
#endif
#ifndef DEEP
#define DEEP float3(0.165, 0.2, 0.282)
#endif

#define RIN 1.95        // borde de adentro del disco, en radios del horizonte
#define ROUT 28.0
#define DIST 15.0       // de la camara al agujero
#define RING 2.598      // parametro de impacto del anillo de fotones (3 raiz de 3 / 2)
#define CENTER_Y 0.47   // donde queda el agujero, como parte del alto
#define CURVE 64        // muestras de la curva de luz
#define EVERY 0.25      // segundos entre muestras

// State[0]: cuanto giro el disco, luz de una falla, altura de la camara (grados), inclinacion (grados)
// State[1]: el maximo desde la ultima muestra, comandos vistos, muestras tomadas, pulso de uno que anduvo
// State[2], [3]: donde esta el dibujo y el tamaño de una celda
// State[4]: segundos desde la ultima muestra, segundos desde la ultima falla
// State[5..]: la curva de luz
// Antes de Etherm 0.12 no hay sonido: silencio.
#ifndef ETHERM_AUDIO
static const float4 Audio = 0, Beat = float4(0, 99, 0, 0);
#endif
// Solo escucha en la pestaña en la que estas, con esto en pantalla.
static float Hear;

// El splash empieza cada una de sus 40 filas con un bloque cuyo color dice que fila es (azul; rojo 0x1a para el
// splash ancho, 0x1b para el angosto). Con dos alcanza para saber donde esta todo y el tamaño de una celda,
// tambien si se corrio o en la vista chica de Settings. Nunca se ven: el overlay pinta el fondo encima.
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
// Pixeles por radio del horizonte.
float unit_() { return min(H.w * SIZE / RING, H.z / 12.5); }

float3 rotate_x(float3 p, float t) { float s = sin(t), c = cos(t); return float3(p.x, c * p.y - s * p.z, s * p.y + c * p.z); }
float2 rot2(float2 p, float t) { float s = sin(t), c = cos(t); return float2(c * p.x - s * p.y, s * p.x + c * p.y); }

// Cuanto brilla el disco ahora, para la curva de luz: su turbulencia y los graves (suave). Las fallas van aparte,
// como picos.
float flicker() {
    float t = Time * 0.55;
    float f = 0.4 + 0.22 * (fbm(float2(t, 3.7)) - 0.5) * 2 + 0.06 * (noise(float2(Time * 2.3, 9.1)) - 0.5);
    return f + 0.18 * (Audio.y * Hear);
}

[numthreads(256, 1, 1)] void update(uint mark_id : SV_GroupIndex) {
    scan_marks(mark_id, 256);
    if (mark_id != 0) return;
    float4 found;
    float2 size;
    locate(found, size);
    here(found, float4(size, found.z > 80 * size.x, 0));
    Next[2] = found;
    Next[3] = float4(size, Wide, 0);
    float4 a = Next[0], b = Next[1], c = Next[4];
    if (Frame == 0) { a = 0; b = float4(0, Shell.w, 0, 0); c = float4(0, 99, 0, 0); }

    bool busy = Shell.x > 0 && Shell.y > 0.3;
    bool ended = Shell.w != b.y && Frame > 0;
    bool failed = ended && Shell.z != 0;
    if (FAKE_FAIL > 0 && Time >= FAKE_FAIL && Time - Delta < FAKE_FAIL) failed = true;
    if (failed) { a.y = 1; c.y = 0; }
    if (ended && Shell.z == 0) b.w = 1;
    b.y = Shell.w;
    c.y += Delta;
    a.x += Delta * (2.2 + 2.4 * busy + 1.0 * (Audio.y * Hear));
    a.y *= exp(-Delta * 0.45);
    b.w *= exp(-Delta * 1.6);

    // La camara: baja al abrir, despues sube y baja despacio; el mouse cerca la empuja un poco.
    float4 h = H;
    float2 mid = h.xy + h.zw * float2(0.5, CENTER_Y);
    float near = exp(-Mouse.z * 0.5) * (h.z > 0);
    float2 m = clamp((Mouse.xy - mid) / max(h.zw, 1), -1, 1) * near;
    float intro = 1 - ease(Time / 4.0);
    float want = ELEV + 3.0 + 4.2 * sin(Time * 0.16) + 2.2 * sin(Time * 0.067 + 1.3) + 13 * intro - m.y * 22;
    // Nunca dentro del gas: con el mouse abajo bajaba a 1 grado o menos y la camara quedaba metida en el
    // disco, todo niebla y la sombra tapada.
    want = max(want, LOWEST);
    float lean = 5.5 * sin(Time * 0.12 + 0.4) + 2.5 * sin(Time * 0.047) + m.x * 12;
    float soft = Frame == 0 ? 1 : 1 - exp(-Delta * 2.5);
    a.z += (want - a.z) * soft;
    a.w += (lean - a.w) * soft;

    // La curva de luz: una muestra cada EVERY segundos, con el maximo de lo que paso entre medio.
    c.z += (flicker() - c.z) * (Frame == 0 ? 1 : 1 - exp(-Delta * 2.5));
    float now = saturate(c.z + 0.55 * a.y);
    b.x = max(b.x, now);
    c.x += Delta;
    if (Frame == 0) {
        [loop] for (uint i = 0; i < CURVE; i++) Next[5 + i] = float4(c.z + 0.05 * (noise(float2(i * 0.35, 5.5)) - 0.5), 0, 0, 0);
        b.z = CURVE;
    }
    [loop] for (uint k = 0; k < 4 && c.x >= EVERY; k++) {
        c.x -= EVERY;
        Next[5 + uint(b.z) % CURVE] = float4(b.x, 0, 0, 0);
        b.z += 1;
        b.x = now;
    }
    c.x = min(c.x, EVERY);
    Next[0] = a;
    Next[1] = b;
    Next[4] = c;
}

// El gas: cuanto hay en `p` (r su distancia al centro, hs el espesor ahi). Dos copias de la turbulencia que se
// turnan: adentro gira mas rapido que afuera, y una sola se enroscaria sin fin.
float gas(float3 p, float r, float hs) {
    float y = p.y / hs;
    float rad = smoothstep(RIN, RIN + 0.45, r) * pow(saturate(1 - r / ROUT), 1.4);
    float base = exp(-y * y) * rad;
    if (base < 0.004) return 0;
    float turn = State[0].x * 0.5, fast = 6.0 / (r * sqrt(r)), swirl = 0, thread = 0;
    [unroll] for (int i = 0; i < 2; i++) {
        float t = frac(turn / 7 + i * 0.5), w = 1 - abs(t * 2 - 1);
        float2 q = rot2(p.xz, -fast * (t - 0.5) * 7);
        // Nubes grandes, y estrias: cambian rapido con el radio y despacio a lo largo de la orbita.
        swirl += w * noise(float2(r * 1.6, i * 31 + y * 0.5) + q * 0.45);
        float n = noise(float2(r * 8.0, i * 57 - y * 0.7) + q * 0.6);
        thread += w * n;
    }
    thread = 1 - abs(thread * 2 - 1);
    float tex = 1 + (Audio.w * Hear) * 0.3;
    return base * (0.25 + 1.2 * swirl * swirl + 1.1 * pow(thread, 3) * tex);
}

// La luz propia del gas a la distancia r (sin el Doppler): blanca adentro, azul afuera.
float3 glow(float r) {
    float heat = RIN / r;
    float3 hue = lerp(float3(0.33, 0.43, 0.70), float3(0.58, 0.76, 1.0), saturate(heat * 2.0 - 0.45));
    // Afuera el gas tapa pero casi no brilla: arriba queda el cielo negro.
    return hue * (0.65 * smoothstep(17, 8, r) + 7.0 * pow(heat, 2.2));
}

// Estrellas de atras, muy pocas: `d` es hacia donde termino el rayo.
float stars(float3 d, float u) {
    float2 a = float2(atan2(d.x, d.z), asin(clamp(d.y, -1, 1))) * DIST * u / 6.0;
    float2 g = floor(a), at = frac(a) - 0.5 - 0.3 * (hash22(g) - 0.5);
    if (hash2(g + 41.3) > 0.06) return 0;
    float own = hash2(g + 7.7);
    return smoothstep(0.16, 0.0, length(at)) * (0.35 + 0.65 * own) * (0.8 + 0.2 * sin(Time * (1 + 2 * own) + own * 30));
}

// Sigue el rayo del pixel `s` (en radios del horizonte sobre el plano del agujero): devuelve la luz (rgb) y
// cuanto se ve de lo de atras (a).
float4 trace(float2 s, float u, float jitter, out float dark) {
    float el = State[0].z * PI / 180;
    float3 p = rotate_x(float3(0, 0, -DIST), el);
    float3 v = normalize(rotate_x(float3(s.x, -s.y, DIST), el));
    float3 L = cross(p, v);
    float h2 = dot(L, L), b = sqrt(h2);
    float3 col = 0;
    float T = 1;
    bool fell = false;

    // La falla: una onda de luz que sale del borde de adentro.
    float since = State[4].y, wave = RIN + 7.5 * since, waveOn = exp(-since * 0.45) * (since < 20);
    float boost = (1 + 0.55 * (Audio.y * Hear)) * EXPOSURE * (1 + 0.12 * State[0].y);

    // Hasta 320 pasos: un rayo casi de canto (la camara baja, o el mouse abajo) va rozando el gas, y con 150
    // se quedaba sin pasos antes de llegar a el y salia negro: una franja oscura a lo ancho del disco.
    [loop] for (int i = 0; i < 320; i++) {
        float r2 = dot(p, p), r = sqrt(r2);
        if (r < 1.0) { fell = true; break; }
        if (r > ROUT + 1 && dot(p, v) > 0) break;
        float hs = 0.055 + 0.027 * r, ay = abs(p.y);
        bool inside = ay < 2.6 * hs && r > RIN - 0.4 && r < ROUT;
        // Afuera: lo que falta hasta la capa de gas, sobre lo rapido que se acerca a ella (baja hacia el
        // plano, y la capa se ensancha 0.07 por radio). Antes era solo la distancia vertical: de canto, pasos
        // de 0.04 hasta agotarlos.
        float closing = -sign(p.y) * v.y + 0.0702 * abs(dot(p, v)) / r + 0.02;
        // Adentro: pasos mas largos en las capas de arriba, donde casi no hay gas.
        float thin = 1 + 1.5 * saturate(ay / hs - 1);
        float dt = inside ? clamp(hs * 0.42 * thin, 0.035, 0.75) : clamp((ay - 2.6 * hs + 0.04) / max(closing, 0.02), 0.04, 2.5);
        dt = min(dt, max(0.03, (r - 0.95) * 0.22));
        if (i == 0) dt *= 0.3 + jitter;
        // Leapfrog: medio empujon, el paso, el otro medio. Cerca de la esfera de fotones Euler se equivoca.
        v += -0.75 * h2 * p / (r2 * r2 * r) * dt;
        p += v * dt;
        float r2b = dot(p, p);
        v += -0.75 * h2 * p / (r2b * r2b * sqrt(r2b)) * dt;
        if (inside) {
            float rr = length(p);
            float g = gas(p, rr, 0.055 + 0.027 * rr);
            if (g > 0) {
                // Doppler: el gas que viene hacia la camara brilla mas y mas blanco.
                float3 orbit = float3(-p.z, 0, p.x) / max(rr, 1e-3);
                float beta = 0.62 * sqrt(0.5 / rr);
                float toward = dot(orbit, -normalize(v)) * beta;
                float dop = pow(saturate((1 + toward) / sqrt(1 - beta * beta)), 3.2);
                float3 e = glow(rr) * dop;
                e += float3(0.06, 0.08, 0.12) * saturate(toward * 3) * (RIN / rr);
                float w = (rr - wave) / 1.0;
                e *= 1 + 0.9 * exp(-w * w) * waveOn;
                float take = 1 - exp(-g * 4.0 * dt);
                col += T * take * e;
                T *= 1 - take;
                if (T < 0.015) break;
            }
        }
    }
    // El anillo de fotones: la luz que dio vueltas antes de salir. Finito y pegado a la sombra.
    float edge = (b - RING) * u;
    float ring = exp(-edge * edge / 1.2) * 1.9 + exp(-abs(edge) / 7.0) * 0.12 * (b > RING);
    ring *= 1 + 0.9 * (Beat.x * Hear) + 0.8 * State[1].w + 1.4 * State[0].y;
    col += ring * T * T * float3(0.86, 0.93, 1.0) * EXPOSURE;
    col *= boost;
    dark = fell ? T : 0;
    float sky = 0;
    if (!fell && STARS > 0) sky = stars(normalize(v), u) * STARS * T;
    return float4(col, sky);
}

// La curva de luz del panel, dentro de `at` (x, y, ancho, alto).
float4 curve(float2 px, float4 at) {
    float t = (px.x - at.x) / at.z, slide = State[4].x / EVERY;
    float f = t * (CURVE - 2) + slide;
    uint k = uint(f), total = uint(State[1].z);
    float v0 = State[5 + (total - CURVE + k) % CURVE].x, v1 = State[5 + (total - CURVE + k + 1) % CURVE].x;
    float v = lerp(v0, v1, smoothstep(0, 1, frac(f)));
    float pad = 2 * Scale, y = at.y + pad + (at.w - 2 * pad) * (1 - v);
    // El grosor de la linea sigue la pendiente, para que no se corte.
    float slope = abs(v1 - v0) * (at.w - 2 * pad) / max(at.z / (CURVE - 2), 1);
    float d = abs(px.y - y) / (1 + slope * 0.5);
    float line_ = smoothstep(1.3 * Scale, 0.3 * Scale, d);
    float fill = px.y > y ? 0.16 * (1 - (px.y - y) / max(at.y + at.w - y, 1)) : 0;
    float fade = smoothstep(0, 0.12, t) * (1 - 0.0 * t);
    // La base, una linea punteada.
    float base = abs(px.y - (at.y + at.w - pad)) < 0.6 * Scale && frac(px.x / (4 * Scale)) < 0.5 ? 0.35 : 0;
    float3 c = lerp(STEEL, ICE, saturate(v * 1.4 - 0.2));
    float a = max(line_, fill) * fade;
    // La punta, lo de ahora.
    float2 tip = float2(at.x + at.z, y);
    float dot_ = smoothstep(2.6 * Scale, 1.6 * Scale, length(px - float2(at.x + at.z - 2 * Scale, at.y + pad + (at.w - 2 * pad) * (1 - State[5 + (total - 1) % CURVE].x))));
    if (dot_ > 0) return float4(ICE, dot_);
    return a > base ? float4(c, a) : float4(DEEP * 1.6, base);
}

float4 overlay(float2 px) {
    here(State[2], State[3]);
    float4 h = H;
    if (h.z == 0 || px.y < Grid.y || px.y >= Grid.w) return term(px);
    // La curva de luz, en el panel.
    float4 lc = float4(h.x + (Wide ? 112 : 70) * Cell.x, h.y + 28 * Cell.y, 44 * Cell.x, 3 * Cell.y);
    if (all(px >= lc.xy) && all(px < lc.xy + lc.zw)) return over(curve(px, lc), term(px));
    if (any(px < h.xy) || any(px >= h.xy + h.zw)) return term(px);

    float4 under = px.x < h.x + Cell.x ? term(float2(h.x + 2.5 * Cell.x, px.y)) : term(px);
    float u = unit_();
    float2 mid = h.xy + h.zw * float2(0.5, CENTER_Y);
    float2 q = rot2(px - mid, State[0].w * PI / 180);
    float jitter = frac(52.9829189 * frac(dot(floor(px), float2(0.06711056, 0.00583715))));
    float dark;
    float4 light = trace(q / u, u, jitter, dark);

    // Los bordes se pierden en el fondo de la terminal.
    float2 e = min(px - h.xy, h.xy + h.zw - px);
    float rim = smoothstep(0, 0.12 * h.z, e.x) * smoothstep(0, 0.06 * h.w, e.y);
    float2 o = (px - mid) / min(h.zw * float2(0.5, 0.56), u * float2(6.9, 6.3));
    rim *= 1 - smoothstep(0.55, 1.0, length(o));
    float open = ease(Time / 1.6);
    float3 c = 1 - exp(-light.rgb * 0.85);
    c = pow(c, 1.08);
    // Un poco mas de azul en los medios tonos, como en el video.
    c = saturate(lerp(dot(c, float3(0.3, 0.55, 0.15)), c, 1.25));
    c *= rim * open;
    float3 base = under.rgb * (1 - 0.75 * dark * rim);
    // Pantalla: la luz suma sin pasarse de blanco.
    float3 outc = 1 - (1 - base) * (1 - c);
    outc = lerp(outc, ICE, light.a * rim * open);
    // Un poco de ruido para que los degradados no hagan escalones.
    outc += (jitter - 0.5) / 255;
    return float4(outc, under.a);
}
