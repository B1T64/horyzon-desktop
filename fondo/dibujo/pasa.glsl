// SPDX-License-Identifier: GPL-3.0-only
// Cuánta luz llega desde afuera a cada altura, según el ángulo.
const int PASOS = 96;
in vec2 uv; out vec4 sale;
void main() {
    float h = uv.y * uv.y * AIRE, r = RT + h, m0 = muHorizonte(h), mu = min(1., m0 + uv.x * uv.x * (1. - m0));
    float t = corte(r, mu, RA), dt = t / float(PASOS); vec3 s = vec3(0);
    for (int i = 0; i < PASOS; ++i) { float x = (float(i) + .5) * dt; s += frena(aire(max(0., sqrt(r * r + x * x + 2. * r * mu * x) - RT))) * dt; }
    sale = vec4(exp(-s), 1);
}
