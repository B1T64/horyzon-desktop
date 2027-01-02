// SPDX-License-Identifier: GPL-3.0-only
// De qué color es y cuánta luz recibe cada cosa que hay en la tierra: suelo, pasto, árboles. Y la niebla que se junta en los valles.
uniform sampler2D tSombra, tSombraNube; uniform vec3 pasto1, pasto2, roca1, roca2, arena; uniform float seca, desierto, estratos, orilla, limite, cerca, pastos; // cerca: hasta dónde se ve la tierra entre el pasto
// La sombra de los cerros viene hecha (sombra.glsl): desde qué altura se ve el sol, y a qué distancia está lo que lo tapa, que da el borde más o menos neto.
float sombraTierra(vec3 p) { if (luz.y < -.02) return 0.; vec2 s = texture(tSombra, vec2(p.x / lado + .5, p.z / lado)).rg; return smoothstep(0., 1., 22. * (p.y - s.r) / max(.03, s.g) + .5); }
float sombraCielo(vec3 p) { return texture(tSombraNube, vec2(p.x / lado + .5, p.z / lado)).r; }
vec3 directa(float h, float cuanto) { return pasa(tPasa, max(0., h), luz.y) * SOLE * luzE * cuanto / PI; }
vec3 delCielo(vec3 n) { return mix(lejania(vec3(n.x, .1, n.z)), deCielo(normalize(vec3(n.x, max(.15, n.y), n.z))), .5 + .5 * n.y) * (.55 + .45 * n.y); }
// El campo no es parejo: lomitas de unos metros (yz) y manchones más claros y más oscuros (x). m, en metros; a lo lejos se pierden de a poco.
vec3 campo(vec2 m, float t) { vec3 a = ruidod(m * .045), b = ruidod(m * .14), c = ruidod(m * .41); float l = exp(-t * .9), f = exp(-t * 2.5); return vec3(1. + (a.x * .20 + b.x * .20) * l + c.x * .16 * f, (a.yz * .15 + b.yz * .26) * l + c.yz * .20 * f); }
vec3 verde(float k) { return mix(pasto1, pasto2, clamp(seca + k * .5, 0., 1.)); }

vec3 deTierra(vec3 p, vec3 d, float t, bool fino) {
    float e = max(lado / 4096. * 1.3, t * .0009), h = altura(p.xz); vec2 g = cuesta(p.xz, e), q = p.xz + sitio; vec4 hay = enBosque(p.xz);
    float lisa = 1. / sqrt(1. + dot(g, g)), k = hay.g * 2. - 1., k2 = nube(q * 19., 3), arriba = h + k * .16, bosque = smoothstep(.1, .5, hay.r), lejos = exp(-t * .10), tono = 1.;
    if (fino) { // copas, y piedra partida
        vec3 r1 = ruidod(q * 55.), r2 = ruidod(q * 130.), r3 = ruidod(q * 21.);
        g += lejos * (bosque * (r1.yz * .42 + r2.yz * .25) + (1. - bosque) * (1. - desierto) * (r3.yz * .16 + r1.yz * .10) * (1.4 - lisa));
        if (t < 3.) { vec2 m = q * 1000.; float w = exp(-t * 1.6); if (bosque < 1.) { vec3 j = campo(m, t) * (1. - bosque); tono = mix(1., j.x, 1. - bosque); g += (1. - desierto * .8) * j.yz; }
            if (desierto > 0.) { float v = ruido(m * .035) * 3. + ruido(m * .012) * 7., r = m.x * 1.9 + m.y * .9 + v * 2.; g += desierto * vec2(.9, .42) * .20 * cos(r + .5 * sin(r)) * exp(-t * 9.) * smoothstep(.70, .95, lisa); } } // las onditas del viento
    }
    float blanco = smoothstep(-.10, .16, arriba - nieve + (lisa - .72) * 1.2) * smoothstep(.45, .68, lisa + k2 * .08) * (1. - bosque * .6);
    if (fino && blanco > 0. && t < 6.) { vec2 m = q * 1000. * mat2(.9, -.44, .44, .9) * vec2(1, .38); g = mix(g, cuesta(p.xz, e), blanco * .7) + blanco * (ruidod(m * .07).yz * .30 * exp(-t * .5) + ruidod(m * .33 + ruido(m * .1) * 2.).yz * .16 * exp(-t * 6.)); } // la nieve tapa los terrones y el viento la peina
    vec3 n = normalize(vec3(-g.x, 1, -g.y)), roca = mix(roca1, roca2, .5 + k2 * .8);
    if (estratos > 0.) { float y = h * 1000. + k * 14. + k2 * 3.; roca *= mix(1., .62 + .55 * smoothstep(-.5, .5, ruido(vec2(y * .11, 3.)) + .5 * ruido(vec2(y * .43, 9.))), estratos); } // capas de distinta piedra
    vec3 a = mix(roca, verde(k), smoothstep(.74, .88, lisa + k2 * .10) * (1. - desierto));
    a = mix(a, arena * (1. + .25 * k2), desierto * smoothstep(.62, .80, lisa));
    if (t < 9.) a *= 1. + (.5 - .4 * desierto) * nube(q * 75., 3) * exp(-t * .4);
    a *= tono; if (fino && pastos > 0.) a *= mix(1., .48, hay.b * (1. - blanco) * (1. - desierto) * (1. - bosque) * exp(-t / cerca)); // entre las matas se ve la tierra, oscura
    a = mix(a, mix(hojaA1, hojaB1, mezcla) * .9 * (1. + k2), bosque);
    a = mix(a, vec3(.30, .25, .17), smoothstep(orilla, orilla * .25, h) * smoothstep(.9, .97, lisa));
    a = mix(a, vec3(.80, .84, .90), blanco);
    float m = max(0., dot(n, luz)), s = m > 0. ? sombraTierra(p + vec3(0, .002, 0)) * sombraCielo(p) * (fino ? sombraArboles(p, t, hay.r) : 1.) : 0.;
    return empana(a * (directa(h, m * s) + delCielo(n)), d, t);
}
vec3 deArbol(Arbol a, vec3 p, vec3 d) {
    float abajo = mix(1., smoothstep(-.1, .85, a.alto), .7 * smoothstep(.1, .6, bosqueEn(p.xz))), c = dot(a.n, luz), hoja = 1. - a.madera;
    float m = mix(max(0., c), max(0., c * .8 + .2), hoja) * mix(.35, 1., a.hueco), pasaLuz = hoja * (1. - nevado) * .35 * pow(max(0., dot(d, luz)), 3.) * a.hueco, s = sombraTierra(p + vec3(0, .002, 0)) * sombraCielo(p) * mix(sombraArboles(p + luz * .0035 + a.n * .001, a.t, .8), 1., .15);
    return empana(a.color * (directa(p.y, m * s) + delCielo(a.n) * abajo * mix(.3, 1., a.hueco)) + a.color * vec3(1.3, 1.25, .5) * directa(p.y, pasaLuz * s), d, a.t);
}
// El pasto. g: distancia; a qué parte de la hoja le pegó; para dónde mira; y el tono, o de qué color es la flor si pasa de 1.
uniform vec3 flor1, flor2;
vec3 dePasto(vec4 g, vec3 p, vec3 d) {
    float t = g.x, s = g.y, k = enBosque(p.xz).g * 2. - 1.; bool flor = g.w >= 1.; float tono = fract(g.w); vec3 j = campo((p.xz + sitio) * 1000., t); vec2 b = -cuesta(p.xz, lado / 4096. * 1.3) - j.yz; vec3 N = normalize(vec3(b.x, 1, b.y)), H = vec3(sin(g.z), .35, cos(g.z)); if (dot(H, d) > 0.) H.xz = -H.xz;
    vec3 n = normalize(mix(N, H, .45 + .15 * smoothstep(.03, .3, t))), a = verde(k + (tono - .5) * .9) * (.65 + .75 * tono) * mix(vec3(1), vec3(1.25, 1.15, .85), s * s); if (flor && s > .92) { a = g.w < 2. ? flor1 : flor2; n = N; }
    a *= j.x;
    float hueco = mix(mix(.22, .80, smoothstep(.01, .20, t)), 1., s), luzS = sombraTierra(p + vec3(0, .002, 0)) * sombraCielo(p) * sombraArboles(p, t, enBosque(p.xz).r) * mix(smoothstep(0., .9, s + luz.y * .8), 1., .25);
    return empana(a * (directa(p.y, max(0., dot(n, luz) * .8 + .2) * luzS * hueco) + delCielo(n) * hueco) + a * vec3(1.3, 1.2, .5) * directa(p.y, .55 * pow(max(0., dot(d, luz)), 4.) * luzS * s), d, t);
}
// Niebla baja, pegada al piso: se junta en los valles.
uniform float niebla;
vec3 conNiebla(vec3 c, vec3 o, vec3 d, float t) {
    if (niebla <= 0.) return c;
    float k = 5.5, y = max(-.15, o.y), q = k * d.y * t, s = niebla * exp(-k * y) * t * (abs(q) < 1e-3 ? 1. : (1. - exp(-q)) / q);
    float mu = dot(d, luz); vec3 L = velo(d, t) * .75 + deCielo(vec3(0, 1, 0)) * .5 + pasa(tPasa, .3, luz.y) * SOLE * luzE * hg(mu, .7) * .22;
    return mix(c, L, 1. - exp(-s));
}
