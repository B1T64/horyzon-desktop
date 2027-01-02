// SPDX-License-Identifier: GPL-3.0-only
// El pasto, hoja por hoja: una curva que nace del suelo, con las matas inclinadas para el mismo lado. Cerca es una hoja; lejos, una mata entera.
// Van repartidas parejo en la foto y no en el campo (más cerca, más juntas), y nunca más finas que un punto: si no, titilan y se pierden.
//+ comun
uniform vec2 sitio, tam, corre, rango; uniform float borde, ojo, zoom, horizonte, altoPasto, flores, nieve, racha; uniform vec2 sopla; uniform sampler2D tSombra; uniform int tramos, tanda, primera; // primera: con qué hoja empieza este pedazo; sopla y racha: hacia dónde va el viento, y cuántos metros llevó a las ráfagas
out vec4 hoja;
//+ relieve
const float FILO = 1.06, MUY_ANCHO = 1.4;                   // un poco más que lo que entra en la foto, y hasta dónde (radianes)
const float TUPIDO = .35, MATAS = .55, CAMPOS = .06;        // cuánto pasto hay entre las matas; y por metro, matas y manchones de pasto alto
const float ACUESTA = .28, DOBLA = .62;                     // cuánto baja y cuánto se corre la punta de una hoja doblada
const float LUZ_ENTRE = .0095, LUZ_VARIA = .007;            // el ancho de una hoja, respecto de su alto
const float ALTO_MOJADO = 1.35, ALTO_SECO = .70;            // donde junta agua crece más
const float TALLO = .85, FLOR = .93;                        // desde qué parte del tallo se dibuja la flor
// El viento, respecto del promedio: ráfagas que recorren el campo enteras, más anchas que largas. La onda que se ve en un trigal sale de los remolinos que se arman justo arriba de las plantas,
// uno cada 8,1 veces el grosor de la capa donde el viento se frena (Raupach, Finnigan y Brunet, 1996); en pasto tupido, esa capa es la mitad de su alto.
const float REMOLINO = 8.1 * .5, RAFAGA = 38., ANCHAS = 2.4;      // largo de la onda, en altos de pasto; el de las ráfagas grandes, en metros; y cuánto más anchas que largas
const float RAFAGA_FUERTE = .75, REMOLINO_FUERTE = .45;           // cuánto cambia el viento en cada una
const float BLANDO = .55;                                         // empuje del viento medio respecto de lo dura que es la hoja
const float SE_TUERCE = 3.5;                                      // cuánto la ordena el viento para su lado
float viento(vec2 m) { vec2 v = vec2(dot(m, sopla) - racha, dot(m, vec2(-sopla.y, sopla.x)) / ANCHAS); return max(.1, 1. + RAFAGA_FUERTE * ruido(v / RAFAGA) + REMOLINO_FUERTE * ruido(v / (REMOLINO * altoPasto * 1000.) + 7.)); }
float r(int n) { return dado(uvec3(ivec3(gl_InstanceID + primera, tanda, n))); }
void main() {
    gl_Position = vec4(9); hoja = vec4(0);
    float t = rango.x * pow(rango.y / rango.x, r(0)), ancho = 2. * atan(.25 * tam.x / tam.y / zoom) * FILO, a = (r(1) * 2. - 1.) * min(MUY_ANCHO, ancho); vec2 p = vec2(sin(a), cos(a)) * t, m = (p + sitio) * 1000.; // m: en metros
    float hay = enBosque(p).b * (1. - .75 * smoothstep(.1, .5, bosqueEn(p))), punto = t / (tam.y * zoom), lejos = smoothstep(.02, .25, t), mata = ruido(m * MATAS) * .5 + .5, campo = ruido(m * CAMPOS) * .5 + .5; if (r(2) > hay * (TUPIDO + .9 * mata) * smoothstep(rango.y, rango.y * .45, t) * smoothstep(borde * .55, borde, t)) return;
    bool flor = r(3) < flores * smoothstep(.45, .75, ruido(m * .045 + 40.) * .5 + .5) * 2. * (1. - lejos); float H = altoPasto * (.45 + .75 * r(4)) * (.55 + .75 * mata) * (.7 + .6 * campo) * mix(ALTO_MOJADO, ALTO_SECO, enBosque(p).g) * (flor ? 1.25 : 1.) * smoothstep(0., .4, hay), az = ruido(m * .30 + 9.) * 5. + (r(5) - .5) * 4.2;
    // El empuje crece con el cuadrado del viento, y la hoja, al acostarse, ofrece menos: por eso no pasa de un tope (de Langre, 2008).
    float u = viento(m), empuja = BLANDO * u * u, cede = empuja / (1. + empuja); vec2 dir = normalize(vec2(sin(az), cos(az)) + sopla * SE_TUERCE * cede); az = atan(dir.x, dir.y);
    float enterrado = texture(tSombra, vec2(p.x / lado + .5, p.y / lado)).b * .001; if (H <= enterrado) return; H = max(H - enterrado, min(1.9 * punto, .0016)); // lo que tapa la nieve no asoma
    float s = float(gl_VertexID / 2) / float(tramos), dobla = .15 + .45 * r(6) + .85 * cede; if (flor && s > 0.) s = TALLO + .15 * s; // la flor, en la punta de un tallo
    vec3 b = vec3(p.x, altura(p) + enterrado - .00002, p.y), q = b + vec3(0, H * (s - ACUESTA * dobla * s * s), 0) + vec3(dir.x, 0, dir.y) * H * DOBLA * dobla * s * s; vec3 v = normalize(vec3(p.y, 0, -p.x));
    float w = max(altoPasto * (LUZ_ENTRE + LUZ_VARIA * r(7)), punto * mix(.62, 1.1, lejos)) * pow(1. - s, .55); if (flor) w = s > FLOR ? max(.000010 + .000007 * r(7), punto * .9) * (s > .99 ? .45 : 1.) : max(.000002, punto * .4); q += v * w * ((gl_VertexID & 1) == 0 ? -1. : 1.);
    q.y -= curva(t) + ojo; float largo = length(q); vec3 c = q / largo; vec2 k = 2. / (1. + c.z) * zoom * c.xy;
    gl_Position = vec4(vec2(k.x * tam.y / tam.x * 2., (k.y + horizonte) * 2. - 1.) + corre / tam * 2., min(1., largo / rango.y) * 2. - 1., 1);
    hoja = vec4(largo, s, az + 2. * PI * floor(cede * ESCALONES + r(10)), min(.99, r(8)) + (flor ? r(9) < .6 ? 1. : 2. : 0.));
}
