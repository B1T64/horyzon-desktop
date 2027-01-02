// SPDX-License-Identifier: GPL-3.0-only
// La sombra de los cerros, una sola vez para todo el mapa: el sol no se mueve mientras se dibuja. r: desde qué altura se lo ve; g: a qué distancia está lo que lo tapa.
in vec2 uv; out vec4 sale;
uniform vec3 luz;
//+ relieve
void main() {
    vec2 p = vec2((uv.x - .5) * lado, uv.y * lado); sale = vec4(-9, 1, 0, 1); if (abs(p.x) > p.y * 1.25 + 2. || luz.y < -.02) return; // lo que no entra en la foto, no
    float largo = length(luz.xz), sube = luz.y / max(1e-4, largo), h = altura(p), s = 1e9, t = .03; vec2 l = luz.xz / max(1e-4, largo);
    for (int i = 0; i < 48; ++i) { if (h + sube * t > maxTierra) break; float q = altura(p + l * t) - sube * t, f = (h - q) / t; if (f < s) { s = f; sale.rg = vec2(q, t * length(vec2(1, sube))); } t += max(.02 + t * .05, (h - q) * .5); }
}
