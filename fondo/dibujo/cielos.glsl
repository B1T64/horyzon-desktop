// SPDX-License-Identifier: GPL-3.0-only
// Lo que se ve mirando para arriba: nubes, vetas de hielo, luna, Vía Láctea y sol.
// Las nubes gruesas.
const float LARGO_NUBE = 22., LEJOS_NUBE = 110.;                     // cuánto se recorre adentro, y desde dónde ya no se ven (km)
const float ABRE_SOL = .42, ESPESA = 26.;                            // cuánto se abren alrededor del sol; cuánto tapan por km: más alto, más duras
const int PASOS_LUZ = 6, FINOS = 2, REBOTES = 4;                     // hacia el sol: cuántos pasos, y cuántos con todo el detalle; y cuántas veces rebota la luz adentro
const float PASO_LUZ = .03, CRECE_LUZ = 1.75, BASTA = 2.5;           // el primer paso (km) y cuánto se alarga cada uno; más adentro que eso ya no llega luz
const float GOTA_ADELANTE = .80, GOTA_ATRAS = -.25, VUELVE = .35;    // hacia dónde desvían las gotas, y qué parte va para atrás
const float REBOTE_LUZ = .62, REBOTE_TAPA = .42, SOL_NUBE = 2.6;     // lo que queda en cada rebote, y cuánto se aclara todo para que no salgan grises
const float AIRE_NUBE = 1.1;                                         // cuánto las vela el aire de adelante
// Las vetas de hielo.
const float ALTO_CIRRO = 9., TUERCE = 3.2;                           // a qué altura están (km), y cuánto se curvan
const float CIRRO_LEJOS = 300., CIRRO_CERCA = 130.;                  // entre estas distancias se pierden
// La Vía Láctea.
const vec3 BRAZOS = vec3(.62, .75, 1.), NUCLEO = vec3(1., .80, .58); // azulada afuera, amarilla en el centro
const float POLVO_TAPA = .82;                                        // cuánto oscurecen las manchas de polvo
float hasta(float y0, float dy, float H) { float k = max(1e-9, (1. - dy * dy) / RT), q = dy * dy + 2. * k * (H - y0); return (-dy + sqrt(q)) / k; }
// Devuelve la luz de las nubes y cuánto dejan ver de atrás.
vec4 deNubes(vec3 o, vec3 d, int n) {
    if (cubre <= 0. || d.y < .0) return vec4(0, 0, 0, 1);
    float a = hasta(o.y, d.y, base), b = min(hasta(o.y, d.y, base + alto), a + LARGO_NUBE); if (a > LEJOS_NUBE) return vec4(0, 0, 0, 1);
    float dt = (b - a) / float(n), T = 1., mu = dot(d, luz), peso = 0., lejos = 0.; vec3 L = vec3(0);
    vec3 cenit = deCielo(vec3(0, 1, 0)), borde = alrededor();
    abre = LLUEVE ? 0. : ABRE_SOL * /* si llueve, está cerrado también adelante del sol */ smoothstep(.24, .04, acos(min(1., mu))) * smoothstep(-.02, .01, luz.y);
    float t = a + dt * azar(); const float S = ESPESA;
    for (int i = 0; i < n && T > .01; ++i, t += dt) {
        vec3 p = o + d * t; grueso = log2(t * .27); vacio = false; float y = p.y + curva(t) * (1. - d.y * d.y), h = (y - base) / alto, k = densidad(vec3(p.x, y, p.z), h, true);
        if (k <= 0.) { if (vacio) { t += dt; ++i; } continue; }
        grueso += 1.5; float tau = 0., x = PASO_LUZ; for (int j = 0; j < PASOS_LUZ; ++j) { vec3 q = vec3(p.x, y, p.z) + luz * x * (1. + azar() * .4); tau += densidad(q, (q.y - base) / alto, j < FINOS) * x * .75; x *= CRECE_LUZ; if (tau > BASTA) break; }
        tau *= S; float ms = 0., f = 1., g = 1.;
        for (int j = 0; j < REBOTES; ++j) { ms += f * exp(-tau * g) * mix(hg(mu, GOTA_ADELANTE * g), hg(mu, GOTA_ATRAS * g), VUELVE); f *= REBOTE_LUZ; g *= REBOTE_TAPA; }
        vec3 I = (pasa(tPasa, y, luz.y) * SOLE * luzE * ms * SOL_NUBE + mix(borde * .55, cenit, h) * (.30 + .7 * h) / 1.6 * exp(-k * 1.2)) * k * S;
        float e = k * S, paso = exp(-e * dt); L += T * I * (1. - paso) / e; lejos += t * T * (1. - paso); peso += T * (1. - paso); T *= paso;
    }
    abre = 0.; if (peso > 0.) { vec3 e = exp(-(RAY + POLVO()) * (lejos / peso) * AIRE_NUBE); L = L * e + lejania(d) * (1. - e) * (1. - T); }
    return vec4(L, T);
}
// Vetas finas de hielo, muy arriba.
vec4 deCirros(vec3 o, vec3 d) {
    if (cirros <= 0. || d.y < .004) return vec4(0, 0, 0, 1);
    float t = hasta(o.y, d.y, ALTO_CIRRO), mu = dot(d, luz); vec2 p = (o + d * t).xz * .8 + viento * 3.;
    float tuerce = nube(p * .02, 3) * TUERCE, // con el sol bajo, parejas: si encandilan, parecen otro sol
        n = nube(vec2(p.x * .035 + tuerce * .35, p.y * .16 + tuerce), 7), banda = nube(p * vec2(.012, .02), 2);
    float q = smoothstep(.02, .62, n + banda * .9 - .22 + cirros * .3) * smoothstep(CIRRO_LEJOS, CIRRO_CERCA, t) * .6 * min(1., cirros * 2.);
    vec3 L = pasa(tPasa, ALTO_CIRRO, luz.y) * SOLE * luzE * (hg(mu, mix(.45, .72, smoothstep(.02, .25, luz.y))) * .8 + hg(mu, .2) + .05) * .55 + deCielo(d) * .5;
    return vec4(empana(L, d, t * .25) * q, 1. - q);
}

// La luna, con el mapa de verdad de la NASA: el color arriba y el relieve abajo, que hace las sombras en el borde de la parte iluminada.
uniform sampler2D tLuna; uniform vec3 lunaArriba; uniform float ceniza, lunaB;
const float ALBEDO_CURVA = 3.6, ALBEDO = 1.35, RELIEVE_LUNA = 2.6; // del gris del mapa a la luz: más curva, mares más oscuros; y cuánto se marcan los cráteres
const vec3 COLOR_LUNA = vec3(1., .965, .91), HALO_LUNA = vec3(.62, .80, 1.);
float enLuna(vec3 n, float abajo) { vec2 g = vec2(atan(n.x, -n.z), asin(clamp(n.y, -1., 1.))) / PI + .5; return texture(tLuna, vec2(clamp(g.x, .002, .998), (1. - clamp(g.y, .003, .997) + abajo) * .5)).r; }
vec4 deLuna(vec3 d) {
    float mu = dot(d, luna); if (mu < cos(lunaR)) return vec4(0, 0, 0, 1);
    vec3 X = normalize(cross(lunaArriba, luna)), Y = cross(luna, X); vec2 q = vec2(dot(d, X), dot(d, Y)) / sin(lunaR); float r2 = dot(q, q); if (r2 >= 1.) return vec4(0, 0, 0, 1);
    vec3 n = vec3(q, -sqrt(1. - r2)), S = vec3(dot(sol, X), dot(sol, Y), dot(sol, luna)); // en ejes de la luna: x al este, y al norte, z alejándose
    float a = enLuna(n, 0.); a = pow(a, ALBEDO_CURVA) * ALBEDO; const float e = .010;
    vec3 N = normalize(n - RELIEVE_LUNA * (vec3(enLuna(n + vec3(e, 0, 0), 1.), enLuna(n + vec3(0, e, 0), 1.), 0) - enLuna(n, 1.) * vec3(1, 1, 0)) * (1. - r2 * .7));
    // Casi llena se ve pareja, sin oscurecerse al borde: el polvo devuelve la luz hacia donde vino.
    float m = dot(N, S), luzN = smoothstep(-.02, .22, m) * mix(1., max(0., m), .35);
    return vec4(COLOR_LUNA * a * (luzN + ceniza), smoothstep(.96, 1., sqrt(r2)));
}
vec3 deLactea(vec3 d) {
    if (lactea <= 0.) return vec3(0); vec3 e3 = cross(polo, centro); float b = asin(clamp(dot(d, polo), -1., 1.)), l = atan(dot(d, e3), dot(d, centro));
    vec2 p = vec2(l * 3., b * 7.); float n = nube(p + 5., 7), g = nube(p * 1.7 + 40., 7), vuelta0 = smoothstep(PI - .7, PI, l); // la punta de la vuelta se une con el principio
    if (vuelta0 > 0.) { vec2 p2 = p - vec2(6. * PI, 0); n = mix(n, nube(p2 + 5., 7), vuelta0); g = mix(g, nube(p2 * 1.7 + 40., 7), vuelta0); }
    float nucleo = exp(-l * l * 2.2 - b * b * 18.);
    float ancho = exp(-pow(b / (.13 + .10 * nucleo), 2.)), polvos = smoothstep(-.02, .42, g + .30 * exp(-pow((b + .015 * sin(l * 4.)) / .045, 2.)) * (.6 + nucleo) - .02);
    vec3 c = mix(BRAZOS, NUCLEO, clamp(nucleo * 1.3, 0., 1.)); return c * ancho * (.45 + .9 * n + 1.9 * nucleo) * (1. - POLVO_TAPA * polvos) * lactea;
}
vec3 deArriba(vec3 o, vec3 d, bool todo, float claro) { // claro: cuánto dejan ver las nubes; el disco del sol se pierde antes que el cielo
    vec3 c = deCielo(d), pasaAire = pasa(tPasa, max(o.y, .02), d.y); float mu = dot(d, sol);
    vec4 l = todo ? deLuna(d) : vec4(0, 0, 0, 1);
    if (todo) c += (texture(tEstrellas, uv).rgb + max(vec3(0), deLactea(d))) * pasaAire * smoothstep(0., .10, d.y) * l.a;
    c += l.rgb * lunaB * pasaAire * mix(claro, 1., .4);
    if (todo && lunaE > 0.) { float q = acos(min(1., dot(d, luna))) / lunaR; c += HALO_LUNA * lunaB * pasaAire * halos.y * claro * (.055 * exp(-max(0., q - 1.) * .8) + .012 * exp(-q * .2)); }
    // El sol no es un círculo recortado: encandila, y el borde se pierde en el resplandor. Bajo, con más aire delante, se ve el disco.
    if (todo) { float q = acos(min(1., mu)) / solR, bajo = smoothstep(.20, .0, sol.y), k = claro * claro; c += pasaAire * halos.x * k * (mix(14., 30., bajo) * smoothstep(mix(1.5, 1.12, bajo), mix(.3, .85, bajo), q) + 3.2 * exp(-q * .75) + .8 * exp(-q * .26) + .20 * exp(-q * .085)); }
    vec4 v = deCirros(o, d); return c * v.a + v.rgb;
}
