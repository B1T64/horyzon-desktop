// SPDX-License-Identifier: GPL-3.0-only
// El mapa de alturas del lugar (km). x: a los costados; y: hacia el horizonte.
in vec2 uv; out vec4 sale;
uniform float lado; uniform int lugar; uniform vec2 sitio; uniform float abra; uniform int detalle; uniform sampler2D tGasto; uniform int gasto, bajo; // bajo: si puede haber escollos; cuántas capas de relieve; lo que se llevó el agua, y si ya se sabe
// Montañas gastadas por el agua: donde ya hay mucha pendiente, el detalle nuevo pesa menos (Iñigo Quilez).
const float DOBLE = 2.02, FRENO = .6; // cada capa, el doble de fina; y cuánto pesa la pendiente que ya hay: más alto, valles más lisos
float monte(vec2 p, int n) { float a = 0., b = 1.; vec2 d = vec2(0); for (int i = 0; i < n; ++i) { vec3 r = ruidod(p); d += r.yz * FRENO; a += b * (r.x * .5 + .5) / (1. + dot(d, d)); b *= .5; p = GIRA * p * DOBLE; } return a; }
// La diferencia, suavizada entre 4 x 4 puntos: entre dos no se ven escalones.
float gastado(vec2 p) {
    vec2 q = p * vec2(textureSize(tGasto, 0)) - .5, f = fract(q); ivec2 i = ivec2(floor(q)), tope = textureSize(tGasto, 0) - 1; float s = 0.;
    vec4 x = vec4(pow(1. - f.x, 3.), 3. * f.x * f.x * f.x - 6. * f.x * f.x + 4., -3. * f.x * f.x * f.x + 3. * f.x * f.x + 3. * f.x + 1., f.x * f.x * f.x) / 6.;
    vec4 y = vec4(pow(1. - f.y, 3.), 3. * f.y * f.y * f.y - 6. * f.y * f.y + 4., -3. * f.y * f.y * f.y + 3. * f.y * f.y + 3. * f.y + 1., f.y * f.y * f.y) / 6.;
    for (int b = 0; b < 4; ++b) for (int a = 0; a < 4; ++a) s += x[a] * y[b] * texelFetch(tGasto, clamp(i + ivec2(a, b) - 1, ivec2(0), tope), 0).r;
    return s;
}

// ---- Los lugares. p: el punto, con el que mira en (0, 0); q: el mismo, en el mundo, para el ruido; m: montañas, de 0 a 1 más o menos; costa: lo que hace irregulares las orillas.
// Todo en km. Lo que multiplica a q es cuántas manchas entran por km: más alto, más chicas. Las alturas y los anchos se eligieron mirando muchas semillas.
const int CAPAS_LEJOS = 6;                                  // lo que no entra en la foto solo hace sombra: sin detalle alcanza
const float MONTES = .16, COSTAS = .23;                     // una montaña cada 6 km; una entrada de la costa cada 4
const float PISO = .0005;                                   // por más que gaste el agua, la tierra firme no queda bajo el mar

float islas(vec2 p, vec2 q, float m, float costa) {
    const float TAMANO = .085, CANTIDAD = .22, ALTO = 1.15, PLAYA = .10; // CANTIDAD: cuánto hay que pasar para asomar; más alto, menos islas
    float cerca = .5 * smoothstep(4.5, 2.2, p.y), claro = .25 * exp(-pow((p.x - abra * p.y) / (1. + p.y * .13), 2.)); // agua adelante, y libre hacia la luz
    float f = nube(q * TAMANO + 4., 3) * 1.5 + costa * .35 - CANTIDAD - cerca - claro;
    return f > 0. ? smoothstep(0., .5, f) * m * ALTO + f * PLAYA : f * .5;
}
// Un lago entre montañas, con una abertura hacia la luz.
float unLago(vec2 p, vec2 q, float m, float costa) {
    const float ANCHO = .8, SE_ABRE = .26, ALTO = 2.3, HONDO = -.02, BORDE = .004; // medio ancho acá, y cuánto más por km
    float ancho = ANCHO + p.y * SE_ABRE, x = abs(p.x - abra * p.y + costa * .8) - ancho * (.75 + .4 * nube(q * .05, 2));
    float lados = smoothstep(-.2, 5., x) * 1.15, fondo = smoothstep(13., 24., p.y + costa * 3.) * .55, f = max(lados, fondo);
    return f > BORDE ? (f - BORDE) * (.25 + m * ALTO) * smoothstep(1.5, 6., p.y) : HONDO * smoothstep(BORDE, 0., f);
}
// Costa con sierras a un lado: el contrario al de la luz.
float costaConSierras(vec2 p, vec2 q, float m, float costa) {
    float s = abra > 0. ? -1. : 1., orilla = .5 + p.y * .10 + (.25 + p.y * .10) * (costa * 1.6 + sin(q.y * .6)), x = p.x * s - orilla; // x: cuánto tierra adentro
    float medanos = smoothstep(0., .3, x) * (.012 + .05 * max(0., nube(q * .9, 4) + .3)), sierras = smoothstep(.1, 5., x) * m;
    float h = x > 0. ? medanos + sierras : x * .2;
    return max(0., h) * smoothstep(.5, 2., p.y) + min(0., h) - .002;
}
// Sierras hasta donde se ve, más altas a lo lejos.
float sierras(vec2 p, vec2 q, float m) { return .15 + m * 1.25 * (.55 + .45 * smoothstep(4., 30., p.y)) + .25 * nube(q * .05, 3); }
// Pradera: lomas suaves, una bajo los pies, y las montañas atrás.
float pradera(vec2 p, vec2 q, float m, float costa) {
    return .30 + .055 * nube(q * .45, 5) + .018 * nube(q * 1.9, 4) + .035 * exp(-dot(p, p) * 5.) + smoothstep(6., 24., p.y + costa * 5.) * m * 1.7 + smoothstep(1.5, 7., p.y) * .12 * m;
}
// Dunas: suben despacio del lado del viento y caen de golpe del otro.
float dunas(vec2 q) {
    const vec2 VIENTO = vec2(.75, .55); const float CRESTA = .68, FILO = 1.25; // a qué parte del largo está la cresta: del otro lado, lo que falta hasta 1
    vec2 w = q + vec2(nube(q * .22, 3), nube(q * .22 + 7., 3)) * 1.5; float f = fract(dot(w, VIENTO) + .35 * nube(w * .6, 2)), s = f < CRESTA ? f / CRESTA : (1. - f) / (1. - CRESTA);
    return .12 + pow(s, FILO) * (.035 + .075 * smoothstep(-.35, .45, nube(q * .17 + 3., 3))) + .09 * nube(q * .09, 2) + .006 * nube(q * 2.1, 3);
}
// Mesas: lo que quedó en pie de una meseta, con el derrumbe al pie.
float mesas(vec2 p, vec2 q) {
    float n = nube(q * .19, 7) + .045, lejos = smoothstep(.6, 2.8, p.y), a = .035 * nube(q * 1.3, 4);
    float derrumbe = smoothstep(-.06, .13, n) * .09, pared = smoothstep(.115, .150, n + a) * (.20 + .10 * nube(q * .06, 2)), segunda = smoothstep(.235, .262, n + a) * .17;
    return .12 + .035 * nube(q * .5, 6) + lejos * (derrumbe + pared + segunda) + .05 * lejos * smoothstep(-.1, -.4, n) * -1.;
}
// Un volcán del otro lado del agua.
float volcan(vec2 p, vec2 q, float m, float costa) {
    const float LEJOS = 13., ALTO = 3.3, ANCHO = 4.4, BOCA = 2.75; // BOCA: a qué altura está cortada la punta
    vec2 c = p - vec2(abra * LEJOS, LEJOS); float r = length(c) + .9 * nube(q * .4, 5), a = atan(c.x, c.y), surco = nube(vec2(a * 5., r * .25), 4), cono = ALTO * exp(-r / ANCHO) * (1. + .16 * surco * smoothstep(.6, 3., r));
    cono = min(cono, BOCA - .5 * smoothstep(.85, .2, r) + .08 * surco); float f = smoothstep(2.6, 7., p.y + costa * 3.5) + .25 * costa - .18;
    return f > 0. ? f * (.04 + .10 * m) * smoothstep(0., .25, f) + cono * smoothstep(0., .5, f) : f * .4;
}
// Bañado: canales que dan vueltas entre los juncos, y una laguna adelante.
float banado(vec2 p, vec2 q, float m, float costa) {
    const float AGUA = -.02, JUNCOS = .0009; const vec2 LAGUNA = vec2(1.5, 4.5); // los juncos, a un metro del agua; la laguna, tres veces más ancha que larga
    float n = abs(nube(q * .42, 4) + .12 * nube(q * 2.3, 3)), h = mix(AGUA, JUNCOS + .0012 * (nube(q * 3., 3) + .5), smoothstep(.035, .060, n)) + smoothstep(14., 40., p.y + costa * 6.) * m * .55;
    return mix(AGUA, h, smoothstep(.9, 1.15, length((p - vec2(abra * .25, .34)) * LAGUNA) + nube(q * 3.1, 4) * .5));
}
// Fiordo: un valle de hielo, hondo y de paredes paradas, que llenó el mar.
float fiordo(vec2 p, vec2 q, float m, float costa) {
    const float ANCHO = 1.05, CURVA = .22, PARED = 1.25;
    float vuelta = 1.5 * (sin(q.y * CURVA) - sin(sitio.y * CURVA)) * smoothstep(1., 9., p.y), x = abs(p.x - abra * p.y * .55 - vuelta + costa * .7) - (ANCHO + p.y * .035);
    float h = x > 0. ? (PARED * smoothstep(0., 2.0, x) * (.45 + .55 * m) + m * .75 * smoothstep(1., 6., x)) * smoothstep(.2, 2.2, p.y) - .004 : max(-.05, x * .4);
    return max(h, (smoothstep(20., 30., p.y + costa * 3.) * (.2 + m)) - .004); // y al final, cerrado por montañas
}
// Acantilado: el campo termina de golpe y abajo está el mar.
float acantilado(vec2 p, vec2 q, float m) {
    const float ALTO = .15, ABAJO = -.05;
    float s = abra > 0. ? -1. : 1., u = p.x * s + .13 + (.55 * nube(q * .8, 6) + .10 * p.y) * smoothstep(.08, .9, p.y);
    return mix(ABAJO, ALTO + .035 * nube(q * .6, 5) + .16 * smoothstep(0., 5., u) * (.4 + m), smoothstep(-.034, .004, u + .012 * nube(q * 9., 3)));
}
// Un bajo de piedras cerca del que mira, del lado contrario a la luz, para que el agua no quede vacía adelante. Algunas semillas lo tienen y otras no.
float escollos(vec2 p, vec2 q) {
    const float FALTAN = .3, ASOMA = .0005, PIE_BAJO = -.05; // cuántas semillas no tienen; km sobre el agua en el medio, y el fondo donde ya no se nota
    uvec3 s = uvec3(ivec3(floor(sitio * 100.), 3)); float r1 = dado(s), r2 = dado(s + 1u), r3 = dado(s + 2u); if (r1 < FALTAN) return PIE_BAJO;
    vec2 c = vec2((abra > 0. ? -1. : 1.) * mix(.35, .65, r2), 1.) * mix(.13, .24, r3); float r = length((p - c) / c.y) + 1.1 * nube(q * 11., 3);
    return r < .35 ? ASOMA * (1. - r * 8.) : mix(ASOMA * -1.8, PIE_BAJO, smoothstep(.35, 1.1, r));
}
void main() {
    vec2 p = vec2((uv.x - .5) * lado, uv.y * lado), q = p + sitio; float h = -.2;
    int capas = abs(p.x) > p.y * 1.3 + 1.5 ? min(detalle, CAPAS_LEJOS) : detalle;
    float m = monte(q * MONTES, capas), costa = nube(q * COSTAS, 7);
    switch (lugar) { // el orden de Forma, en climas.hpp
        case 1: h = islas(p, q, m, costa); break;
        case 2: h = unLago(p, q, m, costa); break;
        case 3: h = costaConSierras(p, q, m, costa); break;
        case 4: h = sierras(p, q, m); break;
        case 5: h = pradera(p, q, m, costa); break;
        case 6: h = dunas(q); break;
        case 7: h = mesas(p, q); break;
        case 8: h = volcan(p, q, m, costa); break;
        case 9: h = banado(p, q, m, costa); break;
        case 10: h = fiordo(p, q, m, costa); break;
        case 11: h = acantilado(p, q, m); break;
    }
    if (gasto == 1 && h > 0.) h = max(PISO, h + gastado(uv));
    if (bajo > 0) h = max(h, escollos(p, q));
    sale = vec4(h, 0, 0, 1);
}
