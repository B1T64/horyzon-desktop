// SPDX-License-Identifier: GPL-3.0-only
// Cuánta luz hay en cada zona de la miniatura, en logaritmo, como la ve el ojo.
in vec2 uv; out vec4 sale; uniform sampler2D tFoto;
const vec2 CUADROS = vec2(512, 288); // cuatro por lado en cada punto de «medida», que es de 128 x 72
void main() { float s = 0.; for (int x = 0; x < 4; ++x) for (int y = 0; y < 4; ++y) s += log(1e-9 + dot(texture(tFoto, uv + (vec2(x, y) - 1.5) / CUADROS).rgb, GRIS)); sale = vec4(s / 16.); }
