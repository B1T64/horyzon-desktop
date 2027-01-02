// SPDX-License-Identifier: GPL-3.0-only
// La sombra de los cerros y la nieve, una sola vez para todo el mapa: el sol no se mueve mientras se dibuja. r: desde qué altura se lo ve; g: a qué distancia está lo que lo tapa; b: cuánta nieve queda, en metros.
in vec2 uv; out vec4 sale;
uniform vec3 luz, mediodia; uniform vec2 sopla, sitio; uniform float nieve; // mediodia: dónde está el sol al mediodía; sopla: hacia dónde va el viento, de largo 1
//+ relieve
const int PASOS = 48; const float CERCA = .03, PASO_MIN = .02, CRECE = .05; // de a cuánto se avanza hacia el sol, en km: lejos, pasos más largos
// La nieve. Cae más arriba; el sol derrite la ladera que mira al mediodía; y el viento la saca de donde pega y la deja atrás de los cerros.
const float CAE = 1.2;                                    // metros, bien arriba de donde empieza
const float REPARO = .3; const int TRAMOS = 8;            // hasta cuántos km contra el viento se mira, y en cuántos tramos
const float CARGA = 15., PELADO = .12, MONTON = 2.3;      // con cuántos grados de reparo hay el doble; y cuánto queda, como poco y como mucho, respecto de lo que cae
const float AL_SOL = .7, SOL_MIN = .25, SOL_MAX = 1.5;    // cuánto pesa el sol
// Qué tan reparado está: el ángulo más alto que se ve contra el viento (el índice Sx de Winstral y otros, 2002), en tres direcciones. Negativo: está expuesto. En grados.
float reparo(vec2 p, float h) {
    float suma = 0.;
    for (int j = -1; j <= 1; ++j) { float a = float(j) * .26, mayor = -9.; vec2 v = -(mat2(cos(a), sin(a), -sin(a), cos(a)) * sopla); for (int i = 1; i <= TRAMOS; ++i) { float x = REPARO * float(i * i) / float(TRAMOS * TRAMOS) + .02; mayor = max(mayor, (altura(p + v * x) - h) / x); } suma += atan(mayor); }
    return degrees(suma / 3.);
}
// El viento rellena las canaletas y pela los filos: cuánto más alto está lo de alrededor, para cada lado (como la curvatura de Liston y Elder, 2006).
const float HUECO = 7., HUECO_MIN = -.8, HUECO_MAX = 2.;  // cuánto pesa, y entre qué valores
float hundido(vec2 p, float h, float e) { return (altura(p + vec2(e, 0)) + altura(p - vec2(e, 0)) + altura(p + vec2(0, e)) + altura(p - vec2(0, e)) - 4. * h) / (4. * e); }
float nevada(vec2 p) {
    float h = altura(p), k = enBosque(p).g * 2. - 1., cae = CAE * smoothstep(-.45, .65, h - nieve + k * .2); if (cae <= 0. || (moja > 0 && h <= 0.)) return 0.;
    vec3 n = vec3(-cuesta(p, .03), 1).xzy; float sol = max(0., dot(normalize(n), mediodia)) / max(.2, mediodia.y); // 1: lo que recibe lo llano
    return cae * clamp(1. + AL_SOL * (1. - sol), SOL_MIN, SOL_MAX) * clamp(1. + reparo(p, h) / CARGA, PELADO, MONTON) * (1. + clamp(HUECO * (hundido(p, h, .04) + hundido(p, h, .1)), HUECO_MIN, HUECO_MAX));
}
void main() {
    vec2 p = vec2((uv.x - .5) * lado, uv.y * lado); sale = vec4(-9, 1, 0, 1); if (abs(p.x) > p.y * 1.25 + 2.) return; sale.b = nevada(p); if (luz.y < SIN_SOL) return; // lo que no entra en la foto, no
    float largo = length(luz.xz), sube = luz.y / max(1e-4, largo), h = altura(p), s = 1e9, t = CERCA; vec2 l = luz.xz / max(1e-4, largo);
    for (int i = 0; i < PASOS; ++i) { if (h + sube * t > maxTierra) break; float q = altura(p + l * t) - sube * t, f = (h - q) / t; if (f < s) { s = f; sale.rg = vec2(q, t * length(vec2(1, sube))); } t += max(PASO_MIN + t * CRECE, (h - q) * .5); }
}
