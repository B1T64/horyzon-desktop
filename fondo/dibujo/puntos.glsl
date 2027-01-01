// SPDX-License-Identifier: GPL-3.0-only
in vec2 q; in vec3 tinta; in float tinta2; in vec2 puntas; out vec4 sale; uniform int lineas;
void main() { float r = dot(q, q); sale = vec4(tinta * (lineas == 1 ? exp(-q.y * q.y * 4.5) * smoothstep(0., 1., puntas.x) * smoothstep(0., 1., puntas.y) : exp(-r * 11.) + tinta2 * exp(-r * 2.4) * (1. - min(1., r))), 1); }
