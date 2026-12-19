// Detonation. A mushroom cloud in pixel art, made only of code: a fireball that rises and rolls into a cap,
// a stem of dust sucked up behind it, a base surge rolling over the ground, a shock ring, flying debris and
// embers. Every pixel is one of a dozen flat colors, mixed with Bayer dots. A shot lasts PERIOD seconds: it
// goes off, rises, lingers churning while it cools from white to red to smoke, thins out, and goes off again.
//
// It hears: the core flares with every beat. A command that fails flares it too (another shock ring and more
// debris), or sets off the next shot if the cloud is already fading. The panel at the right is the test
// site's readout: the local time in molten digits, the shot number, the countdown to the next one, and a
// seismograph that records blasts, failures and the music.
#ifndef PIX
#define PIX 4           // screen pixels per pixel of the drawing, at 96 dpi
#endif
#ifndef PERIOD
#define PERIOD 36       // seconds of a shot
#endif
#ifndef HORIZON
#define HORIZON 0.74    // where the ground starts, from the top of the drawing
#endif
#ifndef WHITE
#define WHITE float3(1.0, 0.945, 0.8)
#endif
#ifndef YELLOW
#define YELLOW float3(1.0, 0.827, 0.361)
#endif
#ifndef ORANGE
#define ORANGE float3(1.0, 0.541, 0.169)
#endif
#ifndef RED
#define RED float3(0.847, 0.263, 0.165)
#endif
#ifndef CRIMSON
#define CRIMSON float3(0.486, 0.122, 0.106)
#endif
#ifndef ASH
#define ASH float3(0.612, 0.545, 0.498)
#endif
#ifndef SOOT
#define SOOT float3(0.29, 0.231, 0.216)
#endif
#ifndef HAZARD
#define HAZARD float3(0.561, 0.416, 0.122)
#endif

// El humo, el cielo encendido, el piso y los cerros: tonos fijos, calidos.
static const float3 SMOKE[4] = { float3(0.149, 0.114, 0.125), float3(0.275, 0.208, 0.204), float3(0.443, 0.353, 0.329), float3(0.651, 0.553, 0.494) };
static const float3 GLOW1 = float3(0.165, 0.071, 0.086), GLOW2 = float3(0.29, 0.102, 0.094);
static const float3 GROUND = float3(0.086, 0.063, 0.063), GROUND2 = float3(0.118, 0.082, 0.078), HILL = float3(0.055, 0.043, 0.055);

#define SEIS 128        // samples of the seismograph
#define S0 8            // where they start in State

// State[0]: when this shot went off, Time + 1 of the last flare (0: none), commands seen, shots so far
// State[1]: next sample, magnitude, -, flares so far
// State[2], [3]: where the drawing is, the size of a cell
// State[8..]: the seismograph: value, envelope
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

[numthreads(256, 1, 1)] void update(uint mark_id : SV_GroupIndex) {
    scan_marks(mark_id, 256);
    if (mark_id != 0) return;
    float4 found;
    float2 size;
    locate(found, size);
    here(found, float4(size, found.z > 80 * size.x, 0));
    Next[2] = found;
    Next[3] = float4(size, Wide, 0);
    float4 a = Next[0], b = Next[1];
    if (Frame == 0) { a = float4(Time, 0, Shell.w, 1); b = 0; }
    float t = Time - a.x;
    if (t >= PERIOD) { float n = floor(t / PERIOD); a.x += PERIOD * n; a.w += n; }
    t = Time - a.x;
    // Un comando que falla: un fogonazo, o el tiro que sigue si la nube ya se va.
    if (Frame > 0 && Shell.w != a.z && Shell.z != 0 && found.z > 0) {
        if (t > 20) { a.x = Time; a.w++; } else { a.y = Time + 1; b.w++; }
    }
    a.z = Shell.w;
    t = Time - a.x;
    float fl = a.y > 0 ? Time + 1 - a.y : 99;

    // El sismografo: cuanto tiembla ahora.
    float env = 1.1 * exp(-t / 0.8) + 0.25 * exp(-t / 7) + 0.75 * exp(-fl / 0.6) + 0.045
              + Hear * (0.25 * Audio.y + 0.5 * Beat.x);
    float wig = sin(Time * 41.0) * 0.5 + (hash1(Frame * 31 + 7) - 0.5) * 1.2;
    uint i = uint(b.x) % SEIS;
    Next[S0 + i] = float4(clamp(env * wig, -1, 1), env, 0, 0);
    b.x = (i + 1) % SEIS;
    b.y = max(env, b.y * exp(-Delta * 0.45));
    Next[0] = a;
    Next[1] = b;
}

// ---------------------------------------------------------------------------------------------------------
// The shot. Units: the drawing is 100 tall; ground zero is (0, 0), y up.

static float T_;        // seconds since it went off
static float FL;        // seconds since the last flare
static float BOOST;     // how much the flare and the beat heat it
static float FIRE;      // how hot it is overall
static float HC, R_, A_, RB, HB, W_, SHEAR, FADE;

void shot() {
    T_ = Time - State[0].x;
    FL = State[0].y > 0 ? Time + 1 - State[0].y : 99;
#ifdef DEBUG_FLARE
    FL = fmod(Time, DEBUG_FLARE);
#endif
    float t = T_;
    FIRE = 1.4 * exp(-t / 1.8) + 0.6 * exp(-t / 11);
    BOOST = 1.1 * exp(-FL * 1.1) + 0.45 * (Beat.x * Hear);
    float rise = ease_out(t / 11);
    HC = lerp(4.5, 44, rise) + max(t - 11, 0) * 0.3;
    A_ = lerp(0, 8.5, ease_out(t / 0.7)) + 4.5 * ease_out((t - 0.5) / 11) + max(t - 11, 0) * 0.1;
    R_ = 14.5 * ease_out((t - 0.4) / 10) + max(t - 10, 0) * 0.18;
    RB = 48 * ease_out((t - 0.7) / 13);
    HB = 5 * saturate((t - 0.7) / 2.5);
    W_ = 4.2 * ease_out((t - 0.6) / 5);
    SHEAR = max(t - 8, 0) * 0.004;
    FADE = smoothstep(PERIOD - 13, PERIOD - 1.5, t);
}

float smin(float a, float b, float k) { float h = saturate(0.5 + 0.5 * (b - a) / k); return lerp(b, a, h) - k * h * (1 - h); }
float2 rot(float2 v, float a) { float s = sin(a), c = cos(a); return float2(c * v.x - s * v.y, s * v.x + c * v.y); }

// How far from the cloud (negative inside). `part`: 0 cap, 1 stem, 2 base, 3 the collar.
float cloud(float2 p, out float part, out float core) {
    float t = T_, x = p.x - SHEAR * max(p.y, 0) * max(p.y, 0) / 30, r = abs(x);
    float2 q = float2(x, p.y);
    // El hongo: bollos que ruedan alrededor del tubo del toro (arriba hacia afuera, abajo hacia adentro)
    // y otros que forman la cupula.
    float cap = 99, k = max(A_ * 0.16, 0.6);
    [unroll] for (int s = -1; s <= 1; s += 2) {
        [unroll] for (int i = 0; i < 7; i++) {
            float h = hash1(uint(i * 13 + (s + 1) * 50)), ph = i * (2 * PI / 7) - t * 0.28 + h * 0.6;
            float2 c = float2(s * (R_ + A_ * 0.7 * cos(ph)), HC + A_ * 0.6 * sin(ph));
            cap = smin(cap, length(q - c) - A_ * (0.44 + 0.16 * h + 0.05 * sin(t * 0.9 + i * 2.1)), k);
        }
        [unroll] for (int j = 0; j < 3; j++) {
            float h = hash1(uint(j * 7 + 91 + (s + 1) * 30));
            float2 c = float2(s * (R_ * (0.12 + 0.36 * j) + A_ * 0.1), HC + A_ * (0.62 - 0.1 * j) + 0.9 * sin(t * 0.37 + j * 2 + s));
            cap = smin(cap, length(q - c) - A_ * (0.5 + 0.14 * h), k);
        }
    }
    // Lo de adentro, para que no queden huecos. Con el hongo recien nacido (A_ 0, el primer cuadro y cada
    // tiro nuevo) por A_ daba 0 en todos lados y la nube era un rectangulo entero.
    float fill = (length(float2(r / max(R_ + A_ * 0.6, 0.1), (p.y - HC - A_ * 0.1) / max(A_ * 0.75, 0.1))) - 1) * max(A_, 1);
    cap = smin(cap, fill + 1, k);
    core = saturate(-fill / max(A_, 1) + (noise(q * 0.2 + float2(t * 0.3, 0)) - 0.5) * 0.7);
    cap += (noise(q * 0.38 + float2(0, -t * 0.6)) - 0.5) * 1.8 + (noise(q * 0.9 + 7) - 0.5) * 0.9;

    // El tallo: polvo que sube.
    float stem = 99;
    if (W_ > 0.05 && r < R_ + 18) {
        float top = HC - A_ * 0.3;
        float w = W_ * (1 + 1.6 * exp(-max(p.y, 0) / 2.8)) + pow(smoothstep(top - A_ * 2.8, top, p.y), 3) * R_ * 0.6;
        w *= 0.9 + 0.2 * noise(float2(p.y * 0.08 - t * 0.5, 3));
        stem = max(max(r - w, p.y - top), -p.y - 2.5);
        stem += (fbm(float2(x * 0.22 + 5, (p.y - t * 6.5) * 0.13)) - 0.5) * 3.2;
    }

    // El collar: un anillo de vapor alrededor del tallo, mientras sube.
    float collar = 99, life = saturate((t - 2.5) / 1.5) * (1 - saturate((t - 7.5) / 3));
    if (life > 0) {
        float cy = HC * 0.5 + 2, cw = (W_ * 2.2 + R_ * 0.45) * (0.8 + 0.25 * life);
        // Una lente: gruesa junto al tallo, en punta a los costados.
        collar = abs(p.y - cy) - 1.9 * (1 - pow(saturate(r / cw), 2)) + (1 - life) * 2;
        collar = max(collar, r - cw) + (noise(float2(x * 0.3 + t * 0.8, p.y * 0.6)) - 0.5) * 1.2;
    }

    // La base: polvo que rueda por el piso, hacia afuera.
    float base = 99;
    if (RB > 0.5 && p.y < 18) {
        float yy = p.y + 1.5;
        float roll = noise(float2(r * 0.13 - t * 0.9 + (x < 0 ? 31.7 : 0), 1.7));
        float prof = HB * (1 - pow(saturate(r / RB), 2.5)) * (0.55 + 0.7 * exp(-r / 8) + 0.6 * roll);
        base = max(max(yy - prof, -yy - 1.6 - r * 0.02), r - RB);
        base += (fbm(float2(r * 0.16 - t * 1.4 + (x < 0 ? 31.7 : 0), yy * 0.3)) - 0.5) * 4.6 + smoothstep(12, 26, t) * 2.5;
    }

    float all_ = smin(cap, smin(stem, base, 2), 2.5);
    all_ = min(all_, collar);
    part = collar <= all_ ? 3 : cap <= min(stem, base) ? 0 : stem <= base ? 1 : 2;
    // Se deshace al final.
    return all_ + FADE * 6;
}

float4 ramp_fire(float h, float dith) {
    int i = int(floor(saturate(h) * 5 + dith - 0.5));
    if (i < 0) return float4(CRIMSON, 1);
    return float4(i == 0 ? CRIMSON : i == 1 ? RED : i == 2 ? ORANGE : i == 3 ? YELLOW : WHITE, 1);
}
float3 ramp_smoke(float l, float dith) { return SMOKE[clamp(int(floor(l * 4 + dith - 0.5)), 0, 3)]; }

// Debris that flies out of a blast `ts` seconds ago: how hot the piece at `p` is.
float debris(float2 p, float su, float ts, uint salt) {
    if (ts > 2.9) return 0;
    float got = 0;
    [loop] for (uint i = 0; i < 22; i++) {
        uint k = salt * 131 + i * 7;
        float ang = lerp(0.2, PI - 0.2, hash1(k)), sp = 20 + 36 * hash1(k + 1), life = 1.5 + 1.3 * hash1(k + 2);
        if (ts > life) continue;
        float2 v0 = float2(cos(ang), sin(ang) * 1.15) * sp;
        [unroll] for (int j = 0; j < 4; j++) {
            float tt = max(ts - j * 0.035, 0);
            float2 q = float2(0, 5) + v0 * tt - float2(0, 17 * tt * tt);
            if (q.y > -3 && all(abs(p - q) < su * (j == 0 ? 0.95 : 0.5))) got = max(got, (1.1 - ts / life) * (1 - j * 0.22));
        }
    }
    return got;
}

// Embers that rise around the cloud.
float embers(float2 p, float su, float near) {
    if (near < -3 || near > 16 || p.y < 2) return 0;
    float sz = 6;
    float2 q = p - float2(0, Time * 4.2), c = floor(q / sz);
    float h = hash2(c + 3.7);
    if (h > 0.5) return 0;
    float2 at = (c + 0.2 + 0.6 * hash22(c + 9.1)) * sz + float2(sin(Time * 1.6 + h * 40) * 1.3, 0);
    if (any(abs(q - at) >= su * 0.5)) return 0;
    return (0.45 + 0.4 * sin(Time * (3 + 6 * h) + h * 30)) * saturate(1 - near / 16) * (FIRE + BOOST + 0.15) * (1 - FADE);
}

// The ring that runs over the ground and the dome of air above it, `ts` seconds after a blast.
float shock(float2 p, float su, float ts, out bool air) {
    air = false;
    if (ts > 2.6 || ts < 0) return 0;
    float rs = 70 * ease_out(ts / 2.4) + 2, k = 1 - ts / 2.6;
    float2 radii = float2(rs, rs * 0.11), o = float2(p.x, p.y + 0.6);
    float e = length(o / radii), far = abs(e - 1) * e / max(length(o / (radii * radii)), 1e-4);
    if (far < su * (p.y < -0.6 ? 0.9 : 0.5)) return k * (p.y < -0.6 ? 1 : 0.55);
    if (p.y > 0 && abs(length(p) - rs * 0.92) < su * 0.7) { air = true; return k * 0.8; }
    return 0;
}

float hills(float x) {
    return 1.2 + 4.5 * pow(noise(float2(x * 0.035 + 11, 2)), 2) + 1.5 * noise(float2(x * 0.11, 5)) + (abs(x) > 50 ? (abs(x) - 50) * 0.08 : 0);
}

float4 scene(float2 p, float2 ap, float su) {
    float dith = bayer(ap), t = T_;
    float part = 0, core = 0, D = 99;
    bool near_ = abs(p.x) < max(R_ + A_, RB) + 22 && p.y < HC + A_ * 1.6 + 16;
    if (near_) D = cloud(p, part, core);

    // El cielo: lo que alumbra el hongo, los cerros recortados, el piso.
    float flash = exp(-t * 6) * 2.2 + exp(-FL * 4) * 0.8;
    float glow = (FIRE * 0.9 + BOOST * 0.6) * exp(-max(D, 0) / 9) * (1 - FADE * 0.7)
               + (FIRE * 0.5 + flash) * exp(-abs(p.x) / 38 - max(p.y, 0) / 9) + flash * 0.5 * exp(-length(p) / 30);
    float4 col = 0;
    if (p.y >= 0) {
        float hy = hills(p.x);
        if (p.y < hy) {
            col = float4(p.y > hy - su && glow > 0.35 + dith * 0.3 ? CRIMSON : HILL, 1);
        } else {
            float g = glow * 1.6;
            int lv = int(floor(g + dith - 0.5));
            if (lv >= 3) col = float4(CRIMSON, 1);
            else if (lv == 2) col = float4(GLOW2, 1);
            else if (lv == 1) col = float4(GLOW1, 1);
        }
    } else {
        // El piso: surcos en perspectiva, con el reflejo del fuego.
        float depth = -p.y;
        float lit = (FIRE * 0.9 + BOOST * 0.5 + flash) * exp(-abs(p.x) / (14 + depth * 3)) * exp(-depth / 10);
        float furrow = noise(float2(p.x * 0.09 / (1 + depth * 0.12), depth * 0.85 + 3));
        col = float4(furrow > 0.55 ? GROUND2 : GROUND, 1);
        int lv = int(floor(lit * 2.2 + dith - 0.5));
        if (lv >= 2) col = float4(RED, 1);
        else if (lv == 1) col = float4(CRIMSON, 1);
    }

    // La onda expansiva.
    bool air;
    float sh = max(shock(p, su, t, air), 0);
    float sh2 = shock(p, su, FL, air);
    sh = max(sh, sh2);
    if (sh > dith * 0.9) col = air ? float4(SMOKE[3], 1) : ramp_fire(sh + 0.3, dith);

    // La nube.
    if (D < 0 && (FADE == 0 || fbm(p * 0.09 + float2(t * 0.15, -t * 0.1)) * 0.85 + dith * 0.25 > FADE * 1.05)) {
        float part_heat = part == 0 ? 1 : part == 1 ? 0.3 + 0.3 * smoothstep(HC * 0.5, HC, p.y) : part == 2 ? 0.3 : 0;
        float2 L = float2(-0.55, 0.83);
        float pp, cc;
        float lit = saturate(0.42 + (cloud(p + L * 2.4, pp, cc) - D) * 0.22);
        float inside = saturate(-D / 7);
        float under = exp(-length(float2(p.x, p.y - (HC - A_ * 0.6)) / float2(R_ + 6, 7)));
        float heat = (FIRE + BOOST) * part_heat * (0.15 + 0.9 * inside * inside + 0.55 * core) * (0.65 + 0.7 * noise(p * 0.22 + t * 0.4))
                   + (FIRE * 0.5 + BOOST * 0.8) * under * 0.6;
        heat *= 0.75 + 0.5 * lit;
        // Adentro del hongo sigue ardiendo, rojo, hasta que se deshace.
        if (part == 0) heat += 0.55 * smoothstep(0.05, 0.6, core) * (1 - FADE) * pow(1 - lit, 2) * (0.7 + 0.6 * noise(p * 0.3 - t * 0.5));
        if (heat > 0.17 + (dith - 0.5) * 0.05) col = ramp_fire((heat - 0.12) / 1.05, dith);
        else col = float4(ramp_smoke((part == 3 ? 0.35 + lit * 0.7 : part == 2 ? lit * 0.62 : lit) * (1 - 0.35 * FADE) + heat * 0.8, dith), 1);
    }

    // Brasas y escombros.
    float e = embers(p, su, D);
    float db = max(debris(p, su, t, uint(State[0].w)), debris(p, su, FL, 977 + uint(State[1].w)));
    float hot = max(e, db);
    if (hot > 0.12) col = ramp_fire(hot + 0.25, dith);
    return col;
}

// ---------------------------------------------------------------------------------------------------------
// The panel: digits in a 5x7 font of their own.

static const uint FONT[16 * 7] = {
    14, 17, 19, 21, 25, 17, 14,     // 0
    4, 12, 4, 4, 4, 4, 14,          // 1
    14, 17, 1, 2, 4, 8, 31,         // 2
    31, 2, 4, 2, 1, 17, 14,         // 3
    2, 6, 10, 18, 31, 2, 2,         // 4
    31, 16, 30, 1, 1, 17, 14,       // 5
    6, 8, 16, 30, 17, 17, 14,       // 6
    31, 1, 2, 4, 8, 8, 8,           // 7
    14, 17, 17, 14, 17, 17, 14,     // 8
    14, 17, 17, 15, 1, 2, 12,       // 9
    0, 24, 24, 0, 24, 24, 0,        // :
    31, 4, 4, 4, 4, 4, 4,           // T
    0, 0, 0, 31, 0, 0, 0,           // -
    17, 27, 21, 21, 17, 17, 17,     // M
    0, 0, 0, 0, 0, 24, 24,          // .
    0, 0, 0, 0, 0, 0, 0             // space
};
#define G_COLON 10
#define G_T 11
#define G_MINUS 12
#define G_M 13
#define G_DOT 14
uint advance(uint g) { return g == G_COLON || g == G_DOT ? 3 : 6; }
bool glyph_bit(uint g, int2 p) { return all(p >= 0) && p.x < 5 && p.y < 7 && (FONT[g * 7 + p.y] >> (4 - p.x)) & 1; }

// Which glyph of `s` (n of them) covers the font pixel `f`, and where inside it.
bool text_at(uint s[8], uint n, int2 f, out int2 in_, out uint g) {
    int x = f.x;
    in_ = 0; g = 15;
    [unroll] for (uint i = 0; i < 8; i++) {
        if (i >= n) break;
        int w = int(advance(s[i]));
        if (x >= 0 && x < w) { g = s[i]; in_ = int2(x, f.y); return glyph_bit(g, in_); }
        x -= w;
    }
    return false;
}

// Molten: white hot at the top, red at the bottom, in dots.
float4 molten(float2 px, float2 at, float z, uint s[8], uint n, float heat) {
    float2 o = px - at;
    int2 f = int2(floor(o / z)), in_;
    uint g;
    if (text_at(s, n, f, in_, g)) {
        float2 dot_ = floor(o / max(1, round(2 * Scale)));
        float h = 1.05 - (o.y / z) / 7 * 0.85 + heat * 0.5 + 0.08 * sin(Time * 2 + o.x * 0.05);
        return ramp_fire(h, bayer(dot_));
    }
    // Una sombra roja abajo a la derecha.
    float2 o2 = o - max(1, round(z / 4));
    int2 f2 = int2(floor(o2 / z));
    if (text_at(s, n, f2, in_, g)) return float4(CRIMSON, 1);
    return 0;
}

float4 seismograph(float2 px, float4 box) {
    float z = max(1, round(2 * Scale));
    float2 o = floor((px - box.xy) / z), n = floor(box.zw / z);
    float mid = floor(n.y / 2);
    // La traza: la muestra mas nueva a la derecha.
    float at = o.x / n.x * (SEIS - 1);
    uint newest = (uint(State[1].x) + SEIS - 1) % SEIS;
    uint i0 = (newest + SEIS - (SEIS - 1 - uint(at))) % SEIS, i1 = (i0 + SEIS - 1) % SEIS;
    float v0 = State[S0 + i0].x, v1 = State[S0 + i1].x;
    float y0 = mid - round(v0 * (mid - 1)), y1 = mid - round(v1 * (mid - 1));
    float age = 1 - o.x / n.x;
    if (o.y >= min(y0, y1) && o.y <= max(y0, y1)) return ramp_fire(1 - age * 1.1 + State[S0 + i0].y * 0.2, bayer(o));
    if (o.y == mid && uint(o.x) % 3 == 0) return float4(SOOT, 1);
    if (uint(o.x) % 24 == 0 && uint(o.y) % 2 == 0) return float4(SOOT, 1);
    return 0;
}

float4 panel(float2 px, out bool mine) {
    mine = false;
    float pc = Wide ? 109 : 67;
    // La hora, fundida.
    float z = floor(min(6 * Cell.y / 7, 47 * Cell.x / 27));
    float2 at = H.xy + float2(pc * Cell.x, 3 * Cell.y + floor((6 * Cell.y - 7 * z) / 2));
    if (all(px >= at) && px.x < at.x + 28 * z && px.y < at.y + 8 * z) {
        mine = true;
        uint h = uint(Clock.x), m = uint(Clock.y);
        uint s[8] = { h / 10, h % 10, G_COLON, m / 10, m % 10, 15, 15, 15 };
        return molten(px, at, z, s, 5, BOOST * 0.6);
    }
    // El numero de tiro y la cuenta regresiva.
    float zs = max(1, floor(Cell.y / 8));
    float row = H.y + 11 * Cell.y + floor((Cell.y - 7 * zs) / 2);
    float2 a1 = float2(H.x + (pc + 9) * Cell.x, row), a2 = float2(H.x + (pc + 38) * Cell.x, row);
    if (px.y >= row && px.y < row + 8 * zs) {
        if (px.x >= a1.x && px.x < a1.x + 14 * zs) {
            mine = true;
            uint n = uint(State[0].w) % 100;
            uint s[8] = { n / 10, n % 10, 15, 15, 15, 15, 15, 15 };
            return molten(px, a1, zs, s, 2, 0);
        }
        if (px.x >= a2.x && px.x < a2.x + 42 * zs) {
            mine = true;
            uint left = uint(ceil(max(PERIOD - T_, 0)));
            uint s[8] = { G_T, G_MINUS, left / 600 % 10, left / 60 % 10, G_COLON, left % 60 / 10, left % 10, 15 };
            return molten(px, a2, zs, s, 7, 0);
        }
    }
    // El sismografo, y su magnitud.
    float4 box = float4(H.x + (pc + 2) * Cell.x, H.y + 25 * Cell.y, 34 * Cell.x, 4 * Cell.y);
    if (all(px >= box.xy) && all(px < box.xy + box.zw)) { mine = true; return seismograph(px, box); }
    float zm = max(1, floor(2 * Cell.y / 8));
    float2 am = float2(H.x + (pc + 38) * Cell.x, H.y + 25 * Cell.y + floor((3 * Cell.y - 7 * zm) / 2));
    if (all(px >= am) && px.x < am.x + 32 * zm && px.y < am.y + 8 * zm) {
        mine = true;
        uint mag = uint(round(saturate(State[1].y / 1.6) * 75 + 18));
        uint s[8] = { G_M, 15, mag / 10, G_DOT, mag % 10, 15, 15, 15 };
        return molten(px, am, zm, s, 5, 0);
    }
    return 0;
}

float4 overlay(float2 px) {
    here(State[2], State[3]);
    if (H.z == 0 || px.y < Grid.y || px.y >= Grid.w) return term(px);
    shot();
    bool mine;
    float4 ui = panel(px, mine);
    if (mine) return over(ui, term(px));
    if (any(px < H.xy) || any(px >= H.xy + H.zw)) return term(px);

    // Debajo estan las marcas: ahi va el fondo.
    float4 under = px.x < H.x + Cell.x ? term(float2(H.x + 2.5 * Cell.x, px.y)) : term(px);
    float z = max(1, round(PIX * Scale));
    float2 ap = floor((px - H.xy) / z), art = floor(H.zw / z);
    // 100 de alto; si es angosto, la nube se achica para entrar.
    float su = max(100 / art.y, 92 / art.x);
    float2 p = float2((ap.x + 0.5 - art.x * 0.5) * su, (art.y - (1 - HORIZON) * 100 / su - ap.y - 0.5) * su);
    float4 col = scene(p, ap, su);
    // Los bordes se deshacen en puntos.
    float2 e = min(ap, art - 1 - ap);
    float rim = saturate(e.x / (art.x * 0.12)) * saturate(e.y / (art.y * 0.07));
    if (hash2(ap + 9.1) * 0.999 >= rim * rim * (3 - 2 * rim)) col.a = 0;
    return over(col, under);
}
