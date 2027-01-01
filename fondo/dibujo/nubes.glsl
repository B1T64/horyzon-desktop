// SPDX-License-Identifier: GPL-3.0-only
// Cuánta nube hay en cada punto, y cuánta luz tapa.
uniform sampler3D tRuido; uniform vec2 viento; uniform float cubre, base, alto; uniform vec2 arriba;
float grueso; // qué copia del ruido se lee: las chicas entran en la memoria rápida de la placa, y de lejos se ven igual
float abre = 0.; // alrededor del sol o la luna las nubes se abren un poco, para que se entienda dónde están
bool vacio = false; // no había nubes ni cerca
vec4 bollos(vec3 q, float fina) { return textureLod(tRuido, q, max(0., grueso - fina)); }
float densidad(vec3 p, float h, bool fino) {
    if (h < 0. || h > 1. || cubre <= 0.) return 0.;
    vec3 q = p + vec3(viento.x, 0, viento.y) + vec3(h * .5, 0, 0);
    float zona = bollos(vec3(q.xz * .026, .31), 9.).a * .6 + bollos(vec3(q.xz * .071, .77), 9.).a * .4, c = clamp(cubre + (zona - .5) * 2.3 - abre, 0., 1.) * smoothstep(arriba.x, arriba.y, length(p.xz)); // y el cielo de arriba queda más abierto
    if (c < .02) { vacio = true; return 0.; }
    vec4 n = bollos(q * vec3(.062, .085, .062), 4.); float b = clamp(remapa(n.r, (n.g - 1.) * .75, 1., 0., 1.), 0., 1.);
    b *= smoothstep(0., .10, h) * smoothstep(1., .18 + .5 * c, h);
    float d = clamp(remapa(b, 1. - c * .86, 1., 0., 1.) * 1.25 - .03, 0., 1.) * c;
    if (fino && d > 0.) { float e = bollos(q * vec3(.32, .42, .32), 1.7).b * .7 + bollos(q * 1.05, 0.).g * .3; d = clamp(remapa(d, mix(e, 1. - e, clamp(h * 6., 0., 1.)) * .38, 1., 0., 1.), 0., 1.); }
    return d;
}
float sombraNubes(vec3 p, vec3 l) { if (l.y < .02) return 1.; float s = 0.; grueso = 2.; for (int i = 0; i < 4; ++i) { float h = (float(i) + .5) / 4.; s += densidad(p + l * ((base + h * alto - p.y) / l.y), h, false) * alto / 4. / max(l.y, .15); } return exp(-s * 9.); }
