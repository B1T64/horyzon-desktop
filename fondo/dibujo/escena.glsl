// SPDX-License-Identifier: GPL-3.0-only
// La foto: un rayo por punto, y se promedian varios.
in vec2 uv; out vec4 sale;
uniform sampler2D tPasa, tCielo, tEstrellas, tPasto;
uniform vec2 tam; uniform float zoom, horizonte, ojo, vuelta, pasadas;
uniform float nieve, cirros, hayPasto; uniform vec2 sitio, halos;
uniform vec3 luz; uniform float luzE;              // la que manda: sol o luna
uniform vec3 polo, centro; uniform float lactea;   // la Vía Láctea
uniform float solR, lunaR;
uint semilla;
float azar() { semilla = semilla * 747796405u + 2891336453u; uint w = ((semilla >> ((semilla >> 28) + 4u)) ^ semilla) * 277803737u; return float(((w >> 22) ^ w) >> 8) / 16777216.; }

vec3 deCielo(vec3 d) { vec2 q = enCielo(d); return texture(tCielo, vec2(q.x, max(q.y, .004))).rgb; }
vec3 lejania(vec3 d) { return deCielo(normalize(vec3(d.x, max(d.y, .012), d.z))); }
// El aire de cerca recibe luz de todos lados; recién lejos toma el color del horizonte que tiene atrás. Si no, al anochecer el suelo parece prendido fuego.
vec3 alrededor() { return (lejania(vec3(1, .1, 0)) + lejania(vec3(-1, .1, 0)) + lejania(vec3(0, .1, 1)) + lejania(vec3(0, .1, -1))) * .25; }
vec3 velo(vec3 d, float t) { vec3 l = lejania(d), a = alrededor(); const vec3 Y = vec3(.2126, .7152, .0722); return mix(a * min(1., dot(l, Y) / max(1e-9, dot(a, Y))), l, smoothstep(2., 60., t)); }
vec3 empana(vec3 c, vec3 d, float t) { vec3 e = exp(-(RAY + POLVO() * 1.11) * t * 1.6), k = 1. - e; return c * e + velo(d, t) * mix(vec3(dot(k, vec3(.3, .4, .3))), k, .3); }

//+ relieve
//+ arboles
// Dónde le pega el rayo al suelo. copas: desde dónde va a la altura de los árboles, para no buscarlos antes.
float copas;
float tocaTierra(vec3 o, vec3 d, float lejos, int n) {
    copas = -1.; if (lugar == 0) return -1.;
    float t = n < 200 ? max(desde, .05) : desde, antes = t, f = 1.; bool toco = false; t += azar() * min(.02, t * .3); int i = 0;
    for (; i < n; ++i) {
        vec3 p = o + d * t; p.y += curva(t); if (t > lejos || (p.y > maxTierra + tope && d.y > -.0001)) break;
        float libre = salto(tTecho2, p, d, tope); if (libre <= 0.) libre = salto(tTecho, p, d, tope); if (libre > .0016 * t) { antes = t; t += libre; continue; }
        f = p.y - altura(p.xz); if (copas < 0. && f < tope) copas = antes; if (f < .0002 * t) { toco = true; break; }
        antes = t; t += max(f * .45, .0016 * t + min(.002, t * .05)) * (n < 200 ? 2.2 : 1.);
    }
    if (!toco) return i == n && f < .1 ? t : -1.; // sin pasos y pegado al suelo: es suelo; si no, el horizonte se cuela por los cerros en el reflejo
    for (i = 0; i < 7; ++i) { float m = (antes + t) * .5; vec3 p = o + d * m; if (p.y + curva(m) - altura(p.xz) < .0002 * m) t = m; else antes = m; }
    return t;
}
//+ nubes
//+ suelo
//+ cielos
//+ agua

void main() {
    semilla = uint(gl_FragCoord.x) * 1973u + uint(gl_FragCoord.y) * 9277u + uint(vuelta) * 26699u + 1u; azar();
    vec2 p = (gl_FragCoord.xy - .5 + vec2(azar(), azar())) / tam.y, q = vec2(p.x - .5 * tam.x / tam.y, p.y - horizonte) / zoom; float r2 = dot(q, q);
    vec3 d = vec3(4. * q, 4. - r2) / (4. + r2), o = vec3(0, ojo, 0), c; float libre = 0.; // cuánto cielo se ve: dice si una constelación queda tapada
    vec4 g = hayPasto > 0. ? texelFetch(tPasto, ivec2(gl_FragCoord.xy), 0) : vec4(0);
    float t = tocaTierra(o, d, g.x > 0. ? g.x + .0005 : 70., 420), agua = -1.; if (g.x > 0. && (t < 0. || t > g.x * .99 - .0003)) t = g.x; else g.x = 0.; // el pasto tapa lo de atrás, así que de ahí para allá no se busca
    if (moja > 0 && d.y < 0.) { float x = d.y * d.y - 2. * ojo / RT; agua = x > 0. ? RT * (-d.y - sqrt(x)) : -1.; }
    fin = mix(.55, 1., azar()) * arboles; Arbol a = tocaArbol(o, d, max(.022, copas), copas < 0. ? 0. : min(fin, t > 0. ? t : agua > 0. ? agua : fin), 150, true);
    if (a.t > 0.) { vec3 p = o + d * a.t; p.y += curva(a.t); c = conNiebla(deArbol(a, p, d), o, d, a.t); }
    else if (t > 0. && (agua < 0. || t < agua)) c = conNiebla(g.x > 0. ? dePasto(g, o + d * t, d) : deTierra(o + d * t, d, t, true), o, d, t);
    else if (agua > 0.) c = conNiebla(deMar(o, d, agua), o, d, agua);
    else { vec3 a = normalize(vec3(d.x, max(d.y, .0005), d.z)); vec4 v = deNubes(o, a, 56); libre = v.a; c = deArriba(o, a, true, v.a); c = conNiebla(c * v.a + v.rgb, o, a, 60.); }
    sale = vec4(min(c, vec3(4000.)) / pasadas, libre);
}
