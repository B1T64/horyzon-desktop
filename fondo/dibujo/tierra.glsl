// SPDX-License-Identifier: GPL-3.0-only
// El mapa de alturas del lugar (km). x: a los costados; y: hacia el horizonte.
in vec2 uv; out vec4 sale;
uniform float lado; uniform int lugar; uniform vec2 sitio; uniform float abra; uniform int detalle; uniform sampler2D tGasto; uniform int gasto; // cuántas capas de relieve; lo que se llevó el agua, y si ya se sabe
// Montañas gastadas por el agua: donde ya hay mucha pendiente, el detalle nuevo pesa menos (Iñigo Quilez).
float monte(vec2 p, int n) { float a = 0., b = 1.; vec2 d = vec2(0); for (int i = 0; i < n; ++i) { vec3 r = ruidod(p); d += r.yz * .6; a += b * (r.x * .5 + .5) / (1. + dot(d, d)); b *= .5; p = GIRA * p * 2.02; } return a; }
// La diferencia, suavizada entre 4 x 4 puntos: entre dos no se ven escalones.
float gastado(vec2 p) {
    vec2 q = p * vec2(textureSize(tGasto, 0)) - .5, f = fract(q); ivec2 i = ivec2(floor(q)), tope = textureSize(tGasto, 0) - 1; float s = 0.;
    vec4 x = vec4(pow(1. - f.x, 3.), 3. * f.x * f.x * f.x - 6. * f.x * f.x + 4., -3. * f.x * f.x * f.x + 3. * f.x * f.x + 3. * f.x + 1., f.x * f.x * f.x) / 6.;
    vec4 y = vec4(pow(1. - f.y, 3.), 3. * f.y * f.y * f.y - 6. * f.y * f.y + 4., -3. * f.y * f.y * f.y + 3. * f.y * f.y + 3. * f.y + 1., f.y * f.y * f.y) / 6.;
    for (int b = 0; b < 4; ++b) for (int a = 0; a < 4; ++a) s += x[a] * y[b] * texelFetch(tGasto, clamp(i + ivec2(a, b) - 1, ivec2(0), tope), 0).r;
    return s;
}
void main() {
    vec2 p = vec2((uv.x - .5) * lado, uv.y * lado), q = p + sitio; float h = -.2;
    float m = monte(q * .16, detalle), costa = nube(q * .23, 7);
    if (lugar == 1) { // islas
        float f = nube(q * .085 + 4., 3) * 1.5 + costa * .35 - .22 - .5 * smoothstep(4.5, 2.2, p.y) - .25 * exp(-pow((p.x - abra * p.y) / (1. + p.y * .13), 2.));
        h = f > 0. ? smoothstep(0., .5, f) * m * 1.15 + f * .10 : f * .5;
    } else if (lugar == 2) { // un lago entre montañas, con una abertura hacia la luz
        float ancho = .8 + p.y * .26, x = abs(p.x - abra * p.y + costa * .8) - ancho * (.75 + .4 * nube(q * .05, 2));
        float f = max(smoothstep(-.2, 5., x) * 1.15, smoothstep(13., 24., p.y + costa * 3.) * .55);
        h = f > .004 ? (f - .004) * (.25 + m * 2.3) * smoothstep(1.5, 6., p.y) : -.02;
    } else if (lugar == 3) { // costa con sierras a un lado
        float s = abra > 0. ? -1. : 1., x = p.x * s - (.5 + p.y * .10 + (.25 + p.y * .10) * (costa * 1.6 + sin(q.y * .6)));
        h = x > 0. ? smoothstep(0., .3, x) * (.012 + .05 * max(0., nube(q * .9, 4) + .3)) + smoothstep(.1, 5., x) * m : x * .2; h = max(0., h) * smoothstep(.5, 2., p.y) + min(0., h) - .002;
    } else if (lugar == 4) h = .15 + m * 1.25 * (.55 + .45 * smoothstep(4., 30., p.y)) + .25 * nube(q * .05, 3); // sierras hasta donde se ve
    if (gasto == 1 && h > 0.) h = max(.0005, h + gastado(uv));
    sale = vec4(h, 0, 0, 1);
}
