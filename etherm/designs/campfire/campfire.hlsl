// La fogata: un campamento de noche hecho de letras, con quien este sentado alrededor.
//
// La escena viene horneada (color, luz del fuego desde tres lugares, luna, cielo, farol, distancia) y aca
// se la vuelve a iluminar en cada cuadro: el fuego pasa de un lugar a otro y las sombras se corren, cada
// persona le hace sombra al suelo y a los que tiene atras, el pasto se dobla con el viento. Despues cada
// celda elige una letra segun el material y la luz. Todo mide lo mismo que en el horneado (`PXM` pixeles
// por metro, camara fija a 30 grados), asi que `Z` es el unico zoom.
//
// Es un cover online: con [online] prendido en Etherm (0.23 o mas) se sientan los amigos conectados; sin
// eso, o en un Etherm de antes, uno solo. Aspectos (Settings > Online > Look): 1 ranger, 2 scout,
// 3 knight, 4 mage, 5 smith, 6 wanderer.
//
// Como se hornea: ascii-lab, tools/camp (Blender + pack.py). Modelos CC0 de Quaternius y Poly Haven, y
// propios. Las letras son JetBrains Mono (SIL OFL 1.1).

SamplerState Lin : register(s0);

// --- las imagenes ---
#define COLOR 0
#define FIRE 1
#define NIGHT 2
#define MAP 3
#define GLYPHS 4
#define MASK 5
#define FIGS 6
static const float2 ART = float2(1536, 720);
static const float2 PIT = float2(768, 440);  // el fuego
static const float PXM = 64;
static const float FIRE_MAX = 0.60;

// Los tamaños de letra de glyphs.png: ancho, alto, fila donde empieza.
static const uint3 SZ[8] = { uint3(5, 8, 0), uint3(6, 10, 8), uint3(7, 12, 18), uint3(8, 13, 30), uint3(9, 15, 43), uint3(10, 17, 58), uint3(12, 20, 75), uint3(14, 23, 95) };

// Las letras de cada material, de menos a mas luz (numero en glyphs.png: ASCII - 32; 95 es el punto medio).
#define R_FIG 15
#define R_FIRE 16
#define R_SMOKE 17
static const uint RAMP[18][16] = {
    { 0, 14, 14, 14, 14, 14, 14, 14, 14, 14, 95, 95, 95, 95, 95, 12 },  // cielo
    { 0, 14, 14, 12, 12, 26, 26, 27, 94, 94, 29, 11, 10, 67, 79, 65 },  // tierra   ..,,::;~~=+*coa
    { 0, 14, 14, 7, 64, 12, 27, 15, 60, 92, 15, 8, 57, 9, 54, 55 },     // pasto    ..'`,;/ |/(Y)VW
    { 0, 14, 14, 26, 13, 94, 29, 11, 10, 31, 51, 5, 24, 34, 32, 32 },   // piedra   ..:-~=+*?S%8B@@
    { 0, 14, 14, 26, 27, 1, 92, 73, 76, 41, 17, 42, 40, 3, 45, 45 },    // madera   ..:;!|ilI1JH#MM
    { 0, 14, 14, 13, 94, 26, 29, 11, 88, 90, 56, 58, 5, 6, 6, 32 },     // lona     ..-~:=+xzXZ%&&@
    { 0, 14, 14, 7, 12, 27, 26, 1, 86, 10, 88, 57, 54, 55, 6, 45 },     // follaje  ..',;:!v*xYVW&M
    { 0, 14, 14, 26, 27, 29, 11, 10, 79, 88, 56, 3, 5, 6, 32, 32 },     // cosas    ..:;=+*oxX#%&@@
    { 0, 14, 14, 26, 27, 94, 29, 78, 67, 79, 65, 16, 19, 69, 24, 32 },  // caballo  ..:;~=ncoa03e8@
    { 0, 14, 14, 14, 13, 94, 26, 62, 94, 29, 11, 78, 77, 45, 55, 55 },  // cerros   ...-~:^~=+nmMWW
    { 0, 14, 14, 14, 13, 94, 26, 62, 94, 29, 11, 78, 77, 45, 55, 55 },
    { 0, 14, 14, 7, 14, 26, 92, 62, 1, 41, 76, 52, 57, 33, 40, 45 },    // pinos    ..'.:|^!IlTYAHM
    { 0, 14, 14, 7, 14, 26, 92, 62, 1, 41, 76, 52, 57, 33, 40, 45 },
    { 0, 14, 14, 14, 13, 94, 94, 29, 94, 29, 94, 29, 94, 29, 29, 94 },  // lago     ...-~~=~=~=~==~
    { 0, 14, 26, 11, 10, 79, 16, 24, 24, 24, 24, 24, 24, 24, 32, 32 },  // ventana
    { 0, 14, 12, 26, 27, 94, 29, 11, 10, 67, 79, 65, 56, 51, 5, 24 },   // gente    .,:;~=+*coaXS%8
    { 0, 14, 12, 7, 26, 27, 94, 62, 10, 11, 88, 79, 56, 5, 6, 32 },     // fuego    .,':;~^*+xoX%&@
    { 0, 14, 14, 14, 7, 7, 26, 26, 94, 94, 27, 27, 8, 83, 4, 51 },      // humo     ...''::~~;;(s$S
};

// --- los colores de la luz ---
static const float3 FIRE_C = float3(3.10, 1.16, 0.34);
static const float3 MOON_C = float3(0.40, 0.60, 1.08);
static const float3 SKY_C = float3(0.22, 0.34, 0.62);
static const float3 LAMP_C = float3(2.2, 1.05, 0.38);
static const float2 MOON_AT = float2(566, 92);
static const float MOON_R = 25;

// --- los asientos: angulo (0 atras, de frente a la camara; positivo a la izquierda), distancia al fuego ---
#define SEATS 24
static const float2 SEAT[SEATS] = {
    float2(54, 2.2), float2(-90, 2.2), float2(162, 2.2), float2(-18, 2.2), float2(126, 2.2), float2(-54, 2.2), float2(90, 2.2), float2(-126, 2.2), float2(18, 2.2), float2(-162, 2.2),
    float2(-26, 3.4), float2(77, 3.4), float2(-103, 3.4), float2(51, 3.4), float2(-154, 3.4), float2(26, 3.4), float2(129, 3.4), float2(-51, 3.4), float2(0, 3.4), float2(-77, 3.4), float2(103, 3.4), float2(-129, 3.4), float2(154, 3.4), float2(180, 3.4)
};
// De adelante hacia atras: el primero que tapa el pixel gana.
static const uint ORDER[SEATS] = { 23, 14, 22, 16, 21, 2, 9, 4, 7, 12, 20, 1, 6, 11, 19, 0, 5, 3, 8, 13, 17, 10, 15, 18 };
#define SPR float2(96, 120)
#define FEET float2(48, 100)
#define POSES 9
#define DIRS 7
#define WALK_IN 2.5
#define WALK_V 1.15

// --- lo que queda de un cuadro al otro (State) ---
// 0: cuanto pesa cada lugar del fuego (izquierda, derecha, alto) y su fuerza
// 1: rafaga de viento, a quien señala el mouse (-1), desde cuando, fuerza de lo que paso recien
// 2 + 2i: donde va la persona i (x, y del pie), que dibujo y su espejo (negativo); 3 + 2i: dibujo de antes, mezcla, cuanto se ve, distancia al fuego
// 64 + k: a que distancia tapa la luz alguien de cada anillo en ese angulo, y hasta que altura
#define S_LIGHT 0
#define S_MISC 1
#define S_FOLK 2
#define S_SHADE 64
#define BINS 128

static float Z;        // pixeles de pantalla por pixel horneado
static float2 Org;     // donde cae el fuego en la pantalla
static float Panel;    // desde donde esta el texto del costado
static uint SA, SB;    // tamaño de letra de la escena y de la gente

void place() {
    float h = CoverRows * Cell.y;
    bool wide = CoverLayout == 0;
    Panel = wide ? CoverRect.x + 104 * Cell.x : 1e6;
    float w = wide ? 104 * Cell.x : Size.x;
    // Que entre la ronda entera; con lugar, la escena a su tamaño.
    Z = min(min(w / 520, h / 330), max(h / 700, 0.92 * Scale));
    Org = float2(wide ? CoverRect.x + 56 * Cell.x : Size.x / 2, CoverRect.y + h * (h / Z > 520 ? 0.625 : 0.60));
    Org = floor(Org);
    SA = SB = 0;
    [unroll] for (uint i = 1; i < 8; i++) {
        if (SZ[i].x <= 6.5 * Z + 0.5) SA = i;
        if (SZ[i].x <= 5.0 * Z + 0.6) SB = i;
    }
}
float2 to_art(float2 px) { return (px - Org) / Z + PIT; }

float4 tex(uint i, float2 b) { return Images.SampleLevel(Lin, float3(b / ART, i), 0); }
float4 raw(uint i, float2 b) { return Images.Load(int4(clamp(b, 0, ART - 1), i, 0)); }
// Cuanta tinta tiene la letra `ch` en el pixel `p` de su celda.
float glyph(uint ch, int2 p, uint s) { return Images.Load(int4(ch * SZ[s].x + p.x, SZ[s].z + p.y, GLYPHS, 0)).r; }
float luma(float3 c) { return dot(c, float3(0.30, 0.55, 0.15)); }
float3 tone(float3 c) { c = c / (1 + 0.55 * c); return pow(saturate(c), 1 / 2.2); }

// --- el viento ---
float gust(float2 b) { return noise(float2(b.x * 0.0075 - Time * 0.42, b.y * 0.016 + Time * 0.06)); }

// --- la gente, en `update` ---

#ifdef ETHERM_PEOPLE
float4 who(uint i) { return People[i]; }
uint letter(uint i, uint n) { return person_letter(i, n); }
uint me() { return Online.y; }
#else
// En un Etherm de antes: uno solo.
float4 who(uint i) { return i == 0 ? float4(0, Shell.x, 86400, -1) : float4(-1, 0, 0, -1); }
uint letter(uint i, uint n) { return 0; }
uint me() { return 0; }
#endif

float2 dir_of(float deg) { float a = radians(deg); return float2(-sin(a), cos(a)); }
// A que distancia del fuego esta ahora (llega y se va caminando) y cuanto se ve.
float2 walk(uint i, float4 p) {
    float r = SEAT[i].y;
    if (p.w >= 0) return float2(r + min(WALK_IN, max(0, p.w - 0.4) * WALK_V), 1 - smoothstep(1.4, 2.6, p.w));
    float d = max(0, WALK_IN - p.z * WALK_V);
    return float2(r + d, smoothstep(0, 1.1, p.z));
}
// El dibujo: aspecto, pose y direccion; negativo, en espejo.
float frame_of(float look, uint pose, float deg) {
    deg = deg - 360 * floor((deg + 180) / 360);
    uint d = min(6, uint(abs(deg) / 30 + 0.5));
    float n = look * POSES * DIRS + pose * DIRS + d + 1;
    return deg < 0 ? -n : n;
}

[numthreads(BINS, 1, 1)] void update(uint3 id : SV_DispatchThreadID) {
    uint k = id.x;
    float t = Time;
    // La luz: tres fuegos que se reparten, con parpadeo rapido encima de uno lento.
    float n1 = noise(float2(t * 2.3, 1.5)), n2 = noise(float2(t * 7.1, 9.5)), n3 = noise(float2(t * 1.1, 21.5)), n4 = noise(float2(t * 13.0, 4.5));
    float side = saturate(0.5 + (n1 - 0.5) * 1.3 + (n2 - 0.5) * 0.6);
    float high = 0.18 + 0.42 * n3;
    float3 w = float3(side * (1 - high), (1 - side) * (1 - high), high);
    float2 lamp = float2((w.y - w.x) * 0.2, 0);

    // A quien tapa quien, por angulo.
    float a = (k + 0.5) / BINS * 2 * PI - PI;
    float4 sh = 0;
    for (uint i = 0; i < SEATS; i++) {
        float4 p = who(i);
        if (p.x < 0) continue;
        float2 q = walk(i, p);
        float2 at = dir_of(SEAT[i].x) * q.x - lamp;
        float d = length(at), o = atan2(at.y, at.x) - a;
        o = abs(o - 2 * PI * round(o / (2 * PI))) * d / 0.36;
        float top = (p.w >= 0 || p.z < WALK_IN / WALK_V ? 1.5 : 1.02) * saturate(1.25 * (1 - o * o)) * q.y;
        if (SEAT[i].y < 3) { if (top > sh.y) sh.xy = float2(d, top); }
        else if (top > sh.w) sh.zw = float2(d, top);
    }
    Next[S_SHADE + k] = sh;
    if (k >= SEATS) return;

    // Cada persona: que dibujo le toca, y la mezcla con el de antes.
    place();
    {
        float4 p = who(k), g = Next[S_FOLK + 2 * k], m = Next[S_FOLK + 2 * k + 1];
        if (p.x < 0) { Next[S_FOLK + 2 * k] = 0; Next[S_FOLK + 2 * k + 1] = 0; }
        else {
            float2 q = walk(k, p), at = dir_of(SEAT[k].x) * q.x;
            float seed = hash1(k * 7 + 3), slow = frac(t / 47 + seed);
            uint pose = 0;
            float deg = SEAT[k].x;
            if (p.w > 0.4 || p.z < WALK_IN / WALK_V) {
                pose = 5 + uint(q.x / 0.34) % 4;
                if (p.w >= 0) { deg += 180; pose = 5 + 3 - uint(q.x / 0.34) % 4; }
            }
            else if (p.y == 1) pose = frac(t * 0.62 + seed) < 0.42 ? 3 : 2;
            else if (p.y == 2) pose = 4;
            else pose = slow < 0.62 ? 0 : 1;
            float f = frame_of(p.x, pose, deg);
            if (g.z == 0) m.xy = float2(f, 1);
            else if (g.z != f) m.xy = float2(g.z, pose >= 2 && pose != 4 && abs(abs(f) - abs(g.z)) < 40 ? 1 : 0);  // caminar y afilar cortan en seco
            m.y = min(1, m.y + Delta / 0.5);
            Next[S_FOLK + 2 * k] = float4(PIT + float2(at.x, -at.y * 0.5) * PXM, f, at.y);
            Next[S_FOLK + 2 * k + 1] = float4(m.x, m.y, q.y, q.x);
        }
    }
    if (k != 0) return;

    // Lo que pasa en la terminal: un comando que sale bien lo aviva, uno que falla lo ahoga un momento.
    float ok = Shell.w > 0 && Shell.x == 0 && Shell.z == 0 ? exp(-Shell.y * 0.9) : 0;
    float bad = Shell.w > 0 && Shell.x == 0 && Shell.z != 0 ? exp(-Shell.y * 1.1) * smoothstep(0, 0.15, Shell.y) : 0;
    float power = 0.88 + 0.26 * n1 + 0.16 * (n4 - 0.5) + 0.14 * (n2 - 0.5);
#ifdef ETHERM_PEOPLE
    power += 0.012 * min(12, Online.x);
#endif
    power *= 1 + 0.55 * ok - 0.5 * bad + 0.10 * Shell.x + 0.10 * exp(-KeyTime * 5);
    Next[S_LIGHT] = float4(w, power);

    // A quien señala el mouse.
    float4 mi = Next[S_MISC];
    float2 mb = to_art(Mouse.xy);
    float hit = -1;
    if (Mouse.x >= 0) for (uint o = 0; o < SEATS && hit < 0; o++) {
        uint j = ORDER[o];
        float4 g = Next[S_FOLK + 2 * j];
        float2 d = mb - g.xy;
        if (g.z != 0 && abs(d.x) < 22 && d.y > -78 && d.y < 8) hit = j;
    }
    mi.z = hit == mi.y ? min(1, mi.z + Delta * 7) : 0;
    Next[S_MISC] = float4(ok, hit, mi.z, bad);
}

// --- luces y sombras ---

static float4 W;       // los tres fuegos y su fuerza
static float4 Misc;

// Cuanta luz del fuego le queda al punto (x, y, alto) despues de los que estan sentados. `ring`: solo los de adentro.
float folk_shade(float3 p, bool ring) {
    float2 q = p.xy - float2((W.y - W.x) * 0.2, 0);
    float r = length(q);
    if (r < 1.7) return 1;
    float x = (atan2(q.y, q.x) + PI) / (2 * PI) * BINS - 0.5;
    int i = int(floor(x));
    float f = x - i;
    float4 a = State[S_SHADE + ((i + BINS) % BINS)], b = State[S_SHADE + ((i + 1) % BINS)];
    float hl = 0.42 + 0.5 * W.z, s = 1;
    float4 v = float4(a.xy, b.xy);
    [loop] for (int k = 0; k < (ring ? 1 : 2); k++) {
        if (k == 1) v = float4(a.zw, b.zw);
        float d = max(v.x, v.z), top = lerp(v.y, v.w, f);
        if (d > 0) {
            float hr = hl + (p.z - hl) * d / r;  // a que altura pasa el rayo por la persona
            s *= 1 - 0.86 * smoothstep(0, 0.16 + 0.10 * (r - d), top - hr) * smoothstep(d + 0.10, d + 0.42, r);
        }
    }
    return s;
}

float3 firelight(float3 e, float s) { return FIRE_C * pow(max(dot(e * e, W.xyz) * FIRE_MAX, 0), 0.60) * 1.70 * W.w * s; }

// --- el cielo ---
float4 star(float2 c, uint k) {  // una celda del cielo: brillo y color
    float h = hash2(c + 31 * k);
    if (h < 0.955) return 0;
    float g = (h - 0.955) / 0.045, tw = 0.65 + 0.35 * sin(Time * (0.7 + 2.3 * hash2(c + 77)) + h * 900);
    return float4(lerp(float3(0.62, 0.74, 1), float3(1, 0.86, 0.68), hash2(c + 5)), 0.16 + 0.95 * pow(g, 3.5)) * float4(1, 1, 1, tw);
}
float3 sky(float2 b) {
    float v = saturate(b.y / 260);
    float3 c = lerp(float3(0.0045, 0.0070, 0.019), float3(0.021, 0.037, 0.080), v * v);
    // la via lactea, en diagonal
    float2 q = b - float2(850, 60);
    float band = exp(-pow((q.y + q.x * 0.42) / 62, 2));
    c += float3(0.016, 0.020, 0.036) * band * (0.35 + 1.3 * fbm(b * 0.021 + 3));
    float d = length(b - MOON_AT);
    c += float3(0.085, 0.115, 0.17) * (0.35 + 0.65 * Clock.w) * (exp(-d / 46) + 0.35 * exp(-d / 150));
    // nubes finas que pasan y se encienden cerca de la luna
    float n = fbm(float2(b.x * 0.0052 - Time * 0.010, b.y * 0.019) + 7);
    c += smoothstep(0.50, 0.80, n) * (float3(0.018, 0.025, 0.042) + float3(0.10, 0.13, 0.18) * exp(-d / 105));
    return c;
}
float4 moon(float2 b) {
    float2 q = (b - MOON_AT) / MOON_R;
    float d = length(q);
    if (d > 1) return 0;
    // la fase de verdad: el filo de la sombra es media elipse
    float edge = (1 - 2 * saturate(Clock.w)) * sqrt(max(0, 1 - q.y * q.y));
    float lit = smoothstep(-0.10, 0.10, -q.x - edge);
    float sea = smoothstep(0.42, 0.62, fbm(q * 2.1 + 11)) * 0.36 + 0.14 * noise(q * 7 + 3);
    float3 c = float3(1.10, 1.12, 1.06) * (1 - sea) * (0.72 + 0.28 * sqrt(1 - d * d));
    return float4(c * (0.045 + 0.95 * lit), 1);
}

// --- la escena ---

// El color con luz de un punto horneado. `id`: de que es.
float3 scene(float2 b, out uint id) {
    float4 m = raw(MAP, b);
    float g = gust(b), sway = 0;
    if (m.b > 0.49) sway = (m.b - 0.5) * 2 * (6.5 * (g - 0.35) + 1.2 * sin(Time * 0.9 + b.x * 0.02));
    else if (m.b > 0.02) sway = m.b * (13 * (g - 0.32) + 2.2 * sin(Time * 4.2 + b.x * 0.31 + b.y * 0.12) * g);
    if (sway != 0) {
        float2 b2 = float2(b.x - sway, b.y);
        float4 m2 = raw(MAP, b2);
        // lo que se movio tapa; lo que quedo quieto, no
        if (uint(m2.r * 255 / 16 + 0.5) == 2 || uint(m2.r * 255 / 16 + 0.5) == 6 || m.b > 0.49) { b = b2; m = m2; }
    }
    id = uint(m.r * 255 / 16 + 0.5);
    if (id == 0) return sky(b);
    float3 alb = tex(COLOR, b).rgb, n = tex(NIGHT, b).rgb;
    alb *= alb; n *= n;
    float moonlit = 0.55 + 0.45 * Clock.w;
    if (id >= 9) {
        if (id == 14) return LAMP_C * alb * (1.1 + 0.5 * noise(float2(Time * 3, 5)));
        float3 c = alb * (MOON_C * n.r * 1.5 * moonlit + SKY_C * 0.55);
        if (id == 13) {
            float2 q = b - float2(MOON_AT.x + 40, 236);
            float s = pow(noise(float2(b.x * 0.16 + Time * 0.5, b.y * 0.95 - Time * 0.2)), 3);
            return c + float3(0.62, 0.78, 1.0) * s * (0.9 * exp(-q.x * q.x / 1500) + 0.10) * moonlit;
        }
        // niebla entre un filo y el otro
        float k = id == 9 ? 0.30 : id == 10 ? 0.50 : id == 11 ? 0.42 : 0.30;
        float f = fbm(float2(b.x * 0.0085 + Time * 0.018 * (id - 7), b.y * 0.034 + id * 5));
        k *= smoothstep(id == 9 ? 60 : 165 + (id - 10) * 26, id == 9 ? 215 : 262, b.y) * smoothstep(0.25, 0.75, f) * 1.9;
        return lerp(c, float3(0.036, 0.056, 0.098) * (0.6 + 0.5 * moonlit), saturate(k));
    }
    float y = m.g * 18 - 10;
    float3 p = float3((b.x - PIT.x) / PXM, y, max(0, ((PIT.y - b.y) / PXM - y * 0.5) / 0.866));
    float3 e = tex(FIRE, b).rgb;
    // la sombra de las nubes cruza el claro
    float cl = 0.55 + 0.75 * smoothstep(0.30, 0.62, noise(float2(b.x * 0.0036 - Time * 0.021, b.y * 0.0062)));
    float3 L = firelight(e, folk_shade(p, false)) + MOON_C * n.r * 1.25 * moonlit * cl + SKY_C * n.g * 0.60 + LAMP_C * n.b * 0.55 * (0.9 + 0.2 * noise(float2(Time * 5, 2)));
    if (id == 2) L *= 0.78 + 0.62 * g;  // la rafaga peina el pasto y lo aclara
    // brasas entre los leños
    float3 c = alb * L;
    float2 r = (b - PIT) / float2(34, 17);
    float hot = saturate(1 - dot(r, r));
    if (hot > 0 && p.z < 0.3) c += float3(1.5, 0.30, 0.04) * hot * pow(noise(b * 0.33 + float2(0, Time * 0.35)), 2.2) * 2.2 * W.w;
    return c;
}

// --- la gente ---

// Un dibujo de las figuras en el pixel `p` de su cuadro. a: si hay algo.
float4 figure(float f, float2 p, float ring, float2 at, float zoff) {
    if (any(p < 0.5) || any(p > SPR - 0.5)) return 0;
    bool flip = f < 0;
    uint n = uint(abs(f)) - 1, sheet = n / 96, k = n % 96;
    if (flip) p.x = SPR.x - p.x;
    float2 u = float2(k % 16, k / 16) * SPR + p;
    // que pixeles son de la figura: dos hojas por canal de figs.png, un bit cada una
    float bits = raw(MASK, u)[sheet >> 1];
    if (((uint(bits * 3 + 0.5) >> (sheet & 1)) & 1) == 0) return 0;
    float3 alb = tex(FIGS + 2 * sheet, u).rgb, l = tex(FIGS + 2 * sheet + 1, u).rgb;
    alb *= alb;
    float2 e = flip ? l.gr : l.rg;
    float h = max(0, (FEET.y - p.y) / PXM / 0.866);
    float far = ring > 2.6 ? 0.66 : 1;
    float s = ring > 2.6 ? folk_shade(float3(at, h), true) : 1;
    float3 fire = FIRE_C * pow(max(dot(e * e, W.xy + W.z * 0.5) * FIRE_MAX, 0), 0.64) * 2.5 * W.w * far * s;
    float3 night = MOON_C * l.b * l.b * 0.62 * (0.55 + 0.45 * Clock.w);
    return float4(alb * (fire + night) + night * 0.012, 1);
}

struct Hit { float3 c; float a; float y; };
// Quien se ve en `b`. `solid`: la distancia de la escena ahi, que puede taparlo.
Hit folk(float2 b, float solid) {
    Hit o; o.c = 0; o.a = 0; o.y = 0;
    [loop] for (uint n = 0; n < SEATS; n++) {
        uint i = ORDER[n];
        float4 g = State[S_FOLK + 2 * i];
        if (g.z == 0) continue;
        float2 p = b - g.xy + FEET;
        if (any(p < 0) || any(p >= SPR)) continue;
        if (solid < g.w - 0.34) continue;
        float4 m = State[S_FOLK + 2 * i + 1];
        // respira: del pecho para arriba sube y baja menos de un pixel
        float seed = hash1(i * 7 + 3);
        p.y += 0.75 * sin(Time * (who(i).y == 2 ? 1.0 : 1.7) + seed * 6.28) * smoothstep(84, 50, p.y);
        float h = hash2(floor(b / 3) + i);
        if (h > m.z) continue;
        float f = h < m.y ? g.z : m.x;
        float4 c = figure(f, p, m.w, float2((g.x - PIT.x) / PXM, g.w), 0);
        if (c.a > 0) { o.c = c.rgb; o.a = 1; o.y = g.w; return o; }
    }
    return o;
}
// Lo que flota cerca de alguien: el sueño del que duerme y las chispas del que afila. `s`: en pixeles de pantalla.
float3 aura(float2 b) {
    float3 c = 0;
    [loop] for (uint i = 0; i < SEATS; i++) {
        float4 p = who(i), g = State[S_FOLK + 2 * i];
        if (g.z == 0 || p.y == 0 || p.w >= 0 || p.z < WALK_IN / WALK_V + 0.5) continue;
        float2 q = b - g.xy;
        if (abs(q.x) > 40 || q.y < -104 || q.y > 0) continue;
        float seed = hash1(i * 7 + 3);
        if (p.y == 2) {
            [unroll] for (uint k = 0; k < 2; k++) {
                float u = frac(Time * 0.21 + seed + k * 0.5);
                float2 at = float2((g.z < 0 ? -1 : 1) * 12 + 5 * sin(u * 5 + seed * 6) + u * 7, -62 - 32 * u);
                float2 r = floor((q - at) * Z);
                uint sz = min(7, SB + 1 + (u > 0.45));
                if (all(r >= 0) && all(r < float2(SZ[sz].xy))) c += float3(0.40, 0.55, 0.90) * glyph(90, int2(r), sz) * sin(u * PI) * 0.75;
            }
        } else {
            float u = frac(Time * 0.62 + seed);
            float side = g.z < 0 ? -1 : 1;
            if (u < 0.30) [unroll] for (uint k = 0; k < 4; k++) {
                float a = hash1(i * 31 + k + uint(Time * 0.62 + seed) * 17), v = u / 0.30;
                float2 at = float2(side * sin(radians(abs(SEAT[i].x))) * 17, -33) + float2((a - 0.5) * 34 * v, -14 * v * (0.4 + frac(a * 7)) + 20 * v * v);
                c += float3(2.4, 1.25, 0.42) * smoothstep(1.5, 0.3, length(q - at)) * (1 - v);
            }
        }
    }
    return c;
}

// --- el fuego ---

// Cuanto arde el punto `q` (x a los costados, y hacia arriba; 1 = la punta): cinco lenguas que nacen
// juntas, se afinan y ondulan; el ruido que sube les come los bordes y les corta la punta.
float burn(float2 q) {
    static const float4 TONGUE[5] = { float4(0.00, 1.00, 0.30, 0.0), float4(-0.26, 0.74, 0.24, 3.7), float4(0.27, 0.68, 0.24, 7.9), float4(-0.48, 0.42, 0.18, 12.3), float4(0.50, 0.38, 0.17, 17.1) };
    float t = Time * 1.7, s = 0, lean = 0.22 * (gust(PIT) - 0.45);
    [unroll] for (uint k = 0; k < 5; k++) {
        float4 o = TONGUE[k];
        float hi = o.y * (0.72 + 0.50 * noise(float2(t * 0.9, o.w)));
        float y = q.y / hi;
        if (y > 1.05) continue;
        float up = saturate(y);
        float wave = (noise(float2(y * 2.2 - t * 1.5, o.w + 2)) - 0.5) * 0.46 * up + (noise(float2(y * 5.0 - t * 2.6, o.w + 5)) - 0.5) * 0.16 * up;
        float x = q.x - o.x * (1 - 0.30 * up) - lean * q.y - wave;
        float w = o.z * (0.62 + 1.5 * up) * pow(saturate(1.04 - up), 1.15) + 0.008;
        s = max(s, (1 - abs(x) / w) * (1.15 - 0.55 * up));
    }
    if (s <= 0.02) return 0;
    float n = fbm(float2(q.x * 3.6, q.y * 2.6 - t * 1.25));
    return saturate(s * 1.05 - (0.62 - n) * (0.35 + 1.15 * saturate(q.y))) * smoothstep(-0.08, 0.04, q.y);
}
float3 flame_color(float h, float y) {
    float3 c = lerp(float3(0.55, 0.045, 0.006), float3(2.6, 0.56, 0.055), smoothstep(0.05, 0.42, h));
    c = lerp(c, float3(4.4, 1.95, 0.36), smoothstep(0.38, 0.78, h));
    return lerp(c, float3(5.6, 4.1, 1.9), smoothstep(0.74, 1.0, h) * (1 - 0.6 * y));
}
float3 flames(float2 b, float grow) {
    float2 q = float2((b.x - PIT.x) / 46, (PIT.y + 6 - b.y) / (104 * grow));
    if (abs(q.x) > 1.3 || q.y < -0.1 || q.y > 1.5) return 0;
    float h = burn(q);
    return h > 0.03 ? flame_color(h, q.y) * smoothstep(0.03, 0.22, h) : 0;
}
float smoke(float2 b) {
    float y = (PIT.y - 70 - b.y) / 330;
    if (y < 0 || y > 1.2) return 0;
    float x = (b.x - PIT.x - 74 * y * y - 26 * (noise(float2(y * 3.0 - Time * 0.22, 3)) - 0.5) * y * 2) / (20 + 88 * y);
    if (abs(x) > 1) return 0;
    float n = fbm(float2(x * 1.7 + 4, y * 5.5 - Time * 0.34));
    return smoothstep(0.40, 0.86, n) * (1 - x * x) * smoothstep(0, 0.14, y) * smoothstep(1.2, 0.35, y);
}
// Chispas que suben dando vueltas; con un comando que sale bien, muchas mas.
float3 embers(float2 b, float more) {
    float3 c = 0;
    if (abs(b.x - PIT.x - 20) > 170 || b.y > PIT.y || b.y < PIT.y - 360) return 0;
    uint n = 16 + uint(20 * saturate(more));
    [loop] for (uint k = 0; k < n; k++) {
        float life = 2.4 + 2.8 * hash1(k * 3 + 1), a = Time / life + hash1(k * 3 + 2), u = frac(a), s = hash1(k * 3 + uint(a) * 131);
        float2 at = PIT + float2((s - 0.5) * 34 + 30 * u * sin(u * (5 + 5 * s) + s * 40) + 46 * u * u, -30 - (170 + 170 * s) * u);
        float r = length(b - at) * Z;
        c += lerp(float3(3.4, 1.35, 0.30), float3(1.6, 0.20, 0.03), u) * smoothstep(1.55 * Scale, 0.35 * Scale, r) * (1 - u * u) * (0.65 + 0.35 * sin(Time * 17 + k));
    }
    return c;
}
float3 fireflies(float2 b) {
    float3 c = 0;
    [unroll] for (uint k = 0; k < 7; k++) {
        float s = hash1(k + 71), s2 = hash1(k + 171);
        float2 at = float2(k % 2 ? 985 + 330 * s : 250 + 300 * s, 300 + 270 * s2) + float2(26 * sin(Time * (0.23 + 0.2 * s) + k), 13 * sin(Time * (0.31 + 0.2 * s2) + 2 * k));
        float on = pow(saturate(sin(Time * (0.55 + 0.5 * s2) + 9 * s)), 3);
        float r = length(b - at);
        if (r < 14) c += float3(0.62, 0.95, 0.24) * on * (1.5 * smoothstep(1.5, 0.4, r * Z / Scale) + 0.10 * exp(-r * r / 22));
    }
    return c;
}

// --- letras ---

struct Lat { int2 id, in_; float2 mid; };  // celda, pixel adentro, centro (en pixeles horneados)
Lat lattice(float2 px, uint s) {
    Lat l;
    int2 q = int2(floor(px - Org)), z = int2(SZ[s].xy);
    l.id = int2(floor(float2(q) / z));
    l.in_ = q - l.id * z;
    l.mid = (float2(l.id) * z + z * 0.5) / Z + PIT;
    return l;
}
uint pick(uint ramp, float l, float2 id) {
    // cada celda se corre un poco en la rampa: parejo se veria como un degrade
    float v = l * 15.4 * (0.80 + 0.40 * hash2(id + 9)) + (hash2(id) - 0.5) * 2.2;
    return RAMP[ramp][uint(clamp(v, l > 0.055 ? 1 : 0, 15))];
}

// El nombre de quien señala el mouse.
float4 label(float2 px) {
    if (Misc.y < 0) return 0;
    uint i = uint(Misc.y), len = 0, sz = 0;
    [unroll] for (uint n = 0; n < 16; n++) if (letter(i, n) > 32) len = n + 1;
    if (len == 0) return 0;
    [unroll] for (uint k = 1; k < 8; k++) if (SZ[k].x <= 8 * Scale) sz = k;
    float4 g = State[S_FOLK + 2 * i];
    float2 w = float2(SZ[sz].xy), box = float2(len * w.x, w.y);
    float2 at = floor(Org + (g.xy + float2(0, -88 + 4 * (1 - Misc.z)) - PIT) * Z - float2(box.x / 2, box.y));
    at.x = clamp(at.x, 6 * Scale, Size.x - box.x - 6 * Scale);
    at.y = max(at.y, 4 * Scale);
    float2 q = floor(px) - at;
    if (any(q < float2(-6, -3) * Scale) || any(q >= box + float2(6, 3) * Scale)) return 0;
    float ink = 0;
    if (all(q >= 0) && all(q < box)) {
        uint c = letter(i, uint(q.x / w.x));
        if (c > 32 && c < 127) ink = glyph(c - 32, int2(q.x % w.x, q.y), sz);
    }
    float3 col = i == me() ? float3(1, 0.80, 0.46) : float3(0.93, 0.91, 0.86);
    return float4(lerp(float3(0.030, 0.034, 0.050), col, ink), (0.80 + 0.20 * ink) * Misc.z);
}

float4 overlay(float2 px) {
    if (CoverOn == 0) return term(px);
    float bottom = CoverRect.w;
    if (px.y >= bottom) return term(px);
    place();
    W = State[S_LIGHT];
    Misc = State[S_MISC];

    float2 b = to_art(px);
    Lat s = lattice(px, SA), f = lattice(px, SB);
    uint id, cid;
    float solid = raw(MAP, b).g * 18 - 10;
    float grow = (0.86 + 0.20 * W.w + 0.35 * Misc.x - 0.35 * Misc.w);

    // Lo de abajo: gente o escena, el pixel (la forma) y su celda (la letra).
    Hit h = folk(b, solid);
    float3 base, cell;
    float lit;
    if (h.a > 0) {
        Hit m = folk(f.mid, raw(MAP, f.mid).g * 18 - 10);
        base = h.c;
        cell = m.a > 0 ? m.c : h.c;
        lit = glyph(pick(R_FIG, luma(tone(cell * 2.2)), f.id), f.in_, SB);
        base = base * 0.50 + cell * lit * 1.15;
    } else {
        base = scene(b, id);
        cell = scene(s.mid, cid);
        float l = luma(tone(cell * (cid == 0 ? 1.6 : 2.4)));
        lit = glyph(pick(cid, l, s.id), s.in_, SA);
        float body = id == 0 ? 0.75 : id >= 9 ? 0.50 : 0.30;
        base = base * body + cell * lit * (id == 0 ? (cid == 0 ? 0.5 : 0) : id >= 9 ? 1.0 : 1.75);
        if (id == 0) {
            float4 mo = moon(b), mc = moon(s.mid);
            // estrellas: una letra por celda, con dos tamaños
            if (mo.a == 0) {
                float4 st = star(s.id, 0);
                if (st.a > 0) base += st.rgb * st.a * glyph(st.a > 0.62 ? 11 : st.a > 0.34 ? 10 : 14, s.in_, SA) * (1 - 0.7 * saturate(b.y / 270));
            } else base = mo.rgb * 0.62 + mc.rgb * 0.62 * glyph(RAMP[3][uint(3 + 12 * saturate(luma(mc.rgb)))], s.in_, SA);
        }
    }

    // El humo y las llamas: delante de los de atras, detras de los de adelante.
    if (h.a == 0 || h.y > 0) {
        float sm = smoke(b), sc = smoke(f.mid);
        if (sm + sc > 0) {
            float up = saturate((PIT.y - b.y) / 300);
            float3 c = lerp(float3(0.30, 0.115, 0.045) * W.w, float3(0.050, 0.066, 0.100), smoothstep(0.18, 0.62, up));
            base = lerp(base, c * 0.9, sm * 0.42) + c * sc * glyph(pick(R_SMOKE, sc * 0.85, f.id), f.in_, SB) * 0.8;
        }
        float3 fb = flames(b, grow), fc = flames(f.mid, grow);
        float l = luma(tone(fc * 0.42));
        base = lerp(base, 0, saturate(luma(fb) * 0.5)) + fb * 0.42 + fc * glyph(pick(R_FIRE, l, f.id + uint2(0, uint(Time * 9))), f.in_, SB) * 0.95;
    }
    base += embers(b, Misc.x + 0.6 * Misc.w) + aura(b) + fireflies(b);
    // El aire alrededor del fuego.
    float2 q = (b - PIT + float2(0, 26)) / float2(1.25, 1);
    float d = length(q);
    base += float3(0.130, 0.038, 0.008) * W.w * (exp(-d * d / 6000) + 0.13 * exp(-d / 170));

    // Lejos del fuego y contra los bordes se va apagando.
    float2 v = float2((b.x - PIT.x) / 1000, (b.y - 380) / 620);
    base *= 1 - 0.55 * smoothstep(0.15, 0.9, dot(v, v) * 1.6);
    float side = smoothstep(Panel - 7 * Cell.x, Panel + 5 * Cell.x, px.x);

    float a = smoothstep(0, 4.2 * Cell.y, bottom - px.y);
    a = a * a * (3 - 2 * a) * smoothstep(ART.y + 2, ART.y - 60, b.y) * smoothstep(0, 110, b.x) * smoothstep(0, 110, ART.x - b.x) * (1 - 0.76 * side);
    float4 col = float4(tone(base), a);
    float4 under = px.x < CoverRect.x + Cell.x && px.x >= CoverRect.x ? float4(Bg.rgb, 1) * term(float2(CoverRect.x + 1.5 * Cell.x, px.y)).a : term(px);
    float4 r = over(col, under);
    // El texto del costado, con un borde libre alrededor de las letras.
    if (px.x > Panel) {
        float near = 0, e = max(1, round(1.2 * Scale));
        [unroll] for (int y = -1; y <= 1; y++) [unroll] for (int x = -1; x <= 1; x++) near = max(near, ink(px + float2(x, y) * e));
        r = lerp(r, r * float4(0.35, 0.35, 0.35, 1), near * (1 - ink(px)));
        r = lerp(r, under, saturate(ink(px) * 1.3));
    }
    float4 n = label(px);
    return n.a > 0 ? over(n, r) : r;
}
