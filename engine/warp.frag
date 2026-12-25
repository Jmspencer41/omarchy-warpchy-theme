#version 440
// Warpchy: a procedural warp-drive. Stars are streaks (capsules) in perspective, optionally with a
// swirling tunnel, a core of light at the vanishing point, a nebula and a lens. One pass, no textures.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec2 res;
    vec2 center;      // vanishing point, 0..1
    vec2 shakeOff;    // camera shake, in view units
    float time;       // seconds, for twinkle / nebula / grain
    float travel;     // distance travelled; advances faster at higher warp
    float warp;       // 0 = drifting points, 1 = full warp
    float density;
    float layers;     // 1..5 depth layers
    float size;
    float streak;
    float glow;
    float core;
    float tunnel;
    float twist;
    float rollA;      // camera roll angle
    float nebula;
    float flare;
    float aberr;
    float vignette;
    float scan;
    float grain;
    float flash;
    float alert;
    float flow;       // 0 out, 1 in, 2 left, 3 right, 4 up, 5 down
    float accentPct;
    float tunnelTravel;  // the tunnel keeps its own pace, apart from the stars
    float tunnelBright;  // extra gain for the tunnel
    float starGain;      // how bright the stars are (0 hides them, leaving the tunnel alone)
    float hole;          // radius of an empty center, 0 = none
    float ringGlow;      // brightness of the glowing ring around the empty center
    float ringWidth;     // how soft the ring is
    vec4 colStar;
    vec4 colA;
    vec4 colB;
    vec4 colNebA;
    vec4 colNebB;
    vec4 colAlert;
};

const float TAU = 6.2831853;

float h11(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float h21(vec2 p)  { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float h31(vec3 p)  { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }

float noise3(vec3 p) {
    vec3 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = mix(mix(h31(i), h31(i + vec3(1,0,0)), f.x), mix(h31(i + vec3(0,1,0)), h31(i + vec3(1,1,0)), f.x), f.y);
    float b = mix(mix(h31(i + vec3(0,0,1)), h31(i + vec3(1,0,1)), f.x), mix(h31(i + vec3(0,1,1)), h31(i + vec3(1,1,1)), f.x), f.y);
    return mix(a, b, f.z);
}
float fbm3(vec3 p) {
    float s = 0.0, a = 0.5;
    for (int i = 0; i < 4; i++) { s += a * noise3(p); p = p * 2.03 + 11.7; a *= 0.5; }
    return s;
}

// One layer of streaking stars. q is the view (about -1..1 vertically). Returns light.
vec3 starLayer(vec2 q, float li, float nl, float aspect) {
    float k = li / max(1.0, nl - 1.0);               // 0 = far layer, 1 = near layer
    float lsp = 0.55 + 1.05 * k;                      // nearer layers move faster
    float pxu = 2.0 / res.y;                          // one pixel, in view units
    vec3 acc = vec3(0.0);

    float alongPos, across, cellW, rowId, fu, headMax;
    bool radial = flow < 1.5;
    float seed = li * 57.3 + 3.1;

    float N;
    if (radial) {
        float a = atan(q.y, q.x) + rollA;
        float r = length(q);
        N = floor((70.0 + 230.0 * density) * (1.0 + 0.2 * li));
        float u = (a / TAU + 0.5) * N;
        rowId = floor(u); fu = fract(u);
        cellW = TAU * max(r, 1e-3) / N;
        alongPos = r;
        headMax = max(2.7, length(vec2(aspect, 1.0)) * 1.15);   // reach the corners of ultrawide screens
    } else {
        bool horiz = flow < 3.5;
        float ac = horiz ? 1.0 : aspect;              // extent of the "across" axis
        N = floor((24.0 + 80.0 * density) * (1.0 + 0.2 * li) * ac);
        float cv = horiz ? q.y : q.x;
        float v = (cv / (2.0 * ac) + 0.5) * N;
        rowId = floor(v); fu = fract(v);
        cellW = 2.0 * ac / N;
        float al = horiz ? q.x : q.y;
        // flow 2 = left, 4 = up: against the axis. 3 = right, 5 = down: along it.
        float sgn = (flow < 2.5 || (flow > 3.5 && flow < 4.5)) ? -1.0 : 1.0;
        alongPos = al * sgn;
        headMax = (horiz ? aspect : 1.0) + 0.4;
    }

    float h1 = h21(vec2(rowId, seed));
    float h2 = h21(vec2(rowId * 1.7, seed + 13.1));
    float h3 = h21(vec2(rowId * 2.9, seed + 29.3));
    float h4 = h21(vec2(rowId * 0.7, seed + 47.9));

    float z = fract(h2 + travel * lsp * (0.8 + 0.4 * h1));
    if (flow > 0.5 && flow < 1.5) z = 1.0 - z;       // flying into the distance
    float head, L;
    if (radial) {
        head = pow(z, 2.2) * headMax;
        L = warp * streak * (0.03 + 0.55 * head) * (0.5 + h3);
    } else {
        head = mix(-headMax, headMax, z);
        L = warp * streak * (0.04 + 0.32 * lsp) * (0.5 + h3);
    }

    float off = 0.5 + (h1 - 0.5) * 0.3;
    float cd = (fu - off) * cellW;
    float w = pxu * size * (0.55 + 1.5 * (radial ? z : k) * (0.4 + h3));
    w = min(w, 0.18 * cellW);
    w = max(w, pxu * 0.35);

    // distance from the segment [head - L, head]
    float da = max(max(alongPos - head, (head - L) - alongPos), 0.0);
    float body = clamp((head - alongPos) / max(L, 1e-4), 0.0, 1.0);
    float taper = (L > 1e-3) ? (1.0 - body) : 1.0;
    float d2 = da * da + cd * cd;
    float I = exp(-d2 / (w * w)) * mix(0.35, 1.0, taper);
    I += glow * 0.16 * exp(-d2 / (w * w * 14.0)) * (0.4 + 0.6 * taper);

    float fadeIn = smoothstep(0.01, 0.22, radial ? head : (z * 3.0));
    float fadeOut = 1.0 - smoothstep(0.9, 1.0, z);
    float tw = mix(1.0, 0.75 + 0.25 * sin(time * (1.0 + 3.0 * h2) + h1 * TAU), 1.0 - warp);
    I *= (0.35 + 0.9 * (radial ? z : (0.4 + 0.6 * k))) * fadeIn * fadeOut * tw;

    vec3 col = mix(colStar.rgb, colA.rgb, 0.62);
    if (h4 < accentPct) col = mix(col, (h4 < accentPct * 0.5 ? colA.rgb : colB.rgb), 0.85);
    // hot white head, tinted tail
    col = mix(col, vec3(1.0), 0.3 * exp(-5.0 * body));
    return col * I;
}

vec3 starField(vec2 q, float aspect) {
    vec3 c = vec3(0.0);
    for (int i = 0; i < 5; i++) {
        if (float(i) >= layers) break;
        c += starLayer(q, float(i), layers, aspect);
    }
    return c;
}

// The swirling energy tunnel seen from inside.
vec3 tunnelLayer(vec2 q) {
    float r = max(length(q), 1e-3);
    float a = atan(q.y, q.x) + rollA;
    float dir = (flow > 0.5 && flow < 1.5) ? -1.0 : 1.0;
    float zz = 1.0 / (r + 0.15) * 0.9 - tunnelTravel * 0.55 * dir;
    a += twist * (1.0 / (r + 0.2));
    vec3 p = vec3(cos(a) * 1.3, sin(a) * 1.3, zz * 0.8);
    float n = fbm3(p);
    float m = fbm3(p * 1.7 + 5.2);
    float bands = pow(0.5 + 0.5 * sin(zz * 9.0 + n * 5.0), 6.0);
    float I = pow(smoothstep(0.25, 0.85, n), 1.8) * 0.9 + bands * 0.45 * n;
    I *= smoothstep(0.0, 0.45, r) * (0.35 + 0.65 * smoothstep(0.2, 1.4, r));
    vec3 col = mix(colA.rgb, colB.rgb, smoothstep(0.3, 0.8, m));
    col = mix(col, vec3(1.0), 0.25 * bands);
    return col * I * tunnel * tunnelBright * warp * warp * 1.3;
}

// Everything smooth: nebula, tunnel, core, flare. These have no fine detail, so they are drawn once.
vec3 backdrop(vec2 q) {
    float r = length(q);
    vec3 c = vec3(0.0);
    // nebula: slow clouds, drifting with the travel
    if (nebula > 0.001) {
        vec3 p = vec3(q * 1.1, time * 0.02 + travel * 0.04);
        float n = fbm3(p * 1.6);
        float m = fbm3(p * 1.6 + 7.3);
        c += mix(colNebA.rgb, colNebB.rgb, m) * pow(n, 2.4) * nebula * 1.6;
    }
    c += colNebA.rgb * 0.035;
    if (tunnel > 0.001) c += tunnelLayer(q);
    // the light at the end of the tunnel
    if (core > 0.001) {
        float cg = exp(-r * 5.5) * 1.1 + exp(-r * 1.6) * 0.22;
        c += mix(colStar.rgb, vec3(1.0), 0.6) * cg * core * (0.12 + 0.88 * warp * warp);
    }
    if (flare > 0.001) {
        float f = exp(-abs(q.y) * 38.0) * exp(-abs(q.x) * 1.1);
        c += mix(colB.rgb, vec3(1.0), 0.35) * f * flare * 0.55 * warp;
    }
    return c;
}

// The stars, with chromatic aberration: red and blue are drawn a hair apart (two samples; green is
// their mean). Drawing the whole scene three times for this was the engine's biggest cost.
vec3 stars(vec2 q, float aspect) {
    if (aberr > 0.001) {
        float ab = aberr * 0.014 * (0.3 + warp);
        vec3 a = starField(q * (1.0 - ab), aspect), b = starField(q * (1.0 + ab), aspect);
        return vec3(a.r, 0.5 * (a.g + b.g), b.b) * starGain;
    }
    return starField(q, aspect) * starGain;
}

vec3 scene(vec2 q, float aspect) {
    float r = length(q);
    vec3 c = stars(q, aspect) + backdrop(q);
    // an empty center with a glowing ring around it, like an eclipse or an event horizon
    if (hole > 0.001) {
        float edge = max(ringWidth, 0.01);
        c *= smoothstep(hole - edge * 0.5, hole + edge * 0.35, r);
        float d = (r - hole) / edge;
        float ring = exp(-d * d * (d < 0.0 ? 5.0 : 1.4));
        float arc = 0.78 + 0.22 * sin(atan(q.y, q.x) * 2.0 + time * 0.35);
        c += mix(colA.rgb, colStar.rgb, 0.55) * ring * arc * ringGlow * (0.45 + 0.55 * warp);
        c += colB.rgb * exp(-max(d, 0.0) * 0.9) * ringGlow * 0.06 * step(0.0, d);
    }
    return c;
}

void main() {
    vec2 uv = qt_TexCoord0;
    float aspect = res.x / res.y;
    vec2 q = (uv - center) * vec2(aspect, 1.0) * 2.0 + shakeOff;

    vec3 col = scene(q, aspect);

    float r = length(q);
    col += vec3(1.0) * flash * (0.35 + 0.65 * exp(-r * 1.4));
    col += colAlert.rgb * alert * (0.08 + 0.32 * smoothstep(0.3, 1.8, r));

    col *= 1.0 - vignette * smoothstep(0.55, 1.7, length((uv - 0.5) * vec2(aspect, 1.0) * 2.0));
    col *= 1.0 - scan * 0.5 * (0.5 + 0.5 * sin(uv.y * res.y * 3.14159));
    col += (h21(uv * res + fract(time)) - 0.5) * grain * 0.12;

    col = 1.0 - exp(-col * 1.35);            // soft shoulder instead of a hard clip
    float lum = dot(col, vec3(0.299, 0.587, 0.114));
    col = mix(vec3(lum), col, 1.25);          // the shoulder desaturates, so give some back
    fragColor = vec4(max(col, 0.0), 1.0) * qt_Opacity;
}
