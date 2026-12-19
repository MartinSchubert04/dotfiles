// Gargantua. The light of every dot is followed around a black hole, so the far side of the disk shows
// bent over the top. The stars behind it bend too.
//
// It hears: each ring of the disk burns with its own note (bass inside, treble outside), the ring of
// light is the wave of the sound, and every beat sends a ripple through space. What you type falls in.
// A command that fails heats it up; one that runs spins it faster; the mouse over the drawing moves the camera
// (up and down: over or under the disk; to the sides: it leans).
//
// The counter at the right is the time that went by on Earth since the tab was opened (an hour down here is seven years up there).
#ifndef DOT
#define DOT 2           // screen pixels per dot, at 96 dpi
#endif
#ifndef TILT
#define TILT 7          // degrees of the camera over the disk
#endif
#ifndef SKY
#define SKY 0.62        // how bright the stars are
#endif
#ifndef SIZE
#define SIZE 0.145      // radius of the shadow, as a part of the height
#endif

#ifndef BEND
#define BEND 0.6        // how much the hole bends what is behind (1: the real thing)
#endif

#define RIN 2.3
#define ROUT 9.5
#define FAR 24.0        // from the camera to the hole (1 = the radius of the horizon)
#define SPARKS 12

// State[0]: how far the disk has turned, what it just ate, heat of a failure, tilt of the camera
// State[1]: turn of the camera, KeyTime before, commands seen, next spark
// State[2]: box around the sparks (0 wide: none)
// State[3], [16]: where the hole is, the size of a cell
// State[4..]: sparks: x, y, speed x, y
// State[17]: how much the camera leans to a side (degrees)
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
float4 hole() { return H; }
float unit_() { float4 h = hole(); return min(h.w * SIZE / 2.6, h.z / 21); }     // pixels of one horizon

[numthreads(256, 1, 1)] void update(uint mark_id : SV_GroupIndex) {
    scan_marks(mark_id, 256);
    if (mark_id != 0) return;
    float4 found;
    float2 size;
    locate(found, size);
    here(found, float4(size, found.z > 80 * size.x, 0));
    Next[3] = found;
    Next[16] = float4(size, Wide, 0);
    float4 a = Next[0], b = Next[1], box = float4(1e6, 1e6, -1e6, -1e6), h = hole();
    float2 c = h.xy + h.zw / 2;
    bool busy = Shell.x > 0 && Shell.y > 0.3;
    if (Shell.w != b.z && Shell.z != 0 && b.z >= 0) a.z = 1;
    a.x += Delta * (1 + 2.5 * busy + 1.6 * (Audio.y * Hear));
    a.y *= exp(-Delta * 1.3);
    a.z *= exp(-Delta * 0.7);
    // El mouse mueve la camara solo adentro del dibujo; afuera vuelve sola a su lugar.
    float2 rel = Mouse.xy - h.xy;
    bool inside = h.z > 0 && all(rel >= 0) && all(rel < h.zw);
    float2 m = inside ? clamp((Mouse.xy - c) / max(h.zw, 1) * 2, -1, 1) : 0;
    float soft = 1 - exp(-Delta * 2);
    a.w += (clamp(TILT + 2 * sin(Time * 0.11) + m.y * 65, -70, 75) - a.w) * (Frame == 0 ? 1 : soft);
    b.x += (0.1 * sin(Time * 0.07) - b.x) * soft;
    // De costado: la camara se inclina hacia donde esta el mouse.
    float4 lean = Next[17];
    lean.x += (m.x * 45 - lean.x) * (Frame == 0 ? 1 : soft);
    Next[17] = lean;

    bool key = KeyTime < b.y && Frame > 0;
    if (key && h.z > 0 && Cursor.w > 0) {
        float2 from = Cursor.xy - float2(Cell.x / 2, -Cell.y / 2), to = normalize(c - from);
        float side = hash1(Frame) < 0.5 ? -1 : 1;
        Next[4 + uint(b.w) % SPARKS] = float4(from, (to.yx * float2(-1, 1) * side * (0.5 + hash1(Frame * 7 + 1)) - to * 0.2) * 420 * Scale);
        b.w = (uint(b.w) + 1) % SPARKS;
    }
    for (uint i = 0; i < SPARKS; i++) {
        float4 s = Next[4 + i];
        if (s.x == 0) continue;
        float2 d = c - s.xy;
        float far = length(d), eat = unit_() * 2.4;
        if (far < eat || h.z == 0) {
            if (h.z > 0) a.y = min(a.y + 0.22, 1.2);
            Next[4 + i] = 0;
            continue;
        }
        s.zw += (d / far * 620 * Scale - s.zw) * (1 - exp(-Delta * (1.1 + 260 * Scale / far)));
        s.xy += s.zw * Delta;
        Next[4 + i] = s;
        box = float4(min(box.xy, s.xy - 40 * Scale), max(box.zw, s.xy + 40 * Scale));
    }
    b.yz = float2(KeyTime, Shell.w);
    Next[0] = a;
    Next[1] = b;
    Next[2] = box.z > box.x ? box : 0;
}

float3 rotate_x(float3 p, float t) { float s = sin(t), c = cos(t); return float3(p.x, c * p.y - s * p.z, s * p.y + c * p.z); }
float3 rotate_y(float3 p, float t) { float s = sin(t), c = cos(t); return float3(c * p.x + s * p.z, p.y, c * p.z - s * p.x); }

// How bright the disk is at `p`, seen along `dir`. Two copies that take turns: the inside turns faster
// than the outside, and one alone would wind up without end.
float disk(float2 p, float2 dir) {
    float r = length(p), x = (r - RIN) / (ROUT - RIN);
    if (x <= 0 || x >= 1) return 0;
    float turn = State[0].x * 0.9, fast = 5.5 / pow(r, 1.5), streaks = 0;
    for (int i = 0; i < 2; i++) {
        float t = frac(turn / 9 + i * 0.5);
        float w = -fast * (t - 0.5) * 9;
        float2 q = float2(p.x * cos(w) - p.y * sin(w), p.x * sin(w) + p.y * cos(w));
        streaks += (1 - abs(t * 2 - 1)) * (0.55 * noise(float2(r * 7, i * 31) + q * 0.35) + 0.45 * noise(float2(r * 17, i * 57) + q * 0.9));
    }
    float light = smoothstep(0, 0.05, x) * pow(1 - x, 1.1) * (0.12 + 2.6 * streaks * streaks);
    // Su nota, si suena algo.
    light *= 1 + (Beat.w * Hear) * (1.6 * spectrum_at(pow(x, 0.8)) - 0.45);
    // El lado que viene hacia la camara brilla mas.
    float toward = dot(normalize(float2(-p.y, p.x)), -dir) / sqrt(r);
    return light * pow(1 + toward * 0.42, 3) * 1.35;
}

// One star per square of the sky, `size` squares per horizon. The hole stretches the ones near it.
float star(float2 q, float size, float many, float round_, float salt) {
    float2 g = floor(q * size), at = frac(q * size) - 0.2 - 0.6 * float2(hash2(g + salt), hash2(g + salt + 13));
    if (hash2(g + salt + 29) > many || dot(at, at) > round_ * round_ * size * size) return 0;
    float own = hash2(g + salt + 41);
    return 0.45 + 0.55 * own + 0.35 * sin(Time * (0.7 + 2 * own) + own * 40) * (1 + 2 * (Audio.w * Hear));
}

// What is behind: only stars. `q` is where the light came from, in horizons from the center. They drift, so the
// ones that pass near the hole stretch and slide around it.
float4 sky(float2 q) {
    q.x += Time * 0.06;
    float s = max(star(q, 2.2, 0.07, 0.03, 0), max(star(q, 1.0, 0.11, 0.045, 70), star(q, 0.45, 0.13, 0.07, 140)));
    return s > 0.3 ? float4(lerp(NIGHT, CREAM, saturate(s)), SKY * saturate(0.35 + 0.7 * s)) : 0;
}

// The light that reaches the dot `s` (in horizons from the center): x the disk, y how much of the sky is
// seen, zw what part of it.
float4 trace(float2 s, float u) {
    float open = ease(Time / 2.2);
    // Cada golpe, una onda que pasa.
    float r0 = length(s), wave = (r0 - Beat.y * 13) / 0.9;
    s += s / max(r0, 0.01) * 0.45 * exp(-wave * wave - Beat.y * 2.6) * (Beat.w * Hear);

    float roll = State[17].x * PI / 180;
    s = float2(cos(roll) * s.x - sin(roll) * s.y, sin(roll) * s.x + cos(roll) * s.y);
    float tilt = State[0].w * PI / 180, yaw = State[1].x;
    float3 p = rotate_y(rotate_x(float3(0, 0, -FAR), tilt), yaw);
    float3 v = normalize(rotate_y(rotate_x(float3(s.x, -s.y, FAR), tilt), yaw));
    float3 L = cross(p, v);
    float h2 = dot(L, L), b = sqrt(h2);
    float4 got = 0;
    float clear_ = 1;
    bool fell = false;
    // Hasta cerca va derecho.
    float bv = dot(p, v), cut = bv * bv - (dot(p, p) - 196);
    if (cut > 0) {
        p += v * (-bv - sqrt(cut));
        [loop] for (int i = 0; i < 96; i++) {
            float r2 = dot(p, p), r = sqrt(r2);
            if (r < 1) { fell = true; break; }
            if (r > 14.2) break;
            float step_ = clamp((r - 0.9) * 0.16, 0.03, 1.5);
            // Cerca del plano del disco, pasos mas cortos para no saltearlo torcido.
            v += -1.5 * h2 * p / (r2 * r2 * r) * step_;
            float3 next = p + v * step_;
            if (next.y * p.y < 0) {
                float3 at = lerp(p, next, p.y / (p.y - next.y));
                float r3 = length(at);
                if (r3 < RIN + (ROUT - RIN) * open) {
                    float d = disk(at.xz, normalize(v.xz)) * (1 + State[0].y * 0.9);
                    got.x += d * clear_;
                    clear_ *= 1 - saturate(d * 1.5) * 0.92;
                }
            }
            p = next;
        }
    }
    // El anillo de luz: la onda del sonido.
    float a = atan2(s.y, s.x) / (2 * PI) + 0.5, wob = wave_at(a < 0.5 ? a * 2 : 2 - a * 2) * 0.4 * (Beat.w * Hear);
    float ring = (b - 2.66 - abs(wob)) / (0.07 + 0.1 * (Audio.y * Hear));
    got.x += exp(-ring * ring) * (0.75 + 0.5 * (Audio.x * Hear)) * clear_ * open;
    if (!fell) {
        float3 d = rotate_x(rotate_y(normalize(v), -yaw), -tilt);
        // Lejos del agujero el cielo queda como es; cerca, se dobla y se da vuelta.
        float2 to = d.xy / max(length(d.xy), 1e-4) * acos(clamp(d.z, -1, 1)) * FAR * float2(1, -1);
        got.y = clear_;
        got.zw = lerp(s, to, BEND);
    }
    return got;
}

static const uint DIGIT[12] = { 0x7B6F, 0x2C97, 0x73E7, 0x73CF, 0x5BC9, 0x79CF, 0x79EF, 0x7249, 0x7BEF, 0x7BCF, 0x5B52, 0x6B6E };
bool digit(uint n, float2 p) { return all(p >= 0) && p.x < 3 && p.y < 5 && (DIGIT[n] >> (14 - uint(p.y) * 3 - uint(p.x))) & 1; }

// "012y 345d", in round dots.
float4 counter(float2 px, float4 at) {
    float z = floor(min(at.w / 5.5, at.z / 32));
    float2 p = (px - at.xy) / z, cell = floor(p);
    float days = floor(Time * 61368 / 86400);
    uint y = uint(days / 365), d = uint(days) % 365;
    uint show[8] = { y / 100 % 10, y / 10 % 10, y % 10, 10, d / 100, d / 10 % 10, d % 10, 11 };
    uint i = uint(cell.x) / 4;
    if (any(p < 0) || i > 7 || length(frac(p) - 0.5) > 0.42) return 0;
    bool unit = i == 3 || i == 7, on = digit(show[i], cell - float2(i * 4, 0));
    bool lead = i < 2 && y < (i == 0 ? 100 : 10);
    return on ? float4(unit || lead ? SOFT * (lead ? 0.5 : 1) : CREAM, 1) : 0;
}

float4 sparks(float2 px) {
    float4 box = State[2], col = 0;
    if (box.z == 0 || any(px < box.xy) || any(px > box.zw)) return 0;
    float z = max(1, round(DOT * Scale));
    [loop] for (uint i = 0; i < SPARKS; i++) {
        float4 s = State[4 + i];
        if (s.x == 0) continue;
        [unroll] for (int k = 0; k < 4; k++) {
            float2 at = floor((s.xy - s.zw * k * 0.022) / z) * z;
            if (all(px >= at) && all(px < at + z * (k < 2 ? 2 : 1))) col = float4(k == 0 ? CREAM : HOT, 1 - k * 0.2);
        }
    }
    return col;
}

float4 overlay(float2 px) {
    here(State[3], State[16]);
    float4 h = H, c = float4(h.xy + float2(Wide ? 122 : 80, 33) * Cell, float2(34, 3) * Cell * (h.z > 0)), spark = sparks(px);
    if (c.z > 0 && px.y >= Grid.y && all(px >= c.xy) && all(px < c.xy + c.zw)) return over(counter(px, c), term(px));
    if (h.z == 0 || any(px < h.xy) || any(px >= h.xy + h.zw) || px.y < Grid.y || px.y >= Grid.w) return behind(spark, px);

    float4 under = px.x < h.x + Cell.x ? term(float2(h.x + 2.5 * Cell.x, px.y)) : term(px);
    float z = max(1, round(DOT * Scale)), u = unit_();
    float2 dot_ = floor((px - h.xy) / z), q = (dot_ + 0.5) * z - h.zw / 2;
    float4 light = trace(q / u, u);
    // Los bordes se pierden.
    float2 edge = min(q + h.zw / 2, h.zw / 2 - q);
    float rim = smoothstep(0, 70 * Scale, edge.x) * smoothstep(0, 40 * Scale, edge.y);
    light.x *= rim * ease(Time / 1.2) * (0.92 + 0.35 * (Audio.x * Hear));

    float need = bayer(dot_);
    float4 col = 0;
    if (light.y > 0) {
        col = sky(light.zw);
        // Los bordes se deshacen, y el disco tapa.
        col.a *= light.y * step(hash2(dot_ + 9.1), rim);
    }
    if (light.x > need * 0.95 + 0.03) {
        float t = light.x + 0.35 * (Beat.x * Hear) * (Audio.y * Hear);
        float3 cold = lerp(HOT, EMBER, State[0].z), hot = lerp(CREAM, HOT, State[0].z * 0.6);
        // Los colores tambien se mezclan en puntos, con otra trama.
        float mix_ = bayer(dot_.yx + 3) - 0.5;
        col = float4(t > 0.95 + mix_ * 0.9 ? hot : t > 0.3 + mix_ * 0.35 ? cold : EMBER, 1);
    }
    return over(spark, over(col, under));
}
