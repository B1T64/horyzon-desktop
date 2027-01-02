// SPDX-License-Identifier: GPL-3.0-only
// La sombra que hacen las nubes en la tierra, una sola vez para todo el mapa.
in vec2 uv; out vec4 sale;
uniform vec3 luz;
//+ relieve
//+ nubes
void main() { vec2 p = vec2((uv.x - .5) * lado, uv.y * lado); sale = vec4(mix(sombraNubes(vec3(p.x, altura(p), p.y), luz), 1., exp(-dot(p, p) / 30.))); } // adelante da el sol: si se lo ve en la foto, es que nada lo tapa
