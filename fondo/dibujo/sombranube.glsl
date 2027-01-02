// SPDX-License-Identifier: GPL-3.0-only
// La sombra que hacen las nubes en la tierra, una sola vez para todo el mapa.
in vec2 uv; out vec4 sale;
uniform vec3 luz;
//+ relieve
//+ nubes
const float SOL_ADELANTE = 30.; // km2: hasta unos 5 km no hay sombra de nubes
void main() { vec2 p = vec2((uv.x - .5) * lado, uv.y * lado); sale = vec4(mix(sombraNubes(vec3(p.x, altura(p), p.y), luz), 1., exp(-dot(p, p) / SOL_ADELANTE))); } // adelante da el sol: si se lo ve en la foto, es que nada lo tapa
