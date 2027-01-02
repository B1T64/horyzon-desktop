// SPDX-License-Identifier: GPL-3.0-only
// Achica (agranda = 0) o agranda, con esa fuerza, para el resplandor de lo muy brillante.
in vec2 uv; out vec4 sale; uniform sampler2D tFoto; uniform float agranda, tope; uniform vec2 px;
const float CHISPA = 30.; // un punto solo no puede pesar más que esto, en veces el tope: si no, parpadea
void main() {
    vec3 c = vec3(0);
    if (agranda <= 0.) { for (int x = 0; x < 4; ++x) for (int y = 0; y < 4; ++y) c += min(texture(tFoto, uv + (vec2(x, y) - 1.5) * px).rgb, vec3(tope > 0. ? tope * CHISPA : 1e9)) / 16.; if (tope > 0.) c *= smoothstep(tope, tope * 4., max(c.r, max(c.g, c.b))); }
    else for (int x = -1; x < 2; ++x) for (int y = -1; y < 2; ++y) c += texture(tFoto, uv + vec2(x, y) * px).rgb * float((2 - abs(x)) * (2 - abs(y))) / 16. * agranda;
    sale = vec4(c, 1);
}
