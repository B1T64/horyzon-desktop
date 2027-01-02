// SPDX-License-Identifier: GPL-3.0-only
// Cuánta nube hay en cada punto, y cuánta luz tapa.
uniform sampler3D tRuido; uniform vec2 viento; uniform float cubre, base, alto; uniform vec2 arriba;
float grueso; // qué copia del ruido se lee: las chicas entran en la memoria rápida de la placa, y de lejos se ven igual
float abre = 0.; // alrededor del sol o la luna las nubes se abren un poco, para que se entienda dónde están
bool vacio = false; // no había nubes ni cerca
// Veces que se repite el ruido por km: más alto, nubes más chicas. En dos direcciones distintas se ve la repetición; por eso cada capa va con otra.
const float ZONAS = .026, ZONITAS = .071;                                              // dónde hay nubes y dónde se abre el cielo
const vec3 BOLLO = vec3(.062, .085, .062), BORDE_NUBE = vec3(.32, .42, .32); const float HILACHA = 1.05;  // el cuerpo, lo que le come el borde, y las hilachas
const float COME = .38;                                                                // cuánto se come el borde: más alto, nubes más deshechas
const float INCLINA = .5, VARIA = 2.3, NADA = .02;                                     // cuánto las tumba el viento de abajo a arriba; cuánto cambia de una zona a otra; con menos que esto no hay nube
const int PASOS_SOMBRA = 4; const float TAPA_NUBE = 9., SOL_BAJO = .02;                // la sombra en el suelo: cuántos pasos, y cuánto oscurece
vec4 bollos(vec3 q, float fina) { return textureLod(tRuido, q, max(0., grueso - fina)); }
float densidad(vec3 p, float h, bool fino) {
    if (h < 0. || h > 1. || cubre <= 0.) return 0.;
    vec3 q = p + vec3(viento.x, 0, viento.y) + vec3(h * INCLINA, 0, 0);
    float zona = bollos(vec3(q.xz * ZONAS, .31), 9.).a * .6 + bollos(vec3(q.xz * ZONITAS, .77), 9.).a * .4, c = clamp(cubre + (zona - .5) * VARIA - abre, 0., 1.) * smoothstep(arriba.x, arriba.y, length(p.xz)); // y el cielo de arriba queda más abierto
    if (c < NADA) { vacio = true; return 0.; }
    vec4 n = bollos(q * BOLLO, 4.); float b = clamp(remapa(n.r, (n.g - 1.) * .75, 1., 0., 1.), 0., 1.);
    b *= smoothstep(0., .10, h) * smoothstep(1., .18 + .5 * c, h);
    float d = clamp(remapa(b, 1. - c * .86, 1., 0., 1.) * 1.25 - .03, 0., 1.) * c;
    if (fino && d > 0.) { float e = bollos(q * BORDE_NUBE, 1.7).b * .7 + bollos(q * HILACHA, 0.).g * .3; d = clamp(remapa(d, mix(e, 1. - e, clamp(h * 6., 0., 1.)) * COME, 1., 0., 1.), 0., 1.); }
    return d;
}
float sombraNubes(vec3 p, vec3 l) { if (l.y < SOL_BAJO) return 1.; float s = 0.; grueso = 2.; for (int i = 0; i < PASOS_SOMBRA; ++i) { float h = (float(i) + .5) / float(PASOS_SOMBRA); s += densidad(p + l * ((base + h * alto - p.y) / l.y), h, false) * alto / float(PASOS_SOMBRA) / max(l.y, .15); } return exp(-s * TAPA_NUBE); }
