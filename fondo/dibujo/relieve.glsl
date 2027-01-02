// SPDX-License-Identifier: GPL-3.0-only
// La tierra como forma: qué alto tiene, dónde le pega un rayo y qué le da sombra. Lo usan la foto y el pasto.
uniform sampler2D tTierra, tBosque, tTecho, tTecho2; uniform float lado, maxTierra, desde; uniform int lugar, moja; // moja: si hay agua; desde: antes de eso no hay nada
const float FONDO = -.2, AFUERA = .3; // fuera del mapa: el fondo del mar, o un campo parejo (km)
float altura(vec2 p) { vec2 q = vec2(p.x / lado + .5, p.y / lado); return q.y > .999 || abs(q.x - .5) > .499 ? (moja > 0 ? FONDO : AFUERA) : texture(tTierra, q).r; }
float curva(float t) { return t * t / (2. * RT); }
vec4 enBosque(vec2 p) { return texture(tBosque, vec2(p.x / lado + .5, p.y / lado)); } // cuánto bosque; las manchas grandes; cuánto pasto
float bosqueEn(vec2 p) { return enBosque(p).r; }
vec2 cuesta(vec2 p, float e) { return vec2(altura(p + vec2(e, 0)) - altura(p - vec2(e, 0)), altura(p + vec2(0, e)) - altura(p - vec2(0, e))) / (2. * e); }
// Cuánto puede avanzar el rayo sin chocar con nada más bajo que «sobra» arriba del suelo; 0 si hay que mirar de cerca.
float salto(sampler2D techo, vec3 p, vec3 d, float sobra) {
    float n = float(textureSize(techo, 0).x); vec2 g = vec2(p.x / lado + .5, p.z / lado) * n, c = floor(g); if (any(lessThan(c, vec2(0))) || any(greaterThanEqual(c, vec2(n)))) return 0.;
    float h = p.y - texelFetch(techo, ivec2(c), 0).r - sobra; if (h <= 0.) return 0.;
    vec2 e = d.xz * n / lado + vec2(equal(d.xz, vec2(0))) * 1e-6, s = (c + step(vec2(0), e) - g) / e; return min(min(s.x, s.y) + .0002, d.y < 0. ? h / -d.y : 1e9);
}
