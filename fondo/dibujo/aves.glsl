// SPDX-License-Identifier: GPL-3.0-only
// Un ave lejana, en tres dimensiones: cuerpo con cuello y cola, y dos alas de dos tramos. adelante, costado y arriba dicen
// cómo se ve desde acá cada lado del ave, en puntos de la pantalla; 1 es el largo de un ala. alas: altura del codo y de la punta.
in vec2 q; flat in vec2 alas; out vec4 sale; uniform vec3 color; uniform vec2 adelante, costado, arriba; uniform float uno;
vec2 en(float a, float c, float h) { return adelante * a + costado * c + arriba * h; }
float tramo(vec2 a, vec2 b, float ga, float gb) { vec2 p = q - a, l = b - a; float t = clamp(dot(p, l) / max(dot(l, l), 1e-4), 0., 1.); return length(p - l * t) - mix(ga, gb, t) * uno; }
float cara(vec2 v[4]) { // distancia a una figura de cuatro puntas; adentro, negativa
    float d = 1e9, s = 1.;
    for (int i = 0, j = 3; i < 4; j = i++) {
        vec2 l = v[j] - v[i], p = q - v[i], r = p - l * clamp(dot(p, l) / max(dot(l, l), 1e-4), 0., 1.); d = min(d, dot(r, r));
        bvec3 c = bvec3(q.y >= v[i].y, q.y < v[j].y, l.x * p.y > l.y * p.x); if (all(c) || all(not(c))) s = -s;
    }
    return s * sqrt(d);
}
// El ave, medida en alas. adelante positivo: el pico.
const float COLA = -.46, PICO = .58, GORDO = .10, FINO = .03, CODO = .45, REDONDEA = .012; // GORDO y FINO: el cuerpo en el medio y en las puntas
const float OSCURA = .93; // lejos, el aire la aclara un poco
void main() {
    float d = min(tramo(en(COLA, 0., 0.), en(0., 0., 0.), FINO, GORDO), tramo(en(0., 0., 0.), en(PICO, 0., .03), GORDO, FINO));
    for (float l = -1.; l < 2.; l += 2.) {
        vec2 a = en(.20, .04 * l, .03), b = en(-.15, .04 * l, .03), c = en(.25, CODO * l, alas.x), e = en(-.07, CODO * l, alas.x);
        vec2 f = en(-.02, l, alas.y), g = en(-.10, .98 * l, alas.y);
        d = min(d, min(min(cara(vec2[4](a, c, e, b)), cara(vec2[4](c, f, g, e))), tramo(c, e, FINO, FINO)) - REDONDEA * uno); // el codo tapa la unión
    }
    sale = vec4(color, 1) * smoothstep(.7, -.7, d) * OSCURA;
}
