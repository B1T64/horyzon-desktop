// SPDX-License-Identifier: GPL-3.0-only
// Lo que se ve de la foto a medio hacer, para compararla después con la más hecha.
in vec2 uv; out vec4 sale; uniform sampler2D tFoto; uniform float expone;
//+ curva
void main() { sale = vec4(claro(texelFetch(tFoto, ivec2(gl_FragCoord.xy), 0).rgb, expone)); }
