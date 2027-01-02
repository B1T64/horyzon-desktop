// SPDX-License-Identifier: GPL-3.0-only
// Las piedras sueltas: una grilla con a lo sumo una por casillero, y cada una entra entera en el suyo. Es un huevo recortado por planos.
// Dónde le pega el rayo sale de una cuenta, sin avanzar de a pasos: es donde ya entró en todas las mitades (la idea de los cortes de Kay y Kajiya, 1986).
uniform int clases; uniform vec2 llegan; // de piedras que hay: 0, 1 (las grandes) o 2; y hasta cuántos km se dibuja cada una
uniform float desierto; uniform vec2 piedras; // cuántos casilleros tienen una, de 0 a 1: en el campo y en la orilla
const float CASILLA_PIEDRA[2] = float[2](.0068, .0017); // km: las grandes y las chicas
const float RADIO_MIN = .07, RADIO_MAS = .33;   // respecto del casillero: de 50 cm a casi 3 m
const float MOJA = .0011;                       // km: hasta ese alto sobre el agua llegan las olas
const float CIMA = .0035;                       // km: más alto que eso, arriba del suelo, no hay ninguna; de las chicas, medio casillero
const float PARADO = .4;                        // qué tan empinado puede venir el suelo, para no pasarse de largo al bajar
const int CORTES = 6; const float CANTO = .07;  // cuántos planos la recortan; y qué tan gastado está el canto
struct Piedra { float t, tono, alto; vec3 n; }; // alto: a qué parte le pegó, de 0 a 1

float hayPiedras(vec2 x, float h, int cual) {
    float monton = smoothstep(.50, .78, enBosque(x).g * .55 + (ruido((x + sitio) * 31.) * .5 + .5) * .45);
    float cerca = moja > 0 ? smoothstep(-.0030, -.0010, h) * smoothstep(orilla * .8, orilla * .15, h) : 0.;
    if (cual == 1) return mix(desierto * .25, .75, cerca * smoothstep(-.0006, .0001, h)) * (.3 + .7 * monton); // las chicas: entre el pasto no se verían
    return mix(piedras.x * (.25 + monton), piedras.y * (h < MOJA * .3 ? .22 + .6 * monton : .03 + .8 * monton * monton), cerca) * (h < -.0001 ? cerca : 1.);
}
// Más que esto no hay en ningún lado: la mayoría de los casilleros se descarta sin mirar el mapa. 0: no hay de esas.
float tantas(int cual, float y) { bool costa_ = moja > 0 && y < orilla + CIMA; return cual == 0 ? max(piedras.x * 1.25, costa_ ? piedras.y * .83 : 0.) : max(desierto * .25, costa_ ? .75 : 0.); } // y: por dónde va el rayo
// Un plano de la piedra s: hacia dónde mira, y a qué distancia del centro corta. El primero es la cara de arriba. Se calcula cada vez: guardados en una lista, la placa tarda más.
vec4 corte(uvec3 s, int i) {
    uvec3 z = s + uvec3(0, 0, 7 + i); float y = i == 0 ? .96 : dado(z) * 1.3 - .45, g = (float(i) + dado(z + 20u)) * 2. * PI / float(CORTES - 1), w = sqrt(max(0., 1. - y * y));
    return vec4(w * cos(g), y, w * sin(g), .60 + .30 * dado(z + 40u));
}
bool pegaPiedra(vec2 c, int cual, vec3 o, vec3 d, inout Piedra a) {
    uvec3 s = uvec3(ivec3(ivec2(c), 51 + cual)); float L = CASILLA_PIEDRA[cual], r1 = dado(s), r2 = dado(s + 1u), r3 = dado(s + 2u), r4 = dado(s + 3u), h = altura((c + .5) * L * GIRA); a.alto = o.y - h; // si no le pega, a qué altura iba el rayo
    if (r4 >= hayPiedras((c + .5) * L * GIRA, h, cual)) return false; bool banada = moja > 0 && h < MOJA * .3;
    float r = L * (RADIO_MIN + RADIO_MAS * (banada ? r1 : r1 * r1 * r1)); // en el agua quedan las grandes
    vec2 x = (c + .5 + (vec2(r2, r3) - .5) * (1. - 2.1 * r / L)) * L * GIRA; vec3 C = vec3(x.x, 0, x.y); h = altura(x);
    vec3 ejes = r * vec3(1, banada ? .8 + .2 * r2 : .55 + .35 * r2, .70 + .28 * r3); C.y = h + ejes.y * (.45 * fract(r4 * 97.) - .05); float az = r3 * 40., ca = cos(az), sa = sin(az); mat3 G = mat3(ca, 0, sa, 0, 1, 0, -sa, 0, ca);
    vec3 p = (G * (o - C)) / ejes, q = (G * d) / ejes; float A = dot(q, q), B = dot(p, q), D = B * B - A * (dot(p, p) - 1.); if (D <= 0.) return false; D = sqrt(D); float entra = (-B - D) / A, sale = (-B + D) / A;
    for (int i = 0; i < CORTES; ++i) {
        vec4 k = corte(s, i); float e = dot(k.xyz, q), f = k.w - dot(k.xyz, p);
        if (e > 0.) sale = min(sale, f / e); else if (e < 0.) entra = max(entra, f / e); else if (f < 0.) return false;
    }
    if (entra >= sale || entra <= 0. || entra >= a.t) return false; a.t = entra;
    vec3 P = p + q * entra, n = P * exp((length(P) - 1.) / CANTO); for (int i = 0; i < CORTES; ++i) { vec4 k = corte(s, i); n += k.xyz * exp((dot(k.xyz, P) - k.w) / CANTO); } // cerca de un canto se mezclan las dos caras
    a.n = normalize((n / ejes) * G); a.tono = fract(r1 * 41.); a.alto = clamp((o.y + d.y * entra - h) / (1.4 * ejes.y), 0., 1.); return true;
}
// Recorre los casilleros mientras el rayo va cerca del suelo. Primero lo barato: el sorteo dice en cuáles puede haber una. Recién ahí se mira el mapa y se hace la cuenta de la piedra.
Piedra tocaPiedra(vec3 o, vec3 d, float desde, float hasta, int cual, int n) {
    Piedra a; a.t = -1.; float van = tantas(cual, o.y + d.y * desde + curva(desde)); if (desde < 0. || van <= 0.) return a;
    float L = CASILLA_PIEDRA[cual], cima = min(CIMA, L * .5), ancho = L * .5 * length(d.xz), t = desde; vec2 dg = GIRA * d.xz / L; dg += vec2(equal(dg, vec2(0))) * 1e-6;
    hasta = min(hasta, cual == 0 ? llegan.x : llegan.y); if (d.y > 0.) hasta = min(hasta, desde + cima * 1.3 / d.y); // para arriba, enseguida las pasa a todas
    for (int i = 0; i < n && t < hasta;) {
        vec2 c; float pasa = -1.; vec3 p;
        for (; i < n && t < hasta; ++i) {
            p = o + d * t; vec2 g = GIRA * p.xz / L; c = floor(g); vec2 e = (c + step(vec2(0), dg) - g) / dg, v = (c + .5) * L * GIRA - p.xz; pasa = max(min(e.x, e.y), 0.) + L * .004;
            if (dado(uvec3(ivec3(ivec2(c), 51 + cual)) + 3u) < van && abs(v.x * d.z - v.y * d.x) < ancho) break; t += pasa; pasa = -1.;
        }
        if (pasa < 0.) break; ++i;
        p.y += curva(t); Piedra b; b.t = hasta - t; if (pegaPiedra(c, cual, p, d, b)) { b.t += t; return b; }
        t += pasa + max(0., b.alto - cima) / (PARADO - min(d.y, 0.)); // si va alto, de acá para allá no puede haber ninguna
    }
    return a;
}
// Las grandes y las chicas con el mismo código: en la placa, repetirlo cuesta más que usarlo.
Piedra tocaPiedras(vec3 o, vec3 d, float desde, float hasta, int n, int cuales) {
    Piedra a; a.t = -1.; for (int cual = 0; cual < cuales; ++cual) { Piedra b = tocaPiedra(o, d, desde, hasta, cual, n); if (b.t > 0.) { a = b; hasta = b.t; } } return a;
}
float sombraPiedra(vec3 p, float t) { const float LARGO = .010, SE_VE = .5, SE_VE_CHICA = .12, EMPIEZA = .00006, TAPA = .08; return t < SE_VE && luz.y > 0. && tocaPiedras(p, luz, EMPIEZA, LARGO, 4, t < SE_VE_CHICA ? clases : min(clases, 1)).t > 0. ? TAPA : 1.; } // km; y cuánta luz queda en la sombra
