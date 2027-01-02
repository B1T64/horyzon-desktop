// SPDX-License-Identifier: GPL-3.0-only
// De qué color es y cuánta luz recibe cada cosa que hay en la tierra: suelo, pasto, árboles. Y la niebla que se junta en los valles.
uniform sampler2D tSombraNube; uniform vec3 pasto1, pasto2, roca1, roca2, arena; uniform float seca, estratos, limite, cerca, pastos; // cerca: hasta dónde se ve la tierra entre el pasto
const vec3 NIEVE = vec3(.80, .84, .90), PLAYA = vec3(.36, .29, .20);   // qué parte de la luz devuelven
const vec3 LUZ_HOJA = vec3(1.3, 1.25, .5), LUZ_PASTO = vec3(1.3, 1.2, .5);     // de qué color pasa el sol a través de una hoja
const float ARRIBA = .002, BORDE_SOMBRA = 22.;                                 // km: se mira la sombra un poco arriba del suelo, para que no se tape solo; y qué tan neto es el borde
const float ENVUELVE = .2;                                                     // la hoja de costado al sol no queda negra
const float PASO_MAPA = 1.3;                                                   // la pendiente se mide entre puntos vecinos del mapa, y un poco más para que no se note la cuadrícula
// El campo de cerca, de la lomita al terrón: cuántas por metro. Lo fino se pierde antes con la distancia.
const float LOMA = .045, MATORRAL = .14, TERRON = .41, LOMA_LEJOS = .9, TERRON_LEJOS = 2.5;
// La sombra de los cerros viene hecha (sombra.glsl): desde qué altura se ve el sol, y a qué distancia está lo que lo tapa, que da el borde más o menos neto.
float sombraTierra(vec3 p) { if (luz.y < SIN_SOL) return 0.; vec2 s = texture(tSombra, vec2(p.x / lado + .5, p.z / lado)).rg; return smoothstep(0., 1., BORDE_SOMBRA * (p.y - s.r) / max(.03, s.g) + .5); }
float sombraCielo(vec3 p) { return texture(tSombraNube, vec2(p.x / lado + .5, p.z / lado)).r; }
// Cuánta luz directa llega: cerros y nubes, y aparte lo que tapan árboles y piedras. Se saca una vez por punto, sea lo que sea: así la placa no repite el código en cada uno.
float sombraLejos(vec3 p) { return sombraTierra(p + vec3(0, ARRIBA, 0)) * sombraCielo(p); }
vec3 directa(float h, float cuanto) { return pasa(tPasa, max(0., h), luz.y) * SOLE * luzE * cuanto / PI * SOL_TAPADO; }
vec3 delCielo(vec3 n) { if (LLUEVE) return cieloGris() * (1. + 2. * max(0., n.y)) / 3.; return mix(lejania(vec3(n.x, .1, n.z)), deCielo(normalize(vec3(n.x, max(.15, n.y), n.z))), .5 + .5 * n.y) * (.55 + .45 * n.y); } // todo nublado: de arriba llega el triple que del horizonte (Moon y Spencer, 1942)
// El campo no es parejo: lomitas de unos metros (yz) y manchones más claros y más oscuros (x). m, en metros; a lo lejos se pierden de a poco.
vec3 campo(vec2 m, float t) { vec3 a = ruidod(m * LOMA), b = ruidod(m * MATORRAL), c = ruidod(m * TERRON); float l = exp(-t * LOMA_LEJOS), f = exp(-t * TERRON_LEJOS); return vec3(1. + (a.x * .20 + b.x * .20) * l + c.x * .16 * f, (a.yz * .15 + b.yz * .26) * l + c.yz * .20 * f); }
vec3 verde(float k) { return mix(pasto1, pasto2, clamp(seca + k * .5, 0., 1.)); }

// La orilla: arena o piedritas, con la línea que dejó cada ola; lo que el agua moja queda oscuro.
const float MOJADO = .42; // cuánta luz devuelve mojado respecto de seco
vec3 deOrilla(vec2 q, float h, float k2, vec3 roca, float t) { float y = h * 1000. + k2 * .8; return mix(PLAYA, roca * 1.15, piedras.y) * (1. + .5 * k2 + .22 * ruido(q * 210.) + exp(-t * 3.) * (.20 * ruido(q * 900.) + .30 * ruido(q * 2600.))) * (1. - .28 * smoothstep(.45, .8, ruido(vec2(y * 1.3, 5.)) * .5 + .5)); }
float mojado(float h) { return moja > 0 ? smoothstep(MOJA, MOJA * .2, h) : 0.; }

vec3 deTierra(vec3 p, vec3 d, float t, bool fino, float s) {
    float e = max(lado / MAPA * PASO_MAPA, t * .0009), h = altura(p.xz); vec2 g = cuesta(p.xz, e), q = p.xz + sitio; vec4 hay = enBosque(p.xz);
    float lisa = 1. / sqrt(1. + dot(g, g)), lisa0 = lisa, k = hay.g * 2. - 1., k2 = nube(q * 19., 3), arriba = h + k * .16, bosque = smoothstep(.1, .5, hay.r), lejos = exp(-t * .10), tono = 1.;
    if (fino) { // copas, y piedra partida
        vec3 r1 = ruidod(q * 55.), r2 = ruidod(q * 130.), r3 = ruidod(q * 21.);
        g += lejos * (bosque * (r1.yz * .42 + r2.yz * .25) + (1. - bosque) * (1. - desierto) * (r3.yz * .16 + r1.yz * .10) * (1.4 - lisa));
        if (t < 3.) { vec2 m = q * 1000.; float w = exp(-t * 1.6); if (bosque < 1.) { vec3 j = campo(m, t) * (1. - bosque); tono = mix(1., j.x, 1. - bosque); g += (1. - desierto * .8) * j.yz; }
            if (desierto > 0.) { float v = ruido(m * .035) * 3. + ruido(m * .012) * 7., r = m.x * 1.9 + m.y * .9 + v * 2.; g += desierto * vec2(.9, .42) * .20 * cos(r + .5 * sin(r)) * exp(-t * 9.) * smoothstep(.70, .95, lisa); } } // las onditas del viento
    }
    // Cuánta nieve aguanta la ladera: lo de más se viene abajo (SnowSlide, de Bernhardt y Schulz, 2010). Y recién es blanco donde tapa las piedras, que en lo empinado son más grandes.
    float aguanta = 3178.4 * pow(max(10., degrees(acos(lisa0))), -1.998) * lisa0, bulto = mix(.10, .75, smoothstep(.95, .55, lisa0)) * (1. + .9 * k2 + .5 * ruido(q * 61.)), blanco = smoothstep(.35, 1.3, min(nieveEn(p.xz), aguanta) / max(.03, bulto)) * (1. - bosque * .6); if (moja > 0) blanco *= smoothstep(MOJA * 2., MOJA * 5., h + k2 * .002); // el agua no deja que se junte
    if (fino && blanco > 0. && t < 6.) { vec2 m = q * 1000. * mat2(.9, -.44, .44, .9) * vec2(1, .38); g = mix(g, cuesta(p.xz, e), blanco * .7) + blanco * (ruidod(m * .07).yz * .30 * exp(-t * .5) + ruidod(m * .33 + ruido(m * .1) * 2.).yz * .16 * exp(-t * 6.)); } // la nieve tapa los terrones y el viento la peina
    vec3 n = normalize(vec3(-g.x, 1, -g.y)), roca = mix(roca1, roca2, .5 + k2 * .8);
    if (estratos > 0.) { float y = h * 1000. + k * 14. + k2 * 3.; roca *= mix(1., .62 + .55 * smoothstep(-.5, .5, ruido(vec2(y * .11, 3.)) + .5 * ruido(vec2(y * .43, 9.))), estratos); } // capas de distinta piedra
    vec3 a = mix(roca, verde(k), smoothstep(LLANO_PASTO, .88, lisa + k2 * .10) * (1. - desierto));
    a = mix(a, arena * (1. + .25 * k2), desierto * smoothstep(.62, .80, lisa));
    if (t < 9.) a *= 1. + (.5 - .4 * desierto) * nube(q * 75., 3) * exp(-t * .4);
    a *= tono; if (fino && pastos > 0.) a *= mix(1., .48, hay.b * (1. - blanco) * (1. - desierto) * (1. - bosque) * exp(-t / cerca)); // entre las matas se ve la tierra, oscura
    a = mix(a, mix(hojaA1, hojaB1, mezcla) * .9 * (1. + k2), bosque);
    float playa = smoothstep(orilla, orilla * .25, h + k2 * .006) * max(smoothstep(.9, .97, lisa), moja > 0 ? smoothstep(MOJA * 3., MOJA, h) : 0.); if (playa > 0.) a = mix(a, deOrilla(q, h, k2, roca, t), playa);
    a *= mix(1., MOJADO, mojado(h + k2 * .0004));
    float charco = fino ? charcos(q, lisa, (.5 - hay.g) * .5) * (1. - hay.b) * (1. - bosque) * (1. - blanco) : 0.; a *= mix(1., mix(TIERRA_MOJADA, ROCA_MOJADA, smoothstep(.95, .8, lisa)), mojada); n = normalize(mix(n, vec3(0, 1, 0), charco));
    a = mix(a, NIEVE, blanco); vec3 c = a * (directa(h, max(0., dot(n, luz)) * s) + delCielo(n));
    c = espeja(c, n, d, charco, 1. - TAPA_PASTO * hay.b * (1. - blanco));
    return empana(c, d, t);
}
vec3 dePiedra(Piedra b, vec3 p, vec3 d, float s) {
    vec2 q = p.xz + sitio; vec3 m = vec3(q.x, p.y, q.y) * 1000., r1 = ruidod(m.xz * 2.3 + m.y * 1.7), r2 = ruidod(m.xy * 9. + m.z * 7.), n = normalize(b.n + exp(-b.t * 5.) * vec3(r1.y * .16 + r2.y * .10, r2.z * .10, r1.z * .16)); // picada, de cerca
    vec3 a = mix(roca1, roca2, .5 + .5 * r1.x) * (.75 + .6 * b.tono) * (1. + .25 * r2.x * exp(-b.t * 9.)); float h = p.y;
    a = mix(a, verde(r1.x), (desierto > 0. ? 0. : .55) * smoothstep(.35, .9, n.y + r1.x * .5) * smoothstep(.1, .7, b.tono) * smoothstep(MOJA, MOJA * 4., h)); // musgo arriba
    a = mix(a, NIEVE, smoothstep(.45, .75, n.y + r1.x * .15) * smoothstep(.1, .6, nieveEn(p.xz)) * (moja > 0 ? smoothstep(MOJA, MOJA * 2., h) : 1.)) * mix(1., MOJADO, mojado(h));
    float hueco = mix(.45, 1., smoothstep(0., .5, b.alto)); // abajo, contra el suelo, llega menos cielo
    a *= mix(1., ROCA_MOJADA, mojada);
    return empana(espeja(a * (directa(h, max(0., dot(n, luz)) * s) + delCielo(n) * hueco), n, d, .3, 1.), d, b.t);
}
vec3 deArbol(Arbol a, vec3 p, vec3 d, float s) {
    float abajo = mix(1., smoothstep(-.1, .85, a.alto), .7 * smoothstep(.1, .6, bosqueEn(p.xz))), c = dot(a.n, luz), hoja = 1. - a.madera;
    float m = mix(max(0., c), max(0., c * (1. - ENVUELVE) + ENVUELVE), hoja) * mix(.35, 1., a.hueco), pasaLuz = hoja * (1. - nevado) * .35 * pow(max(0., dot(d, luz)), 3.) * a.hueco;
    return empana(a.color * (directa(p.y, m * s) + delCielo(a.n) * abajo * mix(.3, 1., a.hueco)) + a.color * LUZ_HOJA * directa(p.y, pasaLuz * s), d, a.t);
}
// El pasto. g: distancia; a qué parte de la hoja le pegó; para dónde mira; y el tono, o de qué color es la flor si pasa de 1.
uniform vec3 flor1, flor2; const float FLOR = .92; // desde acá arriba es flor; en pasto.vert.glsl, un pelo más, para que no quede un borde verde
const float PARADA = .80, ACOSTADA = 1.34; // cuánta luz devuelve la hoja derecha, y la que el viento acuesta, que muestra la cara
vec3 dePasto(vec4 g, vec3 p, vec3 d, float luzS) {
    float t = g.x, s = g.y, k = enBosque(p.xz).g * 2. - 1.; bool flor = g.w >= 1.; float tono = fract(g.w); vec3 j = campo((p.xz + sitio) * 1000., t); vec2 b = -cuesta(p.xz, lado / MAPA * PASO_MAPA) - j.yz; vec3 N = normalize(vec3(b.x, 1, b.y)), H = vec3(sin(g.z), .35, cos(g.z)); if (dot(H, d) > 0.) H.xz = -H.xz;
    vec3 n = normalize(mix(N, H, .45 + .15 * smoothstep(.03, .3, t))), a = verde(k + (tono - .5) * .9) * (.65 + .75 * tono) * mix(vec3(1), vec3(1.25, 1.15, .85), s * s); if (flor && s > FLOR) { a = g.w < 2. ? flor1 : flor2; n = N; }
    a *= j.x * mix(PARADA, ACOSTADA, floor(g.z / (2. * PI) + .5) / ESCALONES);
    a *= mix(1., HOJA_MOJADA, mojada);
    float hueco = mix(mix(.22, .80, smoothstep(.01, .20, t)), 1., s), sola = luzS * mix(smoothstep(0., .9, s + luz.y * .8), 1., .25);
    return empana(a * (directa(p.y, max(0., dot(n, luz) * (1. - ENVUELVE) + ENVUELVE) * sola * hueco) + delCielo(n) * hueco) + a * LUZ_PASTO * directa(p.y, .55 * pow(max(0., dot(d, luz)), 4.) * sola * s), d, t);
}
// Niebla baja, pegada al piso: se junta en los valles.
uniform float niebla; const float BAJA_NIEBLA = 5.5, GOTITA = .7; // cuánto se pega al piso: a unos 180 m queda la tercera parte; y cuánto manda la luz para adelante
vec3 conNiebla(vec3 c, vec3 o, vec3 d, float t) {
    c = cortina(c, o, d, t);
    if (niebla <= 0.) return c;
    float k = BAJA_NIEBLA, y = max(-.15, o.y), q = k * d.y * t, s = niebla * exp(-k * y) * t * (abs(q) < 1e-3 ? 1. : (1. - exp(-q)) / q);
    float mu = dot(d, luz); vec3 L = velo(d, t) * .75 + deCielo(vec3(0, 1, 0)) * .5 + pasa(tPasa, .3, luz.y) * SOLE * luzE * hg(mu, GOTITA) * .22;
    return mix(c, L, 1. - exp(-s));
}
