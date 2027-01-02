// SPDX-License-Identifier: GPL-3.0-only
// El agua: olas de lejos y de cerca, lo que refleja y el brillo del sol o la luna.
uniform int mansa; // agua de lago: sin viento del mar
vec3 deMar(vec3 o, vec3 d, float t) {
    float m = t * 1000.; vec2 p = (o + d * t).xz * 1000. + sitio * 77., g = vec2(0); float ola = mansa > 0 ? 9. : 34., k = mansa > 0 ? .010 : lugar == 0 ? .030 : .021, resto = 0.;
    for (int i = 0; i < 22; ++i) {
        float a = (dado(uvec3(i, 3, 5)) - .5) * 2.2 + .5, c = 2. * PI / ola, ve = exp(-pow(m * .0033 / ola, 2.)); vec2 r = vec2(sin(a), cos(a));
        if (ve > .02) { float f = dot(p, r) * c + dado(uvec3(i, 9, 5)) * 40. + nube(p / ola * .23 + float(i) * 7., 2) * 5.; g += r * k * ve * exp(sin(f) - 1.) * cos(f) * 2.1; }
        resto += k * k * (1. - ve * ve) * .35; ola *= .78; k *= .985;
    }
    float s2 = resto + (mansa > 0 ? .00006 : .0004), q = sqrt(-2. * log(1. - azar())), w = 2. * PI * azar(); vec2 g2 = g + q * vec2(cos(w), sin(w)) * sqrt(s2);
    vec3 n = normalize(vec3(-g2.x, 1, -g2.y)); float c = -dot(d, n); if (c < .01) { n = normalize(vec3(g2.x, 1, g2.y)); c = max(.01, -dot(d, n)); }
    vec3 r = d + n * 2. * c; r.y = max(abs(r.y), .002); r = normalize(r); vec3 x = o + d * t; x.y = .001;
    float f = .02 + .98 * pow(1. - min(1., c), 5.), tt = tocaTierra(x, r, 40., 90); vec3 L;
    if (tt > 0.) L = deTierra(x + r * tt, r, tt, false); else { vec4 v = deNubes(x, r, 14); L = deArriba(x, r, false, v.a) * v.a + v.rgb; }
    // El reflejo del sol o la luna, con la cuenta exacta de cuántas olitas apuntan para acá: así no chispea.
    for (int i = 0; i < 2; ++i) {
        vec3 l = i == 0 ? sol : luna; float E = i == 0 ? 1. : lunaE; if (l.y < -.01 || E <= 0.) continue; l = normalize(vec3(l.x, max(l.y, .006), l.z)); vec3 h = normalize(l - d); vec2 e = -h.xz / h.y - g; float v2 = s2 + .00025;
        float D = exp(-dot(e, e) / (2. * v2)) / (2. * PI * v2 * pow(h.y, 4.)), F = .02 + .98 * pow(1. - max(0., dot(h, l)), 5.);
        float tapa = (lugar == 0 ? 1. : sombraTierra(x)) * sombraNubes(x, l); L += pasa(tPasa, .02, l.y) * SOLE * E * D / (4. * max(.03, -d.y) * max(f, .02)) * F * tapa * .05;
    }
    vec3 hondo = deCielo(vec3(0, 1, 0)) * vec3(.10, .36, .50) * .6; return empana(L * f + hondo * (1. - f), d, t);
}
