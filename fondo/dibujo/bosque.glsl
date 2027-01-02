// SPDX-License-Identifier: GPL-3.0-only
// Qué crece en cada lugar, para no repetir la cuenta en cada árbol y en cada mata. r: bosque; g: las manchas grandes, de 0 a 1, más chico donde junta agua; b: pasto; a: cuál de las dos especies.
in vec2 uv; out vec4 sale;
uniform sampler2D tTierra; uniform float lado, nieve, arboleda, sueltos, orilla, limite; uniform vec2 sitio;
const float MANCHA = 2.7, MATA = 19.; // manchas de monte y de matas, por km
const float HONDONADA = .06, JUNTA = 5.; // km alrededor para saber si es un bajo, y cuánto más verde es donde junta agua
const float OTRA = 3.1;               // y las de una u otra especie
void main() {
    float e = 1.3 / float(textureSize(tTierra, 0).x), h = texture(tTierra, uv).r; vec2 q = vec2((uv.x - .5) * lado, uv.y * lado) + sitio;
    vec2 g = vec2(texture(tTierra, uv + vec2(e, 0)).r - texture(tTierra, uv - vec2(e, 0)).r, texture(tTierra, uv + vec2(0, e)).r - texture(tTierra, uv - vec2(0, e)).r) / (2. * e * lado);
    float lisa = 1. / sqrt(1. + dot(g, g)), k = nube(q * MANCHA, 4), k2 = nube(q * MATA, 3), seco = smoothstep(orilla, orilla * 2.5, h);
    float pasto = smoothstep(LLANO_PASTO, .88, lisa + k2 * .10) * seco * (nieve < 0. ? .16 * smoothstep(-.1, .4, k + k2) : smoothstep(.10, -.16, h + k * .16 - nieve)); // todo nevado: asoman unas matas
    float monte = hayBosque(h, lisa, k - (1. - arboleda) * .5, k2, limite, orilla) * min(1., arboleda * 1.5), solo = sueltos * smoothstep(.78, .88, lisa) * seco * smoothstep(limite, limite * .7, h) * smoothstep(-.25, .25, k2 + k);
    float o = HONDONADA / lado, bajo = (texture(tTierra, uv + vec2(o, 0)).r + texture(tTierra, uv - vec2(o, 0)).r + texture(tTierra, uv + vec2(0, o)).r + texture(tTierra, uv - vec2(0, o)).r - 4. * h) / (4. * HONDONADA);
    sale = vec4(max(monte, solo), k * .5 + .5 - clamp(bajo * JUNTA, -.04, .22), pasto, ruido((q - sitio) * OTRA) * .5 + .5);
}
