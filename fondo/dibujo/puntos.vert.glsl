// SPDX-License-Identifier: GPL-3.0-only
// Una estrella, o un tramo de constelación: cuatro esquinas que mira la cámara.
layout(location = 0) in vec4 a; layout(location = 1) in vec4 b; // estrella: rumbo (3) y brillo; color. Tramo: punta y punta.
const float ALTO_BASE = 1440., MINIMO = 1.3, ALCANCE = 3.;   // los tamaños son para una pantalla de ese alto; una estrella más chica que MINIMO puntos titila: se la agranda y se la apaga
const float ANCHO_RAYA = 2.7; const vec3 COLOR_RAYA = vec3(.62, .78, 1.);
uniform mat3 ecuatorial; uniform vec2 tam; uniform float zoom, horizonte; uniform int lineas; out vec2 q; out vec3 tinta; out float tinta2; out vec2 puntas;
vec2 enFoto(vec3 d) { return vec2(2. * d.x / (1. + d.z) * zoom * tam.y / tam.x * 2., (2. * d.y / (1. + d.z) * zoom + horizonte) * 2. - 1.); }
void main() {
    vec2 e = vec2(gl_VertexID & 1, gl_VertexID >> 1) * 2. - 1.; vec3 d = ecuatorial * a.xyz; q = e; tinta = b.rgb; tinta2 = b.w; puntas = vec2(0); gl_Position = vec4(9, 9, 9, 1);
    if (lineas == 0) { if (d.z < -.3 || d.y < 0.) return; float r = max(MINIMO, a.w * tam.y / ALTO_BASE ); tinta /= max(1., pow(MINIMO * ALTO_BASE / tam.y / a.w, 2.) * .6); gl_Position = vec4(enFoto(d) + e * r * ALCANCE / tam * 2., 0, 1); }
    else { // llega casi hasta la estrella y se va apagando de a poco, nunca cortada; y de ancho, lo justo para que no se vean escalones
        vec3 f = ecuatorial * b.xyz; if (d.z < .1 || f.z < .1) return; vec2 u = enFoto(d) * tam * .5, v = enFoto(f) * tam * .5; float px = max(1., tam.y / ALTO_BASE), largo = length(v - u), x = (e.x * .5 + .5) * largo, hueco = min(2. * px, largo * .1), sube = min(9. * px, largo * .3); vec2 w = (v - u) / largo;
        puntas = (vec2(x, largo - x) - hueco) / sube; tinta = vec3(b.w) * COLOR_RAYA * smoothstep(-.02, .08, min(d.y, f.y)); gl_Position = vec4((u + w * x + vec2(-w.y, w.x) * e.y * ANCHO_RAYA * px) / tam * 2., 0, 1);
    }
}
