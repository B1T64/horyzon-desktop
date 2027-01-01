// SPDX-License-Identifier: GPL-3.0-only
in vec2 q; in vec3 tinta; in float tinta2; out vec4 sale; uniform int lineas;
void main() { float r = dot(q, q); sale = vec4(tinta * (lineas == 1 ? exp(-q.y * q.y * 7.) * (.35 + .65 * q.x * q.x) : exp(-r * 11.) + tinta2 * exp(-r * 2.4) * (1. - min(1., r))), 1); }
