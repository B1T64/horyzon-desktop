// SPDX-License-Identifier: GPL-3.0-only
// Ruido en tres dimensiones que se repite sin costuras: con esto se forman las nubes. r: bollos; g y b: bollos chicos; a: suave.
in vec2 uv; out vec4 sale;
uniform float capa;
vec3 azar3(ivec3 p, int n) { uvec3 q = uvec3((p % n + n) % n); return vec3(dado(q), dado(q + 91u), dado(q + 173u)); }
float perlin(vec3 p, int n) {
    p *= float(n); vec3 i = floor(p), f = p - i, u = f * f * f * (f * (f * 6. - 15.) + 10.); float s = 0.;
    for (int k = 0; k < 8; ++k) { vec3 o = vec3(k & 1, (k >> 1) & 1, k >> 2), w = mix(1. - u, u, o); s += dot(normalize(azar3(ivec3(i + o), n) - .5), f - o) * w.x * w.y * w.z; }
    return s;
}
float worley(vec3 p, int n) {
    p *= float(n); vec3 i = floor(p), f = p - i; float m = 1.;
    for (int x = -1; x < 2; ++x) for (int y = -1; y < 2; ++y) for (int z = -1; z < 2; ++z) { vec3 o = vec3(x, y, z), d = o + azar3(ivec3(i + o), n) - f; m = min(m, dot(d, d)); }
    return 1. - sqrt(m);
}
// Cuántas celdas de cada uno entran en el cubo: tiene que ser entero, para que al repetirse no se vea la costura.
const int SUAVE = 4, CAPAS = 4; const ivec3 GORDOS = ivec3(6, 12, 24); const ivec2 CHICOS = ivec2(14, 28);
void main() {
    vec3 p = vec3(uv, capa); float a = 0., k = .5; int n = SUAVE;
    for (int i = 0; i < CAPAS; ++i) { a += k * perlin(p, n); n *= 2; k *= .5; }
    float suave = clamp(a * .9 + .5, 0., 1.), w = worley(p, GORDOS.x) * .625 + worley(p, GORDOS.y) * .25 + worley(p, GORDOS.z) * .125;
    sale = vec4(clamp(remapa(suave, 0., 1., w * .85, 1.), 0., 1.), w, worley(p, CHICOS.x) * .6 + worley(p, CHICOS.y) * .4, suave);
}
