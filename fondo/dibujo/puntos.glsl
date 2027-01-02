// SPDX-License-Identifier: GPL-3.0-only
// Una estrella: un centro chico y un resplandor alrededor, más grande en las brillantes. O una raya, que se apaga en las puntas.
const float CENTRO = 11., RESPLANDOR = 2.4, RAYA = 4.5; // cuánto se achica cada uno: más alto, más fino
in vec2 q; in vec3 tinta; in float tinta2; in vec2 puntas; out vec4 sale; uniform int lineas;
void main() { float r = dot(q, q); sale = vec4(tinta * (lineas == 1 ? exp(-q.y * q.y * RAYA) * smoothstep(0., 1., puntas.x) * smoothstep(0., 1., puntas.y) : exp(-r * CENTRO) + tinta2 * exp(-r * RESPLANDOR) * (1. - min(1., r))), 1); }
