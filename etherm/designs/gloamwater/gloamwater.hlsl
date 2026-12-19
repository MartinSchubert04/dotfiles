// Gloamwater: a small night sea that lives behind the text.
//
//   Lanternlings  a shoal of glowing commas that flock (separation, alignment, cohesion), swim around the
//                 letters, scatter from a moving mouse, gather round it when it rests and come to look at
//                 the caret while you type.
//   Veils         a few slow bell creatures that pulse to rise and sink between pulses (on the beat, with music).
//   Motes         plankton that is almost invisible until something stirs the water: the mouse's wake,
//                 a wave of output, a command that ends.
//
// Everything follows the PC's clock: shafts of light and muted colors by day, brighter glow at night.
// It never draws on a letter (`behind`) and dims itself in the rows that hold text.
//
// State: 0..7 the world, 8..15 the mouse's wake, 16..175 a signature of each row of text (to notice output),
// 176..319 two float4 per creature (lanternlings first, then veils), 320.. tiles of the window with the
// lanternlings in each (so a pixel looks only at the few near it).

#ifndef INTENSITY
#define INTENSITY 1.0     // 0..2: how strong all of it is. 0.5 is barely there
#endif
#ifndef LUMENS
#define LUMENS 44         // lanternlings, up to 64
#endif
#ifndef VEILS
#define VEILS 3           // veils, up to 6
#endif
#ifndef SHAFTS
#define SHAFTS 1          // 0: no shafts of light by day
#endif
#ifndef AUDIO_PULSE
#define AUDIO_PULSE 1.0   // how much music makes them pulse (0: not at all)
#endif
#ifndef SLEEP_AFTER
#define SLEEP_AFTER 180   // seconds without keys or mouse before the sea goes quiet
#endif
#ifndef LUMEN
#define LUMEN float3(0.36, 0.80, 0.78)
#endif
#ifndef LANTERN
#define LANTERN float3(1.00, 0.88, 0.62)
#endif
#ifndef LUMEN_DAY
#define LUMEN_DAY float3(0.72, 0.85, 0.81)
#endif
#ifndef VEIL
#define VEIL float3(0.77, 0.61, 1.00)
#endif
#ifndef MOTE
#define MOTE float3(0.40, 0.84, 1.00)
#endif
#ifndef EMBER
#define EMBER float3(1.00, 0.42, 0.30)
#endif
#ifndef BLOOM
#define BLOOM float3(0.55, 0.96, 0.69)
#endif
#ifndef DUSK
#define DUSK float3(0.95, 0.70, 0.54)
#endif
// Pretend events, for --check-design (leave them out in use):
// FAKE_HOUR h; FAKE_MOUSE [x 0..1, y 0..1, when] (sweeps in for 1.2 s, then rests there);
// FAKE_TYPING [from, to]; FAKE_BURST when; FAKE_SHELL [when, exit code]; FAKE_FOCUS 0 or 1.

#define NL min(LUMENS, 64)
#define NV min(VEILS, 6)
#define NC (NL + NV)
#define S_TRAIL 8
#define S_ROWS 16
#define MAX_ROWS 160
#define MAX_COLS 512
#define S_CRE 176
#define S_TILES 320     // 1024 tiles: which lanternlings touch each one (4 x 16 bits)
#define MAX_TILES 1024

// --- What happens, real or pretended ---

float4 mouse_in() {
#ifdef FAKE_MOUSE
    float2 to = lerp(Grid.xy, Grid.zw, FAKE_MOUSE.xy);
    float t = Time - FAKE_MOUSE.z;
    if (t < 0) return float4(-1, -1, Time, 0);
    float k = saturate(t / 1.2);
    float2 from = to - (Grid.zw - Grid.xy) * float2(0.35, -0.12);
    float2 p = lerp(from, to, ease(k)) + float2(0, sin(k * 9) * 30 * Scale * (1 - k));
    return float4(p, k < 1 ? 0 : t - 1.2, 0);
#else
    return Mouse;
#endif
}

float key_time() {
#ifdef FAKE_TYPING
    if (Time >= FAKE_TYPING.x && Time <= FAKE_TYPING.y) return frac(Time * 6) * 0.17;
    if (Time > FAKE_TYPING.y) return Time - FAKE_TYPING.y;
#endif
    return KeyTime;
}

float4 shell_in() {
#ifdef FAKE_SHELL
    return Time >= FAKE_SHELL.x ? float4(0, Time - FAKE_SHELL.x, FAKE_SHELL.y, 1) : float4(0, Time, 0, 0);
#else
    return Shell;
#endif
}

float focus_in() {
#ifdef FAKE_FOCUS
    return FAKE_FOCUS;
#else
    return Focus;
#endif
}

float hour_now() {
#ifdef FAKE_HOUR
    return FAKE_HOUR;
#else
    return Clock.x + Clock.y / 60 + Clock.z / 3600;
#endif
}

float2 caret() {
    return Cursor.z > 0 ? Cursor.xy + Cursor.zw * 0.5 : float2((Grid.x + Grid.z) * 0.5, Grid.w - Cell.y);
}

// Seconds since t, never negative (Time wraps once a day).
float since(float t) { float a = Time - t; return a < 0 ? 1e4 : a; }

// --- The simulation ---

groupshared uint gOcc[MAX_COLS * MAX_ROWS / 32];
groupshared uint gRowN[MAX_ROWS], gRowH[MAX_ROWS];
groupshared uint gChanged;
groupshared float4 gA[128], gB[128];
groupshared float4 gW[6];
groupshared uint gCols, gRows;
groupshared uint gTile[MAX_TILES * 2];

// Tiles of the window, so there are never more than MAX_TILES.
float tile_size() { return max(64 * Scale, ceil(sqrt(Size.x * Size.y / 900.0))); }
uint2 tiles() { return uint2(ceil(Size / tile_size())); }
#define REACH 28

bool occupied(int2 c) {
    if (c.x < 0 || c.y < 0 || c.x >= int(gCols) || c.y >= int(gRows)) return false;
    uint i = uint(c.y) * gCols + uint(c.x);
    return (gOcc[i >> 5] >> (i & 31)) & 1;
}

// Away from the letters near p: cells within `reach` columns and `reach / 2` rows.
float2 text_push(float2 p, float radius, int reach, out float inside) {
    float2 cell = max(Cell, 1);
    int2 c0 = int2(floor((p - Grid.xy) / cell));
    float2 f = 0;
    inside = occupied(c0) ? 1 : 0;
    int ry = max(1, reach / 2);
    for (int y = -ry; y <= ry; y++) {
        for (int x = -reach; x <= reach; x++) {
            int2 c = c0 + int2(x, y);
            if (!occupied(c)) continue;
            float2 d = p - (Grid.xy + (float2(c) + 0.5) * cell);
            float l = length(d);
            if (l < radius) f += (l > 0.01 ? d / l : float2(0, -1)) * (1 - l / radius) * (1 - l / radius);
        }
    }
    return f;
}

// Back inside the grid, softly.
float2 walls(float2 p, float margin) {
    float2 lo = Grid.xy + margin, hi = Grid.zw - margin;
    float2 f = 0;
    f.x += saturate((lo.x - p.x) / margin) - saturate((p.x - hi.x) / margin);
    f.y += saturate((lo.y - p.y) / margin) - saturate((p.y - hi.y) / margin);
    return f;
}

// World: thread 0, once per frame. Leaves what the creatures need in gW.
void world(bool fresh, bool resized) {
    float4 g0 = Next[0], g1 = Next[1], g2 = Next[2], g3 = Next[3], g4 = Next[4], g5 = Next[5], g6 = Next[6];
    float dt = max(Delta, 1e-4);
    float4 sh = shell_in();
    float4 m = mouse_in();
    float rows = float(gRows);
    if (fresh) {
        g0 = float4(1, sh.w, 0, -100);
        g1 = float4(0, 0, -100, 0);
        g2 = float4(0, 0, -100, 0);
        g3 = float4(m.xy, 0, 0);
        g4 = 0;
        g5 = float4(Size, 0, 0);
        g6 = float4(m.xy, 0, 0);
        for (uint i = 0; i < 8; i++) Next[S_TRAIL + i] = float4(-1e4, -1e4, -100, 0);
    }

    // Output: how many rows changed, against how many usually change (a live picture changes some always).
    // A resize changes every row: not output.
    float flux = (fresh || resized) ? g0.z : float(gChanged);
    bool burst = !fresh && flux >= max(3, g0.z + max(3, rows * 0.15)) && since(g0.w) > 0.9;
    float strength = saturate((flux - g0.z) / max(rows, 1) * 2.5);
    g0.z = lerp(g0.z, flux, 1 - exp(-dt * 1.2));
#ifdef FAKE_BURST
    if (Time >= FAKE_BURST && Time - dt < FAKE_BURST) { burst = true; strength = 1; }
#endif
    if (burst) {
        g1 = float4(caret(), Time, max(strength, 0.45));
        g0.w = Time;
    }

    // A command ended: well (1) or not (-1).
    if (!fresh && sh.w != g0.y) {
        g2 = float4(caret(), Time, sh.z == 0 ? 1 : -1);
        g0.y = sh.w;
    }

    // The mouse: moving (scatter), resting inside (gather), or away.
    bool inside = all(m.xy >= Grid.xy) && all(m.xy <= Grid.zw);
    float moved = length(m.xy - g6.xy);
    float inst = fresh ? 0 : moved / dt;
    g3.z = (inside && m.z < 0.3) ? lerp(g3.z, inst, 0.35) : g3.z * exp(-dt * 6);
    g3.xy = m.xy;
    float gather = (inside && m.z > 1.2 && m.z < 45) ? 1 : 0;
    g3.w = lerp(g3.w, gather, 1 - exp(-dt * (gather > g3.w ? 1.2 : 2.5)));
    g6.xy = m.xy;
    // Its wake: a point every 14 px while it moves.
    uint w = uint(g5.w) & 7;
    float4 lastp = Next[S_TRAIL + ((w + 7) & 7)];
    if (inside && m.z < 0.3 && length(m.xy - lastp.xy) > 14 * Scale) {
        Next[S_TRAIL + w] = float4(m.xy, Time, saturate(g3.z / (700 * Scale)));
        g5.w = float((w + 1) & 7);
    }

    // Typing, quiet, day.
    float kt = key_time();
    float typing = (kt < 2.5 && Cursor.z > 0) ? 1 : 0;
    g4.x = lerp(g4.x, typing, 1 - exp(-dt * (typing > g4.x ? 4 : 0.7)));
    float idle = min(kt, inside ? m.z : kt);
    float quiet = idle > SLEEP_AFTER ? 1 : 0;
    g4.y = lerp(g4.y, quiet, 1 - exp(-dt * (quiet > g4.y ? 0.15 : 2)));
    float h = hour_now();
    float day = smoothstep(5.5, 8.0, h) * (1 - smoothstep(17.5, 20.0, h));
    float dusk = exp(-pow((h - 7.0) / 1.1, 2)) + exp(-pow((h - 19.0) / 1.1, 2));
    g4.z = fresh ? day : lerp(g4.z, day, 1 - exp(-dt * 0.5));
    g4.w = fresh ? dusk : lerp(g4.w, dusk, 1 - exp(-dt * 0.5));
    g5.xy = Size;

    Next[0] = g0; Next[1] = g1; Next[2] = g2; Next[3] = g3; Next[4] = g4; Next[5] = g5; Next[6] = g6;
    gW[0] = g1; gW[1] = g2; gW[2] = g3; gW[3] = g4; gW[4] = float4(fresh ? 1 : 0, kt, sh.x, sh.y);
}

void lanternling(uint i, bool fresh) {
    float4 a = gA[i], b = gB[i];
    float S = Scale, dt = max(Delta, 1e-4);
    uint key = i * 7919 + uint(Seed * 65536);
    if (fresh || any(a.xy < Grid.xy - 40) || any(a.xy > Grid.zw + 40) || any(isnan(a))) {
        float2 r = float2(hash1(key + 1), hash1(key + 2));
        a.xy = lerp(Grid.xy + 20 * S, Grid.zw - 20 * S, float2(r.x, 0.35 + 0.65 * r.y));
        float ang = hash1(key + 3) * 2 * PI;
        a.zw = float2(cos(ang), sin(ang)) * 30 * S;
        b = float4(hash1(key + 4), 0, 0, hash1(i * 131 + 17));
    }
    float2 p = a.xy, v = a.zw;
    float4 rip = gW[0], sh = gW[1], mo = gW[2], md = gW[3];
    float typing = md.x, quiet = md.y;
    float focus = focus_in();
    float pers = b.w;
    float2 F = 0;

    // The shoal.
    float2 sep = 0, ali = 0, coh = 0;
    float na = 0, nc = 0;
    for (uint j = 0; j < NL; j++) {
        if (j == i) continue;
        float2 d = gA[j].xy - p;
        float l2 = dot(d, d);
        if (l2 < 18 * 18 * S * S && l2 > 0.01) sep -= d / l2 * 18 * S;
        if (l2 < 60 * 60 * S * S) { ali += gA[j].zw; na++; }
        if (l2 < 75 * 75 * S * S) { coh += d; nc++; }
    }
    F += sep * 55;
    if (na > 0) F += (ali / na - v) * 0.6;
    if (nc > 0) F += (coh / nc) * 0.22;
    // Veils: give them room.
    for (uint k = NL; k < NC; k++) {
        float2 d = p - gA[k].xy;
        float l = length(d);
        if (l < 55 * S && l > 0.01) F += d / l * (1 - l / (55 * S)) * 90 * S;
    }

    // Wandering, each its own way.
    F += curl(p / (260 * S) + float2(Time * 0.02, pers * 13)) * 26 * S;

    // Around the letters.
    float inside;
    F += text_push(p, 46 * S, 4, inside) * 260 * S;
    F += walls(p, 36 * S) * 220 * S;
    // Gently down while quiet: the shoal rests near the bottom.
    F.y += quiet * 10 * S;

    // The mouse: away while it moves, round it while it rests.
    float2 dm = p - mo.xy;
    float lm = length(dm);
    float moving = saturate(mo.z / (120 * S));
    if (moving > 0 && lm < 150 * S && lm > 0.01) {
        float k = (1 - lm / (150 * S));
        F += dm / lm * k * k * 1600 * S * moving;
        b.y = max(b.y, k * moving);
        b.z = max(b.z, 0.6 * k * moving);
    }
    if (mo.w > 0.01 && pers < 0.8) {
        // Each its own place on a slow ring around it (wider ones further out, turning the other way).
        float ring = (46 + 60 * frac(pers * 5.7)) * S;
        float ang = pers * 37.0 + Time * (frac(pers * 3.3) > 0.5 ? 0.25 : -0.18);
        float2 target = mo.xy + float2(cos(ang), sin(ang) * 0.75) * ring;
        F += (target - p) * 0.8 * mo.w;
    }

    // While you type, the curious ones come to look, just ahead of the caret.
    if (typing > 0.01 && pers < 0.55 && Cursor.z > 0) {
        float2 target = caret() + float2(Cell.x * (3 + 9 * frac(pers * 7.3)), Cell.y * (frac(pers * 3.1) - 0.3) * 2.2);
        F += (target - p) * 1.4 * typing;
    }

    // A wave of output pushes them outward.
    float age = since(rip.z);
    if (age < 2.5) {
        float r = age * 420 * S, l = length(p - rip.xy);
        float hit = exp(-pow((l - r) / (40 * S), 2)) * rip.w * exp(-age * 0.8);
        if (l > 0.01) F += (p - rip.xy) / l * hit * 900 * S;
        b.z = max(b.z, hit);
    }
    // A command ended: a happy swirl, or a startle away from it.
    float sa = since(sh.z);
    if (sa < 1.6) {
        float2 d = p - sh.xy;
        float l = max(length(d), 1);
        float near = 1 / (1 + l / (260 * S));
        if (sh.w > 0) F += float2(-d.y, d.x) / l * near * 260 * S * (1 - sa / 1.6);
        else if (sa < 0.7) { F += d / l * near * 1400 * S; b.y = max(b.y, near); }
    }
    // A little kick on the beat.
#ifdef ETHERM_AUDIO
    F += normalize(v + 1e-4) * Beat.x * Beat.w * 30 * S * AUDIO_PULSE;
#endif

    v += F * dt;
    float s = length(v);
    float busy = (gW[4].z > 0 && gW[4].w > 1) ? 0.7 : 1;
    float cruise = (26 + 18 * pers) * S * lerp(1, 0.35, quiet) * lerp(0.6, 1, focus) * busy;
    float top = lerp(80 * S, 320 * S, b.y);
    float want = clamp(lerp(s, cruise, 1 - exp(-dt * 0.7)), 6 * S, top);
    v = s > 0.001 ? v / s * want : float2(cruise, 0);
    // Inside a word they slow down and get out.
    v *= lerp(1, 0.97, inside);
    p += v * dt;

    b.x = frac(b.x + dt * (0.6 + 0.8 * pers));
    b.y = max(b.y - dt * 0.8, 0);
    b.z = max(b.z - dt * 1.1, 0);
    Next[S_CRE + 2 * i] = float4(p, v);
    Next[S_CRE + 2 * i + 1] = b;
}

// a: x, y, velocity. b: pulse (0..1), heading (radians, 0 is up), flinch, which one.
void veil(uint i, bool fresh) {
    float4 a = gA[i], b = gB[i];
    float S = Scale, dt = max(Delta, 1e-4);
    uint key = i * 4513 + uint(Seed * 65536);
    if (fresh || any(a.xy < Grid.xy - 80) || any(a.xy > Grid.zw + 80) || any(isnan(a))) {
        float2 r = float2(hash1(key + 1), hash1(key + 2));
        a.xy = lerp(Grid.xy + 60 * S, Grid.zw - 60 * S, float2(r.x, 0.4 + 0.6 * r.y));
        a.zw = 0;
        b = float4(hash1(key + 3), (hash1(key + 4) - 0.5) * 0.6, 0, hash1(i * 97 + 3));
    }
    float2 p = a.xy, v = a.zw;
    float4 mo = gW[2], sh = gW[1], md = gW[3];
    float focus = focus_in();

    // Where it would like to go: wander at its own depth (low in the window, where the text is not),
    // away from text, walls and a moving mouse.
    float home = lerp(Grid.y, Grid.w, 0.5 + 0.35 * b.w + 0.1 * sin(Time * 0.02 + b.w * 9));
    float2 want = float2(curl(p / (400 * S) + float2(b.w * 9, Time * 0.01)).x * 1.4,
                         clamp((home - p.y) / max((Grid.w - Grid.y) * 0.25, 1), -1, 1) * 0.8 - 0.1);
    float inside;
    want += text_push(p, 70 * S, 6, inside) * 3;
    want += walls(p, 80 * S) * 4;
    float2 dm = p - mo.xy;
    float lm = length(dm);
    if (mo.z > 60 * S && lm < 180 * S && lm > 0.01) want += dm / lm * 3 * (1 - lm / (180 * S));
    // Room between veils.
    float2 apart = 0;
    for (uint k = NL; k < NC; k++) {
        if (k == i) continue;
        float2 d = p - gA[k].xy;
        float l = length(d);
        if (l < 130 * S) apart += (l > 0.01 ? d / l : float2(1, 0)) * (1 - l / (130 * S));
    }
    want += apart * 2.5;
    // It leans toward where it goes; up or down comes from how hard it pulses.
    float goal = atan2(want.x, 1) * 0.8;
    float turn = goal - b.y;
    turn = turn - 2 * PI * round(turn / (2 * PI));
    b.y += clamp(turn, -0.35 * dt, 0.35 * dt);
    b.y = clamp(b.y, -0.7, 0.7);

    // A pulse: a quick squeeze that pushes it along its heading; on a beat, sooner.
    float period = lerp(3.6, 5.6, b.w) * lerp(1.5, 1, focus) * lerp(1.6, 1, 1 - md.y);
    b.x += dt / period;
#ifdef ETHERM_AUDIO
    if (Beat.x > 0.9 && Beat.w > 0 && b.x > 0.55 && AUDIO_PULSE > 0) b.x = 1;
#endif
    // A failed command makes it flinch.
    float sa = since(sh.z);
    if (sh.w < 0 && sa < dt * 1.5) { b.z = 1; if (b.x > 0.3) b.x = 1; }
    b.x = frac(b.x);
    float squeeze = b.x < 0.22 ? sin(b.x / 0.22 * PI) : 0;
    float2 head = float2(sin(b.y), -cos(b.y));
    float drive = saturate(0.4 - want.y);
    v += head * squeeze * 46 * S * dt * 3 * drive;
    v += walls(p, 60 * S) * 60 * S * dt;
    v.y += 9 * S * dt;            // it sinks between pulses
    v.x += clamp(want.x, -2, 2) * 7 * S * dt;   // and drifts sideways a little
    v *= exp(-dt * 0.9);
    p += v * dt;
    b.z = max(b.z - dt * 0.6, 0);
    Next[S_CRE + 2 * i] = float4(p, v);
    Next[S_CRE + 2 * i + 1] = b;
}

[numthreads(1024, 1, 1)] void update(uint id : SV_GroupIndex) {
    float2 cell = max(Cell, 1);
    if (id == 0) {
        gCols = min(MAX_COLS, uint(max(Grid.z - Grid.x, 0) / cell.x));
        gRows = min(MAX_ROWS, uint(max(Grid.w - Grid.y, 0) / cell.y));
        gChanged = 0;
    }
    for (uint o = id; o < MAX_COLS * MAX_ROWS / 32; o += 1024) gOcc[o] = 0;
    for (uint o2 = id; o2 < MAX_TILES * 2; o2 += 1024) gTile[o2] = 0;
    if (id < MAX_ROWS) { gRowN[id] = 0; gRowH[id] = 0; }
    if (id < NC) { gA[id] = Next[S_CRE + 2 * id]; gB[id] = Next[S_CRE + 2 * id + 1]; }
    GroupMemoryBarrierWithGroupSync();

    // Where the letters are, one bit per cell (5 looks per cell, so thin letters count).
    uint cols = gCols, rows = gRows, n = cols * rows;
    for (uint c = id; c < n; c += 1024) {
        uint cx = c % cols, cy = c / cols;
        float2 at = Grid.xy + float2(cx, cy) * cell;
        float k = max(max(ink(at + cell * float2(0.3, 0.35)), ink(at + cell * float2(0.7, 0.35))),
                      max(ink(at + cell * float2(0.5, 0.55)), max(ink(at + cell * float2(0.3, 0.75)), ink(at + cell * float2(0.7, 0.75)))));
        if (k > 0.35) {
            InterlockedOr(gOcc[c >> 5], 1u << (c & 31));
            InterlockedAdd(gRowN[cy], 1);
            InterlockedXor(gRowH[cy], hashu(cx * 7919 + 1));
        }
    }
    GroupMemoryBarrierWithGroupSync();

    // Which rows changed since the last frame.
    // Fresh: the first frame. Resized: the creatures stay (walls bring them back in), only the rows start over.
    bool fresh = Next[0].x == 0, resized = any(Next[5].xy != Size);
    if (id < rows) {
        float4 was = Next[S_ROWS + id];
        float4 now = float4(gRowN[id], gRowH[id] & 0xFFFFFF, 0, 0);
        if (any(was.xy != now.xy)) InterlockedAdd(gChanged, 1);
        Next[S_ROWS + id] = now;
    }
    GroupMemoryBarrierWithGroupSync();
    if (id == 0) world(fresh, resized);
    GroupMemoryBarrierWithGroupSync();
    if (id < NL) lanternling(id, fresh);
    else if (id < NC) veil(id, fresh);
    GroupMemoryBarrierWithGroupSync();

    // Each lanternling in the tiles it can be seen from.
    float T = tile_size();
    uint2 nt = tiles();
    if (id < NL) {
        float2 p = Next[S_CRE + 2 * id].xy;
        int2 lo = int2(floor((p - REACH * Scale) / T)), hi = int2(floor((p + REACH * Scale) / T));
        lo = max(lo, 0);
        hi = min(hi, int2(nt) - 1);
        for (int ty = lo.y; ty <= hi.y; ty++)
            for (int tx = lo.x; tx <= hi.x; tx++)
                InterlockedOr(gTile[(uint(ty) * nt.x + uint(tx)) * 2 + (id >> 5)], 1u << (id & 31));
    }
    GroupMemoryBarrierWithGroupSync();
    for (uint t = id; t < min(nt.x * nt.y, MAX_TILES); t += 1024) {
        uint l = gTile[t * 2], h = gTile[t * 2 + 1];
        Next[S_TILES + t] = float4(l & 0xFFFF, l >> 16, h & 0xFFFF, h >> 16);
    }
}

// --- Drawing ---

float2x2 rot(float a) { float c = cos(a), s = sin(a); return float2x2(c, -s, s, c); }

float4 overlay(float2 px) {
    float4 g0 = State[0];
    if (g0.x == 0 || px.y >= Grid.w + 2 || px.y < Grid.y - 2) return term(px);
    float4 rip = State[1], sh = State[2], md = State[4];
    float S = Scale;
    float day = md.z, dusk = md.w, quiet = md.y;
    float night = 1 - day;
    float focus = focus_in();
    float beat = 0;
#ifdef ETHERM_AUDIO
    beat = Beat.x * Beat.w * AUDIO_PULSE;
#endif
    // A light background gets darker inks.
    float light = dot(Bg.rgb, float3(0.3, 0.59, 0.11)) > 0.5 ? 0.45 : 1;
    float life = lerp(0.65, 1, focus) * lerp(1, 0.55, quiet);

    // How a command ending colors them: a wave from the caret.
    float sa = since(sh.z);
    float dsh = length(px - sh.xy);
    float fail = 0, bloom = 0;
    if (sa < 4) {
        float reach = dsh / (650 * S);
        if (sh.w < 0) fail = step(reach, sa) * exp(-max(sa - reach, 0) * 0.8);
        else bloom = exp(-pow((sa - reach) * 3, 2));
    }

    float3 col = 0;
    float a = 0;

    // Lanternlings: a small body with a fan tail and a lantern hanging ahead of it.
    float3 lum = lerp(LUMEN, LUMEN_DAY, day);
    lum = lerp(lum, DUSK, dusk * 0.4);
    lum = lerp(lum, EMBER, fail);
    lum = lerp(lum, BLOOM, bloom * 0.8);
    float3 lan = lerp(LANTERN, LUMEN_DAY, day * 0.6);
    lan = lerp(lan, EMBER, fail);
    lan = lerp(lan, BLOOM, bloom);
    float R2 = REACH * REACH * S * S;
    uint2 nt = tiles();
    uint2 tc = min(uint2(px / tile_size()), nt - 1);
    float4 tm = State[S_TILES + tc.y * nt.x + tc.x];
    uint2 mask = uint2(uint(tm.x) | (uint(tm.y) << 16), uint(tm.z) | (uint(tm.w) << 16));
    [loop] for (uint half_ = 0; half_ < 2; half_++) {
        uint m = mask[half_];
        [loop] while (m != 0) {
            uint i = firstbitlow(m) + half_ * 32;
            m &= m - 1;
            float4 c = State[S_CRE + 2 * i];
            float2 d = px - c.xy;
            if (dot(d, d) > R2) continue;
            float4 b = State[S_CRE + 2 * i + 1];
            float sp = length(c.zw);
            float2 dir = sp > 0.01 ? c.zw / sp : float2(1, 0);
            float2 nrm = float2(-dir.y, dir.x);
            float u = dot(d, dir), w = dot(d, nrm);       // u forward from the head
            float size = (0.85 + 0.35 * b.w) * S * (1 + 0.12 * beat);
            float swim = sin(Time * (5 + sp / (10 * S)) + b.w * 40);
            // Body: an egg, a bit fuller at the front.
            float2 e = float2((u + 3 * size) / (4.6 * size), w / ((u > -3 * size ? 2.3 : 1.8) * size));
            float body = smoothstep(1.15, 0.8, length(e));
            // Tail: a fan that swings.
            float tu = -(u + 7.2 * size);
            float tw = w - swim * tu * 0.45;
            float tail = (tu > -1.5 * size && tu < 5 * size) ? smoothstep(0.4 * size, -0.4 * size, abs(tw) - (0.4 + saturate(tu / (5 * size)) * 1.9) * size) * (1 - saturate(tu / (5.5 * size))) : 0;
            // The lantern: ahead and above the head, bobbing.
            float2 lp = float2(4.2, -2.6 + 0.6 * sin(Time * 2.3 + b.w * 20)) * size;
            float2 dl = float2(u, w) - lp;
            float dl2 = dot(dl, dl);
            float glow = smoothstep(1.6 * size, 0.6 * size, sqrt(dl2)) + exp(-dl2 / (30 * size * size)) * 0.45;
            // The stalk, faint.
            float st = saturate(dot(float2(u, w) - float2(1.5, -1.2) * size, lp - float2(1.5, -1.2) * size) / dot(lp - float2(1.5, -1.2) * size, lp - float2(1.5, -1.2) * size));
            float stalk = smoothstep(0.7 * S, 0.1 * S, length(float2(u, w) - lerp(float2(1.5, -1.2) * size, lp, st))) * 0.35;
            float breathe = 0.7 + 0.3 * sin(b.x * 2 * PI);
            float lit = (1 + 1.1 * b.z + 0.6 * beat) * breathe;
            float ab = (body * 0.55 + tail * 0.4 + stalk) * (0.65 + 0.35 * day);
            float al = glow * (0.35 + 0.65 * night) * lit;
            col += lum * ab + lerp(lan, float3(1, 1, 0.95), saturate(glow - 0.5) * 0.4) * al;
            a += ab + al;
        }
    }

    // Veils.
    float3 vc = lerp(VEIL, float3(0.72, 0.70, 0.84), day);
    vc = lerp(vc, DUSK, dusk * 0.35);
    for (uint k = NL; k < NC; k++) {
        float4 c = State[S_CRE + 2 * k];
        float2 d = px - c.xy;
        if (dot(d, d) > 90 * 90 * S * S) continue;
        float4 b = State[S_CRE + 2 * k + 1];
        float2 l = mul(rot(-b.y), d);         // bell up, strands down
        float squeeze = b.x < 0.22 ? sin(b.x / 0.22 * PI) : 0;
        squeeze = max(squeeze, b.z * 0.8);
        float R = (17 + 8 * b.w) * S;
        float2 e = l / (R * float2(1 - 0.22 * squeeze, 0.8 + 0.18 * squeeze));
        float er = length(e);
        float cap = smoothstep(0.25, -0.05, e.y);   // only the top half and a lip
        float rim = exp(-pow((er - 1) / 0.09, 2)) * (0.8 + 0.2 * sin(atan2(e.x, -e.y) * 9 + Time));
        float fill = (er < 1 ? 0.22 * (1 - er * 0.6) : 0);
        float ai = (rim + fill) * cap;
        // Strands.
        float len = (40 + 22 * b.w) * S * (1 - 0.15 * squeeze);
        float sy = l.y - R * 0.1;
        if (sy > 0 && sy < len) {
            float t = sy / len;
            [unroll] for (int s = 0; s < 4; s++) {
                float x0 = (s - 1.5) / 1.5 * R * 0.62 * (1 - 0.2 * squeeze);
                float x = x0 + sin(sy / (9 * S) - Time * 1.7 + s * 1.9 + b.w * 10) * t * 6 * S;
                ai += exp(-pow((l.x - x) / (0.8 * S), 2)) * (1 - t) * 0.5;
            }
        }
        float vf = (0.4 + 0.4 * night) * (1 + 0.6 * squeeze + 0.4 * beat);
        float3 cv = lerp(vc, EMBER, max(fail, b.z * 0.6));
        col += cv * ai * vf;
        a += ai * vf;
    }

    // Motes: plankton that lights up where the water is stirred.
    {
        float M = 22 * S;
        float2 drift = float2(Time * 3.0, -Time * 1.1 + sin(Time * 0.07) * 14) * S;
        float2 q = px + drift;
        float2 cell = floor(q / M);
        float2 h = hash22(cell);
        float h3 = hash2(cell + 91.7);
        float2 mp = (cell + 0.08 + 0.84 * h) * M - drift;
        float dm = length(px - mp);
        float ms = (1.4 + 1.4 * h3) * S;          // some are bigger
        if (dm < ms && h3 > 0.3) {
            float stir = 0;
            for (uint t = 0; t < 8; t++) {
                float4 tr = State[S_TRAIL + t];
                float age = since(tr.z);
                if (age < 3) stir += exp(-dot(mp - tr.xy, mp - tr.xy) / (45 * 45 * S * S)) * (1 - age / 3) * (0.5 + tr.w);
            }
            float ra = since(rip.z);
            if (ra < 3) stir += exp(-pow((length(mp - rip.xy) - ra * 420 * S) / (26 * S), 2)) * exp(-ra * 0.9) * rip.w * 1.5;
            // A command ending: a wave front from the caret.
            if (sa < 3) stir += exp(-pow((length(mp - sh.xy) - sa * 650 * S) / (50 * S), 2)) * exp(-sa * 0.7) * 1.3;
            float rest = h.x > 0.6 ? night * (0.10 + 0.08 * sin(Time * (1 + 2 * h.y) + h.x * 40)) * (1 + 0.5 * Clock.w) : 0;
            float am = smoothstep(ms, 0.3 * S, dm) * saturate(rest + stir * (0.6 + 0.6 * h.y)) * (0.5 + 0.5 * night);
            float3 cm = lerp(MOTE, float3(0.85, 1, 1), saturate(stir));
            cm = lerp(cm, EMBER, fail * 0.8);
            cm = lerp(cm, BLOOM, bloom * 0.6);
            col += cm * am;
            a += am;
        }
    }

    // The wave of output, faint in the water.
    {
        float ra = since(rip.z);
        if (ra < 2) {
            float ring = exp(-pow((length(px - rip.xy) - ra * 420 * S) / (3 * S), 2)) * exp(-ra * 1.6) * rip.w * 0.12;
            col += MOTE * ring;
            a += ring;
        }
    }

    // By day, slow shafts of light from above.
    if (SHAFTS > 0 && day > 0.01) {
        float n = noise(float2((px.x + (px.y - Grid.y) * 0.45) / (110 * S), Time * 0.035));
        float depth = saturate((px.y - Grid.y) / max(Grid.w - Grid.y, 1));
        float sf = smoothstep(0.55, 0.85, n) * (1 - depth * 0.85) * day * 0.05;
        col += lerp(float3(0.75, 0.92, 0.9), DUSK, dusk * 0.6) * sf;
        a += sf;
    }

    float3 straight = col / max(a, 1e-4);
    a *= INTENSITY * life * light;
    if (a < 0.002) return term(px);
    // Quieter near text: never more than a whisper beside a letter.
    float2 cx = float2(Cell.x * 0.9, 0), cy = float2(0, Cell.y * 0.6);
    float near = max(max(ink(px + cx), ink(px - cx)), max(ink(px + cy), ink(px - cy)));
    a *= lerp(1, 0.4, near);
    return behind(float4(straight * light, min(a, 0.6)), px);
}
