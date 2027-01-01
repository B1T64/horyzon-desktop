// SPDX-License-Identifier: GPL-3.0-only
in vec2 uv; out vec4 sale; uniform sampler2D tFoto;
void main() { float s = 0.; for (int x = 0; x < 4; ++x) for (int y = 0; y < 4; ++y) s += log(1e-9 + dot(texture(tFoto, uv + (vec2(x, y) - 1.5) / vec2(512, 288)).rgb, vec3(.2126, .7152, .0722))); sale = vec4(s / 16.); }
