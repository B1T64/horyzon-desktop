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
    int capas = abs(p.x) > p.y * 1.3 + 1.5 ? min(detalle, 6) : detalle; // lo que no entra en la foto solo hace sombra: sin detalle alcanza
    float m = monte(q * .16, capas), costa = nube(q * .23, 7);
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
    else if (lugar == 5) h = .30 + .055 * nube(q * .45, 5) + .018 * nube(q * 1.9, 4) + .035 * exp(-dot(p, p) * 5.) + smoothstep(6., 24., p.y + costa * 5.) * m * 1.7 + smoothstep(1.5, 7., p.y) * .12 * m; // pradera, con las montañas atrás
    else if (lugar == 6) { // dunas: suben despacio del lado del viento y caen de golpe del otro
        vec2 w = q + vec2(nube(q * .22, 3), nube(q * .22 + 7., 3)) * 1.5; float f = fract(dot(w, vec2(.75, .55)) + .35 * nube(w * .6, 2)), s = f < .68 ? f / .68 : (1. - f) / .32;
        h = .12 + pow(s, 1.25) * (.035 + .075 * smoothstep(-.35, .45, nube(q * .17 + 3., 3))) + .09 * nube(q * .09, 2) + .006 * nube(q * 2.1, 3);
    } else if (lugar == 7) { // mesas: lo que quedó en pie de una meseta, con el derrumbe al pie
        float n = nube(q * .19, 7) + .045, lejos = smoothstep(.6, 2.8, p.y), a = .035 * nube(q * 1.3, 4);
        h = .12 + .035 * nube(q * .5, 6) + lejos * (smoothstep(-.06, .13, n) * .09 + smoothstep(.115, .150, n + a) * (.20 + .10 * nube(q * .06, 2)) + smoothstep(.235, .262, n + a) * .17) + .05 * lejos * smoothstep(-.1, -.4, n) * -1.;
    } else if (lugar == 8) { // un volcán del otro lado del agua
        vec2 c = p - vec2(abra * 13., 13.); float r = length(c) + .9 * nube(q * .4, 5), a = atan(c.x, c.y), surco = nube(vec2(a * 5., r * .25), 4), cono = 3.3 * exp(-r / 4.4) * (1. + .16 * surco * smoothstep(.6, 3., r));
        cono = min(cono, 2.75 - .5 * smoothstep(.85, .2, r) + .08 * surco); float f = smoothstep(2.6, 7., p.y + costa * 3.5) + .25 * costa - .18;
        h = f > 0. ? f * (.04 + .10 * m) * smoothstep(0., .25, f) + cono * smoothstep(0., .5, f) : f * .4;
    } else if (lugar == 9) { // bañado: canales que dan vueltas entre los juncos
        float n = abs(nube(q * .42, 4) + .12 * nube(q * 2.3, 3)); h = mix(-.02, .0009 + .0012 * (nube(q * 3., 3) + .5), smoothstep(.035, .060, n)) + smoothstep(14., 40., p.y + costa * 6.) * m * .55;
        h = mix(-.02, h, smoothstep(.9, 1.15, length((p - vec2(abra * .25, .34)) * vec2(1.5, 4.5)) + nube(q * 3.1, 4) * .5)); // y una laguna adelante
    } else if (lugar == 10) { // fiordo: un valle de hielo, hondo y de paredes paradas, que llenó el mar
        float x = abs(p.x - abra * p.y * .55 - 1.5 * (sin(q.y * .22) - sin(sitio.y * .22)) * smoothstep(1., 9., p.y) + costa * .7) - (1.05 + p.y * .035);
        h = x > 0. ? (1.25 * smoothstep(0., 2.0, x) * (.45 + .55 * m) + m * .75 * smoothstep(1., 6., x)) * smoothstep(.2, 2.2, p.y) - .004 : max(-.05, x * .4); h = max(h, (smoothstep(20., 30., p.y + costa * 3.) * (.2 + m)) - .004);
    } else if (lugar == 11) { // acantilado: el campo termina de golpe y abajo está el mar
        float s = abra > 0. ? -1. : 1., u = p.x * s + .13 + (.55 * nube(q * .8, 6) + .10 * p.y) * smoothstep(.08, .9, p.y);
        h = mix(-.05, .15 + .035 * nube(q * .6, 5) + .16 * smoothstep(0., 5., u) * (.4 + m), smoothstep(-.034, .004, u + .012 * nube(q * 9., 3)));
    }
    if (gasto == 1 && h > 0.) h = max(.0005, h + gastado(uv));
    sale = vec4(h, 0, 0, 1);
}
