// SPDX-License-Identifier: GPL-3.0-only
// El mapa de alturas del lugar (km). x: a los costados; y: hacia el horizonte.
in vec2 uv; out vec4 sale;
uniform float lado; uniform int lugar; uniform vec2 sitio; uniform float abra;
// Montañas gastadas por el agua: donde ya hay mucha pendiente, el detalle nuevo pesa menos (Iñigo Quilez).
float monte(vec2 p, int n) { float a = 0., b = 1.; vec2 d = vec2(0); for (int i = 0; i < n; ++i) { vec3 r = ruidod(p); d += r.yz * .6; a += b * (r.x * .5 + .5) / (1. + dot(d, d)); b *= .5; p = GIRA * p * 2.02; } return a; }
void main() {
    vec2 p = vec2((uv.x - .5) * lado, uv.y * lado), q = p + sitio; float h = -.2;
    float m = monte(q * .16, 13), costa = nube(q * .23, 7);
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
    sale = vec4(h, 0, 0, 1);
}
