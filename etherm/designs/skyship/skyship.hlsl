// Skyship. A galleon with sails of light flies at dusk among floating islands, high over a harbour city. We
// ride just behind her, off the starboard quarter, looking past the bow to where she is going. Everything is
// drawn in dots (DOT screen pixels each) with a few flat colors, mixed with an ordered dither like an old print.
//
// The ship comes from a real model ("Russian archipelago frigate Svjatoi Nikolai" by the Finnish Heritage
// Agency, on Sketchfab, CC BY 4.0), rendered in Blender from this angle to nine frames, each a little more
// turned, with a sheet that says what each bit is (sail, lit window, hull). The shader reads one texel per dot
// and paints it again in the palette: sails from rose to cream with a wave of light that crosses them, the
// hull in dark wood, the gunports in gold, a keel of teal light.
//
// The islands hang at three distances: rock in violet with the sun on one side, grass and trees on top,
// stones hanging under them and waterfalls that come apart into mist. The city goes by far below in three
// layers at three speeds; its windows come and go. The ship bobs and rolls, its sails breathe and shimmer, and
// it leaves a wake of star dust that streams back toward us. The mouse turns the ship and nudges the camera; a
// key makes the sails flare; a command that ends well sends up a signal flare, one that fails brings lightning
// and makes the sails flicker red. While a command runs the ship goes faster. With music the sails burn with
// the bass and the windows with the treble.
//
// In the log at the right the shader writes the altitude, the speed and a heading tape.
#ifndef DOT
#define DOT 2           // screen pixels per dot, at 96 dpi
#endif
#ifndef SPEED
#define SPEED 1         // of the city going by
#endif
#ifndef FRAME
#define FRAME float2(320, 340)      // a frame of the sheets, in px
#endif
#ifndef COUNT
#define COUNT 9         // frames: from the most seen from behind to the most side-on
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
#define STERN float4(20, 250, 40, 250)      // the stern in the first and the last frame (px of the frame)
#define STERN_M float2(30, 250)             // and in the middle one
#define KEEL float4(120, 330, 140, 330)     // the lowest point of the hull
#define KEEL_M float2(130, 330)
#define BOW float4(300, 150, 310, 160)      // the point of the bow
#define BOW_M float2(305, 155)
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
#define WOOD float3(0.557, 0.341, 0.208)
#define WOODD float3(0.290, 0.165, 0.122)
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
static float Rows;      // dots in the height
static float2 Dot;      // this dot, in dots
static float T;         // seconds, never negative
static float2 Cam;      // the camera, nudged by the mouse (-1..1)
static float Dist;      // how far the ship went
static float Heading;   // -1..1
static float Speed;     // 1 cruising, more with a command running
static float Flare;     // how much the sails flare (keys, music)
static float Fail;      // a command failed: the sails flicker red
static float Flash;     // the lightning of a failed command
static float2 Bolt;     // where it struck: x, and a seed
static float4 Sh;       // Shell (or a pretend one, to look at it)

float dith() { return bayer(Dot); }
// A value from 0 to n, rounded up or down by the dither.
int step_of(float v, int n) { return clamp(int(floor(v + dith())), 0, n); }

float3 sky_color(int i) {
    return i <= 1 ? DEEP : i == 2 ? VIOLET : i == 3 ? PLUM : i == 4 ? ROSE : AMBER;
}

static const float SUN_X = 0.68;    // part of the width where the sun went down

// How much light the sky has: 0 nothing (the terminal shows), up to 5 at the horizon by the sun.
float sky_light(float2 p) {
    float dx = (p.x - Aspect * SUN_X) / (0.45 + Aspect * 0.35);
    float glow = exp(-dx * dx);
    float h = saturate((p.y - 0.16) / 0.68);
    return pow(h, 1.7) * (2.2 + 3.2 * glow);
}

float star(float2 d) {
    float2 g = floor(d / 7), at = floor(hash22(g + 4.7) * 6);
    if (any(d - g * 7 != at)) return 0;
    float h = hash2(g + 31.3);
    if (h > 0.16) return 0;
    return saturate(0.35 + 0.65 * sin(T * (0.6 + 18 * h) + h * 400));
}

// A moon with a ring, low over the city: x the color, a 1 where it is.
float4 moon(float2 p, out bool hit) {
    hit = false;
    float2 c = float2(Aspect * 0.15 + 0.03, 0.2);
    float R = 0.072;
    float2 o = (p - c) / R;
    // El anillo: una elipse inclinada.
    float a = -0.32, s = sin(a), co = cos(a);
    float2 r = float2(o.x * co - o.y * s, o.x * s + o.y * co);
    float e = length(r * float2(1, 4.2));
    bool ring = e > 1.45 && e < 1.95 && !(e > 1.62 && e < 1.7);
    bool front = r.y > 0;
    float rr = dot(o, o);
    if (ring && (front || rr > 1)) {
        hit = true;
        float lit = 0.4 + 0.5 * saturate(r.x * 0.5 + 0.5);
        return float4(step_of(lit * 2, 2) == 2 ? ROSE : step_of(lit * 2, 2) == 1 ? PLUM : VIOLET, 1);
    }
    if (rr > 1) return 0;
    hit = true;
    float3 n = float3(o, sqrt(1 - rr));
    float lum = dot(n, normalize(float3(0.75, 0.35, 0.55)));
    // Cráteres: manchas más oscuras.
    float crater = noise(o * 3.1 + 7) * 0.6 + noise(o * 7.3 + 1) * 0.4;
    lum = lum * 1.25 - 0.18 * smoothstep(0.55, 0.75, crater);
    int i = step_of(saturate(lum) * 3.2, 3);
    return float4(i == 0 ? DEEP : i == 1 ? VIOLET : i == 2 ? TEAL : CREAM, 1);
}

// One layer of the city. `slot` wide places, each with a building of its own; returns x: 0 nothing,
// 1 wall, 2 a lit window, 3 the edge that the sun touches, 4 a red light on top; y: how much it shines.
float2 city(float2 p, float slot, float base, float low, float high, float speed, float salt, float win) {
    float cx = p.x + Dist * speed + Cam.x * speed * 0.6 + salt * 13;
    float i = floor(cx / slot), f = cx - i * slot;
    float h1 = hash2(float2(i, salt)), h2 = hash2(float2(i, salt + 1)), h3 = hash2(float2(i, salt + 2)), h4 = hash2(float2(i, salt + 3));
    float bw = slot * (0.62 + 0.38 * h1), ox = (slot - bw) * h2, top = base - lerp(low, high, pow(h3, 1.4));
    float lx = f - ox;
    if (p.y > base + 0.2 || lx < -0.0001 || lx > bw) return 0;
    float u = lx / bw * 2 - 1;     // -1..1 across
    bool body = p.y >= top;
    float kind = 0;
    // El techo: cupula, aguja, escalones o plano con antena.
    if (!body) {
        float above = top - p.y;
        if (h4 < 0.3) {
            float rad = bw * 0.5;
            body = above < rad * sqrt(saturate(1 - u * u)) * 0.9;
            if (above > rad * 0.85 && above < rad * 0.85 + bw * 0.6 && abs(u) < 0.06) body = true;
        } else if (h4 < 0.5) {
            body = above < bw * 1.6 * (1 - abs(u)) && abs(u) < 0.7;
            if (abs(u) < 0.05 && above < bw * 2.4) body = true;
        } else if (h4 < 0.72) {
            body = abs(u) < 0.55 && above < bw * 0.5 || abs(u) < 0.25 && above < bw * 0.9;
        } else {
            if (abs(u - 0.4) < 0.05 && above < bw * 0.8) body = true;
            if (abs(u - 0.4) < 0.08 && above >= bw * 0.8 && above < bw * 0.8 + 2.0 / Rows) kind = 4;
        }
    }
    if (kind == 4) return float2(4, 0.5 + 0.5 * sin(T * 3 + i * 7));
    if (!body) return 0;
    // El borde del lado del sol.
    float sunside = (Aspect * SUN_X - p.x) > 0 ? 1 : -1;
    if (abs(u - sunside) * bw * Rows < 1.6 * 2 && p.y > top - bw && p.y < base) return float2(3, 0);
    // Ventanas, en una grilla de puntos.
    if (p.y > top + 2 / Rows && win > 0) {
        float2 d = float2(floor(lx * Rows), floor((p.y - top) * Rows));
        float2 g = floor(d / float2(win, win + 1)), o = d - g * float2(win, win + 1);
        if (all(o >= 1) && o.x <= win - 2 && o.y <= win - 1 && abs(u) < 0.8) {
            float on = hash2(g + i * 17.3 + salt * 5 + floor(T * 0.15 + hash2(g + i) * 9));
            float bright = hash2(g * 1.7 + i + salt);
            if (on < 0.32 + 0.25 * (Audio.w * Hear) * Audio.z) return float2(2, bright * (0.8 + 0.4 * (Audio.z * Hear)));
        }
    }
    return float2(1, 0);
}

float3 window_color(float layer, float b) {
    if (layer == 0) return b > 0.5 ? ROSE : PLUM;
    if (layer == 1) return b > 0.7 ? GOLD : AMBER;
    return b > 0.6 ? CREAM : GOLD;
}

float seg(float2 p, float2 a, float2 b) {
    float2 pa = p - a, ba = b - a;
    return length(pa - ba * saturate(dot(pa, ba) / dot(ba, ba)));
}

// ---------------------------------------------------------------------------------------------------------
// Floating islands: rock torn from the ground that hangs in the air, at three distances (0 the furthest): how
// high, how big, how fast they go by as the ship flies, how much the camera moves them.
static const float IY[3] = { 0.58, 0.38, 0.17 };
static const float IS[3] = { 0.09, 0.2, 0.38 };
static const float IV[3] = { 0.0035, 0.009, 0.022 };
static const float IP[3] = { 0.01, 0.03, 0.07 };

// One island: its color, or 0 where it is not. In its own units (its size): u across, v down from the lip.
float4 island(float2 p, int k) {
    float s = IS[k], slot = s * 2.7;
    float x = p.x + Dist * IV[k] + Cam.x * IP[k] + k * 11.3;
    float i = floor(x / slot);
    float h1 = hash2(float2(i, k + 0.5)), h2 = hash2(float2(i, k + 7.1)), h3 = hash2(float2(i, k + 3.3));
    if (h3 < 0.22) return 0;                            // un hueco en el cielo
    float sz = s * (0.65 + 0.5 * h1);
    float cx = (i + 0.5 + (h2 - 0.5) * 0.45) * slot;
    float cy = IY[k] + (h3 - 0.6) * s * 0.7 + s * 0.02 * sin(T * 0.3 + i) - Cam.y * IP[k] * 0.4;
    float2 o = float2(x - cx, p.y - cy) / sz;
    if (abs(o.x) > 0.75 || o.y < -0.3 || o.y > 1.9) return 0;
    float px = 1 / (Rows * sz);                         // un punto, en unidades de la isla
    float w = 0.55 + 0.06 * (noise(float2(i * 3.7, k)) - 0.5);
    float D = 0.75 + 0.35 * h2;                         // que tan hondo cuelga la roca
    // Arriba: un lomo de pasto con arboles; abajo: un cono de roca mellado, torcido hacia un lado.
    float ru = saturate(1 - pow(o.x / w, 2));
    float trees = 0.07 * pow(noise(float2(o.x * 16 + i * 5, k)), 2.5) * (abs(o.x) < w * 0.85);
    float top = -(0.06 * sqrt(ru) + trees * sqrt(ru));
    float u0 = (h1 - 0.5) * 0.25 * o.y;
    float jag = 0.09 * (noise(float2(o.y * 7, i + k * 9)) - 0.5) + 0.045 * (noise(float2(o.y * 23, i * 1.3)) - 0.5);
    float hw = w * pow(saturate(1 - o.y / D), 0.75) + jag * saturate(o.y * 6);
    float body = o.y < 0 ? min(w - abs(o.x), o.y - top) : min(hw - abs(o.x - u0), D - o.y);
    // Piedras que cuelgan sueltas debajo, meciendose.
    float2 st = float2((h2 - 0.5) * 0.7, D * 0.95 + 0.04 * sin(T * 0.4 + i * 2));
    float2 so = (o - st) / float2(0.08, 0.11);
    float stone = (1 - length(so) + 0.25 * (noise(so * 3 + i) - 0.5)) * 0.08;
    float2 st2 = float2(-(h2 - 0.5) * 0.9 + 0.12, D * 0.7 + 0.03 * sin(T * 0.5 + i));
    stone = max(stone, (1 - length((o - st2) / float2(0.045, 0.06))) * 0.045);
    float toSun = Aspect * SUN_X > p.x ? 1 : -1;
    float4 col = 0;
    if (max(body, stone) > 0) {
        // La roca: estratos; el borde del lado del sol se enciende. Las lejanas, mas claras en la bruma.
        float edge = (o.y < 0 ? w - o.x * toSun : hw - (o.x - u0) * toSun) / px;     // en puntos
        float g = 0.35 + 0.35 * noise(float2(o.x * 3 + i, o.y * 16)) - 0.35 * saturate(o.y / D) + 1.6 * exp(-edge * 0.35);
        g += Flash * 0.8 * saturate(0.5 + 0.5 * sign(Bolt.x - p.x) * o.x / w);
        int n = step_of(g * 2.4, 3);
        float3 rock = k == 0 ? (n < 2 ? VIOLET : n == 2 ? PLUM : ROSE) : k == 1 ? (n == 0 ? DEEP : n == 1 ? VIOLET : n == 2 ? PLUM : ROSE)
                                                                     : (n == 0 ? ABYSS : n == 1 ? DEEP : n == 2 ? VIOLET : PLUM);
        col = float4(rock, 1);
        // El pasto y los arboles de arriba, con el borde de sol.
        float soil = (o.y - top) / px;
        if (o.y < 0.05 && body >= stone) {
            if (soil < 1.2) col = float4(toSun * o.x > -w * 0.3 ? GOLD : AMBER, 1);
            else if (o.y < 0.0 || dith() < 0.5 - o.y * 10) {
                float lit = 0.35 + 0.4 * noise(float2(o.x * 30, o.y * 30)) + 0.4 * saturate(o.x * toSun / w);
                col = float4(k == 0 ? PLUM : step_of(lit * 1.5, 1) ? TEAL : (k == 1 ? VIOLET : DEEP), 1);
            }
        }
    }
    // La cascada: cae por el borde, se abre y se deshace en bruma. Solo en las cercanas.
    if (k > 0 && h1 > 0.35) {
        float side = h2 > 0.5 ? 1 : -1;
        float wx = side * (w * 0.72) + side * 0.06 * saturate(o.y + 0.02);
        float fall = o.y + 0.02;
        float ww = 0.012 + 0.03 * saturate(fall);
        float off = (o.x - wx) / ww;
        bool front = o.y < 0 || abs(o.x - u0) > hw;
        if (fall > 0 && fall < 1.5 && abs(off) < 1.6 && (front || col.a == 0)) {
            float streak = noise(float2(off * 3 + i, fall * 9 - T * 2.2)) * 0.6 + noise(float2(off * 7, fall * 21 - T * 3.4)) * 0.4;
            float dens = exp(-off * off * 1.5) * smoothstep(1.5, 0.3, fall) * (0.4 + 0.8 * streak);
            if (dens > dith() * 0.9 + 0.08) col = float4(streak > 0.62 ? CREAM : TEAL, 1);
            // La bruma donde se deshace: puntos sueltos.
            float m = exp(-pow((fall - 1.0) * 3, 2)) * exp(-off * off * 0.12);
            if (col.a == 0 && hash2(Dot + floor(T * 6)) < m * 0.18) col = float4(k == 1 ? VIOLET : PLUM, 1);
        }
    }
    return col;
}

// ---------------------------------------------------------------------------------------------------------
// The ship. The sheets: 0 its color (straight alpha), 1 which way each bit faces (R, G) and what it is (B: 128
// sail, 64 lit window or gunport, 32 hull, 16 near the ship). One texel per dot, painted in the palette.
static float2 ShipC;    // the middle of the frame, in dots from the corner of the picture
static float ShipZ;     // dots per px of the sheet
static float Roll;
static uint F0, F1;     // the two frames, mixed by the dither
static float FW;
static float2 Axis, Across;     // the ship on screen: from the stern toward the bow, and down from it
static float Unit;      // for the signal flare: scene units per its units

float2 to_frame(float2 d) {
    float s = sin(-Roll), c = cos(-Roll);
    d -= ShipC;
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
float4 tap(uint img, uint f, float2 q) {
    if (any(q < 0) || any(q >= FRAME)) return img == 0 ? 0 : float4(0.5, 0.5, 0, 0);
    return image_at(img, floor(q) + float2(f % uint(PER_ROW), f / uint(PER_ROW)) * FRAME);
}

float3 sail_color(float g) {
    int i = step_of(saturate(g) * 3.3, 3);
    if (Fail > 0.2) return i == 0 ? PLUM : i == 1 ? ROSE : i == 2 ? AMBER : CREAM;
    return i == 0 ? ROSE : i == 1 ? AMBER : i == 2 ? GOLD : CREAM;
}

float4 ship(float2 d) {
    float2 q = to_frame(d + 0.5);
    if (any(q < 0) || any(q >= FRAME)) return 0;
    uint f = dith() < FW ? F1 : F0;
    float4 aux = tap(1, f, q);
    uint kind = uint(round(aux.b * 255));
    if ((kind & 16) == 0) return 0;
    // Las velas respiran: lo de adentro de una vela se corre un poco, como tela que se infla.
    if (kind & 128) q += float2(sin(q.y * 0.08 - T * 1.7 + q.x * 0.03), sin(q.x * 0.06 - T * 1.3)) * 0.5 * (1 + Flare);
    float4 v = tap(0, f, q);
    bool sail = (kind & 128) != 0, glow = (kind & 64) != 0, hull = (kind & 32) != 0;
    if (v.a < 0.5) {
        // Jarcias finas: puntos sueltos, como hilos.
        return !sail && !hull && v.a > 0.18 && dith() < v.a * 1.6 ? float4(PLUM, 1) : 0;
    }
    float lum = dot(v.rgb, float3(0.3, 0.59, 0.11));
    if (sail) {
        // Paneles de luz: una ola que cruza las velas, y un brillo que las recorre.
        float ripple = sin(q.x * 0.12 + q.y * 0.05 - T * 2.4) * sin(q.y * 0.07 - T * 1.2);
        float sweep = frac(T * 0.06) * 1.8 - 0.4;
        float u = q.x / FRAME.x + q.y / FRAME.y * 0.35;
        float band = exp(-pow((u - sweep) / 0.06, 2));
        float g = lum * 1.2 - 0.2 + 0.07 * ripple + band * (0.3 + 0.6 * Flare) + Flare * 0.3 + 0.25 * (Audio.y * Hear);
        g *= 1 - Fail * (noise(float2(T * 16, floor(q.x / 30))) < Fail ? 0.65 : 0);
        return float4(sail_color(g), 1);
    }
    if (glow) {
        float on = noise(float2(q.x * 0.15, T * 3)) + Flare;
        return float4(on > 0.75 ? CREAM : on > 0.4 ? GOLD : AMBER, 1);
    }
    if (hull) {
        // La quilla que levita, de luz: el borde de abajo del casco.
        if (tap(0, f, q + float2(0, 1.6 / ShipZ)).a < 0.4)
            return float4((0.45 + 0.5 * Beat.x * Hear) > dith() ? TEAL : VIOLET, 1);
        int i = step_of(lum * 6 - 0.2, 3);
        return float4(i == 0 ? ABYSS : i == 1 ? WOODD : i == 2 ? WOOD : AMBER, 1);
    }
    // Mastiles, vergas, la cubierta.
    int i = step_of(lum * 5, 2);
    return float4(i == 0 ? WOODD : i == 1 ? WOOD : AMBER, 1);
}

// Under the keel, the light that holds the ship up: dots that fall and go out.
float4 lift(float2 d) {
    float2 kl = to_screen(meta_mix(KEEL, KEEL_M));
    float2 st = to_screen(meta_mix(STERN, STERN_M)), bw = to_screen(meta_mix(BOW, BOW_M));
    float len = max(length(bw - st), 1) * 0.5;
    float2 o = d - lerp(kl, (st + bw) * 0.5, 0.35);
    float al = dot(o, Axis) / len, dn = dot(o, Across) / Rows;
    if (abs(al) > 1 || dn < -0.01 || dn > 0.1) return 0;
    float2 q = float2(d.x, d.y - T * 0.05 * Rows) / 3, g = floor(q);
    float fade = (1 - dn / 0.1) * (1 - al * al);
    if (hash2(g + 2.2) < 0.25 * fade * (1 + Flare) && all(floor((q - g) * 3) == 1)) return float4(dn < 0.035 ? TEAL : VIOLET, 1);
    return 0;
}

// The wake: star dust that leaves the stern and streams back toward us, opening as it comes.
float4 wake(float2 d) {
    float2 st = to_screen(meta_mix(STERN, STERN_M));
    float2 o = (d - st) / Rows;
    float back = -dot(o, Axis), side = dot(o, Across);
    if (back < -0.02 || back > 0.85) return 0;
    float mid = 0.02 * sin(back * 7 - T * 1.7) * back - 0.05 * Heading * back * back + 0.35 * back * back;
    float spread = 0.008 + back * 0.11, off = (side - mid) / spread;
    if (abs(off) > 2.5) return 0;
    // Cerca de la tobera, una estela continua.
    float plume = exp(-back * 22) * exp(-off * off * 1.5) * 1.6 * (1 + 0.5 * Flare);
    if (plume > dith() * 1.1 + 0.05) return float4(plume > 0.9 ? CREAM : plume > 0.5 ? GOLD : AMBER, 1);
    // Una cinta como la cola de un cometa, que ondula.
    float ribbon = exp(-back * 2.2) * exp(-off * off * 2.2) * (0.5 + 0.22 * sin(back * 22 + T * 5)) * (1 + 0.8 * Flare);
    if (ribbon > dith() * 1.15 + 0.04) return float4(back < 0.15 ? GOLD : back < 0.4 ? AMBER : back < 0.65 ? ROSE : PLUM, 1);
    // Polvo de estrellas, que se va quedando atras.
    float2 q = float2(back * Rows - T * 0.3 * Rows * Speed, side * Rows) / 3, g = floor(q);
    float h = hash2(g + 0.5), life = exp(-back * 2.5) * exp(-off * off) * (1 + 1.5 * Flare);
    if (h > life * 0.55) return 0;
    float2 at = floor(hash22(g + 9.1) * 2.99);
    if (any(floor((q - g) * 3) != at)) return 0;
    float tw = 0.5 + 0.5 * sin(T * 7 + h * 90);
    float age = back / 0.85;
    return float4(age < 0.15 && tw > 0.3 ? CREAM : age < 0.4 ? GOLD : age < 0.7 ? AMBER : ROSE, 1);
}

// A command that ended well: a flare goes up from the stern and bursts.
float4 signal(float2 s) {
    if (!(Sh.w > 0 && Sh.x == 0 && Sh.z == 0 && Sh.y < 3)) return 0;
    float t = Sh.y, px = 1.0 / (Rows * Unit);
    float2 from = float2(-0.47, -0.15), at = from + float2(0.04 * min(t, 1.1), -0.42 * ease_out(t / 1.1));
    if (t < 1.1) {
        if (length(s - at) < px * 1.5) return float4(CREAM, 1);
        if (seg(s, at, at + float2(0.02, 0.08)) < px * 0.8 && dith() < 0.6) return float4(GOLD, 1);
        return 0;
    }
    // Estalla en doce rayos que se abren y caen.
    float b = t - 1.1, r = 0.03 + 0.13 * ease_out(b / 1.1), fall = b * b * 0.05;
    float2 o = s - at - float2(0, fall);
    if (dot(o, o) > (r + 0.02) * (r + 0.02) || dith() > 1.15 - b / 1.9) return 0;
    float a = atan2(o.y, o.x), k = round(a / (2 * PI) * 12);
    float2 dir = float2(cos(k * 2 * PI / 12), sin(k * 2 * PI / 12));
    if (seg(o, dir * r * 0.6, dir * r) < px * 0.9) return float4(b < 0.4 ? CREAM : b < 1.0 ? GOLD : ROSE, 1);
    if (length(o - dir * r) < px * 1.6) return float4(CREAM, 1);
    return 0;
}

// A command that failed: a jagged bolt from the sky down to the city, with a branch, in dots.
float4 bolt(float2 p) {
    if (Flash <= 0.08) return 0;
    float y0 = 0.08, y1 = 0.82;
    if (p.y < y0 || p.y > y1) return 0;
    float t = (p.y - y0) / (y1 - y0);
    float seed = Bolt.y;
    float d = abs(p.x - Bolt.x - 0.08 * (fbm(float2(t * 2.5, seed)) - 0.5) - 0.03 * (noise(float2(t * 16, seed + 4)) - 0.5)) * Rows;
    float tb = 0.3 + 0.15 * hash1(uint(seed * 7) + 3);
    if (t > tb && t < tb + 0.35) {
        float side = hash1(uint(seed * 7) + 5) > 0.5 ? 1 : -1, u = t - tb;
        float xb = Bolt.x + 0.08 * (fbm(float2(tb * 2.5, seed)) - 0.5) + side * u * 0.22 + 0.02 * (noise(float2(u * 30, seed + 2)) - 0.5);
        d = min(d, abs(p.x - xb) * Rows * (1 + u * 4));
    }
    if (d < 0.9) return float4(CREAM, 1);
    if (d < 2.2 && dith() < Flash) return float4(TEAL, 1);
    return 0;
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
    float bob = sin(T * 0.9);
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
    Cam = s2.xy;
    Dist = s2.z;
    Speed = max(State[3].x, 1);

    // El panel de la derecha.
    if (px.x >= H.x + H.z) {
        if (px.x < H.x + H.z + 4 * Cell.x) return term(px);
        float4 l = log_(px);
        if (l.a >= 0) return over(l, term(px));
        return term(px);
    }
    if (any(px < H.xy) || px.y >= H.y + H.w) return term(px);

    float4 under = px.x < H.x + Cell.x ? term(float2(H.x + 2.5 * Cell.x, px.y)) : term(px);
    float z = max(1, round(DOT * Scale));
    Dot = floor((px - H.xy) / z);
    Rows = floor(H.w / z);
    Aspect = H.z / H.w;
    float2 p = (Dot + 0.5) / Rows;

    // Teclas, comandos y musica.
    Flare = 0.9 * exp(-KeyTime * 2.2) * (KeyTime < 6) + 0.25 * (Shell.x > 0) + 0.5 * (Audio.y * Hear);
#ifdef FAKE_KEY
    Flare = 0.9 * exp(-FAKE_KEY * 2.2);     // segundos desde una tecla, para verlo en --check-design
#endif
    Sh = Shell;
#ifdef FAKE_SHELL
    Sh = float4(0, FAKE_SHELL.y, FAKE_SHELL.x, 1);
#endif
    bool failed = Sh.w > 0 && Sh.x == 0 && Sh.z != 0;
    Fail = failed ? saturate(1 - Sh.y / 2.2) : 0;
    float ft = Sh.y;
    Flash = failed && ft < 3 ? exp(-ft * 5) * 1.2 + exp(-abs(ft - 0.22) * 18) * 0.9 + exp(-abs(ft - 0.55) * 14) * 0.6 : 0;
    float bside = hash1(uint(Sh.w) + 11);
    Bolt = float2(Aspect * (bside < 0.5 ? 0.1 + bside * 0.3 : 0.62 + (bside - 0.5) * 0.4), Sh.w * 1.7);

    // Bordes que se deshacen.
    float2 edge = float2(min(p.x, Aspect - p.x), min(p.y, 1 - p.y));
    float rim = smoothstep(0, 0.14, edge.x) * smoothstep(0, 0.05, edge.y);
    bool keep = hash2(Dot + 9.1) < rim;

    // El cielo; el relampago lo alumbra.
    float4 col = 0;
    float sv = sky_light(p) * rim;
    // Dos reflectores del puerto barren el cielo.
    [unroll] for (int k = 0; k < 2; k++) {
        float2 from = float2(Aspect * (k == 0 ? 0.24 : 0.83), 0.8);
        float a = -PI / 2 + (k == 0 ? 0.42 : -0.38) * sin(T * (k == 0 ? 0.21 : 0.17) + k * 2.1) + (k == 0 ? -0.18 : 0.2);
        float2 dir = float2(cos(a), sin(a)), v = p - from;
        float along = dot(v, dir), across = abs(v.x * dir.y - v.y * dir.x);
        if (along > 0 && across < along * 0.045 + 0.004)
            sv += 1.6 * exp(-along * 1.9) * (1 - across / (along * 0.045 + 0.004)) * rim;
    }
    sv += Flash * 2.2 * exp(-abs(p.x - Bolt.x) * 2.5) * (0.3 + p.y) * rim;
    int si = step_of(sv, 5);
    if (si > 0) col = float4(Flash > 0.3 && si >= 3 && dith() < 0.5 ? TEAL : sky_color(si), 1);
    else if (si == 0 && keep) { float s = star(Dot); if (s > 0.25) col = float4(s > 0.8 ? CREAM : s > 0.5 ? TEAL : VIOLET, 1); }
    // Una segunda luna, chica.
    {
        float2 o = (p - float2(Aspect * 0.88, 0.11)) / 0.018;
        if (dot(o, o) < 1 && keep) col = float4(dot(o - float2(0.45, 0.2), o - float2(0.45, 0.2)) < 0.9 ? DEEP : ROSE, 1);
    }
    bool mhit;
    float4 mc = moon(p, mhit);
    if (mhit && keep) col = mc;
    float4 bl = bolt(p);
    if (bl.a > 0 && keep) col = bl;

    // La isla mas lejana, la ciudad de abajo: lejos, medio, cerca, y las islas de mas cerca.
    float4 is0 = island(p, 0);
    if (is0.a > 0 && keep) col = is0;
    float2 c0 = city(p, 0.05, 0.8, 0.1, 0.26, 0.006, 1, 3);
    if (c0.x > 0 && keep && !(c0.x == 4 && c0.y < 0.3)) col = float4(c0.x == 2 ? window_color(0, c0.y) : c0.x == 3 ? PLUM : c0.x == 4 ? ROSE : VIOLET, 1);
    // Bruma entre las capas.
    float fog = fbm(float2(p.x * 3 + T * 0.02, p.y * 18)) * smoothstep(0.66, 0.78, p.y) * smoothstep(0.9, 0.8, p.y);
    if (fog > 0.34 + dith() * 0.25 && keep) col = float4(PLUM, 1);
    float2 c1 = city(p, 0.075, 0.9, 0.06, 0.2, 0.018, 2, 4);
    if (c1.x > 0 && keep && !(c1.x == 4 && c1.y < 0.3)) col = float4(c1.x == 2 ? window_color(1, c1.y) : c1.x == 3 ? VIOLET : c1.x == 4 ? ROSE : DEEP, 1);
    float2 c2 = city(p, 0.12, 1.0, 0.03, 0.12, 0.045, 3, 5);
    if (c2.x > 0 && keep && !(c2.x == 4 && c2.y < 0.3)) col = float4(c2.x == 2 ? window_color(2, c2.y) : c2.x == 3 ? DEEP : c2.x == 4 ? ROSE : ABYSS, 1);
    [unroll] for (int j = 1; j < 3; j++) {
        float4 is = island(p, j);
        if (is.a > 0 && keep) col = is;
    }

    // El barco: donde esta, cuanto se inclina, que cuadros.
    ShipZ = min(SHIP_H * Rows / FRAME.y, 0.9 * Rows * Aspect / FRAME.x);
    float gust = failed ? 0.06 * exp(-ft * 0.9) * sin(ft * 3.2) : 0;
    Roll = 0.03 * sin(T * 0.9 + 1.2) * 0.5 + 0.006 * sin(T * 1.37 + 0.4) - 0.05 * clamp(s2.w, -1, 1) + gust;
    float W = Rows * Aspect;
    ShipC = float2(min(W * SHIP_AT.x, W * 0.5 + (W - FRAME.x * ShipZ) * 0.35) + Heading * Rows * 0.03 + Rows * 0.01 * sin(T * 0.37),
                   Rows * SHIP_AT.y + Rows * 0.014 * sin(T * 0.9) - Cam.y * Rows * 0.015);
    float fi = saturate(Heading * 0.5 + 0.5) * (COUNT - 1);
    F0 = min(uint(fi), uint(COUNT) - 1);
    F1 = min(F0 + 1, uint(COUNT) - 1);
    FW = smoothstep(0.2, 0.8, fi - F0);
    Axis = normalize(to_screen(meta_mix(BOW, BOW_M)) - to_screen(meta_mix(STERN, STERN_M)) + 1e-3);
    Across = float2(-Axis.y, Axis.x);
    if (Across.y < 0) Across = -Across;
    Unit = min(0.62, Aspect * 0.6);

    float4 w = wake(Dot);
    if (w.a > 0 && keep) col = w;
    float4 lf = lift(Dot);
    if (lf.a > 0 && keep) col = lf;
    float4 sh = ship(Dot);
    if (sh.a > 0 && keep) col = sh;
    float2 sp = to_screen(meta_mix(STERN, STERN_M)) / Rows - float2(0, 0.04);
    float4 sg = signal((p - sp) / Unit + float2(-0.47, -0.15));
    if (sg.a > 0) col = sg;

    return over(col, under);
}
