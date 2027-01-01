// SPDX-License-Identifier: GPL-3.0-only
// Dónde crece bosque (0 a 1), para plantar los árboles sin repetir la cuenta en cada uno.
in vec2 uv; out vec4 sale;
uniform sampler2D tTierra; uniform float lado, nieve; uniform vec2 sitio;
void main() {
    float e = 1.3 / float(textureSize(tTierra, 0).x), h = texture(tTierra, uv).r; vec2 q = vec2((uv.x - .5) * lado, uv.y * lado) + sitio;
    vec2 g = vec2(texture(tTierra, uv + vec2(e, 0)).r - texture(tTierra, uv - vec2(e, 0)).r, texture(tTierra, uv + vec2(0, e)).r - texture(tTierra, uv - vec2(0, e)).r) / (2. * e * lado);
    sale = vec4(hayBosque(h, 1. / sqrt(1. + dot(g, g)), nube(q * 2.7, 4), nube(q * 19., 3), nieve));
}
