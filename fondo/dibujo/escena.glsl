// SPDX-License-Identifier: GPL-3.0-only
// La foto: un rayo por punto, y se promedian varios.
in vec2 uv; out vec4 sale;
uniform sampler2D tPasa, tCielo, tTierra, tEstrellas; uniform sampler3D tRuido;
uniform vec2 tam; uniform float zoom, horizonte, ojo, vuelta, pasadas;
uniform float lado, maxTierra, nieve, niebla; uniform int lugar; uniform vec2 sitio, viento;
uniform float cubre, base, alto, cirros; uniform vec2 arriba, halos;           // nubes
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

// ---- Tierra
float altura(vec2 p) { vec2 q = vec2(p.x / lado + .5, p.y / lado); return any(lessThan(q, vec2(.001))) || any(greaterThan(q, vec2(.999))) ? (lugar == 4 ? .3 : -.2) : texture(tTierra, q).r; }
float curva(float t) { return t * t / (2. * RT); }
float tocaTierra(vec3 o, vec3 d, float lejos, int n) {
    if (lugar == 0) return -1.;
    float t = lugar == 4 ? .05 : .4, antes = t, f = 1.; bool toco = false; t += azar() * .02; int i = 0;
    for (; i < n; ++i) {
        vec3 p = o + d * t; p.y += curva(t); if (t > lejos || (p.y > maxTierra && d.y > -.0001)) break;
        f = p.y - altura(p.xz); if (f < .0002 * t) { toco = true; break; }
        antes = t; t += max(f * .45, .0016 * t + .002) * (n < 200 ? 2.2 : 1.);
    }
    if (!toco) return i == n && f < .1 ? t : -1.; // sin pasos y pegado al suelo: es suelo; si no, el horizonte se cuela por los cerros en el reflejo
    for (i = 0; i < 7; ++i) { float m = (antes + t) * .5; vec3 p = o + d * m; if (p.y + curva(m) - altura(p.xz) < .0002 * m) t = m; else antes = m; }
    return t;
}
float sombraTierra(vec3 p, vec3 l) {
    if (l.y < -.02) return 0.; float s = 1., t = .03;
    for (int i = 0; i < 36; ++i) { vec3 q = p + l * t; if (q.y > maxTierra) break; float f = q.y - altura(q.xz); s = min(s, 22. * f / t + .5); if (s < 0.) return 0.; t += max(.02 + t * .06, f * .5); }
    return smoothstep(0., 1., s);
}
//+ arboles
float densidad(vec3 p, float h, bool fino);
float grueso; // qué copia del ruido se lee: las chicas entran en la memoria rápida de la placa, y de lejos se ven igual
float sombraNubes(vec3 p, vec3 l) { if (l.y < .02) return 1.; float s = 0.; grueso = 2.; for (int i = 0; i < 4; ++i) { float h = (float(i) + .5) / 4.; s += densidad(p + l * ((base + h * alto - p.y) / l.y), h, false) * alto / 4. / max(l.y, .15); } return exp(-s * 9.); }
vec3 deTierra(vec3 p, vec3 d, float t, bool fino) {
    float e = max(lado / 4096. * 1.3, t * .0009), h = altura(p.xz);
    vec2 g = vec2(altura(p.xz + vec2(e, 0)) - altura(p.xz - vec2(e, 0)), altura(p.xz + vec2(0, e)) - altura(p.xz - vec2(0, e))) / (2. * e), q = p.xz + sitio;
    float lisa = 1. / sqrt(1. + dot(g, g)), k = nube(q * 2.7, 4), k2 = nube(q * 19., 3), arriba = h + k * .16;
    float seca = lugar == 3 ? .5 : .25;
    float bosque = hayBosque(h, lisa, k, k2, nieve);
    if (fino) { // copas, y piedra partida
        float w = exp(-t * .10); vec3 r1 = ruidod(q * 55.), r2 = ruidod(q * 130.), r3 = ruidod(q * 21.);
        g += w * (bosque * (r1.yz * .42 + r2.yz * .25) + (1. - bosque) * (r3.yz * .16 + r1.yz * .10) * (1.4 - lisa));
    }
    vec3 n = normalize(vec3(-g.x, 1, -g.y));
    vec3 roca = mix(vec3(.125, .110, .100), vec3(.20, .175, .15), .5 + k2 * .8), pasto = mix(vec3(.060, .078, .028), vec3(.15, .125, .055), seca + k * .5);
    vec3 a = mix(roca, pasto, smoothstep(.74, .88, lisa + k2 * .10));
    a *= 1. + .5 * nube(q * 75., 3) * exp(-t * .4); a = mix(a, vec3(.016, .028, .013) * (1. + k2), bosque);
    a = mix(a, vec3(.30, .25, .17), smoothstep(.012, .003, h) * smoothstep(.9, .97, lisa) * (lugar == 4 ? 0. : 1.));
    a = mix(a, vec3(.80, .84, .90), smoothstep(-.10, .16, arriba - nieve + (lisa - .72) * 1.2) * smoothstep(.45, .68, lisa + k2 * .08));
    float m = max(0., dot(n, luz)), s = m > 0. ? sombraTierra(p + vec3(0, .004, 0), luz) * (fino ? sombraNubes(p, luz) * (t < fin ? sombraArbol(p) : 1.) : 1.) : 0.;
    vec3 directa = pasa(tPasa, max(0., h), luz.y) * SOLE * luzE * m * s / PI;
    vec3 u = normalize(vec3(n.x, max(.15, n.y), n.z)), ambiente = mix(lejania(vec3(n.x, .1, n.z)), deCielo(u), .5 + .5 * n.y) * (.55 + .45 * n.y);
    return empana(a * (directa + ambiente), d, t);
}
vec3 deArbol(Arbol a, vec3 p, vec3 d) {
    float abajo = mix(1., smoothstep(-.1, .85, a.alto), .75 * bosqueEn(p.xz)), m = max(0., dot(a.n, luz) * .75 + .25) * mix(.5, 1., a.copa), s = sombraTierra(p + vec3(0, .004, 0), luz) * sombraNubes(p, luz) * sombraArbol(p + a.n * .0006);
    vec3 directa = pasa(tPasa, max(0., p.y), luz.y) * SOLE * luzE * m * s / PI, u = normalize(vec3(a.n.x, max(.15, a.n.y), a.n.z));
    return empana(a.color * (directa + mix(lejania(vec3(a.n.x, .1, a.n.z)), deCielo(u), .5 + .5 * a.n.y) * (.55 + .45 * a.n.y) * abajo * a.copa), d, a.t);
}
// Niebla baja, pegada al piso: se junta en los valles.
vec3 conNiebla(vec3 c, vec3 o, vec3 d, float t) {
    if (niebla <= 0.) return c;
    float k = 5.5, y = max(-.15, o.y), q = k * d.y * t, s = niebla * exp(-k * y) * t * (abs(q) < 1e-3 ? 1. : (1. - exp(-q)) / q);
    float mu = dot(d, luz); vec3 L = velo(d, t) * .75 + deCielo(vec3(0, 1, 0)) * .5 + pasa(tPasa, .3, luz.y) * SOLE * luzE * hg(mu, .7) * .22;
    return mix(c, L, 1. - exp(-s));
}

// ---- Nubes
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
float hasta(float y0, float dy, float H) { float k = max(1e-9, (1. - dy * dy) / RT), q = dy * dy + 2. * k * (H - y0); return (-dy + sqrt(q)) / k; }
// Devuelve la luz de las nubes y cuánto dejan ver de atrás.
vec4 deNubes(vec3 o, vec3 d, int n) {
    if (cubre <= 0. || d.y < .0) return vec4(0, 0, 0, 1);
    float a = hasta(o.y, d.y, base), b = min(hasta(o.y, d.y, base + alto), a + 22.); if (a > 110.) return vec4(0, 0, 0, 1);
    float dt = (b - a) / float(n), T = 1., mu = dot(d, luz), peso = 0., lejos = 0.; vec3 L = vec3(0);
    vec3 cenit = deCielo(vec3(0, 1, 0)), borde = alrededor();
    abre = .42 * smoothstep(.24, .04, acos(min(1., mu))) * smoothstep(-.02, .01, luz.y);
    float t = a + dt * azar(); const float S = 26.;
    for (int i = 0; i < n && T > .01; ++i, t += dt) {
        vec3 p = o + d * t; grueso = log2(t * .27); vacio = false; float y = p.y + curva(t) * (1. - d.y * d.y), h = (y - base) / alto, k = densidad(vec3(p.x, y, p.z), h, true);
        if (k <= 0.) { if (vacio) { t += dt; ++i; } continue; }
        grueso += 1.5; float tau = 0., x = .03; for (int j = 0; j < 6; ++j) { vec3 q = vec3(p.x, y, p.z) + luz * x * (1. + azar() * .4); tau += densidad(q, (q.y - base) / alto, j < 2) * x * .75; x *= 1.75; if (tau > 2.5) break; } // más adentro ya no llega luz
        tau *= S; float ms = 0., f = 1., g = 1.;
        for (int j = 0; j < 4; ++j) { ms += f * exp(-tau * g) * mix(hg(mu, .80 * g), hg(mu, -.25 * g), .35); f *= .62; g *= .42; }
        vec3 I = (pasa(tPasa, y, luz.y) * SOLE * luzE * ms * 2.6 + mix(borde * .55, cenit, h) * (.30 + .7 * h) / 1.6 * exp(-k * 1.2)) * k * S;
        float e = k * S, paso = exp(-e * dt); L += T * I * (1. - paso) / e; lejos += t * T * (1. - paso); peso += T * (1. - paso); T *= paso;
    }
    abre = 0.; if (peso > 0.) L = L * exp(-(RAY + POLVO()) * (lejos / peso) * 1.1) + lejania(d) * (1. - exp(-(RAY + POLVO()) * (lejos / peso) * 1.1)) * (1. - T);
    return vec4(L, T);
}
// Vetas finas de hielo, muy arriba.
vec4 deCirros(vec3 o, vec3 d) {
    if (cirros <= 0. || d.y < .004) return vec4(0, 0, 0, 1);
    float t = hasta(o.y, d.y, 9.), mu = dot(d, luz); vec2 p = (o + d * t).xz * .8 + viento * 3.;
    float tuerce = nube(p * .02, 3) * 3.2, // con el sol bajo, parejas: si encandilan, parecen otro sol
        n = nube(vec2(p.x * .035 + tuerce * .35, p.y * .16 + tuerce), 7), banda = nube(p * vec2(.012, .02), 2);
    float q = smoothstep(.02, .62, n + banda * .9 - .22 + cirros * .3) * smoothstep(300., 130., t) * .6 * min(1., cirros * 2.);
    vec3 L = pasa(tPasa, 9., luz.y) * SOLE * luzE * (hg(mu, mix(.45, .72, smoothstep(.02, .25, luz.y))) * .8 + hg(mu, .2) + .05) * .55 + deCielo(d) * .5;
    return vec4(empana(L, d, t * .25) * q, 1. - q);
}

// ---- Arriba de todo
// La luna, con el mapa de verdad de la NASA: el color arriba y el relieve abajo, que hace las sombras en el borde de la parte iluminada.
uniform sampler2D tLuna; uniform vec3 lunaArriba; uniform float ceniza, lunaB;
float enLuna(vec3 n, float abajo) { vec2 g = vec2(atan(n.x, -n.z), asin(clamp(n.y, -1., 1.))) / PI + .5; return texture(tLuna, vec2(clamp(g.x, .002, .998), (1. - clamp(g.y, .003, .997) + abajo) * .5)).r; }
vec4 deLuna(vec3 d) {
    float mu = dot(d, luna); if (mu < cos(lunaR)) return vec4(0, 0, 0, 1);
    vec3 X = normalize(cross(lunaArriba, luna)), Y = cross(luna, X); vec2 q = vec2(dot(d, X), dot(d, Y)) / sin(lunaR); float r2 = dot(q, q); if (r2 >= 1.) return vec4(0, 0, 0, 1);
    vec3 n = vec3(q, -sqrt(1. - r2)), S = vec3(dot(sol, X), dot(sol, Y), dot(sol, luna)); // en ejes de la luna: x al este, y al norte, z alejándose
    float a = enLuna(n, 0.); a = pow(a, 3.6) * 1.35; const float e = .010;
    vec3 N = normalize(n - 2.6 * (vec3(enLuna(n + vec3(e, 0, 0), 1.), enLuna(n + vec3(0, e, 0), 1.), 0) - enLuna(n, 1.) * vec3(1, 1, 0)) * (1. - r2 * .7));
    // Casi llena se ve pareja, sin oscurecerse al borde: el polvo devuelve la luz hacia donde vino.
    float m = dot(N, S), luzN = smoothstep(-.02, .22, m) * mix(1., max(0., m), .35);
    return vec4(vec3(1., .965, .91) * a * (luzN + ceniza), smoothstep(.96, 1., sqrt(r2)));
}
vec3 deLactea(vec3 d) {
    if (lactea <= 0.) return vec3(0); vec3 e3 = cross(polo, centro); float b = asin(clamp(dot(d, polo), -1., 1.)), l = atan(dot(d, e3), dot(d, centro));
    vec2 p = vec2(l * 3., b * 7.); float n = nube(p + 5., 7), g = nube(p * 1.7 + 40., 7), vuelta0 = smoothstep(PI - .7, PI, l); // la punta de la vuelta se une con el principio
    if (vuelta0 > 0.) { vec2 p2 = p - vec2(6. * PI, 0); n = mix(n, nube(p2 + 5., 7), vuelta0); g = mix(g, nube(p2 * 1.7 + 40., 7), vuelta0); }
    float nucleo = exp(-l * l * 2.2 - b * b * 18.);
    float ancho = exp(-pow(b / (.13 + .10 * nucleo), 2.)), polvos = smoothstep(-.02, .42, g + .30 * exp(-pow((b + .015 * sin(l * 4.)) / .045, 2.)) * (.6 + nucleo) - .02);
    vec3 c = mix(vec3(.62, .75, 1.), vec3(1., .80, .58), clamp(nucleo * 1.3, 0., 1.)); return c * ancho * (.45 + .9 * n + 1.9 * nucleo) * (1. - .82 * polvos) * lactea;
}
vec3 deArriba(vec3 o, vec3 d, bool todo, float claro) { // claro: cuánto dejan ver las nubes; el disco del sol se pierde antes que el cielo
    vec3 c = deCielo(d), pasaAire = pasa(tPasa, max(o.y, .02), d.y); float mu = dot(d, sol);
    vec4 l = todo ? deLuna(d) : vec4(0, 0, 0, 1);
    if (todo) c += (texture(tEstrellas, uv).rgb + max(vec3(0), deLactea(d))) * pasaAire * smoothstep(0., .10, d.y) * l.a;
    c += l.rgb * lunaB * pasaAire * mix(claro, 1., .4);
    if (todo && lunaE > 0.) { float q = acos(min(1., dot(d, luna))) / lunaR; c += vec3(.62, .80, 1.) * lunaB * pasaAire * halos.y * claro * (.055 * exp(-max(0., q - 1.) * .8) + .012 * exp(-q * .2)); }
    // El sol no es un círculo recortado: encandila, y el borde se pierde en el resplandor. Bajo, con más aire delante, se ve el disco.
    if (todo) { float q = acos(min(1., mu)) / solR, bajo = smoothstep(.20, .0, sol.y), k = claro * claro; c += pasaAire * halos.x * k * (mix(14., 30., bajo) * smoothstep(mix(1.5, 1.12, bajo), mix(.3, .85, bajo), q) + 3.2 * exp(-q * .75) + .8 * exp(-q * .26) + .20 * exp(-q * .085)); }
    vec4 v = deCirros(o, d); return c * v.a + v.rgb;
}

// ---- Agua
vec3 deMar(vec3 o, vec3 d, float t) {
    float m = t * 1000.; vec2 p = (o + d * t).xz * 1000. + sitio * 77., g = vec2(0); float ola = lugar == 2 ? 9. : 34., k = lugar == 2 ? .010 : lugar == 0 ? .030 : .021, resto = 0.;
    for (int i = 0; i < 22; ++i) {
        float a = (dado(uvec3(i, 3, 5)) - .5) * 2.2 + .5, c = 2. * PI / ola, ve = exp(-pow(m * .0033 / ola, 2.)); vec2 r = vec2(sin(a), cos(a));
        if (ve > .02) { float f = dot(p, r) * c + dado(uvec3(i, 9, 5)) * 40. + nube(p / ola * .23 + float(i) * 7., 2) * 5.; g += r * k * ve * exp(sin(f) - 1.) * cos(f) * 2.1; }
        resto += k * k * (1. - ve * ve) * .35; ola *= .78; k *= .985;
    }
    float s2 = resto + (lugar == 2 ? .00006 : .0004), q = sqrt(-2. * log(1. - azar())), w = 2. * PI * azar(); vec2 g2 = g + q * vec2(cos(w), sin(w)) * sqrt(s2);
    vec3 n = normalize(vec3(-g2.x, 1, -g2.y)); float c = -dot(d, n); if (c < .01) { n = normalize(vec3(g2.x, 1, g2.y)); c = max(.01, -dot(d, n)); }
    vec3 r = d + n * 2. * c; r.y = max(abs(r.y), .002); r = normalize(r); vec3 x = o + d * t; x.y = .001;
    float f = .02 + .98 * pow(1. - min(1., c), 5.), tt = tocaTierra(x, r, 40., 90); vec3 L;
    if (tt > 0.) L = deTierra(x + r * tt, r, tt, false); else { vec4 v = deNubes(x, r, 14); L = deArriba(x, r, false, v.a) * v.a + v.rgb; }
    // El reflejo del sol o la luna, con la cuenta exacta de cuántas olitas apuntan para acá: así no chispea.
    for (int i = 0; i < 2; ++i) {
        vec3 l = i == 0 ? sol : luna; float E = i == 0 ? 1. : lunaE; if (l.y < -.01 || E <= 0.) continue; l = normalize(vec3(l.x, max(l.y, .006), l.z)); vec3 h = normalize(l - d); vec2 e = -h.xz / h.y - g; float v2 = s2 + .00025;
        float D = exp(-dot(e, e) / (2. * v2)) / (2. * PI * v2 * pow(h.y, 4.)), F = .02 + .98 * pow(1. - max(0., dot(h, l)), 5.);
        float tapa = (lugar == 0 ? 1. : sombraTierra(x, l)) * sombraNubes(x, l); L += pasa(tPasa, .02, l.y) * SOLE * E * D / (4. * max(.03, -d.y) * max(f, .02)) * F * tapa * .05;
    }
    vec3 hondo = deCielo(vec3(0, 1, 0)) * vec3(.10, .36, .50) * .6; return empana(L * f + hondo * (1. - f), d, t);
}

void main() {
    semilla = uint(gl_FragCoord.x) * 1973u + uint(gl_FragCoord.y) * 9277u + uint(vuelta) * 26699u + 1u; azar();
    vec2 p = (gl_FragCoord.xy - .5 + vec2(azar(), azar())) / tam.y, q = vec2(p.x - .5 * tam.x / tam.y, p.y - horizonte) / zoom; float r2 = dot(q, q);
    vec3 d = vec3(4. * q, 4. - r2) / (4. + r2), o = vec3(0, ojo, 0), c; float libre = 0.; // cuánto cielo se ve: dice si una constelación queda tapada
    float t = tocaTierra(o, d, 70., 420), agua = -1.;
    if (lugar != 4 && d.y < 0.) { float x = d.y * d.y - 2. * ojo / RT; agua = x > 0. ? RT * (-d.y - sqrt(x)) : -1.; }
    fin = mix(.55, 1., azar()) * arboles; Arbol a = tocaArbol(o, d, .03, min(fin, t > 0. ? t : agua > 0. ? agua : fin), 150, true);
    if (a.t > 0.) { vec3 p = o + d * a.t; p.y += curva(a.t); c = conNiebla(deArbol(a, p, d), o, d, a.t); }
    else if (t > 0. && (agua < 0. || t < agua)) c = conNiebla(deTierra(o + d * t, d, t, true), o, d, t);
    else if (agua > 0.) c = conNiebla(deMar(o, d, agua), o, d, agua);
    else { vec3 a = normalize(vec3(d.x, max(d.y, .0005), d.z)); vec4 v = deNubes(o, a, 84); libre = v.a; c = deArriba(o, a, true, v.a); c = conNiebla(c * v.a + v.rgb, o, a, 60.); }
    sale = vec4(min(c, vec3(4000.)) / pasadas, libre);
}
