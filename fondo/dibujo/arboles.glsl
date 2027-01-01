// SPDX-License-Identifier: GPL-3.0-only
// Los árboles de cerca, uno por uno: una grilla con a lo sumo uno por casillero. Pinos (un cono) y de copa redonda (un huevo), con su tronco.
uniform sampler2D tBosque; uniform float arboles; // hasta qué distancia hay, en km; 0 = ninguno
float fin; // y hasta dónde en esta pasada: cambia en cada una, para que no se note el corte
const float CASILLA = .0088, TOPE = .027;
struct Arbol { float t, alto, copa; vec3 n, color; }; // alto: a qué parte del árbol le pegó, de 0 a 1

float bosqueEn(vec2 p) { return texture(tBosque, vec2(p.x / lado + .5, p.y / lado)).r; }
vec2 enGrilla(vec2 p) { p = GIRA * p / CASILLA; return vec2(p.x + dado(uvec3(ivec3(int(floor(p.y)), 3, 11))), p.y); } // cada fila corrida: no se ven hileras
vec2 enSuelo(vec2 c) { c.x -= dado(uvec3(ivec3(int(floor(c.y)), 3, 11))); return c * CASILLA * GIRA; }

// El árbol del casillero c contra el rayo. «pelusa» cambia en cada pasada: al promediar, el borde queda de hojas y no recortado.
bool pega(vec2 c, vec3 o, vec3 d, float pelusa, bool fino, inout Arbol a) {
    uvec3 s = uvec3(ivec3(ivec2(c), 29)); float r1 = dado(s), r2 = dado(s + 1u), r3 = dado(s + 2u), r4 = dado(s + 3u);
    vec2 x = enSuelo(c + .5 + (vec2(r1, r2) - .5) * .5); float b = bosqueEn(x); if (r3 > b * 1.05 - .04) return false;
    float piso = altura(x) - .0006, H = mix(.011, TOPE - .001, r4 * r4 * .6 + .4 * b * r1); bool pino = r2 * .8 + .6 * ruido(x * 3.1) + piso * .55 > .62;
    vec3 q = vec3(o.x - x.x, o.y - piso, o.z - x.y); float t = -1., y; vec3 n;
    if (pino) { // (R (1 - y/H))² = x² + z²
        float k = .20 * (.72 + .42 * pelusa) * (.85 + .3 * r1), w = H - q.y, A = d.x * d.x + d.z * d.z - k * k * d.y * d.y, B = q.x * d.x + q.z * d.z + k * k * w * d.y, C = q.x * q.x + q.z * q.z - k * k * w * w, D = B * B - A * C;
        if (D > 0.) { D = sqrt(D); float t1 = (-B - D) / A, t2 = (-B + D) / A; if (t1 > t2) { float z = t1; t1 = t2; t2 = z; }
            for (int i = 0; i < 2; ++i) { float z = i == 0 ? t1 : t2; y = q.y + d.y * z; if (z > 0. && y > H * .10 && y < H) { t = z; break; } } }
        if (t > 0.) { vec3 p = q + d * t; n = normalize(vec3(p.x, length(p.xz) * .30 + 1e-6, p.z)); a.copa = .55 + .45 * smoothstep(.0, .7, fract((H - y) / .0024 + r3 * 9. + atan(p.x, p.z) * .32)); }
    } else {
        float R = H * .25 * (.80 + .28 * pelusa) * (.85 + .3 * r1), V = H * .40 * (.88 + .16 * pelusa); vec3 f = vec3(1. / R, 1. / V, 1. / R), u = (q - vec3(0, H * .6, 0)) * f, v = d * f;
        float A = dot(v, v), B = dot(u, v), D = B * B - A * (dot(u, u) - 1.);
        if (D > 0. && -B - sqrt(D) > 0.) { t = (-B - sqrt(D)) / A; vec3 p = u + v * t; y = q.y + d.y * t; n = normalize(p * f); a.copa = 1.; if (fino) { vec3 g = ruidod(vec2(atan(p.x, p.z) * 2.2 + r1 * 50., p.y * 3.4)); n = normalize(n + vec3(n.z, 0, -n.x) * g.y * -.30 + vec3(0, g.z * -.30, 0)); a.copa = .72 + .4 * g.x; } }
    }
    vec3 color = (pino ? mix(vec3(.018, .034, .016), vec3(.034, .050, .020), r3 / max(b, .1)) : mix(vec3(.030, .050, .014), vec3(.060, .070, .018), r1)) * (.75 + .5 * r4);
    if (fino && t < 0.) { // el tronco
        float R = H * .014, A = d.x * d.x + d.z * d.z, B = q.x * d.x + q.z * d.z, D = B * B - A * (q.x * q.x + q.z * q.z - R * R);
        if (D > 0.) { t = (-B - sqrt(D)) / A; y = q.y + d.y * t; if (y > H * .4) t = -1.; vec3 p = q + d * t; n = normalize(vec3(p.x, 0, p.z)); a.copa = 1.; color = vec3(.070, .052, .038); }
    }
    if (t <= 0. || t >= a.t) return false;
    a.t = t; a.alto = y / H; a.n = n; a.color = color; return true;
}
// Recorre los casilleros por donde pasa el rayo, solo mientras va a la altura de las copas.
Arbol tocaArbol(vec3 o, vec3 d, float desde, float hasta, int n, bool fino) {
    Arbol a; a.t = -1.; float t = desde, pelusa = azar(); vec2 dg = GIRA * d.xz / CASILLA; if (arboles <= 0.) return a;
    for (int i = 0; i < n && t < hasta; ++i) {
        vec3 p = o + d * t; p.y += curva(t); float f = p.y - altura(p.xz);
        if (f > TOPE) { if (p.y > maxTierra + TOPE && d.y >= 0.) break; t += max((f - TOPE) * .55, .003); continue; }
        if (f < -.004) break;
        if (bosqueEn(p.xz) < .03) { t += .012; continue; }
        vec2 g = enGrilla(p.xz), c = floor(g), s = (c + step(vec2(0), dg) - g) / dg; Arbol b; b.t = hasta - t;
        if (pega(c, p, d, pelusa, fino, b)) { b.t += t; return b; }
        t += max(min(s.x, s.y), 0.) + .00012;
    }
    return a;
}
float sombraArbol(vec3 p) { return arboles > 0. && luz.y > .0 && tocaArbol(p, luz, .0012, .11, 9, false).t > 0. ? .12 : 1.; }
