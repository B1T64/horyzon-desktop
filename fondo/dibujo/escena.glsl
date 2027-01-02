// SPDX-License-Identifier: GPL-3.0-only
// La foto: un rayo por punto, y se promedian varios.
in vec2 uv; out vec4 sale;
uniform sampler2D tPasa, tCielo, tEstrellas, tPasto;
uniform vec2 tam; uniform float zoom, horizonte, ojo, vuelta, pasadas;
uniform float nieve, cirros, hayPasto, orilla; uniform vec2 sitio, halos;
uniform vec3 luz; uniform float luzE;              // la que manda: sol o luna
uniform vec3 polo, centro; uniform float lactea;   // la Vía Láctea
uniform float solR, lunaR;
uint semilla; int cual = 0;
// Al azar, pero repartido parejo entre las vueltas: cada punto arranca de un lugar cualquiera y de ahí avanza siempre lo mismo (Roberts 2018, la secuencia R de seis dimensiones). Del séptimo número en más, azar común.
const float PASO[6] = float[6](.8986537, .8075785, .7257334, .6521830, .5860867, .5266890);
float azar() {
    if (cual == 6) { semilla += uint(vuelta) * 26699u; ++cual; }
    semilla = semilla * 747796405u + 2891336453u; uint w = ((semilla >> ((semilla >> 28) + 4u)) ^ semilla) * 277803737u; float x = float(((w >> 22) ^ w) >> 8) / 16777216.;
    return cual < 6 ? fract(x + vuelta * PASO[cual++]) : x;
}

const float AIRE_CERCA = 2., AIRE_LEJOS = 60.;                         // km: entre estas distancias el aire pasa del color de alrededor al del horizonte de atrás
const float VELA = 1.6;                                                // cuánto más vela que el aire de verdad: con 1, las montañas parecen de juguete
const float LEJOS = 70.; const int PASOS = 420, AFINA = 7;             // hasta dónde se busca el suelo, en cuántos pasos, y cuántas mitades para dar justo
const float TOCA = .0002, PASO_MIN = .0016;                            // respecto de la distancia, menos que un punto de la foto
const float FRENA = .45, APURA = 2.2;                                  // qué parte del aire de abajo se avanza (más, y se saltea puntas); y el reflejo, más rápido
const int PASOS_NUBE = 56; const float ARBOL_CERCA = .022; const int ARBOL_PASOS = 150;
const float LUZ_TOPE = 4000.;                                          // un punto solo no puede encandilar más que esto
vec3 deCielo(vec3 d) { vec2 q = enCielo(d); return texture(tCielo, vec2(q.x, max(q.y, .004))).rgb; }
vec3 lejania(vec3 d) { return deCielo(normalize(vec3(d.x, max(d.y, .012), d.z))); }
// El aire de cerca recibe luz de todos lados; recién lejos toma el color del horizonte que tiene atrás. Si no, al anochecer el suelo parece prendido fuego.
vec3 alrededor() { return (lejania(vec3(1, .1, 0)) + lejania(vec3(-1, .1, 0)) + lejania(vec3(0, .1, 1)) + lejania(vec3(0, .1, -1))) * .25; }
vec3 velo(vec3 d, float t) { vec3 l = lejania(d), a = alrededor(); return mix(a * min(1., dot(l, GRIS) / max(1e-9, dot(a, GRIS))), l, smoothstep(AIRE_CERCA, AIRE_LEJOS, t)); }
vec3 empana(vec3 c, vec3 d, float t) { vec3 e = exp(-(RAY + POLVO() * POLVO_TRAGA) * t * VELA), k = 1. - e; return c * e + velo(d, t) * mix(vec3(dot(k, vec3(.3, .4, .3))), k, .3); }

//+ relieve
//+ arboles
//+ piedras
// Dónde le pega el rayo al suelo. copas y bajas: desde dónde va a la altura de los árboles y de las piedras, para no buscarlos antes.
float copas, bajas;
// Con agua alrededor, antes de los cerros solo puede haber un escollo, que es bajito: recién se lo busca cuando el rayo llega a esa altura.
uniform int bajo; const float ESCOLLO_ALTO = .0045, CERROS = .4; // km: con piedras y todo; y desde dónde hay cerros
float arranca(vec3 o, vec3 d, bool rapido) { return bajo == 0 ? (rapido ? max(desde, .05) : desde) : rapido ? CERROS : clamp((o.y - ESCOLLO_ALTO) / max(-d.y, 1e-6), desde, CERROS); }
float tocaTierra(vec3 o, vec3 d, float lejos, int n) {
    copas = bajas = -1.; if (lugar == 0) return -1.; bool rapido = n < PASOS; // el reflejo
    float t = arranca(o, d, rapido), antes = t, f = 1.; bool toco = false; t += azar() * min(.02, t * .3); int i = 0;
    for (; i < n; ++i) {
        vec3 p = o + d * t; p.y += curva(t); if (t > lejos || (p.y > maxTierra + tope && d.y > -.0001)) break;
        float libre = salto(tTecho2, p, d, tope); if (libre <= 0.) libre = salto(tTecho, p, d, tope); if (libre > PASO_MIN * t) { antes = t; t += libre; continue; }
        f = p.y - altura(p.xz); if (copas < 0. && f < tope) copas = antes; if (bajas < 0. && f < CIMA) bajas = antes; if (f < TOCA * t) { toco = true; break; }
        antes = t; t += max(f * FRENA, PASO_MIN * t + min(.002, t * .05)) * (rapido ? APURA : 1.);
    }
    if (!toco) return i == n && f < .1 ? t : -1.; // sin pasos y pegado al suelo: es suelo; si no, el horizonte se cuela por los cerros en el reflejo
    for (i = 0; i < AFINA; ++i) { float m = (antes + t) * .5; vec3 p = o + d * m; if (p.y + curva(m) - altura(p.xz) < TOCA * m) t = m; else antes = m; }
    return t;
}
//+ nubes
const float F0 = .02; // lo que refleja el agua mirada de frente (índice 1,33)
#ifdef CAE
//+ lluvia
#else
//+ seco
#endif
//+ suelo
//+ cielos
//+ agua

void main() {
    semilla = uint(gl_FragCoord.x) * 1973u + uint(gl_FragCoord.y) * 9277u + 1u; azar(); cual = 0;
    vec2 p = (gl_FragCoord.xy - .5 + vec2(azar(), azar())) / tam.y, q = vec2(p.x - .5 * tam.x / tam.y, p.y - horizonte) / zoom; float r2 = dot(q, q);
    vec3 d = vec3(4. * q, 4. - r2) / (4. + r2), o = vec3(0, ojo, 0), c; float libre = 0.; // cuánto cielo se ve: dice si una constelación queda tapada
    vec4 g = hayPasto > 0. ? texelFetch(tPasto, ivec2(gl_FragCoord.xy), 0) : vec4(0);
    float agua = -1.; if (moja > 0 && d.y < 0.) { float x = d.y * d.y - 2. * ojo / RT; agua = x > 0. ? RT * (-d.y - sqrt(x)) : -1.; }
    float lejos = agua > 0. ? agua : LEJOS, t = tocaTierra(o, d, g.x > 0. ? min(g.x + .0005, lejos) : lejos, PASOS); if (g.x > 0. && g.x < lejos && (t < 0. || t > g.x * .99 - .0003)) t = g.x; else g.x = 0.; // el pasto y el agua tapan lo de atrás, así que de ahí para allá no se busca
    lejos = t > 0. ? t : lejos; Piedra b = tocaPiedras(o, d, bajas, lejos, 60, clases); if (b.t > 0.) t = lejos = b.t;
    fin = mix(.55, 1., azar()) * arboles; Arbol a = tocaArbol(o, d, max(ARBOL_CERCA, copas), copas < 0. ? 0. : min(fin, lejos), ARBOL_PASOS, true); if (a.t > 0.) t = a.t;
    if (t > 0.) {
        vec3 p = o + d * t, q = p; if (a.t > 0.) { p.y += curva(t); q = p + luz * .0035 + a.n * .001; }
        float s = sombraLejos(p); if (s > 0.) s *= mix(sombraArboles(q, t, a.t > 0. ? .8 : enBosque(p.xz).r), 1., a.t > 0. ? .15 : 0.) * sombraPiedra(q, t);
        c = conNiebla(a.t > 0. ? deArbol(a, p, d, s) : b.t > 0. ? dePiedra(b, p, d, s) : g.x > 0. ? dePasto(g, p, d, s) : deTierra(p, d, t, true, s), o, d, t);
    }
    else if (agua > 0.) c = conNiebla(deMar(o, d, agua), o, d, agua);
    else { vec3 a = normalize(vec3(d.x, max(d.y, .0005), d.z)); vec4 v = deNubes(o, a, PASOS_NUBE); libre = v.a; c = deArriba(o, a, true, v.a); c = conNiebla(c * v.a + v.rgb, o, a, 60.); }
    sale = vec4(min(c, vec3(LUZ_TOPE)) / pasadas, libre);
}
