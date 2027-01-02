// SPDX-License-Identifier: GPL-3.0-only
// El agua: olas de lejos y de cerca, lo que refleja y el brillo del sol o la luna.
uniform int mansa; // agua de lago: sin viento del mar
const int OLAS = 22; const float MAS_CORTA = .78, MAS_CHATA = .985;    // cuántas olas se suman, y cómo cambia cada una respecto de la anterior
const float OLA_MAR = 34., OLA_LAGO = 9.;                              // largo de la más grande, en metros
const float ALTO_MAR = .030, ALTO_COSTA = .021, ALTO_LAGO = .010;      // cuánto se inclina el agua en cada una
const float VIENTO = .5, ABANICO = 2.2, PICO = 2.1;                    // hacia dónde van y cuánto se abren, en radianes; y cuánto se afinan las crestas
const float SE_PIERDE = .0033, RIZO_MAR = .0004, RIZO_LAGO = .00006;   // a qué distancia una ola es más chica que un punto; y los rizos que nunca se dibujan
const float F0 = .02;                                                  // lo que refleja el agua mirada de frente (índice 1,33)
const vec3 HONDO = vec3(.10, .36, .50); const float VUELVE_AGUA = .6;  // qué vuelve de abajo, y cuánto: el rojo se pierde primero
const float REFLEJO_LEJOS = 40.; const int REFLEJO_PASOS = 90, REFLEJO_NUBES = 14; // el reflejo está movido: alcanza con buscarlo de a pasos largos
vec3 deMar(vec3 o, vec3 d, float t) {
    float m = t * 1000.; vec2 p = (o + d * t).xz * 1000. + sitio * 77., g = vec2(0); float ola = mansa > 0 ? OLA_LAGO : OLA_MAR, k = mansa > 0 ? ALTO_LAGO : lugar == 0 ? ALTO_MAR : ALTO_COSTA, resto = 0.;
    for (int i = 0; i < OLAS; ++i) {
        float a = (dado(uvec3(i, 3, 5)) - .5) * ABANICO + VIENTO, c = 2. * PI / ola, ve = exp(-pow(m * SE_PIERDE / ola, 2.)); vec2 r = vec2(sin(a), cos(a));
        if (ve > .02) { float f = dot(p, r) * c + dado(uvec3(i, 9, 5)) * 40. + nube(p / ola * .23 + float(i) * 7., 2) * 5.; g += r * k * ve * exp(sin(f) - 1.) * cos(f) * PICO; }
        resto += k * k * (1. - ve * ve) * .35; ola *= MAS_CORTA; k *= MAS_CHATA;
    }
    float s2 = resto + (mansa > 0 ? RIZO_LAGO : RIZO_MAR), q = sqrt(-2. * log(1. - azar())), w = 2. * PI * azar(); vec2 g2 = g + q * vec2(cos(w), sin(w)) * sqrt(s2);
    vec3 n = normalize(vec3(-g2.x, 1, -g2.y)); float c = -dot(d, n); if (c < .01) { n = normalize(vec3(g2.x, 1, g2.y)); c = max(.01, -dot(d, n)); }
    vec3 r = d + n * 2. * c; r.y = max(abs(r.y), .002); r = normalize(r); vec3 x = o + d * t; x.y = .001;
    float f = F0 + (1. - F0) * pow(1. - min(1., c), 5.), tt = tocaTierra(x, r, REFLEJO_LEJOS, REFLEJO_PASOS); vec3 L;
    if (tt > 0.) L = deTierra(x + r * tt, r, tt, false); else { vec4 v = deNubes(x, r, REFLEJO_NUBES); L = deArriba(x, r, false, v.a) * v.a + v.rgb; }
    // El reflejo del sol o la luna, con la cuenta exacta de cuántas olitas apuntan para acá: así no chispea.
    for (int i = 0; i < 2; ++i) {
        vec3 l = i == 0 ? sol : luna; float E = i == 0 ? 1. : lunaE; if (l.y < -.01 || E <= 0.) continue; l = normalize(vec3(l.x, max(l.y, .006), l.z)); vec3 h = normalize(l - d); vec2 e = -h.xz / h.y - g; float v2 = s2 + .00025;
        float D = exp(-dot(e, e) / (2. * v2)) / (2. * PI * v2 * pow(h.y, 4.)), F = F0 + (1. - F0) * pow(1. - max(0., dot(h, l)), 5.);
        float tapa = (lugar == 0 ? 1. : sombraTierra(x)) * sombraNubes(x, l); L += pasa(tPasa, .02, l.y) * SOLE * E * D / (4. * max(.03, -d.y) * max(f, .02)) * F * tapa * .05;
    }
    vec3 hondo = deCielo(vec3(0, 1, 0)) * HONDO * VUELVE_AGUA; return empana(L * f + hondo * (1. - f), d, t);
}
