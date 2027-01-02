// SPDX-License-Identifier: GPL-3.0-only
// Lo que la lluvia le hace al lugar: la cortina gris, lo mojado, los charcos y el agua picada. Cuando no cae nada va seco.glsl en lugar de este, y la placa no hace ninguna de estas cuentas.
const bool LLUEVE = true;
uniform float tapaCae, fuerzaCae, mojada, caeCostado; // cuánta luz se pierde por km; mm por hora; 1 si es agua, 0 si es nieve; cuánto se corre de costado lo que cae, por km que baja
const float LEJOS_GRIS = 30.;                            // km que se miran en el reflejo
const int TRECHOS = 6; const float CHAPARRON = .33, SECO = .05; // en cuántos pedazos se mira; chaparrones por km; y cuánto cae entre uno y otro, respecto del promedio
const float GRIS_CLARO = .26;                            // qué parte de la luz de arriba llega a través de las nubes
const float ROCA_MOJADA = .62, TIERRA_MOJADA = .50, HOJA_MOJADA = .82; // cuánta luz devuelven mojadas: las porosas, mucho menos (Lagarde, 2013)
const float TINTE = .45;                                 // cuánto le queda del color del sol y del cielo
const float SOL_TAPADO = .06, TAPA_PASTO = .95;          // cuánto sol directo pasa por una nube que llueve; y cuánto cielo tapa el pasto
const float CHARCOS = 130., PELICULA = .35;               // charcos por km; y cuánto espeja lo que solo está mojado, respecto de un charco
vec3 cieloGris() {
    vec3 c = pasa(tPasa, .5, max(luz.y, .03)) * SOLE * luzE * max(luz.y, .03) / PI * GRIS_CLARO + (deCielo(vec3(0, 1, 0)) + alrededor()) * .4; float s = dot(c, GRIS); // la luz rebota tanto adentro de la nube que pierde casi todo el color
    return mix(vec3(s), c, TINTE) * vec3(.95, .99, 1.05);
}
vec3 cortina(vec3 c, vec3 o, vec3 d, float t) {
    float lejos = min(t, d.y > 0. ? (base - o.y) / d.y : 1e3), s = 0.;
    for (int i = 0; i < TRECHOS; ++i) { float u = (float(i) + .5) / float(TRECHOS), x = lejos * u * u; vec3 p = o + d * x; vec2 q = (p.xz - sopla * p.y * caeCostado + sitio) * CHAPARRON; s += max(SECO, .85 + 1.4 * ruido(q) + .6 * ruido(q * 3.7)) * 2. * lejos * u / float(TRECHOS); }
    return mix(c, cieloGris() * mix(.8, 1.1, smoothstep(-.1, .5, d.y)), 1. - exp(-s * tapaCae));
}
// El reflejo del cielo en lo mojado. charco: 1, agua quieta; 0, apenas una película. abierto: cuánto cielo le llega, porque entre el pasto no se espeja nada.
vec3 espeja(vec3 c, vec3 n, vec3 d, float charco, float abierto) { float k = clamp(-dot(n, d), 0., 1.), f = F0 + (1. - F0) * pow(1. - k, 5.); return mix(c, cieloGris(), mojada * f * abierto * mix(PELICULA, 1., charco)); }
float charcos(vec2 q, float lisa, float junta) { return mojada * smoothstep(.34, .46, ruido(q * CHARCOS) * .7 + ruido(q * CHARCOS * 3.1) * .3 + junta) * smoothstep(.985, .997, lisa); }
// Las gotas en el agua, solo las grandes: cada una hace un anillo que se abre a 23 cm/s, lo más lento que puede ir una onda en el agua (entre la gravedad y la piel del agua). De lejos ya no se ven: queda picada.
const float ANILLO = .23, DURA = 1.3, CRESTA = .028, PICADA = .0011, SE_VEN = .16; // m/s; segundos; el ancho de la onda, en metros; cuánto se inclina de más el agua, por mm/h; y hasta cuántos km
vec2 anillos(vec2 m, float t) {
    if (mojada <= 0. || t > SE_VEN) return vec2(0); vec2 g = vec2(0);
    for (int k = 0; k < 3; ++k) { float L = .62 + .23 * float(k); vec2 c = floor(m / L); uvec3 s = uvec3(ivec3(ivec2(c), 80 + k)); vec2 r = m - (c + .5 + (vec2(dado(s), dado(s + 1u)) - .5) * .4) * L; float edad = dado(s + 2u) * DURA, x = length(r), y = (x - edad * ANILLO) / CRESTA; g += r / max(.005, x) * sin(y * 2.5) * exp(-y * y * .5) * (1. - edad / DURA) * .55; }
    return g * smoothstep(SE_VEN, SE_VEN * .4, t);
}
