// Skyship HD. An old three-masted frigate, refitted to sail the air, flies at dusk among floating islands,
// high over a harbour city. We ride just behind her, off the starboard quarter, looking past the bow to where
// she is going. The ship is a real model ("Russian archipelago frigate Svjatoi Nikolai" by the Finnish
// Heritage Agency, on Sketchfab, CC BY 4.0): rendered in Blender with the light of this sunset to nine frames
// from that angle, each a little more turned, plus a sheet with which way each bit faces and what it is (sail,
// lit window, hull). The shader lights it again live: the sails breathe and a sheen of light runs over them,
// the gunports flicker, a lift glow burns under the keel and a vapour trail streams back from the stern.
//
// Everything else is drawn here, in light that adds up (then a filmic curve): a dusk sky with the sun just
// above the horizon, high cirrus, a bank of cumulus lit from below, islands of rock torn from the ground that
// hang in the air at three distances (grass and trees on top, stones hanging under them, waterfalls that come
// apart into mist), and far below the city in five layers, each further one paler in the haze, with thousands
// of windows and the mist of the streets. Wisps of cloud pass in front of the ship.
//
// It answers: the mouse turns the ship (it banks into the turn) and nudges the camera; a key makes the sails
// flare and the engine burn; a command that ends well sends up a signal flare from the stern, one that fails
// brings lightning out of the clouds and a gust that rolls the ship. While a command runs the ship goes
// faster. With music the windows twinkle with the treble and the lift glow breathes with the bass.
//
// In the log at the right the shader writes the altitude, the speed and a heading tape.
#ifndef SPEED
#define SPEED 1         // of the city going by
#endif
#ifndef FRAME
#define FRAME float2(640, 480)      // a frame of the sheets, in px
#endif
#ifndef COUNT
#define COUNT 9         // frames: from the most side-on to the most turned toward us
#endif
#ifndef PER_ROW
#define PER_ROW 3       // frames in each row of the sheets
#endif
#ifndef SHIP_H
#define SHIP_H 0.9      // how tall a frame is drawn, as part of the height of the picture
#endif
#ifndef SHIP_AT
#define SHIP_AT float2(0.47, 0.5)   // the middle of the frame, as part of the width and the height
#endif
#ifndef STERN
#define STERN float4(20, 356, 72, 360)      // the stern in the first and the last frame (px of the frame)
#define STERN_M float2(40, 356)             // and in the middle one
#define KEEL float4(380, 457, 422, 460)     // the lowest point of the hull
#define KEEL_M float2(412, 458)
#define BOW float4(500, 200, 520, 220)      // the point of the bow
#define BOW_M float2(510, 210)
#endif
#ifndef EXPOSURE
#define EXPOSURE 1.0
#endif
#ifndef ABYSS
#define ABYSS float3(0.055, 0.043, 0.118)
#define DEEP float3(0.110, 0.094, 0.251)
#define VIOLET float3(0.227, 0.165, 0.388)
#define PLUM float3(0.431, 0.231, 0.443)
#define ROSE float3(0.851, 0.396, 0.498)
#define AMBER float3(0.961, 0.639, 0.361)
#define GOLD float3(1.000, 0.831, 0.498)
#define CREAM float3(1.000, 0.953, 0.839)
#define TEAL float3(0.435, 0.851, 0.804)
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
// size of a cell, also after it scrolled. They are never seen: the overlay paints over them.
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

// State[0], [1]: where the picture is and a cell. [2]: heading (-1..1, smoothed), the camera up/down, how far
// the ship went, how fast it turns. [3]: the speed.
[numthreads(256, 1, 1)] void update(uint mark_id : SV_GroupIndex) {
    scan_marks(mark_id, 256);
    if (mark_id != 0) return;
    float4 found;
    float2 size;
    locate(found, size);
    Next[0] = found;
    Next[1] = float4(size, found.z > 80 * size.x, 0);

    float4 s = Next[2], v = Next[3];        // lo de la vuelta anterior (State es para los pixeles)
    bool first = v.y == 0;      // todo empieza en 0
    if (first) { s = 0; v = float4(1, 1, 0, 0); }
    // El rumbo: hacia el mouse si se movio hace poco y esta sobre el dibujo; si no, un piloto que pasea.
    float t = max(Time, 0);
    float auto_ = 0.55 * sin(t * 0.071) + 0.3 * sin(t * 0.193 + 1.7);
    float2 want = float2(auto_, 0.25 * sin(t * 0.05));
    if (found.z > 0) {
        float2 mid = found.xy + found.zw * float2(0.5, 0.45);
        float near = exp(-max(Mouse.z - 2, 0) * 0.35) * (Mouse.z < 30);
        float2 m = clamp((Mouse.xy - mid) / (found.zw * float2(0.42, 0.5)), -1, 1);
        bool inside = all(Mouse.xy >= found.xy - found.zw * 0.1) && all(Mouse.xy <= found.xy + found.zw * 1.1);
        want = lerp(want, m, near * inside * any(Mouse.xy > 0));
    }
    float k = first ? 1 : 1 - exp(-Delta * 0.9);
    float before = s.x;
    s.x += (want.x - s.x) * k;
    s.y += (want.y - s.y) * (first ? 1 : 1 - exp(-Delta * 1.4));
    s.w = lerp(s.w, (s.x - before) / max(Delta, 1e-3), first ? 1 : 1 - exp(-Delta * 3));
    // La velocidad: mas rapido con un comando corriendo o tecleando.
    bool busy = Shell.x > 0;
    float fast = 1 + 0.9 * busy + 0.5 * exp(-KeyTime * 1.5) * (KeyTime < 6);
    v.x += (fast - v.x) * (first ? 1 : 1 - exp(-Delta * 0.8));
    s.z += Delta * v.x * SPEED;
    if (s.z > 4000) s.z -= 4000;
    Next[2] = s;
    Next[3] = v;
}

// ---------------------------------------------------------------------------------------------------------
// The scene, in units of the height of the picture: x from 0 to Aspect, y from 0 (top) to 1 (bottom).
static float Aspect;    // width / height
static float Rows;      // pixels in the height
static float2 Px;       // this pixel, from the corner of the picture
static float T;         // seconds, never negative
static float2 Cam;      // the camera, nudged by the mouse (-1..1)
static float Dist;      // how far the ship went
static float Heading;   // -1..1
static float Flare;     // keys, a command running
static float Flash;     // lightning (0..)
static float2 Bolt;     // where it struck: x, and how far into it
static float4 Sh;       // Shell (or a pretend one, to look at it)
static float Speed;     // 1 cruising, more with a command running
static float Burst;     // the light of a signal flare

static const float HORIZON = 0.705;
static float2 SunP;     // the sun
static const float3 SUN = float3(1.0, 0.52, 0.22);

float dith() { return bayer(Px); }

float3 aces(float3 x) { return saturate((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14)); }

// How far from the sun, sideways, as 0 (far) to 1 (under it).
float sunward(float x) { return exp(-abs(x - SunP.x) * 1.5); }

// The haze at the horizon: warm by the sun, dusky violet away from it.
float3 haze_color(float x) {
    float s = sunward(x);
    return lerp(float3(0.10, 0.05, 0.10), float3(0.85, 0.36, 0.13), s * s);
}

float3 sky(float2 p) {
    float h = saturate(p.y / HORIZON);
    float3 c = lerp(float3(0.004, 0.008, 0.030), float3(0.020, 0.026, 0.075), smoothstep(0.0, 0.55, h));
    c = lerp(c, float3(0.10, 0.045, 0.10), smoothstep(0.5, 0.88, h));
    c = lerp(c, haze_color(p.x) * 1.1, smoothstep(0.8, 1.0, h));
    float2 d = (p - SunP) * float2(1, 1.6);
    float r = length(d);
    // La luz alrededor del sol (Mie): un nucleo y un halo ancho, aplastado contra el horizonte.
    c += SUN * (1.4 * exp(-r * 14) + 0.30 * exp(-r * 3.2)) * (0.35 + 0.65 * h * h);
    // El sol, apenas tapado por la bruma del horizonte.
    float disc = smoothstep(0.024, 0.021, length(p - SunP));
    c += float3(6, 3.2, 1.3) * disc * smoothstep(HORIZON + 0.005, HORIZON - 0.02, p.y);
    // Rayos: el sol pasa entre las nubes del horizonte.
    if (p.y < SunP.y) {
        float a = atan2(p.y - SunP.y, p.x - SunP.x);
        float rays = noise(float2(a * 14, T * 0.04)) * noise(float2(a * 31 + 3, T * 0.07));
        c += SUN * rays * 0.22 * exp(-r * 2.6) * smoothstep(0.03, 0.15, r);
    }
    // Estrellas, solo donde el cielo es oscuro.
    float2 g = floor(Px / 2);
    float st = hash2(g + 3.1);
    if (st < 0.004) {
        float tw = 0.55 + 0.45 * sin(T * (1 + 3 * hash2(g + 7.7)) + st * 900);
        c += float3(0.8, 0.85, 1.0) * tw * (0.3 + hash2(g + 1.9)) * pow(saturate(1 - h * 1.4), 2) * 0.5;
    }
    return c;
}

// High cirrus: thin streaks, lit pink and gold from below.
float3 cirrus(float2 p, float3 c) {
    float band = smoothstep(0.05, 0.2, p.y) * smoothstep(0.52, 0.32, p.y);
    if (band <= 0) return c;
    float2 q = float2((p.x + Cam.x * 0.008 + Dist * 0.0006) * 1.4 + p.y * 1.2, p.y * 13);
    float d = fbm(q + float2(T * 0.005, 0));
    d = smoothstep(0.52, 0.9, d * (0.7 + 0.6 * noise(q * float2(0.5, 0.15) + 9))) * band;
    float s = sunward(p.x);
    float3 lit = lerp(float3(0.20, 0.07, 0.12), float3(1.0, 0.45, 0.22), s) * (0.4 + 0.8 * smoothstep(0.15, 0.5, p.y));
    return lerp(c, lit, d * 0.6);
}

// The bank of cumulus over the horizon: tops lit by the low sun, undersides in violet shade.
float3 cumulus(float2 p, float3 c) {
    if (p.y < 0.5 || p.y > HORIZON + 0.01) return c;
    float x = p.x + Dist * 0.002 + Cam.x * 0.02;
    float top = 0.60 - 0.06 * fbm(float2(x * 2.6, 1.3)) - 0.025 * noise(float2(x * 13, 5.1)) + 0.04 * (1 - sunward(p.x));
    float into = p.y - top;
    if (into < -0.012) return c;
    float puff = noise(float2(x * 24, p.y * 30 - T * 0.02)) * 0.6 + noise(float2(x * 9, p.y * 12)) * 0.4;
    float dens = smoothstep(-0.006, 0.02, into + 0.018 * (puff - 0.5));
    float s = sunward(p.x);
    // El borde de arriba, del lado del sol, se enciende; adentro, sombra.
    float rim = exp(-max(into, 0) * 55) * (0.5 + 0.5 * puff);
    float3 shade = float3(0.035, 0.022, 0.05) + float3(0.10, 0.04, 0.035) * puff;
    float3 lit = lerp(float3(0.30, 0.11, 0.14), float3(1.5, 0.62, 0.24), s * s);
    float3 cc = lerp(shade, lit, rim);
    cc = lerp(cc, haze_color(p.x) * 0.9, smoothstep(0.02, 0.1, into));
    // El relampago la ilumina desde adentro.
    cc += float3(0.6, 0.7, 1.0) * Flash * 2.2 * exp(-abs(p.x - Bolt.x) * 5) * (0.4 + puff);
    return lerp(c, cc, dens);
}

// ---------------------------------------------------------------------------------------------------------
// The city. Layer k (0 the furthest): where its streets are, how big its buildings, how fast it goes by, how
// much the camera moves it, and how much haze is in front of it.
static const float CB[5] = { 0.722, 0.745, 0.79, 0.865, 0.99 };
static const float CS[5] = { 0.20, 0.32, 0.5, 0.78, 1.15 };
static const float CV[5] = { 0.0012, 0.0024, 0.0045, 0.0085, 0.016 };
static const float CP[5] = { 0.004, 0.008, 0.016, 0.03, 0.055 };
static const float CH[5] = { 0.5, 0.3, 0.12, 0.05, 0.02 };

// One building of a row: whether x is inside it (lx: from its left side), how wide, where its top is, its kind.
float3 building(float x, float slot, float salt, float sc, float base, out float lx, out float wide, out float id) {
    float i = floor(x / slot), f = x - i * slot;
    float h1 = hash2(float2(i, salt)), h2 = hash2(float2(i, salt + 1)), h3 = hash2(float2(i, salt + 2)), h4 = hash2(float2(i, salt + 3));
    wide = slot * (0.55 + 0.42 * h1);
    float ox = (slot - wide) * h2;
    lx = f - ox;
    id = i + salt * 1000;
    float tall = sc * (0.03 + 0.10 * pow(h3, 2.2) + (h4 > 0.93 ? 0.08 : 0));
    return float3(lx >= 0 && lx <= wide, base - tall, h4);
}

// The windows of a facade: how much light, and its color.
float3 windows(float lx, float wide, float up, float id, float sc, float k) {
    float cw = 0.0058 * sc, ch = 0.0085 * sc;            // una ventana y su piso
    float across = floor(wide / cw - 0.6);
    float2 c = float2(lx / cw - (wide / cw - across) * 0.5, up / ch);
    float2 g = floor(c), o = c - g;
    if (g.x < 0 || g.x >= across || g.y < 1) return 0;
    // Prendidas: cada una cambia de vez en cuando; pisos enteros a oscuras o encendidos.
    float hh = hash2(g + id * 1.37);
    float on = hash2(g * 1.91 + id + floor(T * 0.04 + hh * 40));
    float row = hash2(float2(g.y, id * 3.3));
    float lit = on < (row < 0.3 ? 0.03 : row > 0.92 ? 0.8 : k > 3 ? 0.26 : 0.17) + 0.2 * (Audio.w * Hear) * Audio.z ? 1 : 0;
    float tone = hash2(float2(id, 5.5));         // cada edificio tiene su luz
    float3 tint = tone < 0.55 ? float3(1.0, 0.58, 0.26) : tone < 0.85 ? float3(1.0, 0.8, 0.52) : float3(0.6, 0.76, 1.0);
    float bright = (0.35 + 1.1 * hh * hh) * (1 + 0.5 * (Audio.z * Hear) * (hh > 0.7));
    // La ventana es un rectangulo; si es chica en pantalla, solo su luz promedio.
    float cell = cw * Rows;
    float inside;
    if (cell < 3) inside = 0.14;
    else {
        float2 e = float2(1 / (Rows * cw), 1 / (Rows * ch));
        inside = saturate((min(o.x - 0.22, 0.78 - o.x)) / e.x + 0.5) * saturate((min(o.y - 0.25, 0.82 - o.y)) / e.y + 0.5);
    }
    return tint * lit * bright * inside * (0.55 + 0.3 * k);
}

// A layer of the city over `c`: buildings, their windows, their roofs, and the haze in front.
float3 city(float2 p, int k, float3 c) {
    float sc = CS[k], base = CB[k];
    if (p.y < base - sc * 0.26) return c;
    float x = p.x + Dist * CV[k] * 2.5 + Cam.x * CP[k] + k * 37.17;
    float y = p.y + Cam.y * CP[k] * 0.4;
    float px = 1 / Rows;
    float3 got = 0;
    float cover = 0;
    // Dos filas de edificios en la misma capa: la de atras mas alta y angosta.
    [unroll] for (int r = 0; r < 2; r++) {
        float slot = (r == 0 ? 0.055 : 0.075) * sc;
        float lx, wide, id;
        float3 b = building(x + r * slot * 0.43, slot, k * 7 + r * 3 + 1, sc * (r == 0 ? 1.15 : 0.8), base, lx, wide, id);
        if (b.x == 0) continue;
        float top = b.y, kind = b.z;
        float up = y - top;
        if (up < 0) {
            // El techo: un escalon angosto, o una antena en los mas altos.
            bool roof = (kind < 0.3 && up > -wide * 0.35 && abs(lx / wide - 0.5) < 0.28) ||
                        (kind > 0.8 && abs(lx - wide * 0.5) < px * 0.6 * max(1, sc) && up > -wide * 1.1);
            if (!roof) continue;
        }
        float a = saturate(min(lx, wide - lx) / px + 0.5);
        if (a <= cover) continue;
        // La fachada: casi negra; algunas de vidrio reflejan el cielo; abajo la luz de la calle.
        float glass = hash2(float2(id, 1)) > 0.7;
        float3 wall = float3(0.006, 0.006, 0.012) + glass * haze_color(p.x) * 0.06 * saturate(1 - up / (sc * 0.15));
        wall += float3(0.05, 0.02, 0.01) * exp(-abs(y - base) / (sc * 0.03));
        float3 lights = up > 0 ? windows(lx, wide, up, id, sc, k) : 0;
        // Contraluz: el borde de arriba y el del lado del sol.
        float sx = sunward(p.x);
        wall += SUN * (smoothstep(1.5 * px, 0, wide - lx) + smoothstep(1.5 * px, 0, abs(up))) * sx * sx * 0.5 * (1 - k * 0.15);
        // La luz roja de los mas altos.
        if (kind > 0.8 && up < -wide * 1.05 && up > -wide * 1.1 - px * 2.5) lights += float3(3, 0.12, 0.05) * (sin(T * 2.4 + id) > 0.2);
        got = wall + lights;
        cover = a;
    }
    // La bruma de la distancia y la de las calles, que sube iluminada desde abajo.
    float3 hcol = haze_color(p.x);
    float3 lit = lerp(got, hcol * (k == 0 ? 0.45 : 0.3), CH[k]);
    // Entre los edificios, la luz de las calles de esta capa sube por la bruma.
    float street = exp(-abs(base - y) / (sc * 0.018));
    c += float3(0.22, 0.085, 0.03) * street * (0.5 + 0.5 * noise(float2(x * 14, 3.3 * k))) * (0.12 + 0.06 * k) * (k > 0);
    c = lerp(c, lit, cover);
    return c;
}

// The bay: between the buildings, still water that holds the sunset and a path of glitter under the sun.
float3 water(float2 p, float3 c) {
    if (p.y < CB[0] - 0.002) return c;
    float below = p.y - CB[0];
    float s = sunward(p.x);
    // Lo que refleja: el horizonte, mas oscuro hacia aca.
    float3 w = haze_color(p.x) * (0.3 - 0.25 * saturate(below * 8)) + float3(0.006, 0.006, 0.014);
    // El camino de brillos bajo el sol: olas chicas que se mueven.
    float x = (p.x - SunP.x) * (6 + below * 40);
    float path = exp(-x * x * 0.6);
    float rip = pow(noise(float2(p.x * 140, below * 900 - T * 1.5)), 6) * 9;
    w += SUN * path * (0.25 + rip) * (0.8 - saturate(below * 5)) * 1.2;
    return lerp(c, w, smoothstep(-0.002, 0.002, below));
}

// Low mist over the streets, between the far and the near city, lit from below.
float3 mist(float2 p, float3 c) {
    float band = smoothstep(0.73, 0.8, p.y) * smoothstep(0.98, 0.86, p.y);
    if (band <= 0) return c;
    float x = p.x + Dist * 0.02 + Cam.x * 0.02;
    float d = fbm(float2(x * 3 + T * 0.01, p.y * 14));
    return lerp(c, float3(0.12, 0.06, 0.06) + haze_color(p.x) * 0.2, smoothstep(0.55, 0.85, d) * band * 0.25);
}

// ---------------------------------------------------------------------------------------------------------
// Floating islands: rock torn from the ground that hangs in the air, at three distances (0 the furthest): how
// high, how big, how fast they go by as the ship flies, how much the camera moves them, how much haze.
static const float IY[3] = { 0.6, 0.38, 0.16 };
static const float IS[3] = { 0.09, 0.2, 0.34 };
static const float IV[3] = { 0.0035, 0.009, 0.022 };
static const float IP[3] = { 0.01, 0.03, 0.07 };
static const float IH[3] = { 0.55, 0.25, 0.05 };

// One island over `c`. In its own units (its size): u across, v down from the lip of the top.
float3 island(float2 p, int k, float3 c) {
    float s = IS[k], slot = s * 2.7;
    float x = p.x + Dist * IV[k] + Cam.x * IP[k] + k * 11.3;
    float i = floor(x / slot);
    float h1 = hash2(float2(i, k + 0.5)), h2 = hash2(float2(i, k + 7.1)), h3 = hash2(float2(i, k + 3.3));
    if (h3 < 0.22) return c;                            // un hueco en el cielo
    float sz = s * (0.65 + 0.5 * h1);
    float cx = (i + 0.5 + (h2 - 0.5) * 0.45) * slot;
    float cy = IY[k] + (h3 - 0.6) * s * 0.7 + s * 0.02 * sin(T * 0.3 + i) - Cam.y * IP[k] * 0.4;
    float2 o = float2(x - cx, p.y - cy) / sz;
    if (abs(o.x) > 0.75 || o.y < -0.3 || o.y > 1.9) return c;
    float px = 1 / (Rows * sz);                         // un pixel, en unidades de la isla
    float w = 0.55 + 0.06 * (noise(float2(i * 3.7, k)) - 0.5);
    float D = 0.55 + 0.3 * h2;                          // que tan hondo cuelga la roca
    // Arriba: un lomo de pasto con arboles; abajo: un cono de roca mellado, torcido hacia un lado.
    float ru = saturate(1 - pow(o.x / w, 2));
    float trees = 0.06 * pow(noise(float2(o.x * 14 + i * 5, k)), 3) * (abs(o.x) < w * 0.85) + 0.012 * noise(float2(o.x * 60, i));
    float top = -(0.06 * sqrt(ru) + trees * sqrt(ru));
    float u0 = (h1 - 0.5) * 0.25 * o.y;
    float jag = 0.09 * (noise(float2(o.y * 7, i + k * 9)) - 0.5) + 0.045 * (noise(float2(o.y * 23, i * 1.3)) - 0.5);
    float hw = w * pow(saturate(1 - o.y / D), 0.75) + jag * saturate(o.y * 6);
    float body = o.y < 0 ? min(w - abs(o.x), o.y - top) : min(hw - abs(o.x - u0), D - o.y);
    // Piedras que cuelgan sueltas debajo, meciendose.
    float2 st = float2((h2 - 0.5) * 0.7, D * 0.95 + 0.04 * sin(T * 0.4 + i * 2)) ;
    float2 so = (o - st) / float2(0.08, 0.11);
    float stone = (1 - length(so) + 0.25 * (noise(so * 3 + i) - 0.5)) * 0.08;
    float2 st2 = float2(-(h2 - 0.5) * 0.9 + 0.12, D * 0.7 + 0.03 * sin(T * 0.5 + i));
    float2 so2 = (o - st2) / float2(0.045, 0.06);
    stone = max(stone, (1 - length(so2)) * 0.045);
    float d = max(body, stone);
    float a = saturate(d / px + 0.5);
    float sx = sunward(p.x);
    float3 got = c;
    if (a > 0) {
        // La roca: casi una silueta contra el ocaso, con grietas que bajan; la cara del sol se entibia y su
        // borde se enciende; abajo, la luz de la ciudad.
        float crack = noise(float2(o.x * 11 + i, o.y * 2.2)) * 0.65 + noise(float2(o.x * 34, o.y * 9 + i)) * 0.35;
        float3 rock = float3(0.016, 0.011, 0.02) * (0.4 + 1.2 * crack);
        float toSun = SunP.x > p.x ? 1 : -1;
        float edge = o.y < 0 ? w - o.x * toSun : hw - (o.x - u0) * toSun;
        float face = saturate((o.y < 0 ? o.x : o.x - u0) * toSun / max(o.y < 0 ? w : hw, 0.05) * 0.5 + 0.5);
        rock += SUN * (0.05 * face * face * crack + exp(-max(edge, 0) * 35) * 0.55) * (0.2 + 0.8 * sx);
        rock += float3(0.05, 0.02, 0.012) * saturate(o.y / D) * (0.5 + crack);
        // El pasto y la tierra de arriba; los arboles con su borde de sol.
        float soil = o.y - top;
        if (o.y < 0.06 && body >= stone) {
            float3 grass = float3(0.016, 0.03, 0.012) * (0.6 + 0.8 * noise(float2(o.x * 30, o.y * 30)));
            grass += float3(0.5, 0.33, 0.09) * exp(-soil * 45) * (0.3 + 0.7 * sx);
            grass += float3(0.4, 0.25, 0.07) * saturate(o.x * toSun / w) * sx * 0.25;
            rock = lerp(rock, grass, smoothstep(0.06, 0.02, o.y));
        }
        // El relampago la alumbra del lado del rayo.
        rock += float3(0.5, 0.6, 1.0) * Flash * 0.12 * saturate(0.5 + 0.5 * sign(Bolt.x - p.x) * o.x / w);
        got = lerp(c, rock, a);
    }
    // La cascada: cae por el borde, se abre y se deshace en bruma. Solo en las cercanas.
    if (k > 0 && h1 > 0.35) {
        float side = h2 > 0.5 ? 1 : -1;
        float wx = side * (w * 0.72) + side * 0.06 * saturate(o.y + 0.02);
        float fall = o.y + 0.02;
        float ww = 0.012 + 0.03 * saturate(fall);
        float off = (o.x - wx) / ww;
        if (fall > 0 && fall < 1.6 && abs(off) < 1.6) {
            float streak = noise(float2(off * 3 + i, fall * 9 - T * 2.2)) * 0.6 + noise(float2(off * 7, fall * 21 - T * 3.4)) * 0.4;
            float dens = exp(-off * off * 1.5) * smoothstep(1.6, 0.4, fall) * (0.35 + 0.8 * streak);
            // Delante de la roca la cascada se ve; detras de la roca, no.
            dens *= o.y < 0 ? 1 : (abs(o.x - u0) > hw ? 1 : 0.85);
            float3 water = lerp(float3(0.16, 0.15, 0.22), float3(1.1, 0.62, 0.32) * (0.4 + 0.6 * sx), 0.35 + 0.4 * streak);
            got = lerp(got, water, saturate(dens) * 0.75);
            // La bruma donde se deshace.
            float m = exp(-pow((fall - 1.1) * 3, 2)) * exp(-off * off * 0.15) * (0.5 + 0.5 * noise(float2(off + T * 0.2, fall * 4)));
            got = lerp(got, float3(0.3, 0.2, 0.25) + haze_color(p.x) * 0.3, m * 0.35);
        }
    }
    // La bruma de la distancia.
    return lerp(got, lerp(c, haze_color(p.x) * 0.45, 0.25), IH[k]);
}

// ---------------------------------------------------------------------------------------------------------
// The ship. The sheets: 0 its color (straight alpha), 1 its normals and what each bit is.
static float2 ShipC;    // the middle of the frame on screen, px from the corner of the picture
static float ShipZ;     // screen px per px of the sheet
static float Roll;
static uint F0, F1;     // the two frames to mix
static float FW;        // how much of the second

float2 to_frame(float2 px) {
    float s = sin(-Roll), c = cos(-Roll);
    float2 d = px - ShipC;
    d = float2(c * d.x - s * d.y, s * d.x + c * d.y);
    return d / ShipZ + FRAME * 0.5;
}
float2 to_screen(float2 q) {
    float s = sin(Roll), c = cos(Roll);
    float2 d = (q - FRAME * 0.5) * ShipZ;
    return ShipC + float2(c * d.x - s * d.y, s * d.x + c * d.y);
}
// Un punto del barco en el cuadro de ahora: pasa por el del primero, el del medio y el del ultimo.
float2 meta_mix(float4 ends, float2 mid) {
    float t = (F0 + FW) / max(COUNT - 1, 1);
    return ends.xy * (1 - t) * (1 - 2 * t) + mid * 4 * t * (1 - t) + ends.zw * t * (2 * t - 1);
}

float4 tap_c(uint f, float2 i) {
    if (any(i < 0) || any(i >= FRAME)) return 0;
    float4 v = image_at(0, i + float2(f % uint(PER_ROW), f / uint(PER_ROW)) * FRAME);
    return float4(v.rgb * v.a, v.a);
}
float4 tap_a(uint f, float2 i) {
    if (any(i < 0) || any(i >= FRAME)) return float4(0.5, 0.5, 0, 0);
    return image_at(1, i + float2(f % uint(PER_ROW), f / uint(PER_ROW)) * FRAME);
}
// Bilineal: color premultiplicado; la normal mezclada; que es cada cosa, del mas cercano.
float4 ship_color(uint f, float2 q) {
    q -= 0.5;
    float2 i = floor(q), t = q - i;
    return lerp(lerp(tap_c(f, i), tap_c(f, i + float2(1, 0)), t.x), lerp(tap_c(f, i + float2(0, 1)), tap_c(f, i + 1), t.x), t.y);
}
float2 ship_normal(uint f, float2 q) {
    q -= 0.5;
    float2 i = floor(q), t = q - i;
    float4 n = lerp(lerp(tap_a(f, i), tap_a(f, i + float2(1, 0)), t.x), lerp(tap_a(f, i + float2(0, 1)), tap_a(f, i + 1), t.x), t.y);
    return n.rg * 2 - 1;
}
uint ship_kind(uint f, float2 q) { return uint(round(tap_a(f, floor(q)).b * 255)); }

// The line of the ship on screen: from the stern toward the bow, and across it (down, under the keel).
static float2 Axis, Across;

// The vapour trail from the stern, and the glow of the engine. It streams back toward us and opens as it comes.
float3 trail(float2 px, float3 c) {
    float2 st = to_screen(meta_mix(STERN, STERN_M));
    float2 o = (px - st) / Rows;        // en unidades del alto
    float back = -dot(o, Axis), side = -dot(o, Across);     // side: hacia arriba de la estela
    if (back > -0.02 && back < 0.9) {
        // Se abre rapido (viene hacia aca), ondula con el viento y se tuerce con el giro.
        float mid = 0.012 * sin(back * 5 - T * 0.7) * back + 0.05 * Heading * back * back - 0.35 * back * back;
        float w = 0.006 + back * 0.1;
        float across = (side - mid) / w;
        float flow = back * 6 - T * 0.55 * Speed;
        float n = fbm(float2(flow, across * 0.9 + T * 0.1)) * 0.75 + 0.25 * noise(float2(flow * 3.1, across * 2.5));
        float body = exp(-across * across * 1.2) * smoothstep(0.9, 0.2, back) * smoothstep(0.0, 0.04, back);
        float dens = smoothstep(0.25, 0.75, body * (0.35 + 0.9 * n)) * (0.6 + 0.4 * Flare);
        // Arriba la toca el sol; abajo queda en sombra violeta.
        float3 col = lerp(float3(0.07, 0.04, 0.08), float3(0.9, 0.42, 0.22) * (0.5 + 0.6 * sunward(px.x / Rows)), saturate(0.55 + across * 0.35));
        c = lerp(c, col, dens * 0.7);
    }
    // El motor: un nucleo calido y chico, con su halo.
    float r = length(o + Axis * 0.004);
    float pulse = 0.85 + 0.15 * sin(T * 7.3) * sin(T * 3.1) + 0.8 * Flare + 0.4 * (Beat.x * Hear);
    c += float3(1.0, 0.6, 0.28) * (0.6 * exp(-r * 220) + 0.06 * exp(-r * 30)) * pulse;
    return c;
}

// The lift glow under the keel: light that holds the ship up, falling into the haze.
float3 lift(float2 px, float3 c) {
    float2 kl = to_screen(meta_mix(KEEL, KEEL_M));
    float2 st = to_screen(meta_mix(STERN, STERN_M)), bw = to_screen(meta_mix(BOW, BOW_M));
    float len = max(length(bw - st), 1) * 0.55;
    float2 d = px - lerp(kl, (st + bw) * 0.5, 0.35) - Across * Rows * 0.012;
    float2 o = float2(dot(d, Axis) / len, dot(d, Across) / Rows);
    float breathe = 0.8 + 0.2 * sin(T * 1.3) + 0.35 * (Audio.y * Hear) + 0.3 * Flare;
    float glow = exp(-o.x * o.x * 4 - o.y * o.y * 900) * (o.y > -0.01 ? 1 : 0.4);
    // Columnas de luz que caen, despacio.
    float shafts = pow(noise(float2(o.x * 22, T * 0.35)), 3) * exp(-o.x * o.x * 5) * smoothstep(0, 0.02, o.y) * exp(-o.y * 8);
    return c + float3(1.0, 0.68, 0.38) * (glow * 0.3 + shafts * 0.22) * breathe;
}

float3 ship(float2 px, float3 c) {
    float2 q = to_frame(px);
    if (any(q < -2) || any(q > FRAME + 2)) return c;
    // Las velas respiran: lo de adentro de una vela se corre un poco, como tela que se infla.
    uint kind0 = ship_kind(F0, q), kind1 = ship_kind(F1, q);
    if (((kind0 | kind1) & 16) == 0) return c;
    if (kind0 & 128) {
        float2 w = float2(sin(q.y * 0.05 - T * 1.7 + q.x * 0.02), sin(q.x * 0.04 - T * 1.3)) * 0.7 * (1 + Flare);
        q += w;
    }
    float4 a = ship_color(F0, q), b = ship_color(F1, q);
    float4 col = lerp(a, b, FW);
    if (col.a <= 0.002) return c;
    float3 rgb = col.rgb / col.a;
    // Lineal (las hojas estan en sRGB).
    rgb = pow(rgb, 2.2) * 1.2;
    float2 nxy = lerp(ship_normal(F0, q), ship_normal(F1, q), FW);
    float3 n = float3(nxy, sqrt(saturate(1 - dot(nxy, nxy))));
    uint kind = FW < 0.5 ? kind0 : kind1;
    float lum = dot(rgb, float3(0.3, 0.59, 0.11));
    if (kind & 128) {
        // La tela: ondas de luz que la cruzan y un brillo que la recorre (velas de luz solar).
        float ripple = sin(q.x * 0.09 + q.y * 0.03 - T * 2.2) * sin(q.y * 0.05 - T * 1.1);
        rgb *= 1 + 0.07 * ripple;
        float sweep = frac(T * 0.06) * 1.8 - 0.4;
        float u = q.x / FRAME.x + q.y / FRAME.y * 0.35;
        float band = exp(-pow((u - sweep) / 0.07, 2)) * (0.35 + 1.4 * Flare);
        rgb += float3(1.0, 0.78, 0.45) * band * (0.3 + 0.7 * lum) * 0.55;
        rgb += float3(1.0, 0.6, 0.3) * Flare * 0.12 * lum;
    }
    if (kind & 64) {
        float n_ = noise(float2(q.x * 0.1, T * 3));
        rgb *= 0.75 + 0.5 * n_ + 0.8 * Flare;
    }
    if (kind & 32) {
        // La ciudad de abajo y el brillo de la quilla alumbran el casco desde abajo.
        rgb += float3(0.5, 0.25, 0.12) * saturate(-n.y) * (0.05 + 0.12 * (Audio.y * Hear) + 0.12 * Flare) * (0.3 + lum);
    }
    // La bengala, desde arriba y atras.
    rgb += float3(1.0, 0.68, 0.38) * Burst * saturate(n.y * 0.8 - n.x * 0.3 + 0.3) * (0.2 + lum) * 0.7;
    // El relampago: una luz fria desde arriba y del lado del rayo.
    float3 L = normalize(float3(sign(Bolt.x - px.x / Rows) * 0.6, 0.8, 0.4));
    rgb += float3(0.55, 0.65, 1.0) * Flash * saturate(dot(n, L)) * (0.15 + lum) * 0.55;
    // Algo de la bruma del aire entre el barco y nosotros.
    rgb = lerp(rgb, haze_color(px.x / Rows) * 0.4, 0.05);
    return lerp(c, rgb, col.a);
}

// Wisps of cloud that drift past in front of the ship.
float3 wisps(float2 p, float3 c) {
    float band = smoothstep(0.18, 0.32, p.y) * smoothstep(0.78, 0.6, p.y);
    if (band <= 0) return c;
    float x = p.x + Dist * 0.03 + Cam.x * 0.08;
    float2 q = float2(x * 2.2, p.y * 6.5);
    float big = noise(float2(x * 0.7, 3.3));            // donde hay nubes y donde no, a lo largo del viaje
    float d = fbm(q + float2(0, T * 0.02));
    float dens = smoothstep(0.5, 0.82, d * (0.35 + 1.0 * big)) * band;
    if (dens <= 0) return c;
    float ahead = fbm(q + float2(0.25, -0.08));         // hacia el sol: si alli hay menos nube, el borde brilla
    float edge = saturate((d - ahead) * 5 + 0.5);
    float s = sunward(p.x);
    float3 col = lerp(float3(0.16, 0.10, 0.17), lerp(float3(0.6, 0.28, 0.30), float3(1.3, 0.62, 0.30), s), edge);
    col += float3(0.6, 0.7, 1.0) * Flash * 1.5;
    return lerp(c, col, dens * 0.6);
}

// The lightning: a jagged bolt from the clouds down to the city, with a branch.
float bolt_x(float t, float seed) {
    return 0.07 * (fbm(float2(t * 2.5, seed)) - 0.5) + 0.025 * (noise(float2(t * 19, seed + 4)) - 0.5) + 0.008 * (noise(float2(t * 70, seed + 9)) - 0.5);
}
float3 lightning(float2 p, float3 c) {
    if (Flash <= 0.01) return c;
    float y0 = 0.22, y1 = HORIZON + 0.015;
    if (p.y < y0 || p.y > y1) return c;
    float t = (p.y - y0) / (y1 - y0);
    float seed = Bolt.y;
    float d = abs(p.x - Bolt.x - bolt_x(t, seed)) * Rows;
    // La rama: sale del tercio de arriba hacia un costado y se apaga.
    float tb = 0.3 + 0.15 * hash1(uint(seed * 7) + 3);
    if (t > tb && t < tb + 0.35) {
        float side = hash1(uint(seed * 7) + 5) > 0.5 ? 1 : -1;
        float u = t - tb;
        float xb = Bolt.x + bolt_x(tb, seed) + side * u * 0.22 + 0.02 * (noise(float2(u * 30, seed + 2)) - 0.5);
        d = min(d, abs(p.x - xb) * Rows * (1 + u * 6));
    }
    float core = exp(-d * d * 0.6) * 3 + exp(-d * 0.15) * 0.3;
    return c + float3(0.75, 0.82, 1.0) * core * Flash * smoothstep(0, 0.05, t);
}

// A command that ended well: a flare goes up from the stern with its smoke, and bursts into a star shell
// whose sparks fall in streaks and go out.
float3 signal(float2 px, float3 c) {
    if (!(Sh.w > 0 && Sh.x == 0 && Sh.z == 0 && Sh.y < 4.5)) return c;
    float t = Sh.y;
    float2 st = to_screen(meta_mix(STERN, STERN_M)) / Rows;
    float2 p = px / Rows;
    float up = 1.1;
    float2 top = st + float2(-0.03, -0.36);
    float2 at = lerp(st, top, float2(saturate(t / up), ease_out(t / up)));
    float px1 = 1 / Rows;
    // El humo: una estela que queda, se abre y el viento la lleva de a poco.
    {
        float2 dir = top - st;
        float along = saturate((st.y - p.y) / -dir.y);
        float reach = ease_out(min(t, up) / up);
        if (along > 0 && along < reach) {
            float age = t - along * up;
            float2 on = st + dir * along + float2(-0.012 * age * along + 0.006 * sin(along * 14 + age), 0);
            float side = abs(p.x - on.x);
            float w = 0.0018 + age * 0.004;
            float n = noise(float2(along * 45, age * 0.8 + side * 300));
            float dens = exp(-pow(side / w, 2)) * smoothstep(0.25, 0.8, n) * saturate(1 - age / 3.5);
            c = lerp(c, float3(0.22, 0.15, 0.19) * (0.6 + 0.6 * sunward(p.x)), dens * 0.45);
        }
    }
    if (t < up) {
        float r = length(p - at) * Rows;
        c += float3(1.6, 1.0, 0.55) * (exp(-r * r * 0.35) * 3 + exp(-r * 0.12) * 0.25);
        return c;
    }
    float b = t - up, fade = saturate(1 - b / 3.2);
    // El resplandor del estallido, que alumbra el aire.
    float r0 = length(p - top);
    c += float3(1.2, 0.75, 0.4) * exp(-r0 * 9) * exp(-b * 2.2) * 0.8;
    [loop] for (uint i = 0; i < 36; i++) {
        float a = hash1(i * 3 + 1) * 2 * PI, sp = 0.09 + 0.07 * hash1(i * 3 + 2);
        float2 vel = float2(cos(a), sin(a)) * sp;
        float drag = (1 - exp(-b * 2.2)) / 2.2;                 // frena con el aire
        float2 pos = top + vel * drag + float2(0, 0.018 * b * b);
        float2 prev = top + vel * max(drag - 0.06, 0) + float2(0, 0.018 * max(b - 0.15, 0) * max(b - 0.15, 0));
        float2 pa = p - prev, ba = pos - prev;
        float h = saturate(dot(pa, ba) / max(dot(ba, ba), 1e-8));
        float d = length(pa - ba * h) * Rows;
        float life = fade * (0.6 + 0.4 * sin(T * 25 + i * 7)) * saturate(1.2 - b * hash1(i + 77) * 0.6);
        float3 col = lerp(float3(1.6, 1.25, 0.8), float3(1.5, 0.45, 0.18), saturate(b / 2.2));
        c += col * exp(-d * d * 0.5) * (0.4 + 0.8 * h) * life * 1.4;
    }
    return c;
}

// ---------------------------------------------------------------------------------------------------------
// The log: digits and the compass tape in a pixel font, one row tall.
static const uint GLYPH[16] = { 0x7B6F, 0x2C97, 0x73E7, 0x73CF, 0x5BC9, 0x79CF, 0x79EF, 0x7249, 0x7BEF, 0x7BCF,
                                0x0002, 0x5FED, 0x79A7, 0x79CF, 0x5BFD, 0x0000 };   // 0-9 . N E S W space
bool glyph(uint n, int2 p) { return all(p >= 0) && p.x < 3 && p.y < 5 && (GLYPH[n] >> (14 - p.y * 3 - p.x)) & 1; }

// The text of a number in a row of `cells` cells: true on a lit pixel.
bool number(float2 o, uint4 chars, uint count, float z) {
    int2 p = int2(floor(o / z));
    uint i = uint(p.x) / 4;
    if (p.x < 0 || i >= count) return false;
    return glyph(chars[i], int2(p.x - i * 4, p.y));
}

float4 log_(float2 px) {
    float2 base = H.xy + float2(Wide ? 109 : 67, 0) * Cell;
    float z = max(1, floor(Cell.y / 8));
    float pad = floor((Cell.y - 5 * z) / 2);
    float bob = sin(T * 0.6);
    // Altitud: 4 cifras.
    float2 o = px - base - float2(15 * Cell.x, 27 * Cell.y + pad);
    if (o.y >= -pad && o.y < Cell.y - pad && o.x >= 0 && o.x < 5 * Cell.x) {
        uint alt = uint(2140 - 38 * bob + 21 * sin(T * 0.21) - 60 * Cam.y);
        uint4 c = uint4(alt / 1000 % 10, alt / 100 % 10, alt / 10 % 10, alt % 10);
        return number(o, c, 4, z) ? float4(GOLD, 1) : 0;
    }
    // Velocidad: 12.4
    o = px - base - float2(15 * Cell.x, 28 * Cell.y + pad);
    if (o.y >= -pad && o.y < Cell.y - pad && o.x >= 0 && o.x < 5 * Cell.x) {
        uint kn = uint((124 + 7 * sin(T * 0.37) + 3 * sin(T * 1.3)) * Speed);
        uint4 c = uint4(kn / 100 % 10, kn / 10 % 10, 10, kn % 10);
        return number(o, c, 4, z) ? float4(GOLD, 1) : 0;
    }
    // Rumbo: una cinta con marcas cada 5 grados y los puntos cardinales.
    o = px - base - float2(15 * Cell.x, 29 * Cell.y);
    float tape = 32 * Cell.x;
    if (o.y >= 0 && o.y < Cell.y && o.x >= 0 && o.x < tape) {
        float heading = 87 + 14 * Heading + 1.5 * sin(T * 0.9 + 1.2);
        float per = Cell.x * 1.6;                       // pixeles por cada 5 grados
        float deg = heading + (o.x - tape / 2) / per * 5;
        float fade = 1 - abs(o.x - tape / 2) / (tape / 2);
        float mark = deg / 5, near_ = abs(frac(mark + 0.5) - 0.5) * per;
        float yb = Cell.y - o.y;                        // desde abajo
        float4 c = 0;
        uint m = uint(floor(mark + 0.5) + 72) % 72;    // cada 5 grados, de 0 a 71
        bool big = m % 3 == 0;
        if (near_ < z * 0.5 && yb < (big ? 3 : 2) * z + 1) c = float4(big ? CREAM : (fade > 0.5 ? AMBER : ROSE), 1);
        // Las letras, sobre las marcas de 90 grados; numeros de a 30.
        if (m % 6 == 0) {
            float cx = (round(mark) * 5 - heading) / 5 * per + tape / 2;
            int2 p = int2(floor((o - float2(cx - 1.5 * z, z)) / z));
            uint n = m % 18 == 0 ? 11 + m / 18 : 15;
            if (n == 15) {
                uint tens = m / 2;              // 30 grados -> 3, 60 -> 6...
                if (tens >= 10) { if (glyph(tens / 10, p + int2(2, 0))) c = float4(AMBER, 1); if (glyph(tens % 10, p - int2(2, 0))) c = float4(AMBER, 1); }
                else if (glyph(tens, p)) c = float4(AMBER, 1);
            } else if (glyph(n, p)) c = float4(TEAL, 1);
        }
        // La marca del rumbo, en el medio.
        float mid = abs(o.x - tape / 2);
        if (mid < z * (1.5 - floor(o.y / z) * 0.5) && o.y < 3 * z) c = float4(ROSE, 1);
        c.a *= step(0.15, fade) * (fade > 0.35 || dith() < fade * 2.5);
        return c;
    }
    return -1;
}

float4 overlay(float2 px) {
    here(State[0], State[1]);
    if (H.z == 0 || px.y < Grid.y || px.y >= Grid.w) return term(px);
    T = max(Time, 0);
    float4 s2 = State[2];
    Heading = s2.x;
    Cam = float2(s2.x, s2.y);
    Dist = s2.z;
    Speed = State[3].x;

    // El panel de la derecha.
    if (px.x >= H.x + H.z) {
        if (px.x < H.x + H.z + 4 * Cell.x) return term(px);
        float4 l = log_(px);
        if (l.a >= 0) return over(l, term(px));
        return term(px);
    }
    if (any(px < H.xy) || px.y >= H.y + H.w) return term(px);

    float4 under = px.x < H.x + Cell.x ? term(float2(H.x + 2.5 * Cell.x, px.y)) : term(px);
    Px = px - H.xy;
    Rows = H.w;
    Aspect = H.z / H.w;
    float2 p = (Px + 0.5) / Rows;
    SunP = float2(Aspect * 0.8 - Cam.x * 0.01, HORIZON - 0.012);

    // Teclas, comandos, musica.
    Flare = 0.9 * exp(-KeyTime * 2.0) * (KeyTime < 6) + 0.35 * (Shell.x > 0) + 0.3 * (Audio.y * Hear);
#ifdef FAKE_KEY
    Flare = 0.9 * exp(-FAKE_KEY * 2.0);     // segundos desde una tecla, para verlo en --check-design
#endif
    Sh = Shell;
#ifdef FAKE_SHELL
    Sh = float4(0, FAKE_SHELL.y, FAKE_SHELL.x, 1);
#endif
    bool failed = Sh.w > 0 && Sh.x == 0 && Sh.z != 0 && Sh.y < 3;
    bool good = Sh.w > 0 && Sh.x == 0 && Sh.z == 0 && Sh.y < 4.5;
    Burst = good ? (Sh.y < 1.1 ? 0.25 * Sh.y / 1.1 : exp(-(Sh.y - 1.1) * 1.3)) : 0;
    float ft = Sh.y;
    Flash = failed ? exp(-ft * 5) * 1.2 + exp(-abs(ft - 0.22) * 18) * 0.9 + exp(-abs(ft - 0.55) * 14) * 0.6 : 0;
    float side = hash1(uint(Sh.w) + 11);
    Bolt = float2(Aspect * (side < 0.5 ? 0.1 + side * 0.3 : 0.62 + (side - 0.5) * 0.4), Sh.w * 1.7);

    // El barco: donde esta, cuanto se inclina, que cuadros.
    ShipZ = min(SHIP_H * H.w / FRAME.y, 0.9 * H.z / FRAME.x);
    float gust = failed ? 0.06 * exp(-ft * 0.9) * sin(ft * 3.2) : 0;
    Roll = 0.012 * sin(T * 0.53) + 0.006 * sin(T * 1.37 + 0.4) - 0.05 * clamp(s2.w, -1, 1) + gust;
    ShipC = float2(min(H.z * SHIP_AT.x, H.z * 0.5 + (H.z - FRAME.x * ShipZ) * 0.35) + Heading * H.w * 0.03 + H.w * 0.006 * sin(T * 0.29),
                   H.w * SHIP_AT.y + H.w * (0.008 * sin(T * 0.6) + 0.003 * sin(T * 1.7)) - Cam.y * H.w * 0.015);
    float fi = saturate(Heading * 0.5 + 0.5) * (COUNT - 1);
    F0 = min(uint(fi), uint(COUNT) - 1);
    F1 = min(F0 + 1, uint(COUNT) - 1);
    FW = smoothstep(0.3, 0.7, fi - F0);      // casi siempre un cuadro solo: mezclados se ven dobles
    Axis = normalize(to_screen(meta_mix(BOW, BOW_M)) - to_screen(meta_mix(STERN, STERN_M)) + 1e-3);
    Across = float2(-Axis.y, Axis.x);
    if (Across.y < 0) Across = -Across;

    float3 c = sky(p);
    c = cirrus(p, c);
    c = lightning(p, c);
    c = cumulus(p, c);
    c = island(p, 0, c);
    c = city(p, 0, c);
    c = water(p, c);
    [unroll] for (int k = 1; k < 3; k++) c = city(p, k, c);
    c = mist(p, c);
    [unroll] for (int j = 3; j < 5; j++) c = city(p, j, c);
    c = island(p, 1, c);
    c = island(p, 2, c);
    c += float3(0.6, 0.7, 1.0) * Flash * 0.12 * (1 - p.y);
    c = lift(Px, c);
    c = trail(Px, c);
    c = ship(Px, c);
    c = signal(Px, c);
    c = wisps(p, c);

    // La pelicula: exposicion, curva y gamma; un poco de grano contra las bandas.
    c = aces(c * EXPOSURE);
    c = pow(c, 1 / 2.2) + (dith() - 0.5) / 255;
    // Los bordes se funden con la terminal.
    float2 e = float2(min(p.x, Aspect - p.x), min(p.y, 1 - p.y));
    float a = smoothstep(0, 0.16, e.x) * smoothstep(0, 0.06, e.y);
    a *= smoothstep(0, 0.1, e.y + 0.02 * (fbm(float2(p.x * 6, 2)) - 0.5));
    return over(float4(saturate(c), a), under);
}
