// SPDX-License-Identifier: GPL-3.0-only
layout(location = 0) in vec4 a; layout(location = 1) in vec4 b; uniform vec2 tam; out vec2 q; out vec4 pose;
void main() { vec2 e = vec2(gl_VertexID & 1, gl_VertexID >> 1) * 2. - 1.; q = e * 1.15; pose = b; float c = cos(b.x), s = sin(b.x); gl_Position = vec4((a.xy + mat2(c, s, -s, c) * e * a.z * 1.15) / tam * 2. - 1., 0, 1); }
