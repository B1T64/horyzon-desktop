// SPDX-License-Identifier: GPL-3.0-only
// Los árboles de cerca, uno por uno: una grilla con a lo sumo uno por casillero. Cada uno es un cartel que mira al rayo, con la silueta, la forma y la sombra de un árbol armado hoja por hoja (planta.vert.glsl).
uniform int casillas; // cuántas se miran por vez, 2: va de afuera para que la placa no copie el código dos veces
uniform sampler2D tCopa, tHoja, tSombra; uniform vec2 sopla; uniform float arboles, mezcla, tope, pixel, nevado; // hasta qué distancia hay, en km (0 = ninguno); cuánto de la segunda especie; el más alto; un punto de la foto, en radianes
uniform vec3 tallaA, tallaB, hojaA1, hojaA2, hojaB1, hojaB2, troncoA, troncoB; // talla: medio ancho, y de qué alto a qué alto
float fin; // y hasta dónde en esta pasada: cambia en cada una, para que no se note el corte
const float CASILLA = .0092;                                           // km por lado: un árbol cada 9 metros, como mucho
const float NADIE = .0025;                                             // km2: a menos de 50 m del que mira no hay ninguno, que taparía todo
const float CORRIDO = .7;                                              // cuánto se aparta del centro de su casillero; con 1, dos podrían tocarse
const float POCO_BOSQUE = .012;                                        // con menos que esto no hay árboles: se saltea
const float VARIANTES = 4., RENGLONES = 4., NIVEL_MAX = 5.;            // cómo está armada tCopa: lo mismo que Variantes, Filas y niveles - 1 en plantas.hpp
const float PIE = .0003;                                               // km que el tronco entra en la tierra, para que en una ladera no quede en el aire
const vec3 ESCARCHA = vec3(.78, .82, .88);
const float SOMBRA_LARGO = .11, SOMBRA_ARBOL = .10, SOMBRA_UNO = 2.4; const int SOMBRA_PASOS = 9; // hasta dónde se busca quién tapa el sol (km), cuánta luz pasa por una copa, y hasta qué distancia se hace árbol por árbol
const float FILAS[4] = float[4](0., .38, .87, 1.5); // desde qué altura está mirado cada renglón de tCopa
struct Arbol { float t, alto, hueco, madera; vec3 n, color; }; // alto: a qué parte del árbol le pegó, de 0 a 1; hueco: cuánto cielo ve esa hoja

// El árbol del casillero c contra el rayo. mira: hacia dónde mira el que lo ve (la sombra lo ve desde el sol).
const float CARGADO = .65; float nieveEn(vec2 p) { return texture(tSombra, vec2(p.x / lado + .5, p.y / lado)).b; } // cuánto tapa de una copa; y los metros de nieve que hay (sombra.glsl)
bool pega(vec2 c, vec3 o, vec3 d, vec3 mira, bool fino, inout Arbol a) {
    uvec3 s = uvec3(ivec3(ivec2(c), 29)); float r3 = dado(s + 2u); if (r3 > .99) return false;
    float r1 = dado(s), r2 = dado(s + 1u), r4 = dado(s + 3u); vec2 x = (c + .5 + (vec2(r1, r2) - .5) * CORRIDO) * CASILLA * GIRA; if (dot(x, x) < NADIE) return false; // ninguno encima del que mira
    float ch = length(mira.xz); vec3 dh = ch > 1e-4 ? vec3(mira.x, 0, mira.z) / ch : vec3(0, 0, 1), R = vec3(dh.z, 0, -dh.x); // los ejes del cartel
    float lx = (o.x - x.x) * R.x + (o.z - x.y) * R.z; if (fino && abs(lx) > tope) return false;
    vec4 hay = enBosque(x); float b = hay.r; if (r3 > b * 1.05 - .01) return false;
    bool dos = fract(r2 * 7.3) * .5 + .25 + .8 * (hay.a * 2. - 1.) < mezcla * 1.1 - .05; vec3 talla = dos ? tallaB : tallaA;
    float H = mix(talla.y, talla.z, r4 * .55 + .45 * b * r1) * (b < .25 && fract(r1 * 31.) < .6 ? .16 + .3 * r2 : 1.), w = talla.x; // los sueltos, muchos son jóvenes
    if (fino && abs(lx) > w * H * 1.2) return false;
    float e = asin(clamp(-mira.y, 0., 1.)), q = e < FILAS[1] ? e / FILAS[1] : e < FILAS[2] ? 1. + (e - FILAS[1]) / (FILAS[2] - FILAS[1]) : 2. + min(1., (e - FILAS[2]) / (FILAS[3] - FILAS[2])); // entre dos renglones, a la suerte: al promediar, se funden
    int fila = min(3, int(q + azar())); float ce = cos(FILAS[fila]), se = sin(FILAS[fila]); vec3 D = dh * ce - vec3(0, se, 0), U = dh * se + vec3(0, ce, 0), P = vec3(x.x, altura(x) - PIE, x.y);
    float t = dot(P + vec3(0, H * .45, 0) - o, D) / dot(d, D); if (t <= 0. || t >= a.t) return false;
    vec3 p = o + d * t - P; float u = dot(p, R) / (w * H), largo = ce + 2. * w * se, v = (dot(p, U) / H + w * se) / largo; if (abs(u) > .98 || v < .003 || v > .997) return false;
    vec2 m = vec2((floor(r1 * VARIANTES) + (dos ? VARIANTES : 0.) + .5 + .5 * (r4 < .5 ? u : -u)) / (2. * VARIANTES), (float(fila) + v) / RENGLONES); vec2 tamano = vec2(textureSize(tCopa, 0));
    float nivel = fino ? clamp(log2(max(.01, (a.alto + t) * pixel / (H * largo) * tamano.y / RENGLONES)), 0., NIVEL_MAX) : 2.; vec4 k = textureLod(tCopa, m, nivel); if (k.a <= azar()) return false;
    a.t = t; if (!fino) return true;
    vec3 n = k.xyz / k.a * 2. - 1.; if (r4 >= .5) n.x = -n.x; vec4 g = textureLod(tHoja, m, nivel); g /= max(.01, g.a);
    a.alto = clamp(p.y / H, 0., 1.); a.n = normalize(R * n.x + U * n.y - D * n.z + 1e-5); a.hueco = g.g; a.madera = g.b;
    vec3 hoja = (dos ? mix(hojaB1, hojaB2, fract(r1 * 9.7)) : mix(hojaA1, hojaA2, fract(r1 * 9.7))) * (.70 + .5 * r4) * (.55 + .9 * g.r);
    a.color = mix(hoja, (dos ? troncoB : troncoA) * (.6 + .8 * g.r), a.madera); a.color = mix(a.color, ESCARCHA, CARGADO * smoothstep(.1, .7, nieveEn(x)) * smoothstep(.15, .7, a.n.y + (g.r - .5) * .5 + .25 * dot(a.n.xz, sopla))); return true; // del lado del viento queda menos
}
// Recorre los casilleros por donde pasa el rayo, solo mientras va a la altura de las copas. Mira también el vecino de al lado: una copa puede salirse del suyo.
Arbol tocaArbol(vec3 o, vec3 d, float desde, float hasta, int n, bool fino) {
    Arbol a; a.t = -1.; if (arboles <= 0.) return a; float t = desde; vec2 dg = GIRA * d.xz / CASILLA; vec3 mira = fino ? d : -d; bool costado = abs(dg.x) < abs(dg.y); dg += vec2(equal(dg, vec2(0))) * 1e-6;
    for (int i = 0; i < n && t < hasta; ++i) {
        vec3 p = o + d * t; p.y += curva(t); float f = p.y - altura(p.xz);
        if (f > tope) { if (p.y > maxTierra + tope && d.y >= 0.) break; t += max((f - tope) * .55, .003); continue; }
        if (f < -.004) break;
        if (bosqueEn(p.xz) < POCO_BOSQUE) { t += .012; continue; }
        vec2 g = GIRA * p.xz / CASILLA, c = floor(g), r = g - c, s = (c + step(vec2(0), dg) - g) / dg; Arbol b; b.t = hasta - t; b.alto = t;
        bool dio = false; float borde = costado ? abs(r.x - .5) : abs(r.y - .5); vec2 vecino = c + (costado ? vec2(r.x < .5 ? -1 : 1, 0) : vec2(0, r.y < .5 ? -1 : 1));
        for (int k = 0; k < casillas; ++k) { // el suyo y el de al lado, con el mismo código: en la placa, repetirlo cuesta más
            if (k == 1 && (t >= 1.5 || borde <= .12 || (dio && !fino))) break;
            Arbol v = b; v.alto = t; if (pega(k == 0 ? c : vecino, p, d, mira, fino, v)) { b = v; dio = true; }
        }
        if (dio) { b.t += t; return b; }
        t += max(min(s.x, s.y), 0.) + .00012;
    }
    return a;
}
float sombraArbol(vec3 p) { return arboles > 0. && luz.y > .0 && tocaArbol(p, luz, .0006, SOMBRA_LARGO, SOMBRA_PASOS, false).t > 0. ? SOMBRA_ARBOL : 1.; }
// De lejos la sombra de cada uno es más chica que un punto: alcanza con cuánta hay en promedio, y se pasa de una a la otra de a poco.
float sombraArboles(vec3 p, float t, float bosque) { return t < min(fin, SOMBRA_UNO) * (.6 + .4 * fract(fin * 97.)) ? sombraArbol(p) : t < fin ? 1. - .55 * smoothstep(0., .8, bosque) : 1.; }
