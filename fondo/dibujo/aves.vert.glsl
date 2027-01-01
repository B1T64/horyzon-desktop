// SPDX-License-Identifier: GPL-3.0-only
layout(location = 0) in vec4 a; layout(location = 1) in vec4 b; uniform vec2 tam; uniform float uno; out vec2 q; flat out vec2 alas;
void main() { vec2 e = (vec2(gl_VertexID & 1, gl_VertexID >> 1) * 2. - 1.) * (uno * 1.3 + 2.); q = e; alas = b.xy; gl_Position = vec4((a.xy + e * a.z) / tam * 2. - 1., 0, 1); }
