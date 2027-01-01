// SPDX-License-Identifier: GPL-3.0-only
// Lo más alto que hay en cada cuadro del mapa: por arriba de eso el rayo pasa de largo, sin mirar punto por punto.
in vec2 uv; out vec4 sale;
uniform sampler2D tTierra;
void main() {
    ivec2 n = textureSize(tTierra, 0), c = ivec2(gl_FragCoord.xy), k = max(ivec2(1), ivec2(vec2(n) * uv / (vec2(c) + .5) + .5)); float m = -9.;
    for (int y = -1; y <= k.y; ++y) for (int x = -1; x <= k.x; ++x) m = max(m, texelFetch(tTierra, clamp(c * k + ivec2(x, y), ivec2(0), n - 1), 0).r);
    sale = vec4(m);
}
