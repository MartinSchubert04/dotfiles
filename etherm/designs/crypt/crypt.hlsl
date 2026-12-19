// Crypt. A delver's view down a torch-lit corridor of a ruined crypt: brick walls eaten by moss, stone ribs,
// and at the end a gate with a dead knight standing guard, a hand on a greatsword planted in the floor.
// Everything is traced per dot (DOT screen pixels) against planes and boxes, lit by the torches and turned
// into a few flat colors per material with an ordered dither, like an old dungeon crawler.
//
// The knight is a real model, "Stelae knight" by Muru (sketchfab.com/3d-models/stelae-knight-
// 0a795ae613f2496e955974ca37bf1e94, CC BY 4.0), rendered in Blender to a sheet of frames from where the
// delver stands: no colors in it, only how each dot faces, what it is made of and how much it reflects, so
// the torches here light him and the palette paints him. Two clips: he breathes, and he raises the blade.
//
// It moves: the torches flicker and their light with them, embers rise, dust floats, the camera breathes,
// the knight breathes and sways and his eyes burn. A command that fails makes him raise his blade (his eyes
// go red and the blade glows); one that goes well flares his eyes. Typing is a draft that bends the flames; the bass makes them taller.
//
// At the right it draws the clock, the frames of the tablets, their names and the counters of commands
// (slain: went well, wounds: failed) in its own carved pixel font.
#ifndef DOT
#define DOT 4           // screen pixels per dot, at 96 dpi
#endif
#ifndef GOLD
#define GOLD float3(0.95, 0.66, 0.23)
#endif
#ifndef BONE
#define BONE float3(0.91, 0.86, 0.72)
#endif
#ifndef SOUL
#define SOUL float3(0.5, 0.92, 0.82)
#endif
#ifndef BLOOD
#define BLOOD float3(0.82, 0.29, 0.2)
#endif
#ifndef ASH
#define ASH float3(0.52, 0.48, 0.42)
#endif
#ifndef MOSS
#define MOSS float3(0.55, 0.6, 0.3)
#endif
#ifndef RAISE
#define RAISE -1        // test: seconds since a command failed (-1: the real ones)
#endif

// The corridor, in meters. The camera looks down +z from z = 0.
#define W 1.5           // half the width
#define CH 2.9          // ceiling
#define RIB0 0.6        // first stone rib
#define RIBS 2.4        // between ribs
#define RT 0.42         // how thick a rib is
#define RP 0.16         // how far it comes out
#define ZG 4.0          // the gate's wall
#define GT 0.4          // how thick it is
#define GW 0.82         // half the opening
#define GY 1.45         // where the arch starts
#define ZS 2.95         // the knight
#define KX -0.12        // where he stands (his hips), across
// La hoja (knight.png, la arma pack_crypt.py): cada clip en su franja, cuadros de FRAME px, ORIGIN = donde
// caen sus pies (el piso bajo las caderas) en px del cuadro; PPM px por metro de la escena.
#define PPM 64
#define BREATH 4.6      // segundos de cada respiracion
#define I_AT float2(0, 0)
#define I_FRAME float2(89, 175)
#define I_ORIGIN float2(31.2, 172.55)
#define I_COUNT 13
#define R_AT float2(0, 175)
#define R_FRAME float2(164, 179)
#define R_ORIGIN float2(87.75, 176.05)
#define R_COUNT 10
// Donde esta su cabeza en cada cuadro (px del cuadro), para los ojos.
static const float2 I_HEAD[13] = { float2(30.61, 72.51), float2(30.61, 72.5), float2(30.6, 72.46), float2(30.6, 72.4), float2(30.59, 72.34), float2(30.58, 72.27), float2(30.58, 72.2), float2(30.57, 72.14), float2(30.56, 72.09), float2(30.55, 72.06), float2(30.55, 72.03), float2(30.55, 72.02), float2(30.55, 72.02) };
static const float2 R_HEAD[10] = { float2(87.16, 75.95), float2(87.27, 76), float2(87.52, 76.1), float2(87.83, 76.25), float2(88.11, 76.39), float2(88.28, 76.48), float2(88.3, 76.49), float2(88.3, 76.49), float2(88.3, 76.49), float2(88.3, 76.49) };
#define ZF 15.0         // the end of the dark
#define EYE 1.05
#define FOCAL 1.25

// State[0]: when the last command failed, when the last went well, commands seen, 1 once started
// State[1]: slain, wounds, where the mouse looks (x, y)
// State[2], [3]: where the art is, the size of a cell
// State[4]: the flicker of each torch
// State[5]: blade raised (0..1), eyes flaring, draft, heat
#ifndef ETHERM_AUDIO
static const float4 Audio = 0, Beat = float4(0, 99, 0, 0);
float spectrum_at(float t) { return 0; }
float wave_at(float t) { return 0; }
#endif
static float Hear;

static const uint2 FONT[39] = { uint2(714286, 14899), uint2(135364, 14468), uint2(279086, 31812), uint2(475663, 15888), uint2(305544, 8479), uint2(539711, 14896), uint2(492590, 14897), uint2(139807, 4228), uint2(476718, 14897), uint2(1001006, 14864), uint2(4224, 132), uint2(0, 0), uint2(1033774, 17969), uint2(509487, 15921), uint2(34350, 14881), uint2(575023, 15921), uint2(492607, 31777), uint2(492607, 1057), uint2(951854, 31281), uint2(1033777, 17969), uint2(135310, 14468), uint2(270620, 6441), uint2(103729, 17701), uint2(33825, 31777), uint2(710513, 17969), uint2(708145, 17977), uint2(575022, 14897), uint2(509487, 1057), uint2(575022, 22837), uint2(509487, 17701), uint2(459838, 15888), uint2(135327, 4228), uint2(575025, 14897), uint2(575025, 4433), uint2(706097, 10933), uint2(141873, 17962), uint2(141873, 4228), uint2(139807, 31778), uint2(1038318, 334) };
static const uint WORD[48] = { 31, 19, 16, 11, 15, 16, 23, 33, 16, 29, 30, 12, 31, 14, 19, 16, 23, 31, 19, 16, 11, 34, 12, 29, 15, 16, 25, 30, 23, 12, 20, 25, 34, 26, 32, 25, 15, 30, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11 };
static const uint2 WORD_AT[5] = { uint2(0, 10), uint2(10, 7), uint2(17, 10), uint2(27, 5), uint2(32, 6) };

// The splash starts each of its 40 rows with a block whose color says which row it is (blue; red is 0x1a for
// the wide splash, 0x1b for the narrow one). Two of them are enough to know where everything is and the
// size of a cell, also after it scrolled. They are never seen: the overlay paints over them.
float2 told() { return Cell; }
static float4 H;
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
    float tall = row1 - row0 >= 4 ? (last - first) / (row1 - row0) : cell.y;
    if (abs(tall - cell.y) > 0.75) cell *= tall / cell.y;
    h = float4(Grid.x, last - (row1 - 1) * cell.y, (wide ? 104 : 64) * cell.x, 40 * cell.y);
}
void here(float4 h, float4 cell) { H = h; Cell_ = cell.xy; Wide = cell.z > 0; Hear = Focus * (h.z > 0); }

static const float3 TORCH[4] = {
    float3(-W + 0.1, 1.72, 1.8), float3(-1.1, 1.66, ZG - 0.2), float3(1.1, 1.66, ZG - 0.2), float3(W - 0.1, 1.72, 9.0)
};

[numthreads(256, 1, 1)] void update(uint mark_id : SV_GroupIndex) {
    scan_marks(mark_id, 256);
    if (mark_id != 0) return;
    float4 found;
    float2 size;
    locate(found, size);
    here(found, float4(size, found.z > 80 * size.x, 0));
    Next[2] = found;
    Next[3] = float4(size, Wide, 0);
    float4 a = Next[0], b = Next[1], m = Next[5];
    if (a.w == 0) a = float4(-99, -99, Shell.w, 1);
    if (Shell.w != a.z) {
        if (Shell.z != 0) { a.x = Time; b.y += 1; m.w = 1; } else { a.y = Time; b.x += 1; }
        a.z = Shell.w;
    }
    float t = RAISE >= 0 ? RAISE : Time - a.x;
    m.x = t < 0 || t > 4.4 ? 0 : t < 0.5 ? ease_out(t / 0.5) : t < 3.2 ? 1 : 1 - ease((t - 3.2) / 1.2);
    m.y = exp(-(Time - a.y) * 1.6);
    m.z = exp(-KeyTime * 1.4) * (Frame > 0);
    m.w *= exp(-Delta * 0.8);
    float4 f;
    [unroll] for (uint i = 0; i < 4; i++)
        f[i] = 0.8 + 0.15 * noise(float2(Time * 6.5, i * 17.3)) + 0.07 * noise(float2(Time * 19, i * 5.1 + 3))
             + m.z * 0.25 * (noise(float2(Time * 11, i * 9.7)) - 0.5) + 0.25 * Audio.y * Hear + 0.3 * m.w;
    // Hacia donde mira, si el mouse anda por el cuadro.
    float2 c = H.xy + H.zw / 2;
    float near = exp(-Mouse.z * 0.5) * (H.z > 0);
    float2 look = clamp((Mouse.xy - c) / max(H.zw, 1), -1, 1) * near;
    float soft = 1 - exp(-Delta * 2);
    b.zw += (look - b.zw) * (Frame == 0 ? 1 : soft);
    Next[0] = a;
    Next[1] = b;
    Next[4] = f;
    Next[5] = m;
}

// ---------------------------------------------------------------- colors
// Eight ramps of six, darkest first. The darkest is the same for all: the dark of the crypt.
static const uint PAL[54] = {
    0x0b0a0d, 0x1a1619, 0x2b2421, 0x42352a, 0x5f4a35, 0x8a653d,   // 0 stone
    0x0b0a0d, 0x121a10, 0x1e2c16, 0x33451f, 0x53622a, 0x7d8638,   // 1 moss
    0x0b0a0d, 0x3a3329, 0x6b604b, 0xa19275, 0xd2c39c, 0xf3e8c4,   // 2 bone
    0x0b0a0d, 0x1c1a1e, 0x302a2a, 0x4f3a2d, 0x7a5233, 0xa8703e,   // 3 rusted iron
    0x0b0a0d, 0x202329, 0x3a4048, 0x5d6670, 0x8f98a2, 0xc8ced4,   // 4 steel
    0x0b0a0d, 0x1d0c10, 0x321219, 0x4d1a1c, 0x6c2620, 0x8c3526,   // 5 cloth
    0x5a1a0c, 0x9a3412, 0xd0601c, 0xf39a2e, 0xffd45c, 0xfff4c8,   // 6 flame
    0x0b0a0d, 0x1a120d, 0x2e1f14, 0x47301c, 0x664426, 0x8a5c30,   // 7 wood
    0x0b0a0d, 0x2a1c10, 0x553614, 0x8f6020, 0xcf9330, 0xffd45c,   // 8 gold
};
float3 rgb(uint c) { return float3((c >> 16) & 255, (c >> 8) & 255, c & 255) / 255.0; }
static float2 Dot;     // the dot being drawn
static float DotM;     // how big a dot is at the knight, in meters
float3 ramp(uint r, float v) {
    float i = min(5, floor(saturate(v) * 5 + bayer(Dot)));
    return rgb(PAL[r * 6 + uint(i)]);
}
// The same, moved `off` steps (only where there is some light).
float3 ramp_off(uint r, float v, float off) {
    float i = min(5, floor(saturate(v) * 5 + bayer(Dot)));
    if (i > 0) i = clamp(i + off, 0, 5);
    return rgb(PAL[r * 6 + uint(i)]);
}
#define DARK rgb(0x0b0a0d)

// ---------------------------------------------------------------- the knight
float sd_seg(float2 p, float2 a, float2 b) { float2 pa = p - a, ba = b - a; return length(pa - ba * saturate(dot(pa, ba) / dot(ba, ba))); }
float sd_box(float2 p, float2 c, float2 h) { float2 d = abs(p - c) - h; return length(max(d, 0)) + min(max(d.x, d.y), 0); }
float sd_ell(float2 p, float2 c, float2 r) { return (length((p - c) / r) - 1) * min(r.x, r.y); }

static float Px;                     // half a dot, in meters at the knight
static float Sway, Raise;
static uint KFr;                     // the frame
static bool KUp;                     // from the clip where he raises the blade
static float2 EyeL, EyeR;

// Which frame and where his eyes are, for now.
void pose() {
    float t = Time;
    Raise = State[5].x;
    Sway = 0.012 * sin(t * 0.83) + 0.004 * sin(t * 2.1);
    float2 head, o;
    KUp = Raise > 0.002;
    if (KUp) {
        KFr = min(uint(R_COUNT) - 1, uint(round(Raise * (R_COUNT - 1))));
        head = R_HEAD[KFr]; o = R_ORIGIN;
    } else {
        // Respira: los cuadros van y vuelven (la mitad de una respiracion, de lleno a vacio).
        float ph = frac(t / BREATH), tri = 1 - abs(ph * 2 - 1);
        KFr = min(uint(I_COUNT) - 1, uint(round(tri * (I_COUNT - 1))));
        head = I_HEAD[KFr]; o = I_ORIGIN;
    }
    float2 h = float2(head.x - o.x, o.y - head.y) / PPM;
    float2 look = State[1].zw * 0.006 * float2(1, -1);
    EyeL = h + float2(-0.025, 0.044) + look;
    EyeR = h + float2(0.026, 0.044) + look;
    EyeL.x += KX + Sway * EyeL.y / 1.8;
    EyeR.x += KX + Sway * EyeR.y / 1.8;
}

// What the sheet has at `q` (meters from his feet): rgba as stored (a 0 where he is not).
float4 ksheet(float2 q) {
    float2 fr = KUp ? R_FRAME : I_FRAME;
    float2 sp = float2(q.x, -q.y) * PPM + (KUp ? R_ORIGIN : I_ORIGIN);
    if (any(sp < 0) || any(sp >= fr)) return 0;
    return image_at(0, (KUp ? R_AT : I_AT) + float2(KFr * fr.x, 0) + sp);
}

// The knight at `p` (meters, x across the corridor, y from the floor): 0 nothing, or what is there: 1 steel,
// 2 gold, 3 dark cloth, 4 the white of the tabard, 5 red, 6 leather, 7 the blade. `n`: how it faces (x right,
// y up, z to us); `alb`: how much it reflects (0..1, within its material).
uint knight(float2 p, out float3 n, out float alb) {
    n = float3(0, 0, 1);
    alb = 0;
    float2 q = p - float2(KX, 0);
    q.x -= Sway * q.y / 1.8;
    float4 v = ksheet(q);
    if (v.a < 0.5) return 0;
    float2 xy = v.xy * 2 - 1;
    n = float3(xy, sqrt(saturate(1 - dot(xy, xy))));
    uint b = uint(round(v.b * 255));
    alb = (b & 15) / 15.0;
    return b >> 4;
}
bool knight_in(float2 p) {
    float2 q = p - float2(KX, 0);
    q.x -= Sway * q.y / 1.8;
    return ksheet(q).a > 0.5;
}
// Which ramp and how bright each material is (the lowest and highest it reflects).
static const uint KRAMP[8] = { 0, 4, 8, 4, 2, 5, 7, 4 };
static const float2 KALB[8] = { float2(0, 0), float2(0.3, 0.7), float2(0.6, 1.0), float2(0.1, 0.26), float2(0.5, 0.85),
                                float2(0.7, 1.1), float2(0.45, 0.8), float2(0.45, 0.95) };
float bone(float2 p, float2 a, float2 b, float r) { return sd_seg(p, a, b) - max(r, Px); }
bool eye_at(float2 p) {
    float r = max(0.012, Px * 1.45);
    return length(p - EyeL) < r || length(p - EyeR) < r;
}

// ---------------------------------------------------------------- the corridor
static float3 O;          // the camera
static float3 HitP;       // where the corridor was hit, and what: 0 the floor
static uint HitKind;
bool open_at(float2 q) { return q.y > 0 && (q.y < GY ? abs(q.x) < GW : length(float2(q.x, q.y - GY)) < GW); }

// The light at P (facing N) from the torches, with the gate and the knight in the way.
float lit(float3 P, float3 N) {
    float sum = 0.02;
    float4 f = State[4];
    [unroll] for (uint i = 0; i < 4; i++) {
        float3 L = TORCH[i] + float3(0, 0.1, 0), v = L - P;
        float d2 = dot(v, v), l = f[i] * 1.5 / (0.3 + d2 * 1.1);
        l *= saturate(dot(N, v * rsqrt(d2)) * 0.75 + 0.25);
        // Del otro lado de la pared de la reja (lo que esta sobre ella cuenta como de este lado).
        if ((P.z > ZG + 0.02) != (L.z > ZG + 0.02)) {
            float k = (ZG - P.z) / (L.z - P.z);
            if (!open_at(lerp(P.xy, L.xy, k))) l *= 0.04;
        }
        if (i > 0 && i < 3 && P.z < ZS - 0.02) {
            float k = (ZS - P.z) / (L.z - P.z);
            if (knight_in(lerp(P.xy, L.xy, k))) l *= 0.15;
        }
        sum += l;
    }
    // La luz que lleva el que mira.
    float3 e = O - P;
    sum += 0.4 / (1 + dot(e, e) * 0.35) * saturate(dot(N, normalize(e)) * 0.7 + 0.3);
    return sum;
}

// Bricks. `uv` in meters along the surface; `far` the distance. x: steps of the ramp up or down (joints -2,
// some stones darker, the top edge of each stone lighter), y: moss (0 or 1). The light is dithered, the
// stones are not: that keeps them crisp.
float2 bricks(float2 uv, float2 size, float far, float salt, float wet) {
    float row = floor(uv.y / size.y);
    uv.x += frac(row * 0.5) * size.x + hash1(uint(row + 50 + salt)) * 0.1;
    float2 id = floor(uv / size), f = frac(uv / size);
    float joint = min(min(f.x, 1 - f.x) * size.x, min(f.y, 1 - f.y) * size.y);
    float dotm = far * 2 / (FOCAL * 200);
    bool gap = joint < max(0.018, dotm * 0.6) && far < 9;
    float h = hash2(id + salt), off = h < 0.22 ? -1 : h > 0.9 ? 1 : 0;
    off -= noise(uv * 1.3 + salt) < 0.28 ? 1 : 0;
    // Un borde mas claro arriba de cada piedra.
    off += f.y > 1 - dotm * 1.1 / size.y && far < 7 ? 1 : 0;
    float moss = fbm(uv * 1.7 + salt * 3.1) + wet;
    moss = moss > 0.66 || (gap && moss > 0.5) ? 1 : 0;
    return float2(gap ? -2 : clamp(off, -1, 1), moss);
}

// How bright (0..1 once lit) and which ramp, for the ray of `d`.
float3 corridor(float3 d, out float t) {
    t = 1e5;
    float3 N = 0;
    float2 uv = 0, size = float2(0.55, 0.28);
    float salt = 0, wet = 0, pale = 1;
    uint kind = 0;
    // Paredes, con las costillas de piedra que salen RP.
    {
        float sx = sign(d.x), t1 = (sx * W - O.x) / d.x, t0 = (sx * (W - RP) - O.x) / d.x;
        float z0 = O.z + d.z * t0, z1 = O.z + d.z * t1, k = round((z0 - RIB0) / RIBS);
        float tw = t1;
        float3 n = float3(-sx, 0, 0);
        uint kk = 1;
        if (k >= 0 && abs(z0 - RIB0 - k * RIBS) < RT / 2) { tw = t0; kk = 3; }
        else {
            float a = RIB0 + ceil((z0 - RIB0 - RT / 2) / RIBS) * RIBS - RT / 2;
            if (a > 0 && a < z1) { tw = (a - O.z) / d.z; n = float3(0, 0, -1); kk = 4; }
        }
        if (tw < t) { t = tw; N = n; kind = kk; }
    }
    // Techo.
    if (d.y > 0) {
        float t1 = (CH - O.y) / d.y, t0 = (CH - RP - O.y) / d.y;
        float z0 = O.z + d.z * t0, z1 = O.z + d.z * t1, k = round((z0 - RIB0) / RIBS);
        float tw = t1;
        float3 n = float3(0, -1, 0);
        uint kk = 2;
        if (k >= 0 && abs(z0 - RIB0 - k * RIBS) < RT / 2) { tw = t0; kk = 3; }
        else {
            float a = RIB0 + ceil((z0 - RIB0 - RT / 2) / RIBS) * RIBS - RT / 2;
            if (a > 0 && a < z1) { tw = (a - O.z) / d.z; n = float3(0, 0, -1); kk = 4; }
        }
        if (tw < t) { t = tw; N = n; kind = kk; }
    }
    // Piso.
    if (d.y < 0) { float tf = -O.y / d.y; if (tf < t) { t = tf; N = float3(0, 1, 0); kind = 0; } }
    // La pared de la reja: maciza fuera del arco; adentro del arco, su espesor.
    {
        float tg = (ZG - O.z) / d.z;
        float3 P = O + d * tg;
        if (tg < t) {
            if (!open_at(P.xy)) { t = tg; N = float3(0, 0, -1); kind = 5; }
            else {
                float3 Q = O + d * ((ZG + GT - O.z) / d.z);
                if (!open_at(Q.xy)) {
                    float tr = 1e5;
                    float3 n = 0;
                    if (d.x != 0) {
                        float tx = (sign(d.x) * GW - O.x) / d.x;
                        if (O.y + d.y * tx < GY) { tr = tx; n = float3(-sign(d.x), 0, 0); }
                    }
                    if (tr > 1e4) {
                        float2 o2 = O.xy - float2(0, GY), d2 = d.xy;
                        float a = dot(d2, d2), b = dot(o2, d2), c = dot(o2, o2) - GW * GW;
                        tr = (-b + sqrt(max(b * b - a * c, 0))) / a;
                        float2 at = o2 + d2 * tr;
                        n = float3(-normalize(at), 0);
                    }
                    if (tr < t) { t = tr; N = n; kind = 6; }
                }
            }
        }
    }
    if (O.z + d.z * t > ZF) { t = (ZF - O.z) / d.z; N = float3(0, 0, -1); kind = 7; }

    float3 P = O + d * t;
    HitP = P;
    HitKind = kind;
    float2 st;
    // Cada superficie, su aparejo.
    if (kind == 0) {
        float2 b = bricks(P.zx + float2(0, 3), float2(0.62, 0.5), t, 11, (abs(P.x) - 0.6) * 0.5 - 0.15);
        st = b;
        pale = 0.85;
    } else if (kind == 1) st = bricks(float2(P.z, P.y), size, t, P.x > 0 ? 3 : 5, (0.8 - P.y) * 0.35);
    else if (kind == 2) st = bricks(P.xz, float2(0.7, 0.45), t, 21, (abs(P.x) - 1) * 0.5 - 0.1);
    else if (kind == 3) { st = bricks(N.y != 0 ? P.zx : P.zy, float2(RT * 0.5, 0.34), t, 31, -0.15); pale = 1.15; }
    else if (kind == 4) {
        // La cara de la costilla que mira hacia aca: dovelas a lo largo del arco.
        bool wall = abs(P.x) > W - RP - 0.01 && P.y < CH - RP;
        st = bricks(float2(wall ? P.y : P.x + 7, 0.08), float2(0.36, 1), t, 41, -0.2);
        pale = 1.2;
    }
    else if (kind == 5) {
        float2 q = P.xy - float2(0, GY);
        float r = length(q);
        if (P.y > GY && r < GW + 0.3) {
            // Dovelas alrededor del arco, y la clave.
            float a = atan2(q.y, q.x) / PI * 9, f = frac(a);
            bool gap = min(f, 1 - f) * r * PI / 9 < max(0.016, t * 0.006) || r - GW > 0.28;
            st = float2(gap ? -2 : (abs(a - 4.5) < 0.5 || hash2(float2(floor(a), 9)) > 0.8) ? 1 : 0, 0);
            pale = 1.1;
        } else if (P.y <= GY && abs(P.x) < GW + 0.3) {
            st = bricks(float2(P.x * 0.2 + sign(P.x) * 3, P.y), float2(0.5, 0.3), t, 51, -0.3);
            pale = 1.1;
        } else st = bricks(P.xy, float2(0.75, 0.42), t, 61, (0.7 - P.y) * 0.4);
    } else if (kind == 6) st = bricks(float2(P.z * 2 + P.y, P.y + P.x), float2(0.3, 0.3), t, 71, -0.2);
    else { st = 0; pale = 0.4; }

    float light = lit(P, N) * pale;
    // Lejos todo se pierde.
    light *= exp(-max(0, t - 5) * 0.16);
    return float3(light, st.y, st.x);
}

// ---------------------------------------------------------------- torches, embers, dust
// A torch at `i` seen along d: rgb and how much (0: nothing), only if nearer than `far`.
float4 torch(uint i, float3 d, float far, inout float halo) {
    float3 T = TORCH[i];
    float tt = (T.z - O.z) / d.z;
    if (tt <= 0 || tt > far + 0.3) return 0;
    float2 q = (O + d * tt).xy - T.xy;
    float f = State[4][i], wind = State[5].z;
    float dotm = tt * 2 / (FOCAL * 200);
    // El resplandor alrededor de la llama.
    float2 g = q - float2(0, 0.12);
    halo = max(halo, f * 0.5 * exp(-dot(g, g) / (0.09 + 0.05 * f)) * (tt < far ? 1 : 0.6));
    if (tt > far) return 0;
    float wallward = i == 0 ? -1 : i == 3 ? 1 : 0;
    // El palo de madera y la copa de hierro.
    float stick = sd_seg(q, float2(0.05 * wallward, -0.26), float2(0, -0.02)) - max(0.018, dotm * 0.5);
    if (sd_box(q, float2(0, -0.02), float2(0.045, 0.025)) < 0) return float4(ramp(3, f * 0.55), 1);
    if (stick < 0) return float4(ramp(7, f * 0.5 + 0.1 * (q.x * wallward > 0)), 1);
    // La llama: una gota que se mueve, con lenguas que suben.
    float tall = 0.3 * f * (1 + 0.25 * Audio.y * Hear), y = q.y / tall;
    if (y < 0 || y > 1.15) return 0;
    float x = q.x - (0.04 * (noise(float2(y * 3 - Time * 4, i * 7)) - 0.5) + 0.06 * wind * sin(Time * 3 + i)) * y;
    float w = 0.075 * sqrt(saturate(y * 3)) * pow(saturate(1 - y), 0.7) + dotm * 0.3;
    float core = 1 - abs(x) / w;
    float licks = noise(float2(x * 40, y * 5 - Time * 7 + i * 3));
    float heat = core * (1.1 - y * 0.75) - licks * 0.35 + 0.1;
    if (core <= 0 || heat <= 0) return 0;
    return float4(ramp(6, heat * 1.15), 1);
}

// Embers that leave a torch: x, y, how bright.
float ember(uint i, float3 d, float far) {
    float3 T = TORCH[i];
    float tt = (T.z - O.z) / d.z;
    if (tt <= 0 || tt > far) return 0;
    float2 q = (O + d * tt).xy - T.xy;
    if (abs(q.x) > 0.3 || q.y < 0 || q.y > 0.95) return 0;
    float dotm = tt * 2 / (FOCAL * 200), got = 0;
    [unroll] for (uint k = 0; k < 3; k++) {
        float life = frac(Time * (0.35 + 0.1 * k) + hash1(i * 7 + k));
        uint n = uint(Time * (0.35 + 0.1 * k) + hash1(i * 7 + k));
        float2 at = float2(0.12 * (hash1(n * 3 + k + i * 11) - 0.5) + 0.05 * sin(life * 9 + k), 0.18 + life * 0.75);
        if (all(abs(q - at) < dotm * 0.55)) got = max(got, 1 - life);
    }
    return got;
}

// ---------------------------------------------------------------- the scene
float3 scene(float2 rel) {
    float z = max(1, round(DOT * Scale));
    float2 dims = floor(H.zw / z), dc = floor(rel / z);
    Dot = dc;
    // El marco de piedra del visor.
    float ring = min(min(dc.x, dc.y), min(dims.x - 1 - dc.x, dims.y - 1 - dc.y));
    if (ring < 4) {
        bool corner = (dc.x < 7 || dc.x > dims.x - 8) && (dc.y < 7 || dc.y > dims.y - 8);
        if (corner) {
            float2 c = float2(dc.x < 7 ? 3 : dims.x - 4, dc.y < 7 ? 3 : dims.y - 4), e = abs(dc - c);
            if (max(e.x, e.y) == 3) return DARK;
            if (all(e == 0)) return rgb(0xf3a93a);
            if (all(dc - c == -1)) return rgb(0xffd45c);
            return rgb(max(e.x, e.y) == 1 ? 0x2b2421 : 0x42352a);
        }
        if (ring == 0 || ring == 3) return DARK;
        bool lit_ = min(dc.x, dc.y) == ring;     // arriba y a la izquierda, mas claro
        if (ring == 1) return rgb(lit_ ? 0x8a653d : 0x42352a);
        return rgb(lit_ ? 0x5f4a35 : 0x2b2421);
    }
    pose();
    DotM = ZS / (FOCAL * dims.y / 2);
    float2 s = (dc + 0.5 - dims / 2) / (dims.y / 2) * float2(1, -1);
    float yaw = 0.012 * sin(Time * 0.37) + State[1].z * 0.07, pitch = -State[1].w * 0.05 + 0.01 * sin(Time * 1.25 + 1);
    O = float3(0.02 * sin(Time * 0.37), EYE + 0.022 * sin(Time * 1.25), 0);
    float3 d = normalize(float3(s, FOCAL));
    d.yz = float2(d.y * cos(pitch) + d.z * sin(pitch), d.z * cos(pitch) - d.y * sin(pitch));
    d.xz = float2(d.x * cos(yaw) + d.z * sin(yaw), d.z * cos(yaw) - d.x * sin(yaw));

    float t;
    float3 c = corridor(d, t);
    float vig = saturate(1.12 - 0.22 * dot(s * float2(0.75, 1), s * float2(0.75, 1)));
    float tone = 1 - exp(-c.x * 1.35 * vig);
    float3 col = ramp_off(c.y > 0.5 ? 1 : 0, tone * (c.y > 0.5 ? 0.9 : 1), c.z);
    float glow = 0, soul = 0;
    float ts = (ZS - O.z) / d.z;

    // Un charco: refleja la oscuridad, al caballero y las antorchas. Cada tanto cae una gota.
    if (HitKind == 0) {
        float3 P = HitP;
        float edge = length((P.xz - float2(0.12, 2.5)) / float2(0.62, 0.42)) + 0.4 * (noise(P.xz * 3.2) - 0.5);
        if (edge < 1) {
            float drop = frac(Time / 4.3), rr = length((P.xz - float2(0.3, 2.45)) * float2(1, 2.2));
            float ring = (rr - drop * 0.9) * 10;
            float3 r = float3(d.x + 0.02 * sin(rr * 70 - drop * 40) * exp(-ring * ring) * (1 - drop), -d.y, d.z);
            float3 keep = O;
            O = P + float3(0, 0.001, 0);
            float tr;
            float3 rc = corridor(r, tr);
            col = edge > 0.85 ? rgb(0x1a1619) : ramp(0, (1 - exp(-rc.x * 1.35)) * 0.6);
            // El caballero, oscuro en el agua.
            float ts2 = (ZS - O.z) / r.z;
            float2 k2 = (O + r * ts2).xy;
            if (ts2 > 0 && ts2 < tr && k2.x > KX - 1.5 && k2.x < KX + 1.1 && k2.y < 3.1) {
                Px = (ts + ts2) * DotM / ZS * 0.5;
                float3 n2;
                float a2;
                uint M2 = knight(k2, n2, a2);
                if (M2 > 0 && eye_at(k2)) col = lerp(SOUL, BLOOD, saturate(Raise * 1.5)) * 0.8;
                else if (M2 > 0) { col = ramp(KRAMP[M2], 0.2 + 0.18 * a2); tr = ts2; }
            }
            float g2 = 0;
            [unroll] for (uint i = 0; i < 4; i++) {
                float4 f = torch(i, r, tr, g2);
                if (f.a > 0) col = f.rgb * 0.8;
            }
            if (g2 > bayer(Dot) * 0.7 + 0.1 && dot(col, 1) < 0.5) col = rgb(0x2e160c);
            O = keep;
        }
    }

    // El caballero.
    float2 k = (O + d * ts).xy;
    if (ts < t && k.x > KX - 1.5 && k.x < KX + 1.1 && k.y > -0.05 && k.y < 3.1) {
        Px = ts * DotM / ZS * 0.5;
        float3 n;
        float alb;
        uint M = knight(k, n, alb);
        float fail = Raise, flare = State[5].y;
        float3 eyec = lerp(SOUL, BLOOD, saturate(fail * 1.5));
        if (M > 0) {
            float3 N = float3(n.xy, -n.z);
            float l = lit(float3(k, ZS - 0.05 * n.z), N);
            float2 ab = KALB[M];
            col = ramp(KRAMP[M], 1 - exp(-(l + 0.1) * lerp(ab.x, ab.y, alb) * 1.6));
            // La hoja arde cuando la levanta.
            if (M == 7 && fail > 0) {
                float g = fail * (0.45 + 0.25 * sin(Time * 7 + k.y * 9 - k.x * 5)) * (0.6 + 0.4 * alb);
                if (g > bayer(Dot) * 0.8 + 0.1) col = g > 0.55 + bayer(Dot) * 0.3 ? lerp(BLOOD, 1, 0.25) : BLOOD * 0.7;
            }
            // Los ojos, y la cara que alumbran.
            if (eye_at(k)) col = lerp(eyec, 1, 0.55 + 0.3 * flare);
            else {
                float2 e1 = k - EyeL, e2 = k - EyeR;
                float g = (exp(-dot(e1, e1) / 0.0009) + exp(-dot(e2, e2) / 0.0009)) * (0.5 + 0.4 * flare + 0.25 * Beat.x * Hear + 0.3 * fail);
                if (g > bayer(Dot) * 0.9 + 0.12) col = eyec * 0.45;
            }
            t = ts;
        } else {
            // Un borde oscuro, de un punto.
            float e = Px * 2;
            if (knight_in(k + float2(e, 0)) || knight_in(k - float2(e, 0)) || knight_in(k + float2(0, e)) || knight_in(k - float2(0, e)))
                col = DARK;
        }
        // El brillo de los ojos, alrededor.
        float2 e1 = k - EyeL, e2 = k - EyeR;
        soul = (exp(-dot(e1, e1) / 0.004) + exp(-dot(e2, e2) / 0.004)) * (0.45 + 0.5 * State[5].y + 0.4 * Raise);
    }

    // Restos de otro que bajo: un craneo y huesos contra la pared de la izquierda.
    {
        float tb = (2.25 - O.z) / d.z;
        float2 q = (O + d * tb).xy - float2(-1.12, 0);
        if (tb < t && abs(q.x) < 0.4 && q.y < 0.3) {
            Px = tb / (FOCAL * 100) * 0.5;
            float sk = sd_ell(q, float2(0.02, 0.1), float2(0.1, 0.088));
            sk = min(sk, sd_box(q, float2(0.03, 0.035), float2(0.055, 0.03)) - 0.01);
            float bn = min(bone(q, float2(-0.3, 0.02), float2(0.28, 0.075), 0.014), bone(q, float2(-0.26, 0.085), float2(0.3, 0.012), 0.014));
            [unroll] for (int e = 0; e < 4; e++) {
                float2 c = e == 0 ? float2(-0.3, 0.02) : e == 1 ? float2(0.28, 0.075) : e == 2 ? float2(-0.26, 0.085) : float2(0.3, 0.012);
                bn = min(bn, length(q - c) - max(0.026, Px));
            }
            float hole = min(length(q - float2(-0.015, 0.1)) - max(0.026, Px * 1.2), length(q - float2(0.06, 0.1)) - max(0.026, Px * 1.2));
            hole = min(hole, sd_box(q, float2(0.03, 0.052), float2(0.045, max(0.004, Px * 0.5))));
            float dd = min(sk, bn);
            if (dd < 0) {
                float l = lit(float3(q.x - 1.12, q.y, 2.25), float3(0.4, 0.5, -0.75));
                col = sk < 0 && hole < 0 ? DARK : ramp(2, 1 - exp(-l * (sk < 0 ? 1.3 : 0.9)));
                t = tb;
            } else if (dd < Px * 2) col = DARK;
        }
    }

    // Antorchas y su resplandor.
    float4 fl = 0;
    [unroll] for (uint i = 0; i < 4; i++) {
        float4 f = torch(i, d, t, glow);
        if (f.a > 0) fl = f;
    }
    if (fl.a > 0) return fl.rgb;
    float b = bayer(Dot);
    float lum = dot(col, float3(0.3, 0.55, 0.15));
    if (glow > b * 0.55 + 0.08 && lum < 0.16) col = glow > b * 0.3 + 0.45 ? rgb(0x5a2812) : rgb(0x2e160c);
    if (soul > b * 0.5 + 0.12 && lum < 0.12) col = lerp(SOUL, BLOOD, saturate(Raise * 1.5)) * 0.32;

    // Brasas y polvo.
    [unroll] for (uint j = 0; j < 4; j++) {
        float e = ember(j, d, t);
        if (e > 0) return ramp(6, 0.35 + e * 0.6);
    }
    float dotm = 1 / (FOCAL * 100);
    [loop] for (uint m = 0; m < 30; m++) {
        float3 h3 = float3(hash1(m * 3 + 1), hash1(m * 3 + 2), hash1(m * 3 + 3));
        float3 p = float3(-1.3 + 2.6 * h3.x + 0.12 * sin(Time * 0.23 + m), 0.2 + 2.5 * frac(h3.y + Time * 0.012 * (0.5 + h3.z)),
                          0.9 + 2.3 * h3.z + 0.1 * sin(Time * 0.17 + m * 2));
        float3 v = p - O;
        if (v.z * d.z <= 0 || length(v) > t) continue;
        float2 sp = v.xy / v.z * FOCAL, me = d.xy / d.z * FOCAL;
        if (all(abs(sp - me) < dotm * (v.z < 1.7 ? 1.8 : 1))) {
            float l = lit(p, normalize(O - p)) * (0.6 + 0.4 * sin(Time * (1 + h3.x) + m));
            return l > 0.9 ? rgb(0xffd45c) : l > 0.45 ? rgb(0xa8703e) : rgb(0x5f4a35);
        }
    }
    return col;
}

// ---------------------------------------------------------------- the panel
bool fbit(uint g, int2 p) {
    if (p.x < 0 || p.y < 0 || p.x > 4 || p.y > 6) return false;
    uint i = uint(p.y * 5 + p.x);
    uint2 m = FONT[g];
    return ((i < 20 ? m.x >> i : m.y >> (i - 20)) & 1) != 0;
}
// Is `f` (font pixels from the start of the line) on a glyph? Each glyph takes 6.
bool line_on(int2 f, uint g[10], uint n) {
    if (f.x < 0 || f.y < 0 || f.y > 6) return false;
    uint i = uint(f.x) / 6;
    return i < n && fbit(g[i], int2(f.x - int(i) * 6, f.y));
}
uint glyph_digit(uint v) { return v % 10; }

// A heading carved in a plaque: `fp` fine pixels, centered at `c` (fine), word `w`.
float4 plaque(int2 fp, int2 c, uint w) {
    uint g[10];
    uint2 at = WORD_AT[w];
    [unroll] for (uint i = 0; i < 10; i++) g[i] = i < at.y ? WORD[at.x + i] : 11;
    int wid = int(at.y) * 6 - 1;
    int2 o = int2(c.x - wid / 2, c.y - 3), f = fp - o;
    int2 e = int2(max(-3 - f.x, f.x - wid - 2), max(-2 - f.y, f.y - 8));
    if (max(e.x, e.y) > 0) return 0;
    if (line_on(f, g, at.y)) return float4(f.y < 2 ? rgb(0xffd45c) : GOLD, 1);
    if (line_on(f - 1, g, at.y)) return float4(rgb(0x5a1a0c), 1);
    if (max(e.x, e.y) == 0) return float4(rgb(0x8a653d), 1);
    if (max(e.x, e.y) == -1) return float4(DARK, 1);
    return float4(rgb(0x141114), 1);
}

float4 counter(int2 f, uint word, uint v, float3 ink) {
    uint g[10];
    uint2 at = WORD_AT[word];
    [unroll] for (uint i = 0; i < 10; i++) g[i] = i < at.y ? WORD[at.x + i] : 11;
    uint n = at.y + 4;
    g[at.y + 1] = v / 100 % 10; g[at.y + 2] = v / 10 % 10; g[at.y + 3] = v % 10;
    if (line_on(f, g, n)) return float4(uint(f.x) / 6 > at.y ? ink : ASH, 1);
    if (line_on(f - 1, g, n)) return float4(DARK, 1);
    return 0;
}

float4 panel(float2 lp) {
    float P = max(1, floor(Cell.y / 6.5));
    int2 fp = int2(floor(lp / P));
    float2 C = Cell;
    // El reloj, tallado en fuego.
    {
        float Pc = max(1, floor(min(24 * C.x / 60, 3 * C.y / 16)));
        float2 o = float2(C.x * 1, C.y * 2.5 - 7 * Pc);
        int2 f = int2(floor((lp - o) / Pc));
        if (f.x >= -2 && f.y >= -2 && f.x < 62 && f.y < 17) {
            uint h = uint(Clock.x) % 24, m = uint(Clock.y) % 60;
            uint g[10] = { h / 10, h % 10, 10, m / 10, m % 10, 11, 11, 11, 11, 11 };
            int2 u = int2(floor(float2(f) / 2));
            bool on = f.x >= 0 && f.y >= 0 && line_on(u, g, 5);
            if (on) {
                Dot = f;
                // Los dos puntos laten con los segundos.
                float v = 1 - f.y / 14.0 + 0.12 * (State[4].x - 0.85) - (u.x / 6 == 2) * 0.35 * (uint(Clock.z) & 1);
                return float4(ramp(6, 0.15 + v * 0.95), 1);
            }
            bool near = false;
            [unroll] for (int y = -1; y <= 1; y++) [unroll] for (int x = -1; x <= 1; x++) {
                int2 n = f + int2(x, y);
                near = near || (n.x >= 0 && n.y >= 0 && line_on(int2(floor(float2(n) / 2)), g, 5));
            }
            int2 sh = f - 2;
            bool shadow = sh.x >= 0 && sh.y >= 0 && line_on(int2(floor(float2(sh) / 2)), g, 5);
            if (near) return float4(DARK, 1);
            if (shadow) return float4(rgb(0x2e160c), 1);
        }
    }
    // Las tablillas: un marco de piedra, remaches en las esquinas y el nombre arriba.
    static const int3 TAB[3] = { int3(8, 15, 0), int3(17, 24, 1), int3(26, 34, 2) };
    [unroll] for (uint i = 0; i < 3; i++) {
        int3 tb = TAB[i];
        int x0 = int(round(C.x * 0.5 / P)) - 1, x1 = int(round(C.x * 49.5 / P)) + 1;
        int y0 = int(round(C.y * (tb.x - 0.5) / P)) - 1, y1 = int(round(C.y * (tb.y - 0.5) / P)) + 1;
        if (fp.x < x0 - 1 || fp.x > x1 + 1 || fp.y < y0 - 8 || fp.y > y1 + 1) continue;
        float4 pl = plaque(fp, int2((x0 + x1) / 2, y0 + 1), tb.z);
        if (pl.a > 0) return pl;
        int ring = min(min(fp.x - x0, x1 - fp.x), min(fp.y - y0, y1 - fp.y));
        if (ring < 0 || ring > 2) continue;
        int2 cc = int2(fp.x - x0 < 3 ? x0 + 1 : x1 - fp.x < 3 ? x1 - 1 : -99, fp.y - y0 < 3 ? y0 + 1 : y1 - fp.y < 3 ? y1 - 1 : -99);
        bool corner = (fp.x - x0 < 4 || x1 - fp.x < 4) && (fp.y - y0 < 4 || y1 - fp.y < 4);
        if (corner) {
            int2 cn = int2(fp.x - x0 < 4 ? x0 + 1 : x1 - 1, fp.y - y0 < 4 ? y0 + 1 : y1 - 1), e = abs(fp - cn);
            if (max(e.x, e.y) > 2) continue;
            if (max(e.x, e.y) == 2) return float4(DARK, 1);
            if (all(e == 0)) return float4(rgb(0xf3a93a), 1);
            return float4(rgb(0x42352a), 1);
        }
        bool top = min(fp.x - x0, fp.y - y0) == ring;
        if (ring == 1) return float4(rgb(top ? 0x8a653d : 0x42352a), 1);
        return float4(rgb(ring == 0 ? 0x1a1619 : 0x2b2421), 1);
    }
    // Lo que va del dia: comandos que salieron bien y que fallaron.
    {
        float2 o = float2(C.x * 3, C.y * 27 + 6 * P);
        int2 f = int2(floor((lp - o) / P));
        if (f.y >= -1 && f.y < 9) {
            float4 a = counter(f, 3, uint(State[1].x), BONE);
            if (a.a > 0) return a;
            float4 b = counter(f - int2(int(round(C.x * 24 / P)), 0), 4, uint(State[1].y), State[1].y > 0 ? BLOOD : BONE);
            if (b.a > 0) return b;
        }
    }
    return 0;
}

float4 overlay(float2 px) {
    here(State[2], State[3]);
    float4 h = H;
    if (h.z == 0 || px.y < Grid.y || px.y >= Grid.w || px.y < h.y || px.y >= h.y + h.w) return term(px);
    float2 pan = h.xy + float2((Wide ? 109 : 67) * Cell.x, 0);
    if (px.x >= pan.x - Cell.x && px.x < pan.x + 51 * Cell.x) {
        float4 c = panel(px - pan);
        return c.a > 0 ? over(c, term(px)) : term(px);
    }
    if (px.x < h.x || px.x >= h.x + h.z) return term(px);
    return float4(scene(px - h.xy), 1);
}
